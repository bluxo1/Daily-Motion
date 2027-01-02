"""Contract 9 adds an owner-scoped routine retirement command."""

from typing import Annotated, Any, Literal
from uuid import UUID

from pydantic import Field, field_validator, model_validator

from daily_motion.contracts import EmptyPayload, Operation
from daily_motion.routine_contracts import RoutineOperation
from daily_motion.routine_measurement_contracts import (
    BootstrapManifest8,
    MeResponse8,
    PullResponse8,
    PushRequest8,
    PushResponse8,
    SnapshotPage8,
    SyncOperation8,
)


class DeleteRoutineOperation(RoutineOperation):
    expected_generation: UUID
    command: Literal["delete_routine"]  # type: ignore[assignment]
    payload: dict[str, Any] = Field(
        json_schema_extra={"x-command-schemas": {"delete_routine": "EmptyPayload"}}
    )

    @model_validator(mode="after")
    def valid_template(self) -> "DeleteRoutineOperation":
        EmptyPayload.model_validate(self.payload)
        if self.expected_revision == 0:
            raise ValueError("Routine deletion requires an accepted revision")
        Operation.utc_instant(self.occurred_at)
        Operation.utc_instant(self.recorded_at)
        return self


SyncOperation9 = Annotated[
    SyncOperation8 | DeleteRoutineOperation, Field(union_mode="left_to_right")
]


class PushRequest9(PushRequest8):
    schema_version: Literal[9]  # type: ignore[assignment]
    operations: Annotated[list[SyncOperation9], Field(min_length=1, max_length=50)]

    @field_validator("schema_version", mode="before")
    @classmethod
    def exact_version(cls, value: Any) -> Any:
        if type(value) is not int or value != 9:
            raise ValueError("Use integer contract version 9")
        return value


class MeResponse9(MeResponse8):
    schema_version: Literal[9] = 9  # type: ignore[assignment]


class PushResponse9(PushResponse8):
    schema_version: Literal[9] = 9  # type: ignore[assignment]


class PullResponse9(PullResponse8):
    schema_version: Literal[9] = 9  # type: ignore[assignment]


class SnapshotPage9(SnapshotPage8):
    retired_routine_roots: list[UUID]


class BootstrapManifest9(BootstrapManifest8):
    schema_version: Literal[9] = 9  # type: ignore[assignment]
