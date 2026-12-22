---
title: "Checklist: phosphor-icons"
description: "The working checklist for the Phosphor icon migration: what must be true before it is called done, and how each line is proven."
trigger_phrases:
  - "phosphor icons checklist"
  - "phase 95 checklist"
importance_tier: "normal"
contextType: "general"
---

# Checklist: phosphor-icons

One line per thing that had to be true. A line is ticked only when the command or check beside it ran and its output was read. The code and the screenshots land locally on branch `q095` with the Spec trailer, never pushed and never installed.

## Foundation

- [x] CHK-001 Slice 1 regenerated the inventory on the q095 clone at `7cdc8ff2`: 256 SF names in 1003 uses across 104 Swift files, 47 Lucide names with 24 drawn by 49 call sites. `mapping.tsv` gains the 19 new SF names, the composed badges for the 17 weak rows and the kept custom marks. Met: `research/inventory.md`, `mapping.tsv`, done-check leg 3.
- [x] CHK-002 The pinned `@phosphor-icons/core` 2.1.1 subset holds 200 names in bold, fill and regular with a 600-file SHA-256 manifest. Met: `upstream/phosphor/manifest.json`, `IconGeometryTests`, done-check leg 2.
- [x] CHK-003 `generate_icons.py` fills Phosphor outlines, expands smooth cubic and quadratic segments, checks the 256 unit view box and the three weight sets, and regenerates `ai-icon.swift` with 200 `AIIconName` cases in three weights plus `AIIconWeight`, `AIIconBadge`, `AIIcon` and `AIIconShape`. Met: `python3 app/ai-elements-swift/scripts/generate_icons.py`, done-check leg 2.
- [x] CHK-004 `AIIconImage` returns a cached template `NSImage` for a literal glyph or a stored symbol name. Met: `ai-icon-image.swift`, `PhosphorIconTests.menuBarChoicesTranslate`, done-check leg 2.
- [x] CHK-005 The glyph tokens `glyphSmall` 14, `glyphMedium` 16, `glyphLarge` 20 and `glyphDisplay` 32 and the weights `glyphWeightLine` Bold, `glyphWeightState` Fill and `glyphWeightDisplay` Regular exist and are exported in `tokens.json`. The old `iconSmall`, `iconMedium` and `iconLarge` are retired. Met: `PhosphorIconTests.glyphTokens`, `DesignTokenExportTests`, `TranscriberTokenTierTests`, done-check leg 3.
- [x] CHK-006 The Phosphor MIT licence ships verbatim in app resources and package licences, About lists Phosphor Icons with MIT and Copyright (c) 2023 Phosphor Icons, `THIRD-PARTY-NOTICES` has the row and both `NOTICE` files carry the credit. Met: `AboutAcknowledgementsTests`, done-check leg 2.

## Translation and renderers

- [x] CHK-007 The 255-row SF to Phosphor table is generated from `mapping.tsv` by `scripts/generate_translation.py`. Stored template icons, chat skill icons and `menu_bar_icon` translate on read with an SF fallback and stored data is never rewritten. The menu bar choices stay 18 point template images. Met: `PhosphorIconTests`, `glyph-translation.swift`, `TranscriberGlyphImage`, done-check leg 3.
- [x] CHK-008 The 17 weak matches compose the nearest Phosphor glyph with a badge that keeps the meaning. Met: `PhosphorIconTests.weakMatchesComposeBadges`, `mapping.tsv` notes, done-check leg 3.
- [x] CHK-009 The shared renderers route through the translator: `TranscriberAction.symbol`, `TranscriberEmptyState(symbol:)`, `TranscriberTheme.menuLabelSymbol`, the sidebar row helpers, `TranscriberBadge` and `TranscriberListRow`. Met: done-check leg 4.
- [x] CHK-010 Every changeable glyph on the main window screens, the chat surfaces, the AppKit and floating surfaces and the 088 to 093 pages draws a Phosphor glyph. The custom marks (Vidshot, Time Turner, Quill) and the system-owned art stay. Met: convention guard, done-check leg 4 and leg 6.
- [x] CHK-011 Lucide artwork, `upstream/lucide/`, its coverage JSON, `audit_chat_icons.py`, its licence files and its notices are removed. Met: done-check leg 4.
- [x] CHK-012 `UIPolishConventionTests` fails on a new `Image(systemName:)` or `NSImage(systemSymbolName:)` outside App Shortcuts, `apple.logo` and the translator fallback. Met: `glyphsUsePhosphorIcons`, done-check leg 6.

## Design system and docs

- [x] CHK-013 The design system registers Icon (Tier 1, `weight` and `badge` axes) and Stored icon (Tier 1) in `components.json`, with README entries under the five headings naming Phosphor Icons 2.1.1 and Untitled UI leading-icon slots, and `TranscriberGlyphImage` as an internal helper. Met: done-check leg 5.
- [x] CHK-014 `design-system.html` has the Icons section generated from `mapping.tsv` plus the `#icon` and `#stored-icon` entries, the README has the Icons section, `mapping.md` has the ledger and glyph token rows and `tokens.json` has the four glyph sizes. Met: done-check leg 5.
- [x] CHK-015 Catalog entry `app-shell/phosphor-icons.md`, root catalog section and fork table row, `app/fork/features.tsv` row, playbook MUE-279, the pending changelog, README and ARCHITECTURE describe the Phosphor icons. Met: done-check leg 7.

## Build and verification

- [x] CHK-016 Build prints its `ok` line and both gate runs pass at or above 2928 tests. Met: done-check legs 9 and 10.
- [x] CHK-017 Checkers keep their baselines: catalog 1 known finding, playbook 279 and 0, convention 0, README images PASS. Met: done-check leg 8.
- [x] CHK-018 Renders re-taken in one full run at the code commit, the `phosphor-icons` gallery indexed and `check_set.py` passed with plain `python3`. Met: done-check leg 12.
- [ ] CHK-019 Manual and VoiceOver rows, deferred to the operator in `scratch/manual.md`.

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
- [x] CHK-102 [P0] Approach defined in `plan.md`, Option A and the operator decisions recorded in `decision.md`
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

<!-- ANCHOR:documentation -->
## Documentation

- [x] CHK-140 [P0] Catalog, playbook, changelog, README and ARCHITECTURE aligned
- [x] CHK-141 [P0] Design system manifest, README, HTML, mapping and token export aligned
- [x] CHK-142 [P0] Spec validator reports `RESULT: PASSED`
<!-- /ANCHOR:documentation -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-150 [P1] Generated artwork, generator and manifest live under `app/ai-elements-swift/upstream/phosphor/` and `scripts/`
- [x] CHK-151 [P1] Packet research, mapping, scripts, mockups and docs live in the packet folder
<!-- /ANCHOR:file-org -->

---

## Verification Summary

The automated legs pass. The manual and VoiceOver rows in `scratch/manual.md` wait for the operator after an install, when nothing is recording.
