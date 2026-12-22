---
title: "Tasks: Phase 95: phosphor-icons"
description: "The task list for the Phosphor icon migration, each done line naming its evidence."
trigger_phrases:
  - "phosphor icons tasks"
  - "phase 95 tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 95: phosphor-icons

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:notation -->
## Task Notation

| Prefix | Meaning |
|--------|---------|
| `[x]` | Done, with the evidence named on the line |
| `[ ]` | Open |
| `[O]` | The operator's, in the installed app |
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Baseline and reading

- [x] T001 q087 passed its gates: 3065 tests in 274 suites twice, per `~/transcriber-recovery/builds/q087-summary.md`. The clone starts from its head `7cdc8ff2`
- [x] T002 `decision.md`, `mapping.tsv`, `research/inventory.md`, `research/phosphor.md`, the mockups and the 107 architecture analysis read in full
- [x] T003 Checker baseline at `7cdc8ff2`: catalog 278 entries and one known agent-terminal finding, playbook 278 and 0, convention 0, README images PASS
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Slice 1, inventory

- [x] T004 Regenerated the inventory on the q095 clone at `7cdc8ff2`: 256 SF names in 1003 uses across 104 Swift files, 47 Lucide names with 24 drawn by 49 call sites
- [x] T005 Updated `scripts/build_mapping.py`, `mapping.tsv` and `research/inventory.md` with the 19 new SF names, the composed badges for the 17 weak rows and the kept custom marks
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Slice 2, foundation

- [x] T006 Checked in 200 Phosphor names in bold, fill and regular under `app/ai-elements-swift/upstream/phosphor/` with a 600-file SHA-256 manifest
- [x] T007 Rewrote `generate_icons.py` for filled outlines, smooth cubic and quadratic segments and strict view box and name checks, regenerated `ai-icon.swift` with 200 cases and three weights
- [x] T008 Added `AIIconImage` cached template images, the four glyph tokens and three weight roles in `TranscriberTheme`, and the three new glyph sizes in `tokens/tokens.json`
- [x] T009 Added the Phosphor MIT licence in app resources and package licences, the About acknowledgement, the `THIRD-PARTY-NOTICES` row and both `NOTICE` files
- [x] T010 Added `TranscriberIcon`, `TranscriberStoredIcon`, `TranscriberGlyphImage`, the `TranscriberGlyphWeight` and `TranscriberIconBadge` enums and the 255-row `glyph-translation.swift` generated from `mapping.tsv`
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:phase-4 -->
## Phase 4: Slices 3 to 8, the migration

- [x] T011 Routed the shared renderers through the translator: `TranscriberActionRow`, `TranscriberEmptyState`, `menuLabelSymbol`, the sidebar row helpers, `TranscriberBadge` and `TranscriberListRow`
- [x] T012 Moved chat and AI elements to Phosphor and removed Lucide artwork, its coverage JSON, its audit script, its licence file and its notices
- [x] T013 Moved the main window screens, the chat views, the AppKit and floating surfaces and the 088 to 093 pages to `TranscriberIcon`, `TranscriberStoredIcon` and `TranscriberGlyphImage`
- [x] T014 Retired `iconSmall`, `iconMedium` and `iconLarge`, and added the `Image(systemName:)` and `NSImage(systemSymbolName:)` convention guard with the App Shortcuts, `apple.logo` and translator fallback allowlist
<!-- /ANCHOR:phase-4 -->

---

<!-- ANCHOR:phase-5 -->
## Phase 5: Design system and docs

- [x] T015 `components.json`: Icon (Tier 1, weight and badge axes) and Stored icon (Tier 1) entries, and `TranscriberGlyphImage` as an internal helper
- [x] T016 README Icons section and Icon and Stored icon entries under the five headings naming Phosphor Icons 2.1.1 and Untitled UI leading-icon slots, HTML Icons section generated from `mapping.tsv` and the Icon and Stored icon anchor entries, mapping ledger and token rows
- [x] T017 Catalog entry `app-shell/phosphor-icons.md`, root catalog section and fork table, `app/fork/features.tsv` row, playbook MUE-279 and root entry, changelog, README and ARCHITECTURE
- [x] T018 Anchors re-anchored after the line shifts and the checkers at baseline
<!-- /ANCHOR:phase-5 -->

---

<!-- ANCHOR:phase-6 -->
## Phase 6: Tests, renders and verification

- [x] T019 `phosphor-icon-tests.swift` with `PhosphorIconTests` in `TEST_FILTERS`, the updated `IconGeometryTests`, the convention guard, the token, manifest, acknowledgement and chat layout test updates
- [x] T020 Renders: the `phosphor-icons` component gallery added, the full set drawn in one run at the code commit, `check_set.py` passed with plain `python3`
- [x] T021 Build prints its `ok` line on the final app tree. Evidence: `scratch/build.log`
- [x] T022 Two gate runs pass at or above 2928 tests. Evidence: `scratch/gate1.log` and `scratch/gate2.log`
- [x] T023 `scripts/done-check.sh` fails only on the manual and VoiceOver rows
- [O] T024 Manual and VoiceOver rows in `scratch/manual.md`, after an install when nothing is recording
<!-- /ANCHOR:phase-6 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- Every `[x]` line names its evidence.
- T024 is the operator's.
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: `spec.md`
- **Plan**: `plan.md`
- **Design decision**: `decision.md` and the operator decisions recorded there
- **Mapping**: `mapping.tsv`
- **Working checklist**: `checklist.md`
- **Closure gate**: `acceptance-criteria.md`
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
- [x] CHK-102 [P0] Approach defined in `plan.md` and `decision.md`
- [x] CHK-103 [P1] q087 gate results read and the checker baseline captured at `7cdc8ff2`
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-110 [P0] Convention checker reports 0 violations
- [x] CHK-111 [P1] Theme roles and `rem` only in the new and changed code, no raw colour
- [x] CHK-112 [P1] Code comments keep the durable why and name no packet or task id
- [x] CHK-113 [P0] No new SwiftUI `Menu`, menu `Picker`, `NSMenu`, `NSPopUpButton` or `.contextMenu`
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-120 [P0] `PhosphorIconTests` and the updated `IconGeometryTests` pass
- [x] CHK-121 [P0] `UIPolishConventionTests` passes with the new glyph rule
- [x] CHK-122 [P0] Two gate runs pass with zero failures at or above 2928 tests
- [x] CHK-123 [P1] `check_set.py` passes on the full re-taken screenshot set
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-130 [P1] No colleague name, meeting title or email address in a tracked file
- [x] CHK-131 [P1] No third-party reference image is tracked under the packet
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-140 [P0] Catalog, playbook, changelog, README and ARCHITECTURE aligned
- [x] CHK-141 [P0] Design system manifest, README, HTML, mapping and token export aligned
- [x] CHK-142 [P0] Spec validator reports `RESULT: PASSED`
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-150 [P1] Generated artwork, generator and manifest live under `app/ai-elements-swift/upstream/phosphor/` and `scripts/`
- [x] CHK-151 [P1] Packet research, mapping, scripts, mockups and docs live in the packet folder
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

The automated legs pass. The manual and VoiceOver rows in `scratch/manual.md` wait for the operator after an install, when nothing is recording.
<!-- /ANCHOR:summary -->
