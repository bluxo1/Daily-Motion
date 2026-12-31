import json
from copy import deepcopy
from pathlib import Path
from typing import Any
from uuid import UUID, uuid4

import pytest
from fastapi.testclient import TestClient
from pydantic import ValidationError
from sqlalchemy import Engine, text
from sqlalchemy.exc import ProgrammingError

from daily_motion.config import settings
from daily_motion.routine_measurement_contracts import RoutinePrescription8
from daily_motion.superset_contracts import RoutinePrescription7
from daily_motion.sync import next_transaction
from tests.test_active_workout_editing import client as client
from tests.test_active_workout_editing import command, push
from tests.test_privacy import POSIX_LEDGER
from tests.test_privacy import ledger as ledger
from tests.test_supersets import grouped
from tests.test_workout_measurements import manifest


def test_measured_targets_match_the_shared_contract_fixture() -> None:
    fixture = json.loads(
        (Path(__file__).parents[3] / "contracts/fixtures/measured_routine_targets.json").read_text(
            encoding="utf-8"
        )
    )
    original = fixture["prescription"]
    assert (
        RoutinePrescription8.model_validate(original).model_dump(mode="json", exclude_unset=True)
        == original
    )
    with pytest.raises(ValidationError):
        RoutinePrescription7.model_validate(original)
    for target in fixture["invalid_hold_targets"]:
        invalid = deepcopy(original)
        invalid["exercises"][0]["sets"][0]["planned"] = {"rest_seconds": 90, **target}
        with pytest.raises(ValidationError):
            RoutinePrescription8.model_validate(invalid)


def measured_plan(source: dict[str, Any]) -> dict[str, Any]:
    plan = grouped(source)["payload"]
    for exercise, kind, target in zip(
        plan["exercises"],
        ("duration", "distance"),
        ({"value": "0.750", "unit": "min"}, {"value": "40.0", "unit": "m"}),
        strict=True,
    ):
        exercise["measurement_kind"] = kind
        for item in exercise["sets"]:
            item["planned"] = {"rest_seconds": 90, kind: target}
    return plan


def routine(source: dict[str, Any], plan: dict[str, Any]) -> dict[str, Any]:
    return dict(
        command(
            source,
            "create_routine",
            0,
            template_id=str(uuid4()),
            predecessor_template_id=None,
            prescription=plan,
        ),
        aggregate_type="routine",
        aggregate_id=str(uuid4()),
    )


def pages(client: TestClient, source: dict[str, Any]) -> list[dict[str, Any]]:
    bootstrap = manifest(client, source, 8)
    result = []
    for index in range(bootstrap["page_count"]):
        page = client.get(f"/v8/sync/bootstrap/pages/{index}", params={"token": bootstrap["token"]})
        assert page.status_code == 200, page.text
        result.append(page.json())
    return result


def test_completed_workout_keeps_targets_and_outcomes_without_its_routine(
    client: TestClient,
    create_body: dict[str, Any],
    owner: UUID,
    admin_engine: Engine,
) -> None:
    plan = measured_plan(create_body)
    hold, carry = plan["exercises"]
    extra = deepcopy(carry["sets"][0])
    extra.update(set_id=str(uuid4()), planned={"rest_seconds": 90})
    create = routine(create_body, plan)
    assert push(client, create, 8)["accepted_revision"] == 1
    session = command(create_body, "create_measured_session", 0, **plan)
    assert push(client, session, 8)["accepted_revision"] == 1
    append = command(session, "add_set", 1, exercise_id=carry["session_exercise_id"], set=extra)
    assert push(client, append, 8)["accepted_revision"] == 2

    outcomes = [
        (
            hold,
            "partial",
            {
                "load": {"value": "20.0", "unit": "kg", "basis": hold["loading_basis"]},
                "duration": {"value": "27.00", "unit": "s"},
            },
        ),
        (carry, "skipped", None),
    ]
    for seq, (exercise, status, actual) in enumerate(outcomes, start=1):
        record = command(
            session,
            "record_measurement",
            seq + 1,
            session_exercise_id=exercise["session_exercise_id"],
            set_id=exercise["sets"][0]["set_id"],
            execution_status=status,
            actual=actual,
            completion_seq=seq,
            order_source="logged",
        )
        result = push(client, record, 8)
        assert result.get("accepted_revision") == seq + 2, result
    assert push(client, command(session, "complete_session", 4), 8)["accepted_revision"] == 5
    before = next(root for page in pages(client, session) for root in page["roots"])

    # Simulate an absent source routine in the disposable database. There is no
    # standalone routine deletion endpoint in the current public contract.
    with admin_engine.begin() as db:
        removed = db.execute(
            text("DELETE FROM training.routines WHERE owner_id=:owner AND id=:routine_id"),
            {"owner": owner, "routine_id": create["aggregate_id"]},
        )
        assert removed.rowcount == 1

    snapshot = pages(client, session)
    assert not any(page["routines"] for page in snapshot)
    root = next(root for page in snapshot for root in page["roots"])
    assert root == before
    assert root["status"] == "completed"
    assert root["aggregate_id"] == session["aggregate_id"]
    for restored, (exercise, status, actual) in zip(root["exercises"], outcomes, strict=True):
        item = restored["sets"][0]
        assert {k: v for k, v in item["planned"].items() if v is not None} == exercise["sets"][0][
            "planned"
        ]
        assert item["observation"]["execution_status"] == status
        stored_actual = item["observation"]["actual"]
        assert (
            None
            if stored_actual is None
            else {k: v for k, v in stored_actual.items() if v is not None}
        ) == actual
    unperformed = root["exercises"][1]["sets"][-1]
    assert {k: v for k, v in unperformed["planned"].items() if v is not None} == {
        "rest_seconds": 90
    }
    assert unperformed["observation"] is None


def test_measured_templates_and_workouts_keep_separate_immutable_targets(
    client: TestClient,
    create_body: dict[str, Any],
    owner: UUID,
) -> None:
    older = manifest(client, create_body, 7)
    plan = measured_plan(create_body)
    create = routine(create_body, plan)
    v7 = client.post("/v7/sync/push", json={"schema_version": 7, "operations": [create]})
    assert v7.status_code == 422
    assert client.get("/v7/me").status_code == 200

    accepted = push(client, create, 8)
    assert accepted["accepted_revision"] == 1
    assert push(client, create, 8) == dict(accepted, status="duplicate")
    for version in (1, 3, 5, 6, 7):
        assert client.get(f"/v{version}/me").status_code == 426
    assert (
        client.get("/v7/sync/bootstrap/pages/0", params={"token": older["token"]}).status_code
        == 426
    )
    assert client.get("/v4/account/training-preferences").status_code == 200

    session = command(create_body, "create_measured_session", 0, **plan)
    assert push(client, session, 8)["accepted_revision"] == 1
    note = client.get(f"/v4/workout-notes/{session['aggregate_id']}")
    assert note.status_code == 200
    assert note.json()["body"] is None
    next_plan = deepcopy(plan)
    next_plan["exercises"][0]["sets"][0]["planned"]["duration"] = {"value": "60", "unit": "s"}
    update = command(
        create,
        "publish_template",
        1,
        template_id=str(uuid4()),
        predecessor_template_id=create["payload"]["template_id"],
        prescription=next_plan,
    )
    assert push(client, update, 8)["accepted_revision"] == 2

    snapshot = pages(client, create_body)
    versions = [v for page in snapshot for root in page["routines"] for v in root["templates"]]
    assert [v["prescription"] for v in versions] == [plan, next_plan]
    root = next(workout for page in snapshot for workout in page["roots"])
    assert root["supersets"] == plan["supersets"]
    hold = root["exercises"][0]["sets"][0]
    carry = root["exercises"][1]["sets"][0]
    assert hold["planned"]["duration"] == {"value": "0.750", "unit": "min"}
    assert carry["planned"]["distance"] == {"value": "40.0", "unit": "m"}
    assert hold["observation"] is None and carry["observation"] is None

    changed = deepcopy(root)
    changed["exercises"][0]["sets"][0]["planned"]["duration"]["value"] = "2"
    review = {
        "command": "keep_local",
        "expected_revision": 1,
        "expected_generation": client.get("/v8/me").json()["generation"],
        "mutation_id": str(uuid4()),
        "local": changed,
    }
    rejected = client.post("/v8/sync/workout-resolution", json=review)
    assert rejected.status_code == 200, rejected.text
    assert rejected.json()["error"]["code"] == "invalid_resolution_branch"
    copied_id = str(uuid4())
    copy = client.post(
        "/v8/sync/workout-resolution",
        json=dict(
            review,
            command="save_both",
            mutation_id=str(uuid4()),
            local=root,
            copied_workout_id=copied_id,
        ),
    )
    assert copy.status_code == 200, copy.text
    assert copy.json()["status"] == "accepted", copy.text
    copied = next(
        workout
        for page in pages(client, create_body)
        for workout in page["roots"]
        if workout["aggregate_id"] == copied_id
    )
    assert copied["exercises"][0]["sets"][0]["planned"] == hold["planned"]
    assert copied["exercises"][1]["sets"][0]["planned"] == carry["planned"]
    assert copied["supersets"][0]["exercise_ids"] == [
        exercise["session_exercise_id"] for exercise in copied["exercises"]
    ]

    # A contract-7 server must fail closed for the advanced owner.
    with (
        pytest.raises(ProgrammingError, match="row-level security"),
        next_transaction(owner) as db,
    ):
        db.execute(text("SELECT set_config('app.server_sync_contract', '7', true)"))
        assert db.scalar(text("SELECT minimum_sync_contract FROM training.owner_state")) is None
        db.execute(
            text(
                "INSERT INTO training.account_retirements (owner_id, retired_at) "
                "VALUES (current_setting('app.owner_id')::uuid, now())"
            )
        )


@pytest.mark.parametrize(
    "field,value",
    [
        ("duration", {"value": "0", "unit": "s"}),
        ("duration", {"value": "1", "unit": "m"}),
        ("distance", {"value": "1", "unit": "m"}),
        ("reps", 5),
    ],
)
def test_invalid_targets_are_rejected_before_raising_the_floor(
    client: TestClient, create_body: dict[str, Any], field: str, value: object
) -> None:
    plan = measured_plan(create_body)
    plan["exercises"][0]["sets"][0]["planned"] = {"rest_seconds": 90, field: value}
    response = client.post(
        "/v8/sync/push", json={"schema_version": 8, "operations": [routine(create_body, plan)]}
    )
    assert response.status_code == 422
    assert client.get("/v7/me").status_code == 200


def test_production_cannot_admit_contract_8(
    client: TestClient, create_body: dict[str, Any], monkeypatch: pytest.MonkeyPatch
) -> None:
    monkeypatch.setenv("DM_ENVIRONMENT", "production")
    settings.cache_clear()
    try:
        for response in (
            client.get("/v8/me"),
            client.post(
                "/v8/sync/push",
                json={
                    "schema_version": 8,
                    "operations": [routine(create_body, measured_plan(create_body))],
                },
            ),
        ):
            assert response.status_code == 426
    finally:
        settings.cache_clear()


@POSIX_LEDGER
def test_measured_targets_survive_export_and_follow_workout_erasure(
    client: TestClient, create_body: dict[str, Any], ledger: Path
) -> None:
    plan = measured_plan(create_body)
    assert push(client, routine(create_body, plan), 8)["status"] == "accepted"
    session = command(create_body, "create_measured_session", 0, **plan)
    assert push(client, session, 8)["status"] == "accepted"
    response = client.get("/v7/privacy/export")
    assert response.status_code == 200
    document = response.json()
    assert document["routines"][0]["templates"][0]["prescription"] == plan
    assert document["workouts"][0]["exercises"][0]["sets"][0]["planned"]["duration"] == {
        "value": "0.750",
        "unit": "min",
    }

    erasure = client.post(
        "/v7/privacy/workout-deletion",
        json={
            "mutation_id": str(uuid4()),
            "installation_id": session["installation_id"],
            "aggregate_type": "workout_session",
            "aggregate_id": session["aggregate_id"],
            "expected_revision": 1,
            "expected_generation": document["generation"],
            "occurred_at": session["occurred_at"],
            "confirmation": "delete_workout",
        },
    )
    assert erasure.status_code == 200, erasure.text
    assert erasure.json()["status"] == "erased"
    assert client.get("/v7/me").status_code == 426
    batches = pages(client, create_body)
    assert all(not batch["roots"] for batch in batches)
    assert any(batch["routines"] for batch in batches)
