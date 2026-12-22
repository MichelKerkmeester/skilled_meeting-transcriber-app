# UI polish plan: components, layout and color

Plan only. Nothing in it is built. Written on 2026-12-10 from a read of Skilled Transcriber's SwiftUI source, its design system, the shipped 032 design pass and a sample of the reference screens in this folder. The app was not run, built or tested.

This plan polishes the UI Skilled Transcriber already has. New features are in `ui-improvements-plan.md` beside this file, and this plan does not repeat them.

---

## 1. Summary

Skilled Transcriber has a strong token system. `TranscriberTheme`, `TranscriberAccentPalette`, `TranscriberButtonStyle` and `TranscriberSegmentedSwitch` already encode most of what the principles ask for. The polish problem is drift: many views draw their own version of a control instead of using the shared one. The five main problems:

1. **The shared button style covers less than half of the buttons.** 119 buttons use `TranscriberButtonStyle`. 133 use system styles, 97 of them `.plain`, and 69 of those draw their own fill or border. Those hand-drawn buttons have no hover, press or keyboard focus state. The meeting header alone shows four different button looks side by side.
2. **Some labels and glyphs fail contrast with common accent choices.** System `.borderedProminent` buttons draw a white label on the accent fill (inferred). That label lands at 2.15:1 to 4.23:1 on five of the seven accent choices, and at 2.56:1 with the default accent in Dark. Success green, system orange and system red are used as text on white at 1.92:1, 2.20:1 and 3.55:1.
3. **Pages do not share a frame.** Content widths are 720, 752, 820, 960, 980, 1080, 1240 or unbounded, some left-aligned and some centered. In a wide window the page title jumps sideways from page to page.
4. **Small parts come in too many versions.** There are 10 or more badge looks, 5 empty-state looks, 3 tab looks for one job, 16 corner-radius values and 47 opacity values. Selected labels change weight in 5 places, the same flaw the 032 switch removed for its own segments.
5. **Selection often rests on a 15% accent tint alone.** That tint measures 1.12:1 to 1.39:1 against the page, which is too faint to carry a selected meeting row or a search filter chip, especially with Amber or in Ultra Dark.

Most fixes are small. They route an existing view through a component that already exists. The top 15 in section 8 are mostly S effort.

---

## 2. How to read this plan

- **Evidence labels.** "Source" means read in code, with `file:line`. "Inferred" means not confirmed, and the line says what would confirm it.
- **Paths.** Swift files sit in `transcriber-app/native/sources/native-app/` unless the path says otherwise. Reference images are relative to this plan's folder, so `screens/refero/...` means `specs/system/010-app-fork-improvements/033-ui-references/screens/refero/...`.
- **Principle lines** name the file and section. `sk-design` files are under `.skilled/skills/sk-design/sk-design-md-generator/references/`. `sk-code-frontend` files are under `.skilled/skills/sk-code/sk-code-frontend/references/`. Both live in the Skilled repository.
- **Effort.** S is one or two view files and no new shared type. M adds or changes a shared component or touches many files. L changes a token family across the app.
- **Fork cost.** Every upstream file touched adds a line to `transcriber-app/fork/conversion/fork-delta.txt` and raises the next upstream merge cost (`ui-improvements-plan.md` §2). Bundle edits per file.
- **Zoom.** Sizes stay in theme tokens or `rem(_:)`. A value change in this plan changes the 100 percent renders on purpose, so the 032 byte-identical render check does not apply to it. Check each change at 67, 100 and 200 percent (`transcriber-app/design-system/README.md` lines 41 to 73).

### What this plan does not touch

- Anything 032 shipped or decided: the People page layout, the Dictionary page layout, `TranscriberSegmentedSwitch` itself, the 11 converted pickers, window zoom and rem tokens, the speaker picker, the label chevron, the "Voice samples" heading, and white as the Light background (Q002) (`032-design-pass/spec.md` §3, `decision-record.md` Q001 to Q019).
- Any feature in `ui-improvements-plan.md`: day headers, title filter, empty states that act (M4), transcript rows (T1), PP1's People look, and the rest.
- The menu bar, notch, floating indicators and permission guides. They stay at 100 percent and have their own rules (README lines 64 to 68, 146 to 168, 344 to 352).
- Time Turner, which stays off by settled decision (`ui-improvements-plan.md` §2). Its views appear in counts only.

---

## 3. Principles map

The principles are written for the web. This table names each rule used, what it says, how it maps to SwiftUI on macOS, and where it does not carry over.

| Rule | File and section | What it asks | SwiftUI on macOS | Does not carry over |
|---|---|---|---|---|
| Three tiers | `web-visual-hierarchy.md` H1, H5 | Rank every element; one solid primary action per view; secondary as outline or low fill; tertiary as text | `TranscriberButtonStyle` kinds: `.primary` is tier 1, `.secondary`, `.tinted` and `.raised` are tier 2, `.quiet` and `TranscriberTextButton` are tier 3 | None |
| De-emphasize | `web-visual-hierarchy.md` H4, H7 | Soften competitors; solid icons out-shout text, so lower their contrast | Use `textSecondary` or `textTertiary` on glyphs beside text | None |
| Three text colors | `web-visual-hierarchy.md` H3, `web-visual-values.md` V37 | Primary, secondary and tertiary text, all at 4.5:1 | `textPrimary`, `textSecondary`, `textTertiary`; no fourth ramp | macOS `.secondary` is a system color, not a theme role |
| Diagnosis tables | `web-visual-hierarchy.md` §3 | Map a symptom to a mechanical cause; "boxed-in" means too many borders; "spread thin" means no max width | Same in SwiftUI | Breakpoint rows: macOS windows resize but have no device classes |
| Stable weight | `web-visual-values.md` M13, V6 | Never change weight on hover or selection | Keep `Font.Weight` fixed per label; change color or fill | None |
| Spacing scale | `web-visual-values.md` V1, V3; `numeric-design-laws.md` spacing-scale | Pick from 4, 8, 12, 16, 24, 32, 48; more space around a group than within it | `TranscriberTheme.spacing*` tokens in points through `rem` | Base unit is the point, not the CSS pixel |
| Opacity set | `web-visual-values.md` V2 | Fix a small opacity set | Named `Double` constants on `TranscriberTheme` | None |
| Type scale and floor | `web-visual-values.md` V5; `numeric-design-laws.md` type-body-size | Hand-picked scale; body near 16 px | Skilled Transcriber's own role table (README lines 22 to 32) wins, per V41 rule 1 | The 16 px body law does not carry over: macOS body text is 13 to 14 pt, and the app's 14 pt body and 15 pt reading role are already above the platform default |
| Caps tracking | `web-visual-values.md` V8 | Add about 0.05em to all-caps | `.tracking(rem(0.6))` at 12 pt | None |
| Tabular figures | `web-visual-values.md` V10 | Digits that change or line up use tabular figures | `.monospacedDigit()` | None |
| One radius, concentric nesting | `web-visual-values.md` V28 | One radius family; inner radius equals outer minus padding | `cornerSmall`, `cornerMedium`, `cornerLarge` | None |
| Two border roles | `web-visual-values.md` V29, V36 | Decorative divider vs functional border at 3:1 | Today only `surfaceBorder` exists | None |
| Contrast | `web-visual-values.md` V18, V19; `numeric-design-laws.md` contrast-body-aa, contrast-large-ui-aa; `frontend-practice.md` §2 principle 11 | 4.5:1 text, 3:1 icons and control edges, in every theme | Light, Dark and Ultra Dark; every accent preset | APCA (contrast-apca-lc) is not computed here |
| Roles, not raw values | `web-visual-values.md` V35, V40 rule 7; `design-token-vocabulary.md` §7 | Components read roles; never two systems of one kind | `TranscriberTheme` roles; no local palettes | None |
| Second signal | `web-visual-values.md` V39 rule 5 | Color never carries meaning alone | Add an outline, a bar or a glyph | None |
| Full state set | `web-visual-values.md` V39 rule 6; `component-taxonomy.md` §5 | Hover, focus, active, disabled, loading | `TranscriberButtonStyle` already draws them | The `:active` scale is `TranscriberPressCompression` at 0.98 |
| Hit areas | `web-motion-and-interaction.md` M9, M10; `cognitive-laws.md` §4 Fitts | 44 px touch, 32 px dense floor; no dead space | README sets 28 pt, 32 pt where a row allows (lines 250 to 258) | The 44 px touch target does not apply to a pointer-only Mac app; README's 28 pt floor governs |
| Focus | `web-accessibility-patterns.md` A5, M17 | A visible focus indicator on every control | `TranscriberButtonStyle` draws a 2 pt `accentText` ring under full keyboard navigation | `:focus-visible` maps to SwiftUI `isFocused` |
| Motion | `web-motion-and-interaction.md` M24, M50, M52; `design-principles-digest.md` §6 | No motion on frequent actions; fixed duration bands | `TranscriberMotion` already sets 0.12, 0.15 and 0.06/0.14 s | Hover guards (M5) do not apply on a pointer-only surface |
| Component taxonomy | `component-taxonomy.md` §1, §4, §5, §6 | One name, a Use line and a state matrix per component; segmented control for 2 to 4 mode options | Used to structure Part 1 | Hero, Footer and pricing parts have no Skilled Transcriber counterpart |
| Color roles | `color-role-taxonomy.md` §1 to §6 | Assign each color one role; narrate frequency; brand vs structural | Used to structure Part 3 | CSS variable naming (§7) maps to Swift static names |
| Proximity and common region | `cognitive-laws.md` §8, §9 | Group by spacing first, boxes only when spacing is not enough | `VStack` spacing before `background` boxes | None |
| Restraint | `anti-slop-principles.md` §2 items 3, 4, 8 and §3; `design-principles-digest.md` §5, §8 | One focal point; decoration names its purpose; no glow as identity | Applies to shadows, icon hues and tints | None |
| Internationalization | `web-internationalization.md` I8 | Leave about 30% room for longer strings | Keep `fixedSize` labels free to grow; no fixed-width text buttons | Direction mirroring (I4, I5) is out of scope: the app ships in English only (inferred from the string literals read) |

`assets/tokens.css` in `sk-code-frontend` was read for its role layer. Its values are not adopted: Skilled Transcriber's measured tokens win (`web-visual-values.md` V41 rule 1).

---

## 4. Baseline counts

All counts are over the 80 Swift files that declare a SwiftUI `View`, excluding `theme.swift` and `accent-palette.swift`. Source, measured with `grep` on 2026-12-10.

| Measure | Count |
|---|---|
| Buttons on `TranscriberButtonStyle` (`.buttonStyle(.Skilled Transcriber`) | 119, plus 3 direct and 5 `TranscriberTextButton` |
| `.buttonStyle(.plain)` | 97, of which 69 draw their own fill or border |
| `.borderedProminent` / `.bordered` / `.link` / `.borderless` | 16 / 9 / 6 / 4 |
| Private button styles | 4 (`DictionaryPrimaryButtonStyle`, `InsightsStatButtonStyle`, `SidebarRowButtonStyle`, `SidebarHeaderButtonStyle`) |
| Theme color token uses | 1,551 |
| System or raw colors in views | 70 `.foregroundStyle(.secondary)`, 20 `Color.white`, 17 `Color.black`, 8 `.orange` + 6 `Color.orange`, 7 `.red` + 2 `Color.red`, 7 `Color.primary`, 4 `Color.accentColor`, 2 `Color(hex:)`, 16 `Color(red:/white:)` |
| Raw `TranscriberTheme.accent` as text or glyph | 14 (against 51 `accentText`) |
| Distinct opacity literals | 47 values at 174 sites; 22 distinct `accent.opacity` values |
| Corner radius | 214 token uses; about 125 literal sites in 16 values (1 to 20) |
| Spacing | 760 token uses; 727 `rem(N)` literal sites, 288 of them off the 4 pt grid (3, 5, 6, 7, 9, 10, 14, 18 and up) |
| Theme font sizes below the 11 pt floor in main-window views | 31 sites at 8, 9 or 10 pt |
| Shadows | 14 sites in about 10 recipes |
| `.textFieldStyle(.roundedBorder)` / `.plain` | 17 / 4 |

---

## 5. Part 1: Components

Structured by `component-taxonomy.md` §1. Each role gets its inventory, its divergence, the findings, and one consolidated spec with a Use line.

### 5.1 Button

**Inventory.** Source: `control-styles.swift:85-434` defines nine kinds with depth, state overlays, a focus ring and press compression. The design system makes it the rule for custom buttons (README lines 203 to 214). Beside it the app uses five system styles and four private ones (section 4).

**Where they diverge.** On the meeting detail header, read in source:

| Control | Lines | Fill and border | Label | Height | States |
|---|---|---|---|---|---|
| Export menu label | `meeting-detail-view.swift:1381-1418` | accent 18% fill, accent 35% stroke | 12 semibold, `textPrimary` | about 28 pt (7 pt padding) | AppKit menu, no hover fill |
| Copy | `meeting-detail-view.swift:1210-1237` | accent 18% / 35% | 12 semibold, `textPrimary` | about 28 pt | `.plain`: none |
| `iconButton` (Delete and others) | `meeting-detail-view.swift:1530-1552` | `surfacePrimary`, `surfaceBorder` | 11 medium, `textSecondary` | about 23 pt (5 pt padding) | `.plain`: none |
| Markdown toolbar | `meeting-detail-view.swift:1362-1378` | `surfacePrimary`, `surfaceBorder` | 13 semibold glyph | 34 by 30 | `.plain`: none |
| Folder pill | `meeting-detail-view.swift:1753-1771` | `.Skilled Transcriber(.tinted)` or `.secondary` | 11 medium | `contextControlHeight` | full set |

Five controls in one header use three fills, three label sizes and three heights, and three have no state feedback.

#### C1. One button family on the meeting header

- **Now.** Source: the five controls above. Copy and Export imitate `.tinted` with their own 18% and 35% values instead of the 15, 21 and 27% tint tokens (`theme.swift:235-237`), and put `textPrimary` on the tint instead of `accentText`.
- **Change.** Export and Copy use `.Skilled Transcriber(.tinted)`. `iconButton` uses `.Skilled Transcriber(.secondary)` with a 28 pt minimum height and a 12 pt `captionMedium` label. The markdown toolbar uses `.Skilled Transcriber(.quiet)` icon buttons, 28 by 28, on one shared `surfacePrimary` track like the segmented switch track (`transcriber-segmented-switch.swift:66-75`). The `.plain` "Open Settings" text in the transcript notice (`meeting-detail-view.swift:1846-1851`) becomes `TranscriberTextButton`.
- **Principle.** `web-visual-hierarchy.md` H5 (style by tier) and §5 H29 Similarity; `web-visual-values.md` V39 rule 6 (full state set); `design-token-vocabulary.md` §7 (similar tokens collapse).
- **References.** `screens/mobbin/meeting-notes/fireflies-dda55b64.jpg` (one filled action, the rest quiet icons in one row), `screens/refero/meeting-notes/krisp-981da552.jpg` (header: one filled Share, quiet icon buttons), `screens/mobbin/transcript/amie-0a4f60ca.jpg` (one chip shape for every share action).
- **Effort.** S. One file. `ui-improvements-plan.md` §3.13 noted Copy and Export; this folds them into the whole header family.

#### C2. Retire hand-drawn `.plain` buttons

- **Now.** Source: 97 `.plain` buttons; 69 draw a fill or border within 12 lines before the style. Busiest files: `meeting-detail-view.swift` 11, `settings-view.swift` 10, `timeline-view.swift` 9, `onboarding-view.swift` 9, `meetings-view.swift` 5, `global-search-panel.swift` 4. A `.plain` button gets no hover fill, no press compression and no focus ring.
- **Change.** Rule: a main-window `Button` uses a `TranscriberButtonStyle` kind or `TranscriberTextButton`. `.plain` stays only where the README allows a gesture row (lines 262 to 266) or where the label is the whole row and the row draws its own hover. Migrate in the order of the file list above.
- **Principle.** `web-visual-values.md` V39 rule 6 and V40 rule 7 (no two systems of one kind); `web-accessibility-patterns.md` A5 and M17 (visible focus).
- **References.** `screens/refero/settings/linear-0d5afefb.jpg` (one control vocabulary on every row), `screens/help/macwhisper-help-02.png` (native Mac rows with consistent controls).
- **Effort.** M. Many files, mechanical per file.

#### C3. System prominent buttons become `.Skilled Transcriber(.primary)`

- **Now.** Source: 16 `.borderedProminent` sites, among them `meeting-chat-draft-view.swift:24`, `meeting-chat-scope-picker.swift:86`, `meeting-chat-citation-view.swift:57`, `insights-view.swift:199`, `insights-share-view.swift:115`, `granola-import-view.swift:63`, `new-meeting-contact-view.swift:60`, `meeting-screen-source-picker.swift:81`, `calendar-integration-views.swift:130`, `feature-tour-view.swift:345` and `443`, `time-turner-recap-view.swift:221`, `time-turner-settings-view.swift:279` and `282`. Source: the dashboard tints the whole window with `TranscriberTheme.accent` (`dashboard-root-view.swift:156`). Inferred: AppKit draws a white label on a prominent button whatever the tint. That gives the ratios in section 7.4: white on Amber 2.15:1, Green 2.54:1, Pink 3.53:1, Red 3.76:1, Purple 4.23:1, and default accent in Dark 2.56:1. In Ultra Dark the accent is white, so the label would be white on white. Confirm with one render of the Save draft sheet in Dark with the default accent, and one in Ultra Dark.
- **Change.** Use `.Skilled Transcriber(.primary)` with the label padding the switch uses. `onAccent` picks black or white per fill (`accent-palette.swift:129-136`). Keep `.keyboardShortcut(.defaultAction)` on the button. The 9 `.bordered` sites become `.Skilled Transcriber(.secondary)`.
- **Principle.** `web-visual-values.md` V18; `numeric-design-laws.md` contrast-body-aa; `frontend-practice.md` §2 principle 11.
- **References.** `screens/mobbin/settings/slite-0bd65060.jpg` (one button family on a settings page), `screens/refero/meeting-notes/krisp-981da552.jpg` (the one filled action keeps a legible label).
- **Effort.** S per file, about 12 files.

#### C4. Dictionary "Add new" follows the app-wide primary

- **Now.** Source: `DictionaryPrimaryButtonStyle` switches the primary kind to `.tinted` in Light (`dictionary-view.swift:916-930`). Its comment assumes a blue accent. Every other page's primary action stays solid in Light, so the Dictionary's main action looks secondary there.
- **Change.** Use `.Skilled Transcriber(.primary)`. `onAccent` already resolves the label per accent; the default Light blue carries white at 5.17:1.
- **Principle.** `web-visual-hierarchy.md` H5 (exactly one solid primary); `anti-slop-principles.md` §2 item 4 (a token must explain itself).
- **References.** `screens/refero/meetings-library/limitless-ce54ecec.jpg` (one solid "New" action at top right).
- **Effort.** S. This is the header button only. The 032 Dictionary page layout stays as shipped.

**Consolidated spec: Button.** One family, by tier.

```text
Button: Primary        Use: the one main action of a page, sheet or dialog. One per view.
  .Skilled Transcriber(.primary); label 12 semibold, horizontal 12, height 28 (30 on page headers)
Button: Secondary      Use: other actions with their own weight (Export, Import, Delete in a header).
  .Skilled Transcriber(.secondary); same geometry
Button: Tinted         Use: a toggle-like or "current choice" action (folder set, filter on).
  .Skilled Transcriber(.tinted); label accentText
Button: Quiet / icon   Use: toolbar and row actions. 28 by 28 minimum, glyph 12 to 13.
  .Skilled Transcriber(.quiet); .help and .accessibilityLabel required
Button: Text           Use: a tertiary action inside prose or a note. TranscriberTextButton.
Button: Destructive    Use: delete in a list or header stays .destructive (quiet red); the red fill
  is for the confirmation only (web-visual-hierarchy.md H5).
States: rest, hover/focus, pressed, disabled come from TranscriberButtonChrome. Loading puts a
  ProgressView in the label and disables the button (README lines 268 to 272).
```

### 5.2 Link and text action

**Inventory.** Source: 6 `.buttonStyle(.link)` (`settings-view.swift` 4, `onboarding-view.swift` 2), 5 `TranscriberTextButton`, and `.plain` text links such as the thread links (`meeting-detail-view.swift:1729-1750`, 11 medium `accentText`).

**Divergence.** System `.link` draws the system link color, not `accentText` (inferred: AppKit uses `linkColor`; confirm in a render). The thread links have no hover feedback.

**Spec.** `TranscriberTextButton` with `color: TranscriberTheme.accentText` for navigation-like text, `textSecondary` for tertiary actions. Folded into C2; no separate finding.

### 5.3 Input and search field

**Inventory.** Source: 17 `.roundedBorder` fields (for example `timeline-view.swift:86`, `meetings-view.swift:1137`, `global-search-panel.swift:284`, `dictionary-view.swift:473`, `483`, `647`, `656`, `763`), 4 `.plain` fields in custom chrome (dictionary search at `dictionary-browser-views.swift:114-119`), the sidebar search launcher drawn as a quiet button (`sidebar-view.swift:393-410`), and the AppKit field in global search (`global-search-panel.swift:559`).

**Divergence.** Native rounded fields sit beside transcriber-drawn controls with different height, radius and fill. Search appears in four looks.

#### C5. One field style

- **Now.** As above. Source: the only border role, `surfaceBorder`, measures 1.19:1 in Light and 1.20:1 in Dark (section 7.4), too faint to be the edge that identifies a field.
- **Change.** A `TranscriberFieldChrome` modifier around `TextField(...).textFieldStyle(.plain)`: `backgroundRaised` fill, a new functional border role at 3:1 (K9), `cornerSmall`, 28 pt height to match compact buttons, leading `magnifyingglass` for search, and a 2 pt `accentText` focus ring like `TranscriberButtonChrome` (`control-styles.swift:313-315`). Keep the native field inside so IME, undo and dictation stay intact (README lines 37 to 39, 280 to 282).
- **Principle.** `component-taxonomy.md` §1 Input (states: default, focus, error, disabled); `web-visual-values.md` V36; `frontend-practice.md` §2 principle 3.
- **References.** `screens/mobbin/meetings-library/apollo-be69d64f.jpg` (search field inside the filter row, same height as the filter buttons), `screens/refero/settings/linear-39ba9ee5.jpg` (fields and selects share one height and radius).
- **Effort.** M. New shared modifier plus 17 sites.

### 5.4 Select, menu and picker

**Inventory.** Source: 35 `Picker` (11 `.menu`), 31 `Menu`, 20 `.menuStyle(.borderlessButton)` with hand-drawn labels, 1 `.menuStyle(.button)`.

**Divergence.** Menu labels are drawn per site: Export (C1), "Add to folder" at 10 pt on a 4 pt radius with a 0.5 pt border (`meetings-view.swift:604-623`), the join chevron at 8 pt (`meetings-view.swift:690-700`). Native `.menu` pickers keep system rendering, which the README allows (lines 259 to 260).

**Spec.** A menu label is a Button-spec label (5.1) inside `Menu`, with `TranscriberTheme.menuLabelSymbol("chevron.down")` trailing. Native pickers stay native. Covered by C1 and C12.

### 5.5 Tabs and segmented switch

**Inventory.** Source: `TranscriberSegmentedSwitch` (032) for Notes / Transcript (`meeting-detail-view.swift:854-865`) and Meetings / People (`meetings-view.swift:335-341`). Hand-drawn underline tabs for Notes / Live while recording (`meeting-detail-view.swift:876-896`). Underline tabs on Time Turner (`time-turner-page.swift:77-94`). A native menu picker for the Timeline activity filter (`timeline-view.swift:87-92`).

#### C6. The recording Notes / Live tabs use the same switch as Notes / Transcript

- **Now.** Source: while a meeting records, its view mode is an underline tab row on `.plain` buttons with a 2 pt raw accent bar (`meeting-detail-view.swift:876-896`). When the recording stops, the same slot shows the compact tinted segmented switch. One control changes its look in place. The tab labels set no font, so they fall back to the inherited font (inferred: no `.font` on the `Text` at line 880).
- **Change.** Notes / Live uses `TranscriberSegmentedSwitch(selectedKind: .tinted, size: .compact)`, the configuration the finished meeting already uses. Underline tabs stay for page-level section navigation only.
- **Principle.** `component-taxonomy.md` §6 (segmented control for 2 to 4 options that switch the visible content); `web-visual-hierarchy.md` H29 Similarity.
- **References.** `screens/refero/transcript/around-54c6c303.jpg` (a two-way Summary / Transcript switch), `screens/mobbin/transcript/amie-0a4f60ca.jpg` (underline tabs used at section level).
- **Effort.** S. Uses the 032 component; does not change it.

### 5.6 Card and panel

**Inventory.** Source: no shared card type. 77 sites stroke `surfaceBorder`. Radii next to those strokes: `cornerSmall` 33, `cornerMedium` 23, `cornerLarge` 4, literal `rem(14)` 3, `rem(12)` 3, `rem(8)` 2, `rem(5)` 2, `rem(7)`, `rem(4)`, `rem(20)` and `cornerXL` once each. Named card helpers: `aboutCard` (`about-view.swift:205-216`), Models cards (`models-view.swift:575-577`, `707-709`), the Coming Up card at `rem(12)` (`meetings-view.swift:640-645`), the Meetings empty state at `cornerXL` (`meetings-view.swift:1058-1061`), `StatCard` at `cornerMedium` (`stats-header-view.swift:100-106`).

#### C7. One card modifier

- **Now.** As above. The same six lines (fill, clip, overlay stroke) are copied per page with five radii in use.
- **Change.** `.transcriberCard(inset:)`: `backgroundRaised`, `cornerMedium`, 1 pt `surfaceBorder`, inset 16 or 20. Nested controls inside a card use `cornerSmall`, which is concentric at inset 4 (10 minus 6 per V28; the segmented track already does this at `transcriber-segmented-switch.swift:52-54`). Coming Up moves from `rem(12)` to `cornerMedium`; the Meetings empty state moves to the empty-state spec (C9).
- **Principle.** `web-visual-values.md` V28 and V40 rule 7; `design-token-vocabulary.md` §2 Surface.
- **References.** `screens/help/macwhisper-help-02.png` (grouped native cards, one radius), `screens/refero/settings/superlist-e0dce93f.jpg` (cards share one radius and inset), `screens/refero/settings/linear-39ba9ee5.jpg`.
- **Effort.** M. The modifier is S; adoption touches many files.

### 5.7 Badge, tag and chip

**Inventory.** Source, ten variants:

| Variant | Lines | Shape | Size | Fill |
|---|---|---|---|---|
| Meeting status | `meeting-list-item-view.swift:294-301` | Capsule | 10 semibold | status hue 12% |
| Source (Imported, Recording) | `meeting-list-item-view.swift:335-349` | Capsule | 10 semibold | accent or grey 12% |
| Sync origin | `sync-origin-display.swift:53-67` | radius 4 | 10 bold monospaced | `accentSubtle` |
| Model family status | `models-view.swift:1218-1236` | radius 4 | 11 | success 15% or `surfacePrimary` |
| New feature | `new-feature-badge.swift:52-60` | Capsule | 11 semibold white | deepened accent |
| Dictionary tag | `dictionary-browser-views.swift:213-220` | Capsule | 11 metadata | `surfacePrimary` |
| Meeting status chip | `meeting-detail-view.swift:1268-1290` | Capsule with dot | 12 semibold | `surfacePrimary` and border |
| Sidebar update CTA | `sidebar-view.swift:646-664` | Capsule | 11 bold | accent, plus a glow shadow |
| Global search filter chip | `global-search-panel.swift:392-405` | Capsule | 13 callout | `accentSubtle` or `backgroundRaised` |
| Speaker suggestion chip | `meeting-speaker-assignment-view.swift:836-860` | none | 12 | none |

Three shapes, sizes 10 to 13, four fill rules.

#### C8. Two badge kinds and one filter chip

- **Now.** As above. Four variants sit below the 11 pt metadata floor (README lines 22 to 32, 357).
- **Change.** Badge: Status is a Capsule, 11 pt medium, padding 6 by 2, fill the role hue at 12% with the role's text token (`successText`, `warningText`, `destructiveText`, `accentText`), so the escape hatch of dark text on its own tint applies. Badge: Neutral is the same shape on `surfacePrimary` with `textSecondary`. Sync origin keeps its monospaced letters but takes the Capsule and 11 pt. Filter chip: a `.Skilled Transcriber(.quiet)` button when off and `.Skilled Transcriber(.tinted)` with `transcriberSelectionOutline` when on, like the segmented switch's tinted state (`transcriber-segmented-switch.swift:103`). The New badge keeps its own spec (README lines 534 to 544).
- **Principle.** `component-taxonomy.md` §1 Badge/Tag and §4 Use lines; `web-visual-values.md` V18 (dark text on its own tint) and V28.
- **References.** `screens/refero/meetings-library/krisp-250f97c6.jpg` (one pill shape for Private and Shared), `screens/mobbin/empty-states/apollo-e58417ee.jpg` (removable filter chips, one shape), `screens/mobbin/settings/slite-0bd65060.jpg` (one small NEW badge).
- **Effort.** M. About eight files.

### 5.8 Empty state (distinctive component)

**Inventory.** Source, five looks: Meetings, a leading-aligned card with a thin 30 pt glyph and a `title3` title in `textSecondary` (`meetings-view.swift:1040-1063`); Timeline, centered, thin 40 pt glyph, same text roles (`timeline-view.swift:236-250`); Vidshots, the system `ContentUnavailableView` (`timeline-view.swift:383-389`; also `feedback-capture-view.swift:126`, `200`); search results, a regular 32 pt glyph with body text (`search-results-view.swift:140-150`); Time Turner, `title2` in `textPrimary` (`time-turner-view.swift:12-30`).

#### C9. One empty state

- **Now.** As above. The README forbids the platform empty-state styling (lines 141 to 144), yet three `ContentUnavailableView` remain. Meetings and Timeline put the title in `textSecondary`, so the empty state has no primary tier.
- **Change.** `TranscriberEmptyState(symbol:title:detail:action:)`: 28 pt regular glyph in `textTertiary`, `title3` in `textPrimary`, `callout` in `textSecondary` at most 320 pt wide, centered in the page column, and an optional action slot. M4 in `ui-improvements-plan.md` fills that slot; this item only unifies the look. No illustration (`ui-improvements-plan.md` §5).
- **Principle.** `web-visual-hierarchy.md` H1 and H3 (the title is the primary tier); `web-motion-and-interaction.md` M37; `web-visual-values.md` M14 (thin weights read as broken at small sizes).
- **References.** `screens/refero/empty-states/krisp-912d698f.jpg` (one glyph, a primary title, one secondary line), `screens/mobbin/empty-states/apollo-e58417ee.jpg` (the same structure with one action under it).
- **Effort.** S for the type and three pages; M with all five.

### 5.9 Stat tile (distinctive component)

**Inventory.** Source: four outlined tiles with centered icon, value and label (`stats-header-view.swift:24-117`), a pattern the README names (line 317).

#### C10. Quiet the stat tile icons and give the tiles focus

- **Now.** Source: icon hues are a fixed amber `0xF5A623`, the accent, `success` and the accent again (`stats-header-view.swift:28`, `36`, `44`, `53`). In Light, amber measures 2.03:1 and success 1.92:1 against white, below 3:1 for a meaningful glyph. The hues encode nothing. Source: `InsightsStatButtonStyle` only scales (`stats-header-view.swift:119-127`), so a tile shows no keyboard focus ring.
- **Change.** Icons in `textSecondary`; the value carries the weight. The tile uses `.Skilled Transcriber(.raised)` or adds the 2 pt `accentText` focus ring. The layout stays as the README describes.
- **Principle.** `anti-slop-principles.md` §3 and §2 item 3; `web-visual-hierarchy.md` H7 (solid icons out-shout text); `web-accessibility-patterns.md` A5.
- **References.** `screens/refero/meetings-library/krisp-250f97c6.jpg` (no decorative hue on list chrome), `screens/refero/settings/linear-0d5afefb.jpg` (neutral icons throughout).
- **Effort.** S.

### 5.10 Navigation (sidebar and tabs)

**Inventory.** Source: fixed 240 pt sidebar, 68 pt collapsed (`dashboard-root-view.swift:137`). Rows use `SidebarRowButtonStyle` with fills and a focus-only ring (`sidebar-view.swift:995-1030`), matching README line 352.

#### C11. Selection never changes font weight

- **Now.** Source: weight switches between `.medium` and `.semibold` on selection at `sidebar-view.swift:435`, `sidebar-view.swift:641`, `time-turner-page.swift:81`, `search-results-view.swift:66` and `onboarding-view.swift:2035`. Glyph width changes, so the row's text and badges shift by a pixel or two on every selection. The 032 switch avoided exactly this (`transcriber-segmented-switch.swift:94`).
- **Change.** One weight per label (`.medium` for nav, `.regular` for result rows). Selection shows through `textPrimary` against `textSecondary` and the existing selected fill.
- **Principle.** `web-visual-values.md` M13 and V6.
- **References.** `screens/refero/settings/linear-0d5afefb.jpg` (selected nav item marked by fill alone), `screens/mobbin/settings/slite-0bd65060.jpg`.
- **Effort.** S.

#### C12. No glow shadows; two elevation tokens

- **Now.** Source: 14 shadows in about 10 recipes. Two are accent glows: the sidebar update pill (`sidebar-view.swift:660`) and the feature tour target (`feature-tour-view.swift:252`). The README rules out blur shadows on controls (lines 216 to 218, 242).
- **Change.** Drop the two glows. Keep shadows only on floating layers (tour card `feature-tour-view.swift:355`, `454`; share preview `insights-share-view.swift:56`; onboarding window `onboarding-view.swift:491`) and name two tokens, `TranscriberElevation.floating` and `TranscriberElevation.overlay`.
- **Principle.** `web-visual-values.md` V20 and V40 rule 7; `anti-slop-principles.md` §3 (glow as decoration).
- **References.** `screens/refero/settings/linear-39ba9ee5.jpg`, `screens/mobbin/settings/slite-0bd65060.jpg` (flat chrome, depth only on floating menus).
- **Effort.** S.

### 5.11 Rows and list items (taxonomy: Table)

**Inventory.** Source: the meeting row (`meeting-list-item-view.swift:70-140`), dictation and timeline rows, People cards (032). Row actions use `.Skilled Transcriber(.quiet)` at 24 pt (`meeting-list-item-view.swift:173-176`, `280-286`).

#### C13. Row and inline targets reach 28 pt

- **Now.** Source: the Coming Up join split button is about 20 pt tall with 10 pt text (`meetings-view.swift:672-705`). "Add to folder" is about 17 pt tall at 10 pt (`meetings-view.swift:612-623`). The live transcript copy button is 18 by 18 with a 9 pt glyph (`live-transcript-view.swift:88-94`). Meeting row actions are 24 by 24 (`meeting-list-item-view.swift:175`, `203`, `283`). The header `iconButton` is about 23 pt (C1).
- **Change.** 28 pt minimum frames on each, padding inside the label as the README asks (lines 250 to 255). Labels go to 11 or 12 pt.
- **Principle.** `web-motion-and-interaction.md` M9 and M10; `cognitive-laws.md` §4 Fitts.
- **References.** `screens/mobbin/meetings-library/apollo-be69d64f.jpg` (row actions sized as real targets), `screens/refero/meetings-library/limitless-ce54ecec.jpg`.
- **Effort.** S.

#### C14. Times and counts use tabular figures

- **Now.** Source: only the recording timer uses `.monospacedDigit()` in the meeting views (`meeting-detail-view.swift:1082`). Coming Up time ranges (`meetings-view.swift:589-591`), durations in the meeting header (`meeting-detail-view.swift:442`, `529`) and transcript times (`meeting-detail-view.swift:2684`, `2691`) do not, so stacked times do not line up.
- **Change.** `.monospacedDigit()` on every time, duration and count in lists and headers.
- **Principle.** `web-visual-values.md` V10 and M15.
- **References.** `screens/refero/transcript/krisp-9378a2a1.jpg` (aligned time stamps down the transcript), `screens/refero/meetings-library/limitless-ce54ecec.jpg` (aligned time column).
- **Effort.** S.

### 5.12 Section heading (eyebrow)

#### C15. One caps label with tracking

- **Now.** Source: `SettingsSectionHeading` sets 12 pt semibold uppercase with no tracking (`settings-row-layout.swift:46-48`). Insights uses 9 and 10 pt bold caps with 1.3 to 1.5 pt tracking (`insights-view.swift:432`, `620`) and a local text color.
- **Change.** One eyebrow role: 12 pt semibold, uppercase, `.tracking(rem(0.6))`, `textSecondary`. Insights uses `SettingsSectionHeading` or the same role.
- **Principle.** `web-visual-values.md` V8; README type table (lines 22 to 32).
- **References.** `screens/mobbin/meeting-notes/fireflies-dda55b64.jpg` (tracked caps group labels), `screens/mobbin/settings/slite-0bd65060.jpg`.
- **Effort.** S.

### 5.13 Modal, sheet, popover, toast and tooltip

**Inventory.** Source: 18 `.sheet`, 17 `.popover`, 37 `.alert`, 11 `.confirmationDialog`. Sheets mix system buttons with Skilled Transcriber ones (C3). Feedback follows the README rule of showing state beside the control (lines 268 to 272); no toast component exists, which matches `web-motion-and-interaction.md` M36. Tooltips are native `.help`.

**Spec.** No new component. Sheets adopt the Button spec (C3). Native alerts and confirmation dialogs stay native: macOS draws them, and the README keeps native controls (line 259).

---

## 6. Part 2: Layout

### 6.1 Page frames today

Source, per page:

| Page | Title | Top | Side inset | Max width | Alignment | Lines |
|---|---|---|---|---|---|---|
| Timeline | `DashboardPageHeader` | `pageTop` 8 | `pageInset` 32 | none | leading | `timeline-view.swift:67-73` |
| Dictations | `DashboardPageHeader` | 8 | 32 | none | leading | `dictations-view.swift:60-66` |
| Meetings | `DashboardPageHeader` | 8 | 32 | 960 | centered block | `meetings-view.swift:328`, `391-396` |
| Meeting detail | editable title | 16 | 32 | 980 header, 980 notes, 1080 transcript | centered | `meeting-detail-view.swift:393-396`, `661`, `846` |
| Dictionary | hand-rolled `title1` | 8 | 32 | none (inferred) | leading | `dictionary-view.swift:46-47`, `111` |
| People | hand-rolled `title1` | 8 | 32 | 720 | centered block | `people-view.swift:91`, `502-509` |
| Settings | hand-rolled `title1` | 8 | `spacing32` | none | leading | `settings-view.swift:427`, `448-449` |
| Models, Shortcuts, About | hand-rolled `title1` | 8 | `spacing32` | none | leading | `models-view.swift:147`, `170-171`; `shortcuts-view.swift:41`, `62-63`; `about-view.swift:31`, `186-187` |
| Chat index | hand-rolled `title1` | 40 | 24 | 752 | centered | `meeting-chat-view.swift:112-116` |
| Insights | | 8 | 32 | 1240 | centered | `insights-view.swift:70-74` |
| Time Turner | hand-rolled 26 bold | 32 | 32 | 820 for Recap | leading | `time-turner-page.swift:48`, `63`, `74` |

Twelve pages, seven max widths, two alignments, three top offsets, and the page title is built in four ways. `PageTitle` (`theme.swift:425-438`) reaches only three pages through `DashboardPageHeader`.

#### L1. One page frame

- **Now.** As above. In a window wider than about 1100 pt the title sits at x = 32 on Timeline, about 100 pt further right on Meetings and further again on People. Settings and Timeline rows stretch the full width, so a 275 pt control column drifts far from its label (`settings-row-layout.swift:9`).
- **Change.** A `.transcriberPage()` modifier: `pageTop`, `pageInset`, a new `pageMaxWidth` token of 960, the block centered and its content leading-aligned. Reading content inside keeps `readingWidth` 720. Dashboards that need room (Insights) opt into a wide frame of 1240. Chat keeps its 752 column but takes `pageTop` and `pageInset`.
- **Principle.** `web-visual-values.md` V30 (fixed widths; content does not stretch); `web-visual-hierarchy.md` §3 Layout row "spread thin across a huge viewport"; `web-visual-hierarchy.md` H34 Jakob's Law.
- **References.** `screens/mobbin/settings/slite-0bd65060.jpg` (settings content capped in a wide window), `screens/refero/settings/linear-0d5afefb.jpg` (one centered column), `screens/mobbin/transcript/amie-0a4f60ca.jpg` (document column centered with a fixed measure).
- **Effort.** M. One modifier, twelve call sites.

#### L2. Every page title goes through one header

- **Now.** Source: nine pages hand-roll `title1` (`about-view.swift:31`, `dictionary-view.swift:111`, `meeting-chat-view.swift:112`, `models-view.swift:147`, `people-view.swift:91`, `settings-view.swift:427`, `shortcuts-view.swift:41`, and others), Time Turner builds its own 26 bold (`time-turner-page.swift:74`), and only three pages use `PageTitle`. Header actions sit in different places: Dictionary puts them on the title row (`dictionary-view.swift:108-131`), Dictations puts the voice note button alone on its own right-aligned row (`dictations-view.swift:82-89`), Meetings floats its action at the bottom right (`meetings-view.swift:398-401`, a README pattern, lines 488 to 492).
- **Change.** A `PageHeader(title:subtitle:trailing:)` built on `PageTitle`, with a trailing slot aligned to the title's first baseline. Dictations' voice note button moves into that slot. Meetings keeps its floating button.
- **Principle.** `web-visual-hierarchy.md` H29 Similarity and H8 (title as a label, not a headline); `cognitive-laws.md` §8 Proximity.
- **References.** `screens/refero/meetings-library/krisp-250f97c6.jpg` (title and its one action on one row), `screens/refero/meetings-library/limitless-ce54ecec.jpg` (action at the top right of the title row).
- **Effort.** S.

#### L3. Unbox the meeting context strip

- **Now.** Source: a finished meeting's header stacks the title row, then a bordered `surfacePrimary` box holding the folder pill, a divider, the people control and the view switch (`meeting-detail-view.swift:372-380`, `589-622`), then the thread breadcrumb, the media player and banners. The box adds a border and a fill inside a page that is already a surface, and it frames controls that already have their own chrome.
- **Change.** Drop the box. Render the strip as a plain row under the metadata line with `spacing12` inside and `spacing16` above, so spacing alone groups it.
- **Principle.** `web-visual-hierarchy.md` §3 Color row "busy, boxed-in, over-compartmentalized"; `cognitive-laws.md` §8 Proximity before §9 Common Region.
- **References.** `screens/mobbin/transcript/amie-0a4f60ca.jpg` (meeting metadata as label and value rows, no box), `screens/mobbin/meeting-notes/fireflies-dda55b64.jpg` (title, one metadata line, then content).
- **Effort.** S.

#### L4. One left edge on the meeting page

- **Now.** Source: the header column is 980 wide (`meeting-detail-view.swift:393`) and the transcript column is 1080 (`meeting-detail-view.swift:846`). The compact header uses 20 by 14 padding (`meeting-detail-view.swift:484-485`) where the standard one uses `pageInset` by 16. Inferred: in windows wider than about 1150 pt the transcript's left edge sits about 50 pt left of the title's, if both frames are centered by their parent. Confirm with a render at 1440 pt in Transcript mode.
- **Change.** Header, notes and transcript share the `.transcriberPage()` frame (L1). The 720 measure applies to the text inside.
- **Principle.** `web-visual-values.md` V30; `web-visual-hierarchy.md` H29.
- **References.** `screens/mobbin/transcript/amie-0a4f60ca.jpg` (title, metadata, tabs and transcript on one left edge), `screens/refero/meeting-notes/krisp-981da552.jpg`.
- **Effort.** S.

#### L5. Spacing on the scale

- **Now.** Source: 288 of 727 literal spacing sites sit off the 4 pt grid the theme names (`theme.swift:360`). The common ones are `rem(6)` 119, `rem(10)` 49, `rem(3)` 38, `rem(5)` 30, `rem(14)` 14, `rem(7)` 14 and `rem(18)` 13. The values 8, 10 and 12 sit within 25% of each other, so no one can tell which to pick.
- **Change.** Add `spacing6` (119 uses earn it; 4, 6 and 8 stay at least 25% apart for icon gaps). Map 10 to 8 or 12, 14 to 12 or 16, 18 to 16 or 20, 3 to 2 or 4, and 5 and 7 to 4, 6 or 8, choosing the larger value where it separates groups. Hairlines stay unscaled (README line 57).
- **Principle.** `web-visual-values.md` V1 and V3; `numeric-design-laws.md` spacing-scale.
- **References.** `screens/refero/settings/linear-0d5afefb.jpg` and `screens/mobbin/settings/slite-0bd65060.jpg` (a steady row rhythm with larger gaps between groups).
- **Effort.** L. Wide, mechanical, and it changes many 100 percent renders.

#### L6. One filter row per list page

- **Now.** Source: Timeline shows a native rounded search field and a 180 pt native menu picker on one row (`timeline-view.swift:85-93`), then a second filter bar below it (`timeline-view.swift:95-97`).
- **Change.** One row: the C5 search field leading, filter menus trailing, `spacing8` between them, `spacing12` below.
- **Principle.** `cognitive-laws.md` §8 Proximity and §2 Hick's Law.
- **References.** `screens/mobbin/meetings-library/apollo-be69d64f.jpg` (scope, filters and search in one row), `screens/refero/meetings-library/krisp-250f97c6.jpg`.
- **Effort.** S.

#### L7. Text sizes on the role table

- **Now.** Source: 31 main-window sites use 8, 9 or 10 pt, below the 11 pt floor (section 4). Examples: `meetings-view.swift:570`, `614`, `676`; `meeting-list-item-view.swift:296`, `340`; `meeting-detail-view.swift:2684`, `2691`; `meeting-chat-view.swift:309`, `477`, `621`; `meeting-chat-model-picker.swift:74`; `insights-view.swift:286`, `620`, `807`, `826`; `recording-indicator-style-picker.swift:158` (8 pt). Off-role sizes: Coming Up's 24 pt day number (`meetings-view.swift:564`), Time Turner's 16 pt title (`time-turner-view.swift:390`), the tour's 21 pt (`feature-tour-view.swift:413`). `ui-improvements-plan.md` §3.13 named five of these; this is the full set.
- **Change.** Map each to a role: below 11 goes to `metadata()` (11 medium); 24 goes to `title2` (20); 16 and 21 go to `title3` (18) or `title2`. Insights' display numbers (28 to 58 pt) stay as a declared display role.
- **Principle.** `web-visual-values.md` V5; `web-visual-hierarchy.md` H2 (emphasis by weight and color, sizes near the middle); README lines 22 to 32.
- **References.** `screens/refero/transcript/krisp-9378a2a1.jpg` (speaker and time stay legible at the small end), `screens/mobbin/meeting-notes/fireflies-dda55b64.jpg`.
- **Effort.** M. About 15 files.

### 6.2 Layout that stays

- **Sidebar proportion.** Fixed 240 pt and 68 pt collapsed, the content flexes (`dashboard-root-view.swift:137`). This already follows `web-visual-values.md` V30. No change.
- **Settings rows.** A 275 pt control column with a 540 pt stacking breakpoint (`settings-row-layout.swift:7-17`). It already matches the references (`ui-improvements-plan.md` §3.12). L1 only caps its width.
- **Composer.** The bottom composer spans the content width with 24 pt margins (README line 363). No change.

---

## 7. Part 3: Color

Structured by `color-role-taxonomy.md` §1 to §6.

### 7.1 Roles as the app defines them

Source: `theme.swift:150-282`, `accent-palette.swift`.

| Taxonomy role | Skilled Transcriber token | Light | Dark | Ultra Dark | Uses |
|---|---|---|---|---|---|
| background | `backgroundDeep`, `backgroundBase` | F5F5F7, FFFFFF | 0B0C0E, 161719 | 000000 | 11, 35 |
| surface | `backgroundRaised`, `surfacePrimary` | F0F0F2, E5E5EA | 202226, 262830 | 0A0A0A, 121212 | 78, 58 |
| surface-raised and hover | `backgroundHover`, `surfaceSelected` | E8E8EC, D6DFFE | 232528, 2E3340 | 181818, 222222 | 12, 9 |
| text-primary / secondary / muted | `textPrimary`, `textSecondary`, `textTertiary` | black 88 / 66 / 55% | white 92 / 74 / 56% | white 100 / 80 / 65% | 153 / 346 / 198 |
| primary (brand action) | `accent` fill | saved accent | saved accent | white | 112 |
| text on primary | `onAccent` | black or white per fill | same | black | 13 |
| link and accent text | `accentText` | derived, 6:1 | derived, 6:1 | white | 90 |
| border | `surfaceBorder` | black 8% | white 7% | white 28% | 279 |
| border-strong and focus | none; focus uses `accentText` | | | | 0 |
| destructive | `recording`, `recordingFill`, `destructiveText` | EF4444, DC2626, B91C1C | EF4444, DC2626, F87171 | same | 18, 1, 25 |
| warning | `transcribing`, `warningText` | F59E0B, 92400E | F59E0B, F59E0B | | 11, 12 |
| success | `success`, `successText`, `joinAction` | 34D399, 065F46, 33B887 | 34D399, 34D399 | | 37, 19, 2 |

**Frequency narration** (`color-role-taxonomy.md` §5). `textSecondary` is used 2.3 times as often as `textPrimary`. Part of that gap is real: unstyled `Text` inherits the system label color, not `textPrimary` (inferred, as no root `.foregroundStyle` was found). The accent appears at 112 sites as a fill and 90 as text, so the app treats its accent as the primary role, not as a rare highlight. `border` is the most-used structural role at 279, which fits a card-heavy layout. There is no functional border role, so input edges and dividers share a 1.2:1 color.

**Brand and structural** (`color-role-taxonomy.md` §6). Brand: none in the UI. The brand blue `#12365B` and the lockup colors stay in the brand assets (README lines 375 to 376). The saved accent is the user's choice, not a brand color. Everything else is structural.

### 7.2 Hardcoded colors against theme tokens

Source: 1,551 theme token uses against about 160 raw or system color uses in views (section 4). Most of the raw ones are legitimate: white and black on the notch, waveforms and exported share cards, which are exempt surfaces. The ones that matter in the main window:

| Raw use | Sites | Problem |
|---|---|---|
| `.foregroundStyle(.secondary)` | 70, led by `time-turner-view.swift` 12, `feedback-capture-view.swift` 8, `time-turner-recap-view.swift` 7, `meeting-screen-source-picker.swift` 5, `local-storage-usage-view.swift` 5, `meeting-chat-scope-picker.swift` 4 | System secondary label, not `textSecondary`; ignores the Ultra Dark ramp |
| `.orange`, `Color.orange` as text or tint | 14 | 2.20:1 on white |
| `.red`, `Color.red` as text or tint | 9 | 3.55:1 on white |
| `Color.accentColor` | 4 | Not the saved accent in Ultra Dark (inferred) |
| `Color(hex: 0xF5A623)` | 1 | Off-palette amber |
| `InsightsPalette` | a parallel text ramp | 72% and 58% where the theme uses 66% and 55%; no Ultra Dark override (`insights-view.swift:733-752`) |
| `Color.primary.opacity(...)` fills | 7 | Bypass the surface roles (`dictation-formatting-settings-view.swift:49`, `234`, `279`; `recording-indicator-style-picker.swift:64`) |

### 7.3 Accent choices the app offers

Source: seven choices in `settings-options.swift:70-79`: Default (adaptive 2563EB in Light, 6BA3F7 in Dark), Blue 2563EB, Red EF4444, Amber F59E0B, Green 10B981, Purple 8B5CF6, Pink EC4899. A preset uses the same hex in Light and Dark (`accent-palette.swift:107-108`). Ultra Dark replaces the action fill with white and keeps the saved accent only on switches (`theme.swift:219-223`).

### 7.4 Contrast by accent and theme

Computed with the WCAG 2 formula in `accent-palette.swift:9-40`, run in a scratch script. Light base FFFFFF, Dark base 161719. Values under the target are marked **low**.

| Accent | Theme | `onAccent` label on fill (4.5) | White label on fill, system prominent (4.5) | Raw accent as glyph on base / raised (3.0) | `accentText` minimum (6.0) | 15% tint vs base |
|---|---|---|---|---|---|---|
| Default | Light | white 5.17 | 5.17 | 5.17 / 4.54 | 7.75 | 1.23 |
| Default | Dark | black 8.21 | **2.56** | 7.01 / 6.23 | 7.94 | 1.28 |
| Blue | Light | white 5.17 | 5.17 | 5.17 / 4.54 | 7.75 | 1.23 |
| Blue | Dark | white 5.17 | 5.17 | 3.47 / 3.08 | 6.31 | 1.13 |
| Red | Light | black 5.58 | **3.76** | 3.76 / 3.31 | 7.47 | 1.22 |
| Red | Dark | black 5.58 | **3.76** | 4.77 / 4.23 | 6.76 | 1.17 |
| Amber | Light | black 9.78 | **2.15** | **2.15 / 1.89** | 6.30 | 1.12 |
| Amber | Dark | black 9.78 | **2.15** | 8.35 / 7.42 | 8.35 | 1.30 |
| Green | Light | black 8.28 | **2.54** | **2.54 / 2.23** | 6.68 | 1.16 |
| Green | Dark | black 8.28 | **2.54** | 7.07 / 6.28 | 7.84 | 1.26 |
| Purple | Light | black 4.96 | **4.23** | 4.23 / 3.72 | 7.26 | 1.20 |
| Purple | Dark | black 4.96 | **4.23** | 4.24 / 3.76 | 6.68 | 1.17 |
| Pink | Light | black 5.95 | **3.53** | 3.53 / 3.10 | 7.45 | 1.20 |
| Pink | Dark | black 5.95 | **3.53** | 5.09 / 4.52 | 6.81 | 1.18 |

Ultra Dark: the action fill is white with a black label (21:1). Switch fills against the 121212 track range from 3.62:1 (Blue) to 8.72:1 (Amber), all above 3:1. The 15% white selection tint measures 1.39:1 against black.

Other pairs:

| Pair | Light | Dark |
|---|---|---|
| `textTertiary` on base / raised / `surfacePrimary` / `surfaceSelected` | 4.74 / 4.61 / 4.50 / **4.45** | 6.29 / 5.94 / 5.64 / 5.13 |
| `surfaceBorder` on base | 1.19 | 1.20 |
| `success` 34D399 as text or glyph on base | **1.92** | 9.33 |
| `transcribing` F59E0B on base | **2.15** | 8.35 |
| `recording` EF4444 on base | 3.76 (fine for dots, low for text) | 4.77 |
| System orange / red / green / yellow as text | **2.20 / 3.55 / 2.12 / 1.51** | 8.73 / 5.27 / 9.36 / 12.71 |
| `.secondary` system label on white | inferred about **3.95** (if 50% black); confirm with a color sample of a render | |
| `successText`, `warningText`, `destructiveText` on base | 7.68, 7.09, 6.47 | 9.33, 8.35, 6.48 |

What this shows: the theme's own roles all pass. Every failure comes from a view that skips a role: a system prominent button, a raw accent glyph, a raw semantic hue, or a system color.

#### K1. Semantic text uses the text roles

- **Now.** Source: `Label("Calendar access allowed")` in `success` green (`calendar-integration-views.swift:116-117`), 1.92:1 in Light. System orange text at `feedback-capture-view.swift:196`, `207`, `208`; `meeting-chat-citation-view.swift:53`; `meeting-detail-view.swift:201`, `1867`; `meeting-media-view.swift:54`; `time-turner-recap-view.swift:59`; `time-turner-settings-view.swift:263`. System red text at `granola-import-view.swift:55`; `insights-share-view.swift:71`; `meeting-detail-view.swift:1060`; `onboarding-view.swift:1609`, `1660`, `1870`; `time-turner-settings-view.swift:265`. `Color.green` at `time-turner-settings-view.swift:297`. Success glyphs without a label are fine at 3:1 in Dark but not in Light (`settings-view.swift:83`, `sidebar-view.swift:561`).
- **Change.** Text uses `successText`, `warningText` or `destructiveText`. Status glyphs in Light use the same text roles; the raw hues stay for dots, waveforms and fills (README lines 183 to 196).
- **Principle.** `web-visual-values.md` V18; `numeric-design-laws.md` contrast-body-aa and contrast-large-ui-aa; `color-role-taxonomy.md` §1 success, warning, destructive.
- **References.** `screens/mobbin/settings/slite-0bd65060.jpg` (status and notes in deep, legible text colors), `screens/refero/meetings-library/krisp-250f97c6.jpg` (status pill text dark on its own tint).
- **Effort.** S.

#### K2. Raw accent never colors a glyph or text

- **Now.** Source: 14 sites draw `TranscriberTheme.accent` as a foreground: `meeting-detail-view.swift:1835`, `1841`; `sidebar-view.swift:372`; `settings-view.swift:2103`, `2223`; `shortcuts-view.swift:354`, `481`; `models-view.swift:1715`; `onboarding-view.swift:1208`; `feature-tour-view.swift:288`, `405`; `time-turner-recap-view.swift:163`; `accessibility-permission-guide-controller.swift:609`, `628`. With Amber or Green in Light these glyphs land at 2.15:1 and 2.54:1; Blue in Dark gives 3.08:1 on a raised card. README line 557 already forbids the raw accent as a label color.
- **Change.** `accentText` for every accent-hued glyph or label.
- **Principle.** `web-visual-values.md` V35; `numeric-design-laws.md` contrast-large-ui-aa; README lines 183 to 199.
- **References.** `screens/refero/meeting-notes/krisp-981da552.jpg` (accent kept to the active nav item and the one filled action), `screens/refero/settings/linear-0d5afefb.jpg`.
- **Effort.** S.

#### K3. Prominent buttons read the accent palette

- **Now.** Covered in C3. The white-label column of section 7.4 is the evidence.
- **Change.** As C3.
- **Principle.** `web-visual-values.md` V18 and V19.
- **References.** As C3.
- **Effort.** S. Counted once, under C3, in the ranking.

#### K4. Selection carries a second signal

- **Now.** Source: a selected meeting row shows only `accentSubtle` (`meeting-list-item-view.swift:131`). Global search filter chips show selection only through `accentSubtle` (`global-search-panel.swift:396`, `405`). That tint measures 1.12:1 to 1.30:1 against the page with the presets, and 1.39:1 in Ultra Dark. The app already knows tint alone fails in Ultra Dark (`transcriber-segmented-switch.swift:102-103`, `control-styles.swift:486-497`).
- **Change.** Add `transcriberSelectionOutline` to selected rows and chips, or a 3 pt `accentText` leading bar on list rows. Keep the tint.
- **Principle.** `web-visual-values.md` V39 rule 5; `cognitive-laws.md` §7 Von Restorff.
- **References.** `screens/refero/meetings-library/krisp-250f97c6.jpg` (the selected row gets an outline), `screens/refero/settings/amie-328ab0c0.jpg` (selected item by a clear fill step).
- **Effort.** S.

#### K5. One opacity set

- **Now.** Source: 47 distinct opacity values at 174 sites; 22 distinct accent opacities (0.025 to 0.8) beside the three tint tokens. Examples: `TranscriberTheme.accent.opacity(0.18)` and `0.35` on Copy and Export (`meeting-detail-view.swift:1228`, `1232`, `1410`, `1414`), `0.08` on the transcript notice (`meeting-detail-view.swift:1855`), `0.38` on the stat tile hover border (`stats-header-view.swift:105`), `0.24` to `0.72` in the heatmap (`insights-view.swift:745-747`).
- **Change.** Name an opacity set on `TranscriberTheme` (0.05, 0.10, 0.20, 0.40, 0.60, 0.80 per V2) and keep the three accent tints and three red tints as named roles. Each literal maps to the nearest named value. The heatmap ramp stays as a declared data scale.
- **Principle.** `web-visual-values.md` V2 and V40 rule 3; `design-token-vocabulary.md` §7.
- **References.** `screens/refero/settings/linear-39ba9ee5.jpg` (few, repeated tint steps).
- **Effort.** M.

#### K6. One text ramp

- **Now.** Source: `InsightsPalette` defines its own secondary and tertiary text (`insights-view.swift:733-741`). 70 sites use the system `.secondary`. Neither follows the Ultra Dark ramp of 80% and 65% white (`theme.swift:195`, `200`).
- **Change.** `InsightsPalette.secondaryText` and `tertiaryText` become `textSecondary` and `textTertiary`. `.foregroundStyle(.secondary)` becomes `TranscriberTheme.textSecondary` in main-window views; exempt notch and panel views keep theirs.
- **Principle.** `web-visual-hierarchy.md` H3; `web-visual-values.md` V40 rule 7.
- **References.** `screens/help/macwhisper-help-02.png` (two text grays across the whole window).
- **Effort.** S for Insights; M for all 70 sites.

#### K7. Theme roles for the remaining raw colors

- **Now.** Source: `Color.accentColor` at `time-turner-view.swift:349`, `389` and `meeting-screen-source-picker.swift:61`, `63`. Inferred: `Color.accentColor` resolves to the asset or system accent, not the saved one; confirm with a render using a non-blue accent. Orange warning panels at `diagnostic-incident-report-view.swift:42-46` and `meeting-detail-view.swift:1867-1878`, a red error panel at `insights-share-view.swift:91-93`. `Color.primary.opacity` fills at the four sites in 7.2. The amber stat icon at `stats-header-view.swift:28` (C10).
- **Change.** `accent` or `accentText`; warning and error panels use `transcribing` or `recording` at the named tint with `warningText` or `destructiveText` (6.46:1 measured for warning text on a 12% amber tint); fills use `surfacePrimary` or `backgroundRaised`.
- **Principle.** `web-visual-values.md` V35; `color-role-taxonomy.md` §2 (a named role wins over hue).
- **References.** `screens/mobbin/settings/slite-0bd65060.jpg` (one tinted notice style with dark text).
- **Effort.** S.

#### K8. Tertiary text stays off selected surfaces

- **Now.** Source: `textTertiary` measures 4.45:1 on Light `surfaceSelected` and 4.50:1 on `surfacePrimary`. `surfaceSelected` backs highlighted lines in notes, chat and the speaker picker (`meeting-notes-view.swift:19`, `meeting-detail-view.swift:2643`, `meeting-speaker-assignment-view.swift:578`, `623`). Inferred: some of those rows carry tertiary metadata; confirm per site.
- **Change.** On `surfaceSelected` and `surfacePrimary`, metadata uses `textSecondary`.
- **Principle.** `web-visual-values.md` V37 (a value on a non-white surface needs its own measurement).
- **References.** `screens/refero/transcript/krisp-9378a2a1.jpg` (metadata stays legible on highlighted rows).
- **Effort.** S.

#### K9. Add a functional border role

- **Now.** Source: `surfaceBorder` is 1.19:1 in Light and 1.20:1 in Dark, and it is the only border role. That suits dividers, but not the edge of a field or a checkbox.
- **Change.** `borderStrong`, a neutral at 3:1 or more against `backgroundBase` and `backgroundRaised` in each theme (Light near black at 40%, Dark near white at 36%, to be measured; Ultra Dark keeps 28% white, which already measures higher). It is used by C5 fields and native-looking checkboxes only.
- **Principle.** `web-visual-values.md` V36 and V29.
- **References.** `screens/help/macwhisper-help-02.png` (fields have a clear edge on the card), `screens/refero/settings/linear-39ba9ee5.jpg`.
- **Effort.** S for the token; adoption goes with C5.

### 7.5 Color usage rules

1. Views read roles. A raw hex, a system color or `Color.accentColor` in a main-window view is a defect. Exempt surfaces (notch, floating indicators, share card) may keep their fixed colors.
2. The saved accent is a fill. Text and glyphs in the accent hue use `accentText`.
3. A label on an accent fill uses `onAccent`. No system prominent button in the main window.
4. Semantic hues are fills, dots and waveforms. Semantic text uses `successText`, `warningText` or `destructiveText`.
5. Three text colors: `textPrimary`, `textSecondary`, `textTertiary`. No local ramps and no system `.secondary`.
6. Tertiary text sits only on `backgroundBase`, `backgroundDeep` and `backgroundRaised`.
7. Selection shows a tint plus a structural cue: an outline, a bar or a text-color step.
8. Tints and opacities come from the named set.
9. `surfaceBorder` is for dividers and cards. Field and checkbox edges use `borderStrong` at 3:1.
10. One saturated element per view carries the accent fill. Icons in tiles, lists and headers stay neutral unless the hue encodes a state.
11. Every change is checked in Light, Dark and Ultra Dark and with Amber and Green, the two presets that fail most often. `TranscriberColorRolesTests` covers the palette; a new role gets a test there too (README lines 198 to 201).

---

## 8. Ranked top 15

Ranked by visible improvement for the effort. Visible means how often the operator sees it and how wrong it looks now.

| Rank | Item | Part | Effort | Why here |
|---|---|---|---|---|
| 1 | C1. One button family on the meeting header | Components | S | The most-used page; five controls in three looks, three without feedback |
| 2 | C3. System prominent buttons become Skilled Transcriber primary | Components, Color | S | White labels at 2.15:1 to 4.23:1 on five accents, 2.56:1 on default Dark |
| 3 | K1. Semantic text uses the text roles | Color | S | Labels at 1.92:1 to 3.55:1 in Light |
| 4 | K2. Raw accent never colors a glyph | Color | S | 14 glyphs fall below 3:1 with Amber or Green |
| 5 | C11. Selection never changes weight | Components | S | The sidebar twitches on every page change |
| 6 | K4. Selection carries a second signal | Color | S | A selected meeting row is near invisible with Amber or in Ultra Dark |
| 7 | L3. Unbox the meeting context strip | Layout | S | Removes a box from the busiest header |
| 8 | C6. Recording Notes / Live uses the shared switch | Components | S | The control stops changing look when a meeting ends |
| 9 | L2. Every page title goes through one header | Layout | S | Titles and header actions line up across pages |
| 10 | C13. Row and inline targets reach 28 pt | Components | S | Join and "Add to folder" are 17 to 20 pt today |
| 11 | C9. One empty state | Components | S | Five looks become one; the title gets the primary tier |
| 12 | C10. Quiet the stat tile icons and add focus | Components | S | Seen on every Timeline and Dictations visit |
| 13 | L1. One page frame | Layout | M | Stops the title jumping between pages in wide windows |
| 14 | C2. Retire hand-drawn plain buttons | Components | M | 69 buttons gain hover, press and focus |
| 15 | C8. Two badge kinds and one filter chip | Components | M | Ten badge looks become three, all at 11 pt or more |

Below the line, in rough order: C4, C14, C15, C12, K6 (Insights part), K7, K8, L4, L6, K9 with C5, C7, L7, K5, L5. L5 is last: it is the widest diff and the least visible.

**Suggested bundles by file**, to keep the fork delta small:

- `meeting-detail-view.swift`: C1, C6, L3, L4, K2 (two sites), C14 (header).
- `meetings-view.swift`, `meeting-list-item-view.swift`: C13, K4, C14, C8 (row badges), L7 (Coming Up sizes).
- `sidebar-view.swift`: C11, C12 (glow), K2 (one site).
- Sheets with `.borderedProminent`: C3 in one pass.
- Theme: `pageMaxWidth`, `spacing6`, `borderStrong`, the opacity set and `TranscriberElevation`, in one theme change before the views that need them.

---

## 9. What was sampled and what was skipped

21 of about 540 images were opened. Two of them were brand art, not UI.

**Viewed and used (19):**

- refero settings (4): `screens/refero/settings/linear-0d5afefb.jpg`, `linear-39ba9ee5.jpg`, `superlist-e0dce93f.jpg`, `amie-328ab0c0.jpg`.
- refero meeting-notes (3): `screens/refero/meeting-notes/krisp-981da552.jpg`, `claude-bb212767.jpg`, `sana-ai-6ccf5fef.jpg`.
- refero transcript (2): `screens/refero/transcript/krisp-9378a2a1.jpg`, `around-54c6c303.jpg`.
- refero meetings-library (2): `screens/refero/meetings-library/krisp-250f97c6.jpg`, `limitless-ce54ecec.jpg`.
- refero empty-states (1): `screens/refero/empty-states/krisp-912d698f.jpg`.
- mobbin (6): `screens/mobbin/meetings-library/apollo-be69d64f.jpg`, `screens/mobbin/meeting-notes/grain-6583d005.jpg`, `screens/mobbin/meeting-notes/fireflies-dda55b64.jpg`, `screens/mobbin/settings/slite-0bd65060.jpg`, `screens/mobbin/empty-states/apollo-e58417ee.jpg`, `screens/mobbin/transcript/amie-0a4f60ca.jpg`.
- help (1): `screens/help/macwhisper-help-02.png`.

`claude-bb212767.jpg`, `sana-ai-6ccf5fef.jpg` and `grain-6583d005.jpg` were opened but are cited nowhere: the first two show chat and template panels, and the Grain one is a marketing page with a small product frame.

**Opened, not usable:** `screens/help/granola-help-02.png` (a logo) and `screens/help/superwhisper-help-05.jpg` (a banner).

**Skipped, with reason:**

- `screens/oss/`, `screens/web/` and `screens/pages/`: mostly marketing art and full-page captures. `ui-improvements-plan.md` §6 already reported them weak for control-level craft.
- The other mobbin and refero groups (live recording, speakers, AI chat, dictation, dictionary, permissions, search, calendar, templates, screen history) and all `app-*` sets: they bear on features, which the other plan covers. Polish findings here come from source; the references only confirm a treatment.
- All GIFs, for the reason `ui-improvements-plan.md` §6 gives.
- Most `screens/help/` files: one native Mac screenshot was enough to check native control shapes, and several help sets are banners.

**What that costs.** Every finding rests on source first. The references show the treatment, not the defect, so a missed reference set changes which image is cited, not whether a finding holds. The weakest reference coverage is for native Mac controls: only one help screenshot is a native Mac window.

---

## 10. Open questions for the operator

1. C3 rests on an inferred AppKit behavior. Should one render of a sheet in Dark with the default accent and one in Ultra Dark confirm it before the change, or is the change wanted either way, since `.Skilled Transcriber(.primary)` is the documented rule?
2. L1 caps Settings, Timeline and Dictations at 960 pt. Is a capped, centered column wanted on those pages, or should they stay full width with only the title edge fixed?
3. L5 and K5 change many 100 percent renders. Land them as their own phase after the S items, or leave them out?

## Answers (operator, 2026-12-10)

1. C3: switch the 16 prominent buttons to Skilled Transcriber's own primary button. No render first.
2. L1: Settings, Timeline and Dictations keep full width. Every other page takes the capped frame.
3. The spacing and opacity sweeps are their own phase, after the small fixes.
