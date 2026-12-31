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
  final bool measuredRoutines;

  const BuildFeatures({
    required bool release,
    required bool showcase,
    bool routinesRequested = false,
    bool structuralRequested = false,
    bool measurementsRequested = false,
    bool supersetsRequested = false,
    bool measuredRoutinesRequested = false,
  }) : routines =
           !release &&
           (showcase || routinesRequested || measuredRoutinesRequested),
       structuralWorkouts =
           !release &&
           (showcase || structuralRequested || measuredRoutinesRequested),
       measuredWorkouts =
           !release &&
           (showcase || measurementsRequested || measuredRoutinesRequested),
       supersets =
           !release &&
           (showcase || supersetsRequested || measuredRoutinesRequested),
       measuredRoutines = !release && measuredRoutinesRequested;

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
    measuredRoutineSyncEnabled: measuredRoutines,
  );
}

const buildFeatures = BuildFeatures(
  release: bool.fromEnvironment('dart.vm.product'),
  showcase: showcaseBuild,
  routinesRequested: localRoutinesRequested,
  structuralRequested: bool.fromEnvironment('DM_STRUCTURAL_WORKOUT_SYNC'),
  measurementsRequested: bool.fromEnvironment('DM_MEASURED_WORKOUT_SYNC'),
  supersetsRequested: bool.fromEnvironment('DM_SUPERSET_SYNC'),
  measuredRoutinesRequested: bool.fromEnvironment(
    'DM_MEASURED_ROUTINE_TARGETS',
  ),
);
