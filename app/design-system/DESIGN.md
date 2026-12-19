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
| `title3` | 18 medium |
| `headline` | 14 semibold |
| `reading` | 16 regular |
| `body` | 14 regular |
| `callout` | 13 regular |
| `caption` | 12 regular |
| `captionMedium` | 12 medium |
| `sectionHeading` | 11 semibold |
| `metadata` | 11 medium |
| `paneTitle` | 15 semibold |

### Spacing, radii and lengths

- Spacing scale: 2 for stacked lines inside a control, then 4, 6, 8, 12, 16, 20, 24, 32.
- Radii: `cornerSmall` 6, `cornerMedium` 8, `cornerLarge` 16, `cornerXL` 20. Wells and fields take 8, raised containers 16, regular buttons 6, transport and capsule controls stay circle or capsule.
- Control heights: compact 22, regular 28, large 36. Hairline 1. Glyphs: small 14, medium 16, large 20, display 32.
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

### Columns browser and the stats line

The Columns browser in `design-system/organisms/meetings-folder-browser.swift` lays out its columns by role: a sole places column takes 268 points, every ancestor column caps at 220 points and the active level takes the remainder beside the 344 point preview or the 284 point compact preview. The same rule feeds the folder browser columns and keeps each level's selection and path.

The stats line family in `design-system/molecules/muesli-stats-line.swift` owns the quiet figures line and the Privacy switch. `MuesliStatsLine`, `MuesliPrivacyControl` and `MuesliPrivacyNote` are the one copy on Meetings and the activity feed. The 12 point explanation anchors to the Privacy label, shows on hover and focus before toggling even while Privacy is off, names Time Turner and Cotypist, announces each change to VoiceOver and stays persistent as the note while Privacy is on.

### Meetings area shared component changes

The List row in `design-system/molecules/muesli-list-row.swift` adds the optional `subtitleLine` slot, a title-first stacked cell that puts the folder and match count under the title in `metadata` `textSecondary` at the 44 point `avatarRowHeight`, with `subtitleLineHighlights` fed by the shared search highlight. The title takes higher layout priority than the trailing accessory stack, so the avatar stack collapses to its count and the remaining accessories yield before the title truncates.

The Sort chip in `design-system/organisms/muesli-sort-chip.swift` composes `MuesliSortChip.announcement(title:ascending:)` as `Sort: <field>, ascending` or `Sort: <field>, descending` for its label and `MuesliSortChip.help(title:ascending:)` as `Sort by <field>, ascending` or `Sort by <field>, descending` for its tooltip from the same field and order parts, so the compact chip that hides the key words still announces the field and order together.

The Person card and Avatar stack triggers in `design-system/organisms/muesli-person-card.swift` draw a 1 point `borderStrong` ring under the pointer and a 2 point `accentText` focus ring while the card is open, focus returns to the source face when the card closes, and `MuesliAvatarStack` collapses through `ViewThatFits` to one count carrying the meeting's total people under width pressure.

The Action panel in `design-system/organisms/muesli-action-panel.swift` exposes `MuesliActionPanelLogic.checkedID(in:)` so an anchored choice menu starts keyboard focus on the row marked on before the first enabled row and Return keeps the current choice.

The Folder tile in `design-system/organisms/meetings-folder-browser.swift` leaves the empty plate unlabelled at every tier and the page's info line reads `0 meetings` through `FolderBrowserLogic.tileInfoLabel(_:)`, while VoiceOver still says Empty folder.

The Up next card, `FolderBrowserTodayLine` in the same file, shows the full time range above the event title, the labeled Capture mode trigger with checked choices, the Join action and the explanation naming an active recording when joining will not transcribe.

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
