---
title: "Feature Specification: Phase 65: meetings-folders-navigation"
description: "A decision packet for how meeting folders appear on the Meetings page: a separate Folders page, folder sections inside the list, or a Group by Date and Folder toggle that keeps the sidebar folders as filters. Three options, mockups, one recommendation and a build plan for the recommended option."
trigger_phrases:
  - "meetings folders navigation"
  - "phase 65 meetings folders"
  - "group meetings by folder"
  - "folders page"
  - "meetings group by"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 65: meetings-folders-navigation

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1 |
| **Status** | Done, landed as `fe9c22a7`. Hidden install and manual checks deferred to the operator |
| **Created** | 2026-12-14 |
| **Branch** | `main`, landed as `fe9c22a7` |
| **Parent Spec** | ../spec.md |
| **Phase** | 65 of 65 |
| **Predecessor** | 064-meeting-now-overlay |
| **Successor** | None |
| **Handoff Criteria** | The user picks option A, B or C after reviewing the mockups, this packet validates with `RESULT: PASSED`, and the build plan for the chosen option names every file and line it will touch. |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

**Scope Boundary**: the folder model as it already exists, the Meetings list presentation and the decision document. It does not change how folders are stored, created, renamed, deleted or dragged. It does not touch transcripts, notes, the capture engine or the overlay packet.

**Decision State**

| Field | Value |
|-------|-------|
| **Chosen option** | C, chosen by the operator on 2026-12-14 ("I like C") |
| **Recommended** | C: the sidebar keeps folders as filters, and Meetings gets a "Group by: Date / Folder" toggle |
| **Build plan written for** | C, with notes for what changes under A or B |
| **Build state** | Built and landed in `fe9c22a7` as one commit, carried onto the tree that holds the earlier pre-release packets with the catalog anchors moved to the merged code |
| **Why now** | The user asked for suggestions and visual mockups before any build |

**Dependencies**:

- The current folder model in `app-state.swift:199-207`, the sidebar folder tree in `sidebar-view.swift`, and the Meetings list in `meetings-view.swift`.
- The screenshot harness and the decisions-page convention used by earlier packets (`specs/system/context/screenshots/decision-pages/`).
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### Overview
The Meetings page gains a Group by Date or Folder switch in its search row, and the sidebar folders stay as filters.

### Problem Statement
Meeting folders live in the sidebar, and the Meetings page shows one flat list grouped by day. A folder row is a filter (`showMeetingsHome(folderID:)` sets `selectedFolderID`), and the scope chip repeats that choice inside the page (`meetings-view.swift:872-900`). When the page shows all meetings, folder membership appears only as a small path accessory on a row (`meetings-list-layout.swift:61-95`). A person cannot scan the library by folder without leaving the page or changing the scope, and there is no place where the folder structure and the meetings read together.

### Purpose
Choose how folders should read on the Meetings page, answer the question with three options and visual mockups, and make one recommendation that keeps the app's single-list navigation intact.

### The User's Words

> "can we seperate meetings folder from the meetings page? Or maybe instead, when you click on meetings, you still see all meetings but grouped under folders? Idk, need some suggestions and visual mockups for this"

Two impulses are visible in that request: separate the folder surface from the page, or keep all meetings visible and group them by folder. The three options answer both without guessing which one the user meant.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
Current tree, before this decision:

```text
$ grep -rn "groupBy\|Group by" native/muesli-native/sources/muesli-native-app | wc -l
0

$ grep -n "ForEach(groups)\|MuesliListSectionHeader" native/muesli-native/sources/muesli-native-app/meetings-view.swift
956:                        ForEach(groups) { group in
957:                            MuesliListSectionHeader(title: group.header)

$ grep -n "meetingCountsByFolder" native/muesli-native/sources/muesli-native-app/sidebar-view.swift
568:                                count: appState.meetingCountsByFolder[folder.id] ?? 0

$ grep -n "selectedFolderID" native/muesli-native/sources/muesli-native-app/app-state.swift
207:    var selectedFolderID: Int64?
```

The list has one grouping: `MeetingBrowserLogic.dayGroups` (`meetings-view.swift:161-193`), drawn under one header per day (`meetings-view.swift:956-957`). The folder tree is drawn only in the sidebar, where each row carries its meeting count (`sidebar-view.swift:568`) and opens the page filtered to that folder. The list row shows a folder path only when the meeting sits outside the browsed folder (`meetings-list-layout.swift:147-160`).
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Research the current folder model: storage, sidebar tree, counts, filtering, scope chip, path accessory and move flow.
- Three options with pros and cons, a recommendation in the Raycast list style, and the chosen option recorded as C on 2026-12-14.
- Visual mockups for each option at the normal window and the narrow window.
- A build plan for the recommended option, with file and line anchors.
- Tests, renders, catalog, playbook and changelog entries that the build will own.
- Notes on what changes under the other two options, so a different choice does not need a new research pass.

### Out of Scope
- Changing the folder store, its tree, its ordering, its rename or delete behavior, or the move flow.
- Changing the sidebar, except under option A which would add a destination; that change is described, not built.
- Meeting content, transcripts, notes, search behavior or the activity feed.
- The meeting overlay in packet 064.

### Current Folder Model (Research Summary)

| Surface | Where | Behavior |
|---------|-------|----------|
| Store | `MeetingFolder` on `appState.folders` (`app-state.swift:205`) | A tree with `parentID`; each meeting carries `folderID` (`app-state.swift:199-207`) |
| Sidebar | `meetingsSection` (`sidebar-view.swift:441`) and its folder rows, count at `sidebar-view.swift:568` | Nested rows with counts; a row calls `showMeetingsHome(folderID:)` |
| Counts | `appState.meetingCountsByFolder` (`muesli-controller.swift:2073`) | A folder counts its own meetings plus all folders below it |
| Page filter | `selectedFolderID` (`app-state.swift:207`), set by `showMeetingsHome` (`muesli-controller.swift:6741-6748`) | The page lists that folder and its descendants |
| Scope chip | `scopeMenu` (`meetings-view.swift:872-900`) | Repeats All meetings and every folder path |
| Row accessory | `MeetingsListLogic.accessories` and `folderPath` (`meetings-list-layout.swift:86-160`) | Shows the path only outside the browsed folder |
| Move flow | `folderSections` (`meetings-view.swift:1209-1230`) | Unfiled, every folder path and New folder |
| Empty states | `meetings-view.swift:1469-1486` | "No meetings in this folder" and "Move to folder" guidance |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:options -->
## 4. OPTIONS

### Option A: A separate Folders page

The Meetings page shows the whole library and nothing else. A new "Folders" destination lists the folder tree, and a folder opens a page of its own meetings.

| Pros | Cons |
|------|------|
| Separates the two ideas exactly as the first half of the request says | Duplicates the sidebar, which already lists every folder with its count |
| Gives the folder tree a full page for names, counts and paths | Adds a second navigation path to the same meetings |
| Keeps the Meetings list unchanged | Two pages list meetings, so scope, search and selection must be kept in step |
| | An empty library shows an empty page; the scope chip and `showMeetingsHome(folderID:)` lose their home |

### Option B: Folder sections as the list

The Meetings page draws every folder as a collapsible section, with an Unfiled section last. Date grouping either stays inside each folder or is replaced.

| Pros | Cons |
|------|------|
| Answers the second half of the request directly: all meetings, grouped under folders | The date headers and the Today band lose their natural place |
| Folder structure is visible without leaving the page | Long libraries become many sections, and nested folders make headers ambiguous |
| Unfiled meetings become visible | Keyboard order and selection reconcile change across sections |
| | Collapse state and section order need their own rules |

### Option C: Group by Date or Folder inside Meetings (recommended)

The sidebar keeps folders as filters. The Meetings page gains a compact Date | Folder switch beside the scope chip, also offered in the scope chip and the action panel View section, and the Folder mode draws the same sections as B inside the existing list. This was revised by the UI review fixes, 2026-12-17: the switch is the primary visible control, with folder header counts, fold chevrons, Option-Command-G and recency folder order built in `e1200e8b`.

| Pros | Cons |
|------|------|
| Keeps one list, one selection and one Today band | Adds a mode that has to be explained |
| Uses the sidebar folders and counts that already exist | The sidebar filter and the group can show different scopes |
| Date stays the default, so nothing changes for a person who never opens it | Needs an obvious Unfiled section and clear path headers |
| No new destination and no duplicated navigation | The toggle has to be discoverable |
| Reuses `MeetingBrowserLogic.dayGroups` for the Date mode and the existing `MuesliListSectionHeader` | |

### Recommendation In The Raycast List Style

```text
Meeting folders
  Group by: Date                     Day headers, as today                        Current
  Group by: Folder                   Folder sections, Unfiled last                ✓ Recommended
  Open a Folders page                A separate destination                       Not recommended
  Folder sections only               Replaces the date list                       Not recommended
```

**Why C.** The folders already live in the sidebar as filters with counts (`sidebar-view.swift:568`), so a Folders page (A) would duplicate a navigation path that works. Making folder sections the only list (B) would trade away the date view that the Today band and every day header depend on (`meetings-view.swift:161-193`, `meetings-list-layout.swift:113-117`). A toggle keeps one list and one selection model, adds the folder view only when asked, and leaves the default page exactly as it is today.

**Chosen option: C.** The operator picked it on 2026-12-14 after reviewing the three mockups in `scratch/folders-mockups.html` ("I like C"). The list opens grouped by Date by default ("with date open by default"); Group by Folder is the switch, and the choice is remembered once changed.
<!-- /ANCHOR:options -->

---

<!-- ANCHOR:requirements -->
## 5. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | Three options are written with pros and cons, a recommendation in the Raycast list style, and the operator's choice recorded with its date (C, 2026-12-14). |
| REQ-002 | Each option has a visual mockup at the normal window and the narrow window, drawn from invented folders and meetings. |
| REQ-003 | The build plan for the recommended option names the files, the functions and the line anchors it will touch. |
| REQ-004 | The decision preserves the current folder model: counts, sidebar filters, scope chip, path accessory, move flow, Today band and keyboard order are all accounted for. |
| REQ-005 | The packet validates with `RESULT: PASSED` and no app code, test, doc or screenshot is changed by planning. |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-006 | The recommended option has a test plan for grouping, selection order, empty states and the toggle. |
| REQ-007 | The recommended option has a render plan for the grouped list, Unfiled, the narrow window and the toggle. |
| REQ-008 | What changes under the other two options is recorded, so a different decision does not restart research. |
| REQ-009 | The feature catalog and the playbook entry that the build will update are named. |

### P2 - Optional (defer with a documented reason)

| ID | Requirement |
|----|-------------|
| REQ-010 | A per-folder "last meeting" line or count in the group header, if the designer finds it useful. |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 6. SUCCESS CRITERIA

- **SC-001**: The three options and the recommendation are readable in one page, in the Raycast list style, and the decision table names C and its date.
- **SC-002**: Six mockups exist: A, B and C at the normal and the narrow width.
- **SC-003**: The build plan for C cites the exact files and lines for the grouping logic, the view, the row accessory, the tests and the renders.
- **SC-004**: This packet validates with `RESULT: PASSED`.
- **SC-005**: The chosen option is recorded, so the build can start without another research pass.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:nfr -->
## 7. NON-FUNCTIONAL REQUIREMENTS

### Performance
- Grouping one page of meetings is one pass over the loaded rows, with no extra database read. The row set already comes from `recentMeetings` (`muesli-controller.swift:2065`).
- Section headers draw with the existing `MuesliListSectionHeader`; no new measure pass is added to each row.

### Security
- No new data access. Folder names and meeting titles are already on the page.
- No folder name, meeting title or person is written into a tracked file. Mockups use invented names and must not copy the live library.

### Reliability
- A folder deleted while the page is open drops its section; its meetings appear under Unfiled.
- A meeting with no folder always has a home in the Unfiled section.
- The stored grouping preference falls back to Date when its value is unknown.

### Accessibility
- Section headers are announced as headings, and the group toggle announces its current value.
- Keyboard order follows the sections on screen, and the existing selection reconcile still holds.
- Folder paths are read as names, not as symbols.
<!-- /ANCHOR:nfr -->

---

<!-- ANCHOR:edge-cases -->
## 8. EDGE CASES

| Case | Expected |
|------|----------|
| No folders exist | Group by Folder is hidden or disabled, and the page reads as today. |
| A folder holds no meetings | No section, and the sidebar keeps showing its zero count. |
| Nested folders | The header shows the full path; the list stays flat, so a parent and a child read as two headers, never one nested block. |
| Two folders share a name | The header shows the path, so the two read apart. |
| A folder is named "Unfiled" | The Unfiled section is labeled "Unfiled (no folder)" or a similar unambiguous name. |
| A folder filter is active and grouping is Folder | The filter stays; each subfolder holding matches gets its own section, the browsed folder's own meetings first, and the scope chip names the folder. |
| Search is typed | The grouped list shows only matches and keeps the grouping; the Today band steps aside (`meetings-list-layout.swift:113-117`). |
| Date range filter | The grouped list honors it; empty results show the existing empty state. |
| A meeting has no start time | It keeps its date group at the end today (`meetings-view.swift:161-193`); under Folder grouping it sits in its folder with the date sort still applied. |
| A meeting is unfiled | It sits in Unfiled, last. |
| The activity feed or People is showing | Grouping does not apply; the toggle is absent. |
| A meeting opens as a document | The grouped list is replaced by the page; Back returns to the grouped list with the same selection. |
| The window is narrow | No detail pane, and the grouped rows keep their accessories readable (`meetings-list-layout.swift:51-57`). |
| 1000 or more meetings | One grouping pass; the row drawing stays lazy and no per-row dictionary is rebuilt. |
<!-- /ANCHOR:edge-cases -->

---

<!-- ANCHOR:complexity -->
## 9. COMPLEXITY ASSESSMENT

| Signal | Value |
|--------|-------|
| Files touched under C | 1 logic file, 1 view file, tests, renders and records |
| Estimated change under C | About 200 to 300 lines |
| Data or schema change | None; the grouping is a view preference |
| New dependency | None |
| Level | 2, because one pure grouping function and one view mode change the list |
| Risk | Low code risk, medium product risk: the wrong mode can add noise to a list that works today |
<!-- /ANCHOR:complexity -->

---

<!-- ANCHOR:risks -->
## 10. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | A separate Folders page (A) duplicates the sidebar | Two paths to one folder, more to learn | The recommendation keeps one navigation path |
| Risk | Folder sections as the only list (B) lose the day view | The Today band and day headers lose meaning | The recommendation keeps Date as the default |
| Risk | The toggle is hard to find | The grouping is never used | Place it in the action panel's View section and name it in the playbook |
| Risk | Long folder paths crowd a header | The list reads noisy | Header shows the path at metadata size, with the meeting count beside it |
| Risk | The sidebar and the list disagree | Two scopes at once | The scope chip names the active folder; grouped headers name the rest |
| Risk | The user wanted A after all | A build plan for C is wasted | The plan records the A and B deltas before any build starts |
| Dependency | Live folder model | The plan must match the current tree | Re-read `app-state.swift` and `sidebar-view.swift` at build start |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:context -->
## 11. CONTEXT

The only visual input is `scratch/folders-mockups.html`: six mock frames for A, B and C at
1120 x 790 and 520 x 600, rendered with headless Chrome and reviewed by the operator before
the C decision. It stays in `scratch/` because `plan.md` and `tasks.md` T004 and T005 name
that path. `context/README.md` records this and the decision the mock produced.

No screenshot of the live library is used anywhere in this packet. The mock draws invented
folders and meetings, so a later copy into a tracked document would still carry no real
library data.

<!-- /ANCHOR:context -->

---

<!-- ANCHOR:questions -->
## 12. OPEN QUESTIONS

These are the questions for the user. Questions 1 and 3 were answered on 2026-12-14, and questions 2 and 4 to 8 took the packet's recommended default under the overnight directive, 2026-12-17. Question 2 and question 8 were revised by the UI review fixes, 2026-12-17.

1. Which option is built: A, B or C? Answered: C, chosen by the operator on 2026-12-14 ("I like C"), after the three mockups in `scratch/folders-mockups.html`. The recommendation had been C.
2. Should the toggle live in the scope chip, the action panel's View section, or both? Answered: default taken under the overnight directive, 2026-12-17: both, with the action panel View section as the discoverable home, as built in `fe9c22a7`. This answer was revised by the UI review fixes, 2026-12-17: the visible control is the compact Date | Folder switch beside the scope chip, hidden when no folder exists, and the scope chip Group by section and action panel View section rows are retained, as built in `e1200e8b`.
3. What is the default grouping? Answered: Date, "with date open by default" (2026-12-14). The choice is remembered once changed.
4. Under Folder grouping, should empty folders appear as empty sections? Answered: default taken under the overnight directive, 2026-12-17: no. Empty folders show no section and the sidebar already shows the zero.
5. Should nested folders be a flat list of full paths, or indented subsections? Answered: default taken under the overnight directive, 2026-12-17: a flat list of full-path headers, because the row height stays stable and the keyboard order stays simple.
6. Should the Today band stay above the folder sections? Answered: default taken under the overnight directive, 2026-12-17: yes, unchanged.
7. Should the folder filter and the folder grouping combine, or should picking "Group by Folder" clear the filter to All meetings? Answered: default taken under the overnight directive, 2026-12-17: combine, and the scope chip clears the filter.
8. Does C actually feel like the "separate folders from the Meetings page" the user asked for, or is A wanted? Answered: default taken under the overnight directive, 2026-12-17: C answers the request, C is built and A is not built. This answer was revised by the UI review fixes, 2026-12-17: the operator answered "Build approved option C", and the full option C controls were built in `e1200e8b`.
<!-- /ANCHOR:questions -->
