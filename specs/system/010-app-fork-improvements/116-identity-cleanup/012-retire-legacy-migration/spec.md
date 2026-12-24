---
title: "Feature Specification: Phase 012: retire legacy migration"
description: "After the operator confirms the migrated library on the operator's Mac, delete the one-time identity migration code, the encoded legacy identity table, its decoders, tests and fixtures, remove IdentityMigrationTests from TEST_FILTERS and the final gate requirement, keep the new-identity runtime and the named A10 model source table, and prove the final tree carries no encoded old names with both whole-tree zero-hit commands returning only the named exception."
trigger_phrases:
  - "retire legacy migration"
  - "remove identity migration code"
  - "delete encoded legacy table"
  - "migration retirement"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 012: retire legacy migration

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1, operator amendment A10 migration retirement rule |
| **Status** | Planned: child planned for amendment A10 on 2026-12-20, build not started |
| **Created** | 2026-12-20 |
| **Branch** | `identity-012` |
| **Parent Spec** | `../spec.md` |
| **Parent Packet** | `system/010-app-fork-improvements/116-identity-cleanup` |
| **Phase** | 012 of 012, builds last after 011-history-rewrite-plan and only after the operator confirms the migrated library |
| **Predecessor** | 011-history-rewrite-plan |
| **Successor** | Done |
| **Handoff Criteria** | The operator's confirmation that the migrated library is correct is recorded in `implementation-summary.md`. The one-time migration code, encoded legacy identity table, decoders, migration tests and fixtures are deleted, `IdentityMigrationTests` is removed from `TEST_FILTERS` and the final gate requirement, the new-identity runtime and the named A10 model source table remain, no encoded old names exist in the final tree, both whole-tree zero-hit commands return only the named A10 blocked model rows in the one model source table and list the 7 group names (MedASR, Cohere Transcribe conversion, Gemma 4, LFM 2.5, Bodhan, SenseVoice Small and s1-mini), both gates pass without the migration suite, and strict validation prints `RESULT: PASSED` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement

Child 007 ships the one-time identity migration with an encoded legacy identity table, decoders, fixtures and `IdentityMigrationTests` so existing data moves from the inherited identity to `com.skilled.transcriber`. Amendment A10 records the operator decision "Migrate once, then delete": the migration ships once, runs once on the operator's Mac, and is then removed with its encoded legacy table before the final head, so the final tree carries no encoded old names. Without this child the encoded old values, migration code and migration tests stay in the shipped tree and the final head keeps encoded legacy state forever. The one named exception that stays is the one model source table holding the 7 blocked model groups' upstream Hugging Face repository IDs under A10.

### Purpose

Wait for the operator to confirm the migrated library on the operator's Mac, then delete the one-time migration code, encoded legacy identity table, decoders, tests and fixtures, remove the migration suite from the filter definition and the final gate requirement, keep the new-identity runtime and the named A10 model source table, and prove the final tree carries no encoded old names and both zero-hit commands return only the named exception.
<!-- /ANCHOR:problem -->

---

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

```text
# At planning head fbb95657 before this child exists
$ git grep -l 'LegacyIdentityTable' -- app | head
(identity migration module and tests added by child 007, to be listed at the 012 build head)
$ git grep -c 'IdentityMigrationTests' scripts/gate-config.sh
(child 007 registers the suite, child 012 removes it)
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope

- Precondition gate: record the operator's explicit confirmation that the migrated library is correct on the operator's Mac in `implementation-summary.md`, with date, the migrated support folder and database checked, and the operator's words. No deletion runs without it.
- Delete the one-time migration code, the encoded legacy identity table and its decoders from `app/native/sources/transcriber-core/`: `identity-bootstrap.swift`, `identity-migration*.swift` and `legacy-identity-table.swift`, plus every migration-only reader branch, decoder, fixture or helper that exists only to read legacy values. Fold any remaining new-identity launch check into `app-identity.swift` or a slim runtime initializer that holds no legacy values and imports no encoded table.
- Delete `app/native/tests/transcriber-tests/identity-migration-tests.swift` and every migration-only test fixture and legacy encoding helper. Keep all other tests and assertions that cover new-identity behavior.
- Remove `IdentityMigrationTests` from `scripts/gate-config.sh` `TEST_FILTERS` and remove the `Suite "Identity migration" passed` requirement from the final gate and from the 012 done-check. The `afteridentity` gate log recorded before this child keeps the line that satisfies the existing `land-116` contract, and `PKT/scratch/afteridentity-binding.md` records that head and log.
- Keep the new-identity runtime (`app-identity.swift`, `credential-vault.swift`, the new paths, defaults domain, Keychain service prefix and helper identity), the compatibility map outcomes already written to the migrated library, and the one model source table `app/native/sources/transcriber-core/model-source-table.swift` with the 7 blocked model groups' upstream repository IDs as the named A10 exception.
- The reading of old export footers stays. `MeetingExportBranding.removingFooter` recognizes a footer by its shape and names no earlier product, and the test `a footer an earlier version wrote comes off, and other endings stay` in the suite `ForkBrandingTests` covers it outside the migration suite.
- The retired cleanup model of the operator decision of 2026-12-22 stays handled after this child: `PostProcessorOption.retiredIDs` and `RetiredFeatureCleanup.removeRetiredModel` belong to the runtime, and the table keeps the LFM GGUF repository ID that the cleanup compares with. Only the check in the library copy goes with the migration. The table holds repository IDs and no published file name that carries the former name.
- Decide the two readers that do depend on the encoded table, the citation links of old chat answers and the format name of old template files: rewrite the stored values first or accept the loss in writing. Remove the hook and skill folder code that reads the earlier support folder name: `hookArguments` in `app/native/sources/native-app/moved-skill-paths.swift` with its tests, and in `app/native/sources/native-app/agent-terminal-folder-preparer.swift` the earlier guide text, the earlier support folder in the reading rule and the cleanup of earlier link names. The move of the hook script to the skill folder holds no earlier name and stays.
- Update the 012 handoff evidence: `PKT/scratch/retirement-delete-list.tsv` listing every deleted path, `PKT/scratch/encoded-name-scan.md` proving no encoded old names remain, `PKT/scratch/final-zero-hit.md` recording both whole-tree zero-hit commands with only the named A10 exception and the 7 group names.

### Out of Scope

- Running the migration again or changing the migrated library. The operator ran it once and confirmed it.
- Deleting the one model source table or the cleared Hugging Face mirror entries. The model source table stays, with the 7 blocked groups' upstream repository IDs as the named exception.
- Rewriting public history. Child 011 plans it and the operator decides it.
- Any other form of the confirmation. The committed record is one line in this folder's `implementation-summary.md`, exactly `Confirmed by the operator on YYYY-MM-DD: "<their words>"`, and the done-check reads that line.
- Editing another child packet or the 113 loop verify contract. Child 012 writes its own folder and the app paths its plan names. The parent owner updates the phase map status after closure.

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `app/native/sources/transcriber-core/identity-bootstrap.swift`, `identity-migration*.swift`, `legacy-identity-table.swift` | Delete | One-time migration code, encoded legacy identity table and decoders |
| `app/native/sources/native-app/`, `app/native/sources/transcriber-cli/`, `app/native/sources/transcriber-core/` migration-only reader branches | Modify | Remove legacy decoders and migration-only helpers, keep new-identity runtime and model source table |
| `app/native/tests/transcriber-tests/identity-migration-tests.swift` and migration-only fixtures | Delete | Migration tests, legacy encoding helpers and fixtures |
| `scripts/gate-config.sh` | Modify | Remove `IdentityMigrationTests` from `TEST_FILTERS` |
| `implementation-summary.md`, `retirement-delete-list.tsv`, `encoded-name-scan.md`, `afteridentity-binding.md`, `final-zero-hit.md` | Create at build | Operator confirmation, deletion list, encoded-name absence proof, afteridentity binding and final zero-hit evidence |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

| ID | Requirement | Verification | Priority |
|----|-------------|--------------|----------|
| R-001 | Record the operator's explicit confirmation that the migrated library is correct on the operator's Mac in `implementation-summary.md` before deleting anything, with date, the checked support folder and database and the operator's words. Stop and report if confirmation is absent. | The confirmation file exists and records the operator confirmation, date and checked library, and no deletion commit predates it | P0 |
| R-002 | Delete the one-time migration code, the encoded legacy identity table, its decoders, migration tests and migration-only fixtures: `identity-bootstrap.swift`, `identity-migration*.swift`, `legacy-identity-table.swift`, `identity-migration-tests.swift` and every migration-only branch or helper. Record every deleted path in `PKT/scratch/retirement-delete-list.tsv`. | `test ! -e app/native/sources/transcriber-core/legacy-identity-table.swift`, no `identity-migration` or `identity-bootstrap` file remains under `app/native`, no `LegacyIdentityTable` or migration decoder symbol remains in app sources or tests, and the delete list names every deleted path | P0 |
| R-003 | Remove `IdentityMigrationTests` from `scripts/gate-config.sh` `TEST_FILTERS` and remove the `Suite "Identity migration" passed` requirement from the final gate and the 012 done-check. Record the earlier `afteridentity` gate log and head that satisfies `land-116` in `PKT/scratch/afteridentity-binding.md`. | `rg -n 'IdentityMigrationTests' scripts/gate-config.sh` returns no line, the 012 gate logs carry no migration suite line and no failure, and `PKT/scratch/afteridentity-binding.md` names the `afteridentity` head and log that carries the line for `land-116` | P0 |
| R-004 | Keep the new-identity runtime, the migrated library untouched, and the one model source table with the 7 blocked model groups' upstream Hugging Face repository IDs as the named A10 exception. Keep the cleared Hugging Face mirror destinations in that table. | `test -s app/native/sources/transcriber-core/model-source-table.swift` exits 0, `rg -q 'com\\.skilled\\.transcriber' app/native/sources/native-app/app-identity.swift` exits 0, and `PKT/scratch/encoded-name-scan.md` records the named exception rows and the 7 group names | P0 |
| R-005 | Prove the final tree carries no encoded old names and both whole-tree zero-hit commands return only the named A10 exception: the 7 blocked model groups' upstream Hugging Face repository IDs inside the one model source table, listed by name. | `rg` finds no encoded legacy table, encoding helper or migration decoder, both `git grep -i oldname` and `git ls-files | grep -i oldname` return only the named blocked model rows in the model source table, the 7 group names (MedASR, Cohere Transcribe conversion, Gemma 4, LFM 2.5, Bodhan, SenseVoice Small and s1-mini) are listed in the done-check output, and `PKT/scratch/final-zero-hit.md` records both commands, exit statuses and filtered rows | P0 |
| R-007 | Keep the reading of old export footers with its own test outside the migration suite. | `removingFooter` in `meeting-export-branding.swift` still finds a footer by its shape, and `ForkBrandingTests` passes in both gate logs with the test that names an earlier version | P0 |
| R-006 | Run build, previews, the checker tests, the remaining native suites, two full gates without the removed migration suite, strict validation and the 012 done-check. Record build, gate, scan and validation evidence in `PKT/scratch/`. | Build prints its `ok` line with new bundle identity, both gate logs end `gate exit=0 seconds=<n>` with zero failures and equal counts and no migration suite line, all checker tests pass, `validate.sh PKT --strict --no-recursive` prints `RESULT: PASSED` and `PKT/scripts/done-check.sh` prints no automated FAIL | P0 |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: The operator confirms the migrated library and the confirmation is recorded before any deletion.
- **SC-002**: The one-time migration code, encoded legacy identity table, decoders, tests and fixtures are deleted and the delete list names every path.
- **SC-003**: `IdentityMigrationTests` is removed from `TEST_FILTERS` and the final gate logs pass without the migration suite while the earlier `afteridentity` binding is recorded for `land-116`.
- **SC-004**: The new-identity runtime and the named A10 model source table remain, and the final tree carries no encoded old names.
- **SC-005**: Both whole-tree zero-hit commands return only the named A10 blocked model rows in the one model source table and the done-check lists the 7 group names.
- **SC-007**: An export that an earlier version wrote still loses its footer when it is read again.
- **SC-006**: Build, previews, the checker tests, two full gates and strict validation pass.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | Deletion runs before the operator confirms the migrated library | High | R-001 blocks every deletion on `implementation-summary.md`, the done-check fails without it, and original old data stays intact |
| Risk | Deleting migration code removes a new-identity launch check the app still needs | High | Fold any remaining new-identity check into `app-identity.swift` or a slim runtime initializer with no legacy values, run build, previews and both gates, and keep the new-identity runtime intact |
| Risk | Removing the migration suite breaks the `land-116` gate line check | High | Record the earlier `afteridentity` gate log and head that carries `Suite "Identity migration" passed` in `PKT/scratch/afteridentity-binding.md` before removing the suite |
| Risk | Encoded old names or a migration decoder survive in a fixture or helper | High | Scan the whole tree for `legacy-identity-table`, `LegacyIdentityTable`, encoding helpers and primitive encoded forms, record the scan and fail the done-check on any survivor |
| Risk | The zero-hit exception widens beyond the one model source table | High | The scan filters only the named blocked model rows in `app/native/sources/transcriber-core/model-source-table.swift`, lists the 7 group names and fails any other hit |
| Risk | The deletion takes the reading of old export footers with it | Medium | R-007 keeps the shape-based reader and its test in the branding suite |
| Dependency | Children 001 to 011 closed, including 007 migration and 010 scrub | Green before 012 | Build last from the clean 011 head |
| Dependency | Operator confirmation of the migrated library | Operator gate | Blocked until the operator records confirmation. No substitute exists |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:design -->
## 7. DESIGN

### Retirement sequence

1. **Operator confirmation**: the operator has run the one-time migration on the Mac and confirmed the migrated library is correct. Child 012 records the confirmation in `implementation-summary.md` with date, checked paths and words. No deletion starts before it exists.
2. **Delete migration code**: remove `identity-bootstrap.swift`, `identity-migration*.swift`, `legacy-identity-table.swift`, migration-only decoder branches and helpers, `identity-migration-tests.swift`, and migration-only fixtures. Fold any new-identity launch check that must stay into `app-identity.swift` or a slim runtime initializer with no legacy values.
3. **Unregister the suite**: remove `IdentityMigrationTests` from `scripts/gate-config.sh` `TEST_FILTERS` and remove the migration suite line from the final gate requirement. Record the earlier `afteridentity` head and log in `PKT/scratch/afteridentity-binding.md` so the existing `land-116` check keeps its bound line while the final head no longer carries the suite.
4. **Keep runtime and named exception**: keep the new-identity runtime, the migrated library untouched, and the one model source table with the 7 blocked model groups' upstream Hugging Face repository IDs as the named A10 exception and the cleared Hugging Face mirror destinations.
5. **Verify and close**: build, previews, the checker tests, remaining native suites, two full gates without the migration suite, strict validation and the 012 done-check. Scan for encoded old names and run both whole-tree zero-hit commands with only the named exception allowed, listing the 7 group names in the done-check output.

### Zero-hit exception list

Every zero-hit done-check in this child names the 7 blocked model groups: MedASR, Cohere Transcribe conversion, Gemma 4, LFM 2.5, Bodhan, SenseVoice Small and s1-mini. Only their upstream Hugging Face repository IDs inside `app/native/sources/transcriber-core/model-source-table.swift` are allowed. No path carries the old name. No encoded legacy table, decoder or helper remains.

### Rollback

Revert the 012 commit series on branch `identity` to restore the migration code, encoded legacy table, decoders, tests and `TEST_FILTERS` entry. The new-identity runtime and migrated library stay untouched. Never push or install from the lane.
<!-- /ANCHOR:design -->

---

<!-- ANCHOR:questions -->
## 8. OPEN QUESTIONS AND DEFAULTS

Defaults taken pending the operator in this non-interactive planning run:

1. Child 012 is the final child and stays blocked until the operator records the migrated-library confirmation in `implementation-summary.md`.
2. The one model source table stays with the named A10 exception. It is not encoded state and is not deleted.
3. The whole-tree content and path scans exclude exactly `specs/system/010-app-fork-improvements/113-loop-finish-all-open-and`, the orchestrator's loop packet. The earlier `afteridentity` gate log binds the existing `land-116` line. Child 012 records the head and log in `PKT/scratch/afteridentity-binding.md` and does not edit the 113 contract.
4. The deletion is one local commit series on branch `identity`, never pushed, uploaded or installed in the lane.

Open questions for the operator: none blocking. The only gate is the operator's confirmation that the migrated library is correct before child 012 runs.
<!-- /ANCHOR:questions -->
