---
title: "Tasks: Phase 004: fold ai-elements-swift into the design system"
description: "Ordered tasks for fold ai-elements-swift into the design system: setup, implementation, verification, done-check and strict validation of packet 116 child 004."
trigger_phrases:
  - "fold ai-elements-swift into the design system tasks"
  - "fold ai-elements-swift tasks"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 004: fold ai-elements-swift into the design system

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

Let `PKT` be `specs/system/010-app-fork-improvements/116-identity-cleanup/004-fold-ai-elements` and commands run from the repository root.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup and mapping

- [x] T001 Build scratch/ai-callsite-map.tsv covering 22 importing files and 44 declared AI symbols. Verify: map has 44 type rows, 22 file rows and disposition for each. Done 2026-12-21: the map holds 47 type rows (37 rebuilt, 4 kept, 6 deleted), 33 importer rows (25 sources, 8 tests) and the deleted showcase file row, and its importer rows match the live tree at the child start head 4c5ab0d3 exactly, against the 44 types and 22 importers measured at planning head fb963158.
- [x] T002 Rebuild markdown renderer and response as design-system organisms on our tokens. Verify: 13 markdown tests and response tests pass in TranscriberTests. Done 2026-12-21: the renderer and response live as design-system organisms after 9e60891a, markdown-block-tests.swift holds 13 tests, and both gate logs pass 3883 tests in 334 suites with zero failures, with Suite "Chat answer markdown" and the notes markdown suites passing.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T003 Rebuild icons and shimmer as atoms and disclosure and activity row as molecules with Reduce Motion support. Verify: icon geometry 5 tests pass and activity row kept per A4. Done 2026-12-21: the Phosphor icon atom, shimmer, disclosure and activity row live in the design system after 9e60891a, icon-geometry-tests.swift holds 5 tests, the gate logs print Suite "Phosphor icon system" passed, and TranscriberActivityRow is kept per A4 with its gallery render.
- [x] T004 Replace 16 source importers and 6 test importers and remove AIElementsTheme for our tokens. Verify: rg import AIElementsSwift app returns 0. Done 2026-12-21: all 33 live importers (25 sources, 8 tests) were replaced across 9e60891a and aa698627, `rg -l '^import AIElementsSwift' app --glob '*.swift'` prints 0, and `rg -l 'AIElementsTheme' app --glob '*.swift'` prints 0.
- [x] T005 Delete model selector, prompt input after replacement, thinking slider, showcase and zero-call helpers. Verify: rg dead symbols returns 0 and scratch records 0 call sites. Done 2026-12-21: the map records 6 deleted types (AIModelChoice, AIModelSelector, AIThinkingChoice, AIThinkingDragState, AIThinkingScale, AIThinkingSlider) and the deleted showcase file, and `rg -l 'AIModelSelector|AIModelChoice|AIThinkingSlider|AIThinkingChoice|AIThinkingScale|AIThinkingDragState|AIElementsShowcase|AIPromptInput' app --glob '*.swift'` prints 0.
- [x] T006 Delete app/ai-elements-swift, remove Package.swift dependency, product and test target, update Package.resolved and scripts/app.sh. Verify: test ! -d app/ai-elements-swift and no ai-elements line in Package.swift. Done 2026-12-21: `test ! -d app/ai-elements-swift` exits 0 and `rg -c 'ai-elements' app/native/Package.swift` prints 0.
- [x] T007 Move generate_icons.py and Phosphor artwork into design-system and port 22 kept tests dropping 4 slider tests. Verify: generator reproduces icon source byte for byte and ported suites pass in both gates. Done 2026-12-21: app/design-system/scripts/generate_icons.py and app/design-system/assets/icons/phosphor/ are in place, the ported tests total 22 (13 markdown, 5 icon geometry, 4 reasoning) and pass inside both gate runs, and `rg -l 'AIThinkingScale' app/native/tests` prints 0.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification and close

- [x] T008 Move licence notices to resources/licenses and THIRD-PARTY-NOTICES and update app/NOTICE, acknowledgements and check_licenses.sh. Verify: check_licenses prints missing=0 notices=complete and Vercel and phosphor grep pass. Done 2026-12-21: `bash scripts/check_licenses.sh` prints notices=complete and missing=0, THIRD-PARTY-NOTICES names Vercel twice and phosphor four times, and the licence files sit in app/native/sources/native-app/resources/licenses/.
- [x] T009 Add component folders, relative symlinks, gallery renders, components.json entries, README index, HTML, DESIGN.md sections and tokens. Verify: DesignSystemManifestTests, CatalogTests, TokenExportTests and check_set.py pass. Done 2026-12-21: the twelve folded chat components were registered in 5cc1d9dd, the gate logs print Suite "Design system manifest", Suite "Design system catalog" and Suite "Design token export" passed, `find app/design-system -type l` shows 200 symlinks with 0 broken, and check_set.py prints RESULT: PASS for both sets (components pngs=124 linked=124, screens pngs=224 linked=224).
- [x] T010 Run build, previews, both gates and strict validation. Verify: build prints ok, gates equal counts and validate prints RESULT: PASSED. Done 2026-12-21: scratch/build.log at head c3fe1b92 holds the ok line naming com.oldname.app and build exit=0, both gate logs end gate exit=0 (seconds=108 and seconds=91) with 3883 tests in 334 suites passed and equal counts, and strict validation prints exactly one RESULT: PASSED. Previews were not exercised, the dispatched brief defines the child gate as the build plus two filtered gate runs, and the operator may run them (manual row M3).
- [x] T011 Run strict validation on this folder and record the output. Verify: `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh PKT --strict --no-recursive` prints `RESULT: PASSED`. Done 2026-12-21: strict validation prints exactly one RESULT: PASSED with 0 errors and 0 warnings at the closing run.
- [x] T012 Run `PKT/scripts/done-check.sh` and capture every leg status in `PKT/scratch/done-check.log`. Verify: no automated FAIL and only operator manual rows remain. Done 2026-12-21: scratch/done-check.log records all seven legs OK with RESULT: PASS.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [x] All tasks are marked `[x]` with evidence and no `[B]` blocked task remains
- [x] Every requirement verification command ran and its observed output is recorded
- [x] Both gate runs passed with zero failures and equal counts at or above baseline
- [x] `PKT/scripts/done-check.sh` has no automated FAIL and strict validation prints `RESULT: PASSED`
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: `spec.md`
- **Plan**: `plan.md`
- **Checklist**: `checklist.md`
- **Acceptance**: `acceptance-criteria.md`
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

- [x] CHK-101 [P0] Previous child closed cleanly and the four checker baselines are recorded. Done 2026-12-21: child 003 closed at 035d9469 with parent update 4c5ab0d3, and its records name convention files=1256 skipped=12 violations=0, catalog entries=264 anchors=1138 violations=0, playbook scenarios=264 entries=264 violations=0 and README images RESULT: PASS with stale=0.
- [x] CHK-102 [P0] Inventory rows and compatibility map rows for this child match the tree at head. Done 2026-12-21: the map's 33 importer rows match the live tree at 4c5ab0d3 exactly and its 47 type rows match the live declarations.
- [x] CHK-103 [P0] Reviewed maps exist in `PKT/scratch/` before the first edit. Done 2026-12-21: scratch/ai-callsite-map.tsv was built and reviewed at the child start head before the fold commit 9e60891a.
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-110 [P0] No code comment names a packet, task, requirement or acceptance id. Done 2026-12-21: the comment hygiene checker exits 0 over all 13 files of the convention fix commit ad90355a.
- [x] CHK-111 [P0] No new prose uses an em dash or semicolon. Done 2026-12-21: the prose scan over the child's commits and closing records finds no em dash and no semicolon.
- [x] CHK-112 [P1] Code follows the renamed sk-code and local `sk-code-skilled-transcriber` style. Done 2026-12-21: the convention checker prints files=1262 skipped=13 violations=0 and the filtered convention gate passes 24 tests in 2 suites with the ratchet back at zero raw literals.
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-120 [P0] Every requirement verification command passes and its output is recorded. Done 2026-12-21: every verify line above names its observed output, and the implementation summary verification table records the checker and gate lines.
- [x] CHK-121 [P0] Two full gate runs pass with zero failures and equal counts at or above baseline. Done 2026-12-21: gate1.log ends gate exit=0 seconds=108 and gate2.log ends gate exit=0 seconds=91, both print Test run with 3883 tests in 334 suites passed, zero failure lines, equal counts, at the 3883 baseline child 003 saw and above the 3125 floor.
- [x] CHK-122 [P0] All 119 checker tests pass from `scripts/checks`. Done 2026-12-21: `python3 -I -m unittest discover -s scripts/checks -p 'test_*.py'` prints Ran 119 tests and OK.
- [x] CHK-123 [P0] Child-specific tests named in spec requirements pass with individual result lines. Done 2026-12-21: the gate logs print Suite "Chat answer markdown" passed, Suite "Phosphor icon system" passed, Suite "Design system manifest" passed, Suite "Design system catalog" passed and Suite "Design token export" passed, and the ported XCTest classes (MarkdownBlockTests 13, IconGeometryTests 5, ReasoningDurationTests 4) run inside the 3883 with zero failures.
- [x] CHK-124 [P1] Operator manual and installed-app checks stay open for the operator. Done 2026-12-21: scratch/manual.md holds rows M1 to M4 and A1 to A3, all unticked.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-130 [P0] No secret, real email address, real colleague name or private meeting content appears in a tracked file or log. Done 2026-12-21: diff inspection over the child's commits and closing records finds none, and the records name roles, never people.
- [x] CHK-131 [P0] No push and no install happen in the lane. Done 2026-12-21: all commits stay local on branch identity with nothing pushed, and the build stages only into the lane cache, never into /Applications.
- [x] CHK-132 [P0] Remote contracts, licence text and historical evidence stay exact under the compatibility map. Done 2026-12-21: check_licenses.sh prints notices=complete and missing=0, and the Vercel and Phosphor notice texts stayed verbatim through the move.
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-140 [P0] Active docs, catalog entries, playbook scenarios and anchors touched by this child are updated. Done 2026-12-21: 7f45b459 re-derived the catalog anchors and prose after the fold, and the checkers print catalog entries=264 anchors=1138 violations=0 and playbook scenarios=264 entries=264 violations=0.
- [x] CHK-141 [P0] Spec, plan, tasks, acceptance, checklist, description, graph metadata and done-check are present and aligned. Done 2026-12-21: done-check leg 1 passes and strict validation prints exactly one RESULT: PASSED over the aligned set.
- [x] CHK-142 [P0] Strict validation prints `RESULT: PASSED`. Done 2026-12-21: the closing validation run prints exactly one RESULT: PASSED with 0 errors and 0 warnings.
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-150 [P1] Only this child folder and its named app paths change. Done 2026-12-21: the child's commits touch app/ai-elements-swift (deleted), app/native, app/design-system, app/assets/screenshots, scripts and this packet folder only.
- [x] CHK-151 [P1] Scratch evidence lives under `PKT/scratch/` and is never committed with secrets. Done 2026-12-21: scratch/ is gitignored, the working tree is clean after every commit, and no scratch file was ever staged.
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

Closed 2026-12-21 in the identity lane at head c3fe1b92. Every task, checklist row and acceptance row is ticked with observed command output. The build and both gates ran green at c3fe1b92 (3883 tests in 334 suites, equal counts, zero failures), the convention fix ad90355a brought the folded components onto the convention tokens with the ratchet back at zero raw literals, eighteen renders were re-taken and visually verified in c3fe1b92, strict validation prints exactly one RESULT: PASSED, and done-check prints RESULT: PASS with all seven legs OK. Operator manual and installed-app rows stay unticked in scratch/manual.md.
<!-- /ANCHOR:summary -->
