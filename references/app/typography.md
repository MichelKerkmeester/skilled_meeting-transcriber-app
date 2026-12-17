---
title: "Skilled Transcriber Typography"
description: "The bundled Inter faces, the MuesliTheme type roles and page-layout tokens, Settings hierarchy, copy rules and intentional typography exceptions."
trigger_phrases:
  - "typography"
  - "Skilled Transcriber font"
  - "inter type scale"
  - "MuesliTheme font roles"
  - "settings typography"
importance_tier: normal
contextType: implementation
version: 1.0.0.0
---

# Skilled Transcriber Typography

Open this when a UI task changes text, a page header or a Settings row, or when a session must state which typeface and role the app follows.

---

## 1. OVERVIEW

### Purpose

Points at the one app-side type contract and records how SwiftUI and AppKit share the bundled Inter faces across tokens, page layout and Settings.

### When to Use

- Choosing a font role or size for new SwiftUI or AppKit text.
- Checking a Settings heading, label, helper or error size.
- Answering whether a font name may appear at a call site or whether a face is bundled.

### Core Principle

Use bundled Inter through the shared theme tokens and `AppFonts`; do not add custom font names at call sites or bypass the role scale.

### Boundaries

- **In scope:** application typography, the role scale, Settings hierarchy and page layout components.
- **Out of scope:** the app's visual rules and longer design notes, which [`AGENTS.md`](../../app/AGENTS.md) and [`design-system/README.md`](../../app/design-system/README.md) own.

### Key Sources

- [`AGENTS.md`](../../app/AGENTS.md): the binding typography and branding rules.
- [`mapping.md`](../../app/design-system/styles/mapping.md): the type hierarchy applied to the Raycast reference.
- [`muesli-theme.swift`](../../app/muesli-native/sources/muesli-native-app/design-system/tokens/muesli-theme.swift) and [`muesli-palette.swift`](../../app/muesli-native/sources/muesli-native-app/design-system/tokens/muesli-palette.swift): the semantic and primitive token tiers.
- [`muesli-page-layout.swift`](../../app/muesli-native/sources/muesli-native-app/muesli-page-layout.swift): `PageTitle`, `PageHeader` and `muesliPage`.
- [`app-fonts.swift`](../../app/muesli-native/sources/muesli-native-app/app-fonts.swift) and [`resources/fonts/README.md`](../../app/muesli-native/sources/muesli-native-app/resources/fonts/README.md): bundled faces, checksums and loading.

Taken from `app/docs/typography.md` on 2026-12-04.

---

## 2. TYPEFACE AND TOKEN TIERS

Skilled Transcriber uses **Inter** for app-owned text, the typeface of the Raycast Style Reference the app follows (`design-system/styles/raycast/DESIGN.md`). The six static faces are bundled from the Inter 4.1 release: Regular, Medium, SemiBold and Bold upright, Italic, and Bold Italic. `AppFonts` turns on tabular figures so counters keep their width. The website's Newsreader editorial headings are a marketing treatment, not the native application's heading family.

The theme is split into two tiers under `muesli-native/sources/muesli-native-app/design-system/tokens/`:

- **Primitive tier:** `MuesliPalette` holds the raw hex values, such as the warm backgrounds, text inks, Mist accent and semantic colors.
- **Semantic tier:** `MuesliTheme` maps those values to semantic roles and to typography and layout lengths. It holds the type roles, `MuesliMetrics` (`live` follows window zoom, `fixed` is unzoomed), page widths and insets, control lengths (`controlHeight`, `compactControlHeight`), `hairline`, icon sizes (`iconSmall`, `iconMedium`, `iconLarge`) and the `paneTitle` role.

Shared page chrome lives in [`muesli-page-layout.swift`](../../app/muesli-native/sources/muesli-native-app/muesli-page-layout.swift): `PageTitle` draws the page title in the `title1` role with the primary ink and header trait, `PageHeader` pairs it with an optional subtitle and trailing actions, and the `muesliPage(wide:)` modifier applies the shared page width and insets.

---

## 3. SHARED ROLES

| Role | Native points | Weight |
| --- | ---: | --- |
| Page title (`title1`) | 24 | Medium |
| Section title (`title2`) | 20 | Medium |
| Subsection title (`title3`) | 18 | Medium |
| Headline | 14 | Semibold |
| Reading text | 16 | Regular |
| Body | 14 | Regular |
| Control and callout | 13 | Regular |
| Caption | 12 | Regular or Medium |
| Pane title (`paneTitle`) | 15 | Semibold |
| Section heading (`sectionHeading`) | 11 | Semibold |
| Compact metadata (`metadata`) | 11 | Medium |

Use `MuesliTheme` roles for new SwiftUI text. `MuesliTheme.font(size:weight:)` serves existing compact layouts and display statistics that need an explicit size. Rounded text uses the same brand family. Do not add custom font names at call sites. Keep paragraph leading and truncation intentional; changing the family does not justify changing the available content width.

`AppFonts.font(size:weight:)` is the AppKit counterpart. Labels, attributed text, text editors and measurement must use the same font. In particular, the Ask Meetings composer and recording previews must measure the face they draw.

`AIElementsTheme.textFont` injects host typography into chat labels, source cards, tables, tool status, reasoning summaries and Markdown headings. The reusable package keeps system-font defaults and contains no app font resources.

---

## 4. SETTINGS HIERARCHY AND COPY

Settings and Models use `SettingsSectionHeading` (11 pt semibold, secondary) for compact group headings. Settings labels are 14 pt regular, control values 13 pt, helpers 12 pt regular in cards and 11 pt in the Settings form, and statuses or errors 12 pt medium. Reserve `MuesliTheme.metadata()` (11 pt medium) for badges and keyboard hints, not instructions or errors. Page titles are 24 pt medium: the Raycast reference sets headings at 400 to 600, lets size do the work and never shouts with 700.

`SettingsRow` aligns controls with the label's first line. Compact switches use intrinsic width; menus and fields use a bounded 275 pt column and stack below their labels when the Settings content is narrower than 540 pt. A single page-level breakpoint supplies the layout environment. Row helpers and section notes share the label edge, without extra horizontal insets or negative spacing.

A setting does not require a subtitle. Keep a short explanation only when it clarifies a choice, consequence or prerequisite. Keep privacy, executable behaviour and recovery guidance visible; optional setup instructions can use a disclosure. Let meaningful text wrap instead of truncating it to meet a line count. Use previews to explain formatting rather than repeating the controls.

The Settings section selector uses segmented tabs when they fit and a labeled menu in narrow windows, so navigation cannot force the whole page wider.

---

## 5. BRAND SPELLING AND IDENTIFIERS

Use **Skilled Transcriber** as the visible product name and **Transcriber** as its short label in user-facing copy, accessibility labels, exports and app display names. Keep bundle filenames, executable names, bundle IDs (`com.muesli.app`), support directories (`Muesli`), model repository IDs (`Muesli-HQ/...`), keychain identities (`com.muesli.credentials.*`) and diagnostic domains stable; those are compatibility identifiers. The packager sets the display name separately from the existing support directory.

---

## 6. INTENTIONAL EXCEPTIONS

- SF Symbols retain system font sizing and weight; custom font metrics must not change symbol rendering.
- Code, paths, key chords and existing monospaced time and counter fields retain a monospaced font. Tabular statistics retain `monospacedDigit()`.
- macOS-owned menu chrome, alerts, file panels and permission dialogs use native system typography. The app's own accessory labels use the brand font.
- Portable HTML and PDF exports and browser authentication callbacks retain their existing document fonts; this contract targets the application surfaces.
- Unsupported scripts and emoji use CoreText's system fallback cascade. Do not replace missing characters or force a Latin-only fallback.

---

## 7. LOADING AND PERFORMANCE

Six static faces (under 1 MB total), including genuine italic and bold italic, ship in the app target's `resources/fonts` SwiftPM bundle. Retired Inter assets are no longer copied into the application. Registration is lazy, thread-safe through static initialization, and occurs once per process. AppKit font instances use a bounded cache of 128 entries. No runtime downloads or font conversion are required. Missing individual font faces are logged and fall back to system fonts. The SwiftPM resource bundle itself is required, as it is for the app's other assets.

See the bundled font README and OFL licence for source checksums and generation. The generator is a maintenance tool, not a build dependency. Verify packaged resources, not just locally installed fonts.

`MuesliTypographyTests` checks real bundled weights, AppKit bold and italic conversion, and multilingual glyph fallback. It is registered in the native CI shard list (`app/scripts/run_ci_test_shard.sh`). AIElementsSwift's standalone tests validate the reusable presentation package.

For changes, inspect a dev lane at normal and narrow window widths in the one Dark appearance. Check settings, models, onboarding, sidebar, meeting notes, chat and floating or notch labels for truncation or clipped descenders. Exercise pointer focus, multiline paste, selection, undo and navigation in native editors; font unit tests do not establish these interactions. Preserve the lane's existing data.

---

## 8. RELATED RESOURCES

- [`meeting-chat-architecture.md`](./meeting-chat-architecture.md): Chat presentation and the composer.
- [`meeting-screen-recording.md`](./meeting-screen-recording.md): the meeting media and recording controls.
- [`../../ROUTER.md`](../../ROUTER.md): how this app reference is routed.
- [`../../app/AGENTS.md`](../../app/AGENTS.md): the binding app rules this reference points at.
