---
title: "Phosphor icons"
description: "Every changeable glyph in the app is a generated Phosphor SwiftUI vector: Bold for line glyphs, Fill for state glyphs, Regular for display sizes of 24 points and up, with composed badges on the sixteen weak matches and a read-time translation for stored SF Symbol names."
trigger_phrases:
  - "phosphor icons"
  - "app icons"
  - "icon system"
  - "glyph tokens"
  - "composed badge"
version: 1.0.0.0
---

# Phosphor icons

## 1. OVERVIEW

Skilled Transcriber draws its UI glyphs as Phosphor Icons (the pinned `@phosphor-icons/core` 2.1.1 subset) in the form of generated SwiftUI vectors in the design system atom `phosphor-icon.swift`. There are 200 names in three weights: Bold is the default line weight, Fill marks a state glyph and Regular is kept for display sizes of 24 points and up. Each icon frame is 1.2 times the SF point size it replaces.

A person meets the icons in every menu, list row, toolbar, sidebar row, meeting page, chat surface, settings form, floating indicator and About notice. A stored SF Symbol name in a meeting template, chat skill or the `menu_bar_icon` setting is translated on read and never rewritten. The Quill mark (`QuillIcon`) is the one custom mark that stays custom. System-owned art stays on the system: the app icon, status bar mark and Cotypist template, App Shortcuts symbols, `apple.logo`, other apps' icons, brand logos and native controls.

---

## 2. HOW IT WORKS

`app/design-system/scripts/generate_icons.py` reads the checked-in SVGs under `app/design-system/assets/icons/phosphor/{bold,fill,regular}` and writes `app/native/sources/native-app/design-system/atoms/phosphor-icon.swift`. The generator expands SVG arcs and smooth cubic and quadratic segments into SwiftUI `Path` operations and fails on an unsupported element, view box or command. The generated file declares `TranscriberPhosphorName` (200 cases), `TranscriberPhosphorWeight` (`bold`, `fill`, `regular`), `TranscriberPhosphorBadge` (twelve composed badges), `TranscriberPhosphorIcon` and `TranscriberPhosphorShape`. `app/design-system/assets/icons/phosphor/manifest.json` records the package, version and SHA-256 of the 600 files. `TranscriberPhosphorImage` in `phosphor-icon-image.swift` draws a cached template `NSImage` for AppKit surfaces.

The app reads the five semantic glyph roles from `TranscriberTheme`: `glyphMicro` 10, `glyphSmall` 14, `glyphMedium` 16, `glyphLarge` 20 and `glyphDisplay` 32, all through `rem`, plus the fixed weights `glyphWeightLine` (Bold), `glyphWeightState` (Fill) and `glyphWeightDisplay` (Regular). `TranscriberIcon` wraps `TranscriberPhosphorIcon` with a `TranscriberGlyphWeight` axis (`line`, `state`, `display`) and a `TranscriberIconBadge` axis (`none` plus twelve badges). `TranscriberStoredIcon` translates a stored SF Symbol name through `TranscriberGlyphTranslation` (255 names, built from the icon mapping by `specs/system/010-app-fork-improvements/095-phosphor-icons/scripts/generate_translation.py`). A name with no counterpart falls back to the system symbol. A weak match composes the nearest glyph with a small badge at its lower trailing corner: for example `mic.badge.plus` draws a microphone with a plus, `waveform.badge.exclamationmark` a waveform with a warning, and `folder.badge.gearshape` a folder with a gear. `TranscriberGlyphImage` is the AppKit-template helper for literal and stored names, and `MenuBarIconRenderer` keeps its menu bar choices as 18 point template images.

The shared renderers route symbol strings through the translator: `TranscriberActionRow` (`TranscriberAction.symbol`), `TranscriberEmptyState(symbol:)` at the 32 point display weight, `TranscriberTheme.menuLabelSymbol`, the sidebar row helpers, `TranscriberBadge` and `TranscriberListRow`. The legacy `iconSmall`, `iconMedium` and `iconLarge` tokens are retired. `UIPolishConventionTests` fails on a new `Image(systemName:)` or `NSImage(systemSymbolName:)` outside the allowlist (App Shortcuts, `apple.logo` and the translator fallback). Lucide artwork, its licence file and its notices were removed in the same change.

The licence is MIT, `Copyright (c) 2023 Phosphor Icons`, read from the pinned package. The verbatim text ships at `app/native/sources/native-app/resources/licenses/Phosphor-Icons-MIT.txt`, with entries in `about-acknowledgements.swift`, `THIRD-PARTY-NOTICES` and `app/NOTICE`.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/design-system/atoms/phosphor-icon.swift` | Generated | line 13: TranscriberPhosphorName lists the 200 generated Phosphor cases |
| `native/sources/native-app/design-system/atoms/phosphor-icon.swift` | Generated | line 218: TranscriberPhosphorWeight names the Bold, Fill and Regular weights |
| `native/sources/native-app/design-system/atoms/phosphor-icon.swift` | Generated | line 226: TranscriberPhosphorBadge names the twelve composed corner badges |
| `native/sources/native-app/design-system/atoms/phosphor-icon.swift` | Generated | line 262: TranscriberPhosphorIcon draws a Phosphor glyph with a weight and an optional badge |
| `native/sources/native-app/design-system/atoms/phosphor-icon.swift` | Generated | line 390: TranscriberPhosphorShape fills the generated 256 unit path for each name and weight |
| `native/sources/native-app/design-system/atoms/phosphor-icon-image.swift` | Shared | line 11: TranscriberPhosphorImage caches a template NSImage of a Phosphor glyph for AppKit |
| `design-system/scripts/generate_icons.py` | Script | line 8: artwork converts one Phosphor SVG path to SwiftUI path calls |
| `design-system/scripts/generate_icons.py` | Script | line 199: main writes phosphor-icon.swift from the pinned upstream subset |
| `native/sources/native-app/design-system/atoms/icon.swift` | Shared | line 10: TranscriberGlyphWeight names the line, state and display weights |
| `native/sources/native-app/design-system/atoms/icon.swift` | Shared | line 25: TranscriberIconBadge names none plus the twelve composed badges |
| `native/sources/native-app/design-system/atoms/icon.swift` | Shared | line 64: TranscriberIcon draws a literal Phosphor glyph at a glyph token size |
| `native/sources/native-app/design-system/atoms/icon.swift` | Shared | line 108: TranscriberStoredIcon translates a stored SF name on read with an SF fallback |
| `native/sources/native-app/design-system/atoms/icon.swift` | Shared | line 141: TranscriberGlyphImage returns a template NSImage for literal and stored names |
| `native/sources/native-app/glyph-translation.swift` | Shared | line 8: TranscriberGlyphDescriptor holds the translated name, weight and badge |
| `native/sources/native-app/glyph-translation.swift` | Shared | line 24: TranscriberGlyphTranslation maps 255 SF names to their Phosphor descriptors |
| `native/sources/native-app/design-system/tokens/theme.swift` | Shared | line 171: glyphMicro starts the five Phosphor glyph size roles |
| `native/sources/native-app/design-system/tokens/theme.swift` | Shared | line 178: glyphWeightLine starts the three fixed glyph weights |
| `native/sources/native-app/design-system/molecules/empty-state.swift` | Shared | line 8: TranscriberEmptyState draws its symbol at the display glyph through the translator |
| `native/sources/native-app/design-system/organisms/action-panel.swift` | Shared | line 1267: TranscriberActionRow routes TranscriberAction.symbol through TranscriberStoredIcon |
| `native/sources/native-app/menu-bar-icon-renderer.swift` | Shared | line 9: MenuBarIconRenderer.make translates the stored menu bar choice to an 18 point template |
| `native/sources/native-app/about-acknowledgements.swift` | Shared | line 38: AboutAcknowledgement lists Phosphor Icons with its MIT notice |
| `native/sources/native-app/design-system/organisms/sidebar-view.swift` | Handler | line 1105: TranscriberStoredIcon draws the sidebar row glyph for its icon string |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/phosphor-icon-tests.swift` | Automated test | Checks the glyph tokens, the 255-row translation table, the 16 badged weak matches, the weight rules, the menu bar choices, the 200 generated cases and the pinned manifest |
| `native/tests/transcriber-tests/ui-polish-convention-tests.swift` | Automated test | Bans a new Image(systemName:) or NSImage(systemSymbolName:) outside App Shortcuts, apple.logo and the translator fallback |
| `native/tests/transcriber-tests/icon-geometry-tests.swift` | Automated test | Checks geometry of every name in each weight, badge bounds, the manifest hashes and that every Phosphor name resolves |
| `native/tests/transcriber-tests/about-acknowledgements-tests.swift` | Automated test | Checks the Phosphor notice path and the third-party notice parity |
| `native/tests/transcriber-tests/design-token-export-tests.swift` | Automated test | Checks the glyph size tokens in the design token export |

---

## 4. SOURCE METADATA

- Group: App shell
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `app-shell/phosphor-icons.md`
- Origin: fork-added (phosphor-icons)

Related references:
- [theme.md](theme.md) - Theme tokens and appearance
- [about-screen.md](about-screen.md) - About notices and acknowledgements
- [settings-window.md](settings-window.md) - Settings page toolbar tab glyphs
