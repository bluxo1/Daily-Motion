# Device-local training preferences

The Phase 0 candidate brings the previously reviewed preference implementation
onto main `d8478d2`, which already includes measured records and editable draft
reuse. Its scope is manual preferences on this device. Account onboarding and
cloud preference policy remain open. See the
[architecture investigation](PROFILE_ARCHITECTURE_REVIEW.md).

## Implemented behavior

After verified sign-in, Entry preferences on Train/History/Progress lets an owner
choose kg/lb, strength/hypertrophy focus and RIR/RPE scale. USER_FLOWS already names
the focus choices and kg operating default; DATA_MODEL specifies effort scales.
No category was invented from the audience. Unset choices remain null; server
initialization's kg is not imported as confirmed intent. A settings row is not
an onboarding-completion flag.

Save acknowledges SQLite and says **Saved on this device**. The screen says
**Not synchronized**. Concurrent same-device editors use local CAS; stale selections
remain until explicit reload/discard. Failed saves retain selections and sanitize
errors. Sign-out locks the owner's settings. Replacement drops old route state
and late results. Authoritative disable deletes preferences in the existing erasure
transaction; generic HTTP/auth failure never invokes this erasure.

Defaults apply only when a new blank set editor opens, after explicit drafts,
observations and prescriptions. An open editor is not reactively relabelled.
Historical corrections ignore these defaults. Effort stays blank until reported;
focus creates no program or prediction. Read failure leaves training usable with
existing values/defaults and a factual notice. Original decimal strings/units
are never converted or rewritten.

## Persistence and compatibility

SQLite8 adds `entry_preferences(owner_id,local_revision,unit,effort_scale,focus)`.
The owner references local_identity's unique owner; nullable choices have closed
checks. Local revision is neither server revision nor outbox sequence. Upgrade
from7 creates an empty table with user_version8 in one transaction; existing
migration steps remain. No old row is inferred or transformed. Frozen7 DDL/rich
fixtures preserve templates, catalog, active/completed work, drafts, timers,
recovery metadata and frozen workout/routine bytes.

The actual baseline7 reader refuses8 without changing file bytes. Feature rollback
must retain an8-capable reader: never lower user_version or restore over pending
work. UI disable does not undo an upgrade. Schema8 does not enroll routine contract3.
There is no API/PostgreSQL/DTO/feed change. Same-file bootstrap retains preferences;
a fresh/reinstalled device starts unset. Cloud restoration is not claimed.

## Source and executable acceptance

| Acceptance | Actual control |
| --- | --- |
| Verified configure/revisit | [entry](../apps/mobile/test/entry_preferences_widget_test.dart), [account flow](../apps/mobile/test/entry_preferences_account_test.dart) |
| Expiry/refresh failure and reopen | account flow uses real owner files/cached grants; no preference HTTP dependency |
| Exact pending/history preservation | [repository](../apps/mobile/test/entry_preferences_repository_test.dart): every unrelated table, frozen bytes and original measurements |
| Stale edits and retry | local CAS/race; SQL failure and explicit reload confirmation |
| Owner replacement/disposal | [real-query barriers](../apps/mobile/test/entry_preferences_async_test.dart), A-B-A and authoritative disable |
| Original conventions | [defaults](../apps/mobile/test/entry_preferences_defaults_test.dart): correction/draft/prescription/open-editor/read-failure |
| Atomic migration | [migration](../apps/mobile/test/entry_preferences_migration_test.dart), preserved rich legacy controls |
| Abrupt restart | [OS kills](../apps/mobile/test/entry_preferences_process_kill_test.dart) before/during/after upgrade/save; desktop, not phone power loss |
| Accessibility/navigation | account widgets320px/200%, light/dark, keyboard/semantics/back and focus after cancelled discard |

Implementation: [repository](../apps/mobile/lib/data/entry_preferences_repository.dart),
[state](../apps/mobile/lib/domain/entry_preferences.dart),
[screen](../apps/mobile/lib/features/entry_preferences_screen.dart),
[set editor](../apps/mobile/lib/features/workout_screen.dart).

[Repeated dialog decisions](../apps/mobile/test/entry_preferences_navigation_test.dart)
retain the preferences route for Keep editing and leave it exactly once for
Discard selections. A shared one-decision guard prevents a second callback from
popping the underlying route.
[Overlapping retry control](../apps/mobile/test/entry_preferences_retry_test.dart)
holds actual SQLite reads and proves that a second retry cannot replace a newer
unsaved selection. The editor admits only one preference read at a time.

## Account preference API milestone

PR #45 completed workout conflict resolution on main at `30f1d5f`.
The approved [account setup and conflict policy](DECISIONS.md#account-training-preference-setup-and-conflicts)
requires setup for new accounts and permits existing accounts to skip. Existing
local choices remain device-local until explicitly confirmed. Stale saves
return the current account values for review.

Migration `0006` adds a separate, forced-RLS preferences table under the
existing profile owner. It leaves historical profiles, workouts, feed cursors,
and frozen requests intact. New account creation records required setup
transactionally. An existing profile without a preference row reports optional
setup with unset choices. The [v4 preference endpoints](API.md#account-training-preferences)
support reads, confirmed choices, legacy skip, revision and generation checks,
and replay of the most recent accepted request. The v1 initialization response
keeps its existing shape and operating unit. Retirement erases account
preferences under the existing owner guard. Rolling back the application should
retain migration `0006` and its data.

Flutter HTTP transport can read and submit the new DTOs. The onboarding gate,
owner-scoped offline cache and durable edit queue, conflict review UI, and
reinstall restoration into the app's actual editor defaults remain open.
Legacy clients continue using their device-local settings. The account APIs
do not enroll users in routine sync or change the workout contract.

## 2026-12-17 verification

The port passed 41 focused tests on Windows, including six process-kill cases,
account isolation, and the combined workout flow. Drift regeneration reproduced
the checked binding. An additional regression exposed a partial legacy draft
whose saved load was relabelled by the current preference. Existing drafts now
retain their original fallback unit and effort scale when either field is
missing. All six entry-default cases pass with this correction.
