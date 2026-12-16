# Profile and entry-preference architecture

This design review began on baseline `852eedf`. The
[implementation candidate](PROFILE_PREFERENCES.md) now builds on `d8478d2`
with measured records and draft reuse already in main.

## Existing authorities

`auth/auth_app.dart` mounts AccountApplication, AuthForm and an owner-keyed
ProviderContainer. `account_controller.dart` verifies through SupabaseOtpProvider,
initializes the server account and opens LocalOwnerStores only after verified
ownership. Cached grants reopen that owner's file without cloud authorization;
expiry pauses the foreground coordinator. Explicit sign-out locks retained data;
replacement creates another scope/file. Authenticated authoritative disable runs
the existing local erasure transaction, not an arbitrary HTTP denial.

`services/api/src/daily_motion/accounts.py:initialize_account` serializes the owner,
checks retirement and inserts Profile(unit=kg) idempotently. Profile has no focus,
user-choice provenance, onboarding completion or preference revision. The response
unit is a server default, not evidence that the person selected kilograms. The
client validates account/context ownership; it does not install a profile into
SQLite. Forced PostgreSQL RLS covers profiles. No public profile update exists.

`SetEditor.restore` currently chooses draft, observation, prescription, then hardcoded
kg/rir defaults. Load strings and original units remain explicit in observations;
history compares variant/basis/side/repetition convention and original units.
Preferred units must never relabel a saved number or convert historical facts.

## Safe foundation and transaction boundary

Add schema8 `entry_preferences`, owner-FK bound to local_identity, with nullable
unit/focus/effort scale and a local CAS revision. Existing rows receive no invented choice.
Read/save use WorkoutRepository's owner/lock/disable guard inside SQLite transactions.
Save does not touch session projections, drafts, receipts or outboxes. A successful
local commit is labelled device-local, never synchronized. Erasure deletes the
new row in the existing authoritative transaction. Bootstrap retains it; a new
installation starts unset. Sign-out retains it locked with that owner.

Preferences are reachable from training home without changing existing navigation
or forcing an unsettled onboarding gate. Values are read once when a blank set
editor opens, below every explicit draft/observation/prescription value. An open
editor and historical correction keep their existing semantics. Preference read
failure is nonfatal to training and produces a sanitized factual notice.

## Decisions not supplied by accepted specifications

USER_FLOWS explicitly specifies strength/hypertrophy choices and kg as the India-first
default. The earlier PR22 audit overstated this choice gap; its historical source
and receipts remain untouched. This sprint uses those accepted focus choices.
The existing kg fallback is not migrated as a confirmed user choice. DM014 requires
initial online verification and later offline continuity; it does not settle
required/skippable onboarding or completion criteria. DATA_MODEL accepts kg/lb and
rir/rpe but not multi-device preference conflict resolution. Do not infer goals
from the audience, server kg default, workouts or equipment. No new retention
rule: SECURITY's confirmed-preference lifetime/erasure boundary still applies.

Mandatory/legacy onboarding gating, cloud profile CAS/receipts, two-device preference resolution and
reset/reinstall cloud restoration are deferred pending these explicit decisions.
Local CAS is not a server revision or a decision about account-wide conflicts.
No routine contract3 enrollment is introduced. Phone/keychain/provider qualification
remains open; desktop controls cannot close those gates.
