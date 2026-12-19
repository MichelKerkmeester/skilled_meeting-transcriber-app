---
title: "Theme and appearance"
description: "MuesliTheme holds the colors, fonts and spacing the screens draw from: one achromatic Dark palette, a neutral Mist accent and Inter, all taken from the Raycast Style Reference."
trigger_phrases:
  - "theme and appearance"
  - "dark only"
  - "raycast style"
  - "neutral accent"
  - "inter font"
  - "dark mode"
version: 1.1.0.0
---

# Theme and appearance

## 1. OVERVIEW

MuesliTheme holds the colors, fonts and spacing that the screens draw from, in one Dark palette taken from the Raycast Style Reference. Controls are neutral: primary buttons are Mist with Iron labels, and selection, links and focus are white or gray. A switch that is on turns green, because on is a state. Color marks meaning only, such as recording, a status or a destructive action. Text is set in the bundled Inter.

A user meets it on every screen. The "Appearance" pane of the "Settings" screen has no theme choice and no accent choice.

---

## 2. HOW IT WORKS

`MuesliTheme` declares named roles instead of raw colors. Every background, surface, text, semantic and radius role is one fixed Dark value, taken from the Raycast Style Reference in `design-system/styles/raycast/`. The surfaces are Raycast's ladder tinted warm, from the window `#0B0908` and the page `#0F0D0B`, which the sidebar shares, to the selected row `#26221F`, and sheets, floating cards, panels and the floating composer paint the same steps; `design-system/styles/mapping.md` maps each token to its role and records the contrast.

`MuesliAccentPalette` derives `accent`, `onAccent`, `accentText` and the state shades once from Mist `#E6E6E6`, with Iron `#454647` labels; every switch draws through `MuesliSwitchStyle` (`.toggleStyle(.muesliSwitch)`), whose on track is `toggleAccent`, Success Green `#59D499`, while an off switch keeps its gray track. The Timeline statline uses its compact size. Coral `#FF6363` marks recording, live state and destructive actions, and amber, green and blue mark status only; `mapping.md` lists every color with its role. `AppFonts` registers the six bundled Inter faces with tabular figures, and `MuesliTheme` builds every text font from them. `applyAppThemeAppearance` sets `NSApp.appearance` to `MuesliTheme.appKitAppearanceName`, which is `.darkAqua`, so windows, panels, native controls and AppKit chrome stay dark whatever macOS draws.

The theme is split into three tiers: `MuesliPalette` holds the raw values, `MuesliTheme` names what each one means, and a component's own metrics enum holds its local sizes. A screen reads the semantic roles only, and a raw hex value is written once, in the palette. The semantic tier also names the pane title, the regular and compact control heights, a hairline and three icon sizes, all carrying the values the screens already draw.

`design-system/tokens/tokens.json` publishes these tokens for design tools in the W3C design tokens format, as the three Figma variable collections Primitives, Roles and Metrics at actual size. Swift stays the source, and `DesignTokenExportTests` fails when the file and the theme differ. `design-system/components.json` lists every shared component with its tier, its Swift type, the enum axes a designer sees as variant properties, its component folder page and its dedicated gallery, and `DesignSystemManifestTests` fails where the code or the docs drift from it or a shared view is missing from it.

The theme also carries the one search highlight background role `searchHighlight`, replacing the earlier private search match pair, the chart roles `chartGrid`, `chartAxisLabel`, `chartCrosshair`, `chartSeries` and the five-step sequential scale `chartSequential1` to `chartSequential5`, the warning notice roles `warningTintRest` and `warningBorder`, and the shared focus ring metrics `focusRingWidth` 2 and `focusRingGap` 2. `MuesliSearchHighlight` in `design-system/molecules/muesli-search-highlight.swift` is the one search highlight, with term extraction, merged ranges, explicit range and attributed content input, and `MuesliMatchCount` owns the only `1 match` and `N matches` wording. `design-system/DESIGN.md` is the canonical app style reference, reachable from the app root through `app/DESIGN.md`. Each component lives in one folder under `design-system/components/<name>/` with its README, relative symlinks to its real Swift source in a design-system tier folder and its dedicated gallery PNG, and the extended `DesignSystemCatalogTests` enforces the folders, links, image decode, headings and rejection fixtures.

A configuration that still holds `dark_mode`, `follow_system_appearance` or `ultra_dark_appearance` loads without error, keeps every other setting and is written back without those keys. A configuration that still names one of the removed accent presets under `recording_color_hex` loads the same way and is written back without that key.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `design-system/DESIGN.md` | Shared | Canonical app style reference: token tiers, type scale, spacing, radii, motion including the bklit chart motion values, component tiers, the shared search highlight and the review contract |
| `muesli-native/sources/muesli-native-app/design-system/molecules/muesli-search-highlight.swift` | Shared | MuesliSearchHighlight and MuesliSearchHighlightLogic: the one shared search highlight with plain query, explicit range and attributed content input |
| `muesli-native/sources/muesli-native-app/design-system/molecules/muesli-search-bar.swift` | Shared | MuesliMatchCount owns the one match count wording and the bare search field |
| `muesli-native/sources/muesli-native-app/design-system/tokens/muesli-palette.swift` | Shared | MuesliPalette holds the raw values: the warm surface ladder, the neutral grays, Mist, the join segment, the four status hues and the dark ink |
| `muesli-native/sources/muesli-native-app/design-system/tokens/muesli-theme.swift` | Shared | MuesliTheme names what each primitive means: the fixed Dark color, type, spacing, radius, control-height and icon roles, the neutral accent and the status colors; `appKitAppearanceName` is `.darkAqua` |
| `muesli-native/sources/muesli-native-app/muesli-page-layout.swift` | Shared | PageTitle, muesliPage and PageHeader draw the shared page column and its heading |
| `design-system/styles/mapping.md` | Shared | Maps each Raycast Style Reference token to its one Dark theme role and records the contrast |
| `design-system/tokens/tokens.json` | Shared | The theme's primitives, roles and metrics exported in the W3C design tokens format, laid out as Figma variable collections |
| `design-system/components.json` | Shared | The component manifest: every shared component with its tier, Swift type, variant axes, slots and documentation anchors |
| `muesli-native/sources/muesli-native-app/design-system/atoms/muesli-switch-style.swift` | Shared | line 19: MuesliSwitchStyle draws every switch, the native switch with a Success Green on track and a compact hand-drawn size for the Timeline statline |
| `muesli-native/sources/muesli-native-app/muesli-accent-palette.swift` | Shared | line 46: MuesliAccentPalette derives the accent fill, label, text and state shades from Mist |
| `muesli-native/sources/muesli-native-app/app-fonts.swift` | Shared | line 12: AppFonts registers the bundled Inter faces and turns on tabular figures |
| `muesli-native/sources/muesli-native-app/dashboard-root-view.swift` | Shared | line 114: DashboardContentLayout pins the sidebar column to its leading edge behind a hairline |
| `muesli-native/sources/muesli-native-app/muesli-controller.swift` | Handler | line 2446: applyAppThemeAppearance sets `NSApp.appearance` to `MuesliTheme.appKitAppearanceName` |
| `muesli-native/sources/muesli-native-app/settings-view.swift` | Handler | line 3277: settingsSection draws the "Appearance" pane with no theme or accent picker |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `muesli-native/tests/muesli-tests/muesli-color-roles-tests.swift` | Automated test | Checks the contrast of accent text and accent fills over the one Dark set of surfaces and tints |
| `muesli-native/tests/muesli-tests/muesli-mode-style-tests.swift` | Automated test | Checks every role against the one-column role map, the field edge and the 1.6 times spacing between text steps |
| `muesli-native/tests/muesli-tests/design-token-export-tests.swift` | Automated test | Builds the token file from the resolved theme, fails when the committed `tokens.json` differs and fails when a palette value or theme role is left out of the export |
| `muesli-native/tests/muesli-tests/design-system-manifest-tests.swift` | Automated test | Checks the manifest is well formed, and fails where a Swift type, enum axis or doc anchor differs from it or a shared view is missing from it |
| `muesli-native/tests/muesli-tests/design-system-catalog-tests.swift` | Automated test | Checks every component folder, its five headings, relative symlinks, image decode, embedded gallery and source links, actual tier classification and the rejection fixtures |
| `muesli-native/tests/muesli-tests/muesli-search-highlight-tests.swift` | Automated test | Pins the search highlight foreground, medium weight, background role, matching rules, explicit ranges, attributed content preservation, route parity and match count wording |
| `muesli-native/tests/muesli-tests/muesli-dark-only-appearance-tests.swift` | Automated test | Checks that an old config loads as Dark with its other settings and that no setting, picker or voice choice offers another appearance |
| `muesli-native/tests/muesli-tests/muesli-neutral-accent-tests.swift` | Automated test | Checks that a config naming an old accent preset loads and saves without it, that no accent setting exists, that the accent roles are gray, that a switch that is on takes Success Green with readable tracks and knobs, and that every switch in the sources goes through `MuesliSwitchStyle` |
| `muesli-native/tests/muesli-tests/muesli-typography-tests.swift` | Automated test | Checks that every weight resolves to a bundled Inter face and that digits keep one width |

---

## 4. SOURCE METADATA

- Group: App shell
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `app-shell/theme.md`
- Origin: fork-changed (mode-style-references)

Related references:
- [settings-window.md](settings-window.md) - The screen that holds the Appearance pane
- [menu-bar-icon.md](menu-bar-icon.md) - The icon setting in the Appearance section
