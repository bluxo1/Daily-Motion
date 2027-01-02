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
  final bool routineDeletion;

  const BuildFeatures({
    required bool release,
    required bool showcase,
    bool routinesRequested = false,
    bool structuralRequested = false,
    bool measurementsRequested = false,
    bool supersetsRequested = false,
    bool measuredRoutinesRequested = false,
    bool routineDeletionRequested = false,
  }) : routines =
           !release &&
           (showcase ||
               routinesRequested ||
               measuredRoutinesRequested ||
               routineDeletionRequested),
       structuralWorkouts =
           !release &&
           (showcase ||
               structuralRequested ||
               measuredRoutinesRequested ||
               routineDeletionRequested),
       measuredWorkouts =
           !release &&
           (showcase ||
               measurementsRequested ||
               measuredRoutinesRequested ||
               routineDeletionRequested),
       supersets =
           !release &&
           (showcase ||
               supersetsRequested ||
               measuredRoutinesRequested ||
               routineDeletionRequested),
       measuredRoutines =
           !release && (measuredRoutinesRequested || routineDeletionRequested),
       routineDeletion = !release && routineDeletionRequested;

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
    routineDeletionEnabled: routineDeletion,
  );
}

const buildFeatures = BuildFeatures(
  release: bool.fromEnvironment('dart.vm.product'),
  showcase: showcaseBuild,
  routinesRequested: localRoutinesRequested,
  structuralRequested: bool.fromEnvironment('DM_STRUCTURAL_WORKOUT_SYNC'),
  measurementsRequested: bool.fromEnvironment('DM_MEASURED_WORKOUT_SYNC'),
  supersetsRequested: bool.fromEnvironment('DM_SUPERSET_SYNC'),
  routineDeletionRequested: bool.fromEnvironment('DM_ROUTINE_DELETION'),
  measuredRoutinesRequested: bool.fromEnvironment(
    'DM_MEASURED_ROUTINE_TARGETS',
  ),
);
