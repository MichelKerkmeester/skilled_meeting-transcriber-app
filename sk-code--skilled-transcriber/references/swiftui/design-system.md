---
title: "Skilled Transcriber Design System"
description: "The app chrome Dark appearance, separate overlay artwork themes, TranscriberTheme semantic tokens, rem zoom tokens and restrained depth rules."
trigger_phrases:
  - "skilled transcriber design system"
  - "TranscriberTheme tokens"
  - "rem zoom tokens"
  - "dark only theme rules"
importance_tier: important
contextType: implementation
version: 1.0.0.0
---

# Skilled Transcriber Design System

Open this before choosing a colour, radius, depth or type style in the app, and read the canonical style reference `app/design-system/DESIGN.md` first as `app/DESIGN.md` requires before changing a design token. The visual reference is `app/design-system/README.md` and `app/design-system/styles/mapping.md`.

---

## 1. OVERVIEW

### Purpose

State the engineering rules behind the app chrome Dark appearance and the separate artwork themes. New and revised UI reads the shared semantic roles, scales with the zoom tokens and stays in step with the theme ratchet.

### When to Use

- Adding or revising a SwiftUI or AppKit view, window or panel.
- Choosing a colour, radius, font, spacing value or depth treatment.
- Changing a `TranscriberTheme` value or a `design-system/styles/mapping.md` role.

### Source

Distilled from `app/AGENTS.md` before the app contract became a pointer, plus the `app/design-system/README.md` sections 'Style reference', 'Token tiers', 'Current visual language' and 'Fluid page lengths' and the `app/design-system/styles/mapping.md` sections 'Role map' and 'Raycast rule ledger'.

---

## 2. APP CHROME APPEARANCE AND ARTWORK THEMES

- App chrome has one appearance, Dark. Never add a light, system or alternate chrome theme branch, an appearance setting for app chrome or a `colorScheme` check that picks chrome colours.
- App chrome uses the shared semantic colours of `TranscriberTheme`, which are fixed. App chrome windows and panels take `TranscriberTheme.appKitAppearanceName`.
- The app chrome theme has three tiers: `TranscriberPalette` holds raw values, `TranscriberTheme` names what each one means, and a component's own `Tokens` or `Metrics` enum holds local sizes. An app chrome screen reads the semantic roles only.
- `Appearance > Themes` selects dark-only `OverlayThemeCatalog` designed and minimal presets and custom themes for meeting overlay artwork and thumbnails. That artwork resolves `ThemeStyle` colours through `OverlayTheme.artwork`. App chrome keeps its Dark Mist/Iron appearance and `TranscriberTheme` roles. Do not add a light chrome theme or a `colorScheme` chrome colour branch.
- App chrome raw hex colour declarations of the form `xxxHex = 0x...` live only in `TranscriberPalette` at `app/native/sources/native-app/design-system/tokens/palette.swift`, which is all `rg -n 'Hex = 0x' app/native/sources/native-app` can show. Inline raw hex colours in the `0x...` form also live outside the palette, in forms that pattern does not match: `app/native/sources/native-app/floating-indicator-controller.swift` (the floating indicator and its notices) and `app/native/sources/native-app/accent-palette.swift` (the accent derivation).
- App chrome dark follows the Raycast Style Reference in `app/design-system/styles/raycast/`. Read `app/design-system/styles/mapping.md` before choosing a colour, radius or depth.
- A new app chrome role takes its value from Raycast. A changed app chrome value changes `app/design-system/styles/mapping.md` in the same commit, because `TranscriberModeStyleTests` fails when the theme and the map differ.
- The app chrome accent is Raycast's neutral Mist with Iron labels. App chrome has no accent presets. Every app chrome switch uses `TranscriberSwitchStyle`: `.toggleStyle(.transcriberSwitch)` for a form switch (36 by 20) and `.toggleStyle(.transcriberCompactSwitch)` for the compact Privacy switch of a stats line (26 by 15), whose on track is `TranscriberTheme.toggleAccent` (Success Green). App chrome filled buttons use `onAccent`.
- Never give a plain app chrome control a hue. Colour marks meaning only: recording, status, destructive, agent activity or a category tag. Coral `#FF6363` marks live state and destructive actions, never a plain action, link or selection.

---

## 3. TYPOGRAPHY AND ZOOM

- Use bundled Inter through `TranscriberTheme` for SwiftUI text and `AppFonts` for AppKit, including onboarding, settings, chat and auxiliary windows. New glyphs are Phosphor vectors drawn through `TranscriberIcon` in the `glyphMicro` to `glyphDisplay` size roles and the fixed `glyphWeightLine`, `glyphWeightState` and `glyphWeightDisplay` weight roles. System-owned art (the app icon, the status bar mark, brand logos, native controls) stays system-owned, and stored SF symbol names are translated on read. Keep code in a system monospaced font.
- Reuse font registration and caches. Do not load or register fonts per view render.
- Use the shared type hierarchy on the Raycast scale: page title 24 medium, section titles 20 or 18 medium, pane title 15 semibold, headline 14 semibold, reading 16, body and row labels 14, callout 13, helper text 12, metadata 11. Settings group headings use 12 semibold (`captionSemibold`). The type scale tops out at semibold and no new role goes heavier. A SwiftUI `.bold` request draws at semibold through `TranscriberTheme.nsWeight`. The heavier text the code already sets stays as named exceptions: the floating-indicator labels in `app/native/sources/native-app/floating-indicator-controller.swift`, the bold runs that read `AppFonts.bold` in `app/native/sources/native-app/meeting-chat-view.swift` and `app/native/sources/native-app/meeting-detail-chrome.swift` (the meeting chat and the meeting detail chrome, with `AppFonts.bold` itself defined in `app/native/sources/native-app/app-fonts.swift`), the notes editor bold spans in `app/native/sources/native-app/notes-block-editor.swift` and the exporter h1 and h2 fonts in `app/native/sources/native-app/meeting-exporter.swift`.
- Do not shrink instructions or warnings into metadata to make them fit.
- No length is a free number. Every length is a theme token, a step of the size ladder, a fluid page length or a named constant of its component. Only border widths, hairlines of one point or less and corner radii stay plain numbers. The convention ratchet counts freeRem, freeFont and barePoints per file against `app/native/tests/transcriber-tests/design-system-baseline.tsv`, and a count may fall but never rise.
- The size ladder steps are `TranscriberControlSize` compact 22, regular 28 and large 36, `TranscriberRowHeight` sidebar 28, menu 32, list 36 and twoLine 44, `TranscriberAvatarSize` chip 18, row 22, face 24 and card 36, the glyph roles `glyphMicro` 10 to `glyphDisplay` 32 and `spacing2` to `spacing32`.
- Every rem length is the operator's zoom step times the main window's width scale under `TranscriberFluidScale` in `app/native/sources/native-app/zoom.swift`: 0.90 at 1000 points and narrower, 1.00 from 1440 to 1920, 1.12 at 5120 and wider, straight lines between, in 0.02 steps with 8 points of hysteresis. The width alone never takes text under the 11-point floor. Surfaces at actual size (the notch, the floating notices, the menu bar, the share card) do not follow, and native controls keep fixed sizes and step with the operator's zoom alone. Page lengths come from the `TranscriberFluidLength` roles (`pageGutter`, `cardGap`, `columnGap`, `sideColumn`, `sidePanel`) with `transcriberPageContainer()` and `transcriberPageGutter()` in `app/native/sources/native-app/design-system/tokens/fluid.swift`. A fluid result is already scaled, so never scale it again.
- During a live resize, track every width report in `trackedScale` but hold publication. `liveResizeEnded` publishes the tracked scale once when the drag ends if it changed.
- Apply `.keepsPlaceThroughZoom()` to the row stack inside a vertical scroll view so `TranscriberZoomScrollKeeperView` preserves its place while rows remeasure. Zoom preserves drafts, scroll offsets, open sheets, focus, IME composition and undo without rebuilding view identity. Current Meetings and Dictionary lists use the modifier.
- Use `TranscriberTheme.font(size:)` and semantic typography helpers. Use `TranscriberTheme.textSize(_:)` for a hand-built font, `TranscriberTheme.textStyle(_:)` for a system text style and `TranscriberTheme.controlSize(_:)` for a native control.
- Use `TranscriberTheme.fixed` where an exported image must not change with the zoom.
- Keep copy concise. Omit subtitles that repeat a label. Keep necessary consequences, prerequisites and privacy disclosures. Put optional setup detail in disclosure rows.
- Use `SettingsRow`, `SettingsSectionHeading` and `SettingsNote`. Align control columns and stack them at narrow widths.

---

## 4. SHAPE, DEPTH AND MOTION

- Favour restrained tactile depth: layered surfaces, subtle borders, rounded controls and clear selection states. Avoid ornamental blur, gradients, shadows or animation that adds rendering cost or impairs legibility.
- A documented exception sits outside this rule: inside `TranscriberTheme.ArtworkTokens`, glass, glow and the blurred desktop behind the full-screen notice live only in the ported overlay artwork (`app/native/sources/native-app/design-system/tokens/theme.swift` and `app/native/sources/native-app/overlay-artwork/`).
- Outside the artwork tokens, the live floating meeting transcript panel fills `.ultraThinMaterial` over `TranscriberTheme.backgroundRaised.opacity(0.94)` when it is not under the notch, in `app/native/sources/native-app/floating-meeting-transcript-panel.swift`. The meeting chat citation popover keeps the system popover material (`app/native/sources/native-app/meeting-chat-view.swift`). The production floating indicator pill uses an `NSVisualEffectView` with `.hudWindow` material, `.behindWindow` blending and a forced dark appearance in `app/native/sources/native-app/floating-indicator-controller.swift`. `setupGlassLayer` creates it, `applyGlassState` reveals it outside the recording state and the loading presentation also reveals it.
- The limited native glass prototype `TranscriberFloatingGlassButtonStyle` in `app/native/sources/native-app/design-system/atoms/floating-glass-button-style.swift` has no caller in the app sources. The sidebar collapse button `SidebarToggleButton` draws `SidebarRowButtonStyle` in `app/native/sources/native-app/design-system/organisms/sidebar-view.swift`. Test renders under `app/native/tests/transcriber-tests/` reference the glass style in `design-system-atom-tests.swift`, `foundation-state-shots.swift` and `screenshot-reference-render-tests.swift`. Keep the prohibition on new ornamental blur outside these named exceptions.
- Shapes follow the Raycast size ladder: key cap 4, button and chip 6 (`cornerSmall`), field and row 8 (`cornerMedium`), panel 12, card 16 (`cornerLarge`). Badges use 6 (`cornerSmall`).
- Edges are hairlines (`surfaceBorder`, white at 0.19, `#3D3B39` over the page), not shadows.
- Preserve native focus, hit testing, selection, IME and undo. Honour Reduce Motion.
- Motion values live in `TranscriberMotion` (`app/native/sources/native-app/design-system/tokens/motion.swift`). Honour Reduce Motion through `TranscriberMotion.animation(_:reduceMotion:)`, which returns nil and keeps the instant state change.
- Verify normal and narrow windows. Native text inserted by presets, dictation or restoration uses the same adaptive typography as typed text. Plain text-storage replacement must not drop font or colour attributes.

---

## 5. BRAND, SETTINGS ORDER AND CHECKS

- User-facing branding is `Skilled Transcriber`, short label `Transcriber`. Never rename bundle identifiers, executable names, Application Support directories, database paths or keychain identities as part of copy cleanup.
- Settings order is General, Dictation, Meetings, Appearance, Experimental, Models, Shortcuts, About. iCloud Sync belongs in General. Computer Use, Quill and Cotypist belong in Experimental. The meeting-chat sidebar destination is Chat.
- `TranscriberModeStyleTests` reads the role map in `app/design-system/styles/mapping.md` and fails on drift. Change the role map and the theme in the same commit.
- App chrome uses design-system tokens only. Never hardcode app chrome colours or sizes outside the token tiers.
