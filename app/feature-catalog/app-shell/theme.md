---
title: "Theme and appearance"
description: "TranscriberTheme holds the colors, fonts and spacing the screens draw from: one achromatic Dark palette, a neutral Mist accent and Inter, all taken from the Raycast Style Reference. The Appearance pane adds the overlay theme picker, whose themes resolve every chrome colour through the same roles and may use their own palette only inside overlay artwork."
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

TranscriberTheme holds the colors, fonts and spacing that the screens draw from, in one Dark palette taken from the Raycast Style Reference. Controls are neutral: primary buttons are Mist with Iron labels, and selection, links and focus are white or gray. A switch that is on turns green, because on is a state. Color marks meaning only, such as recording, a status or a destructive action. Text is set in the bundled Inter.

A user meets it on every screen. The "Appearance" pane of the "Settings" screen offers the overlay theme picker in its Themes section, with designed, minimal and imported themes drawn behind a per-theme artwork flag, while the chrome keeps the design roles and no accent or light theme choice exists.

---

## 2. HOW IT WORKS

`TranscriberTheme` declares named roles instead of raw colors. Every background, surface, text, semantic and radius role is one fixed Dark value, taken from the Raycast Style Reference in `design-system/styles/raycast/`. The surfaces are Raycast's ladder tinted warm, from the window `#0B0908` and the page `#0F0D0B`, which the sidebar shares, to the selected row `#26221F`, and sheets, floating cards, panels and the floating composer paint the same steps; `design-system/styles/mapping.md` maps each token to its role and records the contrast.

`TranscriberAccentPalette` derives `accent`, `onAccent`, `accentText` and the state shades once from Mist `#E6E6E6`, with Iron `#454647` labels; every switch draws through `TranscriberSwitchStyle` (`.toggleStyle(.transcriberSwitch)`), whose on track is `toggleAccent`, Success Green `#59D499`, while an off switch keeps its gray track. The Timeline statline uses its compact size. Coral `#FF6363` marks recording, live state and destructive actions, and amber, green and blue mark status only; `mapping.md` lists every color with its role. `AppFonts` registers the six bundled Inter faces with tabular figures, and `TranscriberTheme` builds every text font from them. `applyAppThemeAppearance` sets `NSApp.appearance` to `TranscriberTheme.appKitAppearanceName`, which is `.darkAqua`, so windows, panels, native controls and AppKit chrome stay dark whatever macOS draws.

The theme is split into three tiers: `TranscriberPalette` holds the raw values, `TranscriberTheme` names what each one means, and a component's own metrics enum holds its local sizes. A screen reads the semantic roles only, and a raw hex value is written once, in the palette. The semantic tier also names the pane title, the regular and compact control heights, a hairline and three icon sizes, all carrying the values the screens already draw.

The overlay theme engine adds designed, minimal and user themes on our dark-only role map. `OverlayThemeCatalog` and `OverlayThemeLibrary` store the selected theme id and the user's `.veiltheme` imports locally under UserDefaults, with no network call. `OverlayThemeChrome` resolves every theme colour role to one of the `TranscriberTheme` roles documented in the theme role table of `mapping.md`, while `OverlayThemeArtwork` may paint the theme's own colours only behind the theme's `artworkUsesThemeColours` flag. `ThemeSharing` reads and writes `.veiltheme` files and `veil://theme` links, clamps hostile values and refuses light themes. An unknown enum value in an imported style, such as an unported font or entrance, falls back to its default instead of making the whole file unreadable, and the importer checks the 4 MB limit before reading the file into memory. The Appearance page lists the tiers with artwork thumbnails, applies a theme and names each theme in its delete button's accessibility label. The Themes section also offers an Overlay artwork quality choice that stores the full, reduced or static tier. `ThemeFonts` registers the six bundled Veil display faces beside their OFL texts. The Meeting now overlay reads the selected theme to draw its animated or Metal shader background, its composition layout and its urgency motion behind the card, cleanly across the whole display and on the design roles for every control. The stored quality tier reaches the background, the urgency layer, the urgency glow and the shader scale controller, so the static tier holds every artwork layer still.

`design-system/tokens/tokens.json` publishes these tokens for design tools in the W3C design tokens format, as the three Figma variable collections Primitives, Roles and Metrics at actual size. Swift stays the source, and `DesignTokenExportTests` fails when the file and the theme differ. `design-system/components.json` lists every shared component with its tier, its Swift type, the enum axes a designer sees as variant properties, its component folder page and its dedicated gallery, and `DesignSystemManifestTests` fails where the code or the docs drift from it or a shared view is missing from it.

The theme also carries the one search highlight background role `searchHighlight`, replacing the earlier private search match pair, the chart roles `chartGrid`, `chartAxisLabel`, `chartCrosshair`, `chartSeries` and the five-step sequential scale `chartSequential1` to `chartSequential5`, the warning notice roles `warningTintRest` and `warningBorder`, and the shared focus ring metrics `focusRingWidth` 2 and `focusRingGap` 2. `TranscriberSearchHighlight` in `native/sources/native-app/design-system/molecules/search-highlight.swift` is the one search highlight, with term extraction, merged ranges, explicit range and attributed content input, and `TranscriberMatchCount` owns the only `1 match` and `N matches` wording. `design-system/DESIGN.md` is the canonical app style reference, reachable from the app root through `app/DESIGN.md`. Each component lives in one folder under `design-system/components/<name>/` with its README, relative symlinks to its real Swift source in a design-system tier folder and its dedicated gallery PNG, and the extended `DesignSystemCatalogTests` enforces the folders, links, image decode, headings and rejection fixtures.

A configuration that still holds `dark_mode`, `follow_system_appearance` or `ultra_dark_appearance` loads without error, keeps every other setting and is written back without those keys. A configuration that still names one of the removed accent presets under `recording_color_hex` loads the same way and is written back without that key.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `design-system/DESIGN.md` | Shared | Canonical app style reference: token tiers, type scale, spacing, radii, motion including the bklit chart motion values, component tiers, the shared search highlight and the review contract |
| `native/sources/native-app/design-system/molecules/search-highlight.swift` | Shared | TranscriberSearchHighlight and TranscriberSearchHighlightLogic: the one shared search highlight with plain query, explicit range and attributed content input |
| `native/sources/native-app/design-system/molecules/search-bar.swift` | Shared | TranscriberMatchCount owns the one match count wording and the bare search field |
| `native/sources/native-app/design-system/tokens/palette.swift` | Shared | TranscriberPalette holds the raw values: the warm surface ladder, the neutral grays, Mist, the join segment, the four status hues and the dark ink |
| `native/sources/native-app/design-system/tokens/theme.swift` | Shared | TranscriberTheme names what each primitive means: the fixed Dark color, type, spacing, radius, control-height and icon roles, the neutral accent and the status colors; `appKitAppearanceName` is `.darkAqua` |
| `native/sources/native-app/page-layout.swift` | Shared | PageTitle, transcriberPage and PageHeader draw the shared page column and its heading |
| `design-system/styles/mapping.md` | Shared | Maps each Raycast Style Reference token to its one Dark theme role and records the contrast |
| `design-system/tokens/tokens.json` | Shared | The theme's primitives, roles and metrics exported in the W3C design tokens format, laid out as Figma variable collections |
| `design-system/components.json` | Shared | The component manifest: every shared component with its tier, Swift type, variant axes, slots and documentation anchors |
| `native/sources/native-app/design-system/atoms/switch-style.swift` | Shared | line 19: TranscriberSwitchStyle draws every switch, the native switch with a Success Green on track and a compact hand-drawn size for the Timeline statline |
| `native/sources/native-app/accent-palette.swift` | Shared | line 46: TranscriberAccentPalette derives the accent fill, label, text and state shades from Mist |
| `native/sources/native-app/app-fonts.swift` | Shared | line 12: AppFonts registers the bundled Inter faces and turns on tabular figures |
| `native/sources/native-app/dashboard-root-view.swift` | Shared | line 131: DashboardContentLayout pins the sidebar column to its leading edge behind a hairline |
| `native/sources/native-app/controller.swift` | Handler | line 2531: applyAppThemeAppearance sets `NSApp.appearance` to `TranscriberTheme.appKitAppearanceName` |
| `native/sources/native-app/overlay-theme.swift` | Shared | OverlayThemeCatalog, OverlayThemeLibrary and OverlayTheme define the three theme tiers, the role resolution and the local library |
| `native/sources/native-app/overlay-theme-codec.swift` | Shared | ThemeSharing reads and writes `.veiltheme` files and `veil://theme` links and refuses light themes and hostile values |
| `native/sources/native-app/appearance-view.swift` | Shared | AppearanceThemesView lists the theme tiers with artwork thumbnails and applies, imports and exports themes |
| `native/sources/native-app/settings-view.swift` | Handler | settingsSection draws the Appearance pane with its **Menu bar and sounds**, **Recording indicator** and **Themes** sections |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/color-roles-tests.swift` | Automated test | Checks the contrast of accent text and accent fills over the one Dark set of surfaces and tints |
| `native/tests/transcriber-tests/mode-style-tests.swift` | Automated test | Checks every role against the one-column role map, the field edge and the 1.6 times spacing between text steps |
| `native/tests/transcriber-tests/design-token-export-tests.swift` | Automated test | Builds the token file from the resolved theme, fails when the committed `tokens.json` differs and fails when a palette value or theme role is left out of the export |
| `native/tests/transcriber-tests/design-system-manifest-tests.swift` | Automated test | Checks the manifest is well formed, and fails where a Swift type, enum axis or doc anchor differs from it or a shared view is missing from it |
| `native/tests/transcriber-tests/design-system-catalog-tests.swift` | Automated test | Checks every component folder, its five headings, relative symlinks, image decode, embedded gallery and source links, actual tier classification and the rejection fixtures |
| `native/tests/transcriber-tests/search-highlight-tests.swift` | Automated test | Pins the search highlight foreground, medium weight, background role, matching rules, explicit ranges, attributed content preservation, route parity and match count wording |
| `native/tests/transcriber-tests/dark-only-appearance-tests.swift` | Automated test | Checks that an old config loads as Dark with its other settings and that no setting, picker or voice choice offers another appearance |
| `native/tests/transcriber-tests/neutral-accent-tests.swift` | Automated test | Checks that a config naming an old accent preset loads and saves without it, that no accent setting exists, that the accent roles are gray, that a switch that is on takes Success Green with readable tracks and knobs, and that every switch in the sources goes through `TranscriberSwitchStyle` |
| `native/tests/transcriber-tests/typography-tests.swift` | Automated test | Checks that every weight resolves to a bundled Inter face and that digits keep one width |
| `native/tests/transcriber-tests/overlay-theme-codec-tests.swift` | Automated test | Checks the `.veiltheme` codec round trip, refusal reasons, hostile value cleaning and the local theme library |
| `native/tests/transcriber-tests/overlay-theme-conformance-tests.swift` | Automated test | Checks every theme colour role resolves through the role map, artwork stays behind the theme flag, the Appearance page lists and renders themes, and every bundled font sits beside its OFL text |

---

## 4. SOURCE METADATA

- Group: App shell
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `app-shell/theme.md`
- Origin: fork-changed (mode-style-references)

Related references:
- [settings-window.md](settings-window.md) - The screen that holds the Appearance pane
- [menu-bar-icon.md](menu-bar-icon.md) - The icon setting in the **Menu bar and sounds** section
