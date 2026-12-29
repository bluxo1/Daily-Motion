from typing import Any
from uuid import UUID, uuid4

from fastapi.testclient import TestClient
from sqlalchemy import Engine, text

from daily_motion.accounts import initialize_account, mark_account_retired
from daily_motion.auth import verified_owner
from daily_motion.main import app
from daily_motion.sync import next_transaction, owner_guard
from tests.test_active_workout_editing import client as client
from tests.test_active_workout_editing import push


def note_path(client: TestClient, workout: dict[str, Any]) -> str:
    assert push(client, workout)["status"] == "accepted"
    return f"/v4/workout-notes/{workout['aggregate_id']}"


def command(state: dict[str, Any], body: str | None) -> dict[str, Any]:
    return {
        "body": body,
        "mutation_id": str(uuid4()),
        "expected_generation": state["generation"],
        "expected_revision": state["revision"],
    }


def test_note_revision_retry_clear_and_legacy_feed(
    client: TestClient, create_body: dict[str, Any], admin_engine: Engine
) -> None:
    path = note_path(client, create_body)
    baseline = client.get("/v1/sync/pull").json()
    empty = client.get(path).json()
    assert empty["body"] is None and empty["revision"] == 0
    original = command(empty, "Private training cue")
    accepted = client.put(path, json=original).json()
    assert accepted["status"] == "accepted"
    assert accepted["note"] == {**empty, "body": "Private training cue", "revision": 1}
    assert client.put(path, json=original).json() == {**accepted, "status": "duplicate"}
    assert client.put(path, json={**original, "body": "Changed body"}).status_code == 409
    assert client.put(path, json=command(empty, "Stale note")).json() == {
        **accepted,
        "status": "conflict",
    }
    cleared = client.put(path, json=command(accepted["note"], None)).json()
    assert cleared["note"]["body"] is None and cleared["note"]["revision"] == 2
    assert client.get(path).json() == cleared["note"]
    assert client.get("/v1/sync/pull").json() == baseline
    with admin_engine.connect() as db:
        assert db.execute(text("SELECT body, revision FROM training.workout_notes")).one() == (
            None,
            2,
        )


def test_note_isolation_generation_and_erasure(
    client: TestClient, create_body: dict[str, Any], owner: UUID, admin_engine: Engine
) -> None:
    path = note_path(client, create_body)
    initial = client.get(path).json()
    saved = client.put(path, json=command(initial, "Owner-only content")).json()
    other = uuid4()
    initialize_account(other)
    app.dependency_overrides[verified_owner] = lambda: other
    assert client.get(path).status_code == 404
    assert client.put(path, json=command(initial, "Cross-owner attempt")).status_code == 404
    with next_transaction(other) as db:
        assert db.scalar(text("SELECT count(*) FROM training.workout_notes")) == 0
    app.dependency_overrides[verified_owner] = lambda: owner
    with next_transaction(owner) as db:
        state = owner_guard(db, owner, 6)
        state.generation = uuid4()
    response = client.put(path, json=command(saved["note"], "Before restore")).json()
    assert response["status"] == "conflict"
    assert response["note"]["body"] == "Owner-only content"
    assert response["note"]["generation"] != saved["note"]["generation"]
    mark_account_retired(owner)
    assert client.get(path).status_code == 403
    with admin_engine.connect() as db:
        assert db.scalar(text("SELECT count(*) FROM training.workout_notes")) == 0


def test_note_validation_does_not_echo_private_input(
    client: TestClient, create_body: dict[str, Any]
) -> None:
    path = note_path(client, create_body)
    state = client.get(path).json()
    for text_body in ("private marker" * 101, "private marker\x00", " "):
        response = client.put(path, json=command(state, text_body))
        assert response.status_code == 422
        assert "private marker" not in response.text
        assert response.headers["cache-control"] == "private, no-store"
    assert client.get(path).json() == state
