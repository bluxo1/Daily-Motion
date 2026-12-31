"""Contract 8 carries typed targets in routine templates and workout snapshots."""

from decimal import Decimal
from typing import Annotated, Any, Literal

from pydantic import Field, field_validator, model_validator

from daily_motion.contracts import (
    COMMAND_LIMIT,
    MAX_SETS_PER_EXERCISE,
    CreateSession,
    ErasedChange,
    ExerciseSnapshot,
    PlannedSet,
    Prescription,
    UtcInstant,
    WorkoutOperationEnvelope,
    canonical_json,
)
from daily_motion.measurement_contracts import (
    DistanceValue,
    DurationValue,
    MeasurementKind,
    ProjectedExercise6,
    ProjectedSet6,
)
from daily_motion.routine_contracts import RoutineExercise, RoutineSet
from daily_motion.superset_contracts import (
    AcceptedTemplate7,
    BootstrapManifest7,
    KeepLocalResolution7,
    LiveChange7,
    MeResponse7,
    PublishRoutineTemplate7,
    PullResponse7,
    PushRequest7,
    PushResponse7,
    ReplaceWorkoutStructure7,
    RootProjection7,
    RoutineOperation7,
    RoutinePrescription7,
    RoutineProjection7,
    SaveBothResolution7,
    SnapshotPage7,
    SupersetGroup,
    SyncOperation7,
    WorkoutResolution7,
    validate_members,
)


class MeasuredTargets(Prescription):
    duration: DurationValue | None = None
    distance: DistanceValue | None = None

    @model_validator(mode="after")
    def positive_targets(self) -> "MeasuredTargets":
        for target in (self.duration, self.distance):
            if target is not None and Decimal(target.value) <= 0:
                raise ValueError("Measured targets must be positive")
        return self

    def verify_kind(self, kind: MeasurementKind | None, *, required: bool) -> None:
        if (self.duration is not None and kind != "duration") or (
            self.distance is not None and kind != "distance"
        ):
            raise ValueError("Choose a target that matches the exercise measurement")
        if required and self.duration is None and self.distance is None:
            raise ValueError("Enter the primary target for each measured set")


class MeasuredTargetSet(PlannedSet):
    planned: MeasuredTargets


class MeasuredTargetExercise(ExerciseSnapshot):
    measurement_kind: MeasurementKind
    sets: Annotated[list[MeasuredTargetSet], Field(min_length=1, max_length=MAX_SETS_PER_EXERCISE)]  # type: ignore[assignment]

    @model_validator(mode="after")
    def matching_targets(self) -> "MeasuredTargetExercise":
        for item in self.sets:
            if item.planned.reps is not None:
                raise ValueError("A measured set has no planned repetitions")
            item.planned.verify_kind(self.measurement_kind, required=True)
        return self


class CreateRoutineSession8(CreateSession):
    exercises: Annotated[
        list[ExerciseSnapshot | MeasuredTargetExercise], Field(min_length=1, max_length=50)
    ]
    supersets: Annotated[list[SupersetGroup], Field(min_length=1, max_length=25)] | None = None

    @model_validator(mode="after")
    def group_members(self) -> "CreateRoutineSession8":
        if self.supersets is not None:
            validate_members(
                self.supersets, {exercise.session_exercise_id for exercise in self.exercises}
            )
        elif "supersets" in self.model_fields_set:
            raise ValueError("Omit supersets for an ungrouped workout")
        return self


class RoutineMeasuredTargets(MeasuredTargets):
    rest_seconds: Annotated[int, Field(strict=True, ge=0, le=3600)]


class RoutineMeasuredSet(RoutineSet):
    planned: RoutineMeasuredTargets  # type: ignore[assignment]


class RoutineMeasuredExercise(RoutineExercise):
    measurement_kind: MeasurementKind
    sets: Annotated[list[RoutineMeasuredSet], Field(min_length=1, max_length=MAX_SETS_PER_EXERCISE)]  # type: ignore[assignment]


class RoutinePrescription8(RoutinePrescription7):
    workout_model = CreateRoutineSession8
    exercises: Annotated[
        list[RoutineExercise | RoutineMeasuredExercise], Field(min_length=1, max_length=50)
    ]


class PublishRoutineTemplate8(PublishRoutineTemplate7):
    prescription: RoutinePrescription8


class RoutineOperation8(RoutineOperation7):
    template_model = PublishRoutineTemplate8
    payload: dict[str, Any] = Field(
        json_schema_extra={
            "x-command-schemas": dict.fromkeys(
                ("create_routine", "publish_template"), "PublishRoutineTemplate8"
            )
        }
    )


class CreateMeasuredSessionOperation(WorkoutOperationEnvelope):
    command: Literal["create_measured_session"]
    occurred_at: UtcInstant
    recorded_at: UtcInstant
    payload: dict[str, Any] = Field(
        json_schema_extra={
            "x-command-schemas": {"create_measured_session": "CreateRoutineSession8"}
        }
    )

    @model_validator(mode="after")
    def valid_workout(self) -> "CreateMeasuredSessionOperation":
        plan = CreateRoutineSession8.model_validate(self.payload)
        if self.expected_revision != 0 or not any(
            isinstance(exercise, MeasuredTargetExercise) for exercise in plan.exercises
        ):
            raise ValueError("A measured workout starts at revision zero with at least one target")
        if len(canonical_json(self.model_dump(mode="json")).encode()) > COMMAND_LIMIT:
            raise ValueError("Command exceeds the 256 KiB limit")
        return self


SyncOperation8 = Annotated[
    SyncOperation7 | RoutineOperation8 | CreateMeasuredSessionOperation,
    Field(union_mode="left_to_right"),
]


class PushRequest8(PushRequest7):
    schema_version: Literal[8]  # type: ignore[assignment]
    operations: Annotated[list[SyncOperation8], Field(min_length=1, max_length=50)]  # type: ignore[assignment]

    @field_validator("schema_version", mode="before")
    @classmethod
    def exact_version(cls, value: Any) -> Any:
        if type(value) is not int or value != 8:
            raise ValueError("Use integer contract version 8")
        return value


class MeResponse8(MeResponse7):
    schema_version: Literal[8] = 8  # type: ignore[assignment]


class PushResponse8(PushResponse7):
    schema_version: Literal[8] = 8  # type: ignore[assignment]


class LiveChange8(LiveChange7):
    operation: SyncOperation8  # type: ignore[assignment]


class PullResponse8(PullResponse7):
    schema_version: Literal[8] = 8  # type: ignore[assignment]
    changes: list[LiveChange8 | ErasedChange]  # type: ignore[assignment]


class ProjectedSet8(ProjectedSet6):
    planned: MeasuredTargets


class ProjectedExercise8(ProjectedExercise6):
    sets: Annotated[list[ProjectedSet8], Field(min_length=1, max_length=MAX_SETS_PER_EXERCISE)]  # type: ignore[assignment]

    @model_validator(mode="after")
    def matching_targets(self) -> "ProjectedExercise8":
        for item in self.sets:
            item.planned.verify_kind(self.measurement_kind, required=False)
        return self


class RootProjection8(RootProjection7):
    exercises: Annotated[list[ProjectedExercise8], Field(max_length=50)]  # type: ignore[assignment]


class AcceptedTemplate8(AcceptedTemplate7):
    prescription: RoutinePrescription8


class RoutineProjection8(RoutineProjection7):
    templates: Annotated[list[AcceptedTemplate8], Field(min_length=1)]  # type: ignore[assignment]


class SnapshotPage8(SnapshotPage7):
    roots: list[RootProjection8]  # type: ignore[assignment]
    routines: list[RoutineProjection8]  # type: ignore[assignment]


class BootstrapManifest8(BootstrapManifest7):
    schema_version: Literal[8] = 8  # type: ignore[assignment]


class KeepLocalResolution8(KeepLocalResolution7):
    local: RootProjection8


class SaveBothResolution8(SaveBothResolution7):
    local: RootProjection8


class ReplaceWorkoutStructure8(ReplaceWorkoutStructure7):
    local: RootProjection8


WorkoutResolution8 = Annotated[
    WorkoutResolution7 | KeepLocalResolution8 | SaveBothResolution8 | ReplaceWorkoutStructure8,
    Field(union_mode="left_to_right"),
]
