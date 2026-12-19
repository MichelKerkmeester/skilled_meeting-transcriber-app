---
title: "Implementation Plan: Phase 011: component library and search highlight"
description: "How the component-library foundation lands: the shared search highlight component, theme role and match count style, chart roles and board tokens, DESIGN.md, the four approved boards and 67 findings in shared components, the design-system manifest and docs, renders, gates, done-check and Mistral review."
trigger_phrases:
  - "component library and search highlight plan"
  - "shared search highlight plan"
  - "chart roles token plan"
  - "design system DESIGN.md plan"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 011: component library and search highlight

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language** | Swift 6, SwiftUI and AppKit, Swift Testing, JSON, Markdown and HTML |
| **Package** | `app/muesli-native`, targets `MuesliCore` and `MuesliNativeApp` |
| **Design system** | `app/design-system/` manifest, tokens, component pages, README and HTML catalogue |
| **Gate** | `scripts/fork.sh` `TEST_FILTERS`, run twice with `gate.sh` |
| **Base head** | `bb70798c` for planning, build lane starts from the parent wave commit |
| **Tests** | `MuesliSearchHighlightTests`, `MuesliSearchBarTests`, `DesignSystemManifestTests`, `DesignSystemCatalogTests`, `DesignTokenExportTests`, `DesignSystemConventionTests`, `MuesliTokenTierTests`, `DesignSystemAtomTests`, `DesignSystemMoleculeTests`, `DesignSystemOrganismTests`, `DesignSystemComponentsTests` and the existing component suites |

### Overview

The work is one ordered pass over the shared design system and the components that audit-components reviewed. First land the shared foundation: the `searchHighlight` theme role replacing the old `searchMatchOpacity` and `searchMatch` pair, the `MuesliSearchHighlight` component and matching logic, the one `MuesliMatchCount` style, the chart roles and the board tokens, the new highlight tests and `app/design-system/DESIGN.md`. Then build the four approved boards and apply the remaining High, Medium and Low component findings in shared components and the component hosts they name. Then update the manifest, component pages, README, HTML catalogue, tokens export, feature catalog, playbook, changelog and architecture. Finally re-render the changed component galleries and affected screens, record the side-by-side check against each approved board, build, run two gates, run the done-check, validate and finish with the three Mistral reviews.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready

- The four approved boards, `AUDIT.md`, `DESIGN-NOTES.md`, `bklit-chart-research.md`, the call-site ledger and the design-system baseline are read at the build head.
- The build head baseline is recorded in `scratch/baseline.md`: component count, component gallery count, screen render count and gate test count, with 3182 tests in 291 suites as the planning floor.
- The 67 findings map to `REQ-H01` to `REQ-H07`, `REQ-M01` to `REQ-M29` and `REQ-L01` to `REQ-L31`, and the four boards map to `REQ-B01` to `REQ-B04`.

### Definition of Done

- [ ] The shared search highlight exists once with one theme role, one foreground weight, one background, explicit case, diacritic and joiner rules, one match count style and its test in `TEST_FILTERS`.
- [ ] Chart roles and board tokens exist in the theme and in `tokens.json`, and `DESIGN.md` records the exact bklit motion values and reduced motion.
- [ ] The four board requirements and all 67 findings are met or cited with evidence in `scratch/findings-coverage.md`.
- [ ] Every new or changed component is in `components.json` with a component page, a README five-heading entry, a linked reference and an HTML anchor or specimen.
- [ ] Renders are re-taken, `check_set.py` prints `RESULT: PASS`, the four board side-by-side results are recorded, and the four product checkers keep their baselines.
- [ ] The build prints its `ok` line, two gate runs pass with zero failures and equal counts at or above 3182 tests, and the done-check passes every automated leg with only operator manual rows open.
- [ ] `validate.sh <folder> --strict --no-recursive` prints `RESULT: PASSED`, and the three Mistral reviews are recorded with findings closed.
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern

The design system has three token tiers: `MuesliPalette` holds raw values, `MuesliTheme` names semantic roles, and a component's own `Tokens` or `Metrics` enum holds local sizes. Screens read semantic roles only. The manifest `components.json` lists every shared component with tier, Swift type, axes, slots, models, docs anchors and gallery. Tier 1 components are single configurable components whose enums are variants. Tier 2 components are a tested behaviour model plus a data-driven Root with named slots. Parity, catalogue and convention tests enforce the contract.

### Key Components

- **Search highlight logic and component.** `MuesliSearchHighlight` in `design-system/molecules/muesli-search-highlight.swift` owns `terms(in:)`, `ranges(in:terms:)`, `attributed(_:terms:)` and `highlighted(_:terms:)`. Term extraction keeps words of 2 or more letters or digits, lowercases, deduplicates, sorts longest first and adds whole joined tokens with hyphens or apostrophes. Matching uses case-insensitive and diacritic-insensitive comparison, and ranges that overlap, touch or sit across one joiner merge. `attributed` and `highlighted` set `foregroundColor` to `textPrimary` and `fontWeight` to medium on `backgroundColor` `MuesliTheme.searchHighlight`. The component is listed in the manifest as `Search highlight` and has a component page, README entry and HTML anchor.
- **Theme role change.** `muesli-theme.swift` replaces `searchMatchOpacity` and `searchMatch` with one role `searchHighlight` derived from Mist at the hover tint over the palette. `DesignTokenExportTests` regenerates `tokens.json` from the theme, and `MuesliTokenTierTests` reads the new role name.
- **Match count style.** `MuesliMatchCount` in `muesli-search-bar.swift` keeps `label`, `total` and `accessory` as the single wording contract ("1 match", "N matches"). `activity-list-layout.swift` uses the shared accessory. Children 004 and 008 adopt the same style for their rows and totals.
- **List row and field hooks.** `MuesliListRow` takes highlight terms for title, subtitle and excerpt slots and builds them with `MuesliSearchHighlight`. `muesliField` and `MuesliInlineTextCell` keep their `restingText` hooks, which now receive attributed text built by `MuesliSearchHighlight`.
- **Chart roles and board tokens.** `MuesliTheme` adds `chartGrid`, `chartAxisLabel`, `chartCrosshair`, `chartSeries`, `chartSequential1` to `chartSequential5`, `warningTintRest`, `warningBorder`, and shared focus ring width and gap metrics. `tokens.json` publishes them in the Roles and Metrics collections. Chart motion values live in `DESIGN.md` for child 002 to implement, not in a view here.
- **Recording alerts and capture mode.** `meeting-discard.swift`, `muesli-recording-confirmation.swift`, `today-card-action.swift` and `meetings-today-overview.swift` adopt the Recording board copy, state order, contrast and keyboard contract. `meeting-capture-mode-control.swift`, `muesli-notice.swift` and the live transcript host adopt the Capture board pending, refused and retry states with the refusal notice using `warningTintRest` and `warningBorder`.
- **Button, field and editor states.** `muesli-button-style.swift`, `muesli-floating-glass-button-style.swift`, `muesli-text-button.swift`, `muesli-icon-button.swift`, `muesli-switch-style.swift`, `muesli-control-styles.swift`, `muesli-field-style.swift`, `muesli-form-parts.swift` and `muesli-inline-table.swift` carry the focus ring gap, single disabled foreground, toggle glyph, persistent label, linked correction message, simultaneous focus and invalid ring, unknown template tag message and chip groups.
- **Remaining component findings.** Each Medium and Low finding lands in the shared component it names, with a test or gallery specimen proving the changed state, copy or accessible name. The screen hosts that own a component fix stay in this packet where the finding names the component gallery, and screen redesigns stay in children 001 to 010.
- **Design-system docs.** `app/design-system/DESIGN.md` becomes the app style reference. `components.json`, `components/*.md`, `README.md`, `muesli-design-system.html` and `tokens/tokens.json` move in the same commit as the code.

### Data Flow

A query goes through `MuesliSearchHighlight.terms(in:)` to produce terms. Each surface passes its text and terms to the shared highlight, which returns merged ranges in `attributed` or `highlighted`, drawn with `textPrimary` medium on the `searchHighlight` background. `MuesliMatchCount` turns index match counts into the one wording for row accessories and bar totals. Theme roles flow to `tokens.json` through the golden export and to `DESIGN.md` as the written contract. Chart roles flow to child 002.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

1. Foundation: the `searchHighlight` role, `MuesliSearchHighlight`, the match count style, chart roles, board tokens, highlight tests and `DESIGN.md`.
2. Component fixes: the four approved boards and the remaining High, Medium and Low findings in the shared components and their hosts.
3. Design-system and product docs: manifest, component pages, README, HTML catalogue, tokens export, feature catalog, playbook, changelog and architecture with checkers at baseline.
4. Verification: re-renders, side-by-side board check, build, two gates, done-check, validator, packet records and the three Mistral reviews.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

`MuesliSearchHighlightTests` pins the foreground colour, medium weight, background role, case-insensitive and diacritic-insensitive matching, joined word handling, merged ranges, and the "1 match" and "N matches" wording. `MuesliSearchBarTests` keeps the count wording and total assertions. `DesignTokenExportTests` pins the golden `tokens.json`, `MuesliTokenTierTests` reads the new roles and `MuesliModeStyleTests` holds the role map. `DesignSystemManifestTests`, `DesignSystemCatalogTests` and `DesignSystemConventionTests` hold the manifest, catalogue pages and gallery pictures, and the ratchet. `DesignSystemAtomTests`, `DesignSystemMoleculeTests`, `DesignSystemOrganismTests`, `DesignSystemComponentsTests`, `MeetingDiscardTests` and `MeetingCaptureModeControlTests` cover the changed component states, copy, contrast and keyboard contracts. New suites are registered in `scripts/fork.sh` `TEST_FILTERS`. Renders cover the changed component galleries and affected screens, with `check_set.py` validating the screenshot set and `scratch/side-by-side.md` recording the four board comparisons.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

- The parent spec call-site ledger and build order.
- The four approved boards and `AUDIT.md` in `builds/audit-components/`.
- `bklit-chart-research.md` for the chart roles and the exact motion values in `DESIGN.md`.
- The existing design-system manifest, token export tests, catalogue tests and convention ratchet.
- The existing component suites and screenshot render harness.
- Children 001 to 010, which consume the names this packet lands and delete their own private tinting.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

Nothing is pushed, installed or released. Dropping the build branch undoes the work. A landed packet reverts with `git revert` of its commits. The removed `searchMatchOpacity` and `searchMatch` names are replaced by `searchHighlight` in the same commit, so a revert restores the old theme pair and the old test files together. Renders revert with their index files. No database or user data changes.
<!-- /ANCHOR:rollback -->
