---
title: "Feature Research: Skilled Transcriber component library - audit, background and proposal"
description: "Audit of every reusable UI element in the Skilled Transcriber fork, background research on atomic design, design tokens and coded design systems, and a proposed SwiftUI component and design system setup with a phased migration."
trigger_phrases:
  - "Skilled Transcriber component audit"
  - "atomic design swiftui"
  - "design token tiers"
  - "component library proposal"
importance_tier: "important"
contextType: "research"
---
# Feature Research: Skilled Transcriber component library - audit, background and proposal

Audit, background research and a proposed setup for one tiered SwiftUI component library in the Skilled Transcriber fork.

<!-- SPECKIT_TEMPLATE_SOURCE: research | v1.0 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

- **Research ID**: RESEARCH-061
- **Feature/Spec**: `spec.md` (Skilled Transcriber component library and design system setup)
- **Status**: Complete
- **Date Started**: 2026-12-13
- **Date Completed**: 2026-12-13
- **Researcher(s)**: Claude, dispatched by the orchestrator
- **Reviewers**: The operator, pending
- **Last Updated**: 2026-12-13

**Related Documents**:
- Spec: `spec.md`
- Readable summary: `scratch/proposal.html`
- Reproducible audit: `scratch/audit.sh`
- Style reference: `transcriber-app/design-system/styles/raycast/DESIGN.md`
- Role map: `transcriber-app/design-system/styles/mapping.md`
- Design-system overview: `transcriber-app/design-system/README.md`
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:investigation-report -->
## 2. INVESTIGATION REPORT

### Request Summary
The operator wants a component library of the buttons, inputs, pills, cards and other parts used across the Skilled Transcriber app, so a shared look is edited in one place and the app stops growing isolated one-off versions of reused parts. The request asks for a code audit, research on atomic design, design tokens and coded design systems, a proposed setup for this SwiftUI codebase, and a phased spec packet. No app code changes.

### 2.1 Method

Scope: the app target `transcriber-app/native/sources/native-app/`, at the working tree on 2026-12-13, 413 Swift files. The audit starts from the 91 files that declare a `View` or `ViewModifier`, excludes the theme, the shared style and token files, and excludes the nine prefixes that `ui-polish-convention-tests.swift` already names (notch, Time Turner, permission guides, computer-use question, Models page, floating panels, dictation and recording indicators, the exported share card). That leaves 70 screen and layout files, called the main-window set below.

This is deliberately the same scope the existing convention suite enforces, so every count is a count the new suite can ratchet. A Python or grep count over every file would include the style files and the exempt surfaces and would overstate the work.

Exact commands run from the app sources folder:

```sh
rg --files -g '*.swift' | wc -l
# 413

rg -l 'struct [A-Za-z0-9_]+[^:]*: (View|ViewModifier)' -g '*.swift' | wc -l
# 91

rg -n '\.buttonStyle\(\.Skilled Transcriber\(' -g '*.swift' | wc -l
# 165

rg -n '\.buttonStyle\(\.plain\)' -g '*.swift' | wc -l
# 76

rg -n 'TranscriberBadge\(' -g '*.swift' -g '!control-styles.swift' | wc -l
# 15

rg -n '\.transcriberCard\(' -g '*.swift' -g '!control-styles.swift' | wc -l
# 1

rg -n 'Color\(hex:|Color\((white|red):|Color\.(white|black)|NSColor\.' -g '*.swift' -g '!theme.swift' | wc -l
# 161

rg -n '0x[0-9A-Fa-f]{6,8}' -g '*.swift' -g '!theme.swift' | wc -l
# 23
```

The per-file table, the totals and the distinct values come from one reproducible script:

```sh
bash specs/system/010-app-fork-improvements/061-component-library/scratch/audit.sh
```

Its header states the file set and its exclusions. It counted per file, using `rg -c`, for five patterns:

| Pattern | What it counts |
|---|---|
| `(\.font\(\.system\(size:\|TranscriberTheme\.font\(size: *[0-9])` | fixed system font sizes plus literal theme font sizes |
| `cornerRadius: *(rem\()?[0-9]` | corner radius literals |
| `\.padding\((\.[a-zA-Z]+, *)?(rem\()?[0-9]` | padding literals in point form |
| `spacing: *(rem\()?[0-9]` | stack spacing literals |
| `Color\(hex:\|Color\((white\|red):\|Color\.(white\|black)\|NSColor\.` | raw color expressions |

Counting limits, stated up front:
- `.font(.system(size:))` also sizes SF Symbols, so part of the font count is glyph sizing, not text. Whether each site is text or glyph was not classified one by one.
- A `Button` without its own `.buttonStyle` may inherit a style from a container, so `Button` minus styled sites is not a count of unstyled buttons.
- The color count finds expressions and named system colors, not every way a color can be written. A `0x` hex value passed to `Color(hex:)` is counted once as a color expression, not once per occurrence of the hex text.
- Regex counts find recipes, not intent. Every look-alike named in section 2.5 was opened and read.
- The 27 published gallery pictures come from `transcriber-app/assets/screenshots/components/index.md`, which was written against an earlier commit; the render suite itself has 28 gallery builders today. The catalog phase must regenerate the index rather than trust the count in either place.

### 2.2 Current Behavior: the system that exists

The app is not starting from zero. It already has:

| Layer | What exists | Where |
|---|---|---|
| Tokens | The warm background ladder (deep, base, raised, hover), surfaces, borders, three text inks, the neutral Mist accent and its tints, semantic hues, a 9-size type ramp (11, 12, 13, 14, 16, 18, 20, 24, 32), an 8-step spacing scale (4, 6, 8, 12, 16, 20, 24, 32), 4 radii (6, 8, 16, 20), 6 opacities, zoom-aware `TranscriberMetrics` | `theme.swift` |
| Button style | `TranscriberButtonStyle` with 8 kinds (primary, recording, secondary, raised, tinted, destructive, destructiveTinted, quiet), 3 shapes, depth and press compression, `.buttonStyle(.Skilled Transcriber(...))` shorthand | `control-styles.swift:85` |
| Field | `transcriberField(...)` modifier with boxed, bare and search chrome | `control-styles.swift:551` |
| Badge, card | `TranscriberBadge` with 5 tones; `transcriberCard(inset:)` | `control-styles.swift:615`, `:676` |
| List kit | `TranscriberKeyCap`, `TranscriberShortcutHint`, `TranscriberListRow`, `TranscriberSelectionPlate`, `TranscriberListAvatar`, `TranscriberListSectionHeader`, scope chip, search bar line, `TranscriberActionBar`, `TranscriberActionPanel` | `list-components.swift` |
| Other shared parts | `TranscriberSearchField`, `TranscriberSearchBar`, `TranscriberEmptyState`, `TranscriberSegmentedSwitch`, `TranscriberKeyedSegments`, `TranscriberSettingControl`, `SettingsRow`, `SettingsGroup`, `SettingsDivider`, `SettingsNote`, `NewFeatureBadge`, `PageTitle`, `PageHeader` | their own files |
| Catalog | The screenshot reference render suite draws every screen and 27 published component galleries from fixture data, and a contact sheet shows them on one page. Most galleries show resting and disabled looks only; the field also shows focus through its `isFocused` input, but hover and press stay private state | `tests/transcriber-tests/screenshot-reference-render-tests.swift`, `transcriber-app/assets/screenshots/` |
| Enforcement | `UIPolishConventionTests` (13 rules: no bordered buttons, accent text roles, no raw state hues on text, Skilled Transcriber empty state, Skilled Transcriber field, 11 pt floor, no focus ring on search fields) and `TranscriberModeStyleTests` (theme values match `mapping.md`) | `tests/transcriber-tests/ui-polish-convention-tests.swift` |
| Docs | Style Reference (`styles/raycast/DESIGN.md`), role map and ledgers (`styles/mapping.md`), a long narrative `README.md`, a component index table in `assets/screenshots/components/index.md` | `transcriber-app/design-system/` |

So the gap is not the absence of a system. It is that the system covers the color roles well, covers controls partly, and leaves layout values, headers, cards, notices and badges to each screen.

### 2.3 Audit: shared component adoption

Call sites count constructor or modifier uses, excluding the file that defines the component. "Files" counts distinct call-site files.

| Element | Shared version and line | Call sites (files) | One-off look-alikes found |
|---|---|---|---|
| Buttons | `TranscriberButtonStyle` at `control-styles.swift:85`, used through `.buttonStyle(.Skilled Transcriber(...))` | 165 (53) | 76 `.buttonStyle(.plain)` app-wide, 58 of them in the main-window set; 3 private button styles: `SidebarRowButtonStyle` (`sidebar-view.swift:1071`), `SidebarHeaderButtonStyle` (`sidebar-view.swift:1083`), `InsightsStatButtonStyle` (`stats-header-view.swift:119`); a hand-copied button depth lip in `meetings-today-overview.swift:421` |
| Text buttons | `TranscriberTextButton` at `control-styles.swift:451` | 9 (3) | many `.plain` text buttons among the 58 above |
| Icon buttons | none | 0 | icon-only buttons are `.Skilled Transcriber(.quiet)` or `.plain` with their own frame and symbol size; no shared hit target or glyph size |
| Key caps | `TranscriberKeyCap` at `list-components.swift:117`; `TranscriberShortcutHint` at `:145` | 4 (2); 15 (7) | an inline text hint at `meeting-chat-view.swift:627` ("Cmd Return Send, Return New line") |
| Badges | `TranscriberBadge` at `control-styles.swift:615` | 15 (8) | `ModelsStatusChip` (`models-list-layout.swift:240`) repeats the badge recipe with a status dot; `SyncOriginBadge` (`sync-origin-display.swift:53`); `DictionaryWordChips` (`dictionary-view.swift:1149`); `MeetingSpeakerSuggestionChips` (`meeting-speaker-assignment-view.swift:808`) |
| Pills and chips | no generic pill; `TranscriberScopeChipLabel` (`list-components.swift:379`) and `.transcriberScopeChip()` | 11 (10) | 27 raw `Capsule()` shapes in 17 files; the filter chip is a tinted capsule button, not a shared chip view |
| Toggles | none landed; native `.switch` plus `FormSwitchSize` | 3 `.switch`, 2 `.checkbox` | `TimelineStatlineSwitchStyle` (`timeline-view.swift:861`); `TranscriberSwitchStyle` exists only in the recovery tree, with 4 call sites there |
| Text fields | `transcriberField` at `control-styles.swift:551` | 13 (11) of 29 `TextField` sites | 3 raw in-window fields: `meeting-detail-view.swift:3090`, `sidebar-view.swift:849`, `shortcuts-view.swift:1119`; 5 `TextEditor` sites with no shared editor chrome |
| Search fields | `TranscriberSearchField` at `search-bar.swift:84`; `TranscriberSearchBar` at `:214` | 5 (5); 10 (8) | none; this is the strongest shared molecule in the app |
| Menus and pickers | `.transcriberScopeChip()` for scope menus | 11 (10); 35 `Menu` in 19 files, 7 `Picker` in 6 files | every other `Menu` and `Picker` label is drawn at its site |
| List rows | `TranscriberListRow` at `list-components.swift:209` | 8 (7) | 15 `*Row*` view structs in 11 files, 14 outside the shared kit: `ActivityRowView`, `ModelsListRow`, `SettingsSectionRow`, `SearchMeetingRow`, `SearchDictationRow`, `DictionaryWordRow`, `DictionaryEditRow`, `DictionarySuggestionRow`, `TimelineVidshotRow`, `ICloudLinkedDeviceRow`, `PermissionGuideAppRow`, `AccessibilityPermissionDragRowView`, `TimelineRowActionButton` and `SidebarRowFeedback` (a modifier) |
| Section headers | `TranscriberListSectionHeader` at `list-components.swift:362`; `SettingsSectionHeading` at `settings-row-layout.swift:145` | 13 (11); 4 (1) | `ShortcutsColumnHeader` (`shortcuts-view.swift:195`) |
| Pane headers | none | 0 | `ModelsPaneHeader` (`models-list-layout.swift:373`) and `PeoplePaneHeader` (`person-voice-detail-view.swift:143`) are the same header written twice and already drifting: title bottom padding 2 vs 4, subtitle ink tertiary vs secondary |
| Cards and panels | `transcriberCard(inset:)` at `control-styles.swift:676` | 1 (1), `about-view.swift:206` | 18 raised or surface fills inside a rounded rectangle in the main-window set, 28 app-wide; 6 custom `Card` or `Tile` views (`StatCard`, `InsightsStatTile`, `TodayCardView`, `DictationFormattingSetupCard`, `IPhoneBridgeCard`, `DictionaryWordTile`); 3 custom panel views |
| Toasts and notices | a toast is a string on `TranscriberActionBar` | 6 action bars | 4 separate notice views: `ActivityNoticeView` (`activity-list-layout.swift:430`), `ModelsUpdateNotice` (`models-list-layout.swift:425`), `PeopleErrorNotice` (`people-view.swift:1060`), `MeetingPreparationBanner` (`meeting-preparation-banner.swift:6`) |
| Empty states | `TranscriberEmptyState` at `empty-state.swift:7` | 10 (7) | none; `ContentUnavailableView` is already banned by a test |
| Action bar | `TranscriberActionBar` at `list-components.swift:463` | 6 (6) | none |
| Action panel | `TranscriberActionPanel` at `list-components.swift:703` | 5 (5) | `ActivityActionPanelOverlay` (`activity-list-components.swift:257`) wraps the panel for one screen |
| Players | `MeetingPlayButtonStyle` (`meeting-recording-player-view.swift:691`) | 1 file | speaker sample playback draws its own controls |
| Avatars | `TranscriberListAvatar` at `list-components.swift:346` | 1 (1) | `ModelsGlyph` initials fallback (`models-list-layout.swift`) |
| Tooltips | native `.help(...)` | 217 (56) | not a component problem; the native tooltip is right on macOS |
| Dividers | `SettingsDivider` at `settings-row-layout.swift:84` | 121 (1) | 60 raw `Divider()` calls in 32 files and 24 hand-built 1 pt `Rectangle` hairlines in 15 files |

The shape of the gap is now plain. The app has a strong color system and a strong button style, but it has no shared icon button, no shared pill or chip, no landed switch, no shared pane header, no shared notice, and a card modifier with one caller. Those are the six places where "reused thing" and "one-off thing" cannot be told apart today.

### 2.4 Audit: raw values outside the theme

Main-window set only, the 70 files defined in section 2.1.

| Raw value | Count | Distinct values in the main-window set | Tokens available |
|---|---|---|---|
| Fixed system font sizes (`.font(.system(size:))`) | 163 | 16 distinct sizes: 11, 11.5, 12, 13, 14, 15, 16, 18, 21, 24, 26, 28, 30, 32, 40, 58 | 9 named sizes in `TranscriberTheme` |
| Literal theme font sizes (`TranscriberTheme.font(size: N)`) | 252 | same 16 sizes | same |
| Corner radius literals | 75 | 12 radii: 1, 2, 3, 4, 5, 6, 8, 10, 12, 14, 18, 20 | 4: 6, 8, 16, 20 |
| Padding literals | 335 | 24 numeric values: 1, 1.75, 2, 3, 4, 5, 6, 8, 9, 10, 12, 13, 14, 16, 18, 20, 24, 26, 28, 30, 40, 48, 64, 84 | 8 spacing steps |
| Stack spacing literals | 444 | 16 values: 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 12, 16, 20, 24, 28 | 8 spacing steps |
| Raw color expressions | 30 | not enumerated; mostly `Color.white` / `Color.black` opacity and a few hex values | color roles exist |
| Total | **1,299** | | |

The 163 fixed system sizes are concentrated in `settings-view.swift` 26, `meeting-detail-view.swift` 16, `sidebar-view.swift` 12, `onboarding-view.swift` 11 and `dictionary-view.swift` 10, with the rest spread across the other screen files. App-wide outside the theme file, independent of the main-window set: 38 `Color(hex:)` calls, 23 raw `0x` hex literals, and 161 lines matching a raw color or `NSColor` pattern. The difference between the 30 in the main-window set and the 161 app-wide is the exempt surfaces and AppKit controllers, which draw their own fixed chrome.

The 30 main-set color expressions sit in 14 files: `cotypist-setup-guide-controller.swift` 6, `feature-tour-view.swift` 5, `meeting-chat-view.swift` 3, `local-storage-usage-view.swift` 3, `insights-view.swift` 2, `timeline-view.swift` 2 and `meeting-recording-player-view.swift` 2, with one each in eight more. The 23 hex literals outside the theme are 15 in `floating-indicator-controller.swift` (an exempt fixed surface), 5 in `accent-palette.swift` (the contrast helper's black and white checks) and 3 in `local-storage-usage-view.swift` (storage category colors).

Readings:

1. **Color is already governed.** Only 30 raw color expressions remain in the main-window set, because the existing convention tests ban the riskiest patterns. The lesson for this packet is that a test per rule works here.
2. **Layout and type are not governed at all.** No rule covers sizes, radii, padding or spacing, and that is where the drift is: 1,269 of the 1,299 literals are font, radius, padding or spacing.
3. **The system files themselves use literals.** `TranscriberKeyCap` hard-codes a 4 pt radius and 5 pt padding, `TranscriberBadge` 6 and 2 pt padding and 11 pt type, the scope chip a 6 pt radius and 22 pt height, list rows 36 pt and 10 pt gaps. These are component decisions with no names. That is the missing component-token tier.
4. **Missing roles show up as repeats.** A 15 pt title recurs at 9 main-window sites, four of them pane headers, and radii 10, 12 and 14 recur at 29 sites. Both point to roles the scale does not name. The theme's named ramp stops at 24 except for `largeTitle` 32, while screens use 26, 28, 30, 40 and 58.
5. **The top ten files carry 737 of the 1,299 literals (57 percent).** A screen-by-screen sweep is tractable if it starts there.

### 2.5 Worst offenders

By raw literal count in the main-window set (font, radius, padding, spacing, color):

| File | Total | Font | Radius | Padding | Spacing | Color | Note |
|---|---:|---:|---:|---:|---:|---:|---|
| `insights-view.swift` | 114 | 31 | 17 | 15 | 49 | 2 | 14 pt card radius at `:244`, `:253`, `:539`, `:606`, `:1070` (card token is 16); 3 and 5 pt skeleton radii at `:277`, `:544`, `:545`; 12 pt card at `:692` |
| `settings-view.swift` | 112 | 33 | 3 | 18 | 57 | 1 | 57 spacing literals; 121 `SettingsDivider` sites |
| `meeting-detail-view.swift` | 109 | 37 | 2 | 36 | 34 | 0 | raw title field at `:3090` |
| `onboarding-view.swift` | 96 | 48 | 1 | 22 | 25 | 0 | 48 font literals; a modal flow, so the lowest-risk place to start |
| `meeting-chat-view.swift` | 95 | 16 | 7 | 29 | 40 | 3 | hand-built card with a 12 pt radius, fill, clip and stroke at `:984` to `:986`; a 5 pt chip radius at `:872`; 27 tooltips |
| `dictionary-view.swift` | 58 | 20 | 2 | 20 | 15 | 1 | word rows, chips and tiles; 8 and 10 pt glyph sizes at `:1335` and `:1065` |
| `shortcuts-view.swift` | 44 | 12 | 7 | 11 | 14 | 0 | its own column header and a raw field at `:1119` |
| `sidebar-view.swift` | 40 | 21 | 1 | 7 | 11 | 0 | 2 private button styles and a 15 pt pane title at `:406` |
| `meetings-today-overview.swift` | 35 | 11 | 5 | 8 | 10 | 1 | a hand-copied button depth lip at `:421` to `:424` |
| `people-view.swift` | 34 | 9 | 0 | 16 | 9 | 0 | 16 padding literals; `PeopleErrorNotice` and monograms |
| `person-voice-detail-view.swift` | 34 | 9 | 4 | 12 | 8 | 1 | ties with People; an 11.5 pt font at `:254`; `PeoplePaneHeader` at `:143` |

The last two tie at 34, so the table names eleven files. The ten highest totals still carry 737 literals, because the tie is the tenth value.

Named look-alikes worth fixing first, because each one is a second copy of a shared part:

- `models-list-layout.swift:240` `ModelsStatusChip`: a `TranscriberBadge` clone with a status dot.
- `models-list-layout.swift:373` and `person-voice-detail-view.swift:143`: one pane header written twice, already drifting.
- `meetings-today-overview.swift:421` to `:424`: a copy of the button depth lip with `Color.white.opacity(0.05)` instead of `TranscriberControlDepth`.
- `meeting-chat-view.swift:984` and `dictation-formatting-settings-view.swift:282`: hand-built cards at 12 pt radius.
- `insights-view.swift:244` and `:1070`: cards at 14 pt radius while `transcriberCard` uses 16.
- `timeline-view.swift:861` `TimelineStatlineSwitchStyle` next to the unlanded `TranscriberSwitchStyle`, which already has a compact size for exactly this switch.
- `sidebar-view.swift:1071` and `:1083`, `stats-header-view.swift:119`, `meeting-recording-player-view.swift:691`: four private control styles that a style protocol with a size enum should absorb.
- `activity-list-layout.swift:430`, `models-list-layout.swift:425`, `people-view.swift:1060`, `meeting-preparation-banner.swift:6`: four notices where one `TranscriberNotice` model would do.
- `person-voice-detail-view.swift:254`: an 11.5 pt font, the only fractional size left.
- `shortcuts-view.swift:195`: a third section header style.

### Key Findings
1. **The foundation is good, the coverage is thin**: color roles and the button style are mature; layout values, headers, cards, notices and badges are left to each screen.
2. **The component-token tier is missing**: components hard-code their own sizes, so neither a screen nor a test can tell a shared value from a one-off.
3. **The catalog and the test pattern already exist**: the render suite and `UIPolishConventionTests` are the two pieces the proposal extends, not replaces.
4. **The convention suites read only the top folder of the app target** (`FileManager.contentsOfDirectory` at `ui-polish-convention-tests.swift:67`). Moving components into a subfolder without changing that would silently hide them from every rule.
5. **`TranscriberSwitchStyle` is ready but stale**: its doc comment says the on track is Success Green, while `TranscriberTheme.toggleAccent` is now Ash (`0x9C9C9D`).
6. **Naming is already role-based and should stay that way**: `TranscriberButtonStyle`, `TranscriberListRow` and `TranscriberNotice` describe what a thing is for. Atomic tier names belong in folders and dependency rules, never in type names.

### Recommendations

**Primary Recommendation**:
- Setup A in section 6: tokens stay in Swift and split into three tiers inside `TranscriberTheme`; components are SwiftUI style protocols first (ButtonStyle, ToggleStyle, LabelStyle, plus a field style), with variants and sizes as enums; they live in a `design-system/` folder inside the app target; the render suite becomes a full component sheet; a new convention suite enforces it with a ratchet baseline; one doc page per component; migration screen by screen with screenshot diffs.

**Alternative Approaches**:
- Setup B, a separate SwiftPM target: the strongest boundary, at the cost of `public` everywhere and moving the zoom and font plumbing. Worth revisiting after phase 006.
- Setup C, tokens generated from DTCG JSON: one source for Swift, HTML and docs, at the cost of a Node build step for a one-platform, one-theme app.
<!-- /ANCHOR:investigation-report -->

---

<!-- ANCHOR:executive-overview -->
## 3. EXECUTIVE OVERVIEW

### Executive Summary
Skilled Transcriber already has a well-tested color system and a solid button style, but layout values, type sizes and most composite parts are written per screen. The audit counts 1,299 raw layout and type literals in 70 screen files, 16 font sizes where the theme names 9, and one shared card modifier used once against 18 hand-built rounded surfaces in those files (28 app-wide).

The recommendation is to keep everything in Swift, give `TranscriberTheme` three explicit token tiers, rebuild each reusable part as a SwiftUI style or small view with variant and size enums, and extend the two things that already work: the screenshot render suite becomes a full component sheet, and the convention tests gain raw-value and look-alike rules. A ratchet baseline lets enforcement start on day one without a big-bang rewrite: counts may fall, never rise.

Atomic design is used as a sorting aid for folders and phases, not as type names, which avoids the main critique of the method.

### Architecture Diagram

```text
 TOKENS                         COMPONENTS                        SCREENS
 +----------------------+       +---------------------------+     +--------------+
 | Primitive palette    |       | Atoms (styles + views)    |     | Meetings     |
 | 0x110F0D, 0xE6E6E6.. |--+    | ButtonStyle, ToggleStyle, |--+  | Chat         |
 +----------------------+  |    | field, badge, key cap     |  |  | Settings     |
 +----------------------+  +--> +---------------------------+  +->| People ...   |
 | Semantic roles       |  |    +---------------------------+  |  +--------------+
 | backgroundRaised,    |--+    | Molecules: row, header,   |--+        ^
 | textSecondary, ...   |  |    | search bar, notice, menu  |  |        |
 +----------------------+  |    +---------------------------+  |        | templates:
 +----------------------+  |    +---------------------------+  |        | transcriberPage,
 | Component tokens     |--+    | Organisms: action bar,    |--+        | list shell
 | badge.padH, row.h .. |       | action panel, player, card|           |
 +----------------------+       +---------------------------+           |
        ^ convention tests + ratchet baseline     ^ render sheet + contact sheet
```
<!-- /ANCHOR:executive-overview -->

---

<!-- ANCHOR:background -->
## 4. BACKGROUND RESEARCH

### 4.1 Atomic design and its critiques

Brad Frost defines five stages: **atoms** (the smallest functional pieces, such as labels, inputs and buttons), **molecules** (small groups of atoms working together, such as a search form of a label, input and button), **organisms** (distinct interface sections such as a header), **templates** (page layouts that show content structure) and **pages** (templates filled with real content, which test whether the system holds). He calls it "not a linear process" but "a mental model to help us think of our user interfaces as both a cohesive whole and a collection of parts" ([chapter 2](https://atomicdesign.bradfrost.com/chapter-2/)).

Frost also addresses naming directly. He reports that a GE design team replaced the chemistry labels with "Principles, Basics, Components, Templates, Features, and Applications" and says "whatever taxonomy you choose to work with should help you and your organization communicate more effectively" ([chapter 2](https://atomicdesign.bradfrost.com/chapter-2/)). His 2015 response to a critique repeats the point: the scheme's value is its built-in order, but a team should settle on a vocabulary that fits it ([Frost, 2015](https://bradfrost.com/blog/link/where-atomic-design-fell-short/)).

Known critiques:
- **Fuzzy boundaries.** The molecule and organism levels cause most of the confusion at scale, and it is unclear where an organism becomes a template. A design lead argues that the "ambiguity of the naming conventions" is the main failure at enterprise scale, and that atoms in practice are better understood as tokens and styles (colors, spacing, icons) than as buttons ([MentorCruise](https://mentorcruise.com/blog/why-atomic-design-fails-in-enterprise-design-systems/)).
- **Taxonomy over payoff.** "Is this an atom or a molecule?" is a question that can consume meetings without changing a single pixel. The critique above proposes Styles, Components and Patterns as a less ambiguous vocabulary.
- **Frost's defense.** He agrees the labels are a means, not the point, and that a team's own vocabulary is legitimate.

What Skilled Transcriber should take: use the five stages to sort folders and phases and to decide what may depend on what (an atom never imports a molecule), but name types by role (`TranscriberButtonStyle`, `TranscriberListRow`), never by tier (`AtomButton`). Templates already exist as `transcriberPage(wide:)` and the list screen shell; pages are the screens.

### 4.2 Design token tiers and the W3C format

The W3C Design Tokens Community Group format ([Format Module, latest published 2025.10](https://www.designtokens.org/TR/2025.10/format/)) defines a JSON file in which any object with a `$value` is a token. `$type` declares its type and tools "MUST NOT attempt to guess the type of a token by inspecting the contents of its value". `$description` explains its purpose. `{group.token}` aliases one token to another, and tools must detect circular references. Types include color, dimension, font family, font weight, duration, cubic Bezier and number, plus composites such as border, shadow, transition and typography. The draft fetched on 2026-12-13 is a preview dated 2026-09-08 and explicitly says not to implement that draft; the stable reference is the 2025.10 publication.

The common three-tier model ([Curtis](https://nathanacurtis.substack.com/p/naming-tokens-in-design-systems-9e86c7444676), summarized by secondary sources):
- **Primitive** tokens hold raw values (`warm-900 = #110F0D`).
- **Semantic** tokens hold intent (`background.base`, `text.secondary`) and alias primitives. Changing one semantic token changes every component that reads it.
- **Component** tokens hold local decisions (`badge.paddingH`, `row.height`) and alias semantic tokens.

Curtis's warning is the useful one: do not globalize a component decision prematurely. A token that only one component needs belongs with that component until a second or third consumer appears. Atlassian's guidance is complementary: name tokens by meaning, not by value, and do not pick a token because the colors happen to match ([Atlassian tokens](https://atlassian.design/foundations/tokens/design-tokens)). Atlassian also names tokens `foundation.property.modifier`, which is a usage-first grammar.

The known risk is a semantic tier so granular it holds one token per component, which consolidates nothing. Skilled Transcriber should keep the semantic tier for roles that at least two components or two screens can share, and put the rest in a component-local `Tokens` enum.

Mapping onto Skilled Transcriber: `TranscriberTheme` is already mostly semantic (`backgroundRaised`, `textSecondary`, `accentText`), with the primitives inline as `*Hex` constants beside them, and no component tier. Section 5.1 gives the split.

### 4.3 Raycast API UI components

Raycast's extension API is the closest coded analogue because Skilled Transcriber's look is Raycast's ([UI](https://developers.raycast.com/api-reference/user-interface), [List](https://developers.raycast.com/api-reference/user-interface/list), [Actions](https://developers.raycast.com/api-reference/user-interface/actions), [Toast](https://developers.raycast.com/api-reference/feedback/toast)).

- **Organization**: four top-level views (List, Grid, Detail, Form), each composed of namespaced parts: `List.Section`, `List.Item`, `List.EmptyView`, `List.Dropdown` in the search bar, `List.Item.Detail` with `Metadata.Label`, `TagList` and `Separator`.
- **Variants are data, not new types**: a list item's `accessories` take a tag, text, date or icon, each optionally colored and with a tooltip; an action takes `style: Action.Style.Regular | Destructive`; a toast takes `Toast.Style.Animated | Success | Failure` with an optional primary and secondary action.
- **Keyboard first**: every item carries an `ActionPanel`, and every action can carry a `Keyboard.Shortcut`.
- **Colors**: nine named colors that adapt to the light or dark theme; raw and dynamic colors are also accepted, with contrast adjustment on by default ([Colors](https://developers.raycast.com/api-reference/user-interface/colors)).
- **Composition over configuration**: `List.Section`, `List.Item` and `List.EmptyView` are separate types, not a single list with a mode flag.

Lesson for Skilled Transcriber: `TranscriberListRow`'s `TranscriberListAccessory` enum and `TranscriberActionPanel` already copy this shape. The proposal extends it: one enum of variants per part, one action model, and a single toast model in place of four notice views.

### 4.4 Apple HIG and SwiftUI style protocols

SwiftUI's style protocols are the native component boundary ([ButtonStyle](https://developer.apple.com/documentation/swiftui/buttonstyle), [ToggleStyle](https://developer.apple.com/documentation/swiftui/togglestyle), [LabelStyle](https://developer.apple.com/documentation/swiftui/labelstyle)):
- A `ButtonStyle` "applies standard interaction behavior and a custom appearance to all buttons within a view hierarchy" through `.buttonStyle(_:)`; `makeBody(configuration:)` gets the label, `isPressed` and the button's role. A `PrimitiveButtonStyle` owns interaction too and must call `trigger()`.
- A `ToggleStyle`'s configuration carries the label and an `isOn` binding; a static member on an extension gives `.toggleStyle(.transcriberSwitch)`; inner styles apply before outer ones. Apple's own example defines `ChecklistToggleStyle`, implements `makeBody`, and adds a static `checklist` member.
- A `LabelStyle` "applies a custom appearance to all labels within a view", with built-in `iconOnly`, `titleOnly` and `titleAndIcon`; that is the right tool for icon buttons and accessories.
- Native environment values already carry size and role: `controlSize`, `isEnabled`, `isFocused`, `ButtonRole.destructive`. A style that reads them composes with every screen without new parameters.
- The HIG pages (`https://developer.apple.com/design/human-interface-guidelines/buttons`) did not render for the fetcher. The HIG guidance in this packet is therefore from knowledge, not quoted, and the SwiftUI symbol documentation above is the cited source for the API behavior.

Lesson: style protocols, not wrapper views, are the native component boundary. They keep `Button`, `Toggle` and `Label` semantics, keyboard activation and VoiceOver, and let a container set the style for all children at once. A wrapper view would lose those semantics unless it carefully forwards them.

### 4.5 GitHub Primer and Radix

**GitHub Primer** ([Button](https://primer.style/product/components/button/), [Component status](https://primer.style/product/getting-started/component-status/)).
- Variants as one enum prop: primary, default, invisible, danger (and link); sizes small, medium, large.
- Each component has Overview (live examples and a props table), Guidelines and Accessibility pages, links to Storybook and source, and a status (experimental, ready, deprecated).
- The status page defines "ready" as mature, long-term support expected, and a major version bump plus migration path for breaking changes; "deprecated" requires documentation with alternatives and a consumer warning.
- Lesson: one doc page per component with a fixed outline, and a status per component so a half-migrated part is visible.

**Radix** ([Themes Button](https://www.radix-ui.com/themes/docs/components/button), [Primitives](https://www.radix-ui.com/primitives/docs/overview/introduction)).
- Two layers: Primitives "ship without styles", handle WAI-ARIA roles, focus and keyboard, and expose each part for composition; Themes adds the look.
- Themes variants are a small closed set on every component: `size` 1 to 4, `variant` classic, solid, soft, surface, outline, ghost, plus `color`, `highContrast`, `radius` and `loading`.
- Primitives are "unstyled" and "opened": granular access to each part, incremental adoption, and a consistent API across components.
- Lesson: separate behavior from look. In SwiftUI the behavior layer is already the native control; the look layer is the style. The shared `size` and `variant` vocabulary across components is worth copying.

The two were chosen because they represent the two poles: Primer is a mature product system with a docs and lifecycle process, Radix is a behavior-first primitive layer with a themed skin. Skilled Transcriber needs a little of both, but its SwiftUI controls already supply the behavior, so the work is mostly Primer's documentation and lifecycle discipline applied to Radix's separation of concerns.

### 4.6 Cross-system comparison

| System | Organizes by | Variants as | Documents with | Tests or enforces with |
|---|---|---|---|---|
| Raycast API | View type, namespaced parts | Enums and data props | One API page per view | Type system; no raw colors offered |
| SwiftUI / HIG | Control type plus style protocol | Style types, roles, `controlSize` | Symbol docs plus HIG | Compiler; previews |
| Primer | Component | `variant`, `size` props | Overview, guidelines, accessibility, status | Storybook, coverage, a11y review |
| Radix | Primitive plus themed component | `size`, `variant`, `color`, `radius` | Page per component | Separate unstyled behavior layer |
| **Skilled Transcriber proposal** | Tier folder, role-named types | `Kind` and `Size` enums, native roles | `design-system/components/<name>.md` | Render sheet plus convention suite with ratchet |

This table is background. The setup comparison in section 6 is prose, as the request asks.
<!-- /ANCHOR:background -->

---

<!-- ANCHOR:proposal -->
## 5. PROPOSED SETUP

### 5.1 Token tiers mapped onto TranscriberTheme

| Tier | Holds | Skilled Transcriber form | Rule |
|---|---|---|---|
| Primitive | Raw values: the warm gray ladder, Mist, Iron, Slate, Ash, coral, amber, green, blue; the raw size scale | `enum TranscriberPalette` with the 24 `*Hex` constants that live in `TranscriberTheme` today; `TranscriberMetrics` keeps the raw lengths | Read only by the semantic tier and by `TranscriberModeStyleTests`. Screens never read it |
| Semantic | Intent: backgrounds, surfaces, borders, text inks, accent roles, state hues, the type ramp, spacing, radii, opacities, motion | `TranscriberTheme` as today, aliasing `TranscriberPalette`. Add the roles the audit found missing: `paneTitle()` (15 pt semibold, or snap to 14 or 16 by decision), `controlHeight` (28), `compactControlHeight` (22), `hairline` (1), icon sizes (12, 14, 16) | What screens read |
| Component | Local decisions of one component | A nested `Tokens` enum in each component file, such as `TranscriberBadge.Tokens.paddingH = TranscriberTheme.spacing6`, `TranscriberKeyCap.Tokens.radius`, `TranscriberListMetrics` (already this shape) | Aliases semantic tokens; a literal here is the one allowed place, and only with a comment saying why |

Zoom stays where it is: semantic lengths are computed through `TranscriberMetrics`, so every tier follows the main window zoom, and fixed surfaces read `TranscriberMetrics.fixed`.

The `TranscriberTheme` type stays the public surface. Splitting primitives into `TranscriberPalette` is a move of 24 constants, not a new module. It should not change one rendered pixel, and `TranscriberModeStyleTests` should keep reading `mapping.md` to prove the values did not move.

A DTCG file is not part of the first setup. The app has one platform, one theme and one appearance; a JSON source would add a Node build step to a Swift package and force the existing `mapping.md` sync test to be rebuilt around generated code. The tier names and the alias rule from the DTCG model are adopted without the file format.

### 5.2 Component layer

**Folder and naming.** A `design-system/` folder inside the app target, one file per component, kebab-case like the rest of the repo:

```text
sources/native-app/design-system/
  tokens/      palette.swift, theme.swift, transcriber-metrics.swift, transcriber-motion.swift
  atoms/       button-style.swift, icon-button.swift, switch-style.swift,
               field-style.swift, key-cap.swift, badge.swift,
               avatar.swift, divider.swift
  molecules/   list-row.swift, section-header.swift, pane-header.swift,
               search-bar.swift, scope-chip.swift, menu-label.swift,
               notice.swift, empty-state.swift, setting-row.swift
  organisms/   action-bar.swift, action-panel.swift, player-controls.swift,
               card.swift, list-screen.swift
```

SwiftPM compiles subfolders of a target without any manifest change, but both convention suites list only the top folder, so phase 001 must make them read recursively first (finding 4). If the operator prefers flat files, the same layout works with tier prefixes in the file names (`transcriber-atom-badge.swift`); type names stay role-based either way.

**Style-protocol first.** Where SwiftUI has a style protocol, the component is a style:

| Part | Form | Variants and sizes |
|---|---|---|
| Button | `TranscriberButtonStyle: ButtonStyle` (exists) | `Kind` enum (exists, 8 kinds); add `Size` enum (`compact` 22, `regular` 28, `large` 36) and read `ButtonRole.destructive` so `Button(role: .destructive)` maps to the destructive kind |
| Icon button | `TranscriberIconButtonStyle: ButtonStyle` plus `TranscriberIconLabelStyle: LabelStyle` | `Size` enum fixes the hit target and the symbol size; replaces most of the 58 `.plain` buttons |
| Switch, checkbox | `TranscriberSwitchStyle: ToggleStyle` (land from recovery, reconcile the track color), `.checkbox` stays native | `Size`: `automatic` (follows `controlSize`), `compact` (replaces `TimelineStatlineSwitchStyle`) |
| Field | `transcriberField` today; keep the modifier but back it with a `TranscriberFieldStyle` value type so chrome is a variant (`boxed`, `bare`, `search`) and a `TextEditor` gets the same chrome | `Chrome` enum (exists) |
| Menu label | `MenuStyle` cannot restyle the borderless label on macOS, so a `transcriberScopeChip()`-style modifier remains, renamed and documented | `Variant`: chip, inline |

Where no protocol exists, the component is a small view with an enum API, following Raycast's data-not-types pattern: `TranscriberBadge(text:tone:symbol:)`, `TranscriberKeyCap`, `TranscriberAvatar(name:size:)`, `TranscriberNotice(style: .info | .success | .failure | .progress, title:message:actions:)` (one model for the toast and the four notice views), `TranscriberPaneHeader(icon:title:subtitle:accessory:)`, `TranscriberCard(style: .raised | .inset)`.

**Rules for every component.** Reads only semantic tokens and its own `Tokens`; reads `isEnabled`, `isFocused`, `controlSize`, `transcriberZoomExempt` and reduce-motion from the environment rather than taking parameters for them; keeps native semantics (a button is a `Button`); has a `Kind` or `Style` enum and a `Size` enum where it has more than one look; draws every state the catalog can force (section 5.3).

**How screens consume it.** A screen sets styles once on a container where it can (`.buttonStyle(.Skilled Transcriber(.quiet))` on a toolbar `HStack`) and calls component views by role. A screen never builds chrome from `RoundedRectangle`, `Capsule` and a fill; if it needs a look the library lacks, it adds a variant to the library in the same change. This is the rule that stops a new one-off from being born: the path of least resistance becomes the shared component, not the local recipe.

### 5.3 Living catalog

- **Render sheet first.** Extend `screenshot-reference-render-tests.swift`: each component gets a gallery that is a grid of variant by size by state. Today hover, press and focus are private state, so galleries show resting and disabled only. Add an environment value, `TranscriberForcedInteractionState` (rest, hover, pressed, focused, disabled, selected), that component chrome reads in place of its private hover and press state when set. It is set only by the render suite and the debug screen.
- **Contact sheet.** The existing index builder writes the components index and the contact sheet from the manifest; the new galleries flow through it unchanged, grouped by tier. The current index is hand-maintained and stale against the suite (27 rows, 28 gallery builders), so phase 005 regenerates it rather than editing it by hand.
- **Completeness test.** A test lists every component type in `design-system/` and fails when one has no gallery shot or no doc page.
- **Optional in-app screen.** A Components page in debug builds only, built from the same gallery views, so a designer can see live zoom and hover. It reuses the gallery code, so it costs little once the sheet exists; it is a decision, not a requirement. It must be hidden from release builds and from the normal navigation.

The catalog is not a separate Storybook. The app already renders SwiftUI in a test host, the suite already writes PNGs, and the contact sheet already groups them. Extending that path avoids a second rendering stack and a second source of truth.

### 5.4 Enforcement

A new `DesignSystemConventionTests` suite beside `UIPolishConventionTests`, reusing its `offenders(...)` helper (made recursive), with the same exempt list plus the `design-system/` folder.

| Rule | Pattern |
|---|---|
| No raw text size | `.font(.system(size:` on a line that draws `Text(`; `font(size: <literal>)` outside `design-system/` |
| No raw radius | `cornerRadius: <literal>` or `rem(<literal>)` |
| No raw spacing or padding | `.padding(<literal>`, `spacing: <literal>` other than 0 |
| No raw color | `Color(hex:`, `Color.white`, `Color.black`, `Color(red:`, `NSColor.system*` |
| No private styles | `struct .*: (Primitive)?ButtonStyle` or `ToggleStyle` outside `design-system/` |
| No hand-drawn button chrome | `.buttonStyle(.plain)` outside an allowlist of genuinely chromeless hit areas |
| Look-alike recipes | badge recipe (surface fill, small radius, metadata font in one view); card recipe (raised fill plus `strokeBorder` in a large rounded rectangle); raw `Divider()` in a main-window view; `TextField` outside an alert without a field style |

**Ratchet baseline.** A checked-in `design-system-baseline.tsv` (rule, file, count) captured in phase 001. A rule fails when any file's count rises above its baseline, and the test prints the lower counts to write back when a file improves. New files start at zero. When a rule reaches zero across the main window it switches to a plain fail, like the existing rules. This is how enforcement starts on day one without a rewrite.

The ratchet needs a guard against allowlist sprawl. Every allowlist entry carries a reason string, the test prints the allowlist size, and a new entry needs a reviewer. Without that, the first hard case becomes a permanent exemption.

### 5.5 Documentation

One page per component at `transcriber-app/design-system/components/<component>.md`, with a fixed outline taken from Primer: purpose and when not to use; anatomy; variants and sizes; states; tokens read; keyboard and VoiceOver behavior; code example; the gallery picture; the source file; status (draft, ready, deprecated). A `components/README.md` indexes them by tier. The narrative `README.md` keeps the visual language and links to the pages instead of describing controls inline; `assets/screenshots/components/index.md` keeps the picture table.

The page is not a substitute for the gallery. The page names the contract (what the component is for, which tokens it reads, which states it owns); the gallery proves the contract still renders.

### 5.6 Migration without big-bang risk

1. **Phase 001 changes structure only.** Split tiers, make the convention readers recursive, capture the baseline. The screenshot render diff must be empty.
2. **Each tier phase builds the shared part, then moves its look-alikes**, worst offenders first (section 2.5), one screen per commit.
3. **Every commit re-renders the reference set.** An empty diff proves a pure refactor; a non-empty diff names the snapped values and needs the operator's approval.
4. **The ratchet only goes down.** No phase can add drift, and progress is a number per rule.
5. **Old names stay as thin forwarding shims** (`transcriberCard` calling `TranscriberCard`) until their last caller moves, then go in the same phase.
6. **Exempt surfaces stay exempt** unless the operator brings them in.

The order is deliberately not "all atoms, then all molecules". It is "the parts with the most look-alikes first": cards, notices, pane headers and chips appear in the worst files, and fixing them early removes the most duplicated code per commit. A pure bottom-up order would spend weeks on atoms while the worst screens keep their own cards.
<!-- /ANCHOR:proposal -->

---

<!-- ANCHOR:comparison -->
## 6. SETUP COMPARISON

Three setups are viable. The first keeps the tokens and components in the app target, split by folder and enforced by tests. The tokens stay in Swift, the components live in `design-system/` inside `TranscriberApp`, and the convention suites, screenshot render suite and `@testable` imports keep working as they do now. This is the lowest-risk option and the fastest to land. Its weakness is that the boundary is a folder and a test, not the compiler: a determined call site can still reach a primitive, and a new screen can still draw a rounded rectangle until the rule catches it. The test suite is strong enough to make that expensive, but it is not impossible.

The second moves the layer into a separate SwiftPM target, `TranscriberDesignSystem`, that the app depends on. This gives the strongest boundary: screens can only see `public` API, the primitive palette can stay `internal`, and the library can be previewed and tested without the app. The cost is high. Every component and token turns `public`, `TranscriberZoom`, `AppFonts` and the bundled Inter fonts must move or be injected, and the screenshot suite must import a second module. The app has one platform and one theme, so the compiler boundary buys less than it would in a multi-platform system. This is worth revisiting after the layer is stable, not before it exists.

The third generates tokens from a DTCG JSON file into Swift, the design-system HTML and the docs. This gives one source for every output and is the right answer for a multi-platform system with several themes. For Skilled Transcriber it is overkill: one platform, one dark appearance, and a `mapping.md` sync test that already holds the HTML and Swift values together. It adds a Node build step to a Swift package and replaces a tested, simple path with a generated one. The format's vocabulary is still useful, and the tier model in section 5.1 adopts it without the build pipeline.

The recommendation is the first setup. It delivers the whole value the operator asked for, one place to edit a shared look and a test that stops a new one-off, with the least risk and no new build system. The trade-offs accepted are that the boundary is enforced by tests rather than the compiler, and that tokens stay Swift-only, so the design-system HTML keeps its own copy of the values. `TranscriberModeStyleTests` already holds that copy in line with `mapping.md`, and phase 006 records the separate-target decision with reasons so the option is not lost.
<!-- /ANCHOR:comparison -->

---

<!-- ANCHOR:decisions -->
## 7. DECISIONS FOR THE OPERATOR

| # | Decision | Options | Recommended |
|---|---|---|---|
| 1 | Folder layout | a `design-system/` subfolder (convention readers made recursive); flat files with tier prefixes; separate SwiftPM target | Subfolder |
| 2 | Catalog | render sheet only; render sheet plus a debug-only Components screen | Render sheet first, debug screen in phase 005 if cheap |
| 3 | Enforcement mode | ratchet baseline; hard fail from day one | Ratchet |
| 4 | Off-scale values | snap to the scale (radius 10, 12, 14 to 8 or 16; 15 pt to 14 or 16; padding 10 to 8 or 12), which changes pixels; add tokens for them | Add `paneTitle` and `controlHeight`; snap radii and one-off sizes, reviewed screen by screen |
| 5 | Exempt surfaces | keep exempt; bring onto component tokens at fixed metrics | Keep exempt for now |
| 6 | Switch | land `TranscriberSwitchStyle` from the recovery tree after reconciling its track color; write a new one | Land and reconcile |
| 7 | Notices | one `TranscriberNotice` model for toasts and the four notice views; keep separate views on shared tokens | One model |
| 8 | Docs | one page per component in `design-system/components/`; extend the existing README | One page per component |
<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:questions -->
## 8. OPEN QUESTIONS AND LIMITS

- Counts are regex counts over source lines. `.font(.system(size:))` includes SF Symbol sizing; whether each such site is text or glyph was not checked one by one.
- The Apple HIG Buttons page body did not render for the fetcher, so HIG guidance here rests on the SwiftUI symbol documentation and is not quoted.
- Raycast's pages were fetched on 2026-12-13. The List page was read in full; the Actions and Toast pages were read for the enum shapes and action model.
- The DTCG page fetched was a preview draft dated 2026-09-08 that warns against implementation. The packet cites it for vocabulary and cites the 2025.10 publication as the stable reference.
- `transcriber-app/design-system/styles/raycast/DESIGN.md`, `mapping.md` and `README.md` were read for the token roles, type ramp and shape rules. The DESIGN.md has uncommitted edits from another session; this research reads the working-tree version and does not change it.
- The recovery-tree copy of `TranscriberSwitchStyle` was not read in this session. Its track color and call sites are reported from the prior audit and must be rechecked in phase 002.
- The audit script excludes the 13 shared style files and the nine exempt prefixes. A count over every Swift file would be higher and is not the number the convention suite can ratchet.

## 9. SOURCES

Fetched on 2026-12-13 unless marked otherwise.

- Brad Frost, Atomic Design, chapter 2: https://atomicdesign.bradfrost.com/chapter-2/
- Brad Frost, "Where Atomic Design Fell Short" (2015): https://bradfrost.com/blog/link/where-atomic-design-fell-short/
- MentorCruise, "Why Atomic design fails in enterprise design systems" (2024): https://mentorcruise.com/blog/why-atomic-design-fails-in-enterprise-design-systems/
- W3C Design Tokens Community Group, Format Module 2025.10: https://www.designtokens.org/TR/2025.10/format/
- W3C Design Tokens Community Group, Format Module draft (2026-09-08 preview): https://www.designtokens.org/tr/drafts/format/
- Nathan Curtis, "Naming Tokens in Design Systems" (2020): https://nathanacurtis.substack.com/p/naming-tokens-in-design-systems-9e86c7444676
- Atlassian, "Design tokens explained": https://atlassian.design/foundations/tokens/design-tokens
- Raycast API, User Interface: https://developers.raycast.com/api-reference/user-interface
- Raycast API, List: https://developers.raycast.com/api-reference/user-interface/list
- Raycast API, Actions: https://developers.raycast.com/api-reference/user-interface/actions
- Raycast API, Toast: https://developers.raycast.com/api-reference/feedback/toast
- Raycast API, Colors: https://developers.raycast.com/api-reference/user-interface/colors
- Apple, SwiftUI ButtonStyle: https://developer.apple.com/documentation/swiftui/buttonstyle
- Apple, SwiftUI ToggleStyle: https://developer.apple.com/documentation/swiftui/togglestyle
- Apple, SwiftUI LabelStyle: https://developer.apple.com/documentation/swiftui/labelstyle
- Apple, Human Interface Guidelines, Buttons: https://developer.apple.com/design/human-interface-guidelines/buttons (body did not render; not quoted)
- GitHub Primer, Button: https://primer.style/product/components/button/
- GitHub Primer, Component status: https://primer.style/product/getting-started/component-status/
- Radix Themes, Button: https://www.radix-ui.com/themes/docs/components/button
- Radix Primitives, Introduction: https://www.radix-ui.com/primitives/docs/overview/introduction
<!-- /ANCHOR:questions -->
