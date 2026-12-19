---
title: "Skilled Transcriber App Design System"
description: "The app style reference: token tiers, type scale, spacing, radii, motion including the bklit chart motion, component tiers, the shared search highlight, the dark theme rules and the review contract every lane follows."
trigger_phrases:
  - "app design system"
  - "design system rules"
  - "bklit chart motion"
  - "shared search highlight"
  - "design system review"
importance_tier: "important"
contextType: "reference"
version: 1.0.0.0
---

# Skilled Transcriber App Design System

This is the canonical style reference for the app in `app/`. Every lane and every screen reads it before changing a shared component, a token or a surface. `app/DESIGN.md` is the discoverable pointer at the app root. The token export lives in `tokens/tokens.json`, the component manifest in `components.json`, the component index in `README.md` and the visual catalogue in `muesli-design-system.html`.

---

## 1. DARK THEME RULES

Skilled Transcriber is Dark only. One appearance, one palette, one set of semantic roles. There is no Light, Follow System or Ultra Dark appearance and no cloud, account, sharing or sync flow in the design system. Everything stays on this Mac.

- A surface reads semantic `MuesliTheme` roles, never a raw hex value or a `Color` literal.
- The background ladder is deep, base, raised, hover, then the interactive surfaces `surfacePrimary` and `surfaceSelected`. Hairline rules split panes and rows, list borders trace controls and cards.
- Plain controls carry no hue. Coral is reserved for live and destructive marks, amber for transcribing, processing and warnings, green for success and an on switch, blue for on-screen agent activity.
- Text stays in `textPrimary`, `textSecondary` and `textTertiary`, with `textPlaceholder` reusing the tertiary step. Disabled labels use `textTertiary` once and are never dimmed a second time.
- Meaning never rests on hue alone. Icon, word or shape carries the same state beside the colour.
- Every local size is a `rem` length or a named metric. `rem` scales lengths with the window zoom and never scales hairlines, opacities, durations, counts or weights.

---

## 2. TOKEN TIERS

The design system has three tiers and the dependency runs one way only: palette to semantic theme to local metrics.

1. **Primitives** in `MuesliPalette` hold the raw values, each named once. `tokens.json` publishes them as the Primitives collection.
2. **Roles** in `MuesliTheme` name what each primitive means, such as `backgroundRaised`, `textSecondary`, `accentText`, `destructiveText`, `searchHighlight` and the chart roles. A role reads a palette primitive and never carries a number of its own. `tokens.json` publishes them as the Roles collection, aliasing the primitive where it is opaque and resolving the value where it is translucent or derived.
3. **Metrics** in `MuesliMetrics`, `MuesliListMetrics`, `MuesliFormMetrics` and each component's own `Tokens` or `Metrics` enum hold the spacing, corner, control and layout sizes. `tokens.json` publishes theme lengths as the Metrics collection.

`DesignTokenExportTests` builds `tokens.json` from the Swift theme and fails when the committed file differs. It prints the regenerate command, `MUESLI_WRITE_TOKENS=1 swift test --package-path app/muesli-native --filter DesignTokenExportTests`. Change the Swift theme first, run the export and commit both files in one change. `MuesliTokenTierTests` proves every semantic role resolves to a palette primitive. `MuesliModeStyleTests` holds the role map in `styles/mapping.md` equal to the theme. A lane never passes the convention ratchet by moving numbers into unscanned helpers or exemptions. A new value is a theme role or a component metric with its manifest entry and token export.

### Type scale

Inter is the app-wide family. Headings stay at medium weight and let size do the work.

| Role | Size and weight |
| --- | --- |
| `title1` | 24 medium |
| `title2` | 20 medium |
| `title2Semibold` | 20 semibold |
| `title3` | 18 medium |
| `headline` | 14 semibold |
| `reading` | 16 regular |
| `body` | 14 regular |
| `bodyMedium` | 14 medium |
| `callout` | 13 regular |
| `calloutMedium` | 13 medium |
| `calloutSemibold` | 13 semibold |
| `caption` | 12 regular |
| `captionMedium` | 12 medium |
| `captionSemibold` | 12 semibold |
| `sectionHeading` | 11 semibold |
| `metadata` | 11 medium |
| `paneTitle` | 15 semibold |

### Spacing, radii and lengths

- Spacing scale: 2 for stacked lines inside a control, then 4, 6, 8, 12, 16, 20, 24, 32.
- Radii: `cornerSmall` 6, `cornerMedium` 8, `cornerLarge` 16, `cornerXL` 20. Wells and fields take 8, raised containers 16, regular buttons 6, transport and capsule controls stay circle or capsule.
- Control heights: compact 22, regular 28, large 36. Hairline 1. Glyphs: small 14, medium 16, large 20, display 32.
- The onboarding setup surface lengths beyond those scales (content column, checkbox, radio, download glyph, live dot, chip row and waveform) are theme roles in the `setup` Metrics group of `tokens.json`.
- Focus ring: a `focusRingWidth` 2 pt `accentText` stroke outside a `focusRingGap` 2 pt dark gap on every focusable control and selected plate, on base and raised surfaces alike.

---

## 3. MOTION

Shared motion lives in `MuesliMotion`. Color feedback uses `MuesliMotion.feedback` (120 ms ease out), navigation uses `MuesliMotion.navigation` (150 ms ease in out) and press compression uses `MuesliMotion.pressIn` and `MuesliMotion.pressRelease`. Reduce Motion is read from the SwiftUI environment as `accessibilityReduceMotion` and maps every reveal, spring and compression to its reduced form.

### Chart motion

The bklit chart reference sets the motion every chart in the app follows. Child 002 and every later chart implement these exact values.

- Load reveal: line and area clip reveal left to right over 1100 ms with cubic-bezier(0.85, 0, 0.15, 1).
- Bar stagger: bars grow from zero with a stagger that ends the whole set in about 1.2 s using the same easing.
- Heatmap sweep: columns sweep in left to right over 1100 ms, each cell fading and settling over 450 ms.
- Sparkline draw: draws over 900 ms with the same easing.
- Pie ticks: light up around the ring over 1.4 s ease-out.
- Hover crosshair and dot: spring with stiffness 300 and damping 30. The tooltip panel follows with damping 20 and fades out after a 120 ms delay.
- Data and range change: values morph in place over 500 ms with the y domain tweening and rolling digits, no replay of the reveal.
- Loading: a skeleton with a diagonal shimmer before the reveal.
- Reduced motion: reveals go to zero or a short fade, bars snap, springs are skipped. Every chart reads `accessibilityReduceMotion` and never animates when it is on.

Chart roles are in `MuesliTheme` and `tokens.json`: `chartGrid`, `chartAxisLabel`, `chartCrosshair`, `chartSeries` and the five-step sequential scale `chartSequential1` to `chartSequential5`. They use the app palette and never bklit's indigo series colour.

---

## 4. COMPONENT TIERS AND OWNERSHIP

- **Atom.** A single control primitive with no dependency on a molecule: Button, Icon button, Text button, Badge, Field, Key cap, Switch, Divider, Avatar and their siblings in `design-system/atoms/`.
- **Molecule.** A small composition of atoms with one purpose: List row, Search bar, Notice, Scope chip, Section header, Segmented control, Pane header, Search highlight and their siblings in `design-system/molecules/`. A molecule may use atoms and never an organism.
- **Organism.** A composed surface an app page places: Action bar, Action panel, Card, Player controls, List screen and their siblings in `design-system/organisms/`. An organism may use molecules and atoms. Dependencies never run upward.

The manifest `components.json` lists every shared component with its tier, Swift type, source file, variant axes, slots, parts, behaviour model, README anchor, HTML anchor, component folder page and dedicated gallery. Tier 1 means one configurable component whose enums are its variants. Tier 2 means a tested behaviour model plus a data-driven Root with named slots. The numeric tier never replaces the actual atom, molecule or organism folder. The extended catalog classifies each component by its real folder and dependencies.

Rules every lane follows:

- There is one owner per pattern. One shared component per pattern, never a page-local copy or a private style outside the design system.
- Slots and variants over copies. Add a named slot, a variant or a modifier input to the owner instead of cloning the view in a screen.
- Every shared view uses the `Muesli` prefix and is listed in `components.json`.
- Every menu, dropdown and picker goes through `MuesliActionPanel` or the shared menu panel. Never a native `NSMenu`, `NSPopUpButton`, SwiftUI `Menu`, menu-style `Picker`, `.contextMenu` or `.popover` where a panel belongs.
- Common actions stay always visible and clickable. Command-K stays the power path and no common action is reachable only through a shortcut menu. Return stays reserved for typing.
- Dark only. Accessibility, keyboard, focus, input method, undo and Reduce Motion behaviour stay intact.
- No em dashes and no semicolons in prose, docs, notes and copy. Fixtures are invented and carry no colleague name, real meeting title, email address or third-party image.
- Code follows the repository `sk-code` conventions: a module header, `MARK` sections, consistent naming, no dead code, and short inline reasons at non-obvious decisions that explain the durable why and never name a packet, task, requirement or acceptance id.

### Component folders and galleries

Every manifest component has one folder `app/design-system/components/<name>/` with its `README.md` and the five headings: Anatomy, Variants and sizes, States, Keyboard and accessibility, Usage. The folder holds relative symlinks with Git mode 120000 to its real Swift source files in `app/muesli-native/sources/muesli-native-app/design-system/<tier>/` and to its dedicated gallery PNG in `app/assets/screenshots/components/dark/`. The real Swift files stay in the SwiftPM target, the links point from docs to code only, and the README embeds the gallery by its real relative path and links each Swift file by its real relative path.

---

## 5. THE SHARED SEARCH HIGHLIGHT

`MuesliSearchHighlight` and `MuesliSearchHighlightLogic` in `design-system/molecules/muesli-search-highlight.swift` are the one search highlight treatment of the app. Every search surface routes its matches through this component. Children 001 to 010 replace the remaining screen-private helpers on the surfaces they own as they land, so no screen, table cell, layout or chat view keeps its own matching or tint implementation.

- One background role `searchHighlight`, Mist at the hover tint over the palette. It replaces the earlier private pair and is exported to `tokens.json`.
- One foreground `textPrimary` at medium weight. Title, subtitle, excerpt, note, answer and block text draw the same treatment.
- Term extraction keeps words of 2 or more letters or digits, lowercases them, deduplicates them, sorts longest first and adds whole joined tokens alongside their parts.
- Matching is case-insensitive and diacritic-insensitive. Ranges that overlap, touch or sit across one joining mark (hyphen or apostrophe variants) merge into one run.
- The logic accepts plain queries, explicit match ranges and existing attributed content. It preserves links, inline markdown styles, grapheme boundaries and selection while applying the one treatment.
- Core FTS5 marker parsing and match counts stay in `muesli-core` free of SwiftUI dependencies.
- `MuesliMatchCount` in `design-system/molecules/muesli-search-bar.swift` owns the one count formatter and wording: `1 match` and `N matches`, a bar total and a row accessory, in a fixed trailing column where a board shows one. Counts distinguish occurrences from records, count each visible item once and never count a title twice.
- Selection plates, citation highlights and playback line tints are separate states and never imitate a search match. Ordinary syntax styles and text selection stay outside the highlight contract.

Search highlight has a component folder, a README entry, an HTML anchor and a dedicated gallery.

---

## 6. STATE AND ACCESSIBILITY

Every interactive component names its rest, hover, pressed, focused, focused plus invalid or selected, disabled and selected states. Focus is the shared two point `accentText` ring outside a two point gap and never relies on the system ring. Disabled ink is `textTertiary` applied once. Toggles are the only controls that keep a selection. An error is shown beside the control with a persistent label, a correction message linked to the input for assistive technology and a state that never relies on colour alone.

Each control keeps its native keyboard, focus, input method, selection and undo behaviour. Menus follow the WAI-ARIA menu pattern, lists the listbox pattern, tabs the tab pattern. VoiceOver reads the control's name, value and state in order and never reads decorative glyphs or spinners that accompany spoken status. Reduce Motion is honoured by every animation.

---

## 7. RENDERING AND REVIEW

- The screenshot harness renders the reference from invented fixtures only, in Dark at 100 percent zoom, through `MUESLI_SCREENSHOT_RENDER=1` and a synthetic `CFFIXED_USER_HOME`. It writes dedicated galleries under `app/assets/screenshots/components/dark/` and screens under `app/assets/screenshots/screens/dark/`.
- Re-run the token export after any theme change and compare the generated `tokens.json` and role map, never by hand-editing the generated file.
- `DesignSystemConventionTests` reports zero violations and its ratchet in `design-system-baseline.tsv` never rises. Do not lower a count by moving a literal into an unscanned helper or an exempt file.
- `DesignSystemManifestTests`, `DesignSystemCatalogTests` and `DesignTokenExportTests` stay at zero findings.

Lane obligations, in the same change:

1. Identify the patterns a surface reuses and point at their owners before adding views.
2. Update the affected component docs, README entry, HTML specimen, manifest, gallery and tests together with the code.
3. Justify every new component, new token or new variant in the component entry and changelog.

Review checks before a lane closes:

- No duplicated private views, styles or tint helpers, especially a second search highlight or a private menu.
- No inverted imports or upward dependencies between atoms, molecules and organisms.
- No bypass of `MuesliActionPanel` for a menu or dropdown.
- No unexported theme role or unexplained literal exception, and no ratchet pass by moving numbers into unscanned helpers.
- The regenerated token export and generated docs match their sources.
- A Mistral review of component architecture, code style following `sk-code`, and code comments is recorded with its findings closed.

---

## 8. ONBOARDING SURFACES

The first-run onboarding window is 800 by 560 at 100 percent with one Dark appearance. It shows seven steps in six views: Welcome, Speech model, Shortcut, the shared Permissions and Meetings view, Try it and Finish. The dictation and meetings flow lights all seven rail rows with `1 of 7` through `7 of 7` and `4–5 of 7` while Permissions and Meetings share one view.

- **Layout.** A 195 point Setup rail plus its 1 point `listHairline` sits left of a 604 point content column with 32 point horizontal padding and a 540 point inner column. Each view opens 40 points from the top with a 24 over 14 heading, 8 point gap, and 32 point gap to its content. Every view ends in the 71 point setup action bar with 32 point side padding, a 12 point gap, a 32 point control height, 8 point corner radius and 12 point horizontal button padding.
- **Tokens in use.** Page `backgroundBase`, raised panels and the footer `backgroundRaised`, selected cards and the current rail row `surfaceSelected`, controls `surfacePrimary`, hairlines `listHairline`, card and control borders `surfaceBorder` and `borderStrong`, primary fill and selection edge `accent`, ink on accent `onAccent`, text roles `textPrimary`, `textSecondary`, `textTertiary` and `listAsh`, live dot and waveform `recording`, granted state `success` and `successText`, and errors `destructiveText`. Unselected check boxes use `backgroundBase` fill with a `listIron` edge. No raw hex value or literal colour sits in onboarding or its components. The onboarding-specific type weights (`bodyMedium`, `calloutMedium`, `calloutSemibold`, `captionSemibold`, `title2Semibold`) and the `setup` length roles are exported in `tokens.json`, and shared spacing, radii and glyphs come from `MuesliTheme`.
- **Type.** Inter throughout: 24 semibold at 30 point line height with -0.6 point tracking for the setup title, 14 regular at 20 point line height for the setup subtitle, 14 semibold for card and section titles, 13 semibold for row titles and primary labels, 13 medium for secondary copy, 12 regular, medium and semibold for labels, helper text, chips and metadata, 20 medium at 26 point line height for the practice transcript, and 18 over 11 medium for the enlarged key cap. No weight above semibold.
- **Motion.** View transitions use `MuesliMotion.perform(.easeInOut(duration: 0.2))`, permission status changes use `MuesliMotion.animation(.easeInOut(duration: 0.25), reduceMotion: reduceMotion)`, and the practice timer and live waveform update only while listening. `accessibilityReduceMotion` freezes the waveform to its static envelope and removes transitions and press feedback.
- **Components.** `MuesliSetupSteps` (Setup steps, tier 2, `MuesliSetupStepsModel` and `MuesliSetupStepsLogic`) owns the rail and its 195 point metrics. `MuesliKeyCap` adds the chip and preview styles and the pressed state, and `MuesliShortcutHint` forwards its style and spaced glyphs. `MuesliListRow` adds the `setup` layout with 64 point rows, trailing status and action accessories and the `trailing` slot, and the 68 point `setupControlRowHeight` for a row carrying an inline control such as the meeting start choice. `MuesliPaneHeader` adds the `setup` heading style. `MuesliActionBar` adds the `setup` 71 point footer. `MuesliFieldStyle` adds `SetupMetrics` for the 36 point name field with an 18 point leading glyph and keeps the shared boxed focus ring while focused. `MuesliSegmentedControl` adds the `setup` size with the 28 point segment and 3 point well. `MuesliCard`, `MuesliNotice`, `MuesliButtonStyle` and `MuesliIcon` are used unchanged.
- **Onboarding views.** Welcome uses four selectable use-case cards in a 540 point two-column grid with multi-select semantics and an Everything toggle that restores the prior selection. Speech model compares two speech models with size, language and speed and shows the real download snapshot as percentage, 6 point track, byte line, time left, pause and the continue-while-downloading line, with ready, paused and failed retry states. Shortcut teaches the dictation shortcut with the enlarged key caps that fill as keys are pressed, left and right modifier names, release to set, Escape to cancel and the supported key chips. Permissions and Meetings shares one view with `MuesliListRow` permission rows from `OnboardingPermissionGate`, purpose lines, Allowed or Off status, `Allow access` and waiting states, plus the Meeting setup card with the `Ask me` and `Manual` segmented control that persists to the meeting prompt preference and never starts a recording. Try it pairs the live microphone level with the provisional transcript, timer, device name, held shortcut cap and a `MuesliNotice` discard line, and never saves the practice. Finish shows `You’re ready, <name>`, the Quick reference card of workflow shortcuts with chip caps, the ready model line and `Open Meetings`.
- **Mobbin patterns and original gaps.** The flow adopts the approved Mobbin patterns per step: selectable cards with a disabled Continue until valid, calm waiting copy, key caps as the teaching object, permission priming with the persistent On this Mac privacy block and the inline sentence setting, live practice feedback and a ready screen with next actions. It avoids accounts, upsell, trials, team invites, pre-ticked data-sharing toggles and anonymous dot rows. The three original gaps are built as approved: the model download screen, the shortcut recording field with filling caps, and the macOS Accessibility and Screen Recording permission rows with waiting states and recovery.
