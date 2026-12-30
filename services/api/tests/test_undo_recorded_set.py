from copy import deepcopy
from typing import Any
from uuid import UUID, uuid4

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import Engine, select
from sqlalchemy.orm import Session

from daily_motion.accounts import initialize_account
from daily_motion.auth import verified_owner
from daily_motion.config import settings
from daily_motion.main import app
from daily_motion.models import ObservationRevision
from tests.test_active_workout_editing import client as client
from tests.test_active_workout_editing import command, push
from tests.test_supersets import snapshot7
from tests.test_sync import record
from tests.test_workout_measurements import manifest, measured_exercise, measured_record


def undo(source: dict[str, Any], observed: dict[str, Any], revision: int) -> dict[str, Any]:
    return command(
        source,
        "undo_recorded_set",
        revision,
        session_exercise_id=observed["session_exercise_id"],
        set_id=observed["set_id"],
    )


def test_historical_undo_preserves_revisions_and_blocks_stale_observations_and_snapshots(
    client: TestClient, create_body: dict[str, Any], owner: UUID, admin_engine: Engine
) -> None:
    assert push(client, create_body, 7)["accepted_revision"] == 1
    first = record(create_body).model_dump(mode="json")
    second = record(create_body, 2, 1, 2).model_dump(mode="json")
    assert push(client, first, 7)["accepted_revision"] == 2
    assert push(client, second, 7)["accepted_revision"] == 3
    assert push(client, command(create_body, "complete_session", 3), 7)["accepted_revision"] == 4
    before = snapshot7(client, create_body)["roots"][0]
    old_snapshot = manifest(client, create_body, 7)
    correction = command(
        create_body,
        "correct_set",
        4,
        **{**first["payload"], "correction_reason": "Counted again"},
    )
    removal = undo(create_body, first["payload"], 4)
    assert (
        client.post(
            "/v6/sync/push", json={"schema_version": 6, "operations": [removal]}
        ).status_code
        == 422
    )
    accepted = push(client, removal, 7)
    assert accepted["accepted_revision"] == 5
    assert push(client, removal, 7) == dict(accepted, status="duplicate")
    assert push(client, correction, 7)["status"] == "conflict"
    assert (
        push(client, dict(correction, expected_revision=5, mutation_id=str(uuid4())), 7)["error"][
            "code"
        ]
        == "invalid_transition"
    )
    assert (
        push(client, dict(removal, expected_revision=5, mutation_id=str(uuid4())), 7)["error"][
            "code"
        ]
        == "invalid_transition"
    )
    assert (
        push(client, undo(create_body, second["payload"], 5), 7)["error"]["code"]
        == "last_attempted_set"
    )
    for version in (1, 3, 5, 6):
        assert client.get(f"/v{version}/me").status_code == 426
    assert client.get("/v7/sync/pull", params={"cursor": old_snapshot["cursor"]}).status_code == 409
    assert (
        client.get(
            "/v7/sync/bootstrap/validate", params={"token": old_snapshot["token"]}
        ).status_code
        == 409
    )
    after = snapshot7(client, create_body)["roots"][0]
    expected = deepcopy(before)
    expected["revision"] = 5
    expected["exercises"][0]["sets"][0]["observation"] = None
    assert after == expected
    with Session(admin_engine) as db:
        revisions = db.scalars(
            select(ObservationRevision)
            .where(
                ObservationRevision.owner_id == owner,
                ObservationRevision.set_id == UUID(first["payload"]["set_id"]),
            )
            .order_by(ObservationRevision.revision)
        ).all()
        assert [entry.revision for entry in revisions] == [2, 5]
        assert revisions[0].payload["actual"] == first["payload"]["actual"]
        assert revisions[1].payload == {
            **removal["payload"],
            "command": "undo_recorded_set",
            "recorded_at": removal["recorded_at"],
            "occurred_at": removal["occurred_at"],
        }


@pytest.mark.parametrize(
    ("kind", "actual"),
    [
        ("duration", {"duration": {"value": "45", "unit": "s"}}),
        ("distance", {"distance": {"value": "30", "unit": "m"}}),
    ],
)
def test_active_measured_set_can_be_deliberately_recorded_again(
    client: TestClient, create_body: dict[str, Any], kind: str, actual: dict[str, Any]
) -> None:
    assert push(client, create_body, 7)["accepted_revision"] == 1
    exercise = measured_exercise(create_body, kind)
    assert (
        push(client, command(create_body, "add_measured_exercise", 1, exercise=exercise), 7)[
            "accepted_revision"
        ]
        == 2
    )
    load = None if kind == "duration" else {"value": "20", "unit": "kg", "basis": "total_external"}
    observed = measured_record(create_body, exercise, 2, dict(actual, load=load))
    assert push(client, observed, 7)["accepted_revision"] == 3
    assert push(client, undo(create_body, observed["payload"], 3), 7)["accepted_revision"] == 4
    assert (
        snapshot7(client, create_body)["roots"][0]["exercises"][1]["sets"][0]["observation"] is None
    )
    assert push(client, observed, 7)["status"] == "duplicate"
    assert (
        push(client, measured_record(create_body, exercise, 4, dict(actual, load=load)), 7)[
            "accepted_revision"
        ]
        == 5
    )


def test_undo_preserves_owner_and_showcase_admission(
    client: TestClient, create_body: dict[str, Any], owner: UUID, monkeypatch: pytest.MonkeyPatch
) -> None:
    assert push(client, create_body, 7)["accepted_revision"] == 1
    observed = record(create_body).model_dump(mode="json")
    assert push(client, observed, 7)["accepted_revision"] == 2
    removal = undo(create_body, observed["payload"], 2)
    monkeypatch.setattr(settings(), "environment", "production")
    denied = client.post("/v7/sync/push", json={"schema_version": 7, "operations": [removal]})
    assert denied.status_code == 426
    monkeypatch.setattr(settings(), "environment", "test")
    foreign = uuid4()
    monkeypatch.setitem(app.dependency_overrides, verified_owner, lambda: foreign)
    initialize_account(foreign)
    assert push(client, removal, 7)["status"] == "conflict"
    monkeypatch.setitem(app.dependency_overrides, verified_owner, lambda: owner)
    assert push(client, removal, 7)["accepted_revision"] == 3
