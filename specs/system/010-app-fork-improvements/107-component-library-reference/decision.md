---
title: "Decision: Phase 107: component-library-reference"
description: "Recommended part-based component architecture for the design system, read from Untitled UI and eight other open-source libraries, with concrete changes for packets 087 to 095."
trigger_phrases:
  - "component architecture decision"
  - "untitled ui component architecture"
importance_tier: "normal"
contextType: "research"
---
# Decision: a part-based component architecture for the design system

The operator, verbatim: "Check online opensource component livraries like untitled ui, use those as base / reference for component design and component architecture" and "Untitled ui is really good but also look up others and download them in new context subfoldee".

Research and design only. No app source changed. The downloads are in `specs/system/context/component-libraries/` (gitignored), listed in `research/libraries.md`. The per-component reference is `research/component-reference.md`.

---

## 1. What the libraries agree on

Nine libraries were read. Untitled UI is the base the operator named, and it is built on React Aria Components, so its look and its behaviour come from two layers: a styled layer that owns anatomy, variants, sizes and states, and a behaviour layer that owns keyboard, focus and accessibility. Radix, Base UI, Ark and Headless UI are behaviour layers. shadcn and Mantine are styled layers. Five things hold across all of them:

1. **A component is a set of named parts that share one state.** Root, Trigger, Content, Item, Group, Label, Separator, Indicator. Untitled UI ships them as a namespace object (`Dropdown.Root`, `Dropdown.Item`, `Dropdown.Separator`).
2. **States are data, not styling branches.** Every library hands each part a state record (hovered, pressed, focus visible, selected, disabled, open) and the style reads it.
3. **One collection model drives menus, selects, comboboxes and lists.** React Aria's collection sits under Menu, Select, ComboBox, ListBox and GridList. The row and its keyboard are written once.
4. **Size and variant are two separate axes**, set once at the Root and inherited by every part through context.
5. **The keyboard and accessibility contract is the WAI-ARIA pattern for that widget**, and it lives in the behaviour layer, never in the styled one.

---

## 2. Recommended architecture for the design system

Adopt Untitled UI's split for the app: **a styled layer of `Skilled Transcriber*` components that reads a behaviour layer of shared models.** SwiftUI and AppKit play the role React Aria plays on the web.

1. **Parts, not monoliths.** Each component is a Root view plus named part views, for example `TranscriberMenu` with `.Section`, `.Item`, `.Separator`, or a data model the Root renders. The Root owns state and passes it to the parts through a private `EnvironmentKey`. A part outside its Root fails a debug assertion.
2. **Data-driven collections.** Menus, pop-up buttons, comboboxes, context menus and the status panel render one row model (`TranscriberActionSection` and `TranscriberAction`, extended with a mark, a group kind and child pages). Search, keyboard, type-to-select and VoiceOver all walk that same array.
3. **One state record per control.** Extend `TranscriberControlState` into a `Configuration` struct (hovered, pressed, focused, selected, disabled, open, invalid) that every style receives, as `ButtonStyle.Configuration` does. No part computes its own hover.
4. **Two axes, set once.** `TranscriberControlSize` (small, regular, large) and a per-component `kind`, both put in the environment by the Root. Sizes map to `TranscriberTheme` roles and `rem()`, never to web pixel values.
5. **One surface, two hosts.** Every popup surface (menu, pop-up list, popover, date popover, combobox list) draws the same Menu panel surface. The in-window layer hosts Command-K. The floating `NSPanel` host from 094 hosts everything that must cross a window edge. Placement is one pure function with tests.
6. **Behaviour from the platform first.** Where SwiftUI or AppKit already carries the WAI-ARIA contract (`Toggle`, `DatePicker`, `.help()`, `TextField`, `.sheet`), wrap it in app chrome. Build custom behaviour only where the platform has none or the operator ruled it out (menus, per 094).
7. **Accessibility as a part.** Where SwiftUI has no role (menu, menu item, grid cell), the host adds an `NSAccessibilityElement` tree. Every component's doc entry lists its WAI-ARIA pattern and the VoiceOver reading.
8. **Anatomy, variants, sizes and states documented per component.** Each `DS/README.md` component entry follows the same five headings as `research/component-reference.md`, and `design-system.html` section 06 draws the state matrix.
9. **Untitled UI is the anatomy reference, not the visual one.** Its slots, variant lists and state lists set the checklist. Colour, type, radius and spacing stay the app's own roles under the Raycast ledger in `DS/styles/mapping.md`.
10. **Grow by use.** Add a variant or a size only when a screen needs it. Untitled UI's six avatar sizes and twelve badge hues are a menu to choose from, not a target.

### What this means for the current components

| Today | Recommended |
| --- | --- |
| `TranscriberActionPanel`, the context menu layer, SwiftUI `Menu` and `Picker` | One Menu panel collection, three triggers (`TranscriberMenuButton`, `TranscriberPopUpButton`, context region), two hosts. As 094 v2 specifies, plus the combobox (List with field) |
| `TranscriberSegmentedSwitch` and `TranscriberKeyedSegments` | One `TranscriberSegmentedControl` with a `.switch` and a `.keyed` style, a sliding Indicator and the radio group keyboard |
| Private `ThresholdSlider` in the Dictionary view | A shared `TranscriberSlider` with Value, Track, Indicator, Thumb and Marks, used by the Dictionary and the 087 size slider |
| `TranscriberListAvatar` | `TranscriberAvatar` with Image, Fallback and Status parts, plus `TranscriberAvatarGroup` |
| `TranscriberBadge` | Unchanged, plus a dot variant and a removable chip in a `TranscriberTagGroup` |
| `TranscriberEmptyState` | Unchanged parts, plus an inline size and the heading trait |
| The 088 editable table parts | Unchanged, plus header sort announced to VoiceOver and cells labelled with their column |
| `.popover`, `.sheet`, `NSAlert`, `.help()` | Kept, wrapped in `transcriberPopover`, `TranscriberDialog` and the existing `.help()`. A toast queue in the action bar is new |

---

## 3. Per-packet changes

Status as read on 2026-12-17: **088 is built** (landed in `~/transcriber-recovery/land/q088/src` as `0c96770d`). **089 to 093 are building now** (089 has its feature commit `4e94fe1d` in `~/transcriber-recovery/land/q089/src`, 090 to 093 are not yet in a landing tree). **087, 094 and 095 are design.** "Built" changes go to a follow-up, "building" changes go to the running worker only if they are cheap and do not reopen a decision, and "design" changes go into the packet before its build starts.

### 087 Finder folder browser (design, round four recommends the timeline tile)

1. Build the tile grid as a **GridList**: a `TranscriberTileGrid` whose items have Media, Label and Meta parts, so the timeline tile is one Media and list and column views reuse the same item with a row layout.
2. Give the grid the WAI-ARIA layout grid keyboard: two-dimensional arrows, Home and End, Space selects, Return opens, Command-A, and type-to-select by folder name, which Finder also has.
3. Give each tile a spoken summary ("Dailies, 12 meetings, latest 2 days ago"), since the timeline is a picture VoiceOver cannot read.
4. The icon size slider uses the shared `TranscriberSlider` with three Marks at the tier boundaries, and `.accessibilityValue` reads "Medium" rather than a number.
5. The optional tag dot (round four, Q2) is the Badge dot variant.

### 088 Dictionary inline fields (built)

1. Follow-up: announce the sort on the active header (`aria-sort` equivalent) and label each cell with its column for VoiceOver.
2. Follow-up: lift `ThresholdSlider` and `ThresholdEditor` out of `dictionary-view.swift` into the shared `TranscriberSlider`, with the Loose, Default and Strict presets as Marks and `accessibilityAdjustableAction`.
3. Follow-up: make the tag cell a `TranscriberTagGroup` (arrows between tags, Delete removes, a trailing add button), matching React Aria's TagGroup.
4. Verify in the build, no change expected: the navigation and edit modes behave as the decision wrote (arrows move rows, Return edits, Tab moves cells, Escape leaves).

### 089 People inline fields (building)

1. Cheap, for the running worker if not already done: the folded-out meetings rows carry `aria-expanded` semantics on the disclosure (`.accessibilityValue("Expanded")` and an action to toggle), and the play button is labelled "Play voice of" plus the name.
2. The avatar in the Name column uses the Root, Image and Fallback order (contact photo, then initials) and is hidden from VoiceOver because the name is in the cell.
3. The amber pinned group header is a `TranscriberTableGroupHeader` with the heading trait.
4. After it lands: the same two table follow-ups as 088 (announced sort, labelled cells), done once in the shared table.

### 090 Templates page refinement (building, option A)

1. The placeholder chip groups are a `TranscriberTagGroup` in non-removable mode: arrows between chips, Return or Space inserts at the caret, each chip labelled "Insert placeholder" plus its name.
2. The icon button beside the name opens its grid through `transcriberPopover` with a Title part ("Choose an icon"), and the grid is a small GridList with arrow keys.
3. The Fallback tag on Auto is a neutral `TranscriberBadge`.
4. The "Use for new meetings" switch stays `TranscriberSwitchStyle`. No change.

### 091 Chat settings and model selector (building, option A)

1. The model picker is the Menu panel **List with field** variant (a combobox), not a new popover list: grouped by provider, the filter field keeps focus, Return chooses for this chat, Command-Return sets the default, Right opens the model settings page as a drill-in page.
2. Capability badges are neutral `TranscriberBadge`s with a symbol, and the connection or download state is the dot variant, never colour alone.
3. The header chip is a `TranscriberMenuButton` trigger whose label shows the value, so it gets the trigger keyboard (Space, Return, Down open) and the `menuButton` role.
4. The inspector is a side panel with a Title and a Close part, and Escape closes it when it overlays the conversation.
5. The creativity control is the shared `TranscriberSlider` with named Marks (None to Maximum) and a disabled state with its reason, as the decision asks.

### 092 Chat skills menu (building, option A)

1. The grouped skills popover is the Menu panel **List with field** variant, not a custom SwiftUI list. That removes the "own keyboard and VoiceOver work" the decision names as option A's cost, because the Menu panel carries both.
2. Groups are Sections with a Label part (From your history, Meeting templates, Yours). The one-line description is the row's supporting text slot, which Untitled UI's select item also has.
3. The preview footer is the list's Footer part, as in Untitled UI's `Select.Footer`.
4. The Manage skills sheet uses `TranscriberDialog` (Header, Body, Footer). "Show in menu" is the checkbox mark, and drag to reorder needs a keyboard alternative (Move up and Move down actions in Command-K).

### 093 Settings modal (building, option A, a separate window)

1. The toolbar tabs are a second `TranscriberUnderlineTabs` type ("toolbar", icon over label) with the WAI-ARIA tabs keyboard, and Command-1 to Command-8 select tabs inside the window, as many macOS settings windows do. That is one answer to the View menu question the decision leaves open in its section 5, for the operator to weigh against the decision's own proposal.
2. Every pop-up button inside Settings becomes `TranscriberPopUpButton` in the floating host, so a pop-up near the bottom of the smaller window is never clipped (094 v2 section 8 names this risk).
3. Search hits use the Menu panel's row and highlight, and Return flashes the target row, as the decision says.
4. Escape layering (clear the query, then close) is the same rule the combobox uses, so write it once in the shared search field.

### 094 Stop and discard, Menu panel v2 (design)

The libraries confirm v2. Changes:

1. Add a **List with field** that is a true combobox: the field keeps focus and VoiceOver hears the highlighted row through focused-element notifications. v2 lists the variant but not this rule.
2. Name the parts in the spec, so the build makes them parts: Root, Trigger, Host, Content, Section, Label, Item (mark, icon, title, value, key cap, chevron), Separator, Page, Back, Filter, Empty, Footer.
3. Add an **Empty** part (no matches, with the typed text echoed), which Base UI and Untitled UI's command menu both show and v2 does not draw.
4. Keep drill-in submenus. React Aria's cascade with a pointer triangle and hover delay is the reference for what drill-in avoids, and section 5's four reasons stand.
5. Keep E5 (native date entry). React Aria's date field shows how much a custom one costs. The calendar popover moves to the Menu panel surface with Untitled UI's header row (title, previous, next, Today) and optional presets for the chat scope picker.
6. The discard sheet uses `TranscriberDialog` with Cancel as the default button and the destructive action on Command-Backspace, the alert dialog contract mapped to macOS.

### 095 Phosphor icons (design, approved, waits for the chain)

1. Give every component's icon slot a size from the component's `TranscriberControlSize`: small rows take `glyphSmall`, regular take `glyphMedium`, large take `glyphLarge`. Untitled UI's components size their icons from the Root size the same way.
2. The mark column glyphs (check, dash) and the submenu chevron are part of the Menu panel component, so they switch to Phosphor once, in slice 4, with the shared renderers.
3. Icon-only triggers (the dots button, header icon buttons) carry their own accessibility label, as Untitled UI's `DotsButton` does with "Open menu". 095 already states this rule, so this is a check, not a change.

---

## 4. What is not recommended

- **No web components or web styling.** Nothing here proposes a web view, Tailwind values, Untitled UI's colours or its type scale.
- **No rebuild of platform controls that already carry the contract**: switches, date fields, text fields, `.help()` tooltips, sheets and the system text context menu.
- **No new component without a second user.** Each new shared component above names at least two screens that use it.

---

## 5. Open questions for the operator

1. Adopt the part-based architecture of section 2 as the design-system rule, documented in `DS/README.md` with the five headings per component? The recommendation assumes yes.
2. Merge `TranscriberSegmentedSwitch` and `TranscriberKeyedSegments` into one component with two styles?
3. Send the cheap 089 to 093 items in section 3 to the running workers now, or hold all of them for one follow-up packet after the chain lands? The recommendation is to hold them, so no running build changes direction, except 092 item 1, which removes work rather than adding it.

## Operator decisions

On 2026-12-17 through the review questions:
- Timing: "One follow-up packet (Recommended)". The changes to 088 and 089 to 093 wait for one packet after the chain lands. The skills popover change went into the 092 brief because it removes work.
- Segmented controls: "Merge (Recommended)". TranscriberSegmentedSwitch and TranscriberKeyedSegments become one component with two styles.
- Architecture: not adopted yet. The operator asked (verbatim): "ask fresh opus medium to analyze, what is the most scalable and maintanable not just ai but also for designers, design engineers". See research/architecture-analysis.md once written.

## Recommendation

The architecture analysis in `research/architecture-analysis.md` scored four candidates for designers, design engineers, AI agents, scalability and maintainability. It recommends a tiered hybrid instead of parts everywhere: simple controls stay single components whose enums are the Figma variant properties, and collections and overlays (the Menu panel family with the custom date field and calendar, the tile grid, tables, tabs, dialogs) become a tested behaviour model plus a data-driven Root with named slots. A component manifest, a token export and guard tests form the design-to-code contract. Its section 5.2 lists the edits to section 2 above, including dropping `DatePicker` and `.popover` from the wrap-native list per the operator's rules, and its section 5.1 gives the migration order. Adoption is the operator's decision.
- Architecture: "Adopt D + scaffold (Recommended)" on 2026-12-17. The tiered hybrid of research/architecture-analysis.md is the design-system rule. A contract-scaffold build (component manifest, README template, manifest tests in report mode, DTCG token export) runs after 094 Step A and before 087. Figma: "No Figma library yet", so tokens are exported in the Figma variables format now and Code Connect waits for a library.
