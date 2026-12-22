---
title: "Skilled Transcriber Design System"
description: "The app's one Dark appearance: TranscriberTheme semantic tokens, rem zoom tokens, Inter typography, the restrained Raycast depth rules and the theme ratchet."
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

Open this before choosing a colour, radius, depth or type style in the app. The visual reference is `app/design-system/README.md` and `app/design-system/styles/mapping.md`.

---

## 1. OVERVIEW

### Purpose

State the engineering rules behind the app's one Dark appearance so new and revised UI reads the shared semantic roles, scales with the zoom tokens and stays in step with the theme ratchet.

### When to Use

- Adding or revising a SwiftUI or AppKit view, window or panel.
- Choosing a colour, radius, font, spacing value or depth treatment.
- Changing a `TranscriberTheme` value or a `design-system/styles/mapping.md` role.

### Source

Distilled from `app/AGENTS.md` lines 145-198 before the app contract became a pointer, plus `app/design-system/README.md` lines 34-110 and 154-169 and `app/design-system/styles/mapping.md` lines 20-54 and 295-322.

---

## 2. ONE APPEARANCE AND THEME TIERS

- The app has one appearance, Dark. Never add a light, system or alternate theme branch, an appearance setting or a `colorScheme` check that picks colours.
- Use the shared semantic colours of `TranscriberTheme`, which are fixed. Windows and panels take `TranscriberTheme.appKitAppearanceName`.
- The theme has three tiers: `TranscriberPalette` holds raw values, `TranscriberTheme` names what each one means, and a component's own `Tokens` or `Metrics` enum holds local sizes. A screen reads the semantic roles only.
- A raw hex value lives once, in `TranscriberPalette`. `rg -n 'Hex = 0x' sources/native-app` names only that file.
- Dark follows the Raycast Style Reference in `app/design-system/styles/raycast/`. Read `app/design-system/styles/mapping.md` before choosing a colour, radius or depth.
- A new role takes its value from Raycast. A changed value changes `app/design-system/styles/mapping.md` in the same commit, because `TranscriberModeStyleTests` fails when the theme and the map differ.
- The accent is Raycast's neutral Mist with Iron labels. There are no accent presets. Every switch uses `.toggleStyle(.transcriberSwitch)` (`TranscriberSwitchStyle`), whose on track is `TranscriberTheme.toggleAccent` (Success Green). Filled buttons use `onAccent`.
- Never give a plain control a hue. Colour marks meaning only: recording, status, destructive, agent activity or a category tag. Coral `#FF6363` marks live state and destructive actions, never a plain action, link or selection.

---

## 3. TYPOGRAPHY AND ZOOM

- Use bundled Inter through `TranscriberTheme` for SwiftUI text and `AppFonts` for AppKit, including onboarding, settings, chat and auxiliary windows. Keep SF Symbols in the system symbol font and code in a system monospaced font.
- Reuse font registration and caches. Do not load or register fonts per view render.
- Use the shared type hierarchy on the Raycast scale: page title 24 medium, section titles 20 or 18 medium, headline 14 semibold, reading 16, body and row labels 14, callout 13, helper text 12, metadata 11. Settings group headings use 11 semibold. Never set text heavier than semibold.
- Do not shrink instructions or warnings into metadata to make them fit.
- Use `TranscriberTheme.font(size:)` and semantic typography helpers. Wrap any other point literal of a main-window view in `rem(_:)`, the zoom token. Use `TranscriberTheme.textStyle(_:)` for a system text style and `TranscriberTheme.controlSize(_:)` for a native control.
- Use `TranscriberTheme.fixed` where an exported image must not change with the zoom.
- Keep copy concise. Omit subtitles that repeat a label. Keep necessary consequences, prerequisites and privacy disclosures. Put optional setup detail in disclosure rows.
- Use `SettingsRow`, `SettingsSectionHeading` and `SettingsNote`. Align control columns and stack them at narrow widths.

---

## 4. SHAPE, DEPTH AND MOTION

- Favour restrained tactile depth: layered surfaces, subtle borders, rounded controls and clear selection states. Avoid ornamental blur, gradients, shadows or animation that adds rendering cost or impairs legibility.
- Shapes follow Raycast: buttons and fields 8 (`cornerMedium`), badges 6 (`cornerSmall`), cards 16 (`cornerLarge`).
- Edges are hairlines (`surfaceBorder`, white at 0.19, `#3D3B39` over the page), not shadows.
- Preserve native focus, hit testing, selection, IME and undo. Honour Reduce Motion.
- Verify normal and narrow windows. Native text inserted by presets, dictation or restoration uses the same adaptive typography as typed text. Plain text-storage replacement must not drop font or colour attributes.

---

## 5. BRAND, SETTINGS ORDER AND CHECKS

- User-facing branding is `Skilled Transcriber`, short label `Transcriber`. Never rename bundle identifiers, executable names, Application Support directories, database paths or keychain identities as part of copy cleanup.
- Settings order is General, Dictations, Meetings, Appearance, Experimental. iCloud Sync belongs in General. Computer Use, Quill and Cotypist belong in Experimental. The meeting-chat sidebar destination is Chat.
- `TranscriberModeStyleTests` reads the role map in `app/design-system/styles/mapping.md` and fails on drift. Change the role map and the theme in the same commit.
- Use design-system tokens only. Never hardcode colours or sizes outside the token tiers.
