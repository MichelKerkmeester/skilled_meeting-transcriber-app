---
title: "Acceptance Criteria: Component library and search highlight"
description: "The criteria this packet must satisfy before it may be closed, each one met, deferred to the operator with a reason, or waived."
trigger_phrases:
  - "component library and search highlight acceptance criteria"
  - "shared search highlight acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Component library and search highlight

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when every row below is `Met`, `Deferred to the operator`, `Waived` or `Superseded`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Packet** | `system/010-app-fork-improvements/115-design-review-wave/011-component-library-and-search-highlight` |
| **Level** | 2 |
| **Status** | Planned: child planned in the design wave on 2026-12-19, build not started |
| **Evidence** | `scripts/done-check.sh`, `scratch/` logs, the tests and renders named below |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-B01 | Given a live recording, When Stop recording or Discard opens, Then the four Recording board states show the exact copy, the focused Cancel, the destructive tint, the separate Discard step, the off-default checkbox with both outcomes, the processing spinner cue and the focus return on cancel | Recording side-by-side row in `scratch/side-by-side.md`, `MeetingDiscardTests`, T010 | Unmet | - |
| AC-002 | REQ-B02 | Given a capture mode switch, When it is pending, refused or retried, Then the Capture board states show the actual mode, the failed request and Retry in text, the warning tint notice, the compact selector at actual size rows and a single announcement without moving focus | Capture side-by-side row, `MeetingCaptureModeControlTests`, T011 | Unmet | - |
| AC-003 | REQ-B03 | Given the button state matrix, When each variant is drawn in rest, hover, pressed, focus, disabled and selected, Then the 2 pt ring with 2 pt gap shows on every variant, size and surface, disabled ink is `textTertiary` once, selection stays only on toggles and the hit area stays fixed | Buttons side-by-side row, `DesignSystemAtomTests`, T012 | Unmet | - |
| AC-004 | REQ-B04 | Given a field, editor or template layout with an error, When it is focused and invalid, Then the persistent label, correction message, simultaneous focus ring and coral edge, trailing numeric alignment, corrected checks, unknown tag message with valid replacement, both chip groups and Keep instructions only show as on the Validation board | Validation side-by-side row, `DesignSystemAtomTests`, T013 | Unmet | - |
| AC-005 | REQ-H01, REQ-H02, REQ-H03 | Given the recording warning, discard sheet and capture refusal, When rendered, Then destructive text reaches at least 4.5 to 1, the checkbox and both outcomes are clear, the failure is stated in text with Retry and the misleading amber triangle is gone | `MeetingDiscardTests`, `MeetingCaptureModeControlTests`, Recording and Capture side-by-side rows | Unmet | - |
| AC-006 | REQ-H04 | Given any button variant, size or selected toggle, When Tab focus lands on it, Then the shared 2 pt `accentText` ring draws outside a 2 pt dark gap on base and raised surfaces | `DesignSystemAtomTests` focus ring cases, Buttons side-by-side row | Unmet | - |
| AC-007 | REQ-H05, REQ-H06, REQ-H07 | Given an invalid single-line field, an empty invalid editor or the output layout editor, When focused, Then the label sits outside the well, the correction is linked, the focus and invalid rings show together, the well keeps its 8 pt radius, the input keeps its editing shortcuts, the offending tag and a valid replacement are named and both tag groups and Keep instructions only remain | `DesignSystemAtomTests` validation cases, Validation side-by-side row | Unmet | - |
| AC-008 | REQ-M01, REQ-M02, REQ-M03, REQ-M04, REQ-M05, REQ-M06, REQ-M07, REQ-M08, REQ-M09, REQ-M10, REQ-M11, REQ-M12, REQ-M13, REQ-M14, REQ-M15, REQ-M16, REQ-M17, REQ-M18, REQ-M19, REQ-M20, REQ-M21, REQ-M22, REQ-M23, REQ-M24, REQ-M25, REQ-M26, REQ-M27, REQ-M28, REQ-M29 | Given the 29 Medium findings, When each named component is rendered or exercised, Then each finding's recommendation is met or cited and its test or specimen proves it | `scratch/findings-coverage.md` Medium rows, changed component suites, T010 to T015 | Unmet | - |
| AC-009 | REQ-L01, REQ-L02, REQ-L03, REQ-L04, REQ-L05, REQ-L06, REQ-L07, REQ-L08, REQ-L09, REQ-L10, REQ-L11, REQ-L12, REQ-L13, REQ-L14, REQ-L15, REQ-L16, REQ-L17, REQ-L18, REQ-L19, REQ-L20, REQ-L21, REQ-L22, REQ-L23, REQ-L24, REQ-L25, REQ-L26, REQ-L27, REQ-L28, REQ-L29, REQ-L30, REQ-L31 | Given the 31 Low findings, When each named component is rendered or exercised, Then each finding's recommendation is met or cited and its test or specimen proves it | `scratch/findings-coverage.md` Low rows, changed component suites and galleries, T010 to T015 | Unmet | - |
| AC-010 | REQ-F01, REQ-F02 | Given a query and text, When `MuesliSearchHighlight` runs, Then one shared component builds merged ranges from lowercased deduplicated longest-first terms of 2 or more characters, keeps joined words whole and in parts, matches case and diacritic insensitively, draws `textPrimary` medium on `searchHighlight` and treats title, subtitle, excerpt, note and answer text the same, with selection, citation and playback tints separate | `MuesliSearchHighlightTests`, `DesignSystemManifestTests`, T003 | Unmet | - |
| AC-011 | REQ-F03, REQ-F04 | Given the theme and tests, When the token export runs, Then `searchHighlight` is the only highlight role, `searchMatchOpacity` and `searchMatch` are gone, `tokens.json` matches the golden export, and `MuesliMatchCount` holds the only "1 match" and "N matches" wording with `activity-list-layout.swift` using the shared accessory | `DesignTokenExportTests`, `MuesliTokenTierTests`, `MuesliSearchBarTests`, T002 and T004 | Unmet | - |
| AC-012 | REQ-F05, REQ-F06 | Given the 011-owned call sites, When the tree builds, Then `MuesliListRow` title, subtitle and excerpt slots, the field style `restingText` hook and the inline table `restingText` hook use or document the shared highlight, the new highlight suite replaces the old excerpt test, `MuesliSearchBarTests` keeps count assertions and the suite is in `TEST_FILTERS` | `MuesliSearchHighlightTests`, `DesignSystemMoleculeTests`, `MuesliSearchBarTests`, T004 and T006 | Unmet | - |
| AC-013 | REQ-F07, REQ-F08 | Given the theme and token export, When the chart roles and board tokens are read, Then `chartGrid`, `chartAxisLabel`, `chartCrosshair`, `chartSeries`, `chartSequential1` to `chartSequential5`, `warningTintRest`, `warningBorder` and the focus ring width and gap exist in the theme export, use the app palette and leave the ratchet at baseline | `DesignTokenExportTests`, `DesignSystemConventionTests`, T005 | Unmet | - |
| AC-014 | REQ-F09 | Given `app/design-system/DESIGN.md`, When read, Then it records the token tiers, type scale, spacing, radii, component tiers, the search highlight, the dark theme rules and every exact bklit motion value with reduced motion mapped to `accessibilityReduceMotion` | done-check DESIGN.md leg, T007 | Unmet | - |
| AC-015 | REQ-F10 | Given the design system after the change, When the manifest, catalogue, README and HTML checks run, Then `Search highlight` and every changed component are registered with valid axes, slots and models, each new or changed component has a five-heading component page, README entry with a linked reference and HTML anchor or specimen, parity and unlisted findings are 0 and the catalogue test passes | `DesignSystemManifestTests`, `DesignSystemCatalogTests`, done-check design system leg, T020 and T021 | Unmet | - |
| AC-016 | REQ-F11 | Given the final diff, When scanned, Then no native menu, picker or context menu is added, no raw token literal raises the ratchet, no real name or email is tracked, prose has no em dash or semicolon, comments name no packet or task id, and accessibility, keyboard, focus, input method, undo and Reduce Motion behaviour remain | `DesignSystemConventionTests`, done-check legs 5 and 7, T005 and T012 | Unmet | - |
| AC-017 | REQ-F12 | Given the finished work, When the three Mistral reviews run, Then component architecture, code style and comments each have a recorded review and the checklist has one row per review with findings closed or cited | `scratch/mistral-architecture-review.md`, `scratch/mistral-style-review.md`, `scratch/mistral-comments-review.md`, T038 to T040, CHK-025 to CHK-027 | Unmet | - |
| AC-018 | REQ-F13 | Given the final tree, When re-rendered and checked side by side, Then the changed component galleries and affected screens are re-taken, the four boards each have a Pass row with paths in `scratch/side-by-side.md`, `check_set.py` prints `RESULT: PASS`, the build prints `ok` and `build exit=0`, both gate runs pass with zero failures and equal counts at or above 3182 tests, the done-check passes every automated leg and the strict validator prints `RESULT: PASSED` | `scratch/render.log`, `scratch/side-by-side.md`, `scratch/build.log`, `scratch/gate1.log`, `scratch/gate2.log`, `scratch/done-check.log`, `scratch/validate.log` | Unmet | - |
| AC-019 | REQ-F13, REQ-F14 | Given the product docs, When the checkers run, Then feature catalog, playbook, changelog, changelog index, architecture and app source README name the changes and catalog, playbook, convention and README image checks keep their baselines | done-check docs leg, T022 | Unmet | - |
| AC-020 | REQ-F13 | Given the installed app, When the operator runs the manual and VoiceOver rows for button focus, recording and discard sheets, capture refusal and Retry, field and editor errors, search highlight and match count reading, and the changed component keys, Then each row passes | Operator rows in `scratch/manual.md` | Deferred to the operator | Needs the installed app when nothing is recording |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

The packet is planned and not yet closeable. All automated rows are `Unmet` until the build lane supplies the evidence named in each Verification cell. AC-020 is the operator's manual and VoiceOver pass on an installed build and stays deferred until then.
<!-- /ANCHOR:closure -->
