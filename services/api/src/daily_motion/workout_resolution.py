import hashlib
from datetime import UTC, datetime
from typing import Any
from uuid import UUID, uuid4

from fastapi import HTTPException
from sqlalchemy.orm import Session

from daily_motion.config import settings
from daily_motion.contracts import (
    COMMAND_LIMIT,
    CreateSession,
    KeepLocalResolution,
    LocalBranchResolution,
    SaveBothResolution,
    canonical_json,
)
from daily_motion.measurement_contracts import (
    ReplaceWorkoutStructure6,
    RootProjection6,
)
from daily_motion.models import Change, Receipt, RetiredId, Workout, WorkoutSet
from daily_motion.routine_measurement_contracts import (
    ReplaceWorkoutStructure8,
    RootProjection8,
    WorkoutResolution8,
)
from daily_motion.structural_resolution import insert_projection_copy, install_structural_branch
from daily_motion.superset_contracts import RootProjection7
from daily_motion.sync import (
    DomainError,
    insert_workout,
    next_transaction,
    owner_guard,
    projection,
    snapshot_contents,
    validate_record_conventions,
)
from daily_motion.workout_editing_contracts import (
    ReplaceWorkoutStructure,
    RootProjection5,
)


def _validate_branch(
    request: LocalBranchResolution,
    before: dict[str, Any],
    *,
    contract: int = 3,
    allow_order_gaps: bool = False,
) -> dict[str, Any]:
    local = request.local
    after = local.model_dump(mode="json")
    if (
        local.revision > request.expected_revision
        or (local.status == "active") != (local.ended_at is None)
        or any(after[key] != before[key] for key in ("name", "timezone", "started_at"))
    ):
        raise DomainError("invalid_resolution_branch")

    # Resolution replaces mutable workout state. Existing snapshot definitions
    # and child identities are immutable under the workout contracts.
    def prescription(branch: dict[str, Any]) -> list[dict[str, Any]]:
        return [
            {
                **exercise,
                "sets": [
                    {key: value for key, value in item.items() if key != "observation"}
                    for item in exercise["sets"]
                ],
            }
            for exercise in branch["exercises"]
        ]

    compared_after = after
    compared_before = before
    if contract >= 5:
        schema = (
            RootProjection8
            if contract >= 8
            else RootProjection7
            if contract == 7
            else RootProjection6
            if contract == 6
            else RootProjection5
        )
        compared_after = schema.model_validate(after).model_dump(mode="json")
        compared_before = schema.model_validate(before).model_dump(mode="json")
    if prescription(compared_after) != prescription(compared_before) or (
        compared_after.get("supersets") or []
    ) != (compared_before.get("supersets") or []):
        raise DomainError("invalid_resolution_branch")

    sequences: set[int] = set()
    attempted_or_corrected = False
    for exercise in local.exercises:
        definition = exercise.model_dump(mode="json", exclude={"sets"})
        for item in exercise.sets:
            observed = item.observation
            if observed is None:
                continue
            if (
                observed.set_id != item.set_id
                or observed.session_exercise_id != exercise.session_exercise_id
                or observed.completion_seq in sequences
            ):
                raise DomainError("invalid_resolution_branch")
            validate_record_conventions(observed, definition)
            sequences.add(observed.completion_seq)
            attempted_or_corrected |= (
                observed.execution_status != "skipped" or observed.correction_reason is not None
            )
    # Undo can leave a gap in the original logged order.
    if (not allow_order_gaps and sequences != set(range(1, len(sequences) + 1))) or (
        local.status == "completed" and not attempted_or_corrected
    ):
        raise DomainError("invalid_resolution_branch")
    return after


def _save_copy(
    db: Session, owner: UUID, request: SaveBothResolution, source: dict[str, Any]
) -> dict[str, Any]:
    branch = _validate_branch(request, source)
    branch["aggregate_id"] = str(request.copied_workout_id)
    branch["revision"] = 1
    plans = []
    observations = {}
    for exercise in branch["exercises"]:
        exercise_id = str(uuid4())
        exercise["session_exercise_id"] = exercise_id
        sets = []
        for item in exercise["sets"]:
            set_id = uuid4()
            item["set_id"] = str(set_id)
            observation = item["observation"]
            if observation is not None:
                observation.update(session_exercise_id=exercise_id, set_id=str(set_id))
                observations[set_id] = observation
            sets.append({key: value for key, value in item.items() if key != "observation"})
        plans.append(dict(exercise, sets=sets))

    plan = CreateSession.model_validate(
        {"name": branch["name"], "timezone": branch["timezone"], "exercises": plans}
    )
    workout = insert_workout(db, owner, request.copied_workout_id, plan, branch["started_at"])
    workout.status = branch["status"]
    workout.ended_at = branch["ended_at"]
    for set_id, observation in observations.items():
        entry = db.get(WorkoutSet, (owner, set_id))
        assert entry is not None
        entry.observation = observation
    return branch


def resolve(owner: UUID, request: WorkoutResolution8, *, contract: int = 3) -> dict[str, Any]:
    encoded = canonical_json(request.model_dump(mode="json")).encode()
    if len(encoded) > COMMAND_LIMIT:
        raise HTTPException(413, detail={"code": "command_capacity"})
    digest = hashlib.sha256(encoded).hexdigest()
    root = (
        request.local.aggregate_id
        if isinstance(request, (LocalBranchResolution, ReplaceWorkoutStructure))
        else request.aggregate_id
    )
    mutation = request.mutation_id
    base = {"aggregate_id": str(root), "mutation_id": str(mutation)}

    def rejected(code: str) -> dict[str, Any]:
        return {**base, "status": "rejected", "error": {"code": code, "retryable": False}}

    allow_order_gaps = contract >= 7 and settings().allows_v7_internal_writes(owner)
    with next_transaction(owner) as db:
        state = owner_guard(db, owner, contract=contract)
        if state.generation != request.expected_generation:
            return rejected("generation_conflict")
        receipt = db.get(Receipt, (owner, mutation))
        if receipt is not None:
            if receipt.digest != digest:
                return rejected("mutation_digest_mismatch")
            previous = receipt.acknowledgement
            return (
                dict(previous, status="duplicate") if previous["status"] == "accepted" else previous
            )
        workout = db.get(Workout, (owner, root))
        if workout is None or db.get(RetiredId, (owner, root)) is not None:
            result = rejected("not_found")
        elif workout.revision != request.expected_revision:
            result = {
                **base,
                "status": "conflict",
                "expected_revision": request.expected_revision,
                "current_revision": workout.revision,
                "error": {"code": "revision_conflict", "retryable": False},
            }
        else:
            before = projection(db, owner, workout)
            try:
                with db.begin_nested():
                    event_root = root
                    copied: dict[str, Any] = {}
                    event: dict[str, Any]
                    if isinstance(request, ReplaceWorkoutStructure):
                        install_structural_branch(
                            db, owner, workout, request, before, contract=contract
                        )
                        state.minimum_sync_contract = max(
                            state.minimum_sync_contract,
                            8
                            if isinstance(request, ReplaceWorkoutStructure8)
                            else 7
                            if getattr(request.local, "supersets", None)
                            else 6
                            if isinstance(request, ReplaceWorkoutStructure6)
                            and any(
                                exercise.measurement_kind is not None
                                for exercise in request.local.exercises
                            )
                            else 5,
                        )
                        # Snapshots carry both projections. The cutoff entry needs
                        # no copy of private workout data outside either root.
                        event = {"source_revision": request.expected_revision}
                        copied = {
                            "copied_workout_id": str(request.copied_workout_id),
                            "copied_revision": 1,
                        }
                    elif isinstance(request, SaveBothResolution):
                        after = (
                            insert_projection_copy(
                                db,
                                owner,
                                request.copied_workout_id,
                                _validate_branch(
                                    request,
                                    before,
                                    contract=contract,
                                    allow_order_gaps=allow_order_gaps,
                                ),
                            )
                            if contract >= 5
                            else _save_copy(db, owner, request, before)
                        )
                        event_root = request.copied_workout_id
                        event = {
                            "source_workout_id": str(root),
                            "source_revision": request.expected_revision,
                            "after": after,
                        }
                        copied = {"copied_workout_id": str(event_root), "copied_revision": 1}
                    else:
                        if isinstance(request, KeepLocalResolution):
                            after = _validate_branch(
                                request,
                                before,
                                contract=contract,
                                allow_order_gaps=allow_order_gaps,
                            )
                            workout.status = request.local.status
                            workout.ended_at = request.local.ended_at
                            for exercise in after["exercises"]:
                                for item in exercise["sets"]:
                                    entry = db.get(WorkoutSet, (owner, UUID(item["set_id"])))
                                    assert entry is not None
                                    entry.observation = item["observation"]
                        else:
                            after = dict(before)
                        workout.revision += 1
                        after["revision"] = workout.revision
                        event = {"before": before, "after": after}
                    db.flush()
                    # Reject before moving the cutoff if this account cannot
                    # produce a readable replacement snapshot.
                    snapshot_contents(db, owner, contract=state.minimum_sync_contract)
                    state.position += 1
                    state.minimum_position = state.position
                    accepted_at = datetime.now(UTC)
                    db.add(
                        Change(
                            owner_id=owner,
                            position=state.position,
                            session_id=event_root,
                            created_at=accepted_at,
                            body={
                                "resolution": request.command,
                                "mutation_id": str(mutation),
                                **event,
                            },
                        )
                    )
                    result = {
                        **base,
                        **copied,
                        "status": "accepted",
                        "accepted_revision": workout.revision,
                        "accepted_at": accepted_at.isoformat().replace("+00:00", "Z"),
                    }
            except DomainError as error:
                result = rejected(error.code)
        db.add(Receipt(owner_id=owner, mutation_id=mutation, digest=digest, acknowledgement=result))
        return result
