"""Version 6 adds measured observations without changing earlier workout contracts."""

from decimal import Decimal
from typing import Annotated, Any, Literal
from uuid import UUID

from pydantic import Field, field_validator, model_validator

from daily_motion.contracts import (
    COMMAND_LIMIT,
    MAX_SETS_PER_EXERCISE,
    NONBLANK_REASON,
    DecimalText,
    Effort,
    ErasedChange,
    ExerciseSnapshot,
    Load,
    Observation,
    ProjectedSet,
    StrictModel,
    UtcInstant,
    WorkoutOperationEnvelope,
    canonical_json,
)
from daily_motion.workout_editing_contracts import (
    BootstrapManifest5,
    KeepLocalResolution5,
    MeResponse5,
    ProjectedExercise5,
    PullResponse5,
    PushRequest5,
    PushResponse5,
    ReplaceWorkoutStructure,
    RootProjection5,
    SaveBothResolution5,
    SkipExercise,
    SnapshotPage5,
    SyncOperation5,
    WorkoutResolution5,
)

MeasurementKind = Literal["duration", "distance"]


class DurationValue(StrictModel):
    value: DecimalText
    unit: Literal["s", "min"]


class DistanceValue(StrictModel):
    value: DecimalText
    unit: Literal["m", "km"]


class MeasurementActual(StrictModel):
    load: Load | None
    duration: DurationValue | None = None
    distance: DistanceValue | None = None
    effort: Effort | None = None

    @model_validator(mode="after")
    def measurement_present(self) -> "MeasurementActual":
        if self.duration is None and self.distance is None:
            raise ValueError("Enter a duration or distance")
        return self


class RecordMeasurement(StrictModel):
    session_exercise_id: UUID
    set_id: UUID
    execution_status: Literal["completed", "partial", "failed", "skipped"]
    actual: MeasurementActual | None
    completion_seq: Annotated[int, Field(strict=True, ge=1)]
    order_source: Literal["logged"] = "logged"
    correction_reason: (
        Annotated[str, Field(min_length=1, max_length=240, pattern=NONBLANK_REASON)] | None
    ) = None

    @model_validator(mode="after")
    def valid_outcome(self) -> "RecordMeasurement":
        if self.execution_status == "skipped":
            if self.actual is not None:
                raise ValueError("Skipped sets have no actual observation")
        elif self.actual is None:
            raise ValueError("Performed/attempted sets require an observation")
        elif self.execution_status != "failed" and any(
            value is not None and Decimal(value.value) == 0
            for value in (self.actual.duration, self.actual.distance)
        ):
            raise ValueError("Zero measurements require an explicit failed attempt")
        return self


class MeasurementObservation(RecordMeasurement):
    occurred_at: UtcInstant
    recorded_at: UtcInstant


class MeasuredExerciseSnapshot(ExerciseSnapshot):
    measurement_kind: MeasurementKind

    @model_validator(mode="after")
    def no_planned_repetitions(self) -> "MeasuredExerciseSnapshot":
        if any(item.planned.reps is not None for item in self.sets):
            raise ValueError("A measured exercise has no planned repetitions")
        return self


class AddMeasuredExercise(StrictModel):
    exercise: MeasuredExerciseSnapshot


class SubstituteMeasuredExercise(SkipExercise):
    exercise: MeasuredExerciseSnapshot
    reason: Annotated[str, Field(min_length=1, max_length=240, pattern=NONBLANK_REASON)]


MEASURED_PAYLOADS: dict[str, type[StrictModel]] = {
    "add_measured_exercise": AddMeasuredExercise,
    "substitute_measured_exercise": SubstituteMeasuredExercise,
    "record_measurement": RecordMeasurement,
    "correct_measurement": RecordMeasurement,
}


class MeasuredWorkoutOperation(WorkoutOperationEnvelope):
    command: Literal[
        "add_measured_exercise",
        "substitute_measured_exercise",
        "record_measurement",
        "correct_measurement",
    ]
    occurred_at: UtcInstant
    recorded_at: UtcInstant
    payload: dict[str, Any] = Field(
        json_schema_extra={
            "x-command-schemas": {name: model.__name__ for name, model in MEASURED_PAYLOADS.items()}
        }
    )

    @model_validator(mode="after")
    def validate_measurement_command(self) -> "MeasuredWorkoutOperation":
        MEASURED_PAYLOADS[self.command].model_validate(self.payload)
        if self.expected_revision == 0:
            raise ValueError("Only creation expects revision zero")
        if self.command in ("record_measurement", "correct_measurement"):
            if (self.command == "correct_measurement") != (
                self.payload.get("correction_reason") is not None
            ):
                raise ValueError("Only corrections require a reason")
        if len(canonical_json(self.model_dump(mode="json")).encode()) > COMMAND_LIMIT:
            raise ValueError("Command exceeds the 256 KiB limit")
        return self


SyncOperation6 = SyncOperation5 | MeasuredWorkoutOperation


class PushRequest6(PushRequest5):
    schema_version: Literal[6]  # type: ignore[assignment]
    operations: Annotated[list[SyncOperation6], Field(min_length=1, max_length=50)]  # type: ignore[assignment]

    @field_validator("schema_version", mode="before")
    @classmethod
    def exact_version(cls, value: Any) -> Any:
        if type(value) is not int or value != 6:
            raise ValueError("Use integer contract version 6")
        return value


class MeResponse6(MeResponse5):
    schema_version: Literal[6] = 6  # type: ignore[assignment]


class PushResponse6(PushResponse5):
    schema_version: Literal[6] = 6  # type: ignore[assignment]


class LiveChange6(StrictModel):
    position: Annotated[int, Field(strict=True, ge=1)]
    operation: SyncOperation6
    revision: Annotated[int, Field(strict=True, ge=1)]


class PullResponse6(PullResponse5):
    schema_version: Literal[6] = 6  # type: ignore[assignment]
    changes: list[LiveChange6 | ErasedChange]  # type: ignore[assignment]


class ProjectedSet6(ProjectedSet):
    observation: Observation | MeasurementObservation | None  # type: ignore[assignment]


class ProjectedExercise6(ProjectedExercise5):
    measurement_kind: MeasurementKind | None = None
    sets: Annotated[list[ProjectedSet6], Field(min_length=1, max_length=MAX_SETS_PER_EXERCISE)]  # type: ignore[assignment]

    @model_validator(mode="after")
    def consistent_measurement_kind(self) -> "ProjectedExercise6":
        for item in self.sets:
            if self.measurement_kind is not None and item.planned.reps is not None:
                raise ValueError("A measured exercise has no planned repetitions")
            observation = item.observation
            if observation is None or observation.actual is None:
                continue
            if self.measurement_kind is None:
                if isinstance(observation, MeasurementObservation):
                    raise ValueError("A repetition exercise requires a repetition observation")
                continue
            if not isinstance(observation, MeasurementObservation):
                raise ValueError("A measured exercise requires a measurement observation")
            actual = observation.actual
            assert actual is not None
            if self.measurement_kind == "duration" and (
                actual.duration is None or actual.distance is not None
            ):
                raise ValueError("A duration exercise only records time")
            if self.measurement_kind == "distance" and actual.distance is None:
                raise ValueError("A distance exercise requires distance")
        return self


class RootProjection6(RootProjection5):
    exercises: Annotated[list[ProjectedExercise6], Field(max_length=50)]  # type: ignore[assignment]


class SnapshotPage6(SnapshotPage5):
    roots: list[RootProjection6]  # type: ignore[assignment]


class BootstrapManifest6(BootstrapManifest5):
    schema_version: Literal[6] = 6  # type: ignore[assignment]


class KeepLocalResolution6(KeepLocalResolution5):
    local: RootProjection6


class SaveBothResolution6(SaveBothResolution5):
    local: RootProjection6


class ReplaceWorkoutStructure6(ReplaceWorkoutStructure):
    local: RootProjection6


WorkoutResolution6 = Annotated[
    WorkoutResolution5 | KeepLocalResolution6 | SaveBothResolution6 | ReplaceWorkoutStructure6,
    Field(union_mode="left_to_right"),
]
