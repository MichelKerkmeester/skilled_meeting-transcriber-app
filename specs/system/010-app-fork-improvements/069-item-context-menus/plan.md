---
title: "Implementation Plan: Phase 69: item-context-menus"
description: "One modifier opens the shared action panel anchored to an item on a secondary click, one presenter draws it with a flip and a clamp, one command opens it from the keyboard, and adoption runs surface by surface with a source convention test that keeps native menus from coming back."
trigger_phrases:
  - "item context menu plan"
  - "anchored action panel plan"
  - "replace contextMenu plan"
  - "context menu placement rules"
  - "item actions adoption order"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 69: item-context-menus

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift, SwiftUI and AppKit on macOS 14.2, Swift Testing |
| **Tree** | `transcriber-app/native`, edited directly and built with `scripts/fork.sh` |
| **Cache** | `$HOME/Library/Caches/transcriber-spm`, one channel per build, per `transcriber-app/AGENTS.md` |
| **Gate** | `scripts/fork.sh` `TEST_FILTERS`, then `scripts/fork.sh build` |
| **Checkers** | the catalog anchor checker, the playbook checker and `UIPolishConventionTests` in the gate |
| **Testing** | Pure placement and hit tests, a keyboard mapping test, one source convention test, the render suite |
| **Out of bounds** | the running app, `~/Library/Application Support/Skilled Transcriber`, `meeting-notes/`, `config.json`, `local-settings.json` |

### Overview

The panel already knows how to draw item actions, filter them, page them and run them (`list-components.swift:571-825`). What is missing is a second place to put it and a pointer path to open it. The plan adds an anchored request to one coordinator, one window-level presenter, one placement function and one AppKit region that reports a secondary click. Each surface then hands the modifier the item array it already builds and drops its native menu. The only visual work is the anchored panel's look and its renders; every decision, hit rule, key path and test is logic.

### What this plan deliberately reuses

| Reuse | Source | Why |
|-------|--------|-----|
| The panel view | `list-components.swift:711` | The request is "similar to actions", so one view must serve both |
| The panel state and logic | `list-components.swift:595-706` | Filtering, pages, selection and Escape are already solved |
| Item versus screen sections | `meetings-view.swift:1125-1134` | The separation exists; the modifier takes the first array only |
| The outside-click catcher pattern | `meetings-view.swift:1304-1308` | It is the same dismissal contract |
| The focus return pattern | `meetings-view.swift:1358-1361` | Closing the panel already restores the list's field |
| The row hit area | `list-components.swift:262-268` | The row is already one content shape; the region sits in its background |
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [ ] The operator answers Q1 to Q8 in `spec.md`.
- [ ] Packets `062`, `065` and `068` have landed, or the tree confirms none of them edits the rows and cards this packet adopts.
- [ ] The gate baseline is taken from the starting tree, with suite and test counts recorded.
- [ ] Both new suites are added to `scripts/fork.sh` `TEST_FILTERS` in the same commit as the tests.

### Definition of Done
- [ ] The gate passed twice from the final tree, with the delta against the baseline recorded.
- [ ] `scripts/fork.sh build` printed its `ok` line.
- [ ] The catalog anchor checker, the playbook checker and `UIPolishConventionTests` hold their baseline.
- [ ] The convention test names zero `.contextMenu` sites and zero unadopted surfaces.
- [ ] One screenshot per adopted surface exists and was reviewed, and the flipped state is among them.
- [ ] No stored state, setting or database row changed; the app was not touched while the operator used it.
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:design -->
## 3. DESIGN

### 3.1 The modifier, item (a)

New file `item-context-menu.swift`.

```swift
extension View {
    func transcriberItemContextMenu(
        itemID: String,
        title: String,
        sections: [TranscriberActionSection],
        isEnabled: Bool = true
    ) -> some View
}
```

- The modifier adds `.background(TranscriberSecondaryClickRegion { point in ... })`. The region is an `NSView` whose `hitTest` returns nil, so a primary click, a drag and a double click reach the row exactly as they do today.
- `TranscriberSecondaryClickRegistry` keeps one `NSEvent.addLocalMonitorForEvents(matching: .rightMouseDown)` per window. Each visible region registers its frame in window coordinates and a closure. On a press, the topmost registered frame that contains the point wins, its closure runs, and the event is consumed. The monitor is removed when the last region is dismantled.
- Control-click is reported by the same region: the monitor also matches `.leftMouseDown` and acts only when `.control` is in `modifierFlags`. This keeps the control path identical to the right-click path, and a Control-click on a text range is left alone by Q5.
- The closure builds a `TranscriberContextMenuRequest(itemID:title:sections:anchor:pointX:)` and hands it to the window's `TranscriberContextMenuCoordinator`. Opening a second request replaces the first, which is the one-menu rule.
- If Q1 is answered yes, the modifier first calls the surface's `onSelect` through the request, and only then opens. The selection is stored in the row, not inferred by the presenter.
- `isEnabled: false` removes the region, so a pending chat mutation or a busy recording cannot offer a menu that runs a disabled command.

### 3.2 The presenter and the placement, item (b)

- `TranscriberItemContextMenuPresenter` is mounted once per window, in `dashboard-root-view.swift` beside the existing overlays, inside the same content `ZStack` and below sheets and notifications.
- It draws the outside-click catcher (`Color.clear.contentShape(Rectangle()).onTapGesture { close() }`), then `TranscriberActionPanel` with the coordinator's panel state, `.offset(x: placement.x, y: placement.y)`.
- `TranscriberContextMenuPlacement` is pure and testable:

```text
size     = CGSize(width: TranscriberListMetrics.actionPanelWidth,   // 330
                  height: min(measuredHeight, actionPanelMaxHeight))  // capped 375
x        = clamp(pointX, container.minX + margin, container.maxX - margin - size.width)
below    = anchor.maxY + gap
above    = anchor.minY - gap - size.height
y        = below + size.height <= container.maxY - margin ? below
                                                          : max(container.minY + margin, above)
```

- Numbers are the panel's own: width 330 (`list-components.swift:761`), search 34 (`:728`), hairline 1 (`:730`), scroll cap 340 (`:753`), row 32 (`:817`). Those become `TranscriberListMetrics.actionPanelWidth` and `actionPanelMaxHeight` and the panel reads them, so the placement and the view cannot drift apart.
- `measuredHeight` comes from `.onGeometryChange` on the panel, the pattern already used at `global-search-panel.swift:858`. Before the first measure, the capped estimate is used, so the menu never jumps from a wrong flip.
- Below the row means the row's bottom edge plus a 2 point gap, never the pointer's y. The x follows the pointer so a click near the row's end does not drift, and it clamps to the row's leading edge and the window.
- Closing: outside click, Escape on the first page, `close` from the coordinator, `.onDisappear`, a scroll of the host list, a size change of the window, a resign of key, or a sheet presentation. Closing restores focus with the surface's existing `onChange` pattern.
- Running an action reuses `TranscriberActionPanelState.run`: a page pushes and keeps the menu open, any other action closes and comes back to be performed. The closure is the one the surface already put in the `TranscriberAction`, so no action is duplicated.

### 3.3 Keyboard, item (a)

- `TranscriberListCommand` gains `contextMenu` (`list-keyboard.swift:38-41`).
- `TranscriberKeyRouting.command` maps Shift-F10 to it, and maps a context-menu key event where the keyboard sends one. No letter chord is added, so the main-menu collision test is untouched.
- Each adopted surface answers the command by opening the request for the selected item. Where a list owns the keyboard, `ActivityListModel.handle` and the Meetings `handleKey` gain one case.
- Inside the presenter, the panel owns arrows, Return and Escape through its own `transcriberKeyMonitor`, exactly as `handlePanelKey` does today (`meetings-view.swift:1414-1437`). Tab leaves the field for the rows.
- On close, the surface's list field or row takes focus back, so the next arrow key moves the list.

### 3.4 Accessibility

- The presenter is `.accessibilityElement(children: .contain)` with a label of the item title; the search field keeps the identifier `actionPanel.query`, so a UI test can find both modes.
- VoiceOver lands in the search field on open and reads the selected action, then Escape closes.
- The region publishes an accessibility custom action named "Show actions" on the row, so a VoiceOver user reaches the same menu without a pointer.
- `accessibilityAddTraits(.isSelected)` on the row is unchanged; opening the menu does not change the row's trait.

### 3.5 Adoption order, item (c)

One batch per gate run. Each batch removes that batch's native menu in the same commit.

| Batch | Surfaces | Item builder to pass | Native menu to delete |
|-------|----------|----------------------|-----------------------|
| A | Meetings list row, Today band card | `meetingActions`, `eventActions` | none existed |
| B | Activity, Dictations, Vidshot, People, Person sample | `list.actions(for:)`, `itemActions` | `activity-list-components.swift:158-165`, `people-view.swift:301-310`, `person-voice-detail-view.swift:72-76` |
| C | Dictionary, Models, Shortcuts, Chat index, Chat history, Composer skill | `itemActions`, `entryActions`, `chatActions` | `dictionary-view.swift:345`, `models-view.swift:360-369`, `meeting-chat-view.swift:384-387,499-506,873-876` |
| D | Sidebar folders, sidebar tabs, meeting page, search results, template rows, transcript bubble, speaker chip | folder actions, `MeetingsListAction` reorder list, `pageActionSections`, `actionSections`, template row buttons, copy, speaker picker | `sidebar-view.swift:588-606`, `sidebar-order.swift:213-220` |

Meetings first, because the request names it and because it has no menu today, so the first batch proves the new path alone. Today cards follow because they share the section builder. Batch D includes surfaces whose today's behaviour is a hover button or a popover; there the modifier is added and the hover or popover stays, per Q7. Insights and Time Turner are recorded as no item actions, with their reason, in the convention test's table.

### 3.6 Tests and records, item (d)

| Test | Kind | What it proves |
|------|------|----------------|
| `ItemContextMenuTests.placement` | Unit, pure | Below with room, above near the bottom, clamp at the left and right edges, a container smaller than the panel, an anchor at the exact bottom edge |
| `ItemContextMenuTests.registry` | Unit | Topmost region wins, a point in no region returns nothing, a dismantled region is not hit, a press during a drag is ignored |
| `ItemContextMenuTests.command` | Unit | Shift-F10 maps to `.contextMenu`, and the mapping is absent when a field owns the key |
| `ItemContextMenuTests.state` | Unit | A page action keeps the menu open, a leaf action closes it and returns once, Escape steps back then closes |
| `ItemContextMenuConventionTests` | Source scan | Zero `.contextMenu` in the app target outside a named text-range allowlist, and every surface row in section 3.2 either uses `.transcriberItemContextMenu` or is listed as having no item actions |
| `ScreenshotReferenceRenderTests` shots | Render | `context-menu-meetings`, `-today`, `-people`, `-dictionary`, `-chat`, `-flipped`, each in Dark |
| Gate twice | Whole tree | No regression in the 5 panel hosts, the 9 action builders or the 10 replaced menu sites |

The convention test follows `UIPolishConventionTests` (`tests/transcriber-tests/ui-polish-convention-tests.swift:24-76`): it reads `sources/native-app/*.swift` from `#filePath`, skips nothing, and records one `Issue` per site so the failure names file and line. The allowlist is one entry, `NSView`-based text range menus if Q5 keeps any, and it must be empty at close.
<!-- /ANCHOR:design -->

---

<!-- ANCHOR:architecture -->
### 3.7 The two headers (visual owner, Opus medium, with the logic owner wiring the titles)

`TranscriberActionSection.title` exists today but is never drawn (`list-components.swift:740-745`). The change draws it above its group at the metadata size in the tertiary ink, with the item's title from `meetings-view.swift:1125-1134` as the first header and the page name as the second. The anchored menu passes only the item sections, so it draws one header and never the page one. The visual owner sets the type, the spacing above and below, and the render; the logic owner passes the titles.

## 4. ARCHITECTURE

```text
secondary click (rightMouseDown / Control-click)
        |
        v
TranscriberSecondaryClickRegion  (background NSView, hitTest nil)
        |
        v
TranscriberSecondaryClickRegistry (one window monitor, topmost visible region)
        |
        v
.transcriberItemContextMenu  --- request(itemID, title, sections, anchor, pointX)
        |
        v
TranscriberContextMenuCoordinator (one optional request, one panel state)
        |
        v
TranscriberItemContextMenuPresenter (window root)
        |                              |
        v                              v
TranscriberContextMenuPlacement       TranscriberActionPanel (unchanged view)
  below / flip / clamp                 |
                                       v
                            TranscriberActionPanelState.run -> surface action
```

| Concern | Home | Why there |
|---------|------|-----------|
| Secondary click capture | `item-context-menu.swift` | One AppKit seam, one monitor per window, no per-row monitors |
| Placement and clamp | same file, pure functions | Testable without a window |
| One open menu | `TranscriberContextMenuCoordinator` | A single optional request is the one-menu rule |
| Drawing and dismissal | `TranscriberItemContextMenuPresenter` in `dashboard-root-view.swift` | The window root is above every page and below sheets |
| Item actions | the surface's existing builder | The packet adds no action |
| Keyboard open | `list-keyboard.swift` | It already owns the list command map |
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 5. IMPLEMENTATION PHASES

### Phase 1: Seams and pure logic
The placement function, the region registry, the coordinator and the command mapping, with no caller. Records: `ItemContextMenuTests`.

### Phase 2: The modifier and the presenter
The modifier on one fixture row, the presenter in the window root, open, flip, outside click, Escape, focus return. Records: the state tests, the first render.

### Phase 3: Batch A, Meetings and Today (VISUAL + LOGIC)
Logic wires the builders; Opus medium sets the anchored look and draws the two shots. This is the request's own example, so it is reviewed first.

### Phase 4: Batches B and C, the native menu replacement
Logic. Each batch removes its menus and adds its shots.

### Phase 5: Batch D and the remaining surfaces
Logic, with the one visual check of the flipped state in a narrow window.

### Phase 6: Convention, records and gate
The convention test, the shot index, the catalog, the playbook, the changelog, markers, feature list, architecture note, user guide, and the gate twice plus the build.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 6. TESTING STRATEGY

### Unit, not the system

Placement is four numbers and two branches, so it is tested as a function with a container and an anchor, no window. The registry is tested with plain rectangles and a registration order, no AppKit event. The command map is tested with a synthetic key event. The panel state is the existing tested type; the new cases only prove that an anchored request uses the same `run` and `back`.

### What is not a unit test

The actual right-click delivery from AppKit to a row is checked once per batch by hand in the dev lane, because a synthetic `NSEvent` monitor test would assert the mock and not the app. That manual check is one line in `checklist.md` with the lane and the row.

### Screenshots

The render suite is disabled unless `TRANSCRIBER_SCREENSHOT_RENDER=1` and needs a synthetic `CFFIXED_USER_HOME`. Six new shots, each from fixture data only:
- `context-menu-meetings`: the Meetings list with the third row's menu open below it.
- `context-menu-today`: the Today band with a card's menu open.
- `context-menu-people`: a person row's menu with the merge page.
- `context-menu-dictionary`: a word row's menu with the threshold page.
- `context-menu-chat`: a chat index row's menu.
- `context-menu-flipped`: a row at the bottom edge, menu above it.

### Suites and filters

| Suite | State | Filter |
|-------|-------|--------|
| `ItemContextMenuTests` | New | Add |
| `ItemContextMenuConventionTests` | New | Add |
| `ScreenshotReferenceRenderTests` | Exists, not in the gate | Unchanged; render only |
| `UIPolishConventionTests` | Exists | Present; must hold its baseline |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:docs -->
## 7. DOCS AND RECORDS

### App
- `feature-catalog/app-shell/item-context-menu.md`, new, and its index row.
- `manual-testing-playbook/app-shell/item-context-menu.md`, new: right click, Control-click, keyboard, flip, outside click, Escape, one menu.
- `changelog/v0.1.1.0.md`, new or extended, under the operator's next fork release.
- `fork/features.tsv` and `fork/markers.json`: one row and one marker.
- `ARCHITECTURE.md`: the action panel section gains the anchored mode and the one presenter.
- `design-system/README.md` and `styles/mapping.md`: untouched unless the anchored panel needs a new depth or radius value, which the plan does not expect, because the panel keeps its own shadow and radius.
- `references/user-guide.md`: how to reach item actions with the pointer and with Shift-F10.

### Skill
- `references/system-map.md`: the action panel row gains the anchored mode.
- `references/history-and-open-items.md`: the dated line after the build, per the change protocol.
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:logic-visual -->
## 8. LOGIC VERSUS VISUAL

| Work | Kind | Owner | Why |
|------|------|-------|-----|
| Region, registry, monitor | Logic | DeepSeek | AppKit seam, hit rule, lifetime |
| Placement and clamp | Logic | DeepSeek | Pure math with edge cases |
| Coordinator, presenter wiring, focus return | Logic | DeepSeek | State and lifecycle |
| Command map and key path | Logic | DeepSeek | Keyboard semantics |
| Adoption on the 20 surfaces with item actions, plus 2 recorded as having none | Logic | DeepSeek | Mechanical, needs care not taste |
| Convention and unit tests | Logic | DeepSeek | Source scan and pure cases |
| Anchored panel look, gap, flip, shadow direction | Visual | Opus medium | It must read as the same panel, below an item |
| Six renders and their review | Visual | Opus medium | Screenshot judgement |
| Catalog, playbook, changelog, guide text | Logic | DeepSeek | Records, reviewed by the operator |

The seam is Phase 3: DeepSeek lands the modifier and the presenter first, Opus medium then styles the anchored surface and draws it. No step is owned by both.
<!-- /ANCHOR:logic-visual -->

---

<!-- ANCHOR:dependencies -->
## 9. DEPENDENCIES

- Packet `068-today-card-click-actions` edits the Today card row and the meeting row interaction, so batch A lands after it or with a rebase.
- Packet `065-meetings-folders-navigation` edits the folder rows and the sidebar, so batch D lands after it.
- Packet `062-capture-mode-switch` edits the capture action in the meeting item actions; the builder must be read again before batch A.
- The operator's answers to Q1 to Q8. Q1 and Q5 change behaviour and must be answered before Phase 3.
- No worker agents beyond the logic and visual split in section 8.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 10. ROLLBACK PLAN

- Code: revert the commits. Every native menu that was removed is restored by the revert of the commit that removed it, so no menu is lost by an older build.
- State: none. No setting, stored value, database row or file moves in this packet.
- One modifier off: removing `.transcriberItemContextMenu` from one surface returns that surface to its current behaviour and leaves the rest on the new path, because the modifier is additive per view.
- Convention test: if a surface must stay on a native menu, add it to the allowlist with its reason in the same commit, and name it in `spec.md` section 8.
<!-- /ANCHOR:rollback -->
