---
title: "Tasks: Phase 012: retire legacy migration"
description: "Ordered tasks for retiring the legacy identity migration: operator confirmation, afteridentity binding, deletion of migration code and encoded table and tests, filter removal, kept runtime and named model source table, encoded-name and named-exception zero-hit scans, gates, done-check and strict validation of packet 116 child 012."
trigger_phrases:
  - "migration retirement tasks"
  - "retire legacy migration tasks"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 012: retire legacy migration

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:notation -->
## Task Notation

| Prefix | Meaning |
|--------|---------|
| `[ ]` | Pending |
| `[x]` | Completed |
| `[P]` | Parallelizable |
| `[B]` | Blocked |

**Task Format**: `T### [P?] Description (file path). Verify: <command> prints <expected output>`.

Let `PKT` be `specs/system/010-app-fork-improvements/116-identity-cleanup/012-retire-legacy-migration` and commands run from the repository root.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Operator gate and binding

- [ ] T001 Record the operator's explicit confirmation that the migrated library is correct on the operator's Mac in `implementation-summary.md` with date, checked support folder and database and the operator's words. Verify: the file exists and records the confirmation before any deletion, and no deletion runs if it is absent.
- [ ] T002 Record the earlier `afteridentity` gate head and log that carries `Suite "Identity migration" passed` in `PKT/scratch/afteridentity-binding.md` so the existing `land-116` check keeps its bound line after the suite is removed. Verify: the file names the head, log path and line and the 113 contract is unchanged.
- [ ] T003 Build the delete list from child 007 `PKT/scratch/retirement-handoff.md` and the migration matrix into `PKT/scratch/retirement-delete-list.tsv` with every migration file, encoded table, decoder, test and fixture. Verify: every path to delete has a row.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Delete and keep

- [ ] T004 Delete `app/native/sources/transcriber-core/identity-bootstrap.swift`, `identity-migration*.swift`, `legacy-identity-table.swift`, `app/native/tests/transcriber-tests/identity-migration-tests.swift` and every migration-only decoder, helper and fixture. Fold any remaining new-identity launch check into `app-identity.swift` or a slim runtime initializer with no legacy values. Verify: no migration module, encoded table, decoder or migration test file remains and the delete list matches the deletions.
- [ ] T010 Keep `MeetingExportBranding.removingFooter` and its test in `app/native/tests/transcriber-tests/branding-tests.swift`, and edit `moved-skill-paths.swift` and `agent-terminal-folder-preparer.swift` so they read no earlier support folder name. Verify: `ForkBrandingTests` passes in both gate logs, and `rg -l LegacyIdentityTable app/native` returns nothing.
- [ ] T005 Remove `IdentityMigrationTests` from `scripts/gate-config.sh` `TEST_FILTERS` and remove the migration suite line from the final gate requirement. Verify: `rg -n 'IdentityMigrationTests' scripts/gate-config.sh` returns no line and the filter guard accepts the remaining suites.
- [ ] T006 Keep the new-identity runtime and the one model source table. Confirm `app/native/sources/transcriber-core/model-source-table.swift` keeps the cleared Hugging Face mirror destinations and the 7 blocked model groups' upstream Hugging Face repository IDs as the named A10 exception, listing MedASR, Cohere Transcribe conversion, Gemma 4, LFM 2.5, Bodhan, SenseVoice Small and s1-mini in `PKT/scratch/encoded-name-scan.md`. Keep `RetiredFeatureCleanup.removeRetiredModel` and the retired LFM GGUF repository ID it compares with. Verify: the runtime and table are present, the named exception rows are only in that table and the 7 group names are listed.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification and close

- [ ] T007 Run build, previews, the checker tests and the remaining native suites, then two full gate runs without the migration suite. Verify: build prints its `ok` line, both gate logs end `gate exit=0 seconds=<n>` with zero failures and equal counts, no migration suite line appears and the checker tests pass.
- [ ] T008 Run the encoded-name scan and both whole-tree zero-hit commands with only the named A10 blocked model rows in `app/native/sources/transcriber-core/model-source-table.swift` allowed. Record the scan and filtered outputs in `PKT/scratch/encoded-name-scan.md` and `PKT/scratch/final-zero-hit.md`. Verify: no encoded legacy table, encoder helper or decoder remains, both commands return only the named blocked model rows and the done-check lists the 7 group names.
- [ ] T009 Run strict validation and `PKT/scripts/done-check.sh`, capture every leg status in `PKT/scratch/done-check.log` and confirm the done-check itself carries no readable old token. Verify: `validate.sh PKT --strict --no-recursive` prints `RESULT: PASSED`, done-check ends `RESULT: PASS` with no automated FAIL and only operator manual rows remain.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [ ] All tasks are marked `[x]` with evidence and no `[B]` blocked task remains
- [ ] Every requirement verification command ran and its observed output is recorded
- [ ] Operator confirmation is recorded before every deletion
- [ ] Migration code, encoded legacy identity table, decoders, tests and fixtures are deleted, `IdentityMigrationTests` is out of `TEST_FILTERS`, the new-identity runtime and named A10 model source table remain
- [ ] Both gate runs pass without the migration suite, both zero-hit commands return only the named exception and strict validation prints `RESULT: PASSED`
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: `spec.md`
- **Plan**: `plan.md`
- **Checklist**: `checklist.md`
- **Acceptance**: `acceptance-criteria.md`
- **Predecessor**: `../011-history-rewrite-plan/`
<!-- /ANCHOR:cross-refs -->

---

## Verification Checklist

<!-- ANCHOR:protocol -->
## Verification Protocol

| Priority | Handling | Completion Impact |
|----------|----------|-------------------|
| **[P0]** | Hard blocker | Cannot claim done until complete |
| **[P1]** | Required | Complete or get operator approval |
| **[P2]** | Optional | Can defer with a documented reason |
<!-- /ANCHOR:protocol -->

---

<!-- ANCHOR:pre-impl -->
## Pre-Implementation

- [ ] CHK-101 [P0] Previous child 011 closed cleanly and the four checker baselines are recorded
- [ ] CHK-102 [P0] The operator migrated-library confirmation is recorded in `implementation-summary.md`
- [ ] CHK-103 [P0] The `afteridentity` gate head and log are recorded in `PKT/scratch/afteridentity-binding.md`
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [ ] CHK-110 [P0] No code comment names a packet, task, requirement or acceptance id
- [ ] CHK-111 [P0] No new prose uses an em dash or semicolon
- [ ] CHK-112 [P1] Code follows the renamed sk-code and local `sk-code-skilled-transcriber` style
- [ ] CHK-113 [P0] The kept new-identity runtime holds no legacy values and no encoded table
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [ ] CHK-120 [P0] Every requirement verification command passes and its output is recorded
- [ ] CHK-121 [P0] Two full gate runs pass without the migration suite and with equal counts at or above baseline
- [ ] CHK-122 [P0] All all checker tests pass from `scripts/checks`
- [ ] CHK-123 [P0] Both whole-tree zero-hit commands return only the named A10 blocked model rows in the one model source table and list the 7 group names
- [ ] CHK-124 [P1] Operator manual rows stay open for the operator
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [ ] CHK-130 [P0] No secret, real email address, real colleague name or private meeting content appears in a tracked file or log
- [ ] CHK-131 [P0] No push and no install happen in the lane
- [ ] CHK-132 [P0] The migrated library and original old data stay intact and no migration runs again
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [ ] CHK-140 [P0] The delete list, encoded-name scan, afteridentity binding and final zero-hit evidence are recorded in `PKT/scratch/`
- [ ] CHK-141 [P0] Spec, plan, tasks, acceptance, checklist, description, graph metadata and done-check are present and aligned
- [ ] CHK-142 [P0] Strict validation prints `RESULT: PASSED`
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [ ] CHK-150 [P1] Only this child folder and its named app paths change
- [ ] CHK-151 [P1] Scratch evidence lives under `PKT/scratch/` and is never committed with secrets
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

- Planned only. Every task, checklist row and acceptance row starts open until the build lane records observed command output and exit status.
<!-- /ANCHOR:summary -->
