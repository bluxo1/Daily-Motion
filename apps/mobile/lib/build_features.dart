import 'sync/transport.dart';

const buildEnvironment = String.fromEnvironment(
  'DM_ENVIRONMENT',
  defaultValue: 'production',
);
const showcaseBuild = buildEnvironment == 'showcase';
const localRoutinesRequested =
    showcaseBuild || bool.fromEnvironment('DM_LOCAL_ROUTINES');

class BuildFeatures {
  final bool routines;
  final bool structuralWorkouts;
  final bool measuredWorkouts;
  final bool supersets;

  const BuildFeatures({
    required bool release,
    required bool showcase,
    bool routinesRequested = false,
    bool structuralRequested = false,
    bool measurementsRequested = false,
    bool supersetsRequested = false,
  }) : routines = !release && (showcase || routinesRequested),
       structuralWorkouts = !release && (showcase || structuralRequested),
       measuredWorkouts = !release && (showcase || measurementsRequested),
       supersets = !release && (showcase || supersetsRequested);

  HttpSyncTransport connect(
    Uri api,
    Future<String?> Function() token, {
    required bool allowLoopbackHttp,
  }) => HttpSyncTransport(
    api,
    token,
    allowLoopbackHttp: allowLoopbackHttp,
    routineSyncEnabled: routines,
    structuralWorkoutSyncEnabled: structuralWorkouts,
    measuredWorkoutSyncEnabled: measuredWorkouts,
    supersetSyncEnabled: supersets,
  );
}

const buildFeatures = BuildFeatures(
  release: bool.fromEnvironment('dart.vm.product'),
  showcase: showcaseBuild,
  routinesRequested: localRoutinesRequested,
  structuralRequested: bool.fromEnvironment('DM_STRUCTURAL_WORKOUT_SYNC'),
  measurementsRequested: bool.fromEnvironment('DM_MEASURED_WORKOUT_SYNC'),
  supersetsRequested: bool.fromEnvironment('DM_SUPERSET_SYNC'),
);
