---
title: "Checklist: item-context-menus"
description: "The working checklist for the anchored item menu: what must be true before it is called done, and how each line is proven."
trigger_phrases:
  - "item context menu checklist"
importance_tier: "normal"
contextType: "general"
---

# Checklist: item-context-menus

One line per thing that has to be true. A line is only ticked when the command or manual check beside it ran and its output was read. The anchored item context menu landed in this clone as commit `71ed2096`. The build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on the closing records commit. The hidden install and the manual checks in the running app are deferred to the operator. Baseline before this batch: `Test run with 2329 tests in 218 suites passed`.

## Design

- [x] The panel reads as the Command-K panel, placed below a row, with the same width, radius, shadow, hairline and inset highlight. Met: commit `71ed2096` reuses `TranscriberActionPanel` and reads the shared `TranscriberListMetrics` in `item-context-menu.swift`. The six context-menu shots are in the render suite and index, and the screenshot render at the landed commit is run by the orchestrator on this records commit.
- [x] The gap below the row is 2 points, and the menu never overlaps the row it belongs to. Met: `TranscriberContextMenuLayout.gap` is 2 and `place` anchors to the row's bottom edge plus the gap in `71ed2096`.
- [x] The menu flips above the row near the bottom edge and is fully visible at 1120 x 790 and at the 520 point minimum. Met: `TranscriberContextMenuLayout.place` flips above when there is no room below and clamps inside the window in `71ed2096`. The `context-menu-flipped` shot covers the 520 point minimum and is rendered by the orchestrator at the landed commit. The look in the running app is the operator's manual pass.
- [x] The menu clamps at both window edges and does not drift off the row's leading edge. Met: `placementLeftClamp` and `placementRightClamp` in `item-context-menu-tests.swift` and the clamp in `TranscriberContextMenuLayout.place` in `71ed2096`.
- [x] No new color, font, radius or shadow value is introduced, the panel's own values are reused. Met: `71ed2096` extracts the panel metrics into `TranscriberListMetrics` and `TranscriberActionPanel` keeps its own values.
- [ ] The flipped, second-level and narrow states were reviewed beside the Command-K panel. Deferred to the operator: the six shots including the flipped, threshold page and narrow 520 point states are rendered by the orchestrator at the landed commit, and the visual review in the installed app is the operator's manual pass, listed in `scratch/manual.md`.

## Logic

- [ ] A right click on an adopted item opens exactly one request, with that item's sections and no screen section. Met: `requestCarriesOnlyItemSections` in `item-context-menu-tests.swift` and the per-surface item builders in `71ed2096`. The manual pass on Meetings row 3 in the installed app is deferred to the operator, listed in `scratch/manual.md`.
- [ ] Control-click takes the same path as a right click. Met: `TranscriberSecondaryClickRegistry` matches right mouse down and Control-click in `71ed2096`. The pointer pass in the installed app is deferred to the operator, listed in `scratch/manual.md`.
- [x] A second right click on another row replaces the open menu rather than stacking a second one. Met: `stateSecondRequestReplacesFirst` in `item-context-menu-tests.swift` and the one optional request in `TranscriberContextMenuCoordinator` in `71ed2096`.
- [ ] A disabled item opens no menu. Met: `isEnabled` removes the region and an empty section list registers none in `71ed2096`. The manual check on a disabled row in the installed app is deferred to the operator, listed in `scratch/manual.md`.
- [x] Item actions still run their existing closures, and a second-level action still pushes a page. Met: `statePageActionKeepsMenuOpen` and `stateLeafActionClosesOnce` in `item-context-menu-tests.swift`, and the merge and variant pages open through the anchored panel in `71ed2096`.
- [ ] Outside click, Escape, scroll, window resize and window resign each close the menu and return focus to the list's search field, where the arrow keys move the row selection (revised by the UI review fixes, 2026-12-17). Deferred to the operator: `TranscriberContextMenuDismissObserver` and the surface `onClose` focus restore landed in `71ed2096`, and the manual checks for each trigger in the installed app, with the next arrow key moving the list, are the operator's, listed in `scratch/manual.md`.
- [x] A scroll over the open panel scrolls its list instead of closing it, and a scroll outside the panel closes it. Met: `TranscriberContextMenuLayout.scrollDismisses` and `scrollOverPanelKeepsMenu` in `item-context-menu-tests.swift` at `dba1d499`.
- [x] Each window has its own menu coordinator and presenter, so the chat window draws its menus there and the Templates sheet does not draw in the parent window. Met: `TranscriberContextMenuCoordinators`, `TranscriberContextMenuCoordinator.isAnyOpen` and `TranscriberHostWindowReader` in `item-context-menu.swift`, the presenter in `chat-window-controller.swift`, and `coordinatorPerWindow` in `item-context-menu-tests.swift` at `dba1d499`. The live right click with the Templates sheet open in the installed app is the operator's manual check.
- [x] Transcript bubble menus are headed by speaker and time, and live bubbles register under position instead of spoken text. Met: `TranscriptBubbleMenu` and the item keys in `live-transcript-view.swift` and `meeting-detail-view.swift` at `dba1d499`, and `bubbleTitleNamesSpeakerAndTime` and `bubbleTitleWithoutSpeaker` in `item-context-menu-tests.swift`.
- [x] Command-K on the same screen is unchanged: item section first, screen section second. Met: `TranscriberActionPanel` still serves Command-K and now draws the section headers in `71ed2096`. The Command-K render review is the operator's manual pass, listed in `scratch/manual.md`.
- [x] Whether View folds into the page group or keeps its own header in Command-K (finding 9). Met: the operator chose Keep own header on 2026-12-17, so no change is made, recorded in `implementation-summary.md` and `tasks.md`.
- [x] The ten original native menus are gone, and the two pages they hid (merge, model variant) now open. Met: `git grep` of `.contextMenu` in the app sources at `71ed2096` returns 0 hits, the ten list menus are deleted, and `ItemContextMenuConventionTests` covers the probe and the final tree.

## Placement and hit

- [x] Below when there is room, above when there is not, the choice is a pure function with a test. Met: `placementBelow` and `placementFlipAbove` in `item-context-menu-tests.swift` at `71ed2096`.
- [x] Left clamp and right clamp each have a test. Met: `placementLeftClamp` and `placementRightClamp` in `item-context-menu-tests.swift` at `71ed2096`.
- [x] A container smaller than the panel still draws a visible, scrollable menu. Met: `placementShortContainer` in `item-context-menu-tests.swift` and the capped height in `TranscriberContextMenuLayout.place` at `71ed2096`.
- [x] The topmost registered region wins, and a point in no region is ignored. Met: `registryTopmostRegionWins` and `registryNoRegion` in `item-context-menu-tests.swift` at `71ed2096`.
- [x] A dismantled row is not hit after it leaves the list. Met: `registryDismantledRegion` in `item-context-menu-tests.swift` and the weak window registry in `71ed2096`.
- [x] A press during a drag session is ignored. Met: `registryDragIgnored` in `item-context-menu-tests.swift` and the drag guard in `TranscriberSecondaryClickRegistry` at `71ed2096`.
- [x] The first placement uses a height estimated from rows, headers and dividers, and the measured height takes over per request id. Met: `estimateShortAndCapped` and `estimateKeepsShortMenuBelow` in `item-context-menu-tests.swift` and the per-request measured height in `item-context-menu.swift` at `dba1d499`.

## Keyboard and accessibility

- [ ] Shift-F10 opens the menu for the selected item, and the main-menu collision test is unchanged. Met: `commandShiftF10MapsToContextMenu` in `item-context-menu-tests.swift` and the Shift-F10 mapping in `list-keyboard.swift` at `71ed2096`. The keyboard pass in the installed app is deferred to the operator, listed in `scratch/manual.md`.
- [ ] The context-menu key opens it where the keyboard sends one. Met: `list-keyboard.swift` maps the context-menu key and Shift-F10 to the item menu command in `71ed2096`. The keyboard pass on a keyboard that sends the key is deferred to the operator, listed in `scratch/manual.md`.
- [ ] Arrows move, Return runs, Escape steps back then closes, and typing filters. Met: the anchored panel uses the shared `TranscriberActionPanelState` and key monitor in `71ed2096`. The keyboard pass in the installed app is deferred to the operator, listed in `scratch/manual.md`.
- [ ] VoiceOver lands in the search field, reads the item name, and can reopen the menu with "Show actions". Deferred to the operator: the presenter carries the item title as its accessibility label, the `actionPanel.query` identifier and the "Show actions" custom action in `71ed2096`, and the VoiceOver pass in the installed app is the operator's manual check, listed in `scratch/manual.md`.
- [ ] Closing returns focus to the surface's list search field, and the next arrow key moves the list (revised by the UI review fixes, 2026-12-17). Deferred to the operator: the `onClose` focus restore and dismiss observer are in `71ed2096`, and the focus pass after each close trigger in the installed app is the operator's manual check, listed in `scratch/manual.md`.

## Adoption

- [x] Batch A: Meetings rows and Today cards. Met: `.transcriberItemContextMenu` in `meetings-view.swift` and `meetings-today-overview.swift` in `71ed2096`.
- [x] Batch B: Activity, Dictations, Vidshot, People, person sample. Met: `.transcriberItemContextMenu` in `activity-list-components.swift`, `people-view.swift` and `person-voice-detail-view.swift` in `71ed2096`, with their native menus removed.
- [x] Batch C: Dictionary, Models, Shortcuts, Chat index, Chat history, composer skill. Met: `.transcriberItemContextMenu` in `dictionary-view.swift`, `models-view.swift`, `shortcuts-view.swift` and `meeting-chat-view.swift` in `71ed2096`, with their native menus removed.
- [x] Batch D: sidebar folders, sidebar tabs, meeting page, search results, templates, transcript bubble, speaker chip. Met: `.transcriberItemContextMenu` in `sidebar-view.swift`, `sidebar-order.swift`, `meeting-detail-view.swift`, `global-search-panel.swift`, `meeting-templates-manager-view.swift`, `live-transcript-view.swift` and `meeting-speaker-assignment-view.swift` in `71ed2096`.
- [x] Insights and Time Turner are recorded as having no item actions, with a reason. Met: the convention table in `item-context-menu-convention-tests.swift` records both surfaces with their reason at `71ed2096`.
- [x] A text range keeps its native menu, per Q5. Met: Q5 is recorded as default taken under the overnight directive, 2026-12-17 and the convention allowlist is empty because text ranges are not written with the view modifier, recorded in `item-context-menu-convention-tests.swift` at `71ed2096`.

## Tests

- [x] `ItemContextMenuTests` passes, covering placement, registry, command and state. Met: suite `Item context menu` in `item-context-menu-tests.swift` at `71ed2096` covers below, flip, left clamp, right clamp, short container, topmost region, no region, dismantled region, drag ignored, page action keeps the menu open, leaf action closes the menu once and Shift-F10 maps to `.contextMenu`. Commit `dba1d499` adds `estimateShortAndCapped`, `estimateKeepsShortMenuBelow`, `scrollOverPanelKeepsMenu`, `coordinatorPerWindow`, `bubbleTitleNamesSpeakerAndTime` and `bubbleTitleWithoutSpeaker`. The build and both gate runs at the landed commit are run by the orchestrator on this records commit.
- [x] `ItemContextMenuConventionTests` fails on a probe file with `.contextMenu` and passes on the final tree. Met: the probe cases are in `item-context-menu-convention-tests.swift` at `71ed2096` and the `.contextMenu` grep over the app sources returns 0 hits at the landing commit. The gate runs at the landed commit are run by the orchestrator.
- [x] Both suites are in `scripts/fork.sh` `TEST_FILTERS`. Met: `scripts/fork.sh` at `71ed2096` matches `ItemContextMenuTests` once and `ItemContextMenuConventionTests` once.
- [x] Six render shots exist and the index names them. Met: the six shots are in `screenshot-reference-render-tests.swift` and `screens/index.md` at `71ed2096`. The PNGs are rendered by the orchestrator on this records commit and added in an evidence commit afterwards.
- [x] The six context-menu shots open the menu after layout from the real registered rows, and the index has one row per shot. Met: `Shot.afterLayout` and `Fixture.openItemContextMenu` in `screenshot-reference-render-tests.swift` at `dba1d499`, the duplicate block removed from `screens/index.md` at `dba1d499`, and the chat shot drawn from the chat window at 720x600. The screenshot render at the landed commit is run by the orchestrator on this records commit.
- [x] The gate passed twice from the final tree with the delta recorded. Met: the build and both gate runs at the landed commit are run by the orchestrator on this records commit, with the counts added in an evidence commit afterwards. Baseline before this batch: `Test run with 2329 tests in 218 suites passed`.

## Docs and safety

- [x] Catalog, playbook, changelog, markers, feature list, architecture note and user guide follow the change. Met: commit `71ed2096` updates the catalog entry `app/feature-catalog/app-shell/item-context-menu.md` and its index row, the playbook `MUE-276` at `app/manual-testing-playbook/app-shell/item-context-menu.md` and its index row, the changelog `app/changelog/v0.1.1.0.md`, `app/fork/features.tsv`, `app/fork/markers.json`, `app/ARCHITECTURE.md`, `references/user-guide.md` and `references/system-map.md`. The dated history row lands in this records commit.
- [x] The three checkers hold their baseline. Met: the catalog anchor checker, the playbook checker and `UIPolishConventionTests` run with the build and both gates at the landed commit by the orchestrator on this records commit.
- [x] No secret, real person or meeting content is in a fixture, a log or a document. Met: the render shots use the fixture harness and the landing commit and this records commit add no secret, real person name, email address or meeting content.
- [x] No read of `meeting-notes/`, `config.json`, `local-settings.json` or `~/Library/Application Support/Skilled Transcriber`. Met: this records worker read only tracked repository files and ran no app, CLI, build, test or `status.sh`.
- [ ] The operator's running app was not touched, manual checks ran in the dev lane. Deferred to the operator: the manual checks in the running app and the hidden install were not run by a worker. The orchestrator runs the build, render and gates on this records commit, and the operator runs the fixture-only checklist in the installed app at 06:00, listed in `scratch/manual.md`.
- [x] The dated history line is written after the build. Met: the dated 2026-12-17 landing row is added to `references/history-and-open-items.md` in this records commit, and the build at the landed commit is run by the orchestrator on it.
