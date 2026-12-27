from copy import deepcopy
from typing import Any
from uuid import uuid4

import pytest
from fastapi import HTTPException
from fastapi.testclient import TestClient

from tests.test_active_workout_editing import STRUCTURAL_PATH, command, push, snapshot
from tests.test_active_workout_editing import client as client
from tests.test_sync import record


def _target(exercise: dict[str, Any]) -> dict[str, Any]:
    return {
        "exercise_id": exercise["session_exercise_id"],
        "set": {
            "set_id": str(uuid4()),
            "set_class": "warmup",
            "set_purpose": "regular",
            "planned": {"rest_seconds": 0},
        },
    }


def test_append_set_has_one_v5_acceptance_and_preserves_observations(
    client: TestClient, create_body: dict[str, Any]
) -> None:
    assert push(client, create_body, 1)["accepted_revision"] == 1
    assert push(client, record(create_body).model_dump(mode="json"), 1)["accepted_revision"] == 2
    before = snapshot(client, create_body)["roots"][0]
    target = _target(before["exercises"][0])
    add = command(create_body, "add_set", 2, **target)
    for version in (1, 3):
        response = client.post(
            f"/v{version}/sync/push", json={"schema_version": version, "operations": [add]}
        )
        assert response.status_code == 422, response.text
        assert client.get(f"/v{version}/me").status_code == 200

    previous_cursor = client.get("/v5/sync/pull").json()["next_cursor"]
    accepted = push(client, add)
    assert accepted["accepted_revision"] == 3
    assert push(client, add) == dict(accepted, status="duplicate")
    changed = deepcopy(add)
    changed["payload"]["set"]["set_purpose"] = "backoff"
    assert push(client, changed)["error"]["code"] == "mutation_digest_mismatch"
    stale = push(client, command(create_body, "add_set", 2, **_target(before["exercises"][0])))
    assert (stale["status"], stale["current_revision"]) == ("conflict", 3)

    after = snapshot(client, create_body)["roots"][0]
    (exercise,) = after["exercises"]
    assert exercise["sets"][:-1] == before["exercises"][0]["sets"]
    assert exercise["sets"][-1] == {
        **target["set"],
        "planned": {"load": None, "reps": None, "rest_seconds": 0},
        "observation": None,
    }
    blocked = client.get("/v5/sync/pull", params={"cursor": previous_cursor})
    assert blocked.status_code == 409
    assert blocked.json()["detail"]["code"] == "bootstrap_required"
    manifest = client.post(
        "/v5/sync/bootstrap", json={"installation_id": create_body["installation_id"]}
    ).json()
    assert manifest["position"] == client.get("/v5/me").json()["minimum_position"] == 3
    subsequent = record(create_body, revision=3, sequence=2).model_dump(mode="json")
    subsequent["payload"]["set_id"] = target["set"]["set_id"]
    assert push(client, subsequent)["accepted_revision"] == 4
    resumed = client.get("/v5/sync/pull", params={"cursor": manifest["cursor"]})
    assert resumed.status_code == 200
    assert resumed.json()["changes"] == [
        {"position": 4, "operation": subsequent, "revision": 4},
    ]
    assert client.get("/v1/me").status_code == 426
    assert client.get("/v3/me").status_code == 426


def test_append_set_rejects_wrong_root_existing_ids_and_inactive_targets(
    client: TestClient, create_body: dict[str, Any]
) -> None:
    (exercise,) = create_body["payload"]["exercises"]
    assert push(client, create_body, 1)["accepted_revision"] == 1
    other = deepcopy(create_body)
    other.update(aggregate_id=str(uuid4()), mutation_id=str(uuid4()))
    foreign = other["payload"]["exercises"][0]
    foreign["session_exercise_id"] = str(uuid4())
    for item in foreign["sets"]:
        item["set_id"] = str(uuid4())
    assert push(client, other, 1)["accepted_revision"] == 1

    absent = push(client, command(create_body, "add_set", 1, **_target(foreign)))
    assert absent["error"]["code"] == "not_found"
    reused = _target(exercise)
    reused["set"]["set_id"] = foreign["sets"][0]["set_id"]
    assert push(client, command(create_body, "add_set", 1, **reused))["error"]["code"] == (
        "duplicate_id"
    )
    incompatible = _target(exercise)
    incompatible["set"]["planned"]["load"] = {"value": "10", "unit": "kg", "basis": "per_implement"}
    assert push(client, command(create_body, "add_set", 1, **incompatible))["error"]["code"] == (
        "load_convention_mismatch"
    )
    assert client.get("/v1/me").status_code == 200
    skipped = command(create_body, "skip_exercise", 1, exercise_id=exercise["session_exercise_id"])
    assert push(client, skipped)["accepted_revision"] == 2
    assert push(client, command(create_body, "add_set", 2, **_target(exercise)))["error"][
        "code"
    ] == ("invalid_transition")
    assert push(client, command(other, "abandon_session", 1))["accepted_revision"] == 2
    assert push(client, command(other, "add_set", 2, **_target(foreign)))["error"]["code"] == (
        "invalid_transition"
    )
    for root in snapshot(client, create_body)["roots"]:
        assert root["revision"] == 2
        assert len(root["exercises"][0]["sets"]) == len(exercise["sets"])


def test_append_set_cannot_exceed_snapshot_set_capacity(
    client: TestClient, create_body: dict[str, Any]
) -> None:
    (exercise,) = create_body["payload"]["exercises"]
    exercise["sets"] = [_target(exercise)["set"] for _ in range(99)]
    assert push(client, create_body, 1)["accepted_revision"] == 1
    assert (
        push(client, command(create_body, "add_set", 1, **_target(exercise)))["accepted_revision"]
        == 2
    )
    assert push(client, command(create_body, "add_set", 2, **_target(exercise)))["error"][
        "code"
    ] == ("set_capacity")
    (root,) = snapshot(client, create_body)["roots"]
    assert len(root["exercises"][0]["sets"]) == 100
    assert root["revision"] == 2


def test_append_set_rolls_back_when_owner_snapshot_is_too_large(
    client: TestClient, create_body: dict[str, Any], monkeypatch: pytest.MonkeyPatch
) -> None:
    assert push(client, create_body, 1)["accepted_revision"] == 1
    before = snapshot(client, create_body)
    (exercise,) = create_body["payload"]["exercises"]

    def over_capacity(*_args: Any, **_kwargs: Any) -> None:
        raise HTTPException(413, detail={"code": "snapshot_capacity"})

    with monkeypatch.context() as patch:
        patch.setattr("daily_motion.sync.snapshot_contents", over_capacity)
        rejected = push(client, command(create_body, "add_set", 1, **_target(exercise)))
    assert rejected["error"]["code"] == "snapshot_capacity"
    assert snapshot(client, create_body) == before
    state = client.get("/v1/me").json()
    assert state["position"] == 1
    assert state["minimum_position"] == 0


def test_keep_local_with_backup_resolves_divergent_appended_sets(
    client: TestClient, create_body: dict[str, Any]
) -> None:
    assert push(client, create_body, 1)["accepted_revision"] == 1
    assert push(client, record(create_body).model_dump(mode="json"), 1)["accepted_revision"] == 2
    local = snapshot(client, create_body)["roots"][0]
    (exercise,) = local["exercises"]
    shared = deepcopy(exercise["sets"])
    local_set = _target(exercise)["set"]
    exercise["sets"].append({**local_set, "observation": None})
    remote = _target(exercise)
    assert push(client, command(create_body, "add_set", 2, **remote))["accepted_revision"] == 3
    remote_observation = record(create_body, revision=3, sequence=2).model_dump(mode="json")
    remote_observation["payload"]["set_id"] = remote["set"]["set_id"]
    assert push(client, remote_observation)["accepted_revision"] == 4

    request = {
        "command": "keep_local_with_backup",
        "confirmed": True,
        "mutation_id": str(uuid4()),
        "expected_generation": client.get("/v5/me").json()["generation"],
        "expected_revision": 4,
        "copied_workout_id": str(uuid4()),
        "local": local,
    }
    reordered = deepcopy(request)
    reordered["mutation_id"] = str(uuid4())
    reordered["local"]["exercises"][0]["sets"][:2] = reversed(shared[:2])
    rejected = client.post(STRUCTURAL_PATH, json=reordered)
    assert rejected.json()["error"]["code"] == "invalid_resolution_branch"

    accepted = client.post(STRUCTURAL_PATH, json=request)
    assert accepted.status_code == 200, accepted.text
    assert accepted.json()["accepted_revision"] == 5
    assert client.post(STRUCTURAL_PATH, json=request).json() == dict(
        accepted.json(), status="duplicate"
    )
    roots = {root["aggregate_id"]: root for root in snapshot(client, create_body)["roots"]}
    assert set(roots) == {create_body["aggregate_id"], request["copied_workout_id"]}
    (resolved,) = roots[create_body["aggregate_id"]]["exercises"]
    assert [item["set_id"] for item in resolved["sets"]] == [
        *(item["set_id"] for item in shared),
        local_set["set_id"],
    ]
    assert resolved["sets"][0]["observation"] == {
        "correction_reason": None,
        **shared[0]["observation"],
    }
    (copied,) = roots[request["copied_workout_id"]]["exercises"]
    assert len(copied["sets"]) == len(shared) + 1
    preserved = copied["sets"][-1]
    assert preserved["set_id"] != remote["set"]["set_id"]
    assert preserved["observation"] == {
        **remote_observation["payload"],
        "set_id": preserved["set_id"],
        "session_exercise_id": copied["session_exercise_id"],
        "occurred_at": remote_observation["occurred_at"],
        "recorded_at": remote_observation["recorded_at"],
    }
