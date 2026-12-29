from copy import deepcopy
from typing import Any
from uuid import uuid4

from fastapi.testclient import TestClient

from tests.test_active_workout_editing import client as client
from tests.test_active_workout_editing import command, push
from tests.test_workout_measurements import manifest


def grouped(create: dict[str, Any]) -> dict[str, Any]:
    plan = deepcopy(create["payload"])
    second = deepcopy(plan["exercises"][0])
    second.update(session_exercise_id=str(uuid4()), name="Second exercise")
    for item in second["sets"]:
        item["set_id"] = str(uuid4())
    plan["exercises"].append(second)
    plan["supersets"] = [
        {
            "exercise_ids": [item["session_exercise_id"] for item in plan["exercises"]],
            "rest_seconds": 75,
        }
    ]
    return command(create, "create_grouped_session", 0, **plan)


def snapshot7(client: TestClient, source: dict[str, Any]) -> dict[str, Any]:
    token = manifest(client, source, 7)["token"]
    response = client.get("/v7/sync/bootstrap/pages/0", params={"token": token})
    assert response.status_code == 200, response.text
    return response.json()


def test_grouped_session_replays_and_old_readers_fail_closed(
    client: TestClient,
    create_body: dict[str, Any],
) -> None:
    baseline = manifest(client, create_body, 7)
    assert client.get("/v6/me").status_code == 200
    create = grouped(create_body)
    assert (
        client.post("/v6/sync/push", json={"schema_version": 6, "operations": [create]}).status_code
        == 422
    )
    accepted = push(client, create, 7)
    assert accepted["accepted_revision"] == 1
    assert push(client, create, 7) == dict(accepted, status="duplicate")
    for version in (1, 3, 5, 6):
        assert client.get(f"/v{version}/me").status_code == 426
    assert client.get("/v4/account/training-preferences").status_code == 200
    pull = client.get("/v7/sync/pull", params={"cursor": baseline["cursor"]})
    assert pull.status_code == 200, pull.text
    assert pull.json()["changes"][0]["operation"] == create
    assert snapshot7(client, create)["roots"][0]["supersets"] == create["payload"]["supersets"]


def test_edit_rejects_foreign_members_duplicate_and_stale_then_clears_groups(
    client: TestClient,
    create_body: dict[str, Any],
) -> None:
    create = grouped(create_body)
    assert push(client, create, 7)["status"] == "accepted"
    original = create["payload"]["supersets"][0]
    rogue = dict(original, exercise_ids=[original["exercise_ids"][0], str(uuid4())])
    assert push(client, command(create, "set_supersets", 1, supersets=[rogue]), 7)["error"] == {
        "code": "invalid_superset_members",
        "retryable": False,
    }
    assert (
        push(client, command(create, "set_supersets", 1, supersets=[original, original]), 7)[
            "status"
        ]
        == "rejected"
    )
    changed = dict(original, exercise_ids=list(reversed(original["exercise_ids"])), rest_seconds=40)
    assert (
        push(client, command(create, "set_supersets", 1, supersets=[changed]), 7)[
            "accepted_revision"
        ]
        == 2
    )
    assert (
        push(client, command(create, "set_supersets", 1, supersets=[]), 7)["status"] == "conflict"
    )
    root = snapshot7(client, create)["roots"][0]
    assert root["supersets"] == [changed]
    assert [e["session_exercise_id"] for e in root["exercises"]] == original["exercise_ids"]
    assert (
        push(client, command(create, "set_supersets", 2, supersets=[]), 7)["accepted_revision"] == 3
    )
    assert "supersets" not in snapshot7(client, create)["roots"][0]


def test_routine_publication_preserves_immutable_grouped_template(
    client: TestClient,
    create_body: dict[str, Any],
) -> None:
    first_id, second_id = str(uuid4()), str(uuid4())
    plan = grouped(create_body)["payload"]
    create = dict(
        create_body,
        aggregate_type="routine",
        aggregate_id=str(uuid4()),
        command="create_routine",
        payload={
            "template_id": first_id,
            "predecessor_template_id": None,
            "prescription": plan,
        },
    )
    assert push(client, create, 7)["accepted_revision"] == 1
    assert (
        push(
            client,
            command(
                create,
                "publish_template",
                1,
                template_id=second_id,
                predecessor_template_id=first_id,
                prescription={key: value for key, value in plan.items() if key != "supersets"},
            ),
            7,
        )["accepted_revision"]
        == 2
    )
    routines = snapshot7(client, create)["routines"]
    assert [part["revision"] for part in routines] == [2, 2]
    assert routines[0]["templates"][0]["prescription"]["supersets"] == plan["supersets"]
    assert "supersets" not in routines[1]["templates"][0]["prescription"]


def test_structural_resolution_copies_and_remaps_displaced_groups(
    client: TestClient,
    create_body: dict[str, Any],
) -> None:
    create = grouped(create_body)
    assert push(client, create, 7)["status"] == "accepted"
    before = snapshot7(client, create)["roots"][0]
    members = before["supersets"][0]["exercise_ids"]
    request = {
        "command": "keep_local_with_backup",
        "confirmed": True,
        "mutation_id": str(uuid4()),
        "expected_revision": 1,
        "expected_generation": client.get("/v7/me").json()["generation"],
        "copied_workout_id": str(uuid4()),
        "local": {
            **before,
            "supersets": [{"exercise_ids": list(reversed(members)), "rest_seconds": 45}],
        },
    }
    url = "/v7/sync/workout-resolution"
    response = client.post(url, json=request)
    assert response.status_code == 200, response.text
    result = response.json()
    assert result["status"] == "accepted", result
    assert client.post(url, json=request).json() == dict(result, status="duplicate")
    roots = {root["aggregate_id"]: root for root in snapshot7(client, create)["roots"]}
    assert roots[before["aggregate_id"]]["supersets"] == request["local"]["supersets"]
    copy = roots[request["copied_workout_id"]]
    copy_members = copy["supersets"][0]["exercise_ids"]
    assert copy_members == [item["session_exercise_id"] for item in copy["exercises"]]
    assert set(copy_members).isdisjoint(members)
    assert copy["supersets"][0]["rest_seconds"] == 75
