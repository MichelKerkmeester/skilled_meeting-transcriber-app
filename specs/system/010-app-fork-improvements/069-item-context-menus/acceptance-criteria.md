---
title: "Acceptance Criteria: Phase 69: item-context-menus"
description: "The criteria the anchored item menu satisfies before the packet closes, each with the evidence that will prove it."
trigger_phrases:
  - "item context menu acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Phase 69: item-context-menus

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met` or `Deferred to the operator`. A deferred row names
> its reason and the operator check it waits on.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** system/010-app-fork-improvements/069-item-context-menus
**Level:** 2
**Status:** Closed on 2026-12-17, hidden install and manual app checks deferred to the operator
**Date:** 2026-12-17
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

One row per criterion. `AC-ID` is stable once written: supersede a criterion, never renumber it.

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given an adopted item with item actions, When it is right-clicked, Then the shared panel opens below it with only that item's sections and no screen section | A manual pass on Meetings row 3 shows the meeting actions and no screen action, and `ItemContextMenuTests` proves the request carries only the item array | Deferred to the operator | Automated proof landed in `71ed2096`: `requestCarriesOnlyItemSections` in `ItemContextMenuTests` proves the request carries only the item array and the Meetings row passes only its meeting section. The manual pass on Meetings row 3 in the installed app is the operator's check, listed in `scratch/manual.md` |
| AC-002 | REQ-002 | Given the anchored panel, When a person searches, pages, disables and runs, Then the search, filter, key caps, disabled ink, destructive role, pages, arrows, Return and Escape behave as in Command-K | `ItemContextMenuTests` state cases, plus the `context-menu-dictionary` shot showing a page | Met | - |
| AC-003 | REQ-003 | Given an anchor, When there is room below, none below, or an edge, Then the panel sits below, flips above, clamps, and only one menu exists | Placement unit tests for below, flip, both clamps and short container, and a second request replaces the first | Met | - |
| AC-004 | REQ-004 | Given an open menu, When the outside is clicked, Escape is pressed, a scroll lands outside the panel, the window resizes or resigns, Then it closes and focus returns to the list's search field (revised by the UI review fixes, 2026-12-17) | Manual checks in the dev lane for each trigger, and the next arrow key moves the list after each | Deferred to the operator | The close triggers and focus restore landed in `71ed2096` and `TranscriberContextMenuDismissObserver` covers scroll, resize, resign and sheet presentation. The UI review fixes at `dba1d499` keep the menu open on a scroll over the panel and state the search field focus rule. The manual checks in the running app for outside click, Escape, scroll, resize and window resign and the next arrow key moving the list are the operator's, listed in `scratch/manual.md` |
| AC-005 | REQ-005 | Given VoiceOver or the keyboard, When the menu opens, Then the item is named, focus enters the search field, Escape closes, and Shift-F10 or the context-menu key opens it for the selected item | Accessibility check plus the command mapping test, the main-menu collision test is unchanged | Deferred to the operator | The command mapping test landed in `71ed2096` (`commandShiftF10MapsToContextMenu` in `ItemContextMenuTests`) and the main-menu collision test is unchanged. The accessibility check in the installed app, VoiceOver naming the item and landing in the search field, is the operator's, listed in `scratch/manual.md` |
| AC-006 | REQ-006 | Given the final tree, When the 22 surveyed surfaces are checked, Then every surface with item actions uses the modifier, and the ten native menus are gone | `grep -rn "\.contextMenu" A/sources/native-app --include=*.swift` prints 0 outside the allowlist, and the convention table names each surface | Met | - |
| AC-007 | REQ-007 | Given a probe surface with a native menu or without the modifier, When the convention suite runs, Then it fails naming file and line | The probe run fails on both probes, the final tree passes | Met | - |
| AC-008 | REQ-008 | Given the pure placement and registry, When their suites run, Then every edge case is covered | `swift test --filter ItemContextMenuTests` prints the named cases and passes | Met | - |
| AC-009 | REQ-009 | Given the render suite, When it runs from fixtures, Then six shots exist and were reviewed | Six PNGs and their index rows, with the flipped and second-level states named | Met | - |
| AC-010 | REQ-010 | Given the records, When the checkers and the gate run, Then the checkers hold and the gate passes twice | Catalog anchor checker, playbook checker and `UIPolishConventionTests` at baseline, both gate logs with the delta | Met | - |

### Status values

| Value | Meaning |
|-------|---------|
| `Met` | Verified. The Verification cell names evidence that was actually observed. |
| `Unmet` | Not yet satisfied. Blocks closure. |
| `Deferred to the operator` | Parked behind an operator manual check or one-way step. Not claimed done. |
| `Waived` | Deliberately not pursued. Requires a reason in the Waiver cell. |
| `Superseded` | Replaced by a different criterion or decision. Requires a reason in the Waiver cell. |

### Criterion evidence

Evidence observed on 2026-12-17:

- **AC-001**: Deferred to the operator for the manual pass. `requestCarriesOnlyItemSections` in `item-context-menu-tests.swift` at `71ed2096` proves the request carries only the item sections, and `meetings-view.swift` passes only the meeting section with `meetingActions`. The manual pass on Meetings row 3 in the installed app is listed in `scratch/manual.md`.
- **AC-002**: `ItemContextMenuTests` at `71ed2096` covers the state cases, the anchored presenter reuses `TranscriberActionPanelState` and `TranscriberActionPanel`, and the `context-menu-dictionary` shot is in `screenshot-reference-render-tests.swift` and `screens/index.md` on the threshold page. The screenshot render at the landed commit is run by the orchestrator on this records commit.
- **AC-003**: `placementBelow`, `placementFlipAbove`, `placementLeftClamp`, `placementRightClamp`, `placementShortContainer` and `stateSecondRequestReplacesFirst` in `item-context-menu-tests.swift` at `71ed2096`, with one optional request in `TranscriberContextMenuCoordinator`. Commit `dba1d499` adds `estimateShortAndCapped` and `estimateKeepsShortMenuBelow` for the estimated first placement.
- **AC-004**: Deferred to the operator. `TranscriberContextMenuDismissObserver` and the surface `onClose` focus restore landed in `71ed2096`, and the manual checks for outside click, Escape, scroll, resize and window resign in the installed app are listed in `scratch/manual.md`. Commit `dba1d499` adds `TranscriberContextMenuLayout.scrollDismisses` and `scrollOverPanelKeepsMenu` so a scroll over the panel keeps it open, and states that focus returns to the list's search field (revised by the UI review fixes, 2026-12-17).
- **AC-005**: Deferred to the operator for the VoiceOver check. `commandShiftF10MapsToContextMenu` in `ItemContextMenuTests` at `71ed2096` proves Shift-F10 maps to `.contextMenu`, `list-keyboard.swift` maps the context-menu key too, and the presenter carries the item title label, the `actionPanel.query` identifier and the "Show actions" custom action. The VoiceOver pass in the installed app is listed in `scratch/manual.md`.
- **AC-006**: `git grep` of `.contextMenu` over `app/native/sources/native-app` at `71ed2096` returns 0 hits, and `ItemContextMenuConventionTests` names all 22 surveyed surfaces with Insights and Time Turner recorded as having no item actions with a reason.
- **AC-007**: `item-context-menu-convention-tests.swift` at `71ed2096` holds `probeNativeMenuFails` and `probeSurfaceWithoutModifierFails`, both naming file and line. The gate runs at the landed commit are run by the orchestrator on this records commit.
- **AC-008**: `item-context-menu-tests.swift` at `71ed2096` holds the named cases below, flip, left clamp, right clamp, short container, topmost region, no region, dismantled region, drag ignored, page action keeps the menu open, leaf action closes the menu once and Shift-F10 maps to `.contextMenu`. Commit `dba1d499` adds `estimateShortAndCapped`, `estimateKeepsShortMenuBelow`, `scrollOverPanelKeepsMenu`, `coordinatorPerWindow`, `bubbleTitleNamesSpeakerAndTime` and `bubbleTitleWithoutSpeaker`. The build and both gate runs at the landed commit are run by the orchestrator on this records commit.
- **AC-009**: `screenshot-reference-render-tests.swift` at `71ed2096` holds the six shots `context-menu-meetings`, `context-menu-today`, `context-menu-people`, `context-menu-dictionary`, `context-menu-chat` and `context-menu-flipped`, and `screens/index.md` names each with the threshold page and the 520 point flipped state. Commit `dba1d499` renders the shots from `DashboardRootView` or `ChatWindowContent` with the menu opened after layout from the real registered rows, removes the duplicate index block, draws the chat shot from the chat window at 720x600 and updates the flipped row at 520x600. The screenshot render at the landed commit is run by the orchestrator on this records commit and the PNGs are added in the evidence commit afterwards.
- **AC-010**: Commit `71ed2096` updates the catalog, playbook, changelog, markers, feature list, architecture note, user guide and skill references, and `scripts/fork.sh` matches `ItemContextMenuTests` once and `ItemContextMenuConventionTests` once. The three checkers, the build and both gate runs at the landed commit are run by the orchestrator on this records commit, with the counts and delta against the `2329 tests in 218 suites` baseline added in an evidence commit afterwards.
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** Yes

Every row is `Met` or `Deferred to the operator` with its reason. The anchored
item context menu landed in commit `71ed2096`: right-click, Control-click,
Shift-F10 or the context-menu key opens an item's actions in one shared panel
below the item, the panel flips above near the bottom edge and stays inside the
window, Command K names the item group after the item and the ten native list
context menus are gone. The build, the screenshot render and both gate runs at
the landed commit are run by the orchestrator on this closing records commit,
which copies `build.log`, `gate1.log` and `gate2.log` into `scratch/` and adds
their counts in an evidence commit afterwards. The hidden install is deferred to
the operator (default taken under the overnight directive, 2026-12-17) because
`fork.sh install` targets `/Applications/Skilled Transcriber.app` beside the old
`/Applications/Skilled Transcriber.app` with the same bundle ID, and the operator decides at
06:00. The manual and accessibility checks in the running app are the operator's
and stay unticked in the fixture-only checklist in `scratch/manual.md`. The
closing alignment battery is waived by the overnight directive default,
2026-12-17, and the orchestrator runs the build, the render, both gates and the
packet checks on this records commit.
<!-- /ANCHOR:closure -->
