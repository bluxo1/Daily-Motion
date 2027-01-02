import 'dart:async';
import 'dart:convert';
import 'dart:math';

import '../data/workout_repository.dart';
import '../domain/workout.dart';
import 'contract_validation.dart';
import 'transport.dart';
import 'batch.dart';
import 'transport_contract.dart';

enum SyncPhase {
  savedLocally,
  pending,
  syncing,
  synchronized,
  attention,
  authenticationRequired,
  accountDisabled,
}

class SyncStatus {
  final SyncPhase phase;
  final String? code;
  const SyncStatus(this.phase, [this.code]);

  String? get cloudInterruptionLabel => switch (code) {
    'upgrade_required' => 'App update required to sync',
    'routine_sync_unavailable' => 'Cloud sync capability unavailable',
    'recovery_unavailable' ||
    'recovery_metadata_unverified' ||
    'publication_pending' ||
    'timeline_reconciliation_required' => 'Cloud recovery needs attention',
    _
        when phase == SyncPhase.pending &&
            (['offline', 'timeout', 'connection_dropped'].contains(code) ||
                RegExp(r'^http_(429|5[0-9]{2})$').hasMatch(code ?? '')) =>
      'Cloud sync temporarily unavailable',
    _ => null,
  };

  String? get cloudInterruptionExplanation => switch (code) {
    'upgrade_required' => 'Update to a compatible app to resume cloud synchronization. Your saved work stays on this device.',
    'routine_sync_unavailable' => 'Routine cloud synchronization is unavailable on this server or in this build. Your saved work stays on this device.',
    'recovery_unavailable' ||
    'recovery_metadata_unverified' ||
    'publication_pending' ||
    'timeline_reconciliation_required' => 'Cloud synchronization is paused while the service is checked. You can continue training on this device.',
    _ when cloudInterruptionLabel != null => 'Your saved work is retained. Retry when the cloud connection is available.',
    _ => null,
  };

  String get label {
    final interruption = cloudInterruptionLabel;
    if (interruption != null &&
        phase != SyncPhase.accountDisabled &&
        phase != SyncPhase.authenticationRequired) {
      return 'Saved on this device · ${interruption.toLowerCase()}';
    }
    return switch (phase) {
      SyncPhase.savedLocally => 'Saved on this device',
      SyncPhase.pending => 'Saved on this device · pending sync',
      SyncPhase.syncing => 'Saved on this device · syncing',
      SyncPhase.synchronized => 'Synchronized',
      SyncPhase.attention => 'Saved on this device · sync needs attention',
      SyncPhase.authenticationRequired =>
        'Saved on this device · sign in to sync',
      SyncPhase.accountDisabled => 'Account disabled remotely',
    };
  }
}

/// Single foreground runner. Durable retry metadata survives process restarts;
/// local commits schedule it asynchronously, without awaiting any HTTP work.
class SyncCoordinator {
  final WorkoutRepository repository;
  final SyncTransport transport;
  final DateTime Function() now;
  final double Function() jitter;
  final Future<void> Function()? onInstalled;
  final bool accountPreferencesEnabled;
  final _statuses = StreamController<SyncStatus>.broadcast();
  final _noteChanges = StreamController<String>.broadcast();
  Stream<String> get noteChanges => _noteChanges.stream;
  final _noteViews = <String, int>{};

  bool get noteSyncAvailable => transport is WorkoutNotesTransport;

  void Function() watchWorkoutNote(String id) {
    _noteViews.update(id, (count) => count + 1, ifAbsent: () => 1);
    _again = true;
    unawaited(synchronize());
    return () {
      final count = (_noteViews[id] ?? 1) - 1;
      if (count == 0) {
        _noteViews.remove(id);
      } else {
        _noteViews[id] = count;
      }
    };
  }

  final _installations = StreamController<void>.broadcast();
  Stream<void> get installations => _installations.stream;
  Stream<SyncStatus> get statuses => _statuses.stream;
  SyncStatus status = const SyncStatus(SyncPhase.savedLocally);
  StreamSubscription<void>? _commits;
  Timer? _retry;
  Future<void>? _running;
  bool _foreground = true;
  bool _closed = false;
  bool _again = false;
  bool _authorized = true;
  bool _forceNext = false;
  int _authorizationEpoch = 0;
  int _cycleAuthorizationEpoch = 0;
  bool get _canRun => !_closed && _foreground && _authorized;
  bool get _canTransfer =>
      _canRun && _authorizationEpoch == _cycleAuthorizationEpoch;
  SyncTransport? _cycle;
  SyncTransport get connection => _cycle ?? transport;
  RoutineSyncTransport? get routineConnection {
    final candidate = connection;
    if (candidate case final RoutineSyncTransport channel) {
      return channel.routineSyncEnabled ? channel : null;
    }
    return null;
  }

  StructuralWorkoutTransport? get structuralWorkoutConnection {
    final candidate = connection;
    if (candidate case final StructuralWorkoutTransport channel) {
      return channel.structuralWorkoutSyncEnabled ? channel : null;
    }
    return null;
  }

  SupersetTransport? get supersetConnection {
    final candidate = connection;
    if (candidate case final SupersetTransport channel) {
      return channel.supersetSyncEnabled ? channel : null;
    }
    return null;
  }

  int _planningContract(SupersetTransport? channel) =>
      channel is HttpSyncTransport ? channel.planningContract : 7;

  MeasuredWorkoutTransport? get measuredWorkoutConnection {
    final candidate = connection;
    if (candidate case final MeasuredWorkoutTransport channel) {
      return channel.measuredWorkoutSyncEnabled ? channel : null;
    }
    return null;
  }

  SyncCoordinator(
    this.repository,
    this.transport, {
    DateTime Function()? clock,
    double Function()? jitter,
    this.onInstalled,
    this.accountPreferencesEnabled = false,
  }) : now = clock ?? DateTime.now,
       jitter = jitter ?? Random().nextDouble;

  void _status(SyncPhase phase, [String? code]) {
    status = SyncStatus(phase, code);
    if (!_closed) _statuses.add(status);
  }

  Future<void> _notifyInstalled() async {
    if (!_closed) _installations.add(null);
    await onInstalled?.call();
  }

  void start() {
    _commits ??= repository.commits.listen((_) {
      _again = true;
      unawaited(synchronize());
    });
    unawaited(synchronize());
  }

  void foreground(bool enabled) {
    final resumed = enabled && !_foreground;
    _foreground = enabled;
    if (enabled) {
      if (resumed) _again = true;
      unawaited(synchronize());
    } else {
      _retry?.cancel();
      if (status.phase == SyncPhase.syncing) _status(SyncPhase.pending);
    }
  }

  void cloudAuthorization(bool available) {
    if (_closed) return;
    _authorizationEpoch++;
    _authorized = available;
    if (available) _forceNext = true;
    if (!available) {
      _retry?.cancel();
      _status(SyncPhase.authenticationRequired, 'authentication_required');
    } else if (_foreground) {
      unawaited(synchronize());
    }
  }

  Future<void> synchronize({bool force = false}) {
    if (!_canRun) return Future.value();
    if (force) _forceNext = true;
    return _running ??= _drain().whenComplete(() => _running = null);
  }

  Future<void> _drain() async {
    do {
      final force = _forceNext;
      _forceNext = false;
      _again = false;
      await _run(force);
    } while (_canRun && (_again || _forceNext));
  }

  Future<void> _run(bool force) async {
    _cycleAuthorizationEpoch = _authorizationEpoch;
    _retry?.cancel();
    try {
      if (await repository.remoteDisabled()) {
        _status(SyncPhase.accountDisabled, 'account_inactive');
        return;
      }
      var meta = await repository.syncMetadata();
      if (!_canTransfer) return;
      if (!force && meta['next_attempt'] != null) {
        final delay = DateTime.parse(meta['next_attempt'] as String)
            .difference(now());
        if (delay > Duration.zero) {
          _status(SyncPhase.pending, meta['last_error'] as String?);
          _schedule(delay);
          return;
        }
      }
      if (!force &&
          [
            'authentication_required',
            'invalid_credentials',
            'upgrade_required',
            'routine_sync_unavailable',
            'wrong_owner',
            'malformed_response',
            'snapshot_checksum',
            'timeline_reconciliation_required',
          ].contains(meta['last_error'])) {
        _status(
          [
                'authentication_required',
                'invalid_credentials',
              ].contains(meta['last_error'])
              ? SyncPhase.authenticationRequired
              : SyncPhase.attention,
          meta['last_error'] as String,
        );
        return;
      }
      _status(SyncPhase.syncing);
      _cycle = await transport.beginCycle();
      if (!_canTransfer) return;
      final routineChannel = routineConnection;
      final structuralChannel = structuralWorkoutConnection;
      final measuredChannel = measuredWorkoutConnection;
      final supersetChannel = supersetConnection;
      final canPushRoutines = routineChannel != null || supersetChannel != null;
      final mixed =
          supersetChannel != null ||
          routineChannel != null ||
          structuralChannel != null ||
          measuredChannel != null;
      // A validated context-only view for common lifecycle fields. Requests,
      // receipts and staged snapshots retain their original contract and bytes.
      final identity = supersetChannel != null
          ? MeResponseDto.fromJson({
              ...(await supersetChannel.supersetMe()).json,
              'schema_version': 1,
            })
          : measuredChannel != null
          ? MeResponseDto.fromJson({
              ...(await measuredChannel.measurementMe()).json,
              'schema_version': 1,
            })
          : structuralChannel != null
          ? MeResponseDto.fromJson({
              ...(await structuralChannel.workoutMe()).json,
              'schema_version': 1,
            })
          : routineChannel == null
          ? await connection.me()
          : MeResponseDto.fromJson({
              ...(await routineChannel.routineMe()).json,
              'schema_version': 1,
            });
      if (identity.ownerId != repository.ownerId) {
        throw const ContractViolation('wrong_owner');
      }
      if (!_canTransfer) return;
      if ([
            'bootstrap_required',
            'generation_conflict',
            'snapshot_expired',
            'snapshot_invalidated',
            'stale_page',
          ].contains(meta['last_error']) ||
          meta['generation'] == null ||
          meta['generation'] != identity.generation ||
          meta['erasure_epoch'] != identity.erasureEpoch ||
          (meta['position'] as int) < identity.minimumPosition) {
        await _bootstrapActive();
      }
      if (!_canTransfer) return;
      // Install all available remote state before preparing queued uploads.
      if (!await _pull()) return;
      final resolutionChannel = connection;
      if (resolutionChannel is WorkoutResolutionTransport ||
          structuralChannel != null ||
          measuredChannel != null ||
          supersetChannel != null) {
        var accepted = false;
        for (final body in await repository.pendingWorkoutResolutions()) {
          if (!_canTransfer) return;
          final request = jsonDecode(body) as Json;
          final command = request['command'];
          final structural = command == 'keep_local_with_backup';
          final local = request['local'] as Json?;
          if (local != null &&
              workoutHasMeasuredTargets(local) &&
              _planningContract(supersetChannel) < 8) {
            continue;
          }
          if (supersetChannel == null &&
              local != null &&
              workoutSupersets(local).isNotEmpty) {
            continue;
          }
          if (supersetChannel == null &&
              measuredChannel == null &&
              request['local'] is Json &&
              workoutHasMeasurements(request['local'] as Json)) {
            continue;
          }
          if (supersetChannel == null &&
              structuralChannel == null &&
              measuredChannel == null &&
              (structural ||
                  resolutionChannel is! WorkoutResolutionTransport)) {
            continue;
          }
          final Json response;
          try {
            response = supersetChannel != null
                ? await supersetChannel.resolveWorkoutV7(body)
                : measuredChannel != null
                ? await measuredChannel.resolveWorkoutV6(body)
                : structuralChannel != null
                ? await structuralChannel.resolveWorkoutV5(body)
                : await (resolutionChannel as WorkoutResolutionTransport)
                      .resolveWorkout(body);
          } on SyncFailure catch (error) {
            if (!const {
              'body_too_large',
              'command_capacity',
              'snapshot_capacity',
              'snapshot_root_capacity',
            }.contains(error.code)) {
              rethrow;
            }
            if (!_canTransfer) return;
            await repository.rejectWorkoutResolution(body, error.code);
            await _notifyInstalled();
            continue;
          }
          if (!_canTransfer) return;
          final needsSnapshot = command != 'keep_local';
          if (needsSnapshot &&
              ['accepted', 'duplicate'].contains(response['status'])) {
            // The accepted snapshot supplies the authoritative projection.
            // Installing its shadow preserves the conflicted working branch
            // until the acknowledgement transaction can replace it.
            if (structural) {
              if (supersetChannel != null) {
                await _bootstrapSupersets(
                  supersetChannel,
                  resolutionBody: body,
                  result: response,
                );
              } else if (measuredChannel != null) {
                await _bootstrapMeasuredWorkouts(
                  measuredChannel,
                  resolutionBody: body,
                  result: response,
                );
              } else {
                await _bootstrapWorkoutEdits(
                  structuralChannel!,
                  resolutionBody: body,
                  result: response,
                );
              }
              if (!_canTransfer) return;
              continue;
            }
            await _bootstrapActive();
            if (!_canTransfer) return;
          }
          final applied = await repository.acknowledgeWorkoutResolution(
            body,
            response,
          );
          accepted = accepted || (!needsSnapshot && applied);
          await _notifyInstalled();
        }
        if (accepted) {
          if (!_canTransfer) return;
          await _bootstrapActive();
          if (!await _pull()) return;
        }
      }
      for (var round = 0; round < 50 && _canTransfer; round++) {
        final roots = await repository.pendingRoots();
        final heads = <String>[];
        for (final root in roots) {
          final body = await repository.prepareHead(
            root,
            structural:
                supersetChannel != null ||
                structuralChannel != null ||
                measuredChannel != null,
            measurement: supersetChannel != null || measuredChannel != null,
            supersets: supersetChannel != null,
            measuredTargets: _planningContract(supersetChannel) >= 8,
          );
          if (body != null) heads.add(body);
        }
        if (canPushRoutines) {
          for (final root in await repository.pendingRoutineRoots()) {
            final body = await repository.prepareRoutineHead(
              root,
              supersets: supersetChannel != null,
              measuredTargets: _planningContract(supersetChannel) >= 8,
              routineDeletion: _planningContract(supersetChannel) == 9,
            );
            if (body != null) heads.add(body);
          }
        }
        final batch = packFrozenHeads(
          heads,
          schemaVersion: supersetChannel != null
              ? _planningContract(supersetChannel)
              : measuredChannel != null
              ? 6
              : structuralChannel != null
              ? 5
              : mixed
              ? 3
              : 1,
        );
        for (final mutation in batch.oversized) {
          if (!mixed) {
            await repository.markOversized(mutation);
          } else {
            await repository.markMixedOversized(mutation);
          }
        }
        if (batch.operations.isEmpty) break;
        if (!_canTransfer) return;
        if (!mixed) {
          await repository.markAttempts(batch.mutations);
        } else {
          await repository.markMixedAttempts(batch.mutations);
        }
        if (!_canTransfer) return;
        if (supersetChannel != null) {
          await repository.installSupersetAcknowledgements(
            await supersetChannel.pushSupersets(batch.body),
            batch.mutations,
          );
        } else if (measuredChannel != null) {
          final response = await measuredChannel.pushMeasuredWorkouts(
            batch.body,
          );
          await repository.installMeasuredWorkoutAcknowledgements(
            response,
            batch.mutations,
          );
        } else if (structuralChannel != null) {
          final response = await structuralChannel.pushWorkoutEdits(batch.body);
          await repository.installWorkoutEditAcknowledgements(
            response,
            batch.mutations,
          );
        } else if (routineChannel == null) {
          final response = await connection.push(batch.body);
          await repository.installAcknowledgements(response, batch.mutations);
        } else {
          final response = await routineChannel.pushRoutines(batch.body);
          await repository.installRoutineAcknowledgements(
            response,
            batch.mutations,
          );
        }
        await _notifyInstalled();
        if (!await _pull()) return;
        if (round == 49) _again = true;
      }
      if (!await _pull()) return;
      final preferencesChannel = connection;
      if (accountPreferencesEnabled &&
          preferencesChannel is TrainingPreferencesTransport) {
        await _syncAccountPreferences(
          preferencesChannel as TrainingPreferencesTransport,
        );
      }
      final notesChannel = connection;
      if (_canTransfer && notesChannel is WorkoutNotesTransport) {
        await _syncWorkoutNotes(
          notesChannel as WorkoutNotesTransport,
          identity.generation,
        );
      }
      if (!_canTransfer) return;
      await repository.clearSyncFailure();
      if (!_canTransfer) return;
      final phase = _again
          ? SyncPhase.pending
          : await repository.attentionCount() > 0 ||
                canPushRoutines && await repository.routineAttentionCount() > 0
          ? SyncPhase.attention
          : await repository.pendingCount() > 0 ||
                canPushRoutines && await repository.routinePendingCount() > 0
          ? SyncPhase.pending
          : SyncPhase.synchronized;
      if (_canTransfer) _status(_again ? SyncPhase.pending : phase);
    } catch (error) {
      final code = error is SyncFailure
          ? error.code
          : error is ContractViolation
          ? error.code
          : 'local_sync_failure';
      if (code == 'account_inactive' &&
          error is SyncFailure &&
          error.ownerId == repository.ownerId) {
        await repository.disableRemoteAccount();
        _status(SyncPhase.accountDisabled, code);
        await _notifyInstalled();
        return;
      }
      if (!_canTransfer) return;
      if (code == 'account_inactive') {
        await repository.recordSyncFailure('wrong_owner');
        if (_canTransfer) _status(SyncPhase.attention, 'wrong_owner');
        return;
      }
      if (code == 'snapshot_checksum') {
        await repository.discardBootstrap();
        if (!_canTransfer) return;
      }
      if ([
        'bootstrap_required',
        'generation_conflict',
        'snapshot_expired',
        'snapshot_invalidated',
        'stale_page',
      ].contains(code)) {
        await repository.discardBootstrap();
        if (!_canTransfer) return;
        await repository.recordSyncFailure(code, nextAttempt: now());
        if (!_canTransfer) return;
        // Recovery occurs on the next bounded turn; malformed data never resets usable state.
        _status(SyncPhase.pending, code);
        _schedule(const Duration(milliseconds: 250));
        return;
      }
      if (error is WorkoutValidation) {
        final disabled = await repository.remoteDisabled();
        if (_canTransfer) {
          _status(
            SyncPhase.attention,
            disabled ? 'account_inactive' : 'local_or_domain_validation',
          );
        }
        return;
      }
      final transient = error is SyncFailure && error.retryable;
      final meta = await repository.syncMetadata();
      if (!_canTransfer) return;
      final attempt = (meta['retry_attempt'] as int).clamp(0, 6);
      final seconds = min(60, pow(2, attempt).toInt());
      final delay = Duration(
        milliseconds: (seconds * 1000 * (0.75 + jitter() * 0.5)).round(),
      );
      await repository.recordSyncFailure(
        code,
        nextAttempt: transient ? now().add(delay) : null,
      );
      if (!_canTransfer) return;
      _status(
        ['authentication_required', 'invalid_credentials'].contains(code)
            ? SyncPhase.authenticationRequired
            : transient
            ? SyncPhase.pending
            : SyncPhase.attention,
        code,
      );
      if (transient) _schedule(delay);
    }
  }

  void _schedule(Duration delay) {
    if (_canRun) {
      _retry = Timer(delay, () => unawaited(synchronize()));
    }
  }

  Future<void> _syncAccountPreferences(
    TrainingPreferencesTransport channel,
  ) async {
    // A frozen command is submitted before the read so a lost reply can
    // replay against the server's most recently accepted mutation.
    final pending = (await repository.accountPreferences()).uploadBody;
    if (!_canTransfer) return;
    if (pending != null) {
      final result = await channel.saveTrainingPreferences(pending);
      if (!_canTransfer) return;
      await repository.installAccountPreferenceResult(pending, result.json);
      await _notifyInstalled();
    }
    if (!_canTransfer) return;
    try {
      final cloud = await channel.trainingPreferences();
      if (!_canTransfer) return;
      if (await repository.installAccountPreferences(cloud.json)) {
        await _notifyInstalled();
      }
    } on SyncFailure catch (error) {
      if (error.code != 'http_404' ||
          !_canTransfer ||
          (await repository.accountPreferences()).discover) {
        rethrow;
      }
    }
  }

  Future<bool> _pull() async {
    for (var page = 0; page < 100; page++) {
      if (!_canTransfer) return false;
      final meta = await repository.syncMetadata();
      final cursor = meta['cursor'] as String?;
      if (!_canTransfer) return false;
      final structuralChannel = structuralWorkoutConnection;
      final routineChannel = routineConnection;
      final measuredChannel = measuredWorkoutConnection;
      final supersetChannel = supersetConnection;
      if (supersetChannel != null) {
        final result = await supersetChannel.pullSupersets(cursor);
        await repository.installSupersetPull(result, requestedCursor: cursor);
        if (result.changes.isNotEmpty) await _notifyInstalled();
        if (!result.hasMore) return _canTransfer;
      } else if (measuredChannel != null) {
        final result = await measuredChannel.pullMeasuredWorkouts(cursor);
        await repository.installMeasuredWorkoutPull(
          result,
          requestedCursor: cursor,
        );
        if (result.changes.isNotEmpty) await _notifyInstalled();
        if (!result.hasMore) return _canTransfer;
      } else if (structuralChannel != null) {
        final result = await structuralChannel.pullWorkoutEdits(cursor);
        await repository.installWorkoutEditPull(
          result,
          requestedCursor: cursor,
        );
        if (result.changes.isNotEmpty) await _notifyInstalled();
        if (!result.hasMore) return _canTransfer;
      } else if (routineChannel == null) {
        final result = await connection.pull(cursor);
        await repository.installPull(result, requestedCursor: cursor);
        if (result.changes.isNotEmpty) await _notifyInstalled();
        if (!result.hasMore) return _canTransfer;
      } else {
        final result = await routineChannel.pullRoutines(cursor);
        await repository.installRoutinePull(result, requestedCursor: cursor);
        if (result.changes.isNotEmpty) await _notifyInstalled();
        if (!result.hasMore) return _canTransfer;
      }
    }
    if (_canTransfer) {
      // A successful slice supersedes the error that prompted this retry.
      await repository.clearSyncFailure();
      if (_canTransfer) {
        _again = true;
        _status(SyncPhase.pending);
      }
    }
    return false;
  }

  Future<void> _bootstrapActive() {
    final supersets = supersetConnection;
    if (supersets != null) return _bootstrapSupersets(supersets);
    final measured = measuredWorkoutConnection;
    if (measured != null) return _bootstrapMeasuredWorkouts(measured);
    final structural = structuralWorkoutConnection;
    final routines = routineConnection;
    if (structural != null) return _bootstrapWorkoutEdits(structural);
    return routines == null ? _bootstrap() : _bootstrapRoutines(routines);
  }

  Future<void> _bootstrapWorkoutEdits(
    StructuralWorkoutTransport channel, {
    String? resolutionBody,
    Json? result,
  }) async {
    var manifest = await repository.stagedWorkoutEditBootstrap();
    if (manifest != null &&
        (resolutionBody != null ||
            !DateTime.parse(manifest.expiresAt).isAfter(now().toUtc()))) {
      // An accepted decision makes previously staged projections obsolete.
      await repository.discardBootstrap();
      manifest = null;
    }
    if (manifest == null) {
      final meta = await repository.syncMetadata();
      if (!_canTransfer) return;
      manifest = await channel.bootstrapWorkoutEdits(
        meta['installation_id'] as String,
      );
      await repository.stageWorkoutEditBootstrap(manifest);
    }
    final downloaded = await repository.stagedPageIndices();
    for (var index = 0; index < manifest.pageCount; index++) {
      if (!_canTransfer) return;
      if (!downloaded.contains(index)) {
        await repository.stageWorkoutEditPage(
          index,
          await channel.workoutEditPage(manifest.token, index),
        );
      }
    }
    if (!_canTransfer) return;
    final context = await channel.validateWorkoutEditSnapshot(manifest.token);
    if (!_canTransfer) return;
    await repository.activateWorkoutEditBootstrap(
      context,
      resolutionBody: resolutionBody,
      result: result,
    );
    await _notifyInstalled();
  }

  Future<void> _bootstrapMeasuredWorkouts(
    MeasuredWorkoutTransport channel, {
    String? resolutionBody,
    Json? result,
  }) async {
    final staged = await repository.stagedMeasuredWorkoutBootstrap();
    var manifest = staged == null
        ? null
        : BootstrapManifest6Dto.fromJson(staged);
    if (manifest != null &&
        (resolutionBody != null ||
            !DateTime.parse(manifest.expiresAt).isAfter(now().toUtc()))) {
      await repository.discardBootstrap();
      manifest = null;
    }
    if (manifest == null) {
      final meta = await repository.syncMetadata();
      if (!_canTransfer) return;
      manifest = await channel.bootstrapMeasuredWorkouts(
        meta['installation_id'] as String,
      );
      await repository.stageMeasuredWorkoutBootstrap(manifest);
    }
    final downloaded = await repository.stagedPageIndices();
    for (var index = 0; index < manifest.pageCount; index++) {
      if (!_canTransfer) return;
      if (!downloaded.contains(index)) {
        await repository.stageMeasuredWorkoutPage(
          index,
          await channel.measuredWorkoutPage(manifest.token, index),
        );
      }
    }
    if (!_canTransfer) return;
    final current = await channel.validateMeasuredWorkoutSnapshot(
      manifest.token,
    );
    if (!_canTransfer) return;
    await repository.activateMeasuredWorkoutBootstrap(
      current,
      resolutionBody: resolutionBody,
      result: result,
    );
    await _notifyInstalled();
  }

  Future<void> _bootstrapSupersets(
    SupersetTransport channel, {
    String? resolutionBody,
    Json? result,
  }) async {
    final contract = _planningContract(channel);
    final staged = await repository.stagedSupersetBootstrap(contract: contract);
    var manifest = staged == null
        ? null
        : contract == 9
        ? BootstrapManifest7Dto.fromContract9(staged)
        : contract == 8
        ? BootstrapManifest7Dto.fromContract8(staged)
        : BootstrapManifest7Dto.fromJson(staged);
    if (manifest != null &&
        (resolutionBody != null ||
            !DateTime.parse(manifest.expiresAt).isAfter(now().toUtc()))) {
      await repository.discardBootstrap();
      manifest = null;
    }
    if (manifest == null) {
      final meta = await repository.syncMetadata();
      if (!_canTransfer) return;
      manifest = await channel.bootstrapSupersets(
        meta['installation_id'] as String,
      );
      await repository.stageSupersetBootstrap(manifest);
    }
    final downloaded = await repository.stagedPageIndices();
    for (var index = 0; index < manifest.pageCount; index++) {
      if (!_canTransfer) return;
      if (!downloaded.contains(index)) {
        await repository.stageSupersetPage(
          index,
          await channel.supersetPage(manifest.token, index),
          contract: contract,
        );
      }
    }
    if (!_canTransfer) return;
    final current = await channel.validateSupersetSnapshot(manifest.token);
    if (!_canTransfer) return;
    await repository.activateSupersetBootstrap(
      current,
      resolutionBody: resolutionBody,
      result: result,
    );
    await _notifyInstalled();
  }

  Future<void> _bootstrap() async {
    var manifest = await repository.stagedBootstrap();
    if (manifest != null &&
        !DateTime.parse(manifest.expiresAt).isAfter(now().toUtc())) {
      await repository.discardBootstrap();
      manifest = null;
    }
    if (manifest == null) {
      final meta = await repository.syncMetadata();
      if (!_canTransfer) return;
      manifest = await connection.bootstrap(meta['installation_id'] as String);
      await repository.stageBootstrap(manifest);
    }
    final downloaded = await repository.stagedPageIndices();
    for (var index = 0; index < manifest.pageCount; index++) {
      if (!_canTransfer) return;
      if (!downloaded.contains(index)) {
        await repository.stageBootstrapPage(
          index,
          await connection.page(manifest.token, index),
        );
      }
    }
    if (!_canTransfer) return;
    final current = await connection.validateSnapshot(manifest.token);
    await repository.activateBootstrap(current);
    await _notifyInstalled();
  }

  Future<void> _bootstrapRoutines(RoutineSyncTransport channel) async {
    var manifest = await repository.stagedRoutineBootstrap();
    if (manifest != null &&
        !DateTime.parse(manifest.expiresAt).isAfter(now().toUtc())) {
      await repository.discardBootstrap();
      manifest = null;
    }
    if (manifest == null) {
      final meta = await repository.syncMetadata();
      if (!_canTransfer) return;
      manifest = await channel.bootstrapRoutines(
        meta['installation_id'] as String,
      );
      await repository.stageRoutineBootstrap(manifest);
    }
    final downloaded = await repository.stagedPageIndices();
    for (var index = 0; index < manifest.pageCount; index++) {
      if (!_canTransfer) return;
      if (!downloaded.contains(index)) {
        await repository.stageRoutineBootstrapPage(
          index,
          await channel.routinePage(manifest.token, index),
        );
      }
    }
    if (!_canTransfer) return;
    await repository.activateRoutineBootstrap(
      await channel.validateRoutineSnapshot(manifest.token),
    );
    await _notifyInstalled();
  }

  Future<void> _syncWorkoutNotes(
    WorkoutNotesTransport channel,
    String generation,
  ) async {
    final pending = await repository.pendingWorkoutNoteIds();
    var delivered = false;
    for (final id in {...pending, ..._noteViews.keys}) {
      if (!_canTransfer) return;
      if (!await repository.workoutNoteHasCloudAnchor(id)) continue;
      try {
        var frozen = await repository.pendingWorkoutNoteBody(id);
        if (frozen == null && _canTransfer) {
          final note = await channel.workoutNote(id);
          if (!_canTransfer) return;
          if (await repository.installWorkoutNote(id, generation, note.json)) {
            _noteChanges.add(id);
          }
          frozen = await repository.pendingWorkoutNoteBody(id);
        }
        if (frozen == null || !_canTransfer) continue;
        final result = await channel.saveWorkoutNote(id, frozen);
        if (!_canTransfer) return;
        if (await repository.installWorkoutNote(
          id,
          generation,
          result.json['note'] as Json,
          frozen: frozen,
          result: result.json['status'] as String,
        )) {
          delivered = true;
          _noteChanges.add(id);
          if (await repository.pendingWorkoutNoteBody(id) != null) {
            _again = true;
          }
        }
      } on SyncFailure catch (error) {
        if (error.code == 'http_404') return;
        if (error.code != 'workout_note_unavailable') rethrow;
      }
    }
    if (delivered && pending.length == 20) _again = true;
  }

  Future<void> close() async {
    _closed = true;
    _foreground = false;
    _retry?.cancel();
    await _commits?.cancel();
    await _running;
    await _statuses.close();
    await _installations.close();
    await _noteChanges.close();
  }
}
