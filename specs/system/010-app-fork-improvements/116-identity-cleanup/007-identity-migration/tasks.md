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

- [ ] T001 Replace the active com.muesli strings, 47 queue labels and packaging identity with new values, hold the five marker-checked literals readable for child 008, set the signing default to team PYJLSWYJ2N, apply the final helper identity alignment deferred by child 005, and drop the cloud sync identifiers and cloud entitlement. Verify: rg old active identifiers returns 0 outside encoded bytes and the five held marker literals, codesign team prints PYJLSWYJ2N, the staged helper carries TranscriberCotypist and com.skilled.transcriber.inputmethod.Cotypist, and local entitlements show no cloud.
- [ ] T002 Review every row of `../compatibility-map.tsv` as a rename map with no keep rows, record the migration step and named test per row in `scratch/migration-matrix.md`, and record the client-side originator evidence with path:line in `scratch/originator-check.md`. Verify: every row has a non-empty new value, where stored, migration step and test, and every row including model_ids_cleared, model_ids_blocked and export_footer names a passing test.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [ ] T003 Implement bootstrap with per-channel OS lock, private atomic journal, state classifier and gated app, CLI, intent, helper and login launches. Verify: state and lock tests pass and CLI-first creates no data.
- [ ] T004 Update scripts/app.sh install for quiescence, capture of signed requirements and entitlements, missing config tolerance, backup, seed after migration and rollback output. Verify: install fixture tests pass with no destination precreated and rollback printed.
- [ ] T005 Implement same-volume staging, SQLite backup API copy with WAL and integrity and count checks, path translation, config preservation and atomic publish. Verify: WAL-only records preserved, sidecars never paired with new DB, crash phases resume cleanly.
- [ ] T006 Implement migration of 42 support entries, 24 model and cache roots, 25 scratch prefixes and the non-cloud production defaults keys with original preservation and ambiguity stop, leaving the dev, canary and preprod channel defaults domains stranded by design under production-profile scoping. Verify: dataTree, modelsScratch and defaults tests pass, originals unchanged, cloud keys absent and the per-channel stranded-domain case passes.
- [ ] T007 Implement Keychain service migration, legacy accounts, ACL inspection and trust paths, new-wins order, no plaintext and no retired openrouter restore. Verify: credential and keychainAcl tests pass with signed old and new fixtures.
- [ ] T008 Implement permission recheck, helper re-registration, Unix path length check and regrant reporting. Verify: permission tests pass and overlong path check fails with fix.
- [ ] T014 Add the encoded legacy identity table and migrate every former compatibility value stored on disk: menu icon, template and export formats, export footers through the encoded legacy table, support export file copies, skill id and config arrays, planner catalog version, tool names, trace kind, render-time citation sites with legacy render decoding and no database rewrite, cleanup model ids and cache folder at :88, and outbound-only companion link schemes. Verify: `IdentityMigrationTests.legacyValues` passes with one named case per value class, copied fixture values equal the new names, originals unchanged, no readable old literal exists in app sources or tests outside encoded bytes and the named blocked model rows, and no copied-database citation rewrite appears.
- [ ] T015 Apply the Codex OAuth originator client-side finding and provider confirmation gate: record path:line, obtain and record provider confirmation that skilled-transcriber is accepted, rename the originator and the User-Agent to Skilled Transcriber/<appVersion>, update four test assertions, and stop to report if confirmation is absent or the value is bound. Verify: `scratch/originator-check.md` records path:line and the confirmation result, rg finds no old originator value only after confirmation and the two auth test suites pass.
- [ ] T016 Drop the cloud sync identifiers and cloud entitlement from code, scripts, plists and local packaging, keep local-only entitlements and prove no cloud state migrates. Verify: rg finds no dropped cloud identifier, codesign entitlements show LocalOnly, and cloud drop tests pass.
- [ ] T017 Create the one model source table at `app/native/sources/transcriber-core/model-source-table.swift` holding every model repository ID, with the 7 blocked model groups' upstream Hugging Face repository IDs as the named A10 zero-hit exception. Migrate stored `stt_model`, `meeting_transcription_model`, `quil_model`, `post_processor_gemma_model`, marker modelIDs in `.muesli-download-state.json` and `.muesli-managed-model-complete.json`, cleared Hugging Face cached folder names and `phequals/` prefix forms before any constant rename lands, mapping cleared repos to their new mirror model ids and keeping blocked selections unchanged. Verify: `IdentityMigrationTests.modelSelections` passes per cleared and blocked family, `model-source-table.swift` is the only source carrying blocked `Muesli-HQ/` repository IDs and `rg -n 'Muesli-HQ/' app/native/sources app/native/tests` returns only the named blocked rows in that table.
- [ ] T018 Update the moved skill library scripts at `sk-skilled-transcriber/scripts/collect_meetings.py:41`, `sk-skilled-transcriber/scripts/export_notes.py:41-42`, `sk-skilled-transcriber/scripts/file_new_meeting.py:43-44,105,118`, `sk-skilled-transcriber/scripts/move_meetings.py:34-35,67`, `sk-skilled-transcriber/scripts/render_summary.py:61-62`, `sk-skilled-transcriber/scripts/resummarize_meetings.py:54-56`, `sk-skilled-transcriber/scripts/status.sh:23-25,50,59-61` and `sk-skilled-transcriber/scripts/vocabulary.py:39-41,99` to the new support folder, database, CLI binary, process names and environment overrides. Verify: `rg -n 'Application Support/Muesli|muesli\\.db|muesli-cli|pgrep.*Muesli|MUESLI_' sk-skilled-transcriber/scripts` returns no line in the ten code scripts, the Python syntax checks pass and the skill library scripts smoke test passes against the new names.
- [ ] T019 Write the retirement handoff in `scratch/retirement-handoff.md` naming the migration files, encoded legacy table, decoders, tests and fixtures for child 012 to delete and the operator migrated-library confirmation gate. Verify: the handoff lists every file and the `TEST_FILTERS` entry to remove, and child 012 references it.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification and close

- [ ] T009 Implement rollback and write scratch/rollback.md with exact restore steps. Verify: rollback test passes with old app and old data intact and new state preserved.
- [ ] T010 Write IdentityMigrationTests with @Suite("Identity migration") covering required cases and register in scripts/gate-config.sh TEST_FILTERS. Verify: both gate logs contain Suite "Identity migration" passed and individual case lines.
- [ ] T011 Run build, previews, installed isolation, static path content plist scans, both gates and strict validation. Verify: all exit 0 and outputs recorded in scratch.
- [ ] T012 Run strict validation on this folder and record the output. Verify: `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh PKT --strict --no-recursive` prints `RESULT: PASSED`.
- [ ] T013 Run `PKT/scripts/done-check.sh` and capture every leg status in `PKT/scratch/done-check.log`. Verify: no automated FAIL and only operator manual rows remain.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [ ] All tasks are marked `[x]` with evidence and no `[B]` blocked task remains
- [ ] Every requirement verification command ran and its observed output is recorded
- [ ] Both gate runs passed with zero failures and equal counts at or above baseline
- [ ] Every former compatibility value stored on disk migrates with a named passing test including export footers, render-time citations, model selections and marker modelIDs, the one model source table holds the named blocked exception, moved skill library scripts and final helper names are updated, originator evidence and provider confirmation gate are recorded, cloud sync identifiers dropped and the 012 retirement handoff is written
- [ ] `PKT/scripts/done-check.sh` has no automated FAIL and strict validation prints `RESULT: PASSED`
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

- [ ] CHK-101 [P0] Previous child closed cleanly and the four checker baselines are recorded
- [ ] CHK-102 [P0] Rename map rows and the originator finding for this child match the tree at head
- [ ] CHK-103 [P0] Reviewed maps and the encoded legacy table plan exist in `PKT/scratch/` before the first edit
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [ ] CHK-110 [P0] No code comment names a packet, task, requirement or acceptance id
- [ ] CHK-111 [P0] No new prose uses an em dash or semicolon
- [ ] CHK-112 [P1] Code follows the renamed sk-code and local `sk-code-skilled-transcriber` style
- [ ] CHK-113 [P0] No tracked source, test or fixture spells an old compatibility value as a readable literal outside the encoded legacy table, the named A10 blocked model rows in the one model source table and the five marker-checked literals held for child 008
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [ ] CHK-120 [P0] Every requirement verification command passes and its output is recorded
- [ ] CHK-121 [P0] Two full gate runs pass with zero failures and equal counts at or above baseline
- [ ] CHK-122 [P0] All 119 checker tests pass from `scripts/checks`
- [ ] CHK-123 [P0] `IdentityMigrationTests.legacyValues` and `IdentityMigrationTests.modelSelections` pass with one named case per migrated value class and model family, and the originator and cloud drop cases pass in both gates
- [ ] CHK-125 [P0] Child 012 retirement handoff names every migration file, encoded table and test to delete and the operator confirmation gate
- [ ] CHK-124 [P1] Operator manual and installed-app checks stay open for the operator
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [ ] CHK-130 [P0] No secret, real email address, real colleague name or private meeting content appears in a tracked file or log
- [ ] CHK-131 [P0] No push and no install happen in the lane
- [ ] CHK-132 [P0] Keychain ACLs are never weakened, plaintext is never exported and cloud stays disabled with dropped identifiers
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [ ] CHK-140 [P0] Active docs, catalog entries, playbook scenarios and anchors touched by this child are updated
- [ ] CHK-141 [P0] Spec, plan, tasks, acceptance, checklist, description, graph metadata and done-check are present and aligned
- [ ] CHK-142 [P0] Strict validation prints `RESULT: PASSED`
- [ ] CHK-143 [P0] The originator client-side finding with path:line and provider confirmation gate are recorded in spec and plan, and every legacy rename map row including model_ids_cleared, model_ids_blocked and export_footer maps to a test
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
