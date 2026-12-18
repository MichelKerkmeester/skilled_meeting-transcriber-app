---
title: "Acceptance Criteria: design-system-conformance"
description: "The criteria this packet must satisfy before it may be closed, each one met, deferred to the operator with a reason, or waived."
trigger_phrases:
  - "design system conformance acceptance criteria"
  - "content-aware table columns acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: design-system-conformance

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Deferred to the operator`, `Waived` or `Superseded`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Packet** | `system/010-app-fork-improvements/110-design-system-conformance` |
| **Level** | 2 |
| **Status** | Closed on 2026-12-18 in the b110 lane, manual checks in the running app deferred to the operator |
| **Evidence** | `scripts/done-check.sh`, `implementation-summary.md`, the tests and command logs named there |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given the 107 held items for 088 to 093, When checked against the landed code, Then each is recorded done, built here or dropped with a reason and code evidence | `spec.md` section 4 with path and line citations | Met | - |
| AC-002 | REQ-002 | Given the Dictionary threshold and tags cell, When used, Then the threshold uses the shared `MuesliSlider` range form with preset marks and tags use the removable `MuesliTagGroup` with arrows, Delete and add | `muesli-slider.swift`, `muesli-form-parts.swift`, `dictionary-view.swift`, `DesignSystemComponentsTests` | Met | - |
| AC-003 | REQ-003 | Given the segmented controls, When merged, Then one `MuesliSegmentedControl` has `switch` and `keyed` styles, the radio group keys, the sliding keyed indicator and every call site converted with no old component left | `muesli-segmented-control.swift`, converted call sites, deleted old files | Met | - |
| AC-004 | REQ-004 | Given the manifest, When parity and unlisted checks run enforced, Then every component has a five-heading README entry and HTML anchor with a linked open-source reference, Tag group and Underline tabs have models and Editable table has a Root | `components.json`, `README.md`, `muesli-design-system.html`, `DesignSystemManifestTests` enforced | Met | - |
| AC-005 | REQ-005 | Given the theme and token export, When the golden test runs, Then `tokens.json` is unchanged and passes without regeneration | `DesignTokenExportTests` in both gate runs | Met | - |
| AC-006 | REQ-006 | Given a table, When laid out at any width and zoom, Then the pure content-aware layout takes measured widths, keeps `minWidth` and `dropOrder`, has no `fraction`, and columns never exceed the table width | `MuesliInlineTableLayout.layout`, `columnsNeverExceedTableWidth` | Met | - |
| AC-007 | REQ-007 | Given the folder browser list, Dictionary and People tables, When rows, sort, zoom or width change, Then widths recompute from the header and all current rows at the current zoom | `measuredListWidths`, `measuredWidths(for:)`, the three view call sites | Met | - |
| AC-008 | REQ-008 | Given the required layout scenarios, When the tests run, Then a short-name folder list gives Latest the room, a long-title meeting list keeps Name readable, width never exceeds table width, drop order holds at narrow widths and two zoom factors, and truncation takes from the widest column first | `MuesliInlineTableTests` in both gate runs | Met | - |
| AC-009 | REQ-009 | Given the changed screens, When the screenshot harness runs and `check_set.py` runs with plain python3, Then the re-taken renders are committed, `check_set.py` prints PASS and the four checkers keep their baselines | `implementation-summary.md` verification section | Met | - |
| AC-010 | REQ-010 | Given the final tree, When built, gated twice and validated, Then the build prints ok, both gates pass with zero failures and equal counts at or above 3125 tests, and `validate.sh --strict` prints `RESULT: PASSED` | `implementation-summary.md` verification section | Met | - |
| AC-011 | REQ-011 | Given the Editable table docs, When read, Then the entry and rules carry the content-aware rule and its references | `README.md` Editable tables rules and Editable table entry | Met | - |
| AC-012 | REQ-013 | Given an installed build, When the operator checks the segmented control, threshold slider, tag keyboard and VoiceOver, and the folder browser and Dictionary tables by hand, Then the manual checklist rows pass | Operator rows in `implementation-summary.md` | Deferred to the operator | Manual and VoiceOver checks need the installed app when nothing is recording, and this worker never drove or installed the app. |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

Every row except AC-012 is met with the evidence named in `implementation-summary.md`. AC-012 is the operator's manual and VoiceOver pass on an installed build and is left unticked.
<!-- /ANCHOR:closure -->
