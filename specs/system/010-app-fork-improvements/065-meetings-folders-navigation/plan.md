---
title: "Implementation Plan: Phase 65: meetings-folders-navigation"
description: "The decision plan for meeting folder navigation: the current model, options A, B and C, the recommendation to add a Group by Date and Folder mode inside Meetings, and the build plan for C with grouping logic, section drawing, tests, renders and records."
trigger_phrases:
  - "meetings folders navigation plan"
  - "group meetings by folder plan"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 65: meetings-folders-navigation

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift and SwiftUI on macOS, Swift Testing |
| **Base** | `1f54674` |
| **Surfaces** | Meetings list presentation and its pure layout logic |
| **Storage** | None; the grouping is a view preference stored with `@AppStorage` |
| **Testing** | The gate, the screenshot render, the catalog and playbook checkers |

### Overview
The operator chose option C on 2026-12-14. The plan records the current folder model, the three options, the recommendation and the build plan for C. This build adds one grouping enum and one sections function to `meetings-list-layout.swift`, reads them in `meetings-view.swift`, and draws folder sections with the existing `MuesliListSectionHeader`. The sidebar keeps folders as filters and their counts unchanged; keyboard order follows the sections on screen.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [ ] The user has reviewed the mockups for A, B and C.
- [ ] The user has picked one option and recorded it in `spec.md`.
- [ ] The current folder model has been re-read at build start, because this plan cites lines that may move.
- [ ] The baseline gate, render and checker counts are captured.

### Definition of Done
- [ ] The chosen option is built, or the user records that no option is wanted.
- [ ] The gate passes twice and the render includes the grouped states.
- [ ] The catalog, playbook and changelog are updated.
- [ ] The files under Documents, People, the activity feed and the meeting page are unchanged.
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Decision Research
- The folder tree is `appState.folders`, and a meeting carries `folderID` (`app-state.swift:199-207`).
- The sidebar owns folder navigation: a row calls `showMeetingsHome(folderID:)` (`muesli-controller.swift:6741-6748`), and the count comes from `meetingCountsByFolder` (`muesli-controller.swift:2073`, `sidebar-view.swift:568`).
- The list is one flat set of day groups (`meetings-view.swift:161-193`), drawn under `MuesliListSectionHeader` (`meetings-view.swift:956-957`).
- The scope chip already lists every folder (`meetings-view.swift:872-900`), and the row accessory already knows how to render a path (`meetings-list-layout.swift:147-160`).
- The Today band and the list filters share the same presentation (`meetings-view.swift:626-636`), so any grouping has to sit after filtering and sorting.

### Build Plan For C (chosen option, 2026-12-14)

**1. Grouping logic, `meetings-list-layout.swift`**

- Add `enum MeetingsGrouping: String { case date, folder }` at `meetings-list-layout.swift:769`, with `groupingKey` at `:817` and the stored-value fallback at `:793`.
- Add `struct MeetingsListSection { let id: String; let header: String; let meetings: [MeetingRecord]; let folderID: Int64? }` at `meetings-list-layout.swift:802`.
- Add `MeetingsListLogic.sections(meetings:grouping:folders:now:calendar:)` at `meetings-list-layout.swift:832`:
  - `date` returns one section per `MeetingDayGroup` from `MeetingBrowserLogic.dayGroups`, so the current output is byte-identical.
  - `folder` groups by `meeting.folderID`, walks `folders` in their existing order, names each section with `folderPath` (`meetings-list-layout.swift:160-171`), and appends Unfiled last.
  - Meetings inside a section keep the order the browser already produced, so the current sort still decides.
- Add `MeetingsListLogic.order(today:sections:)` at `meetings-list-layout.swift:889` that flattens the sections. Keep the Today cards first and keep the existing `order(today:groups:)` for the column and existing callers.
- Add `MeetingsListLogic.folderAccessoryHidden(for:sectionFolderID:browsedFolderID:)` at `meetings-list-layout.swift:896` so the path accessory is dropped for the section's own folder, the same rule as the browsed folder (`meetings-list-layout.swift:155-158`).
- Add `MeetingsListLogic.groupingUnavailable(folders:)` at `meetings-list-layout.swift:825` so the toggle is disabled when no folder exists.

**2. The view, `meetings-view.swift`**

- Read the preference with `@AppStorage(MeetingsListLogic.groupingKey) private var groupingStored = MeetingsGrouping.date.rawValue` at `meetings-view.swift:375`, beside the column preferences. The `grouping` and `effectiveGrouping` helpers sit at `meetings-view.swift:394-403`. This is a view filter, not a config setting, so it does not enter `muesli-settings-definitions.swift` (`app/AGENTS.md:245-248`).
- Replace the `groups` local at `meetings-view.swift:627` with `sections` from `MeetingsListLogic.sections` at `meetings-view.swift:644`, and replace `ForEach(groups)` at `meetings-view.swift:959-960` with one `MuesliListSectionHeader` per section at `meetings-view.swift:997`. The optional per-folder count line stays deferred: the header reads the path only.
- Add Group by Date and Group by Folder rows to the action panel's View section in `viewActions` at `meetings-view.swift:1185`, next to the sort order, with the current choice checked and Folder disabled when no folder exists. The scope chip repeats the same two choices in `scopeMenu` at `meetings-view.swift:898`, with the Group by section at `meetings-view.swift:921`.
- In Folder mode, pass the section's `folderID` through `MeetingsListLogic.folderAccessoryHidden` at `meetings-view.swift:1100` so the path is hidden inside its own section, and keep it visible everywhere else.
- Keep the Today band above the sections in both modes (`todayBand` at `meetings-view.swift:1020`, drawn above `listScroll` at `meetings-view.swift:680`).
- If the selected meeting disappears from the list after a grouping change, reuse `MeetingsListSelection.reconciled` so the selection lands on the nearest row (`meetings-view.swift:708-710`).
- The sidebar keeps folders as filters and keeps their counts unchanged (`sidebar-view.swift:568`); the move flow at `meetings-view.swift:1337` is unchanged. Keyboard order follows the sections on screen through `order(today:sections:)`; the Today band stays first.

**3. What A would add**

A new sidebar destination and a folder page: `DashboardTab`, `sidebar-order.swift`, `sidebar-view.swift`, a new `meetings-folders-view.swift`, and `showMeetingsHome(folderID:)` would stop being the folder route. The list, its rows and its tests would stay as they are. This is the largest build and the most duplicated navigation.

**4. What B would change**

B is C with Folder as the only mode. It drops the `@AppStorage` toggle and the Date branch, but it also removes the date headers and makes the Today band's placement a new decision. `MeetingsListLogic.order` would always take folder sections, and the existing `MeetingDayGroup` view tests would need rewriting.

**5. Mockups**

A single decision page at `specs/system/context/screenshots/decision-pages/meetings-folders/index.html` with six frames: A, B and C at 1120 x 790 and at 520 x 600. Folders and meetings are invented. The page is rendered with headless Chrome and the PNGs sit beside it, the same way earlier decision pages were produced.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:affected-surfaces -->
## 4. AFFECTED SURFACES

| Surface | File | Change under C | Risk |
|---------|------|----------------|------|
| Grouping logic | `app/muesli-native/sources/muesli-native-app/meetings-list-layout.swift` | New enum (line 769), section type (line 802), sections function (line 832), order overload (line 889), accessory and unavailable helpers (lines 896 and 825) | Low |
| Meetings view | `app/muesli-native/sources/muesli-native-app/meetings-view.swift` | Section drawing (line 997), Group by rows in the scope chip (line 921) and View section (line 1185), accessory scope (line 1100) | Medium, list behavior |
| Tests | `app/muesli-native/tests/muesli-tests/meetings-list-layout-tests.swift` | Grouping, order, Unfiled, path hiding, preference fallback | Low |
| Navigation tests | `app/muesli-native/tests/muesli-tests/meetings-navigation-tests.swift` | Selection reconcile across a grouping change | Low |
| Renders | `app/muesli-native/tests/muesli-tests/screenshot-reference-render-tests.swift` | Four pages: grouped by folder, Unfiled, grouped narrow and the Group by rows in the action panel | Low |
| Catalog | `app/feature-catalog/meetings-library/meeting-folders.md`, `meetings-screen.md` | Current behavior and the grouping | Low |
| Playbook | `app/manual-testing-playbook/meetings-library/meeting-folders.md` | One scenario with the folder filter, search, deleted folder, narrow window and VoiceOver check verdicts | Low |
| Changelog | `app/changelog/v0.1.1.0.md` | One pending line | Low |
| Decision page | `specs/system/context/screenshots/decision-pages/meetings-folders/index.html` | Six mock frames | Low |
<!-- /ANCHOR:affected-surfaces -->

---

<!-- ANCHOR:phases -->
## 5. IMPLEMENTATION PHASES

### Phase 1: Decision
Write the three options, the pros and cons, the Raycast list recommendation and the open questions. Render the six mockups. Stop for the user's choice.

### Phase 2: Build the chosen option
Under C: grouping logic and its tests first, then the view, then the accessory and selection rules. Under A or B: re-plan the surfaces named above before writing code.

### Phase 3: Records and verification
Add the render pages, the catalog and playbook entries and the changelog note, then run the gate twice, the render and the checkers.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 6. TESTING STRATEGY

### Grouping and order
- Date mode produces the same sections as `MeetingBrowserLogic.dayGroups` today (`MeetingsListLayoutTests.dateGroupingPassesThroughDayGroups`).
- Folder mode produces one section per non-empty folder, in `appState.folders` order, with Unfiled last (`MeetingsListLayoutTests.folderGroupingKeepsFolderOrderAndUnfiledLast`).
- A nested folder header reads its full path, and two folders with the same name read apart (`MeetingsListLayoutTests.folderGroupingUsesFlatFullPathHeadersForNestedFolders`, `folderGroupingSeparatesFoldersWithTheSameName`).
- A folder filter plus Folder mode keeps the filter and produces a section for each subfolder that holds matches, the browsed folder's own meetings first (`MeetingsListLayoutTests.folderGroupingCombinesWithAnActiveFolderFilter`).
- A meeting with no folder lands in Unfiled; a meeting with an unknown folder id also lands there (`MeetingsListLayoutTests.folderGroupingPutsMissingAndUnknownFoldersInUnfiled`).
- `order(today:sections:)` keeps the Today cards first and walks rows in section order (`MeetingsListLayoutTests.orderPlacesTodayCardsFirstThenSectionRows`).
- A search or date filter narrows the sections without regrouping the whole library, through the existing `browserPresentation` filter before `sections`.
- The grouping value falls back to Date when `@AppStorage` holds an unknown string (`MeetingsListLayoutTests.groupingFallsBackToDateForAnUnknownStoredValue`).
- The folder accessory hides inside its own section and the browsed folder (`MeetingsListLayoutTests.folderAccessoryHidesInsideItsOwnSectionAndBrowsedFolder`), the toggle is unavailable with no folders (`groupingUnavailableWithNoFolders`), and a deleted folder moves its meetings to Unfiled (`deletedFolderDropsSectionAndMovesMeetingsToUnfiled`).
- A grouping change reconciles the selection to the nearest surviving row (`meetings-navigation-tests.swift`, `MeetingsNavigationTests.groupingChangeReconcilesSelectionToNearestRow`).

### Existing suites to extend
- `meetings-list-layout-tests.swift`: the new sections and order.
- `meetings-navigation-tests.swift`: selection reconcile across a grouping change.
- `meeting-notification-controller-tests.swift` is not touched.

### Renders and manual checks
- Four pages: grouped by folder, Unfiled, grouped narrow, and the action panel with the Group by rows.
- Manual: a folder filter plus Folder mode, a search plus Folder mode, a deleted folder while grouped, a narrow window and VoiceOver on the headers.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 7. DEPENDENCIES

- The current folder model and its counts, unchanged.
- The screenshot harness with its synthetic home.
- The user's decision. Nothing is built before it.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:phase-deps -->
## 8. PHASE DEPENDENCIES

| Phase | Needs | Blocks |
|-------|-------|--------|
| 1 Decision and mockups | The current model | Phase 2 |
| 2 Build | The chosen option | Phase 3 |
| 3 Records and verification | Phase 2 | Handoff |
<!-- /ANCHOR:phase-deps -->

---

<!-- ANCHOR:rollback -->
## 9. ROLLBACK PLAN

Nothing is built in this packet, so there is nothing to roll back. After a build, reverting the branch commit restores the date-only list. The `@AppStorage` grouping key is a view preference with a Date default, so leaving it behind changes nothing. No folder, meeting or database row is touched.
<!-- /ANCHOR:rollback -->
