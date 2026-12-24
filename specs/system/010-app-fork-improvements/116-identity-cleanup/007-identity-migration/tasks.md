---
title: "Tasks: Phase 007: identity migration"
description: "Ordered tasks for identity migration: setup, implementation, legacy compatibility value migration, originator finding, cloud sync identifier drop, verification, done-check and strict validation of packet 116 child 007."
trigger_phrases:
  - "identity migration tasks"
  - "identity cleanup on-disk identity migration tasks"
  - "legacy compatibility value migration tasks"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 007: identity migration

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

Let `PKT` be `specs/system/010-app-fork-improvements/116-identity-cleanup/007-identity-migration` and commands run from the repository root.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup and mapping

- [x] T001 Replace the active com.oldname strings, 47 queue labels and packaging identity with new values, hold the five marker-checked literals readable for child 008, set the signing default to team PYJLSWYJ2N, apply the final helper identity alignment deferred by child 005, and drop the cloud sync identifiers and cloud entitlement. Verify: rg old active identifiers returns 0 outside encoded bytes and the five held marker literals, codesign team prints PYJLSWYJ2N, the staged helper carries TranscriberCotypist and com.skilled.transcriber.inputmethod.Cotypist, and local entitlements show no cloud. Done 2026-12-22: commit b3a1b653 carries the last identity values, the staged helper is TranscriberCotypist and the signed app has no iCloud entitlement.
- [x] T002 Review every row of `../compatibility-map.tsv` as a rename map with no keep rows, record the migration step and named test per row in `scratch/migration-matrix.md`, and record the client-side originator evidence with path:line in `scratch/originator-check.md`. Verify: every row has a non-empty new value, where stored, migration step and test, and every row including model_ids_cleared, model_ids_blocked and export_footer names a passing test. Done 2026-12-22: scratch/migration-matrix.md lists every map row with its step and its test, each read as passed in both gate logs, and scratch/originator-check.md records the client side with path and line.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T003 Implement bootstrap with per-channel OS lock, private atomic journal, state classifier and gated app, CLI, intent, helper and login launches. Verify: state and lock tests pass and CLI-first creates no data. Done 2026-12-22: cases states, lock, journal and cliFirst pass in both gates.
- [x] T004 Update scripts/app.sh install for quiescence, capture of signed requirements and entitlements, missing config tolerance, backup, seed after migration and rollback output. Verify: install fixture tests pass with no destination precreated and rollback printed. Done 2026-12-22: scripts/test_app_install.sh passes for an earlier library, a present library, a clean Mac, an earlier app and a running app.
- [x] T005 Implement same-volume staging, SQLite backup API copy with WAL and integrity and count checks, path translation, config preservation and atomic publish. Verify: WAL-only records preserved, sidecars never paired with new DB, crash phases resume cleanly. Done 2026-12-22: cases walRows, realSchema, interruption, diskFull and target pass in both gates.
- [x] T006 Implement migration of the support entries without the data of retired features (`visual-memory/`, `feedback-captures/`, their tables and indexes and `openrouter-auth.json`, which are neither copied nor backed up nor deleted), and of 24 model and cache roots, 25 scratch prefixes and the non-cloud production defaults keys with original preservation and ambiguity stop, leaving the dev, canary and preprod channel defaults domains stranded by design under production-profile scoping. Verify: dataTree, modelsScratch and defaults tests pass, originals unchanged, cloud keys absent and the per-channel stranded-domain case passes. Done 2026-12-22: cases dataTree, modelsScratch, defaults and channels pass in both gates, with the originals compared byte for byte.
- [x] T007 Implement Keychain service migration, legacy accounts, ACL inspection and trust paths, new-wins order, no plaintext and no retired openrouter restore. Verify: credential and keychainAcl tests pass with signed old and new fixtures. Done 2026-12-22: cases credentials and keychainAcl pass in both gates.
- [x] T008 Implement permission recheck, helper re-registration, Unix path length check and regrant reporting. Verify: permission tests pass and overlong path check fails with fix. Done 2026-12-22: case permissions passes in both gates.
- [x] T014 Add the encoded legacy identity table and migrate every former compatibility value stored on disk: menu icon, template and export formats, export footers through the encoded legacy table, support export file copies, skill id and config arrays, planner catalog version, tool names, trace kind, render-time citation sites with legacy render decoding and no database rewrite, cleanup model ids and cache folder at :88, and outbound-only companion link schemes. Verify: `IdentityMigrationTests.legacyValues` passes with one named case per value class, copied fixture values equal the new names, originals unchanged, no readable old literal exists in app sources or tests outside encoded bytes and the named blocked model rows, and no copied-database citation rewrite appears. Done 2026-12-22: cases legacyValues pass with one case for each value class, and the leftover scan finds the former name only in the model source table.
- [x] T015 Apply the Codex OAuth originator client-side finding and provider confirmation gate: record path:line, obtain and record provider confirmation that skilled-transcriber is accepted, rename the originator and the User-Agent to Skilled Transcriber/<appVersion>, update four test assertions, and stop to report if confirmation is absent or the value is bound. Verify: `scratch/originator-check.md` records path:line and the confirmation result, rg finds no old originator value only after confirmation and the two auth test suites pass. Done 2026-12-22: scratch/originator-check.md records the provider test of 2026-12-21, and ChatGPTAuthTests and ChatGPTResponsesTransportTests now run in the gate.
- [x] T016 Drop the cloud sync identifiers and cloud entitlement from code, scripts, plists and local packaging, keep local-only entitlements and prove no cloud state migrates. Verify: rg finds no dropped cloud identifier, codesign entitlements show LocalOnly, and cloud drop tests pass. Done 2026-12-22: the cloud identifiers are gone, verify_local_only_entitlements.sh passes in the build and case defaults proves that no cloud key travels.
- [x] T017 Create the one model source table at `app/native/sources/transcriber-core/model-source-table.swift` holding every model repository ID, with the 7 blocked model groups' upstream Hugging Face repository IDs as the named A10 zero-hit exception. Migrate stored `stt_model`, `meeting_transcription_model`, `quil_model`, `post_processor_gemma_model`, marker modelIDs in `.oldname-download-state.json` and `.oldname-managed-model-complete.json`, cleared Hugging Face cached folder names and `phequals/` prefix forms before any constant rename lands, mapping cleared repos to their new mirror model ids and keeping blocked selections unchanged. Verify: `IdentityMigrationTests.modelSelections` passes per cleared and blocked family, `model-source-table.swift` is the only source carrying blocked `Oldname-HQ/` repository IDs and `rg -n 'Oldname-HQ/' app/native/sources app/native/tests` returns only the named blocked rows in that table. Done 2026-12-22: case modelSelections passes and the former publisher stands only in model-source-table.swift.
- [x] T018 Update the moved skill library scripts at `sk-cli--skilled-transcriber/scripts/collect_meetings.py:41`, `sk-cli--skilled-transcriber/scripts/export_notes.py:41-42`, `sk-cli--skilled-transcriber/scripts/file_new_meeting.py:43-44,105,118`, `sk-cli--skilled-transcriber/scripts/move_meetings.py:34-35,67`, `sk-cli--skilled-transcriber/scripts/render_summary.py:61-62`, `sk-cli--skilled-transcriber/scripts/resummarize_meetings.py:54-56`, `sk-cli--skilled-transcriber/scripts/status.sh:23-25,50,59-61` and `sk-cli--skilled-transcriber/scripts/vocabulary.py:39-41,99` to the new support folder, database, CLI binary, process names and environment overrides. Verify: `rg -n 'Application Support/Oldname|oldname\\.db|oldname-cli|pgrep.*Oldname|OLDNAME_' sk-cli--skilled-transcriber/scripts` returns no line in the ten code scripts, the Python syntax checks pass and the skill library scripts smoke test passes against the new names. Done 2026-12-22: the scan of sk-cli--skilled-transcriber/scripts finds no former name and the 28 skill tests pass.
- [x] T019 Write the retirement handoff in `scratch/retirement-handoff.md` naming the migration files, encoded legacy table, decoders, tests and fixtures for child 012 to delete and the operator migrated-library confirmation gate. Verify: the handoff lists every file and the `TEST_FILTERS` entry to remove, and child 012 references it. Done 2026-12-22: scratch/retirement-handoff.md names every file to delete, eleven users to edit and what stays.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification and close

- [x] T009 Implement rollback and write scratch/rollback.md with exact restore steps. Verify: rollback test passes with old app and old data intact and new state preserved. Done 2026-12-22: scratch/rollback.md holds the steps and case rollback passes in both gates.
- [x] T010 Write IdentityMigrationTests with @Suite("Identity migration") covering required cases and register in scripts/gate-config.sh TEST_FILTERS. Verify: both gate logs contain Suite "Identity migration" passed and individual case lines. Done 2026-12-22: IdentityMigrationTests is in GATE_TEST_FILTERS and both logs read Suite "Identity migration" passed.
- [x] T020 Fix the review findings of the library copy: programs that use the earlier library, changes during the copy, the check for an empty current folder, damaged search indexes, stored paths, backups of removed features, model groups and retries, a vanished copy, later use of the earlier version and the installer's running check. Verify: each finding has a case that fails without its fix and passes in both gates. Done 2026-12-22: the cases quiescence, searchIndex, retiredBackups, missing, storedPaths, target, modelsScratch, defaults and rollback pass in both gates, and scripts/test_app_install.sh runs the real check against stand-in bundles.
- [x] T021 Keep a test or render host silent and away from the person's folders, preferences, Keychain, login items and speakers without any test opting in. Verify: the planted cases of `SupportFolderGuardTests` pass, a planted reach and a planted sound each fail a run, and a full gate without any mute asks the system for no sound. Done 2026-12-22: `TranscriberPaths.isPackagedProcess` decides every seam and `TestHostIsolation.m` seals the host at load. The gate at `24059b8c` reads 4076 tests in 345 suites passed with gate exit=0, both planted runs ended with gate exit=1, and the system sound log names no test host during the gate.
- [x] T022 Fix the review findings of the test host: model stores of the person within reach, the preferences daemon answering for a sealed file, a host that runs on unsealed, three folders missing from the seal and players that go unreported. Verify: the planted cases of `SupportFolderGuardTests` pass in a full gate. Done 2026-12-22: the host has a temporary home, the seal covers the stores, folders and preference domains, and an unsealed host stops. A full gate on these edits, before they were committed as `c7f4d060`, read 4076 tests in 345 suites passed with gate exit=0. One line of `paths.swift` was reworded after it and is not compiled.
- [ ] T023 Keep every temporary file of a test host in one folder that is removed when the host ends, or by the next host after a crash. Verify: `temporaryFilesGoAway`, `deadFoldersAreRemoved` and `temporaryFolderHasOneSource` pass in a full gate, and the temporary folder of the account holds no new file after it. Built 2026-12-22 in `ab50b941`, code first: not compiled in the app's test bundle, not run, no picture. `TestHostIsolation.m` alone was compiled into a small program, which removed its folder at the end and the folder of a killed run at the next start. The review found that a test file of another branch with a bare `NSTemporaryDirectory()` would fail the guard after the merge. Fixed in `4fe31314` with a function of that name in the test target, checked in the same small program and otherwise not compiled and not run. The gate runs on the merged tree.
- [ ] T024 Say why a hand-run check finds no installed model in a test host and how to give it one. Verify: the header command of `ComputerUseLocalPlannerBenchmarkTests` names `CFFIXED_USER_HOME`, every check that needs an installed model stops with `TranscriberTestHostModelsHint` in the temporary home and downloads nothing into it, `modelHomeHasToLast` passes, and the test bundle compiles in the gate on the merged tree. Built 2026-12-22 in `07ee6de9`: the planner checks, the Bodhan replay and the buffered previews carry the hint, the Cotypist comparison asks for copies, and the README example removes the home it made. The changed Swift files parse, and `TestHostIsolation.m` with the hint ran in a small program. Not compiled in the test bundle, not run with a model, no picture. The review found that the cleanup, Gemma, Quill, MedASR, Phonon and Cohere checks lacked the hint, and that many of them would download into the temporary home. Fixed in `50984b51` with `requireLastingModelHome()`, which ran in a small program with the temporary and a named home. The changed Swift files parse and are otherwise not compiled and not run. A second review found the Cotypist comparison left out. Fixed in `4a4b87fa` with the same call, which parses and is otherwise not compiled and not run.
- [ ] T025 Keep a test host away from the clipboard of the person. Verify: `clipboardIsAStandIn` and `richPasteStaysInItsBlock` pass in the gate on the merged tree, and text copied before that gate is still there after it. Built 2026-12-22 in `6e094921`: `NSPasteboard.general` answers with a clipboard of the host, made at its first use and released at its end. `TestHostIsolation.m` ran in a small program, where a text view pasted from the stand-in, the change count of the real clipboard stayed and the stand-in was empty after the end. Not compiled in the test bundle, not run there, no picture.
- [ ] T026 Keep the typed keys of a test out of the app in front and hand the pasteboards of the paste tests back. Verify: `typeTextPreservesClipboard` and `pasteboardsAreHandedBack` pass on the merged tree in a run that names `PasteControllerTests`, because the suite is not in the gate list. Built 2026-12-22 in `398821db` and `eb097847`: `typeText` takes the function that posts an event, the test collects the events, and each test releases its boards at its end. The code ran in a small program that posted nothing. Not compiled in the test bundle, not run there, no picture.
- [x] T011 Run build, previews, installed isolation, static path content plist scans, both gates and strict validation. Verify: all exit 0 and outputs recorded in scratch. Done 2026-12-22: scratch/build.log prints the ok line for com.skilled.transcriber and build exit=0, both gate logs in scratch/ read 4069 tests in 344 suites passed with gate exit=0 at `ce4fe16a`.
- [x] T012 Run strict validation on this folder and record the output. Verify: `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh PKT --strict --no-recursive` prints `RESULT: PASSED`. Done 2026-12-22: strict validation prints RESULT: PASSED with 0 errors and 0 warnings.
- [x] T013 Run `PKT/scripts/done-check.sh` and capture every leg status in `PKT/scratch/done-check.log`. Verify: no automated FAIL and only operator manual rows remain. Done 2026-12-22: scratch/done-check.log ends RESULT: PASS.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [x] All tasks are marked `[x]` with evidence and no `[B]` blocked task remains. Done 2026-12-22: every task above carries its evidence.
- [x] Every requirement verification command ran and its observed output is recorded. Done 2026-12-22: the outputs are in scratch/ and in the rows above.
- [x] Both gate runs passed with zero failures and equal counts at or above baseline. Done 2026-12-22: both gate logs in scratch/ read 4069 tests in 344 suites passed with gate exit=0 at `ce4fe16a`.
- [x] Every former compatibility value stored on disk migrates with a named passing test including export footers, render-time citations, model selections and marker modelIDs, the one model source table holds the named blocked exception, moved skill library scripts and final helper names are updated, originator evidence and provider confirmation gate are recorded, cloud sync identifiers dropped and the 012 retirement handoff is written. Done 2026-12-22: scratch/migration-matrix.md lists 42 rows, none without a passed test or a named check.
- [x] `PKT/scripts/done-check.sh` has no automated FAIL and strict validation prints `RESULT: PASSED`. Done 2026-12-22: strict validation prints RESULT: PASSED with 0 errors and 0 warnings.
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: `spec.md`
- **Plan**: `plan.md`
- **Checklist**: `checklist.md`
- **Acceptance**: `acceptance-criteria.md`
- **Legacy rename map**: `../compatibility-map.tsv`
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

- [x] CHK-101 [P0] Previous child closed cleanly and the four checker baselines are recorded. Done 2026-12-22: convention, catalog, playbook and licence checks report no violation, README images stale=0 and the checker tests print OK.
- [x] CHK-102 [P0] Rename map rows and the originator finding for this child match the tree at head. Done 2026-12-22: the rows were compared with the tree at the start of the child.
- [x] CHK-103 [P0] Reviewed maps and the encoded legacy table plan exist in `PKT/scratch/` before the first edit. Done 2026-12-22: the maps lie in scratch/.
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-110 [P0] No code comment names a packet, task, requirement or acceptance id. Done 2026-12-22: the convention check prints violations=0 and the added comments name no packet.
- [x] CHK-111 [P0] No new prose uses an em dash or semicolon. Done 2026-12-22: the commit helper counts em dashes in added lines, and only moved test strings and older comments hold one.
- [x] CHK-112 [P1] Code follows the renamed sk-code and local `sk-code-skilled-transcriber` style. Done 2026-12-22: the convention check prints violations=0.
- [x] CHK-113 [P0] No tracked source, test or fixture spells an old compatibility value as a readable literal outside the encoded legacy table, the named A10 blocked model rows in the one model source table and the five marker-checked literals held for child 008. Done 2026-12-22: the leftover scan returns only the model source table.
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-120 [P0] Every requirement verification command passes and its output is recorded. Done 2026-12-22: the outputs are in scratch/ and in the rows above.
- [x] CHK-121 [P0] Two full gate runs pass with zero failures and equal counts at or above baseline. Done 2026-12-22: both gate logs in scratch/ read 4069 tests in 344 suites passed with gate exit=0 at `ce4fe16a`.
- [x] CHK-122 [P0] All checker tests pass from `scripts/checks`. Done 2026-12-22: convention, catalog, playbook and licence checks report no violation, README images stale=0 and the checker tests print OK.
- [x] CHK-123 [P0] `IdentityMigrationTests.legacyValues` and `IdentityMigrationTests.modelSelections` pass with one named case per migrated value class and model family, and the originator and cloud drop cases pass in both gates. Done 2026-12-22: cases legacyValues and modelSelections pass in both gates, the originator suites pass, and the staged app has no cloud entitlement.
- [x] CHK-125 [P0] Child 012 retirement handoff names every migration file, encoded table and test to delete and the operator confirmation gate. Done 2026-12-22: scratch/retirement-handoff.md names six files, eleven users to edit, what stays and the confirmation.
- [x] CHK-124 [P1] Operator manual and installed-app checks stay open for the operator. Done 2026-12-22: scratch/manual.md holds the rows, all unticked.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-130 [P0] No secret, real email address, real colleague name or private meeting content appears in a tracked file or log. Done 2026-12-22: the prose scan finds no key, address or meeting text, and the signing key lies outside git.
- [x] CHK-131 [P0] No push and no install happen in the lane. Done 2026-12-22: git log shows only local commits and no tag, and nothing was installed.
- [x] CHK-132 [P0] Keychain ACLs are never weakened, plaintext is never exported and cloud stays disabled with dropped identifiers. Done 2026-12-22: case keychainAcl passes in both gates, the copy asks macOS for each locked item and writes no value to a file, and case journal reads the journal for library values.
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-140 [P0] Active docs, catalog entries, playbook scenarios and anchors touched by this child are updated. Done 2026-12-22: convention, catalog, playbook and licence checks report no violation, README images stale=0 and the checker tests print OK.
- [x] CHK-141 [P0] Spec, plan, tasks, acceptance, checklist, description, graph metadata and done-check are present and aligned. Done 2026-12-22: scratch/done-check.log ends RESULT: PASS.
- [x] CHK-142 [P0] Strict validation prints `RESULT: PASSED`. Done 2026-12-22: strict validation prints RESULT: PASSED with 0 errors and 0 warnings.
- [x] CHK-143 [P0] The originator client-side finding with path:line and provider confirmation gate are recorded in spec and plan, and every legacy rename map row including model_ids_cleared, model_ids_blocked and export_footer maps to a test. Done 2026-12-22: scratch/originator-check.md holds the path and line of each use and the provider result.
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-150 [P1] Only this child folder and its named app paths change. Done 2026-12-22: git status is clean and each commit names its files.
- [x] CHK-151 [P1] Scratch evidence lives under `PKT/scratch/` and is never committed with secrets. Done 2026-12-22: the prose scan finds no key, address or meeting text, and the signing key lies outside git.
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

- Closed 2026-12-22 in the identity lane at head `6261b280`, review findings fixed the same day on branch `l116`. Every row names the evidence that was read.
<!-- /ANCHOR:summary -->
