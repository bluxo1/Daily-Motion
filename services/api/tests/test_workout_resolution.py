from typing import Any
from uuid import UUID, uuid4

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import Engine
from sqlalchemy.orm import Session

from daily_motion.auth import verified_owner
from daily_motion.contracts import Operation, RootProjection
from daily_motion.main import app
from daily_motion.models import OwnerState, Workout
from daily_motion.sync import accept, bootstrap, me, next_transaction, projection, snapshot_page
from tests.test_sync import command, record

PATH = "/v4/sync/workout-resolution"


def branches(owner: UUID, body: dict[str, Any]) -> dict[str, Any]:
    create = Operation.model_validate(body)
    accept(owner, create)
    accept(owner, record(body))
    with next_transaction(owner) as db:
        workout = db.get(Workout, (owner, create.aggregate_id))
        assert workout is not None
        local = projection(db, owner, workout)
    local["exercises"][0]["sets"][0]["observation"]["actual"]["reps"] = 7
    accept(owner, command(body, "complete_session", 2))
    return {
        "command": "keep_local",
        "mutation_id": str(uuid4()),
        "expected_generation": me(owner)["generation"],
        "expected_revision": 3,
        "local": local,
    }


def keep_remote(request: dict[str, Any]) -> dict[str, Any]:
    return {
        **{key: value for key, value in request.items() if key != "local"},
        "command": "keep_remote",
        "aggregate_id": request["local"]["aggregate_id"],
        "confirmed": True,
    }


def test_keep_remote_requires_confirmation_and_preserves_authoritative_workout(
    owner: UUID, create_body: dict[str, Any]
) -> None:
    request = keep_remote(branches(owner, create_body))
    previous = bootstrap(owner)
    before = snapshot_page(owner, previous["token"], 0)["roots"][0]
    app.dependency_overrides[verified_owner] = lambda: owner
    try:
        with TestClient(app) as client:
            unconfirmed = {key: value for key, value in request.items() if key != "confirmed"}
            assert client.post(PATH, json=unconfirmed).status_code == 422
            for value in (False, 1, "true"):
                assert client.post(PATH, json={**request, "confirmed": value}).status_code == 422
            assert me(owner)["position"] == 3
            first = client.post(PATH, json=request)
            assert first.status_code == 200, first.text
            accepted = first.json()
            assert accepted["status"] == "accepted"
            assert accepted["accepted_revision"] == 4
            assert client.post(PATH, json=request).json() == dict(accepted, status="duplicate")
            assert (
                client.get("/v1/sync/pull", params={"cursor": previous["cursor"]}).status_code
                == 409
            )
            fresh = bootstrap(owner)
            assert snapshot_page(owner, fresh["token"], 0)["roots"] == [dict(before, revision=4)]
            assert me(owner)["position"] == 4
    finally:
        app.dependency_overrides.pop(verified_owner, None)


def test_resolution_publishes_snapshot_and_replays_receipt(
    owner: UUID, create_body: dict[str, Any]
) -> None:
    request = branches(owner, create_body)
    old = bootstrap(owner)
    app.dependency_overrides[verified_owner] = lambda: owner
    try:
        with TestClient(app) as client:
            first = client.post(PATH, json=request)
            assert first.status_code == 200, first.text
            accepted = first.json()
            assert accepted["status"] == "accepted"
            assert accepted["accepted_revision"] == 4
            replay = client.post(PATH, json=request).json()
            assert replay == dict(accepted, status="duplicate")
            different = client.post(PATH, json={**request, "expected_revision": 4}).json()
            assert different["error"]["code"] == "mutation_digest_mismatch"

            identity = client.get("/v1/me").json()
            assert identity["position"] == identity["minimum_position"] == 4
            blocked = client.get("/v1/sync/pull", params={"cursor": old["cursor"]})
            assert blocked.status_code == 409
            assert blocked.json()["detail"]["code"] == "bootstrap_required"
            fresh = bootstrap(owner)
            root = snapshot_page(owner, fresh["token"], 0)["roots"][0]
            assert RootProjection.model_validate(root) == RootProjection.model_validate(
                dict(request["local"], revision=4)
            )
            assert accept(owner, command(create_body, "abandon_session", 4))["status"] == "accepted"
            changes = client.get("/v1/sync/pull", params={"cursor": fresh["cursor"]}).json()
            assert [change["operation"]["command"] for change in changes["changes"]] == [
                "abandon_session"
            ]
    finally:
        app.dependency_overrides.pop(verified_owner, None)


@pytest.mark.parametrize("remote", [False, True])
def test_resolution_rejects_stale_revision_and_generation(
    owner: UUID, create_body: dict[str, Any], remote: bool
) -> None:
    request = branches(owner, create_body)
    if remote:
        request = keep_remote(request)
    app.dependency_overrides[verified_owner] = lambda: owner
    try:
        with TestClient(app) as client:
            stale = client.post(PATH, json={**request, "expected_revision": 2}).json()
            assert stale["status"] == "conflict"
            assert stale["current_revision"] == 3
            wrong_timeline = client.post(
                PATH,
                json={
                    **request,
                    "mutation_id": str(uuid4()),
                    "expected_generation": str(uuid4()),
                },
            ).json()
            assert wrong_timeline["error"]["code"] == "generation_conflict"
        assert me(owner)["position"] == 3
        assert me(owner)["minimum_position"] == 0
    finally:
        app.dependency_overrides.pop(verified_owner, None)


@pytest.mark.parametrize("remote", [False, True])
def test_resolution_denies_unauthenticated_and_cross_owner_requests(
    owner: UUID, admin_engine: Engine, create_body: dict[str, Any], remote: bool
) -> None:
    request = branches(owner, create_body)
    if remote:
        request = keep_remote(request)
    peer = uuid4()
    generation = uuid4()
    with Session(admin_engine) as db, db.begin():
        db.add(OwnerState(owner_id=peer, generation=generation))
    with TestClient(app) as client:
        assert client.post(PATH, json=request).status_code in (401, 403)
        app.dependency_overrides[verified_owner] = lambda: peer
        try:
            result = client.post(PATH, json={**request, "expected_generation": str(generation)})
            assert result.status_code == 200
            assert result.json()["error"]["code"] == "not_found"
        finally:
            app.dependency_overrides.pop(verified_owner, None)
    assert me(owner)["position"] == 3


def test_snapshot_capacity_failure_rolls_back_resolution(
    owner: UUID, create_body: dict[str, Any], monkeypatch: pytest.MonkeyPatch
) -> None:
    request = branches(owner, create_body)
    with monkeypatch.context() as patch:
        patch.setattr("daily_motion.sync.SNAPSHOT_LIMIT", 1)
        app.dependency_overrides[verified_owner] = lambda: owner
        try:
            with TestClient(app) as client:
                failure = client.post(PATH, json=request)
                assert failure.status_code == 413
                assert failure.json()["detail"]["code"] == "snapshot_capacity"
                assert me(owner)["position"] == 3
                assert me(owner)["minimum_position"] == 0
                patch.undo()
                assert client.post(PATH, json=request).json()["status"] == "accepted"
        finally:
            app.dependency_overrides.pop(verified_owner, None)
