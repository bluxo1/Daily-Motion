"""Private notes, separate from workout projections and sync receipts."""

import hashlib
from typing import Annotated, Any, Literal
from uuid import UUID

from fastapi import HTTPException
from pydantic import BaseModel, ConfigDict, Field, field_validator
from sqlalchemy.orm import Session

from daily_motion.contracts import canonical_json
from daily_motion.db import CURRENT_SYNC_CONTRACT
from daily_motion.models import Workout, WorkoutNote
from daily_motion.sync import next_transaction, owner_guard

NoteBody = Annotated[str, Field(strict=True, min_length=1, max_length=1000)]
Revision = Annotated[int, Field(strict=True, ge=0, le=9007199254740991)]


class PrivateNoteCommand(BaseModel):
    model_config = ConfigDict(extra="forbid")

    expected_generation: UUID
    expected_revision: Revision
    mutation_id: UUID
    body: NoteBody | None

    @field_validator("body")
    @classmethod
    def plain_text(cls, body: str | None) -> str | None:
        if body is not None and (
            not body.strip()
            or any(
                (ord(c) < 32 and c not in "\n\t") or ord(c) == 127 or 0xD800 <= ord(c) <= 0xDFFF
                for c in body
            )
        ):
            raise ValueError("Expected canonical plain text or null")
        return body


class PrivateNoteState(BaseModel):
    model_config = ConfigDict(extra="forbid")

    owner_id: UUID
    session_id: UUID
    generation: UUID
    revision: Revision
    body: NoteBody | None


class PrivateNoteResult(BaseModel):
    model_config = ConfigDict(extra="forbid")

    status: Literal["accepted", "duplicate", "conflict"]
    note: PrivateNoteState


def _snapshot(
    owner: UUID, workout: UUID, generation: UUID, note: WorkoutNote | None
) -> dict[str, Any]:
    return {
        "owner_id": owner,
        "session_id": workout,
        "generation": generation,
        "revision": 0 if note is None else note.revision,
        "body": None if note is None else note.body,
    }


def _find(db: Session, owner: UUID, workout: UUID) -> WorkoutNote | None:
    if db.get(Workout, (owner, workout)) is None:
        raise HTTPException(404, detail={"code": "workout_note_unavailable"})
    return db.get(WorkoutNote, (owner, workout))


def read_note(owner: UUID, workout: UUID) -> dict[str, Any]:
    with next_transaction(owner) as db:
        state = owner_guard(db, owner, CURRENT_SYNC_CONTRACT)
        return _snapshot(owner, workout, state.generation, _find(db, owner, workout))


def write_note(owner: UUID, workout: UUID, command: PrivateNoteCommand) -> dict[str, Any]:
    digest = hashlib.sha256(canonical_json(command.model_dump(mode="json")).encode()).hexdigest()
    with next_transaction(owner) as db:
        state = owner_guard(db, owner, CURRENT_SYNC_CONTRACT)
        note = _find(db, owner, workout)
        snapshot = _snapshot(owner, workout, state.generation, note)
        if state.generation != command.expected_generation:
            return {"status": "conflict", "note": snapshot}
        if note is not None and note.last_mutation_id == command.mutation_id:
            if note.last_digest != digest:
                raise HTTPException(409, detail={"code": "mutation_digest_mismatch"})
            return {"status": "duplicate", "note": snapshot}
        if command.expected_revision != snapshot["revision"]:
            return {"status": "conflict", "note": snapshot}
        if note is None:
            note = WorkoutNote(owner_id=owner, session_id=workout, revision=0)
            db.add(note)
        note.revision += 1
        note.body = command.body
        note.last_mutation_id = command.mutation_id
        note.last_digest = digest
        return {"status": "accepted", "note": _snapshot(owner, workout, state.generation, note)}
