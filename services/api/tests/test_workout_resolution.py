from typing import Any
from uuid import UUID, uuid4

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import Engine
from sqlalchemy.orm import Session

from daily_motion.auth import verified_owner
from daily_motion.contracts import Operation, RootProjection
from daily_motion.main import app
from daily_motion.models import Change, OwnerState, RetiredId, Workout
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


def save_both(request: dict[str, Any]) -> dict[str, Any]:
    return {**request, "command": "save_both", "copied_workout_id": str(uuid4())}


def test_save_both_preserves_source_and_publishes_independent_copy(
    owner: UUID, create_body: dict[str, Any]
) -> None:
    request = save_both(branches(owner, create_body))
    source_id = create_body["aggregate_id"]
    copy_id = request["copied_workout_id"]
    local = request["local"]
    sets = local["exercises"][0]["sets"]
    sets[1]["observation"] = {
        **sets[0]["observation"],
        "set_id": sets[1]["set_id"],
        "completion_seq": 2,
        "correction_reason": "Checked against the notebook",
    }
    old = bootstrap(owner)
    before = snapshot_page(owner, old["token"], 0)["roots"][0]
    app.dependency_overrides[verified_owner] = lambda: owner
    try:
        with TestClient(app) as client:
            first = client.post(PATH, json=request)
            assert first.status_code == 200, first.text
            accepted = first.json()
            assert accepted["status"] == "accepted"
            assert accepted["aggregate_id"] == source_id
            assert accepted["accepted_revision"] == 3
            assert accepted["copied_workout_id"] == copy_id
            assert accepted["copied_revision"] == 1
            assert client.post(PATH, json=request).json() == dict(accepted, status="duplicate")
            assert (
                client.post(PATH, json={**request, "copied_workout_id": str(uuid4())}).json()[
                    "error"
                ]["code"]
                == "mutation_digest_mismatch"
            )
            assert me(owner)["position"] == 4
            assert (
                client.get("/v1/sync/pull", params={"cursor": old["cursor"]}).json()["detail"][
                    "code"
                ]
                == "bootstrap_required"
            )
            fresh = bootstrap(owner)
            roots = {
                root["aggregate_id"]: root
                for root in snapshot_page(owner, fresh["token"], 0)["roots"]
            }
            assert roots.keys() == {source_id, copy_id}
            assert roots[source_id] == before
            copied = roots[copy_id]
            assert copied == dict(
                local, aggregate_id=copy_id, revision=1, exercises=copied["exercises"]
            )
            origin_ids = {source_id}
            copied_ids = {copy_id}
            for original_exercise, copied_exercise in zip(
                local["exercises"], copied["exercises"], strict=True
            ):
                original_id = original_exercise["session_exercise_id"]
                exercise_id = copied_exercise["session_exercise_id"]
                origin_ids.add(original_id)
                copied_ids.add(exercise_id)
                assert copied_exercise == dict(
                    original_exercise, session_exercise_id=exercise_id, sets=copied_exercise["sets"]
                )
                for original_set, copied_set in zip(
                    original_exercise["sets"], copied_exercise["sets"], strict=True
                ):
                    origin_ids.add(original_set["set_id"])
                    copied_ids.add(copied_set["set_id"])
                    observation = original_set["observation"]
                    if observation is not None:
                        observation = dict(
                            observation,
                            session_exercise_id=exercise_id,
                            set_id=copied_set["set_id"],
                        )
                    assert RootProjection.model_validate(
                        {
                            **copied,
                            "exercises": [dict(copied_exercise, sets=[copied_set])],
                        }
                    ) == RootProjection.model_validate(
                        {
                            **copied,
                            "exercises": [
                                dict(
                                    copied_exercise,
                                    sets=[
                                        dict(
                                            original_set,
                                            set_id=copied_set["set_id"],
                                            observation=observation,
                                        )
                                    ],
                                )
                            ],
                        }
                    )
            assert not origin_ids & copied_ids
            assert len(copied_ids) == len(origin_ids)
            with next_transaction(owner) as db:
                event = db.get(Change, (owner, 4))
                assert event is not None
                assert str(event.session_id) == copy_id
                assert event.body["source_workout_id"] == source_id
                assert event.body["source_revision"] == 3
            assert (
                accept(
                    owner, command(dict(create_body, aggregate_id=copy_id), "complete_session", 1)
                )["status"]
                == "accepted"
            )
            response = client.get("/v1/sync/pull", params={"cursor": fresh["cursor"]})
            assert response.json()["changes"][0]["operation"]["aggregate_id"] == copy_id
    finally:
        app.dependency_overrides.pop(verified_owner, None)


@pytest.mark.parametrize("retired", [False, True])
def test_save_both_rejects_reused_copy_id(
    owner: UUID, create_body: dict[str, Any], retired: bool
) -> None:
    request = save_both(branches(owner, create_body))
    if retired:
        with next_transaction(owner) as db:
            db.add(RetiredId(owner_id=owner, id=UUID(request["copied_workout_id"])))
    else:
        request["copied_workout_id"] = create_body["payload"]["exercises"][0]["sets"][0]["set_id"]
    app.dependency_overrides[verified_owner] = lambda: owner
    try:
        with TestClient(app) as client:
            result = client.post(PATH, json=request).json()
            assert result["error"]["code"] == ("retired_id" if retired else "duplicate_id")
        assert me(owner)["position"] == 3
    finally:
        app.dependency_overrides.pop(verified_owner, None)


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


@pytest.mark.parametrize("action", ["keep_local", "keep_remote", "save_both"])
def test_resolution_rejects_stale_revision_and_generation(
    owner: UUID, create_body: dict[str, Any], action: str
) -> None:
    request = branches(owner, create_body)
    if action == "keep_remote":
        request = keep_remote(request)
    elif action == "save_both":
        request = save_both(request)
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


@pytest.mark.parametrize("action", ["keep_local", "keep_remote", "save_both"])
def test_resolution_denies_unauthenticated_and_cross_owner_requests(
    owner: UUID, admin_engine: Engine, create_body: dict[str, Any], action: str
) -> None:
    request = branches(owner, create_body)
    if action == "keep_remote":
        request = keep_remote(request)
    elif action == "save_both":
        request = save_both(request)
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


@pytest.mark.parametrize("copy", [False, True])
def test_snapshot_capacity_failure_rolls_back_resolution(
    owner: UUID, create_body: dict[str, Any], monkeypatch: pytest.MonkeyPatch, copy: bool
) -> None:
    request = branches(owner, create_body)
    if copy:
        request = save_both(request)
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
                if copy:
                    with next_transaction(owner) as db:
                        assert db.get(Workout, (owner, UUID(request["copied_workout_id"]))) is None
                patch.undo()
                assert client.post(PATH, json=request).json()["status"] == "accepted"
        finally:
            app.dependency_overrides.pop(verified_owner, None)
