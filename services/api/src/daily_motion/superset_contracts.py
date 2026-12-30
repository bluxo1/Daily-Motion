"""Contract 7 adds ordered superset prescriptions to templates and sessions."""

from typing import Annotated, Any, Literal
from uuid import UUID

from pydantic import Field, field_validator, model_validator

from daily_motion.contracts import (
    COMMAND_LIMIT,
    CreateSession,
    ErasedChange,
    StrictModel,
    UtcInstant,
    WorkoutOperationEnvelope,
    canonical_json,
)
from daily_motion.measurement_contracts import (
    BootstrapManifest6,
    KeepLocalResolution6,
    LiveChange6,
    MeResponse6,
    PullResponse6,
    PushRequest6,
    PushResponse6,
    ReplaceWorkoutStructure6,
    RootProjection6,
    SaveBothResolution6,
    SnapshotPage6,
    SyncOperation6,
    WorkoutResolution6,
)
from daily_motion.routine_contracts import (
    AcceptedTemplate,
    PlanningUuid,
    PublishRoutineTemplate,
    RoutineOperation,
    RoutinePrescription,
    RoutineProjection,
)


class SupersetGroup(StrictModel):
    exercise_ids: Annotated[list[PlanningUuid], Field(min_length=2, max_length=50)]
    rest_seconds: Annotated[int, Field(strict=True, ge=0, le=3600)]


def validate_members(groups: list[SupersetGroup], exercises: set[UUID]) -> None:
    members = [member for group in groups for member in group.exercise_ids]
    if len(set(members)) != len(members) or not set(members) <= exercises:
        raise ValueError("Superset members must be distinct exercises in this prescription")


class SetSupersets(StrictModel):
    supersets: Annotated[list[SupersetGroup], Field(max_length=25)]


class CreateGroupedSession(CreateSession):
    supersets: Annotated[list[SupersetGroup], Field(min_length=1, max_length=25)]

    @model_validator(mode="after")
    def group_members(self) -> "CreateGroupedSession":
        validate_members(
            self.supersets, {exercise.session_exercise_id for exercise in self.exercises}
        )
        return self


class RoutinePrescription7(RoutinePrescription):
    supersets: Annotated[list[SupersetGroup], Field(min_length=1, max_length=25)] | None = None

    @model_validator(mode="after")
    def group_members(self) -> "RoutinePrescription7":
        if self.supersets is not None:
            validate_members(
                self.supersets, {exercise.session_exercise_id for exercise in self.exercises}
            )
        elif "supersets" in self.model_fields_set:
            raise ValueError("Omit supersets for an ungrouped routine")
        return self


class PublishRoutineTemplate7(PublishRoutineTemplate):
    prescription: RoutinePrescription7


class RoutineOperation7(RoutineOperation):
    template_model = PublishRoutineTemplate7
    payload: dict[str, Any] = Field(
        json_schema_extra={
            "x-command-schemas": dict.fromkeys(
                ("create_routine", "publish_template"), "PublishRoutineTemplate7"
            )
        }
    )


class UndoRecordedSet(StrictModel):
    session_exercise_id: UUID
    set_id: UUID


V7_WORKOUT_PAYLOADS: dict[str, type[StrictModel]] = {
    "create_grouped_session": CreateGroupedSession,
    "set_supersets": SetSupersets,
    "undo_recorded_set": UndoRecordedSet,
}


class SupersetWorkoutOperation(WorkoutOperationEnvelope):
    command: Literal["create_grouped_session", "set_supersets", "undo_recorded_set"]
    occurred_at: UtcInstant
    recorded_at: UtcInstant
    payload: dict[str, Any] = Field(
        json_schema_extra={
            "x-command-schemas": {
                name: model.__name__ for name, model in V7_WORKOUT_PAYLOADS.items()
            }
        }
    )

    @model_validator(mode="after")
    def valid_workout_command(self) -> "SupersetWorkoutOperation":
        V7_WORKOUT_PAYLOADS[self.command].model_validate(self.payload)
        if (self.expected_revision == 0) != (self.command == "create_grouped_session"):
            raise ValueError("Only creation expects revision zero")
        if len(canonical_json(self.model_dump(mode="json")).encode()) > COMMAND_LIMIT:
            raise ValueError("Command exceeds the 256 KiB limit")
        return self


SyncOperation7 = Annotated[
    SyncOperation6 | RoutineOperation7 | SupersetWorkoutOperation, Field(union_mode="left_to_right")
]


class PushRequest7(PushRequest6):
    schema_version: Literal[7]  # type: ignore[assignment]
    operations: Annotated[list[SyncOperation7], Field(min_length=1, max_length=50)]  # type: ignore[assignment]

    @field_validator("schema_version", mode="before")
    @classmethod
    def exact_version(cls, value: Any) -> Any:
        if type(value) is not int or value != 7:
            raise ValueError("Use integer contract version 7")
        return value


class MeResponse7(MeResponse6):
    schema_version: Literal[7] = 7  # type: ignore[assignment]


class PushResponse7(PushResponse6):
    schema_version: Literal[7] = 7  # type: ignore[assignment]


class LiveChange7(LiveChange6):
    operation: SyncOperation7  # type: ignore[assignment]


class PullResponse7(PullResponse6):
    schema_version: Literal[7] = 7  # type: ignore[assignment]
    changes: list[LiveChange7 | ErasedChange]  # type: ignore[assignment]


class RootProjection7(RootProjection6):
    supersets: Annotated[list[SupersetGroup], Field(max_length=25)] | None = None

    @model_validator(mode="after")
    def group_members(self) -> "RootProjection7":
        if self.supersets is not None:
            validate_members(
                self.supersets, {exercise.session_exercise_id for exercise in self.exercises}
            )
        return self


class AcceptedTemplate7(AcceptedTemplate):
    prescription: RoutinePrescription7


class RoutineProjection7(RoutineProjection):
    templates: Annotated[list[AcceptedTemplate7], Field(min_length=1)]  # type: ignore[assignment]


class SnapshotPage7(SnapshotPage6):
    roots: list[RootProjection7]  # type: ignore[assignment]
    routines: list[RoutineProjection7]  # type: ignore[assignment]


class BootstrapManifest7(BootstrapManifest6):
    schema_version: Literal[7] = 7  # type: ignore[assignment]


class KeepLocalResolution7(KeepLocalResolution6):
    local: RootProjection7


class SaveBothResolution7(SaveBothResolution6):
    local: RootProjection7


class ReplaceWorkoutStructure7(ReplaceWorkoutStructure6):
    local: RootProjection7


WorkoutResolution7 = Annotated[
    WorkoutResolution6 | KeepLocalResolution7 | SaveBothResolution7 | ReplaceWorkoutStructure7,
    Field(union_mode="left_to_right"),
]
