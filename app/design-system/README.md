---
title: "Skilled Transcriber Design Reference"
description: "Visual reference for Skilled Transcriber's one Dark appearance, design tokens, brand assets and current UI constraints."
trigger_phrases:
  - "Skilled Transcriber design reference"
  - "design system tokens"
  - "visual language"
  - "brand assets"
importance_tier: normal
contextType: general
version: 1.0.0.0
---

# Skilled Transcriber design reference

> Visual reference for the one Dark appearance, the design tokens, brand assets and current UI constraints.

---

## 1. OVERVIEW

Open `design-system.html` in a browser. It is a visual reference of the one Dark appearance. It loads the repository’s bundled Inter fonts locally; no remote font service is used. The **Dashboard & Notch Patterns** section records the UI work in PR #584, updated October 8, 2026.

For a local preview, run the server from the repository root:

```sh
cd app && python3 -m http.server 8767 --bind 127.0.0.1
```

Then open [the local preview](http://127.0.0.1:8767/design-system/design-system.html#typography).

---

## 2. STYLE REFERENCE

Skilled Transcriber is Dark only, and Dark follows one measured Style Reference, Raycast. The reference, with its source page, sits in [`styles/raycast/`](./styles/raycast/), and [`styles/mapping.md`](./styles/mapping.md) maps every token to its `TranscriberTheme` role, with the text hierarchy, the accent decision, the contrast table and a ledger of every Raycast rule as applied, adapted or not applied. Read the mapping before choosing a color, radius or depth. `TranscriberModeStyleTests` reads its role map and fails when a theme value drifts from it, so a changed value changes the map in the same commit. The Light, Follow System and Ultra Dark modes and their Granola and Warp references were removed.

The Veil port maps its concepts onto these same tokens in the Veil rows of [`styles/mapping.md`](./styles/mapping.md). [`styles/veil-provenance.md`](./styles/veil-provenance.md) records the licence basis, the operator decisions that bound the port and the one-line provenance notice every ported file carries. The motion and artwork tokens in section 9 of `TranscriberTheme` serve the ported overlay artwork only. Chrome keeps the colour roles and `TranscriberMotion`.

---

## 3. TOKEN TIERS

The theme has three tiers. `TranscriberPalette` holds the raw values, `TranscriberTheme` names what each one means, and a component's own `Tokens` or `Metrics` enum holds its local sizes. A screen reads the semantic roles only. A raw hex value lives once, in the palette, and [`styles/mapping.md`](./styles/mapping.md) section 8 records the arrangement, the two rules that keep the tiers apart, and the pane-title, control-height, hairline and icon roles the audit found missing.

[`tokens/tokens.json`](./tokens/tokens.json) publishes the same tokens in the W3C design tokens format, laid out as four Figma variable collections: Primitives, Roles, Metrics and Motion, where Motion holds the `chrome` and `chart` groups. Roles alias their primitive, and a translucent or derived role carries its resolved value. Lengths are at actual size, because Figma has no zoom. The Metrics collection also carries the `motion`, `easing` and `artwork` groups the ported overlay artwork reads. Swift stays the source: `DesignTokenExportTests` builds the file from the theme the app resolves and fails when the committed file differs, printing the command that regenerates it. So a theme change and its token change land in one commit, as the role map does. No Figma file exists yet, so nothing imports it today.

---

## 4. CURRENT VISUAL LANGUAGE

Inter is the app-wide text family, as the Raycast Style Reference sets it.
Use `TranscriberTheme.font` and semantic typography helpers in SwiftUI; use
`AppFonts` in AppKit. This includes onboarding, chat, settings and auxiliary
surfaces. Phosphor icons draw as SwiftUI vectors through `TranscriberIcon` and its stored-name
wrapper `TranscriberStoredIcon`. Code retains a system monospaced font, and rendered answers draw
inline code through the 14 point monospaced `inlineCode` role. The bundled regular,
medium, semibold, bold, italic and bold italic faces use shared registration and caching,
never per-render I/O.

| Role | Size / weight |
| --- | --- |
| Page title | 24 medium |
| Section title / smaller title | 20 / 18 medium |
| Pane title | 15 semibold |
| Headline | 14 semibold |
| Reading | 16 regular; maximum column 720pt |
| Body / settings label | 14 regular |
| Callout | 13 regular |
| Helper / warning | 12 regular / medium |
| Settings group heading | 12 semibold |
| Metadata / keyboard hint | 11 medium |

Keep the feel quiet and tactile: layered surfaces, restrained borders, rounded
controls, readable hierarchy and clear pressed/selected states. Depth must
serve interaction, without expensive decorative blur, animation or shadows.
Keep native keyboard navigation, focus, IME, selection and undo intact. Honor
Reduce Motion. Font and palette changes must not rebuild view identity or
introduce background work.

### Zoom and rem tokens

The main window zooms like a browser through **View**, **Zoom In** (Command =
or Command Shift =), **Zoom Out** (Command -) and **Actual Size** (Command 0),
in the steps 67, 75, 80, 90, 100, 110, 125, 150, 175 and 200 percent. The
level is local presentation, kept in UserDefaults under `dashboard.zoom.v1`. The
menu shows and stores this step alone. The factor every length takes is the step
times the fluid scale of the main window, described under
[Fluid scale](#fluid-scale).

Every size in the tables above is a rem token: a base value in points at 100
percent, multiplied by the zoom factor. `TranscriberMetrics` holds the type,
spacing, corner and reading-width tokens once, and `TranscriberTheme` reads them
through `TranscriberMetrics.live`. At 100 percent the factor is exactly 1, so every
token keeps its listed value bit for bit.

- Use the theme tokens and `TranscriberTheme.font(size:)`; they already scale.
  Wrap any other point literal of a main window view in `rem(_:)`, and never
  wrap a token or a theme font size a second time.
- Do not scale hairlines (0.5 and 1 point), opacities, durations, counts or
  weights. `rem` is for lengths only.
- Use `TranscriberTheme.textStyle(_:)` for a system text style and
  `TranscriberTheme.controlSize(_:)` for a native control, which steps through the
  control sizes instead of scaling.
- Compare a layout breakpoint in unzoomed points: scale the threshold with
  `rem`, as a CSS media query in rem would.
- The menu bar menu, the notch, the floating indicators, the floating
  transcript panel and the permission guides stay at 100 percent. Their hosts
  set `transcriberZoomExempt`, and shared controls inside them read
  `TranscriberMetrics.fixed`. The Insights share card always renders with
  `TranscriberTheme.fixed`, so its exported image does not change with the zoom.
- A zoom change must not rebuild a view: drafts, scroll offsets, open sheets,
  focus, IME composition and undo survive it.
- The main window minimum is 520 by 600 points at 100 percent and grows with
  the zoom step up to 90 percent of the visible screen, never with the fluid
  scale. Check new layouts at 200 percent with the window at its minimum.

### The length rule

No length is a free number. Every width, height, inset, gap, offset and font size
is a theme token, a step of the size ladder, a fluid page length or a named
constant of its component. Only border widths, hairlines of one point or less and
corner radii may stay plain numbers. A surface that keeps actual size (the notch,
the floating notices, the menu bar, the share card) takes the same roles through
`TranscriberTheme.fixed`. A length macOS itself dictates, such as the measured
notch or a window's smallest size, stays in points in a named constant with the
reason beside it.

The convention ratchet counts the free numbers of each file in three rules:
`freeRem` inside `rem()` or a theme's `metric()`, `freeFont` at a font size call
and `barePoints` in `frame`, `padding`, `offset` and spacing. A count may fall
and never rises.

### Size ladder

One kind of element has one size. The steps are in points at actual size.

| Kind | Steps | Where they live |
| --- | --- | --- |
| Control height | compact 22 inside a dense panel or row, regular 28 in a header or search row, large 36 | `TranscriberControlSize`. Only the setup window has 32 |
| Row height | sidebar 28, menu 32, list and table 36, two lines 44 | `TranscriberRowHeight` |
| Face | in a chip 18, beside a name 22, ringed, header, rail and transcript 24, person card 36 | `TranscriberAvatarSize`. A 24 point ringed face shows 22 |
| Glyph | micro 10 in a chip or metadata mark, small 14, medium 16, large 20, display 32 | `glyphMicro` to `glyphDisplay` |
| Type | 11, 12, 13, 14, 15, 16, 18, 20, 24 | the text roles above |
| Gap | stacked lines 2, glyph to label 6, between controls 8, within a group 12, between cards 16, between sections 24, between page parts 32 | `spacing2` to `spacing32`. 3, 5, 9, 10 and 14 are inner insets of shared parts, not page gaps |
| Card padding | dense card 12, card 16, roomy card 20 | `spacing12`, `spacing16`, `spacing20` |
| Corner | key cap 4, button and chip 6, field and row 8, panel 12, card 16 | `cornerTiny` to `cornerLarge` |

The settings rows (46 and 60), the onboarding rows (56 and 64), the notes rows
(40) and the Places column (38) keep heights their surfaces name.

### Fluid page lengths

`TranscriberFluidLength` is the Swift form of CSS `clamp()`. It takes a share of
the width of the page container, never of the screen, between two limits, compares
in unzoomed points, scales once and steps to a whole point. Its result is already
scaled. Use it only for page lengths:

| Role | Limits | Share |
| --- | --- | --- |
| `pageGutter` | 16 to 24 | 4 percent |
| `cardGap` | 12 to 16 | 2.7 percent |
| `columnGap` | 16 to 24 | 3 percent |
| `sideColumn` | 200 to 268 | 25 percent |
| `sidePanel` | 284 to 344 | 30 percent |

`TranscriberFluidLength.columns(width:column:gap:limit:)` gives the number of
cards in a line. A page marks its outer container with
`transcriberPageContainer()` and its content reads `transcriberPageWidth`. Without
a container the width is zero and every role takes its maximum, the size of the
wide page. A page length never sizes text, controls, rows or glyphs, which keep
their ladder steps.

#### Fluid scale

The whole app follows the width of the main window, as a stylesheet with a fluid
root font size does. `TranscriberFluidScale` in `zoom.swift` reads the window's
content width in points on screen:

| Window width | Scale |
| --- | --- |
| 1000 and narrower | 0.90 |
| 1000 to 1440 | a straight line from 0.90 to 1.00 |
| 1440 to 1920 | 1.00 |
| 1920 to 5120 | a straight line from 1.00 to 1.12 |
| 5120 and wider | 1.12 |

This replaces the earlier rule that controls and text never follow the width.
They do now, gently, together with every other rem length.

- `TranscriberZoom.factor` is the operator's step times the scale. The scale
  multiplies the step and never replaces it. The View menu, its percent label,
  the zoom commands and `dashboard.zoom.v1` hold the step alone.
- The scale moves in steps of 0.02, and a width has to pass a border by 8 points
  before the scale follows, so a resize neither lays the app out at every point
  nor flickers.
- Only the main window drives it, with its whole content width. Hiding the
  sidebar changes nothing and full screen counts as its own width. Closing the
  window keeps the last scale, and it is set before the first frame is drawn.
- Surfaces at actual size do not follow: the notch, the floating notices, the
  menu bar and the share card. Sheets, panels, menus and the other zoomed windows
  do.
- A window minimum takes the step alone. A minimum that held the scale could
  resize the window that the scale is read from. Breakpoints and pane widths
  still divide by `factor`, which changes nothing about the window.
- The scale alone never takes text under 11 points. It then stays at 11, or at
  the size the step gives when that is smaller, so the operator's zoom under 100
  percent works as before. Theme type roles, `nativeFont` and `textStyle` do
  this already. A font built by hand takes `TranscriberTheme.textSize(_:)`.
- Native controls have fixed sizes, so they step with the operator's zoom alone.
- A page length from `TranscriberFluidLength` divides by `factor` and scales
  once, so nothing is scaled twice.
- Tests and picture runs stay at scale 1. A picture names a scale with a term
  such as `@scale90`.

### Icons

The app draws its glyphs as **Phosphor** artwork (Phosphor Icons 2.1.1, `@phosphor-icons/core`
subset) in the SwiftUI vector form generated in the design system atom `phosphor-icon.swift`. A Phosphor frame is
**1.2 times** the SF point size it replaces, so the four semantic roles carry the optical
size directly: `glyphSmall` 14 (menus, actions panel, list rows, badges), `glyphMedium` 16
(sidebar, toolbar buttons, fields), `glyphLarge` 20 (headers, chat header, sheet titles)
and `glyphDisplay` 32 (empty states). A fifth role, `glyphMicro` 10, sits inside a chip or a metadata mark. All five go through `rem` like every other length.

Three weights are fixed roles: `glyphWeightLine` **Bold** is the default, `glyphWeightState`
**Fill** marks an active or selected state glyph and `glyphWeightDisplay` **Regular** is for
display sizes of 24 points and up. Bold's 1.25 to 1.5 point stroke matches Inter Medium and
the old SF medium glyphs. Regular is kept for the 32 point display glyph so it never draws
heavier than the title below it. A glyph takes the colour of the text row it sits in. It
is decorative by default and an icon-only control carries its own accessibility label. A
glyph that carries meaning on its own, such as a warning mark beside a title, passes its
`label` to the icon, as Radix's Accessible Icon does, because a label chained after a hidden
glyph is never read. A glyph in the label of an AppKit-drawn menu goes through
`TranscriberTheme.menuLabelSymbol(_:ink:)`, which inks it in the label's colour role, because the
menu button ignores the label's foreground style: `onAccent` on an accent split button,
`accentText` beside accent text and secondary text otherwise.

The twelve glyphs Phosphor has no single equivalent for compose a small badge at the lower
trailing corner (a `plus`, `gear`, `warning`, question mark, arrow, microphone,
magnifier, check, record, waveform, text or chat glyph). A clear gap, about one Bold stroke
wide, is cut out of the main glyph around the badge's outline, as the SF Symbols badge
variants they replace are drawn, so the two marks never run together. The meaning stays: a microphone
with a plus for `mic.badge.plus`, a waveform with an exclamation mark for a failed
transcription, and so on. Names that are stored as SF symbols in user data or shared
string tables (meeting template icons, chat skill icons, the `menu_bar_icon` setting and
the menu-label helper) are translated on read through one table built from the icon
mapping. An unknown name falls back to the system symbol and stored data is never
rewritten. The menu bar choices stay template images at 18 points.

Custom marks stay custom: the Quill mark. System-owned
art stays system-owned: the app icon, the status bar mark and Cotypist template, App
Shortcuts symbols, `apple.logo`, other apps' icons, brand logos and native controls.

Reference: Phosphor Icons 2.1.1 for the artwork and its Bold, Fill and Regular weight
system, with Untitled UI's Button and Badge leading-icon slots for how a glyph composes
inside a control. The generator, the pinned subset manifest and the translation table are
described in `scripts/generate_icons.py` and the icon mapping.

### Settings and copy

Use `SettingsSectionHeading`, `SettingsRow` and `SettingsNote`. Standard
controls occupy a 275pt trailing column with 20pt separation; compact switches
keep intrinsic width. Below 540pt of content width, standard controls stack
below labels. The section selector falls back to a menu when needed.
Avoid repeating headings in subtitles; retain short explanations of consequences,
privacy and prerequisites. Put optional setup instructions in disclosures.
Never reduce body/helper sizes to conceal overflow.

Settings is a regular page of the main window with its own section navigation,
not a separate window. Its sections are General, Dictation, Meetings, Appearance,
Experimental, Models, Shortcuts and About, in that order. iCloud Sync lives in
General, and Computer Use, Quill and Cotypist live in Experimental. The
meeting-chat destination is labeled Chat and opens the separate chat window. See
"Settings page and section navigation" below.

### Settings page and section navigation

Settings, Models, Shortcuts and About open as one regular page in the main window
content area beside the sidebar, chosen from the sidebar Settings row like any
other page. The page draws the Settings header, a full-width search header, its own
section navigation as a side list or a header tab row, and a search over every
setting and shortcut, and it keeps section back and forward history through
`SettingsSectionHistory`. The parts live in `settings-page.swift` (`SettingsPageView`,
`SettingsTab`, `SettingsSectionHistory`, `SettingsWindowSearch`) and
`toolbar-tabs.swift` (`TranscriberToolbarTabs`, `TranscriberToolbarTabButton`,
`TranscriberToolbarTab`), and the visual reference is the **Settings Page and Section
Navigation** entry in `design-system.html`. The tab list follows Untitled
UI's Tabs in its `button-gray` type, with React Aria's keys and Radix's part
split. Nothing from the references' CSS crosses over: every value is a theme role
or a `rem` step.

- **References.** The tab list is built from three open-source tab components.
  - [Untitled UI Tabs](https://www.untitledui.com/react/components/tabs) gives
    the anatomy and the states. Its `Tabs.List` in the `button-gray` type is a row
    of tabs on one quiet gray, used for the hover and the selected fill, and each
    tab holds an icon, a label and an optional count badge. Untitled UI sets the
    badge after the label. Here it sits at the glyph's corner, because the tabs
    stack the icon over the label as Raycast's do, and a badge beside the label
    would widen the tab on every keystroke of a search.
  - [React Aria Tabs](https://react-spectrum.adobe.com/react-aria/Tabs.html)
    gives the keys and the accessibility. Activation is `automatic`, so an arrow
    opens the tab it reaches, since every pane applies at once and has nothing to
    confirm. Focus wraps at the ends, as its `shouldFocusWrap` option does. The
    list carries an accessible name, "Settings tabs", and the open tab the
    selected trait.
  - [Radix Tabs](https://www.radix-ui.com/primitives/docs/components/tabs)
    gives the part split and Home and End, which move to the first or last tab and
    open it. Its Root, List, Trigger and Content map to `SettingsPageView`,
    `TranscriberToolbarTabs`, `TranscriberToolbarTabButton` and the open page.

- **Header.** `TranscriberActionBar` in its `headerWithRule` placement: the
  `gearSix` glyph and Settings on the left, Find with Command-F, Ask with
  Command-J and Actions with Command-K on the right. Actions opens the shared
  `TranscriberActionPanel` under the button with its filter field, Find in
  settings, Zoom In, Zoom Out and Actual Size with their keys, and the eight
  sections with the open one checked (`TranscriberActionMark.on`). It is the
  screen's one Actions button and the one owner of Command-K. Models and
  Shortcuts keep a bar for their direct actions with `showsActions: false` and
  without Ask, and list their own commands first in this panel through
  `settingsSectionActions`. The page answers Command-J on every section with the
  header's own Ask, except while a shortcut is recorded, when Ask stays
  in its place, dims and takes no press.
  Opening it closes Jump to section and ends a shortcut recording, as Find does.
  As it closes, the caret goes to the page's search after Find or over a running
  search, and otherwise back to the field that held it, in the page's search or in
  the open section. Shortcuts gives it to the page's search when no field held it,
  and a recording the panel started keeps the caret out of every field.
- **Search header.** A full-width row under the header on `backgroundBase`
  behind a `listHairline`, the search field on `surfacePrimary` at
  `cornerMedium` and `controlHeight`. The field takes the width and the edges of
  the column under it: the form column on forms and results, and the wide column
  less its text inset on Models and Shortcuts.
- **Navigation.** `SettingsPageMetrics.usesList` picks the layout from the main
  window's width (`settingsWindowWidth`), compared in logical points so a zoom
  step can cross it. From 1024 points the sections are a 208 point side list of
  44 point `TranscriberListRow`s beside the open section, behind a hairline,
  with search counts and the update dot as row accessories. Below 1024 points
  they are one row of equal `TranscriberToolbarTabs` (`distributesWidth`) above
  the search header, which scrolls to the open tab when the tabs no longer fit.
  The open section, the query and the scroll position stay across the threshold.
- **Open and close.** Command-comma, the app menu, the menu bar menu, the
  sidebar's Settings row and every deep link open it through one route,
  `TranscriberController.openSettings(_:anchor:source:)`. It reopens on the last tab,
  kept under `settings.window.tab.v1`. It is a page of the main window, so any
  other sidebar row leaves it and Escape never does: Escape clears a query and
  then releases the field, the shortcut recorder cancels a recording and a list
  clears its own search. Command-W closes the main window, as on every page.
- **Tab list.** `TranscriberToolbarTabs`: an icon over an 11 point label per tab, at
  least 68 by 46 points, 2 points apart, on `surfaceSelected` when open and
  `backgroundHover` under the pointer at `cornerMedium`. Every label is medium,
  so selection never shifts the width. The open tab reads `textPrimary` and the
  rest `textSecondary`. Selection is
  automatic: a click, Left or Right, Home or End opens the tab at once, and the
  list wraps at its ends. While the list holds the keyboard focus, the open tab
  draws a 2 point `accent` ring. VoiceOver reads the name, "Tab 3 of 8" and any
  badge, with the selected trait on the open tab.
- **Badges.** `TranscriberToolbarTab.Badge`: `.count` is an 11 point semibold number on a
  `surfacePrimary` capsule with the tag chip's `listBorder` edge, at least as wide
  as it is tall, just past the glyph's top corner, the hits a search found on that
  tab. The edge keeps the capsule readable on the toolbar and on the open tab's
  fill, which the chip fill alone nearly matches. `.dot` is a 6 point `accent` dot for something waiting, the app update on
  About and a cleanup model update on Models, read by VoiceOver as its label. A
  tab with no hits during a search draws in `textTertiary` and stays selectable.
- **Search.** The field in the search header searches the settings index and
  the Shortcuts table at once. The results list matching settings with their live
  controls, each source group in one raised card (`SettingsResultGroup`), then
  matching shortcuts with the same `TranscriberKeyCap` the Shortcuts table
  draws. The header names the query in quotes at `paneTitle` with its record
  count in `caption`, then Go to setting with its Return cap and Clear with its
  Escape cap. Up and Down move the selected row, drawn on `surfaceSelected`
  inside its card, and Return opens it. With no hit the page reads "No
  settings found" over "Try another word or clear your search." with a primary
  Clear search button, and the header drops Go to setting. Command-F focuses
  this field while the Settings page is open in the main window, so the sidebar's
  Search row shows no key there. Escape clears a query, then releases the field.
- **Sections.** The panes are the views the main window drew before, so a setting
  reads and applies as it did. Each pane opens with its section name at
  `paneTitle` and draws its groups in the `formCard` style of `SettingsGroup`: the
  form's 12 semibold `captionSemibold` heading over one `TranscriberCard` of 46 point rows, inset
  16 points at the sides and 3 above and under them, in a centred column that stops at 784 points
  (`SettingsPageMetrics.formWidth`). `SettingsPageLayout` draws only the form,
  under the page's own search when it has one, such as Models.
- **Loading.** Until the first model availability scan lands, a pane keeps its
  title and draws `SettingsFormSkeleton` in place of its groups: for each of the
  first two groups a 10 point `surfaceSelected` heading bar at `cornerSmall` over a
  `TranscriberCard` of 46 point rows, each holding one bar of a mixed length, on
  the form in cards' own insets so the rows land without a jump. The navigation
  and the search header stay as they are. VoiceOver hears one "Loading settings"
  label and never the bars.
- **Sidebar.** The App group holds Chat and Terminal, which open the chat window.
  One Settings row sits at the foot of the column behind a hairline, selected
  while the Settings page is open, with Command-comma as its hover key. It carries
  the update badge of the section that holds one, the app update first, and opens
  the page on that section.

### Progressive Settings detail

Within App Formatting, use sentence-case callout text for “Most-used apps”,
body text for app names and caption text for usage. Each suggestion has a small
accessible dismiss action beside Customize. Dismissal persists locally; Add App
can still select any app. Omit repeated explanations from individual rows.

### Permission recovery

Permission setup offers Set up later and finishes onboarding without granting access, opening Meetings when the chosen use case includes meetings and Dictations otherwise. Completed onboarding
never makes dashboard navigation depend on recording permissions. Block only the
requested capture or paste action, with Open permissions and Not now actions.
Post-onboarding recovery defaults to Settings → General → Permissions. A restart
requested from setup returns to Settings → General → Permissions with its access
freshly checked. This one-shot return also handles macOS Quit &
Reopen; it never enables capture or skips the final setup step.
Feature controls show the missing prerequisite beside Review access, including when
a previously enabled feature loses permission. Guided setup retains a visible exit
and a Manage permissions action; returning refreshes permission state.

Accessibility, Input Monitoring and Screen Recording requests share the compact
System Settings arrow and draggable app-row guide across onboarding, feature
setup and General Permissions. Screen Recording first directs users to turn on
the existing app row, with dragging as a fallback when it is missing. Microphone
uses its native consent prompt rather than an unsupported drag instruction.
The Screen Recording guide ends when the user returns to Skilled Transcriber, handing off to
the shared restart notice even if the running process still reports old access.

Requests for Accessibility, Input Monitoring and Screen Recording offer a single
restart notice on returning from System Settings, with Restart Skilled Transcriber and Later.
Require an observed System Settings visit after the request; dismissing a native
prompt or switching to another app is not enough. Pending notices and saved setup
destinations expire after 15 minutes, so abandoned setup cannot reappear later.
Do not infer a grant from the request: use conditional copy when macOS still
reports access unavailable. Settings → General → Permissions keeps a Restart
action for already-enabled access that needs a fresh process. Restart uses normal
shutdown, restores the originating permission step or Permissions, and refuses to interrupt recordings,
transcription, imports, AI requests or an unsent chat draft. Never reset permissions
or restart automatically on a background permission poll.
Present restart notices and blocking errors above any open setup sheet, never
queued behind it. Keep the manual restart action only in Settings → General →
Permissions. Feature setup screens use their existing Manage permissions action
for recovery after choosing Later; do not add feature-specific restart controls.
Permission dialogs must allow AppKit termination so System Settings' Quit &
Reopen and the shared restart notice reach normal shutdown safeguards. If a quit
is rejected before shutdown starts, clear the pending restart and allow retry.

Empty states use the shared Inter hierarchy: an 18pt medium title3 title, 14pt body detail and semantic primary/secondary text colors. Glyphs draw
through the Phosphor Icon like everywhere else. Do not use the platform's default empty-state
text styling, which differs from the dashboard typography.

Main window empty states use `TranscriberEmptyState(symbol:title:detail:showsGlyph:action:)`: an
optional 32pt Phosphor Regular glyph (`glyphDisplay`, display weight) in `textTertiary`, the title in `title3` and `textPrimary`, one
`callout` line in `textSecondary` at most 340pt wide, and an optional action slot.
`ContentUnavailableView` is not used in the main window.

Page titles go through `PageTitle`, or `PageHeader(title:subtitle:trailing:)` when
a subtitle or header actions sit beside the title; trailing actions align to the
title's first baseline. Section eyebrows are 12pt semibold caps with 0.6pt tracking
in `textSecondary`.

### Recording interactions

A split button is one face with one hairline between its halves, which are
square where they meet. Transcribe only wears the waveform of a meeting.

While dictating during a meeting, the floating indicator is a 28pt-high single
row, sized to its content: “Dictating”, a red dot for meeting recording (or a
pause symbol for a paused meeting), a live waveform, and distinct Finish
dictation and Cancel dictation controls. The meeting status has an accessible
label and tooltip. Preparing and transcribing retain the meeting status; a
stopped live-insertion warning takes precedence over the dictation label. The
notch retains its two-wing layout, with meeting status on the left and waveform
and dictation controls on the right.

Stop retains a single-line label at its intrinsic size. The meeting page header
is slim: a `Meetings ›` crumb, the title, a gray meta line and at most two
controls at the trailing edge, the coral or amber status tag and Stop on a live
meeting. Notes and Transcript are tabs directly over the document, below the
player, each with its key cap. Every other meeting action sits in the
Command-K panel with its key cap.

The meeting Live tab shows in-progress speech and newest captions at the top.
While reading older captions, hold the displayed snapshot steady; show a small
“New messages” action and apply queued updates when returning to the top.
Copy includes the current full transcript. Shortcut activation-delay fields keep
an editable draft and validate on Return or focus loss, never per keystroke.

Manual recordings show a reminder after 45 seconds without new transcript text.
It stays for 30 seconds, pauses its countdown on hover, and never stops recording
automatically. Paused recordings do not prompt; resume starts a fresh quiet period.

### Stop and discard and the destructive group

Stopping a recording without processing it is one action with one name: "Stop
and discard…" in the app's panels and "Stop and Discard Recording…" in the
native menus, with Option-Command-period, the Stop key with Option. The names
live in `MeetingDiscardCopy`, the sheet in `MeetingDiscardSheet` and the panel
order in `MeetingsMeetingActionLayout` (`meeting-discard.swift`), and the visual
reference is the **Stop and Discard** entry in `design-system.html`. Both
warnings use the same component.

#### Anatomy

[Untitled UI modals](https://www.untitledui.com/react/components/modals) supply
the destructive modal, a warning, a title that names the object, supporting
text, optional body and footer. [Untitled UI dropdowns](https://www.untitledui.com/react/components/dropdowns)
supply the grouped rows, separators, leading glyph and trailing shortcut.

#### Variants and sizes

AppKit sizes the Stop, live discard and processing discard sheets to their content.
The trigger uses the standard action panel row and key cap sizes.

#### States

The unchecked box appears only for written notes. The message explains that
discard deletes them unless checked. Once saved, a meeting loses its processing
discard row. Disabled actions use tertiary ink and highlighted actions use the
selection plate.

#### Keyboard and accessibility

[Radix AlertDialog](https://www.radix-ui.com/primitives/docs/components/alert-dialog)
guides initial Cancel focus and Escape. [React Aria Dialog](https://react-aria.adobe.com/Dialog)
guides naming from the title and focus containment. AppKit handles the sheet
and focus return. [React Aria Menu](https://react-aria.adobe.com/Menu) guides
named groups, arrow navigation, Return activation and spoken item labels with
shortcuts. The destructive key is the Mac convention described below.

#### Part API

`TranscriberRecordingConfirmation` assembles a `Header`, optional notes accessory
and `Actions` footer on one `NSAlert`. Use `.stop` for the Stop warning or
`.discard(sheet)` for either discard state. The existing `TranscriberActionPanel`
renders the Delete group through `TranscriberActionSection` and `TranscriberActionRow`.

#### Usage rules

- **One order on every surface.** A meeting's actions go: the meeting itself
  (open, copy, ask), Recording with Stop first, then Pause, the capture mode,
  Mark this moment and Record screen, then Organize, then the destructive rows
  last. Stop and discard leads the Delete group, above Delete meeting… A section
  header and at least two rows sit between Stop and discard, so a slip from Stop
  lands on Pause or a header. A native menu never makes discard an Option
  alternate of Stop, which would draw it in Stop's own slot.
- **Destructive rows.** `destructiveText` ink on the panel's own row plate, the
  same key cap as every row, and the key drawn with `shortcutIsMenuOwned`, since
  the Meeting menu answers it from every window. The status bar menu carries no
  key equivalents. The menu bar menus use title case, the panels sentence case.
- **The sheet.** `NSAlert` with the warning style, titled "Stop and discard
  “<meeting>”?". Buttons in order: Cancel, which answers Return and Escape, "Stop
  and process instead", and "Stop and discard" last with Command-Delete and the
  destructive flag. With written notes, one checkbox, "Keep my written notes as a
  note-only meeting", starts unticked. A meeting still processing gets the same
  sheet with Cancel and "Discard and stop processing" only. AppKit fills the
  default button with the person's system accent and ignores a bezel colour on
  alert buttons, so Cancel keeps the safe key and the system fill.
- **The same slot after Stop.** While a stopped meeting has not saved its notes,
  the Delete group and the Meeting menu read "Discard and stop processing…" in
  the row and key Stop and discard held.
- **Stop warning.** The 068 warning keeps Cancel on Return and Stop recording on
  Command-Delete, and gains a plain third button, "Discard recording", which
  discards at once. A line under it says what is deleted and that typed notes stay.

### Color roles

The surfaces are Raycast's ladder tinted warm: window `#0B0908`, page and
sidebar `#0F0D0B` (the sidebar sits on the page step behind the list hairline),
raised `#181513` (action bar, panels, floating cards and input wells, the
composer's well among them), hover `#1C1916`, chip fill `#201C19`, selected
row `#26221F` and list hairline `#24201E`. Sheets and the floating
composer's body paint the page step; popovers keep the system popover material.
Text is white, `#B4B4B5` and `#8C8D8D`, each at 4.5:1 or more on every surface.
The accent is the neutral Mist `#E6E6E6` with Iron `#454647` labels. Every
switch draws through `TranscriberSwitchStyle` (`.toggleStyle(.transcriberSwitch)`): on, its
track is Success Green `#59D499`, and off, it stays gray. Coral `#FF6363` marks live state and
destructive actions; amber, green and blue mark status only.
[`styles/mapping.md`](./styles/mapping.md) holds every value and its contrast,
and `TranscriberModeStyleTests` and `TranscriberColorRolesTests` check them.

Fills keep the semantic hues; foregrounds use a role matched to the surface
beneath them:

| Role | Use |
| --- | --- |
| `onAccent` | Text and glyphs on `accent` fills: Iron, or white when white contrasts more. |
| `accentText` | Link, sort and selected-item labels and meaningful icons on neutral surfaces and accent tints, at 6:1 or more. Never a fill. |
| `accentStateShade` | Hover and pressed overlay on accent fills (8% and 16%), always moving away from `onAccent`. |
| `onSuccess` | Dark ink on `success` fills. Never `onAccent`. |
| `recordingFill` | Coral with dark ink (`onRecordingFill`) for labelled Stop and Record. `recording` stays for dots, waveforms and badges. |
| `destructiveText` | Destructive labels, trash glyphs and error text, on neutral surfaces and red tints up to 16%. |
| `successText`, `warningText` | Status labels. |
| `hardwareBlack` | The camera housing black that the recording island continues. A surface, never an ink. |
| `joinAction` | Join split buttons (dashboard and notification): a Mist face with Iron labels, like every primary action. |

Views never parse hex or compute contrast while rendering:
`TranscriberAccentPalette` derives the accent roles once.

### Control feedback

Custom buttons use `TranscriberButtonStyle` (`.transcriber(.primary | .secondary |
.raised | .tinted | .destructive | .destructiveTinted | .recording |
.quiet)`). The label keeps its existing padding, height, width and typography;
the style owns fill, border, foreground and a full-shape hit area, so visible
padding is clickable. Hover and keyboard focus raise one flat color step and
press a second. Quiet controls show hover and press as neutral fills, never
outlines; only keyboard navigation draws a ring, never a mouse click. The
shared focus modality tracks the last pointer press and keyboard navigation
key, so a click clears every ring and Tab, an arrow, Home, End, Space or
Return shows it again. A fresh launch starts in pointer modality, and typing
in a text field or editor leaves it there while Tab still moves focus out of
a field or a multi-line editor. `.raised` is the field-like
launcher surface (`backgroundRaised` with a border), also used as the solid
fallback for glass controls. Disabled controls render once, flat, as `surfacePrimary` with
`textTertiary`; do not add opacity on top.

No main window button uses a system style (`.borderedProminent`, `.bordered`):
AppKit draws a white label on the accent whatever its lightness, which fails
contrast on most accent choices. Sheets and dialogs take `.transcriber(.primary)` for
their one main action and `.transcriber(.secondary)` for the others. Selection never
changes a label's font weight; it changes color or fill, and a selected row or
chip adds an outline to its tint. Raw `accent` is a fill only: accent-hued glyphs
use `accentText`, and state text uses `successText`, `warningText` or
`destructiveText`. `UIPolishConventionTests` scans the main window views for these
rules.

Main window text is 11pt or larger, and it takes its tone from the theme ramp
(`textPrimary`, `textSecondary`, `textTertiary`), never the system `.secondary`.
Glyphs may be smaller than 11pt. `UIPolishConventionTests` checks both rules.

Pages sit in one column through `transcriberPage(wide:)`: the page inset, the page top
and a cap of `pageMaxWidth` (960pt), or `pageWideMaxWidth` (1240pt) for Insights,
centered in the window. Settings, Timeline, Dictations and the People table keep
the full width, and Chat keeps its 752pt column. A meeting's
header, notes and transcript share the `pageMaxWidth` column, so their left edges
line up. The notes and the transcript keep the 720pt reading measure from that
left edge rather than centering in the column. Day labels in a list are leading,
like the Timeline's.

Text fields use `transcriberField(_:value:isFocused:...)` over an untitled plain native
field: a `backgroundRaised` fill, the small radius, a 28pt height, a `borderStrong`
edge, a 2pt `accentText` ring while focused and a `destructiveText` edge when the
field is invalid. The style draws the placeholder in `textPlaceholder` and the
resting value in `textPrimary` at the field's one font, and shows the native text
only while the field edits. A plain native field draws its title in the value's
color, so an empty field read as filled, and AppKit draws a resting field's text
in a heavier face of the bundled font. `textPlaceholder` is the tertiary step: on
the field fill it reads 5.46:1, against 18.17 for the value. It meets 4.5:1
because a placeholder is often the only label a field shows. `borderStrong` is the border
role for field and checkbox edges and reaches 3:1 on page and card surfaces.
`surfaceBorder` stays for dividers and cards.

Text and meaningful glyphs never take a raw state hue or the raw accent, even in
one branch of a condition: they use `successText`, `warningText`,
`destructiveText` or `accentText`. The raw hues stay for fills, dots and waveforms.

Status and source labels use `TranscriberBadge(text:tone:)`: 11pt medium text in the
tone's text role on a 12 percent tint of the same hue, in a 6 point cornerSmall rounded tag. A filter chip
is a `.transcriber(.tinted, shape: .capsule)` button when on and `.quiet` when off. A
card takes `transcriberCard(inset:)`: a `backgroundRaised` fill, `cornerMedium` and a
`surfaceBorder` hairline.

Spacing sits on the scale 2, 4, 6, 8, 12, 16, 20, 24 and 32pt (`spacing2` to
`spacing32`). Opacities come from one set: `opacityFaint` 0.05,
`opacitySubtle` 0.10, `opacityLight` 0.20, `opacityMedium` 0.40, `opacityStrong`
0.60 and `opacityHeavy` 0.80. The accent and destructive tints keep their own
roles, and a data scale such as the Insights heatmap keeps its own ramp.

Resting depth is restrained and physical, built from solid 1pt shape edges
(`TranscriberControlDepth`), never gradients, blur, shadow filters or offscreen
compositing:

| Depth | Kinds | Treatment |
| --- | --- | --- |
| Lifted | `.primary`, `.recording` | Black lower lip (26%, 40% with Increase Contrast) plus a 1pt inset rim (10%, 20% with Increase Contrast) in the same shade the hover overlay uses, so it moves away from the label. |
| Edge | `.secondary`, `.raised` | A 1pt white highlight along the top edge (10%, 16% with Increase Contrast). No lip. |
| Rim | `.tinted` | Quieter accent rim (14%, 26% with Increase Contrast); no lip. |
| Flat | `.quiet`, `.destructive`, `.destructiveTinted`, `compresses: false`, pressed, disabled | Existing fills/borders; quiet controls reserve their ring for keyboard focus. |

The lip is the face's lower 1pt edge, exposed by drawing a second copy of the
opaque face 1pt shorter; the face under the label keeps its exact color, so
label/fill contrast is unchanged. Edges sit at the shape border inside the
label's own padding, never behind text, and do not hit-test. The layer
structure is fixed per button; only edge opacities change with state, color
scheme and Increase Contrast, with no per-render contrast math.

Press feedback is tactile but small. Mouse-down removes the lip and rim and
shows the pressed color on the same frame; release restores them with the
same 0.12s color fade. `TranscriberMotion` lives in
`design-system/tokens/motion.swift`. The drawn control
compresses to `TranscriberMotion.pressedScale` (0.98) in 0.06s and releases in
0.14s, via `TranscriberPressCompression`. The scale is visual only: it is applied
before `contentShape`, so layout and the full unscaled hit region do not move,
and the action never waits for the animation. Reduce Motion removes the scale
and the fades but keeps the instant color and depth change. No blur shadows,
springs or offsets.
Full-width list rows (`compresses: false`) and sidebar navigation stay flat and
acknowledge a press with an immediate fill. The 0.12s color fade, navigation
and row-hover animations go through `TranscriberMotion`; repeating motion (sync
spinner, onboarding preparation bar, title marquee) becomes static under
Reduce Motion. Native focus rings, keyboard shortcuts and button semantics are
unchanged.

Targets: icon and text actions use at least a 28pt hit region, 32pt where a row
or footer allows (chat footer, Insights refresh, meeting header controls). Put
the padding inside the Button label, so the label's actual bounds are the
drawn control and its hit region. Align a padded text action by those actual
bounds, adjusting the column's spacing or alignment; do not pull it outward
with negative outer padding, which makes targets overlap their neighbors.
`TranscriberTextButton` is the shared text-only action. Adjacent targets' actual
bounds must not overlap: a row's primary target and its trailing actions are separate
buttons, and margins inside a row belong to one of them rather than being dead.
Native switches keep system rendering. Every menu, pop-up button, pull-down,
chip, context menu, picker list, status panel and date field is a custom design
system component: the Menu panel family (`TranscriberActionPanel`, its floating host
`TranscriberMenuPanelHost`, `TranscriberMenuPanelWindow` and the custom panel surface),
`TranscriberPopUpButton`, `TranscriberMenuButton`, `TranscriberMenuTrigger` and
`TranscriberDateField`. The only native dropdowns left are the macOS menu bar menus,
the system text editing menu, the save and open panels, `NSAlert`, and the share
and contact pickers. `NativeDropdownGuardTests` scans the app target and fails a
new native dropdown outside that allowlist.

Rows that host drag and drop or context menus remain gestures and show hover
and selected fills, but no mouse-down fill: that would require a zero-distance
gesture that competes with drag sources and scrolling. Rows with neither (for
example Search) are buttons. A primary button that shares a row with
other actions reports its press so the row draws one shared fill.

Asynchronous actions show their state at click time and refuse repeats:
copy actions show a short visible confirmation; renames, deletes, model
updates, imports/exports and Insights refresh show local progress and disable
the conflicting controls; refreshing the same range keeps the previous content
visible. Failures stay next to the control that caused them.

Hover-revealed row actions also appear while one of them has keyboard focus,
and carry labels. Rows that host drag and drop, context menus or nested buttons
stay gestures and use `transcriberRowActivation` for button/selected traits and
Space/Return activation under full keyboard navigation. Send and Stop share
one 32pt slot in the chat composer; sign-in progress occupies the button's frame.

Use adaptive foreground attributes for native text inputs, including preset
insertion and restored drafts. A replacement into empty NSTextStorage must
carry font and foreground color explicitly; keep undo/redo behavior.

### Menus

The Menu panel is the app's one menu component, specified in
`specs/system/010-app-fork-improvements/094-stop-and-discard-recording/round-4/menu-panel-v2.md`
and the round-three file beside it. It follows Untitled UI's Dropdown and Select
parts (Trigger, Content, Item, Group, Label, Separator, Indicator) with Base UI's
menu anatomy, React Aria's Menu keyboard model and Radix Primitives' part
vocabulary, translated to SwiftUI with the app's tokens. Four variants share one
row model: `commandK` (in its window with a filter), `context` (the field opens
on the first typed character), `list` (fits content, 220 to 330 points) and
`listWithField` (260 points, the field also creates). A List or Context panel
draws in `TranscriberMenuPanelWindow`, a borderless non-activating panel at the
pop-up menu level, so it crosses window edges as a native menu does. Command-K
stays in its window. Every dropdown, picker, chip, pop-up button, pull-down,
context menu and the status item menu open one of these variants. Only the
macOS menu bar menus, the system text editing menu, save and open panels,
`NSAlert`, the share and contact pickers stay native. `NativeDropdownGuardTests`
holds that boundary and shrinks its allowlist as each conversion lands. See
[Menu panel](#menu-panel), [Pop-up button](#pop-up-button),
[Pull-down button](#pull-down-button), [Date field](#date-field) and
[Calendar](#calendar) for the component contracts.

### Editable tables

When every field of an item should show and change where it sits, a page draws an editable table instead of a list with a separate edit row, as Finder's list view and the Mac's Text Replacements table do. The Dictionary was the first and People the second. The shared parts live in `design-system/organisms/editable-table.swift` and their rules in `inline-table-layout.swift`, and the visual reference is the **Editable Table** entry in `design-system.html`.

- **Header.** 28pt on `backgroundBase` with the `listHairline` rule under it. Labels are 11 medium `textTertiary`, and the sorted column reads `textSecondary` with a small arrow. A click sorts, a second click reverses. Text columns start A to Z, numbers and dates start from the top.
- **Rows.** 36pt, an 8pt inset and 8pt gaps, on `TranscriberSelectionPlate` at a 7pt radius.
- **Cells.** Plain text at rest. On a hovered row each editable cell draws a 1pt `listBorder` hairline, and the cell holding the keyboard draws the field well: `backgroundRaised` with a 1pt `borderStrong` edge at `cornerMedium`. The 8pt inner inset is the same in all three states, so text never moves. Every cell is a native field, so dictation, paste, input methods and undo work in it.
- **Sort chip.** The search bar's scope chip look, reading "Sort: Heard as, A to Z", with the sortable columns and the two directions, for the keyboard and for anyone who does not see the arrow.
- **Meter.** A 36 by 4pt capsule, a `surfacePrimary` track and a `textSecondary` fill. It carries no hue.
- **Widths.** Columns are content-aware, as CSS automatic table layout and NSTableView content-fit sizing are: each column is measured from its header label and the widest visible cell at the current zoom, number and date columns keep their measured width, and the remaining room is shared among the text columns in proportion to their measured need. Truncation happens only when the total need exceeds the room, and then width is taken first from the column with the most excess over its fair share. A column keeps `minWidth` as a floor for readability, and a column with a `dropOrder` gives way first in a narrow window at the same unzoomed width at every zoom, so the editable cells always show. Reference: [MDN's CSS table layout](https://developer.mozilla.org/en-US/docs/Web/CSS/CSS_table/Table_layout) and Apple's [NSTableView](https://developer.apple.com/documentation/appkit/nstableview).
- **Keys.** Tab and Shift-Tab walk the editable cells, then the next row. Return or leaving a cell saves it, Escape reverts typed text and a second Escape leaves the cell. With no cell focused the arrows move rows and Return focuses the selected row's first cell. A table may also take Space and the side arrows while its search is empty, as People does to play a voice and to fold a row: `transcriberKeyMonitor(fieldTakesSpace:takesSideArrows:)` hands them over only then, so a query keeps its caret keys.
- **Pinned group.** `TranscriberTableGroupHeader`: a 28pt line with the title in 11 semibold capitals, the count and an optional note, on the `listHairline` rule. A group that waits on the reader stays above the sort and takes `warningText` with a 6pt dot, so the state never rests on the hue alone (People: "Needs a name"). Any other group reads `textTertiary`. Reference: React Aria `TreeSection` and `TreeHeader` (`react-aria-components/src/Tree.tsx`) and `ListBoxSection` (`ListBox.tsx`), a titled section inside one collection that keyboard and VoiceOver walk as a header.
- **Disclosure and child rows.** `TranscriberTableDisclosure`: a 9pt bold chevron in `textTertiary` in a 16pt slot, turned down while open. `TranscriberTableChildRow`: a 36pt row indented past the parent's triangle and leading mark, its title in `textSecondary`, a trailing value in the metadata ink, and the hover plate. `detailLeading` starts the value at a column's leading edge, and `detailStyle` `value` gives it the column's own value ink, so a folded date reads as part of that column. `guideOffset` draws a 1 point `listBorder` indent guide down the folded group. The `showMore` style turns the row into a visible button: an ember caret and a 13 point medium label in a bordered `surfacePrimary` capsule, with the button trait. People folds a person's meetings out this way, as Finder opens a folder in list view. Reference: React Aria Table's expandable rows (`expandedKeys` in `react-aria-components/src/Table.tsx`) for the parent and child rows, and React Aria `Disclosure` (`Disclosure.tsx`) with Radix `Collapsible` for the trigger's expanded state and label. Untitled UI Table has no nested rows, so its anatomy covers only the row and cell.
- **Read-only cells.** A value that shows and never edits, such as People's email, stays plain `textSecondary` text with the cell inset and draws no hover hairline. A value another app owns, such as a name from Contacts, adds a 9pt `lock.fill` in `textTertiary` and opens a note on where to change it instead of a field. A source or kind is a neutral `TranscriberBadge`.
- **Voice cell.** Keep the play or stop button and the sample count together. Drop the decorative bars first, then use a number with the full spoken count if the words no longer fit. The compact sort chip keeps the last column in view, and the header bar fits itself: in a tight window it keeps the label, the primary action and Actions. Play stays on the row and Ask stays in Actions. Reference for the bar: React Aria `Toolbar` (`react-aria-components/src/Toolbar.tsx`), one labelled group of actions, here with lower-priority actions that give way before the primary one.
- **Table accessibility.** Following [Untitled UI Table](https://github.com/untitleduico/react/tree/main/components/application/table) and [React Aria Table](https://react-aria.adobe.com/Table), keep column context on individual values and announce the active column and order after a sort. While a field has marked text, the input method handles candidate keys before the list.
- **Sort memory.** `TranscriberTableSortMemory(page:)` keeps a page's column and direction in the user defaults, as the zoom level is kept, and falls back when a stored column is gone. Reference: the controlled `sortDescriptor` of React Aria Table and the `sortDirection` state Untitled UI's `Table.Head` reads (`components/application/table/table.tsx`). Storing it per page is the app's own addition.

Use the [Untitled UI Table](https://github.com/untitleduico/react/blob/main/components/application/table/table.tsx) header and cell structure with the [React Aria Table](https://react-aria.adobe.com/Table) sort model. The entire header cell is the sort target. Announce the resulting column and direction. Keep the header and entry row pinned above scrolling results. While an input method has marked text, leave its keys with the editor.

Use `TranscriberPanelButton` for the sort and filter chips. It is the Menu panel's trigger part, after the [Untitled UI Dropdown](https://github.com/untitleduico/react/blob/main/components/base/dropdown/dropdown.tsx) trigger and the [React Aria MenuTrigger](https://react-aria.adobe.com/Menu), and opens the anchored `TranscriberActionPanel` by click or keyboard. VoiceOver hears that it opens a menu. A chip label takes `transcriberPanelChip()`, which matches the inset of the borderless Menu chips beside it. A bar action passes `kind: .quiet` and its plain bar label, so it reads and hovers like its neighbours. Share the sort chip's `sections` with Command-K and expose the current choices through `isChosen`. On narrow pages the filter can use its symbol and the sort chip keeps its column and arrow. Below the Match column minimum, omit the meter to protect the exact percent and band.

A new table builds on `TranscriberTableColumn`, `TranscriberInlineTableLayout.layout(_:tableWidth:scale:)`, `TranscriberTableHeader`, `TranscriberInlineTextCell`, `transcriberInlineCell(_:)`, `TranscriberTableGroupHeader`, `TranscriberTableDisclosure`, `TranscriberTableChildRow` and `TranscriberTableSortMemory`, and keeps each page's own save rules in its view.

### Guided forms

When a page edits one item through several blocks of text, such as a meeting template's instructions and output layout, it reads as a guided stack: one column, each block named for what it does, with one line of help, and the rules stated once where they apply. The Templates page was the first. The shared parts live in `form-parts.swift`, the menu trigger in `item-context-menu.swift`, and the visual reference is the **Guided Form** entry in `design-system.html`. Each part names the open-source component it follows under **References** below. Untitled UI comes first, and React Aria fills in where Untitled UI has no counterpart or leaves the keys to it. Anatomy, states and keys are translated into theme roles and `rem` steps, never copied web styling.

- **Section header.** `TranscriberFormSectionHeader`: the title in `headline` `textPrimary` and a VoiceOver heading, an optional neutral tag such as "Optional", a short caption in the metadata size and `textTertiary`, one help line in `caption` `textSecondary` under it and an optional trailing control. The help line may change with the state it explains, as the layout help does once a layout is set.
- **Callout.** `TranscriberCallout`: a 12pt glyph, a message in `caption` `textSecondary` whose lead words may be semibold `textPrimary` (`TranscriberCallout.lead`), and up to two actions under it, on `backgroundRaised` with a 1pt `surfaceBorder` edge at `cornerMedium`. Two tones, `info` and `suggestion`, change only the glyph: a callout explains or offers and never carries a state hue, as a card does not.
- **Insert tag group.** `TranscriberTagGroup` with `TranscriberInsertTag`: a group title in the metadata ink, then tags that put a token at the caret. A tag is the neutral badge's weight in fixed pitch on `surfacePrimary` with a 1pt `surfaceBorder` edge at `cornerSmall`, 22pt high, `backgroundHover` under the pointer, and an optional 9pt leading glyph that says who fills it. Tags are not removable or selectable. Each one is a button, so Tab reaches it, Space runs it and VoiceOver reads "Insert {{date}}". When the editor does not hold the caret the token goes on its own line at the end.
- **Popover title.** `TranscriberPopoverTitle`: the heading of a popover that holds a picker, in `captionMedium` with an optional detail, so VoiceOver says what opened. The Templates icon button opens the icon grid this way.
- **Menu button.** `TranscriberMenuButton`: a quiet button with a 9pt `chevron.down` that opens the Menu panel anchored under itself on a click, Return or Space. It is the app's own dropdown where a SwiftUI `Menu` would draw a native pop-up, and it shares the anchored presenter, filter, keys and VoiceOver of the item context menu.
- **Column.** A guided stack sits against the sidebar like the other library lists and caps its editing column at `editorColumnMaxWidth`, 760pt, rather than centring the page in the wide cap. Beside a list, the detail starts on the line of the list's first section heading (`TranscriberListSectionHeader.topInset` plus the list's own inset), so the two columns share a top edge.
- **Text area.** `TranscriberTextAreaChrome`, applied with `transcriberTextArea(isFocused:isInvalid:)`: the well of a multi-line editor, its preview and any read-only copy shown in its place, on `backgroundBase` at `cornerMedium` with the `TranscriberFieldStyle` edge, so it reads as the same kind of box as a one-line field. At rest it draws the resting edge, focused the focus ring, invalid the `destructiveText` edge. A read-only text keeps the editor's type and well, as a Templates starter does, so it reads as the template a duplicate opens.

#### References

- **Section header** follows Untitled UI's [input label and hint text](https://www.untitledui.com/react/components/inputs) for the label above, the persistent hint under it and a marker beside the label, here the "Optional" tag in place of the required asterisk. The trailing control and the title as a heading come from Untitled UI's [section headers](https://www.untitledui.com/react/components/section-headers). It has no keys of its own. VoiceOver reads the title as a heading, so the rotor walks a form block by block.
- **Callout** follows Untitled UI's [Alert](https://www.untitledui.com/react/components/alerts): a leading icon, a title, supporting text and an action row under the text. The title becomes semibold lead words inside the message. The colour variants become two glyph tones with no hue, and the dismiss button is left out because a callout explains a lasting rule. It is read in place as text and never posted as an announcement, as an inline alert is.
- **Insert tag group** follows Untitled UI's [Tags](https://www.untitledui.com/react/components/tags), which is React Aria's [TagGroup](https://react-spectrum.adobe.com/react-aria/TagGroup.html): a group label, the list and the tags, at the small size, with selection mode none and no remove button. From React Aria comes the group label as the group's accessible name. React Aria walks tags with the arrow keys inside one Tab stop. Here each tag is a button that Tab reaches and Space runs, the Mac's full keyboard access model, because a tag runs an insert rather than holding a selection.
- **Popover title** follows React Aria's [Popover](https://react-spectrum.adobe.com/react-aria/Popover.html) holding a [Dialog](https://react-spectrum.adobe.com/react-aria/Dialog.html) whose heading names it, since Untitled UI has no popover. VoiceOver hears the title as a heading first, so it says what opened.
- **Menu button** follows Untitled UI's [Dropdown](https://www.untitledui.com/react/components/dropdowns), whose root is React Aria's MenuTrigger ([Menu](https://react-spectrum.adobe.com/react-aria/Menu.html)): a pressable trigger with a trailing chevron, then the popover and the menu, here the Menu panel anchored under the trigger. From React Aria come Return or Space to open, the arrows to move, Return to run and Escape to close. Down Arrow on the trigger is not wired to open it. VoiceOver reads the title and "Opens a menu".
- **Text area** follows Untitled UI's [Textarea](https://www.untitledui.com/react/components/textareas): the label and hint parts are the section header above, and the well takes its states (resting edge, focus ring, invalid edge). The native text view keeps typing, undo, dictation and input methods, as the platform's behaviour comes first.

### Folder browser

The Meetings page is one Finder-style browser that merges the old Date and Folder modes. Column 1 always lists All meetings, Unfiled and the top level of the folder tree, and the place chosen there opens as the next column: All meetings and Unfiled as day-grouped meeting rows, a folder as its subfolders followed by its own meetings in week and month groups. It was the first user of the round-four timeline folder tile and of the shared tile grid and slider. The visual reference is the **Folder Browser** entry in `design-system.html`, and the approved artboards are in the merged meetings browser packet's `mockups/`. The rules behind it are the pure `FolderSummaryLogic` and `FolderBrowserLogic` in `meetings-list-layout.swift`, and the views are `FolderTile`, `FolderSummaryDetail`, `TranscriberPathBar`, `FolderBrowserTodayLine` (in `meetings-today-line.swift`) under a folded Today band, `FolderBrowserListRowView`, `FolderBrowserColumnRow` and `TranscriberBrowserColumns` in `meetings-folder-browser.swift`, with the people parts in `person-card.swift`, over the shared `TranscriberTileGrid`, `TranscriberSlider` and `TranscriberSortChip`. The grid keys follow React Aria's GridList, the sort chip follows Untitled UI's Dropdown trigger over React Aria's MenuTrigger, the slider follows Untitled UI's Slider, and the tile plate borrows the app's own card anatomy. Nothing from those libraries' styling crosses over: every value is a theme role or a `rem` step.

- **Three views and the default.** Icons, List and Columns, switched from the header's segmented control or with Control-Command-1, 2 and 3 (Command-1, 2 and 3 already jump to sidebar rows). A place with no picked view follows the width: Columns when the width holds the 268 point places column and a 220 point ancestor column at the current zoom, List when it cannot, from `FolderBrowserLogic.defaultView(width:zoom:)`, and it is worked out again on every resize and zoom. A view the person picks for a place, and "Use as defaults" in the action panel, still win. The sort and the icon size are remembered per place as before. A one-time migration of `meetings.folderBrowser.v1` dropped the stored view choices and kept the sorts and icon sizes, and the old grouping preference is removed.
- **Icon view.** Folders are the timeline tile, `FolderTile(summary:width:state:)`, in three tiers chosen from the unzoomed width: small under 64 points, medium 64 to 119, large 120 and up, drawn at 48, 96 and 144. The tier fixes the corner radius (`cornerSmall`, `cornerMedium`, `cornerLarge`). The plate is `backgroundRaised` with a white hairline at `opacitySubtle`. Hover lifts it to `backgroundHover` with the `surfaceBorder` edge, and selection to `surfaceSelected` with the `borderStrong` edge and a `listIron` name pill. A `Canvas` draws the lower half as a faint eight-week axis (white at `opacitySubtle`) with one bar per meeting in the window (white at `opacityMedium`, height the meeting's length capped at an hour), the newest bar in `accent`. Medium adds the newest date top left, large adds its length top right and two month marks under the axis. Empty is an unfilled plate with a dashed edge and no text on the tile, and its info line reads "0 meetings" through `FolderBrowserLogic.tileInfoLabel(_:)`. There are no tag colours. All meetings and Unfiled sit above the Folders section as place rows, each with its newest meeting. Meetings never draw as tiles: inside a folder they follow the tiles as meeting rows in week groups. The icon-size slider sits in the header in icon view and has no key. Command-Plus and Command-Minus zoom the window.
- **List view.** The shared sortable header, `TranscriberTableHeader`, over the columns Name, Latest, Last meeting, Meetings, Recorded and People. Latest shows the newest meeting by title and date and does not sort. The other five share the sort with the sort chip. All meetings and Unfiled lead, then the folders. A folder that holds subfolders has a `TranscriberTableDisclosure` triangle that folds its subfolders out below it. Rows keep the plain folder glyph. A place's meetings follow as meeting rows in date groups. List shows one level at a time.
- **Column view.** See [Columns browser](#columns-browser).
- **Meeting rows.** Every meeting in every view is the 44 point `TranscriberListRow` with the meeting glyph, the title on the first line, the folder and match count on the `subtitleLine` in metadata below it, the [Avatar stack](#avatar-stack), the time (or the date inside a folder, "Today", "Yesterday" or `25.12.2026`) and the length. A row in a column that is not the last is the compact row with the title and the date under it, since 220 points cannot hold a title beside a date or faces.
- **Preview pane.** 344 points on a wide page and 284 on a compact page that still fits it, hidden below that. A selected meeting shows its notes with its people as [Person card](#person-card) chips, two to a line when both whole names fit and one to a line otherwise. A selected folder shows `FolderSummaryDetail`: the large tile above the folder name, Last meeting, Recorded and People facts, and its newest three meetings. All meetings shows the same summary over the whole library, named Library.
- **Header.** One 40 point row, the [Path bar](#path-bar): back, forward, the full path, the count and recorded time, the icon-size slider in icon view and the view switch. The action bar is the row above it, and nothing is drawn at the foot of the browser. Type-to-select, arrows, Return or Command-Down to open, Command-Up for the enclosing place, Command-[ and Command-] for back and forward.
- **Today band and Up next line.** At All meetings and at the Meetings root, with no search and no person filter, the Today band stands above the browser across the full width, and a folder or Unfiled with a meeting of today shows its own meetings there: a header with the day, the counts and the next meeting, today's meetings as cards, the Finished disclosure and the day line. A page lower than 620 points at actual size, as at 150 percent zoom, draws the compact form with one row of cards that scrolls sideways and the disclosure in the header. The caret at the end of the header folds the band, and the choice is remembered. Folded, one Up next line takes its place: the next event's full time range, its title, how many more are on today, the labeled Capture mode trigger with radio choices checked on the current mode, and its Join or Add to meetings action with Command-T. The two never show together. Without a readable calendar the band adds one bar notice with the button that mends it and a close button.
- **Person filter.** Meetings with a person filters the browser in place and shows a removable chip with the person's name beside the search field. Clearing the filters removes it.
- **No native dropdowns.** The view switch is the segmented control with icon-only segments and their `accessibilityTitle`. The sort chip, the scope chip, every path-bar part and the person card open the Menu panel through the shared anchored presenter.

### Limited Liquid Glass prototype

`TranscriberFloatingGlassButtonStyle` applies native regular glass on macOS 26 and later.
No screen uses it today: the sidebar collapse button draws `SidebarRowButtonStyle`. The meeting chat composer opens with Command-J as a
raised floating panel over the action bar, with a solid input surface.
A navigation affordance that takes the style keeps its dimensions, label
bounds, actions and keyboard-focus ring. There is no glass on reading surfaces,
list rows or the expanded native chat editor. Do not layer the solid button
bevel or a custom blur behind native glass.

Reduce Transparency, Increase Contrast, disabled controls and macOS versions
before 26 use the solid raised style. Reduce Motion disables
interactive glass reactions while retaining an immediate pressed fill. A glass control does not morph into other surfaces, and glass controls near each other
must share a `GlassEffectContainer`. Keep this prototype limited until native
visual, accessibility and performance validation supports broader adoption.

### Brand and identity

Write the visible brand as **Skilled Transcriber**, with the short label
**Transcriber**. Display-name changes do not change bundle
IDs, executables, support folders, database paths, keychain identifiers or sync
identity. Older configurations continue to use their existing local data.

### Component manifest and entries

[`components.json`](./components.json) is the one list of shared components. Each entry names the component as a designer would, its tier, its Swift type and file, its variant axes, its slots and parts, its behaviour model and its README and HTML entries. A component is one of two tiers. Tier 1 is a single configurable component whose enums are its variants, such as Button and Badge. Tier 2 is a collection or an overlay: a tested behaviour model plus a data-driven Root with named slots, such as the Menu panel and the editable table. An axis's values are the Figma variant property values, its property name is the Swift parameter name, and a slot name is the Figma layer name. Read the manifest before building a view: reuse a listed component, and add a new shared one to the manifest with its entry.

`DesignSystemManifestTests` checks the manifest against the code and these docs. Parity checks that each Swift type, part and model exists, that each axis lists exactly its enum's cases, and that each README and HTML anchor resolves. The unlisted check finds a shared `Transcriber` view that the manifest does not name. Both are enforced: any finding fails the gate, so a new shared view, a missing entry or a drifted axis cannot ship unnoticed.

Each entry follows [`component-entry-template.md`](./component-entry-template.md): Anatomy, Variants and sizes, States, Keyboard and accessibility, and Usage. The designer owns the first four. Badge below is the worked example.

#### Badge

A small label that names a status, a source or a tag beside the content it describes. Tier 1, a single component. Follows Untitled UI's Badge (`base/badges`) for its anatomy and its rule that status reads in words, and keeps the app's one size and rationed hues rather than Untitled UI's sizes and twelve colours.

**Anatomy.** Three slots in drawing order. The container is a tag with the `cornerSmall` radius, 6pt of padding at the sides and 2pt above and below. The optional leading status dot is a 6 point circle that carries the live state. The leading icon is optional: a Phosphor glyph at `glyphSmall` (14 points) in the label's ink through `TranscriberStoredIcon`. The label is one line of Inter 11 medium, or the monospaced face for a short identifier read as a token, such as a device name. A neutral label truncates at its tail once its column runs out. A status tone keeps its whole label so a row never collapses it to an ellipsis.

**Variants and sizes.** One axis, `tone`, with six values. Each tone draws its text role on a 12 percent tint of the same hue, so a badge keeps its contrast on its own fill:

- `accent`: `accentText` on `accent`.
- `success`: `successText` on `success`.
- `info`: `info` on `info`.
- `warning`: `warningText` on `transcribing`, the amber.
- `destructive`: `destructiveText` on `recording`, the coral.
- `neutral`: `textPrimary` on `surfacePrimary`. A list row's tags take `textSecondary` instead, as Raycast's do.

There is one size on purpose, so two badges side by side always weigh the same, and the text stays at the metadata size so a badge never competes with the content beside it.

**States.** Rest only. A badge is not a control: it has no hover, pressed, focused, selected or disabled state. A clickable chip is a button instead (see Usage).

**Keyboard and accessibility.** No WAI-ARIA widget pattern: a badge is static content. It takes no focus and no key. VoiceOver reads the label as text in the element around it, and never reads the leading icon, which is hidden. So the label must say the state in words, and a tone is never the only carrier of meaning. A row that collects badges, such as a Menu panel row's capability tags, reads them as its hint.

**Usage.**

- Use it for a status (take the state's tone), a source or a tag (take `neutral`, because a hue there would read as a state).
- Use a filter chip, `.transcriber(.tinted, shape: .capsule)` when on and `.quiet` when off, for anything the reader clicks.
- Use the list row's dot accessory where a row has no room for a word, with its label for VoiceOver.
- Use the toolbar tab's badge for a count on a tab.

Swift: `TranscriberBadge(text:tone:monospaced:symbol:neutralInk:)` in `design-system/atoms/badge.swift`.

Component page: [Badge](./components/badge/README.md)

#### Notice

One notice model for the in-window notices and the action-bar toast, now including the raised blocker card a blocked page shows with its one recovery action. Tier 1, a single component. Follows Untitled UI's Alert and Toast primitives, translated into the Raycast surface roles.

**Anatomy.** A style, an optional title, a message and optional actions. The panel style draws a tinted tag with an optional leading glyph. The failure panel adds the warning glyph and the stronger red-tint edge. The warning panel adds the warning glyph, the warning tint and border and an optional trailing Retry action. The progress banner draws a small `ProgressView`, a semibold title, a caption status line, a cancel action and the raised card chrome. Its `statusRows` slot draws `ProgressStatusRow` rows, so the transcription row shows a determinate bar and count only from reported processed audio seconds and otherwise stays indeterminate with no made-up fraction. The bar style draws one line with an optional leading glyph, an inline title in primary ink, an optional secondary action and an optional close button. The blocker style draws a raised 472 point card with a leading status glyph, a semibold title, a secondary message and an optional primary action. The outcome style draws the raised result card a page shows over its list after a move or a reorder: a leading glyph, a semibold title, a secondary message, one trailing secondary button and a close button.

**Variants and sizes.** Two axes: `style`, with `info`, `success`, `failure`, `warning`, `progress` and `neutral`, and `presentation`, which picks `panel`, `bar`, `banner`, `outcome`, `toast`, `progressBanner`, `blocker` or `compact`. `actionTitle` and `action` add one action, including a trailing Retry on failure, warning and progress panels. `secondaryActionTitle` and `secondaryAction` add a second way on to a failure or warning panel, and both buttons then stand in a row under the text. `onDismiss` adds the close button and `dismissHelp` names it. `symbol` overrides the leading glyph. `glyph` swaps a panel's or outcome card's mark while the style keeps its inks. There is one text size per presentation from the type ramp.

**States.** Rest only. An enabled or disabled action follows the shared secondary button style. A progress notice is moving by nature and is announced as a status.

**Keyboard and accessibility.** No widget pattern. The message is read as text, the action is a native button, and the close button carries the dismiss label. A progress notice labels its spinner with its own title. A notice never carries meaning in its hue alone, the message says the state in words.

**Usage.**

- Use `TranscriberNotice` for an inline update, error, success or progress notice, for an action-bar toast or invitation, for the meeting page processing banner and for a blocker card that names why a page cannot act and the one remedy.
- Use `TranscriberBadge` for a small static state label and `TranscriberCallout` for a guided-form callout with rich content.
- Use the `outcome` presentation with Undo after a finished move and Try again after a failed one.
- Do not build a new notice view per screen.

Swift: `TranscriberNotice(style:presentation:title:message:...)` in `design-system/molecules/notice.swift`.

Component page: [Notice](./components/notice/README.md)

#### Icon

A Phosphor glyph drawn as a SwiftUI vector at one of the five design-system sizes. Tier 1, a single component. Follows Untitled UI's [Buttons](https://www.untitledui.com/react/components/buttons) for how a glyph sits in a control: it fills the `iconLeading` or `iconTrailing` slot of the control rather than being a control itself, and an icon-only control carries its own label because the icon does not speak. Follows Radix's [Accessible Icon](https://www.radix-ui.com/primitives/docs/utilities/accessible-icon), since Untitled UI has no icon primitive of its own, for the accessibility split: the glyph is hidden by default and one optional `label` turns it into an announced image with no visual change. The artwork and the three weights come from [Phosphor Icons](https://phosphoricons.com) 2.1.1 ([`@phosphor-icons/core`](https://github.com/phosphor-icons/core)).

**Anatomy.** Two slots in drawing order: the `glyph`, a filled Phosphor path on a 256 unit grid scaled into the square frame, and the optional `badge`, a small second Phosphor glyph at the lower trailing corner. With a badge the main glyph takes 84 percent of the frame at the top leading corner and the badge takes 54 percent at the bottom trailing corner, so the pair stays inside the square. A gap of 8 percent of the frame, close to one Bold stroke, is cut out of the main glyph around the badge's convex outline, so a badge with a hole, such as the gear, never shows the main glyph through its middle. The frame is the size token the caller passes.

**Variants and sizes.** Two axes. `weight` has `line` (Bold, the default for every UI glyph), `state` (Fill, for play, pause, stop, record, check and other state glyphs) and `display` (Regular, for 24 points and up). `badge` has `none` plus the twelve composed badges: `plus`, `gear`, `warning`, `questionMark`, `arrowRight`, `microphone`, `magnifyingGlass`, `check`, `record`, `waveform`, `text` and `chat`. Five sizes: `glyphMicro` 10, `glyphSmall` 14, `glyphMedium` 16 (the default), `glyphLarge` 20 and `glyphDisplay` 32, all `rem` tokens on `TranscriberTheme`.

**States.** No interaction states. The glyph takes the surrounding element's foreground role. A state glyph takes the `state` weight and a display glyph the `display` weight. The app never draws hover, pressed, focused or disabled variants of a glyph: the enclosing control or row supplies that change of ink.

**Keyboard and accessibility.** None, decorative content, never focusable. The glyph is hidden from VoiceOver by default. An icon-only button carries its own accessibility label and help text, as Untitled UI asks of an icon-only button. A glyph that carries meaning with no text beside it (a warning mark, a tool status, the arrow between a heard word and its replacement) passes `label`, and VoiceOver reads it once as an image with that label, as Radix's Accessible Icon does. A trailing accessibility label does not work: the glyph is already hidden, so the label is never read, and a convention test rejects it. A state is never carried by the glyph alone: a row or button names it in words or carries its accessibility value. The glyph follows Increase Contrast through its foreground role and does not mirror automatically in right-to-left layouts.

**Usage.**

- Use it for every new glyph in the app.
- Pass `label` only when the glyph is the only carrier of its meaning. Inside a labelled button or a row with text, leave it unset.
- Use `TranscriberStoredIcon` for a symbol name that comes from stored data or a shared string table.
- Use a custom mark (`QuillIcon`) for the brand shapes that stay custom.
- Never add `Image(systemName:)` or a native symbol image outside the allowlist: App Shortcuts, `apple.logo` and the translator fallback.

Swift: `TranscriberIcon(_:size:weight:badge:label:)` in `icon.swift`, backed by `TranscriberPhosphorIcon(_:size:weight:badge:isDecorative:)`, `TranscriberPhosphorShape`, `TranscriberPhosphorBadgedShape` and `TranscriberPhosphorBadgeLayout` in `phosphor-icon.swift`.

Component page: [Icon](./components/icon/README.md)

#### Stored icon

A Phosphor glyph for an SF Symbol name that comes from stored data, an imported template, a chat skill or a shared string table. Tier 1, a single component. Follows the same references as Icon: Untitled UI's [Buttons](https://www.untitledui.com/react/components/buttons) leading-icon slot and Radix's [Accessible Icon](https://www.radix-ui.com/primitives/docs/utilities/accessible-icon) for the optional `label`.

**Anatomy.** One slot: the `glyph`, drawn by `TranscriberPhosphorIcon` at the given size and the translated weight and badge. A name with no Phosphor counterpart draws the system symbol at the same optical size instead, without changing the stored value.

**Variants and sizes.** One axis-less component in the five sizes of Icon: `glyphMicro` 10, `glyphSmall` 14 (default callers choose), `glyphMedium` 16, `glyphLarge` 20 and `glyphDisplay` 32. An optional `weight` override lets an empty state draw its display glyph with the Regular display weight. The translation table holds 255 SF names and composes a badge for the 16 weak matches.

**States.** No interaction states. The enclosing control supplies ink and state. The translation runs on read every time and is never written back to stored data.

**Keyboard and accessibility.** None, decorative content, same as Icon. The stored name's translation is invisible to VoiceOver, and so is the fallback system symbol, which would otherwise read its raw symbol name. The enclosing control's label names the action. A stored glyph that carries meaning on its own, such as a list row's trailing status mark, passes `label` as Icon does.

**Usage.**

- Use it for meeting template icons, chat skill icons, the `menu_bar_icon` choice, menu-label symbols and `TranscriberAction.symbol` values.
- Use `TranscriberIcon` for a literal glyph name so the compiler checks the case.
- Use `TranscriberGlyphImage` on AppKit surfaces. Pass `accessibilityDescription` when the image is the only thing that names its button or view, and never change a returned image in place: it is the shared cached copy.

Swift: `TranscriberStoredIcon(symbol:size:weight:label:)` in `icon.swift`, with `TranscriberGlyphTranslation.descriptor(for:)` in `glyph-translation.swift` and `TranscriberGlyphImage` for AppKit.

Component page: [Stored icon](./components/stored-icon/README.md)

#### Icon button

A square icon-only control with a shared hit target and the shared button chrome. Tier 1, a single component. Follows Untitled UI's icon-only button rule, a glyph with its own accessible label and React Aria's Button for keyboard activation.

**Anatomy.** One slot, the icon label, drawn inside the square target. The target is 22, 28 or 36 points depending on size. The optional `TranscriberIconLabelStyle` pairs a glyph with a title in one horizontal label and sizes the glyph frame from the same control size.

**Variants and sizes.** Three axes: `size`, `tone` and `shape`. `size` is a `TranscriberControlSize`, with `compact` (22 point target, `glyphSmall` 14), `regular` (28, `glyphMedium` 16) and `large` (36, `glyphLarge` 20). `tone` picks `quiet`, `raised`, `secondary` or `primary` chrome. `shape` is rounded, capsule or circle.

**States.** Rest, hover, pressed, focused and disabled through the shared button chrome. Quiet adds a neutral fill on hover and press. Raised and secondary carry edge depth. Primary keeps lifted depth. Keyboard navigation draws the shared `transcriberFocusRing`, and a mouse click leaves none. Disabled dims the ink. `disabledPlate: false` draws no fill and no edge on a disabled button.

**Keyboard and accessibility.** Native `Button` semantics. The glyph is hidden from VoiceOver, so the button must pass an accessibility label and help text. Return and Space activate it. The square target never shrinks below the named size.

**Usage.**

- Use it for a single glyph action in a toolbar, header, field or row.
- Pass an accessibility label that names the action, never the glyph.
- Use `TranscriberButtonStyle` for a text action and `TranscriberSwitchStyle` for an on and off setting.
- Use `TranscriberPlayerButtonStyle` for a circular media play control over a waveform.

Swift: `TranscriberIconButtonStyle(size:tone:shape:disabledPlate:)` and `.transcriberIcon(size:tone:shape:disabledPlate:)` in `design-system/atoms/icon-button.swift`.

Component page: [Icon button](./components/icon-button/README.md)

#### Icon label

A glyph and a title set as one label from a shared control size. Tier 1, a single component. Follows Untitled UI's `iconLeading` slot pattern and SwiftUI's `LabelStyle` contract.

**Anatomy.** Two slots in drawing order: the `icon` glyph in a fixed square frame and the `title` text beside it. The spacing defaults to `spacing6` and can be overridden.

**Variants and sizes.** `size` takes `compact`, `regular` or `large`, which sets the glyph frame to the `glyphSmall`, `glyphMedium` or `glyphLarge` role. `showsTitle` hides the title while keeping the glyph slot for an icon-only label.

**States.** No states of its own. The enclosing `Button` or row paints hover, pressed, focused, selected and disabled ink through its own component.

**Keyboard and accessibility.** It draws no control, so it has no key contract. VoiceOver reads the title and skips the decorative glyph. When the glyph is the only carrier of meaning, the enclosing control carries the label.

**Usage.**

- Use it inside a `Button`, a menu trigger or a settings row where a glyph sits beside a title.
- Use `.labelStyle(.transcriberIconLabel(size:))` rather than per-site glyph frames.
- Use `TranscriberIconButtonStyle` for an icon-only action.

Swift: `TranscriberIconLabelStyle(size:spacing:showsTitle:)` in `design-system/atoms/icon-button.swift`.

Component page: [Icon label](./components/icon-label/README.md)

#### Segmented control

A row of mutually exclusive choices, such as the folder browser's view modes, the Settings page's section tabs or the onboarding meeting start sentence. Tier 1, a single configurable component with two styles. Follows Untitled UI's Button group for the track and segment anatomy, React Aria's ToggleButtonGroup for single selection, Ark UI's Segment Group for the radio group parts and Mantine's SegmentedControl for the sliding indicator.

**Anatomy.** Five slots: `segments` is the track, `segment icon` is an optional glyph, `segment label` is the 12 point label, `key cap` is the optional shortcut hint in the keyed style and `indicator` is the sliding chosen plate. In the switch style the track is `surfacePrimary` at 8 points and the chosen segment draws its button kind, in the keyed style the track is `backgroundRaised` at corner 7 with a `listBorder` edge and the chosen segment sits on an `accent` plate with `onAccent` ink.

**Variants and sizes.** Four axes. `fillsWidth` stretches the track to its column. `style` has `switch` and `keyed`. `size` has `regular` (26 point segment in a 30 point track, for a control alone in its row) and `compact` (18 point segment in a 22 point track, for a dense panel). `control(_:)` takes a `TranscriberControlSize` and makes the whole track exactly 22, 28 or 36 points high, for a switch that shares a row with buttons and fields. `selectedKind` is the button kind the chosen switch segment takes: `primary`, `recording`, `secondary`, `raised`, `tinted`, `destructive`, `destructiveTinted` or `quiet`.

**States.** Rest, hover, pressed, focused, selected and disabled come from the shared button style in the switch style. The chosen segment takes its kind, and a `tinted` choice adds the selection outline so the state never rests on the tint alone. An `unset` option keeps a quieter secondary face and reads Default to VoiceOver, as the chat inspector's Provider default segment does before Custom reveals the creativity slider. One label weight serves both states, so choosing never shifts a segment's width. The keyed style slides its indicator between segments and honours Reduce Motion. Disabled segments draw in `textSecondary` and keep the selection outline for every kind, so the chosen segment stays visible and never reads dimmer than its neighbours.

**Keyboard and accessibility.** Maps to the WAI-ARIA radio group in single selection. The arrows move to the adjacent segment and choose it, wrapping at the ends, and Home and End jump to the first and last. Each segment is a Button, so Tab reaches it and Space or Return chooses it. VoiceOver reads the group label, then each segment's name with the selected trait on the chosen one.

**Usage.**

- Use it for two or three views or modes that switch in place.
- Use size: .regular for the onboarding Ask me and Manual meeting start choice, which draws a 30 point track with a 26 point segment and 2 point inset.
- Use the `keyed` style where each segment shows its own key cap on a page header.
- Pass `fillsWidth: true` in a narrow panel that stacks several switches, so their tracks share one width and the segments stay at the leading edge.
- Use the Menu panel through `TranscriberMenuButton` for four or more choices.

Swift: `TranscriberSegmentedControl(options:selection:accessibilityLabel:selectedKind:size:style:fillsWidth:title:symbol:shortcut:accessibilityTitle:unset:)` in `segmented-control.swift`, with the radio group model `TranscriberSegmentedControlLogic`.

Component page: [Segmented control](./components/segmented-control/README.md)

#### Tile grid

The icon view's grid of selectable tiles, as Finder's icon view draws one: a media picture over a name and one line of metadata, with hover and selected states. Tier 2, a behaviour model and a Root with named slots. Untitled UI has no grid list, so it follows [React Aria's GridList](https://react-spectrum.adobe.com/react-aria/GridList.html) with `layout="grid"`. From it come the split into a Root and an item part (`GridList` and `GridListItem` here are `TranscriberTileGrid` and `TranscriberTileGridCell`), single selection held in one place (`selectedKeys` with `onSelectionChange`, here the `selection` binding that a click and the page's arrows both write), arrow keys in two dimensions, type-to-select, a default action on double click or Return (`onAction`, here `onOpen`) and one spoken text per item. Translated into theme roles and `rem` steps.

**Anatomy.** Three slots in drawing order, the same names as the `slots` list: `media` is the item's picture (a Folder tile), `label` is the name under it and draws the selected pill, and `meta` is one quiet line in `textTertiary`. The Root lays the cells out in a fixed column count of `itemWidth`-wide cells with `spacing` between columns and `rowSpacing` between rows.

**Variants and sizes.** One axis, `state`, with three values: `rest`, `hover` and `selected`. The cell size is not an axis: the page passes `itemWidth`, and the folder browser takes it from `FolderIconSize` (48, 96 or 144 points at 100 percent). Every length is a `rem` step.

**States.** `rest` shows the media plate at rest. `hover` lifts the plate and the label's hover treatment. `selected` puts the item on the selected plate and the name on its pill, and the cell carries the selected trait to VoiceOver. A grid never takes a pressed or disabled state in this use.

**Keyboard and accessibility.** Maps to the WAI-ARIA grid pattern: Left and Right step one tile inside the row, Up and Down keep the column and clamp at the first and last row. A page that shows two sections, such as folders over meetings, starts the second on a new row: Up and Down cross between them and land on the nearest tile when the row on the other side is shorter (`TranscriberTileGridLayout.moved(_:count:columns:sectionStart:direction:)`). Typing letters selects the next title that starts with the typed prefix, wrapping round. The page routes the keys and opens the selected item on Return or Command-Down. Each cell is one button element whose spoken summary comes from the page's `accessibilityLabel`, such as "Dailies folder, 98 meetings, last meeting Today", with the selected trait on the chosen tile and the default action opening it. The media and pills are hidden from VoiceOver, so a spoken summary never reads a glyph or a bar.

**Usage.**

- Use it for a grid of folders in the folder browser's icon view.
- Use `TranscriberListRow` for a one-dimensional list of meetings or people.
- Use `TranscriberTableHeader` and a table layout for sortable columns.
- A new tile type plugs into the `media`, `label` and `meta` slots instead of drawing its own grid, and draws its media on `TranscriberTileState.plateFill` and `plateEdge`, so every tile lifts and selects the same way.
- Each cell carries its item's id, so a page scrolls the chosen tile into view with a `ScrollViewReader`.

Swift: `TranscriberTileGrid(items:selection:columns:itemWidth:spacing:rowSpacing:accessibilityLabel:media:label:meta:onOpen:)` in `tile-grid.swift`. The behaviour model is `TranscriberTileGridLayout`.

Component page: [Tile grid](./components/tile-grid/README.md)

#### Slider

The shared slider, in a step form and a range form. The step form is the folder browser's icon-size control: a short track whose thumb snaps to a small ordered set of steps. The range form is the Dictionary's matching threshold: a continuous value between bounds, with optional named marks at the presets. Tier 1, a single component. Follows [Untitled UI's Slider](https://www.untitledui.com/react/components/sliders) for the track, fill and thumb anatomy, [React Aria's Slider](https://react-spectrum.adobe.com/react-aria/Slider.html), which Untitled UI builds on, for the part split (`SliderTrack` and `SliderThumb`, here the shared `TranscriberSliderTrack`), the arrow keys with Home and End, and a value read in words, and [Mantine's Slider](https://mantine.dev/core/slider/) for marks at the preset points, in the app's own tokens.

**Anatomy.** The step form and range form have separate track geometry. `TranscriberSliderTrack` in `stepped-slider.swift` draws the step form as a 4 point `borderStrong` capsule, a `textSecondary` fill from the first step to the selected thumb and one 2 by 8 point capsule tick per step. Ticks through the selected index use `textSecondary` and ticks beyond it use `textTertiary`. Its 14 point thumb is `textPrimary` with a `borderStrong` hairline and an `accentText` focus ring. An unset step form instead places a hollow `backgroundBase` thumb with a 2 point `borderStrong` ring at the middle step and draws every tick `textTertiary`. `TranscriberRangeSliderTrack` in `slider.swift` draws the range form as a 4 point `borderStrong` capsule and a `textSecondary` fill to the clamped fraction. Round 4 point preset marks use `textSecondary` when `mark <= clamped` and `textTertiary` beyond them. Its 14 point `textPrimary` thumb has a `borderStrong` hairline and a focus ring. Small 4 and 8 point `textTertiary` dots at the ends show the range.

**Variants and sizes.** One axis-less control in one size, with the track 96 points wide in the step form and the caller's width in the range form, 228 points by default. The steps come from the page's value list, such as the three `FolderIconSize` cases. The range form takes bounds, a step of 0.01 by default, and optional `TranscriberSliderMark` values such as the Loose, Default and Strict threshold presets.

**States.** Rest, dragging, where the thumb follows the pointer to the nearest step or value, and keyboard navigation, which draws the ring after Tab or the arrow keys while a mouse drag leaves none. It never takes a selected, disabled or invalid state.

**Keyboard and accessibility.** Maps to the WAI-ARIA slider pattern with discrete stops or a continuous range. Left and Down step down, Right and Up step up, Home and End jump to the ends, and a drag or click anywhere on the track picks the nearest step or value. VoiceOver reads the label and the current step or the value with its band, such as "Icon size, Medium" or "Matching threshold, 85%, Default", and adjusts it with increment and decrement. The app gives it no keyboard shortcut, because Command-Plus and Command-Minus zoom the window.

**Usage.**

- Use the step form for a small ordered choice beside a toolbar or status bar, such as the icon size.
- Use the range form with marks for a bounded value with presets, such as the Dictionary matching threshold.
- Use `TranscriberSteppedSlider` in a settings form where a label and a named value sit beside the track. It draws the same `TranscriberSliderTrack`, so a change to the track reaches every slider.
- A page that also routes arrows, such as the folder browser, gives them to the slider while `onFocusChange` reports it holds the keyboard. A slider that leaves the screen reports losing it.
- Use a filter chip for an on-or-off choice.

Swift: `TranscriberSlider(values:selection:label:valueLabel:trackWidth:)` and `TranscriberSlider(value:in:marks:label:valueLabel:step:trackWidth:)` in `slider.swift`.

Component page: [Slider](./components/slider/README.md)

#### Sort chip

The toolbar chip that names the current sort key and its direction and opens the Menu panel anchored under itself. Tier 1, a single component. Follows [Untitled UI's Dropdown](https://www.untitledui.com/react/components/dropdowns) for the trigger anatomy (a leading icon, the label and a trailing chevron on a bordered surface) and the grouped menu with section headers and a checked current item, and [React Aria's Menu](https://react-spectrum.adobe.com/react-aria/Menu.html) (`MenuTrigger` with `Menu`) for opening on a click, Return or Space, arrow navigation, Escape closing back to the trigger and a single chosen item. The menu itself is the shared Menu panel through `TranscriberMenuTrigger`.

**Anatomy.** Four slots in drawing order: an `arrowsDownUp` Phosphor glyph at `glyphSmall` in `textSecondary`, the key label in 12 point medium `textPrimary`, a small direction arrow (`caretUp` or `caretDown`) at `glyphSmall` in `textTertiary` (up for ascending, down for descending), and a `caretDown` in `textTertiary`. The surface is `surfacePrimary` at `cornerSmall` with a `surfaceBorder` hairline, 24 points high.

**Variants and sizes.** One size, in a full and a compact form. The direction arrow changes with the `ascending` property. The key label comes from the page's sort key, such as "Last meeting", "Name" or "Recorded time". The compact form, drawn in a narrow toolbar, keeps the icon, the direction arrow and the chevron and drops the key words, while `TranscriberSortChip.announcement(title:ascending:)` composes the label as `Sort: <field>, ascending` or `Sort: <field>, descending` and `TranscriberSortChip.help(title:ascending:)` composes the tooltip as `Sort by <field>, ascending` or `Sort by <field>, descending` from the same field and order parts, with the field lowercased in the tooltip while `announcement(title:ascending:)` keeps its case, so the field and order announce together on focus and hover.

**States.** Rest and open. While the Menu panel is open the panel draws over its anchor and the chip takes no separate fill. It never takes a disabled, selected or invalid state.

**Keyboard and accessibility.** Maps to the WAI-ARIA menu button: a click, Return or Space opens the Menu panel anchored below the chip, with the panel's own field, arrow keys, Return and Escape. VoiceOver reads the chip as a button named "Sort: Last meeting, descending" and the hint "Opens a menu" in both the full and the compact form, so the compact chip still names the field and order together. A row that is the current pick carries the chosen value in the panel.

**Usage.**

- Use it in a toolbar beside a view switch to name and change a page's sort.
- Use `TranscriberTableSortChip` inside an editable table beside its search field.
- Use `TranscriberMenuButton` for a plain text menu button without a sort.

Swift: `TranscriberSortChip(itemID:title:ascending:sections:width:compact:)` with `TranscriberSortChip.announcement(title:ascending:)` and `TranscriberSortChip.help(title:ascending:)` in `sort-chip.swift`.

Component page: [Sort chip](./components/sort-chip/README.md)

#### Folder tile

The timeline folder tile of the meetings browser: a flat dark plate whose lower half previews the folder's last eight weeks as thin bars. Tier 1, a single component. Untitled UI, shadcn/ui, Radix, React Aria and Base UI have no timeline tile, so the drawing is the app's own round-four design. Its behaviour is the item of [React Aria's GridList](https://react-spectrum.adobe.com/react-aria/GridList.html): the tile is the item's decorative media, and the grid cell owns hover, selection, the keys, the default action and the one spoken summary. Its plate is the shared tile plate, `TranscriberTileState.plateFill` and `plateEdge`.

**Anatomy.** Five parts in drawing order: the `plate` (`RoundedRectangle` at the tier's radius), the `timeline` canvas, the newest `date` top left, the newest `length` top right at the large tier, and two `month marks` under the axis at the large tier, each centred under the part of its month the window shows and held inside the padding. The canvas draws a white axis at `opacitySubtle` across the lower half and one rounded bar per meeting in the eight-week window at its date, its height the meeting's length capped at one hour, white at `opacityMedium`, the newest bar by date in `accent`. The tile is 1 to 0.78 wide to high, and the label and info line under it are the page's `label` and `meta` slots.

**Variants and sizes.** Two axes. `tier` has `small`, `medium` and `large`, picked from the unzoomed width: under 64, 64 to 119, and 120 and up, drawn at 48, 96 and 144 points. The tier picks the radius (`cornerSmall`, `cornerMedium`, `cornerLarge`), the padding (5, 9 and 12), the bar width (1.2, 1.6 and 2) and what text shows: none at small, the newest date at medium, the date, length and month marks at large. `state` has `rest`, `hover` and `selected`. A folder with no meetings is the empty variant: an unfilled plate with a dashed edge and no text on the tile at any tier. Its info line under the name reads `0 meetings` through `FolderBrowserLogic.tileInfoLabel(_:)`. Unfiled is a filled plate with a dashed edge. All meetings has no folder id either and keeps the solid hairline.

**States.** Rest is `backgroundRaised` with a white hairline at `opacitySubtle`. The empty rest plate is unfilled with the `surfaceBorder` dashed edge, and `borderStrong` while selected. Hover is `backgroundHover` with the `surfaceBorder` edge. Selected is `surfaceSelected` with the `borderStrong` edge, and the parent grid draws the name pill. A tile never takes a pressed, focused or disabled state.

**Keyboard and accessibility.** No WAI-ARIA widget pattern: the tile is the media of a tile grid cell, which owns the focus, click and keys. The tile is hidden from VoiceOver. The cell reads the spoken summary "Name folder, 38 meetings, last meeting 15.12.2026" or "Name, Empty folder", whether or not the tile shows text. VoiceOver never reads the bars, the axis or the month marks. Meaning never rests on the newest bar's Mist tint alone: the newest date prints from medium up and the summary carries the count and date in words.

**Usage.**

- Use it for folders in the icon view of the folder browser.
- Use the meeting row for meetings inside a folder in every view, never this tile.
- Use a plain folder glyph in list rows, column rows and menus, where a preview cannot read at that size.
- A category tag colour is not part of this tile. The operator's default is no tag colours.

Swift: `FolderTile(summary:width:state:)` in `meetings-folder-browser.swift`, with `FolderBrowserLogic.tileInfoLabel(_:)` for the `0 meetings` line. The summary comes from `FolderSummaryLogic.summaries(meetings:folders:participants:now:calendar:)`.

Component page: [Folder tile](./components/folder-tile/README.md)

#### Columns browser

The meetings browser's column view: one level per column, from the fixed first column of places down to the place being browsed. Tier 2, a behaviour model and a Root with named slots. Follows the Finder column view for the layout, with the place and folder row anatomy of [Untitled UI sidebar navigations](https://www.untitledui.com/react/components/sidebar-navigations) (an icon, a label, a trailing count and a chevron for a level that opens) and React Aria's [GridList](https://react-spectrum.adobe.com/react-aria/GridList.html) for one selection walked by the arrow keys. Colours, type and spacing stay the app's own.

**Anatomy.** Slots in drawing order. The `place column` is always first and holds two `place row`s, All meetings and Unfiled, a hairline, then the `folders header` (Folders in 11 point `textTertiary` with a plus button that makes a folder) and the top-level folders as place rows. A place row opens a place and always carries a description. It is 38 points high in every column, state and width (`FolderBrowserColumnRow.height`): a 14 point stored icon in `textTertiary`, the name in 13 point `textPrimary` over the newest meeting and its date in 11 point `textTertiary`, the count in 12 point medium monospaced `textTertiary` and a `caretRight` chevron. An empty place says "No meetings", and the line keeps its room when there is nothing to say yet. `latest` is a required value of the component, so a caller cannot draw a shorter row. A row that opens no place, such as a meeting, is a `meeting row` and not this part. Each later column is a `level column`: a folder's header with its own plus button, its subfolders as place rows, then its meetings as `meeting row`s under `section header`s. All meetings opens the `next event` card above its day groups: the full time range above the title, the labeled Capture mode trigger, the Join action and the explanation when joining will not transcribe. A 1 point `listHairline` separates the columns.

**Variants and sizes.** One axis, `view`, from `FolderBrowserViewMode`: `icons`, `list` and `columns`, of which this component draws `columns`. Column widths are role-aware through `FolderBrowserLogic.columnWidths(available:count:places:)`: a sole places column takes `TranscriberBrowserMetrics.places` at 268 points, every ancestor column caps at `TranscriberBrowserMetrics.ancestor` at 220 points and the active level takes the remainder beside the preview. In Columns the Meetings page draws the places column and the preview at fluid widths through `MeetingsPaneWidths.fitted(pane:)` and never drops a preview it shows. At 900 points the root is `[268, 632]` and two ancestors give `[220, 220, 460]`, so the active level fills the page and a short path does not stretch a column past the pane beside it. A meeting row in the last column is 44 points with its folder and match count on the secondary line, faces, time and length. In an earlier column it is the compact row with the title and the date under it. The browser opens on this view from 760 unzoomed points and on one list level below that. A picked view stays picked at every width, so Columns keeps its places column on a narrow page.

**States.** A place row takes the selection plate (`surfaceSelected`) when it is the place the next column shows, and `backgroundHover` under the pointer. A meeting row takes the `TranscriberSelectionPlate` when selected and the hover plate under the pointer. A folder being renamed swaps the name for the inline text cell, 22 points high here (`FolderBrowserColumnRow.nameFieldHeight`) where a table cell is 28, and keeps the icon, the description and the row height. A folder row that a meeting is dragged over accepts the drop. Columns never take a disabled state.

**Keyboard and accessibility.** Maps to the WAI-ARIA grid list. Up and Down walk the last column's order, Return or Command-Down opens a folder or a meeting, Command-Up goes to the enclosing place, typing selects by title, and Command-[ and Command-] step back and forward. Return commits an inline folder name and Escape reverts it. VoiceOver reads a folder row's spoken summary ("Workshops folder, 10 meetings, last meeting Today"), a place row's name and count, and a meeting row's title, folder, people, time and length, with the selected trait on the chosen row.

**Usage.**

- Use it for the Meetings page's column view.
- Use the List view's `FolderBrowserListRowView` rows for one level at a time in a narrow window.
- Use `TranscriberTileGrid` with `FolderTile` for folders in icon view.
- Never put meeting tiles in a column. Meetings are always meeting rows.

Swift: `TranscriberBrowserColumns(columns:width:content:)` with `FolderBrowserColumnRow` in `meetings-folder-browser.swift`, over `FolderBrowserLogic.columns(location:folders:summaries:meetings:query:sort:)` and `FolderBrowserLogic.columnWidths(available:count:places:)`.

Component page: [Columns browser](./components/columns-browser/README.md)

#### Path bar

The browser's one header row: back and forward, the full path from Meetings to the selection, a quiet figure and the page's controls. Tier 1, a single component with a controls slot. Follows [Untitled UI breadcrumbs](https://www.untitledui.com/react/components/breadcrumbs) for the trail of icon and text parts with chevron separators and the current part in a stronger weight, and React Aria's [Breadcrumbs](https://react-spectrum.adobe.com/react-aria/Breadcrumbs.html) for the current part marked as the page. The folder list of a part is the Menu panel behind the caret beside it, as Untitled UI's breadcrumb dropdown does it.

**Anatomy.** Slots in drawing order: `back` and `forward`, two 24 point chevron buttons, then the `trail` of `crumb`s with a `caretRight` `separator` at `glyphSmall` in `textTertiary` between them. Every separator stands in a 24 point square. After a crumb with folders inside it the separator is the `caret`, a button in the same square. A crumb is the place's stored icon at `glyphSmall` and its name in 12 point medium `textSecondary`, the last one in `textPrimary`, on a 24 point high hit area with a 5 point inset. Then the `meta` figure in `metadata` `textSecondary` ("10 meetings · 5h 26m") and the `controls` slot, where the meetings page puts the icon-size slider in icon view and the view switch. The row is 40 points high with a 12 point inset and a 1 point `listHairline` along its foot.

**Variants and sizes.** One size, 40 points high. There is no variant axis: what changes is the trail. The meetings browser's trail is Meetings, then All meetings or Unfiled or each folder from the top down to the place, then the selected item. An opened meeting's trail is Meetings, each folder down to its own, then the title. The narrow Meetings page ends its trail at the place.

**States.** Back and forward dim to `textTertiary` and turn off at the ends of the history. Every crumb before the last one is a link: under the pointer it takes the quiet button's hover fill, its name turns `textPrimary` and the pointer becomes the pointing hand. The last crumb is a link only when it names a selected folder that is not open yet, else it is plain text. A caret points down and turns `textPrimary` under the pointer, inside its own square, so pointing at the path never moves another part. After the last crumb a caret points down from the start. Keyboard focus draws the shared focus ring. When the trail is longer than the row it folds its middle into an ellipsis part, as Untitled UI's collapsed breadcrumbs do: first the root and the last two parts, then the root and the last part, then the last part alone, so the place and the selection always read whole. The ellipsis is a button that lists the hidden parts, and the meta figure never shrinks.

**Keyboard and accessibility.** Maps to the WAI-ARIA breadcrumb pattern inside a navigation group, with each crumb a link and each caret a menu button. Command-[ and Command-] run back and forward from anywhere on the page. A click, Return or Space on a crumb opens its place at the top level, without the old selection, search or person filter, and Back returns. A click, Space or Down on a caret, or a secondary click on its crumb, opens the Menu panel with that place first and then the places inside it, the current one checked. A row of the ellipsis list opens its place. While the path holds the keyboard the page leaves it Return, Space and the arrows (`onFocusChange`). VoiceOver reads Back and Forward with their keys as hints, a crumb as a link named "Open Clients", a caret as "Places in Clients", the ellipsis with the names it hides, and the meta figure as plain text.

**Usage.**

- Use it as the single header of a browsing page that has a history and a path.
- Do not add a second path or location row at the foot of the page.
- Never open a menu from a click on a crumb. The menu belongs to the caret and the secondary click.
- Use `TranscriberToolbarTabs` for flat sections that have no hierarchy.

Swift: `TranscriberPathBar(crumbs:meta:history:visits:canGoBack:forcedState:onFocusChange:onOpen:onBack:onForward:menuSections:controls:)` in `design-system/organisms/path-bar.swift`, with the crumbs from `FolderBrowserLogic.crumbs(location:selection:folders:summaries:meetings:)` or, for an opened meeting, `FolderBrowserLogic.documentCrumbs(meetingID:title:folderID:folders:)`. `forcedState` holds one part in a state for a picture.

Component page: [Path bar](./components/path-bar/README.md)

#### Avatar stack

The faces of a meeting's people on its row: up to three overlapping initials avatars and a +N count that collapses to the count alone under width pressure. Tier 1, a single component. Follows [Untitled UI avatar groups](https://www.untitledui.com/react/components/avatars) for the overlap, the ring that separates the faces and the trailing count, [shadcn/ui Avatar](https://ui.shadcn.com/docs/components/avatar) for the initials fallback, and React Aria's label rules so the group reads as names rather than letters.

**Anatomy.** Two slots: up to three `avatar`s, each a [Person card](#person-card) trigger in its `avatar` style (a 24 point `listIron` circle with the initials in 9 point `textPrimary`, ringed by a 1 point `backgroundBase` edge), drawn 4 points over the one before, and the optional `overflow` count, a 24 point `backgroundRaised` circle with "+2" in `metadata` `textSecondary`. The stack sits between a row's folder chip and its time.

**Variants and sizes.** One size, 24 points, through `TranscriberBrowserMetrics.avatar`. The limit is three faces (`TranscriberBrowserMetrics.avatarLimit`). The overflow shows only when a meeting has more than three people, from `TranscriberAvatarStack.overflow(_:)`. Under width pressure `ViewThatFits` collapses the stack to one 24 point count carrying the meeting's total people, so the faces yield before the row title truncates. The decorative reading variant is the shared part `TranscriberDecorativeAvatarStack` in `avatar-stack-reading.swift`: it takes names alone, draws the same overlapping initials on the shared metrics with a `backgroundRaised` ring and no triggers or count, and hides itself from accessibility, for a static card that names the people beside it.

**States.** An avatar's ring turns `borderStrong` under the pointer and takes the 2 point `accentText` focus ring (`TranscriberTheme.focusRingWidth`) while its card is open. The count has no hover state of its own and shows the hidden names as a tooltip. The stack never takes a selected or disabled state.

**Keyboard and accessibility.** No widget pattern of its own: each avatar is a button that VoiceOver names "Open Avatar Quinn in People", with a "Show person card" action. The count reads "2 more people" while faces show and the count-only chip reads "3 people", each naming the hidden people in its tooltip. Control-Command-P on a focused row opens the first avatar's card. A person is never told apart by the avatar colour, which is the same neutral for everyone. The decorative reading variant is hidden from VoiceOver because the same line names every attendee.

**Usage.**

- Use it on a meeting row with room for faces, in the last column, List and Icons views.
- Leave it off a compact row in an earlier column.
- Use the Person card chip style where the names should read, such as the preview pane.
- Use the decorative reading variant inside a static card that already names its people, such as the Sample notes preview.

Swift: `TranscriberAvatarStack(links:meetingID:)` in `person-card.swift` and `TranscriberDecorativeAvatarStack(names:)` in `avatar-stack-reading.swift`. Shared metrics live in `browser-metrics.swift`.

Component page: [Avatar stack](./components/avatar-stack/README.md)

#### Person card

A hover card for one person: who they are, what they share with the library and three ways on. Tier 2, a behaviour model and a Root with named slots. Follows [shadcn/ui HoverCard](https://ui.shadcn.com/docs/components/hover-card) and [Radix Primitives HoverCard](https://www.radix-ui.com/primitives/docs/components/hover-card) for the trigger and content split, the open delay and the rule that a click on the trigger still follows its link, [Untitled UI avatars](https://www.untitledui.com/react/components/avatars) for the avatar with a name and a supporting line, and React Aria's [Popover](https://react-spectrum.adobe.com/react-aria/Popover.html) for dismissal and focus. The card itself is the Menu panel with a header, so it anchors, dismisses and walks its actions like every other menu.

**Anatomy.** Slots in drawing order. The `trigger` is the avatar or chip the person hovers. The panel's `header` holds the `avatar` (36 points, initials in 12 point), the `name` in `headline` `textPrimary`, the `meeting count` ("28 meetings together") and `last meeting` lines in `caption` `textSecondary`, and `shared folders` under its label in `metadata` `textTertiary`, up to three folder paths with their counts and a "+2 more" line. A `listHairline` closes the header. The `actions` are three Menu panel rows: Open in People with the Return key cap, Meetings with the person and Rename speaker. The panel is 300 points wide (`TranscriberBrowserMetrics.card`), the List variant.

**Variants and sizes.** One axis, `trigger`, from `TranscriberPersonTriggerStyle`: `avatar` is the bare 24 point face in a row's stack, `chip` is a 20 point face with the name in a `backgroundRaised` capsule, two to a line in the preview pane when both whole names fit and one to a line when they do not. The card has one size.

**States.** Closed and open. A hover that rests on a trigger for 500 ms (`TranscriberBrowserMetrics.hoverDelay`) opens the card, unless another panel is already open. The trigger's ring turns `borderStrong` under the pointer and takes the 2 point `accentText` focus ring (`TranscriberTheme.focusRingWidth`) while its card is open. The action rows take the Menu panel's highlighted state. The card never takes a disabled state.

**Keyboard and accessibility.** Maps to the WAI-ARIA menu button with a menu, since every action is a menu row. Control-Command-P opens the card for the selected row's first person, the arrows move between the actions, Return runs one and Escape or a click outside closes the card and returns focus to the source face. VoiceOver reaches the card through the trigger's "Show person card" action, reads the header as one element and then the actions. A plain click on a trigger opens the person on the People page without the card.

**Usage.**

- Use it wherever a meeting's people show: row avatars and preview chips.
- Meetings with the person filters the browser in place and shows a removable chip beside the search field.
- Rename speaker opens the People page's inline rename for that person, the same speaker rename path. Never fork a second rename.
- Use `TranscriberMenuButton` for a menu that does not describe a person.

Swift: `TranscriberPersonTrigger(link:triggerID:style:)` presents `TranscriberPersonCard(name:count:last:folders:)` in `person-card.swift`, from a `TranscriberPersonLink` built over the shared people model.

---

Component page: [Person card](./components/person-card/README.md)

#### Action panel

The searchable command list a screen opens from its action bar or Command-K: grouped actions, a filter field, optional child pages, a notice, a preview and a key footer over the shared Menu panel surface. Tier 2, a behaviour model plus a data-driven Root with named slots. Follows Raycast's ActionPanel and React Aria's Menu collection model.

**Anatomy.** Slots in drawing order: the optional `page title` back row, the optional `filter` field, the optional `notice`, the scrolling `section` list, the `more below` line under a list that is longer than the panel, the optional `preview` and the optional `footer`. Each section holds an optional `label` and rows carrying a mark, icon, title, badges, subtitle, value and trailing key cap or chevron. `TranscriberActionPanelOverlay` places the panel under the trailing end of a header bar, or over the bottom trailing corner when it is passed the `footer` placement, with a click-away layer.

**Variants and sizes.** The state model `TranscriberActionPanelState` holds the page stack, filter text and selection. The default list viewport keeps the shared 340 point scroll cap. A list longer than its cap stops on a whole row (`TranscriberActionPanelLogic.listFit`) and names what continues with the `more below` line, a 24 point centred "More below" with a caret in `textTertiary` under a hairline, which fades once the last row is in view. A row draws its name 13 medium and its description 12 regular, at rest and while a filter is typed. A hosted list fits its rows between 220 and 330, and only a long name takes it further, up to 440. Under a floating surface (`transcriberZoomExempt`, or `staysActualSize` on a request) every part keeps the size of 100 percent. A host that bounds the whole panel passes `maximumHeight` in unzoomed points, and `TranscriberActionPanelLogic.listHeight` keeps the filter field, back row, preview and footer visible while only the command list scrolls, never below `TranscriberListMetrics.minimumActionPanelListHeight`.

**States.** Rest, hover, selected, pressed, focused, disabled and child page. The highlighted row takes the selection plate, hover fills the row, disabled rows use tertiary ink once and destructive rows use coral. A bounded list scrolls the highlighted action into view as the arrows move. A list longer than its room fades under a small caret at its lower edge until its last row is in view.

**Keyboard and accessibility.** Up and Down move and wrap, Option-Up and Option-Down jump to the first and last rows, as Home and End do, Return runs, Right opens a child page on its current row, or on the first enabled row when nothing is current, Left and Escape go back one level and close at the root, and Command-K toggles the panel. VoiceOver reads the menu roles, row title, value and state. A child page keeps its back row and Escape returns one page at a time before closing.

**Usage.**

- Use it for every menu, pop-up list, context menu and Command-K command list.
- Use `maximumHeight` when the panel floats inside a short surface, so its lower edge and footer stay visible.
- Use `TranscriberActionPanelOverlay` for the floating placement over a screen.
- Use `TranscriberPageMenu` in `custom-panel.swift` for a menu that opens from a row or chip inside its page, and `TranscriberPagePanel` for the same place with content of its own.
- Use `TranscriberCustomPanelHost` for a floating panel with content of its own, at a button or one cell of a table. Its window follows the height of the content.

References: [Untitled UI Dropdowns](https://www.untitledui.com/react/components/dropdowns) for the parts and states, [Base UI Menu](https://base-ui.com/react/components/menu) for the anatomy, [React Aria Menu](https://react-aria.adobe.com/Menu) for the keyboard model and [Radix Primitives Dropdown Menu](https://www.radix-ui.com/primitives/docs/components/dropdown-menu) for the part names.

Swift: `TranscriberActionPanel(pageTitle:sections:selectedID:query:placeholder:footer:width:notice:header:queryLabel:emptyMessage:showsFilterField:onBack:drawsSurface:maximumHeight:onHover:onRun:)`, `TranscriberActionPanelOverlay(...)`, `TranscriberActionPanelState` and `TranscriberActionPanelLogic` in `design-system/organisms/action-panel.swift`.

Component page: [Action panel](./components/action-panel/README.md)

#### Menu panel

The app's custom menu list for every dropdown, context menu, pop-up button list, picker list and the status panel. Tier 2, a behaviour model plus a data-driven Root with named slots. Follows Untitled UI's Dropdown and Select compound parts, Base UI's Menu anatomy, React Aria's Menu keyboard and typeahead model and Radix Primitive's part names, rendered in the app's own tokens.

**Anatomy.** Slots in drawing order: the optional `back row` (28 points high, a `caretLeft` at 10 points in `textTertiary` and the page title in `metadata` `textSecondary`), the optional `filter` field (34 points high, Inter 13, hairline below), the optional `notice`, the scrolling `section` list capped at 340 points, then the optional `preview` and `footer`. A section holds an optional section `label` (11 point medium `metadata` in `textTertiary`) and its rows. A `row` is 32 points high (46 when it has a subtitle) with horizontal padding 10 and a 6 point panel padding, and draws in order: the `mark column` (14 wide, 6 gap), the `icon` slot (15 wide, Phosphor `glyphSmall`, left out when the row has no symbol, as a pop-up list of plain values does), the `title` in Inter 13 medium, optional `badges`, the optional `subtitle`, a spacer, the optional `value` in 13 regular `textTertiary`, the `key cap`, and the `chevron` (`caretRight` at 10 points in `textTertiary`). The surface is `backgroundRaised` `#181513` at corner 12 with a 1 point `listBorder` edge, a 1 point white 7 percent top highlight, the floating shadow and a corner inset. Widths: 330 for Command-K and Context, 220 to 330 fitted for List (never narrower than its trigger), 260 for List with field. The floating host `TranscriberMenuPanelWindow` wraps the panel in a 32 point transparent shadow rim.

**Variants and sizes.** Two axes plus group and row kinds. `variant`: `commandK` (in-window, filter field always shown), `context` (no field until the first typed character reveals it with that letter), `list` (no field, type-to-select), `listWithField` (field always shown, filters and can create). `groupKind`: `plain`, `radio` (one row on, closes on choose) and `checkbox` (independent rows, closes on choose unless the section sets `staysOpen` for filters flipped in a run). `role`: `normal` and `destructive` (coral `destructiveText`). `mark`: `none`, `on`, `off`, `mixed` (a dash). One panel size, because density carries the hierarchy. A marked panel shows the mark column on every row so titles stay aligned.

**States.** Rest rows are transparent. The highlighted row takes the `TranscriberSelectionPlate` (`surfaceSelected` `#26221F`, corner 7, top highlight), and hover without keyboard focus takes `backgroundHover` `#1C1916`. The pointer and keyboard share one highlight. Disabled rows draw title, icon and key in `textTertiary` with no plate and are not focusable. A row with a page keeps its chevron beside its key cap. The chosen mark is `accentText` Mist. The panel closes on a leaf row, Escape on the root page, a click outside, the parent window moving, resizing or starting a sheet, a space or screen change, and app hide. With Increase Contrast the edge swaps to `borderStrong` and the selection plate stays. Reduce Motion drops the page height animation.

**Keyboard and accessibility.** Maps to the WAI-ARIA menu and menu button patterns. An anchored choice menu seeds its initial highlight from `TranscriberActionPanelLogic.checkedID(in:)` before the first enabled row, so a menu opened on a checked value starts on that row and Return keeps the current choice. Up and Down move the highlight skipping disabled rows, headers and separators and wrap at both ends. Option-Up, Option-Down, Home and End jump to the first or last enabled row. Page Up and Page Down move one visible page. Return, Enter and Space run the row, open its page or flip its checkbox. Right opens the highlighted row's page, Left goes back one page and does nothing on root. Escape and Command-period step back or close. Tab is ignored. A key equivalent shown on a row runs it while open. Typing builds a one second type-to-select prefix that matches visible titles only, case and diacritic insensitive, from the current row and wrapping. The AppKit bridge exposes a real `menu` role with one `menuItem` per row, mark and shortcut values, a submenu child for page rows, `staticText` section headers, `Back to` back rows and menu opened and closed notifications. VoiceOver reads the row title first, then badges, value and mark. Meaning never rests on colour alone: destructive and disabled rows also differ in position and enabled state.

**Usage.**

- Use it for every menu, pop-up list, pull-down, chip, context menu, picker list and the status item panel.
- Use `TranscriberPopUpButton` for a closed control that shows its current choice and `TranscriberMenuButton` or the `transcriberMenuButton` modifier for a pull-down with a label.
- Use `TranscriberDateField` and the Calendar for dates. Never use SwiftUI `Menu`, menu-style `Picker`, `NSPopUpButton`, `NSMenu` (outside the menu bar) or `.popover` for a choice list.
- Use a native switch for a boolean toggle and a segmented control for two to five inline choices that are not a menu.
- Use a sheet or `NSAlert` for a confirmation that needs a full sentence, not a menu row.

References: [Untitled UI Dropdowns](https://www.untitledui.com/react/components/dropdowns) for the parts and states, [Base UI Menu](https://base-ui.com/react/components/menu) for the anatomy, [React Aria Menu](https://react-aria.adobe.com/Menu) for the keyboard and typeahead model and [Radix Primitives Dropdown Menu](https://www.radix-ui.com/primitives/docs/components/dropdown-menu) for the part names.

Swift: `TranscriberActionPanel(pageTitle:sections:selectedID:query:...)` in `action-panel.swift`, with the model `TranscriberActionPanelState`, `TranscriberActionPanelLogic`, `TranscriberMenuPanelModel`, `TranscriberMenuPanelLayout`, `TranscriberTypeToSelect` and the floating host `TranscriberMenuPanelHost` plus `TranscriberMenuPanelWindow` in `menu-panel.swift`. `TranscriberActionPanelLogic.checkedID(in:)` returns the row that holds the current pick, which is a chosen row or the marked row of a radio section, so an anchored choice menu seeds focus on that row before the first enabled row and Return keeps the current choice. Check marks in any other section are switches, so such a list starts at its first enabled row and Return never turns off a mark that was only looked at. Give a list of switches the kind `checkbox`.

#### Pop-up button

The closed choice control that shows its current value and opens a radio list with the chosen row over the trigger. Tier 1, a single component. Follows Untitled UI's Select trigger and React Aria's Select with a button trigger, with Base UI's Select placement logic.

**Anatomy.** Five slots: `label` (the current choice, Inter 13 regular `textPrimary`, tail truncation, 10 point leading padding), `indicator` (`caretUpDown` at 9 points in `textTertiary`, trailing padding 8), `mark column` and `row` inside the opened List variant, and the `scroll indicator` line under a language list that shows fewer than all its choices. The closed control is 28 points high at corner 7, `surfacePrimary` `#201C19` fill, 1 point `listBorder` edge and the 7 percent top highlight. It fills the width its row offers, so every pop-up in a settings column shares the column's edge, or takes the caller's fixed width.

**Variants and sizes.** One size. The caller may fix the width or let the control fill its row. `menuContract` selects `.standard` for the floating Menu panel List variant or `.language` for the shared language menu contract, which opens focused on the checked value, shows eight whole rows, reports when more rows scroll and keeps focus inside until a choice or Escape. The opened standard list is the Menu panel List variant, 220 to 330 points and never narrower than the trigger as drawn. When every choice shares one symbol the list leaves the icon slot out and lines the chosen title up with the trigger title without it. The list is split into two radio sections at `dividerBeforeIndex` when the neutral row sits apart, such as All apps from the apps A to Z.

**States.** Rest is `surfacePrimary`. Hover is `backgroundHover` `#1C1916`. Pressed and open take the `surfaceSelected` plate and the indicator in `textSecondary`. Keyboard navigation takes the selection plate and a mouse click leaves none. Disabled, by the control or by an ancestor, draws title and indicator in `textTertiary` with no hover. A chosen value that cannot be picked again, such as a custom value or an unavailable model, keeps its title in `textTertiary` while the control stays enabled, as `NSPopUpButton` draws it. The list rows carry the Menu panel states.

**Keyboard and accessibility.** Maps to the WAI-ARIA select-only combobox with a button trigger: a click, Return, Space, Up or Down opens the list, arrows move through the radio rows, and Return or Space chooses, closes and reports the selection. While closed Up and Down open the list and never change the value. A language panel keeps arrows, Return and Escape inside and traps Tab until a choice or Escape returns focus to the trigger. VoiceOver reads the control as a pop-up button with its label, its current value and the hint Opens a menu. Selection is reported by index or id, never by a title that two choices could share.

**Usage.**

- Use it for a setting with a finite list of choices, a filter over one value and any place a native pop-up button used to sit.
- Use the `.language` contract for a long language list so Settings and Models share the same focus, whole-row and scroll indicator behaviour.
- Use `TranscriberMenuButton` or the `transcriberMenuButton` modifier for a pull-down that shows an action rather than a current value.
- Use a segmented control for two to five inline choices that need no list surface.

References: [Untitled UI Select](https://www.untitledui.com/react/components/select) for the trigger anatomy and states, [React Aria Select](https://react-aria.adobe.com/Select) for the keyboard and accessibility contract and [Base UI Select](https://base-ui.com/react/components/select) for placing the chosen row over the trigger.

Swift: `TranscriberPopUpButton(itemID:label:choices:selectedIndex:width:isEnabled:dividerBeforeIndex:menuContract:onSelect:)` in `menu-panel.swift`.

Component page: [Pop-up button](./components/pop-up-button/README.md)

#### Pull-down button

The trigger that opens a List variant below itself and shows its action or filter. Tier 1, a single configurable component whose variants are the `kind` enum (`TranscriberButtonStyle.Kind`). Follows Untitled UI's Dropdown trigger (Button, Dropdown, Menu, Section, SectionHeader, Item, Separator) and React Aria's MenuTrigger.

**Anatomy.** `label` (the fixed `title` text in the shared chip menu label, 12 point medium) and its trailing `indicator` (a `caretDown` at 12 points in `textSecondary`, or `textTertiary` when disabled). The `transcriberMenuButton` modifier wraps any custom label, `TranscriberMenuTrigger` is the generic form and `TranscriberMenuButton` is the plain text label in a Skilled Transcriber button kind.

**Variants and sizes.** One axis, `kind`, with the eight `TranscriberButtonStyle.Kind` values and `quiet` as the default. The quiet kind draws only its chip face and each other kind draws its Skilled Transcriber button style. The button always opens the List variant below itself. `title` names the panel and VoiceOver. `sections` holds the commands and `keepsSectionTitles` keeps the group headings.

**States.** Rest, hover, pressed, focused, open and disabled. The quiet chip face stays filled while the panel is open and the other kinds draw their button style states. While its panel is open the panel draws over the anchor. Disabled follows the label's own disabled drawing.

**Keyboard and accessibility.** Maps to the WAI-ARIA menu button: a click, Return, Space or Down opens the List variant below the trigger, at least as wide as the trigger, with left edges aligned and a 4 point gap, flipping above when there is no room, with the panel's arrows, type-to-select, Return and Escape. VoiceOver reads the trigger's title as a button with the hint Opens a menu. The opened panel is a real accessibility menu through `TranscriberMenuPanelAccessibilityView`.

**Usage.**

- Use it for a chip filter, a toolbar menu, a row's action menu or a compact settings menu.
- Use `TranscriberPopUpButton` when the closed control must show the current choice.
- Use `TranscriberMenuTrigger` with `variant: .listWithField` for a long list that needs a filter field.

References: [Untitled UI Dropdowns](https://www.untitledui.com/react/components/dropdowns) for the trigger and its parts and [React Aria Menu](https://react-aria.adobe.com/Menu) for the menu button keyboard and accessibility contract.

Swift: `TranscriberMenuButton(itemID:title:sections:kind:)`, `TranscriberMenuTrigger(itemID:title:sections:...)` and the `transcriberMenuButton(itemID:title:sections:...)` view modifier in `item-context-menu.swift`.

Component page: [Pull-down button](./components/pull-down-button/README.md)

#### Date field

The custom date entry control of the Menu panel family. Tier 2, a behaviour model plus a Root with named slots. Follows Untitled UI's Date Picker field anatomy and React Aria's DatePicker and DateInput behaviour over the person's locale calendar.

**Anatomy.** Slots: the editable `date text` (Inter 13 `textPrimary`, 10 point leading padding), the `calendar button` (`calendarBlank` at 14 points, 24 point square with the quiet button's hover, press and focus ring), and the `calendar panel` it opens with its `month header`, `weekday row`, `day cell` grid and `date entry` field. The closed field is 28 points high at corner 7 with `surfacePrimary` fill, 1 point `listBorder` edge or `destructiveText` edge when the typed text is invalid, and the 7 percent top highlight. Its width defaults to 150 points or the caller's fixed width.

**Variants and sizes.** One axis, `fillsWidth`, with `false` (its own width) and `true` (the width of the form column), at one height. The calendar is the person's locale calendar (`Locale.calendar`), which sets the month names, weekday symbols and first weekday. The optional `range` disables days outside it. The date shows in the locale medium style and the typed field accepts `yyyy-MM-dd` first, then the locale medium, short and long forms.

**States.** Rest is `surfacePrimary`. Hover is `backgroundHover`. Focus and open take the selection plate. Invalid typed text keeps the panel open and draws the `destructiveText` edge with one helper line. Days in the calendar draw selected on a filled `accent` circle with `onAccent` text, today on a 1 point `accentText` ring, and out of range in `textTertiary` with no action. Disabled days are not focusable.

**Keyboard and accessibility.** Maps to the WAI-ARIA date picker and calendar grid patterns. In the closed field, typing edits the date, Return parses and commits it, and invalid text reverts on blur. The calendar button opens the Calendar panel below the field. In the panel the arrows move the highlight by one day and by one week, Page Up and Page Down change month, Return or Space commits the highlighted day and closes, Escape closes, Tab is ignored, and the text field accepts a typed date with Return committing it. Each day button reads its full locale date, its selected or today value and its disabled state to VoiceOver. The month title is a header and the weekday row is hidden from VoiceOver. The date field reads its label and current date value.

**Usage.**

- Use it for a single date entry or an optional from and through range.
- Use the Calendar panel directly for a graphical day picker button.
- Pass `fillsWidth: true` when the field shares a form column with other fields, so it takes the column's width instead of a fixed one.
- Never use SwiftUI `DatePicker` or a native date control. A date is not a list, so it does not use the Menu panel's row list.

References: [Untitled UI Date pickers](https://www.untitledui.com/react/components/date-pickers) for the field and panel anatomy and [React Aria DatePicker](https://react-aria.adobe.com/DatePicker) for typed entry, keyboard and accessibility.

Swift: `TranscriberDateField(itemID:label:selection:range:width:fillsWidth:locale:now:)` in `date-field.swift`, backed by `TranscriberDatePickerModel` and `TranscriberCalendarLogic`.

Component page: [Date field](./components/date-field/README.md)

#### Calendar

The month grid and typed date panel the date field opens, also shown directly for a day picker button. Tier 2, a behaviour model plus a Root with named slots. Follows React Aria's Calendar and CalendarCell anatomy and Untitled UI's Date Picker popover panel, in the Menu panel surface and tokens.

**Anatomy.** Slots in drawing order: the `month header` (previous and next month icon buttons 24 points with `caretLeft` and `caretRight` at 12 points, and the centered `LLLL yyyy` title in 13 semibold `textPrimary`), the `weekday row` (seven short weekday symbols in `metadata` `textTertiary` in the locale's first-weekday order), the `day cell` grid (seven fixed 28 point columns, 2 point gaps, leading blanks up to the first weekday and trailing blanks to whole weeks), the `date entry` field with placeholder `yyyy-MM-dd` and an `error` line when invalid. The panel is 252 points wide, `backgroundRaised` at corner 12 with `listBorder`, the top highlight and the floating shadow, drawn in the floating host `TranscriberDatePanelHost`.

**Variants and sizes.** One size. The person's locale calendar sets the first weekday (Sunday in en_US, Monday in en_GB) and the weekday symbols rotate to match. Day cells show the day number, with the month's leading and trailing blanks held by a clear cell.

**States.** Day states: rest `textPrimary`, selected `accent` circle with `onAccent` ink, today a 1 point `accentText` ring, disabled `textTertiary` and not focusable. The header icon buttons hover to `textSecondary`. The date field takes the `borderStrong` edge and `accentText` ring while focused and the `destructiveText` edge and one helper line for invalid text. Opening with a date outside the allowed range clamps the highlight to the nearest allowed day.

**Keyboard and accessibility.** Maps to the WAI-ARIA calendar grid: Left and Right move one day, Up and Down move one week, Page Up and Page Down change month, Home and End are not hijacked, Return or Space commits the highlighted day and closes, Escape and Command-period close, Tab is ignored, and clicking a day commits it and closes. Typing in the date field is normal text entry, Return parses and commits, and invalid text keeps the panel open. VoiceOver reads each day as its full localized date with Selected, Today or its disabled state, the month title as a heading and the weekday symbols hidden. The panel is a non-activating floating window, so VoiceOver focus stays in the app while the keyboard works at once.

**Usage.**

- Use it as the panel behind `TranscriberDateField`.
- Do not use it for a list of choices or a range longer than one month at a glance.
- Never use SwiftUI's graphical `DatePicker` or `.popover` for a calendar.

References: [React Aria Calendar](https://react-aria.adobe.com/Calendar) for the grid, cell states and keyboard and [Untitled UI Date pickers](https://www.untitledui.com/react/components/date-pickers) for the panel.

Swift: `TranscriberCalendarPanelView(model:)` in `date-field.swift`, with the model `TranscriberDatePickerModel` and the pure rules `TranscriberCalendarLogic`.

Component page: [Calendar](./components/calendar/README.md)

#### Sidebar

The dashboard navigation sidebar, drawn as the full 196 point column beside the detail in regular mode, as the 68 point icon rail, or as the expanded overlay in compact mode. Tier 2, a behaviour model and a data-driven Root with named slots. Follows [shadcn/ui Sidebar](https://ui.shadcn.com/docs/components/sidebar) for the state split (one `SidebarProvider` model read through `useSidebar`, with separate desktop `open` and mobile `openMobile` states), its `icon` collapsible mode, its one `SIDEBAR_KEYBOARD_SHORTCUT` constant that every trigger routes through `toggleSidebar`, and its trigger named Toggle Sidebar. Follows [Untitled UI sidebar navigation](https://www.untitledui.com/react/components/sidebar-navigations) for the anatomy (logo, search field, a nav list with section subheadings, footer items), the slim 68 point rail (`MAIN_SIDEBAR_WIDTH = 68`), the current row marked as the page (`aria-current`) and the same content rendered in a mobile drawer host. The row density is the app's own Raycast list density.

**Anatomy.** Slots in drawing order: the `brand mark` (the coral diamond, 10 points turned 45 degrees in a 16 point square), the `title` "Transcriber" in 15 semibold `textPrimary`, the `toggle` (`SidebarToggleButton`, the `sidebarSimple` glyph at `glyphMedium` in `textTertiary`, a 26 point square target that reads Hide sidebar or Show sidebar, with a tooltip that adds the Control-Command-S key, such as "Hide sidebar ⌃⌘S". In the overlay it is the `x` glyph in `textSecondary` behind an esc key cap), the `capture control` pinned under the header on every page (a full-width primary Start meeting button with its microphone glyph and the Command-N key cap. While a meeting records, a two line live pill takes its place: the meeting title over a red dot, Recording and the elapsed clock, or an amber dot and Paused, which opens the live meeting, beside a Stop button. While a meeting only processes, the button stays and a pill with an amber dot, Processing and a spinner sits under it, with no Stop), the `search` row (magnifier at `glyphMedium`, Search, and the Command-F `shortcut hint` on every page but Settings, where the key finds a setting and the page header shows it), the scrolling sections of `section header` (11 medium `textTertiary`, sentence case, Library holds Meetings, Templates, People and Dictionary and Capture holds Dictations and Insights), `row` lines 28 points high one point apart, a nested collapsible `folder row` tree under Meetings with its count and disclosure chevron, a trailing `count` in 11 monospaced `textTertiary` that swaps to the row's `shortcut hint` under the pointer, the compact `update badge` rounded tag (`TranscriberUpdateBadge`, a text-only 6 point cornerSmall tag with no glyph so the Settings label keeps one line) and the `settings row` at the foot behind a hairline, selected while the Settings page is open. A folder click opens the browser through `openFolderBrowser`, folders reorder by drag through `FolderDropDelegate`, and meetings drop on a folder to move there. The sidebar Settings row stays on one line beside the update badge, and the badge is its own button that opens About for an app update or Models for a cleanup model update through the shared `TranscriberUpdateBadge.Status` rule, with the accessible name `View available update` for an app update. The surface is `backgroundBase` inline and `backgroundRaised` when drawn in the overlay. The expanded column is 196 points (`DashboardWindowLayout.sidebarWidth`), the rail 68 (`DashboardWindowLayout.collapsedSidebarWidth`), both through `rem`.

**Variants and sizes.** One axis, `presentation`, with three values that come from `DashboardSidebarPresentation.style`. `inline` is the full 196 point column beside the detail in regular mode. `rail` is the 68 point icon rail, used for the regular collapsed choice and for the compact closed state, and keeps the section order with its icons and tooltips. `overlay` is the full 196 point sidebar drawn in `DashboardSidebarOverlay` above the detail in compact mode. Below `DashboardWindowLayout.sidebarOverlayBreakpoint` (760 points at actual size, compared in unzoomed points through `rem(760)`) the sidebar starts as the rail whatever the regular collapse choice is. The regular choice is remembered in `DashboardSidebarPresentation.isWideCollapsed` and restored when the window grows past the breakpoint. There is one size of each presentation.

**States.** Expanded and collapsed follow the model's `presentation`. A selected row sits on `surfaceSelected`, or `backgroundHover` under the pointer, with its glyph in `accentText` and its label in `textPrimary`, and its selected trait for VoiceOver. A folded folder that holds the selected one rests on the quiet `backgroundHover` plate with a 10 point `caretRight` in `accentText` between its name and its count, and the Meetings row takes the same plate while the whole tree is folded. A cut folder name or live-meeting title is measured by `SidebarNameProbe` and appears whole in `SidebarNameTipOverlay` after `TranscriberBrowserMetrics.hoverDelay`, which is 500 ms or zero in render state. The wrapping overlay sits 4 points right of the row. It uses a `callout` `textPrimary` title and an optional `caption` `textSecondary` detail on `backgroundRaised`, with a `borderStrong` hairline and a `cornerMedium` radius. `SidebarViewMetrics.dragChipMaxWidth` caps it at 320 unzoomed points and the available width caps it too. A name that fits keeps its `.help` system tooltip and a cut name suppresses that tooltip. Leaving either row clears the overlay. For folders, a press or menu sets `quietName` and a drag suppresses the overlay. The delayed probe also declines to show when `TranscriberMenuPanelHost.shared.isOpen` is true at completion. Folder rows alone use press and menu dismissal. The live-meeting row does not inherit it. A rename swaps the row for the shared text field (`transcriberField`) at the same 28 points, with its 2 point `accentText` focus edge, and one `warningText` line under it reads Enter a folder name or Name already in use while editing goes on. A hovered or pressed row takes `backgroundHover` and a faint `textPrimary` overlay. Keyboard navigation draws a 2 point `accentText` ring and a mouse click leaves none. The rail draws the capture control icon-only, a microphone for Start meeting or the dot of the live or processing meeting, with a tooltip naming the title and the state. Start meeting is disabled while a meeting records or starts. Its click calls `startQuickNoteMeeting` with the selected folder on the Meetings page and no folder elsewhere. The overlay's open state and its motion belong to Sidebar overlay. A sidebar row never takes a disabled state in this use.

**Keyboard and accessibility.** Maps to the navigation landmark pattern with the WAI-ARIA menu button row actions of the underlying app. Tab reaches the rows and the toggle in drawing order, Return or Space activates a row, and the View menu's Command-1 to Command-7 shortcuts follow the same saved order the rows draw, with Dictations on Command-5, Insights on Command-6 and Chat on Command-7 by default. In the folder tree Up and Down walk the visible rows, Left folds a parent or goes to the row that holds it, and Right unfolds a parent or enters it. Shift-F10 or the Menu key opens the action panel of the focused folder or destination. Return and Escape end a rename and hand the keyboard back to the folder's row. While any control of the sidebar holds the keyboard, Start meeting and Stop included, the page leaves the arrows, Return, Space and Escape alone, and a press in the page ends that hold. Control-Command-S, the macOS key for a sidebar, toggles it from anywhere in the dashboard window: in regular mode it switches the column between expanded and the rail, and in compact mode it opens and closes the overlay. It is shown in four places that all read `DashboardSidebarCommand`: the View menu item Show Sidebar or Hide Sidebar with its key equivalent, the toggle's tooltip, the overlay's own close button tooltip, and the last row of each dashboard page's Command-K panel with its key cap. The menu item owns the key, so the panel row draws the cap and never takes the key press. The six-dot grip takes the empty disclosure slot on hover, on keyboard focus and while the row drags, and the count stays visible. The folder grip and the Library, Capture and App headings show an open hand under the pointer. Their system drag sessions request a closed hand, while macOS keeps ownership of the system drag pointer. Release, cancellation, a hidden handle and a window without the keyboard restore the arrow. Whole rows keep the arrow because a click opens them. Dragging a meeting outlines the destination, names it and unfolds a closed parent after a pause. Dragging a folder shows an insertion line before or after a sibling subtree. A dashed edge explains a blocked drop across parents. Move up and Move down use the same ordering rule. A successful move offers Undo in the shared notice. A failed write offers Try again. If the destination disappeared, the picker opens with the remaining paths. Command-N belongs to the window, so it runs Start meeting from every page, also while a narrow window hides the sidebar. Shift-Command-N adds a word in Dictionary or creates a template in Templates. While a layout hides the whole sidebar, as compact quick notes does, the menu item is disabled and the panel row is absent. The toggle is named Hide sidebar or Show sidebar in its label, the same words the menu uses. The rail keeps each icon's tab name and tooltip, and the tooltip of its Search button names Command-F only where the expanded row shows it (`SidebarShortcuts.searchHelp(on:)`). The sidebar Settings row's update badge is a separate focus stop named `View available update`, with the Settings row beside it keeping its own label and key path. VoiceOver reads each row's label, its count or shortcut and the recording state. In the overlay the region is labelled Sidebar, the scrim is not a stop, and focus returns to the rail toggle when the overlay closes. Meaning never rests on the coral or amber dot alone: the row label and accessibility value say Recording or Recording paused.

**Usage.**

- Use it for the one dashboard navigation sidebar in its inline, rail or overlay presentation.
- Use `DashboardSidebarPresentation` for the compact breakpoint, the regular memory and the overlay state. Never keep a second open or collapse flag in a row or a screen.
- Use `DashboardSidebarOverlay` for the compact expanded presentation and `TranscriberOverlayDismissLayer` for its outside interaction and Escape.
- Use `DashboardSidebarCommand` for every place that shows or runs the sidebar toggle. Never write the key, its glyphs or the Show and Hide words a second time.
- Use a list row (`TranscriberListRow`) or a toolbar tab (`TranscriberToolbarTabs`) for content navigation that is not the dashboard sidebar.

Swift: `SidebarView(appState:controller:isCollapsed:onToggleCollapsed:onDestinationChosen:surface:toggleFocus:toggleFocusValue:)` in `sidebar-view.swift`, with the model `DashboardSidebarPresentation` and the toggle command `DashboardSidebarCommand` in `dashboard-sidebar-presentation.swift`.

Component page: [Sidebar](./components/sidebar/README.md)

#### Sidebar overlay

The compact-mode overlay that shows the full dashboard sidebar over the detail, on a raised surface with a scrim and the floating shadow. Tier 2, a behaviour model and a data-driven Root with named slots. Follows [shadcn/ui Sheet](https://ui.shadcn.com/docs/components/sheet), the host shadcn's Sidebar uses on narrow screens, for the side panel with an overlay behind it and its screen-reader title Sidebar. Follows the mobile drawer of [Untitled UI sidebar navigation](https://www.untitledui.com/react/components/sidebar-navigations) and [Untitled UI slideout menus](https://www.untitledui.com/react/components/slideout-menus) for the same navigation content in a leading drawer with a dimmed page and enter and exit motion. Follows React Aria [useModalOverlay](https://react-spectrum.adobe.com/react-aria/useModalOverlay.html) for hiding the page behind from assistive technology and blocking its interaction, and [FocusScope](https://react-spectrum.adobe.com/react-aria/FocusScope.html) for moving focus in on open and restoring it on close. Dismissal follows Radix Primitives DismissableLayer, through Overlay dismiss layer.

**Anatomy.** Five slots. The `scrim` covers the window under the panel in black at `TranscriberTheme.opacityStrong` (0.60), is hidden from accessibility and does not hit test. The `panel` sits at the leading edge, 196 points wide and the full window height, with the `content` inside it padded below the titlebar. The panel fill is `backgroundRaised`, its trailing `edge` is a 1 point `listBorder` hairline, the list top highlight (white at 7 percent) runs along its top, and the `shadow` is black at `TranscriberTheme.opacityHeavy` (0.80), radius 25, y 18 through `rem`. The panel covers the 68 point rail and the first 128 points of the detail. The detail keeps its own width and never reflows.

**Variants and sizes.** One axis, `state`, with `closed` and `open`. Closed draws nothing and leaves its dismiss layer inactive. Open draws the scrim and the panel. One width, the 196 point `DashboardWindowLayout.sidebarWidth`, and the full window height. The shared `DashboardSidebarOverlayMetrics` holds the scrim opacity, shadow and transition, all theme roles, opacity tokens and `rem` steps.

**States.** Closed, open, and the entry and exit motion. The panel slides from the leading edge and fades with `TranscriberMotion.navigation` (0.15 s ease-in-out) while the scrim fades only. `TranscriberMotion.animation(_:reduceMotion:)` returns nil under Reduce Motion, so the overlay appears and leaves at once. The sidebar rows inside keep their own hover, selected and focus states. The overlay never takes a disabled state.

**Keyboard and accessibility.** The panel is one accessibility element whose children are contained, labelled Sidebar, with the `isModal` trait and identifier `dashboard.sidebar.overlay`. VoiceOver focus moves to the region when the overlay opens. The scrim is not a VoiceOver stop and the detail is hidden from accessibility and hit testing while the overlay is open. Outside interaction and Escape are handled by Overlay dismiss layer, and focus moves to the selected row on open, or to the close button when no row leads to the page. It returns to the rail toggle on close, except after a chosen destination. The covered rail and page are disabled while it is open, so Tab walks the sidebar controls inside the region alone, and the page's key monitors are suspended. Control styles read `transcriberLooksEnabled` in place of `isEnabled`, so the covered page keeps its look and only the scrim dims it (`transcriberCoveredByPanel`). Escape closes it. Control-Command-S opens it from the rail and closes it again, and the close button's tooltip reads Hide sidebar ⌃⌘S.

**Usage.**

- Use it only as part of `DashboardContentLayout` for the compact sidebar presentation.
- Use `SidebarView` directly for the inline and rail presentations.
- Use `TranscriberOverlayDismissLayer` beside it for dismissal. Never copy a key monitor or an outside-click gesture into the overlay.
- Do not present it as a floating `NSWindow`. It stays in the window's z order above the detail.

Swift: `DashboardSidebarOverlay(isOpen:titlebarHeight:protectedWidth:onDismiss:content:)` in `dashboard-sidebar-overlay.swift`, with the metrics `DashboardSidebarOverlayMetrics` and the model `DashboardSidebarPresentation`.

Component page: [Sidebar overlay](./components/sidebar-overlay/README.md)

#### Overlay dismiss layer

The reusable interaction layer that closes an in-window overlay when the person clicks or taps outside its protected content or presses Escape. Tier 1, a single configurable layer. Follows Radix Primitives DismissableLayer ([source](https://github.com/radix-ui/primitives/blob/main/packages/react/dismissable-layer/src/dismissable-layer.tsx)) for the split into a standalone layer with `onPointerDownOutside` and `onEscapeKeyDown`, the branch guard that keeps clicks inside the content, and the rule that only the highest layer answers Escape. Follows React Aria [useInteractOutside](https://github.com/adobe/react-spectrum/blob/main/packages/react-aria/src/interactions/useInteractOutside.ts) and [useOverlay](https://github.com/adobe/react-spectrum/blob/main/packages/react-aria/src/overlays/useOverlay.ts) for outside interaction as a shared hook and for keyboard dismissal on the topmost overlay only.

**Anatomy.** No visible slots. One AppKit `NSView` layer the size of the overlay, placed behind its content. It carries an active flag, a trigger set and a protected frame closure over its bounds size. The pure `TranscriberOverlayDismissGeometry.isOutside(point:protectedFrame:)` decides whether a point is outside the protected frame. When inactive, hit testing returns nil and no key monitor is installed, so a closed overlay never intercepts input.

**Variants and sizes.** One axis, `trigger`, with two values. `outsideClick` takes a left, right or other mouse-down outside the protected frame, consumes it and calls the dismiss callback with the trigger. `escape` installs a local key-down monitor for the host window, consumes key code 53 when the window has no attached sheet and calls the dismiss callback with the trigger. Both are on by default. One size, the overlay's bounds.

**States.** Inactive and active. Inactive installs no monitor and returns nil from hit testing. Active with `outsideClick` hit-tests only outside the protected frame. Active with `escape` watches only its own host window. A trigger that is switched off is simply absent. The layer draws nothing and has no visual states.

**Keyboard and accessibility.** The layer is decorative and hidden from VoiceOver. It never becomes a focus stop. An Escape key in another window, such as an open menu panel or a floating panel, or while a sheet hangs from the host window, is left alone. A text input takes Escape first while it composes marked text, and while a text field inside the protected frame is being edited, such as a rename field in the overlay, as the innermost layer owns Escape. A text field outside the protected frame never holds Escape back. A click inside the protected frame passes through to the overlay content. A click outside is consumed so the detail under a scrim never receives it. `TranscriberOverlayFocusKeeper` beside the layer remembers what held the keyboard, and gives it back with the caret in place when the overlay goes, unless something else took it.

**Usage.**

- Use it behind any in-window overlay that closes on outside interaction or Escape, with a protected frame that covers its panel.
- Use `TranscriberOverlayDismissLayer` for the compact sidebar overlay and any later overlay inside the dashboard window.
- Do not use it for a floating Menu panel, which keeps its own host monitors, or for a window or sheet.
- Do not add a second outside-click gesture on the scrim. The layer owns dismissal.

Swift: `TranscriberOverlayDismissLayer(isActive:triggers:protectedFrame:onDismiss:)` in `overlay-dismiss-layer.swift`, with `TranscriberOverlayDismissTrigger`, `TranscriberOverlayDismissGeometry` and `TranscriberOverlayFocusKeeper`.

Component page: [Overlay dismiss layer](./components/overlay-dismiss-layer/README.md)

#### Button

The action control every page and sheet uses, from the one main action of a dialog to a quiet bar action. Tier 1, a single configurable button style. Follows [Untitled UI's Buttons](https://www.untitledui.com/react/components/buttons) for the kind list, the leading icon slot and the rule that one surface has one primary action, and [shadcn/ui's Button](https://ui.shadcn.com/docs/components/button) for the variant and size split kept as one kind axis in the app's own tokens.

**Anatomy.** Two slots in drawing order: an optional leading icon (a Phosphor glyph at `glyphSmall` inside the label) and the label. The label keeps its own padding and typography, `TranscriberButtonLabel` is the plain text label with the shared 10 points on each side, and the style owns the fill, border, foreground and full-shape hit area, so the visible padding is clickable. Every kind draws at the shared control height, 28 points at 100 percent, with at least a 28 point hit region.

**Variants and sizes.** Four axes: `kind`, `shape`, `state` and `size`. `kind` has `primary`, `recording`, `secondary`, `raised`, `tinted`, `destructive`, `destructiveTinted` and `quiet`. `shape` has `rounded`, `capsule` and `circle` through `TranscriberControlShape.Form`. `state` has `rest`, `highlighted`, `pressed` and `disabled`. Primary and recording are lifted with a lower lip and an inset rim, secondary and raised carry a neutral edge, tinted carries a softer accent rim, and quiet, destructive and destructiveTinted stay flat. An optional `size` sets the minimum height from the scale: `compact` 22, `regular` 28 and `large` 36 points, the values of `TranscriberControlSize`.

**States.** Rest, hover, pressed, keyboard focus and disabled are all read from one state record. Hover and keyboard focus raise one flat color step and press a second. Quiet controls show hover and press as neutral fills, never outlines, and only keyboard navigation draws a 2 point ring while a mouse click leaves none. A button that opens a menu or panel stays filled as a pressed one, with a `borderStrong` edge, while that is open. Disabled controls render once, flat, as `surfacePrimary` with `textTertiary` and no extra opacity. A label's weight never changes with selection.

**Keyboard and accessibility.** Maps to the native button role, with Space or Return running the action and the platform focus ring replaced by the shared 2 point `accentText` ring, which shows only after keyboard navigation moved focus. VoiceOver reads the label, the button trait and the disabled state. An icon-only control carries its own accessibility label and help text, because a decorative glyph is hidden from VoiceOver. The action never waits for the press animation, and Reduce Motion removes the scale and color fades while keeping the instant state change.

**Usage.**

- Use `.transcriber(.primary)` for the one main action of a surface, and `.secondary` or `.quiet` for the others.
- Use `.tinted` with `shape: .capsule` for an on filter chip, and `.quiet` when it is off.
- Never pass a bare string label to a filled or bordered button, because its text would touch the edge. Use `TranscriberButtonLabel`.
- Use `TranscriberTextButton` for a text-only action with no chrome of its own.
- Use `TranscriberMenuButton` or `TranscriberPopUpButton` for anything that opens a menu, never a native dropdown.

Swift: `TranscriberButtonStyle(kind:size:shape:bordered:compresses:)` through `.transcriber(_:size:shape:bordered:compresses:)` in `design-system/atoms/button-style.swift`.

Component page: [Button](./components/button/README.md)

#### Floating glass button

The limited native Liquid Glass prototype for a floating navigation control on macOS 26 and later. No production screen uses it today and the sidebar toggle uses `SidebarRowButtonStyle`. Tier 1, a single button style. Follows the platform glass affordance rather than a web reference.

**Anatomy.** One slot, the `label`, drawn inside the chosen glass shape. `TranscriberFloatingGlassButtonStyle` applies native regular glass on macOS 26 and later only when Reduce Transparency and Increase Contrast are off and the control is enabled. Otherwise it falls back to `TranscriberButtonStyle(kind: .raised)`.

**Variants and sizes.** One axis, `shape`, with `rounded`, `capsule` and `circle` forms. The label owns the control geometry.

**States.** Rest, hover and pressed use native glass reactions when glass applies. Reduce Motion disables interactive glass reactions while the pressed wash stays. Disabled, Reduce Transparency, Increase Contrast and macOS before 26 use the solid raised fallback with the shared button states. It never uses a custom bevel, blur or layered shadow behind native glass.

**Keyboard and accessibility.** The native button role with Space or Return activation and the shared focus ring after keyboard navigation only. The label names the action.

**Usage.**

- Keep the style as a prototype until native visual, accessibility and performance validation supports production use.
- Use `TranscriberButtonStyle` or `TranscriberIconButtonStyle` on production screens.
- Do not place it on reading surfaces, list rows or the chat editor.

Swift: `TranscriberFloatingGlassButtonStyle()` in `design-system/atoms/floating-glass-button-style.swift`.

Component page: [Floating glass button](./components/floating-glass-button/README.md)

#### Text button

The shared text-only action, used where a plain word or phrase is the whole control. Tier 1, a single component with no axes. Follows [Untitled UI's Buttons](https://www.untitledui.com/react/components/buttons) in its link and tertiary button roles for a low-emphasis action, and [shadcn/ui's Button](https://ui.shadcn.com/docs/components/button) for keeping the label as the only slot.

**Anatomy.** One slot, the `label`, in the callout size and the caller's ink. Padding sits inside the label, so its actual bounds are the drawn control and its hit region, at least 28 points high. It draws no fill, border or icon of its own.

**Variants and sizes.** One size and one tone, the surrounding text or bar supplying the ink. A destructive or accent label takes the matching text role from the caller rather than a new variant. It never carries a badge or a leading icon, because those make it a Button or a Menu trigger.

**States.** Rest, hover, pressed, focused and disabled. Hover and press show the shared quiet neutral fill, keyboard navigation draws the 2 point ring and a mouse click leaves none, and disabled takes `textTertiary`. It never selects.

**Keyboard and accessibility.** The native button role with Space or Return activation. VoiceOver reads the label and button trait, and a shortcut key cap beside it is read as part of the surrounding row rather than inside the label. An icon-only action uses `TranscriberTextButton` with its own label or a Button with an accessibility label.

**Usage.**

- Use it for a quiet inline action in a bar, a sheet footer or a row that needs no chrome.
- Use `.transcriber(.quiet)` Button when the action needs a fixed height, icon or shared pressed compression.
- Use a filter chip for an on or off state.

Swift: `TranscriberTextButton` in `design-system/atoms/text-button.swift`.

Component page: [Text button](./components/text-button/README.md)

#### Key cap

A drawn key that names a keyboard shortcut. Tier 1, a single component with three styles. Follows Raycast's key cap and Untitled UI's keyboard shortcut convention.

**Anatomy.** Slots are the `glyph` string, an optional `name` line under the glyph and an optional preview `width`. The inline cap sets the glyph in Inter 11 medium in `textPrimary` on `surfacePrimary` with the inset top highlight, a `listBorder` edge and a 4 point radius. The chip cap sets the glyph in Inter 12 in `textPrimary` on `surfacePrimary` with a `surfaceBorder` hairline, 3 by 6 point padding and a 6 point radius. The preview cap is 56 points high with an 8 point radius, a 3 point bottom lip, an Inter 18 medium glyph over an Inter 11 medium name aligned top trailing, and takes a per-key width in unzoomed points that the view scales through `rem` alongside its height.

**Variants and sizes.** Axes `style` has `inline`, `preview` and `chip`, and `size` has `inline` and `prompt`. The inline cap is the compact metadata size used in bars and menus. The chip cap is the onboarding shortcut chip. The preview cap is the enlarged keyboard teaching cap, widths such as 76, 188, 76, 64 and 60 unzoomed points are passed per key. The prompt size is the taller raised cap with a two point lip and a `cornerSmall` radius that sets a configured binding inside a hold-and-speak sentence, such as the Dictations empty state's Right Option cap. `TranscriberShortcutHint` wraps the same cap for a `TranscriberShortcut` model, reads the shortcut text once to VoiceOver and can space the glyphs for onboarding quick-reference caps.

**States.** Rest, chosen and pressed for the preview style. A chosen, unpressed preview cap (isChosen) keeps its surfacePrimary resting fill and takes a 1 point accent edge. A resting cap uses `surfacePrimary` fill, `surfaceBorder` edge, `listBorder` lip and `textSecondary` glyph and name. A pressed cap uses `accent` fill and edge, `listAsh` lip and `onAccent` glyph and name. Inline and chip caps are static, not controls.

**Keyboard and accessibility.** No widget pattern, static content. `TranscriberKeyCap` lets its glyph be read as text, while `TranscriberShortcutHint` hides the glyph children and reads the full shortcut label once. The cap never handles the key it names, the panel or monitor does.

**Usage.**

- Use `TranscriberShortcutHint` when the shortcut is a `TranscriberShortcut`.
- Use `TranscriberKeyCap` with `style: .chip` for a chip cap such as a held dictation shortcut.
- Use `TranscriberKeyCap` with `style: .preview` for the onboarding keyboard preview and pass `isPressed` from the live key state.
- Use a text hint without a cap for an inline sentence, not a fake cap.

Swift: `TranscriberKeyCap(glyph: String, name: String? = nil, width: CGFloat? = nil, style: Style = .inline, isPressed: Bool = false, size: Size = .inline, isChosen: Bool = false)` and `TranscriberShortcutHint(shortcut:style:spaced:)` in `design-system/atoms/key-cap.swift`.

Component page: [Key cap](./components/key-cap/README.md)

#### Shortcut hint

A key cap naming one shortcut, used in tooltips, bar hints, menu rows and the onboarding quick reference. Tier 1, a single static component. Follows Untitled UI's Dropdowns for the trailing shortcut addon and React Aria's Menu for reading the shortcut with its action.

**Anatomy.** One slot, the `key caps` surface, a single `TranscriberKeyCap` of the chosen style set from a `TranscriberShortcut`. The inline style draws the compact Raycast cap, the chip style draws the 6 point radius onboarding chip and the preview style is available where a teaching cap is needed. With `spaced` true the glyphs are separated by a space, as the onboarding quick reference shows `⌘ T`.

**Variants and sizes.** Axis `style` has `inline`, `preview` and `chip`. One size per style and one tone. The caller passes a `TranscriberShortcut` and the hint decides the glyph text from the shortcut model, so the shown key and the handled key stay one value.

**States.** Rest only, static decoration. It follows the enabled state of the control or menu item it describes and never takes hover, press or focus.

**Keyboard and accessibility.** None, static content hidden to VoiceOver as children and read once through the shortcut label. The owning button's accessibility label and help text carry the shortcut in words. The caps never intercept the key presses they name.

**Usage.**

- Use it inside a button label or a help line when a shortcut is worth showing.
- Use `TranscriberShortcutHint(shortcut:style:spaced:)` for onboarding quick-reference caps.
- Use a single `TranscriberKeyCap` where only a raw key label is shown.
- Never make the caps the only way to discover an action.

Swift: `TranscriberShortcutHint(shortcut:style:spaced:)` in `design-system/atoms/key-cap.swift`.

Component page: [Shortcut hint](./components/shortcut-hint/README.md)

#### Selection plate

The rounded fill behind a selected, hovered or highlighted row, menu item or tile label. Tier 1, a single static background component. Follows [Untitled UI's Dropdowns](https://www.untitledui.com/react/components/dropdowns) for the highlighted item plate and [React Aria's Menu](https://react-spectrum.adobe.com/react-aria/Menu.html) for one highlight shared by pointer and keyboard.

**Anatomy.** No content slots. It is a rounded rectangle filled with `surfaceSelected` when selected, the hover fill when only hovered, and clear otherwise, drawn behind the row content at the caller's row radius, normally corner 7. It never draws a border, shadow or icon of its own.

**Variants and sizes.** One component with no axis. The page supplies the radius and frame, so table rows, menu rows and sidebar rows share the same plate at their own density. It fills the row's full width and sits exactly under the content inset.

**States.** Rest, hovered and selected, driven by the caller's flags. `backgroundHover` marks the pointer, `surfaceSelected` marks the selection, and a row that is both selected and hovered keeps the selected fill. Under Increase Contrast the plate stays and only the surrounding edge changes. It never takes focus or a pressed state of its own.

**Keyboard and accessibility.** None, decorative background hidden from VoiceOver and never a hit target. The row or button around it owns the selected trait, the click and the keyboard. A selected row always carries the selected trait to VoiceOver, so the plate is never the only signal.

**Usage.**

- Use it behind a row, menu item or sidebar row that has a hover or selected state.
- Use `TranscriberInlineCellState` for an editable table cell's own hover and focus chrome.
- Do not use it as a board or card fill. A card takes `transcriberCard(inset:)`.

Swift: `TranscriberSelectionPlate(isSelected:isHovering:radius:onRaisedSurface:)` in `design-system/molecules/list-row.swift`.

Component page: [Selection plate](./components/selection-plate/README.md)

#### Setup steps

The left Setup rail of the onboarding window: the coral diamond waveform mark and Transcriber wordmark, the Setup header with the active step count, the ordered step rows and the persistent On this Mac privacy block. Tier 2, a behaviour model and a Root with named slots. Follows Untitled UI React's vertical progress steps for the rail anatomy and Raycast's sidebar rhythm for the brand and footer.

**Anatomy.** Slots in drawing order: `brand mark` is the 28 point coral diamond with the dark waveform bars, `brand title` is the 15 point semibold Transcriber wordmark, `section label` is Setup in 12 point semibold `textSecondary`, `count label` is the active position such as `1 of 8` or `4–5 of 8` in 12 point medium `listAsh`, `step row` is one 40 point row, 34 with eight steps, with 2 point vertical margin and 8 point side margin, `step indicator` is the 20 point numbered or checked circle, `step label` is the 13 point step name, and `privacy block` is the pinned lock glyph, On this Mac title and one-line promise. A 1 point `listHairline` separates the 195 point rail from the content column.

**Variants and sizes.** One size with no axis. The rail is 195 points wide plus the 1 point hairline, 196 points in total. Rows have one current plate, completed rows carry a light accent check disk with no plate, upcoming rows carry a `listBorder` ring, and the shared Permissions and Meetings view draws both rows as current while the count reads `4–5 of 8`. Active steps come from the chosen use case, so a meetings-only flow shows six rows with a matching count.

**States.** Completed, current and upcoming. Completed rows use an `accent` disk with `onAccent` check and `textSecondary` medium label. The current row uses the `surfaceSelected` plate, an `accent` numbered disk with `onAccent` ink and a `textPrimary` semibold label. Upcoming rows use a clear plate, a `listBorder` ring, `listAsh` number and medium label. The privacy block never changes.

**Keyboard and accessibility.** No widget pattern, static navigation text. Each row is one combined element read in order with its state in words: Completed, Current or Upcoming. The brand mark, indicators, hairline and lock glyph are hidden from VoiceOver. The header reads Step followed by the count, and the privacy block reads as one statement.

**Usage.**

- Use it as the left rail of the onboarding window only.
- Use `TranscriberListRow` for selectable rows inside content cards.
- Use `TranscriberPaneHeader` with the setup style for the heading above the content column.

Swift: `TranscriberSetupSteps(model:)` with `TranscriberSetupStepsModel` and `TranscriberSetupStepsLogic` in `design-system/molecules/setup-steps.swift`.

Component page: [Setup steps](./components/setup-steps/README.md)

#### Field

The native text field chrome: a boxed form field, a bare search or filter field and a boxed search field, plus the matching multiline editor chrome. Tier 1, a single style applied with `.transcriberField(...)` or `.transcriberEditor(...)`. Follows Untitled UI's Inputs for the label, control and helper rhythm and React Aria's TextField for keeping the native input inside the styled chrome.

**Anatomy.** Slots are the optional leading symbol, the text surface and the trailing overlay. A boxed field draws a `backgroundRaised` fill at `cornerMedium`, a 1 point `borderStrong` edge at rest and a 2 point `accentText` focus ring while focused. The default field is 28 points high with 8 point horizontal padding and a 4 point symbol gap. `TranscriberFieldStyle.SetupMetrics` sizes the 36 point onboarding field with an 18 point leading glyph, 12 point horizontal padding and 8 point content spacing, and the optional parameters pass those values without a page-local copy. The placeholder uses `textPlaceholder`, the value `textPrimary` and a resting attributed value the `restingText` hook for a shared search highlight.

**Variants and sizes.** Axis `chrome` has `boxed`, `bare` and `search`. Boxed is the raised form field, bare has no fill or edge and sits in a bar, search is the boxed well with a resting `borderStrong` edge and no focus ring. The editor chrome mirrors the boxed field around a `TextEditor`. `TranscriberFieldStyle.SetupMetrics` stores the 36 point field height, 18 point leading symbol, 12 point side padding and 8 point spacing so one shared style draws both the compact 28 point field and the 36 point onboarding field without a page-local copy.

**States.** Rest, focused, focused and invalid, and invalid. A focused boxed field draws its 2 point `accentText` ring, and an invalid field draws a 1 point `destructiveText` edge, both appear together when focus and invalid coincide. The native field stays inside, so input methods, selection, dictation, paste and undo keep working.

**Keyboard and accessibility.** Native AppKit text input owns typing, selection, IME, undo and paste. The style disables the system focus ring and draws its own on boxed fields, and names the field through `accessibilityLabel` or its placeholder. A helper or validation message sits beside the control and links to it through the shared validation state.

**Usage.**

- Use `.transcriberField` for every single-line form field and search field.
- Use `.transcriberField` with the `TranscriberFieldStyle.SetupMetrics` height, leading symbol size, horizontal padding and content spacing for the onboarding name field, which keeps the boxed focus ring.
- Use `.transcriberEditor` for multiline text areas.
- Never draw a native field with a local background and border recipe.

Swift: `.transcriberField(_:value:isFocused:isInvalid:leadingSymbol:trailingAligned:font:accessibilityLabel:chrome:restingText:leadingSymbolSize:leadingSymbolInk:contentSpacing:minHeight:horizontalPadding:)` in `design-system/atoms/field-style.swift`.

Component page: [Field](./components/field/README.md)

#### Pane header

The top of a detail pane or onboarding view: an optional leading glyph, the title over an optional subtitle and an optional accessory. Tier 1, a single component with two styles. Follows Untitled UI's Page headers for the slot order and keeps the app's `paneTitle` role for panes.

**Anatomy.** Three slots in drawing order: leading glyph, title block and accessory. In the `pane` style the title is `paneTitle` at 15 point semibold with the header trait and a compact line box, and the subtitle is 12 point regular under it. In the `setup` style the title is 24 point semibold at 30 point line height with -0.6 point tracking and the subtitle is 14 point regular at 20 point line height in `textSecondary`, 8 points below the title. The leading gap and pane title bottom padding remain parameters. The breadcrumb form draws the back and forward history buttons and the crumb trail with a glyph and separator per crumb, with the trailing accessory on one 55 point bar above a `listHairline` rule.

**Variants and sizes.** Axis `style` has `pane` and `setup`. `titleInk` picks `textPrimary` or `textTertiary` for an unavailable item, `subtitleInk` picks the subtitle ink, `spacing` sets the leading gap and `titleBottomPadding` sets the pane gap above the subtitle. The breadcrumb form takes `crumbs` of `TranscriberPaneCrumb` with `canGoBack`, `canGoForward`, `onBack` and `onForward`.

**States.** Rest only. A pane header is static, its leading view or accessory may draw its own state, and an unavailable item dims its title through `titleInk`.

**Keyboard and accessibility.** No widget pattern. The title carries the header trait so VoiceOver can jump to it. The leading glyph is hidden unless its own view exposes a label. The subtitle is read after the title.

**Usage.**

- Use the `pane` style at the top of a detail pane, Models category pane or People detail pane.
- Use the `setup` style at the top of an onboarding view: 24 over 14 heading with a 32 point gap to the content.
- Use the breadcrumb form at the top of a main-window page that names its origin list.
- Use `TranscriberListSectionHeader` inside a list and `PageHeader` at the top of a whole page.
- Pass the item's status through `titleInk` instead of a local styled Text.

Swift: `TranscriberPaneHeader(title:subtitle:titleInk:subtitleInk:spacing:titleBottomPadding:style:leading:accessory:)` and `TranscriberPaneHeader(crumbs:canGoBack:canGoForward:onBack:onForward:accessory:)` in `design-system/molecules/pane-header.swift`.

Component page: [Pane header](./components/pane-header/README.md)

#### List row

The one-line keyboard list item, the taller setup row and the display-only row: leading text, icon, title, optional subtitle or title-first secondary line and trailing accessories or a custom trailing slot. Tier 1, a single component with two layouts. Follows Raycast's `List.Item` accessories model and Untitled UI's table row.

**Anatomy.** Slots in drawing order: optional leading time text in a 56 point tabular column, optional leading icon (symbol, avatar, swatch or status glyph), title, optional subtitle with optional search highlights, an optional excerpt line, a flexible spacer and a trailing accessory stack or custom `trailing` view. Accessories are a tag, folder badge, text, column, symbol, shortcut, dot, ring, meter, stat, percent, status, action, hint or chip key cap. Chat history rows add a 11 point secondary `metaLine` such as `2 messages · 09:34` with optional `metaLineHighlights`, and `titleWeight` defaults to medium while those rows pass semibold. In the title-first form the `subtitleLine` sits directly under the title in `metadata` `textSecondary` with optional `subtitleLineHighlights` from the shared search highlight, and the title takes higher layout priority than the trailing accessory stack, so the faces collapse to a count and the other accessories yield before the title truncates. A `column` accessory draws a metadata value such as a result date in a right-aligned trailing column as wide as the widest value it shows, so dates line up across rows and none is cut at the column's edge. A meter stretches between the title and the trailing columns for a ranked breakdown row, and `titleColumnWidth` fixes the title column above the meters. The list layout sits on the selection plate. The setup layout is a 64 point row with 16 point side padding, a 20 point leading glyph, a 13 point semibold title and a 12 point regular subtitle, used by the onboarding permission and quick-reference cards. A setup row carrying an inline control, such as the meeting start choice, uses the 68 point `setupControlRowHeight` and its custom trailing slot.

**Variants and sizes.** Axes are `icon` (`symbol`, `avatar`, `swatch`, `status`), `accessory` (`tag`, `folder`, `text`, `column`, `symbol`, `shortcut`, `dot`, `ring`, `meter`, `tintedMeter`, `stat`, `percent`, `status`, `action`, `hint`, `keyCap`) and `layout` (`list`, `setup`). `tintedMeter` is the meter drawn in a caller chart colour with its label, as the Insights app rows use. `subtitleBelowTitle` draws the subtitle on its own line under the title, such as a template's Default for new meetings metadata or Custom layout line, `stacksSubtitle` draws the subtitle on a second line under the title for a 44 point row with a meeting cue, and `subtitleLine` is the title-first secondary line carrying the folder and match count. The row grows to the 44 point `TranscriberListMetrics.avatarRowHeight` when it holds avatars or a `subtitleLine`. `titleInk` softens the title inside a detail pane. `accessibilityHint` names the default action. The list layout is 36 points high from `TranscriberListMetrics.rowHeight`, with an optional `rowHeight` override for a taller density such as the 44 point speaker picker row, the setup layout is 64 points high from `TranscriberListMetrics.setupRowHeight` and a setup row with an inline control is 68 points high from `TranscriberListMetrics.setupControlRowHeight`. A caller may set `isInteractive` to false for a display-only row, which drops click, double-tap, hover and button actions and reads as static text. A row with nothing at its end draws no spacer and no empty stack. A folder badge that left a row is still spoken.

**States.** The list layout has rest, hover, selected and focused states: hover fills the plate with `backgroundHover` and selected fills it with `surfaceSelected` plus the inset white top highlight. Focus is owned by the enclosing keyboard list. The setup layout is static except for its trailing action button, which takes the shared secondary button states. Status accessories read success in `successText`, neutral status in `listAsh` and warning or destructive tones in their theme roles. Disabled is not a row state.

**Keyboard and accessibility.** The list layout is one combined accessibility element with the button trait and the selected trait while selected. A double click or Return activates, a single click selects, and the hint names the primary action. A static `isInteractive: false` row carries no button trait, hint or activation and reads its title and subtitle as plain text. A row with nested controls uses a custom view with the same selection plate and layout. The setup layout combines its text and trailing hints into one reading unless it carries an inline action button or a custom trailing control, in which case the children stay their own focusable elements.

**Custom rows.** The rows the audit named stay custom or are superseded, and the reason is recorded here so a look-alike is not added by accident:

- `ActivityRowView` (`activity-list-components.swift`) wraps `TranscriberListRow` with the context menu and the expandable details block. It is a composite of the shared row, not a second row recipe.
- `ModelsListRow` (`models-list-layout.swift`) keeps a fixed status column, a model glyph and adaptive chips that step down under `ViewThatFits`, which the accessory enum does not express.
- Onboarding permission rows and quick-reference rows use `TranscriberListRow` with `layout: .setup`, the status and action accessories and the `trailing` slot instead of a local row recipe.
- `SettingsSectionRow` and `DictionaryWordRow` and `DictionaryEditRow` are superseded by the inline table and settings rows at this head.
- `SearchDictationRow` and `SearchMeetingRow` (`search-results-view.swift`) render a highlighted excerpt and per-row copy actions through the shared `TranscriberSearchHighlightLogic`, so they keep their search-specific layout without a private tint helper.
- `DictionarySuggestionRow` (`dictionary-view.swift`) pairs observed and replacement words with Add and Dismiss inline actions.
- `ICloudLinkedDeviceRow` (`settings-view.swift`) is a status chip with a glyph, two text lines and a check mark.
- `PermissionGuideAppRow` and `AccessibilityPermissionDragRowView` (`accessibility-permission-guide-controller.swift`) belong to the exempt permission-guide surface at fixed metrics.
- `SidebarRowFeedback` is the sidebar navigation feedback modifier and lives in the design-system screen control styles.

**Usage.**

- Use the list layout for a keyboard or mouse list of meetings, dictations, people, folders and searchable items.
- Use the setup layout for onboarding permission rows, quick-reference rows and other 64 point cards with a trailing status or action.
- Use TranscriberActionRow inside a Menu panel and SettingsRow inside Settings.
- Add a new accessory to the enum when the shared row needs it instead of a new row struct.

Swift: `TranscriberListRow(icon:title:subtitle:subtitleBelowTitle:excerpt:titleColumnWidth:titleHighlights:subtitleLine:subtitleLineHighlights:metaLine:metaLineHighlights:subtitleHighlights:excerptHighlights:stacksSubtitle:leadingText:accessories:avatars:titleInk:rowHeight:titleWeight:isSelected:accessibilityHint:isInteractive:layout:trailing:onAccessoryAction:onSelect:onActivate:)` in `design-system/molecules/list-row.swift`.

Component page: [List row](./components/list-row/README.md)

#### List screen

The shell of a keyboard list screen: a search bar on top, the list content below and an optional footer. Tier 1, a single component. Follows Raycast's List screen composition.

**Anatomy.** Three slots in drawing order: `search` for the `TranscriberSearchBar`, then `content` for the stats line, list, table or empty state, then an optional `footer`. The page's action bar is the first row above the shell. The shell stacks them in a zero-spacing vertical stack, fills the available area and paints the page background.

**Variants and sizes.** No variant axis. Each slot accepts any view, including `EmptyView`. The shell fills the parent size and uses the page background role. Screen-specific bands such as Today, the stats line and the player stay inside the content or above the shell.

**States.** Rest only. Focus, selection and hover belong to the search bar, rows and actions inside the slots.

**Keyboard and accessibility.** No widget pattern. The shell preserves child order for VoiceOver, search first, then content, then footer. The search field keeps the first focus through its own focus binding. The shell adds no traits and no focus ring.

**Usage.**

- Use `TranscriberListScreen` for Meetings, Dictations and People and for any new keyboard list screen.
- Use `TranscriberListRow`, `TranscriberSearchBar`, `TranscriberEmptyState` and `TranscriberActionBar` inside its slots.
- Do not rebuild the search row, background and fill in a screen body.
- Put a scrolling form or a page of cards in `TranscriberPageScroll` from `page-layout.swift` and what is pinned above it in `transcriberPinnedPageColumn` with the same two numbers. Both keep the room of an always visible scroll bar, so a short and a long page share their edges.

Swift: `TranscriberListScreen(search:content:footer:)` in `design-system/organisms/list-screen.swift`.

Component page: [List screen](./components/list-screen/README.md)

#### Avatar

A person's initials in a neutral circle, used in list rows and meeting rows where the name is already printed beside it. Tier 1, a single static component. Follows [Untitled UI's Avatars](https://www.untitledui.com/react/components/avatars) for the initials fallback and [shadcn/ui's Avatar](https://ui.shadcn.com/docs/components/avatar) and [Base UI's Avatar](https://base-ui.com/react/components/avatar) for the Root and Fallback split.

**Anatomy.** One slot, the `initials`, up to two letters in the caption medium face on a neutral `surfacePrimary` circle with a 1 point `surfaceBorder` ring. The circle is 22 points beside a name in a list row and takes another `TranscriberAvatarSize` step in a chip, a ringed stack or a person card.

**Variants and sizes.** One axis-less component with the default 22 point list size. A name made only of an address or a number falls back to its first letter or digit, and an empty name shows a question mark. The app stores no contact photo, so the initials fallback is the only step today. Colour is never varied by person.

**States.** Rest only. An avatar is static decoration beside the name, with no hover, selected or disabled state. Its circle shares the row's hover fill only through the selection plate behind the row.

**Keyboard and accessibility.** None, decorative content hidden from VoiceOver, because the name sits in the same row or card and is read from there. A person card trigger that wraps an avatar carries its own label, "Open <name> in People". Because colour never varies, the initials never carry a second meaning.

**Usage.**

- Use it in the Name column of the People table and beside a person's name in a row or card.
- Use `TranscriberAvatarStack` when several meeting participants need faces in one row.
- Use a Person card chip when the person is named and clickable in reading text.

Swift: `TranscriberAvatar(name:size:fontSize:)` in `design-system/atoms/avatar.swift`.

Component page: [Avatar](./components/avatar/README.md)

#### List section header

The quiet or prominent label over a group of list rows, with an optional count and fold control. Tier 1, a single header component with two forms. Follows [Untitled UI's Sidebar navigations](https://www.untitledui.com/react/components/sidebar-navigations) for section subheadings inside a navigation list and [shadcn/ui's Sidebar](https://ui.shadcn.com/docs/components/sidebar) for a group label that names the rows below it.

**Anatomy.** Three slots: the `title` in sentence case, the optional `count` in tabular figures beside it, and the optional `disclosure` control that folds the group. The quiet form keeps the metadata medium ink and 10 point top inset. The prominent form uses 14 point semibold `headline` in `textPrimary`, 16 points above and 8 below, with an optional `listHairline` divider above the heading.

**Variants and sizes.** The `style` axis has `quiet` and `prominent`. `showsDivider` adds the prominent divider above every section but the first. The header may show a title alone, a title with a count or a title with a disclosure.

**States.** Rest, and collapsed or expanded when it hosts a fold. No hovered state is drawn, and a hover shows the full title as a help tooltip. The disclosure rotates and carries its expanded value, while the header text itself takes no state. It never disables.

**Keyboard and accessibility.** None on the header text, which VoiceOver reads as plain text. The optional disclosure is a button that names what it folds and reports Expanded or Collapsed. The title carries the heading trait so the rotor walks the list section by section, and the count stays in the same element.

**Usage.**

- Use the quiet form above groups such as Starters and Custom on the Templates page.
- Use the prominent form for the category sections in Models and the area sections in Shortcuts, with a divider above every section but the first.
- Use `TranscriberFormSectionHeader` inside a guided form block, where a help line and trailing control belong.
- Use `TranscriberTableGroupHeader` inside an editable table.

Swift: `TranscriberListSectionHeader(title:style:showsDivider:count:countLabel:isCollapsed:onToggle:)` in `design-system/molecules/section-header.swift`.

Component page: [List section header](./components/section-header/README.md)

#### Scope chip

The compact chip that names a filter scope or opens a small choice list from a toolbar or search bar. Tier 1, a single label component with a shared modifier. Follows [Untitled UI's Dropdowns](https://www.untitledui.com/react/components/dropdowns) for the trailing chevron and the quiet surface and [React Aria's MenuTrigger](https://react-spectrum.adobe.com/react-aria/Menu.html) for the menu button behaviour.

**Anatomy.** Two slots, the `label` in the metadata medium ink and an optional `chevron` at the trailing edge. It draws on `surfacePrimary` at `cornerSmall` with a `surfaceBorder` hairline, and `transcriberScopeChip()` adds the chip inset that lines its text up with a Menu panel chip and holds the chevron 2 points clear of the label and 8 points from the edge. The parent button or `TranscriberPanelButton` provides the hit region.

**Variants and sizes.** One size. The same chip serves the search bar's filter scope, the sort trigger and the path bar's place controls. A compact form may drop the words for an icon while keeping the accessibility label.

**States.** Rest, hover, pressed, open and selected. Hover lifts to `backgroundHover` and open takes `surfaceSelected`, with the chevron in `textSecondary`. A chip never changes its label weight.

**Keyboard and accessibility.** The chip is the label of a button or menu button, so Space or Return opens its list and Escape closes back to it. VoiceOver reads the full scope name, such as "All words" or "Sort: Last meeting, descending", with a button role and the hint Opens a menu when it opens the Menu panel. The visible label may be short, but the spoken name is complete.

**Usage.**

- Use it for the filter scope, the sort trigger and a bar action that opens a menu.
- Use `TranscriberPanelButton` to wrap it so the panel opens anchored beneath it.
- Use a plain Button for an action that runs at once, with no list.

Swift: `TranscriberScopeChipLabel` with `.transcriberScopeChip()` in `design-system/molecules/scope-chip.swift`.

Component page: [Scope chip](./components/scope-chip/README.md)

#### Action bar

The header row of a list page, joined to the page header under it, the header of a document page, the foot of a floating panel or history column, or the onboarding footer: a count, toast or notice with the item actions in the list style, or a leading secondary, quiet skip and trailing primary action in the setup style. Tier 1, a single component with two styles. Follows Raycast's ActionBar with the app's one action panel and Untitled UI's button group for the setup footer.

**Anatomy.** The `list` style is a 38 point bar whose `placement` sets its surface. As a page header (`header`, the default) it fills `backgroundBase` and draws no rule, so it and the page's search row or pane header beneath read as one header block, never two stacked bars. `headerWithRule` adds a bottom `listHairline` on a page with no header row of its own, such as Templates, Models and Insights. `footer` keeps the raised `backgroundRaised` fill with the hairline along the top for global search and the chat history column. The label uses `calloutSemibold`, 13 semibold, the secondary heading role, and scales once with the window zoom. Its left slot reads in one order on every page: `titleSymbol`, a 16 point glyph in `textSecondary` 12 points from the edge, the title 8 points after it, a thin divider and the `context` or `detail` in `textSecondary`, the saved status with Undo and Redo as two bare 22 point glyphs, then a standing notice. The glyph and the title stay in every form. A toast from `TranscriberNotice` takes their place while it shows. In a `footer`, which hangs on a surface that names itself, the `detail` stands in place of the title. The title carries the header trait. While an `editSession` is open the left slot reads title, context and the draft status, the same on every page: a `warningText` dot with the word Unsaved in `warningText`, or a plain Editing or Saving… in `textTertiary`, then an error count in `destructiveText` that jumps to the first problem, and the right side swaps its hint, secondary and primary actions for Cancel with Escape and Save with Command-S, a filled primary button only while the draft is savable. The right side holds a hint action, a secondary action, the primary action with Return, a page's one filled action such as Save image without a key cap, Ask with Command-J, Actions with Command-K, optional Close with Escape and their dividers. Each action is a quiet button in `captionMedium` with a `TranscriberShortcutHint`, in `textSecondary`, the primary one in `textPrimary` and a disabled one in `textTertiary`. The actions stand 8 points apart, and one divider parts the page's own actions from Ask and Actions. The `setup` style is a 71 point bar with `backgroundRaised` fill, a 1 point `listHairline` top edge, 32 point horizontal padding and 12 point gaps. Its slots are `setup leading` (a 32 point secondary Back button with a 15 point arrow), `setup quiet` (a 13 point medium `textSecondary` skip link 8 points before the primary) and `setup primary` (a 32 point primary button with a 13 point semibold label and an optional 16 point arrow; `setupPrimaryKind` changes its kind and `setupPrimaryIsDefault` lets Return run it with no key cap).

**Variants and sizes.** Axes `style` has `list` and `setup`, `placement` has `header`, `headerWithRule` and `footer`, `primaryProminence` has `quiet` and `filled`, and `barHeight` is in unzoomed points, 38 by default from `TranscriberActionBar.height` and 36 for the chat history footer. `showsActions`, on by default, drops Actions from the bar of a section inside a page whose own header carries it, as Models and Shortcuts do on the Settings page. In the list style `detailSymbol` adds a leading glyph beside the detail line, `toast` and `toastActionLabel` feed the toast through `TranscriberNotice`, `notice` takes a standing view such as the formatting invitation, `primaryEscapeHint` draws an Escape cancel hint beside the primary action and `primaryShortcut` chooses its key cap, or none, and `primaryProminence` draws the action `quiet` or as the `filled` button on a page whose one job it is, such as the empty Templates page. A secondary action shows with its label alone when it has no shortcut, as Edit email does on People. A header bar fits the page's width by itself through `ViewThatFits`, giving up one thing at a time: the notice, the key hint, the key caps, the second action, then the context or detail, which VoiceOver still reads after the title. The page name, the primary action and Actions always stay. A name longer than the bar is cut and Ask stays, and Ask leaves only when neither the one-line nor the two-line action form can hold it, not at a fixed width. `itemActions` replaces the page's actions while items are marked, such as Clear, Delete…, Add tag and Set match. One that opens choices draws a caret, or its key cap where the page answers that key by opening them, as Return does for Set match on Dictionary. None of them leaves for room: the bar takes the second line of an open draft instead. A bar given no `onAsk` draws without Ask. A header with an open `editSession` never cuts its label: when the title, the item, the status and the error count do not fit beside Cancel, Save, Ask and Actions, the key caps leave first, then the label takes a 34 point line of its own above them, and only when that is too narrow as well can Ask give way, so every page that passes `onAsk` still lists an Ask row in its panel. A `footer` bar takes the same shorter forms and never drops Ask or Close. The bar keeps one height from `TranscriberActionBar.height` at 38 points. In the setup style the height is 71 points from `TranscriberActionBar.SetupMetrics`, and leading, quiet and primary actions can each be enabled or hidden.
**States.** Rest, hover, pressed, focused and disabled through the shared button styles. The toast announces updates frequently. The setup primary and quiet actions take their disabled look from the shared button style. The bar itself has no interaction state. An edit session moves through editing, unsaved and saving: Save stays a disabled bordered button until there is an unsaved valid change with no errors. Cancel rests while saving, and on a page that passes `hasSomethingToCancel: false`. A resting quiet action draws no plate and no border, its word in `textTertiary` and its key cap at `disabledGraphic`. Undo and Redo rest the same way while there is no step, and the key cap of a disabled Save is muted the same way.

**Page action.** A page may pass `pageActionLabel`, with `pageActionSymbol` (a plus by default) and `onPageAction`, for its one main way in, such as Save image on the Insights page. The bar draws it as a regular primary button with its glyph, before Ask and Actions, with the same divider after it. `pageActionKind` draws it bordered on a page whose empty state already holds the filled button. Use it for the page's own action that should always be visible, never for a selection's action, which stays the quiet primary with its key cap.

**Keyboard and accessibility.** Each action is a native button with the shortcut label appended to its accessibility label in the list style. Return runs the primary action, Ask opens Chat, Actions opens the panel, Escape closes it when the screen names Close. The setup style keeps every action a visible native button, so no onboarding action is reachable only through a shortcut menu. The bar names the screen through its count label in the list style.

**Usage.**

- Use the `list` style as the header of every list page: Meetings, Dictations, People, Dictionary, Templates, Models, Shortcuts and Insights. The dashboard draws it once for its list screens, along the top of the detail column.
- Use `footer` placement only where the bar belongs to a floating surface or a side column: global search and the chat history column.
- Use `header` placement on the meeting page, directly under its path bar on every meeting state. Never put its bar along the bottom edge.
- Pass the bar's placement to `TranscriberActionPanelOverlay` so the Command-K panel drops from the header bar's Actions button, or rises over a footer bar.
- Keep one Actions button on a screen. A section inside a page passes `showsActions: false` and adds its commands to the page's panel.
- Pass an `editSession` from `TranscriberEditSession.draft` on every page that edits a draft in place, Templates, People and Dictionary today, so each editing page shows one Cancel and one Save in the same header spot.
- Use the `setup` style for the onboarding footer on every view.
- Use `TranscriberNotice` for a toast or invitation inside the list bar.
- Use `TranscriberActionPanel` for the full Command-K commands.

Swift: `TranscriberActionBar(title:detail:context:detailSymbol:titleSymbol:toast:toastActionLabel:onToastAction:notice:hintLabel:hintShortcut:onHint:secondaryLabel:secondaryShortcut:onSecondary:itemActions:savedStatus:savedStatusShowsCheck:history:hintInk:pageActionLabel:pageActionSymbol:pageActionKind:pageActionEnabled:pageActionHelp:onPageAction:primaryLabel:onPrimary:primaryEnabled:primaryShortcut:primaryProminence:primaryEscapeHint:onAsk:onActions:showsActions:onClose:closeLabel:actionsShortcut:style:placement:setupLeadingLabel:setupLeadingShowsArrow:setupLeadingEnabled:onSetupLeading:setupQuietLabel:setupQuietEnabled:onSetupQuiet:setupPrimaryLabel:setupPrimaryShowsArrow:setupPrimaryEnabled:onSetupPrimary:setupPrimaryKind:setupPrimaryIsDefault:editSession:onSave:onCancel:onShowError:barHeight:)` with `TranscriberEditSession`, `TranscriberActionBarItem` and `TranscriberActionBarHistory` in `design-system/organisms/action-bar.swift`.

Component page: [Action bar](./components/action-bar/README.md)

#### Player controls

The transport controls of the recording player: skip back, the filled circular play or pause control and skip forward. Tier 1, a single component. Follows Untitled UI's media control group and the app's primary button treatment.

**Anatomy.** Three buttons in a tight horizontal group: a skip back icon button with a counterclockwise arrow and a small 15 at 8 points inside it, then the play or pause circle with the glyph sized from the media layout and the play triangle offset one point to sit optically centred, then a skip forward icon button with a clockwise arrow and the same 15. The circular button uses `TranscriberPlayerButtonStyle`: an accent fill with the on-accent glyph and hover and press shades. Disabled shows a neutral fill and tertiary glyph.

**Variants and sizes.** No variant axis. `isPlaying` swaps the glyph and the help and accessibility label between Play recording and Pause recording. `isEnabled` disables all three buttons while no recording is loaded. The player around them turns off its speed chip and Space key cap with them. One size from the media layout play size at 30 points and the 28 point icon targets.

**States.** Rest, hover, pressed, focused and disabled. A disabled control answers neither the pointer nor a press. Hover shades the play circle and adds the quiet fill on the skip buttons. Press deepens the shade. Keyboard focus draws the shared `transcriberFocusRing`. Disabled drops the accent and dims the glyphs. Disabled skip buttons stay the bare glyph with no plate through disabledPlate: false. The disabled play/pause control keeps its neutral surfacePrimary circle and textTertiary glyph.

**Keyboard and accessibility.** Native buttons with Space, Return and pointer activation. Skip buttons read Back 15 seconds and Forward 15 seconds. The play button reads Play recording or Pause recording. The player's Space monitor toggles playback when no text field holds the keyboard.

**Usage.**

- Use `TranscriberPlayerControls` for the transport row of `MeetingRecordingPlayerView`.
- On the meeting page the player keeps one row at every width (`keepsOneRow`): the waveform gives way first, then the Space key cap. A recording that is not there draws the same card with `isMissing` and says Recording unavailable.
- Use `TranscriberIconButtonStyle` for other icon buttons and `TranscriberButtonStyle(kind: .primary, shape: .circle)` for a non-media primary circle.
- Do not add a private play button style.

Swift: `TranscriberPlayerControls(isPlaying:isEnabled:onTogglePlayback:onSkipBack:onSkipForward:)` in `design-system/organisms/player-controls.swift`.

Component page: [Player controls](./components/player-controls/README.md)

#### Sheet footer

The fixed footer bar at the bottom of a sheet, with leading status or trailing actions on a raised surface. Tier 1, a single component with a content slot. Follows the app's action bar and dialog footer pattern.

**Anatomy.** Slots in drawing order: the `content` row, holding optional leading status text or an icon, a flexible spacer and trailing actions, the `height` in unzoomed points, and the `horizontal inset` in unzoomed points. The bar paints `backgroundRaised` with a one point `TranscriberDivider` in the `list` tone along its top edge. Its height and inset scale with the window zoom through `rem`.

**Variants and sizes.** No enum axis. Callers choose the height and inset in unzoomed points: 60 points with a 24 point inset for an import sheet with status text, and 50 points with a 16 or 20 point inset for a picker or review sheet. The bar otherwise fills the sheet width.

**States.** Rest only. The bar is not a control and has no hover, focus or disabled state. The buttons it holds keep their own Skilled Transcriber button states.

**Keyboard and accessibility.** No widget pattern of its own. The bar is a plain container, and its buttons keep their native button roles, key equivalents and Tab order. VoiceOver reads the leading status as static text and each action by its label.

**Usage.**

- Use it as the fixed bottom bar of a sheet that holds a row of status text or actions.
- Use `TranscriberActionBar` for the top bar of a library page and `TranscriberListRow` for a list row inside the sheet body.
- Pass the height and horizontal inset in unzoomed points so each sheet keeps its density at every zoom.

Swift: `TranscriberSheetFooter(height:horizontalPadding:content:)` in `sheet-footer.swift`.

Component page: [Sheet footer](./components/sheet-footer/README.md)

#### Divider

The one hairline rule between sections, rows and columns. Tier 1, a single component. Follows the Raycast hairline rule, one point of a semantic border role rather than a shadow.

**Anatomy.** One slot, the rule itself. A horizontal divider fills its container at one point in `TranscriberTheme.hairline`. A vertical divider fills its height at one point. The rule is hidden from VoiceOver.

**Variants and sizes.** Two axes: `orientation`, with `horizontal` and `vertical`, and `tone`, which chooses `surface` (`surfaceBorder`) for a rule inside a raised surface or between cards, or `list` (`listHairline`) for a list search bar or between list columns. There is one thickness, the hairline role, which does not scale with zoom.

**States.** Rest only. It is not a control and has no interaction state.

**Keyboard and accessibility.** No widget pattern, static decorative content. It is hidden from assistive technology. A separation that carries meaning, such as a required boundary, is named by the surrounding text instead.

**Usage.**

- Use it for a hairline rule between Settings rows, card sections or columns.
- Use `SettingsDivider` inside settings rows so the form style keeps its list hairline.
- Use a `Rectangle` only for a decorative rule that is not a section divider, with a named local token.

Swift: `TranscriberDivider(orientation:tone:)` in `design-system/atoms/divider.swift`.

Component page: [Divider](./components/divider/README.md)

#### Form section header

The heading of one block in a guided editing form, with an optional tag, caption, help line and trailing control. Tier 1, a single component with a trailing slot. Follows [Untitled UI's Inputs](https://www.untitledui.com/react/components/inputs) for a label above a field with a persistent hint and a marker beside it, and [Untitled UI's Section headers](https://www.untitledui.com/react/components/section-headers) for the title above a group of controls.

**Anatomy.** Slots in drawing order: the `title` in headline `textPrimary` with the heading trait, an optional neutral `tag` badge such as "Optional", an optional `caption` in the metadata ink, an optional `help` line in caption `textSecondary` under the title row, and an optional `trailing` control on the right of the title row.

**Variants and sizes.** One size. The title row is always one line, with the caption tail truncating before the trailing control. The tag and caption are optional, and the help line wraps under the full width of the column, never shrunk into the caption.

**States.** Rest only for the heading. A help line may change its words with the state it explains, such as the layout help once a skeleton is present. The trailing control owns its own states through Button or the shared switch.

**Keyboard and accessibility.** None of its own for static content. The title carries the heading trait, so the rotor walks the form block by block, and the tag and caption are read in order. A trailing control is a normal focusable control in the tab order. The help line is read with the heading and is never hidden.

**Usage.**

- Use it for each block of a guided form, such as Instructions or Output layout.
- Use `TranscriberListSectionHeader` above a list of rows or cards.
- Use `TranscriberFormSectionHeader` with a trailing value label inside `TranscriberSteppedSlider`.

Swift: `TranscriberFormSectionHeader(_:tag:caption:help:trailing:)` in `form-parts.swift`.

Component page: [Form section header](./components/form-section-header/README.md)

#### Callout

An inline note inside a form, detail pane or panel that explains a rule or offers a next step without blocking the form. Tier 1, a single component with an optional action row. Follows [Untitled UI's Alerts](https://www.untitledui.com/react/components/alerts) for the leading icon, title, supporting text and action row, with the icon tone carrying the kind and no state hue.

**Anatomy.** Slots: an optional leading `icon` at `glyphSmall` in `textSecondary`, the `message` in caption `textSecondary` whose lead words may be semibold `textPrimary`, and up to two `actions` under the message. The container is `backgroundRaised` with a 1 point `surfaceBorder` hairline at `cornerMedium`.

**Variants and sizes.** One axis, `tone`, with `info` and `suggestion`. The tone changes only the glyph (`info` or `lightbulb`). There is one size and no heading slot, because a callout explains a lasting rule rather than announcing a page.

**States.** Rest only. A callout is static text with optional actions, so it has no hover, selected or disabled state. A dismiss button is deliberately left out, because a rule that can be dismissed stops explaining the form.

**Keyboard and accessibility.** The message is read in place as static text and never posted as an announcement, as an inline alert would be. The glyph is hidden from VoiceOver. Each action is a separate focusable control with its own label. VoiceOver reads the message, then the actions in order.

**Usage.**

- Use it for a short rule or next step inside a form or panel.
- Use a `TranscriberFormSectionHeader` help line for one sentence tied to a field.
- Use `NSAlert` or a sheet for a confirmation that needs an explicit choice.

Swift: `TranscriberCallout(_:tone:actions:)` with `TranscriberCallout.lead` in `form-parts.swift`.

Component page: [Callout](./components/callout/README.md)

#### Card

The one card chrome of the main window: a rounded surface with a hairline edge around a block of content. Tier 1, a single component. Follows Untitled UI's Card and shadcn/ui's Card surface, translated into the Raycast warm ladder.

**Anatomy.** One slot, the content, drawn inside an inset. The card paints a fill in a rounded rectangle and strokes a one point edge inside the same shape. The fill is `backgroundRaised` and the edge is `surfaceBorder` unless a stateful card passes its own `fill` and `border` roles.

**Variants and sizes.** One axis, `style`, with `raised` (the `cornerLarge` radius, 16 points) and `inset` (the `cornerMedium` radius, 8 points). `inset` sets the padding, defaulting to `spacing16`. `showsBorder` can turn the edge off for a filled tile that has no border in the design. There are two sizes only, so an off-scale radius snaps to one of them.

**States.** Rest only by default. An interactive card that sits inside a `Button`, such as a stat card, passes `backgroundHover` and `textSecondary` as its fill and border while hovered. The card itself never changes. A card that can be chosen, such as a use or a model in setup, is a `Button` with `TranscriberSelectableCardStyle(isSelected:)` from `design-system/molecules/selectable-card.swift`. It draws rest, hover, pressed, focused and selected, and the caller adds the selected trait.

**Keyboard and accessibility.** No widget pattern, static content. An interactive card keeps the native `Button` around its content so keyboard and VoiceOver semantics stay with the control. The card adds no traits and no focus ring of its own.

**Usage.**

- Use `TranscriberCard(style: .raised)` for an insights panel, a Today card or a grouped block of reading content.
- Use `TranscriberCard(style: .inset)` for a Settings group, a People card or a clickable stat tile.
- Never paint a raised fill and a `strokeBorder` in a rounded rectangle in a screen. Add a card style or a parameter instead.

Swift: `TranscriberCard(style:inset:fill:border:showsBorder:content:)` and `TranscriberCardStyle` in `design-system/organisms/card.swift`.

Component page: [Card](./components/card/README.md)

#### Tag group

A labelled set of tags in one of three styles: insert tags that put a token at the caret, such as the placeholders of an output layout, removable tags that a reader walks with the arrow keys and removes with Delete, such as a word's tags in the Dictionary, and a count trigger that collapses three or more tags into one `3 tags` button that opens the full names in the shared Action panel. Tier 1, a single component. Follows [Untitled UI's Tags](https://www.untitledui.com/react/components/tags), which are React Aria's TagGroup, for the group label, the tag list and tags at the small size, and [React Aria's TagGroup](https://react-spectrum.adobe.com/react-aria/TagGroup.html) for the arrow-key focus walk and Delete to remove.

**Anatomy.** Slots: the optional `title` in the metadata ink, the `tags` in reading order, the optional `overflow` count when more tags exist than the limit, the optional trailing `add` button, or one `count trigger` button labelled `3 tags` with a trailing chevron on `surfacePrimary` at `cornerSmall` with a `surfaceBorder` hairline. A tag is one of two parts: `TranscriberInsertTag`, a neutral chip in fixed pitch on `surfacePrimary` with a `surfaceBorder` hairline and an optional leading glyph that says who fills it, or `TranscriberRemovableTag`, a neutral chip in the body medium face that takes the accent ring while focused.

**Variants and sizes.** One axis, `style`, with `insert`, `removable` and `countTrigger`. In the insert style each tag is a button, so Tab reaches it and Space or Return runs the insert. In the removable style each tag is focusable, the arrows move between tags, Delete removes the focused tag, the optional add button opens the tag editor, and a `visibleLimit` collapses the rest into the overflow count. A removable group with three or more tags collapses to one count trigger such as `3 tags` (`TranscriberTagGroupLogic.collapsesToCountTrigger` and `countTriggerLabel`) that opens the full tag names in the shared Action panel through `onOpen`, so truncated chips never replace names. Tags are 22 points high at `compactControlHeight`.

**States.** Rest, hovered, focused and disabled. Insert tags lift to `backgroundHover` under the pointer. Removable tags draw the `accentText` ring on the keyboard focus and their add button fades in on row hover or selection. The count trigger is a quiet button with the shared hover and pressed feedback. A tag never shows a selected state, because it runs an action rather than holding a selection.

**Keyboard and accessibility.** The insert style uses the Mac full keyboard access model: each tag is a button, Tab reaches it and Space runs it, and VoiceOver reads "Insert {{date}}". The removable style follows the React Aria TagGroup contract: focus moves within the tags with Left and Right clamped at the ends, Delete removes the focused tag and moves focus to the next or last remaining tag, and each tag has a VoiceOver remove action named "Remove <tag>". The count trigger is one button labelled "3 tags" with the hint "Opens the full tag names", so Tab and VoiceOver reach the panel from the Tags cell. The group carries its label, so an empty cell reads "No tags" and a populated one reads "Tags ...". Never remove a tag with no keyboard or VoiceOver route.

**Usage.**

- Use the insert style for placeholder chips in the Templates layout editor.
- Use the removable style for the Dictionary tags cell and any later tag set with an add button.
- Use the count trigger style when three or more tags would clip at a narrow or zoomed width.
- Use `TranscriberBadge` for static status or metadata words, not for interactive tags.
- Use `TranscriberActionPanel` with checkbox groups for a long multi-select list.

Swift: `TranscriberTagGroup(title:tags:onInsert:)`, `TranscriberTagGroup(title:tags:style:onRemove:onAdd:showsAdd:visibleLimit:)` or `TranscriberTagGroup(tags:onOpen:)` with `TranscriberTagGroup.Tag`, `TranscriberInsertTag`, `TranscriberRemovableTag` and the model `TranscriberTagGroupLogic` in `form-parts.swift`.

Component page: [Tag group](./components/tag-group/README.md)

#### Popover title

The heading of a popover that holds a picker, such as the icon grid, so VoiceOver says what opened. Tier 1, a single component with an optional detail. React Aria's [Popover](https://react-spectrum.adobe.com/react-aria/Popover.html) holding a [Dialog](https://react-spectrum.adobe.com/react-aria/Dialog.html) whose heading names it is the reference, since Untitled UI has no popover.

**Anatomy.** Two slots in drawing order: the `title` in `captionMedium` `textPrimary` and an optional `detail` in caption `textTertiary`, such as the chosen icon's name. It sits above the popover content with the popover's padding, and never draws a close button of its own.

**Variants and sizes.** One size and one tone. The title is short and the detail is one line that tail truncates. There is no variant axis.

**States.** Rest only. A title is static text and never takes hover, focus or disabled styling. The popover or floating host around it owns open and closed.

**Keyboard and accessibility.** None of its own. The title carries the heading trait, so VoiceOver reads the heading when the popover opens and then walks the picker. The detail is read after the heading. Escape closes the popover through the shared floating host, and the control that opened it receives focus back.

**Usage.**

- Use it as the first line of a popover that holds a picker grid or list.
- Use `TranscriberMenuTrigger` for a menu panel, whose page title is built into the panel.
- Do not use it as a page heading. Page titles use `PageTitle` or `TranscriberActionBar`.

Swift: `TranscriberPopoverTitle(title:detail:)` in `form-parts.swift`.

Component page: [Popover title](./components/popover-title/README.md)

#### Underline tabs

Tabs over a document, in the ghost link treatment: Notes and Transcript directly above a meeting's reading pane. Tier 1, a single component. Follows [Untitled UI's Tabs](https://www.untitledui.com/react/components/tabs) in its `underline` type for the label row and the 2 point selected rule, [React Aria's Tabs](https://react-spectrum.adobe.com/react-aria/Tabs.html) for the automatic activation and wrapping keys, [Base UI's Tabs](https://base-ui.com/react/components/tabs) for the moving Indicator, and [Radix Primitives' Tabs](https://www.radix-ui.com/primitives/docs/components/tabs) for the Root, List, Trigger and Content split.

**Anatomy.** Slots in drawing order: the `tabs` row, each `tab label` in 14 point medium, the optional `key cap` beside it, and the 2 point `indicator` rule under the chosen tab over the row's `listHairline`. The row is 36 points high with a 20 point gap between tabs, and the selected label reads `textPrimary` while the rest read `listAsh`.

**Variants and sizes.** One size, one tone. A tab may carry a key cap, and the chosen tab's cap stays full strength while the others sit at reduced opacity. There is no axis. The Settings page's icon-over-label section navigation is a separate component, `TranscriberToolbarTabs`.

**States.** Rest, hovered, selected and disabled. Hover lifts the label to `textPrimary`, the chosen tab draws the accent rule, and keyboard navigation draws the 2 point accent ring above the rule on the focused tab, or the selected tab while the row alone holds focus, so never on two tabs, with no ring after a mouse click. Disabled tabs dim and keep their labels. Selection never changes a label's weight.

**Keyboard and accessibility.** Maps to the WAI-ARIA tabs pattern with automatic activation, so the arrows open the tab they reach since both panes apply at once. Left and Right move and wrap, Home and End jump to the ends, and Tab reaches the list. VoiceOver reads the list's label, "Notes or transcript", and each tab's name with the selected trait. The key cap is hidden and the tooltip names the shortcut in words.

**Usage.**

- Use it for two flat panes over one document, such as a meeting's Notes and Transcript.
- Use `TranscriberToolbarTabs` for the Settings page's in-page section navigation.
- Use `TranscriberSegmentedControl` for a mode switch that changes the whole page.

Swift: `TranscriberUnderlineTabs(options:selection:accessibilityLabel:title:shortcut:showsKeyCaps:scrolls:drawsRule:)` in `underline-tabs.swift`, with its block `TranscriberUnderlineTabsBlock` for tabs that carry actions and the model `TranscriberUnderlineTabsLogic`.

Component page: [Underline tabs](./components/underline-tabs/README.md)

#### Settings form skeleton

The loading placeholder of a Settings pane: the shape of its first two groups while the first model availability scan runs. Tier 1, a single component. Follows [Untitled UI's Loading indicators](https://www.untitledui.com/react/components/loading-indicators) for the role and [shadcn/ui's Skeleton](https://ui.shadcn.com/docs/components/skeleton) for the bars in place of content.

**Anatomy.** Slots in drawing order, once per group: the `heading bar`, 10 points high on `surfaceSelected` at `cornerSmall`, then a raised `card` (`TranscriberCard`) of 46 point rows, each holding one `row bar` on the same fill. The bars differ in length the way real labels do. In a narrow form a menu row stacks its label bar, in the height of the label's line, over a menu bar as wide as the column, and a switch row stays side by side.

**Variants and sizes.** No variant axis. It draws two groups, one of two rows and one of six, on the insets and row height of the form in cards, so the rows land without a jump. A row is 46 points high at least, and a stacked menu row as high as its two lines and their padding.

**States.** Rest only. It takes no pointer. The shared shimmer light crosses the bars unless Reduce Motion holds them still. The pane replaces it with the form when the scan lands.

**Keyboard and accessibility.** None, static content. VoiceOver hears one "Loading settings" label and never the bars.

**Usage.**

- Use it under a pane's title while the values of the form are not known yet.
- Do not use it for a value that refreshes later. The row keeps its last value then.

Swift: `SettingsFormSkeleton()` in `design-system/organisms/setting-row.swift`.

Component page: [Settings form skeleton](./components/settings-form-skeleton/README.md)

#### Toolbar tabs

The tab list the Settings page draws as its in-page section navigation: an icon over a short label per tab, the open tab on the selected fill and an optional count or dot badge. Tier 2, a behaviour model and a Root with named slots. Follows [Untitled UI's Tabs](https://www.untitledui.com/react/components/tabs) in its `button-gray` type for the anatomy and states, [React Aria's Tabs](https://react-spectrum.adobe.com/react-aria/Tabs.html) for the arrow and Home and End keys with wrapping, and [Radix Primitives' Tabs](https://www.radix-ui.com/primitives/docs/components/tabs) for the Root, List, Trigger and Content split.

**Anatomy.** Slots in drawing order: the `tabs` row, each `tab icon` at `glyphMedium`, the `tab label` in 11 point medium, and the optional `badge` at the glyph's top trailing corner. Each tab is a `TranscriberToolbarTabButton` at least 68 by 46 points, 2 points apart, on `surfaceSelected` when open and `backgroundHover` under the pointer at `cornerMedium`.

**Variants and sizes.** Four axes. `badge` has `count` and `dot`. `count` is an 11 point semibold number on a `surfacePrimary` capsule with the `listBorder` edge, for search hits on that tab. `dot` is a 6 point `accent` dot for something waiting, read as its label. There is one tab size, with the icon over the label, laid out with 2 points between tabs. `distributesWidth`, off by default, stretches every tab to an equal share of the row with a 2 point label inset, as the Settings page's header tabs fill the page width, and `showsSelection`, on by default, hides the selected fill when false, as the page does while a search moves the attention to the results. `scrolls`, off by default, lets a row that is wider than its place scroll and keep the open tab in sight.

**States.** Rest, hovered, selected, focused and dimmed. The open tab reads `textPrimary` on `surfaceSelected`, hover takes `backgroundHover`, and a tab with no search hits draws in `textTertiary` while staying selectable. After keyboard navigation, a tab that holds focus itself draws a 2 point accent ring, or the open tab while the list alone holds the keyboard focus, so never two tabs at once, and a mouse click leaves none. One label weight serves every state.

**Keyboard and accessibility.** Maps to the WAI-ARIA tabs pattern with automatic activation: Left and Right move and open the previous or next tab and wrap, Home and End jump to the first and last, and the open tab follows focus. VoiceOver reads the tab name, "Tab 3 of 8" and any badge value, with the selected trait on the open tab. Each tab carries an identifier for the page's UI checks.

**Usage.**

- Use it for the Settings page's section navigation, with its search counts and update dot.
- Use `TranscriberUnderlineTabs` for tabs directly over a document.
- Use `TranscriberSegmentedControl` for an inline mode switch inside a page.

- Pass `scrolls` where the row can be wider than its place. The tabs share the place while every name fits, and scroll with the open tab in sight once they do not. With `distributesWidth`, a row too narrow for equal tabs gives each name its own width while all names fit, and a scrolling row fades 24 points with a caret where more follow.

Swift: `TranscriberToolbarTabs(tabs:selection:accessibilityLabel:distributesWidth:showsSelection:scrolls:)` with `TranscriberToolbarTab`, `TranscriberToolbarTabButton` and the models `TranscriberToolbarTabsKeys` and `TranscriberToolbarTabsLogic` in `toolbar-tabs.swift`.

Component page: [Toolbar tabs](./components/toolbar-tabs/README.md)

#### Stepped slider

A slider over a few named steps, such as None, Low, Medium, High and Maximum for a chat's creativity, that may also be unset. Tier 1, a single configurable component with a shared track part. Follows [Untitled UI's Sliders](https://www.untitledui.com/react/components/sliders) for the label, value, track, fill and thumb, [React Aria's Slider](https://react-spectrum.adobe.com/react-aria/Slider.html) for the arrow steps, Home and End, focus and disabled states and a readable adjustable value, and [Base UI's Slider](https://base-ui.com/react/components/slider) for the part names.

**Anatomy.** Slots: the `label` in the form section header with its `value` read on the title line, the `track` part `TranscriberSliderTrack` with one Mark per step, and the 14 point `thumb` with the accent focus ring. Endpoint labels sit under the track in the metadata ink, and a disabled slider shows its reason under them. The shared track is a 4 point `surfacePrimary` capsule with a `textSecondary` fill and a thumb that turns hollow when the value is unset.

**Variants and sizes.** One size. The steps come from the page's value list with a title per step, and the selection is optional so an unset slider reads its unset title, such as "Provider default". An optional disabled reason turns the slider off and explains why.

**States.** Rest, focused, dragging and disabled. An unset value draws the hollow thumb at the middle step. Keyboard navigation draws the accent focus ring on the thumb and a mouse drag leaves none. Disabled dims the track with the shared disabled opacity, reads "Off" with its reason, and never takes keyboard focus or a drag.

**Keyboard and accessibility.** Maps to the WAI-ARIA slider pattern with discrete stops. Left and Down step down, Right and Up step up, Home and End jump to the ends, and a drag or click picks the nearest step. A disabled slider ignores all keys. VoiceOver reads the label, the step's title or "Off" with the reason, and adjusts it with increment and decrement. The slider has no shortcut of its own.

**Usage.**

- Use it in a settings form where a label and a named value sit beside the track, such as creativity in the chat settings inspector.
- Use `TranscriberSlider` for a compact step or range control in a toolbar or a popover.
- Use `TranscriberSwitchStyle` for an on or off setting.

Swift: `TranscriberSteppedSlider(label:steps:selection:unsetTitle:disabledReason:showsHeading:)` in `stepped-slider.swift`, sharing `TranscriberSliderTrack` with `TranscriberSlider` and the model `TranscriberSteppedSliderLogic`.

Component page: [Stepped slider](./components/stepped-slider/README.md)

#### Search field

The bare one-line search field of every list screen, with its magnifier, optional clear button and shared Escape rule. Tier 1, a single configurable component. Follows [Untitled UI's Inputs](https://www.untitledui.com/react/components/inputs) for the leading search icon and clear action and [React Aria's SearchField](https://react-spectrum.adobe.com/react-aria/SearchField.html) for the searchbox role and Escape to clear.

**Anatomy.** Slots: the `placeholder` in `textPlaceholder`, the typed `query`, and the clear `clear` button while text is present. The field draws bare at the list's 14 point size behind a `magnifyingglass` glyph with no border of any color, and focus shows only the caret. The clear button is a circled cross at the trailing edge.

**Variants and sizes.** One size at the list's body size, with a `chrome` choice: `bare` for a list bar or floating panel, and `boxed` for a sheet or popover field that draws the raised fill, medium radius and shared 2 point focus ring. The plain field takes a label, an identifier and optional submit, tab and empty-Escape callbacks. The picker field takes only `keys`, so the list answers Up, Down, Return and Escape through the shared AppKit-backed field while an input method keeps composing keys, and the plain callbacks cannot be passed where the picker branch would drop them. It is the field part of `TranscriberSearchBar`, and a Menu panel, sheet or picker may use it alone.

**States.** Empty, typing, focused with a caret or the boxed focus ring, and filled with the clear button. The clear button brightens under the pointer and never takes focus. There is no disabled or invalid state here, because a search field has no invalid query. A bare field never draws a ring or border in a list.

**Keyboard and accessibility.** Maps to the WAI-ARIA searchbox pattern. Typing edits the query, Return submits when a callback is set, Escape clears a non-empty field and a second Escape gives the keyboard back to the list or closes the window through `onEmptyEscape`. Tab is passed to the page when `onTab` is set, and an input method composing marked text keeps its candidate keys. With `keys`, Up, Down, Return and Escape call the picker handlers only while no marked text is composing. VoiceOver reads the field label and the clear button's "Clear search" label. The clear button is not a tab stop.

**Usage.**

- Use it alone in a header, a sheet or a search results page.
- Use `TranscriberSearchBar` when the count and scope chip sit beside the field.
- Use the Menu panel's filter field for a menu search, because the panel owns its keys.

Swift: `TranscriberSearchField(_:text:isFocused:accessibilityLabel:accessibilityIdentifier:onSubmit:onTab:onEmptyEscape:chrome:font:size:trailingText:shortPlaceholder:)` for a plain field, `TranscriberSearchField(_:text:isFocused:accessibilityLabel:accessibilityIdentifier:keys:chrome:font:size:shortPlaceholder:)` for a picker field, `TranscriberSearchFieldLogic` and `TranscriberSearchFieldPickerCoordinator` in `search-bar.swift`.

Component page: [Search field](./components/search-field/README.md)

#### Search bar

The one search bar of every list screen and global search panel: the search field, an optional match count and an optional scope accessory. Tier 1, a single component with slots. Follows [Untitled UI's Inputs](https://www.untitledui.com/react/components/inputs) for the field and clear action and [React Aria's SearchField](https://react-spectrum.adobe.com/react-aria/SearchField.html) for the searchbox behaviour, in the app's own row layout.

**Anatomy.** Slots in drawing order: the `field` (a `TranscriberSearchField`), the optional `count` in the metadata ink, such as "3 matches" or "5 of 18", and the `accessory`, normally a filter scope chip or the sort chip. The bar sits over the list with the list's horizontal inset and wraps its trailing controls at a narrow width.

**Variants and sizes.** One height. The count and accessory are optional, and a page may pass a compact accessory when space runs short. There is no variant axis.

**States.** Rest, focused, typing and filtered. The count reflects the current query and hides when nothing was counted. A scope chip side shows its own selected state. The bar itself never disables.

**Keyboard and accessibility.** The field owns the WAI-ARIA searchbox keys, so typing edits, Escape clears then releases, and Tab moves to the accessory when the field passes it. VoiceOver reads the field label, the count as plain text, and the accessory as its own button or menu button. The search bar is a container and never a focus stop itself.

**Usage.**

- Use it at the top of a filterable list page, with the scope chip as its accessory.
- Use `TranscriberSearchField` alone in a smaller surface.
- Use `TranscriberTableSortChip` beside it for a sortable table's sort.

Swift: `TranscriberSearchBar` in `search-bar.swift`.

Component page: [Search bar](./components/search-bar/README.md)

#### Search highlight

The one search highlight of the app, with one term extractor, one range merger and one attributed treatment for every search result. Tier 1, a single component. Follows Untitled UI's text highlight treatment and Raycast's search result tint on the app's own neutral palette.

**Anatomy.** One text slot holding plain text or existing attributed content. `TranscriberSearchHighlightLogic` extracts terms, merges ranges, builds an attributed string and highlights attributed content. `TranscriberSearchHighlight` draws the styled text on the `searchHighlight` background in `textPrimary` at medium weight.

**Variants and sizes.** No variant axis. Inputs are a plain query, terms, explicit match ranges or existing attributed content. The component inherits the caller's text size and role.

**States.** No interactive state. Applied while a query is active and absent when cleared or with no match. Selection, citation and playback tints remain separate states. No motion.

**Keyboard and accessibility.** Static text with no focus stop or key. VoiceOver reads the text plainly and `TranscriberMatchCount` announces the settled count separately.

**Usage.**

- Use `TranscriberSearchHighlight` and `TranscriberSearchHighlightLogic` for every search result, find bar, notes search, chat search and activity match.
- Use `TranscriberMatchCount` for `1 match` and `N matches`.
- Never add a private tint helper or a second search background.

Swift: `TranscriberSearchHighlight` and `TranscriberSearchHighlightLogic` in `design-system/molecules/search-highlight.swift`.

Component page: [Search highlight](./components/search-highlight/README.md)

#### Line-numbered editor

The line-numbered source editor of the Templates Output layout shown as text: a gutter of line numbers beside a native monospaced text editor with an optional error line band. Tier 1, a single component. Follows the Untitled UI code input and React Aria TextField patterns on the app's own tokens.

**Anatomy.** Slots: the right-aligned `gutter`, a `listHairline` rule, the native `text` editor on `backgroundDeep` with `surfaceBorder`, and the optional `error marker` band in `destructiveText` at `destructiveTintRest` behind the marked line. Gutter numbers share the editor's monospaced face and line pitch, so they stay level with their lines. The gutter is hidden from VoiceOver and the marked line uses the warning ink plus its notice text.

**Variants and sizes.** No variant axis. `isEditable` false draws selectable read-only lines for a starter's layout. `highlightedLine` marks one one-based line, `minHeight` sizes the well, and `placeholder` shows the empty-layout hint. One monospaced text size on the 13 point step.

**States.** Rest, focused, typing and invalid. Focus shows the shared accent ring outside the well; typing keeps native selection, dictation, undo and input methods; invalid marks the offending line and edge. Disabled is not a state.

**Keyboard and accessibility.** The native text editor keeps the text-area pattern: typing edits, arrows move the caret and Tab moves onward. VoiceOver reads the editor label, its text and the invalid state from the notice that names the line and token. `TranscriberLineNumberedEditorLogic` maps offsets to lines.

**Usage.**

- Use it for the text view of the Templates Output layout and any multi-line source that needs line references.
- Use `TranscriberTextAreaChrome` for a plain field without line numbers.
- Pair it with `TranscriberNotice` for the error and its repair action.

Swift: `TranscriberLineNumberedEditor` and `TranscriberLineNumberedEditorLogic` in `design-system/molecules/line-numbered-editor.swift`.

Component page: [Line-numbered editor](./components/line-numbered-editor/README.md)

#### Sample notes preview

The reading-type sample notes card of the Templates sample result. Tier 1, a single component. Follows the Untitled UI card and list patterns on the app's own tokens.

**Anatomy.** Slots: the `caption` reading Sample meeting with the optional `sample switch` beside it, the `title`, optional `date`, `attendees` avatar stack drawn by the shared `TranscriberDecorativeAvatarStack` reading part and names line, a hairline rule, the `summary` paragraph, numbered `decisions` and `action items` with check box, title, optional owner and due date. It draws on `backgroundRaised` at `cornerLarge` with a `surfaceBorder` edge.

**Variants and sizes.** No variant axis. Content is `SampleNotesContent` from an invented fixture. One card fills its column and uses the reading type scale.

**States.** The card rests; the sample switch shows the chosen sample. Check boxes show checked and unchecked; the card never edits and has no hover, selected or disabled state.

**Keyboard and accessibility.** The sample switch is the radio group of the Segmented control. The notes are one combined element labelled "Sample notes: title". Decorative glyphs and avatars are hidden and the order is caption, sample switch, title, date, attendees, Summary, Decisions, Action items.

**Usage.**

- Use it for the Templates sample result to show sample notes in reading type.
- Use `TranscriberCard` for plain card chrome and `TranscriberListRow` for one-line lists.
- Never show real meeting content in a sample card.

Swift: `TranscriberSampleNotesPreview`, `SampleNotesChoice` and `SampleNotesContent` in `design-system/molecules/sample-notes-preview.swift`.

Component page: [Sample notes preview](./components/sample-notes-preview/README.md)

#### Stats line

The shared figures line of the meetings area, with the quiet Insights links and the Privacy switch, explanation and note. Tier 1, a component family of `TranscriberStatsLine`, `TranscriberPrivacyControl` and `TranscriberPrivacyNote`. Follows the app's existing Notice and Switch references.

**Anatomy.** `TranscriberStatsLine` draws the value and label pairs as quiet buttons, the value in `textPrimary` at medium weight and the label in `textTertiary`. `TranscriberPrivacyControl` holds the `Privacy` label and switch, and `TranscriberPrivacyNote` holds the persistent explanation while Privacy is on. `TranscriberPrivacyLogic` owns the explanation sentence and the VoiceOver announcement.

**Variants and sizes.** No variant axis. The 12 point caption face with tabular digits and the compact switch size, in one fixed line under the search row.

**States.** The figures are quiet buttons with rest, hover, pressed, focused and disabled states. The Privacy switch is off or on. The 12 point explanation appears on hover and focus before toggling even while Privacy is off, and the persistent note shows while Privacy is on. No motion.

**Keyboard and accessibility.** The figures are focusable buttons that open Insights. The Privacy switch keeps its toggle role, reads `Privacy mode`, carries the explanation as its help and announces the change when toggled.

**Usage.**

- Use `TranscriberStatsLine` for the figures line on the activity feed and Dictations. The Meetings list has the Privacy switch alone, in its search row.
- Use `TranscriberPrivacyControl` and `TranscriberPrivacyNote` together, never a private copy of the switch or the explanation.
- Keep the explanation naming Cotypist so the pause is warned before toggling.

Swift: `TranscriberStatsLine`, `TranscriberPrivacyControl`, `TranscriberPrivacyNote` and `TranscriberPrivacyLogic` in `design-system/molecules/stats-line.swift`.

Component page: [Stats line](./components/stats-line/README.md)


#### Empty state

The main window's empty and no-match state, centered in the content area with an optional display glyph, a title, one line of detail and at most one action group. Tier 1, a single component with an optional action slot. Follows [Untitled UI's Empty states](https://www.untitledui.com/react/components/empty-states) for the centered icon, title, description and action anatomy, in the app's own Inter hierarchy rather than the platform's default unavailable style.

**Anatomy.** Slots in drawing order: the optional `icon`, a 32 point Phosphor Regular glyph in `textTertiary`, the `title` in `title3` `textPrimary`, one `detail` line in `callout` `textSecondary` at most 340 points wide, and the optional `action` slot holding one or two buttons. It centers in its container with generous top and bottom spacing, and never shows a card or border.

**Variants and sizes.** Axis `layout` has `stacked` (the default, centred) and `inline`, one quiet callout row with the action beside it for an empty part of a page that keeps content around it, such as meeting notes with Add notes. Axis `showsGlyph` has `true` (the default, showing the glyph) and `false` (dropping it, as the chat window does at short heights before shrinking the composer). One size and one tone. A page uses the same component for "nothing yet" and "no matches", with the no-match copy always offering a way back to the full list. The action slot takes any view the page builds from shared buttons, such as `TranscriberCreationActions` for the New meeting with Command-N and Import audio pair.

**States.** Rest only. An empty state is static content beside its actions, so it has no hover, selected or disabled state. The buttons in the action slot keep their own states.

**Keyboard and accessibility.** None on its own text, which VoiceOver reads as static text in drawing order. The title is the heading of the empty region, and the action buttons are the only focus stops, with the primary action first. The glyph is hidden from VoiceOver. Copy states the state in words, so it never rests on the glyph alone.

**Usage.**

- Use it in a main window page when a list has no rows or no matching rows.
- Use `TranscriberActionPanelEmpty` inside a menu panel when a filter matches nothing.
- Never use `ContentUnavailableView` in the main window.

Swift: `TranscriberEmptyState(symbol:title:detail:showsGlyph:action:)` and `TranscriberEmptyState(symbol:title:detail:showsGlyph:)` in `empty-state.swift`.

Component page: [Empty state](./components/empty-state/README.md)

#### Creation actions

The two starting points an empty library offers to produce a transcript: Start meeting with its Command-N key cap beside Import audio. Tier 1, a single component, drawn by the pristine Meetings library. The bar of an empty People page takes its Start meeting title from here. Follows Untitled UI's Button leading-icon slot and Badge shortcut convention for a paired creation action in the app's own Inter hierarchy.

**Anatomy.** One horizontal pair at `spacing8`, both in the secondary kind, because the sidebar keeps the one primary Start meeting button in view on every page. Start meeting holds a `microphone` glyph at `glyphSmall`, the shared title and a `TranscriberKeyCap` reading `newMeetingShortcut`. Import audio holds a `trayArrowDown` glyph at `glyphSmall` and its title. Both labels sit in `caption` semibold at the `controlHeight` minimum with `spacing12` horizontal padding. The titles and shortcut are static members of the component, and the sidebar, the action panels and the Shortcuts page read the same title, so the action keeps one name.

**Variants and sizes.** No variant axis. One size at the regular control height. Start meeting can be disabled while a meeting records or starts. Each page passes its action closures and folder scope, and the optional accessibility hints default to one sentence each.

**States.** Each button keeps the shared button style's rest, hover, pressed, focused, disabled and selected drawing. Start meeting takes the disabled state with `textTertiary` once while recording or starting. Import audio stays enabled. The pair itself has no state.

**Keyboard and accessibility.** Both controls are native buttons in tab order. Tab reaches each, Space or Return activates the focused button and the key cap names Command-N without taking the key. VoiceOver reads each button's title and hint, and the leading glyphs are hidden as decorative.

**Usage.**

- Use `TranscriberCreationActions` in the action slot of `TranscriberEmptyState` on the pristine Meetings library.
- Use it when both the Start meeting and the Import audio route are available, never for a single button alone.
- Never rebuild the pair page-locally or repeat its copy in page logic.

Swift: `TranscriberCreationActions(isNewMeetingDisabled:newMeetingHint:importAudioHint:onNewMeeting:onImportAudio:)` in `creation-actions.swift`.

Component page: [Creation actions](./components/creation-actions/README.md)

#### Switch

The one on and off control of the app, a native `Toggle` with the app's track and knob. Tier 1, a single toggle style. Follows [Untitled UI's Toggles](https://www.untitledui.com/react/components/toggles) for the label and hint pairing and two sizes, [React Aria's Switch](https://react-spectrum.adobe.com/react-aria/Switch.html) for the switch role and Space toggle, [shadcn/ui's Switch](https://ui.shadcn.com/docs/components/switch) for the minimal track and thumb split, and [Base UI's Switch](https://base-ui.com/react/components/switch) for the Root and Thumb part names.

**Anatomy.** Three slots: the optional `label` supplied by the native Toggle, the `track`, and the `knob`. On the `success` green track the knob sits at the trailing edge, and off it stays grey with the knob at the leading edge. The app draws no label inside the track, so a sentence sits beside it when the state needs words.

**Variants and sizes.** One axis, `size`, with `automatic` and `compact`. Automatic is the full form size and compact is the mini size for a tight row or a menu-adjacent setting. One tone, the success green required by the app's design rules, never a configurable hue.

**States.** Off, on, hover, focused, disabled and Increase Contrast. Hover follows the platform switch, keyboard navigation draws the two point accent ring around the capsule and a mouse click leaves none, and disabled dims with the shared disabled opacity. A switch never uses the accent mist, because every switch uses this style.

**Keyboard and accessibility.** Maps to the WAI-ARIA switch pattern through the native Toggle: VoiceOver reads switch button with "on" or "off", Space toggles it and the label names the setting. A visible sentence beside the track carries the consequence when the label alone is ambiguous. The style changes only the drawing and never the role or key handling.

**Usage.**

- Use it for every boolean setting, through `.toggleStyle(.transcriberSwitch)`.
- Use a filter chip or a segmented control for a two-way choice that changes a view mode.
- Use a Menu panel checkbox row for a boolean inside a menu list.

Swift: `TranscriberSwitchStyle` through `.toggleStyle(.transcriberSwitch)` in `switch-style.swift`.

Component page: [Switch](./components/switch/README.md)

#### Model uses

The one list of every feature sharing a downloaded model file. Tier 1, a single component over a pure use list. Follows the Models inspector's shared download card, where a file that serves several tasks names all of them before anyone switches or removes it.

**Anatomy.** Rows of three slots in drawing order: the `feature glyph` in `textSecondary` at `glyphSmall`, the `feature name` in `body` `textPrimary`, and the `use state` trailing. An active use takes the success `TranscriberBadge` reading Active, a downloaded use reads Downloaded in `caption` `textSecondary`, and an absent use reads Not downloaded in `caption` `textTertiary`. Hairline rules in `listHairline` separate the rows.

**Variants and sizes.** One axis, `use state`, with `active`, `downloaded` and `notDownloaded`. The list takes the inspector's width and draws one row per use in feature order. It has no size variant.

**States.** Rest only per row. A row with a selection action takes the shared plain button pressed and focus behaviour. The state is always written in words beside the glyph, so a reader never tells the states apart by hue alone.

**Keyboard and accessibility.** Each row is one accessibility element reading the feature name and its state word together, with the row's own switch hint when it can be activated. The decorative glyph is hidden. Tab reaches an actionable row in list order and Return runs it.

**Usage.**

- Use `TranscriberModelUseList` in the Models inspector's shared download card for every feature that reads the selected file.
- Use `TranscriberBadge` for the active state and quiet text for the downloaded and absent states.
- Never copy a feature-use row into a screen-private list.

Swift: `TranscriberModelUseList` in `design-system/molecules/model-use-list.swift`.

Component page: [Model uses](./components/model-uses/README.md)

#### Update badge

The one update tag of the app: a compact text badge that sits beside the sidebar Settings row. Tier 1, a single component. Follows the sidebar footer's proposed badge, which drops the glyph so the Settings label keeps one line and pressing the badge opens the destination its update lives in.

**Anatomy.** One `label` slot, a single word in `TranscriberTheme.onAccent` at 11 point medium inside a 6 point rounded tag (`cornerSmall`) filled with `TranscriberTheme.accent`, padded 8 points horizontally and 4 points vertically. The tag carries no glyph.

**Variants and sizes.** Three axes: `size` with `label` and `indicator`, `state` with `available` reading Update and `ready` reading Ready, and `destination` with `about` for an app update and `models` for a cleanup model update. The indicator size trims the horizontal padding from `spacing8` to `spacing6` so the row can give the badge less room before its label truncates. The badge stays fixed to its content so it never wraps or truncates. `TranscriberUpdateBadge.Status` derives the state, destination, copy and Settings route once from the sparkle update status and the cleanup model update count, so the sidebar badge, its tooltip, the collapsed dot and the Settings page share one decision.

**States.** Rest, hover, pressed and focused through the shared quiet button style when an action is set. A badge without an action draws the same 6 point rounded tag as static content. It never shows a disabled state, because an update badge exists only while the update does.

**Keyboard and accessibility.** With an action, the badge is a button named `View available update` or `View ready update` for the About destination and `View available model update` or `View ready model update` for the Models destination, and Return or Space opens that destination. Its help line names the same destination. Without an action, the tag is a single labelled element.

**Usage.**

- Use `TranscriberUpdateBadge` beside the sidebar Settings label.
- Set `destination` to `about` for an app update and `models` for a cleanup model update, and route its action to the same page.
- Never add a glyph to the compact badge and never draw a second update tag in a screen.

Swift: `TranscriberUpdateBadge(state:destination:action:)` in `design-system/atoms/update-badge.swift`.

Component page: [Update badge](./components/update-badge/README.md)

#### Setting control

The one renderer of a settings row's control, driven by the canonical setting definition rather than by a per-screen binding. Tier 1, a single component with slots. Follows [Untitled UI's Inputs](https://www.untitledui.com/react/components/inputs) for a labelled setting control and [Untitled UI's Toggles](https://www.untitledui.com/react/components/toggles) for a switch row that keeps its label and hint, applied to the app's shared settings definitions.

**Anatomy.** Slots in drawing order: the `control`, which is a switch, a pop-up button, a language menu, a text menu, a presets list or an add action chosen from the definition, the `label reason` line shown in the label column when the setting cannot apply, the `inline recovery action` such as Review access that opens the missing permission beside the reason, the unavailable reason shown with a blocked switch, and the `error` line shown when a save fails. `SettingsRow` places the label reason and `TranscriberSettingAvailability` slots in its label column, and `AvailabilitySlots` and `InlineRecoveryAction` draw the same slots for settings search, shortcut rows and the Models language picker.

**Variants and sizes.** One component whose kind comes from the setting definition: toggle, menu, language menu, text menu, presets or add. A language definition carries `presentation: .languageMenu` and uses the shared pop-up button language contract. It lays out in the 275 point trailing control column at regular width and stacks below the label below 540 points of content width. There is no visual axis beyond the kind. A choice may carry a `ChoiceHint`: a second line that says where audio goes or what is missing, and the one step that fixes it, such as Connect or Download, in the value column.

**States.** Rest, focused, disabled with its reason, unavailable with its reason and error after a failed mutation. A disabled control dims its child through the shared Button style and keeps the reason visible. A custom value that cannot be picked again keeps its tertiary title. The control reads its value back from the config after each mutation.

**Keyboard and accessibility.** Each kind keeps its child's contract: Space toggles a switch, Space or Return opens a menu or pop-up, and the text menu takes normal typing. A language menu opens on its checked value, fits whole rows, indicates scrolling and traps focus until a choice or Escape. VoiceOver reads the setting's label, its current value and its hint, and an unavailable reason is read with the control. Voice-eligible settings are read through the same canonical definition, so a custom view never builds its own switch mapping.

**Usage.**

- Use it for every settings row in the Settings page, a settings search result, a shortcut row and a Models field.
- Use `SettingsRow` with `TranscriberSettingAvailability` when the reason belongs in the label column, and pass `showsUnavailableReason: false` so the slots are never drawn twice.
- Use `TranscriberPopUpButton` directly when a finite choice appears outside Settings.
- Never build a per-screen switch or menu binding for a setting already in the definitions.
- Give a choice that cannot run yet a `choiceHint` with its fixing step, so it stays usable. Without one it is drawn disabled, and its second line gives the definition's reason in place of what the choice does.

Swift: `TranscriberSettingControl(controller:id:allowedChoiceIDs:onShortcutCapture:showsUnavailableReason:)` in `setting-control.swift`.

Component page: [Setting control](./components/setting-control/README.md)

#### Model picker header

The pinned line above the model picker results: the model the surface uses now stays visible whichever page or filter the results show. Tier 1, a single static component. It follows the pinned current-value header of a Menu panel picker.

**Anatomy.** Slots in drawing order: the `label` in the metadata ink, such as `Current model`, and the model `name` in `captionMedium` `textPrimary` on one line, with a flexible spacer after it. The row is 28 points high with 16 points of horizontal padding. VoiceOver reads it as one combined element named `<label>, <name>`.

**Variants and sizes.** No variant axis. One size and one row height from `rem(28)`. The component receives both strings from the picker that hosts it, so the copy stays with the chat sections that own the picker.

**States.** Rest only. The header is static and has no hover, focus, pressed or disabled state.

**Keyboard and accessibility.** No key of its own. The row combines its children so VoiceOver reads the label and model name in one stop above the list, and the name never truncates the label.

**Usage.**

- Use it in the `header` slot of `TranscriberMenuTrigger` for the chat model picker, above the grouped model rows.
- Use `TranscriberActionSection` titles for provider group headings and keep this header for the current model only.
- Do not add a page-local copy of the pinned header, and do not place a menu row in it.

Swift: `TranscriberModelPickerHeader(label:name:)` in `design-system/molecules/model-picker-header.swift`.

Component page: [Model picker header](./components/model-picker-header/README.md)

#### Menu label

The shared inline label of a menu trigger, with an optional trailing chevron. Tier 1, a single component. Follows Untitled UI's Dropdown trigger and React Aria's MenuTrigger label treatment.

**Anatomy.** One content slot, the trigger text, followed by an optional caret glyph. The modifier sets a one-line medium label of 12 points, 13 at large. The inline variant keeps a minimum height of 22 or 28 points. The chip variant adds 10 points of side padding, a white value, a 12 point caret 6 points after it and the `chip` face of `transcriberTriggerChrome`, 28 points high unless the caller passes compact.

**Variants and sizes.** Two axes: `variant`, with `chip` and `inline`, and `size`, which takes a `TranscriberControlSize`: `compact`, `regular` or `large`, with 12, 12 and 13 point text. `showsChevron` hides the caret for a value that opens a picker elsewhere.

**States.** The inline variant adds no state of its own, the trigger's button style carries them. The chip variant takes hover, open, focus and disabled ink from the chip face.

**Keyboard and accessibility.** No widget pattern. The enclosing trigger owns the button role, the accessibility label, the hint that it opens a menu and the Space, Return and Down keys. The chevron is hidden from VoiceOver.

**Usage.**

- Use `.transcriberMenuLabel` on every menu trigger label in the main window instead of styling the text and caret per site.
- Use `TranscriberMenuButton` when the label is the fixed text title and `TranscriberMenuTrigger` when the label shows a current value.
- No native SwiftUI `Menu` is used for a dropdown.

Swift: `TranscriberMenuLabel(variant:size:showsChevron:)` and `.transcriberMenuLabel(...)` in `design-system/molecules/menu-label.swift`.

Component page: [Menu label](./components/menu-label/README.md)

#### Menu trigger

The Menu panel's generic pull-down trigger: any label that opens the List or List with field variant below itself, with the current value as its label. Tier 2, a behaviour model and a Root with named slots. Follows [Untitled UI's Dropdowns](https://www.untitledui.com/react/components/dropdowns) for the trigger and its chevron and [React Aria's Menu](https://react-spectrum.adobe.com/react-aria/Menu.html) for the menu button keyboard and accessibility contract.

**Anatomy.** Slots: the `label`, any view the caller supplies such as a value chip, an icon button, a field label or a scope chip, an optional `indicator` (`caretDown` in `textTertiary`) when the label has no glyph of its own, an optional `header` above the panel list such as the model picker's pinned current model, the optional `selected row` highlighted when the panel opens, and optional `footer actions` of clickable buttons fixed in the panel footer. The trigger passes the same `TranscriberActionSection` rows, width, footer, notice, placeholder and empty message to the shared `TranscriberMenuPanelHost`.

**Variants and sizes.** No visual axis. The trigger picks the `list` variant when it carries no field and the `listWithField` variant when it carries a placeholder, footer or tip. A caller may pass a wider width in unzoomed points, `footerActions` for the fixed clickable footer, `selectedID` for the row highlighted on open, and `header` for content above the list. The label keeps its own chip, field or button styling, with an optional Skilled Transcriber button kind applied through the modifier.

**States.** The trigger keeps its label's own rest, hover, pressed, focused and disabled states. Every open trigger reads as pressed and has a `borderStrong` edge. While its panel is open, the panel draws over the anchor and the surface keeps its trigger drawn. Disabled follows the label's own disabled drawing. The opened rows carry the Menu panel states.

**Keyboard and accessibility.** Maps to the WAI-ARIA menu button. A click, Return, Space or Down opens the List variant below the trigger, left edges aligned with a 4 point gap and the trigger width as the floor, flipping above when there is no room. Inside, the panel owns arrows, type-to-select, Return and Escape. VoiceOver reads the trigger's title as a button with the hint Opens a menu. The opened panel is a real accessibility menu through `TranscriberMenuPanelAccessibilityView`.

**Usage.**

- Use it for a value chip, an icon dropdown trigger, a settings row field or a skills popover trigger.
- Use `TranscriberMenuButton` for the plain text pull-down label.
- Use `TranscriberPopUpButton` when the closed control must show a current choice and open its list over the trigger.
- Never use a native SwiftUI `Menu`, `Picker`, `NSPopUpButton` or `.popover` for a choice list.

Swift: `TranscriberMenuTrigger(itemID:title:sections:keepsSectionTitles:placeholder:footer:footerActions:width:notice:selectedID:header:queryLabel:emptyMessage:help:variant:onOpen:onClose:kind:label:)` and the `transcriberMenuButton(...)` modifier in `item-context-menu.swift`, over the models `TranscriberMenuPanelModel` and `TranscriberMenuPanelLayout`.

Component page: [Menu trigger](./components/menu-trigger/README.md)

#### Meeting model control

The small control that names the transcription models of a meeting and opens the one list that changes them. Tier 2, a Menu trigger with a chip label over the action panel. Follows [Untitled UI Select](https://www.untitledui.com/react/components/select).

**Anatomy.** A chip with a hairline border, 28 points high in a header row and 22 in a dense bar or card: a waveform glyph, or a cloud glyph once either model sends audio, the model names in the caption size and a 12 point caret. The list it opens has a search field, a section title that says which meeting it changes, a **Live text** row and a **Final transcript** row, each with the current model on the right and a second page with every model. Under them sit **Make this the default** and **Use the default** when they would change something.

**Variants and sizes.** `size` is `full` for a wide row, which names both models and drops to the final one where they do not fit, `compact` for a card, which always names one model, or `fitting` for a crowded row. That last one drops the prefix, then cuts the name, and keeps only the glyph where not even 48 points of the name fit. The tooltip names both models in every size. `prefix` puts a word such as Default or Next before the name. The panel is 400 points wide. A crowded chip cuts a long name between words.

**States.** Rest, hover, focused, open and disabled come from the menu trigger. A disabled chip draws its name in the tertiary ink. On a model row, the current model carries the radio mark, a hosted model carries the **Sends audio** badge, or a line with the same words in the narrower Re-transcribe panel, a model that cannot run names the reason and the one fixing action, Download or Connect, and a running download shows its percentage. The first hosted choice opens a page that asks before any audio is sent.

**Keyboard and accessibility.** The menu button pattern of the menu trigger: Return, Space or Down opens the list, typing filters it, Right opens a model page on its current model, and Left or Escape goes back one level or closes. VoiceOver reads both models with their use, such as "Live text: Off. Final transcript: Parakeet Unified". The badge and the reason are words, so nothing rests on a colour.

**Usage.**

- Use `MeetingModelControl` wherever a meeting is started, planned or recorded. Build its sections with `MeetingModelMenu`, so every place shows the same list.
- Say beside the control when a change takes effect, or that audio leaves the Mac.
- Use the Settings rows for the default alone. They write the same setting.
- Use `label` of the model for its name in every list, control and note, so a sentence never names a model the list does not show.
- Never hide a model that cannot run. Keep it with its fixing action.

Swift: `MeetingModelControl(itemID:final:live:sections:size:prefix:onClose:)` in `design-system/organisms/meeting-model-control.swift`.

Component page: [Meeting model control](./components/meeting-model-control/README.md)

#### Context menu

The right-click menu of a row, region or item, drawn on the Menu panel's Context variant from the shared action rows. Tier 2, a behaviour model and a Root with named slots. Follows [Untitled UI's Dropdowns](https://www.untitledui.com/react/components/dropdowns) for the grouped rows, separators, leading glyph and trailing shortcut, [Base UI's Context Menu](https://base-ui.com/react/components/context-menu) for the menu anatomy anchored at the pointer and [Radix Primitives' Context Menu](https://www.radix-ui.com/primitives/docs/components/context-menu) for the Trigger, Content and Item part names.

**Anatomy.** Slots: the `region` that receives the secondary click (a `TranscriberSecondaryClickRegion`) and the `panel` that opens at the pointer, with the `region`, `dismiss` and `window` parts (`TranscriberSecondaryClickRegion`, `TranscriberContextMenuDismissObserver`, `TranscriberHostWindowReader`) around it. The panel renders the shared Menu panel sections and rows, including marks, icons, shortcuts, destructive roles and drill-in pages.

**Variants and sizes.** One context variant, 330 points wide and up to 440 for a long name, at actual size for an item of a floating surface (`staysActualSize`), drawn in the floating Menu panel window so it crosses window edges as a native menu does. Group kinds are plain, radio and checkbox, and a row takes a mark, an icon, a value, a key cap or a chevron. One panel size, because density carries the hierarchy.

**States.** Closed draws nothing. Open shows the panel anchored at the pointer, or at the focused row when opened by keyboard, with the highlighted row on the selection plate and the pointer and keyboard sharing that highlight. An anchored choice menu seeds that highlight from `TranscriberActionPanelLogic.checkedID(in:)` before the first enabled row, so a menu opened on a checked value starts on that row. Disabled rows draw in `textTertiary` and are skipped. A leaf row closes the panel, Escape and a click outside close it, and the panel closes when its host window moves, resizes or starts a sheet.

**Keyboard and accessibility.** Maps to the WAI-ARIA menu pattern opened by secondary click, Control-click, Shift-F10 or the context-menu key, or by the page's own shortcut. When opened by keyboard it anchors at the focused item and returns focus there on close. VoiceOver sees the same real accessibility menu as the Menu panel, with menu item roles, marks, shortcuts and submenu children. A selectable text area keeps the system text menu on purpose. The key a row shows runs that row, Delete too, until a filter is typed.

**Usage.**

- Use it for a row's right-click actions, such as a dictionary word or a meeting, and for a region's actions.
- Use `TranscriberMenuTrigger` or `TranscriberMenuButton` for a visible trigger button.
- Use `NSAlert` or a sheet for a destructive confirmation that needs a full sentence.

Swift: `transcriberItemContextMenu(itemID:title:sections:onSelect:onClose:)` in `item-context-menu.swift`, with the models `TranscriberContextMenuCoordinator`, `TranscriberContextMenuLayout` and `TranscriberMenuPanelModel`.

Component page: [Context menu](./components/context-menu/README.md)

#### Editable table

A Finder-style table whose fields show and change in place, such as the Dictionary and the People directory. Tier 2, a behaviour model and a data-driven Root with named slots. Follows [Untitled UI's Table](https://www.untitledui.com/react/components/tables) for the header, row and cell structure and the sortable head, [React Aria's Table](https://react-spectrum.adobe.com/react-aria/Table.html) for the grid keyboard, sorting and column context, and [Ark UI's Editable](https://ark-ui.com/react/docs/components/editable) for the inline field and its submit and cancel flow.

**Anatomy.** Slots in drawing order: the `header` (a `TranscriberTableHeader` of sortable column labels with the direction arrow on the active column), the `sort chip` (`TranscriberTableSortChip`) that names the order for the keyboard, the `row`, the `cell` (`TranscriberInlineTextCell`), the `meter` (`TranscriberInlineMeter`), the `group header` (`TranscriberTableGroupHeader`), the `disclosure` (`TranscriberTableDisclosure`) and the `child row` (`TranscriberTableChildRow`). The Root, `TranscriberEditableTable`, lays the shared header over the rows a page supplies. Rows are 36 points with an 8 point inset and 8 point gaps on the selection plate at corner 7.

**Variants and sizes.** Two axes. `cellState` has `rest`, `hover`, `focus` and `open`, and `childRowStyle` has `item` and `showMore`. A cell draws plain text at rest, a 1 point `listBorder` hairline on a hovered row and the raised field well with the `borderStrong` edge and `cornerMedium` while focused. A cell whose panel is open wears the pressed fill with the `borderStrong` edge. Every state has the same 8 point inner inset. Widths are content-aware: the layout measures each column's header and widest cell at the current zoom, gives number and date columns their measured width, shares the rest among the text columns in proportion to their measured need, truncates only when total need exceeds the room and then takes width from the column furthest over its fair share. A column with `alignsTrailing` right-aligns its header and cells, as a count column does. `minWidth` is a readability floor and `dropOrder` gives way first in a narrow window at the same unzoomed width at every zoom. Reference: [MDN's CSS table layout](https://developer.mozilla.org/en-US/docs/Web/CSS/CSS_table/Table_layout) and Apple's [NSTableView](https://developer.apple.com/documentation/appkit/nstableview).

**States.** Rows take rest, hovered, selected and marked states. Cells take the four cell states: rest, hover, focus and open, a read-only value stays plain text with no hover hairline, and a value another app owns carries a lock glyph. A sorted header reads `textSecondary` with its arrow, and a group that needs action takes `warningText` with a dot so the state never rests on a hue alone.

**Keyboard and accessibility.** Maps to the WAI-ARIA grid and sortable column header patterns. With no cell focused, the arrows move rows and Return focuses the selected row's first cell. Tab and Shift-Tab walk the editable cells and then the next row, Return saves a cell, Escape reverts typed text and a second Escape leaves the cell, and an input method keeps its candidate keys. A header click sorts and a second click reverses, with `aria-sort` semantics through the header's accessibility value and an announcement of the new order. Every cell names its column and row to VoiceOver, and each row reads its full summary. Group headers carry the heading trait with their count.

**Usage.**

- Use it when every field of an item should show and change where it sits, as the Dictionary and People do.
- Use `TranscriberListRow` for a read-only list or a navigation list.
- Use the shared cell, header, sort chip, meter, group header, disclosure and child row parts rather than drawing page-local copies.

Swift: `TranscriberEditableTable(columns:layout:rows:...)` with the parts above in `design-system/organisms/editable-table.swift`, the behaviour models `TranscriberInlineEdit`, `TranscriberInlineTableFocus`, `TranscriberInlineTableLayout`, `TranscriberTableMeasurement` and `TranscriberTableSortMemory` in `inline-table-layout.swift`.

Component page: [Editable table](./components/editable-table/README.md)

#### Text area

The well of a multi-line field and of read-only text shown in its place, such as a template's instructions in the editor and in a starter's read-only detail, and the text sent to the model. Tier 1, a view modifier. Follows [Untitled UI's Textareas](https://www.untitledui.com/react/components/textareas) for the label, hint and well states and [React Aria's TextField](https://react-spectrum.adobe.com/react-aria/TextField.html) for keeping the native editor and its typing, undo, dictation and input method behaviour.

**Anatomy.** No content slots of its own. It wraps the content in the raised surface at `cornerMedium` with the boxed `TranscriberFieldStyle` edge, the same edge as a one-line field: `borderStrong` at rest, the accent focus ring while focused and the `destructiveText` edge when invalid. The native text view stays mounted inside the well.

**Variants and sizes.** One size, filling the width its column offers. The three edge states are the rest edge, the focus ring and the invalid edge. The content decides the height, from a small preview box to a tall editor.

**States.** Rest, focused and invalid, each drawn only through the shared field edge. A read-only starter text keeps the editor's well and type so a duplicated draft reads as the same kind of box. The writer never mutates the wrapped content.

**Keyboard and accessibility.** The native editor owns typing, selection, undo, dictation and input method composition. The page labels the editor and its hint. A read-only text keeps its text in reading order for VoiceOver and relies on the section heading above it rather than replacing its text with a label.

**Usage.**

- Use it around a multi-line editor, its preview and read-only template copy.
- Use `transcriberField(_:value:isFocused:...)` for a one-line field.
- Use `TranscriberFormSectionHeader` for the label and help above the well.

Swift: `TranscriberTextAreaChrome` applied with `.transcriberTextArea(isFocused:isInvalid:)` in `form-parts.swift`.

Component page: [Text area](./components/text-area/README.md)

#### Panel button

The trigger button that opens a Menu panel from a chip, a filter or a bar action, without the visual chrome of a plain label. Tier 1, a single configurable component with a label slot. Follows [Untitled UI's Dropdowns](https://www.untitledui.com/react/components/dropdowns) for the trigger anatomy and [React Aria's MenuTrigger](https://react-spectrum.adobe.com/react-aria/Menu.html) for opening the menu on click, Return or Space and announcing that it opens a menu.

**Anatomy.** One slot, the `label`. The label keeps its own look, such as a scope chip, a sort chip or a quiet bar action, and the button adds the hit region, the accessibility label and the Opens a menu hint. The panel opens anchored below the button with the shared Menu panel presentation.

**Variants and sizes.** One axis, `kind`, with the eight `TranscriberButtonStyle.Kind` values. Nil keeps the label's own chrome, such as a chip, and a bar action passes `.quiet` so it hovers and presses like the plain buttons beside it. The size follows the label and the shared control height.

**States.** Rest, hover, pressed, focused, open and disabled come from the wrapped label and button style. While the panel is open the panel draws over the anchor. Disabled follows the label's own disabled drawing.

**Keyboard and accessibility.** Maps to the WAI-ARIA menu button through React Aria's MenuTrigger contract. A click, Return or Space opens the Menu panel, and the panel owns its arrows, type-to-select, Return and Escape. VoiceOver reads the title as a button with the hint Opens a menu. The chip or bar label keeps its own text and is not hidden.

**Usage.**

- Use it for a filter chip, sort chip or bar action that opens the Menu panel.
- Use `TranscriberMenuButton` for a plain text pull-down with a chevron and `TranscriberPopUpButton` for a closed choice control.
- Render a scope chip inside it rather than using a bare chip label as a click target.

Swift: `TranscriberPanelButton(title:sections:kind:label:)` in `item-context-menu.swift`.

Component page: [Panel button](./components/panel-button/README.md)

#### Side panel

The side panel of the chat window: a titled panel at the trailing edge with a close button, a scrolling form body and a footer action bar, docked beside a wide conversation or overlaid on a narrow one. Tier 1, a single container component with content and footer slots. Follows [Untitled UI's Drawers](https://www.untitledui.com/react/components/drawers) for the heading, close control, scrollable content and action footer, and [Radix Primitives' Dialog](https://www.radix-ui.com/primitives/docs/components/dialog) and [React Aria's Dialog](https://react-spectrum.adobe.com/react-aria/Dialog.html) for the accessible title, named close button and Escape behaviour.

**Anatomy.** Slots in drawing order: the `title` in the header with the heading trait, an optional `badge` such as the chat inspector's This chat badge, an optional `key cap` such as Esc, the `close` button with its own accessibility label and Escape hint, the scrolling `content` body padded by the spacing steps, and the fixed `footer` bar. The host sets the width, which the chat inspector takes from the `sidePanel` length, 284 to 344 points at 30 percent of the surface. The header and footer bars are 44 points at 100 percent zoom, measured in unzoomed points. Docked it paints `backgroundBase` with a hairline leading edge. Overlaid it paints `backgroundRaised` with a leading shadow over the light `chatScrim` the host draws across the reading area.

**Variants and sizes.** One form, as wide as the host offers and full height. The `docks` flag selects the docked base surface or the overlaid raised surface with shadow. There is no variant axis. The chat window docks the inspector only when a 268 point history column, a 420 point minimum reading column and a 300 point panel fit together, at 988 points and wider, and both side columns then draw their fluid widths (the Docked board at 1040 points is the reference). Below that width and in the floating panel it overlays and history hides temporarily so the conversation keeps 420 points. The header badge names the live scope This chat and the footer action names the future audience Use for new chats.

**States.** Rest, open in its docked or overlaid placement, and closed by the host. The header and footer remain fixed while the body scrolls. It never takes a disabled state. Focus returns to the control that opened it, the Settings trigger, on close and restores the sidebar and reading position.

**Keyboard and accessibility.** The panel is one contained accessibility region labelled by its title, the title is a heading and the close button is named. Escape ordering belongs to the host so a nested search or menu dismisses before the panel closes. Tab stays inside the overlay while it is open and docked panes keep independent navigation, the outside click dismisses through the scrim, and focus returns to the Settings trigger.

**Usage.**

- Use it for the chat settings inspector and any later trailing settings panel.
- Use a sheet for a scoped modal task.
- Use `TranscriberFormSectionHeader` inside the body for each setting block.

Swift: `TranscriberSidePanel(title:closeLabel:docks:onClose:content:footer:)` in `side-panel.swift`.

Component page: [Side panel](./components/side-panel/README.md)

#### Bar chart

The shared vertical bar chart for a measure over time. Tier 2, a behaviour model and a Root with named slots. Follows [Untitled UI's Bar charts](https://www.untitledui.com/react/components/charts) for the plot, axis labels and value rhythm and bklit's chart chrome and motion for the dashed grid, crosshair, reveal stagger and range morph.

**Anatomy.** Slots: the points, the plot height, the dashed horizontal grid with y-axis labels, the bars, the active crosshair, series dot, date pill and tooltip, the x-axis ticks and the empty sentence. Each bar fills with a gradient from its colour to `barGradientFloor` at the base. Zero days draw a 2 point baseline and the grid uses `chartGrid`. The date pill sits on the axis row, and the pill and the tooltip slide inside the plot by their own width, so neither covers the footer or is cut at an edge. A tick label the pill touches fades out whole, so no half date shows beside it.

**Variants and sizes.** Axis `ramp`: `heat` and `cool`. Heat climbs `chartSequential2` deep teal, `chartSequential3` teal, `chartSequential4` green and `chartSequential5` lime. A point that carries a `level` draws that step, so Daily activity uses the calendar's own word bands, and a point without one takes the step from its share of the peak. Cool climbs `chartCategory1` blue to `chartCategory5` violet by share of the peak and marks a measure of its own, such as meetings per day. The Root takes points, a plot height (`TranscriberChartMetrics.plotHeight` regular, `plotHeightNarrow` compact), interval count, unit name and empty message. All motion values come from `TranscriberChartMotion`.

**States.** Rest, hover or keyboard focus on one bar, a pinned bar, first-load reveal, data or range morph, empty range and Reduce Motion. The bar the pointer or the arrow keys reached last is active, then the pinned one. An active bar dims the others to 0.3 and draws the crosshair, dot, date pill and tooltip, which fades in over `tooltipFadeIn` and out over `tooltipFadeOut`. A pinned bar's tooltip says Pinned and stays until a second press, Escape or a new period. Reduce Motion snaps bars, skips springs and morphs and turns the reveal off.

**Keyboard and accessibility.** The plot is one focusable adjustable element: the left and right arrows move the active bar on from the last one reached, Return or Space pins it, and Escape clears the pin. The value names the active bar's date, value and unit or the total. Meaning never rests on hue alone, because every value has its tooltip, its height and the axis labels.

**Usage.**

- Use it for Daily activity on Insights and any later time series of one measure.
- Use `TranscriberCalendarHeatmap` for a calendar of daily counts and `TranscriberStatStrip` for rows of totals.
- Keep aggregation, domain, tick and colour rules in `TranscriberBarChartLogic` and the active position in `TranscriberChartCursor`.

Swift: `TranscriberBarChart(points:plotHeight:intervals:accessibilityLabel:emptyMessage:unitName:restingIndex:ramp:pinned:)` in `bar-chart.swift`.

Component page: [Bar chart](./components/bar-chart/README.md)

#### Calendar heatmap

A numbered calendar of daily counts. Tier 2, a behaviour model and a Root with named slots. Follows [Untitled UI's Calendar](https://www.untitledui.com/react/components/calendars) for the weekday grid and numbered cells and bklit's heatmap for the sweep, sequential scale and dimming.

**Anatomy.** Slots: numbered day cells, Monday to Sunday weekday labels, the month pager for long ranges, the in-surface tooltip and the `TranscriberCalendarHeatmapLegend` key. Cells draw the five steps of the heat ramp, `chartSequential1` graphite for an empty day, then deep teal, teal, green and lime, and today takes the `textPrimary` outline. Day numbers use `textPrimary` on the deep teal step and `backgroundBase` on the brighter steps.

**Variants and sizes.** Axis `size`: `regular` (298 point grid, 24 point cells) and `compact` (266 point grid, 20 point cells). Corners and gaps are 4 points. The default copy names dictation words, and `unitName`, `singularUnitName` and `accessibilityLabel` let another count reuse the same calendar.

**States.** Rest, hover and keyboard focus on a day, today, neighbours whose fill dims to 0.3 while their numbers stay readable, the column sweep and Reduce Motion. Reduce Motion places the cells at once.

**Keyboard and accessibility.** The grid is one focusable element where the arrows move the focused day by a day or a week, and each cell reads its date and count in words.

**Usage.**

- Use it for Dictation streaks on Insights and any later calendar of daily counts.
- Use `TranscriberBarChart` for a bar series and `TranscriberStatStrip` for streak figures.
- Keep week rows, paging, levels and streaks in `TranscriberCalendarHeatmapLogic`.

Swift: `TranscriberCalendarHeatmap(days:now:calendar:size:showsLegend:width:restingDate:accessibilityLabel:unitName:singularUnitName:)` in `calendar-heatmap.swift`.

Component page: [Calendar heatmap](./components/calendar-heatmap/README.md)

#### Sparkline

A small trend curve beside a figure. Tier 2, a behaviour model and a Root with named slots. Follows [Untitled UI's Line and bar charts](https://www.untitledui.com/react/components/charts) for the metric card sparkline and bklit's sparkline for the draw-on reveal, rounded line, area fade and hover dot.

**Anatomy.** Slots: the points, the line, the area fill, the hover crosshair, the hover dot and the tooltip. The line is the smoothed trend: each sample averaged with its neighbours, wider for a longer period, and joined by a curve that never rises above or dips below its samples. A week draws its own days. The line keeps `sparklineFloor` of the height free under its lowest point, so the area always shows. It draws in one categorical chart colour such as `chartCategory2`, the area fades from that colour at `sparklineFillOpacity` to clear, the crosshair uses `chartCrosshair` and the tooltip sits on `backgroundBase` with a `surfaceBorder` edge.

**Variants and sizes.** No variant axis. The height is `sparklineHeight` and the width is `sparklineWidth` unless the caller passes one, as a stat strip does to give all its cells the same width. The colour is the caller's categorical chart role.

**States.** Rest, the draw-on reveal over `sparklineDraw`, hover on a sample and Reduce Motion. Hovering pins the dot on the nearest sample and shows that day's own date and value in the tooltip. Where the line is smoothed, a second line names the window and its value, such as "7-day trend 1,540". The tooltip slides inside the card that names itself `TranscriberChartTooltip.bounds`. Leaving fades the tooltip. Reduce Motion shows the line at once and skips the spring.

**Keyboard and accessibility.** None, static content inside its stat cell. VoiceOver reads the trend label and the last sample's date and value. The figure beside it carries the number, so meaning never rests on the line alone.

**Usage.**

- Use it inside `TranscriberStatStrip` cells for a period trend under a total.
- Use `TranscriberBarChart` when the values themselves need axes and a tooltip per bar.
- A period with no activity passes no points, and the cell draws no line.

Swift: `TranscriberSparkline(points:color:accessibilityLabel:restingIndex:width:)` in `sparkline.swift`.

Component page: [Sparkline](./components/sparkline/README.md)

#### Donut chart

A donut of shares with its legend. Tier 2, a behaviour model and a Root with named slots. Follows [Untitled UI's Pie charts](https://www.untitledui.com/react/components/charts) for the ring, centre figure and legend rows and bklit's pie chart for the clockwise sweep, tick ring and hover growth.

**Anatomy.** Slots: the tick ring, the slices, the centre figure and caption, and the legend rows with dot, label, count and share. An optional footer stands under the ring and ends on the bottom of the legend's last row, or follows the legend when stacked. Slices draw the categorical roles `chartCategory1` to `chartCategory6` in breakdown order, with `chartCategoryRest` for the folded remainder. The tick ring uses `chartGrid`.

**Variants and sizes.** No variant axis. The `narrow` flag swaps the `donutSize` ring for the `donutSizeNarrow` ring in a narrow window. The ring is `donutThickness` wide with a `donutSliceGap` between slices.

**States.** Rest, the sweep reveal over `pieTick`, hover on a slice or its legend row and Reduce Motion. Hovering grows that slice by `donutHoverGrowth`, dims every other slice and every other legend row to `dimmedOpacity` and names the slice and its count in the centre. Reduce Motion shows the slices at once and skips the growth.

**Keyboard and accessibility.** The ring is one element that reads its caption and every slice with its count. Each legend row reads its label, count and share in words, so no slice relies on its hue.

**Usage.**

- Use it for Meetings by type on Insights and any later breakdown of five or six shares.
- Use the list row meters for a ranked breakdown with many rows, such as Dictations by app.
- Keep angles, hit testing, shares and dimming in `TranscriberDonutLogic`.

Swift: `TranscriberDonutChart(slices:caption:narrow:stacked:restingHighlight:footer:)` in `donut-chart.swift`.

Component page: [Donut chart](./components/donut-chart/README.md)

#### Achievement badge

The round badge of one achievement track. Tier 1, a single component. Follows [Untitled UI's Progress circles](https://www.untitledui.com/react/components/progress-indicators) for the ring and its Featured icons for the glyph on a tinted disc.

**Anatomy.** Slots: the disc, the track glyph and the ring. An unlocked badge draws its glyph and ring in its track's categorical chart colour over a disc of the same colour at `opacityLight`. The ring fills by the share of the way to the next tier over a `listBorder` track. A locked badge draws a padlock and its ring in `textTertiary`.

**Variants and sizes.** One axis, `large`: false draws `badgeSize` in a gallery tile and true draws `badgeSizeLarge` with a larger glyph on a card.

**States.** Locked, unlocked with a tier under way, and complete with a full ring. It never takes hover, focus or selection. The tile or card around it does.

**Keyboard and accessibility.** None, decorative content hidden from VoiceOver. The title, count and date beside it carry the meaning, so nothing rests on the hue.

**Usage.**

- Use it inside `AchievementGallery` tiles and on `AchievementCard`.
- Use `TranscriberIcon` for a plain glyph that carries no progress.

Swift: `AchievementBadge(badge:large:)` in `achievement-card.swift`.

Component page: [Achievement badge](./components/achievement-badge/README.md)

#### Achievement card

The card that celebrates a newly reached tier and shows one achievement in detail. Tier 1, a single component. Follows [Untitled UI's Modals](https://www.untitledui.com/react/components/modals) for the featured icon, centred title and two-button footer.

**Anatomy.** Slots in drawing order: the large badge, the eyebrow, the title, the line with the unlock date and next tier, the progress bar, the tier steps, the support asks and the two buttons. The card draws on the raised surface with the badge's own colour in the bar and the reached steps.

**Variants and sizes.** One axis, `celebration`. True says Achievement unlocked, adds the thank-you line and pairs Later with View in Insights. False shows the tier label and unlock date and pairs Close with Share image. One size, `achievementCardWidth` in `TranscriberChartMetrics`.

**States.** Rest, and Share image disabled with its reason when the period has nothing to draw. A support ask the user already answered is left out. The card never takes hover or selection.

**Keyboard and accessibility.** Return runs the primary button and Escape the other one. VoiceOver reads the title, the date, the next tier and the count, then each button. The badge and tier steps are decorative.

**Usage.**

- Use it as a sheet for one celebration per launch and for a tile's detail on Insights.
- Pass `primaryUnavailable` with a sentence rather than hiding Share image.
- Use `TranscriberNotice` for news that needs no answer.

Swift: `AchievementCard(badge:supportActions:onSupport:onDismiss:onPrimary:celebration:primaryUnavailable:)` in `achievement-card.swift`.

Component page: [Achievement card](./components/achievement-card/README.md)

#### Achievement gallery

The Achievements section of Insights: one tile per track with its badge, title and unlock date or progress. Tier 1, a single component. Follows [Untitled UI's metric cards](https://www.untitledui.com/react/components/metric-card) for the icon, title and supporting line in an even grid.

**Anatomy.** Slots: the section title, the unlocked count and the tiles. A tile holds an `AchievementBadge`, the tier title and, below it, the unlock date for an unlocked track or a progress bar with its count for a locked one. The section draws on an inset `TranscriberCard` and each tile on `backgroundRaised` with a `surfaceBorder` hairline at `cornerMedium`.

**Variants and sizes.** One axis, `narrow`, which takes the narrow card padding. The columns follow the width: four with whole titles and `achievementTileMinWidth` as the least, else two, else one. Two and one columns wrap the title and the second line to two lines each, and two across ask for `tileTwoUpMinWidth` (144 points) as the least.

**States.** Each tile is a quiet button with rest, hover, pressed and focused drawing. The section itself has no state. A first load shows no gallery until a library exists.

**Keyboard and accessibility.** Tab reaches each tile and Space or Return opens its card. VoiceOver reads the title with the unlock date or the progress, then says that it opens the details.

**Usage.**

- Use it once, on Insights.
- Use `TranscriberStatStrip` for plain totals that have no tiers.

Swift: `AchievementGallery(badges:narrow:onSelect:)` in `achievement-card.swift`.

Component page: [Achievement gallery](./components/achievement-gallery/README.md)

#### Stat strip

One raised card of totals: four equal cells or one inline row under a span name. Tier 1, a single component. Follows [Untitled UI's metric cards](https://www.untitledui.com/react/components/metric-card) for the label, value, caption and trend rhythm.

**Anatomy.** Slots: the items with an optional leading glyph, label, value, caption and trend, plus a title and glyph for the inline layout. A trend draws a `TranscriberSparkline` at the trailing edge in its item's `trendColor` and takes the place of the glyph. The card uses `backgroundRaised` with a `surfaceBorder` hairline at `cornerMedium` and a `listBorder` divider between cells.

**Variants and sizes.** Axes: `size` (`regular`, `compact`) and `layout` (`cells`, `inline`). Both sizes draw a 116 point card with one 20 point inset, `title1` values, `calloutMedium` labels and `captionMedium` captions, and `compact` arranges them for a narrow page. Compact cells with trends take two rows of two, so a narrow window keeps every line. All trends in a strip share one width, `sparklineWidth` or `sparklineWidthNarrow`, the widest the tightest cell has room for, where no trend fits beside a whole figure the label takes its own line and the narrow trend stands beside the value only, and a strip too narrow even for that drops the trends together before a label is cut, then takes fewer columns, down to one. Every cell keeps the card inset on both sides.

**States.** Rest, and a trend's hover with its tooltip, which stays inside the card. Values roll with `contentTransition(.numericText())` when the period changes.

**Keyboard and accessibility.** Static content. Each cell reads its label, value and caption in order and the inline row combines.

**Usage.**

- Use it for the period totals and the lifetime All time row on Insights.
- Use `TranscriberCard` for a free-form panel and `TranscriberListRow` for a ranked breakdown.
- Pass formatted values, captions and trend points from the page's logic rather than formatting inside the strip.

Swift: `TranscriberStatStrip(items:size:layout:title:titleSymbol:accessibilityLabel:restingTrend:)` in `stat-strip.swift`.

Component page: [Stat strip](./components/stat-strip/README.md)

#### Time link

The one source-time control of the meeting page. Tier 1, a single atom. Follows the [Untitled UI button reference](https://www.untitledui.com/react/components/buttons) named in the approved design notes.

**Anatomy.** A time string, a leading play glyph and a pill surface. `TranscriberTimeLinkLogic` builds the spoken label and tooltip.

**Variants and sizes.** One size. `verb` picks play or seek. `showsGlyph` hides the glyph. `isActive` marks the playing turn time.

**States.** Rest, hover, focused and active. A time without an action draws as plain time. Keyboard navigation draws the shared focus ring and a mouse click leaves none.

**Keyboard and accessibility.** A Button with Return and Space activation and a label that names the time and verb. The glyph is decorative.

**Usage.**

- Use `TranscriberTimeLink` for every source time on the meeting page.
- Pass no action when a transcript line has no saved recording.
- Never add a private time button.

Swift: `TranscriberTimeLink` and `TranscriberTimeLinkLogic` in `design-system/atoms/time-link.swift`.

#### Decision row

A numbered decision in the meeting notes reading surface. Tier 1, a single molecule. Follows [Untitled UI list item patterns](https://www.untitledui.com/react/components/list-items) and the React Aria list keyboard rules.

**Anatomy.** A tertiary ordinal index, the decision text and an optional trailing `TranscriberTimeLink`. A hairline closes the row.

**Variants and sizes.** One size at a 42 point minimum height. `time` is optional and `highlightTerms` draws shared search highlights.

**States.** Rest with the time link carrying hover, focus and active. A cited block keeps its own surface. Activation seeks the source turn.

**Keyboard and accessibility.** The time link is the only focus stop and announces its Seek label. Text stays selectable.

**Usage.**

- Use `TranscriberDecisionRow` for every item under the Decisions heading.
- Route `onSeek` to the transcript source turn.
- Never number decisions with a private row.

Swift: `TranscriberDecisionRow` in `design-system/molecules/decision-row.swift`.

#### Action item row

One action item in the meeting notes reading surface. Tier 1, a single molecule. Follows [Untitled UI checkbox patterns](https://www.untitledui.com/react/components/checkboxes) and tag patterns.

**Anatomy.** A checkbox button on the row's left edge, drawn by the notes editor's tick (`NotesTickFace`), the task text starting 28 points in, a fixed 120 point owner column holding an 18 point avatar chip and an 11 point medium name, and a fixed 90 point due column. A list hairline closes the row. `TranscriberActionItemRowLogic` resolves the due label and ink, so a completed reading row drops its due label and only its tick is green. The editable block keeps its due label in the `textTertiary` grey ink.

**Variants and sizes.** Two layouts at a 40 point minimum height. `.columns` is the default. `.stacked` serves a narrow column: the text takes the full width beside the checkbox, which stands between the lines when the text takes exactly two and on the first line otherwise, and owner and date sit on a second line at 4 points, drawn only when they have a value. A finished stacked row shows no `Done` word and keeps it in the accessibility label. The editable block ignores the layout. `isDone` picks the checked success glyph, secondary struck text and the `Done` label. `owner` and `due` are optional, so an item without metadata keeps its text aligned in the same columns. `highlightTerms` draws shared search highlight runs in the task text.

**States.** Rest, hover, pressed, focused and completed. A completed row uses success ink, secondary struck text and the Done label. A row without an action is static.

**Keyboard and accessibility.** The checkbox is a Button labelled Mark as done or Mark as not done. VoiceOver reads the task text, owner and due values.

**Usage.**

- Use `TranscriberActionItemRow` for every checkbox item under the Action items heading.
- Route `onToggle` to the existing notes checkbox path.
- Never build a private task row.

Swift: `TranscriberActionItemRow` and `TranscriberActionItemRowLogic` in `design-system/molecules/action-item-row.swift`.

#### Transcript turn

One speaker turn of a saved or live transcript. Tier 1, a single molecule. Follows [Untitled UI avatar and list patterns](https://www.untitledui.com/react/components/avatars) and the React Aria list semantics.

**Anatomy.** A time gutter with a time link, a fixed 118 point speaker column and the message text. The live layout stacks the avatar, name and time above an indented message with an optional coral partial ellipsis.

**Variants and sizes.** One size. `layout` picks gutter or live. `highlightTerms` draws shared search highlights. `timeAction` drives the time link.

**States.** Rest, active playing row, cited row and partial live row. The active row uses the raised fill and primary text. A citation keeps its own fill and never imitates a search match.

**Keyboard and accessibility.** The time link is a button with a Play label when the turn can play. VoiceOver reads time, speaker and message in order.

**Usage.**

- Use `TranscriberTranscriptTurn` for saved transcript gutters and live recording panes.
- Pass shared highlight terms from `TranscriberSearchHighlightLogic`.
- Never add a private transcript bubble.

Swift: `TranscriberTranscriptTurn` in `design-system/molecules/transcript-turn.swift`.

#### Recording bar

The live recording state row of the meeting page. Tier 1, a single organism. Follows [Untitled UI button](https://www.untitledui.com/react/components/buttons) and badge patterns.

**Anatomy.** A recording dot, state word, tabular timer, divider, capture mode chip, the wave of what the meeting records and the Mark, Pause and Stop buttons.

**Starting.** `TranscriberStartingBar` stands in the same row until audio is recorded: a small progress indicator, `Starting`, what the start waits for and Cancel. It has no coral, no timer and no waveform, because each of those tells that sound is recorded.

**Variants and sizes.** A 44 point row, 36 points with `isShort` on a short page, with `compact` controls that take clicks over a regular control's height. `isPaused` switches to amber Paused and Resume. `isEnabled` disables the buttons. On two lines the recording bar's wave stands between Pause and Stop while it keeps its floor there, and else on the first line.

**States.** Recording, paused, quiet and refused, with the shared secondary and recording button states. The wave draws dots where the microphone and the call are quiet and bars where someone speaks. Stop keeps the coral fill.

**Keyboard and accessibility.** Native buttons with spoken labels. VoiceOver reads the state, timer, mode and button names. Decorative glyphs are hidden.

**Usage.**

- Use `TranscriberRecordingBar` at the top of the live recording page.
- Use `TranscriberStartingBar` in its place while a meeting starts, and never the recording bar with a zero timer.
- Keep the capture mode switch, mark moment, screen record and discard in the page action panel.
- Never build a private recording row.

Swift: `TranscriberRecordingBar` and `TranscriberRecordingBarLogic` in `design-system/organisms/recording-bar.swift`, `TranscriberStartingBar` in `design-system/molecules/starting-bar.swift`.

#### Context rail

The right rail of a finished meeting page. Tier 2, an organism with slots and the pure `ContextRailModel`. Follows React Aria list and grid semantics and [Untitled UI list rows](https://www.untitledui.com/react/components/list-items).

**Anatomy.** Named slots for the section heading, talk-time label, person row with a 68 by 4 point meter, chapter row and 44 point related meeting row. A hairline separates the rail and 16 point gaps separate sections.

**Variants and sizes.** One rail on the meeting page, the width of a fluid side panel between 284 and 344 points. `ContextRailModel` derives sorted talk time, scaled meters, chapters from `mm:ss Title` markers, the active chapter and up to two related meetings.

**States.** Rest, hover, pressed, focused and active chapter. The active chapter uses the raised fill. Empty sections hide and the talk meter hides with no durations.

**Keyboard and accessibility.** Chapter and related rows are buttons in tab order with spoken names. VoiceOver reads section headings, people with talk time and related meetings.

**Usage.**

- Use `TranscriberContextRail` on the finished meeting page at 760 points and wider.
- Build its model from speaker durations, notes markers and folder siblings read-only.
- Route chapter activation to the transcript and related rows to that meeting.

Swift: `TranscriberContextRail` and `ContextRailModel` in `design-system/organisms/context-rail.swift`.

#### Notes toolbar

The compact formatting bar that floats over a text selection in the always-editable notes document, as ClickUp and Notion draw it. Tier 2, a data-driven Root over `NotesToolbarModel`. Follows [Untitled UI Button Group](https://www.untitledui.com/react/components/button-groups) and [Radix Toolbar](https://www.radix-ui.com/primitives/docs/components/toolbar).

**Anatomy.** A 32 point raised bar sized to its content, with 6 point horizontal padding, an 8 point corner, a hairline border and a soft shadow. `NotesToolbarModel.groups` sets the drawing order: the block type dropdown, Bold, Italic, Underline, Strikethrough, Inline code and Link, Bulleted and Numbered list, the More formatting overflow control, then Ask with its word. Groups are split by 14 point hairlines with 8 point gaps.

**Variants and sizes.** Controls are 24 points high with 4 point horizontal padding and a 6 point corner. More formatting opens the shared action panel with Improve writing, Proofread, Shorten and Make action item, then To-do, Quote, Callout, Divider and Insert timestamp, so every command stays one click away.

**States.** Hidden while no text is selected, so empty notes and a caret alone draw no chrome. Shown just above the selection, or just below it when the editor's top edge leaves no room, and clamped inside the prose column. Its own panels open directly under it. Controls take rest, hover, pressed, focused and selected for active marks and block types.

**Keyboard and accessibility.** Every control is a Button with a spoken label and tooltip. Undo and redo stay on Command-Z and Shift-Command-Z and the Edit menu. The overflow opens the shared action panel with its filter and arrow navigation. Return stays reserved for typing in the document.

**Usage.**

- Use `TranscriberNotesToolbar` as the only formatting bar of every notes block editor, including My notes while recording and processing.
- Never draw a fixed toolbar above the notes, and never show the bar over empty notes.
- Use `NotesToolbarModel` for the groups, the overflow and active marks.

Swift: `TranscriberNotesToolbar` and `NotesToolbarModel` in `design-system/organisms/notes-toolbar.swift`.

#### Selection bubble

In the standard notes block editor (layout == nil), the two-row TranscriberSelectionBubble is drawn above a non-empty selection when the floating bar's column width is at least rem(NotesEditorMetrics.selectionBubbleWidth), 460 unzoomed points. Narrower columns and template layouts (layout != nil) use TranscriberNotesToolbar. Tier 2, a data-driven Root over `SelectionBubbleModel`. Follows [Untitled UI Button Group](https://www.untitledui.com/react/components/button-groups) and [Radix Popover](https://www.radix-ui.com/primitives/docs/components/popover).

**Anatomy.** A 460 point wide raised bubble with a 12 point corner, 1 point border, shadow and 6 by 4 point padding. The first 32 point row holds the block type button with chevron, mark controls for Bold, Italic, Underline, Strikethrough, Inline code and Link, and Ask. A hairline separates the 36 point second row with Improve writing, Proofread, Shorten and Make action item.

**Variants and sizes.** Controls are 28 points high with 7 or 8 point padding and a 6 point corner. `SelectionBubbleModel` carries the block type, active marks, skills and reduce motion flag.

**States.** Rest, hover, pressed, focused, selected marks and pending while a skill is running. The bubble hides on collapse or Escape and never reflows the text underneath.

**Keyboard and accessibility.** Every control is a keyboard-reachable Button with a spoken label. The block type menu opens `TranscriberActionPanel`. Selection marks reflect the selected text. VoiceOver reads the bubble as selection formatting.

**Usage.**

- Use `TranscriberSelectionBubble` for a non-empty text selection in the notes editor.
- Route marks through `NotesBlockInteractions` so each toggle is one undo step.
- Keep the selection plate a separate neutral role and never imitate a search match.

Swift: `TranscriberSelectionBubble` and `SelectionBubbleModel` in `design-system/organisms/selection-bubble.swift`.

#### Block handle

The hover and keyboard-focus strip at the left of a notes block. Tier 1, a single molecule with two controls. Follows [React Aria drag and drop](https://react-spectrum.adobe.com/react-aria/dnd.html).

**Anatomy.** A 46 point strip holding a 28 point `+` Insert block control and a 28 point six-dot grip control, with 0 by 3 point padding and a 6 point corner. The strip sits 49 points left of the 720 point prose column and 6 points below a 40 point row start.

**Variants and sizes.** One size. The strip stays hidden when no block is hovered or focused and stays visible while its panel is open. The grip takes the selected fill while active.

**States.** Hidden, revealed on hover or focus, rest, hover, pressed, focused and active. The grip is a drag source and opens the block action menu on click. It shows an open hand on hover and a closed hand throughout its own drag, then restores the arrow on release or cancellation. The plus keeps the arrow.

**Keyboard and accessibility.** Both controls are Buttons with labels naming the block, such as Insert block and Block actions. The grip is focusable and exposes the same actions as the keyboard Move to and block menu, so no action is drag-only.

**Usage.**

- Use `TranscriberBlockHandle` at the left edge of every editable notes block and grouped task row.
- Route `+` to the slash inserter and the grip to `TranscriberActionPanel` block actions.
- Use `TranscriberGripDots` for the six dots of any other drag grip, such as the one on a sidebar row.
- Use `.dragHandCursor(isDragging:)` from `design-system/atoms/drag-hand-cursor.swift` on dedicated grips and headings, never on a row whose first action is a click.
- Never attach a private hover control to a notes row.

Swift: `TranscriberBlockHandle` and `NotesBlockHandleLogic` in `design-system/molecules/block-handle.swift`.

#### Page actions

The always-visible page action row beside a meeting title or tab line and in a list header. Tier 1, a single molecule. Follows [Untitled UI button groups](https://www.untitledui.com/react/components/button-groups) and the approved Actions board.

**Anatomy.** A 48 point row with 12 point horizontal padding and a 4 point gap: an optional 15 point semibold title at the leading edge and trailing labelled buttons. Each button is 28 points high with 0 by 8 point padding, a 6 point gap and corner, a 14 point glyph and 12 point medium ink. The Ask button uses the tinted surface primary fill.

**Variants and sizes.** One row height with an optional title slot and any list of `TranscriberPageAction` items. On a narrow meeting column the Regenerate summary label shortens to Regenerate while all three tab actions stay visible.

**States.** Rest, hover, pressed, focused, disabled and tinted emphasis for Ask. Keys and focus states follow the shared Button style.

**Keyboard and accessibility.** Buttons are reached in reading order with Tab and read their label, glyph and help text to VoiceOver. Command-K remains the power path and no action lives only in a shortcut menu. Return stays reserved for typing.

**Usage.**

- Use `TranscriberPageActions` beside the meeting tabs, on the transcript tab and in the All meetings list header.
- Pass always-visible actions such as Template, Regenerate summary and Export, and keep page actions such as Copy and Ask once in the page header bar.
- Never replace the row with a shortcut-only or overflow-only menu.

Swift: `TranscriberPageActions` and `TranscriberPageAction` in `design-system/molecules/page-actions.swift`.

#### Call notice

The floating call notice card for the call-end countdown, the post-stop Undo notice and the advisory signal-lost notice. Tier 2, a behaviour model and a Root with named slots. Follows Untitled UI's Alerts and React Aria's Dialog.

**Anatomy.** One low row on a raised card with a 16 point corner and a hairline edge. At the left stand two short lines: a 14 point medium title and a 13 point quieter line that opens with a coloured state word. At the right, centred on the same line, stand the actions at 36 points. The close control lies over the top right corner and takes no room. Only the countdown has the 3 point timed strip. The card draws no icon of its own.

**Variants and sizes.** One axis, `kind`, with `countdown`, `undo`, `advisory` and `prompt`, all 512 points wide and one height for the same number of lines. The meeting prompt shows the meeting's name over its state and time, such as "now · 1:40 PM to 2:00 PM", with the state "now", "in 2 min" or "started 3 min ago". Its button is the neutral split button with the platform's own icon: "Join Google Meet" for a plain join, or the armed action such as "Join & transcribe", and a chevron for the other ways and Record as. The countdown shows "Recording stops in 10 seconds" over "Call ended · still recording" with Stop now and Keep recording. The advisory shows "Meeting signal lost" over "Recording continues even if this notice closes." with Stop recording. The inactivity form asks "Is the meeting still happening?" over "Recording · no speech for a while" with Stop recording and Keep recording. The undo notice shows "Meeting stopped" over "Undo resumes this meeting." with the remaining time and Undo. Keep recording is drawn last at the right in every notice that has it and is the countdown's filled, safe default.

**States.** The state word takes `recording` while a meeting or recording is on or starts, `textSecondary` before the start and `warningText` for an ended call. The final three countdown seconds turn the title and the strip to `warningText` and read "1 second" singular. The close control shows while the pointer is over the card or the keyboard is in it. While the pointer holds the Undo notice open, its remaining time stands still. Words that do not fit wrap, and the actions stand under them only when the row has no room. A long meeting name in the prompt is cut at its end and kept in the help.

**Keyboard and accessibility.** No widget pattern. The title is a header, each action is a native button and the close control reads Close notice. It is always there for VoiceOver and the keyboard, also while out of sight. The countdown has none, announces each second and never takes focus. The card stays at actual size when the main window zooms.

**Usage.** Use `TranscriberCallNotice` for floating call notices and `TranscriberNotice` for in-window notices. Never draw a second AppKit notice card. Swift: `TranscriberCallNotice(model:onPrimary:onSecondary:onDismiss:)` in `design-system/organisms/call-notice.swift`.

#### Capture mode switch

The one control that picks how a meeting listens, Live meeting or In person. Tier 1, a single component. Follows React Aria's ToggleButtonGroup and Ark UI's Segment Group, and the Untitled UI toggles.

**Anatomy.** A track on `surfacePrimary` with a 1 point `surfaceBorder` edge holding one segment per offered mode. Each segment is a glyph and, in the named style, a visible label. The selected segment takes the tinted plate and selection outline.

**Variants and sizes.** One axis, `style`, with `icon` and `named`, and one axis, `size`, with `mini` and `compact`. Named segments are 132 points wide for Live meeting and 112 for In person. The track with its 2 point inset stands at a control height, so a named segment is 26 points high alone in its row and 24 beside another control, and an icon segment 18. A no-link event offers In person alone.

**States.** Rest, hover, pressed, focused and selected from `TranscriberButtonStyle`. Disabled glyphs use `textTertiary`. Selected text is `accentText` and unselected `textSecondary`.

**Keyboard and accessibility.** Two radio-like buttons with Space or Return activation, the selected trait on the selected segment and VoiceOver reading Capture mode, its value and each segment label.

**Usage.** Use `MeetingCaptureModeSwitch` on Today cards, the meeting header, the floating transcript and the Meeting now overlay. Use the named style in the overlay. Never use an icon-only wave selector in the overlay. Swift: `MeetingCaptureModeSwitch(mode:size:style:modes:notice:onSelect:)` in `design-system/molecules/capture-mode-switch.swift`.

#### Meeting now overlay

The full-display Meeting now veil for a due calendar meeting. Tier 2, a behaviour model and a Root with named slots. Follows Untitled UI's Modals and React Aria's Dialog.

**Anatomy.** A borderless veil that covers the whole active display above every app and the menu bar, with the theme artwork as decoration around a 472 point raised card with a 28 point inset, a 20 point corner radius and 24 points of outer clearance. The status holds the clock glyph and the countdown or elapsed label, the No meeting link badge when there is none and the time range. A card narrower than its 472 points stacks the countdown, the range and the badge. The full card's status keeps one layout from the countdown to the end of the event, chosen from the longest line the clock can show. When the badge does not fit beside the time, as at 125 percent zoom, it takes its own line below, and at still larger sizes the time range does too. Below sit the 24 point medium title, platform row, attendee stack with names, divider, the Capture block with its label on its own line above the named switch and the source explanation, the microphone notice when access is off, and the action group with Join split at the left and Snooze 1 min and Dismiss with its Escape cap at the right.

**Variants and sizes.** The Capture block always precedes the action group, and its label never shares a line with the switch. The no-link variant adds the No meeting link badge, names In person on the Capture line with Microphone only. and keeps Transcribe only as the sole action with no platform row and no chevron menu. The blocked variant adds the warning notice with Review access and keeps Join only with no chevron. When the zoomed labels no longer fit one row of the card, as at 125 percent zoom, the primary spans its row and Snooze and Dismiss group below it. The card shrinks with 24 points of clearance on a display narrower than itself.

**States.** The status line reads Starts in 42 sec before start and Started 2 min ago after, in one line with announcements only when it moves between upcoming, the final seconds and started. In the last three seconds the clock glyph and line turn `warningText` and keep their words. The Options state opens the action panel below the chevron with the two alternate actions.

**Keyboard and accessibility.** VoiceOver enters on the title only. Escape closes an open action panel first and otherwise dismisses only the veil. The veil takes the keyboard and the pointer together without activating the app, so nothing reaches the covered app and that app stays frontmost behind it. Every key but Escape stops at the veil until Tab enters the card, so a leftover Return or Space never joins or records. When another app comes forward the veil takes the keyboard back and waits for Tab again, except from its own menu, an app alert or a macOS password prompt. A window on another display is not covered and keeps the keyboard, and so do the desktop and a search panel there. The veil steps aside for an app alert and returns when it closes. Every action is a visible native control.

**Usage.** Use `MeetingNowOverlay` inside `MeetingDisplayPanel` for the due-meeting veil. Use `TranscriberCallNotice` for call notices and `TranscriberMenuTrigger` alone for a menu trigger. Swift: `MeetingNowOverlay(candidate:defaultAction:captureMode:microphoneBlocked:previewOptions:onReview:captureModeNotice:showsCaptureModeSwitch:onAction:onSelectCaptureMode:onDismiss:onSnooze:)` in `design-system/organisms/meeting-now-overlay.swift`.

#### Notch instruction

The live instruction panel under the notch for its working and review states. Tier 2, a behaviour model and a Root with named slots. Follows Untitled UI's Alerts and React Aria's Dialog.

**Anatomy.** A header with the app glyph, app name and quiet collapse chevron, the request in 13 point medium, a divider, then the working row or the review block. The working row holds the textSecondary spinner, the latest safe operation summary and the pinned Cancel, with up to three tool result rows. The review block holds the amber warning icon and Review needed lead line, then Dismiss and Review in app grouped on one baseline with Review in app as the sole primary action.

**Variants and sizes.** The review state uses the approved 420 by 184 surface with the 388 by 152 panel. The working state shares the header and request and swaps in the working row.

**States.** The review state never claims the edit was applied. The spinner uses `textSecondary`. Collapsing keeps the instruction and the Dismiss guard blocks a Space held from the former Cancel position.

**Keyboard and accessibility.** The collapse control is quiet with a visible focus ring and returns focus to its trigger. Working pins focus on Cancel and the review handoff moves it to Review in app. The header, request, lead line and actions read in order.

**Usage.** Use `NotchLiveInstructionView` for the live instruction and review handoff. Use `TranscriberNotice` for in-window notices. Swift: `NotchLiveInstructionView(instruction:status:appName:appIcon:accent:requiresReview:outcome:toolResults:onReview:onCollapse:onCancel:)` in `design-system/organisms/notch-instruction.swift`.

#### Quill answer panel

The black Quill answer surface under the notch with a scrolling answer and fixed footer. Tier 2, a behaviour model and a Root with named slots. Follows Untitled UI's Buttons and shadcn/ui's Button.

**Anatomy.** A black surface with 16 point bottom corners and a 16 point inset. The 12 point question and 14 point answer sit on a 21 point line height with a 10 point question gap. The footer holds Copy with inline Copied feedback on the left, then the labelled New conversation control with its pencil glyph apart from the bordered Follow up capsule with its microphone glyph and 10 points of side padding. A 12 point gap separates content and footer.

**Variants and sizes.** Content height stays within 96 and 420 points. A two-line answer fits its content and long answers scroll under the fixed 26 point footer.

**States.** Copy shows Copied briefly and resets when the answer changes. Return stays reserved for typing in the follow-up field.

**Keyboard and accessibility.** Copy, New conversation and Follow up are native buttons with visible labels and help text. VoiceOver reads the question, the selectable answer and the actions in order.

**Usage.** Use `QuillAssistantView` for the Quill answer panel. Never hide New conversation behind an unlabelled glyph. Swift: `QuillAssistantView(answer:question:contentHeight:onFollowUp:onDismiss:)` in `design-system/organisms/quill-answer-panel.swift`.

#### Recording indicator style picker

The Settings picker that chooses the floating recording indicator style. Tier 2, a behaviour model and a Root with named slots. Follows Untitled UI's Toggles and React Aria's ToggleButtonGroup.

**Anatomy.** The Recording indicator title, one shared header row with Style, At rest and Recording, then three full-width selectable rows of 166 points with a 12 point radius. Each row holds a radio, the style name in 14 point semibold, its 12 point description and two inert 150 by 124 point dark preview fields. In a narrow window the two fields and their headers share the width there is. The selected row carries the 2 point `defaultAccent` inset border.

**Variants and sizes.** Classic, Minimal and Notch with their approved descriptions. Classic and Minimal keep both previews even where they match while recording.

**States.** A row under the pointer takes the hover overlay. Selection shows the radio mark, the inset border and the selected trait. Keyboard navigation draws a separate 2 point `accentText` ring outside the row and a mouse click leaves none. The preview fields use dark token roles with white and recording role controls.

**Keyboard and accessibility.** A radio group with Space selecting the focused row. VoiceOver reads the style name, Selected or Not selected and the description as the hint. The previews are hidden and the state labels appear once in the shared header.

**Usage.** Use `RecordingIndicatorStylePicker` in Settings for the indicator style. Use `TranscriberSegmentedControl` for a compact inline choice. Swift: `RecordingIndicatorStylePicker(selection:accent:onSelect:)` in `design-system/organisms/recording-indicator-picker.swift`.

#### Phosphor icon

A Phosphor glyph drawn directly as a SwiftUI vector at a final frame size, with an optional composed badge. Tier 1, a single atom. The artwork comes from the pinned Phosphor Icons 2.1.1 subset, generated into `phosphor-icon.swift` by `scripts/generate_icons.py`, and the file carries the Phosphor MIT notice.

**Anatomy.** Two slots in drawing order: the `glyph`, a filled Phosphor path on a 256 unit grid scaled into the square `size` frame, and the optional `badge`, a small second glyph at the lower trailing corner. With a badge the main glyph takes 84 percent of the frame at the top leading corner and the badge 54 percent at the bottom trailing corner, and a gap of 8 percent of the frame is cut out of the main glyph around the badge's convex outline, so the two strokes never run together. `size` is the final frame in points, already at the design system's 1.2 times optical scale.

**Variants and sizes.** Two axes. `weight` has `bold`, `fill` and `regular`, the three Phosphor weights, with `bold` the default. `badge` has the twelve composed badges: `plus`, `gear`, `warning`, `questionMark`, `arrowRight`, `microphone`, `magnifyingGlass`, `check`, `record`, `waveform`, `text` and `chat`, or none. One frame size per call, 16 points by default.

**States.** No interaction states. The glyph takes the surrounding foreground style, and the enclosing control supplies any hover, pressed, focused or disabled change of ink.

**Keyboard and accessibility.** Decorative by default: `isDecorative` true hides the glyph from VoiceOver, and the enclosing control carries the accessible label. Pass `isDecorative` false only inside a control that announces the glyph itself.

**Usage.**

- Use `TranscriberPhosphorIcon` for a Phosphor glyph drawn in SwiftUI at an arbitrary frame size.
- Use `TranscriberIcon` for the five design-system glyph sizes and weight roles, and `TranscriberStoredIcon` for a symbol name from stored data.
- Do not hand-draw a path or substitute an SF Symbol where a Phosphor name exists.

Swift: `TranscriberPhosphorIcon(_:size:weight:badge:isDecorative:)` in `design-system/atoms/phosphor-icon.swift`.

Component page: [Phosphor icon](./components/phosphor-icon/README.md)

#### Shimmer

A readable status label with a subtle highlight sweep. Tier 1, a single atom. It owns no timer and communicates no progress beyond the host's supplied text.

**Anatomy.** One slot: the `label`, drawn as verbatim text in the enclosing ink. A masked gradient sweep crosses the text, 65 percent of its width, once every 1.4 seconds.

**Variants and sizes.** One size, set by the enclosing font. The only input is the text.

**States.** Sweeping, and still under Reduce Motion, which removes the animated layer and leaves the baseline text readable.

**Keyboard and accessibility.** VoiceOver reads the baseline text once. The sweep is hidden from accessibility and takes no hits.

**Usage.**

- Use `TranscriberShimmer` for a waiting label such as the Thinking… trigger of `TranscriberReasoning`.
- Use `TranscriberShimmerBlock` for a skeleton that holds the place of a card, a row or a button. It takes a corner radius, fills the frame it is given and passes a slow diagonal light, 45 percent of its width, every 1.4 seconds. Reduce Motion keeps the plain shape. The block is hidden from accessibility, so the host announces the loading once.
- Do not use it as a progress indicator. Supply real state through `TranscriberActivityRow` or `TranscriberTool`.

Swift: `TranscriberShimmer(_:)` in `design-system/atoms/shimmer.swift`.

Component page: [Shimmer](./components/shimmer/README.md)

#### Disclosure

Progressive disclosure for tool activity, provider summaries or sources. Tier 1, a single molecule. It does not invent reasoning or infer execution state.

**Anatomy.** A `trigger` slot with an optional 13 point Phosphor icon and a 12 point medium title in muted ink, a trailing caret that rotates 180 degrees when open, and a `content` slot drawn below with 8 points of top padding.

**Variants and sizes.** One size. `initiallyExpanded` sets the starting state and the icon is optional. A chat disclosure's row is at least 24 points high.

**States.** Collapsed and expanded. The caret rotates, the content appears, and the trigger announces Expanded or Collapsed as its accessibility value.

**Keyboard and accessibility.** The trigger is a plain button with the shared focus ring, operable with Space and Return, and carries the expanded value for VoiceOver.

**Usage.**

- Use `TranscriberDisclosure` for host-supplied progressive disclosure with no execution state of its own.
- Use `TranscriberTool` or `TranscriberReasoning` when the disclosure carries a tool invocation or a provider summary.

Swift: `TranscriberDisclosure(title:icon:initiallyExpanded:content:)` in `design-system/molecules/disclosure.swift`.

Component page: [Disclosure](./components/disclosure/README.md)

#### Activity row

A row that displays an explicit execution state supplied by the host. Tier 1, a single molecule.

**Anatomy.** An `indicator` slot holding the shared 16 point state dot, a `title` slot in 12 point medium, and an optional `detail` slot in muted 12 point ink that wraps.

**Variants and sizes.** One axis, `state`, with four values: `pending`, `running`, `completed` and `failed`. One size.

**States.** The four state values draw through the shared `TranscriberExecutionIndicator`: a muted circle for pending, an accent clock for running, a muted check circle for completed and a red x circle for failed.

**Keyboard and accessibility.** One combined accessibility element reads the title and detail with the state as its value, such as Running. The indicator is hidden.

**Usage.**

- Use `TranscriberActivityRow` for one explicit activity state in a list.
- Never infer the state from output text. The execution layer supplies it.

Swift: `TranscriberActivityRow(title:detail:state:)` in `design-system/molecules/activity-row.swift`.

Component page: [Activity row](./components/activity-row/README.md)

#### Reasoning

A disclosure that displays only provider-visible reasoning summaries supplied by the host. Tier 1, a single organism, because it embeds the Markdown response organism. It never synthesizes reasoning, requests hidden chain of thought or runs a timer.

**Anatomy.** A `trigger` slot with a 16 point brain glyph, a state label and an optional monospaced `duration`, and a `summary` slot that renders the host's summary as Markdown in muted 12 point ink with links stripped, selectable and wrapping.

**Variants and sizes.** One axis, `state`, with three values: `waiting`, `streaming` and `completed`. The label reads Thinking… while waiting or streaming and Reasoning when completed. `elapsedSeconds` is optional and host-supplied, drawn as a duration such as 1m 34s and capped at one year against erroneous values.

**States.** Collapsed and expanded across the three state values. Waiting and streaming draw the label through `TranscriberShimmer`, completed draws it plain, and manual expansion survives text and state updates with a stable view identity.

**Keyboard and accessibility.** The trigger combines its label and duration into one element, and the duration announces Elapsed 1m 34s. The summary is selectable text and its links are stripped, because reasoning is explanatory content and not a source of executable links.

**Usage.**

- Use `TranscriberReasoning` for a provider-visible reasoning summary in a chat answer.
- Never synthesize a summary, request hidden chain of thought or start a timer of your own.

Swift: `TranscriberReasoning(summary:state:elapsedSeconds:initiallyExpanded:)` in `design-system/organisms/reasoning.swift`.

Component page: [Reasoning](./components/reasoning/README.md)

#### Source passage

A passage within a source group, with the original citation number, readable metadata, a preview and the action that opens the source. Tier 1, a single molecule.

**Anatomy.** A `number` slot in a monospaced 11 point plate of at least 22 points on the theme surface with a 5 point corner radius, a `metadata` slot in muted 11 point medium, a `preview` slot in 12 point ink limited to three lines, and a trailing 12 point open glyph.

**Variants and sizes.** One size. The caller supplies the original citation number, so numbering stays stable across groups.

**States.** Rest, hover and pressed from the plain button style, and focused with the shared focus ring.

**Keyboard and accessibility.** One combined button announces the number, metadata and preview with the hint Open source passage. The trailing glyph is hidden.

**Usage.**

- Use `TranscriberSourcePassage` for every passage in a chat citations group.
- Pass the action that opens the source. The component never builds a URL itself.

Swift: `TranscriberSourcePassage(number:metadata:preview:action:)` in `design-system/molecules/source-passage.swift`.

Component page: [Source passage](./components/source-passage/README.md)

#### Message

A message layout: a restrained surface for the user and flat assistant content. Tier 1, a single molecule. Content, Markdown parsing, identity labels and message actions belong to the host.

**Anatomy.** One `content` slot. The user role draws the content on the theme surface with 14 point horizontal and 10 point vertical padding and a 14 point corner radius, trailing-aligned behind a 24 point minimum leading spacer. The assistant role draws the content flat, leading-aligned and full width.

**Variants and sizes.** One axis, `role`, with two values: `user` and `assistant`. Padding and corners follow the chat theme's metric, so they zoom with the host.

**States.** One rest state. The host supplies any streaming or error look inside the content slot.

**Keyboard and accessibility.** One accessibility container that holds the content's own elements.

**Usage.**

- Use `TranscriberMessage` for every chat message bubble.
- Put Markdown through `TranscriberMarkdownResponse` inside the content slot, not beside it.

Swift: `TranscriberMessage(role:content:)` in `design-system/molecules/message.swift`.

Component page: [Message](./components/message/README.md)

#### Attachment

A compact removable context attachment. Tier 1, a single molecule. Removal semantics belong to the host.

**Anatomy.** An `icon` slot with a 12 point Phosphor glyph in muted ink, a one-line `title` slot in 12 point ink, and a `remove` slot with an 18 point x button, on the theme surface with a 7 point corner radius and a hairline border.

**Variants and sizes.** One size. The icon defaults to `fileText` and takes any Phosphor name.

**States.** Rest, hover and pressed on the remove button, and focused with the shared focus ring.

**Keyboard and accessibility.** The remove button announces Remove <title>. The leading glyph is hidden.

**Usage.**

- Use `TranscriberAttachment` for a file or context chip beside the composer.
- Pass `onRemove`. The component never deletes anything itself.

Swift: `TranscriberAttachment(title:icon:onRemove:)` in `design-system/molecules/attachment.swift`.

Component page: [Attachment](./components/attachment/README.md)

#### Attachment preview

A host-supplied, transient file preview. Tier 1, a single molecule. The component never reads files.

**Anatomy.** A `preview` slot 160 by 96 points on the theme surface with a 6 point corner radius, a `title` slot in 13 point ink limited to two lines, a `detail` slot in muted 12 point ink limited to one line, and an optional `remove` slot with a 20 point x button, all on a 160 point wide card with a 9 point corner radius.

**Variants and sizes.** One size, 160 points wide. `showsPreview` false hides the preview area, and `preview` takes a host-drawn image, falling back to the icon glyph at 28 points.

**States.** Rest, hover and pressed on the remove button when present, and focused with the shared focus ring.

**Keyboard and accessibility.** The preview area is hidden from VoiceOver. The remove button announces Remove <title>.

**Usage.**

- Use `TranscriberAttachmentPreview` for a transient preview above the composer.
- Supply the image and the removal action. The component never touches the file system.

Swift: `TranscriberAttachmentPreview(title:detail:icon:preview:showsPreview:onRemove:)` in `design-system/molecules/attachment-preview.swift`.

Component page: [Attachment preview](./components/attachment-preview/README.md)

#### Tool

A native disclosure card for a real tool invocation. Tier 1, a single molecule. The host owns execution, redaction and truncation of potentially sensitive or large input and output.

**Anatomy.** A `trigger` slot with a 14 point wrench glyph, the title in 12 point medium and a `state` slot pairing the shared state dot with its 11 point label, and `input`, `output` and `error` slots drawn as monospaced selectable 12 point sections inside the expanded card, on the theme surface with an 8 point corner radius and a hairline border.

**Variants and sizes.** One axis, `state`, with five values: `pending`, `running`, `completed`, `failed` and `cancelled`, labelled Pending, Running, Completed, Failed and Cancelled. Empty sections draw nothing.

**States.** Collapsed and expanded across the five state values. The running dot takes the accent ink and the failed dot red.

**Keyboard and accessibility.** The trigger combines title and state into one element. Each section is selectable text. Keep the view identity stable so manual expansion survives updates.

**Usage.**

- Use `TranscriberTool` for a real tool invocation in a chat answer.
- Redact and truncate input and output before passing them, and take the state from the execution layer, never inferred from text.

Swift: `TranscriberTool(title:state:input:output:error:initiallyExpanded:)` in `design-system/molecules/tool.swift`.

Component page: [Tool](./components/tool/README.md)

#### Markdown box

A code block or a table on a raised surface with one hairline edge. Tier 1, a single organism. Wider content scrolls sideways inside the box with no scroll bar, and a fade at the trailing edge shows that more is there.

**Anatomy.** One `content` slot, drawn once as it fits and once inside the scroller. The surface and the edge sit outside the scroll view, so the rounded edge stays whole while the content moves, and room as wide as the fade follows the content so the last column clears the fade at the scroll end.

**Variants and sizes.** One size set by the theme. `fillsWidth` chooses a box that spans the full width, as a code block does, or hugs its content, as a table does. `surface`, `edge`, `edgeWidth`, `cornerRadius` and `fadeWidth` take the theme's values.

**States.** Fitting, drawn as it is, and overflowing, drawn in the sideways scroller under the trailing fade.

**Keyboard and accessibility.** The content keeps its own accessibility, and the fade overlay never takes hits.

**Usage.**

- Use `TranscriberMarkdownBox` for code blocks and tables inside `TranscriberMarkdownResponse`.
- Do not rebuild the surface and scroller in a page.

Swift: `TranscriberMarkdownBox(surface:edge:edgeWidth:cornerRadius:fadeWidth:fillsWidth:content:)` in `design-system/organisms/markdown-layout.swift`.

Component page: [Markdown box](./components/markdown-box/README.md)

#### Markdown response

Native Markdown responses with headings, nested and task lists, quotes that hold any block, rules, code and GFM-style tables with aligned columns. Tier 1, a single organism.

**Anatomy.** A `blocks` slot rendering the parsed document: headings by level, paragraphs, list items with bullet, number or task marks, quotes with bars, rules, code in a `TranscriberMarkdownBox` and tables on one. Spacing, fonts, indents and quote bars come from the chat theme, and a layout cache keeps the last eight documents so an unchanged answer is not parsed again.

**Variants and sizes.** One size, set by the theme. `inlineContent` overrides inline attribution, so a host enforces its link policy or renders citations. Links otherwise follow the openURL environment, and the view loads no remote media.

**States.** One rest state per block. A streamed answer parses once per new piece of text, since each piece makes a new document.

**Keyboard and accessibility.** The whole answer is selectable text. Task marks read Done or Not done as static text and stay out of the tab order. Quote bars and list marks are hidden from VoiceOver.

**Usage.**

- Use `TranscriberMarkdownResponse` for every Markdown answer in chat and for host notes that share the rhythm.
- Pass `inlineContent` to strip or rewrite links, as `TranscriberReasoning` does.

Swift: `TranscriberMarkdownResponse(_:inlineContent:)` in `design-system/organisms/markdown-response.swift`.

Component page: [Markdown response](./components/markdown-response/README.md)

### Component pages

Each shared component has a standalone page under [`components/`](./components/) that follows [`component-entry-template.md`](./component-entry-template.md): purpose and reference, anatomy, variants and sizes, states, keyboard and accessibility, and usage. The pages are grouped by tier. The render sheet and `DesignSystemCatalogTests` prove every listed component keeps a picture and a page.

**Tier 1: Atoms and single components**

- [Achievement badge](./components/achievement-badge/README.md)
- [Achievement card](./components/achievement-card/README.md)
- [Achievement gallery](./components/achievement-gallery/README.md)
- [Action bar](./components/action-bar/README.md)
- [Action item row](./components/action-item-row/README.md)
- [Activity row](./components/activity-row/README.md)
- [Attachment](./components/attachment/README.md)
- [Attachment preview](./components/attachment-preview/README.md)
- [Avatar](./components/avatar/README.md)
- [Avatar stack](./components/avatar-stack/README.md)
- [Badge](./components/badge/README.md)
- [Block handle](./components/block-handle/README.md)
- [Button](./components/button/README.md)
- [Callout](./components/callout/README.md)
- [Capture mode switch](./components/capture-mode-switch/README.md)
- [Card](./components/card/README.md)
- [Creation actions](./components/creation-actions/README.md)
- [Decision row](./components/decision-row/README.md)
- [Disclosure](./components/disclosure/README.md)
- [Divider](./components/divider/README.md)
- [Empty state](./components/empty-state/README.md)
- [Field](./components/field/README.md)
- [Floating glass button](./components/floating-glass-button/README.md)
- [Folder tile](./components/folder-tile/README.md)
- [Form section header](./components/form-section-header/README.md)
- [Icon](./components/icon/README.md)
- [Icon button](./components/icon-button/README.md)
- [Icon label](./components/icon-label/README.md)
- [Key cap](./components/key-cap/README.md)
- [Line-numbered editor](./components/line-numbered-editor/README.md)
- [List row](./components/list-row/README.md)
- [List screen](./components/list-screen/README.md)
- [List section header](./components/section-header/README.md)
- [Markdown box](./components/markdown-box/README.md)
- [Markdown response](./components/markdown-response/README.md)
- [Menu label](./components/menu-label/README.md)
- [Message](./components/message/README.md)
- [Model picker header](./components/model-picker-header/README.md)
- [Model uses](./components/model-uses/README.md)
- [Notice](./components/notice/README.md)
- [Overlay dismiss layer](./components/overlay-dismiss-layer/README.md)
- [Page actions](./components/page-actions/README.md)
- [Pane header](./components/pane-header/README.md)
- [Panel button](./components/panel-button/README.md)
- [Path bar](./components/path-bar/README.md)
- [Phosphor icon](./components/phosphor-icon/README.md)
- [Player controls](./components/player-controls/README.md)
- [Pop-up button](./components/pop-up-button/README.md)
- [Popover title](./components/popover-title/README.md)
- [Pull-down button](./components/pull-down-button/README.md)
- [Reasoning](./components/reasoning/README.md)
- [Recording bar](./components/recording-bar/README.md)
- [Sample notes preview](./components/sample-notes-preview/README.md)
- [Scope chip](./components/scope-chip/README.md)
- [Search bar](./components/search-bar/README.md)
- [Search field](./components/search-field/README.md)
- [Search highlight](./components/search-highlight/README.md)
- [Segmented control](./components/segmented-control/README.md)
- [Selection plate](./components/selection-plate/README.md)
- [Setting control](./components/setting-control/README.md)
- [Settings form skeleton](./components/settings-form-skeleton/README.md)
- [Sheet footer](./components/sheet-footer/README.md)
- [Shimmer](./components/shimmer/README.md)
- [Shortcut hint](./components/shortcut-hint/README.md)
- [Side panel](./components/side-panel/README.md)
- [Slider](./components/slider/README.md)
- [Sort chip](./components/sort-chip/README.md)
- [Source passage](./components/source-passage/README.md)
- [Stat strip](./components/stat-strip/README.md)
- [Stats line](./components/stats-line/README.md)
- [Stepped slider](./components/stepped-slider/README.md)
- [Stored icon](./components/stored-icon/README.md)
- [Switch](./components/switch/README.md)
- [Tag group](./components/tag-group/README.md)
- [Text area](./components/text-area/README.md)
- [Text button](./components/text-button/README.md)
- [Time link](./components/time-link/README.md)
- [Tool](./components/tool/README.md)
- [Transcript turn](./components/transcript-turn/README.md)
- [Underline tabs](./components/underline-tabs/README.md)
- [Update badge](./components/update-badge/README.md)

**Tier 2: Collections and overlays**

- [Action panel](./components/action-panel/README.md)
- [Bar chart](./components/bar-chart/README.md)
- [Calendar](./components/calendar/README.md)
- [Calendar heatmap](./components/calendar-heatmap/README.md)
- [Call notice](./components/call-notice/README.md)
- [Columns browser](./components/columns-browser/README.md)
- [Context menu](./components/context-menu/README.md)
- [Context rail](./components/context-rail/README.md)
- [Date field](./components/date-field/README.md)
- [Donut chart](./components/donut-chart/README.md)
- [Editable table](./components/editable-table/README.md)
- [Meeting model control](./components/meeting-model-control/README.md)
- [Meeting now overlay](./components/meeting-now-overlay/README.md)
- [Menu trigger](./components/menu-trigger/README.md)
- [Notch instruction](./components/notch-instruction/README.md)
- [Notes toolbar](./components/notes-toolbar/README.md)
- [Person card](./components/person-card/README.md)
- [Quill answer panel](./components/quill-answer-panel/README.md)
- [Recording indicator style picker](./components/recording-indicator-style-picker/README.md)
- [Selection bubble](./components/selection-bubble/README.md)
- [Setup steps](./components/setup-steps/README.md)
- [Sidebar](./components/sidebar/README.md)
- [Sidebar overlay](./components/sidebar-overlay/README.md)
- [Sparkline](./components/sparkline/README.md)
- [Tile grid](./components/tile-grid/README.md)
- [Toolbar tabs](./components/toolbar-tabs/README.md)

## 5. SOURCE OF TRUTH

The native implementation owns behavior and token values. Browser specimens illustrate the design and cannot substitute for AppKit/SwiftUI rendering checks. One CSS pixel represents one layout point in the examples, not one physical Retina pixel.

| Pattern | Native source under `native/sources/native-app/` |
| --- | --- |
| Adaptive colors, typography, spacing, reading width | `design-system/tokens/theme.swift`, `design-system/tokens/palette.swift` |
| Main window zoom steps, rem scale, exempt surfaces, zoomed window minimum | `zoom.swift`, `design-system/tokens/theme.swift` |
| Accent-derived foreground roles and contrast math | `accent-palette.swift` |
| Shared button feedback, resting depth, motion policy, gesture-row activation | `control-styles.swift` |
| Sidebar width, compact layout, global tint | `dashboard-root-view.swift`, `design-system/organisms/sidebar-view.swift` |
| Header statistics as one line of gray accessories that open Insights | `activity-list-layout.swift` |
| Prominent, labeled Insights Share action and adaptive range controls | `insights-view.swift` |
| History rows of one line, details under a row on Command-Y | `activity-list-components.swift`, `dictation-row-view.swift`, `dictations-view.swift` |
| Keyboard list rows, action bar, action panel and key caps | `list-components.swift`, `list-keyboard.swift`, `meetings-view.swift`, `meeting-detail-chrome.swift`, `activity-list-layout.swift` |
| Notes and transcript reading columns | `meeting-notes-view.swift`, `meeting-detail-view.swift` |
| Accent swatches, account and maintenance actions | `settings-options.swift`, `settings-view.swift` |
| Centered indicator choice captions | `design-system/organisms/recording-indicator-picker.swift` |
| Single-line notch, aligned expansion, and compact computer-use tool responses | `notch-indicator-controller.swift` |
| Image-only notification close button | `notification-dismiss-button.swift` |
| Provider marks, sharing, and sync invitation | `models-view.swift`, `about-view.swift`, `iphone-bridge-card.swift` |

When changing these patterns, update the corresponding specimen and token descriptions in the same PR. Reuse existing provider assets rather than exporting replacement logos. The default accent's legacy `1e1e2e` value means adaptive blue, not a literal dark color. Preserve that stored value for compatibility.

---

## 6. CURRENT CONSTRAINTS

- The Timeline header line keeps its figures, filters and Privacy switch on one row; a very narrow window clips the figures before the controls.
- The notch's 78pt right wing leaves 32pt more space than the previous usual 110pt wing. It does not discover the macOS microphone indicator's bounds. Validate other display scales and crowded menu bars before claiming universal clearance.
- The close mark is an image-only Phosphor `x` glyph at 14 points centered in a 22pt circular button. Its native rendering has already been verified at 1×/2×; browser text glyphs are not an equivalent implementation.
- Real UI verification must include narrow windows, Dark, keyboard focus and selected/hover states. The HTML theme toggle changes only this reference, never app preferences.

---

## 7. WHAT INSIGHTS MEANS BY A SESSION

The app/model rankings in `DictationStore.insightsUsage` count one saved, non-deleted dictation record as one session within the selected calendar-day range. A short utterance and a long dictation both count once; streaming partials are not separate saved sessions. Meetings, Quill (`quil`), and computer-use (`cua`) records are excluded from these rankings. Synced records can count, with unavailable model attribution remaining explicitly unrecorded.

App rankings group by destination bundle ID, falling back to the app name. Model rankings group by backend, model, and recorded endpoint. Rankings sort by session count, then word count. Counts describe saved records, not time spent in an application or model invocations/retries.

The overview's `dictationSessions` currently uses the broader daily cache and includes saved Quill/computer-use records. That inconsistency is documented here, not corrected as part of this visual reference update. The aggregation source is `native/sources/transcriber-core/dictation-store.swift`.

---

## 8. COMPUTER-USE EXPANDED NOTCH

Center the expanded instruction and question panels beneath the visible bar (its midpoint), while keeping the top bar’s camera gap aligned with the hardware. The unequal 110pt/78pt wings place this midpoint 16pt left of the camera center. Clamp panels to the active display.

Show the latest three tool summaries under the working status, using 10pt text and at most two lines per summary. Generate display copy from the operation and outcome (for example, “Read page text” or “Open app — failed”), never from raw response bodies. Full responses, observations, errors, and tool arguments remain in Timeline. Older trace events without a summary remain readable there and do not fall back to raw text in the notch. Use 13pt instruction text in a scrollable area. The normal panel starts at 100pt high and adds 30pt per result, capped at 190pt; review and question surfaces retain their dedicated layouts. Clear summaries when a new command starts or the session ends.

Active dictation, processing, and computer-use sessions own the indicator until they finish. Background loading callbacks and cursor feedback must not hide or replace their presentation or cancellation controls. Loading may use the shared floating surface while idle; starting an activity retires that loading presentation so its later completion cannot reset the session.

Custom button focus uses a non-hit-testing 2pt readable-accent outline; sidebar navigation uses subtle selected/hover fills without outlines; appearance choices retain their neutral selection outline. Sidebar rings are reserved for keyboard focus. Composer focus has its own host-supplied color through TranscriberChatTheme. Native text-editing and recording behavior remain unchanged.

### Pickers, steps and side panels

The shared Menu panel follows Untitled UI's select with a combobox. The first use is the chat model picker. See **Model Picker and Side Panel** in the HTML specimen.

- **Menu trigger.** `TranscriberMenuTrigger` in `item-context-menu.swift` anchors the panel to a `TranscriberMenuChipLabel`, `TranscriberMenuFieldLabel` or `TranscriberMenuIconLabel`. The chat uses the 16pt chip, a control-height field and a 24pt plus. The registration owns the open callback for pointer and keyboard activation.
- **Grouped list with a field.** `TranscriberActionPanel` in `action-panel.swift` takes a prompt, sections and an optional key footer inside the height limit. The picker uses `TranscriberListMetrics.pickerPanelWidth` at 420pt from `list-row.swift`. Each `TranscriberAction` in `action-panel.swift` can add search terms and two neutral `TranscriberBadge` labels. The model search includes provider and ID.
- **Second command and detail page.** Command-Return runs `alternate`. With an empty query, Right opens `detail` and Left returns to the highlighted model. While typing, these arrows move the caret. Escape backs out of a page before closing the menu.
- **Stepped slider.** `TranscriberSteppedSlider` takes named steps, selection, unset title and disabled reason. The 24pt target holds the shared `TranscriberSliderTrack`, a 4pt track with marks, a secondary fill and a 14pt thumb. Provider default is a real unset state with a hollow thumb, and the chat inspector shows the slider only under Custom. Endpoint labels use secondary ink.
- **Side panel.** `TranscriberSidePanel` in `side-panel.swift` takes a title, close label and action, an optional scope badge such as This chat, an optional Esc key cap, docking state, content and footer. It takes the width its host offers, 284 to 344pt for the chat inspector, with 44pt header and footer. Only the raised overlay background casts a shadow over the light chat scrim. `ChatSettingsInspector` supplies the form and actions. Its host docks from 988pt, where 268pt history, 420pt reading and a 300pt panel fit, and orders Escape after find.

**Menu trigger and labels**
[Untitled UI Select](https://www.untitledui.com/react/components/select) supplies the icon, value and chevron in the field and chip. [React Aria Menu](https://react-aria.adobe.com/Menu) supplies the named trigger, open and disabled states and keyboard activation. Space or Return opens the list. The icon variant gives the composer plus a full square target and a spoken name.

**Menu panel and picker**
[Untitled UI Dropdowns](https://www.untitledui.com/react/components/dropdowns) supplies the filter, groups, rows and selected indicator. [React Aria ComboBox](https://react-aria.adobe.com/ComboBox) keeps focus in the named field while Up and Down move the highlight. Return chooses and Escape dismisses. VoiceOver gets the current value and capability hints. Command-Return and the detail page are app extensions.

**Stepped slider**
[Untitled UI Sliders](https://www.untitledui.com/react/components/sliders) supplies the label, value, track, fill and thumb. [React Aria Slider](https://react-aria.adobe.com/Slider) supplies arrow steps, Home and End, focus and disabled states and a readable adjustable value. A hollow thumb means unset. A disabled control explains why.

**Side panel**
[Untitled UI Drawers](https://www.untitledui.com/react/components/drawers) supplies the heading, close control, scrollable content and action footer. [Radix Dialog](https://www.radix-ui.com/primitives/docs/components/dialog) supplies the accessible title, named close button and Escape. Both docked and overlay presentations stay non-modal.

**Composer and instructions**
[Untitled UI Textareas](https://www.untitledui.com/react/components/textareas) supplies the label, hint, empty prompt and focus border. [React Aria TextField](https://react-aria.adobe.com/TextField) keeps a spoken label when the prompt disappears. Native editing keys stay with the editor. Command-Return sends. Return chooses a visible suggestion or inserts a new line.

### Described lists and the skills menu

A list whose rows need a word about what each one does, such as Chat's skills, is the Menu panel's list variant with its filter field and four more parts: a description line per row, a note after each group title, a notice above the list and a preview footer. Search, the arrow keys, Return, Escape and VoiceOver come from the shared panel, so a surface that uses it writes no key or accessibility code of its own. The chat skills menu was the first. The parts live in `action-panel.swift` (`TranscriberActionRow`, `TranscriberActionSectionHeader`, `TranscriberActionPanelNoticeView`, `TranscriberActionPanelPreview`, `TranscriberActionPanelEmpty`) and `list-components.swift` (`TranscriberReorderableRow`). The trigger and the height estimate live in `item-context-menu.swift`, and the visual reference is the **Described List and Skills Menu** entry in `design-system.html`. Nothing from the references' CSS crosses over: every value is a theme role or a `rem` step.

Each part follows an open-source reference, Untitled UI first:

- **Described list and its row.** [Untitled UI command menus](https://www.untitledui.com/react/components/command-menus) set the anatomy: groups of items with a label and a `description`, the `stacked` two-line row with the larger leading icon, an `emptyState`, a pinned `Footer` and a `Preview` of the selected item. [Untitled UI dropdowns](https://www.untitledui.com/react/components/dropdowns), with Untitled UI's advanced dropdown search, set the field over sectioned rows. [React Aria Autocomplete](https://react-spectrum.adobe.com/react-aria/Autocomplete.html) sets the keys: the field keeps focus while Up and Down move a virtual highlight, Return runs it and Escape closes. [Base UI Menu](https://base-ui.com/react/components/menu) sets the part split of a menu with a filter Input, a List and an Empty part.
- **Group title and note.** Untitled UI's `Dropdown.SectionHeader` for the anatomy and [React Aria Menu](https://react-spectrum.adobe.com/react-aria/Menu.html) sections for the rule that a group is labelled by its header, read as one heading.
- **Notice.** [Untitled UI alerts](https://www.untitledui.com/react/components/alerts) for a dismissible callout with a bold title run into its sentence and a close button with its own label.
- **Preview footer.** Untitled UI's `CommandMenu.Preview`, which renders details for the selected item, so the rows stay one line each.
- **Empty.** Untitled UI's `emptyState` on the menu root and Base UI's `Menu.Empty` and `Combobox.Empty`: one line in place of the rows that names what was searched, such as "No matching skills".
- **Reorderable row.** Untitled UI has no sortable list, so [React Aria GridList](https://react-spectrum.adobe.com/react-aria/GridList.html) with [drag and drop](https://react-spectrum.adobe.com/react-aria/dnd.html) sets it: a drag handle slot apart from the checkbox, a drop indicator between rows, drops refused outside the list they belong to, and a keyboard and screen reader alternative for every drag. The checkbox stays native at actual size, as the platform's own control comes first. The system box does not scale, so at other zoom steps the row draws a box of the same size resized, with the native toggle standing in for VoiceOver. It follows the states of [Untitled UI checkboxes](https://www.untitledui.com/react/components/checkboxes).
- **Header icon trigger.** Untitled UI's icon dropdown trigger and [React Aria MenuTrigger](https://react-spectrum.adobe.com/react-aria/Menu.html): a labelled icon button that says it opens a menu and shows its open state.
- **Switch with its state.** [Untitled UI toggles](https://www.untitledui.com/react/components/toggles) pair a toggle with a text label. The app's switch draws no label of its own, so the sentence sits beside it.

- **Row with a description.** `TranscriberAction.subtitle`: one line in Inter 12 `textTertiary` under the title, tail truncated, and the row grows from 32pt to `actionPanelTwoLineRowHeight`, 46pt, with the icon at the title's line. The return key, shortcut or chevron sits at the end of the title line, so the description keeps the row's full width whichever row is highlighted. A focused row with a detail page keeps its chevron beside the Return hint. Capability badges on a plain model row align at the trailing edge independent of the title length. The filter matches the title and this line, marks matches with the shared highlight whenever a row asks for it, and the panel has fixed header and footer slots around its own scrolling list. The chat slash list uses the header Insert skill and the fixed footer rows Insert, Review before sending, New, Import and Manage. The Manage skills reorderable row labels its checkbox column In menu and keeps reorder, visibility and detail as separate keyboard targets. Lists outside the panel draw the same `TranscriberActionRow`, as Chat's "/" list does.
- **Group note.** `TranscriberActionSection.note`: a quieter word after the group title, Inter 11 `textTertiary` beside the title, which then reads in `metadata` `textSecondary`, such as "Built in". A title without a note keeps the panel's `textTertiary` header ink. The header reads as one element to VoiceOver.
- **Search-only row.** `TranscriberAction.isSearchOnly`: left out while the field is empty and listed for a match, such as a skill hidden from the menu. Give it a neutral badge with a glyph, such as Hidden with `eye.slash`, so the reason never rests on colour.
- **Notice.** `TranscriberActionPanelNotice`: a first-run tip above the list, a bold `textPrimary` title run into a `textSecondary` sentence in Inter 12 on a `surfacePrimary` plate at `cornerMedium`, with a close glyph. The field keeps focus, so the close button is for the pointer and VoiceOver. The surface stores the dismissal and stops passing the notice.
- **Preview footer.** `TranscriberAction.preview`: under the list on `backgroundHover` behind a hairline, up to three lines of Inter 12 `textSecondary` that say what the highlighted row reads and does. It shows while any listed row carries one, so every row of such a list should, the action rows included.
- **Empty.** `TranscriberActionPanelEmpty`: one line of `callout` in `textTertiary` in place of the rows. The panel takes an `emptyMessage` that names what is listed, and lists that draw Menu panel rows outside the panel, such as the "/" list and the Manage skills sheet, draw the same part.
- **Width and height.** `describedPanelWidth`, 440pt, so a description line fits beside its icon. The estimate counts described rows at 46pt and adds `actionPanelNoticeHeight` and `actionPanelPreviewHeight` to the height cap, so a tip never pushes rows out of the cap.
- **Header icon trigger.** `ChatSkillsButtonLabel`: the 24pt header square with the header button's hover fill. While its menu is open it wears `ChatHeaderOpenFace`, the pressed wash with a hairline `borderStrong` edge, as the settings button does while its panel is open.
- **Manage sheet.** A scoped task attached to a window is a `.sheet`: a header with the title, one line of help and its actions, a 260pt list of groups drawn with `TranscriberReorderableRow`, and a detail pane of label and value rows on `backgroundBase`. The row is a 20pt drag handle slot, a checkbox that follows the zoom and the title, on the selection plate with a hover step, with a 2pt `accentText` drop line above the row a drag would land in front of. An unchecked row's title steps down to `textSecondary`. A drop outside the dragged row's own group is refused, so the row springs back. Drag to reorder has a keyboard twin, Option-Command with an arrow, and each row has VoiceOver actions to show, hide and move it. The checkbox column is labelled In menu, the detail pane carries the visibility sentence instead of a second editable control, the instructions sit in a taller fixed box that scrolls with a visible scroll cue, and a skill that cannot be opened or imported says why in an alert.

### Persistent chat composer

Timeline, Dictations and Meetings share a real bottom-aligned input with the
empty placeholder “Ask about your meetings, @ a meeting, / for skills…”. When space is tight, shorten the prompt before it clips. Keep its native editor
mounted across those destinations; navigation must preserve draft text, selection,
undo and explicit meeting scope. Context remains visible and meeting-only. Sidebar Chat
and Command-J open the separate chat window with the same composer; its sidebar carries
the history and New chat opens a fresh draft. Answers can expand above the persistent
input without replacing it.

The composer spans the available content width with 24pt side margins in the floating
panel and the chat window. At rest it is a single 44 point row around the native editor.
Focus, a nonempty draft, a running response, an open menu or the chat settings panel expands it to
six lines, then it scrolls inside the 144 point ceiling. The same editor stays mounted;
never replace it with a button.

### Chat panel and chat window

The chat panel and the separate non-modal chat window share one Raycast-style surface,
drawn by `ChatHeaderBar`, `ChatMessageView` and `ChatComposerBar` with every length from
`ChatPopoverMetrics` and `TranscriberTheme`.

- One frame: the outer panel card keeps its lift, hairline and 560 point width. The inner
  card, its 20 point clip, its ring and its 16 by 12 point padding are gone, and inside the
  panel the composer draws no field fill or edge of its own, since the card is the field.
  The panel narrows to the visible content column less a 16 point gutter on each side, so
  Send stays on screen at the 520 point window minimum.
- The header is a 44 point row: history or the sidebar toggle, New chat, the two-line title
  (chat title over separate model and scope buttons), find in chat, and one grouped Skills
  and Settings control. Icon controls are 32 point squares at `cornerMedium`, unfilled at
  rest like the app's other bar icons, with the hover fill under the pointer and the
  selected fill while pressed; only the Skills and Settings group sits on the soft chip
  plate. The model line keeps its width and the scope truncates first, with a dot between
  the two buttons. The default scope, all meetings or a new chat's empty choice, draws no
  scope text.
- The question is a gray pill at `cornerMedium`, trailing and at most 70 percent wide. The
  answer is plain 16 point reading text with no fill and no border. While it streams, the
  foot of the growing answer, about its newest line, fades out; the status and research rows
  never fade. The fade ends with the turn and Reduce Motion removes it.
- The composer is one 44 point row with a 24 point plus, the placeholder "Ask about your
  meetings, @ a meeting, / for skills…" and one 24 point square send or stop. The plus and
  Send sit `composerButtonBottomInset` above the editor's foot, which centres them on a
  one-line draft and keeps them level with the last line of a grown one. The placeholder
  takes the editor's own `composerTextInset` and line fragment padding, so it sits on the
  caret's line. A Send with nothing to send keeps its arrow on the soft chip fill. It grows
  to six lines and then scrolls inside the 144 point ceiling. It has no focus ring, and the
  caret marks focus. Docked, the composer has the page fill, so list rows never show under it.
- The plus opens the Menu panel with Attach files, Choose meetings, @ Attach a meeting, and
  Prepare a question and Skills as pages. The hint line is gone and the send tooltip names
  `⌘↵` and `↵`.
- The model sits on the title line as a chip: the provider glyph, the display name and the
  thinking level, with a chevron. It opens the model picker (Option-Command-M). The sliders
  button opens the chat settings panel (Option-Command-I) and reads as pressed while it is open.
- The Chat page retires as a destination. Sidebar Chat and Command-J open the separate chat
  window, whose sidebar carries search, Recent, day groups and the same item actions and keys.
  Its narrow action bar names the count and Actions only, and with no saved chat it shows one
  plain line while the pane draws the full empty state. The terminal face takes the whole
  window without the sidebar. Find in chat opens from the header, Shift-Command-F or
  Edit > Find (Command-F) while the window has the keyboard, tints its words in
  questions and answers, keeps turns that hold every word, and Escape closes find
  before it stops an answer or closes the window.

---

## 9. OFFICIAL BRAND ASSETS

The cover and brand specimens use the Skilled Transcriber artwork made for this fork. Files live in `assets/brand/`; `assets/brand/assets.json` describes them. Keep this directory beside the HTML when sharing the offline reference.

Use the supplied icon, lockups and wordmarks directly. The animated recording-indicator specimens remain UI behavior examples.

The light-blue-on-site-ink lockup uses `#6AA0F4` over `#080E16`. The primary transparent lockup uses `#12365B`. These brand values do not replace the native app's adaptive UI accent. Copy updated official files and their metadata together when refreshing this reference.

---

## 10. ICONOGRAPHY AND INDICATOR AUDIT (OCTOBER 31, 2026)

> The icon system moved to Phosphor after this audit. The SF Symbol names below are the
> historical names, each translated one to one by the icon mapping (see **Icons** above).

Audited against `origin/main` at `e1b52117ffb1ab6980f7266b72d9cb9e706a5afb`. Sources: `sidebar-view.swift`, `m-waveform-icon.swift`, `floating-indicator-controller.swift`, `indicator-waveform-dynamics.swift`, `notch-indicator-controller.swift`, and `recording-indicator-style-picker.swift` under `native/sources/native-app/`.

Corrected the missing Chat destination, Meetings symbols (`person.wave.2` expanded, `person.2` collapsed), preparing size/timing, waveform count/geometry/smoothing, waiting animation, and explicit meeting controls. Section 05 now distinguishes Classic, Minimal and Notch behavior. Browser emoji remain illustrative placeholders, not actual SF Symbols. This source audit does not certify pixel fidelity or all other component specifications; native visual and interaction checks still apply.

### Sidebar density

The sidebar stays, in the Raycast list density: rows are 28pt, 1pt apart, with
13pt labels, under 11pt gray headers in sentence case. Library holds Meetings
(its folders indented under it), Templates, People and Dictionary. Capture holds Dictations
and Insights. App holds Chat and Terminal in the saved section order,
and one Settings row sits at the foot of the column behind a hairline. A Search row with its ⌘F key cap, except on Settings
where the key finds a setting, tops the column under the logo; there is no greeting. Counts are gray metadata accessories
on the right (Meetings, folders, Dictations, Dictionary). The row under
the pointer swaps its count for the key cap of its View menu item, ⌘1 to ⌘7 counted
from the top row, and its tooltip names the key. A moved row takes the number of its
new place, and a moved section takes its rows with it. The View menu is rebuilt from the same list, so a hint always works. The collapsed rail keeps the section order with the keys in its tooltips.

### Responsive sidebar

Below 760 points at actual size (compared in unzoomed points through `rem(760)`) the dashboard window switches to its compact sidebar. It starts as the 68 point icon rail whatever the regular collapse choice is. Opening it from the rail shows the full 196 point sidebar as an overlay above the detail on a `backgroundRaised` surface with a `listBorder` trailing edge and the floating shadow, over a black scrim at `TranscriberTheme.opacityStrong` (0.60). The detail keeps its width and does not reflow. The overlay closes on a click or tap outside it, its close button, Escape, Control-Command-S, choosing a destination, and the window growing past the breakpoint. Focus moves to the selected row of the overlay on open, stays inside it, and returns to the rail button on close unless a destination was chosen. The regular inline column and rail are unchanged above the breakpoint, and the regular collapse choice is remembered across a compact round trip. The model is `DashboardSidebarPresentation`, the overlay is `DashboardSidebarOverlay` and the dismissal is the shared `TranscriberOverlayDismissLayer`. Control-Command-S toggles the sidebar in both modes, from the View menu's Show Sidebar or Hide Sidebar item, and the toggle tooltips and the Command-K panel row show the key. See the Sidebar, Sidebar overlay and Overlay dismiss layer component entries.

### Reorderable sidebar

Navigation destinations move within their own section in expanded and icon-only
layouts. A row drag shows no insertion line over a row of another section, and
Move up / Move down step within the section. Drag a row to the upper or lower
half of another row and an accent-colored insertion line marks the boundary.
Meetings moves as one destination, and the line stays outside that group.
Folder drags remain a separate interaction. Only a completed drop changes the
locally saved order. Reordering does not select a destination or reset the
composer draft.

The Library, Capture and App headings also drag whole sections. The whole block
is the drop target, and the pointer's half places the same capsule mark above or
below it that a row uses. App carries Chat, Terminal and the model preparation
card wherever it stands. Search, Start meeting and the header stay at the top,
and only Settings stays pinned at the foot. The first drawn heading carries the
top scroll mark, and row reveal and rail scrolling follow the shown order.
Number keys, the View menu, the Shortcuts page and rail tooltips count the shown
destinations from top to bottom, so Chat is Command-1 when App is first.
Terminal keeps its direct window action and Settings keeps Command-comma.

Heading menus and the menus of movable rows offer Move section up, Move section
down and Reset sidebar order. Headings also take keyboard focus and offer
VoiceOver actions with a drag hint. Moves use the shared navigation motion and
respect Reduce Motion. Reset stores an empty value and restores both rows and
sections. Section tokens live beside row tokens in `dashboard.sidebar.order.v1`.
A value without them keeps Library, Capture, App, and unknown, repeated or
missing tokens never drop a section.

The custom sidebar drag types (`com.skilled.transcriber.sidebar-tab` and
`com.skilled.transcriber.sidebar-section`) must be declared in the packaged
app’s `UTExportedTypeDeclarations`, not just constructed in Swift. Folder and
meeting drags keep `app.transcriber.local-filing`. The distinct payloads keep
row, section, folder and meeting marks from appearing for one another, while
rows inside a section keep their own drops. Without the bundle declarations
macOS can start a drag but fail to recognize its drop targets. Verify
registration and actual pointer drops in the installed app, not only order logic.

### What's New tour

The 0.8.6 tour introduces Chat, live dictation, Quill, Cotypist,
app formatting, meeting screen recording, global search, new ASR models, and
cleanup model updates. Failure recovery stays out of the promotional tour.
Use Quill's bundled feather; other cards use
the corresponding feature's system symbol. Resolve custom artwork once rather
than loading it during geometry updates. Both sidebar layouts expose the same
Chat and Search spotlight targets.

Tour navigation changes destinations only; it does not enable recording,
download models, accept model terms, or alter settings. Missing controls retain
a centered, navigable card. Activate after the dashboard's first ordered layout,
retain subpixel geometry guards, and cancel Settings/Models scrolls when the
target or destination changes. Scrolling is nonanimated, including with Reduce
Motion. Verify cold presentation, rapid Next/Back, empty libraries, narrow
windows, and all themes in the installed app.

---

## 11. QUILL CONVERSATION ANSWERS

The Dashboard & Notch specimen includes Quill's content-sized answer state using
the existing feather asset. The panel width and origin match the visible notch
bar, with 16pt padding, a 10pt question/answer gap, and a 26pt footer separated by
12pt. Height is bounded to 96–420pt; longer answers scroll. Question text uses
12pt helper typography and answers use 14pt body with the shared Markdown renderer.
Copy confirms success; Follow up starts hands-free capture; the shortcut retains
hold/release semantics. Dismiss clears active context and New conversation starts
fresh. Background recognition does not display partial text while recording.

---

## 12. GLOBAL SEARCH

Sidebar Search and the app's ⌘F command open a single search panel above the
current dashboard, except on Settings, where ⌘F focuses the settings search and
⇧⌘F still opens the panel. Keep the underlying page and chat draft mounted. Use a native
text field for composition, paste, dictation and undo; Up/Down selects a result,
Return opens it and Escape closes the panel. The field is a bare 48pt search bar
with a 14pt query and a scope chip on its right ("All kinds ▾") that picks All, one
content class or People; it replaces the chip row, so nothing wraps or scrolls sideways.
Date range and app filters narrow the same shared search service; the date range is
an action panel page and the app filter row shows only after "Filter by app…" or
while it filters. Results group under a gray header per class. Rows are one line
in the shared list row: the class icon, the title, the excerpt with tinted matches,
then source app, a Text only tag and the timestamp as gray accessories. A click
selects and a double click opens. The 38pt action bar ends the panel with the count
("3 results"), the Return action, Actions ⌘K and Close esc; the action panel offers
Open, the person and paging actions, Filter by app and Search in / Date range pages.
A bounded result list explicitly labels its 100-result cap.
Opening re-resolves the source: meetings and chats use their existing destinations,
and short writing records have a
selectable text preview with a Copy action. The panel refreshes its bounded query
while visible and retains selection across incoming results.

### Search availability

Global search keeps verified matches usable when another source cannot be read.
A compact helper-text row names unavailable content types with a quiet Retry
button; it does not replace the results list. Empty partial responses say no
verified matches are available rather than claiming the history has no matches.
Opening an unavailable or deleted item reports that state in the same row while
preserving the other results. Use existing semantic text colors and 12pt helper
typography for this row.

### Meeting people

The Meetings browser uses the header, columns and people controls described under [Folder browser](#folder-browser). The header bar offers Move, Open meeting, Ask and Actions, and gives up Ask and then Move in a tight window. Command-K opens the action panel and Command-J opens chat.

Meetings includes a People tab for browsing people and reviewing possible
duplicates. Duplicate review uses the adaptive warning color for a subtle amber
surface, border, and evidence label. Global search also offers People alongside
the other content categories. Selecting a person opens their associated meetings,
including with no text query. Meeting notes end with a compact list of other meetings with shared
people. Calendar associations indicate invitations rather than verified attendance.
The People popover allows a name to be entered directly and offers an explicit
Find participants action. Suggestions appear as compact person rows and require
the user to add or dismiss them. The app validates evidence before suggesting a
name. Helper text discloses provider sharing and partial meeting coverage.

---

## 13. ABOUT PRIVACY CONTROL

About has no analytics switch or Privacy card: the fork sends no network
analytics. Automatic issue-reporting prompts remain a separate setting in the
Support group; do not add an analytics control to About without an operator
decision.

---

## 14. TIMELINE PRIVACY MODE

Place a compact, labelled Privacy switch with an eye-slash symbol at the trailing
edge of the filter row below Timeline search. Use the canonical `private_mode`
setting and shared switch accent; narrow layouts move trailing controls below the
origin/app filters. When on, show a wrapping 12pt note: "Only meetings and their recordings are saved on this Mac. Cotypist is paused." The help text
adds that switching clears temporary chats, that history from other devices still syncs
and that cloud providers still receive the audio and text they are used for. Default off; local only.

### Chat meeting context

The composer uses “Choose meetings” when no meeting is selected. The scope picker
keeps All saved meetings, Folder and Specific meetings; general new drafts open
on Specific meetings with no checked rows. Individual selections can be cleared
without broadening to the archive. Optional date fields stay within saved history
through today. An unused draft in a meeting document/folder shows that local
context; explicit choices, typed drafts and existing chats remain stable.

Attachment originals stay in place. The selected provider receives images and
only the document pages requested through tools; on-device Gemma reads document
text locally. Keep this disclosure at the shared 12pt helper-text size.

### New-feature discovery badges

Use one compact, static `New` tag beside a major feature entry or setting,
not every new control. It is the neutral `TranscriberBadge`: 11pt medium primary text
on the Graphite surface fill, 6pt horizontal and 2pt vertical padding, in the
small rounded tag. It never takes the accent blue. It has no shadow,
animation or hit target; the parent control retains its normal click behavior.
Badges disappear independently after feature interaction and stay dismissed across
relaunches. Scrolling, rendering and the guided tour do not dismiss them. The
0.8.6 introductions are Chat, Granola import, Cotypist, live dictation
and App Formatting. Quill predates this release and does not receive a New badge.

### Timeline presentation

The Timeline and Dictations pages are keyboard lists with no page title: the
bare search bar tops the page, with the activity chip beside it on the Timeline
and the "All apps" chip on Dictations, and the first row sits right under the
gray figure line ("0 day streak  93 words dictated  73 avg WPM", figures in white).
Rows are one 36pt line with the time in a 56pt column of tabular figures on the
left and the app and kind as gray tags on the right; Dictations rows have no
icon. The action bar heads the page, above the search bar, with Paste into the
app that was in front (Paste to front app when none is known) ⌘↵, Return, Ask
and Actions.
The activity menu shows its selected value without a separate visible label;
retain its accessible name. The figures of that line open the Insights
sections, and Insights also stands as a Capture sidebar row, Command-6 in the
default order. Saved sidebar orders keep it while preserving the other
positions.

Timeline does not display the inline iCloud companion/setup/status card. The
app formatting invitation and, on Dictations, the iPhone sync invitation show as
one notice in the action bar, one at a time, and closing either is saved. Keep
the compact header sync control and Settings → General sync setup, status and
recovery actions available. Background sync behavior and saved preferences are
unchanged. Accent labels and tinted actions use the shared 6:1 `accentText` role;
never use the raw saved accent as a label color on a neutral surface.

#### Floating surface references

- Alerts and floating notices follow Untitled UI Alerts at https://www.untitledui.com/react/components/alerts and Radix Alert Dialog at https://www.radix-ui.com/primitives/docs/components/alert-dialog.
- Capture and indicator toggles follow Untitled UI Toggles at https://www.untitledui.com/react/components/toggles, React Aria ToggleButtonGroup at https://react-spectrum.adobe.com/react-aria/ToggleButtonGroup.html and Ark UI Segment Group at https://ark-ui.com/react/docs/components/segment-group.
- The meeting overlay follows Untitled UI Modals at https://www.untitledui.com/react/components/modals and React Aria Dialog at https://react-spectrum.adobe.com/react-aria/Dialog.html.
- Actions follow Untitled UI Buttons at https://www.untitledui.com/react/components/buttons, shadcn/ui Button at https://ui.shadcn.com/docs/components/button and Untitled UI Tabs at https://www.untitledui.com/react/components/tabs.

