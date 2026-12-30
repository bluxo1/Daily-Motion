import 'dart:convert';

import 'package:flutter/services.dart';

import '../auth/configuration.dart';
import '../data/workout_repository.dart';
import '../domain/workout.dart';
import '../sync/coordinator.dart';
import '../sync/transport.dart';

const _documents = MethodChannel('daily_motion/privacy_export');

Future<bool> savePrivacyExport(Json data) async =>
    await _documents.invokeMethod<bool>(
      'save',
      Uint8List.fromList(
        utf8.encode(const JsonEncoder.withIndent('  ').convert(data)),
      ),
    ) ??
    false;

Future<Json> collectPrivacyExport(
  WorkoutRepository repository,
  SyncCoordinator? coordinator, {
  required bool synchronized,
}) async {
  Json? cloud;
  if (synchronized) {
    final transport = coordinator?.transport;
    if (transport is! HttpSyncTransport) {
      throw const SyncFailure('authentication_required');
    }
    await coordinator!.synchronize(force: true);
    final response = await transport.exportAccount();
    cloud = response.json;
    if (cloud['owner_id'] != repository.ownerId) {
      throw const SyncFailure('wrong_owner');
    }
  }
  final device = await repository.exportDeviceTraining();
  if (cloud != null &&
      (device['generation'] != cloud['generation'] ||
          device['erasure_epoch'] != cloud['erasure_epoch'])) {
    throw const SyncFailure('export_sync_required');
  }
  return {
    'format': 'daily_motion_training_export',
    'version': 1,
    'device': device,
    'synchronized': ?cloud,
  };
}

Future<void> eraseReviewedWorkout(
  WorkoutRepository repository,
  SyncCoordinator? coordinator,
  Json workout,
) async {
  final id = workout['aggregate_id'] as String;
  final sequence = workout['local_seq'] as int;
  if (await repository.eraseNeverSentWorkout(id, sequence)) return;
  final transport = coordinator?.transport;
  if (transport is! HttpSyncTransport) {
    throw const SyncFailure('authentication_required');
  }
  final base = await repository.workoutErasureBase(id, sequence);
  if (base == null) throw const SyncFailure('erasure_sync_required');
  final response = await transport.requestWorkoutErasure({
    'mutation_id': repository.newId(),
    'installation_id': base.installationId,
    'aggregate_type': 'workout_session',
    'aggregate_id': id,
    'expected_revision': base.revision,
    'expected_generation': base.generation,
    'occurred_at': repository.now().toUtc().toIso8601String(),
    'confirmation': 'delete_workout',
  });
  if (response.json['owner_id'] != repository.ownerId ||
      response.json['aggregate_id'] != id ||
      response.json['status'] != 'erased') {
    throw const SyncFailure('erasure_unverified');
  }
  try {
    await repository.installWorkoutErasure(id);
  } catch (_) {
    throw const SyncFailure('device_erasure_pending');
  }
  await coordinator!.synchronize(force: true);
}

String privacyFailure(Object error) {
  final code = switch (error) {
    SyncFailure(:final code) => code,
    AuthFailure(:final code) => code,
    PlatformException(:final code) => code,
    WorkoutValidation() => 'revision_conflict',
    _ => error.toString(),
  };
  return switch (code) {
    'authentication_required' ||
    'invalid_credentials' => 'Sign in online to continue.',
    'offline' || 'timeout' || 'connection_dropped' || 'network_unavailable' => 'The connection did not confirm this action. Reconnect and check before retrying.',
    'export_sync_required' =>
      'Training changed while the export was prepared. Sync and try again.',
    'erasure_sync_required' || 'generation_conflict' || 'revision_conflict' =>
      'Sync and review the current workout before trying again.',
    'export_capacity' || 'response_capacity' => 'The account export exceeds the download limit. A device-only export is still available.',
    'device_erasure_pending' =>
      'The server erased this workout. Sync again to clear this device.',
    'export_write_failed' || 'export_unavailable' =>
      'The file could not be saved. Retry and choose a writable location.',
    'wrong_owner' => 'The account changed. Open Privacy again.',
    'recent_otp_required' ||
    'invalid_or_expired_code' => 'Enter a new verification code to continue.',
    _ => 'This action could not be confirmed. Try again when the service is available.',
  };
}
