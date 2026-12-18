# Reuse working-set values in an editable draft

Integration context (2026-11-03): this descendant adds owner-local preferences
and SQLite reader 8. Existing draft values and original observation conventions
win over preference defaults. The standalone reader-7 statement below records
the original draft-only candidate; reader 7 cannot open the upgraded file.

This independently reviewable slice is based on main
`852eedf04de74110c6cf001699094c4c16f00fc1`. It does not include the unpublished
PR22 or owner-local PR23 preferences patch. Phase 0 and external qualification
remain open.

The active set editor offers **Use previous working set**. It selects the nearest
preceding completed working set in the same exercise instance, then previews the
source and target set ordinals, exact load/unit and repetitions. Confirmation
replaces the current pending slot's draft values and clears reported effort.
Cancel retains the existing draft. The user must deliberately record the set
after performing it. No additional prescribed slot, observation or command is
created by copying.

## State and safety

`SetEditor.copyPrevious` drains outstanding autosaves before reading a preview.
Controls are disabled while the confirmation is pending. The preview binds the
owner, installation, entire current workout projection, durable target draft and
current UI values. `SetDraftCopyRepository.applySetDraftCopy` rechecks the local
owner lock/disable state and bound data in the same SQLite transaction that writes
the draft. A changed projection or draft requires a fresh review. Late UI input is
retained rather than overwritten. SQL failure rolls back the draft write.

Only completed working sets from this exercise instance are eligible; warm-ups,
failed/partial/unperformed work and sets from other instances are excluded. The
original measurement string and unit are copied together without conversion.
Effort is blank, while the target's effort scale and outcome selection remain its
own. Planned prescriptions, recorded observations, revisions, outbox entries and
frozen request bodies are unchanged. Unknown draft fields are preserved through
refusal rather than silently dropped.

## Compatibility and rollout

No SQLite migration, backend endpoint, generated contract or server command is
introduced. This independent baseline remains reader schema 7. It must not be
used as a database downgrade for a file upgraded by the separate PR23 schema-8
patch. Integration with PR23 must retain reader 8 and requalify the combined
editor/repository changes; neither patch silently absorbs the other.

This implements draft reuse for an existing pending slot. Appending a new set or
copying a performed historical workout remains outside the accepted command
contract and is not implemented here. This feature does not enable routine
authoring in release builds or resolve retained synchronization conflicts.

## Executable evidence

`test/draft_copy_test.dart` exercises exact values and units, no invented effort
or observations, unchanged frozen bytes, rejected stale previews, rejected
unknown draft fields, owner/installation/lock boundaries, authoritative disable,
transaction failure and reopening a real SQLite file. Explicit recording is
separately checked after copying.

`test/draft_copy_widget_test.dart` exercises preview cancellation, confirmation,
deliberate recording and 320-pixel/200% text layouts in both themes. A controlled
repository barrier holds an older autosave: the preview cannot open until that
write completes, and the accepted copy remains the durable draft. No arbitrary
sleep establishes this ordering.

Additional widget controls exercise keyboard activation, disposal/account
replacement while the older save is held, and an actual SQLite-trigger failure
followed by retry. Error text does not expose the injected private SQL detail.
Navigation controls invoke each confirmation callback twice before the dialog
animation completes. Both choices remain on the training route; one decision
cannot pop the underlying editor or record a set.

The existing baseline editor fails the new copy-action widget control, with its
raw red output retained in the task evidence. Full-suite results and source
identities accompany the portable review bundle. Desktop widget/file tests do
not qualify native screen readers, physical process death or phone power loss.

## Autosave ordering evidence, 2026-12-17

The set editor queues draft snapshots in input order. Copying a previous
working set waits for the queue before reading its preview.

A controlled SQLite widget test holds the first edit at 80, then enters 85.
Before the fix, 80 remained stored after both writes completed. With the queue,
SQLite retains 85 and the workout observations stay intact. All 30 targeted
Flutter tests pass, along with Flutter analysis, formatting, and documentation
checks. Physical process interruption remains open.

## Reopening a set editor, 2026-12-18

On main `4aecbcd`, an edit still queued in an outgoing editor could reach
SQLite after the replacement editor read the draft. The regression holds an
actual SQLite draft write at 80, queues 85, and reopens the editor through
navigation. The baseline restores 80. With this change the editor restores 85,
then a new edit to 90 survives closing and reopening the SQLite file.

The owner repository queues each set's draft writes, reads, copy previews and
copy confirmations in request order. A failed write reports its error and
releases later operations. Restore reads the latest committed draft after the
queued writes complete. The owner guard and copy confirmation's comparison
both run inside the SQLite transaction. Drafts remain unperformed and use the
existing SQLite schema and outbox contracts.

Flutter 3.47.7 on Windows passed 35 focused tests with zero skips, including
the [reopen and owner-switch controls](../apps/mobile/test/draft_copy_widget_test.dart),
[write failure and stale-copy controls](../apps/mobile/test/draft_copy_test.dart),
preferences, and desktop process-kill coverage. Analysis and formatting passed.
Physical-device and operator qualification remain open.

## Recovering from draft storage errors

A failed restore stops loading and offers a retry before the set can be edited.
A failed autosave keeps the entry visible and offers a retry through the existing
owner-scoped draft queue. Copy becomes available again once the latest entry is
durable. Results from superseded writes leave the latest status intact.

[Widget regressions](../apps/mobile/test/draft_recovery_widget_test.dart) cover
the persistent loading state, an explicit save retry with repeated activation,
and a newer successful autosave following a failed older write. Tests verify
that retrying a draft leaves recorded observations and the outbox intact.
