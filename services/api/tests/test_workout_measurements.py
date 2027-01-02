from copy import deepcopy
from pathlib import Path
from typing import Any
from uuid import UUID, uuid4

import pytest
from alembic.command import downgrade
from alembic.config import Config
from fastapi.testclient import TestClient
from sqlalchemy import Engine, text
from sqlalchemy.exc import ProgrammingError

from tests.test_active_workout_editing import client as client
from tests.test_active_workout_editing import command, push

RESOLUTION = "/v6/sync/workout-resolution"


def measured_exercise(source: dict[str, Any], kind: str) -> dict[str, Any]:
    exercise = deepcopy(source["payload"]["exercises"][0])
    exercise.update(session_exercise_id=str(uuid4()), variant_id=str(uuid4()))
    exercise["measurement_kind"] = kind
    for item in exercise["sets"]:
        item["set_id"] = str(uuid4())
        item["planned"].pop("reps")
        if kind == "duration":
            item["planned"].pop("load")
    if kind == "duration":
        exercise["name"] = "Plank"
        exercise["loading_basis"] = "bodyweight_only"
    else:
        exercise["name"] = "Loaded carry"
    return exercise


def manifest(client: TestClient, operation: dict[str, Any], version: int) -> dict[str, Any]:
    response = client.post(
        f"/v{version}/sync/bootstrap", json={"installation_id": operation["installation_id"]}
    )
    assert response.status_code == 200, response.text
    return response.json()


def roots(client: TestClient, source: dict[str, Any]) -> dict[str, dict[str, Any]]:
    token = manifest(client, source, 6)["token"]
    page = client.get("/v6/sync/bootstrap/pages/0", params={"token": token})
    assert page.status_code == 200, page.text
    return {root["aggregate_id"]: root for root in page.json()["roots"]}


def measured_record(
    source: dict[str, Any], exercise: dict[str, Any], revision: int, actual: dict[str, Any]
) -> dict[str, Any]:
    return command(
        source,
        "record_measurement",
        revision,
        session_exercise_id=exercise["session_exercise_id"],
        set_id=exercise["sets"][0]["set_id"],
        execution_status="completed",
        actual=actual,
        completion_seq=1,
    )


def test_measurement_first_write_raises_floor_without_changing_legacy_receipts(
    client: TestClient, create_body: dict[str, Any], owner: UUID, database: Engine
) -> None:
    initial = push(client, create_body)
    old_token = manifest(client, create_body, 5)["token"]
    assert client.get("/v5/me").status_code == 200
    exercise = measured_exercise(create_body, "duration")
    add = command(create_body, "add_measured_exercise", 1, exercise=exercise)
    assert (
        push(client, dict(add, aggregate_id=str(uuid4()), mutation_id=str(uuid4())), 6)["status"]
        == "conflict"
    )
    assert client.get("/v5/me").status_code == 200
    assert (
        client.post("/v5/sync/push", json={"schema_version": 5, "operations": [add]}).status_code
        == 422
    )
    new_manifest = manifest(client, create_body, 6)
    accepted = push(client, add, 6)
    assert accepted.get("accepted_revision") == 2, accepted
    assert push(client, add, 6) == dict(accepted, status="duplicate")
    assert push(client, create_body, 6) == dict(initial, status="duplicate")
    for route in ("me", "sync/pull", "sync/bootstrap/pages/0", "sync/bootstrap/validate"):
        assert client.get(f"/v5/{route}", params={"token": old_token}).status_code == 426
    assert (
        client.post(
            "/v5/sync/bootstrap", json={"installation_id": add["installation_id"]}
        ).status_code
        == 426
    )
    assert (
        client.post(
            "/v5/sync/push", json={"schema_version": 5, "operations": [create_body]}
        ).status_code
        == 426
    )
    assert client.get("/v4/account/training-preferences").status_code == 200

    actual = {"load": None, "duration": {"value": "1.25", "unit": "min"}}
    record = measured_record(create_body, exercise, 2, actual)
    assert push(client, record, 6)["accepted_revision"] == 3
    pull = client.get("/v6/sync/pull", params={"cursor": new_manifest["cursor"]})
    assert pull.status_code == 200, pull.text
    assert [change["operation"]["command"] for change in pull.json()["changes"]] == [
        "add_measured_exercise",
        "record_measurement",
    ]
    root = roots(client, create_body)[create_body["aggregate_id"]]
    assert root["exercises"][1]["measurement_kind"] == "duration"
    observation = root["exercises"][1]["sets"][0]["observation"]
    assert observation["actual"]["duration"] == actual["duration"]
    assert "reps" not in observation["actual"]

    with database.begin() as db:
        db.execute(text("SELECT set_config('app.owner_id', :owner, true)"), {"owner": str(owner)})
        db.execute(text("SELECT set_config('app.server_sync_contract', '5', true)"))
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


def test_distance_validation_retries_and_corrected_projection(
    client: TestClient, create_body: dict[str, Any]
) -> None:
    assert push(client, create_body)["status"] == "accepted"
    exercise = measured_exercise(create_body, "distance")
    install = command(create_body, "add_measured_exercise", 1, exercise=exercise)
    assert push(client, install, 6)["status"] == "accepted"
    actual = {
        "load": {"value": "71.5", "unit": "lb", "basis": "total_external"},
        "distance": {"value": "0.04", "unit": "km"},
        "duration": {"value": "34.5", "unit": "s"},
        "effort": {"scale": "rpe", "value": "8", "source": "self_reported"},
    }
    wrong_kind = measured_record(
        create_body, exercise, 2, {"load": actual["load"], "duration": actual["duration"]}
    )
    assert push(client, wrong_kind, 6)["error"]["code"] == "measurement_kind_mismatch"
    for invalid in (
        dict(actual, distance={"value": "0", "unit": "m"}),
        dict(actual, duration={"value": "-1", "unit": "s"}),
        dict(actual, duration={"value": "1", "unit": "h"}),
    ):
        operation = measured_record(create_body, exercise, 2, invalid)
        response = client.post(
            "/v6/sync/push", json={"schema_version": 6, "operations": [operation]}
        )
        assert response.status_code == 422, response.text

    operation = measured_record(create_body, exercise, 2, actual)
    accepted = push(client, operation, 6)
    assert accepted["accepted_revision"] == 3
    assert push(client, operation, 6) == dict(accepted, status="duplicate")
    assert push(client, dict(operation, mutation_id=str(uuid4())), 6)["status"] == "conflict"
    corrected = dict(actual, distance={"value": "40", "unit": "m"}, duration=None)
    payload = dict(operation["payload"], actual=corrected, correction_reason="Measured course")
    correction = command(operation, "correct_measurement", 3, **payload)
    assert push(client, correction, 6)["accepted_revision"] == 4
    root = roots(client, create_body)[create_body["aggregate_id"]]
    assert root["exercises"][1]["sets"][0]["observation"]["actual"] == corrected


@pytest.mark.parametrize("decision", ["keep_local", "save_both"])
def test_resolution_retains_measured_branch_and_receipt(
    client: TestClient, create_body: dict[str, Any], decision: str
) -> None:
    assert push(client, create_body)["status"] == "accepted"
    exercise = measured_exercise(create_body, "duration")
    assert (
        push(client, command(create_body, "add_measured_exercise", 1, exercise=exercise), 6)[
            "status"
        ]
        == "accepted"
    )
    actual = {"load": None, "duration": {"value": "30", "unit": "s"}}
    assert (
        push(client, measured_record(create_body, exercise, 2, actual), 6)["status"] == "accepted"
    )
    root_id = create_body["aggregate_id"]
    before = roots(client, create_body)[root_id]
    local = deepcopy(before)
    local["exercises"][1]["sets"][0]["observation"]["actual"]["duration"]["value"] = "35"
    request = {
        "command": decision,
        "mutation_id": str(uuid4()),
        "local": local,
        "expected_revision": 3,
        "expected_generation": client.get("/v6/me").json()["generation"],
    }
    copy_id = str(uuid4())
    if decision == "save_both":
        request["copied_workout_id"] = copy_id
    stale = client.post(RESOLUTION, json=dict(request, expected_revision=2))
    assert stale.status_code == 200, stale.text
    assert stale.json()["status"] == "conflict"
    request["mutation_id"] = str(uuid4())
    response = client.post(RESOLUTION, json=request)
    assert response.status_code == 200, response.text
    accepted = response.json()
    assert accepted["status"] == "accepted", accepted
    assert client.post(RESOLUTION, json=request).json() == dict(accepted, status="duplicate")
    after = roots(client, create_body)
    installed_id = root_id if decision == "keep_local" else copy_id
    installed = after[installed_id]["exercises"][1]
    observed = installed["sets"][0]["observation"]
    assert installed["measurement_kind"] == "duration"
    assert observed["actual"]["duration"]["value"] == "35"
    assert observed["session_exercise_id"] == installed["session_exercise_id"]
    assert observed["set_id"] == installed["sets"][0]["set_id"]
    if decision == "save_both":
        assert after[root_id] == before
        assert installed["session_exercise_id"] != exercise["session_exercise_id"]
        assert observed["set_id"] != exercise["sets"][0]["set_id"]


def test_structural_resolution_preserves_measured_substitution_and_displaced_workout(
    client: TestClient, create_body: dict[str, Any]
) -> None:
    assert push(client, create_body)["status"] == "accepted"
    root_id = create_body["aggregate_id"]
    local = roots(client, create_body)[root_id]
    displaced = measured_exercise(create_body, "distance")
    original = local["exercises"][0]
    substitution = command(
        create_body,
        "substitute_measured_exercise",
        1,
        exercise_id=original["session_exercise_id"],
        exercise=displaced,
        reason="Changed equipment",
    )
    assert push(client, substitution, 6)["accepted_revision"] == 2
    actual = {
        "load": {"value": "20", "unit": "kg", "basis": "total_external"},
        "distance": {"value": "50", "unit": "m"},
    }
    assert (
        push(client, measured_record(create_body, displaced, 2, actual), 6)["accepted_revision"]
        == 3
    )
    replacement = measured_exercise(create_body, "duration")
    for item in replacement["sets"]:
        item["observation"] = None
    local["exercises"].append(replacement)
    cursor = client.get("/v6/sync/pull").json()["next_cursor"]
    copy_id = str(uuid4())
    request = {
        "command": "keep_local_with_backup",
        "confirmed": True,
        "mutation_id": str(uuid4()),
        "expected_revision": 3,
        "expected_generation": client.get("/v6/me").json()["generation"],
        "copied_workout_id": copy_id,
        "local": local,
    }
    stale = client.post(RESOLUTION, json=dict(request, expected_generation=str(uuid4())))
    assert stale.status_code == 200, stale.text
    assert stale.json()["error"]["code"] == "generation_conflict"
    assert copy_id not in roots(client, create_body)
    response = client.post(RESOLUTION, json=request)
    assert response.status_code == 200, response.text
    receipt = response.json()
    assert receipt["status"] == "accepted", receipt
    assert client.post(RESOLUTION, json=request).json() == dict(receipt, status="duplicate")
    assert client.get("/v6/sync/pull", params={"cursor": cursor}).status_code == 409

    restored = roots(client, create_body)
    assert restored[root_id]["exercises"][1]["measurement_kind"] == "duration"
    copied_original, copied_displaced = restored[copy_id]["exercises"]
    assert copied_displaced["replaces_exercise_id"] == copied_original["session_exercise_id"]
    assert copied_displaced["session_exercise_id"] != displaced["session_exercise_id"]
    assert copied_displaced["substitution_reason"] == "Changed equipment"
    observed = copied_displaced["sets"][0]["observation"]
    assert observed["actual"]["distance"] == actual["distance"]
    assert observed["session_exercise_id"] == copied_displaced["session_exercise_id"]
    assert observed["set_id"] == copied_displaced["sets"][0]["set_id"]


def test_legacy_resolution_receipts_replay_at_v6(
    client: TestClient, create_body: dict[str, Any]
) -> None:
    assert push(client, create_body)["status"] == "accepted"
    generation = client.get("/v5/me").json()["generation"]
    request = {
        "command": "keep_remote",
        "confirmed": True,
        "mutation_id": str(uuid4()),
        "expected_revision": 1,
        "expected_generation": generation,
        "aggregate_id": create_body["aggregate_id"],
    }
    first = client.post("/v5/sync/workout-resolution", json=request)
    assert first.status_code == 200, first.text
    assert first.json()["status"] == "accepted"
    exercise = measured_exercise(create_body, "duration")
    assert (
        push(client, command(create_body, "add_measured_exercise", 2, exercise=exercise), 6)[
            "accepted_revision"
        ]
        == 3
    )
    assert client.post(RESOLUTION, json=request).json() == dict(first.json(), status="duplicate")


def test_migration_refuses_downgrade_and_preserves_measured_rows(
    client: TestClient, create_body: dict[str, Any], admin_engine: Engine
) -> None:
    assert push(client, create_body)["status"] == "accepted"
    exercise = measured_exercise(create_body, "duration")
    assert (
        push(client, command(create_body, "add_measured_exercise", 1, exercise=exercise), 6)[
            "accepted_revision"
        ]
        == 2
    )
    before = roots(client, create_body)
    directory = Path(__file__).parents[1]
    config = Config(str(directory / "alembic.ini"))
    config.set_main_option("script_location", str(directory / "migrations"))
    with pytest.raises(
        RuntimeError,
        match="Synchronized routine retirements require a forward fix; downgrade denied",
    ):
        with admin_engine.begin() as connection:
            config.attributes["connection"] = connection
            downgrade(config, "0007")
    with admin_engine.connect() as connection:
        assert connection.scalar(text("SELECT version_num FROM public.alembic_version")) == "0012"
    assert roots(client, create_body) == before
    assert client.get("/v5/me").status_code == 426
