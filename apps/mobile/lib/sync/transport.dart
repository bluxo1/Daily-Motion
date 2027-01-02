import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../domain/workout.dart';
import 'contract_validation.dart';
import 'transport_contract.dart';
import 'transport_limits.dart';

class SyncFailure implements Exception {
  final String code;
  final bool retryable;
  final String? ownerId;
  const SyncFailure(this.code, {this.retryable = false, this.ownerId});
  @override
  String toString() => code;
}

abstract interface class SyncTransport {
  Future<SyncTransport> beginCycle();
  Future<MeResponseDto> me();
  Future<PushResponseDto> push(String frozenBatch);
  Future<PullResponseDto> pull(String? cursor);
  Future<BootstrapManifestDto> bootstrap(String installation);
  Future<SnapshotPageDto> page(String token, int index);
  Future<MeResponseDto> validateSnapshot(String token);
}

abstract interface class RoutineSyncTransport {
  bool get routineSyncEnabled;
  Future<MeResponse3Dto> routineMe();
  Future<PushResponse3Dto> pushRoutines(String frozenBatch);
  Future<PullResponse3Dto> pullRoutines(String? cursor);
  Future<BootstrapManifest3Dto> bootstrapRoutines(String installation);
  Future<SnapshotPage3Dto> routinePage(String token, int index);
  Future<MeResponse3Dto> validateRoutineSnapshot(String token);
}

abstract interface class WorkoutResolutionTransport {
  Future<Json> resolveWorkout(String frozenBody);
}

abstract interface class StructuralWorkoutTransport {
  bool get structuralWorkoutSyncEnabled;
  Future<MeResponse5Dto> workoutMe();
  Future<PushResponse5Dto> pushWorkoutEdits(String frozenBatch);
  Future<PullResponse5Dto> pullWorkoutEdits(String? cursor);
  Future<BootstrapManifest5Dto> bootstrapWorkoutEdits(String installation);
  Future<SnapshotPage5Dto> workoutEditPage(String token, int index);
  Future<MeResponse5Dto> validateWorkoutEditSnapshot(String token);
  Future<Json> resolveWorkoutV5(String frozenBody);
}

abstract interface class MeasuredWorkoutTransport {
  bool get measuredWorkoutSyncEnabled;
  Future<MeResponse6Dto> measurementMe();
  Future<PushResponse6Dto> pushMeasuredWorkouts(String frozenBatch);
  Future<PullResponse6Dto> pullMeasuredWorkouts(String? cursor);
  Future<BootstrapManifest6Dto> bootstrapMeasuredWorkouts(String installation);
  Future<SnapshotPage6Dto> measuredWorkoutPage(String token, int index);
  Future<MeResponse6Dto> validateMeasuredWorkoutSnapshot(String token);
  Future<Json> resolveWorkoutV6(String frozenBody);
}

abstract interface class SupersetTransport {
  bool get supersetSyncEnabled;
  Future<MeResponse7Dto> supersetMe();
  Future<PushResponse7Dto> pushSupersets(String frozenBatch);
  Future<PullResponse7Dto> pullSupersets(String? cursor);
  Future<BootstrapManifest7Dto> bootstrapSupersets(String installation);
  Future<SnapshotPage7Dto> supersetPage(String token, int index);
  Future<MeResponse7Dto> validateSupersetSnapshot(String token);
  Future<Json> resolveWorkoutV7(String frozenBody);
}

abstract interface class TrainingPreferencesTransport {
  Future<TrainingPreferencesStateDto> trainingPreferences();
  Future<TrainingPreferencesResultDto> saveTrainingPreferences(String body);
}

abstract interface class WorkoutNotesTransport {
  Future<PrivateNoteStateDto> workoutNote(String sessionId);
  Future<PrivateNoteResultDto> saveWorkoutNote(String sessionId, String body);
}

class HttpSyncTransport
    implements
        SyncTransport,
        RoutineSyncTransport,
        WorkoutResolutionTransport,
        StructuralWorkoutTransport,
        MeasuredWorkoutTransport,
        SupersetTransport,
        TrainingPreferencesTransport,
        WorkoutNotesTransport {
  @override
  Future<PrivateNoteStateDto> workoutNote(String sessionId) async =>
      PrivateNoteStateDto.fromJson(
        await _request(
          'GET',
          '/v4/workout-notes/${Uri.encodeComponent(sessionId)}',
          contract: 4,
        ),
      );

  @override
  Future<PrivateNoteResultDto> saveWorkoutNote(
    String sessionId,
    String body,
  ) async => PrivateNoteResultDto.fromJson(
    await _request(
      'PUT',
      '/v4/workout-notes/${Uri.encodeComponent(sessionId)}',
      body: body,
      contract: 4,
    ),
  );

  @override
  Future<Json> resolveWorkout(String frozenBody) => _request(
    'POST',
    '/v4/sync/workout-resolution',
    body: frozenBody,
    contract: 4,
  );

  @override
  Future<MeResponse5Dto> workoutMe() async =>
      MeResponse5Dto.fromJson(await _request('GET', '/v5/me', contract: 5));

  @override
  Future<PushResponse5Dto> pushWorkoutEdits(String frozenBatch) async =>
      PushResponse5Dto.fromJson(
        await _request('POST', '/v5/sync/push', body: frozenBatch, contract: 5),
      );

  @override
  Future<PullResponse5Dto> pullWorkoutEdits(String? cursor) async =>
      PullResponse5Dto.fromJson(
        await _request(
          'GET',
          '/v5/sync/pull',
          query: {'cursor': ?cursor},
          contract: 5,
        ),
      );

  @override
  Future<BootstrapManifest5Dto> bootstrapWorkoutEdits(
    String installation,
  ) async => BootstrapManifest5Dto.fromJson(
    await _request(
      'POST',
      '/v5/sync/bootstrap',
      body: canonicalJson({'installation_id': installation}),
      contract: 5,
    ),
  );

  @override
  Future<SnapshotPage5Dto> workoutEditPage(String token, int index) async =>
      SnapshotPage5Dto.fromJson(
        await _request(
          'GET',
          '/v5/sync/bootstrap/pages/$index',
          query: {'token': token},
          contract: 5,
        ),
      );

  @override
  Future<MeResponse5Dto> validateWorkoutEditSnapshot(String token) async =>
      MeResponse5Dto.fromJson(
        await _request(
          'GET',
          '/v5/sync/bootstrap/validate',
          query: {'token': token},
          contract: 5,
        ),
      );

  @override
  Future<Json> resolveWorkoutV5(String frozenBody) => _request(
    'POST',
    '/v5/sync/workout-resolution',
    body: frozenBody,
    contract: 5,
  );

  @override
  Future<MeResponse6Dto> measurementMe() async =>
      MeResponse6Dto.fromJson(await _request('GET', '/v6/me', contract: 6));

  @override
  Future<PushResponse6Dto> pushMeasuredWorkouts(String frozenBatch) async =>
      PushResponse6Dto.fromJson(
        await _request('POST', '/v6/sync/push', body: frozenBatch, contract: 6),
      );

  @override
  Future<PullResponse6Dto> pullMeasuredWorkouts(String? cursor) async =>
      PullResponse6Dto.fromJson(
        await _request(
          'GET',
          '/v6/sync/pull',
          query: {'cursor': ?cursor},
          contract: 6,
        ),
      );

  @override
  Future<BootstrapManifest6Dto> bootstrapMeasuredWorkouts(
    String installation,
  ) async => BootstrapManifest6Dto.fromJson(
    await _request(
      'POST',
      '/v6/sync/bootstrap',
      body: canonicalJson({'installation_id': installation}),
      contract: 6,
    ),
  );

  @override
  Future<SnapshotPage6Dto> measuredWorkoutPage(String token, int index) async =>
      SnapshotPage6Dto.fromJson(
        await _request(
          'GET',
          '/v6/sync/bootstrap/pages/$index',
          query: {'token': token},
          contract: 6,
        ),
      );

  @override
  Future<MeResponse6Dto> validateMeasuredWorkoutSnapshot(String token) async =>
      MeResponse6Dto.fromJson(
        await _request(
          'GET',
          '/v6/sync/bootstrap/validate',
          query: {'token': token},
          contract: 6,
        ),
      );

  @override
  Future<Json> resolveWorkoutV6(String frozenBody) => _request(
    'POST',
    '/v6/sync/workout-resolution',
    body: frozenBody,
    contract: 6,
  );

  final Uri base;
  final Future<String?> Function() accessToken;
  final Duration timeout;
  final HttpClient client;
  final bool allowLoopbackHttp;
  @override
  final bool routineSyncEnabled;
  @override
  final bool structuralWorkoutSyncEnabled;
  @override
  final bool measuredWorkoutSyncEnabled;
  @override
  final bool supersetSyncEnabled;
  final bool measuredRoutineSyncEnabled;

  final bool routineDeletionEnabled;

  int get planningContract => routineDeletionEnabled
      ? 9
      : measuredRoutineSyncEnabled
      ? 8
      : 7;

  Future<Json> _planningRequest(
    String method,
    String path, {
    String? body,
    Map<String, String>? query,
  }) => _request(
    method,
    '/v$planningContract$path',
    contract: planningContract,
    body: body,
    query: query,
  );

  @override
  Future<MeResponse7Dto> supersetMe() async => (routineDeletionEnabled
      ? MeResponse7Dto.fromContract9
      : measuredRoutineSyncEnabled
      ? MeResponse7Dto.fromContract8
      : MeResponse7Dto.fromJson)(await _planningRequest('GET', '/me'));

  @override
  Future<PushResponse7Dto> pushSupersets(String frozenBatch) async =>
      (routineDeletionEnabled
      ? PushResponse7Dto.fromContract9
      : measuredRoutineSyncEnabled
      ? PushResponse7Dto.fromContract8
      : PushResponse7Dto.fromJson)(
        await _planningRequest('POST', '/sync/push', body: frozenBatch),
      );

  @override
  Future<PullResponse7Dto> pullSupersets(String? cursor) async =>
      (routineDeletionEnabled
      ? PullResponse7Dto.fromContract9
      : measuredRoutineSyncEnabled
      ? PullResponse7Dto.fromContract8
      : PullResponse7Dto.fromJson)(
        await _planningRequest('GET', '/sync/pull', query: {'cursor': ?cursor}),
      );

  @override
  Future<BootstrapManifest7Dto> bootstrapSupersets(String installation) async =>
      (routineDeletionEnabled
      ? BootstrapManifest7Dto.fromContract9
      : measuredRoutineSyncEnabled
      ? BootstrapManifest7Dto.fromContract8
      : BootstrapManifest7Dto.fromJson)(
        await _planningRequest(
          'POST',
          '/sync/bootstrap',
          body: canonicalJson({'installation_id': installation}),
        ),
      );

  @override
  Future<SnapshotPage7Dto> supersetPage(String token, int index) async =>
      (routineDeletionEnabled
      ? SnapshotPage7Dto.fromContract9
      : measuredRoutineSyncEnabled
      ? SnapshotPage7Dto.fromContract8
      : SnapshotPage7Dto.fromJson)(
        await _planningRequest(
          'GET',
          '/sync/bootstrap/pages/$index',
          query: {'token': token},
        ),
      );

  @override
  Future<MeResponse7Dto> validateSupersetSnapshot(String token) async =>
      (routineDeletionEnabled
      ? MeResponse7Dto.fromContract9
      : measuredRoutineSyncEnabled
      ? MeResponse7Dto.fromContract8
      : MeResponse7Dto.fromJson)(
        await _planningRequest(
          'GET',
          '/sync/bootstrap/validate',
          query: {'token': token},
        ),
      );

  @override
  Future<Json> resolveWorkoutV7(String frozenBody) =>
      _planningRequest('POST', '/sync/workout-resolution', body: frozenBody);
  String? _cycleToken;
  HttpSyncTransport(
    this.base,
    this.accessToken, {
    this.timeout = const Duration(seconds: 15),
    HttpClient? client,
    this.allowLoopbackHttp = false,
    this.routineSyncEnabled = false,
    this.structuralWorkoutSyncEnabled = false,
    this.measuredWorkoutSyncEnabled = false,
    this.supersetSyncEnabled = false,
    this.measuredRoutineSyncEnabled = false,
    this.routineDeletionEnabled = false,
  }) : client = client ?? HttpClient() {
    if (base.scheme != 'https' &&
        !(allowLoopbackHttp &&
            base.scheme == 'http' &&
            [
              '127.0.0.1',
              'localhost',
              '10.0.2.2',
              '::1',
            ].contains(base.host))) {
      throw ArgumentError(
        'Sync requires HTTPS; only an explicit local development connection may use HTTP.',
      );
    }
    if (base.userInfo.isNotEmpty || base.hasQuery || base.hasFragment) {
      throw ArgumentError(
        'Use an API origin without credentials or query parameters.',
      );
    }
    this.client.connectionTimeout = timeout;
  }

  @override
  Future<SyncTransport> beginCycle() async {
    final token = await accessToken();
    return HttpSyncTransport(
      base,
      () async => token,
      timeout: timeout,
      client: client,
      allowLoopbackHttp: allowLoopbackHttp,
      routineSyncEnabled: routineSyncEnabled,
      structuralWorkoutSyncEnabled: structuralWorkoutSyncEnabled,
      measuredWorkoutSyncEnabled: measuredWorkoutSyncEnabled,
      supersetSyncEnabled: supersetSyncEnabled,
      measuredRoutineSyncEnabled: measuredRoutineSyncEnabled,
      routineDeletionEnabled: routineDeletionEnabled,
    );
  }

  Future<AccountExportDto> exportAccount() async => AccountExportDto.fromJson(
    await _request(
      'GET',
      '/v7/privacy/export',
      contract: 7,
      responseLimit: 8 * 1024 * 1024,
    ),
  );

  Future<WorkoutErasureResultDto> requestWorkoutErasure(Json request) async =>
      WorkoutErasureResultDto.fromJson(
        await _request(
          'POST',
          '/v7/privacy/workout-deletion',
          contract: 7,
          body: canonicalJson(request),
        ),
      );

  Future<AccountErasureResultDto> requestAccountErasure() async =>
      AccountErasureResultDto.fromJson(
        await _request(
          'POST',
          '/v7/privacy/account-deletion',
          contract: 7,
          body: canonicalJson({'confirmation': 'delete_account'}),
        ),
      );

  Future<Json> _request(
    String method,
    String path, {
    Json? query,
    String? body,
    int contract = 1,
    int responseLimit = transportBatchLimit,
  }) async {
    HttpClientRequest? request;
    var expired = false;
    Future<Json> send() async {
      final token = _cycleToken ?? await accessToken();
      if (token == null || token.isEmpty) {
        throw const SyncFailure('authentication_required');
      }
      final uri = base
          .resolve(path)
          .replace(
            queryParameters: query?.map((k, v) => MapEntry(k, v.toString())),
          );
      request = await client.openUrl(method, uri);
      if (expired) {
        request!.abort();
        throw const SyncFailure('timeout', retryable: true);
      }
      request!.followRedirects = false;
      request!.headers.set('Authorization', 'Bearer $token');
      request!.headers.set('X-DM-Contract', '$contract');
      request!.headers.contentType = ContentType.json;
      if (body != null) {
        final bytes = utf8.encode(body);
        if (bytes.length > transportBatchLimit) {
          throw const SyncFailure('batch_capacity');
        }
        request!.add(bytes);
      }
      final response = await request!.close();
      if (contract == 3 && response.statusCode == 404) {
        await response.drain<void>();
        throw const SyncFailure('routine_sync_unavailable');
      }
      final bytes = <int>[];
      await for (final chunk in response) {
        if (bytes.length + chunk.length > responseLimit) {
          request!.abort();
          throw const ContractViolation('response_capacity');
        }
        bytes.addAll(chunk);
      }
      Json decoded;
      // Reverse proxies can return HTML/empty transient errors. Status still
      // determines retryability; malformed successful responses remain terminal.
      final transient =
          response.statusCode >= 500 || response.statusCode == 429;
      try {
        decoded = jsonDecode(utf8.decode(bytes)) as Json;
      } catch (_) {
        if (transient) {
          throw SyncFailure('http_${response.statusCode}', retryable: true);
        }
        if (response.statusCode == 401) {
          throw const SyncFailure('authentication_required');
        }
        if (response.statusCode == 426) {
          throw const SyncFailure('upgrade_required');
        }
        if (response.statusCode != 200) {
          throw SyncFailure('http_${response.statusCode}');
        }
        throw const ContractViolation();
      }
      if (response.statusCode != 200) {
        final detail = decoded['detail'];
        var code = detail is Json && detail['code'] is String
            ? detail['code'] as String
            : 'http_${response.statusCode}';
        // Only defined status/code pairs carry recovery meaning. A proxy error
        // must never impersonate a bound account lifecycle denial.
        final recoveryPause =
            response.statusCode == 503 &&
                [
                  'recovery_unavailable',
                  'recovery_metadata_unverified',
                ].contains(code) ||
            response.statusCode == 202 && code == 'publication_pending';
        if (transient && !recoveryPause) {
          code = 'http_${response.statusCode}';
        }
        final boundLifecycleDenial =
            response.statusCode == 403 &&
            detail is Json &&
            detail['schema_version'] is int &&
            detail['schema_version'] == 1;
        if (code == 'account_inactive' && !boundLifecycleDenial) {
          // This code purges owner-private SQLite content. A malformed error
          // or an unrelated HTTP status cannot authorize that transition.
          code = response.statusCode == 401
              ? 'authentication_required'
              : 'http_${response.statusCode}';
        }
        throw SyncFailure(
          code,
          retryable: transient || recoveryPause,
          ownerId: boundLifecycleDenial && detail['owner_id'] is String
              ? detail['owner_id'] as String
              : null,
        );
      }
      if (decoded['schema_version'] != null &&
          decoded['schema_version'] != contract) {
        throw const ContractViolation('upgrade_required');
      }
      return decoded;
    }

    try {
      return await send().timeout(
        timeout,
        onTimeout: () {
          expired = true;
          request?.abort();
          throw const SyncFailure('timeout', retryable: true);
        },
      );
    } on SocketException {
      throw const SyncFailure('offline', retryable: true);
    } on HttpException {
      throw const SyncFailure('connection_dropped', retryable: true);
    } on HandshakeException {
      throw const SyncFailure('tls_failure');
    }
  }

  @override
  Future<MeResponseDto> me() async {
    // Freeze this credential across preflight, upload, pull and bootstrap. A token
    // provider/account switch is observed only at the next authenticated preflight.
    _cycleToken = await accessToken();
    return MeResponseDto.fromJson(await _request('GET', '/v1/me'));
  }

  Future<AccountResponseDto> initializeAccount() async =>
      AccountResponseDto.fromJson(
        await _request('POST', '/v1/account/initialize', body: '{}'),
      );

  @override
  Future<TrainingPreferencesStateDto> trainingPreferences() async =>
      TrainingPreferencesStateDto.fromJson(
        await _request('GET', '/v4/account/training-preferences', contract: 4),
      );

  @override
  Future<TrainingPreferencesResultDto> saveTrainingPreferences(
    String body,
  ) async => TrainingPreferencesResultDto.fromJson(
    await _request(
      'PUT',
      '/v4/account/training-preferences',
      body: body,
      contract: 4,
    ),
  );

  @override
  Future<PushResponseDto> push(String frozenBatch) async =>
      PushResponseDto.fromJson(
        await _request('POST', '/v1/sync/push', body: frozenBatch),
      );
  @override
  Future<PullResponseDto> pull(String? cursor) async =>
      PullResponseDto.fromJson(
        await _request('GET', '/v1/sync/pull', query: {'cursor': ?cursor}),
      );
  @override
  Future<BootstrapManifestDto> bootstrap(String installation) async =>
      BootstrapManifestDto.fromJson(
        await _request(
          'POST',
          '/v1/sync/bootstrap',
          body: canonicalJson({'installation_id': installation}),
        ),
      );
  @override
  Future<SnapshotPageDto> page(String token, int index) async =>
      SnapshotPageDto.fromJson(
        await _request(
          'GET',
          '/v1/sync/bootstrap/pages/$index',
          query: {'token': token},
        ),
      );
  @override
  Future<MeResponseDto> validateSnapshot(String token) async =>
      MeResponseDto.fromJson(
        await _request(
          'GET',
          '/v1/sync/bootstrap/validate',
          query: {'token': token},
        ),
      );

  void _routineCapability() {
    if (!routineSyncEnabled) {
      throw const SyncFailure('routine_sync_unavailable');
    }
  }

  @override
  Future<MeResponse3Dto> routineMe() async {
    _routineCapability();
    _cycleToken = await accessToken();
    return MeResponse3Dto.fromJson(
      await _request('GET', '/v3/me', contract: 3),
    );
  }

  @override
  Future<PushResponse3Dto> pushRoutines(String frozenBatch) async {
    _routineCapability();
    validateTransport('PushRequest3', jsonDecode(frozenBatch) as Json);
    return PushResponse3Dto.fromJson(
      await _request('POST', '/v3/sync/push', body: frozenBatch, contract: 3),
    );
  }

  @override
  Future<PullResponse3Dto> pullRoutines(String? cursor) async {
    _routineCapability();
    return PullResponse3Dto.fromJson(
      await _request(
        'GET',
        '/v3/sync/pull',
        query: {'cursor': ?cursor},
        contract: 3,
      ),
    );
  }

  @override
  Future<BootstrapManifest3Dto> bootstrapRoutines(String installation) async {
    _routineCapability();
    return BootstrapManifest3Dto.fromJson(
      await _request(
        'POST',
        '/v3/sync/bootstrap',
        body: canonicalJson({'installation_id': installation}),
        contract: 3,
      ),
    );
  }

  @override
  Future<SnapshotPage3Dto> routinePage(String token, int index) async {
    _routineCapability();
    return SnapshotPage3Dto.fromJson(
      await _request(
        'GET',
        '/v3/sync/bootstrap/pages/$index',
        query: {'token': token},
        contract: 3,
      ),
    );
  }

  @override
  Future<MeResponse3Dto> validateRoutineSnapshot(String token) async {
    _routineCapability();
    return MeResponse3Dto.fromJson(
      await _request(
        'GET',
        '/v3/sync/bootstrap/validate',
        query: {'token': token},
        contract: 3,
      ),
    );
  }

  void close() => client.close(force: true);
}
