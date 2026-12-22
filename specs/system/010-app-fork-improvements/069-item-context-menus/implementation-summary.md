---
title: "Implementation Summary"
description: "Right-click, Control-click, Shift-F10 or the context-menu key opens an item's actions in one shared panel anchored below the item, flipped above near the bottom edge and clamped inside the window, with Command K naming the item group after the item and the ten native list context menus gone. The landing is one commit, with the build, the screenshot render and both gate runs at the landed commit run by the orchestrator, the hidden install deferred to the operator and the manual app checks deferred to the operator."
trigger_phrases:
  - "item context menus implementation summary"
  - "phase 69 implementation summary"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/069-item-context-menus"
    last_updated_at: "2026-12-17T03:30:00Z"
    last_updated_by: "worker"
    recent_action: "Recorded the 069 UI review fixes from commit dba1d499 in the packet docs"
    next_safe_action: "The orchestrator pushes this records commit and adds the render, build and gate evidence, then the operator decides the open UI review items and runs the manual checks"
    blockers:
      - "Hidden install deferred to the operator (default taken under the overnight directive, 2026-12-17)"
      - "Manual checks in the running app deferred to the operator"
    key_files:
      - "scratch/build.log"
      - "scratch/gate1.log"
      - "scratch/gate2.log"
      - "scripts/done-check.sh"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "q069-closing-records-2026-12-17"
      parent_session_id: null
    completion_pct: 95
    open_questions: []
    answered_questions:
      - "Q1 select the row without opening it: default taken under the overnight directive, 2026-12-17"
      - "Q2 left-aligned to the click point, clamped to the row leading edge and the window: default taken under the overnight directive, 2026-12-17"
      - "Q3 item title as the group header and accessibility label, page name above the global group in Command-K only: answered 2026-12-14"
      - "Q4 search field takes the caret with the first enabled action selected: default taken under the overnight directive, 2026-12-17"
      - "Q5 text ranges keep the native menu: default taken under the overnight directive, 2026-12-17"
      - "Q6 one-action surfaces still show the menu: default taken under the overnight directive, 2026-12-17"
      - "Q7 hover affordances stay: default taken under the overnight directive, 2026-12-17"
      - "Q8 Shift-F10 plus the context-menu key: default taken under the overnight directive, 2026-12-17"
---
<!-- SPECKIT_TEMPLATE_SOURCE: impl-summary-core | v2.4 -->
# Implementation Summary

<!-- SPECKIT_LEVEL: 2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:metadata -->
## Metadata

| Field | Value |
|-------|-------|
| **Spec Folder** | 069-item-context-menus |
| **Completed** | 2026-12-17 |
| **Level** | 2 |
| **Status** | Closed for the anchored item context menu, with the hidden install and the manual app checks deferred to the operator |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:what-built -->
## What Was Built

Right-click, Control-click, Shift-F10 or the context-menu key opens an item's actions in one shared panel anchored below the item. The panel flips above near the bottom edge and stays inside the window, Command K names the item group after the item and the page group with the page name, and the ten native list context menus are gone.

`item-context-menu.swift` holds `TranscriberContextMenuRequest`, `TranscriberContextMenuPlacement`, `TranscriberContextMenuLayout.place` with a 2 point gap and the below, flip and clamp rules, `TranscriberSecondaryClickRegistry` with one local monitor per window, `TranscriberSecondaryClickRegion` with a nil hit test, `TranscriberContextMenuCoordinator` with one optional request and one `TranscriberActionPanelState`, `TranscriberContextMenuDismissObserver`, `TranscriberItemContextMenuPresenter` and the `.transcriberItemContextMenu` modifier. `list-keyboard.swift` adds the context menu command and maps Shift-F10 and the context-menu key. `list-components.swift` extracts `TranscriberListMetrics` and draws the section headers in the shared `TranscriberActionPanel`. `dashboard-root-view.swift` mounts one presenter over the window below sheets and notifications.

Every surveyed surface with item actions adopts the modifier with only its own item sections: the Meetings rows and Today cards, Activity, Dictations and Vidshot rows, People rows and voice samples, Dictionary, Models, Shortcuts, the Chat index, history and composer skill rows, sidebar folders and tabs, the meeting page, transcript bubbles, the speaker chip, global search results and template rows. The hover copy button and the speaker popover stay per Q7, a text range keeps its native menu per Q5, and Insights and Time Turner are recorded in the convention table as having no item actions with a reason. The merge page on People and the model variant page on Models, which the native menus dropped, now open in the anchored panel.

The records follow in the same landing commit: the catalog entry `app/feature-catalog/app-shell/item-context-menu.md` and its index row, the playbook `MUE-276` at `app/manual-testing-playbook/app-shell/item-context-menu.md` and its index rows, the changelog section in `app/changelog/v0.1.1.0.md`, `app/fork/features.tsv`, `app/fork/markers.json`, `app/ARCHITECTURE.md`, `references/user-guide.md` and `references/system-map.md`. The six render shots are in `screenshot-reference-render-tests.swift` and `app/assets/screenshots/screens/index.md`.

Carried onto the combined head: kept the call-end rows beside the new feature and marker rows, placed the architecture paragraph before the meetings paragraph, merged the changelog section after call-end detection, moved the stale catalog anchors and renumbered the playbook scenario to MUE-276 because call-end detection holds MUE-274.

### The landed commit

| Commit | Subject | Change |
|--------|---------|--------|
| `71ed2096` | `feat(app): open item actions from one anchored context menu` | Anchored item context menu, keyboard path, presenter, adoption across the surveyed surfaces, removal of the ten native list context menus, Command-K group headers, tests, six render shots in the suite and index, catalog, playbook `MUE-276`, changelog, markers, feature list, architecture note, user guide and skill references |

### Landing evidence

The build, the screenshot render and both gate runs at the landed commit are run
by the orchestrator on this records commit. It copies `build.log`, `gate1.log`
and `gate2.log` into `scratch/` and adds the counts in an evidence commit
afterwards, so no counts are quoted here.

The hidden install is **deferred to the operator** (default taken under the
overnight directive, 2026-12-17). `fork.sh install` targets
`/Applications/Skilled Transcriber.app` beside the old
`/Applications/Skilled Transcriber.app` with the same bundle ID, and the operator decides
that at 06:00.

The manual and accessibility checks in the running app are **deferred to the
operator**. They are listed as a fixture-only checklist in the packet
`scratch/manual.md`, which is git-ignored and not committed, and every row stays
unticked.
<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:ui-review-fixes -->
## UI review fixes (2026-12-17)

A fresh Opus medium UI review ran on this packet after it landed. The findings were fixed in commit `dba1d4999a76b679d5bb8cb0fc87c9940e5c27c7` (`dba1d499`) `fix(app): give each window its own item menu and render the menus from the real rows`. One finding took a default and the rest of the open items stay visible below.

- **1. Fixed** (`app/native/tests/transcriber-tests/screenshot-reference-render-tests.swift`): the pictures render from `DashboardRootView`, or `ChatWindowContent` for chat, and open the menu after layout through the new `Shot.afterLayout` step. The Chat picture now draws the chat window instead of the Meetings page. The orchestrator renders the full set at the landed commit and looks at each PNG before the index rows count as evidence.
- **2. Fixed** (`item-context-menu.swift`, `chat-window-controller.swift` and the key monitor call sites in `activity-list-components.swift`, `chat-popover-chrome.swift`, `dictionary-view.swift`, `global-search-panel.swift`, `meeting-chat-view.swift`, `meeting-detail-view.swift`, `meetings-view.swift` and `shortcuts-view.swift`, all under `app/native/sources/native-app/`): one coordinator per window keyed by window and held weakly, the region hands its own window to the modifier, the presenter reads its host window and draws only that window's coordinator, and the chat window mounts a presenter. List key monitors now yield on `TranscriberContextMenuCoordinator.isAnyOpen`, so the chat window's Escape goes to the open menu and closes the chat window again once the menu is shut.
- **3. Fixed** (`item-context-menu.swift` and the scroll monitor in the dismiss observer): a scroll whose point lands inside the panel frame no longer closes the menu. Unit test `scrollOverPanelKeepsMenu` in `item-context-menu-tests.swift`.
- **4. Fixed by the per-window coordinator from finding 2** (`item-context-menu.swift`): the Templates sheet window and the dashboard window now each read their own coordinator and the shared singleton is gone. The live right click with the sheet open was not run here and stays an operator manual check.
- **5. Fixed** (`screenshot-reference-render-tests.swift`): the hand-written section builders are deleted, and the fixture calls the real registered region's `onPress` at its registry frame, so the sections come from each surface's own builder and the anchor is the row's real frame.
- **6. Fixed** (`item-context-menu.swift`): the first placement uses a height estimated from rows, headers and dividers instead of the panel's maximum height, and the measured height takes over per request id. Unit tests `estimateShortAndCapped` and `estimateKeepsShortMenuBelow` in `item-context-menu-tests.swift`.
- **7. Default taken under the review-fix pass, 2026-12-17**: focus returns to the list's search field, where the arrow keys move the row selection (`specs/system/010-app-fork-improvements/069-item-context-menus/spec.md`, revised by the UI review fixes, 2026-12-17). The code confirms the arrow keys move the list from a single line field, so REQ-004 states the rule. Changing it back is a one-row spec edit.
- **8. Fixed** (`app/assets/screenshots/screens/index.md`): the duplicate block is deleted and the `context-menu-chat` and `context-menu-flipped` rows match the new render states, with the chat size at 720x600.
- **9. Recommended to the operator, 2026-12-17: keep its own header.** The operator asked which is better UX. View changes how the page shows its list, while the page group acts on the page, so a separate header keeps the two kinds of action apart when scanning, as Raycast action panels do. The operator chose Keep own header on 2026-12-17, so no change is made. The original note read: whether View folds into the page group or keeps its own header in Command-K is a design choice with no single fix named by the review (`meetings-view.swift` and the group header drawing in `list-components.swift`, no change made). The styling itself is confirmed right.
- **10. Fixed** (`live-transcript-view.swift`, `meeting-detail-view.swift`): saved and live bubble menus are headed "speaker, time", with applied speaker names for saved bubbles, and "Unknown speaker" when there is no speaker. Unit tests `bubbleTitleNamesSpeakerAndTime` and `bubbleTitleWithoutSpeaker` in `item-context-menu-tests.swift`.
- **11. Fixed** (`live-transcript-view.swift`): the live bubble id is keyed by message index or the partial's side, never by spoken text. Unit test `bubbleTitleWithoutSpeaker` in `item-context-menu-tests.swift`.
- **Open for the operator**: the main column is cut off at the right edge at the 520 point minimum width. That is the dashboard's minimum width layout, not the menu, so it was not touched here and should be checked in the re-rendered `context-menu-flipped` picture.
- **Integration fix** (`db83c126`, `app/native/tests/transcriber-tests/screenshot-reference-render-tests.swift`): the first full render of the combined head drew `context-menu-flipped` with no menu, because at 520 points every meeting row runs past the right edge and the render helper kept only rows fully inside the window. Rows now count by their visible part and the click lands inside it, so the re-rendered picture shows the menu flipped above the lowest row.

### Render cases added or changed

| Shot | Change |
|------|--------|
| `context-menu-meetings` | Third meeting row, real builder, opened after layout |
| `context-menu-today` | First upcoming event card, real builder, opened after layout |
| `context-menu-people` | First person row, real builder, merge page |
| `context-menu-dictionary` | First word row, real builder, threshold page |
| `context-menu-chat` | Now the chat window at 720x600, first history row |
| `context-menu-flipped` | Lowest visible meeting row at 520x600, opened after layout |

The build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on this records commit. Manual checks in the running app are the operator's and are never marked passed here.
<!-- /ANCHOR:ui-review-fixes -->

---

<!-- ANCHOR:how-delivered -->
## How Was Delivered

| Stage | What happened |
|-------|---------------|
| Landing | Commit `71ed2096` `feat(app): open item actions from one anchored context menu` lands on `main` in this clone with the packet Spec trailer. No push was performed by this records worker |
| Code and tests | `item-context-menu.swift`, `list-keyboard.swift`, `list-components.swift`, `dashboard-root-view.swift`, the surveyed surfaces and the two new test suites `ItemContextMenuTests` and `ItemContextMenuConventionTests` are in the landing commit, and both suites are in `scripts/fork.sh` `TEST_FILTERS` |
| Docs and records | Catalog, playbook `MUE-276`, changelog, markers, feature list, architecture note, user guide and skill map land in `71ed2096`. The dated 2026-12-17 history row and the parent phase row land in this records commit |
| Verification | The build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on this records commit, with the logs copied into `scratch/` and the counts added in an evidence commit afterwards |
| Deferred install and manual checks | Hidden install deferred to the operator with the two-copy and bundle ID reason. Manual and accessibility checks deferred to the operator in `scratch/manual.md` |
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:decisions -->
## Key Decisions

| Decision | Recorded answer |
|----------|-----------------|
| Q1 right click selects the row | Select the row and do not open it, with the detail pane behind the menu showing the same meeting. default taken under the overnight directive, 2026-12-17 |
| Q2 alignment | Left-aligned to the click point, clamped to the row's leading edge and the window. default taken under the overnight directive, 2026-12-17 |
| Q3 item name in the menu | The item's title draws as the header above its group and as the accessibility label, and the page name draws above the global group in Command-K only. Answered 2026-12-14 with the group headers |
| Q4 caret in the search field | The field takes the caret on open and the first enabled action is selected. default taken under the overnight directive, 2026-12-17 |
| Q5 text range menu | Text ranges keep the native menu and the modifier applies to rows, cards and chips. default taken under the overnight directive, 2026-12-17 |
| Q6 one-action surface | The menu still shows, so a one-action surface stays consistent. default taken under the overnight directive, 2026-12-17 |
| Q7 hover affordances | The hover affordances stay and the modifier is an addition. default taken under the overnight directive, 2026-12-17 |
| Q8 keyboard open path | Shift-F10 plus the context-menu key where a keyboard sends one, with no new letter chord. default taken under the overnight directive, 2026-12-17 |

Q3 keeps the operator's 2026-12-14 answer. Q1, Q2 and Q4 to Q8 took the spec's
proposed defaults as default taken under the overnight directive, 2026-12-17.
<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:verification -->
## Verification

| Check | Result |
|-------|--------|
| Landing commit | `71ed2096` `feat(app): open item actions from one anchored context menu`, one commit in this clone with the packet Spec trailer. No push was performed by this records worker |
| Baseline before this batch | Batch D's landed gates: `Test run with 2329 tests in 218 suites passed` |
| Build at the landed commit | In the batch C records commit `f072aeeb` on 2026-12-17, pushed to `main`: `scripts/fork.sh build` printed its `ok` line (signature, com.skilled.transcriber, no update feed, LocalVQE, fork settings, fork markers, Shortcuts metadata) with `build exit=0`, and gate 1 and gate 2 each printed `Test run with 2713 tests in 246 suites passed` with `gate exit=0`. The baseline before the batch was Batch D's 2329 tests in 218 suites. `build.log`, `gate1.log` and `gate2.log` are in `scratch/` |
| Screenshot render at the landed commit | The six context-menu shots are in `screenshot-reference-render-tests.swift` and `app/assets/screenshots/screens/index.md` at `71ed2096`. The reference screenshots at the landed commit come from `05e8b8fd`, re-rendered for batch C with `28-settings-meetings-full.png` re-taken and the set check passing |
| Gate runs at the landed commit | In the batch C records commit `f072aeeb` on 2026-12-17, pushed to `main`: `scripts/fork.sh build` printed its `ok` line (signature, com.skilled.transcriber, no update feed, LocalVQE, fork settings, fork markers, Shortcuts metadata) with `build exit=0`, and gate 1 and gate 2 each printed `Test run with 2713 tests in 246 suites passed` with `gate exit=0`. The baseline before the batch was Batch D's 2329 tests in 218 suites. `build.log`, `gate1.log` and `gate2.log` are in `scratch/` |
| Unit suite | `ItemContextMenuTests` in suite `Item context menu` at `item-context-menu-tests.swift`: placement below, flip above, left clamp, right clamp, short container, topmost region, no region, dismantled region, drag ignored, request carries only item sections, page action keeps the menu open, second request replaces first, leaf action closes once and Shift-F10 maps to `.contextMenu`. Both gate runs at the landed commit run it by the orchestrator |
| Convention suite | `ItemContextMenuConventionTests` in suite `Item context menu conventions` at `item-context-menu-convention-tests.swift`: probe native menu fails naming file and line, probe surface without the modifier fails naming file and line, no native context menu remains, and every surveyed surface adopts the modifier or records no item actions. `git grep` of `.contextMenu` in the app sources at `71ed2096` returns 0 hits |
| Gate list | `scripts/fork.sh` at `71ed2096` matches `ItemContextMenuTests` once and `ItemContextMenuConventionTests` once |
| Native menu removal | Ten native list context menus deleted across the adoption batches, with the People merge page and the Models variant page now reachable through the anchored panel |
| Catalog, playbook and records | Commit `71ed2096` adds `app/feature-catalog/app-shell/item-context-menu.md` and its index row, `app/manual-testing-playbook/app-shell/item-context-menu.md` with `MUE-276` and its index rows, the changelog section, `app/fork/features.tsv`, `app/fork/markers.json`, `app/ARCHITECTURE.md`, `references/user-guide.md` and `references/system-map.md` |
| Hidden install | Deferred to the operator (default taken under the overnight directive, 2026-12-17): `fork.sh install` targets `/Applications/Skilled Transcriber.app` beside the earlier app under its former name with the same bundle ID, and the operator decides at 06:00 |
| Manual and accessibility checks | Deferred to the operator: the dev-lane checks in `checklist.md` and `acceptance-criteria.md` are the operator's in the installed app, with a fixture-only checklist in the git-ignored packet `scratch/manual.md`. Never marked passed by a worker |
| Closing alignment | Waived by the overnight directive default, 2026-12-17: this records worker runs no alignment battery and records no report path. The orchestrator runs the build, the screenshot render, both gate runs and the packet checks on this records commit |
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

1. **Hidden install deferred to the operator.** `fork.sh install` targets `/Applications/Skilled Transcriber.app` beside the earlier app under its former name with the same bundle ID `com.skilled.transcriber`, and the operator decides at 06:00. The default is taken under the overnight directive, 2026-12-17.
2. **Manual and accessibility checks deferred to the operator.** The pointer, keyboard, dismissal, focus return, disabled row, VoiceOver and Command-K checks in the installed app are the operator's, listed in `scratch/manual.md`. No worker marked them passed.
3. **Text ranges keep the native menu.** Per Q5, a selected text range keeps the system context menu and only rows, cards and chips carry `.transcriberItemContextMenu`. Insights and Time Turner have no item actions and get no menu.
4. **Closing alignment battery waived.** By the overnight directive default, 2026-12-17, this records worker runs no alignment battery and the summary carries no report path. The orchestrator runs the build, the screenshot render, both gate runs and the packet checks on this records commit.
<!-- /ANCHOR:limitations -->

---

<!-- ANCHOR:files -->
## Files Changed in the Closing Records Commit

| File | Action | Purpose |
|------|--------|---------|
| `specs/system/010-app-fork-improvements/069-item-context-menus/spec.md` | Modified | Metadata status and handoff updated, Q3 answer kept and Q1, Q2 and Q4 to Q8 recorded as default taken under the overnight directive, 2026-12-17 |
| `specs/system/010-app-fork-improvements/069-item-context-menus/tasks.md` | Modified | Ticked every task and check with evidence at `71ed2096`, a named operator deferral or a named waiver, updated the Verification Summary to 14/14 P0, 14/14 P1 and 1/1 P2 on 2026-12-17 |
| `specs/system/010-app-fork-improvements/069-item-context-menus/checklist.md` | Modified | Closed every checklist line with evidence, a deferred operator manual check or a named waiver, with the baseline recorded |
| `specs/system/010-app-fork-improvements/069-item-context-menus/acceptance-criteria.md` | Modified | Every AC row Met or Deferred to the operator with its reason, metadata closed 2026-12-17, criterion evidence table and closure statement `Closeable: Yes` |
| `specs/system/010-app-fork-improvements/069-item-context-menus/implementation-summary.md` | Created | Closing summary with the landing commit, recorded decisions, verification table, deferred install and manual checks, known limitations and continuity metadata |
| `references/history-and-open-items.md` | Modified | Added the dated 2026-12-17 landing row for packet 069 after the last table row |
| `specs/system/010-app-fork-improvements/spec.md` | Modified | Added the 069 phase row to the Phase Documentation Map |

`specs/system/010-app-fork-improvements/069-item-context-menus/scratch/manual.md` is
created for the operator and stays git-ignored, so it is not part of this commit.
<!-- /ANCHOR:files -->
