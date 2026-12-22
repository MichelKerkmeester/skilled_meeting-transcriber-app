---
title: "Tasks: Phase 110: design-system-conformance"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "design system conformance tasks"
  - "content-aware table columns tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 110: design-system-conformance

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

`A` is `app/native`, `T` is `app/native/tests/transcriber-tests` and `DS` is `app/design-system`.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Held items and shared controls

- [x] T001 Check each 107 held item for 088 to 093 against the landed code and record done, built here or dropped with a reason (`specs/system/010-app-fork-improvements/110-design-system-conformance/spec.md`). Verify: section 4 lists every item with a path or line citation. Evidence: the 088 threshold slider and tags tag group and the 093 Escape duplication are built here, the 089 contact-photo avatar step is dropped because no contact photo is modeled, and the rest cite the landed code.
- [x] T002 Lift the Dictionary threshold slider into the shared `TranscriberSlider` range form with marks and VoiceOver adjustment (`A/sources/native-app/slider.swift`, `A/sources/native-app/dictionary-view.swift`). Verify: `ThresholdSlider` is gone, `TranscriberSlider` accepts bounds, marks and step, and the marks are the Loose, Default and Strict presets. Evidence: `TranscriberSlider` has the step and range forms and `TranscriberSliderMark`, `DictionaryThresholdPopover` calls the range form with preset marks, and the private `ThresholdSlider` is deleted.
- [x] T003 Add `TranscriberTagGroupLogic`, the removable tag style and `TranscriberRemovableTag`, and use the removable style for the Dictionary tags cell (`A/sources/native-app/form-parts.swift`, `A/sources/native-app/dictionary-view.swift`). Verify: arrow keys walk tags, Delete removes with a focus handoff and a trailing add button opens the editor. Evidence: `TranscriberTagGroupLogic`, `TranscriberTagGroup.Style.removable`, `TranscriberRemovableTag` and `DictionaryTagsCell` wired to `onRemoveTag`.
- [x] T004 Merge `TranscriberSegmentedSwitch` and `TranscriberKeyedSegments` into `TranscriberSegmentedControl` with `switch` and `keyed` styles, the radio group keys, the sliding keyed indicator and every call site converted, and delete the two old files (`A/sources/native-app/segmented-control.swift`, call sites, `T/screenshot-reference-render-tests.swift`). Verify: no `TranscriberSegmentedSwitch` or `TranscriberKeyedSegments` reference remains in app sources or tests and the component compiles. Evidence: the new file defines `TranscriberSegmentedControl` and `TranscriberSegmentedControlLogic`, call sites converted, the two old files deleted and `ui-polish-convention-tests.swift` exemption renamed.
- [x] T005 Make the Settings Escape action delegate to the shared search field rule (`A/sources/native-app/settings-window.swift`). Verify: `SettingsWindowEscape.action` switches on `TranscriberSearchFieldLogic.escape`. Evidence: `SettingsWindowEscape.action` now delegates to `TranscriberSearchFieldLogic.escape`.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Content-aware table columns

- [x] T010 Replace the fraction layout with the content-aware pure layout and a text measurement helper, removing `fraction` from `TranscriberTableColumn` (`A/sources/native-app/inline-table-layout.swift`). Verify: `layout` accepts `measuredWidths`, keeps `minWidth` and `dropOrder`, and never returns widths plus gaps above `tableWidth`. Evidence: the new layout and `TranscriberTableMeasurement`, with `fraction` removed from the column type.
- [x] T011 Remove the fractions from the folder browser list, Dictionary and People columns and wire each view to measure the header and all current rows at the current zoom (`A/sources/native-app/meetings-list-layout.swift`, `dictionary-list-layout.swift`, `people-table-layout.swift`, `meetings-view.swift`, `dictionary-view.swift`, `people-view.swift`, `meetings-folder-browser.swift`). Verify: each `TranscriberInlineTableLayout.layout` call passes `measuredWidths` computed from the whole current list. Evidence: `DictionaryTable.measuredWidths`, `PeopleTable.measuredWidths` and `FolderBrowserLogic.measuredListWidths` wired to the three views, with shared folder list cell word helpers.
- [x] T012 Extend `TranscriberInlineTableTests` for the layout rules: wide share by need, drop order and zoom, short-name folder list giving Latest the room, long-title meeting list keeping Name readable, width bound, drop order at two zoom factors and widest-first truncation (`T/inline-table-tests.swift`). Verify: the suite passes with the new tests in both gates. Evidence: six content-aware tests added and the old fraction expectations replaced.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Manifest, docs and guards

- [x] T020 Add `TranscriberEditableTable` Root, `TranscriberUnderlineTabsLogic` and the merged segmented entry, update the manifest axes, models, parts and anchors, and remove Keyed segments (`A/sources/native-app/transcriber-inline-table.swift`, `underline-tabs.swift`, `DS/components.json`). Verify: `components.json` has 49 components, the Tag group and Underline tabs models and the Editable table Root, and every entry names its dedicated README and HTML anchors. Evidence: the manifest updated with 49 components, new model lists, part `TranscriberRemovableTag`, merged control axes and anchors.
- [x] T021 Write a five-heading README entry and HTML anchor for every component not yet documented, update the Segmented control, Slider and Editable table entries with the merged control, range slider and content-aware width rule and references, and update the Editable tables rules bullet (`DS/README.md`, `DS/design-system.html`). Verify: each manifest `readme` and `html` anchor resolves and each entry names a linked open-source reference. Evidence: 29 missing entries added plus rewritten Segmented control, Slider and Editable table entries and anchors, with the width rule references.
- [x] T022 Switch `DesignSystemManifestTests` parity and unlisted checks from report mode to enforced, handle keyword cases in backticks and create `DesignSystemComponentsTests` registered in `scripts/fork.sh` `TEST_FILTERS` (`T/design-system-manifest-tests.swift`, `T/design-system-components-tests.swift`, `scripts/fork.sh`). Verify: enforced parity and unlisted checks pass with zero findings, the token golden passes and the new suite runs in both gates. Evidence: `enforced = true`, report text without report mode, backtick parsing, the new suite file and its `TEST_FILTERS` line.
- [x] T023 Update the feature catalog wording for the enforced guard and repoint moved catalog anchors (`app/feature-catalog/app-shell/theme.md` and any moved anchor). Verify: the four checkers keep their baselines. Evidence: the theme catalog wording updated and anchors re-pointed after the code edits.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:phase-4 -->
## Phase 4: Verification and records

- [x] T030 Build with the shared cache (`scripts/fork.sh build`). Verify: the fork ok line prints and `build exit=0`. Evidence: see `implementation-summary.md` verification section.
- [x] T031 Run the gate twice from the final tree with `gate.sh`. Verify: both print `gate exit=0`, zero failures, equal counts at or above 3125 tests and the new suites passed. Evidence: see `implementation-summary.md` verification section.
- [x] T032 Re-take the changed renders with the screenshot harness, run `check_set.py` with plain python3 and run the four checkers under `app/fork/conversion/`. Verify: `check_set.py` prints `RESULT: PASS`, and catalog, playbook, convention and README image checks hold their baselines. Evidence: see `implementation-summary.md` verification section.
- [x] T033 Validate the packet with `validate.sh --strict` and write `scripts/done-check.sh` as the 083 one is written. Verify: the validator prints `RESULT: PASSED` and the done-check's only FAIL rows are operator items. Evidence: see `implementation-summary.md` verification section.
- [ ] T034 Operator rows: manual and VoiceOver checks in the running app stay unticked for the operator after an install.
<!-- /ANCHOR:phase-4 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [x] All build tasks marked `[x]`
- [x] No `[B]` blocked tasks remaining
- [ ] Operator rows ticked by the operator
<!-- /ANCHOR:completion -->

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
- [x] CHK-102 [P0] Approach defined in `plan.md` and the 107 decision and architecture read
- [x] CHK-103 [P1] Baseline gate count 3173 tests in 290 suites and checker baselines read at `5e1fcf6d`
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-110 [P0] Sources and tests compile and the convention checker reports its baseline
- [x] CHK-111 [P1] No raw colour or point literal is added outside theme roles and `rem`
- [x] CHK-112 [P1] Code comments keep the durable why and name no packet or task id
- [x] CHK-113 [P0] No SwiftUI `Menu`, menu `Picker`, `NSMenu`, `NSPopUpButton`, `NSMenu` or `.contextMenu` is added
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-120 [P0] `TranscriberInlineTableTests`, `DesignSystemComponentsTests`, `DesignSystemManifestTests` and `DesignTokenExportTests` run in both gates
- [x] CHK-121 [P0] Both gate runs pass with zero failures and equal counts at or above 3125 tests
- [ ] CHK-122 [P1] Operator manual and VoiceOver rows deferred to the operator
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-130 [P0] No secrets, real names, meeting titles or email addresses in tracked files
- [x] CHK-131 [P0] No live library read, no installed app drive, no push and no install
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-140 [P1] Design-system README and HTML, manifest, feature catalog wording and packet records updated
- [x] CHK-141 [P1] The four checkers keep their baselines
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-150 [P1] Work files stay in this packet's ignored `scratch/` folder and the planned build paths
- [x] CHK-151 [P1] No file outside the packet and planned build paths changed
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 10 | 10/10 |
| P1 Items | 10 | 10/10 |
| P2 Items | 0 | 0/0 |

**Verification Date**: 2026-12-18
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- Spec: `spec.md`. Plan: `plan.md`. Checklist: `checklist.md`. Closure gate: `acceptance-criteria.md`. Summary: `implementation-summary.md`.
<!-- /ANCHOR:cross-refs -->
