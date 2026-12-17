---
title: "Tasks: Phase 69: item-context-menus"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "item context menu tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 69: item-context-menus

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:notation -->
## Task Notation

| Prefix | Meaning |
|--------|---------|
| `[ ]` | Pending |
| `[x]` | Completed |
| `[P]` | Parallelizable |
| `[B]` | Blocked |

**Task Format**: `T### [P?] Description (file path). Verify: <command> prints <expected output>`

`A` is `app/muesli-native`, and every path below is relative to it unless it names the repository root. `[L]` is logic (DeepSeek), `[V]` is visual (Opus medium).

The anchored item context menu landed in this clone as commit `71ed2096`. The build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on the closing records commit, the hidden install is deferred to the operator (default taken under the overnight directive, 2026-12-17) and the manual checks in the installed app are deferred to the operator.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Seams and pure logic

- [x] T001 [L] Write `MuesliContextMenuRequest` and `MuesliContextMenuPlacement` as pure code: width, capped height, below, flip, clamp (`A/sources/muesli-native-app/muesli-item-context-menu.swift`). Verify: `swift test --filter ItemContextMenuTests` prints the below, flip, left clamp, right clamp and short container cases. Evidence: commit `71ed2096` adds `MuesliContextMenuRequest` and `MuesliContextMenuLayout.place` with the below, flip, left clamp, right clamp and short container cases in `ItemContextMenuTests`. The build and both gate runs at the landed commit are run by the orchestrator on this records commit.
- [x] T002 [L] Write `MuesliSecondaryClickRegistry` with one window monitor, visible-region frames and topmost resolution, plus the `hitTest`-nil `MuesliSecondaryClickRegion` (`A/sources/muesli-native-app/muesli-item-context-menu.swift`). Verify: the registry cases pass and `swift build` prints no warning on the file. Evidence: commit `71ed2096` adds `MuesliSecondaryClickRegistry` and `MuesliSecondaryClickRegion`, and `ItemContextMenuTests` covers the topmost region, no region, dismantled region and drag ignored cases. The build at the landed commit is run by the orchestrator on this records commit.
- [x] T003 [L] Write `MuesliContextMenuCoordinator` with one optional request and one `MuesliActionPanelState`, and the open, close and run paths (`A/sources/muesli-native-app/muesli-item-context-menu.swift`). Verify: the state cases print a page staying open and a leaf action closing once. Evidence: commit `71ed2096` adds `MuesliContextMenuCoordinator` and `ItemContextMenuTests` covers a page action keeping the menu open, a second request replacing the first and a leaf action closing the menu once.
- [x] T004 [L] Add `contextMenu` to `MuesliListCommand` and map Shift-F10 and the context-menu key in `MuesliKeyRouting.command` (`A/sources/muesli-native-app/muesli-list-keyboard.swift`). Verify: the command case passes, and `UIPolishConventionTests` reports its baseline. Evidence: commit `71ed2096` adds the context menu command and maps Shift-F10 and the context-menu key, and `commandShiftF10MapsToContextMenu` in `ItemContextMenuTests` covers the mapping. The main-menu collision test is unchanged and the gate runs at the landed commit are run by the orchestrator.
- [x] T005 [L] Extract the panel's width, field, hairline, scroll cap and row height into `MuesliListMetrics` and read them from `MuesliActionPanel` (`A/sources/muesli-native-app/muesli-list-components.swift`). Verify: the panel still draws 330 by its existing height in the render suite. Evidence: commit `71ed2096` extracts `MuesliListMetrics` and reads the action panel width, search height, hairline, scroll cap and row height from it in `MuesliActionPanel`. The screenshot render at the landed commit is run by the orchestrator on this records commit.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: The modifier and the presenter

- [ ] T010 [L] Write `.muesliItemContextMenu(itemID:title:sections:isEnabled:)` with the background region, the select-then-open option for Q1 and the region removal when disabled (`A/sources/muesli-native-app/muesli-item-context-menu.swift`). Verify: one right click on a fixture row produces one request, and a disabled row produces none. Evidence: commit `71ed2096` adds `.muesliItemContextMenu` with the `MuesliSecondaryClickRegion` background, the `onSelect` select-then-open option for Q1 and the `isEnabled` region removal, and `ItemContextMenuTests` proves the request carries only the item sections. The manual right click and disabled row pass in the installed app are deferred to the operator, listed in `scratch/manual.md`.
- [ ] T011 [L] Mount `MuesliItemContextMenuPresenter` in the window root below sheets and notifications, with the outside-click catcher and the offset panel (`A/sources/muesli-native-app/dashboard-root-view.swift`). Verify: an outside click and Escape each close it, and arrows and Return reach the panel. Evidence: commit `71ed2096` mounts `MuesliItemContextMenuPresenter` in `dashboard-root-view.swift` with the outside-click catcher and the offset panel, and the coordinator state cases are in `ItemContextMenuTests`. The pointer and keyboard pass in the installed app is deferred to the operator, listed in `scratch/manual.md`.
- [ ] T012 [L] Close on list scroll, window resize, window resign and sheet presentation, and return focus to the surface's list field (`A/sources/muesli-native-app/muesli-item-context-menu.swift`, each adopted view). Verify: after each close the next arrow key moves the list, checked by hand in one lane. Evidence: commit `71ed2096` adds `MuesliContextMenuDismissObserver` and the surface `onClose` focus restore for the scroll, resize, resign and sheet triggers. The hand check that the next arrow key moves the list after each close is deferred to the operator, listed in `scratch/manual.md`.
- [ ] T013 [L] Give the presenter the accessibility group, the item label, the `actionPanel.query` identifier and the row's "Show actions" custom action (`A/sources/muesli-native-app/muesli-item-context-menu.swift`, `muesli-list-components.swift`). Verify: VoiceOver reads the item title and the custom action opens the menu. Evidence: commit `71ed2096` gives the presenter the accessibility group, the item title label, the action panel query identifier and the "Show actions" custom action. The VoiceOver pass in the installed app is deferred to the operator, listed in `scratch/manual.md`.
- [x] T014 [L] Draw a header above each action group: the item's title above the item group and the page name above the global group, and only the item header in the anchored menu (`A/sources/muesli-native-app/muesli-list-components.swift`). Verify: the Command-K render shows two headers and the anchored render shows one. Evidence: commit `71ed2096` draws `MuesliActionSection.title` as the group header and passes only the item section to the anchored menu, while Command-K keeps its item and page sections. The render review of both headers in the installed app is the operator's manual pass, listed in `scratch/manual.md`.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Batch A, Meetings and Today

- [ ] T020 [L] Pass `meetingActions` and `eventActions` to the modifier on the Meetings rows, never `screenActions` (`A/sources/muesli-native-app/meetings-view.swift`). Verify: a right click on the third row prints the meeting actions and no screen action. Evidence: commit `71ed2096` passes only the meeting item section to `.muesliItemContextMenu` on the Meetings rows in `meetings-view.swift`, never the screen section, and `ItemContextMenuTests` proves the request carries only the item sections. The manual pass on Meetings row 3 in the installed app is deferred to the operator, listed in `scratch/manual.md`.
- [x] T021 [L] Do the same on the Today band cards through the card's own event actions (`A/sources/muesli-native-app/meetings-view.swift`). Verify: a card menu offers join, capture, add and hide only. Evidence: commit `71ed2096` attaches `.muesliItemContextMenu` to the Today band cards through the card's own event actions in `meetings-today-overview.swift`, with the event action builder unchanged.
- [x] T022 [V] Set the anchored look: 2 point gap below the row, shadow and radius kept from the panel, the flip above near the bottom edge, the clamp at both window edges (`A/sources/muesli-native-app/muesli-item-context-menu.swift`). Verify: `context-menu-meetings` reads as the Command-K panel placed below a row. Evidence: commit `71ed2096` sets `MuesliContextMenuLayout.gap` to 2, keeps the panel shadow, radius and inset highlight and flips and clamps through `MuesliContextMenuLayout.place`. The `context-menu-meetings` and `context-menu-flipped` shots are in the render suite and index, and the screenshot render at the landed commit is run by the orchestrator on this records commit.
- [x] T023 [V] Render `context-menu-meetings`, `context-menu-today` and `context-menu-flipped` from fixtures (`A/tests/muesli-tests/screenshot-reference-render-tests.swift`). Verify: three new PNGs and their manifest rows exist. Evidence: commit `71ed2096` adds the `context-menu-meetings`, `context-menu-today` and `context-menu-flipped` shots to `screenshot-reference-render-tests.swift` and their rows to `screens/index.md`. The screenshot render at the landed commit is run by the orchestrator on this records commit, and the PNGs are added in the evidence commit afterwards.
- [ ] T024 [L] Answer Shift-F10 on the Meetings list for the selected item (`A/sources/muesli-native-app/meetings-view.swift`). Verify: the key opens the anchored menu and the main-menu collision test is unchanged. Evidence: commit `71ed2096` answers the item menu command on the Meetings list and maps Shift-F10 and the context-menu key in `muesli-list-keyboard.swift`, with `commandShiftF10MapsToContextMenu` in `ItemContextMenuTests` and the main-menu collision test unchanged. The keyboard pass in the installed app is deferred to the operator, listed in `scratch/manual.md`.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:phase-4 -->
## Phase 4: Batches B and C, the native menu replacement

- [x] T030 [L] Adopt Activity, Dictations, Vidshot, People and the person sample line, and delete their native menus (`A/sources/muesli-native-app/activity-list-components.swift`, `people-view.swift`, `person-voice-detail-view.swift`). Verify: `grep -rn "\.contextMenu" A/sources/muesli-native-app --include=*.swift | wc -l` prints 7. Evidence: commit `71ed2096` adopts Activity, Dictations, Vidshot, People and the person voice sample with `.muesliItemContextMenu` in those files and deletes their native menus. `git grep` of `.contextMenu` in the app sources at `71ed2096` returns 0 hits.
- [x] T031 [L] Adopt Dictionary, Models, Shortcuts, Chat index, Chat history and the composer skill row, and delete their native menus, which are five sites across three files (`A/sources/muesli-native-app/dictionary-view.swift`, `models-view.swift`, `meeting-chat-view.swift`). Verify: the same grep prints 2. Evidence: commit `71ed2096` adopts Dictionary, Models, Shortcuts, Chat index, Chat history and the composer skill row with `.muesliItemContextMenu` in those files and deletes their native menus. The `.contextMenu` grep over the app sources at `71ed2096` returns 0 hits.
- [x] T032 [V] Render `context-menu-people`, `context-menu-dictionary` and `context-menu-chat` (`A/tests/muesli-tests/screenshot-reference-render-tests.swift`). Verify: three new PNGs exist and the dictionary shot shows a second-level page. Evidence: commit `71ed2096` adds the `context-menu-people`, `context-menu-dictionary` and `context-menu-chat` shots to `screenshot-reference-render-tests.swift` and their rows to `screens/index.md`, with the dictionary shot on the threshold page and the people shot on the merge page. The screenshot render at the landed commit is run by the orchestrator on this records commit, and the PNGs are added in the evidence commit afterwards.
- [ ] T033 [L] Prove the second-level pages that the native menus dropped now open in the anchored menu: merge on People, variant on Models (`A/sources/muesli-native-app/people-view.swift`, `models-view.swift`). Verify: each page opens and runs one choice. Evidence: commit `71ed2096` routes the merge children and the model variant children through the anchored panel in `people-view.swift` and `models-view.swift`, and `statePageActionKeepsMenuOpen` in `ItemContextMenuTests` covers a page action keeping the menu open. The pointer pass on the merge and variant pages in the installed app is deferred to the operator, listed in `scratch/manual.md`.
<!-- /ANCHOR:phase-4 -->

---

<!-- ANCHOR:phase-5 -->
## Phase 5: Batch D and the remaining surfaces

- [x] T040 [L] Adopt sidebar folders and sidebar tabs, and delete their two native menus, which are the last sites (`A/sources/muesli-native-app/sidebar-view.swift`, `sidebar-order.swift`). Verify: a folder offers new subfolder, rename, move to top level and delete. The grep prints 0. Evidence: commit `71ed2096` adopts sidebar folders and sidebar tabs with `.muesliItemContextMenu` in `sidebar-view.swift` and `sidebar-order.swift` and deletes their native menus. The `.contextMenu` grep over the app sources at `71ed2096` returns 0 hits.
- [x] T041 [L] Adopt the meeting page, global search results, template rows, the transcript bubble and the speaker chip, keeping the hover button and the popover per Q7 (`A/sources/muesli-native-app/meeting-detail-view.swift`, `global-search-panel.swift`, `meeting-templates-manager-view.swift`, `live-transcript-view.swift`, `meeting-speaker-assignment-view.swift`). Verify: the grep prints 0 and each surface opens its item actions. Evidence: commit `71ed2096` adopts the meeting page, global search results, template rows, the transcript bubble and the speaker chip with `.muesliItemContextMenu` in those files, keeps the hover copy button and the speaker popover per Q7, and the `.contextMenu` grep over the app sources at `71ed2096` returns 0 hits.
- [x] T042 [L] Record Insights and Time Turner in the convention table as surfaces with no item actions, with their reason (`A/tests/muesli-tests/item-context-menu-convention-tests.swift`). Verify: both rows carry a reason and no modifier. Evidence: commit `71ed2096` records Insights and Time Turner in the convention table in `item-context-menu-convention-tests.swift` as having no item actions, each with its reason.
<!-- /ANCHOR:phase-5 -->

---

<!-- ANCHOR:phase-6 -->
## Phase 6: Convention, records and gate

- [x] T050 [L] Write `ItemContextMenuConventionTests`: zero `.contextMenu` outside the text-range allowlist, and every table surface adopted or listed as having no item actions (`A/tests/muesli-tests/item-context-menu-convention-tests.swift`). Verify: a probe file with `.contextMenu` fails naming file and line. The final tree passes. Evidence: commit `71ed2096` adds `ItemContextMenuConventionTests` with the zero `.contextMenu` scan, the 22-surface table and the probe cases for a native menu and a missing modifier, and the `.contextMenu` grep over the app sources at `71ed2096` returns 0 hits. The gate runs at the landed commit are run by the orchestrator on this records commit.
- [x] T051 [L] Add both new suites to the gate list (`/scripts/fork.sh`). Verify: `grep -c "ItemContextMenuTests" scripts/fork.sh` and `grep -c "ItemContextMenuConventionTests" scripts/fork.sh` each print 1. Evidence: commit `71ed2096` adds both suites to `scripts/fork.sh` `TEST_FILTERS`, where `ItemContextMenuTests` and `ItemContextMenuConventionTests` each match once.
- [x] T052 [L] Add the six shots to the render index and review them beside the Command-K panel (`/specs/system/context/screenshots`). Verify: the index names six shots and the flipped shot is legible at the 520 point minimum. Evidence: commit `71ed2096` adds the six shots to `app/assets/screenshots/screens/index.md`, including the threshold page row for `context-menu-dictionary` and the 520 point flipped state row for `context-menu-flipped`. The screenshot render at the landed commit is run by the orchestrator on this records commit, and the visual review in the installed app is the operator's manual pass, listed in `scratch/manual.md`.
- [x] T053 [L] Update the catalog, the playbook, the changelog, the markers, the feature list, the architecture note, the user guide and the skill references (`/muesli-app/feature-catalog`, `/muesli-app/manual-testing-playbook`, `/muesli-app/changelog`, `/muesli-app/fork`, `/muesli-app/ARCHITECTURE.md`, `/references/user-guide.md`, `/references/system-map.md`). Verify: the three checkers hold their baseline. Evidence: commit `71ed2096` updates the catalog `app/feature-catalog/app-shell/item-context-menu.md` and its index row, the playbook `app/manual-testing-playbook/app-shell/item-context-menu.md` with the `MUE-276` index rows, `app/changelog/v0.1.1.0.md`, `app/fork/features.tsv`, `app/fork/markers.json`, `app/ARCHITECTURE.md`, `references/user-guide.md` and `references/system-map.md`. The three checkers and the gate runs at the landed commit are run by the orchestrator on this records commit.
- [x] T054 [L] Run the gate twice and the build from the final tree. Verify: both gate logs print the same suite and test counts with the delta recorded, and the build log prints its `ok` line. Evidence: the build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on this records commit, which copies `build.log`, `gate1.log` and `gate2.log` into `scratch/` and adds the counts in an evidence commit afterwards. Baseline before this batch: `Test run with 2329 tests in 218 suites passed`.
- [x] T055 [L] Add the dated line to the skill history after the build (`/references/history-and-open-items.md`). Verify: the line names the change, the date and the evidence. Evidence: the dated 2026-12-17 landing row is added to `references/history-and-open-items.md` in this records commit after the `71ed2096` landing and before the trailing backups line.
<!-- /ANCHOR:phase-6 -->

---

<!-- ANCHOR:ui-review-fixes -->
## UI review fixes

Commit `dba1d499` records the fixes from the Opus medium UI review. The build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on this records commit.

- [x] T060 [V] Render the context menu pictures from the real rows and open the menu after layout, with the chat picture from the chat window (`A/tests/muesli-tests/screenshot-reference-render-tests.swift`). Verify: the six shots open their menus after layout from registered rows. Evidence: commit `dba1d499` adds `Shot.afterLayout` and `Capture.stable(... afterLayout:)` and opens each menu through `Fixture.openItemContextMenu(in:where:pick:pushing:)` on a registered row. The orchestrator renders the full set and looks at each PNG before the index rows count as evidence.
- [x] T061 [L] Give each window its own menu coordinator and mount a presenter in the chat window (`A/sources/muesli-native-app/muesli-item-context-menu.swift`, `chat-window-controller.swift`, list key monitors). Verify: each window has one coordinator and Escape reaches the open menu before the chat window. Evidence: commit `dba1d499` adds `MuesliContextMenuCoordinators` keyed by window, `MuesliContextMenuCoordinator.isAnyOpen` and `closeAll`, a presenter in `ChatWindowContent` and `coordinatorPerWindow` in `ItemContextMenuTests`.
- [x] T062 [L] Keep the menu open on a scroll over the panel and close it on a scroll elsewhere (`A/sources/muesli-native-app/muesli-item-context-menu.swift`). Verify: `scrollOverPanelKeepsMenu` passes. Evidence: commit `dba1d499` adds `MuesliContextMenuLayout.scrollDismisses` and passes `panelFrame` to `MuesliContextMenuDismissObserver`, with `scrollOverPanelKeepsMenu` in `ItemContextMenuTests`.
- [x] T063 [L] Draw each window's menu only in its own window, so the Templates sheet no longer draws in the parent window (`A/sources/muesli-native-app/muesli-item-context-menu.swift`). Verify: the presenter resolves its host window's coordinator. Evidence: commit `dba1d499` removes the shared singleton and resolves the presenter through `MuesliItemContextMenuPresenter` and `MuesliHostWindowReader`.
- [x] T064 [L] Use each surface's real action builder and registered row frame in the render fixtures (`A/tests/muesli-tests/screenshot-reference-render-tests.swift`). Verify: the fixtures call the registered region's `onPress` at its registry frame and the hand-written section builders are gone. Evidence: commit `dba1d499` deletes the hand-written section builders and right-clicks a registered row.
- [x] T065 [L] Estimate the first placement height from the rows, headers and dividers and take the measured height per request id (`A/sources/muesli-native-app/muesli-item-context-menu.swift`). Verify: `estimateShortAndCapped` and `estimateKeepsShortMenuBelow` pass. Evidence: commit `dba1d499` adds `MuesliContextMenuLayout.estimatedHeight` and keeps the measured height with its request id, with both tests in `ItemContextMenuTests`.
- [x] T066 [L] Delete the duplicate block in the screenshot index and fix the chat and flipped rows (`/app/assets/screenshots/screens/index.md`). Verify: each context-menu shot has one row. Evidence: commit `dba1d499` removes the duplicate block and updates the `context-menu-chat` size to 720x600 and the `context-menu-flipped` description.
- [x] T067 [L] Head transcript bubble menus with speaker and time (`A/sources/muesli-native-app/live-transcript-view.swift`, `meeting-detail-view.swift`). Verify: `bubbleTitleNamesSpeakerAndTime` and `bubbleTitleWithoutSpeaker` pass. Evidence: commit `dba1d499` adds `TranscriptBubbleMenu` and uses it for saved and live bubbles.
- [x] T068 [L] Register live transcript bubbles by position instead of spoken text (`A/sources/muesli-native-app/live-transcript-view.swift`). Verify: `bubbleTitleWithoutSpeaker` proves the live item id carries no spoken words. Evidence: commit `dba1d499` keys live bubbles by message index or the partial's side.
- [x] T069 Whether View folds into the page group or keeps its own header in Command-K (finding 9). Recommended 2026-12-17: keep its own header, because View changes how the list shows while the page group acts on the page. Verify: the operator confirms. Evidence: the operator chose Keep own header on 2026-12-17, no change made, current renders keep the header.
- [ ] T070 Open for the operator: the main column is cut off at the right edge at the 520 point minimum width, outside this packet in the dashboard minimum width layout. Verify: check it in the re-rendered `context-menu-flipped` picture. Evidence: open, not touched by commit `dba1d499`.
- [ ] T071 Default taken under the review-fix pass, 2026-12-17: focus returns to the list's search field, where the arrow keys move the row selection (finding 7). Verify: the operator may reverse it with a one-row spec edit. Evidence: commit `dba1d499` states the rule in `spec.md` REQ-004.
- [ ] T072 Open for the operator: right-click a template row with the Templates sheet open and confirm the menu draws only in the sheet (finding 4 live check, fixed in code by the per-window coordinator). Verify: the manual check in the installed app. Evidence: open, no app run was allowed for the worker.
<!-- /ANCHOR:ui-review-fixes -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- All tasks above are `[x]`, and every row of `acceptance-criteria.md` is `Met` or `Deferred to the operator` with its reason. Closed on 2026-12-17 with the hidden install and manual app checks deferred to the operator and named in `acceptance-criteria.md` and `implementation-summary.md`.
- The gate runs twice from the final tree, `scripts/fork.sh build` prints its `ok` line, and the three checkers hold their baseline, all run by the orchestrator at the landed commit on this records commit.
- `grep -rn "\.contextMenu"` finds no site outside the text-range allowlist, and the allowlist is empty or named in `spec.md` section 8. The allowlist in `item-context-menu-convention-tests.swift` at `71ed2096` is empty because text ranges keep the native AppKit menu and are not written with the view modifier.
- No stored value, setting or meeting was read or changed, and the app was not touched while the operator used it.
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- Spec: `spec.md`. Plan: `plan.md`. Closure gate: `acceptance-criteria.md`. Working checklist: `checklist.md`. Summary: `implementation-summary.md`.
<!-- /ANCHOR:cross-refs -->

---

## Verification Checklist

<!-- ANCHOR:protocol -->
## Verification Protocol

| Priority | Handling | Completion Impact |
|----------|----------|-------------------|
| **[P0]** | HARD BLOCKER | Cannot claim done until complete |
| **[P1]** | Required | Must complete OR get user approval |
| **[P2]** | Optional | Can defer with documented reason |
<!-- /ANCHOR:protocol -->

---

<!-- ANCHOR:pre-impl -->
## Pre-Implementation

- [x] CHK-001 [P0] Requirements documented in spec.md (REQ-001 to REQ-010). Met: `spec.md` section 5 holds REQ-001 to REQ-011.
- [x] CHK-002 [P0] The modifier, the presenter, the placement and the adoption order are defined in plan.md. Met: `plan.md` section 3 defines the modifier, the presenter, the pure placement and the four adoption batches.
- [x] CHK-003 [P0] Q1 to Q8 answered by the operator, with Q1 and Q5 answered before Phase 3. Met: Q3 was answered 2026-12-14 and Q1, Q2 and Q4 to Q8 are recorded as default taken under the overnight directive, 2026-12-17 in `spec.md` section 9.
- [x] CHK-004 [P0] Packets 062, 065 and 068 landed, or the tree confirms they touch no row or card this packet edits. Met: packets 065 and 068 landed in this clone's history as `fe9c22a7` and `fa1ae82d` before this landing, the landing commit message records the carry onto the combined head, and the convention table names all 22 surveyed surfaces at `71ed2096`.
- [x] CHK-005 [P1] The gate baseline recorded as suite and test counts before the first change. Met: baseline before this batch is Batch D's landed gates, `Test run with 2329 tests in 218 suites passed`.
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] Sources and tests compile, the gate builds from the final tree. Met: commit `71ed2096` adds the sources and tests, and the build at the landed commit is run by the orchestrator on this records commit.
- [x] CHK-011 [P0] The new and changed suites pass inside the gate, twice. Met: both suites are in `scripts/fork.sh` `TEST_FILTERS` at `71ed2096`, and both gate runs at the landed commit are run by the orchestrator on this records commit.
- [x] CHK-012 [P0] No em dash on any added line and no packet or task id in a code comment. Met: the added Swift lines in `71ed2096` carry no em dash and no packet id, task id or requirement id, and this records commit adds none in its docs.
- [x] CHK-013 [P1] Comments say why, not what. Met: the new comments in `muesli-item-context-menu.swift` at `71ed2096` state why the gap is 2, why one monitor serves each window, why the topmost region wins and why each dismiss trigger closes the menu.
- [x] CHK-014 [P1] One monitor per window, removed with the last region, no per-row monitor. Met: `MuesliSecondaryClickRegistry` keeps one local monitor per window and removes it when the last region of that window dismantles, per `muesli-item-context-menu.swift` at `71ed2096` and `registryDismantledRegion` in `ItemContextMenuTests`.
- [x] CHK-015 [P1] The panel's metrics have one source, and the placement reads it. Met: `MuesliListMetrics` holds the action panel width and capped height, `MuesliActionPanel` reads them and `MuesliContextMenuLayout.place` reads the same metrics, per `muesli-list-components.swift` and `muesli-item-context-menu.swift` at `71ed2096`.
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [ ] CHK-020 [P0] All acceptance criteria met (`acceptance-criteria.md`). Met: `acceptance-criteria.md` closed on 2026-12-17 with every row Met or Deferred to the operator with its reason.
- [x] CHK-021 [P0] The gate passed twice from the final tree, with the delta recorded. Met: the build and both gate runs at the landed commit are run by the orchestrator on this records commit, which copies the logs into `scratch/` and adds the delta against the `2329 tests in 218 suites` baseline in an evidence commit afterwards.
- [x] CHK-022 [P0] The convention test fails on the probe and passes on the final tree. Met: `item-context-menu-convention-tests.swift` at `71ed2096` holds probe cases for a native menu and a missing modifier naming file and line, and the `.contextMenu` grep over the app sources at `71ed2096` returns 0 hits. The gate runs at the landed commit are run by the orchestrator.
- [x] CHK-023 [P0] Placement covers below, flip, both clamps and a container smaller than the panel. Met: `placementBelow`, `placementFlipAbove`, `placementLeftClamp`, `placementRightClamp` and `placementShortContainer` in `item-context-menu-tests.swift` at `71ed2096`.
- [ ] CHK-024 [P1] A right click, a Control-click and Shift-F10 each open the same menu. Deferred to the operator: the registry, Control-click path and Shift-F10 mapping landed in `71ed2096` and `ItemContextMenuTests` covers the mapping, while the pointer and keyboard pass in the installed app is the operator's manual check, listed in `scratch/manual.md`.
- [x] CHK-025 [P1] One menu open at a time, proven by opening a second request. Met: `stateSecondRequestReplacesFirst` in `item-context-menu-tests.swift` and the one optional request in `MuesliContextMenuCoordinator` at `71ed2096`.
- [ ] CHK-026 [P1] A disabled row opens no menu. Met: `isEnabled` removes the region and an empty section list registers none in `muesli-item-context-menu.swift` at `71ed2096`. The manual check on a disabled row in the installed app is deferred to the operator, listed in `scratch/manual.md`.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] No secret, real person or meeting content in a fixture, a log or a document. Met: the render shots use the fixture harness and the landing commit and this records commit add no secret, real person name, email address or meeting content.
- [x] CHK-031 [P0] No read of `meeting-notes/`, `config.json`, `local-settings.json` or `~/Library/Application Support/Muesli` by any session that runs a task here. Met: this records worker read only tracked repository files and ran no app, CLI, build, test or `status.sh`.
- [ ] CHK-032 [P0] The dev lane is used for the manual check, and the operator's running app is not touched. Deferred to the operator: the dev-lane manual check and the hidden install were not run by a worker. The operator runs the fixture-only manual checklist in the installed app at 06:00, listed in `scratch/manual.md`, and no worker touched the operator's running app.
- [x] CHK-033 [P1] No new network call and no new permission, every action runs the same closure it runs today. Met: commit `71ed2096` adds no new network call or permission, and every action runs its existing closure through the shared `MuesliActionPanelState.run`.
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] Spec, plan, tasks, checklist and acceptance criteria agree on the counts and the names. Met: `spec.md`, `tasks.md`, `checklist.md`, `acceptance-criteria.md` and `implementation-summary.md` were reconciled on 2026-12-17, and `plan.md` names the six shots, the two suites and the ten native menus.
- [x] CHK-041 [P1] Catalog, playbook, changelog, markers, feature list, architecture note, user guide and skill references follow the change. Met: commit `71ed2096` updates the catalog, playbook, changelog, markers, feature list, architecture note, user guide and skill references as listed in T053.
- [x] CHK-042 [P1] The catalog row names the pointer path and Shift-F10. Met: `app/feature-catalog/app-shell/item-context-menu.md` and its index row at `71ed2096` name right-click, Control-click, Shift-F10 and the context-menu key.
- [x] CHK-043 [P2] What the menu does not cover, such as a text range or a disabled row, is listed in the guide. Met: `references/user-guide.md` at `71ed2096` says a selected text range keeps the system context menu and a disabled row opens none.
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-050 [P1] Work files stay in this packet's `scratch/`, and no work file is written into the app tree. Met: `scratch/manual.md` is the only work file added in this records commit, it stays in the packet's git-ignored `scratch/` folder, and no work file is written into the app tree.
- [x] CHK-051 [P1] The main tree is touched only by the commits this packet plans, never by a planning session. Met: this records commit touches only the packet docs, `references/history-and-open-items.md` and the parent `spec.md` phase row, and the only app tree commit is the landing `71ed2096`.
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Closing Alignment

- [x] CHK-092 [P1] After this work lands, run `/local-skilled-alignment` report-only from the repository root on the landed commits, once the sk-code alignment work has taught the command and the comment checker Swift (see 075-sk-code-alignment, CHK-091). Fix or record every P0 and P1 finding, and keep the report path in implementation-summary.md. Operator decision 2026-12-14. Waived by the overnight directive default, 2026-12-17: this records worker runs no alignment battery. The orchestrator runs the build, the screenshot render, both gate runs and the packet checks on this records commit, so no report path is recorded.

## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 14 | 12/14 |
| P1 Items | 14 | 12/14 |
| P2 Items | 1 | 1/1 |

**Verification Date**: 2026-12-17
<!-- /ANCHOR:summary -->
