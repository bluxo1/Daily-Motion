"""Run the real workout admission path against a synthetic transaction."""

from contextlib import nullcontext
from hashlib import sha256
from unittest.mock import patch
from uuid import UUID

from daily_motion import sync
from daily_motion.contracts import Operation, canonical_json
from daily_motion.models import OwnerState, Receipt, RetiredId, Workout

_OWNER = UUID("00000000-0000-4000-8000-000000000001")
_ROOT = UUID("00000000-0000-4000-8000-000000000002")
_MUTATION = UUID("00000000-0000-4000-8000-000000000003")
_INSTALLATION = UUID("00000000-0000-4000-8000-000000000004")
_STAMP = "2026-01-01T00:00:00Z"
_MAX_REVISION = 2**63 - 1


class _DomainDispatch(Exception):
    """Signal that accept reached the reducer, which is outside this experiment."""


class _Transaction:
    def __init__(self, prior: Receipt | None, retired: bool, current: int):
        self.rows = {
            Receipt: prior,
            RetiredId: RetiredId(owner_id=_OWNER, id=_ROOT) if retired else None,
            Workout: Workout(owner_id=_OWNER, id=_ROOT, revision=current)
            if current
            else None,
        }
        self.writes: list[Receipt] = []

    def scalar(self, _statement):
        return OwnerState(owner_id=_OWNER, status="active", minimum_sync_contract=1)

    def get(self, model, identity):
        if model not in self.rows:
            raise AssertionError(f"Unexpected model lookup: {model}")
        expected = (_OWNER, _MUTATION if model is Receipt else _ROOT)
        if identity != expected:
            raise AssertionError(f"Unexpected synthetic identity: {identity}")
        return self.rows[model]

    def add(self, row):
        if not isinstance(row, Receipt):
            raise TypeError(f"Unexpected write before domain dispatch: {type(row)}")
        self.writes.append(row)

    def begin_nested(self):
        return nullcontext()


def production_result(receipt: int, retired: bool, expected: int, current: int) -> int:
    """Return the actual service result class for one bounded model input.

    Receipt tags 0, 1, 2, and 3 represent absence, matching acceptance, matching
    terminal rejection, and mismatch. Outcomes 0 through 5 represent dispatch,
    duplicate, terminal replay, mismatch, retirement, and revision conflict.
    Revision zero represents a missing workout row.
    """
    if type(receipt) is not int or receipt not in range(4):
        raise ValueError("Unknown receipt tag")
    if type(retired) is not bool:
        raise ValueError("Retired flag must be boolean")
    if any(
        type(revision) is not int or not 0 <= revision <= _MAX_REVISION
        for revision in (expected, current)
    ):
        raise ValueError("Revisions must fit a nonnegative PostgreSQL bigint")

    op = Operation(
        mutation_id=_MUTATION,
        installation_id=_INSTALLATION,
        aggregate_type="workout_session",
        aggregate_id=_ROOT,
        expected_revision=expected,
        command="complete_session",
        occurred_at=_STAMP,
        recorded_at=_STAMP,
        payload={},
    )
    prior = None
    if receipt:
        digest = sha256(canonical_json(op.model_dump(mode="json")).encode()).hexdigest()
        if receipt == 3:
            digest = ("1" if digest.startswith("0") else "0") + digest[1:]
        acknowledgement = {
            "aggregate_id": str(_ROOT),
            "mutation_id": str(_MUTATION),
            **(
                {
                    "status": "rejected",
                    "error": {"code": "empty_session", "retryable": False},
                }
                if receipt == 2
                else {
                    "status": "accepted",
                    "accepted_revision": 1,
                    "accepted_at": _STAMP,
                }
            ),
        }
        prior = Receipt(
            owner_id=_OWNER,
            mutation_id=_MUTATION,
            digest=digest,
            acknowledgement=acknowledgement,
        )

    transaction = _Transaction(prior, retired, current)
    with (
        patch.object(sync, "next_transaction", return_value=nullcontext(transaction)),
        patch.object(sync, "apply_domain_change", side_effect=_DomainDispatch),
    ):
        try:
            result = sync.accept(_OWNER, op)
        except _DomainDispatch:
            if transaction.writes:
                raise AssertionError("Receipt written before dispatch")
            return 0
        # Reprocess exactly the same command after the simulated transaction
        # commits a receipt. Existing receipts should remain untouched.
        writes = list(transaction.writes)
        if writes:
            transaction.rows[Receipt] = writes[0]
        if sync.accept(_OWNER, op) != result or transaction.writes != writes:
            raise AssertionError(
                "An exact repeat changed the result or wrote a receipt"
            )

    status = result["status"]
    code = result.get("error", {}).get("code")
    if status == "duplicate":
        outcome = 1
    elif prior is not None and status != "accepted" and result == prior.acknowledgement:
        outcome = 2
    else:
        outcome = {
            ("rejected", "mutation_digest_mismatch"): 3,
            ("rejected", "retired_id"): 4,
            ("conflict", "revision_conflict"): 5,
        }[(status, code)]

    if outcome in (4, 5):
        if [row.acknowledgement for row in transaction.writes] != [result]:
            raise AssertionError("Expected one stored terminal acknowledgement")
    elif transaction.writes:
        raise AssertionError("Receipt replay or mismatch wrote a new receipt")
    return outcome
