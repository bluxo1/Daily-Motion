# Showcase privacy and data ownership

The invited-account [showcase](SHOWCASE.md) supports device and account training
export, permanent workout deletion and an account deletion request. The
[retention policy](SECURITY.md#retention-deletion-and-portability) continues to
govern public release qualification.

## Export

From **Train**, open **Account options**, then **Privacy**. **Export this device** uses the current verified
local-owner grant and works offline. It includes the locally available workout
projections, observations, routine templates, drafts, private notes, custom
exercises and training preferences. It can include unsynchronized edits and
does not promise to reflect later deletions from another device.

**Export account and this device** requires an authenticated connection. The
file has separate device and synchronized sections with their source,
generation and erasure epoch. The account section contains the accepted
workouts, historical observation revisions, immutable routine templates,
training preferences and synced notes. The app synchronizes first and refuses
to combine different generations or erasure epochs. No tokens, passwords,
device session keys or unrelated owners' data are included.

The account response is capped at 8 MiB. A capacity error leaves the export
unsaved, with device-only export still available. The server holds no
downloadable artifact or persistent export job. Android and iOS show their
document picker and report success only after the platform reports a save.
An exported copy at a user-selected destination is outside app retention and
cannot be revoked. iOS uses a private temporary staging file and clears it at
completion or the next app launch. Native file-provider behavior still needs
physical-device qualification.

## Workout deletion

Open a workout, choose **Permanently delete workout**, and confirm. Active
workouts show the action in **Workout options**. An exclusively local workout
can be erased offline if its create was never prepared for upload. A frozen
or previously synchronized workout needs connectivity. An uncertain create
must be synchronized before attempting deletion.

The online operation checks the reviewed aggregate revision, generation and
authenticated owner before using the existing delete command. The transaction
retires the workout, exercise and set UUIDs, purges observations and private
notes, redacts prior feed payload and invalidates old snapshot tokens. Other
devices consume the tombstone and discard matching drafts and pending branches.
A stale revision is a conflict. An interrupted request can be retried and the
app reports success only when deletion is confirmed. Routines and independently
saved workouts retain their own identities.

## Account deletion lifecycle

In **Privacy**, request a new email code, enter it and confirm **Delete account
training**. The API verifies a signed OTP authentication timestamp within five
minutes and asks the identity provider to verify the currently authenticated
user. The application transaction disables access and erases the owner's live
training and profile payload, including routines, history, notes, receipts and
snapshots. A committed response reports **Training erased** and **Provider
identity cleanup pending**. The immutable retirement record makes retry
idempotent and blocks account re-creation from an old provider session.

The request device clears its account data and locks the owner store. Other
devices apply the authenticated account-inactive response on their next
connection. Stale offline copies cannot be remotely erased at the instant of
the request. SQLite secure deletion is enabled for new app opens. Physical
storage remanence, WAL media and device backup behavior require separate
qualification.

The showcase operator uses the protected retirement records to reconcile and
remove the sign-in identity in the dedicated provider project. Use the owner UUID
and confirm the provider project before cleanup. Keep the operator's completion
evidence in the restricted operational record. The API has no provider admin
credential and reports no provider deletion result. A provider outage or
database failure before training deletion commits cannot produce a success
response. Retain minimal retirement metadata while any older backup or provider
identity could authorize resurrection. The provider backup expiry, retention
schedule and cleanup timing need hosted operator verification.

## Independent erasure checkpoints

Provision a dedicated, private, durable POSIX filesystem mount for the showcase
ledger. Keep it independent of the application PostgreSQL backups. Use one
writable showcase target and point it at the same ledger after process
restarts. The API never creates or resets the ledger identity. Set
`DM_SHOWCASE_ERASURE_LEDGER_DIR` to the mount's absolute path and
`DM_SHOWCASE_ERASURE_LEDGER_ID` to a new UUID. Create a file named `ledger-id`
in the mount containing exactly that UUID and give the restricted service
account access to the directory. Keep the directory out of source control,
logs, deployment artifacts and the mobile config.

Before committing an erasure, the API writes and fsyncs a replacement checkpoint
with the owner epoch, account retirement flag and digest of retired UUIDs. The
owner lock coordinates erasures on the designated database. A missing ledger
identity, corrupt checkpoint, older restored epoch or inconsistent retired-ID
set fails closed. A crash after checkpoint publication and before the database
commit can also fence that owner. Preserve both stores and investigate from
authorized evidence in that case. Keep the target closed when state is
uncertain. Never reset a checkpoint to get the API back online.

The ledger is a fail-closed comparison, with no automatic restore replay
or hosted activation workflow. Keep restored targets isolated from older API
binaries that predate checkpoint enforcement. Begin a fresh showcase database for this
configuration. A database with historical erasures and no independent
checkpoint requires operator reconciliation before use. Follow the
[restore runbook](../infra/RECOVERY.md) for isolated targets. Keep restored
targets behind the existing recovery fence until an approved process has
reconciled evidence. Managed durable mount, separate custody, restore
reconciliation, provider removal, backup expiry and physical mobile behavior
remain open qualification items.

## Compatibility

The privacy endpoints are additive and showcase-only. They authenticate the
existing owner and retain their v7 route names with contract 8 and 9 clients. Existing
tombstone and disabled-account formats still apply to compatible older clients.
Production and staging keep their admission rules. Account data exports are
versioned JSON documents and are separate from import and synchronization.
