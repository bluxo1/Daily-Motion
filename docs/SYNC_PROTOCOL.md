# Offline persistence and synchronization

The implemented internal [routine extension](ROUTINE_CLOUD_SYNC.md) defines the
contract-3 compatibility boundary, immutable template lineage, pending branches
and mixed bootstrap/feed behavior. The contract-1 workout shapes and separate
O3 recovery authority are preserved.

The development [active workout editing extension](API.md#active-workout-editing-compatibility)
uses the same owner-wide refusal boundary at contract 5. Its new commands
raise the minimum contract only upon acceptance. A legacy reader never
advances a cursor over omitted edits or installs an incompatible snapshot.

The internal [hold and carry extension](API.md#hold-and-carry-measurements)
raises the owner-wide compatibility floor to 6 on the first accepted measured
mutation. Earlier clients stop with an upgrade response and keep local data
and frozen requests. Version-6 clients continue to use the same outbox,
revision checks, idempotency receipts and transactional snapshot recovery.

An accepted [measured routine target](API.md#measured-routine-targets) raises
the owner-wide floor to 8. The gate applies to existing cursors, staged snapshots
and frozen requests. A contract-8 client can read accepted earlier operations.
It freezes new measured routine and workout operations through the same per-root
outbox and receipt mechanism. Starting a measured workout carries the entire
prescription even if its source routine has a pending publication.

Status: accepted planning baseline. Updated: 2026-10-12. Implementation and fault qualification are still required.

Connected Phase 0 desktop implementation evidence is recorded in
[IMPLEMENTATION.md](IMPLEMENTATION.md). Physical-device and release qualification
remain required; the guarantees below are unchanged.

This document owns the synchronization protocol. Domain meanings are in [DATA_MODEL.md](DATA_MODEL.md); representative envelopes and errors are in [API.md](API.md). The design deliberately supports independent devices without promising simultaneous editing of one workout.

## Guarantees and boundaries

- Workout interactions succeed after an atomic local SQLite commit, never after a network round trip.
- A retry cannot create a second workout, exercise instance, set, or accepted mutation.
- A remote pull cannot overwrite a pending local change or silently resolve a meaningful conflict.
- Session completion, historical correction, substitution, reordering and deletion use the same revision boundary as ordinary set logging.
- First signup requires connectivity. After a verified account is cached, failed refresh or expired cloud tokens pause synchronization rather than local training.
- OS background execution, push delivery and network-reachability hints improve freshness; they are not correctness dependencies.
- There is no strict global single-active-workout invariant while offline. Enforce one active session per device and preserve independent session IDs.

The runtime stores an acknowledged server shadow, a working local projection, pending commands and a monotonic `local_seq` per aggregate. These are separate concepts. A local UI revision must never be passed off as a server-accepted revision. Installing changed clean server state also advances the local sequence used to invalidate previews; shadow-only updates do not rewrite a pending branch.

## Aggregate boundaries

Use one root revision for each workout session and each routine. Every session child mutation advances its root. Program publication later follows a program root revision with immutable published content. Profiles and private custom catalog resources have their own roots.

This intentionally makes disjoint changes to the same workout conflict across devices. It is simpler and safer for MVP than field merges, CRDTs or child-level optimistic concurrency. Command payloads still carry only necessary changes; editing a set does not upload the entire workout.

A session's prescription and exercise snapshots make it independently interpretable. Source routine/template/program IDs are optional lineage. A blocked routine upload must not block an otherwise valid session backup. Required new private catalog references may have explicit outbox dependencies; locally recorded work remains available while those synchronize.

## Local command transaction

1. Validate the action against the working projection and owner, including the shared serialized-command bound before accepting it. Existing set UUIDs and status checks prevent rapid double taps from recording a second set. Oversized edits retain their draft and explain the limit; they cannot strand an accepted outbox head.
2. Assign stable client UUIDs and a new mutation UUID. Record event time and provenance without using device time for conflict ordering.
3. Commit working changes, local observation revisions, `local_seq`, dependency information and an outbox entry in one SQLite transaction.
4. Render success and emit completion haptics after that commit. A storage failure keeps the set visibly uncommitted and offers retry without claiming success.
5. Attempt foreground sync when appropriate. A failed upload changes sync status, not workout status.

Pending numeric-editor drafts are also recoverable, but they are not completed performance observations. On relaunch, restore the active session and drafts before attempting cloud requests.

## Outbox and push

Each outbox entry records mutation ID, root ID/type, command, schema version, installation ID, local sequence, base revision, dependencies, immutable transport body after preparation, attempt count and delivery state.

- Send one eligible head command per root at a time. Independent roots can appear in the same bounded push batch.
- The first pending command retains the acknowledged revision on which the working branch originated. A creation expects revision zero and an unused ID.
- A dependent command obtains its expected revision from its **own predecessor's accepted receipt**, not whatever revision was most recently pulled.
- Freeze and persist the complete transport body before its first network send. Every retry uses identical content and mutation ID.
- Commands not yet prepared can retain local dependency metadata. Never change a previously sent envelope to disguise a conflict.
- Dependency cycles are invalid; failed/conflicted required dependencies pause their descendants. Independent roots continue.
- Use bounded exponential backoff with jitter. Retry timeouts and transient server failures; authentication failures await reauthentication; validation and revision conflicts require action.

If the server response is lost after commit, the receipt resolves the retry. If the app crashes before locally acknowledging that response, the same receipt resolves the next launch.

### Server acceptance transaction

Authenticate the request and establish owner context from verified credentials. Check application account state, not just JWT validity. Use a non-owner runtime DB role and tenant policies.

For each eligible command, one database transaction:

1. Locks the owner's sync-state row using a consistent lock order, then rechecks current account state and feed generation under that lock. Account deletion uses the same lock before disabling access. A pre-transaction authentication check alone cannot prevent a deletion race.
2. Checks the unique `(owner_id, mutation_id)` receipt and canonical request digest. Exact retries return the recorded acknowledgement; reuse with different content is rejected.
3. Checks ownership, retired IDs, root existence, expected revision and domain invariants.
4. Applies normalized projection changes, appends changed historical observations and advances the root revision once.
5. Advances the transactionally protected owner feed position and appends a complete atomic change batch.
6. Stores the acknowledgement receipt and any required durable derived-work job.
7. Commits all of these together.

Receipt metadata contains the request digest, result, affected IDs and accepted revision, not copied notes or set payloads. A duplicate receipt reports its historical acknowledgement; it does not assert that the entity has not subsequently changed or been deleted.

Every syncable owner-domain mutation path, including future assistant and administrative writes, uses this domain transaction. Internal receipt/job bookkeeping and prediction audit storage do not invent training changes or recursively enter prediction features. Jobs recheck purpose-appropriate owner state under the same guard before publishing effects: ordinary exports/derived results require `active`; narrowly authorized erasure cleanup permits `deleting` and cannot recreate payloads. Never hold that lock across external network work. Shared catalog publication has a separate version manifest; it does not fabricate user mutation feed entries.

## Commit-ordered pull

An opaque cursor binds account/feed generation and owner feed position. It is not a client timestamp or raw globally allocated sequence. Owner sync state also maintains an `erasure_epoch`, advanced under the owner guard on permanent data deletion. This invalidates in-flight materialization/derived publication without resetting ordinary feed ordering.

PostgreSQL sequence allocation does not follow transaction commit order. If transaction A reserves 100, transaction B commits 101, and A commits afterward, a cursor advanced to 101 could miss A. The owner row lock and transactional counter avoid that gap. [PostgreSQL sequence behavior](https://www.postgresql.org/docs/current/functions-sequence.html), [row locking](https://www.postgresql.org/docs/current/explicit-locking.html)

Return ordered, bounded pages of atomic root change batches with `next_cursor` and `has_more`. Never split one accepted command's changes across pages. If a batch exceeds the transport limit, return a typed capacity error and trigger an explicit supported snapshot path; do not truncate it.

On the client, persist the entire validated page and advance the cursor in the same SQLite transaction:

- Clean roots adopt the new shadow and working state.
- Roots with pending commands update only their shadow and conflict/freshness metadata. Preserve the working branch and its original base.
- Own mutation echoes reconcile with receipts; they are not external conflicts.
- A late acknowledgement never downgrades a newer shadow.

A future assistant confirmation may reserve only its affected future-plan roots. Treat those reservations like pending branches for pull installation until the authoritative commit outcome is reconciled. Active workouts and unrelated roots remain responsive. [CHATBOT_ARCHITECTURE.md](CHATBOT_ARCHITECTURE.md) defines the short local reservation transaction and timeout recovery.

Example: device A's command is accepted at revision 12; device B subsequently creates revision 13. A's queued next command still expects 12, even after pulling 13. It must conflict rather than silently rebase.

Sync after local commits, foreground/resume, successful login/refresh, and user retry. A network interface indication is only a hint; actual HTTP success determines connectivity. Drain bounded work while foregrounded, without blocking controls.

The client shares one in-flight drain. Manual retries during a turn request one
forced follow-up with the current credentials. Authorization changes stop new
requests from the superseded turn. Already-started requests can settle under
their existing owner and frozen mutation identity.

When a turn reaches its pull page budget and the feed has more pages, it
continues from the installed cursor in the next turn. It waits for the
last page before preparing or sending any queued uploads.

## Conflicts and recovery

A conflict returns the latest authorized root revision and a bounded description or reference to current state. Preserve local state, its base and pending branch. Pause uploads for that root, continue local logging, and display a recoverable sync issue outside the primary completion control.

If an already-conflicted workout has a newer downloaded revision than its
unfrozen head's original base or predecessor receipt, the client marks the
command conflicted locally. A frozen head remains eligible for exact replay so
the server can provide its prior disposition.

The conflict screen shows server and local differences. Supported explicit resolutions are:

- Use server state after confirming what happens to local pending work.
- Apply reviewed local changes to the latest server state as new commands/mutation IDs.
- Preserve a workout branch as a new session with a new ID after user review, with linkage indicating an intentional copy.

The versioned [workout resolution endpoint](API.md#workout-conflict-resolution)
checks the reviewed generation and remote revision under the owner lock. It
publishes the chosen projection through a snapshot cutoff. Older cursors
bootstrap before reading new feed events, and snapshot installation preserves
pending local branches. The resolution event retains both projections for audit
until workout erasure. Frozen client requests are unchanged. The client saves the reviewed branch, generation, revision and mutation ID as
one immutable SQLite request. The workout remains in conflict while the request
is queued or awaiting a receipt, and recording changes to that workout pauses
during this time. Other workouts can still sync. On a matching accepted or
duplicate receipt, the client archives the superseded journal rows with their
original bytes and clears the conflict in the same transaction. A stale
revision or generation retains the editable local branch for another review.
An accepted receipt superseded by a newer downloaded version also retains the
conflict.

Keep local preserves pending set drafts in the active workout. Keep remote
requires confirmation and leaves the working branch and drafts in place until
the server acknowledges the reviewed cloud revision. After acknowledgement,
the client refreshes the server snapshot into its shadow. It then installs the
accepted cloud projection and archives the replaced local projection, original
outbox rows and set drafts in the same SQLite transaction. A failed snapshot
download leaves the frozen resolution available for retry.
Both actions use the snapshot cutoff and existing contract-1 endpoints.

In the admitted v7 showcase, confirmed set undo uses the same outbox and
revision checks. A stale correction or undo remains on its original branch for
review. Accepted undo advances the owner cutoff and expires earlier snapshot
tokens. Peers bootstrap a null effective observation. Retained local branches
can still be resolved explicitly through Keep local, Keep remote or Save both
under the reviewed cloud revision. The audit history retains prior observations.

No automatic last-write-wins, clock-based selection, or guessed merging of two measured outcomes. A resolution racing another device can conflict again without discarding either branch. A deleted server root cannot be resurrected under its retired ID; recovery creates a new ID.

The Save both server command creates an independently erasable workout while
leaving the reviewed cloud workout intact. The copy starts at revision 1 with
fresh exercise and set identities. Its owner-scoped resolution audit stores the
copied baseline and links the source workout and reviewed revision. The
copy, receipt and snapshot cutoff commit atomically. A contract-1 client
discovers the new workout in its existing bootstrap and resumes normal pull
after the cutoff.

The Flutter Save both action requires confirmation and freezes a new copy ID
with the reviewed local projection and cloud revision. The retry keeps that
ID and the original request bytes. The app waits for the matching receipt and
an installed copy from the server snapshot before replacing the conflicted
original with its authoritative cloud version. If the original advanced after
acceptance, the app uses its newest downloaded version once the saved copy is
available. It archives the displaced local projection, drafts and frozen
outbox in the same transaction that clears the original conflict. Drafts stay
in the archive because the copy has new set identities. Stale requests leave
the local branch available for another review.

### Routine conflict resolution

Review shows the working plan and the last downloaded cloud plan, including
exercise order, set targets and ordered superset membership. Resolve later
leaves both branches and the outbox in place. If a cloud plan is unavailable,
review remains available and the choices wait for a downloaded plan.

Keep local publishes the complete reviewed local plan as a fresh immutable
template on the existing routine. The new publication uses the reviewed cloud
revision and predecessor. A competing publication creates another conflict.
Keep remote selects the downloaded cloud template on this device. Save both
also selects that template and creates a new routine with the local plan and
fresh routine and template IDs. Any newer cloud publications continue to arrive
through normal pull. Exercise and set IDs are scoped to the prescription and
remain intact with the group's membership and order.

The choice is confirmed locally against the current editor revision, cloud
template and sync generation. SQLite commits the outcome, any new journal entry
and the archive of superseded mutations together. This retains the original
frozen bytes and immutable templates, and an exact local retry reuses the same
outcome. New writes are pending until the existing push/receipt path accepts
them. The owner can use the resulting plans offline, and new device downloads
see the resolution after ordinary sync. The wire contracts and PostgreSQL
schema stay the same. SQLite 16 adds a private resolution archive. Older
builds require an upgrade to open that local database because editor revision
can now advance when a previous template is selected.

Existing workouts keep their self-contained snapshots. Historical corrections
remain explicit commands.

### Standalone routine deletion

The invite-only contract 9 client lets the owner confirm permanent deletion in
**My routines**. SQLite hides an enrolled routine and stores the command, reviewed
revision and last known generation atomically. The deletion survives process
restart without network access. A creation that has never been sent can be
discarded immediately. For a routine already sent or in flight, earlier
publications are acknowledged first and the command is retried with the same
mutation identity and payload.

The server checks the expected account generation and applies compare-and-swap
to the owner-scoped routine revision. A
concurrent edit requires the user to keep the routine or explicitly confirm the
latest synchronized version. A receipt makes retries idempotent. An accepted
deletion retires the routine and template IDs, redacts earlier planning feed
payloads, expires bootstrap pages and advances the erasure epoch. The independent
ledger fences a restore behind that epoch. Contract 9 bootstrap identifies the
retired routine roots in `retired_routine_roots` (a subset of `retired_ids`), so each
device removes the saved plan and its pending planning edits. Workout snapshots,
start receipts, observations and progress remain independently recoverable.

Contract 8 readers could treat a missing routine as an edit conflict or reject a
retired routine ID as a collision. Contract 9 introduces the typed tombstone
without changing the contract 8 payloads. Only an accepted deletion raises the
owner's minimum reader to 9. Older clients then see `upgrade_required` and keep
local pending work. Upgrade both devices before deleting a synchronized routine.

## Bootstrap and cursor expiry

Initial download, cursor expiry and feed-generation changes use a consistent bootstrap. Feed pages have a rolling 90-day transport retention default; historical workouts persist independently. Long-offline clients bootstrap rather than losing their outboxes.

1. In a short `REPEATABLE READ` transaction, read account generation, `erasure_epoch`, feed position `B` and all authorized current syncable projections.
2. Materialize immutable pages into private transient snapshot tables, then close the database transaction. Do not hold a transaction across HTTP requests.
3. Reacquire the owner guard and verify current account state, generation and captured `erasure_epoch` before publishing an owner-bound token containing version, `B`, expiry, page count and checksum metadata. A deletion during materialization invalidates publication even when the account remains active. Bind snapshot tokens/pages to that epoch; every page read checks current owner access and validity.
4. Authenticate every page request. Pages are immutable and can be retried independently.
5. Import into staging shadow tables. Validate every page and atomically activate the new shadow/cursor only when complete.
6. Preserve original pending bases, working projections, dependencies and local-only creations. Read their latest state during the activation transaction so logging that occurred during download is not lost.
7. Pull strictly after `B`.

Initial operating defaults are a 15-minute token expiry, approximately 512 KiB pages, a 64 MiB serialized snapshot ceiling and one in-progress snapshot per owner/device. These are bounded service policies, validated against a ten-year realistic history fixture and revisited from measurements. A capacity failure retains existing local state and returns actionable diagnostics; no silent historical truncation.

Expired or invalid incomplete snapshots discard staging data only. Snapshots contain current domain projections, not old correction payloads, model datasets, conversations or raw health reads. Ownership, deletion cascade and expiry cleanup apply to their temporary pages. [PostgreSQL transaction isolation](https://www.postgresql.org/docs/current/transaction-iso.html)

Snapshots also carry minimal retired root/child IDs, so bootstrap after feed
pruning cannot reactivate erased identifiers. The connected implementation stages
immutable raw pages durably, validates exact checksums before normalization, and
rechecks owner/generation/epoch/expiry before one atomic activation. A page and
cursor share a transaction; acknowledgement revisions, local sequence and owner
feed positions remain distinct. Root revisions are not compared to feed positions.
Pending branches retain their original bases during recovery. A final validation
request reduces the activation race window but cannot recall already-issued
responses; the next authenticated contact enforces any newer erasure epoch.

A disaster restore can change generation while reusing, lowering or raising root
revisions on a divergent timeline. Revision order across that boundary does not
prove ancestry. Preserve divergent acknowledged local work, including work absent
from the backup, as an explicit conflict; install the restored shadow separately
and durably pause affected uploads across logging/restart. Retired IDs remain
authoritative. This client safeguard does not bind old push envelopes to a
generation: keep restored writes closed until qualified-client admission, branch
reconciliation and independent deletion-ledger/erasure high-water replay. The
[restore procedure](../infra/RECOVERY.md) owns operator steps; local tests do not
qualify reopening a hosted restored environment.

## Deletion, logout, and account lifecycle

An explicit permanent workout deletion checks its root revision, immediately removes its current projection/analytics eligibility, retires root and child IDs and emits a tombstone. Under the same acceptance guard, advance `erasure_epoch` and redact that root's personal values from older feed bodies while preserving feed positions/receipt metadata; mark those entries redacted for transport, not as old live observations. Invalidate existing owner bootstrap tokens and enqueue their page cleanup so an old snapshot cannot serve erased values. In-flight exports/predictions/assistant evidence carry their captured epoch and recheck it before storing/publishing derived payload; stale work is discarded/recomputed, not permitted to recreate erased copies. Personal values in revisions, materialized copies and dependent intelligence records enter the purge process defined in [SECURITY.md](SECURITY.md). Use private no-store transport responses; previously issued network responses cannot be recalled. Deleting an exercise instance through an ordinary historical correction retains correction history; permanent data erasure is distinct and clearly labeled.

Keep minimal receipts and retired IDs while the account exists, including after feed pruning. Updates never become creates, and creates cannot reuse retired IDs. Retention optimizations require an explicit device/generation expiry protocol before they may weaken these guarantees.

Explicit sign-out removes cloud credentials and locks the account's local database. Retain unsynced work under its original owner unless the user explicitly chooses permanent local removal. Another account cannot upload it. Reauthentication of the same identity resumes delivery; transient refresh failures do not emulate sign-out.

Account deletion takes the owner guard, disables cloud mutation/bootstrap immediately, cancels jobs and then purges owner payloads and metadata. Backend initialization cannot recreate an erased account from an old still-valid JWT: it must verify current provider identity and deletion/revocation state. Retain only necessary short-lived revocation markers according to the security policy. Restore-time deletion suppression is maintained outside restored application snapshots.

An offline device cannot be instantly revoked or remotely erased. On its next authenticated contact, apply deletion state before upload. Never promise device erasure without contact. A user creating a genuinely new account receives a new owner identity; old pending data is not automatically transferred.

## Timers and background work

Rest timers use persisted local anchors/deadlines and elapsed monotonic time when reliable. Restore from wall-clock anchors after process loss, marking uncertain observations after clock changes, reboot or delayed entry. The display is a projection; neither periodic ticks nor a server timer are historical measurement sources.

Notification denial, device lock, Doze, app termination or unavailable background refresh must not corrupt logging or timer state. Notifications are best-effort reminders. Foreground restoration corrects the countdown from its anchors. [Apple scheduling limits](https://developer.apple.com/documentation/backgroundtasks/bgtaskrequest/earliestbegindate), [Android background work](https://developer.android.com/develop/background-work)

## Compatibility, monitoring, and qualification

Version command schemas and support the current and previous released mobile contract during rollout. Reject unsupported cloud commands with a typed upgrade error while preserving local work and export access. Test local migration of active sessions, drafts and frozen outbox bodies. Server additive rollout precedes clients; destructive cleanup waits until compatible migration and recovery paths exist. A command is bounded to 256 KiB in the shared canonical UTF-8 representation; adapt batch packing to the 1 MiB request limit. Incremental exercise/set commands support long free workouts without an unbounded creation blob.

Monitor oldest pending age, conflicts, retry categories, idempotency digest mismatches, bootstrap failures and owner-lock contention without logging workout payloads. Background freshness is not an SLA. Logging responsiveness is independently qualified on real devices.

```mermaid
sequenceDiagram
    participant U as User
    participant M as Mobile domain
    participant L as SQLite
    participant A as API
    participant P as PostgreSQL
    U->>M: Complete existing set
    M->>L: Atomic projection + revision + outbox
    L-->>M: Durable commit
    M-->>U: Completion feedback
    M->>A: Frozen mutation and expected revision
    A->>P: Authorize + CAS + feed + receipt
    P-->>A: Atomic commit
    A-->>M: Accepted revision
    M->>L: Acknowledge without replacing pending branch
    Note over M,A: Lost response retries the same mutation ID
```

Required fault scenarios include process loss at every commit/ack boundary, duplicate/reordered delivery, disjoint edits, completion racing a child change, late own acknowledgements, deletion with stale creates, bootstrap during logging, expired snapshots, authentication loss, account switching and cursor reset. [TESTING.md](TESTING.md) defines release qualification; these guarantees must be demonstrated before the first public release.
