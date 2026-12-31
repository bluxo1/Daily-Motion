"""Owner-authorized live portability and erasure for the dedicated showcase."""

from collections.abc import Iterable
from datetime import UTC, datetime
from typing import Annotated, Any, Literal
from uuid import UUID

from fastapi import HTTPException
from pydantic import BaseModel, ConfigDict, Field
from sqlalchemy import delete, select, text

from daily_motion import privacy_ledger
from daily_motion.config import settings
from daily_motion.contracts import Operation, UtcInstant, WorkoutOperationEnvelope, canonical_json
from daily_motion.db import CURRENT_SYNC_CONTRACT
from daily_motion.models import (
    AccountRetirement,
    Change,
    ObservationRevision,
    OwnerState,
    Profile,
    Receipt,
    RetiredId,
    Routine,
    Snapshot,
    TrainingPreferences,
    Workout,
    WorkoutEditingOwner,
    WorkoutNote,
)
from daily_motion.routines import routine_projections
from daily_motion.sync import accept, next_transaction, owner_guard, projection

EXPORT_LIMIT = 8 * 1024 * 1024


class WorkoutErasureRequest(WorkoutOperationEnvelope):
    expected_revision: Annotated[int, Field(strict=True, ge=1)]
    expected_generation: UUID
    occurred_at: UtcInstant
    confirmation: Literal["delete_workout"]


class WorkoutErasureResult(BaseModel):
    schema_version: Literal[7] = 7
    owner_id: UUID
    aggregate_id: UUID
    status: Literal["erased"] = "erased"


def erase_workout(owner: UUID, request: WorkoutErasureRequest) -> WorkoutErasureResult:
    operation = Operation(
        **request.model_dump(exclude={"confirmation", "expected_generation"}),
        command="delete_session",
        payload={},
        recorded_at=request.occurred_at,
    )
    result = accept(
        owner, operation, CURRENT_SYNC_CONTRACT, expected_generation=request.expected_generation
    )
    if (
        result["status"] not in {"accepted", "duplicate"}
        and result.get("error", {}).get("code") != "retired_id"
    ):
        raise HTTPException(
            409, detail={"code": result.get("error", {}).get("code", "erasure_failed")}
        )
    return WorkoutErasureResult(owner_id=owner, aggregate_id=request.aggregate_id)


class AccountErasureRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")
    confirmation: Literal["delete_account"]


class AccountErasureResult(BaseModel):
    schema_version: Literal[7] = 7
    owner_id: UUID
    status: Literal["training_erased"] = "training_erased"
    provider_identity: Literal["operator_pending"] = "operator_pending"


class AccountExport(BaseModel):
    schema_version: Literal[7] = 7
    owner_id: UUID
    generation: UUID
    erasure_epoch: int
    exported_at: UtcInstant
    source: Literal["synchronized"] = "synchronized"
    profile: dict[str, Any] | None
    preferences: dict[str, Any] | None
    workouts: list[dict[str, Any]]
    observations: list[dict[str, Any]]
    routines: list[dict[str, Any]]
    private_notes: list[dict[str, Any]]


def require_showcase() -> None:
    if settings().environment != "showcase":
        raise HTTPException(404, detail={"code": "privacy_unavailable"})


def export_account(owner: UUID) -> bytes:
    with next_transaction(owner) as db:
        state = owner_guard(db, owner, CURRENT_SYNC_CONTRACT)
        profile = db.get(Profile, owner)
        prefs = db.get(TrainingPreferences, owner)
        document: dict[str, Any] = {
            "schema_version": 7,
            "owner_id": str(owner),
            "generation": str(state.generation),
            "erasure_epoch": state.erasure_epoch,
            "exported_at": datetime.now(UTC).isoformat().replace("+00:00", "Z"),
            "source": "synchronized",
            "profile": {"unit": profile.unit} if profile else None,
            "preferences": (
                {
                    "unit": prefs.unit,
                    "focus": prefs.focus,
                    "effort_scale": prefs.effort_scale,
                    "setup": prefs.setup,
                    "revision": prefs.revision,
                }
                if prefs
                else None
            ),
        }
        size = len(canonical_json(document).encode()) + 128

        def collect(rows: Iterable[dict[str, Any]]) -> list[dict[str, Any]]:
            nonlocal size
            collected = []
            for row in rows:
                size += len(canonical_json(row).encode()) + 1
                if size > EXPORT_LIMIT:
                    raise HTTPException(413, detail={"code": "export_capacity"})
                collected.append(row)
            return collected

        document["workouts"] = collect(
            projection(db, owner, row)
            for row in db.scalars(
                select(Workout).where(Workout.owner_id == owner).order_by(Workout.id)
            )
        )
        document["observations"] = collect(
            {
                "session_id": str(row.session_id),
                "set_id": str(row.set_id),
                "revision": row.revision,
                "generation": str(row.generation),
                "payload": row.payload,
            }
            for row in db.scalars(
                select(ObservationRevision)
                .where(ObservationRevision.owner_id == owner)
                .order_by(ObservationRevision.session_id, ObservationRevision.revision)
                .execution_options(yield_per=32)
            )
        )
        document["routines"] = collect(
            template
            for row in db.scalars(
                select(Routine).where(Routine.owner_id == owner).order_by(Routine.id)
            )
            for template in routine_projections(db, owner, row)
        )
        document["private_notes"] = collect(
            {"session_id": str(row.session_id), "body": row.body, "revision": row.revision}
            for row in db.scalars(
                select(WorkoutNote)
                .where(WorkoutNote.owner_id == owner, WorkoutNote.body.is_not(None))
                .order_by(WorkoutNote.session_id)
                .execution_options(yield_per=32)
            )
        )
        return canonical_json(document).encode()


def erase_account(owner: UUID) -> AccountErasureResult:
    with next_transaction(owner) as db:
        db.execute(
            text("SELECT pg_advisory_xact_lock(hashtextextended(:owner,0))"), {"owner": str(owner)}
        )
        state = db.get(OwnerState, owner, with_for_update=True)
        if (
            state is not None
            and state.status == "deleting"
            and db.get(AccountRetirement, owner) is not None
        ):
            privacy_ledger.verify(db, owner, state.erasure_epoch, retired=True)
            return AccountErasureResult(owner_id=owner)
        state = owner_guard(db, owner, CURRENT_SYNC_CONTRACT)
        state.status = "deleting"
        state.erasure_epoch += 1
        state.position = 0
        state.minimum_position = 0
        db.add(AccountRetirement(owner_id=owner, retired_at=datetime.now(UTC)))
        for table in (
            ObservationRevision,
            Workout,
            Routine,
            Snapshot,
            Change,
            Receipt,
            WorkoutEditingOwner,
            RetiredId,
            TrainingPreferences,
            Profile,
        ):
            db.execute(delete(table).where(table.owner_id == owner))
        db.flush()
        privacy_ledger.advance(db, owner, state.erasure_epoch, retired=True)
        return AccountErasureResult(owner_id=owner)
