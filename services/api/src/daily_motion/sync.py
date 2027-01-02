import base64
import hashlib
import hmac
import json
from contextlib import contextmanager
from datetime import UTC, datetime, timedelta
from typing import Any
from uuid import UUID, uuid4

from fastapi import HTTPException
from sqlalchemy import delete, select
from sqlalchemy.orm import Session

from daily_motion import privacy_ledger
from daily_motion.config import settings
from daily_motion.contracts import (
    MAX_SETS_PER_EXERCISE,
    PAGE_LIMIT,
    SNAPSHOT_LIMIT,
    CreateSession,
    ExerciseSnapshot,
    Operation,
    PlannedSet,
    RecordSet,
    canonical_json,
)
from daily_motion.db import CURRENT_SYNC_CONTRACT, tenant_transaction
from daily_motion.measurement_contracts import (
    AddMeasuredExercise,
    MeasuredWorkoutOperation,
    RecordMeasurement,
    SubstituteMeasuredExercise,
)
from daily_motion.models import (
    AccountRetirement,
    Change,
    Exercise,
    ObservationRevision,
    OwnerState,
    Receipt,
    RetiredId,
    Routine,
    RoutineTemplate,
    Snapshot,
    Workout,
    WorkoutSet,
)
from daily_motion.routine_contracts import RoutineOperation
from daily_motion.routine_deletion_contracts import DeleteRoutineOperation, SyncOperation9
from daily_motion.routine_measurement_contracts import (
    CreateMeasuredSessionOperation,
    CreateRoutineSession8,
    RoutineOperation8,
)
from daily_motion.superset_contracts import (
    CreateGroupedSession,
    RoutineOperation7,
    SetSupersets,
    SupersetWorkoutOperation,
    UndoRecordedSet,
    validate_members,
)
from daily_motion.workout_editing_contracts import (
    AddExercise,
    AddSet,
    CreateEmptySession,
    EditWorkoutOperation,
    ReorderExercises,
    SkipExercise,
    SubstituteExercise,
)


class DomainError(Exception):
    def __init__(self, code: str) -> None:
        self.code = code


def owner_guard(db: Session, owner: UUID, contract: int = 1) -> OwnerState:
    state = db.scalar(select(OwnerState).where(OwnerState.owner_id == owner).with_for_update())
    if state is None:
        privacy_ledger.verify(db, owner, 0)
        raise HTTPException(
            403,
            detail={
                "code": "account_inactive"
                if db.get(AccountRetirement, owner) is not None
                else "account_not_initialized",
                "owner_id": str(owner),
                "schema_version": 1,
            },
        )
    privacy_ledger.verify(db, owner, state.erasure_epoch, retired=state.status == "deleting")
    if state.status != "active":
        raise HTTPException(
            403, detail={"code": "account_inactive", "owner_id": str(owner), "schema_version": 1}
        )
    require_sync_contract(state, contract)
    return state


def require_sync_contract(state: OwnerState, contract: int) -> None:
    if contract not in (1, 3, 5, 6, 7, 8, 9) or contract < state.minimum_sync_contract:
        raise HTTPException(426, detail={"code": "upgrade_required"})


def _token(value: dict[str, Any]) -> str:
    secret = settings().sync_signing_key
    if len(secret) < 32:
        raise HTTPException(503, detail={"code": "sync_not_configured"})
    data = base64.urlsafe_b64encode(canonical_json(value).encode()).decode().rstrip("=")
    signature = hmac.new(secret.encode(), data.encode(), hashlib.sha256).hexdigest()
    return data + "." + signature


def _untoken(token: str, owner: UUID, kind: str) -> dict[str, Any]:
    try:
        data, signature = token.split(".")
        secret = settings().sync_signing_key
        if len(secret) < 32:
            raise ValueError()
        expected = hmac.new(secret.encode(), data.encode(), hashlib.sha256).hexdigest()
        if not hmac.compare_digest(expected, signature):
            raise ValueError()
        value = json.loads(base64.urlsafe_b64decode(data + "=" * (-len(data) % 4)))
        if value["owner"] != str(owner) or value["kind"] != kind:
            raise ValueError()
        if not isinstance(value, dict):
            raise ValueError()
        return value
    except (ValueError, KeyError, TypeError) as error:
        raise HTTPException(409, detail={"code": "bootstrap_required"}) from error


def cursor(owner: UUID, generation: UUID, position: int) -> str:
    return _token(
        {"kind": "cursor", "owner": str(owner), "generation": str(generation), "position": position}
    )


def sync_context(owner: UUID, state: OwnerState, contract: int = 1) -> dict[str, Any]:
    return {
        "schema_version": contract,
        "owner_id": str(owner),
        "generation": str(state.generation),
        "erasure_epoch": state.erasure_epoch,
    }


def me(owner: UUID, contract: int = 1) -> dict[str, Any]:
    with next_transaction(owner) as db:
        state = owner_guard(db, owner, contract)
        return {
            **sync_context(owner, state, contract),
            "position": state.position,
            "minimum_position": state.minimum_position,
            "account_status": "active",
            "command_limit": 262144,
            "batch_limit": 1048576,
            "page_limit": PAGE_LIMIT,
            "snapshot_limit": SNAPSHOT_LIMIT,
        }


def _create(db: Session, owner: UUID, op: Operation) -> Workout:
    plan = CreateSession.model_validate(op.payload)
    return insert_workout(db, owner, op.aggregate_id, plan, op.occurred_at)


def insert_workout(
    db: Session, owner: UUID, workout_id: UUID, plan: CreateSession, started_at: str
) -> Workout:
    ids = [workout_id]
    ids.extend(exercise.session_exercise_id for exercise in plan.exercises)
    ids.extend(item.set_id for exercise in plan.exercises for item in exercise.sets)
    require_unused_ids(db, owner, ids)
    workout = Workout(
        owner_id=owner,
        id=workout_id,
        revision=1,
        name=plan.name,
        timezone=plan.timezone,
        status="active",
        started_at=started_at,
        ended_at=None,
    )
    db.add(workout)
    db.flush()
    for ordinal, exercise in enumerate(plan.exercises):
        _insert_exercise(db, owner, workout_id, ordinal, exercise)
    return workout


def require_unused_ids(db: Session, owner: UUID, ids: list[UUID]) -> None:
    if len(set(ids)) != len(ids):
        raise DomainError("duplicate_id")
    if db.scalar(select(RetiredId).where(RetiredId.owner_id == owner, RetiredId.id.in_(ids))):
        raise DomainError("retired_id")
    # Child identities cannot be reused in a different live session.
    for model in (Workout, Exercise, WorkoutSet, Routine, RoutineTemplate):
        if db.scalar(select(model).where(model.owner_id == owner, model.id.in_(ids))):
            raise DomainError("duplicate_id")


def _insert_exercise(
    db: Session,
    owner: UUID,
    workout_id: UUID,
    ordinal: int,
    exercise: ExerciseSnapshot,
    substitution: SubstituteExercise | SubstituteMeasuredExercise | None = None,
) -> None:
    definition = exercise.model_dump(mode="json", exclude={"sets"})
    if substitution is not None:
        definition["replaces_exercise_id"] = str(substitution.exercise_id)
        definition["substitution_reason"] = substitution.reason
    db.add(
        Exercise(
            owner_id=owner,
            id=exercise.session_exercise_id,
            session_id=workout_id,
            ordinal=ordinal,
            definition=definition,
        )
    )
    db.flush()
    for set_ordinal, item in enumerate(exercise.sets):
        _insert_planned_set(db, owner, exercise.session_exercise_id, set_ordinal, item)


def _insert_planned_set(
    db: Session, owner: UUID, exercise: UUID, ordinal: int, item: PlannedSet
) -> None:
    db.add(
        WorkoutSet(
            owner_id=owner,
            id=item.set_id,
            exercise_id=exercise,
            ordinal=ordinal,
            prescription=item.model_dump(mode="json"),
            observation=None,
        )
    )


def validate_record_conventions(
    record: RecordSet | RecordMeasurement, definition: dict[str, Any]
) -> None:
    actual = record.actual
    if actual is None:
        return
    basis = definition["loading_basis"]
    if (basis == "bodyweight_only" and actual.load is not None) or (
        basis != "bodyweight_only" and (actual.load is None or actual.load.basis != basis)
    ):
        raise DomainError("load_convention_mismatch")
    kind = definition.get("measurement_kind")
    if isinstance(record, RecordMeasurement):
        measured = record.actual
        assert measured is not None
        if kind == "duration":
            matches = measured.duration is not None and measured.distance is None
        else:
            matches = kind == "distance" and measured.distance is not None
        if not matches:
            raise DomainError("measurement_kind_mismatch")
    elif kind is not None:
        raise DomainError("measurement_kind_mismatch")
    elif record.actual is not None and record.actual.rep_convention != definition["rep_convention"]:
        raise DomainError("rep_convention_mismatch")


def _record(
    db: Session,
    owner: UUID,
    workout: Workout,
    op: Operation | MeasuredWorkoutOperation,
    position: int,
    generation: UUID,
) -> None:
    measured = isinstance(op, MeasuredWorkoutOperation)
    correction = op.command in {"correct_set", "correct_measurement"}
    record = (RecordMeasurement if measured else RecordSet).model_validate(op.payload)
    exercise = db.get(Exercise, (owner, record.session_exercise_id))
    item = db.get(WorkoutSet, (owner, record.set_id))
    if (
        exercise is None
        or exercise.session_id != workout.id
        or item is None
        or item.exercise_id != exercise.id
    ):
        raise DomainError("not_found")
    if measured != (exercise.definition.get("measurement_kind") is not None):
        raise DomainError("measurement_kind_mismatch")
    if not correction and (
        workout.status != "active"
        or item.observation is not None
        or exercise.definition.get("skipped")
    ):
        raise DomainError("invalid_transition")
    if correction and item.observation is None:
        raise DomainError("invalid_transition")
    validate_record_conventions(record, exercise.definition)
    existing = db.scalars(
        select(WorkoutSet)
        .join(
            Exercise,
            (WorkoutSet.owner_id == Exercise.owner_id) & (WorkoutSet.exercise_id == Exercise.id),
        )
        .where(Exercise.owner_id == owner, Exercise.session_id == workout.id)
    ).all()
    if not correction:
        last = max(
            (int(s.observation["completion_seq"]) for s in existing if s.observation), default=0
        )
        if record.completion_seq != last + 1:
            raise DomainError("invalid_completion_sequence")
    elif item.observation and record.completion_seq != item.observation["completion_seq"]:
        raise DomainError("immutable_completion_sequence")
    observation = dict(op.payload, occurred_at=op.occurred_at, recorded_at=op.recorded_at)
    item.observation = observation
    db.add(
        ObservationRevision(
            owner_id=owner,
            session_id=workout.id,
            revision=workout.revision,
            set_id=item.id,
            position=position,
            generation=generation,
            payload=observation,
        )
    )


def _undo_recorded_set(
    db: Session,
    owner: UUID,
    workout: Workout | None,
    op: SupersetWorkoutOperation,
    state: OwnerState,
) -> Workout:
    target = UndoRecordedSet.model_validate(op.payload)
    if workout is None:
        raise DomainError("not_found")
    exercise = db.get(Exercise, (owner, target.session_exercise_id))
    item = db.get(WorkoutSet, (owner, target.set_id))
    if (
        exercise is None
        or exercise.session_id != workout.id
        or item is None
        or item.exercise_id != exercise.id
    ):
        raise DomainError("not_found")
    if item.observation is None:
        raise DomainError("invalid_transition")
    if workout.status == "completed":
        others = db.scalars(
            select(WorkoutSet)
            .join(
                Exercise,
                (WorkoutSet.owner_id == Exercise.owner_id)
                & (WorkoutSet.exercise_id == Exercise.id),
            )
            .where(
                Exercise.owner_id == owner,
                Exercise.session_id == workout.id,
                WorkoutSet.id != item.id,
            )
        ).all()
        if not any(
            other.observation and other.observation["execution_status"] != "skipped"
            for other in others
        ):
            raise DomainError("last_attempted_set")
    workout.revision += 1
    item.observation = None
    db.add(
        ObservationRevision(
            owner_id=owner,
            session_id=workout.id,
            revision=workout.revision,
            set_id=item.id,
            position=state.position + 1,
            generation=state.generation,
            payload={
                **op.payload,
                "command": op.command,
                "occurred_at": op.occurred_at,
                "recorded_at": op.recorded_at,
            },
        )
    )
    return workout


def _erase(db: Session, owner: UUID, workout: Workout, state: OwnerState) -> list[UUID]:
    exercises = db.scalars(
        select(Exercise).where(Exercise.owner_id == owner, Exercise.session_id == workout.id)
    ).all()
    exercise_ids = [item.id for item in exercises]
    sets = db.scalars(
        select(WorkoutSet).where(
            WorkoutSet.owner_id == owner, WorkoutSet.exercise_id.in_(exercise_ids)
        )
    ).all()
    retired = [workout.id, *exercise_ids, *(item.id for item in sets)]
    for identifier in retired:
        db.add(RetiredId(owner_id=owner, id=identifier))
    db.execute(
        delete(ObservationRevision).where(
            ObservationRevision.owner_id == owner, ObservationRevision.session_id == workout.id
        )
    )
    for change in db.scalars(
        select(Change).where(Change.owner_id == owner, Change.session_id == workout.id)
    ):
        change.body = {
            "aggregate_id": str(workout.id),
            "redacted": True,
            "retired_ids": [str(identifier) for identifier in retired],
        }
    db.execute(delete(Snapshot).where(Snapshot.owner_id == owner))
    state.erasure_epoch += 1
    db.delete(workout)
    return retired


def apply_domain_change(
    db: Session, owner: UUID, op: Operation, state: OwnerState, workout: Workout | None
) -> tuple[Workout, list[UUID]]:
    """Shared normalized mutation rules; caller owns locks, savepoint and feed/result writes."""
    retired: list[UUID] = []
    if op.command == "create_session":
        if workout:
            raise DomainError("already_exists")
        workout = _create(db, owner, op)
    else:
        if workout is None:
            raise DomainError("not_found")
        workout.revision += 1
        if op.command in {"record_set", "correct_set"}:
            _record(db, owner, workout, op, state.position + 1, state.generation)
        elif op.command in {"complete_session", "abandon_session"}:
            if workout.status != "active":
                raise DomainError("invalid_transition")
            if op.command == "complete_session":
                attempted = db.scalar(
                    select(WorkoutSet)
                    .join(
                        Exercise,
                        (WorkoutSet.owner_id == Exercise.owner_id)
                        & (WorkoutSet.exercise_id == Exercise.id),
                    )
                    .where(
                        Exercise.owner_id == owner,
                        Exercise.session_id == workout.id,
                        WorkoutSet.observation.is_not(None),
                        WorkoutSet.observation["execution_status"].astext != "skipped",
                    )
                )
                if attempted is None:
                    raise DomainError("empty_session")
            workout.status = "completed" if op.command == "complete_session" else "abandoned"
            workout.ended_at = op.occurred_at
        elif op.command == "delete_session":
            retired = _erase(db, owner, workout, state)
    return workout, retired


def _append_set(db: Session, owner: UUID, workout: Workout, edit: AddSet) -> None:
    exercise = db.get(Exercise, (owner, edit.exercise_id))
    if exercise is None or exercise.session_id != workout.id:
        raise DomainError("not_found")
    if exercise.definition.get("skipped"):
        raise DomainError("invalid_transition")
    if exercise.definition.get("measurement_kind") and edit.set.planned.reps is not None:
        raise DomainError("measurement_kind_mismatch")
    planned_load = edit.set.planned.load
    if planned_load is not None and planned_load.basis != exercise.definition["loading_basis"]:
        raise DomainError("load_convention_mismatch")
    last_ordinal = db.scalar(
        select(WorkoutSet.ordinal)
        .where(WorkoutSet.owner_id == owner, WorkoutSet.exercise_id == exercise.id)
        .order_by(WorkoutSet.ordinal.desc())
        .limit(1)
    )
    ordinal = 0 if last_ordinal is None else last_ordinal + 1
    if ordinal >= MAX_SETS_PER_EXERCISE:
        raise DomainError("set_capacity")
    require_unused_ids(db, owner, [edit.set.set_id])
    _insert_planned_set(db, owner, exercise.id, ordinal, edit.set)


def _apply_workout_edit(
    db: Session,
    owner: UUID,
    op: EditWorkoutOperation | MeasuredWorkoutOperation,
    workout: Workout | None,
) -> Workout:
    if op.command == "create_empty_session":
        if workout is not None:
            raise DomainError("already_exists")
        plan = CreateEmptySession.model_validate(op.payload)
        return insert_workout(db, owner, op.aggregate_id, plan, op.occurred_at)
    if workout is None:
        raise DomainError("not_found")
    if workout.status != "active":
        raise DomainError("invalid_transition")
    if op.command == "add_set":
        _append_set(db, owner, workout, AddSet.model_validate(op.payload))
        workout.revision += 1
        return workout
    exercises = {
        item.id: item
        for item in db.scalars(
            select(Exercise)
            .where(Exercise.owner_id == owner, Exercise.session_id == workout.id)
            .order_by(Exercise.ordinal)
        )
    }
    workout.revision += 1
    if op.command == "reorder_exercises":
        order = ReorderExercises.model_validate(op.payload).exercise_ids
        if len(order) != len(exercises) or set(order) != exercises.keys():
            raise DomainError("invalid_exercise_order")
        for ordinal, identifier in enumerate(order):
            exercises[identifier].ordinal = ordinal
        return workout
    substitution = None
    if op.command in {"add_exercise", "add_measured_exercise"}:
        model = AddMeasuredExercise if op.command == "add_measured_exercise" else AddExercise
        new = model.model_validate(op.payload).exercise
        ordinal = len(exercises)
    else:
        substitution_model: type[SkipExercise] = SkipExercise
        if op.command == "substitute_exercise":
            substitution_model = SubstituteExercise
        elif op.command == "substitute_measured_exercise":
            substitution_model = SubstituteMeasuredExercise
        edit = substitution_model.model_validate(op.payload)
        target = exercises.get(edit.exercise_id)
        if target is None:
            raise DomainError("not_found")
        if target.definition.get("skipped"):
            raise DomainError("invalid_transition")
        target.definition = {**target.definition, "skipped": True}
        if not isinstance(edit, (SubstituteExercise, SubstituteMeasuredExercise)):
            return workout
        new = edit.exercise
        substitution = edit
        ordinal = target.ordinal + 1
        for entry in exercises.values():
            if entry.ordinal >= ordinal:
                entry.ordinal += 1
    if len(exercises) >= 50:
        raise DomainError("exercise_capacity")
    require_unused_ids(db, owner, [new.session_exercise_id, *(item.set_id for item in new.sets)])
    _insert_exercise(db, owner, workout.id, ordinal, new, substitution)
    if substitution is not None and workout.supersets:
        old_id = str(substitution.exercise_id)
        replacement = str(new.session_exercise_id)
        workout.supersets = [
            {
                **group,
                "exercise_ids": [
                    replacement if member == old_id else member for member in group["exercise_ids"]
                ],
            }
            for group in workout.supersets
        ]
    return workout


def _apply_supersets(
    db: Session,
    owner: UUID,
    op: SupersetWorkoutOperation | CreateMeasuredSessionOperation,
    workout: Workout | None,
) -> Workout:
    if op.command in ("create_grouped_session", "create_measured_session"):
        plan = (
            CreateRoutineSession8.model_validate(op.payload)
            if op.command == "create_measured_session"
            else CreateGroupedSession.model_validate(op.payload)
        )
        if workout is not None:
            raise DomainError("already_exists")
        workout = insert_workout(db, owner, op.aggregate_id, plan, op.occurred_at)
        if plan.supersets:
            workout.supersets = [group.model_dump(mode="json") for group in plan.supersets]
        return workout
    if workout is None:
        raise DomainError("not_found")
    if workout.status != "active":
        raise DomainError("invalid_transition")
    groups = SetSupersets.model_validate(op.payload).supersets
    if not groups and not workout.supersets:
        raise DomainError("no_superset_change")
    exercise_ids = set(
        db.scalars(
            select(Exercise.id).where(Exercise.owner_id == owner, Exercise.session_id == workout.id)
        )
    )
    try:
        validate_members(groups, exercise_ids)
    except ValueError as exc:
        raise DomainError("invalid_superset_members") from exc
    workout.supersets = [group.model_dump(mode="json") for group in groups] or None
    workout.revision += 1
    return workout


def _internal_workout_write_allowed(owner: UUID, contract: int) -> bool:
    config = settings()
    if contract >= 7:
        return config.allows_v7_internal_writes(owner)
    return config.environment in {"development", "test"}


def accept(
    owner: UUID,
    op: SyncOperation9,
    contract: int = 1,
    *,
    expected_generation: UUID | None = None,
) -> dict[str, Any]:
    if isinstance(op, RoutineOperation) and contract not in (3, 5, 6, 7, 8, 9):
        raise HTTPException(426, detail={"code": "upgrade_required"})
    if isinstance(op, EditWorkoutOperation) and (
        contract not in (5, 6, 7, 8, 9) or not _internal_workout_write_allowed(owner, contract)
    ):
        raise HTTPException(426, detail={"code": "upgrade_required"})
    if isinstance(op, MeasuredWorkoutOperation) and (
        contract not in (6, 7, 8, 9) or not _internal_workout_write_allowed(owner, contract)
    ):
        raise HTTPException(426, detail={"code": "upgrade_required"})
    floor = (
        9
        if isinstance(op, DeleteRoutineOperation)
        else 8
        if isinstance(op, (CreateMeasuredSessionOperation, RoutineOperation8))
        else 7
        if isinstance(op, (SupersetWorkoutOperation, RoutineOperation7))
        else None
    )
    if floor is not None and (contract < floor or not settings().allows_v7_internal_writes(owner)):
        raise HTTPException(426, detail={"code": "upgrade_required"})
    if isinstance(op, DeleteRoutineOperation):
        expected_generation = op.expected_generation
    body = op.model_dump(mode="json")
    published_as_snapshot = op.command in {"add_set", "undo_recorded_set"}
    digest = hashlib.sha256(canonical_json(body).encode()).hexdigest()
    with next_transaction(owner) as db:
        state = owner_guard(db, owner, contract)
        if expected_generation is not None and state.generation != expected_generation:
            raise HTTPException(409, detail={"code": "generation_conflict"})
        receipt = db.get(Receipt, (owner, op.mutation_id))
        if receipt:
            if receipt.digest != digest:
                return _rejected(op, "mutation_digest_mismatch")
            if receipt.acknowledgement["status"] == "accepted":
                return dict(receipt.acknowledgement, status="duplicate")
            return receipt.acknowledgement
        workout = (
            db.get(Routine, (owner, op.aggregate_id))
            if isinstance(op, RoutineOperation)
            else db.get(Workout, (owner, op.aggregate_id))
        )
        if db.get(RetiredId, (owner, op.aggregate_id)):
            return _remember(db, owner, op, digest, _rejected(op, "retired_id"))
        current = workout.revision if workout else 0
        if current != op.expected_revision:
            conflict = {
                "mutation_id": str(op.mutation_id),
                "aggregate_id": str(op.aggregate_id),
                "status": "conflict",
                "expected_revision": op.expected_revision,
                "current_revision": current,
                "error": {"code": "revision_conflict", "retryable": False},
            }
            return _remember(db, owner, op, digest, conflict)
        raises_measured_floor = isinstance(op, MeasuredWorkoutOperation) and (
            state.minimum_sync_contract < 6
        )
        try:
            # Validation failures roll back all intermediate projections before returning rejection.
            with db.begin_nested():
                if isinstance(op, RoutineOperation):
                    from daily_motion.routines import apply_routine_change, retire_routine

                    assert workout is None or isinstance(workout, Routine)
                    if isinstance(op, DeleteRoutineOperation):
                        if workout is None:
                            raise DomainError("not_found")
                        workout.revision += 1
                        retired = retire_routine(db, owner, workout, state)
                    else:
                        workout = apply_routine_change(db, owner, op, state, workout)
                        retired = []
                else:
                    assert workout is None or isinstance(workout, Workout)
                    if isinstance(op, MeasuredWorkoutOperation):
                        if op.command in {"record_measurement", "correct_measurement"}:
                            if workout is None:
                                raise DomainError("not_found")
                            workout.revision += 1
                            _record(db, owner, workout, op, state.position + 1, state.generation)
                        else:
                            workout = _apply_workout_edit(db, owner, op, workout)
                        retired = []
                        state.minimum_sync_contract = max(state.minimum_sync_contract, 6)
                    elif isinstance(op, EditWorkoutOperation):
                        workout = _apply_workout_edit(db, owner, op, workout)
                        retired = []
                        state.minimum_sync_contract = max(state.minimum_sync_contract, 5)
                    elif isinstance(op, (SupersetWorkoutOperation, CreateMeasuredSessionOperation)):
                        if op.command == "undo_recorded_set":
                            workout = _undo_recorded_set(db, owner, workout, op, state)
                        else:
                            workout = _apply_supersets(db, owner, op, workout)
                        retired = []
                    else:
                        workout, retired = apply_domain_change(db, owner, op, state, workout)
                    if (published_as_snapshot or raises_measured_floor) and floor is None:
                        db.flush()
                        try:
                            snapshot_contents(db, owner, contract=state.minimum_sync_contract)
                        except HTTPException as error:
                            detail = error.detail
                            if error.status_code != 413 or not isinstance(detail, dict):
                                raise
                            raise DomainError(detail["code"]) from error
                    elif state.minimum_sync_contract >= 5 and not retired and floor is None:
                        db.flush()
                        if (
                            len(canonical_json(projection(db, owner, workout)).encode()) + 96
                            > PAGE_LIMIT
                        ):
                            raise DomainError("snapshot_root_capacity")
                if floor is not None:
                    state.minimum_sync_contract = max(state.minimum_sync_contract, floor)
                    db.flush()
                    try:
                        snapshot_contents(db, owner, contract=state.minimum_sync_contract)
                    except HTTPException as error:
                        if error.status_code != 413 or not isinstance(error.detail, dict):
                            raise
                        raise DomainError(error.detail["code"]) from error
                accepted_revision = workout.revision
                accepted_at = datetime.now(UTC)
                state.position += 1
                if published_as_snapshot:
                    # Existing readers understand the projection, including
                    # unperformed sets. Do not send them new commands.
                    state.minimum_position = state.position
                result = {
                    "mutation_id": str(op.mutation_id),
                    "status": "accepted",
                    "aggregate_id": str(op.aggregate_id),
                    "accepted_revision": accepted_revision,
                    "accepted_at": accepted_at.isoformat().replace("+00:00", "Z"),
                }
                db.add(
                    Receipt(
                        owner_id=owner,
                        mutation_id=op.mutation_id,
                        digest=digest,
                        acknowledgement=result,
                    )
                )
                db.add(
                    Change(
                        owner_id=owner,
                        position=state.position,
                        session_id=op.aggregate_id,
                        created_at=accepted_at,
                        body=(
                            {
                                "aggregate_id": str(op.aggregate_id),
                                "redacted": True,
                                "retired_ids": [str(item) for item in retired],
                            }
                            if retired
                            else {"operation": body, "revision": accepted_revision}
                        ),
                    )
                )
                db.flush()
                if retired:
                    privacy_ledger.advance(db, owner, state.erasure_epoch)
                return result
        except DomainError as error:
            return _remember(db, owner, op, digest, _rejected(op, error.code))


def _remember(
    db: Session, owner: UUID, op: SyncOperation9, digest: str, result: dict[str, Any]
) -> dict[str, Any]:
    db.add(
        Receipt(owner_id=owner, mutation_id=op.mutation_id, digest=digest, acknowledgement=result)
    )
    return result


def _rejected(op: SyncOperation9, code: str) -> dict[str, Any]:
    return {
        "mutation_id": str(op.mutation_id),
        "aggregate_id": str(op.aggregate_id),
        "status": "rejected",
        "error": {"code": code, "retryable": False},
    }


# A context manager closes the generator and commits before exposing the acknowledgement.
next_transaction = contextmanager(tenant_transaction)


def pull(owner: UUID, token: str | None, limit: int, contract: int = 1) -> dict[str, Any]:
    with next_transaction(owner) as db:
        state = owner_guard(db, owner, contract)
        position = 0
        if token:
            value = _untoken(token, owner, "cursor")
            if value["generation"] != str(state.generation):
                raise HTTPException(409, detail={"code": "bootstrap_required"})
            position = value["position"]
        if position > state.position or position < state.minimum_position:
            raise HTTPException(409, detail={"code": "bootstrap_required"})
        changes = db.scalars(
            select(Change)
            .where(Change.owner_id == owner, Change.position > position)
            .order_by(Change.position)
            .limit(limit + 1)
        ).all()
        page: list[dict[str, Any]] = []
        size = 0
        for change in changes[:limit]:
            batch = {"position": change.position, **change.body}
            batch_size = len(canonical_json(batch).encode())
            if batch_size > PAGE_LIMIT:
                raise HTTPException(413, detail={"code": "bootstrap_required"})
            if size + batch_size > PAGE_LIMIT:
                break
            page.append(batch)
            size += batch_size
        next_position = page[-1]["position"] if page else position
        return {
            **sync_context(owner, state, contract),
            "changes": page,
            "next_cursor": cursor(owner, state.generation, next_position),
            "next_position": next_position,
            "has_more": next_position < state.position,
            "generation": str(state.generation),
        }


def projection(db: Session, owner: UUID, workout: Workout) -> dict[str, Any]:
    exercises = []
    for exercise in db.scalars(
        select(Exercise)
        .where(Exercise.owner_id == owner, Exercise.session_id == workout.id)
        .order_by(Exercise.ordinal)
    ):
        sets = [
            {**item.prescription, "observation": item.observation}
            for item in db.scalars(
                select(WorkoutSet)
                .where(WorkoutSet.owner_id == owner, WorkoutSet.exercise_id == exercise.id)
                .order_by(WorkoutSet.ordinal)
            )
        ]
        exercises.append({**exercise.definition, "sets": sets})
    return {
        "aggregate_id": str(workout.id),
        "revision": workout.revision,
        "name": workout.name,
        "timezone": workout.timezone,
        "status": workout.status,
        "started_at": workout.started_at,
        "ended_at": workout.ended_at,
        "exercises": exercises,
        **({"supersets": workout.supersets} if workout.supersets else {}),
    }


def snapshot_contents(db: Session, owner: UUID, contract: int) -> list[dict[str, Any]]:
    pages: list[dict[str, Any]] = []
    page: dict[str, Any] = {
        "roots": [],
        "retired_ids": [],
        **({"routines": []} if contract >= 3 else {}),
        **({"retired_routine_roots": []} if contract >= 9 else {}),
    }
    total = 0
    for workout in db.scalars(
        select(Workout).where(Workout.owner_id == owner).order_by(Workout.id)
    ):
        root = projection(db, owner, workout)
        root_size = len(canonical_json(root).encode())
        total += root_size + 1
        if total > SNAPSHOT_LIMIT:
            raise HTTPException(413, detail={"code": "snapshot_capacity"})
        if root_size + 64 > PAGE_LIMIT:
            raise HTTPException(413, detail={"code": "snapshot_root_capacity"})
        if len(canonical_json(page).encode()) + root_size + 1 > PAGE_LIMIT:
            pages.append(page)
            page = {
                "roots": [],
                "retired_ids": [],
                **({"routines": []} if contract >= 3 else {}),
                **({"retired_routine_roots": []} if contract >= 9 else {}),
            }
        page["roots"].append(root)
    if contract >= 3:
        from daily_motion.routines import routine_projections

        for routine in db.scalars(
            select(Routine)
            .where(Routine.owner_id == owner)
            .order_by(Routine.id)
            .execution_options(yield_per=128)
        ):
            for root in routine_projections(db, owner, routine):
                root_size = len(canonical_json(root).encode())
                total += root_size + 1
                if total > SNAPSHOT_LIMIT:
                    raise HTTPException(413, detail={"code": "snapshot_capacity"})
                if root_size + 96 > PAGE_LIMIT:
                    raise HTTPException(413, detail={"code": "snapshot_root_capacity"})
                if len(canonical_json(page).encode()) + root_size + 1 > PAGE_LIMIT:
                    pages.append(page)
                    page = {
                        "roots": [],
                        "retired_ids": [],
                        "routines": [],
                        **({"retired_routine_roots": []} if contract >= 9 else {}),
                    }
                page["routines"].append(root)
    for retired in db.scalars(
        select(RetiredId).where(RetiredId.owner_id == owner).order_by(RetiredId.id)
    ):
        marked = contract >= 9 and retired.routine_root
        size = 80 if marked else 40
        total += size
        if total > SNAPSHOT_LIMIT:
            raise HTTPException(413, detail={"code": "snapshot_capacity"})
        if len(canonical_json(page).encode()) + size > PAGE_LIMIT:
            pages.append(page)
            page = {
                "roots": [],
                "retired_ids": [],
                **({"routines": []} if contract >= 3 else {}),
                **({"retired_routine_roots": []} if contract >= 9 else {}),
            }
        page["retired_ids"].append(str(retired.id))
        if marked:
            page["retired_routine_roots"].append(str(retired.id))
    pages.append(page)
    total = sum(len(canonical_json(item).encode()) for item in pages)
    if total > SNAPSHOT_LIMIT or len(pages) > 4096:
        raise HTTPException(413, detail={"code": "snapshot_capacity"})
    return pages


def bootstrap(owner: UUID, installation: UUID | None = None, contract: int = 1) -> dict[str, Any]:
    # Materialize under a short consistent snapshot, then publish under the owner guard.
    with next_transaction(owner, "REPEATABLE READ") as db:
        state = db.get(OwnerState, owner)
        if state is None:
            privacy_ledger.verify(db, owner, 0)
            raise HTTPException(
                403,
                detail={
                    "code": "account_inactive"
                    if db.get(AccountRetirement, owner) is not None
                    else "account_not_initialized",
                    "owner_id": str(owner),
                    "schema_version": 1,
                },
            )
        privacy_ledger.verify(db, owner, state.erasure_epoch, retired=state.status == "deleting")
        if state.status != "active":
            raise HTTPException(
                403,
                detail={"code": "account_inactive", "owner_id": str(owner), "schema_version": 1},
            )
        require_sync_contract(state, contract)
        generation, epoch, position = state.generation, state.erasure_epoch, state.position
        pages = snapshot_contents(db, owner, contract)
    with next_transaction(owner) as db:
        state = owner_guard(db, owner, contract)
        if (state.generation, state.erasure_epoch) != (
            generation,
            epoch,
        ) or position < state.minimum_position:
            raise HTTPException(409, detail={"code": "snapshot_invalidated"})
        identifier = uuid4()
        expires = datetime.now(UTC) + timedelta(minutes=15)
        installation = installation or UUID(int=0)
        db.execute(
            delete(Snapshot).where(
                Snapshot.owner_id == owner,
                (Snapshot.installation_id == installation)
                | (Snapshot.expires_at <= datetime.now(UTC)),
            )
        )
        db.add(
            Snapshot(
                owner_id=owner,
                id=identifier,
                generation=generation,
                erasure_epoch=epoch,
                position=position,
                installation_id=installation,
                expires_at=expires,
                pages=pages,
                sync_contract=contract,
            )
        )
        return {
            **sync_context(owner, state, contract),
            "installation_id": str(installation),
            "token": _token({"kind": "snapshot", "owner": str(owner), "id": str(identifier)}),
            "schema_version": contract,
            "page_count": len(pages),
            "checksums": [
                hashlib.sha256(canonical_json(page).encode()).hexdigest() for page in pages
            ],
            "cursor": cursor(owner, generation, position),
            "position": position,
            "expires_at": expires.isoformat().replace("+00:00", "Z"),
        }


def snapshot_page(owner: UUID, token: str, page: int, contract: int = 1) -> dict[str, Any]:
    value = _untoken(token, owner, "snapshot")
    with next_transaction(owner) as db:
        state = owner_guard(db, owner, contract)
        snapshot = db.get(Snapshot, (owner, UUID(value["id"])))
        if (
            snapshot is None
            or snapshot.sync_contract != contract
            or snapshot.expires_at <= datetime.now(UTC)
            or snapshot.erasure_epoch != state.erasure_epoch
            or snapshot.generation != state.generation
            or snapshot.position < state.minimum_position
        ):
            raise HTTPException(409, detail={"code": "snapshot_expired"})
        if page >= len(snapshot.pages):
            raise HTTPException(404, detail={"code": "not_found"})
        return snapshot.pages[page]


def disable_account(owner: UUID) -> None:
    """Internal lifecycle primitive; public reauthentication/erasure jobs are Phase 1."""
    with next_transaction(owner) as db:
        state = owner_guard(db, owner, CURRENT_SYNC_CONTRACT)
        state.status = "deleting"
        state.erasure_epoch += 1
        db.execute(delete(Snapshot).where(Snapshot.owner_id == owner))


def validate_snapshot(owner: UUID, token: str, contract: int = 1) -> dict[str, Any]:
    # Revalidate immediately before client activation; never hold a transaction over HTTP.
    snapshot_page(owner, token, 0, contract)
    return me(owner, contract)


def prune_feed(owner: UUID, before: datetime) -> None:
    with next_transaction(owner) as db:
        state = owner_guard(db, owner, CURRENT_SYNC_CONTRACT)
        expired = db.scalars(
            select(Change)
            .where(
                Change.owner_id == owner,
                Change.position > state.minimum_position,
                Change.created_at < before,
            )
            .order_by(Change.position)
        ).all()
        # Prune only a contiguous prefix, even if acceptance wall clocks moved backwards.
        watermark = state.minimum_position
        for item in expired:
            if item.position != watermark + 1:
                break
            watermark = item.position
        db.execute(
            delete(Change).where(
                Change.owner_id == owner,
                Change.position <= watermark,
                Change.created_at < before,
                Change.body["resolution"].astext.is_distinct_from("keep_local"),
                Change.body["resolution"].astext.is_distinct_from("keep_remote"),
                Change.body["resolution"].astext.is_distinct_from("save_both"),
            )
        )
        state.minimum_position = watermark
