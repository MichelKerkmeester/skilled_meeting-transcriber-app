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

This is the canonical style reference for the app in `app/`. Every lane and every screen reads it before changing a shared component, a token or a surface. `app/DESIGN.md` is the discoverable pointer at the app root. The token export lives in `tokens/tokens.json`, the component manifest in `components.json`, the component index in `README.md` and the visual catalogue in `design-system.html`.

---

## 1. DARK THEME RULES

Skilled Transcriber is Dark only. One appearance, one palette, one set of semantic roles. There is no Light, Follow System or Ultra Dark appearance and no cloud, account, sharing or sync flow in the design system. Everything stays on this Mac.

- A surface reads semantic `TranscriberTheme` roles, never a raw hex value or a `Color` literal.
- The background ladder is deep, base, raised, hover, then the interactive surfaces `surfacePrimary` and `surfaceSelected`. Hairline rules split panes and rows, list borders trace controls and cards.
- Plain controls carry no hue. Coral is reserved for live and destructive marks, amber for transcribing, processing and warnings, green for success and an on switch, blue for on-screen agent activity.
- Text stays in `textPrimary`, `textSecondary` and `textTertiary`, with `textPlaceholder` reusing the tertiary step. Disabled labels use `textTertiary` once and are never dimmed a second time.
- Meaning never rests on hue alone. Icon, word or shape carries the same state beside the colour.
- Every local size is a `rem` length or a named metric. `rem` scales lengths with the window zoom and never scales hairlines, opacities, durations, counts or weights.

---

## 2. TOKEN TIERS

The design system has three tiers and the dependency runs one way only: palette to semantic theme to local metrics.

1. **Primitives** in `TranscriberPalette` hold the raw values, each named once. `tokens.json` publishes them as the Primitives collection.
2. **Roles** in `TranscriberTheme` name what each primitive means, such as `backgroundRaised`, `textSecondary`, `accentText`, `destructiveText`, `searchHighlight` and the chart roles. A role reads a palette primitive and never carries a number of its own. `tokens.json` publishes them as the Roles collection, aliasing the primitive where it is opaque and resolving the value where it is translucent or derived.
3. **Metrics** in `TranscriberMetrics`, `TranscriberListMetrics`, `TranscriberFormMetrics` and each component's own `Tokens` or `Metrics` enum hold the spacing, corner, control and layout sizes. `tokens.json` publishes theme lengths as the Metrics collection.

`DesignTokenExportTests` builds `tokens.json` from the Swift theme and fails when the committed file differs. It prints the regenerate command, `TRANSCRIBER_WRITE_TOKENS=1 swift test --package-path app/native --filter DesignTokenExportTests`. Change the Swift theme first, run the export and commit both files in one change. `TranscriberTokenTierTests` proves every semantic role resolves to a palette primitive. `TranscriberModeStyleTests` holds the role map in `styles/mapping.md` equal to the theme. A lane never passes the convention ratchet by moving numbers into unscanned helpers or exemptions. A new value is a theme role or a component metric with its manifest entry and token export.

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
| `metadataMonospaced` | 11 medium monospaced |
| `paneTitle` | 15 semibold |
| `inlineCode` | 14 monospaced |

### Spacing, radii and lengths

- Spacing scale: 2 for stacked lines inside a control, then 4, 6, 8, 12, 16, 20, 24, 32. The shared tier components also draw off-scale steps through `spacing3` 3, `spacing5` 5, `spacing9` 9, `spacing10` 10 and `spacing14` 14, so no component keeps a raw spacing literal.
- Markdown answer rhythm: `markdownBlockSpacing` 6, `markdownBlankHeight` 4 and `markdownHeadingTop1` through `markdownHeadingTop6` 16, 14, 12, 10, 8, 6, exported under the markdown metrics group and supplied to `TranscriberMarkdownResponse` through `TranscriberChatTheme`.
- Radii: `cornerMicro` 1 for the mixed mark dash, `cornerTiny` 4 for the inline key cap and row swatch, `cornerSmall` 6, `cornerSelection` 7 for the list row focus ring and selection plate, `cornerMedium` 8, `cornerPanel` 12 for the floating action panel, `cornerLarge` 16 and `cornerXL` 20. Wells and fields take 8, raised containers 16, regular buttons 6, transport and capsule controls stay circle or capsule.
- Control heights: compact 22, regular 28, large 36. Hairline 1. Glyphs: small 14, medium 16, large 20, display 32.
- The onboarding setup surface lengths beyond those scales (content column, checkbox, radio, download glyph, live dot, chip row and waveform) are theme roles in the `setup` Metrics group of `tokens.json`.
- Focus ring: a `focusRingWidth` 2 pt `accentText` stroke outside a `focusRingGap` 2 pt dark gap on every focusable control and selected plate, on base and raised surfaces alike.

---

## 3. MOTION

Shared motion lives in `TranscriberMotion`. Color feedback uses `TranscriberMotion.feedback` (120 ms ease out), navigation uses `TranscriberMotion.navigation` (150 ms ease in out) and press compression uses `TranscriberMotion.pressIn` and `TranscriberMotion.pressRelease`. Reduce Motion is read from the SwiftUI environment as `accessibilityReduceMotion` and maps every reveal, spring and compression to its reduced form.

### Chart motion

The bklit chart reference sets the motion every chart in the app follows. `TranscriberChartMotion` in `design-system/tokens/theme.swift` carries these values as named roles and every chart reads them instead of numeric literals. Child 002 implements them in `TranscriberBarChart` and `TranscriberCalendarHeatmap` and every later chart follows the same roles.

- Load reveal: line and area clip reveal left to right over 1100 ms with cubic-bezier(0.85, 0, 0.15, 1).
- Bar stagger: bars grow from zero with a stagger that ends the whole set in about 1.2 s using the same easing.
- Heatmap sweep: columns sweep in left to right over 1100 ms, each cell fading and settling over 450 ms.
- Sparkline draw: draws over 900 ms with the same easing.
- Pie ticks: light up around the ring over 1.4 s ease-out.
- Hover crosshair and dot: spring with stiffness 300 and damping 30. The tooltip panel follows with damping 20, fades in over the `tooltipFadeIn` role and fades out over `tooltipFadeOut` after the 120 ms delay.
- Data and range change: values morph in place over 500 ms with the y domain tweening and rolling digits, no replay of the reveal.
- Loading: a skeleton with a diagonal shimmer before the reveal.
- Reduced motion: reveals go to zero or a short fade, bars snap, springs are skipped. Every chart reads `accessibilityReduceMotion` and never animates when it is on.

Chart roles are in `TranscriberTheme` and `tokens.json`: `chartGrid`, `chartAxisLabel`, `chartCrosshair`, `chartSeries` and the five-step sequential scale `chartSequential1` to `chartSequential5`. They use the app palette and never bklit's indigo series colour. `TranscriberChartMetrics` carries the chart geometry: the 40 point plot margin, 2 to 1 aspect, dashed grid at (4, 4) with five rows, 4 point bar and cell corners, the 2 point zero baseline, the 0.3 dimmed opacity, the 24 and 20 point heatmap cells, the 4 point gaps, the 12 point legend swatches and the chart card sizes. `DesignTokenExportTests` exports both the motion roles and the chart metrics in the Motion collection of `tokens.json`.

### Chart components

- `TranscriberBarChart` is a tier 2 organism in `design-system/organisms/bar-chart.swift` with the tested `TranscriberBarChartLogic`: bar layout, week and month aggregation, the nice y domain, seven x ticks, hover index, dimming, crosshair, tooltip, the reveal stagger, the 500 ms domain morph and the Reduce Motion snap. It follows Untitled UI's bar chart and bklit's chrome.
- Calendar heatmap: `TranscriberCalendarHeatmap` is a tier 2 organism in `design-system/organisms/calendar-heatmap.swift` with `TranscriberCalendarHeatmapLogic`: Monday to Sunday columns, padded week rows, numbered cells, the five-step sequential level, month paging for long ranges, focus tooltip, dimmed neighbours, streaks and the sweep. Its legend part `TranscriberCalendarHeatmapLegend` carries the Fewer words to More key. `accessibilityLabel`, `unitName` and `singularUnitName` let another count reuse the calendar. `TranscriberDateFormatting` in `date-formatting.swift` holds the shared month names, Monday-first column mapping and duration and day text.
- `TranscriberStatStrip` is a tier 1 molecule in `design-system/molecules/stat-strip.swift` for the period totals in four equal cells and the lifetime All time row in the inline layout.
- `TranscriberListRow` carries the meter, stat and percent accessories and a fixed title column for ranked breakdown rows. `TranscriberActionBar` carries an optional leading detail glyph before its detail line. `TranscriberPaneHeader` carries the breadcrumb form with history buttons and trailing accessories. `TranscriberNotice` carries the titled info card with a trailing quiet action.

---

## 4. COMPONENT TIERS AND OWNERSHIP

- **Atom.** A single control primitive with no dependency on a molecule: Button, Icon button, Text button, Badge, Update badge (`TranscriberUpdateBadge`), Field, Key cap, Switch, Divider, Avatar and their siblings in `design-system/atoms/`.
- **Molecule.** A small composition of atoms with one purpose: List row, Search bar, Notice (including the warning data-destination panel), Model uses (`TranscriberModelUseList`), Scope chip, Section header, Segmented control, Pane header, Model picker header, Search highlight and their siblings in `design-system/molecules/`. A molecule may use atoms and never an organism.
- **Organism.** A composed surface an app page places: Action bar, Action panel, Card, Player controls, List screen and their siblings in `design-system/organisms/`. An organism may use molecules and atoms. Dependencies never run upward.
- **Shared non-component helpers.** A layout container or formatting helper that draws no control of its own stays outside the tier folders and off the manifest: `TranscriberWordFlowLayout` in `flow-layout.swift` wraps word and filter chips for the Models page and the Insights word chip rows, and `TranscriberDateFormatting` in `date-formatting.swift` owns the shared month names, Monday-first column mapping, duration and day text.

The manifest `components.json` lists every shared component with its tier, Swift type, source file, variant axes, slots, parts, behaviour model, README anchor, HTML anchor, component folder page and dedicated gallery. Tier 1 means one configurable component whose enums are its variants. Tier 2 means a tested behaviour model plus a data-driven Root with named slots. The numeric tier never replaces the actual atom, molecule or organism folder. The extended catalog classifies each component by its real folder and dependencies.

Rules every lane follows:

- There is one owner per pattern. One shared component per pattern, never a page-local copy or a private style outside the design system.
- Slots and variants over copies. Add a named slot, a variant or a modifier input to the owner instead of cloning the view in a screen.
- Every shared view uses the `Transcriber` prefix and is listed in `components.json`.
- Every menu, dropdown and picker goes through `TranscriberActionPanel` or the shared menu panel. Never a native `NSMenu`, `NSPopUpButton`, SwiftUI `Menu`, menu-style `Picker`, `.contextMenu` or `.popover` where a panel belongs.
- Common actions stay always visible and clickable. Command-K stays the power path and no common action is reachable only through a shortcut menu. Return stays reserved for typing.
- Dark only. Accessibility, keyboard, focus, input method, undo and Reduce Motion behaviour stay intact.
- No em dashes and no semicolons in prose, docs, notes and copy. Fixtures are invented and carry no colleague name, real meeting title, email address or third-party image.
- Code follows the repository `sk-code` conventions: a module header, `MARK` sections, consistent naming, no dead code, and short inline reasons at non-obvious decisions that explain the durable why and never name a packet, task, requirement or acceptance id.

### Bounded action panels and picker fields

A host that bounds a whole `TranscriberActionPanel` passes `maximumHeight` in unzoomed points. `TranscriberActionPanelLogic.listHeight` keeps the filter field, back row, preview and footer visible while only the command list scrolls, never below `TranscriberListMetrics.minimumActionPanelListHeight`, and the list scrolls the highlighted action into view. This keeps the lower edge, filter row and footer inside a short floating surface such as global search.

`TranscriberSearchField` supports a `chrome` choice of `bare` or `boxed` and optional picker `keys` through the shared AppKit-backed field and `TranscriberSearchFieldPickerCoordinator`. The plain field takes submit, tab and empty-Escape callbacks, while the picker form takes only `keys`, so a callback cannot be passed where the picker branch would drop it. The picker delegate hands Up, Down, Return and Escape to its list only while no input method is composing marked text, so a picker inherits the shared field instead of keeping a private copy.

### Sheet footer

Sheets end in one fixed footer bar, `TranscriberSheetFooter`, with a raised `backgroundRaised` surface, a `list` tone hairline along its top edge, a caller height in unzoomed points and a horizontal inset in unzoomed points. The content row holds leading status text or a spacer and trailing buttons. A sheet uses the shared footer instead of rebuilding the bar around its actions.

### Component folders and galleries

Every manifest component has one folder `app/design-system/components/<name>/` with its `README.md` and the five headings: Anatomy, Variants and sizes, States, Keyboard and accessibility, Usage. The folder holds relative symlinks with Git mode 120000 to its real Swift source files in `app/native/sources/native-app/design-system/<tier>/` and to its dedicated gallery PNG in `app/assets/screenshots/components/dark/`. The real Swift files stay in the SwiftPM target, the links point from docs to code only, and the README embeds the gallery by its real relative path and links each Swift file by its real relative path.

### Columns browser and the stats line

The Columns browser in `design-system/organisms/meetings-folder-browser.swift` lays out its columns by role: a sole places column takes 268 points, every ancestor column caps at 220 points and the active level takes the remainder beside the 344 point preview or the 284 point compact preview. The same rule feeds the folder browser columns and keeps each level's selection and path.

The stats line family in `design-system/molecules/stats-line.swift` owns the quiet figures line and the Privacy switch. `TranscriberStatsLine`, `TranscriberPrivacyControl` and `TranscriberPrivacyNote` are the one copy on Meetings and the activity feed. The 12 point explanation anchors to the Privacy label, shows on hover and focus before toggling even while Privacy is off, names Cotypist, announces each change to VoiceOver and stays persistent as the note while Privacy is on.

### Meetings area shared component changes

The List row in `design-system/molecules/list-row.swift` adds the optional `subtitleLine` slot, a title-first stacked cell that puts the folder and match count under the title in `metadata` `textSecondary` at the 44 point `avatarRowHeight`, with `subtitleLineHighlights` fed by the shared search highlight. The title takes higher layout priority than the trailing accessory stack, so the avatar stack collapses to its count and the remaining accessories yield before the title truncates.

The Sort chip in `design-system/organisms/sort-chip.swift` composes `TranscriberSortChip.announcement(title:ascending:)` as `Sort: <field>, ascending` or `Sort: <field>, descending` for its label and `TranscriberSortChip.help(title:ascending:)` as `Sort by <field>, ascending` or `Sort by <field>, descending` for its tooltip from the same field and order parts, so the compact chip that hides the key words still announces the field and order together.

The Person card and Avatar stack triggers in `design-system/organisms/person-card.swift` draw a 1 point `borderStrong` ring under the pointer and a 2 point `accentText` focus ring while the card is open, focus returns to the source face when the card closes, and `TranscriberAvatarStack` collapses through `ViewThatFits` to one count carrying the meeting's total people under width pressure.

The Action panel in `design-system/organisms/action-panel.swift` exposes `TranscriberActionPanelLogic.checkedID(in:)` so an anchored choice menu starts keyboard focus on the row marked on before the first enabled row and Return keeps the current choice.

The Folder tile in `design-system/organisms/meetings-folder-browser.swift` leaves the empty plate unlabelled at every tier and the page's info line reads `0 meetings` through `FolderBrowserLogic.tileInfoLabel(_:)`, while VoiceOver still says Empty folder.

The Up next card, `FolderBrowserTodayLine` in the same file, shows the full time range above the event title, the labeled Capture mode trigger with checked choices, the Join action and the explanation naming an active recording when joining will not transcribe.

---

### Update badge, prompt key cap and blocker notice

The sidebar, Dictations empty state and blocked surfaces share three component variants, each owned in the design system and linked from its component folder page.

- **Update badge.** `TranscriberUpdateBadge` in `design-system/atoms/update-badge.swift` is the one update capsule: a compact text badge with no glyph, a single word in `onAccent` at `metadata()` bold inside an `accent` capsule. Axes: `state` (`available` reads Update, `ready` reads Ready), `destination` (`about` for an app update, `models` for a cleanup model update) and `size` (`label` or `indicator`, where the indicator trims the horizontal padding from `spacing8` to `spacing6` so the Settings row can give the badge less room before its label truncates). `TranscriberUpdateBadge.Status` derives the state, destination, copy, route, accessible name and help once for the sidebar badge, its tooltip, the collapsed dot and the Settings page. The badge is its own button beside the Settings label and opens About for an app update or Models for a cleanup model update. See [Update badge](./components/update-badge/README.md).
- **Prompt key cap.** `TranscriberKeyCap` in `design-system/atoms/key-cap.swift` keeps `inline` as the default for every existing shortcut hint and adds `prompt`: the raised cap with a two point lip, `cornerSmall` radius, `surfacePrimary` fill and `listBorder` edge. The empty Dictations page sets the configured dictation binding in a prompt cap inside the hold-and-speak sentence and announces the binding and the hold or press behaviour together. See [Key cap](./components/key-cap/README.md).
- **Blocker notice.** `TranscriberNotice` in `design-system/molecules/notice.swift` adds `Presentation.blocker`: a raised 472 point card on `backgroundRaised` with a `surfaceBorder` hairline, `cornerMedium` radius, leading status glyph, semibold title, secondary message and optional primary action. See [Notice](./components/notice/README.md).

### Empty states and the compact rail

- `TranscriberEmptyState` stays the one borderless empty component. Empty People, Dictations, Meetings and Dictionary share it with exact copy, pair a primary action carrying its key cap with a secondary action where two routes exist, and defer stats, filters and tips until data exists.
- `TranscriberCreationActions` in `design-system/molecules/creation-actions.swift` owns the shared New meeting with its Command-N key cap and Import audio pair, including their titles and shortcut, for the empty Meetings library and the empty People page. Both pages consume it inside the `TranscriberEmptyState` action slot, so no page-local button pair or copy lives in page logic. See [Creation actions](./components/creation-actions/README.md).
- The Dictations, People, Insights, Models and About page headers share one full-width `TranscriberPaneHeader`: a leading icon, the `paneTitle` role, `TranscriberPaneHeaderMetrics.pageHeight` at 55 points, `TranscriberPaneHeaderMetrics.pageInset` at 24 points, a bottom hairline and a trailing chip or control slot. No library page hand-rolls a header stack.
- The pristine Meetings library presents its Command-K panel through the shared `TranscriberActionPanelState.overlay(root:panel:)` builder, which resolves the open page, filter and selection from the root sections and routes the chosen row back through the state. No page keeps a private overlay or `TranscriberActionPanel` assembly.
- The compact Meetings rail uses `MeetingsCompactRailLogic` in `meetings-list-layout.swift`: at narrow detail widths one title-first list level sits beside the 243 point preview, the preview hides before titles squeeze, the path keeps the whole scope, and the footer carries the total, Open meeting, Ask and Actions. An explicit Columns choice stays available with horizontal navigation. Its compact and preview thresholds scale through `TranscriberMetrics` with the live zoom factor like `DashboardWindowLayout.usesCompactSidebar`, and expose an explicit factor overload for tests.
- The pristine Meetings library uses `MeetingsEmptyLibraryLogic`: one merged empty pane beside the 252 point folder column, All meetings selected, folder creation kept, unavailable history, sort and scope tools hidden and the saved view preference untouched until the first meeting exists.
- Board ledger: the six audit-experimental boards are recorded as child `007-sidebar-empty-and-experimental` rows in `specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json`.

### Folded chat components

The chat answer surface keeps twelve shared components folded out of the former ai-elements-swift package, each registered in the manifest with its component folder and gallery. They read the shared chat theme through the `chatTheme` environment key, so the host zoom and ink reach them like every other component.

- **Phosphor icon.** `TranscriberPhosphorIcon` in `design-system/atoms/phosphor-icon.swift`. See [Phosphor icon](./components/phosphor-icon/README.md).
- **Shimmer.** `TranscriberShimmer` in `design-system/atoms/shimmer.swift`. See [Shimmer](./components/shimmer/README.md).
- **Disclosure.** `TranscriberDisclosure` in `design-system/molecules/disclosure.swift`. See [Disclosure](./components/disclosure/README.md).
- **Activity row.** `TranscriberActivityRow` in `design-system/molecules/activity-row.swift`. See [Activity row](./components/activity-row/README.md).
- **Reasoning.** `TranscriberReasoning` in `design-system/organisms/reasoning.swift`. See [Reasoning](./components/reasoning/README.md).
- **Source passage.** `TranscriberSourcePassage` in `design-system/molecules/source-passage.swift`. See [Source passage](./components/source-passage/README.md).
- **Message.** `TranscriberMessage` in `design-system/molecules/message.swift`. See [Message](./components/message/README.md).
- **Attachment.** `TranscriberAttachment` in `design-system/molecules/attachment.swift`. See [Attachment](./components/attachment/README.md).
- **Attachment preview.** `TranscriberAttachmentPreview` in `design-system/molecules/attachment-preview.swift`. See [Attachment preview](./components/attachment-preview/README.md).
- **Tool.** `TranscriberTool` in `design-system/molecules/tool.swift`. See [Tool](./components/tool/README.md).
- **Markdown box.** `TranscriberMarkdownBox` in `design-system/organisms/markdown-layout.swift`. See [Markdown box](./components/markdown-box/README.md).
- **Markdown response.** `TranscriberMarkdownResponse` in `design-system/organisms/markdown-response.swift`. See [Markdown response](./components/markdown-response/README.md).

---

## 5. THE SHARED SEARCH HIGHLIGHT

`TranscriberSearchHighlight` and `TranscriberSearchHighlightLogic` in `design-system/molecules/search-highlight.swift` are the one search highlight treatment of the app. Every search surface routes its matches through this component. Children 001 to 010 replace the remaining screen-private helpers on the surfaces they own as they land, so no screen, table cell, layout or chat view keeps its own matching or tint implementation.

- One background role `searchHighlight`, Mist at the hover tint over the palette. It replaces the earlier private pair and is exported to `tokens.json`.
- One foreground `textPrimary` at medium weight. Title, subtitle, excerpt, note, answer and block text draw the same treatment.
- Term extraction keeps words of 2 or more letters or digits, lowercases them, deduplicates them, sorts longest first and adds whole joined tokens alongside their parts.
- Matching is case-insensitive and diacritic-insensitive. Ranges that overlap, touch or sit across one joining mark (hyphen or apostrophe variants) merge into one run.
- The logic accepts plain queries, explicit match ranges and existing attributed content. It preserves links, inline markdown styles, grapheme boundaries and selection while applying the one treatment.
- Core FTS5 marker parsing and match counts stay in `transcriber-core` free of SwiftUI dependencies.
- `TranscriberMatchCount` in `design-system/molecules/search-bar.swift` owns the one count formatter and wording: `1 match` and `N matches`, a bar total and a row accessory, in a fixed trailing column where a board shows one. Counts distinguish occurrences from records, count each visible item once and never count a title twice.
- Selection plates, citation highlights and playback line tints are separate states and never imitate a search match. Ordinary syntax styles and text selection stay outside the highlight contract.

Search highlight has a component folder, a README entry, an HTML anchor and a dedicated gallery. The chat answer, Find in chat, slash search and skills manager route every match through it and count matches with `TranscriberMatchCount`.

---

## 5a. CHAT WINDOW LAYOUT

The separate chat window has one layout rule measured against the full window width through `TranscriberChatLayout` and `ChatPopoverMetrics`.

- History column: 268 points wide, with a 42 point search row, day headings from `TranscriberListSectionHeader`, two-line rows whose 13 point semibold title, opted into through the row's `titleWeight` slot, sits above an 11 point secondary meta line such as `2 messages · 09:34`, and a fixed 36 point footer action bar with the count, Actions and the Command-K key cap. Other `TranscriberListRow` consumers keep the default medium title weight.
- Reading column: at least 420 points wide. The empty pane invites a question with the chat glyph, `What would you like to know?` and `Use @ to add a meeting or / to choose a skill.` At short heights the glyph is dropped before the 44 point composer gives up any room.
- Inspector: 300 points wide through `TranscriberSidePanel`, with the `This chat` live scope badge in the header, an Esc key cap before close, the Meeting context picker with the Search saved meetings switch directly beneath it, Model, Thinking when the model supports it, Creativity with Provider default as a distinct unset state and its slider only under Custom, Instructions at 86 points, the privacy notice and the Reset and `Use for new chats` footer actions.
- Docking: the inspector docks only when 268 points of history, 420 points of reading and the 300 point panel fit together, at 988 points and wider. Below that width and in the floating panel it overlays while history hides temporarily so the reading column keeps 420 points. The overlay draws the light `chatScrim` role over the reading area with outside-click and Escape dismissal, keeps Tab inside the overlay, and restores the sidebar, scroll position and Settings trigger focus.
- Model picker: the pinned current model line above the results is `TranscriberModelPickerHeader` in `design-system/molecules/model-picker-header.swift`, shared by the composer model chip and the settings inspector.
- Menus and lists: the slash list is a `TranscriberActionPanel` with the Insert skill header, the live `Keep /<query>` label such as `Keep /sum` for `/sum`, and the Esc key cap, ranked rows marked with the shared highlight, whole rows at rest and a fixed footer. Send is suppressed while the list is open and Return inserts a choice for review. Every menu stays on `TranscriberActionPanel` or its shared trigger.

---

## 6. STATE AND ACCESSIBILITY

Every interactive component names its rest, hover, pressed, focused, focused plus invalid or selected, disabled and selected states. Focus is the shared two point `accentText` ring outside a two point gap and never relies on the system ring. Disabled ink is `textTertiary` applied once. Toggles are the only controls that keep a selection. An error is shown beside the control with a persistent label, a correction message linked to the input for assistive technology and a state that never relies on colour alone.

Each control keeps its native keyboard, focus, input method, selection and undo behaviour. Menus follow the WAI-ARIA menu pattern, lists the listbox pattern, tabs the tab pattern. VoiceOver reads the control's name, value and state in order and never reads decorative glyphs or spinners that accompany spoken status. Reduce Motion is honoured by every animation.

---

## 7. RENDERING AND REVIEW

- The screenshot harness renders the reference from invented fixtures only, in Dark at 100 percent zoom, through `TRANSCRIBER_SCREENSHOT_RENDER=1` and a synthetic `CFFIXED_USER_HOME`. It writes dedicated galleries under `app/assets/screenshots/components/dark/` and screens under `app/assets/screenshots/screens/dark/`.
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
- No bypass of `TranscriberActionPanel` for a menu or dropdown.
- No unexported theme role or unexplained literal exception, and no ratchet pass by moving numbers into unscanned helpers.
- The regenerated token export and generated docs match their sources.
- A Mistral review of component architecture, code style following `sk-code`, and code comments is recorded with its findings closed.

---

## 8. Meeting page

The approved Meeting page is one page for reading, listening, recording and processing. Its shared sizes live in `MeetingPageMetrics` in `design-system/tokens/meeting-page-metrics.swift`: 104 point header, 720 point reading width, 760 point content column, 624 point narrow column, 344 point context rail, 68 point recording bar, 960 point processing banner, 760 point processing notes, 760 point narrow breakpoint, 118 point transcript speaker column and 58 point player card. The same metrics hold the notes reading scale and vertical rhythm, from the heading sizes and the heading, list and box gaps to the paragraph and blank-line metrics the reading surface and `MarkdownRichTextEditor` read. The Time link atom, `TranscriberTimeLink`, is the one source-time control. The page composes `TranscriberPathBar`, `TranscriberAvatarStack` with `TranscriberPersonCard`, `TranscriberCard` with `TranscriberPlayerControls`, `TranscriberUnderlineTabs`, `TranscriberContextRail`, `TranscriberTranscriptTurn`, `TranscriberDecisionRow`, `TranscriberActionItemRow`, `TranscriberTimeLink`, `TranscriberRecordingBar`, `TranscriberPaneHeader`, `TranscriberSegmentedControl`, `TranscriberNotice` and `TranscriberActionBar`.

Search highlight consumption on the meeting page uses only `TranscriberSearchHighlightLogic` and the shared `searchHighlight` role for transcript find and the notes search target. The playing transcript row uses `backgroundRaised`, a citation keeps its own surface and a selection plate stays the list selection role. None of those states imitates a search match.

The Context rail derives its People talk time from stored speaker durations, its Chapters from notes source-time markers and its related meetings from folder siblings or shared people, all read-only. Its meter hides when no durations exist. The processing banner uses `ProgressStatusRow` so the transcription row shows a determinate bar and count only from reported processed audio seconds and otherwise stays indeterminate with no made-up fraction. Below 760 points the context rail hides, the sidebar becomes the 68 point rail and the page draws one pane.

Use Design system tokens only. The meeting page adds no chart, no native menu, no light mode and no cloud flow.


---

## 9. NOTES BLOCK EDITOR

The meeting notes surface is one always-editable block editor with no edit mode. It is built after the meeting page on the 011 foundation commit and replaces the mode-based rich text editor. The approved design is the nine notes-editor boards in `proposals/astra-2026-12-19/notes-editor/` and operator amendment A7.

### Engine decision

The engine is one TextKit 2 text view for the whole notes document: `NSTextView` built from `NSTextContentStorage` and `NSTextLayoutManager` inside an `NSScrollView`. One text view gives continuous selection across blocks, native marked-text input composition and one undo manager for cross-block edits without coordinating multiple first responders. The rejected alternative is a vertical stack of per-block text views, which simplifies dragging each block but forces selection, focus, input method and undo to be coordinated across editors. The riskiest part is preserving Markdown, source links and selection through cross-block edits and undo. The pure `NotesBlockDocument` keeps every block's exact source slice outside the view, unmodeled constructs serialize unchanged, modeled edits touch only their slice, and the editor registers each compound block edit as one undo group. The spike and its result are recorded in the packet scratch engine-spike record before the real editor was built.

### Markdown round trip

Stored notes remain the only persistence: paragraphs are plain text, headings `#` to `###`, lists `-` and `1.`, quotes `>`, callouts `> [!NOTE]`, dividers `---`, code fences triple backticks, toggles HTML `<details>` with `<summary>`, bold `**bold**`, italic `*italic*`, underline `<u>`, strikethrough `~~strike~~`, inline code single backticks and links `[label](url)`. The proposed extensions are `<span data-color="amber">` for color and `<a id="b7"></a>` for stable local block links. Tasks store `- [ ] Draft release note @owner(avery-quinn) @due(2025-10-09) [08:41](#t=521)` with `[x]` checked, deriving owner groups, order and progress without changing stored Markdown. Transcript inserts use a quote and the same seek link. Fixtures, template outputs, raw transcript fallbacks, CRLF line endings, setext headings, tables, nested and loose lists, raw HTML, images, escaped pipes, hard breaks and mixed markers round-trip byte for byte in the corpus tests. Unmodeled constructs keep their exact source slice.

### Components and patterns

- **Notes toolbar.** `TranscriberNotesToolbar` with `NotesToolbarModel` is a tier 2 organism: a 40 point raised bar in the 760 point column holding Undo, Redo, block type through the action panel, the inline marks, the block commands, Insert timestamp, Improve and Ask, with the `More formatting` overflow at the 624 point narrow column. Common actions stay always visible and clickable, Command-K remains the power path and Return stays reserved for typing.
- **Selection bubble.** `TranscriberSelectionBubble` with `SelectionBubbleModel` is a tier 2 organism: a 460 point floating bubble holding the block type, marks, Ask and the writing skills Improve writing, Proofread, Shorten and Make action item.
- **Block handle.** `TranscriberBlockHandle` is a tier 1 molecule with the `+` Insert block and grip controls revealed on hover or focus, a drag source and keyboard Move to alternative.
- **Page actions.** `TranscriberPageActions` is a tier 1 molecule for the always-visible 48 point action row beside the meeting tabs, on the transcript tab and in the All meetings list.
- **Action item row and time link.** `TranscriberActionItemRow` gains the editable block variant with fixed 120 point owner and 90 point due chips plus a timestamp chip, and `TranscriberTimeLink` gains the compact chip variant used by timestamp links and chips that seek the saved recording player.
- **Action bar.** `TranscriberActionBar` keeps the shared 38 point height and adds the saved status treatment (`Saving` then `Saved on this Mac` after readback) and board 9 footer key caps.
- **Action panel.** `TranscriberActionPanel` gains the block action menu rows (Turn into, Color, Duplicate, Move to, Copy link to block, Delete, Ask about this block, Improve), the Turn into and More types pages, and the two-column slash inserter with Meeting, Text, Lists and Other blocks groups. Every dropdown, submenu and picker still opens through the shared action panel.
- **Suggestion card.** `NotesSuggestionCard` shows the skill title, provider label such as `Ask · On this Mac`, proposed text and the quiet Discard and primary Accept actions, with pending and error notices and Retry.

### Search highlight separation

The notes search target renders matched ranges through 011's shared `TranscriberSearchHighlight` logic and `searchHighlight` role with `TranscriberMatchCount` wording. Selection plate, citation highlight and playback row tint keep their own roles and never imitate a search match. No private tint helper exists in the notes editor files.

### Motion and Reduce Motion

Motion values live in `NotesBlockMotion` and `NotesEditorMetrics`: handle and bubble reveals, panel fades, the 1 degree drag preview tilt, drop indicator movement, block reorder, suggestion card transitions and auto-scroll. With Reduce Motion on every duration collapses to zero, the preview does not tilt, the drop indicator stays a plain 1 point line and scrolls snap, while every function stays the same. `NotesEditorMetrics` holds all board geometry in unzoomed points.

### Dark theme rules

The notes editor uses the one Dark appearance: raised surfaces, list borders, semantic text roles and the shared focus ring. The Ask suggestion and writing skills use the app's own Ask model configuration through an injectable generator, with no network client of their own and everything local to this Mac.

---

## 10. ONBOARDING SURFACES

The first-run onboarding window is 800 by 560 at 100 percent with one Dark appearance. It shows seven steps in six views: Welcome, Speech model, Shortcut, the shared Permissions and Meetings view, Try it and Finish. The dictation and meetings flow lights all seven rail rows with `1 of 7` through `7 of 7` and `4–5 of 7` while Permissions and Meetings share one view.

- **Layout.** A 195 point Setup rail plus its 1 point `listHairline` sits left of a 604 point content column with 32 point horizontal padding and a 540 point inner column. Each view opens 40 points from the top with a 24 over 14 heading, 8 point gap, and 32 point gap to its content. Every view ends in the 71 point setup action bar with 32 point side padding, a 12 point gap, a 32 point control height, 8 point corner radius and 12 point horizontal button padding.
- **Tokens in use.** Page `backgroundBase`, raised panels and the footer `backgroundRaised`, selected cards and the current rail row `surfaceSelected`, controls `surfacePrimary`, hairlines `listHairline`, card and control borders `surfaceBorder` and `borderStrong`, primary fill and selection edge `accent`, ink on accent `onAccent`, text roles `textPrimary`, `textSecondary`, `textTertiary` and `listAsh`, live dot and waveform `recording`, granted state `success` and `successText`, and errors `destructiveText`. Unselected check boxes use `backgroundBase` fill with a `listIron` edge. No raw hex value or literal colour sits in onboarding or its components. The onboarding-specific type weights (`bodyMedium`, `calloutMedium`, `calloutSemibold`, `captionSemibold`, `title2Semibold`) and the `setup` length roles are exported in `tokens.json`, and shared spacing, radii and glyphs come from `TranscriberTheme`.
- **Type.** Inter throughout: 24 semibold at 30 point line height with -0.6 point tracking for the setup title, 14 regular at 20 point line height for the setup subtitle, 14 semibold for card and section titles, 13 semibold for row titles and primary labels, 13 medium for secondary copy, 12 regular, medium and semibold for labels, helper text, chips and metadata, 20 medium at 26 point line height for the practice transcript, and 18 over 11 medium for the enlarged key cap. No weight above semibold.
- **Motion.** View transitions use `TranscriberMotion.perform(.easeInOut(duration: 0.2))`, permission status changes use `TranscriberMotion.animation(.easeInOut(duration: 0.25), reduceMotion: reduceMotion)`, and the practice timer and live waveform update only while listening. `accessibilityReduceMotion` freezes the waveform to its static envelope and removes transitions and press feedback.
- **Components.** `TranscriberSetupSteps` (Setup steps, tier 2, `TranscriberSetupStepsModel` and `TranscriberSetupStepsLogic`) owns the rail and its 195 point metrics. `TranscriberKeyCap` adds the chip and preview styles and the pressed state, and `TranscriberShortcutHint` forwards its style and spaced glyphs. `TranscriberListRow` adds the `setup` layout with 64 point rows, trailing status and action accessories and the `trailing` slot, and the 68 point `setupControlRowHeight` for a row carrying an inline control such as the meeting start choice. `TranscriberPaneHeader` adds the `setup` heading style. `TranscriberActionBar` adds the `setup` 71 point footer. `TranscriberFieldStyle` adds `SetupMetrics` for the 36 point name field with an 18 point leading glyph and keeps the shared boxed focus ring while focused. `TranscriberSegmentedControl` adds the `setup` size with the 28 point segment and 3 point well. `TranscriberCard`, `TranscriberNotice`, `TranscriberButtonStyle` and `TranscriberIcon` are used unchanged.
- **Onboarding views.** Welcome uses four selectable use-case cards in a 540 point two-column grid with multi-select semantics and an Everything toggle that restores the prior selection. Speech model compares two speech models with size, language and speed and shows the real download snapshot as percentage, 6 point track, byte line, time left, pause and the continue-while-downloading line, with ready, paused and failed retry states. Shortcut teaches the dictation shortcut with the enlarged key caps that fill as keys are pressed, left and right modifier names, release to set, Escape to cancel and the supported key chips. Permissions and Meetings shares one view with `TranscriberListRow` permission rows from `OnboardingPermissionGate`, purpose lines, Allowed or Off status, `Allow access` and waiting states, plus the Meeting setup card with the `Ask me` and `Manual` segmented control that persists to the meeting prompt preference and never starts a recording. Try it pairs the live microphone level with the provisional transcript, timer, device name, held shortcut cap and a `TranscriberNotice` discard line, and never saves the practice. Finish shows `You’re ready, <name>`, the Quick reference card of workflow shortcuts with chip caps, the ready model line and `Open Meetings`.
- **Mobbin patterns and original gaps.** The flow adopts the approved Mobbin patterns per step: selectable cards with a disabled Continue until valid, calm waiting copy, key caps as the teaching object, permission priming with the persistent On this Mac privacy block and the inline sentence setting, live practice feedback and a ready screen with next actions. It avoids accounts, upsell, trials, team invites, pre-ticked data-sharing toggles and anonymous dot rows. The three original gaps are built as approved: the model download screen, the shortcut recording field with filling caps, and the macOS Accessibility and Screen Recording permission rows with waiting states and recovery.

---

## 11. LIBRARY PAGE COMPONENTS

The library pages add two shared components and extend five existing ones. `Line-numbered editor` (`TranscriberLineNumberedEditor` and `TranscriberLineNumberedEditorLogic`) draws the Templates Output layout with a line-number gutter, a monospaced native editor and an optional error line band. `Sample notes preview` (`TranscriberSampleNotesPreview`) draws the reading-type sample notes card with title, date, the shared Avatar stack's decorative reading part `TranscriberDecorativeAvatarStack` on `TranscriberBrowserMetrics`, and attendee names, Summary, numbered Decisions and checkbox Action items with owners and dates.

The updated components keep their own contracts: `List row` gains the below-title subtitle slot for template metadata, `Tag group` renders the count trigger (`3 tags`) as a shared `countTrigger` style that opens the full-name keyboard panel, `Editable table` reserves the check gutter in every row so bulk selection never shifts columns and aligns a folded meeting date under its column, `Action bar` carries the primary Escape cancel hint and drops its secondary action first when tight, and `Notice` carries the error repair action as an outlined button. The shared search highlight on People names, Dictionary word and replacement cells and Dictations row text, and the one `TranscriberMatchCount` style in the fixed trailing column, follow section 5. Dark only, local only, and every menu remains the shared Action panel or Menu panel.

---

## 12. FLOATING SURFACES

The floating surfaces (call notices, the Meeting now overlay, the notch instruction and its preview, the recording indicator style picker and the Quill answer panel) share one token role map, one type ramp and one set of component metrics. No new colour role was required: every board maps to an existing `TranscriberTheme` role and the token export stays unchanged.

### Token role map

- Backgrounds: the notice and overlay cards use `backgroundRaised` with a 1 point `surfaceBorder` edge over `backgroundDeep` or `backgroundBase`. The notch instruction panel uses `backgroundBase`, and the Quill answer panel uses `backgroundDeep`. The style picker rows use `surfacePrimary` with `surfaceBorder`, and the preview fields use a `listIron` to `surfaceSelected` gradient with a `listBorder` edge.
- Text: titles and primary labels use `textPrimary`, messages and explanations use `textSecondary`, metadata and placeholder marks use `textTertiary`.
- Actions: primary actions use `defaultAccent` with `onAccent`. Secondary bordered actions use `surfacePrimary` with `surfaceBorder`. Quiet actions use no resting fill.
- Status: the timed countdown strip uses `info` and turns to `warningText` in the final three seconds. The review lead line uses `warningText`. Recording dots, waveforms and the classic recording capsule use `recording` with `textPrimary` controls.
- Focus: the shared focus ring is 2 points of `accentText` outside a 2 point gap. The selected style row uses a 2 point `defaultAccent` inset border so selection and focus never look the same.

### Type, spacing and radii

- Type: call notice titles are 14 semibold over a 12 regular message with 12 medium actions. The Meeting now title is 24 medium (`title1`) with a 14 body status line and a 14 semibold Capture label. The notch review request is 13 medium with a 13 semibold Review needed lead line. The Quill answer is 14 regular on a 21 point line height under a 12 regular question. The picker title is 18 medium (`title3`) with 14 semibold row names and 12 regular descriptions.
- Spacing: call notice padding is 16 with 12 before the action row. The Meeting now card inset is 28 with 24 points of outer clearance and 12 between blocks. Quill uses a 16 point inset, a 10 point question gap, a 12 point footer gap and a 26 point footer. The picker row is 166 points high with a 12 point gap between preview fields.
- Radii: call notice cards 12, the Meeting now card 20, the Quill panel 16 bottom corners, the picker rows 12, preview fields 8.

### Motion

The floating surfaces add no new motion. The notch preview collapse keeps its 0.2 second ease-in-out that Reduce Motion skips, and the style picker previews are static. Countdown and Undo remaining times update once per second with tabular digits.

### Components

- Call notice: `TranscriberCallNotice` with `TranscriberCallNoticeLogic` in `design-system/organisms/call-notice.swift`.
- Capture mode switch: `MeetingCaptureModeSwitch` with `MeetingCaptureModeControl` in `design-system/molecules/capture-mode-switch.swift`.
- Meeting now overlay: `MeetingNowOverlay` with `MeetingNowLogic` and `MeetingNowMetrics` in `design-system/organisms/meeting-now-overlay.swift`.
- Notch instruction: `NotchLiveInstructionView` with `NotchInstructionLogic` in `design-system/organisms/notch-instruction.swift`.
- Quill answer panel: `QuillAssistantView` with `QuillAssistantLayout`, `QuillAssistantContent` and `QuillAssistantFooter` in `design-system/organisms/quill-answer-panel.swift`.
- Recording indicator style picker: `RecordingIndicatorStylePicker` with `RecordingIndicatorStyleLogic` and `RecordingIndicatorStyleMetrics` in `design-system/organisms/recording-indicator-picker.swift`.

---

## 13. SETTINGS, SHORTCUTS, MODELS, ABOUT AND SIDEBAR PATTERNS

- **Settings search.** One named header shows the query and total, one source group heading per tab carries its tab path and count, and Return target and Clear hints sit beside the `TranscriberKeyCap` glyphs. The first hit renders the same `TranscriberSettingDefinition` and `TranscriberSettingControl` as its tab, reporting the actual missing grant with one Review access action and the readable model value with its destination such as View local models. The setting control's label reason and inline Review access recovery come from `TranscriberSettingAvailability` slots shared with the settings rows and shortcut rows. Shortcut results carry scope, On or Off availability, key cap and parent group. Matching text draws the shared `TranscriberSearchHighlight`. The shortcut search reports its filtered row count through `TranscriberMatchCount`, while the header total, source group headings and Shortcuts footer count result records (`7 results`, `path · N`, `N shortcuts`).
- **Settings tabs.** General permission rows explain which actions need the microphone beside their labels, destructive history clears name their scope and what survives, and the sync label leads with the data type. Dictation locked values stay legible and state their unlock reason and model route. Meetings places the summary provider, the amber `TranscriberNotice` destination disclosure naming transcripts, notes and participant names and the Meeting context state above the provider credentials, adds one Jump to section `TranscriberActionPanel` trigger, reads the mic bleed threshold as a percent and groups muted apps under a Muted apps disclosure with its count. Appearance wraps its icon grid with visible focus and accessible names, shares one hover-shortcut availability rule between the form and search, and trims preview margins. Experimental groups Computer Use with its planner enablement, separates backend readiness from alternative setup and keeps the Quill prerequisite in the label column.
- **Shortcuts.** Global rows carry their own enablement switch, availability word, reason and Review access recovery action. Binding edit stays separate from activation. The amber conflict count jumps to and focuses the conflicted row, which names the competing fixed action and offers Replace shortcut. Fixed availability reads quietly in its own column. Search results draw the shared highlight, the filtered count uses `TranscriberMatchCount`, the footer counts the listed rows, and Escape cancels capture before clearing search.
- **Models.** The inspector lists every feature sharing one download through `TranscriberModelUseList` and keeps the per-category status column independent. Changing the active use stays separate from guarded removal, which confirms the shared file, affected features and disk space. Download progress appears once in the list and once in the pane with transferred size and the precision unlock reason. The update notice names the installed build as the alternative. Model variant, language and precision share one field column, destructive actions sit in their own group, and each chip chevron has a distinct target. The shared `TranscriberPopUpButton` language contract opens the panel on its checked value, fits whole rows, indicates scrolling and traps focus, and Settings and Models render it through `TranscriberSettingControl`. System Language reads System in the row with the full resolved language on a second pane line.
- **About, notices and sidebar.** The sidebar Settings row opens the Settings page like any other destination and is selected while it is open. It stays on one line beside the compact `TranscriberUpdateBadge`, which is its own button that opens About for an app update or Models for a cleanup model update through the shared `TranscriberUpdateBadge.Status` rule, and is named View available update for an app update. About uses `TranscriberPaneHeader`, one version block naming the available and installed versions with an Open updater action calling the existing updater, a compact Support card and a Local data and licenses card, with full credits behind Acknowledgements. The notices sheet pins Done with a comfortable target, names the current section in its header, adds a `TranscriberActionPanel` jump menu and distinguishes external Open links from inline disclosures.


## 14. PAGE HEADER ACTION BAR AND PEOPLE TABLE

- **Action bar as page header.** A list page's `TranscriberActionBar` is its first row, never a bar along the bottom edge. `TranscriberActionBarPlacement` sets the surface: `header` paints `backgroundBase` with no rule so the bar and the search row or pane header beneath read as one header block, `headerWithRule` adds a bottom hairline on a page with no header row of its own, and `footer` keeps the raised fill and top hairline for global search, the meeting page and the chat history column. The dashboard draws the bar once along the top of the detail column. The label uses `calloutSemibold`, the 13 point secondary heading role, and scales once with the zoom. `TranscriberActionPanelOverlay` takes the same placement so the Command-K panel drops from a header bar's Actions button and rises over a footer bar.
- **People columns.** The meetings count right-aligns in a column measured from four digits, and the voice column is measured from its widest label so the play button and waveform line up on every row. The table width leaves room for an always-visible scroller, so the selection plate stays inside the list edges. Last met reads the newest meeting the person is linked to by any route, the same set the count and the folded list read.
- **Folded meetings.** A person's meetings fold out under a 1 point indent guide, their dates start in the Last met column in its value type, and a `showMore` child row names how many remain and folds out the next twenty.
- **Hand-set email.** The email cell edits in place like the name and the Actions panel carries Edit email. A malformed address keeps the field open with an inline error under the row. A hand-set address is stored as the person's own identifier, calendar sync never replaces it, and its source chip reads Manual. Clearing the field removes it.
- **Templates layout.** The template list takes about a quarter of the page between 270 and 320 points, and the editor column is capped at the editor measure and centred in the space beside it, with 24 point page margins and a 16 point top inset.
