# MVP requirement-to-code matrix

The contract 9 showcase includes measured routine targets, hold and carry
progress, and standalone saved-routine deletion. This matrix maps the
[PRD](prd.md) to implemented behavior and open work. Internal implementation
and automated evidence do not establish hardware, provider or release
qualification. See the [qualification record](SHOWCASE.md#qualification-record)
for the current demo decision.

UI notation: **A** = available for an authorized existing account in debug,
profile/internal and release; **I** = default off, explicit non-product
feature flag or the showcase preset in debug/profile, excluded in release; **M** = mixed,
with ordinary reads/logging but the creation/authoring path internal. All release
availability also requires valid production configuration. No synthetic Start
action is counted as a verified-user feature.

| PRD | Status / actual entry | Backend and local persistence | UI debug/internal/release | Source-linked tests | Missing functionality, failure/accessibility or release risk | Dependencies / priority / grouping |
| --- | --- | --- | --- | --- | --- | --- |
| 01 Account/onboarding | Merged. Required first setup and skippable legacy setup. [Training preferences](PROFILE_PREFERENCES.md) | Owner-scoped SQLite10 cache and frozen edit, PostgreSQL 0006 and v4 revision/generation checks | Explicit kg/lb, focus and optional RIR/RPE. Device choices require confirmation before promotion. | [Flutter preferences](../apps/mobile/test/account_preferences_test.dart), [connected preferences](../apps/mobile/test/training_preferences_connected_http_test.dart), [API preferences](../services/api/tests/test_training_preferences.py) | Restored preferences apply to new blank entries. Stale edits require an explicit decision. | Provider, physical-device and operator qualification. |
| 02 Offline continuity | Implemented internal journey; [cached owner lifecycle](../apps/mobile/lib/auth/account_controller.dart) separates cloud credentials | Owner SQLite/outbox retained on expiry; refresh failure pauses coordinator | M; routine editing/start I, cached history/logging A | [activation](../apps/mobile/test/train_activation_test.dart), [auth account](../apps/mobile/test/auth_account_test.dart), [connected routines](../apps/mobile/test/routine_connected_http_test.dart) | Release has no first routine path; physical token/storage/process loss unqualified | Admission and hardware; P0 release dependency; PR24 + qualification |
| 03 Owner isolation | Implemented/local verified: [LocalOwnerStores](../apps/mobile/lib/auth/local_owners.dart), account scope and per-request owner | Separate files, locked pending data; [RLS/owner guard](../services/api/src/daily_motion/db.py) | A lifecycle; no account retagging | [auth account](../apps/mobile/test/auth_account_test.dart), [API account](../services/api/tests/test_accounts.py), [routine hardening](../services/api/tests/test_routine_hardening.py) | Native secure-store/backup isolation remains unqualified; no claim that offline phones erase remotely without contact | Hardware/operator; P0 gate; no replacement implementation needed |
| 04 Catalog | The showcase Train screen opens the exercise library with [catalog browsing and picker/editor](../apps/mobile/lib/features/exercise_catalog_screen.dart) | [curated identities](../apps/mobile/lib/domain/exercise_catalog.dart), local custom definitions schema6; no private-definition cloud sync | Showcase browse entry; I picker/authoring; historical snapshots A | [catalog repository](../apps/mobile/test/exercise_catalog_repository_test.dart), [catalog account](../apps/mobile/test/exercise_catalog_account_test.dart), [catalog widgets](../apps/mobile/test/exercise_catalog_widget_test.dart), [showcase navigation](../apps/mobile/test/showcase_navigation_test.dart) | Native 3D playback is pending. Missing private definition on another device stays snapshot-only. Content/rights and production entry need acceptance; names never infer identity | Admission/catalog product acceptance; P1; PR24; private catalog sync separate decision |
| 05 Routines | Internal authoring, ordered prescriptions, [simple supersets](SIMPLE_SUPERSETS.md), and opt-in hold and carry targets | [Local repository](../apps/mobile/lib/data/routine_repository.dart), immutable templates and workout snapshots, [contract 8](API.md#measured-routine-targets) for measured targets | I author/start/cloud | [Routine repository](../apps/mobile/test/routine_repository_test.dart), [superset regression](../apps/mobile/test/supersets_test.dart), [connected measured targets](../apps/mobile/test/routine_measurements_connected_http_test.dart) | Offline routine conflict review and Save both are implemented and [connected-tested](../apps/mobile/test/showcase_connected_http_test.dart). Public admission remains open. | P0/P1 qualification |
| 06 Start/resume | [Train](../apps/mobile/lib/features/home_screen.dart) starts and resumes empty or routine-based workouts in internal builds | Atomic start and device-local active exclusivity. [Contract 5](API.md#active-workout-editing-compatibility) synchronizes empty roots and active edits | Routine start and empty start I, resume A | [activation](../apps/mobile/test/train_activation_test.dart), [empty workout controls](../apps/mobile/test/active_workout_controls_test.dart), [connected editing](../apps/mobile/test/active_workout_editing_connected_http_test.dart) | Older clients refuse sync after a contract-5 edit. Independent starts remain separate | Hosted admission and device qualification |
| 07 Fast logging | Implemented supported-set code: [SetEditor](../apps/mobile/lib/features/workout_screen.dart), [record queue](../apps/mobile/lib/features/workout_controller.dart) | Quick rep and load steps persist as draft values. A deliberate completion commits the transaction and outbox | A for existing sessions; creation M | [quick reps](../apps/mobile/test/quick_rep_entry_test.dart), [quick load](../apps/mobile/test/quick_load_entry_test.dart), [multi-exercise](../apps/mobile/test/multi_exercise_test.dart), [fault widgets](../apps/mobile/test/multi_exercise_fault_test.dart), [durability](../apps/mobile/test/process_kill_test.dart) | Physical one-handed use, p95<=100ms and complete public journey remain unqualified | Devices and creation path; P0 qualification; preserve existing implementation |
| 08 Measurements | Implemented supported repetition/load conventions: [validation](../apps/mobile/lib/domain/workout.dart) and presentation | [strict Actual/Load](../services/api/src/daily_motion/contracts.py), original kg/lb strings; no silent conversion | A logging, I definition authoring | [domain](../apps/mobile/test/domain_test.dart), [history](../apps/mobile/test/exercise_history_test.dart), [measured progress](../apps/mobile/test/measured_progress_test.dart) | Device-local unit defaults are available for new blank entries; time and distance are covered by PRD10. Equipment equivalence is only the stable variant actually recorded | Account-wide preference policy and hardware; retain original units |
| 09 Set semantics | Implemented for repetition sets: class/purpose, completed/partial/failed/skipped and optional RIR/RPE | [domain reducer](../apps/mobile/lib/domain/workout.dart), strict server models and observation revisions | M: entry A; template purpose/class choices I | [multi-exercise](../apps/mobile/test/multi_exercise_test.dart), [routine widgets](../apps/mobile/test/routine_widget_test.dart), [API sync](../services/api/tests/test_sync.py) | Internal active workouts append blank sets with a selected class and purpose; measured outcomes are covered by PRD10. RIR/RPE never auto-converted or inferred | Creation/editing contract + hardware; P1; session PR26 |
| 10 Holds/carries | Internal hold and carry catalog, typed entry and corrections, workout and exercise history, [duration and distance progress](MEASURED_PROGRESS_CHARTS.md) | [Contract 6](API.md#hold-and-carry-measurements), exact decimal conversion and original units; measured slots omit reps | I via measurement flag or the contract 7 showcase preset | [Flutter](../apps/mobile/test/workout_measurements_test.dart), [PostgreSQL](../services/api/tests/test_workout_measurements.py), [connected](../services/api/tests/test_measurements_connected.py) | Older readers stop safely after the owner accepts a measured mutation. | Measured routine targets, compatible client rollout and physical qualification |
| 11 Drafts/corrections | Implemented for the contract-7 showcase. Drafts stay unperformed, prior values can be reused in a pending slot, and users can correct or undo a reviewed set. | SQLite keeps observation revisions and the outbox together. Undo clears the effective observation and preserves the workout status. | A for the admitted showcase. | [Draft recovery](SET_DRAFT_COPY.md), [undo regression tests](../apps/mobile/test/undo_recorded_set_test.dart), [connected conflict tests](../apps/mobile/test/supersets_connected_http_test.dart) | Completed workouts retain at least one attempted set. Hosted and physical-device acceptance remains open. | Showcase rehearsal. |
| 12 Rest/supersets | Durable rest controls and [internal group traversal](SIMPLE_SUPERSETS.md) | SQLite timer anchors and group rest, native reminder adapter, contract 7 snapshots | A timers; I grouping | [Rest timer](../apps/mobile/test/rest_timer_test.dart), [superset regression](../apps/mobile/test/supersets_test.dart), [connected supersets](../apps/mobile/test/supersets_connected_http_test.dart) | Native denied reminders, suspension/reboot and clock behavior need device qualification | P1 + hardware |
| 13 Substitution | [Active workout editor](../apps/mobile/lib/features/workout_screen.dart) chooses a replacement from the catalog and records a reason | Contract 5 preserves substitution lineage, original prescriptions, observations and drafts | I | [editing controls](../apps/mobile/test/active_workout_controls_test.dart), [connected editing](../apps/mobile/test/active_workout_editing_connected_http_test.dart) | Session substitution preserves the source routine. Edit the reusable plan separately in My routines. Device qualification remains open. | Hosted admission and device qualification |
| Workout notes | One bounded private note on active and past workout detail with opt-in account sync | [SQLite journal and independent API revision](API.md#private-workout-note-synchronization) | A for supported workouts | [Flutter](../apps/mobile/test/workout_notes_test.dart), [connected sync](../services/api/tests/test_workout_note_sync_connected.py) | Restores on opening a synced workout. Stale decisions preserve both values. Notes stay outside workout payloads and analytics. | Notes are included in the applicable showcase export section. Finer-grained anchors and physical qualification remain open. |
| 14 Finish/abandon | [Workout screen](../apps/mobile/lib/features/workout_screen.dart) supports finish, abandon and discard of an unfrozen empty workout | Finish requires attempted work. Abandon uses root CAS. Discard removes only an unfrozen local creation | Finish/abandon A, empty start and discard I | [editing controls](../apps/mobile/test/active_workout_controls_test.dart), [domain](../apps/mobile/test/domain_test.dart) | Permanent erasure is available through the separate showcase privacy workflow | Privacy policy and device qualification |
| 15 History/progress | [History](../apps/mobile/lib/features/workout_history.dart) and [charts and measured records](MEASURED_PROGRESS_CHARTS.md) show comparable load, repetitions, hold duration and carry distance with linked source workouts. | Existing effective SQLite observations feed rebuildable views. Hold and carry groups preserve the original measurement unit and exact load. | A for available history. | [History](../apps/mobile/test/exercise_history_test.dart), [hold and carry widgets](../apps/mobile/test/hold_carry_progress_widget_test.dart), [SQLite](../apps/mobile/test/hold_carry_progress_repository_test.dart), [connected](../services/api/tests/test_hold_carry_progress_connected.py) | Corrections, undo and workout erasure recompute chart and record eligibility. | Physical accessibility qualification. |
| 16 Synchronization | Partial product / strong implemented transport: [coordinator](../apps/mobile/lib/sync/coordinator.dart), [routine journal](../apps/mobile/lib/data/routine_sync_repository.dart) | Receipts/CAS/feed/bootstrap, additive migration, retained working/shadow conflicts | M; routine I, workout A subject to account floor | [sync](../apps/mobile/test/sync_test.dart), [routine connected](../apps/mobile/test/routine_connected_http_test.dart), [PG hardening](../services/api/tests/test_routine_hardening.py) | Keep local has [connected verification](IMPLEMENTATION.md#2026-12-26---connected-keep-local-verification), including contract-1 snapshot catch-up for eligible owners. Floor3 still requires compatible clients. | Keep remote has [connected verification](IMPLEMENTATION.md#2026-12-26---connected-keep-remote-verification). Save both has [connected verification](IMPLEMENTATION.md#2026-12-26---connected-save-both-verification). Production admission and restore qualification remain open |
| 17 Privacy/export | [Showcase Privacy](PRIVACY.md) offers offline device export, combined export, workout erasure and an account deletion request | Owner and revision checks, tombstones, recent OTP, independent POSIX checkpoints and local/remote export scopes | Showcase only | [Flutter privacy](../apps/mobile/test/privacy_test.dart), [connected privacy](../apps/mobile/test/privacy_connected_http_test.dart), [PostgreSQL privacy](../services/api/tests/test_privacy.py) | Provider identity cleanup is an operator task. Native document saving and managed ledger/backup custody are unqualified. | Dedicated provider, durable ledger and demo devices |
| 18 Accessibility | Partial desktop implementation / platform unqualified | [theme](../apps/mobile/lib/design/theme.dart), labeled controls, semantic chart/source routes, set keyboard Next, reachable correction save and field-specific feedback | A on available screens; I workflow coverage where gated | [design](../apps/mobile/test/platform_widget_test.dart), [activation](../apps/mobile/test/train_activation_test.dart), [chart widgets](../apps/mobile/test/measured_progress_widget_test.dart), [editor navigation](../apps/mobile/test/workout_editor_navigation_test.dart), [keyboard and field validation](../apps/mobile/test/mobile_qualification_widget_test.dart), [correction failures](../apps/mobile/test/multi_exercise_fault_test.dart) | Whole-journey TalkBack/VoiceOver, reduced motion, native gestures, touch targets and keyboard need actual qualification. Desktop 320px/200% exercises layout | Devices/signing/beta; P0 release gate; cross-cutting qualification PRs |

The [workout conflict review](IMPLEMENTATION.md#2026-12-21---read-only-workout-conflict-review)
adds offline comparison of the saved workout and downloaded cloud version to
PRD-16. It complements the existing routine conflict review.

## Conclusions

The [post-PR65 engineering audit](SHOWCASE_ENGINEERING_AUDIT.md) links the
checked paths for PRD-01 through PRD-18. Viewer error recovery and ledger
readiness have dedicated regressions. External acceptance still requires the
private deployment and SMTP, the operator backup and erasure-ledger rehearsal,
and the signed two-device qualification covering native storage, accessibility,
offline playback and durable save performance.

The release-preparation audit uses `d416e07` (PR #63 on `main`). The
invite-only training loop has coverage for PRD-01 through PRD-18. The final
preparation makes the showcase OTP request sign-in only and sets contract 8 in
the [showcase build template](../infra/showcase/mobile.example.json).
Deployment, independent erasure ledger recovery and native rehearsal remain
gates before a live demo. See the [contract 9 readiness report](SHOWCASE_READINESS.md)
for the current candidate. Use the [operator preflight](../infra/showcase/README.md)
and [device checklist](SHOWCASE_DEVICE_CHECKLIST.md) to record those results.

The [history comparison](LOCAL_WORKOUT_HISTORY.md#history-and-observed-performance)
covers PRD-05, PRD-08 through PRD-10 and PRD-15. Workout detail and Progress
source history use the original workout snapshot alongside the effective
observation. The [contract 8 connected journey](../services/api/tests/test_routine_measurements_connected.py)
repeats the flow under invite-only showcase admission, checks second-owner
isolation and verifies the old reader fails safely. The
[PostgreSQL regression](../services/api/tests/test_routine_measurements.py)
checks the workout projection when the source routine is absent.

Standalone routine deletion covers PRD-05 and PRD-16 in the opt-in showcase
build. It supports confirmation offline, restart, cross-device retirement
and explicit review of concurrent edits. The deleted plan's active and
completed workout snapshots remain available. Contract 8 owners keep their
current reader floor until an accepted deletion requires contract 9.
[Sync behavior](SYNC_PROTOCOL.md#standalone-routine-deletion) ?
[PostgreSQL regression](../services/api/tests/test_routine_deletion.py) ?
[Connected regression](../services/api/tests/test_routine_deletion_connected.py).
Live two-device and independent-ledger restore qualification remain open.

- PRD-01 through PRD-04 still need live OTP, native account/storage isolation
  and offline 3D playback evidence for a qualified showcase.
- PRD-05 through PRD-15 have automated coverage for the internal training
  loop. Physical one-handed logging, restart durability, timer and notification
  behavior, and the set-commit performance target remain open.
- PRD-16 through PRD-18 still need two-device hosted sync and conflict
  rehearsal, native export and independent ledger/restore rehearsal, and
  screen-reader and navigation qualification. Public admission, production
  operations and beta evidence remain separate release gates.

PRD-16 now has automated [foreground retry and ordered catch-up evidence](IMPLEMENTATION.md#2026-12-21---foreground-sync-retry-and-ordered-catch-up),
including restart with frozen pending work on workout and mixed feeds.

PRD-18 desktop coverage also verifies reduced motion for correction sheets and
workout confirmations. Native settings and screen-reader qualification still
require physical devices. See the [reduced-motion evidence](IMPLEMENTATION.md#2026-12-21---reduced-motion-for-workout-dialogs-and-correction-sheets).

PRD-11 includes editable reuse in an existing pending slot (PR23) and
[autosave ordering across editor reopen](SET_DRAFT_COPY.md#reopening-a-set-editor-2026-12-18).
Undo-to-unperformed uses a [reviewed contract-7 command](API.md#undo-a-recorded-set).

The merged showcase includes hold/carry tracking, session substitution,
routine and workout conflict review, privacy workflows and reviewed set undo.
Native and provider qualification remain open. The [release readiness plan](MVP_RELEASE_READINESS.md)
tracks the separate public gates.

Priority distinguishes blockers from safe work selection: P0 gates must close
before launch, but several require human/provider/hardware decisions. P1 code
work can proceed independently. Detailed proposed PR ordering and preconditions
are in [MVP_EXECUTION_PLAN](MVP_EXECUTION_PLAN.md).

## Showcase qualification gates

| Gate | Evidence required to clear it |
| --- | --- |
| Candidate revision | Verify the exact `main` revision after the engineering audit is merged. Record the API, Ubuntu mobile and macOS mobile check links for that revision. |
| Automated coverage | Record real PostgreSQL, connected Flutter HTTP, recovery and Flutter results for the candidate. Keep local test-environment failures, gated skips and unsigned compilation separate from live results. |
| Hosted identity and access | Use a dedicated free project and private HTTPS route. Record delivered OTP, disabled signup, database migration and grants, allowlist denial and the contract 7 and 8 reader fences. [Operator preflight](../infra/showcase/README.md) |
| Restore and erasure ledger | On the configured mounts, demonstrate checkpoint durability across restart and the pre-erasure restore fence. Record backup retention and independent custody. The local PostgreSQL recovery lab and synthetic ledger controls supply automated evidence. |
| Native install and two-device run | Record the profile APK digest and signer, authorized iOS signing, and results for both phones. Cover offline process recovery, sync, privacy, accessibility and 3D playback. [Device checklist](SHOWCASE_DEVICE_CHECKLIST.md) |

Live qualification remains open until the hosted and physical-device gates pass.
The showcase uses synthetic training data and invited test accounts.
