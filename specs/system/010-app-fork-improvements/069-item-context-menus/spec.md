---
title: "Feature Specification: Phase 69: item-context-menus"
description: "A right click on any item that has item actions should open the shared action panel anchored below the item, with that item's contextual actions only and no screen section, instead of a native menu or nothing. One modifier, one placement rule, then adoption across every surface that offers item actions."
trigger_phrases:
  - "right click context menu items"
  - "anchored action panel"
  - "context menu below item"
  - "replace native contextMenu"
  - "item actions on right click"
  - "secondary click action panel"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 69: item-context-menus

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1, a consistency request from the operator |
| **Status** | Closed on 2026-12-17: landed in commit `71ed2096` in this clone, closing records in the single records commit, the build, the screenshot render and both gate runs at the landed commit run by the orchestrator, hidden install deferred to the operator and manual checks in the installed app deferred to the operator |
| **Created** | 2026-12-14 |
| **Branch** | none, built in this clone as a local commit without a branch or push |
| **Parent Spec** | ../spec.md |
| **Phase** | 69 of 69 |
| **Predecessor** | 068-today-card-click-actions |
| **Successor** | None |
| **Handoff Criteria** | This packet validates with `RESULT: PASSED`, Q1 to Q8 are answered with dated defaults, every acceptance row is Met or Deferred to the operator with its reason, the hidden install and manual checks are deferred to the operator, and the orchestrator lands the records commit. |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

**Scope Boundary**: how a secondary click on an item opens item actions. It covers one shared modifier, one placement rule, one menu presenter per window (revised by the UI review fixes, 2026-12-17), one keyboard command, the adoption of that modifier on every surface that already builds item actions, the removal of the native `.contextMenu` uses it replaces, and the tests, screenshots, catalog, playbook and changelog that follow.

It does **not** invent new actions, change the action list of any surface, change what Command-K opens, reorder the action panel, or touch the recording, storage, chat or CLI behaviour behind an action. The screen-level section of Command-K stays exactly as it is. Surfaces with no item actions get no menu.

**Dependencies**:
- `MuesliActionPanel` and `MuesliActionPanelLogic` in `muesli-list-components.swift:571-825`, which this reuses unchanged.
- Each surface's existing item-action builder. The survey below names them; most surfaces already separate item actions from screen actions.
- `scripts/fork.sh` `TEST_FILTERS`, because a suite that is not listed never runs in the gate.
- The shot list of `screenshot-reference-render-tests.swift`, which needs one new shot per adopted surface.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### Overview
Right clicking an item opens that item's own actions in a panel anchored below it, and Command-K separates item actions from page actions.

### Problem Statement

The operator asked, verbatim: "also right mouse clicking on a item should open a context menu similar to actions but placed below item as dropdown (absolute) with only context / logic actions you can take per meeting item. The above logic should be implemented for every case across app where a clickable item has contextual actions".

A second sentence, same day, splits the problem in two: "also better to seperate actions. So actions based on selected item vs global actions related to page". In Command-K the two groups are separated by a hairline and no header, so the reader cannot tell where the item's actions end and the page's begin; the right-click menu has no group at all, because it has no pointer path.

### Operator Decisions (2026-12-14)

| Decision | Verbatim | Consequence |
|----------|----------|-------------|
| Separation | "also better to seperate actions. So actions based on selected item vs global actions related to page" | Command-K labels its two groups with headers: the item's title first, then the page name. The right-click menu draws only the item group. |
| Coverage | "The above logic should be implemented for every case across app where a clickable item has contextual actions" | Every surface in section 3.2 adopts the modifier; a convention test keeps them on it. |

Today an item offers its actions in three unrelated ways. On a Meetings row, a right click does nothing at all and the item actions exist only behind Command-K or a shortcut. On an Activity, Dictations, People, Dictionary or Models row, a right click opens the system menu, which draws its own type, spacing and colors and drops every section title, icon and key cap. On the meeting page, the transcript bubble and the speaker chip, an item action is a hover button or a popover. The same command therefore looks like three different products depending on where the item sits, and on the Meetings list, the surface the request names first, there is no pointer path at all.

### Purpose

Give every item one secondary-click path that opens the app's own action panel below the item, showing only that item's actions, with the search field, key caps, disabled states and keyboard navigation the panel already has. One modifier provides it, one placement rule positions it, and one source test keeps every surface on it.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

```text
$ cd muesli-app/native/muesli-native/sources/muesli-native-app
$ grep -rn "\.contextMenu" . --include=*.swift | wc -l
10
$ grep -rn "MuesliActionPanel(" . --include=*.swift | wc -l
5
$ grep -rn "private func actionSections\|private var actionSections" . --include=*.swift | wc -l
9
$ grep -rn "MuesliListRow(" . --include=*.swift | wc -l
8
$ ls *.swift | wc -l
421
```

Ten native context menus, five action-panel hosts and nine screen action builders across 421 app sources. The panel is built once (`muesli-list-components.swift:711`) and hosted with a bottom-trailing overlay on five surfaces (`meetings-view.swift:1302`, `activity-list-components.swift:255`, `dictionary-view.swift:628`, `meeting-detail-view.swift:3048`, `global-search-panel.swift:851`). No anchored mode exists: the panel's only placement is `.padding(.trailing, rem(8)).padding(.bottom, rem(6))` inside a bottom-trailing `ZStack`.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:research -->
## 3. SOURCE SURVEY

### 3.1 How the panel is built and presented

| Concern | Source | Fact |
|---------|--------|------|
| The action model | `muesli-list-components.swift:571-593` | `MuesliAction` carries id, title, symbol, shortcut, role, enabled, `shortcutIsMenuOwned`, optional children and a closure. `MuesliActionSection` carries id, optional title and actions |
| The pure logic | `muesli-list-components.swift:595-629` | Filter by every query word, flatten, shortcut lookup, first enabled id, move by one |
| The open state | `muesli-list-components.swift:631-706` | Page stack, query, selection, `open`, `close`, `currentSections`, `visibleSections`, `selectedID`, `move`, `run`, `back` |
| The view | `muesli-list-components.swift:708-825` | A 330 point rounded panel with a bare search field (34), a hairline, a scroll capped at 340, one row per action, key caps, a Return cap on the selected row, a chevron for a page, a coral destructive role, a disabled ink and an inset top highlight |
| Section separation | `muesli-list-components.swift:740-745` | A hairline between sections. `MuesliActionSection.title` is never drawn as a header; it only names the section in code and becomes the page title for a second-level page (`:686`) |
| Meetings item versus screen | `meetings-view.swift:1125-1134` | One section with id `meeting` or `event` first, then one with id `screen` |
| Meetings item actions | `meetings-view.swift:1136-1180` | Open, copy notes, pause or resume, capture mode, stop, rename, move with a folder page, delete |
| Meetings screen actions | `meetings-view.swift:1236-1271` | New meeting, ask, import audio, import from Granola, templates, sort, range, activity, people, insights, iCloud, clear filters |
| Presentation today | `meetings-view.swift:676-680,1302-1320` | A bottom-trailing overlay inside the page's `ZStack`, with a transparent click catcher behind it |
| Open paths today | `meetings-view.swift:690-695,1399-1402` | The action bar request and Command-K. There is no pointer path |
| Row hit area | `muesli-list-components.swift:211-272` | `MuesliListRow` has a double-click activate, a simultaneous single-click select, hover state, a combined accessibility element and no context menu |

The separation the request needs already exists in the model: the item section is built before the screen section, and `actionSections` returns both. A surface can hand the modifier only the item array, so the anchored mode never sees a screen action.

### 3.2 Every surface that has item actions today

| Surface | Source | Item actions | Right click today |
|---------|--------|--------------|-------------------|
| Meetings list row | `meetings-view.swift:1060-1072`, actions `:1125-1134,1136-1180` | Open meeting, copy notes, pause or resume, capture mode, stop, rename, move to folder, delete | None |
| Today band card | `meetings-view.swift:980-1008`, actions `:1193-1234` | Join, join alternative, capture mode, add to meetings, add to folder, hide from Today | None |
| Activity feed row | `activity-feed-view.swift:358-368`, row `activity-list-components.swift:135-175` | Open, copy, paste, show details, copy CUA trace, delete by kind | Native menu, `activity-list-components.swift:158-165` |
| Dictations row | `dictations-view.swift:373-382`, same row component | Copy, paste, show details, copy CUA trace, delete | Native menu, same site |
| Vidshot row | `activity-list-layout.swift:246-250,260-274` through the activity row | Copy summary and transcript, delete | Native menu, same site |
| People row | `people-view.swift:278-311,386-439` | Play sample, rename, merge with, open one of their meetings, delete person | Native menu, `:301-310` |
| Person voice sample | `person-voice-detail-view.swift:66-99` | Delete sample | Native menu, `:72-76` |
| Dictionary row | `dictionary-view.swift:345,642-700`, helper `:359-374` | Edit word, set threshold, edit tags, duplicate, select, delete, plus Add word, import, export, suggestions and clear filters on the screen | Native menu with submenus, `:345` |
| Models row | `models-view.swift:351-370,744-809` | Update, set active, download, pause, choose variant | Native menu, `:360-369` |
| Shortcuts row | `shortcuts-view.swift:575-609` | Record, reset, turn on or off, review access | None |
| Chat index row | `meeting-chat-view.swift:483-506,515-529` | Open, rename, delete | Native menu, `:499-506` |
| Chat history row | `meeting-chat-view.swift:369-388` | Rename, delete | Native menu, `:384-387` |
| Composer skill row | `meeting-chat-view.swift:845-880` | Duplicate, edit | Native menu, `:873-876` |
| Sidebar folder | `sidebar-view.swift:560-607` | New subfolder, rename, move to top level, delete | Native menu, `:588-606` |
| Sidebar tab | `sidebar-order.swift:198-228` | Move up, move down, reset order | Native menu, `:213-220` |
| Meeting page | `meeting-detail-view.swift:2845-2866`, logic `meeting-detail-chrome.swift:136-160` | Copy, notes, transcript, ask, resume, follow up, pause, capture mode, stop, mark moment, record screen, discard, play, regenerate, restore, edit, rename, people, show recording, export with template, retranscribe, move, delete | None |
| Transcript bubble | `live-transcript-view.swift:34-80`, `transcript-bubble.swift:69-100` | Copy | None; a hover copy button |
| Speaker chip | `meeting-speaker-assignment-view.swift:745-787` | Change who this is | None; a popover picker |
| Search result row | `global-search-panel.swift:693-706`, panel actions `:743-765` | Open, copy text, scope, app filter, period | None |
| Insights | `insights-view.swift:43,160-200` | None at item level; refresh and share are page buttons | None |
| Meeting template row | `meeting-templates-manager-view.swift:202-238` | Edit, delete | None; inline buttons |
| Time Turner rows | `time-turner-view.swift:449`, `time-turner-todos-view.swift:121`, `time-turner-recap-view.swift:228` | Filter and mode menus only, no item actions | None; Time Turner is off by design and exempt |

### 3.3 The native menus this replaces

| File and line | Menu | What it drops |
|---------------|------|---------------|
| `activity-list-components.swift:158-165` | Activity and Dictations item actions | Icons in bold, section shape, disabled ink, key caps |
| `dictionary-view.swift:345` with `:359-374` | Dictionary item actions and their submenus | Search, the key caps, the panel look; submenus become system submenus |
| `models-view.swift:360-369` | Model actions, children omitted entirely at `:362` | Any second-level action is unreachable by right click |
| `people-view.swift:301-310` | Person actions, children omitted at `:303` | Merge and open-a-meeting pages are unreachable by right click |
| `person-voice-detail-view.swift:72-76` | Delete sample | Consistent look |
| `meeting-chat-view.swift:384-387,499-506,873-876` | Rename and delete, chat actions, skill actions | Key caps and the panel look |
| `sidebar-view.swift:588-606` | Folder actions, with one `Divider()` at `:601` | The one separator rule the panel already owns |
| `sidebar-order.swift:213-220` | Tab reorder | The panel look and its hover and selected states |

Two of the eight menus already hide an action because their builder skips children, so this is not only a look change: it restores reachable pages on Models and People.
<!-- /ANCHOR:research -->

---

<!-- ANCHOR:scope -->
## 4. SCOPE

### In Scope
- One view modifier, `.muesliItemContextMenu(id:title:sections:onClose:)`, that opens the shared panel anchored to the item on a secondary click or Control-click.
- One menu coordinator per window and a presenter in each window that hosts an adopting surface, drawing its own window's panel, the outside-click catcher and the focus handoff, one menu at a time (revised by the UI review fixes, 2026-12-17).
- One placement function with a measured anchor, a flip near the bottom edge, a clamp at both window edges and a fixed panel size taken from the panel itself.
- One keyboard command for the context-menu key where the keyboard has one, and Shift-F10.
- Adoption on the surfaces in section 3.2 that have item actions, Meetings rows first.
- Removal of the eight native menus in section 3.3, except a text-range menu, which stays native.
- Tests: source convention, placement, hit resolution, keyboard, focus restore. One screenshot per adopted surface plus the flipped state.
- Catalog, playbook, changelog, markers, feature list and the architecture note.

### Out of Scope
- New item actions, or a change to any action, shortcut, enabled rule or confirmation.
- The Command-K root, its screen section and its bottom-trailing placement.
- Surfaces with no item actions: Insights cards, Time Turner, the template picker's non-row chrome.
- Any change to the running app, the operator's library or the stored data during this packet.
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 5. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | A secondary click or Control-click on an item with item actions opens the shared action panel anchored below the item, containing only that item's sections and no screen section |
| REQ-002 | The anchored panel keeps the search field, the query filter, the key caps, the disabled states, the destructive role, the second-level pages, arrow keys, Return and Escape |
| REQ-003 | The panel is placed below the item's bottom edge, left-aligned to the click, flipped above when there is no room below, clamped inside the window, and only one is open at a time |
| REQ-004 | An outside click, Escape, a scroll outside the panel, window resize or window resign closes it and returns focus to the list's search field, where the arrow keys move the row selection, without running a row action. The list keeps the field focused by design, so the row stays selected rather than focused (revised by the UI review fixes, 2026-12-17) |
| REQ-005 | The shape is accessible: a named group, a label naming the item, focus into the search field, Escape back, and a keyboard open path |
| REQ-006 | Every surface in section 3.2 that has item actions adopts the modifier, and the eight native menus in section 3.3 are gone |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-007 | One source test fails when a surface with item actions lacks the modifier or still uses a native context menu |
| REQ-008 | Placement and hit resolution are pure functions with unit tests for below, flip, clamp, topmost region and no region |
| REQ-009 | A screenshot per adopted surface, plus the flipped-up state and a second-level page, is rendered and reviewed |
| REQ-010 | Tests, catalog, playbook, changelog, markers, feature list, architecture note and the user guide follow the change |
| REQ-011 | Command-K draws a header naming the item above its item group and a header naming the page above the global group, and the right-click menu draws the item header only |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 6. SUCCESS CRITERIA

- **SC-001**: A right click on the third Meetings row draws the panel below that row, with Open meeting, Copy notes, Rename and Move to folder, and no New meeting or Import audio file.
- **SC-002**: The same click on a row near the bottom of the window draws the panel above the row, fully visible.
- **SC-003**: Escape and an outside click each close the panel, and the row is still selected and not opened.
- **SC-004**: The convention test fails on a probe file that uses `.contextMenu` and on a probe surface that drops the modifier, and passes on the final tree.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 7. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | Replacing a native menu loses system accessibility and the text-range menu | VoiceOver users lose the familiar menu, and a text selection loses Copy | Keep the native menu for a text range, give the anchored panel a named group and a label, and keep every key path |
| Risk | One AppKit right-click monitor per row | Cost on a long list, and a leaked monitor on row recycling | One monitor per window with a registry of visible row regions, removed on dismantle |
| Risk | A window-level overlay sits above sheets, alerts and notifications | A menu can cover a confirmation it opened, or the reverse | Insert the presenter below the sheet and notification layers, and close on sheet presentation and window resign |
| Risk | Right click fights `.onDrag` on sidebar folders and tabs | A drag starts on a secondary click, or a menu opens during a drag | The registry ignores a press while a drag session is active, and the drag remains on the primary button |
| Risk | Adopting all surfaces at once | One regression hides the others | Adoption in four batches, Meetings first, each batch with its own screenshot and gate run |
| Risk | The panel's 330 point width does not fit a narrow window | A clipped menu at the 520 point minimum | Clamp x and flip above; the panel width is already used at that window size by Command-K |
| Dependency | `scripts/fork.sh` `TEST_FILTERS` | A suite not listed never runs | Add each new suite in the same commit as the test |
| Dependency | `062`, `065` and `068` in flight | They edit the same row and card code | Adopt on the tree after they land, and re-run the convention test before the gate |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:context -->
## 8. CONTEXT

Three screenshots sit in `context/`, which is local-only: they show real meeting titles, a
folder chip and action labels and must never be copied into app docs, tests, fixtures, a
screenshot set or the public repository. `context/README.md` describes each one.

| File | What it shows |
|------|---------------|
| `context/CleanShot 2026-12-14 at 16.24.26.png` | A Processing row and a finished row with a folder chip; the surface the request names first, where a right click does nothing |
| `context/CleanShot 2026-12-14 at 16.24.39.png` | Command-K: item actions, a hairline, then global actions; the separation the request wants labelled |
| `context/CleanShot 2026-12-14 at 16.25.43.png` | A second Command-K frame with no header above either group; the evidence for the second request |

<!-- /ANCHOR:context -->

---

<!-- ANCHOR:questions -->
## 9. OPEN QUESTIONS (ANSWERED)

| ID | Question | Why it matters | Proposed default |
|----|----------|----------------|------------------|
| Q1 | Does a right click select the row first? | Several surfaces build item actions from the selection, so an unselected row may act on the previous item | Select the row, do not open it; the detail pane behind the menu then shows the same meeting |
| Q2 | Is the menu left-aligned to the click point or to the row's leading edge? | It decides whether a click near the right end of a row drifts | Left-aligned to the click point, clamped to the row's leading edge and the window |
| Q3 | Is the item's name drawn as a title inside the menu? | It tells two similar rows apart, but adds a row of chrome | Answered 2026-12-14 with the group headers: the item's title draws as the header above its group and as the accessibility label, and the page name draws above the global group in Command-K only |
| Q4 | Does the search field keep the caret on open? | Typing to filter is the panel's habit, but a pointer user may expect the click point to rule | Yes, the field takes the caret and the first enabled action is selected |
| Q5 | Does a text range keep its native menu? | Replacing it would remove Copy and Select All from selected text | Yes, text ranges keep the native menu; the modifier applies to rows, cards and chips |
| Q6 | Does a surface with one action still show the menu? | A one-item menu is noise, but inconsistency is worse | Yes, show it; a one-action surface stays consistent |
| Q7 | Do the hover affordances stay? | The dictionary more button and the transcript copy button are discoverability | Yes; the modifier is an addition, and Q5 covers text |
| Q8 | Is Shift-F10 the keyboard open path, or a new chord? | The context-menu key is absent on most Apple keyboards, and every chord must be free of the main menu | Shift-F10, plus the context-menu key where a keyboard sends one; no new letter chord |

### Answers (recorded 2026-12-17)

Q3 was answered by the operator on 2026-12-14 and keeps that answer. Each other
question took its proposed default under the overnight directive, 2026-12-17.

| ID | Answer | Decision text |
|----|--------|---------------|
| Q1 | Yes: a right click selects the row and does not open it, and the detail pane behind the menu shows the same meeting | default taken under the overnight directive, 2026-12-17 |
| Q2 | Left-aligned to the click point, clamped to the row's leading edge and the window | default taken under the overnight directive, 2026-12-17 |
| Q3 | The item's title draws as the header above its group and as the accessibility label, and the page name draws above the global group in Command-K only | Answered 2026-12-14 with the group headers |
| Q4 | Yes: the search field takes the caret on open and the first enabled action is selected | default taken under the overnight directive, 2026-12-17 |
| Q5 | Yes: text ranges keep the native menu and the modifier applies to rows, cards and chips | default taken under the overnight directive, 2026-12-17 |
| Q6 | Yes: a one-action surface still shows the menu | default taken under the overnight directive, 2026-12-17 |
| Q7 | Yes: the hover affordances stay and the modifier is an addition | default taken under the overnight directive, 2026-12-17 |
| Q8 | Shift-F10 plus the context-menu key where a keyboard sends one, with no new letter chord | default taken under the overnight directive, 2026-12-17 |
<!-- /ANCHOR:questions -->
