---
title: "Implementation Summary"
description: "Phase 099 veil-port-theme-engine closed on 2026-12-19 in the veil lane: the three-tier theme model resolved through the design system role map, the .veiltheme file and link codec with round-trip and refusal tests, the Appearance themes page with artwork thumbnails, per-theme flags that keep chrome on our tokens, and the six bundled Veil display faces beside their OFL texts. Focused suites passed 15 tests in 3 suites, both gate runs passed 3264 tests in 305 suites, fork.sh build printed ok, the Appearance renders were re-taken and validate.sh --strict printed RESULT: PASSED. Not pushed and not installed. The written licence grant from the Veil owner before any push and manual checks in the running app stay operator items."
trigger_phrases:
  - "veil port theme engine implementation summary"
  - "phase 099 implementation summary"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/099-veil-port-theme-engine"
    last_updated_at: "2026-12-19T08:45:00Z"
    last_updated_by: "veil-lane"
    recent_action: "Closed the Veil port theme engine packet in the veil lane"
    next_safe_action: "Operator holds the written licence grant, then phase 100"
    blockers:
      - "Written licence grant from the Veil owner before any push"
    key_files:
      - "app/native/sources/native-app/overlay-theme.swift"
      - "app/native/sources/native-app/overlay-theme-codec.swift"
      - "app/native/sources/native-app/appearance-view.swift"
      - "app/design-system/styles/mapping.md"
      - "app/design-system/styles/veil-provenance.md"
      - "app/native/tests/transcriber-tests/overlay-theme-conformance-tests.swift"
      - "app/native/tests/transcriber-tests/overlay-theme-codec-tests.swift"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "veil-099-2026-12-19"
      parent_session_id: null
    completion_pct: 100
    open_questions: []
    answered_questions:
      - "Light themes stay out and the app remains dark only"
      - "Only the font faces the kept ported themes use are bundled, each beside its OFL text"
      - "Chrome resolves every theme colour role through the design system role map while overlay artwork may use theme colours behind a per-theme flag"
---
<!-- SPECKIT_TEMPLATE_SOURCE: impl-summary-core | v2.4 -->
# Implementation Summary

<!-- SPECKIT_LEVEL: 1 -->

---

<!-- ANCHOR:metadata -->
## Metadata

| Field | Value |
|-------|-------|
| **Spec Folder** | 099-veil-port-theme-engine |
| **Status** | Done: closed on 2026-12-19 in the veil lane, the written licence grant from the Veil owner before any push and manual checks in the running app deferred to the operator |
| **Completed** | 2026-12-19 |
| **Level** | 1 |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:what-built -->
## What Was Built

The third Veil port phase adds the theme engine behind overlay artwork, resolved onto the app's one Dark design system. Chrome keeps the design roles and no theme colour reaches a settings control, a list or a form. The only visible screen change is the Themes section at the top of the Settings Appearance tab.

### Theme model

`app/native/sources/native-app/overlay-theme.swift` is new and carries the provenance line `// Veil source: Sources/Veil/Theme.swift lines 4-243`. It ports the three tiers `ThemeTier` (designed, minimal, custom), the style enums (`ButtonShape`, `SecondaryLook`, `MenuSurface`, `CardLook`, `AnimatedKind`, `ThemeLayout`, `EntranceStyle`, `FontChoice`, `WeightChoice`, `BackgroundKind`) and the `ThemeStyle` JSON shape from `Sources/Veil/Theme.swift` lines 290-724. `ThemeRGB` parses and validates `#rrggbb` values and computes Veil's luminance.

`OverlayThemeColourRole` names the seven theme colour roles and `OverlayThemeChrome.designSystem` resolves each to a `TranscriberTheme` hex role. `OverlayThemeArtwork` returns the theme palette only while `ThemeStyle` artwork is on and falls back to the same design roles when off. `OverlayThemeFlags` keeps `chromeOnDesignTokens` always true and exposes `artworkUsesThemeColours` per theme. `OverlayTheme` exposes `chrome` (always `OverlayThemeChrome.designSystem`), `artwork`, `isLight`, `exportData` and the theme font helpers.

`ThemeStyle.designedPresets` keeps the ten dark Veil designed themes (Aurora, Synthwave, Terminal, Zen, Deep Space, Lo-fi Rain, Molten, Silk, Nebula, Dashboard) with their Veil field values, and `ThemeStyle.presets` keeps the three dark minimal themes (Midnight, Ink, Dusk). Light themes Paper, Ink Wash and Daylight stay out per the operator decision. `OverlayThemeCatalog` resolves built-in and custom themes, the selected theme id under the `overlayTheme` UserDefaults key, and defaults to Midnight. `OverlayThemeLibrary` stores the user's `.veiltheme` imports in UserDefaults under `overlayThemeLibrary`, adds unique names, updates, deletes and refuses light styles. Nothing leaves the Mac.

### `.veiltheme` codec

`app/native/sources/native-app/overlay-theme-codec.swift` is new and carries the provenance line `// Veil source: Sources/Veil/ThemeSharing.swift lines 8-363`. `ThemeFile` carries `format`, `name`, `style` and an optional `image`. `ThemeSharing.fileData` writes deterministic pretty JSON and returns nil for a light style. `ThemeSharing.read` enforces the 4 MB limit, checks the format version with a strict JSON number check, runs `ThemeStyle.lenient` (merges defaults, drops unknown layout and menu values and clamps every value), refuses light themes with `.lightTheme` and truncates names to 40 characters with the `Imported theme` fallback. `ThemeSharing.link` and `read(link:)` round-trip the `veil://theme?d=...` form under the 48 KB link limit. Every refusal carries a plain `LocalizedError` reason. The embedded `image` field of a Veil file is accepted and ignored until overlay artwork owns background pictures.

### Appearance page

`app/native/sources/native-app/appearance-view.swift` is new and carries the provenance line `// Veil source: Sources/Veil/AppearanceView.swift lines 24-661`. `AppearanceThemesView` is the page embedded in the Settings Appearance tab. It shows the Designed, Minimal and Mine segmented tiers, a grid of theme tiles with an artwork thumbnail, the theme name, a tier label and an In use badge on the active theme, an apply action per tile, Import and Export file panels, a delete action on the user's own themes and a note that themes restyle overlay artwork only. `AppearanceThemesActions` holds the list, apply, import and export rules so they are testable without a window. `AppearanceThemeThumbnail` is the only view that reads `theme.artwork`. Chrome reads `theme.chrome` or `TranscriberTheme` roles only.

### Settings wiring and search index

`app/native/sources/native-app/settings-view.swift` adds `settingsSection("Themes") { AppearanceThemesView() }` as the first section of the Appearance pane. `app/native/sources/native-app/settings-section-list.swift` adds the Themes heading to `SettingsSearchIndex` for the Appearance pane. The Appearance tab renders are `29-settings-appearance` and `29-settings-appearance-full`.

### Theme role table and provenance

`app/design-system/styles/mapping.md` gains a Theme role resolutions section with a `theme-roles` table between markers after the Veil token table, mapping all seven theme colour roles to their `TranscriberTheme` chrome role and describing their artwork role. `app/design-system/styles/veil-provenance.md` registers the three new ported files with their Veil source ranges and lists both new test suites under section 5.

### Bundled fonts

`app/native/sources/native-app/resources/fonts/` gains the six Veil faces `Fraunces.ttf`, `InstrumentSerif.ttf`, `JetBrainsMono.ttf`, `Outfit.ttf`, `SpaceGrotesk.ttf` and `VT323.ttf`, each beside its own `OFL-<Family>.txt` text copied unchanged from the Veil source. `ThemeFonts` registers them process-local through CoreText for overlay artwork and its thumbnails. `resources/fonts/README.md` documents the faces, their licence files and checksums. All six faces are used by at least one kept built-in theme.

### Tests and gate filters

- `app/native/tests/transcriber-tests/overlay-theme-codec-tests.swift` (`OverlayThemeCodecTests`, 5 tests) covers the file and link round trip of every built-in theme, refusal with a reason for bad JSON, newer format, string format, missing style, too-big data, light style, bad or over-long links and other schemes, hostile value cleaning, name truncation and fallbacks, embedded image tolerance and the library lifecycle with apply, rename, delete, light refusal, import and export.
- `app/native/tests/transcriber-tests/overlay-theme-conformance-tests.swift` (`OverlayThemeConformanceTests`, 6 tests) reads the `theme-roles` table and resolves every role against `TranscriberTheme` for every built-in and sample theme, proves the artwork palette uses theme colours only behind the per-theme flag, scans the Appearance and Settings sources to keep theme colours inside the thumbnail, lists and applies themes and renders the Appearance page and every built-in thumbnail with an `OVERLAY-THEME-RENDER` line naming each theme, checks every bundled TTF sits beside an OFL text and every bundled family resolves through CoreText, and checks the tier, layout and dark-only model shape.
- `scripts/fork.sh` registers `OverlayThemeConformanceTests` and `OverlayThemeCodecTests` in `TEST_FILTERS` after `DesignTokenRoleTests`.
- `app/native/tests/transcriber-tests/screenshot-reference-render-tests.swift` updates the Appearance tab state text and raises `settings-appearance` full height to 1060.

### Renders and catalog anchors

`29-settings-appearance` and `29-settings-appearance-full` were re-taken with the screenshot harness from the default Minimal tier, showing Midnight (In use), Ink and Dusk with their artwork thumbnails. The full page is 940x1060. `app/assets/screenshots/screens/index.md` rows carry the new state text and size. The Appearance settings line shift also moved anchors in eight feature catalog files, repointed to the new symbol lines, and the Theme entry in `app/feature-catalog/app-shell/theme.md`, `app/feature-catalog/feature-catalog.md` and `app/manual-testing-playbook/app-shell/theme.md` now describe the Themes section truthfully. The catalog violation baseline stayed at 40 pre-existing violations.
<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:how-delivered -->
## How Was Delivered

By the DeepSeek worker in the veil lane clone on branch `veil`. Feature commit `22c80fe72bc5983e06c6ade1617e578276dc875f` with a body and the `Spec: system/010-app-fork-improvements/099-veil-port-theme-engine` trailer adds the three new source files, their tests, the fonts and licence texts, the theme role table, the provenance rows, the settings wiring and search index entry, the Appearance renders, the catalog anchor repoints and the `scripts/fork.sh` filters. The closing records commit updates the packet docs, the screenshot index Head lines, `description.json` and `graph-metadata.json`. Nothing was pushed, installed or launched.

The build ran with `TRANSCRIBER_FORK_CACHE=$HOME/Library/Caches/transcriber-fork-veil bash scripts/fork.sh build` against the feature tree, and `scratch/build.log` starts `head=22c80fe72bc5983e06c6ade1617e578276dc875f`. Focused suites and both full gates ran through `~/transcriber-recovery/q061-work/bin/gate.sh` with `TRANSCRIBER_FORK_CACHE=$HOME/Library/Caches/transcriber-fork-recovery-app`. The render ran with the repository screenshot harness, `TRANSCRIBER_SCREENSHOT_RENDER=1`, `CFFIXED_USER_HOME` in a temporary home and `TRANSCRIBER_SCREENSHOT_ONLY=29-settings-appearance,29-settings-appearance-full`. Logs are under the gitignored `scratch/` folder of this packet.
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:decisions -->
## Key Decisions and Departures

| Decision | Why |
|----------|-----|
| Omit the light themes Paper, Ink Wash and Daylight from the built-ins and refuse light styles in the codec and library | The operator decision keeps light themes out because the app is dark only. The conformance test asserts every built-in theme has light text on a dark ground |
| Omit Veil's image minimal preset `custom` until phase 100 | Background pictures, animated backgrounds and the overlay artwork renderer belong to phase 100. The kept designed themes Zen, Deep Space and Lo-fi Rain keep their image background kind and palette values, while their picture files arrive with the artwork phase |
| Keep the 13 `ThemeLayout` cases present in `Sources/Veil/Theme.swift` lines 26-52 | The spec and research say fourteen layouts, but the enum has thirteen cases: classic plus twelve named layouts. The model keeps every case in the source and the test asserts 13 |
| Name the provenance line ranges from the code actually ported | `overlay-theme.swift` names `Sources/Veil/Theme.swift lines 4-243` for the model and its doc comment cites lines 290-724 for the style and presets. `appearance-view.swift` names `Sources/Veil/AppearanceView.swift lines 24-661` for the tiles and thumbnails. The spec table's broad 5-69 and 9-972 hints are not the lines the port reads |
| Add `OverlayThemeFlags` on the built theme instead of the Veil file format | Chrome always resolves through the design role map and `chromeOnDesignTokens` is read-only true. `artworkUsesThemeColours` defaults on and `withFlags` lets a later artwork phase switch a theme to design-role fallbacks. A `.veiltheme` file cannot disable the chrome guarantee |
| Accept and ignore the `image` field of a `.veiltheme` file | The codec stays forward-tolerable with Veil files while no image store exists yet. Embedded pictures come with overlay artwork in phase 100 |
| Port `veil://theme` links as well as files | The Veil codec carries both forms in `ThemeSharing.swift` lines 8-363 and the link adds only pure parsing with the same refusal reasons and size limit. No network call is made |
| Leave the Veil theme editor, style editor, theme rules and palette extraction out of this packet | `spec.md` scope names the theme model, the Appearance page, import and export, per-theme flags and fonts. Editing minimal themes, calendar/time theme rules and picture palette extraction are not requirements here and stay out of the packet |
| Re-take only the Appearance tab renders and render every theme thumbnail in the conformance test | Phase 100 owns the overlay artwork and its layouts, so there is no themed overlay screen to draw yet. The conformance test renders each built-in thumbnail with an `OVERLAY-THEME-RENDER` line naming the theme. The gate logs list all 13 themes |
| Bundle all six Veil display faces | Every kept dark theme references one of the six families, so the operator rule bundles only faces a ported theme uses. Each face has its own OFL text beside it and the conformance test checks the 12 TTF files and 7 OFL texts |
| Update `theme.md`, `feature-catalog.md` and the MUE-215 playbook copy that said the Appearance pane had no theme choice | The Themes section makes that sentence false. The playbook still checks there is no accent choice and no light theme. |
| Repoint nine catalog anchors and keep the catalog baseline at 40 | The four-line Themes section moved eight `settings-view.swift` anchor lines and the one-line search index entry moved one `settings-section-list.swift` anchor. The pre-existing 40 violations from the rebased anchor re-point in `e1653f51` stay untouched |
<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:verification -->
## Verification

| Check | Result |
|-------|--------|
| Focused suites (`scratch/focused.log`) | `Test run with 15 tests in 3 suites passed after 0.241 seconds`, `gate exit=0 seconds=115` covering `OverlayThemeConformanceTests`, `OverlayThemeCodecTests` and `VeilProvenanceTests` |
| Focused convention and design suites (`scratch/focused2.log`) | `Test run with 95 tests in 16 suites passed after 3.145 seconds`, `gate exit=0 seconds=8`, covering the new suites plus `VeilProvenanceTests`, `DesignTokenRoleTests`, `DesignTokenExportTests`, `DesignSystemConventionTests`, `UIPolishConventionTests`, `SettingsSectionListTests`, `SettingsFormStyleTests`, `NativeDropdownGuardTests`, `ForkBrandingTests`, `ForkVisibleBrandTests`, `PhosphorIconTests`, `TranscriberDarkOnlyAppearanceTests`, `TranscriberNeutralAccentTests` and `TranscriberModeStyleTests` |
| Full gate run 1 (`scratch/gate1.log`) | `Test run with 3264 tests in 305 suites passed after 49.668 seconds`, `gate exit=0 seconds=195`, zero failures, at feature head `22c80fe7` |
| Full gate run 2 (`scratch/gate2.log`) | `Test run with 3264 tests in 305 suites passed after 51.116 seconds`, `gate exit=0 seconds=191`, zero failures, equal count to run 1 |
| Test count delta | 11 new tests in 2 new suites over the previous 3253 tests in 303 suites recorded by the phase 098 summary, with the count at 3264 tests in 305 suites |
| `fork.sh build` (`scratch/build.log`) | Starts `head=22c80fe72bc5983e06c6ade1617e578276dc875f`, passes the README image check (`readme_images=15 missing=0 unlisted=0 moving=0 stale=0`, `RESULT: PASS`), reaches the signed staging `ok` line for signature, bundle ID, no update feed, LocalVQE, fork settings, fork markers and Shortcuts metadata, and ends `build exit=0` |
| Screenshot render (`scratch/render.log`) | `SCREENSHOT-RENDER wrote 2 pictures` for `29-settings-appearance` (940x640) and `29-settings-appearance-full` (940x1060), manifest state names the Themes section open on the Minimal tier with Midnight, Ink and Dusk theme tiles and their artwork thumbnails, both stable. The conformance render lines in both gate logs name all 13 built-in themes |
| Screenshot set check | `python3 ~/transcriber-recovery/land/q094a/tools/check_set.py app/assets/screenshots` printed `pngs=252 linked=252 missing_links=0 unlinked=0`, `contact_sheet_images=252 contact_sheet_missing=0`, `blank=0 floor=20.0 lowest=140.9 (components/dark/sidebar-overlay.png)` and `RESULT: PASS` |
| Feature catalog checker | `entries=280 anchors=1114 violations=40`, unchanged from the pre-existing baseline, with the nine moved anchors repointed |
| Playbook checker | `scenarios=280 entries=280 violations=0`, unchanged |
| Convention checker | `files=1132 skipped=12 violations=0`, up from 1127 files because of the three new source files and two new test files, still zero violations |
| README images | `readme_images=15 missing=0 unlisted=0 moving=0 stale=0`, `RESULT: PASS` |
| Packet done-check (`scripts/done-check.sh`) | All five legs OK, `RESULT: PASS`, exit 0 on the closing head |
| `validate.sh --strict` on this packet | `Summary: Errors: 0  Warnings: 0`, `RESULT: PASSED` |
| Checks not run | No app install, no app launch, no VoiceOver or manual running-app check, and no push |
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:evidence -->
## Evidence Paths

- `scratch/focused.log`: the 15-test focused run across `OverlayThemeConformanceTests`, `OverlayThemeCodecTests` and `VeilProvenanceTests`
- `scratch/focused2.log`: the 95-test run across the new suites and the convention, design token, settings, branding and dark-only suites
- `scratch/gate1.log`: full gate run 1 at `22c80fe7`, including the 13 `OVERLAY-THEME-RENDER` lines
- `scratch/gate2.log`: full gate run 2 at `22c80fe7`, equal count to run 1
- `scratch/build.log`: `fork.sh build` log with the head line and the signed staging `ok` line
- `scratch/render.log`: screenshot harness log for `29-settings-appearance` and `29-settings-appearance-full`
<!-- /ANCHOR:evidence -->

---

<!-- ANCHOR:limitations -->
## Known Limitations and Operator Items

1. **Written licence grant**: the Veil source has no `LICENSE` file. The owner permission of 2026-12-17 is recorded in `app/design-system/styles/veil-provenance.md`, but a written licence grant from the Veil owner is required before any push of ported code. This is the operator's. The six ported Veil font files carry their own SIL Open Font License texts.
2. **Push go-ahead**: the commits are local on branch `veil`. Nothing was pushed, installed or launched.
3. **Manual app check**: verify in the running app that the Appearance tab shows the Themes section with the Designed, Minimal and Mine tiers, that clicking a theme tile applies it and persists across a relaunch, that Import and Export file panels read and write `.veiltheme` files, that the delete action on a custom theme works, and that VoiceOver reads the theme tiles and tier control clearly. The fixture renders cover the screen drawing, not a running-app interaction.
4. **Light themes**: Paper, Ink Wash and Daylight stay out, and a light `.veiltheme` file is refused with the dark-only reason. If the operator wants light themes later, the dark-only decision of packet 039 must be amended first.
5. **Overlay artwork and background images**: the overlay layout artwork system, animated backgrounds, shaders and background picture files arrive with phase 100. Image-based themes Zen, Deep Space and Lo-fi Rain keep their palette and image kind now and draw their fallback colours in the thumbnail. Embedded pictures in imported `.veiltheme` files are accepted but not stored until phase 100.
6. **Theme editing and theme rules**: Veil's editable minimal themes, theme editor, inspector, calendar and time-of-day theme rules and picture palette extraction are outside this packet's requirements and are not ported.
7. **Pre-existing catalog anchor drift**: the 40 catalog violations at lane head come from the rebased anchor re-point in `e1653f51`, outside this packet. The nine anchors moved by this packet were repointed and the count stayed at 40.
<!-- /ANCHOR:limitations -->

---
