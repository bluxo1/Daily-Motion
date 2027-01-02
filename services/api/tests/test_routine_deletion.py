from typing import Any
from uuid import UUID, uuid4

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import Engine, text
from sqlalchemy.exc import ProgrammingError

from daily_motion.auth import verified_owner
from daily_motion.config import settings
from daily_motion.main import app
from daily_motion.sync import next_transaction
from tests.test_active_workout_editing import client as client
from tests.test_active_workout_editing import command, push
from tests.test_privacy import POSIX_LEDGER
from tests.test_privacy import ledger as ledger
from tests.test_routine_measurements import measured_plan, routine
from tests.test_workout_measurements import manifest


def delete(client: TestClient, source: dict[str, Any], revision: int) -> dict[str, Any]:
    return command(source, "delete_routine", revision) | {
        "expected_generation": client.get("/v9/me").json()["generation"]
    }


def snapshot(client: TestClient, source: dict[str, Any], version: int) -> list[dict[str, Any]]:
    metadata = manifest(client, source, version)
    output = []
    for page in range(metadata["page_count"]):
        result = client.get(
            f"/v{version}/sync/bootstrap/pages/{page}", params={"token": metadata["token"]}
        )
        assert result.status_code == 200, result.text
        output.append(result.json())
    return output


def test_stale_delete_requires_review_and_retirement_preserves_active_snapshot(
    client: TestClient, create_body: dict[str, Any], owner: UUID, admin_engine: Engine
) -> None:
    plan = measured_plan(create_body)
    creation = routine(create_body, plan)
    session = command(create_body, "create_measured_session", 0, **plan)
    assert push(client, creation, 8)["accepted_revision"] == 1
    assert push(client, session, 8)["accepted_revision"] == 1
    before = [root for page in snapshot(client, creation, 8) for root in page["roots"]]
    assert before[0]["status"] == "active"
    old = manifest(client, creation, 8)

    updated = {**plan, "name": "New name"}
    published = command(
        creation,
        "publish_template",
        1,
        template_id=str(uuid4()),
        predecessor_template_id=creation["payload"]["template_id"],
        prescription=updated,
    )
    deletion = delete(client, creation, 1)
    invalid = client.post("/v8/sync/push", json={"schema_version": 8, "operations": [deletion]})
    assert invalid.status_code == 422
    assert push(client, published, 8)["accepted_revision"] == 2
    conflict = push(client, deletion, 9)
    assert conflict["status"] == "conflict" and conflict["current_revision"] == 2
    assert push(client, deletion, 9) == conflict
    assert client.get("/v8/me").status_code == 200
    assert client.get("/v9/me", headers={"X-DM-Contract": "8"}).status_code == 426
    assert client.get("/v9/me", headers={"X-DM-Contract": "9"}).status_code == 200

    reviewed = delete(client, creation, 2)
    wrong_generation = client.post(
        "/v9/sync/push",
        json={
            "schema_version": 9,
            "operations": [reviewed | {"expected_generation": str(uuid4())}],
        },
    )
    assert wrong_generation.status_code == 409
    assert wrong_generation.json()["detail"]["code"] == "generation_conflict"
    accepted = push(client, reviewed, 9)
    assert accepted["accepted_revision"] == 3
    assert push(client, reviewed, 9) == dict(accepted, status="duplicate")
    assert (
        push(client, creation | {"mutation_id": str(uuid4())}, 9)["error"]["code"] == "retired_id"
    )
    assert (
        push(client, published | {"mutation_id": str(uuid4())}, 9)["error"]["code"] == "retired_id"
    )
    assert client.get("/v8/me").status_code == 426
    assert (
        client.get("/v8/sync/bootstrap/pages/0", params={"token": old["token"]}).status_code == 426
    )
    after = snapshot(client, creation, 9)
    assert [root for page in after for root in page["roots"]] == before
    assert not [root for page in after for root in page["routines"]]
    assert [root for page in after for root in page["retired_routine_roots"]] == [
        creation["aggregate_id"]
    ]
    assert {value for page in after for value in page["retired_ids"]} == {
        creation["aggregate_id"],
        creation["payload"]["template_id"],
        published["payload"]["template_id"],
    }
    with admin_engine.begin() as connection:
        assert (
            connection.scalar(
                text("SELECT count(*) FROM training.routine_templates WHERE owner_id=:owner"),
                {"owner": owner},
            )
            == 0
        )
        assert (
            connection.scalar(
                text(
                    "SELECT count(*) FROM training.changes WHERE owner_id=:owner "
                    "AND session_id=:routine AND body ? 'operation'"
                ),
                {"owner": owner, "routine": creation["aggregate_id"]},
            )
            == 0
        )

    with (
        pytest.raises(ProgrammingError, match="row-level security"),
        next_transaction(owner) as connection,
    ):
        connection.execute(text("SELECT set_config('app.server_sync_contract', '8', true)"))
        assert (
            connection.scalar(text("SELECT minimum_sync_contract FROM training.owner_state"))
            is None
        )
        connection.execute(
            text(
                "INSERT INTO training.account_retirements (owner_id, retired_at) "
                "VALUES (current_setting('app.owner_id')::uuid, now())"
            )
        )

    other = uuid4()
    with admin_engine.begin() as connection:
        connection.execute(
            text(
                "INSERT INTO training.owner_state"
                "(owner_id,status,generation,position,erasure_epoch) "
                "VALUES (:owner,'active',:generation,0,0)"
            ),
            {"owner": other, "generation": uuid4()},
        )
    app.dependency_overrides[verified_owner] = lambda: other
    assert push(client, delete(client, creation, 2), 9)["status"] == "conflict"
    assert not any(page["retired_ids"] for page in snapshot(client, creation, 9))
    assert client.get("/v8/me").status_code == 200


@pytest.mark.skipif(not POSIX_LEDGER, reason="Ledger requires POSIX durability")
def test_routine_retirement_fences_a_pre_deletion_epoch(
    client: TestClient, create_body: dict[str, Any], owner: UUID, admin_engine: Engine, ledger: Any
) -> None:
    creation = routine(create_body, measured_plan(create_body))
    assert push(client, creation, 8)["status"] == "accepted"
    assert push(client, delete(client, creation, 1), 9)["status"] == "accepted"
    assert client.get("/v9/me").json()["erasure_epoch"] == 1
    with admin_engine.begin() as connection:
        connection.execute(
            text("UPDATE training.owner_state SET erasure_epoch=0 WHERE owner_id=:owner"),
            {"owner": owner},
        )
    rejected = client.get("/v9/me")
    assert rejected.status_code == 503
    assert rejected.json()["detail"]["code"] == "privacy_checkpoint_unverified"


def test_contract_9_uses_existing_production_gate(
    client: TestClient, monkeypatch: pytest.MonkeyPatch
) -> None:
    monkeypatch.setenv("DM_ENVIRONMENT", "production")
    settings.cache_clear()
    try:
        assert client.get("/v9/me").status_code == 426
    finally:
        settings.cache_clear()
