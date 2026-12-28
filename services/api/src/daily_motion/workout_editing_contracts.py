"""Workout editing wire types, isolated from closed v1/v3 readers."""

from typing import Annotated, Any, Literal
from uuid import UUID

from pydantic import Field, field_validator, model_validator

from daily_motion.contracts import (
    BATCH_LIMIT,
    COMMAND_LIMIT,
    NONBLANK_REASON,
    CreateSession,
    ErasedChange,
    ExerciseSnapshot,
    KeepLocalResolution,
    Operation,
    PlannedSet,
    ProjectedExercise,
    RootProjection,
    SaveBothResolution,
    StrictModel,
    UtcInstant,
    WorkoutOperationEnvelope,
    WorkoutResolution,
    WorkoutResolutionBase,
    canonical_json,
)
from daily_motion.routine_contracts import (
    BootstrapManifest3,
    MeResponse3,
    PullResponse3,
    PushResponse3,
    RoutineOperation,
    SnapshotPage3,
)


class CreateEmptySession(CreateSession):
    exercises: Annotated[list[ExerciseSnapshot], Field(max_length=0)]


class AddExercise(StrictModel):
    exercise: ExerciseSnapshot


class AddSet(StrictModel):
    exercise_id: UUID
    set: PlannedSet


class ReorderExercises(StrictModel):
    exercise_ids: Annotated[list[UUID], Field(min_length=2, max_length=50)]


class SkipExercise(StrictModel):
    exercise_id: UUID


class SubstituteExercise(SkipExercise):
    exercise: ExerciseSnapshot
    reason: Annotated[str, Field(min_length=1, max_length=240, pattern=NONBLANK_REASON)]


EDIT_PAYLOADS: dict[str, type[StrictModel]] = {
    "create_empty_session": CreateEmptySession,
    "add_exercise": AddExercise,
    "add_set": AddSet,
    "reorder_exercises": ReorderExercises,
    "skip_exercise": SkipExercise,
    "substitute_exercise": SubstituteExercise,
}


class EditWorkoutOperation(WorkoutOperationEnvelope):
    command: Literal[
        "create_empty_session",
        "add_exercise",
        "add_set",
        "reorder_exercises",
        "skip_exercise",
        "substitute_exercise",
    ]
    occurred_at: UtcInstant
    recorded_at: UtcInstant
    payload: dict[str, Any] = Field(
        json_schema_extra={
            "x-command-schemas": {key: value.__name__ for key, value in EDIT_PAYLOADS.items()}
        }
    )

    @model_validator(mode="after")
    def validate_edit(self) -> "EditWorkoutOperation":
        EDIT_PAYLOADS[self.command].model_validate(self.payload)
        if (self.command == "create_empty_session") != (self.expected_revision == 0):
            raise ValueError("Only creation expects revision zero")
        if len(canonical_json(self.model_dump(mode="json")).encode()) > COMMAND_LIMIT:
            raise ValueError("Command exceeds the 256 KiB limit")
        return self


SyncOperation5 = Operation | RoutineOperation | EditWorkoutOperation


class PushRequest5(StrictModel):
    schema_version: Literal[5]
    operations: Annotated[list[SyncOperation5], Field(min_length=1, max_length=50)]

    @field_validator("schema_version", mode="before")
    @classmethod
    def exact_version(cls, value: Any) -> Any:
        if type(value) is not int or value != 5:
            raise ValueError("Use integer contract version 5")
        return value

    @model_validator(mode="after")
    def independent_heads(self) -> "PushRequest5":
        if len({op.aggregate_id for op in self.operations}) != len(self.operations):
            raise ValueError("Send at most one head per aggregate")
        if len({op.mutation_id for op in self.operations}) != len(self.operations):
            raise ValueError("Mutation identities must be distinct")
        if len(canonical_json(self.model_dump(mode="json")).encode()) > BATCH_LIMIT:
            raise ValueError("Batch exceeds the 1 MiB limit")
        return self


class MeResponse5(MeResponse3):
    schema_version: Literal[5] = 5  # type: ignore[assignment]


class PushResponse5(PushResponse3):
    schema_version: Literal[5] = 5  # type: ignore[assignment]


class LiveChange5(StrictModel):
    position: Annotated[int, Field(strict=True, ge=1)]
    operation: SyncOperation5
    revision: Annotated[int, Field(strict=True, ge=1)]


class PullResponse5(PullResponse3):
    schema_version: Literal[5] = 5  # type: ignore[assignment]
    changes: list[LiveChange5 | ErasedChange]  # type: ignore[assignment]


class ProjectedExercise5(ProjectedExercise):
    skipped: Literal[True] | None = None
    replaces_exercise_id: UUID | None = None
    substitution_reason: (
        Annotated[str, Field(min_length=1, max_length=240, pattern=NONBLANK_REASON)] | None
    ) = None


class RootProjection5(RootProjection):
    exercises: Annotated[list[ProjectedExercise5], Field(max_length=50)]  # type: ignore[assignment]


class SnapshotPage5(SnapshotPage3):
    roots: list[RootProjection5]  # type: ignore[assignment]


class BootstrapManifest5(BootstrapManifest3):
    schema_version: Literal[5] = 5  # type: ignore[assignment]


class ReplaceWorkoutStructure(WorkoutResolutionBase):
    command: Literal["keep_local_with_backup"]
    confirmed: Literal[True]
    copied_workout_id: UUID
    local: RootProjection5

    @field_validator("confirmed", mode="before")
    @classmethod
    def require_confirmation(cls, value: Any) -> Any:
        if value is not True:
            raise ValueError("Replacing a workout structure requires explicit confirmation")
        return value


class KeepLocalResolution5(KeepLocalResolution):
    local: RootProjection5


class SaveBothResolution5(SaveBothResolution):
    local: RootProjection5


# Try the original schema first so an unchanged frozen request retains
# the same normalized digest and receipt when transported over v5.
WorkoutResolution5 = Annotated[
    WorkoutResolution | KeepLocalResolution5 | SaveBothResolution5 | ReplaceWorkoutStructure,
    Field(union_mode="left_to_right"),
]
