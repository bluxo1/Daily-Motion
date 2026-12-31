"""Validate and install a confirmed structural resolution without dropping either branch."""

from copy import deepcopy
from typing import Any
from uuid import UUID, uuid4

from sqlalchemy import delete
from sqlalchemy.orm import Session

from daily_motion.measurement_contracts import RootProjection6
from daily_motion.models import Exercise, Workout, WorkoutSet
from daily_motion.routine_measurement_contracts import ReplaceWorkoutStructure8, RootProjection8
from daily_motion.superset_contracts import RootProjection7
from daily_motion.sync import DomainError, require_unused_ids, validate_record_conventions
from daily_motion.workout_editing_contracts import ReplaceWorkoutStructure, RootProjection5


def _exercise_definition(exercise: dict[str, Any]) -> dict[str, Any]:
    return {
        key: value
        for key, value in exercise.items()
        if key not in {"sets", "skipped", "replaces_exercise_id", "substitution_reason"}
    }


def _prescription(item: dict[str, Any]) -> dict[str, Any]:
    return {key: value for key, value in item.items() if key != "observation"}


def _validate_structure(
    request: ReplaceWorkoutStructure, before: RootProjection5 | RootProjection6
) -> set[UUID]:
    local = (
        type(before).model_validate(request.local.model_dump(mode="json"))
        if isinstance(before, RootProjection6)
        else request.local
    )
    if (
        local.revision > request.expected_revision
        or (local.status == "active") != (local.ended_at is None)
        or (local.name, local.timezone, local.started_at)
        != (before.name, before.timezone, before.started_at)
    ):
        raise DomainError("invalid_resolution_branch")
    ids = {local.aggregate_id}
    originals = {item.session_exercise_id: item for item in before.exercises}
    original_sets = {
        item.set_id: (exercise.session_exercise_id, item)
        for exercise in before.exercises
        for item in exercise.sets
    }
    exercises = {item.session_exercise_id: item for item in local.exercises}
    replaces: dict[UUID, UUID] = {}
    completion_order: set[int] = set()
    attempted = False

    for exercise in local.exercises:
        identifier = exercise.session_exercise_id
        if identifier in ids or identifier in original_sets:
            raise DomainError("duplicate_id")
        ids.add(identifier)
        definition = _exercise_definition(exercise.model_dump(mode="json"))
        original = originals.get(identifier)
        if original is not None:
            if (
                _exercise_definition(original.model_dump(mode="json")) != definition
                or original.replaces_exercise_id != exercise.replaces_exercise_id
                or original.substitution_reason != exercise.substitution_reason
            ):
                raise DomainError("invalid_resolution_branch")
            # Appends may diverge after the common prefix. A surviving exercise
            # cannot reorder, reparent, or insert before its shared planned sets.
            cloud_order = [item.set_id for item in original.sets]
            local_order = [item.set_id for item in exercise.sets]
            shared_count = len(set(cloud_order).intersection(local_order))
            if not shared_count or cloud_order[:shared_count] != local_order[:shared_count]:
                raise DomainError("invalid_resolution_branch")

        parent = exercise.replaces_exercise_id
        if (parent is None) != (exercise.substitution_reason is None):
            raise DomainError("invalid_substitution_lineage")
        if parent is not None:
            if parent not in exercises or not exercises[parent].skipped:
                raise DomainError("invalid_substitution_lineage")
            replaces[identifier] = parent

        for item in exercise.sets:
            if item.set_id in ids or item.set_id in originals:
                raise DomainError("duplicate_id")
            ids.add(item.set_id)
            previous = original_sets.get(item.set_id)
            if previous is not None and (
                previous[0] != identifier
                or _prescription(previous[1].model_dump(mode="json"))
                != _prescription(item.model_dump(mode="json"))
            ):
                raise DomainError("invalid_resolution_branch")
            observed = item.observation
            if observed is None:
                continue
            if (
                observed.set_id != item.set_id
                or observed.session_exercise_id != identifier
                or observed.completion_seq in completion_order
            ):
                raise DomainError("invalid_resolution_branch")
            validate_record_conventions(observed, definition)
            completion_order.add(observed.completion_seq)
            attempted |= (
                observed.execution_status != "skipped" or observed.correction_reason is not None
            )

    if len(set(replaces.values())) != len(replaces):
        raise DomainError("invalid_substitution_lineage")
    for child in replaces:
        seen: set[UUID] = set()
        while child in replaces:
            if child in seen:
                raise DomainError("invalid_substitution_lineage")
            seen.add(child)
            child = replaces[child]

    if (
        not isinstance(before, RootProjection7)
        and completion_order != set(range(1, len(completion_order) + 1))
    ) or (local.status == "completed" and not attempted):
        raise DomainError("invalid_resolution_branch")
    return ids - {local.aggregate_id, *originals, *original_sets}


def _write_children(db: Session, owner: UUID, workout_id: UUID, branch: dict[str, Any]) -> None:
    for position, exercise in enumerate(branch["exercises"]):
        exercise_id = UUID(exercise["session_exercise_id"])
        db.add(
            Exercise(
                owner_id=owner,
                id=exercise_id,
                session_id=workout_id,
                ordinal=position,
                definition={
                    key: value
                    for key, value in exercise.items()
                    if key != "sets" and value is not None
                },
            )
        )
        db.flush()
        for ordinal, item in enumerate(exercise["sets"]):
            db.add(
                WorkoutSet(
                    owner_id=owner,
                    id=UUID(item["set_id"]),
                    exercise_id=exercise_id,
                    ordinal=ordinal,
                    prescription=_prescription(item),
                    observation=item["observation"],
                )
            )


def insert_projection_copy(
    db: Session,
    owner: UUID,
    copy_id: UUID,
    branch: dict[str, Any],
    *,
    new_ids: frozenset[UUID] = frozenset(),
) -> dict[str, Any]:
    copied = deepcopy(branch)
    exercise_ids = {exercise["session_exercise_id"]: uuid4() for exercise in copied["exercises"]}
    copy_ids = [copy_id, *exercise_ids.values()]
    for group in copied.get("supersets") or []:
        group["exercise_ids"] = [str(exercise_ids[member]) for member in group["exercise_ids"]]
    for exercise in copied["exercises"]:
        exercise_id = str(exercise_ids[exercise["session_exercise_id"]])
        exercise["session_exercise_id"] = exercise_id
        parent = exercise.get("replaces_exercise_id")
        if parent is not None:
            exercise["replaces_exercise_id"] = str(exercise_ids[parent])
        for item in exercise["sets"]:
            set_id = uuid4()
            copy_ids.append(set_id)
            item["set_id"] = str(set_id)
            observation = item["observation"]
            if observation is not None:
                observation.update(session_exercise_id=exercise_id, set_id=str(set_id))

    require_unused_ids(db, owner, [*new_ids, *copy_ids])
    db.add(
        Workout(
            owner_id=owner,
            id=copy_id,
            revision=1,
            name=branch["name"],
            timezone=branch["timezone"],
            started_at=branch["started_at"],
            ended_at=branch["ended_at"],
            status=branch["status"],
            supersets=copied.get("supersets"),
        )
    )
    db.flush()
    _write_children(db, owner, copy_id, copied)

    return {**copied, "aggregate_id": str(copy_id), "revision": 1}


def install_structural_branch(
    db: Session,
    owner: UUID,
    workout: Workout,
    request: ReplaceWorkoutStructure,
    before: dict[str, Any],
    *,
    contract: int = 5,
) -> None:
    schema = (
        RootProjection8
        if isinstance(request, ReplaceWorkoutStructure8)
        else RootProjection7
        if contract >= 7
        else RootProjection6
        if contract == 6
        else RootProjection5
    )
    new_ids = _validate_structure(request, schema.model_validate(before))
    insert_projection_copy(db, owner, request.copied_workout_id, before, new_ids=frozenset(new_ids))

    # Preserve historical observation revisions. Only the current exercise/set
    # projection is replaced, under the same savepoint as the retained copy.
    db.execute(
        delete(Exercise).where(Exercise.owner_id == owner, Exercise.session_id == workout.id)
    )
    branch = request.local.model_dump(mode="json")
    _write_children(db, owner, workout.id, branch)
    workout.supersets = branch.get("supersets") or None
    workout.status = request.local.status
    workout.ended_at = request.local.ended_at
    workout.revision += 1
