# API and domain interfaces

The internally gated [routine synchronization extension](ROUTINE_CLOUD_SYNC.md)
uses contract 3 at `/v3/sync/*` and `/v3/me`. The original workout contract remains
unchanged; upgraded owners require compatible synchronization clients.

Status: accepted planning baseline. Updated: 2026-10-13. The Phase 0 service implements scoped workout/sync and account-initialization proofs; [IMPLEMENTATION.md](IMPLEMENTATION.md) and [checked OpenAPI](../contracts/openapi.json) identify its actual surface. Other interfaces/examples below remain planned, not released.

Keep a small versioned HTTP/JSON surface around domain capabilities. FastAPI owns authorization and authoritative cloud mutations; mobile domain controllers own immediate local actions. Numerical prediction and assistant interfaces are planned now but implemented only in their roadmap phases.

## Showcase privacy

See [showcase privacy](PRIVACY.md) for the additive export, workout-deletion
and account-deletion routes under `/v7/privacy/`. Existing sync routes, reader
floors and schemas retain their normal behavior.

## Simple supersets

The internal [simple superset extension](SIMPLE_SUPERSETS.md) uses contract 7
at `/v7/me` and `/v7/sync/*`. Workout commands create a grouped session or
replace its ordered membership. Routine publications carry groups in immutable
template content. PostgreSQL migration `0010` and SQLite schema 15 establish the
reader boundary for grouped data.

## Account training preferences

`GET /v4/account/training-preferences` reads the verified owner's setup
status, confirmed choices, revision and generation. `PUT` accepts a
`save` with kg/lb, strength/hypertrophy and an optional RIR/RPE choice
or a `skip` for an existing account with optional setup. Both commands
include a new mutation ID and the reviewed revision and generation.

A stale command returns `conflict` and the current account state without
overwriting it. An identical retry of the most recently accepted command
returns `duplicate`. A changed body using that mutation ID is rejected.
After a newer edit, an older frozen command encounters the same revision
conflict as any stale edit. Confirmed choices never change the units or
effort scales recorded in past workouts. The original account initialization
and workout feed remain compatible.

## Private workout note synchronization

`GET /v4/workout-notes/{workout}` returns the verified owner's note for an
existing workout. Opening an eligible workout on a new device restores its
note through this endpoint after the workout has synchronized. A missing
note has revision zero and null body. A different owner's workout and a
missing workout both return the same not-found response.

`PUT /v4/workout-notes/{workout}` accepts a bounded plain-text body or null
to clear it, a mutation UUID, and the reviewed note revision and owner
generation. A revision or generation mismatch returns the current note and
preserves both edits. Identical retries of the latest accepted command
return its receipt status. Reusing that mutation ID with different content
is rejected. Server storage keeps the version of a cleared note to reject
stale edits. An account reset changes the generation and requires review of
queued edits.

SQLite schema 14 persists the note's separate outbox and keeps a prepared
request byte-identical until a server result. Existing device-only notes
require an explicit opt-in before upload. Conflicting text stays on its
device until the owner reviews both values and chooses a save or the account
value. PostgreSQL migration 0009 adds the owner-scoped table. Notes travel
only through this resource. Workout contracts, snapshots, feed cursors
and conflict resolution requests retain their existing shapes.

## Hold and carry measurements

The internal Flutter flag `DM_MEASURED_WORKOUT_SYNC=true` enables measured
exercise entry and contract 6 at `/v6/me` and `/v6/sync/*`. New workout
mutation types are accepted in development and test environments.

- `add_measured_exercise` and `substitute_measured_exercise` create an exercise
  with `measurement_kind` of `duration` or `distance`. Working-set slots
  omit planned repetitions. The replacement keeps the original exercise,
  recorded sets and drafts.
- `record_measurement` and `correct_measurement` record typed actuals
  for that exercise. A hold requires duration in seconds or minutes. A
  carry requires distance in metres or kilometres and can also record
  duration. Existing equipment rules determine load and its kg/lb
  convention. RIR/RPE remains optional.
- Completed and partial observations require positive supplied duration and
  distance. Failed attempts may explicitly record zero. Skipped sets have
  no actual values. Supplied quantities are bounded decimal strings.
  SQLite and PostgreSQL retain the input value and unit. Flutter derives exact
  canonical seconds and metres using decimal arithmetic. History uses the
  recorded units.

Contract-5 and earlier schemas are unchanged. Once a measured mutation
commits, the owner's minimum sync contract becomes 6 in the same transaction.
Older clients receive `426 upgrade_required` before advancing their cursor or
installing a snapshot. Contract 6 reads existing workout data and accepts
previously frozen compatible requests. Conflict decisions keep reviewed
revision, generation and receipt semantics, including identity remapping for
copies. PostgreSQL migration 0008 and SQLite schema 12 mark this reader boundary.
Pause new measured entry by disabling its internal flag for new users. Owners
with measured data still require compatible readers and forward fixes.

## Measured routine targets

Set `DM_MEASURED_ROUTINE_TARGETS=true` in an internal mobile build to use
contract 8 at `/v8/me` and `/v8/sync/*`. Development and test accounts and
invited showcase accounts use the existing admission boundary.

Routine templates can prescribe a positive duration in seconds or minutes for
a hold, or a positive distance in metres or kilometres for a carry. Each set
retains the entered decimal and unit. The plan keeps equipment conventions,
set class, purpose, load target, rest and superset membership. Starting the
routine queues a self-contained `create_measured_session` snapshot with fresh
instance and set IDs. Actual observations are recorded separately through the
measured set commands.

An accepted measured template or measured workout start raises the owner's
sync floor to 8 in its acceptance transaction. Versions 1, 3, 5, 6 and 7
return `426 upgrade_required` for that owner's feed and snapshots. Contract 8
also handles compatible earlier operations and respects their canonical request
bytes. Ordinary contract-8 reads and regular workout writes do not opt an owner
into the new floor. See the [shared fixture](../contracts/fixtures/measured_routine_targets.json).

Apply PostgreSQL migration 0011 before running the updated API, then roll out
the opted-in internal client. Migration 0011 extends the version constraints
and records the floor for older-server retirement checks. Use a forward fix
after adoption since downgrade would leave an older binary unable to interpret
the accepted data.

## Active workout editing compatibility

Development and test servers accept workout editing at `/v5/me` and
`/v5/sync/*` with `X-DM-Contract: 5`. Contract 5 carries the existing workout
and routine commands in addition to the new commands below. Existing operation
bodies and server receipts keep their canonical identity.

| Command | Payload and behavior |
| --- | --- |
| `create_empty_session` | Name, timezone and an empty `exercises` list. Starts an active session at root revision 1. |
| `add_exercise` | One exercise snapshot with fresh exercise and set UUIDs. Appends it to the active session. |
| `add_set` | One `exercise_id` and a fresh, unperformed planned set. Appends it to an active exercise with remaining work available. |
| `reorder_exercises` | A complete ordered list of current exercise instance IDs. Keeps the exercise and set IDs and all their observations. |
| `skip_exercise` | One current exercise instance ID. Marks its remaining work skipped without recording actuals. |
| `substitute_exercise` | Original instance ID, replacement exercise snapshot with fresh child IDs, and a reason. Preserves the original and its observations, skips its remaining work, and inserts the replacement immediately after it. |

Flutter starts an empty workout without exercise or set placeholders. An
empty workout can be discarded while its creation is still unfrozen in the
local outbox. After preparation, abandon it through the revisioned
`abandon_session` command. Completion still requires an attempted set.

The active workout editor uses the catalog for additions and replacements.
An exercise addition creates blank working sets. An active exercise can append
a blank set with the selected class and purpose, up to 100 sets. Reordering
preserves exercise and set identities. Skip and substitution leave existing observations and drafts on
the original exercise. Substitution requires a reason and never changes the
source routine. A stale editor must review the latest exercise order before
saving.

An accepted set insertion advances the snapshot cutoff with its receipt and
projection. Earlier contract-5 readers bootstrap from the same workout
snapshot shape and never receive an unknown live `add_set` command. A
pending local edit survives that bootstrap. Confirmed structural Keep local
supports divergent set appends when shared sets retain their order and
prescriptions. It keeps the displaced branch as a separate workout.

### Undo a recorded set

The admitted contract-7 showcase accepts `undo_recorded_set` for a workout at
its reviewed aggregate revision. The payload contains `session_exercise_id`
and `set_id`. Both must belong to the addressed workout and authenticated
owner. A genuine retry returns the original receipt. A different mutation at
a stale revision receives a conflict. An already-unperformed set returns
`invalid_transition`; removing the final attempted set from a completed
workout returns `last_attempted_set`.

An accepted undo stores a revision marker and clears the effective observation.
Earlier observations retain their original measurements, units and order.
Surviving observations can have gaps in their completion order. Workout status
and end time are preserved. Progress reads the current projection.

Undo publishes via the snapshot cutoff. Existing v7 readers rebootstrap the
unchanged projection shape, with `observation: null` for the affected set.
Captured snapshots from before the cutoff expire. Clients below the owner's
new contract-7 floor receive `426 upgrade_required`. Roll out the server before
the updated mobile client.

### Contract-5 rollout

The first accepted new command raises the owner's minimum sync contract to 5
in the same transaction as the mutation receipt and feed entry. All legacy
sync entry points then return `426 upgrade_required`. Owners who only send
legacy operations keep their existing minimum contract. Negotiation alone
never changes it. The server neither filters feed events nor serves an older
snapshot after the owner upgrades. The v1 account initialization and v4
training preferences endpoints remain available on the upgraded API.

Contract-5 clients submit workout resolutions through the v5 endpoint.
It accepts unchanged frozen v4 requests and reuses their original receipt
digests. Keep local and Save both can carry contract-5 snapshots when both
workout structures match. Contract-4 clients can continue resolving conflicts
for their eligible owners. Internal Flutter builds can use v5 sync for empty
start and active exercise editing. Hosted servers reject batches containing
new edit commands.
Migration 0007 retains existing owner data and requires a compatible API
binary for contract-5 owners and account retirement.


### Confirmed structural Keep local

`POST /v5/sync/workout-resolution` accepts `keep_local_with_backup` in
development and test environments. The request includes the reviewed
revision and generation, the local projection, `confirmed: true`, a
`mutation_id` and a stable `copied_workout_id`. The existing workout keeps
its root identity and receives the submitted exercise structure. The former
server projection is retained as a separate workout at revision 1.
Its exercise and set IDs are fresh. Observation ownership and substitution
links refer to the copy's child identities.

The receipt acknowledges the original workout's new revision and the retained
copy's identity. An identical retry reproduces that receipt. Ownership,
revision, generation and child identity checks run before a write. The
replacement, copy, receipt and bootstrap cutoff commit together. Clients
must bootstrap from contract 5 to install both workouts. Flutter's conflict review compares exercise order and asks for explicit
confirmation. It persists the request and copy ID before attempting delivery.
The client installs an authoritative snapshot and clears the conflict in one
SQLite transaction after acknowledgement. Existing drafts on the local branch
stay in place. A stale decision keeps the local workout available for review.

Use `--dart-define=DM_STRUCTURAL_WORKOUT_SYNC=true` with a non-release Flutter
build and a development or test API. SQLite11 guards edited projections and
frozen requests from older local readers. Keep a SQLite11-capable app when
rolling back. The older sync contracts and hosted admission rules are unchanged.

## Workout conflict resolution

`POST /v4/sync/workout-resolution` accepts `KeepLocalResolution`,
`KeepRemoteResolution` or `SaveBothResolution`. For Keep local, send
`command: "keep_local"`, a new `mutation_id`, the reviewed
`expected_generation` and `expected_revision`, and the reviewed local
`RootProjection` in `local`. The projection identifies the target workout.
The server preserves its identity and prescription and applies the submitted
lifecycle and set observations as one new workout revision. Missing or
retired workouts and incompatible prescriptions cannot be restored through
this command.

For Keep remote, send `command: "keep_remote"`, `aggregate_id`, a new
`mutation_id`, the reviewed `expected_generation` and `expected_revision`,
and `confirmed: true`. The app asks for explicit confirmation before queueing.
The server checks the reviewed revision under the same owner lock. It keeps the
authoritative workout values and advances the revision to acknowledge the
decision. The request carries no local workout payload.

For Save both, send `command: "save_both"`, a new `mutation_id`, the reviewed
`expected_generation` and `expected_revision`, the reviewed local
`RootProjection` in `local`, and a fresh, client-assigned `copied_workout_id`.
Keep the new ID and request unchanged when retrying. The server checks the
source workout and validates the local branch against its immutable
prescription. It keeps the original workout and revision and creates a
separate workout at revision 1. The copy retains the local lifecycle,
timestamps, session name and timezone, exercise definitions, set plans and
observations. It receives fresh exercise and set IDs, including the references
inside observations. Catalog variant references remain intact. The copy's
audit entry links it to the reviewed source identity and revision.

The accepted Save both response identifies the reviewed original in
`aggregate_id` and its unchanged revision in `accepted_revision`. It also
returns `copied_workout_id` and `copied_revision`. An exact retry returns the
same IDs and revisions. A used or retired destination ID is rejected.

The owner-scoped response uses the existing mutation result shape. An exact
accepted retry within the same generation returns `duplicate` and the same
receipt. A stale revision returns `conflict`. A different generation returns
`generation_conflict` and requires a new review. Before acknowledging a
resolution, the server verifies snapshot capacity and advances the feed cutoff
in the same transaction. Contract-1 and contract-3 clients continue through
their existing bootstrap and pull endpoints. The resolution does not raise
the owner's minimum contract.

## Boundaries and conventions

Process liveness is `GET /healthz`. The staging deployment now also prepares
`GET /readyz` (infrastructure endpoint, outside the versioned transport schema):
verified hosted configuration, restricted database role, current Alembic revision,
required table grants/forced RLS and empty-owner denial must pass. It returns
`{"status":"ready"}` or a sanitized 503 with `service_not_configured`/
`database_unavailable`; no user, token, connection or SQL payload is returned.
Readiness does not qualify email delivery or perform migrations. Unexpected
database errors in domain routes use the same safe 503 response rather than
printing parameter-bearing database exceptions. Current checked contracts are
otherwise unchanged. [Staging deployment](../infra/staging/README.md).

| Domain | Interface responsibility | First availability |
|---|---|---|
| Authentication | Supabase email OTP request/verification/refresh; API verifies JWT and active application account. No custom password store. | MVP |
| Account/profile | Initialize account, preferences, account export/deletion, local-owner lifecycle. | MVP |
| Catalog | Versioned catalog manifest/definitions; private custom movement/variant commands. | MVP |
| Routines | Read current immutable template, create routine, publish revised template, archive/delete with explicit semantics. | MVP |
| Programs | Publish immutable multiweek version, assign slots and explicitly reschedule/skip. | Phase 2 |
| Workouts | Create/start session, record/correct sets, group/substitute, finish/abandon/delete; read current history. | MVP |
| Synchronization | Push typed commands, pull ordered changes and bootstrap consistent current state. | MVP |
| Analytics | Local comparable history/PRs initially; bounded cloud queries with revision/freshness later. | MVP local; Phase 2 richer |
| Predictions | Versioned reference/estimate/unavailable result from dedicated numerical code. | Phase 3 |
| Recommendations | Preview, expose, accept/reject and audit proposed progression or program changes. | Phase 3+ |
| Assistant | Streaming conversation, bounded read tools, future-plan proposals and confirmed commits. | Phase 4 |
| Health | Device adapter/export state first; consented observation processing later. No generic cloud health-ingestion route in MVP. | Optional Phase 2 export; Phase 6 reads |

Use `/v1` for the initial cloud contract, UTC RFC3339 timestamps, UUID strings, explicit units and typed nullable measurements. Decimal mass/distance values are encoded as decimal strings; counts and seconds are integers where applicable. Cursors and confirmation tokens are opaque strings. JSON null retains unknown semantics; omitted patch fields mean no requested change.

The server derives the owner from verified identity. Client-controlled installation IDs and timestamps are provenance only. Never accept an assistant-selected owner or a generic SQL/query endpoint.

Generated OpenAPI, derived mobile DTOs/limits and cross-language fixtures are implementation artifacts under `contracts/` and `apps/mobile/lib/sync/`. Markdown remains the specification source of truth. Command-specific payload schemas are declared in OpenAPI; original validated operation JSON is retained for receipts and own echoes. Optional defaults normalize a separate domain copy without rewriting frozen requests.

## Authentication and account lifecycle

Mobile calls Supabase's supported SDK for OTP and refresh. Configure explicit code emails, production SMTP, verification limits and secure token persistence. After verification, `POST /v1/account/initialize` idempotently creates the app account/profile for the verified subject, validating current provider identity and deletion state. It cannot recreate an erased account using an old JWT.

The implemented initialization request is an empty, closed `{}` object. It accepts
no owner, email, device-selected identity or profile mutation. The API verifies
the JWT, then calls the configured HTTPS Supabase `/auth/v1/user` with the same
token and a publishable key. Current subject, confirmed email and provider account
eligibility must match. Redirects and oversized provider responses fail closed.
Provider unavailability returns a safe 503; invalid identity returns 401, without
creating an application account.

Within one restricted-role transaction, a per-owner advisory lock serializes
absent-account initialization with retirement, the existing `owner_state` guard
validates active state and insert-on-conflict creates a single minimal `profiles`
row with unit `kg`. This uses the existing application-account authority, not a
second user model. Repeated calls retain the generation, feed/cursor position,
profile and training data. It creates no personal workouts or device-ownership
model. The generated response extends `/v1/me` with `profile: {unit: "kg"}`.
Disabled/retired subjects return owner-bound `account_inactive`; an irreversible
retirement marker survives eventual account-row removal. The marker is an internal
erasure prerequisite, not a public deletion API or a completed purge workflow.

Authenticated API calls use `Authorization: Bearer <access-token>`. Signature/key, algorithm, issuer, audience, expiry and account state are checked. Supabase tokens/secret keys never appear in domain payloads or logs.

`GET /v1/me` reports cloud account state and supported contract capabilities. Offline cached identity remains sufficient for local training even when this call cannot succeed. Explicit logout locks the prior owner's local database; it does not silently discard pending work.

Bearer JWTs remain usable until expiry unless the provider rejects them or the
application account is disabled. Normal sync validates JWT claims and guarded
application state; it does not claim immediate refresh-session revocation detection.
Current-provider checks during initialization complement those checks. Account
disable is enforced again under the same owner lock as each mutation/snapshot.

Account export is a durable owner-scoped job returning a short-lived private download when ready. Account deletion requires a deliberate UI action and recent authentication, disables cloud writes immediately, and returns job status. It is not an assistant tool. Export/deletion status routes do not expose another user's jobs.

## Workout and routine commands

All owner-scoped authoritative mutations go through the same command engine and sync feed. Future online facades can call this engine; they must not bypass its receipt/revision checks. A direct mobile Supabase upsert is not an alternative mutation path.

Representative commands:

- `create_routine` and `publish_template`: root metadata and a new immutable template with ordered prescriptions.
- `create_session`: stable session/instance/set IDs and a self-contained plan snapshot, with optional source lineage.
- `record_set`: records actual values for an existing planned set or an explicitly added set, using a stable set UUID.
- `correct_set`: changes previously recorded observations, including reason/provenance; preserves prior values.
- `substitute_exercise`: creates a replacement instance while preserving the intended/original instance and its completed sets.
- `set_group` and `reorder_exercises`: explicit grouping/order changes; measured completion chronology remains separate.
- `complete_session` or `abandon_session`: lifecycle transitions preserving performed work.
- `delete_session`: explicit permanent deletion; no implicit create/upsert of retired IDs.
- `update_profile` and `create_custom_variant`: independent roots with the same owner/idempotency discipline.

Routine conflict resolution uses the existing commands and receipts. Keep local
publishes a new template with the reviewed head as its predecessor. Save both
creates a separate routine for the local plan. Keep remote and Resolve later need
no API write. Routine-capable contracts 3, 5, 6 and 7 read the publications,
subject to the existing owner contract floor for supersets.

Every workout command checks/increments the session root revision, including changes to children. A completed session uses historical correction commands rather than silently reopening. Read endpoints support owner filters, pagination and bounded comparisons; offline screens normally read SQLite instead.

## Sync examples

`POST /v1/sync/push` sends up to 50 eligible head commands from independent roots per request, with a 1 MiB decoded-body operating limit. Each complete command is limited to 256 KiB in the shared canonical UTF-8 representation, including a bounded envelope. Mobile/server serializers enforce the same bound before local acceptance; oversize drafts remain editable. Pack batches adaptively by byte size. Long free workouts use incremental `add_exercise`/set commands rather than an unbounded creation blob. One root's dependents wait for its predecessor acknowledgement before their envelope is prepared. A first `create_*` expects revision zero.

```json
{
  "schema_version": 1,
  "operations": [
    {
      "mutation_id": "3cbb7d94-81e0-4a36-b76f-e6473d85c9b0",
      "installation_id": "c211c4b4-c690-4904-ac66-eae61e7c9f5b",
      "aggregate_type": "workout_session",
      "aggregate_id": "1051c381-c887-419a-9f51-814446d2472f",
      "expected_revision": 7,
      "command": "record_set",
      "occurred_at": "2026-10-12T13:10:00Z",
      "recorded_at": "2026-10-12T13:10:04Z",
      "payload": {
        "session_exercise_id": "0f9ee9be-68d5-4cf0-b40d-51bd1d6d1b36",
        "set_id": "6849f41a-1460-4914-998a-d8084a404a89",
        "execution_status": "completed",
        "actual": {
          "load": {"value": "100.0", "unit": "kg", "basis": "total_external"},
          "reps": 5,
          "rep_convention": "bilateral",
          "effort": {"scale": "rir", "value": "2.0", "source": "self_reported"},
          "duration_seconds": null,
          "distance": null
        },
        "completion_seq": 9,
        "order_source": "logged"
      }
    }
  ]
}
```

The stored prescription for this set is not overwritten by `actual`. A timer observation would identify its measurement kind; it must not masquerade as measured rest.

```json
{
  "results": [
    {
      "mutation_id": "3cbb7d94-81e0-4a36-b76f-e6473d85c9b0",
      "status": "accepted",
      "aggregate_id": "1051c381-c887-419a-9f51-814446d2472f",
      "accepted_revision": 8,
      "accepted_at": "2026-10-12T13:10:05Z"
    }
  ]
}
```

Results are `accepted`, `duplicate`, `conflict` or `rejected`. Independent operations may succeed even if another root conflicts. Endpoint authentication/body-limit failures reject the whole request before domain execution. Exact retries return the original acknowledgement; the same mutation ID with a different validated body is rejected.

```json
{
  "mutation_id": "3cbb7d94-81e0-4a36-b76f-e6473d85c9b0",
  "status": "conflict",
  "aggregate_id": "1051c381-c887-419a-9f51-814446d2472f",
  "expected_revision": 7,
  "current_revision": 9,
  "error": {"code": "revision_conflict", "retryable": false}
}
```

Do not automatically retry that operation against revision 9. Present the preserved working branch alongside authorized server state. Resolution creates new mutation IDs.

`GET /v1/sync/pull?cursor=<opaque>&limit=100` returns ordered change batches, opaque `next_cursor`, explicit `next_position`, `has_more`, verified owner, schema version, generation and erasure epoch. Persist a full page and cursor atomically. The Phase 0 feed uses live `{position, operation, revision}` deltas reduced against the acknowledged shadow, or erased `{position, aggregate_id, redacted, retired_ids}` entries without personal payload. Bootstrap carries current projections. Permanent deletion redacts prior feed payloads while preserving positions and invalidates older snapshot tokens. Sync/snapshot responses are private and no-store.

`POST /v1/sync/bootstrap` prepares a consistent owner snapshot; page reads use the returned token. Bind token expiry, checksum, schema version, captured cursor and owner erasure epoch. Publication/page reads reject stale epochs, including a snapshot prepared before workout deletion but published afterward. Expired cursors/snapshots return typed recovery errors. Never discard pending local work during bootstrap. [SYNC_PROTOCOL.md](SYNC_PROTOCOL.md) defines commit order, materialization and retention.

The implemented request includes `installation_id`, binding a per-device snapshot
slot. The manifest includes verified owner, generation/epoch, installation, captured
position/cursor, page count, checksums and UTC expiry. Pages contain `roots` and
minimal `retired_ids`; checksums cover their exact canonical JSON before defaults.
`GET /v1/sync/bootstrap/validate?token=<opaque>` revalidates immediately before
activation and returns current `/v1/me` context. Activation rejects expiry,
generation/epoch mismatch, incomplete/corrupt pages and unusable retention cursors.
Already-issued responses cannot be recalled; subsequent authenticated contact
enforces newer erasure state before upload.

`/v1/me` advertises command/batch/page/snapshot limits plus `minimum_position` for
pruned feed history. Push responses wrap per-mutation results with owner/version/
generation/epoch context. `X-DM-Contract: 1` is supported; other versions return
`426 upgrade_required`. Cursor/generation expiry returns `bootstrap_required`;
expired/invalidated snapshots require staging recovery. `account_not_initialized`
pauses sync without deletion. `account_inactive` includes verified owner/version;
only a matching-owner lifecycle response permits local account erasure.

## Analytics and predictions

An analytics query names a capability and bounded parameters, such as exercise history, measured PRs or muscle working-set counts. Results include comparison conventions, time range, calculation version, coverage and source revisions. The LLM does not perform its own arithmetic over raw rows.

Local analytics can include unsynced working state and label it accordingly. Cloud analytics/predictions include only acknowledged state. Capture a committed owner-feed `visibility_cursor` in the same consistent read snapshot as server prediction features, with an exhaustive source manifest or manifest reference. Acceptance timestamps alone do not establish visibility when commit is delayed. A server answer cannot claim awareness of newer unsynced sets.

Phase 3 `POST /v1/predictions` requests an explicit task: `expected_reps`, `expected_load`, `next_set`, `session_outcome`, `estimated_strength` or `progression`. The first supported algorithms can return a reference or unavailable result for unsupported tasks. Do not expose a task as a validated estimate just because its enum exists.

Inputs identify the exercise variant/loading convention, prescription, prediction horizon and relevant session/root revision. The service computes trusted historical features. A request cannot insert fabricated outcomes or select another owner.

```json
{
  "prediction_id": "84f9d96f-7322-4e52-b44f-3566e1a3e184",
  "task": "expected_reps",
  "status": "reference",
  "method_version": "last-comparable-v1",
  "generated_at": "2026-10-12T13:12:00Z",
  "input_cutoff_at": "2026-10-12T13:11:58Z",
  "source_scope": "server",
  "visibility_cursor": "opaque-committed-owner-feed-fence",
  "source_revisions": [
    {"aggregate_id": "1051c381-c887-419a-9f51-814446d2472f", "revision": 8}
  ],
  "outputs": {
    "reference_reps": {"value": 5, "unit": "reps"},
    "reference_load": {"value": "100.0", "unit": "kg", "basis": "total_external"}
  },
  "evidence_count": 1,
  "missing_features": ["measured_rest"],
  "interval": null,
  "limitations": ["Historical reference, not a capacity forecast."]
}
```

`status` is `reference/estimate/unavailable`. Numerical output values always use typed value/unit structures; task-specific names distinguish `reference_reps` from `expected_reps`. Local results use `source_scope=local`, `visibility_cursor=null`, applicable `local_seq` alongside acknowledged revision, and a consistent local feature manifest. Statistical intervals remain null until calibrated; evidence counts are not confidence probabilities.

Requests/results are immutable, with explicit invalidation when supporting inputs change. Store method/model and feature versions, captured erasure epoch and whether a suggestion was displayed. Before storing/publishing a derived result, recheck owner access/epoch under the guard; stale work after erasure is discarded/recomputed. The numerical policy is defined in [PREDICTION_ENGINE.md](PREDICTION_ENGINE.md).

## Recommendation and assistant actions

Recommendations separate generation, exposure and acceptance. Rejection/override is a valid outcome, not a service error. `accept` never means a background mutation has already bypassed the normal domain path.

Future assistant tools expose bounded capabilities such as `get_today_plan`, `get_last_session`, `get_exercise_history`, `get_training_balance`, `get_prediction`, `get_progression_recommendation`, `propose_substitution` and `draft_program_change`.

Write flow:

1. A typed tool produces an owner-bound proposal with exact diff, target/base revisions, rationale, limitations and expiry.
2. The client checks for conflicting local pending work/drafts and binds its preview to each affected root's `local_seq`.
3. The user explicitly confirms that diff in UI. The app requests a short-lived owner/diff-bound confirmation capability through a dedicated authenticated UI path excluded from the model's tool allowlist. The server records the confirmation event and issues its opaque capability; no signing secret lives in mobile or model context.
4. Immediately before dispatch, one short local transaction rechecks those sequences/empty affected-root outboxes and durably reserves only those future-plan roots. Do not hold a SQLite transaction across the network. `POST /v1/assistant/proposals/{id}/commit` validates identity, token, diff digest, expiry, current policy/consent, cloud revision and idempotency before calling the same domain command engine; the server cannot observe unsynced client edits.
5. Reconcile the authoritative receipt through sync before releasing the local reservation. A timeout is an unknown outcome, not cancellation: query/retry the same commit identity and preserve the reservation across restart. An expired/stale preview is regenerated and reconfirmed. Record tool/proposal/command audit links. Other offline devices may still have pending edits; later CAS conflicts preserve them rather than silently merging.

The first assistant release commits only future routine/program changes. It can suggest an active-workout substitution, but the user applies it through the ordinary local picker flow. It cannot edit historical outcomes, export private records, delete accounts or change health permissions. Conversation transport can use SSE; reconnects identify a turn ID to avoid generating duplicate commits or treating partial output as confirmation.

Offline users retain all core features. Assistant UI explains unavailable cloud reasoning and offers normal workout controls. Cached responses include their age and data revision. [CHATBOT_ARCHITECTURE.md](CHATBOT_ARCHITECTURE.md) specifies tool permissions and grounding.

## Health interfaces

Phase 2 adapters export only a designated device's cloud-accepted completed workout summary with a stable session identifier and monotonic version. Before each native write, refresh active account, exporter generation and latest nondeleted completed-session revision; drop obsolete intents. Reconcile again after native acknowledgement and compensate if a correction/deletion raced the write. Record provider ID, export revision/status and retry state. No fabricated energy, heart rate or GPS.

Later health reads are purpose-specific device capabilities with provenance, coverage and consent. Do not introduce an unrestricted upload endpoint or send raw observations into chat context. Permission denial/revocation, availability and deletion differ across platforms; [HEALTH_INTEGRATIONS.md](HEALTH_INTEGRATIONS.md) is authoritative.

## Errors, limits, and compatibility

Errors have `code`, safe `message`, `retryable` and `request_id`; domain conflicts can include authorized target revision. Do not expose credentials, SQL, another owner's existence or raw request payloads.

| Condition | Transport/default behavior |
|---|---|
| Expired/missing cloud credentials | HTTP 401; preserve local work and pause sync. |
| Inactive/deleting account | HTTP 403/410 as appropriate; block upload and apply owner lifecycle. |
| Unauthorized/missing target | Non-enumerating not-found result. |
| Wrong revision/retired ID | Conflict or rejected typed operation; explicit resolution required. |
| Unsupported schema | `upgrade_required`; preserve local/export access and pending bodies. |
| Invalid domain values | HTTP 422 or rejected operation with field codes. |
| Expired cursor/snapshot | `bootstrap_required` / `snapshot_expired`; no local reset. |
| Rate limit | HTTP 429 with bounded retry guidance. |
| Capacity/transient dependency failure | Typed capacity/temporary error; no silent truncation. |

Rate limits are per subject/device/IP as appropriate, with separate stricter OTP, assistant and expensive-export budgets. Production tuning follows abuse/load testing rather than universal guessed requests-per-second values.

Support current and previous released client contracts during rollout. Additive fields, unknown optional output handling and schema-specific validation preserve compatibility; do not silently ignore unknown mutation commands. Pin dependencies and generate clients from reviewed schemas. Contract fixtures cover decimal units, null/zero, root CAS, retries, tombstones, freshness and proposal confirmation. See [TESTING.md](TESTING.md).

## Standalone routine deletion

Apply migration `0012` before deploying the API. The existing invite-only
admission applies to `/v9`. A `POST /v9/sync/push` body uses integer
`schema_version: 9`. Use the existing sync operation envelope with
`aggregate_type: routine`, `command: delete_routine`, an empty `payload` and
the positive `expected_revision` reviewed by the owner and the last synchronized
`expected_generation`. A stale generation fails before revision checks. The established
accepted, duplicate, conflict and rejected results apply. A conflict is
resolved by reviewing the latest revision and submitting a new mutation ID.
IDs retired by an accepted deletion cannot be reused.

A successful delete advances the erasure epoch and invalidates outstanding
bootstrap pages. A fresh contract 9 page includes `retired_routine_roots`.
Only the affected owner requires a contract 9 client after deletion.
[Routine deletion synchronization](SYNC_PROTOCOL.md#standalone-routine-deletion)
