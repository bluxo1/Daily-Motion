from collections.abc import Iterator
from copy import deepcopy
from typing import Any
from uuid import UUID, uuid4

import pytest
from fastapi import HTTPException
from fastapi.testclient import TestClient
from sqlalchemy import Engine, text
from sqlalchemy.exc import ProgrammingError

from daily_motion.accounts import initialize_account, mark_account_retired
from daily_motion.auth import verified_owner
from daily_motion.config import settings
from daily_motion.main import app
from daily_motion.workout_editing_contracts import RootProjection5
from tests.test_sync import record


@pytest.fixture
def client(owner: UUID) -> Iterator[TestClient]:
    app.dependency_overrides[verified_owner] = lambda: owner
    try:
        with TestClient(app) as client:
            yield client
    finally:
        app.dependency_overrides.pop(verified_owner, None)


def command(source: dict[str, Any], kind: str, revision: int, **payload: Any) -> dict[str, Any]:
    return dict(
        source, command=kind, expected_revision=revision, mutation_id=str(uuid4()), payload=payload
    )


def push(client: TestClient, operation: dict[str, Any], version: int = 5) -> dict[str, Any]:
    response = client.post(
        f"/v{version}/sync/push", json={"schema_version": version, "operations": [operation]}
    )
    assert response.status_code == 200, response.text
    return response.json()["results"][0]


def snapshot(client: TestClient, operation: dict[str, Any]) -> dict[str, Any]:
    manifest = client.post(
        "/v5/sync/bootstrap", json={"installation_id": operation["installation_id"]}
    )
    assert manifest.status_code == 200, manifest.text
    page = client.get("/v5/sync/bootstrap/pages/0", params={"token": manifest.json()["token"]})
    assert page.status_code == 200, page.text
    assert "routines" in page.json()
    return page.json()


def test_empty_workout_raises_floor_only_when_accepted(
    client: TestClient, create_body: dict[str, Any], owner: UUID, database: Engine
) -> None:
    request = {"installation_id": create_body["installation_id"]}
    token = client.post("/v1/sync/bootstrap", json=request).json()["token"]
    empty = command(
        create_body, "create_empty_session", 0, name="Empty", timezone="UTC", exercises=[]
    )
    assert client.get("/v5/me").status_code == 200
    assert client.get("/v5/me", headers={"X-DM-Contract": "3"}).status_code == 426
    invalid = dict(empty, command="create_session")
    for version in (1, 3, 5):
        assert (
            client.post(
                f"/v{version}/sync/push", json={"schema_version": version, "operations": [invalid]}
            ).status_code
            == 422
        )
    assert client.get("/v1/me").status_code == 200
    accepted = push(client, empty)
    assert accepted["accepted_revision"] == 1
    assert push(client, empty) == dict(accepted, status="duplicate")
    for version in (1, 3):
        for route in ("me", "sync/pull", "sync/bootstrap/pages/0", "sync/bootstrap/validate"):
            response = client.get(f"/v{version}/{route}", params={"token": token})
            assert response.status_code == 426, response.text
        assert client.post(f"/v{version}/sync/bootstrap", json=request).status_code == 426
        assert (
            client.post(
                f"/v{version}/sync/push",
                json={"schema_version": version, "operations": [create_body]},
            ).status_code
            == 426
        )
    assert client.get("/v5/sync/bootstrap/pages/0", params={"token": token}).status_code == 409
    assert client.get("/v4/account/training-preferences").status_code == 200
    root = snapshot(client, empty)["roots"][0]
    assert root["exercises"] == [] and root["status"] == "active"
    assert push(client, command(empty, "complete_session", 1))["error"]["code"] == "empty_session"
    assert push(client, command(empty, "abandon_session", 1))["status"] == "accepted"
    assert client.get("/v1/me").status_code == 426
    assert snapshot(client, empty)["roots"][0]["status"] == "abandoned"
    with database.begin() as db:
        db.execute(text("SELECT set_config('app.owner_id', :owner, true)"), {"owner": str(owner)})
        db.execute(text("SELECT set_config('app.server_sync_contract', '3', true)"))
        assert db.scalar(text("SELECT count(*) FROM training.owner_state")) == 0
        with (
            pytest.raises(ProgrammingError, match="violates row-level security"),
            db.begin_nested(),
        ):
            db.execute(
                text(
                    "INSERT INTO training.account_retirements (owner_id, retired_at) "
                    "VALUES (:owner, now())"
                ),
                {"owner": str(owner)},
            )
    assert initialize_account(owner)["schema_version"] == 1
    mark_account_retired(owner)
    assert client.get("/v5/me").status_code == 403


def test_active_exercise_edits_preserve_sets_and_detect_stale_clients(
    client: TestClient, create_body: dict[str, Any]
) -> None:
    assert push(client, create_body, 1)["status"] == "accepted"
    assert push(client, record(create_body).model_dump(mode="json"), 1)["status"] == "accepted"
    (original,) = create_body["payload"]["exercises"]
    additional = deepcopy(original)
    additional["session_exercise_id"] = str(uuid4())
    for item in additional["sets"]:
        item["set_id"] = str(uuid4())
    add = command(create_body, "add_exercise", 2, exercise=additional)
    assert push(client, add)["accepted_revision"] == 3
    order = [additional["session_exercise_id"], original["session_exercise_id"]]
    assert (
        push(client, command(create_body, "reorder_exercises", 2, exercise_ids=order))["status"]
        == "conflict"
    )
    invalid = command(create_body, "reorder_exercises", 3, exercise_ids=[order[0], order[0]])
    assert push(client, invalid)["error"]["code"] == "invalid_exercise_order"
    assert (
        push(client, command(create_body, "reorder_exercises", 3, exercise_ids=order))[
            "accepted_revision"
        ]
        == 4
    )
    replacement = deepcopy(additional)
    replacement["session_exercise_id"] = str(uuid4())
    for item in replacement["sets"]:
        item["set_id"] = str(uuid4())
    invalid = command(
        create_body,
        "substitute_exercise",
        4,
        exercise_id=order[1],
        exercise=additional,
        reason="Equipment unavailable",
    )
    assert push(client, invalid)["error"]["code"] == "duplicate_id"
    root = snapshot(client, create_body)["roots"][0]
    assert all("skipped" not in item for item in root["exercises"])
    substitute = command(
        create_body,
        "substitute_exercise",
        4,
        exercise_id=order[1],
        exercise=replacement,
        reason="Equipment unavailable",
    )
    first = push(client, substitute)
    assert push(client, substitute) == dict(first, status="duplicate")
    assert (
        push(client, command(create_body, "skip_exercise", 5, exercise_id=order[0]))[
            "accepted_revision"
        ]
        == 6
    )
    root = snapshot(client, create_body)["roots"][0]
    extra, preserved, substituted = root["exercises"]
    assert extra["skipped"] and preserved["skipped"]
    assert [extra["session_exercise_id"], preserved["session_exercise_id"]] == order
    assert preserved["sets"][0]["observation"]["actual"]["reps"] == 5
    assert substituted["replaces_exercise_id"] == order[1]
    assert substituted["substitution_reason"] == "Equipment unavailable"
    assert substituted["sets"][0]["observation"] is None
    result = client.get("/v5/sync/pull")
    assert result.status_code == 200, result.text
    assert [entry["revision"] for entry in result.json()["changes"]] == list(range(1, 7))
    assert push(client, command(create_body, "complete_session", 6))["accepted_revision"] == 7
    assert (
        push(client, command(create_body, "skip_exercise", 7, exercise_id=order[1]))["error"][
            "code"
        ]
        == "invalid_transition"
    )


def test_hosted_admission_rejects_whole_mixed_batch(
    client: TestClient, create_body: dict[str, Any], monkeypatch: pytest.MonkeyPatch
) -> None:
    empty = command(
        create_body, "create_empty_session", 0, name="Empty", timezone="UTC", exercises=[]
    )
    legacy = {**create_body, "aggregate_id": str(uuid4())}
    monkeypatch.setenv("DM_ENVIRONMENT", "production")
    settings.cache_clear()
    try:
        response = client.post(
            "/v5/sync/push", json={"schema_version": 5, "operations": [legacy, empty]}
        )
        assert response.status_code == 426
        assert client.get("/v1/me").json()["position"] == 0
    finally:
        settings.cache_clear()


STRUCTURAL_PATH = "/v5/sync/workout-resolution"


def structural_branches(
    client: TestClient, create_body: dict[str, Any]
) -> tuple[dict[str, Any], dict[str, Any]]:
    assert push(client, create_body, 1)["accepted_revision"] == 1
    assert push(client, record(create_body).model_dump(mode="json"), 1)["accepted_revision"] == 2
    local = snapshot(client, create_body)["roots"][0]
    (original,) = create_body["payload"]["exercises"]
    remote = deepcopy(original)
    remote["name"] = "Server replacement"
    remote["session_exercise_id"] = str(uuid4())
    for item in remote["sets"]:
        item["set_id"] = str(uuid4())
    substitution = command(
        create_body,
        "substitute_exercise",
        2,
        exercise_id=original["session_exercise_id"],
        exercise=remote,
        reason="Equipment unavailable",
    )
    assert push(client, substitution)["accepted_revision"] == 3
    before = snapshot(client, create_body)["roots"][0]
    alternate = deepcopy(local["exercises"][0])
    alternate["name"] = "Local addition"
    alternate["session_exercise_id"] = str(uuid4())
    for item in alternate["sets"]:
        item["set_id"] = str(uuid4())
        item["observation"] = None
    local["exercises"].insert(0, alternate)
    request = {
        "command": "keep_local_with_backup",
        "confirmed": True,
        "mutation_id": str(uuid4()),
        "expected_revision": 3,
        "expected_generation": client.get("/v5/me").json()["generation"],
        "copied_workout_id": str(uuid4()),
        "local": local,
    }
    return request, before


def test_confirmed_structural_keep_local_retains_displaced_workout(
    client: TestClient, create_body: dict[str, Any]
) -> None:
    request, before = structural_branches(client, create_body)
    for confirmation in (False, 1, "true"):
        assert (
            client.post(STRUCTURAL_PATH, json={**request, "confirmed": confirmation}).status_code
            == 422
        )
    assert client.post("/v4/sync/workout-resolution", json=request).status_code == 422
    cursor = client.get("/v5/sync/pull").json()["next_cursor"]
    accepted = client.post(STRUCTURAL_PATH, json=request)
    assert accepted.status_code == 200, accepted.text
    result = accepted.json()
    assert result["status"] == "accepted"
    assert result["accepted_revision"] == 4
    assert result["copied_workout_id"] == request["copied_workout_id"]
    assert client.post(STRUCTURAL_PATH, json=request).json() == dict(result, status="duplicate")
    assert (
        client.post(STRUCTURAL_PATH, json={**request, "copied_workout_id": str(uuid4())}).json()[
            "error"
        ]["code"]
        == "mutation_digest_mismatch"
    )
    assert client.get("/v5/sync/pull", params={"cursor": cursor}).status_code == 409
    roots = {root["aggregate_id"]: root for root in snapshot(client, create_body)["roots"]}
    assert len(roots) == 2
    assert RootProjection5.model_validate(roots[create_body["aggregate_id"]]) == (
        RootProjection5.model_validate({**request["local"], "revision": 4})
    )
    saved = roots[request["copied_workout_id"]]
    assert saved["revision"] == 1
    old, replacement = saved["exercises"]
    assert replacement["replaces_exercise_id"] == old["session_exercise_id"]
    assert replacement["substitution_reason"] == "Equipment unavailable"
    for copy, source in zip(saved["exercises"], before["exercises"], strict=True):
        assert copy["session_exercise_id"] != source["session_exercise_id"]
        assert copy["name"] == source["name"]
        for item, original in zip(copy["sets"], source["sets"], strict=True):
            assert item["set_id"] != original["set_id"]
            if original["observation"] is not None:
                assert item["observation"] == {
                    **original["observation"],
                    "set_id": item["set_id"],
                    "session_exercise_id": copy["session_exercise_id"],
                }


def test_structural_keep_local_rejects_stale_collision_and_rolls_back(
    client: TestClient, create_body: dict[str, Any], monkeypatch: pytest.MonkeyPatch
) -> None:
    request, before = structural_branches(client, create_body)
    for override, code in (
        ({"expected_revision": 2}, "revision_conflict"),
        ({"expected_generation": str(uuid4())}, "generation_conflict"),
        ({"copied_workout_id": create_body["aggregate_id"]}, "duplicate_id"),
    ):
        rejected = client.post(
            STRUCTURAL_PATH, json={**request, **override, "mutation_id": str(uuid4())}
        )
        assert rejected.json()["error"]["code"] == code
    changed = deepcopy(request)
    changed["mutation_id"] = str(uuid4())
    changed["local"]["exercises"][1]["sets"][0]["planned"]["reps"] = 9
    assert (
        client.post(STRUCTURAL_PATH, json=changed).json()["error"]["code"]
        == "invalid_resolution_branch"
    )

    with monkeypatch.context() as patch:

        def over_capacity(*_args: Any, **_kwargs: Any) -> None:
            raise HTTPException(413, detail={"code": "snapshot_capacity"})

        patch.setattr("daily_motion.workout_resolution.snapshot_contents", over_capacity)
        assert client.post(STRUCTURAL_PATH, json=request).status_code == 413
    assert snapshot(client, create_body)["roots"] == [before]
    assert client.post(STRUCTURAL_PATH, json=request).json()["status"] == "accepted"


def test_structural_keep_local_cannot_read_or_replace_another_owner(
    client: TestClient, create_body: dict[str, Any]
) -> None:
    request, before = structural_branches(client, create_body)
    verified = app.dependency_overrides[verified_owner]
    other = uuid4()
    identity = initialize_account(other)
    try:
        app.dependency_overrides[verified_owner] = lambda: other
        result = client.post(
            STRUCTURAL_PATH, json={**request, "expected_generation": identity["generation"]}
        )
        assert result.json()["error"]["code"] == "not_found"
        assert client.get("/v1/me").json()["position"] == 0
    finally:
        app.dependency_overrides[verified_owner] = verified
    assert snapshot(client, create_body)["roots"] == [before]


@pytest.mark.parametrize("action", ["keep_local", "keep_remote", "save_both"])
def test_outcome_only_resolution_still_works_after_contract_upgrade(
    client: TestClient, create_body: dict[str, Any], action: str
) -> None:
    request, before = structural_branches(client, create_body)
    v5 = {
        key: value
        for key, value in request.items()
        if key not in {"confirmed", "copied_workout_id"}
    }
    v5["command"] = action
    if action == "keep_remote":
        v5.pop("local")
        v5.update(aggregate_id=before["aggregate_id"], confirmed=True)
    else:
        v5["local"] = deepcopy(before)
        v5["local"]["exercises"][0]["sets"][0]["observation"]["actual"]["reps"] = 9
        if action == "save_both":
            v5["copied_workout_id"] = str(uuid4())
    response = client.post(STRUCTURAL_PATH, json=v5)
    assert response.status_code == 200, response.text
    result = response.json()
    assert result["status"] == "accepted"
    assert client.post(STRUCTURAL_PATH, json=v5).json() == dict(result, status="duplicate")
    roots = snapshot(client, create_body)["roots"]
    if action == "save_both":
        target = next(x for x in roots if x["aggregate_id"] == v5["copied_workout_id"])
        assert (
            target["exercises"][1]["replaces_exercise_id"]
            == target["exercises"][0]["session_exercise_id"]
        )
        assert roots != [before]
    else:
        (target,) = roots
    expected = 5 if action == "keep_remote" else 9
    assert target["exercises"][0]["sets"][0]["observation"]["actual"]["reps"] == expected


def test_frozen_contract_four_request_replays_after_floor_five(
    client: TestClient, create_body: dict[str, Any]
) -> None:
    assert push(client, create_body, 1)["accepted_revision"] == 1
    prior = snapshot(client, create_body)["roots"][0]
    request = {
        "command": "keep_local",
        "mutation_id": str(uuid4()),
        "expected_revision": 1,
        "expected_generation": client.get("/v1/me").json()["generation"],
        "local": prior,
    }
    accepted = client.post("/v4/sync/workout-resolution", json=request).json()
    assert accepted["status"] == "accepted"
    empty = command(
        create_body, "create_empty_session", 0, name="Empty", timezone="UTC", exercises=[]
    )
    empty["aggregate_id"] = str(uuid4())
    assert push(client, empty)["status"] == "accepted"
    assert client.post("/v4/sync/workout-resolution", json=request).status_code == 426
    assert client.post(STRUCTURAL_PATH, json=request).json() == dict(accepted, status="duplicate")
