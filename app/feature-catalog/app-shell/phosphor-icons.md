---
title: "Phosphor icons"
description: "Every changeable glyph in the app is a generated Phosphor SwiftUI vector: Bold for line glyphs, Fill for state glyphs, Regular for display sizes of 24 points and up, with composed badges for the twelve weak matches and a read-time translation for stored SF Symbol names."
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

Skilled Transcriber draws its UI glyphs as Phosphor Icons (the pinned `@phosphor-icons/core` 2.1.1 subset) in the form of generated SwiftUI vectors inside `ai-elements-swift`. There are 200 names in three weights: Bold is the default line weight, Fill marks a state glyph and Regular is kept for display sizes of 24 points and up. Each icon frame is 1.2 times the SF point size it replaces.

A person meets the icons in every menu, list row, toolbar, sidebar row, meeting page, chat surface, settings form, floating indicator and About notice. A stored SF Symbol name in a meeting template, chat skill or the `menu_bar_icon` setting is translated on read and never rewritten. Custom marks that stay custom are Vidshot, Time Turner and Quill. System-owned art stays on the system: the app icon, status bar mark and Cotypist template, App Shortcuts symbols, `apple.logo`, other apps' icons, brand logos and native controls.

---

## 2. HOW IT WORKS

`app/ai-elements-swift/scripts/generate_icons.py` reads the checked-in SVGs under `upstream/phosphor/{bold,fill,regular}` and writes `sources/ai-elements-swift/ai-icon.swift`. The generator expands SVG arcs and smooth cubic and quadratic segments into SwiftUI `Path` operations and fails on an unsupported element, view box or command. The generated file declares `AIIconName` (200 cases), `AIIconWeight` (`bold`, `fill`, `regular`), `AIIconBadge` (twelve composed badges), `AIIcon`, `AIIconShape`, `AIIconBadgedShape` and `AIIconBadgeLayout`, the one badge geometry both the SwiftUI view and the AppKit image draw. `upstream/phosphor/manifest.json` records the package, version and SHA-256 of the 600 files. `AIIconImage` in `ai-icon-image.swift` draws a cached template `NSImage` for AppKit surfaces.

The app reads the four semantic glyph roles from `MuesliTheme`: `glyphSmall` 14, `glyphMedium` 16, `glyphLarge` 20 and `glyphDisplay` 32, all through `rem`, plus the fixed weights `glyphWeightLine` (Bold), `glyphWeightState` (Fill) and `glyphWeightDisplay` (Regular). `MuesliIcon` wraps `AIIcon` with a `MuesliGlyphWeight` axis (`line`, `state`, `display`) and a `MuesliIconBadge` axis (`none` plus twelve badges). `MuesliStoredIcon` translates a stored SF Symbol name through `MuesliGlyphTranslation` (255 names, built from the icon mapping by `scripts/generate_translation.py`). A name with no counterpart falls back to the system symbol. A weak match composes the nearest glyph with a small badge at its lower trailing corner: for example `mic.badge.plus` draws a microphone with a plus, `waveform.badge.exclamationmark` a waveform with a warning, and `folder.badge.gearshape` a folder with a gear. A clear gap about one Bold stroke wide is cut out of the main glyph around the badge's convex outline, so the two marks never touch. A glyph is hidden from VoiceOver unless it carries meaning on its own: then it passes `label` and is read as one image, because a label chained after a hidden glyph is never read. `MuesliGlyphImage` is the AppKit-template helper for literal and stored names, and returns a described copy when a caller passes `accessibilityDescription`, so the shared cached image never changes, and `MenuBarIconRenderer` keeps its menu bar choices as 18 point template images.

The shared renderers route symbol strings through the translator: `MuesliActionRow` (`MuesliAction.symbol`), `MuesliEmptyState(symbol:)` at the 32 point display weight, `MuesliTheme.menuLabelSymbol` (inked in the colour role of its label, secondary text by default and `onAccent` on an accent split button, because the menu button draws the image with its own ink and ignores the label's foreground style), the sidebar row helpers, `MuesliBadge` and `MuesliListRow`. The legacy `iconSmall`, `iconMedium` and `iconLarge` tokens are retired. `UIPolishConventionTests` fails on a new `Image(systemName:)` or `NSImage(systemSymbolName:)` outside the allowlist (App Shortcuts, `apple.logo` and the translator fallback). A second rule fails on an `.accessibilityLabel` chained after a glyph, which would never be read. Lucide artwork, its licence file and its notices were removed in the same change.

The licence is MIT, `Copyright (c) 2023 Phosphor Icons`, read from the pinned package. The verbatim text ships at `app/muesli-native/sources/muesli-native-app/resources/licenses/Phosphor-Icons-MIT.txt` and `app/ai-elements-swift/licenses/Phosphor-Icons-MIT.txt`, with entries in `about-acknowledgements.swift`, `THIRD-PARTY-NOTICES` and both `NOTICE` files.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `ai-elements-swift/sources/ai-elements-swift/ai-icon.swift` | Generated | line 6: AIIconName lists the 200 generated Phosphor cases |
| `ai-elements-swift/sources/ai-elements-swift/ai-icon.swift` | Generated | line 211: AIIconWeight names the Bold, Fill and Regular weights |
| `ai-elements-swift/sources/ai-elements-swift/ai-icon.swift` | Generated | line 219: AIIconBadge names the twelve composed corner badges |
| `ai-elements-swift/sources/ai-elements-swift/ai-icon.swift` | Generated | line 255: AIIcon draws a Phosphor glyph with a weight and an optional badge |
| `ai-elements-swift/sources/ai-elements-swift/ai-icon.swift` | Generated | line 377: AIIconShape fills the generated 256 unit path for each name and weight |
| `ai-elements-swift/sources/ai-elements-swift/ai-icon-image.swift` | Shared | line 11: AIIconImage caches a template NSImage of a Phosphor glyph for AppKit |
| `ai-elements-swift/scripts/generate_icons.py` | Script | line 175: artwork converts one Phosphor SVG path to SwiftUI path calls |
| `ai-elements-swift/scripts/generate_icons.py` | Script | line 198: main writes ai-icon.swift from the pinned upstream subset |
| `muesli-native/sources/muesli-native-app/muesli-icon.swift` | Shared | line 11: MuesliGlyphWeight names the line, state and display weights |
| `muesli-native/sources/muesli-native-app/muesli-icon.swift` | Shared | line 26: MuesliIconBadge names none plus the twelve composed badges |
| `muesli-native/sources/muesli-native-app/muesli-icon.swift` | Shared | line 65: MuesliIcon draws a literal Phosphor glyph at a glyph token size |
| `muesli-native/sources/muesli-native-app/muesli-icon.swift` | Shared | line 109: MuesliStoredIcon translates a stored SF name on read with an SF fallback |
| `muesli-native/sources/muesli-native-app/muesli-icon.swift` | Shared | line 142: MuesliGlyphImage returns a template NSImage for literal and stored names |
| `muesli-native/sources/muesli-native-app/muesli-glyph-translation.swift` | Shared | line 9: MuesliGlyphDescriptor holds the translated name, weight and badge |
| `muesli-native/sources/muesli-native-app/muesli-glyph-translation.swift` | Shared | line 25: MuesliGlyphTranslation maps 255 SF names to their Phosphor descriptors |
| `muesli-native/sources/muesli-native-app/design-system/tokens/muesli-theme.swift` | Shared | line 120: glyphSmall starts the four Phosphor glyph size roles |
| `muesli-native/sources/muesli-native-app/design-system/tokens/muesli-theme.swift` | Shared | line 126: glyphWeightLine starts the three fixed glyph weights |
| `muesli-native/sources/muesli-native-app/muesli-empty-state.swift` | Shared | line 8: MuesliEmptyState draws its symbol at the display glyph through the translator |
| `muesli-native/sources/muesli-native-app/muesli-list-components.swift` | Shared | line 1007: MuesliActionRow routes MuesliAction.symbol through MuesliStoredIcon |
| `muesli-native/sources/muesli-native-app/menu-bar-icon-renderer.swift` | Shared | line 9: MenuBarIconRenderer.make translates the stored menu bar choice to an 18 point template |
| `muesli-native/sources/muesli-native-app/about-acknowledgements.swift` | Shared | line 268: AboutAcknowledgement lists Phosphor Icons with its MIT notice |
| `muesli-native/sources/muesli-native-app/sidebar-view.swift` | Handler | line 211: the sidebar row helper draws MuesliStoredIcon for its icon string |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `muesli-native/tests/muesli-tests/phosphor-icon-tests.swift` | Automated test | Checks the glyph tokens, the 255-row translation table, the 17 composed badges, the weight rules, the menu bar choices, the 200 generated cases and the pinned manifest |
| `muesli-native/tests/muesli-tests/ui-polish-convention-tests.swift` | Automated test | Bans a new Image(systemName:) or NSImage(systemSymbolName:) outside App Shortcuts, apple.logo and the translator fallback |
| `ai-elements-swift/tests/ai-elements-swift-tests/icon-geometry-tests.swift` | Automated test | Checks geometry of every name in each weight, badge bounds, the manifest hashes and that every Phosphor name resolves |
| `muesli-native/tests/muesli-tests/about-acknowledgements-tests.swift` | Automated test | Checks the Phosphor notice path and the third-party notice parity |
| `muesli-native/tests/muesli-tests/design-token-export-tests.swift` | Automated test | Checks the glyph size tokens in the design token export |

---

## 4. SOURCE METADATA

- Group: App shell
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `app-shell/phosphor-icons.md`
- Origin: fork-added (phosphor-icons)

Related references:
- [theme.md](theme.md) - Theme tokens and appearance
- [about-screen.md](about-screen.md) - About notices and acknowledgements
- [settings-window.md](settings-window.md) - Settings window toolbar tab glyphs
