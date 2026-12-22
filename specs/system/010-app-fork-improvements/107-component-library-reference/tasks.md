---
title: "Tasks: Phase 107: component-library-reference"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "component library reference tasks"
  - "component manifest tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 107: component-library-reference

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

**Task Format**: `T### [P?] Description (file path). Verify: <command> prints <expected output>`

`C` is `specs/system/context/component-libraries/`, `DS` is `app/design-system/` and `T` is `app/native/tests/transcriber-tests/`.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Confirm the context folder is ignored before writing (`C`). Verify: `git check-ignore -v specs/system/context/component-libraries/x` prints `.gitignore:43:/specs/system/**/context/`.
- [x] T002 [P] Clone the eight web libraries and CodeEdit sparsely (`C/*`). Verify: each folder holds a LICENSE file and its component sources.
- [x] T003 [P] Fetch the Untitled UI docs as Markdown (`C/untitled-ui-docs/`). Verify: 23 component pages start with `export const title`.
- [x] T012 Clone q094a at `9cbcaefb` into `~/transcriber-recovery/land/q107s/src` on branch `q107s` and read the checker baselines. Verify: catalog `violations=1`, playbook `scenarios=277 entries=277 violations=0`, convention `violations=0`, README images `RESULT: PASS`.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T004 Record each download with commit, licence, size and reason (`research/libraries.md`). Verify: ten rows, every licence MIT or Apache 2.0.
- [x] T005 Read the app's components and the design-system docs. Verify: every app component named in the reference exists by `rg`.
- [x] T006 Write the per-component reference (`research/component-reference.md`). Verify: 18 numbered component sections.
- [x] T007 Read the 087 to 095 decisions and the 088 and 089 landing trees. Verify: 088 `0c96770d` and 089 `4e94fe1d` exist.
- [x] T008 Write the architecture and per-packet changes (`decision.md`, `research/architecture-analysis.md`). Verify: the Operator decisions record "Adopt D + scaffold".
- [x] T013 Write the manifest from the Swift sources (`DS/components.json`). Verify: the unlisted report prints `0 finding(s)`.
- [x] T014 Write the token export and golden test (`T/design-token-export-tests.swift`, `DS/tokens/tokens.json`). Verify: a run with `TRANSCRIBER_WRITE_TOKENS=1` writes the file and a plain run passes.
- [x] T015 Write the manifest guard tests in report mode (`T/design-system-manifest-tests.swift`). Verify: `DESIGN-SYSTEM-MANIFEST parity` and `unlisted` lines print and the suite passes.
- [x] T016 Register both suites (`scripts/fork.sh`). Verify: `DesignTokenExportTests` and `DesignSystemManifestTests` sit in `TEST_FILTERS`.
- [x] T017 Write the template and the Badge entry (`DS/component-entry-template.md`, `DS/README.md`). Verify: the template holds the five headings and `#### Badge` has all five.
- [x] T018 [P] Add the HTML entry with the Badge specimen (`DS/design-system.html`). Verify: ids `component-manifest` and `badge` exist, and a headless browser capture shows the specimen with no console error.
- [x] T019 [P] Describe the contract in the catalog, changelog and architecture. Verify: checkers keep their baselines.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T009 Check that nothing third-party is tracked. Verify: `git status --porcelain specs/system/context` prints nothing.
- [x] T020 Drift canary: change one hex digit in `tokens.json` and run the two suites. Verify: `DesignTokenExportTests` fails with the regenerate command, and passes again on the restored file.
- [x] T021 Build and gate twice at the code commit. Verify: `build exit=0`, two `gate exit=0` at or above 2928 tests.
- [x] T022 Run `check_set.py` with plain python3. Verify: `RESULT: PASS` at 207 pictures, none changed.
- [x] T023 Run the done-check. Verify: every FAIL is an operator row.
- [x] T011 Validate the packet. Verify: `validate.sh <packet> --strict` prints `RESULT: PASSED`.
- [ ] T024 Operator rows in `scratch/manual.md`.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [x] All build tasks marked `[x]`
- [x] No `[B]` blocked tasks remaining
- [ ] Operator rows ticked
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: See `spec.md`
- **Plan**: See `plan.md`
- **Decision**: See `decision.md`
- **Analysis**: See `research/architecture-analysis.md`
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

- [x] CHK-101 [P0] Requirements documented in `spec.md`
- [x] CHK-102 [P0] Approach defined in `plan.md`, the tiered hybrid and the scaffold adopted in `decision.md`
- [x] CHK-103 [P1] q094a gate results read and the checker baseline captured at `9cbcaefb`
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-110 [P0] Convention checker reports 0 violations, and its comment-history advice stays at the base's 109
- [x] CHK-111 [P1] No app source changed, so no raw colour or size was added
- [x] CHK-112 [P1] Code comments keep the durable why and name no packet or task id
- [x] CHK-113 [P0] No SwiftUI `Menu`, menu `Picker`, `NSMenu`, `NSPopUpButton` or `contextMenu` added
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-120 [P0] `DesignTokenExportTests` and `DesignSystemManifestTests` in `TEST_FILTERS`
- [x] CHK-121 [P0] Both gate runs pass at or above 2928 tests
- [ ] CHK-122 [P1] Operator rows, deferred to the operator
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-130 [P0] No secrets, no real names, meeting titles or email addresses in tracked files. The HTML specimen uses generic badge words
- [x] CHK-131 [P0] No third-party reference image and no downloaded library tracked
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-140 [P1] Design-system README and HTML, catalog, changelog and ARCHITECTURE.md updated
- [x] CHK-141 [P1] The playbook is unchanged because nothing in the installed app changed, and the playbook checker stays at baseline
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-150 [P1] Logs kept in `scratch/`, which git ignores
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 8 | 8/8 |
| P1 Items | 7 | 6/7 |

**Verification Date**: 2026-12-17
<!-- /ANCHOR:summary -->
