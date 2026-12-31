"""Versioned account preferences, independent of the workout feed."""

import hashlib
from typing import Any
from uuid import UUID

from fastapi import HTTPException

from daily_motion.contracts import (
    SaveTrainingPreferences,
    TrainingPreferencesCommand,
    canonical_json,
)
from daily_motion.db import CURRENT_SYNC_CONTRACT
from daily_motion.models import Profile, TrainingPreferences
from daily_motion.sync import next_transaction, owner_guard


def _state(owner: UUID, generation: UUID, prefs: TrainingPreferences | None) -> dict[str, Any]:
    return {
        "owner_id": str(owner),
        "generation": str(generation),
        "revision": 0 if prefs is None else prefs.revision,
        "setup": "optional" if prefs is None else prefs.setup,
        "unit": None if prefs is None else prefs.unit,
        "focus": None if prefs is None else prefs.focus,
        "effort_scale": None if prefs is None else prefs.effort_scale,
    }


def read_preferences(owner: UUID) -> dict[str, Any]:
    with next_transaction(owner) as db:
        owner_state = owner_guard(db, owner, contract=CURRENT_SYNC_CONTRACT)
        return _state(owner, owner_state.generation, db.get(TrainingPreferences, owner))


def write_preferences(owner: UUID, request: TrainingPreferencesCommand) -> dict[str, Any]:
    digest = hashlib.sha256(canonical_json(request.model_dump(mode="json")).encode()).hexdigest()
    with next_transaction(owner) as db:
        owner_state = owner_guard(db, owner, contract=CURRENT_SYNC_CONTRACT)
        current = db.get(TrainingPreferences, owner)
        snapshot = _state(owner, owner_state.generation, current)
        if request.expected_generation != owner_state.generation:
            return {"status": "conflict", "preferences": snapshot}
        if current is not None and current.last_mutation_id == request.mutation_id:
            if current.last_digest != digest:
                raise HTTPException(409, detail={"code": "mutation_digest_mismatch"})
            return {"status": "duplicate", "preferences": snapshot}
        if request.expected_revision != snapshot["revision"]:
            return {"status": "conflict", "preferences": snapshot}
        if request.action == "skip" and snapshot["setup"] != "optional":
            raise HTTPException(409, detail={"code": "cannot_skip_setup"})
        if current is None:
            if db.get(Profile, owner) is None:
                raise HTTPException(409, detail={"code": "account_profile_missing"})
            current = TrainingPreferences(owner_id=owner, revision=0)
            db.add(current)
        if isinstance(request, SaveTrainingPreferences):
            current.setup = "complete"
            current.unit = request.unit
            current.focus = request.focus
            current.effort_scale = request.effort_scale
        else:
            current.setup = "skipped"
        current.revision += 1
        current.last_mutation_id = request.mutation_id
        current.last_digest = digest
        return {"status": "accepted", "preferences": _state(owner, owner_state.generation, current)}
