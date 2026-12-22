---
title: "Implementation Summary"
description: "Move every changeable app glyph to generated Phosphor SwiftUI vectors from a pinned @phosphor-icons/core 2.1.1 subset, with Bold line glyphs, Fill state glyphs, Regular display glyphs, the glyph tokens, composed badges for the 17 weak matches, read-time translation for stored SF Symbol names, Phosphor licence notices, Lucide removal and a convention guard. Built locally on branch q095 from the q087 head 7cdc8ff2. Not pushed or installed. Manual and VoiceOver checks deferred to the operator."
trigger_phrases:
  - "phosphor icons implementation summary"
  - "phase 95 implementation summary"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/095-phosphor-icons"
    last_updated_at: "2026-12-18T03:30:00Z"
    last_updated_by: "o095-session"
    recent_action: "Second refinement of the Phosphor icons on branch o095"
    next_safe_action: "Operator reviews q095, r095 and o095, installs when idle, ticks scratch/manual.md"
    blockers:
      - "Manual and VoiceOver rows need the installed app"
    key_files:
      - "app/ai-elements-swift/scripts/generate_icons.py"
      - "app/ai-elements-swift/sources/ai-elements-swift/ai-icon.swift"
      - "app/native/sources/native-app/icon.swift"
      - "app/native/sources/native-app/glyph-translation.swift"
      - "app/native/tests/transcriber-tests/phosphor-icon-tests.swift"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "q095-2026-12-18"
      parent_session_id: null
    completion_pct: 90
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: impl-summary-core | v2.4 -->
# Implementation Summary

<!-- SPECKIT_LEVEL: 2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:metadata -->
## Metadata

| Field | Value |
|-------|-------|
| **Branch** | `q095` in `~/transcriber-recovery/land/q095/src`, from `7cdc8ff2`, refined on `r095` in `~/transcriber-recovery/land/r095/src` and again on `o095` in `~/transcriber-recovery/land/o095/src` |
| **Commits** | `272042a2` code and docs, `d8668616` screenshots, then this record |
| **Status** | Done: closed on 2026-12-18, landed on the integration branch from its refined head, manual and VoiceOver checks in the running app deferred to the operator |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:baseline -->
## Baseline

At `7cdc8ff2` the q087 gates passed with 3065 tests in 274 suites. The checkers read catalog 278 entries and 1085 anchors with the one known agent-terminal finding, playbook 278 and 0, convention 0 and README images PASS.
<!-- /ANCHOR:baseline -->

---

<!-- ANCHOR:what-built -->
## What Was Built

### Slice 1, the inventory

`extract_symbols.py`, `resolve_symbols.swift` and `classify_symbols.py` ran on the q095 clone at `7cdc8ff2` after 087 to 094 and 107 landed: 256 SF Symbol names in 1003 uses across 104 Swift files and 47 Lucide names, 24 drawn by 49 call sites. `mapping.tsv` and `research/inventory.md` were regenerated with the 19 new SF names, the composed badge for each of the 17 weak rows and the kept custom marks.

### Slice 2, the foundation

The pinned `@phosphor-icons/core` 2.1.1 subset lives in `app/ai-elements-swift/upstream/phosphor/`: 200 names in `bold/`, `fill/` and `regular/` (600 SVGs) with `manifest.json` recording the package, version, MIT licence and 600 SHA-256 hashes. `generate_icons.py` fills Phosphor outlines on the 256 unit grid, expands smooth cubic and quadratic segments, checks the view box and the three equal weight sets, and writes `ai-icon.swift` with 200 `AIIconName` cases, `AIIconWeight` (`bold`, `fill`, `regular`), `AIIconBadge` (12 composed badges), `AIIcon` and `AIIconShape`. `AIIcon` keeps its initializer and gains a weight defaulting to Bold, an optional badge and `isDecorative`. `AIIconImage` in `ai-icon-image.swift` caches template `NSImage` copies for AppKit.

The four glyph roles are in `TranscriberTheme`: `glyphSmall` 14, `glyphMedium` 16, `glyphLarge` 20, `glyphDisplay` 32, plus `glyphWeightLine` (Bold), `glyphWeightState` (Fill) and `glyphWeightDisplay` (Regular). All go through `rem`. The legacy `iconSmall`, `iconMedium` and `iconLarge` tokens are retired. The four glyph sizes are exported in `app/design-system/tokens/tokens.json`.

The Phosphor MIT licence, `Copyright (c) 2023 Phosphor Icons`, ships verbatim in app resources and package licences. About lists Phosphor Icons next to the former Lucide entry, `THIRD-PARTY-NOTICES` carries the Phosphor row and both `NOTICE` files credit Phosphor.

### Slice 3, the translation

`scripts/generate_translation.py` builds `glyph-translation.swift` from `mapping.tsv`: 255 SF names mapped to a `TranscriberGlyphDescriptor` with its Phosphor name, line or state weight and optional badge, with exactly 17 composed badges. `TranscriberStoredIcon` translates on read and an unknown name falls back to `Image(systemName:)` without rewriting stored data. The menu bar choices stay 18 point template images through `MenuBarIconRenderer`, and `menuLabelSymbol` translates at 14 points.

### Slice 4, the shared renderers

`TranscriberActionRow` renders `TranscriberAction.symbol` through `TranscriberStoredIcon`. `TranscriberEmptyState(symbol:)` draws at the 32 point display weight through the translator. `TranscriberTheme.menuLabelSymbol`, the sidebar row helpers, `TranscriberBadge` and `TranscriberListRow` route their symbol strings through `TranscriberStoredIcon` or `TranscriberGlyphImage`.

### Slices 5 to 8, the migration

The chat views and AI Elements point at Phosphor: `AIIcon(.caretDown)`, `AIIcon(.checkCircle)`, `AIIcon(.xCircle)`, `AIIcon(.magnifyingGlass)` and the other drawn Lucide cases are Phosphor cases now. Lucide artwork, `upstream/lucide/`, `upstream/chat-icon-coverage.json`, `scripts/audit_chat_icons.py`, both `Lucide-LICENSE` files and the Lucide notices were removed. The main window screens, the chat surfaces, the AppKit and floating surfaces (menu bar, notch, floating indicator, notification dismiss button, dictionary suggestion prompt) and the 088 to 093 pages (Dictionary, People, Templates, Settings, onboarding, chat menus) draw through `TranscriberIcon`, `TranscriberStoredIcon` and `TranscriberGlyphImage`. The custom marks (Vidshot, Time Turner, Quill) stay custom and the system-owned art stays system-owned.

`UIPolishConventionTests` gains `glyphsUsePhosphorIcons`: a new `Image(systemName:)` or `NSImage(systemSymbolName:)` outside App Shortcuts, `apple.logo` and the translator fallback fails the gate.

### The design system

`components.json` registers Icon (`TranscriberIcon`, Tier 1, axes `weight` with `line`, `state`, `display` and `badge` with `none` plus twelve badges, slots `glyph` and `badge`) and Stored icon (`TranscriberStoredIcon`, Tier 1, slot `glyph`), and lists `TranscriberGlyphImage` as an internal helper. `README.md` gains the Icons section and the Icon and Stored icon entries under the five headings, naming Phosphor Icons 2.1.1 and Untitled UI's Button and Badge leading-icon slots. `design-system.html` gains the Icons section generated from `mapping.tsv` by `scripts/render_design_system_icons.py` and the `#icon` and `#stored-icon` entries. `styles/mapping.md` gains the ledger row and the glyph token rows.

### Docs and screenshots

The catalog entry `app-shell/phosphor-icons.md`, root catalog section and fork table, `app/fork/features.tsv` row `phosphor-icons`, playbook MUE-279 and its root entry, the pending changelog section `Phosphor Icons`, `ARCHITECTURE.md` and `README.md` are aligned. The render suite gains the `phosphor-icons` component gallery and the full 215-picture set was re-taken at the code commit, with the indexes and contact sheet updated and `check_set.py` passed with plain `python3`.
### Refinement on branch r095

A design review of the built result found five defects, fixed in `83dc5ed3` within the approved scope:

- **Badge gap.** A composed badge drew straight over its main glyph, so at 14 points the plus crossed the microphone and the gear sat on the folder. `AIIconBadgeLayout` now cuts a gap of 8 percent of the frame, about one Bold stroke, around the badge's convex outline. `AIIconBadgedShape` draws it in SwiftUI and `AIIconImage` draws the same paths for AppKit. The generator template carries the change, and `testBadgeKeepsAClearGapFromTheMainGlyph` checks it.
- **Menu label glyphs.** A native menu button draws a non-symbol image with its own ink, so `menuLabelSymbol` glyphs came out black, near invisible on the dark gray line. They are now inked in the `textSecondary` role (`TranscriberGlyphImage.inked`), checked by `menuLabelGlyphIsInked`.
- **Glyph labels.** A label chained after a hidden glyph is never read, measured in `labelledGlyphsAreRead` against an SF image that is read. Eight glyphs that carry meaning alone (capture warnings, tool status, a list row's status mark, the stored-voice mark, the "becomes" arrow) had lost their VoiceOver label. `TranscriberIcon` and `TranscriberStoredIcon` take a `label`, as Radix Accessible Icon does, and `glyphLabelsGoThroughTheIcon` rejects the old pattern. The stored icon's system-symbol fallback is hidden too.
- **Icon-only buttons.** The search result Copy button and the iPhone pairing Close button gained labels and help.
- **AppKit descriptions.** The dictionary prompt, Computer use, meeting app and menu bar images lost their spoken names. `TranscriberGlyphImage` takes `accessibilityDescription` and returns a copy, so the shared cached image is never changed in place, which `describedGlyphImageIsACopy` checks. The status bar fallback no longer resizes the cached waveform image.

The Icon and Stored icon entries in `README.md` and `design-system.html` now link Untitled UI Buttons, Radix Accessible Icon and Phosphor Icons and say what each gave. Two stale passages that still described SF symbol sizes, the sidebar paragraph in the HTML and the empty-state lines in the README, now describe the Phosphor glyphs.
### Second refinement on branch o095

An independent review of the refinement found one more defect. The menu label glyphs were all inked in the `textSecondary` role, but two of them sit on an accent fill: the chevron of the Join and transcribe split button in the meeting now overlay and the chevron of the Resume split button in the meeting header. There the grey chevron all but vanished on the light accent (pixel value 185 on a 230 fill in `56-meeting-now-before-start`). `menuLabelSymbol` now takes an `ink` colour role, secondary text by default. The two split chevrons pass `onAccent`, and the Export menu and the narrowed date filters pass `accentText`, so each glyph matches the label it sits in. `menuLabelGlyphTakesItsLabelInk` checks the ink, and the catalog entry, the README Icons section, playbook MUE-279 and the pending changelog name the rule.
<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:decisions -->
## Key Decisions

- The operator approved Option A: generated SwiftUI vectors from a pinned `@phosphor-icons/core` 2.1.1 subset, Bold by default, Fill for state glyphs, Regular only at 24 points and up, a frame 1.2 times the old SF size, glyph tokens 14, 16, 20 and 32, and Lucide removed.
- Operator decisions: custom marks stay (`VidshotIcon`, `TimeTurnerIcon`, `Quill`). The 17 weak matches get the nearest Phosphor glyph plus a small composed badge. System-owned art stays. Stored SF names translate on read with an SF fallback and are never rewritten. Architecture follows the 107 tiered hybrid with `components.json` registration and five-heading README entries.
- Refinement defaults, pending operator: the badge gap is 8 percent of the frame around the badge's convex outline, and menu label glyphs are inked in the `textSecondary` role.
- Second refinement default, pending operator: a menu label glyph on an accent fill takes `onAccent` and one beside accent text takes `accentText`. Unnarrowed filters and plain menus keep `textSecondary`, the brightness the refinement measured, rather than the dimmer `textTertiary` their labels name.
- Defaults taken, pending operator: the inventory was regenerated on the q095 clone at `7cdc8ff2`. The pinned subset holds all three weights for all 200 names. The badge is a 54 percent second glyph at the lower trailing corner of an 84 percent main glyph. Sizes map by old SF point size to the four glyph tokens with 20 to 22 at line weight and 24 and up at display weight. The 19 new SF names map to `tree-structure`, `pipe-wrench`, `gauge`, `trash` and the other nearest glyphs recorded in `mapping.tsv`. Menu bar choices use the translator at 18 points. The About notice path points at the bundled app resource licence and a second copy sits in the package licences. `TranscriberGlyphImage` is an internal manifest helper. The `phosphor-icons` fork feature row uses `-` as its number. The `phosphor-icons` gallery is part of the full 215-picture render.
<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:how-delivered -->
## How Was Delivered

The work followed the eight slices of `decision.md`. Code, tests, design system and docs sit in the first commit `272042a2`, the re-taken screenshots in the second, and this record with the packet closure in the third. The refinement on branch `r095` follows the same order: the fix in `83dc5ed3`, the re-taken screenshots in `2c18496c` and this record with the extended done-check in a third commit. The build, two gates, check-set and done-check logs live in the packet `scratch/` folder, which is git-ignored.
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:verification -->
## Verification

- `PhosphorIconTests` (7 tests) and the new `UIPolishConventionTests.glyphsUsePhosphorIcons` rule sit in `TEST_FILTERS`. `IconGeometryTests` in `ai-elements-swift` passed 25 tests with 0 failures, covering every name in each weight, the composed badges, the 600 manifest hashes and the name resolution.
- Build: `scratch/build.log` at head `d8668616` (app tree `272042a2`), `ok` line for the staged app, `build exit=0`.
- Gate 1: `scratch/gate1.log`, head `d8668616`, 3073 tests in 275 suites passed, `gate exit=0` (171 s).
- Gate 2: `scratch/gate2.log`, head `d8668616`, 3073 tests in 275 suites passed, `gate exit=0` (51 s).
- Against the q087 baseline of 3065 tests in 274 suites: plus 8 tests and 1 suite (`PhosphorIconTests` with 7 tests and the new `UIPolishConventionTests` rule), zero failures.
- Spec validator `--strict`: `Errors: 0  Warnings: 0`, `RESULT: PASSED`.
- Checkers at HEAD: catalog 279 entries, 1085 anchors, violations=1 (the one known `agent-terminal` finding), playbook 279 scenarios and 279 entries and violations=0, convention violations=0, README images PASS.
- Renders: `scratch/render.log`, head `272042a2`, `SCREENSHOT-RENDER wrote 215 pictures`, `render exit=0` at the code commit. `check_set.py` with plain `python3`: `pngs=215 linked=215 missing_links=0 unlinked=0`, `contact_sheet_images=215 contact_sheet_missing=0`, `blank=0 floor=20.0 lowest=198.6 (screens/dark/16-dictations-empty.png)`, `RESULT: PASS` (`scratch/check-set.log`).
- Done-check: `bash specs/system/010-app-fork-improvements/095-phosphor-icons/scripts/done-check.sh` at HEAD passes every automated leg and fails only the manual and VoiceOver rows in `scratch/manual.md`.
- Refinement on `r095`: the build log at head `2c18496c` (app tree `83dc5ed3`, cache `transcriber-fork-r095`) prints the `ok` line and `build exit=0`. Gate 1 and gate 2 each pass 3077 tests in 275 suites with `gate exit=0` and no recorded issue, 4 more than the 3073 above: `labelledGlyphsAreRead`, `menuLabelGlyphIsInked`, `describedGlyphImageIsACopy` and `glyphLabelsGoThroughTheIcon`. `IconGeometryTests` passes 26 tests with the new `testBadgeKeepsAClearGapFromTheMainGlyph`. One full render drew 215 pictures at `83dc5ed3`, 62 changed pictures are committed and `check_set.py` passes. The checkers keep their baselines. The done-check now binds to the newest feat, fix or style app commit and passes 15 legs, with only the 7 manual and VoiceOver rows failing.
- Second refinement on `o095`: the build log at head `23c62dcb` (app tree `55d430c6`, cache `transcriber-fork-o095`) prints the `ok` line and `build exit=0`. Gate 1 and gate 2 each pass 3078 tests in 275 suites with `gate exit=0` and no recorded issue, one more than r095: `menuLabelGlyphTakesItsLabelInk`. One full render drew 215 pictures at `55d430c6`. Only `56-meeting-now-before-start`, `56b-meeting-now-started` and `56d-meeting-now-narrow` changed, and `check_set.py` passes. Two catalog anchors into `theme.swift` moved to the shifted lines, so the catalog checker keeps its one known violation. The done-check binds to `55d430c6` and fails only the 7 manual and VoiceOver rows.
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

- The manual and VoiceOver rows need the installed app when nothing is recording and are left for the operator.
- The `phosphor-icons` component gallery is a static gallery rather than a per-glyph catalogue. The generated Icons table in `design-system.html` lists all 303 SF and Lucide rows.
- An unknown stored SF Symbol name still draws the system symbol through the translator fallback, as designed, so a foreign imported template can show a raw SF Symbol without failing the convention guard.
<!-- /ANCHOR:limitations -->
