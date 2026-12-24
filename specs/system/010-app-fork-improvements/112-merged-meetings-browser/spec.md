---
title: "Feature Specification: Phase 112: merged meetings browser"
description: "One meetings browser in place of the Date and Folder modes: column 1 lists All meetings, Unfiled and the folders, places open as date-grouped meeting rows, Columns is the width-driven default with List on a narrow window, one header row carries the full path, the sidebar lists no folders, and meeting rows link their people to a hover person card with Open in People, Meetings with the person and Rename speaker."
trigger_phrases:
  - "merged meetings browser"
  - "meetings columns default"
  - "path bar header"
  - "avatar stack"
  - "person card"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 112: merged meetings browser

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1, operator request approved as a design on 2026-12-18 |
| **Status** | Done: closed on 2026-12-18, landed on the integration branch at `5e1fcf6d` after the rebase on `rb112`, built, gated twice and re-rendered, manual and VoiceOver checks in the running app deferred to the operator |
| **Created** | 2026-12-18 |
| **Branch** | `q112` from `40697b68`, `o112` from `62d2c0eb`, replayed onto the integration head `2a15bfa9` on branch `rb112` |
| **Parent** | `specs/system/010-app-fork-improvements` |
| **Design** | `mockups/` (three approved artboards and `DESIGN-NOTES.md`) and the 107 component library reference |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### User Request

The operator asked, verbatim:

> "When you are at root folder level so in the thing with meeting items, those items can be list format like in date view"

> "Make column view the default Unless viewport width is tight, than go for list"

> "move [the path bar] To the top ... its now double, you have footer and header with pagination but just header with full path is good"

> "cant we merge date and folder view somehow ... Like columns style?" (chose: Recent plus folders as columns)

> "for users it would be nice if its linked to people, so you can hover over a people item like a clickup assignee and get directed to people page or something ... or other better ux"

The design was approved on 2026-12-18 ("design approved", "develop", "take best or latest").

### Problem Statement

The Meetings page had two modes behind a Date and Folder switch: a day-grouped list with the Today band, and a Finder-style folder browser that opened in Icons and drew meetings inside folders as page thumbnails. The browser had a location row at the top and a second path bar at the foot. The sidebar repeated the folder tree under Meetings. A meeting's people were only a comma list in the preview pane, with no way to reach the person.

### Purpose

One browser shows every place. Column 1 always lists All meetings, Unfiled and the top-level folders. All meetings and Unfiled open as day-grouped meeting rows with a folder chip, and a folder opens its subfolders then its meetings in week and month groups. Columns is the default while two 220 point columns fit at the current zoom and List below that, re-resolved on resize and zoom, while a picked view and Use as defaults still win. One 40 point header row carries back, forward, the full path with Menu panel parts, the meta figure and the view switch. The sidebar keeps one Meetings row. Meeting rows show an avatar stack and the preview shows person chips, and a hover opens a shared person card with Open in People, Meetings with the person and Rename speaker.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

```text
# At the o109 head 40697b68
$ git show 40697b68:app/native/sources/native-app/meetings-list-layout.swift | rg -n 'enum MeetingsGrouping|var view: FolderBrowserViewMode = '
921:enum MeetingsGrouping: String, CaseIterable, Hashable, Sendable {
1495:    var view: FolderBrowserViewMode = .icons

# At the q112 head
$ rg -n 'enum MeetingsGrouping|static func defaultView|get \{ pickedView' app/native/sources/native-app/meetings-list-layout.swift
1318:        get { pickedView ?? .columns }
2061:    static func defaultView(width: CGFloat, zoom: CGFloat) -> FolderBrowserViewMode {
```

Before the change the page had a grouping switch and the browser defaulted to Icons. After it the grouping is gone and a place with no pick follows the width.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope

- Remove `MeetingsGrouping`, the Date and Folder switch, its Group by footer hint and Option-Command-G, and the Date list view.
- Column 1 with All meetings, Unfiled, the Folders header and the top-level folders in every Columns view, with day groups for All meetings and Unfiled and week and month groups inside a folder.
- Meetings as 44 point rows in every view, never tiles, with compact rows in a column that is not the last.
- `FolderBrowserLogic.defaultView(width:zoom:)`, the picked view in `FolderBrowserSettings`, and a one-time migration of `meetings.folderBrowser.v1` that drops stored views and the grouping preference.
- One header row (`TranscriberPathBar`) and no foot path bar or location row.
- The sidebar's Meetings row without folder sub-rows. Folder create, rename, delete, reorder and drop move into column 1.
- `TranscriberAvatarStack`, `TranscriberPersonTrigger` and `TranscriberPersonCard` with the person filter chip, Open in People and Rename speaker through the existing people model and rename path.
- Design-system entries and manifest rows for Columns browser, Path bar, Avatar stack and Person card, docs, tests and renders.

### Out of Scope

- The app-wide conversion of untouched native dropdowns (094 Step B).
- Changes to the People page beyond landing on a linked person.
- Installing or pushing anything.

### Files Changed

| File | Change |
|------|--------|
| `app/native/sources/native-app/meetings-view.swift` | The merged browser page, column 1, date-grouped rows, person links, the filter chip, the figures line kept |
| `app/native/sources/native-app/meetings-list-layout.swift` | Grouping removed, All meetings place, default view, migration, sections, library summary, person key |
| `app/native/sources/native-app/meetings-folder-browser.swift` | `TranscriberPathBar` header, columns, thumbnails, location row and foot path bar removed |
| `app/native/sources/native-app/person-card.swift` | New: metrics, avatar stack, person trigger and card |
| `app/native/sources/native-app/sidebar-view.swift` | Folder tree removed from the sidebar |
| `app/native/sources/native-app/list-components.swift`, `menu-panel.swift` | Row avatar slot and a Menu panel header slot |
| `app/native/sources/transcriber-core/speaker-identity-store.swift`, `controller.swift`, `app-state.swift` | Browser participants with person ids, People destination |
| `app/native/sources/native-app/people-view.swift`, `people-view-model.swift` | Land on a linked person and start the rename |
| `app/native/sources/native-app/shortcuts-table-layout.swift` | Show person card row |
| `app/native/tests/transcriber-tests/*` | `MergedMeetingsBrowserTests`, grouping tests retired, renders |
| `scripts/fork.sh` | `MergedMeetingsBrowserTests` in `TEST_FILTERS` in place of `MeetingsListLayoutTests` |
| `app/design-system/*`, `app/feature-catalog/*`, `app/manual-testing-playbook/*`, `app/changelog/v0.1.1.0.md`, `app/changelog/README.md`, `app/ARCHITECTURE.md` | Docs, including the calendar and detection playbooks that pointed at the Today band |
| `app/assets/screenshots/*` | Re-taken renders |
| `app/fork/markers.json`, `app/fork/README.md` | The layout pilot's build marker moves to its Command-J action, Ask about meetings, since the Today band's empty line is no longer drawn |
| `README.md`, `app/native/sources/native-app/README.md` | The meetings browser section, alt texts and the person card file row |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

| ID | Requirement | Priority |
|----|-------------|----------|
| R1 | No grouping switch, key or hint remains, and column 1 always lists All meetings, Unfiled and the top-level folders | P0 |
| R2 | All meetings and Unfiled show day groups with a folder chip, a folder shows subfolders then week and month groups, and meetings are rows in every view | P0 |
| R3 | A place with no picked view shows Columns when two 220 point columns fit at the zoom and List otherwise, re-resolved on resize and zoom, and a pick or Use as defaults wins | P0 |
| R4 | The stored views are dropped once and the sorts and icon sizes kept, and the grouping preference is removed | P0 |
| R5 | One 40 point header row holds back, forward, the full path with Menu panel parts, the meta figure, the slider in icon view and the view switch, and nothing else sits at the foot | P0 |
| R6 | The sidebar's Meetings row lists no folders and the rest of the sidebar and rail are unchanged | P0 |
| R7 | Rows show up to three avatars and +N, the preview shows chips, a hover opens the person card, a click opens People, the key opens the card, and the card's three actions work | P0 |
| R8 | No new native dropdown, menu or context menu, and tokens only | P0 |
| R9 | Design-system entries name their library references, docs and renders align, and two gates pass at or above 2928 tests | P0 |

> **Note 2026-12-20:** R6 was reversed by operator decision in packet 117-operator-navigation-and-pages. The operator chose "Restore full tree (Recommended)" after testing the installed app, so the sidebar lists the nested, collapsible meeting folder tree under the Meetings row again while the browser's column 1 keeps its folders.

<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- The named tests pass inside two gate runs with zero failures.
- The done-check passes every automated leg, and its only FAILs are Manual and VoiceOver rows.
- The renders match the three artboards in structure.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS AND DEPENDENCIES

| Risk | Mitigation |
|------|------------|
| Removing the Date list drops the Today band cards and their controls | Stop, capture mode and join stay as row actions, the Up next line's menu and Command-T, recorded as a default pending the operator |
| Removing the list drops the figures line with the Privacy switch | The figures line stays under the search row |
| The migration could reset sorts | A test decodes a legacy store and checks sort and icon size survive |
| A hover card could fire while crossing rows | A 500 ms delay and no card while another panel is open |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:design -->
## 7. DESIGN

The artboards in `mockups/project/` are the visual source of truth, with the brief winning where they disagree. Component anatomy follows Untitled UI breadcrumbs, avatar groups and sidebar navigation rows, shadcn/ui and Radix HoverCard, and React Aria GridList, Breadcrumbs and Popover, named in the design-system README entries.
<!-- /ANCHOR:design -->

---

<!-- ANCHOR:questions -->
## 8. OPEN QUESTIONS AND DEFAULTS

Defaults taken pending the operator, also listed in `implementation-summary.md`:

1. The person card key is Control-Command-P.
2. Icons view draws meetings as rows inside folders, and tiles only for folders.
3. The person filter chip sits beside the search field, before the sort chip.
4. The Today band's cards give way to the Up next line, with live, processing and failed meetings as status rows.
   - 2026-12-22: the operator decided against this default. The Today band stands above All meetings and the Meetings root again, and the Up next line only takes its place while the band is folded. Packet `120-meeting-page-and-notes` holds the work as REQ-013 to REQ-015.
5. The hover delay is 500 ms.
<!-- /ANCHOR:questions -->
