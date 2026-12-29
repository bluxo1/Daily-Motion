# Simple supersets

The internal `DM_SUPERSET_SYNC` development build supports simple supersets
in routine plans and active workouts. The editor allows any two or more
exercises in a group, ordered by the user. An exercise belongs to one group at
most. Group ordering is independent of the underlying exercise order. The
editor can reorder groups and members, change rest, or remove a group while
retaining its exercises.

Saving a routine publishes a new immutable template. Starting a routine copies
its exercises, sets and groups to the session, remapping membership to the new
session exercise IDs. Workout edits apply to that session only. A substitution
replaces the original exercise in the group's traversal; the original exercise
keeps its existing sets and drafts. A skipped exercise stays visible in the
prescription and is omitted from remaining logging suggestions.

Rounds use each member's set at the corresponding planned ordinal. The logger
suggests the next unrecorded set in group order and still allows deliberate
out-of-order entry. Only a new attempt on the designated last member starts
round rest when every member has an attempted set in that round. Missing or
skipped sets and zero-second targets produce no new timer. Observations retain
their actual logging sequence. The durable timer is a planned reminder and its
timing is separate from any observation of actual rest.

## Synchronization and migration

`/v7/me` and `/v7/sync/*` carry grouped template prescriptions, workout starts,
active group changes, snapshots and conflict resolution. Groups contain an
ordered `exercise_ids` list and `rest_seconds`. Commands
`create_grouped_session` and `set_supersets` share workout revision checks and
mutation receipts. An empty `supersets` list in `set_supersets` removes all
groups. Routine publications use the existing routine mutation names with a
contract-7 prescription. Workout conflicts treat group membership and order
as structure. Confirmed structural replacement backs up the displaced
workout and remaps the backup's group membership to the copy's exercise IDs.

Older clients continue using their original endpoints for compatible owners.
The first accepted grouped command raises that owner's reader floor to seven.
Previous clients then receive `upgrade_required` and retain local work. Frozen
mutation envelopes carry forward as exact operation bytes. A compatible
client can resubmit them through the newer batch endpoint.

PostgreSQL migration `0010` adds nullable group JSON to owner-scoped workouts
and extends existing compatibility constraints. SQLite schema 15 stores groups
inside the existing session and template JSON. SQLite upgrades retain existing
plan, set, draft and outbox bytes. A downgrade after grouped writes requires
a forward fix. Keep the internal flag disabled to stop new adoption while
retaining the reader and migration.

Physical-device timer, notification and accessibility qualification remain
open under the existing release gates. See [testing](TESTING.md) and the
[completion matrix](MVP_COMPLETION_MATRIX.md).
