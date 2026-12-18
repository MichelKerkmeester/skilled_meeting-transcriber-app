---
title: "Feature Specification: Phase 95: phosphor-icons"
description: "Move every changeable app glyph to generated Phosphor SwiftUI vectors from a pinned @phosphor-icons/core 2.1.1 subset: Bold for line glyphs, Fill for state glyphs, Regular only at 24 points and up, a frame 1.2 times the old SF size, the glyph tokens, composed badges for the 17 weak matches, read-time translation for stored SF Symbol names, Phosphor licence notices, Lucide removal and a convention guard."
trigger_phrases:
  - "phosphor icons"
  - "icon system"
  - "glyph tokens"
  - "composed badge"
  - "stored symbol translation"
  - "phase 95"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 95: phosphor-icons

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1, operator request: replace every app icon with Phosphor Open Source Library icons |
| **Status** | Done: closed on 2026-12-18, landed on the integration branch from its refined head, manual and VoiceOver checks in the running app deferred to the operator |
| **Created** | 2026-12-17 |
| **Branch** | `q095`, started from the q087 head `7cdc8ff2` |
| **Parent** | `specs/system/010-app-fork-improvements` |
| **Design** | `decision.md` (Option A and the eight slices), `mapping.tsv`, `research/inventory.md`, `research/phosphor.md`, `mockups/` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### User Request

The operator asked, on 2026-12-17: "I want to change all icons we use and replace them from icons from Phosphor Open Source Library". The review approved Bold (Recommended) and the operator settled custom marks as "Keep custom marks (Recommended)" and weak matches as "Compose with a badge (Recommended)". On 2026-12-17 the operator added the component rule: follow the tiered hybrid in the 107 architecture analysis, register every new or changed component in `app/design-system/components.json` with its tier and enum axes, and write its README entry under the five headings.

### Problem Statement

The app drew 1003 SF Symbol uses of 256 names across 104 Swift files plus 49 Lucide vectors of 24 drawn names. SF Symbols sized themselves from font modifiers, Lucide lived in a separate ISC generator, and stored SF names in meeting templates, chat skill icons and the `menu_bar_icon` setting had no translation layer.

### Purpose

One icon source for the app and chat: 200 Phosphor names generated as SwiftUI vectors in three weights, sized by four semantic glyph roles and a 1.2 times optical frame, with composed badges for meanings Phosphor has no glyph for. Stored SF names translate on read with an SF fallback and stored data is never rewritten. Lucide is removed and a convention test stops a new SF Symbol call coming back.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

```text
$ git show 7cdc8ff2:app/ai-elements-swift/sources/ai-elements-swift/ai-icon.swift | grep -c 'case '
47
$ git show 7cdc8ff2:app/muesli-native/sources/muesli-native-app/design-system/tokens/muesli-theme.swift | grep -c 'glyphSmall'
0
```

The base drew Lucide vectors in `AIIconName` and had no glyph token, no Phosphor artwork, no translation table and no convention guard. The regenerated inventory on the q095 clone at `7cdc8ff2` counted 256 SF names in 1003 uses across 104 Swift files and 47 Lucide names, 24 drawn by 49 call sites. REQ-001 to REQ-004 are met when the generated Phosphor vectors, the three weights, the four glyph tokens and the notices exist and build.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope

- Slice 1: regenerate the inventory on the q095 clone after 087 to 094 and 107 landed, add the 19 new SF names to `mapping.tsv` and `research/inventory.md`, and record the composed badges for the 17 weak rows and the kept custom marks.
- Slice 2: the pinned `@phosphor-icons/core` 2.1.1 subset (200 names in bold, fill and regular under `app/ai-elements-swift/upstream/phosphor/` with its SHA-256 manifest), the extended `generate_icons.py` that fills outlines and expands smooth curves, the generated `AIIconName`, `AIIconWeight`, `AIIconBadge`, `AIIcon` and `AIIconShape`, the cached template `AIIconImage`, the glyph tokens `glyphSmall` 14, `glyphMedium` 16, `glyphLarge` 20 and `glyphDisplay` 32 with `glyphWeightLine` Bold, `glyphWeightState` Fill and `glyphWeightDisplay` Regular, the bundled MIT licence, the About entry, the `THIRD-PARTY-NOTICES` row and both `NOTICE` files.
- Slice 3: one SF to Phosphor translation table of 255 names built from `mapping.tsv` by `scripts/generate_translation.py`, used for stored names in meeting templates, chat skill icons and `menu_bar_icon`. Unknown names fall back to the system symbol and stored data is never rewritten. The menu bar choices stay 18 point template images.
- Slice 4: the shared renderers route through the translator: `MuesliAction.symbol` in `MuesliActionRow`, `MuesliEmptyState(symbol:)` at the 32 point display weight, `MuesliTheme.menuLabelSymbol`, the sidebar row helpers, `MuesliBadge` and `MuesliListRow`.
- Slice 5: chat and AI elements point at Phosphor, Lucide artwork, `audit_chat_icons.py`, its coverage JSON, its licence file and its notices are removed.
- Slice 6 and 7: the main window screens, chat views and the AppKit and floating surfaces draw Phosphor glyphs. AppKit sites use `MuesliGlyphImage` and `AIIconImage`.
- Slice 8: the 088 to 093 surfaces (Dictionary, People, Templates, Settings, onboarding, chat menus) draw Phosphor glyphs, the legacy `iconSmall`, `iconMedium` and `iconLarge` tokens are retired, and `UIPolishConventionTests` bans a new `Image(systemName:)` or `NSImage(systemSymbolName:)` outside App Shortcuts, `apple.logo` and the translator fallback.
- The design system: `MuesliIcon` (Tier 1, `MuesliGlyphWeight` and `MuesliIconBadge` axes) and `MuesliStoredIcon` (Tier 1) registered in `components.json`, README entries under the five headings naming the reference, an Icons section in `muesli-design-system.html` generated from `mapping.tsv`, a README Icons section, `mapping.md` ledger and token rows, and the four glyph sizes in `tokens.json`.
- Docs: feature catalog entry `app-shell/phosphor-icons.md` and anchors, playbook MUE-279, the pending changelog, README and ARCHITECTURE. Renders re-taken and a Phosphor icon component gallery added.
- Tests: `PhosphorIconTests` and `UIPolishConventionTests` in `TEST_FILTERS`, and the updated `IconGeometryTests` in `ai-elements-swift`.

### Out of Scope

- Pushing, installing or driving the installed app.
- Rewriting stored SF Symbol names in user data.
- Changing the custom marks (Vidshot, Time Turner, Quill) or the system-owned art: the app icon, status bar mark, Cotypist template, App Shortcuts symbols, `apple.logo`, other apps' icons, brand logos and native controls.
- Adding or replacing dropdowns beyond replacing the icons they carry. The existing native menus stay for the app-wide 094 Step B pass.
- Renaming bundle identifiers, executable names, support folders or keychain identities.

### Files Changed

| File | Change |
|------|--------|
| `app/ai-elements-swift/upstream/phosphor/` | New pinned subset: 200 names in `bold/`, `fill/` and `regular/` plus `manifest.json` with 600 SHA-256 hashes |
| `app/ai-elements-swift/scripts/generate_icons.py` | Rewritten for Phosphor filled outlines, smooth cubic and quadratic segments, view box and name checks |
| `app/ai-elements-swift/sources/ai-elements-swift/ai-icon.swift` | Regenerated: 200 `AIIconName` cases, `AIIconWeight`, `AIIconBadge`, `AIIcon` and `AIIconShape` |
| `app/ai-elements-swift/sources/ai-elements-swift/ai-icon-image.swift` | New `AIIconImage` cached template `NSImage` helper |
| `app/ai-elements-swift/licenses/Phosphor-Icons-MIT.txt` and `resources/licenses/Phosphor-Icons-MIT.txt` | Bundled Phosphor MIT notices |
| `app/muesli-native/sources/muesli-native-app/resources/licenses/Phosphor-Icons-MIT.txt` | Bundled app Phosphor notice |
| `app/muesli-native/sources/muesli-native-app/muesli-icon.swift` | New `MuesliGlyphWeight`, `MuesliIconBadge`, `MuesliIcon`, `MuesliStoredIcon` and `MuesliGlyphImage` |
| `app/muesli-native/sources/muesli-native-app/muesli-glyph-translation.swift` | New 255-row SF to Phosphor descriptor table and lookup |
| `app/muesli-native/sources/muesli-native-app/design-system/tokens/muesli-theme.swift` | Four glyph size tokens and three weight roles, legacy icon tokens retired |
| `app/muesli-native/sources/muesli-native-app/*.swift` | Icon call sites moved to `MuesliIcon`, `MuesliStoredIcon` and `MuesliGlyphImage` across the shared renderers, main window, chat, AppKit surfaces and the 088 to 093 pages |
| `app/muesli-native/sources/muesli-native-app/about-acknowledgements.swift` | Phosphor entry replaces the Lucide entry |
| `app/ai-elements-swift/upstream/lucide/`, `audit_chat_icons.py`, `upstream/chat-icon-coverage.json`, `licenses/Lucide-LICENSE`, `resources/licenses/Lucide-LICENSE` | Removed |
| `app/design-system/components.json`, `README.md`, `muesli-design-system.html`, `styles/mapping.md`, `tokens/tokens.json` | Icon and Stored icon entries, Icons section and generated mapping table, glyph tokens and ledger row |
| `app/feature-catalog/app-shell/phosphor-icons.md`, `feature-catalog.md`, `app/fork/features.tsv` | New feature entry and fork feature row |
| `app/manual-testing-playbook/app-shell/phosphor-icons.md`, `manual-testing-playbook.md` | New scenario MUE-279 |
| `app/changelog/v0.1.1.0.md`, `app/ARCHITECTURE.md`, `README.md` | Docs aligned |
| `THIRD-PARTY-NOTICES`, `app/NOTICE`, `app/ai-elements-swift/NOTICE` | Phosphor credits, Lucide credits removed |
| `app/muesli-native/tests/muesli-tests/phosphor-icon-tests.swift` | New `PhosphorIconTests` suite |
| `app/muesli-native/tests/muesli-tests/ui-polish-convention-tests.swift` | New convention guard for `Image(systemName:)` and `NSImage(systemSymbolName:)` |
| `app/muesli-native/tests/muesli-tests/screenshot-reference-render-tests.swift` | New `phosphor-icons` component gallery |
| `scripts/fork.sh` | `PhosphorIconTests` in `TEST_FILTERS` |
| `app/assets/screenshots/` | Re-taken renders and the new gallery |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

| ID | Requirement |
|----|-------------|
| REQ-001 | Slice 1 regenerates the inventory on the q095 clone after 087 to 094 and 107 and updates `mapping.tsv` and `research/inventory.md` with the new SF names, the composed badges for the 17 weak rows and the kept custom marks |
| REQ-002 | The artwork is a pinned `@phosphor-icons/core` 2.1.1 subset checked into `app/ai-elements-swift/upstream/phosphor/` in bold, fill and regular, with a SHA-256 manifest, and the generator fills outlines, handles smooth curves and fails on an unsupported element, view box or command |
| REQ-003 | `AIIconName` gains the 200 Phosphor cases. `AIIcon` keeps its signature and takes a weight that defaults to Bold plus an optional composed badge. `AIIconImage` returns a cached template `NSImage` for AppKit |
| REQ-004 | Bold is the default line weight, Fill marks state glyphs and Regular is used only at 24 points and up. A glyph frame is 1.2 times the old SF size. The glyph tokens are `glyphSmall` 14, `glyphMedium` 16, `glyphLarge` 20 and `glyphDisplay` 32 with the three weight roles, all through `rem` |
| REQ-005 | The licence notices exist in the four places: the verbatim MIT licence in app resources and the package, the About acknowledgement, `THIRD-PARTY-NOTICES` and both `NOTICE` files |
| REQ-006 | One SF to Phosphor table of 255 names is built from `mapping.tsv`. Stored template icons, chat skill icons and `menu_bar_icon` translate on read and never rewrite stored data. Unknown names fall back to the system symbol. Menu bar choices stay template images at 18 points |
| REQ-007 | The shared renderers route through the translator: `MuesliAction.symbol`, `MuesliEmptyState(symbol:)`, `MuesliTheme.menuLabelSymbol`, the sidebar helpers and the list row helpers |
| REQ-008 | Chat and AI elements point at Phosphor. Lucide artwork, `upstream/lucide/`, its coverage JSON, its script, its licence and its notices are removed |
| REQ-009 | Every changeable glyph on the main window screens, the chat surfaces, the AppKit and floating surfaces and the 088 to 093 pages draws a Phosphor glyph. The custom marks and the system-owned art stay |
| REQ-010 | The 17 weak matches compose the nearest Phosphor glyph with a badge that keeps the meaning |
| REQ-011 | `UIPolishConventionTests` fails on a new `Image(systemName:)` or `NSImage(systemSymbolName:)` outside App Shortcuts, `apple.logo` and the translator fallback. The old `iconSmall`, `iconMedium` and `iconLarge` tokens are retired |
| REQ-012 | The design system registers Icon and Stored icon in `components.json` with tier and enum axes, writes their README entries under the five headings and names the reference, adds the Icons section to `muesli-design-system.html` generated from `mapping.tsv`, and records the glyph roles in `mapping.md` and `tokens.json` |
| REQ-013 | The feature catalog entry and anchors, playbook MUE-279, the pending changelog, README and ARCHITECTURE describe the Phosphor icons and the checkers keep their baselines |
| REQ-014 | The build prints `ok`, two gate runs pass with zero failures at or above 2928 tests, the renders are re-taken and `check_set.py` passes with plain `python3`, and `scripts/done-check.sh` fails only on the manual and VoiceOver rows |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- Every shared icon surface draws a Phosphor glyph in the right weight and size and the old SF Symbol and Lucide looks are gone.
- The 17 weak matches keep their meaning with a small composed badge, stored names translate on read without a rewrite and the custom marks stay custom.
- `scripts/done-check.sh` fails only on the manual and VoiceOver rows.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS AND DEPENDENCIES

| Risk | Mitigation |
|------|------------|
| 200 names in three weights could bloat the generated Swift source | The generated file is about 20k lines and the manifest pins the 600 files at about 245 KB. `IconGeometryTests` checks every case in each weight |
| A Phosphor frame is smaller than the SF glyph at the same nominal size | Each frame is 1.2 times the old SF size and the four glyph tokens carry the optical size |
| A weak match could lose its meaning | The 17 weak rows compose a badge, checked by `PhosphorIconTests` |
| Stored SF names in user data would break or be rewritten | Translation runs on read through one table with an SF fallback and never touches stored data |
| Old SF Symbol calls could come back | `UIPolishConventionTests` bans `Image(systemName:)` and `NSImage(systemSymbolName:)` outside the allowlist |
| Source line shifts could break the feature catalog anchors | `reanchor.py` re-anchors the changed lines and the catalog checker returns to its one known finding |
| The pinned subset and licence are third-party MIT art | `manifest.json` records the SHA-256 of every file and the verbatim MIT notice ships in app resources, the package, About and the notice files |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:design -->
## 7. DESIGN

The approved design is `decision.md`: generated SwiftUI vectors from a pinned `@phosphor-icons/core` 2.1.1 subset, built by the existing Lucide generator in `ai-elements-swift`, Bold by default, Fill for state glyphs, Regular only at 24 points and up, and a 1.2 times frame. The operator settled the custom marks as kept custom and the 17 weak matches as the nearest glyph plus a composed badge. The 107 tiered hybrid decides the component shape: Tier 1 single configurable components with enum axes, here `MuesliIcon` with the `weight` and `badge` axes and `MuesliStoredIcon` without axes. The architecture and the token roles are recorded in `app/design-system/README.md`, `app/design-system/styles/mapping.md` and `app/design-system/muesli-design-system.html`, whose Icons section is generated from `mapping.tsv`.
<!-- /ANCHOR:design -->

---

<!-- ANCHOR:questions -->
## 8. OPEN QUESTIONS AND DEFAULTS

1. Slice 1 regenerated the inventory on the q095 clone from the q087 head `7cdc8ff2`, not on `main`, and added the 19 new SF names found in 087 to 094. Default, pending operator.
2. The pinned subset includes bold, fill and regular for all 200 names rather than only the display glyphs for regular, so a regular display glyph never misses. Default, pending operator.
3. The glyph badge is a small second Phosphor glyph at the lower trailing corner of the frame, 84 percent main glyph and 54 percent badge. Default, pending operator.
4. Sizes below 11 points map to `glyphSmall` 14, sizes 13 to 15 to `glyphMedium` 16, 16 to 19 to `glyphLarge` 20 and 20 and up to `glyphDisplay` 32, with 20 to 22 kept at the line weight and 24 and up at the display weight. Default, pending operator.
5. The 19 new SF names map to their nearest Phosphor glyph as recorded in `mapping.tsv`, with `list.bullet.indent` to `tree-structure`, `wrench.adjustable` to `pipe-wrench`, `dial.medium` to `gauge` and `xmark.bin` to `trash`. Default, pending operator.
6. The menu bar choices and the menu label helper use the translator at 18 and 14 points and stay template images. Default, pending operator.
7. The About Phosphor notice path points at the bundled app resource licence, and a second copy sits in the package licences. Default, pending operator.
8. `MuesliGlyphImage` is registered as an internal manifest helper, not a component, because it draws no view. Default, pending operator.
9. The `phosphor-icons` fork feature row is added to `app/fork/features.tsv` with `-` as its number, as a feature added after the switch. Default, pending operator.
10. The `phosphor-icons` component gallery is added to the screenshot reference renders and the full 215-picture set is re-taken at the code commit. Default, pending operator.
<!-- /ANCHOR:questions -->
