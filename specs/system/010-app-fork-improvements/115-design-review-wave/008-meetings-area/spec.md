---
title: "Feature Specification: Phase 008: meetings area"
description: "Build the approved meetings-area boards from audit-browse: browser column widths and nested columns, the compact rail, readable meeting rows, person card focus, folder views and menus, Today and capture ownership, meeting search matches on the one shared highlight, empty library, activity and Privacy, the global search route to child 005, the floating Ask panel shell, design-system updates, renders, two gates and done-check."
trigger_phrases:
  - "meetings area design"
  - "meetings area audit"
  - "browser column widths"
  - "nested workshops columns"
  - "compact meetings rail"
  - "meeting search matches"
  - "today capture ownership"
  - "meetings activity privacy"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 008: meetings area

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1, all six audit-browse boards and their 42 findings approved to build on 2026-12-19 |
| **Status** | Done: closed on 2026-12-19 in the design lane with review round 2 fixed at commit 3a936d7444029f8881241ccfe4f87bada1792a6a, build passed, two gates passed with 3284 tests in 300 suites, manual checks in the running app deferred to the operator |
| **Created** | 2026-12-19 |
| **Branch** | `design-008` planning clone from `bb70798c`. Build lane forks from the 011 foundation commit and reads the 005, 007 and 009 contracts through the integrator |
| **Parent Spec** | `../spec.md` |
| **Parent Packet** | `system/010-app-fork-improvements/115-design-review-wave` |
| **Phase** | 8 of 12 by number. Build order is 011 first, landed as a tested foundation commit, then 001 to 010 built in parallel from that commit, with one integrator for shared files (controllers, render routing, manifest, exports, indexes) |
| **Predecessor** | `../007-sidebar-empty-and-experimental/spec.md` by number. Build dependency is `../011-component-library-and-search-highlight/spec.md` (foundation commit), with the `../005-sheets-and-global-search/spec.md`, `../007-sidebar-empty-and-experimental/spec.md` and `../009-chat-window/spec.md` contracts read through the integrator |
| **Successor** | `../009-chat-window/spec.md` |
| **Source** | `builds/audit-browse` with `AUDIT.md`, `DESIGN-NOTES.md`, six boards in `png/` and `project/*.dc.html`, relative to the muesli-recovery root |
| **Handoff Criteria** | Every P0 requirement is met, all acceptance rows are Met or deferred to the operator, common actions stay visible and clickable, the six 008 board rows in `../board-ledger.json` are complete and set equal to the six approved boards, the six approved boards are re-rendered at their approved sizes with a recorded side-by-side check, build and two full gates pass at or above the build-start baseline, `scripts/done-check.sh` passes every automated leg, the Mistral review of component architecture, code style and comments is recorded, and strict validation prints `RESULT: PASSED` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement

The approved meetings-area review covers six boards and 42 findings. The Boards draw the merged browser at 1440 by 900, nested columns at 1440 by 900, the compact rail at 740 by 900, Today with the actions panel, meeting search with match ranges and the global search panel over the underlying draft. The audit found the live surfaces still differ from them. The browser takes an even share of the page between a 220 point column minimum and a 330 point cap, so the active meeting column ends early while the page has room. Rows spend width on folder badges and faces before the title. The preview files an unfiled meeting under `None` rather than `Unfiled`. Meeting search counts matches without marking them. The legacy tabbed search results view still ships as `SearchResultsView` from the dashboard. The activity, folder, Today, empty library and Privacy surfaces carry the remaining High, Medium and Low findings in `builds/audit-browse/AUDIT.md`.

Search matches in the area also sit on private tint plumbing. The parent ledger assigns `meetings-view.swift`, `meetings-list-layout.swift` and `activity-feed-view.swift` to this child, while child 011 defines the one shared search highlight component, theme token, match count style and test. Child 005 owns the global search panel internals and the legacy `search-results-view.swift` snippet, child 009 owns the shared chat answer tint and chat window, child 007 owns the sidebar shell and child 001 owns the meeting page transcript search.

### Purpose

Build every approved meetings-area board and every High, Medium and Low finding as requirements, adopt the 011 shared search highlight and match count style in the meetings and activity surfaces, use and extend the design system, re-render the screens against the approved boards, and close on two green gates, the done-check and strict validation.
<!-- /ANCHOR:problem -->

---

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

```text
# At the planning head bb70798c, run from the repository root
$ rg -n 'static let column:|static let preview:|static let compactPreview:|static let header:|static let place:|static let meeting:|static let next:|static let avatar:|static let avatarLimit' app/muesli-native/sources/muesli-native-app/muesli-person-card.swift
16:    static let column: CGFloat = 220
17:    static let preview: CGFloat = 344
18:    static let compactPreview: CGFloat = 284
19:    static let header: CGFloat = 40
20:    static let place: CGFloat = 36
21:    static let meeting: CGFloat = 44
22:    static let next: CGFloat = 56
23:    static let avatar: CGFloat = 24
28:    static let avatarLimit = 3

$ rg -n 'static let detailPaneWidth|static func columnWidth|maximum: rem\(MeetingsListLogic.detailPaneWidth\)' app/muesli-native/sources/muesli-native-app/meetings-list-layout.swift app/muesli-native/sources/muesli-native-app/meetings-folder-browser.swift
app/muesli-native/sources/muesli-native-app/meetings-folder-browser.swift:715:                                                         maximum: rem(MeetingsListLogic.detailPaneWidth))
app/muesli-native/sources/muesli-native-app/meetings-list-layout.swift:145:    static let detailPaneWidth: CGFloat = 330
app/muesli-native/sources/muesli-native-app/meetings-list-layout.swift:1879:    static func columnWidth(available: CGFloat, count: Int, minimum: CGFloat, maximum: CGFloat) -> CGFloat {

$ rg -n 'SearchResultsView|private func snippetText' app/muesli-native/sources/muesli-native-app/dashboard-root-view.swift app/muesli-native/sources/muesli-native-app/search-results-view.swift
app/muesli-native/sources/muesli-native-app/search-results-view.swift:13:struct SearchResultsView: View {
app/muesli-native/sources/muesli-native-app/search-results-view.swift:295:private func snippetText(from text: String, highlighting query: String) -> Text {
app/muesli-native/sources/muesli-native-app/dashboard-root-view.swift:689:            SearchResultsView(appState: appState, controller: controller)

$ rg -n 'field\("Folder"|MuesliMatchCount|searchMatchCounts' app/muesli-native/sources/muesli-native-app/meetings-list-layout.swift app/muesli-native/sources/muesli-native-app/meetings-view.swift app/muesli-native/sources/muesli-native-app/activity-feed-view.swift app/muesli-native/sources/muesli-native-app/activity-list-layout.swift
app/muesli-native/sources/muesli-native-app/activity-list-layout.swift:99:        let count = MuesliMatchCount.accessory(matchCount)
app/muesli-native/sources/muesli-native-app/activity-feed-view.swift:203:            searchMatchCounts = page.matchCounts.filter { id, _ in searchRows.contains { $0.id == id } }
app/muesli-native/sources/muesli-native-app/activity-feed-view.swift:216:                        count: MuesliMatchCount.total(visibleMatchCounts.values),
app/muesli-native/sources/muesli-native-app/meetings-view.swift:372:    @State private var matchCounts: [Int64: Int] = [:]
app/muesli-native/sources/muesli-native-app/meetings-view.swift:649:                        count: MuesliMatchCount.total(matchCounts.values),
app/muesli-native/sources/muesli-native-app/meetings-view.swift:683:            matchCounts = [:]
app/muesli-native/sources/muesli-native-app/meetings-view.swift:691:            matchCounts = MeetingsListLogic.matchCounts(summaries)
app/muesli-native/sources/muesli-native-app/meetings-view.swift:695:            matchCounts = [:]
app/muesli-native/sources/muesli-native-app/meetings-view.swift:2599:                                                   matchCount: matchCounts[meeting.id], now: context.now)
app/muesli-native/sources/muesli-native-app/meetings-list-layout.swift:179:        if let count = MuesliMatchCount.accessory(matchCount) { accessories.append(count) }
app/muesli-native/sources/muesli-native-app/meetings-list-layout.swift:218:    static func matchCounts(_ summaries: [String: GlobalSearchMatchSummary]) -> [Int64: Int] {
app/muesli-native/sources/muesli-native-app/meetings-list-layout.swift:649:                field("Folder", meeting.folderID.flatMap { MeetingsListLogic.folderPath($0, folders: folders) } ?? "None")
```

The planning head has the 220 point column minimum, the 330 point ceiling and the legacy `SearchResultsView` route. The 344 point preview, 44 point meeting row, 40 point header and three-face limit are already in the metrics. This child changes the column allocation, rows, search highlight adoption, menus, Today and Privacy surfaces, and the route.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope

- The six approved boards from `builds/audit-browse`: Browser at 1440 by 900, Nested at 1440 by 900, Rail at 740 by 900, Today at 1440 by 900, Matches at 1440 by 900 and Search at 1440 by 900, with their exact sizes, copy and structure.
- Every High, Medium and Low finding in `builds/audit-browse/AUDIT.md`, 10 High, 21 Medium and 11 Low, as requirements in this spec whether mocked or not.
- Browser column widths and nested columns: a 268 point places column on one level, 220 point ancestors capped first, the active column takes the remainder, the preview stays 344 points, and the compact rail is 68 points.
- Meeting rows: 44 points high, title first, folder or match count on the secondary line, status labels kept, avatar stack collapses to a count before text shortens, 28 point section headers, 40 point path header and 38 point action bar.
- Root focus, opened place, path bar naming, Return labels, preview facts, preview notes and code overflow, copy and people focus labels, person card focus ring and focus return, folder tile and list rules, path and sort menus, folder action panel hierarchy.
- Today and capture ownership, Up next card time range and Join only explanation, capture mode menu trigger, finished rows, note-only preview, Today date labels, persistent recording dot, activity figures and Activity type submenu, Privacy explanation and announcement.
- Empty library layout with both entry points and New meeting prioritized with the Command-N key cap.
- Compact rail and overlay behavior in the meetings area, and the floating Ask panel shell findings C1 to C4. The shared chat answer tint belongs to 009, and the chat window belongs to 009.
- Adoption of the 011 shared search highlight component, theme token and match count style in the 008 call sites, deleting private tinting in this child's surfaces.
- The meetings-area route to the 005 global search panel over the preserved draft, with the legacy `SearchResultsView` route no longer reached from Meetings. Child 005 owns the panel internals, results, actions, excerpts, sort and counts, and the legacy `search-results-view.swift` snippet retirement.
- Design-system entries, component pages, tokens if any, README, HTML catalogue, `DESIGN.md` sections this child touches, feature catalog, manual testing playbook, changelog, architecture docs, tests, re-rendered screens and side-by-side checks.
- The Level 2 packet records and `scripts/done-check.sh`.

### Out of Scope

- The 011 shared search highlight component, theme token, match count style and their tests, the chart roles, chart tokens and the creation of `app/design-system/DESIGN.md`. Child 011 lands those first.
- The 005 global search panel internals, result grouping, excerpts, sort, counts and the legacy `search-results-view.swift` removal. Child 008 owns only the meetings-area route and shell placement.
- The 009 chat window, model picker, history search, streaming Stop and Escape, markdown links, skills surfaces and the shared chat answer tint even where the floating Ask panel draws it.
- The 007 sidebar shell beyond the meetings-area compact rail and overlay behavior. Shared sidebar files follow the 007 landed contract.
- The 001 meeting page, transcript find bar and shared `MeetingNotesView` behavior outside the preview pane contract.
- Any database schema change, live library write, installed app drive, cloud or sync flow, parent map edit or sibling child folder edit.
- A new chart. No audit-browse board carries a chart, so the bklit chart reference is read and not applied in this child.

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `specs/system/010-app-fork-improvements/115-design-review-wave/008-meetings-area/spec.md` | Create | This specification |
| `specs/system/010-app-fork-improvements/115-design-review-wave/008-meetings-area/plan.md` | Create | Implementation plan |
| `specs/system/010-app-fork-improvements/115-design-review-wave/008-meetings-area/tasks.md` | Create | Ordered tasks and verification checklist |
| `specs/system/010-app-fork-improvements/115-design-review-wave/008-meetings-area/acceptance-criteria.md` | Create | Closure gate rows |
| `specs/system/010-app-fork-improvements/115-design-review-wave/008-meetings-area/checklist.md` | Create | Working checklist |
| `specs/system/010-app-fork-improvements/115-design-review-wave/008-meetings-area/description.json` | Create | Packet identity and keywords |
| `specs/system/010-app-fork-improvements/115-design-review-wave/008-meetings-area/graph-metadata.json` | Create | Packet graph metadata |
| `specs/system/010-app-fork-improvements/115-design-review-wave/008-meetings-area/scripts/done-check.sh` | Create | Item completion check modelled on 112 |
| `specs/system/010-app-fork-improvements/115-design-review-wave/008-meetings-area/scripts/check_set.py` | Create | Screenshot set check modelled on 112 |
| `specs/system/010-app-fork-improvements/115-design-review-wave/008-meetings-area/implementation-summary.md` | Create at build close | What changed, proof, operator rows |
| `specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json` | Modify | Add the six 008 board rows for Browser, Nested, Rail, Today, Matches and Search with source and render hashes, viewports, render paths, bound code SHA, Pass decisions and requirement ids, preserving the other children's rows |
| `app/muesli-native/sources/muesli-native-app/meetings-view.swift` | Modify | Browser page, rows, root focus, preview, empty library, search route and Today surfaces |
| `app/muesli-native/sources/muesli-native-app/meetings-list-layout.swift` | Modify | Column width logic, accessories, match counts, preview facts, menu helpers and Today truth |
| `app/muesli-native/sources/muesli-native-app/meetings-folder-browser.swift` | Modify | Columns root, path bar, Up next card and folder summaries |
| `app/muesli-native/sources/muesli-native-app/muesli-person-card.swift` | Modify | Browser metrics, avatar stack collapse and person card focus |
| `app/muesli-native/sources/muesli-native-app/activity-feed-view.swift` | Modify | Activity search highlight adoption, figures and Privacy control |
| `app/muesli-native/sources/muesli-native-app/activity-list-layout.swift` | Modify | Activity rows, match counts, scope menu and stats model |
| `app/muesli-native/sources/muesli-native-app/activity-list-components.swift` | Modify | Shared stats and Privacy control parts |
| `app/muesli-native/sources/muesli-native-app/dashboard-root-view.swift` | Modify | Global search route, floating Ask panel host placement and sidebar shell use |
| `app/muesli-native/sources/muesli-native-app/chat-popover-chrome.swift` | Modify | Floating Ask panel shell header, source controls and composer fit |
| `app/muesli-native/sources/muesli-native-app/chat-popover-metrics.swift` | Modify | Ask shell width, zoom-adjusted preview eligibility and min width rules |
| `app/muesli-native/sources/muesli-native-app/meeting-chat-view.swift` | Modify | Ask shell header source and actions only. Answer content stays with 009 |
| `app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-list-row.swift` | Modify | Title-first stacked row variant, highlight slots and count collapse |
| `app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-search-bar.swift` | Modify | Shared count and highlight usage after 011 lands |
| `app/muesli-native/sources/muesli-native-app/muesli-sort-chip.swift` | Modify | Compact sort announcement with field and order together |
| `app/muesli-native/sources/muesli-native-app/design-system/organisms/muesli-action-panel.swift` | Modify | Whole-group scroll, filtered context, chosen focus and disabled explanation |
| `app/muesli-native/sources/muesli-native-app/design-system/organisms/muesli-card.swift` | Modify | Up next card content rules |
| `app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-empty-state.swift` | Modify | Empty library layout support |
| `app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-stats-line.swift` | Create | Shared stats line, Privacy control and Privacy note |
| `app/design-system/tokens/tokens.json` | Modify | Regenerated only if a theme role changes |
| `app/muesli-native/sources/muesli-native-app/design-system/tokens/muesli-theme.swift` | Modify | Theme roles only if the build needs a new role |
| `app/design-system/components.json` | Modify | Updated component entries and the Stats line entry |
| `app/design-system/components/*.md` | Modify/Create | Component page per changed component and the new Stats line page |
| `app/design-system/README.md` | Modify | Five-heading entries and usage rules for changed components |
| `app/design-system/muesli-design-system.html` | Modify | Specimens and anchors for changed components |
| `app/design-system/DESIGN.md` | Modify | Sections 008 touches, created by 011 |
| `app/feature-catalog/meetings-library/*.md`, `app/feature-catalog/search-and-insights/*.md` as touched | Modify | Feature catalog rows and anchor re-points |
| `app/manual-testing-playbook/meetings-library/*.md`, `app/manual-testing-playbook/search-and-insights/*.md` as touched | Modify | Manual scenarios for changed behavior |
| `app/changelog/v0.1.1.0.md`, `app/changelog/README.md` | Modify | Pending changelog bullet and index |
| `app/ARCHITECTURE.md` | Modify | Meetings area and shared stats line notes if behavior changes |
| `app/muesli-native/tests/muesli-tests/meetings-area-design-tests.swift` | Create | Meetings area design suite |
| `app/muesli-native/tests/muesli-tests/meetings-folder-browser-tests.swift` | Modify | Updated column, row, focus and Today tests |
| `app/muesli-native/tests/muesli-tests/activity-list-layout-tests.swift` | Modify | Activity figures, scope and Privacy tests |
| `app/muesli-native/tests/muesli-tests/design-system-manifest-tests.swift`, `design-system-components-tests.swift`, `design-system-convention-tests.swift` | Modify | Manifest, component and convention coverage |
| `app/muesli-native/tests/muesli-tests/screenshot-reference-render-tests.swift` | Modify | Six approved-size board renders and updated states |
| `scripts/fork.sh` | Modify | `MeetingsAreaDesignTests` in `TEST_FILTERS` |
| `app/assets/screenshots/` | Modify | Re-taken renders, indexes and contact sheet |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

### Source coverage

| Source | Count | Requirement IDs |
|--------|-------|-----------------|
| Approved boards | 6 | REQ-001 to REQ-006 |
| High findings | 10 | REQ-007, REQ-008, REQ-012, REQ-013, REQ-017, REQ-018, REQ-022, REQ-023, REQ-034, REQ-045 |
| Medium findings | 21 | REQ-010, REQ-011, REQ-014, REQ-016, REQ-020, REQ-021, REQ-025, REQ-027, REQ-028, REQ-030, REQ-031, REQ-032, REQ-035, REQ-037, REQ-038, REQ-040, REQ-041, REQ-042, REQ-044, REQ-046, REQ-048 |
| Low findings | 11 | REQ-009, REQ-015, REQ-019, REQ-024, REQ-026, REQ-029, REQ-033, REQ-036, REQ-039, REQ-043, REQ-047 |
| Cross-cutting and delivery | 17 | REQ-049 to REQ-065 |
| **Total** | **65** | |

### 4.1 Approved board requirements

Each board is the approved visual source for its surface. The `.dc.html` files in `builds/audit-browse/project/` carry the exact sizes, copy and structure. The PNG in `png/` is the rendered evidence.

| ID | Source board | Requirement | Priority |
|----|--------------|-------------|----------|
| REQ-001 | Board 1 Browser, 1440 by 900, `png/Browser.png`, `project/Browser.dc.html` | Build the All meetings browser at 1440 by 900: 196 point sidebar, 40 point path bar, 48 point search row with `Search meetings and folders…`, sort chip `Last meeting ↓` and scope chip `All meetings`, 38 point figures line with the figures and Privacy, 268 point places column with All meetings, Unfiled and the Folders header plus folders with last-meeting hints and counts, a 632 point meeting column beside the 344 point preview and a 38 point action bar with `All meetings`, Move Command-Shift-M, Open meeting Return, Ask Command-J and Actions Command-K. Meeting rows are 44 points with title first, folder below, status labels, the avatar stack and time and length. The Up next card shows `Up next · 12:08 to 12:38`, Capture mode, the event title, Join only Command-T and the recording explanation. The preview shows title, status, Date, People, Folder, Agenda and bullets. | P0 |
| REQ-002 | Board 2 Nested, 1440 by 900, `png/Nested.png`, `project/Nested.dc.html` | Build the nested Workshops browser at 1440 by 900: root places column capped at 220 points, each ancestor column capped at 220 points, the active level takes the remaining 460 points beside the 344 point preview, the path bar keeps both folders through Client projects and Workshops and the meta reads `10 meetings · 5h 26m`. The ancestor columns keep folder rows and direct meeting dates such as Tue 7 and Mon 6 and keep week grouping headings. The active level shows This week, Last week, September and August groups with 44 point meeting rows. The preview uses the pane header and shows Completed, the date with duration, people chips with full names and the person card, the folder path, Notes, Summary and checkboxes for action items. Recalculate widths as the path changes and preserve each level's selection. | P0 |
| REQ-003 | Board 3 Rail, 740 by 900, `png/Rail.png`, `project/Rail.dc.html` | Build the narrow library at 740 by 900: 68 point icon rail, 672 point content with one meeting list and no places column or preview, shortened path bar `Meetings` to `All meetings` with meta `37 meetings · 20h 29m` and the view switch, search row with placeholder, sort and scope controls, 38 point figures line with Privacy, day groups, 44 point rows with folder subtitle, avatar stack, time and length, and the action bar with All meetings and the four commands. At 740 points hide the preview, keep List selected as the window shrinks and never automatically restore Columns when the preview drops out. Drop the duration total first and the footer scope next while keeping command labels and key caps. Test 600 points and enlarged text. | P0 |
| REQ-004 | Board 4 Today and Actions, 1440 by 900, `png/Today.png`, `project/Today.dc.html` | Build Today and Actions at 1440 by 900 on the Board 1 browser shell: an Up next card with the full time range above the event title, Capture mode trigger, a readable title, Join only Command-T and a sentence naming the active recording and why joining does not transcribe. The selected meeting that owns the local recording enables Pause recording and Stop recording. Otherwise a MuesliNotice names the active meeting and offers a way back. The actions panel is 330 points wide at the bottom trailing edge, 44 points above the bottom, with `Search actions…` and Escape, a persistent meeting name header while filtering, Open notes on Return, Copy notes Command-Shift-C, Recording on this Mac with Pause recording and Stop recording Command-period, Organize with Rename, Move to folder and Edit people, and Manage with coral Stop and discard that needs separate confirmation. Whole groups scroll into view and the search stays. | P0 |
| REQ-005 | Board 5 Matches, 1440 by 900, `png/Matches.png`, `project/Matches.dc.html` | Build meeting search at 1440 by 900: path bar through Unfiled to the selected meeting, meta `2 meetings · 45m`, search field holding `launch` with clear and `3 matches`, sort and scope chips, and day groups. The selected row reads the full title with `launch` highlighted, folder and `2 matches` on the secondary line, Recording and 11:03. The second row reads the full title with the match highlighted, `Unfiled · 1 match`, avatars, time and length. The preview title and the Agenda heading and items highlight matching text with the one shared highlight, case and diacritic rules come from 011, and repeated text is not counted twice. Keep the meeting total and occurrence total separate, keep query focus while arrows move selection, and use MuesliSearchBar, MuesliListRow and the preview pane header. | P0 |
| REQ-006 | Board 6 Search, 1440 by 900, `png/Search.png`, `project/Search.dc.html` | Build the global search shell and route from the meetings area at 1440 by 900: an 840 point wide panel 152 points from the top and 300 from the left over the mounted draft, 48 point query row with `Quillet`, clear and `All kinds`, grouped `Meetings · 6` and `Dictations · 1` rows of 44 points with icon, highlighted title, excerpt, trailing date and selection, and a 38 point footer with `7 results`, `Open meeting` Return, `Actions` Command-K and `Close` Escape. Arrows select, Return opens, Command-K opens filters in MuesliActionPanel and Escape restores focus to the draft. The panel internals, grouping, excerpts, sort, counts and legacy snippet belong to child 005. This child owns the meetings-area entry, the shell placement and the draft preservation. | P0 |

### 4.2 Audit finding requirements

Every finding in `builds/audit-browse/AUDIT.md` becomes a requirement. The render named in the finding is the evidence.

| ID | Source | Severity | Requirement | Priority |
|----|--------|----------|-------------|----------|
| REQ-007 | A1, 01u-browser-all.png | High | Keep the places column bounded at 268 points and give the active meeting column the remaining width, removing the 330 point column cap that wasted about 256 points. Reserve the title's width before admitting extra faces or accessories so the 10:48 and 10:23 rows keep readable titles and the duration. | P0 |
| REQ-008 | A2, 01v-browser-nested.png | High | Allocate a 220 point cap to every ancestor column first, then give the active level the remainder. Keep dates on ancestor meeting rows, show folder rows there, expand the active level, preserve week grouping and keep the path through Workshops. Repeated rows must not receive less width than a parent with only four direct meetings. | P0 |
| REQ-009 | A3, 01w-browser-rail.png | Low | In the compact rail, make the compact sort arrows announce the field and order together on focus and hover, for example `Sort: Last meeting, descending`, so the field name is never lost. Keep the rail, List default and single-file people chips that work well. | P1 |
| REQ-010 | A4, 01x-browser-person.png | Medium | Keep the shared-folder counts and three person card actions. Ring the source avatar visibly on keyboard focus, let focus enter the card and its actions, and restore focus to that same source face on Escape. Make the active avatar obvious where the card overlays adjacent faces and the preview. | P1 |
| REQ-011 | A5, 01y-browser-columns-root.png | Medium | Distinguish root focus from an opened place: All meetings focused at the root must not look like an opened selected place beside a blank next column, and the library facts stay in the preview. Label Return `Open All meetings` until rows appear in the next column. | P1 |
| REQ-012 | B1, 01-meetings-list.png | High | Keep labeled status and day headers. Put the title on the first line and reserve its room before secondary metadata. Move the folder to the subtitle line or shed it before the title shrinks, so a nine-item library keeps the live selection and processing meeting titles readable instead of cutting them to `Halvik la…` and `Van…`. | P0 |
| REQ-013 | B2, 01b-meetings-action-panel.png | High | Verify recording ownership against the active session before enabling Stop recording and Pause recording. When the selected meeting is not the owner, explain why the controls are unavailable with the active meeting named and a way back, using MuesliNotice or an action detail. Never slice a group heading at the lower edge: scroll whole groups into view. Preserve search and every item-specific command. | P0 |
| REQ-014 | B3, 01d-meetings-narrow.png | Medium | At 860 points keep List and the preview while reducing participant faces to a count first instead of cutting titles such as the planning row. The preview must not take a third of the window if it costs the title's words. | P1 |
| REQ-015 | B4, 01e-meetings-pane-long-notes.png | Low | Keep the pinned facts, quote rule and checked state. Give the folded `+6` people count and the copy glyph focus and accessibility labels that name the hidden people and exactly what will be copied. | P1 |
| REQ-016 | B5, 01g-meetings-pane-markdown.png | Medium | Keep nested list spacing and monospaced code. Give a wide markdown table intrinsic width with a visible horizontal scroll affordance and keyboard access, and give the code block's horizontal overflow its own visible affordance and keyboard access, so no cell or code line fades off the right edge. | P1 |
| REQ-017 | B6, 01f-meetings-search-counts.png | High | Keep both totals, the meeting or scope total separate from the occurrence total. Tint every occurrence in the meeting title, subtitle and preview title or Agenda with the one 011 shared highlight so the selected title and Agenda identify their hits. Put per-item counts on a secondary line and keep the title full width. Preserve query focus while arrows move selection and never count the preview twice. | P0 |
| REQ-018 | B7, 01s-sidebar-compact-rail-600.png | High | Keep the 68 point rail. When the preview drops out, do not automatically restore Columns at a smaller window width. Shorten the path bar, meta and footer scope, dropping the duration total first and the footer scope next, before losing command labels or key caps. Keep meeting titles readable so the first three do not disappear and All meetings does not clip. | P0 |
| REQ-019 | B8, 01t-sidebar-compact-overlay-600.png | Low | Keep the scrim and stable underlying width. Verify Escape returns focus to the rail toggle, the toggle stays reachable, and keyboard or pointer traversal cannot activate dimmed commands behind the overlay. | P1 |
| REQ-020 | C1, 01c-meetings-chat-panel.png | Medium | Keep the floating Ask panel frame compact and clear of the command bar. Do not say `Your meetings` while one meeting is selected. Show `Choose meetings` for an unscoped draft and a removable chip for an explicit source. | P1 |
| REQ-021 | C2, 01c-meetings-chat-panel-expanded.png | Medium | Keep the full composer chip, question pill and plain answer. Keep the source visible in the 44 point header without title and source both truncating beside six controls, move infrequent configuration into Actions, and restore the draft on collapse. | P1 |
| REQ-022 | C3, 01c-meetings-chat-panel-min.png | High | At the 520 point minimum window keep the composer fitting, use a single visible meeting level, shorten the path and drop totals before controls so the view switch and scope do not run off the right and meeting text stays visible with an open Ask panel. | P0 |
| REQ-023 | C4, 01c-meetings-chat-panel-200.png | High | At 200 percent zoom recalculate preview eligibility from zoom-adjusted space, keeping the draft and the scaled field and key caps. List plus preview must not remove titles or cut the time. Scroll the selected item above the panel. | P0 |
| REQ-024 | D1, 01h-meetings-grouped-by-folder.png | Low | Keep the dashed empty folder tile and show `0 meetings` below instead of saying Empty twice. Keep tile dates and the larger summary readable for recency. | P1 |
| REQ-025 | D2, 01i-meetings-unfiled.png | Medium | Reuse `Unfiled` in the preview facts and everywhere else, never `None`, matching the path and folder chip. Tint the two Unfiled search matches with the one shared 011 highlight while keeping the full-width result. | P1 |
| REQ-026 | D3, 01j-meetings-grouped-narrow.png | Low | Make the icon-size slider endpoint dots and icon-size control expose the icon size and current tier on focus, so they are not subtle beside three view icons. Keep the two-column grid reflow. | P1 |
| REQ-027 | D4, 01l-meetings-grouped-collapsed.png | Medium | In the folder list table keep indentation and the sort arrow. Collapse non-sortable Latest first when width is tight, retaining full values in the preview, so People and Latest values do not clip into unreadable fragments. | P1 |
| REQ-028 | D5, 01m-meetings-folder-filter-grouped.png | Medium | Label direct meeting counts separately, such as `4 directly in Client projects`, while preserving the child folder summary such as Workshops with ten, so a header never contradicts a selected child. | P1 |
| REQ-029 | D6, 01n-folder-browser-inside.png | Low | Name the icon-size control `Folder icon size` when it only resizes folder tiles inside a folder view, and keep meeting date rows below the tile. Keep selection, path and notes agreeing. | P1 |
| REQ-030 | D7, 01o-folder-browser-columns.png | Medium | Apply the REQ-008 ancestor cap to folder browser columns so distinguishing words in a meeting title such as Client kickoff stay readable while the parent has room. Keep date and length aligned in the trailing columns. | P1 |
| REQ-031 | D8, 01p-folder-browser-action-panel.png | Medium | Separate folder creation from View choices in the folder action panel. Do not cut the Sort by list abruptly. Arrow navigation reveals the next group into view and keeps the command hierarchy clear. | P1 |
| REQ-032 | D9, 01q-folder-browser-path-menu.png | Medium | Name the path menu root `Open library root`, keep Unfiled near the top, show counts and mark the active destination when inside a folder, so adjacent entries with similar glyphs are not ambiguous. | P1 |
| REQ-033 | D10, 01r-folder-browser-sort-menu.png | Low | Open the sort menu with focus on the currently checked sort key so opening and accepting with Return preserves the sort instead of resetting to Name. Keep Sort by and Order in MuesliActionPanel. | P1 |
| REQ-034 | E1, 02-meetings-today.png | High | Keep the compact Up next treatment but show the complete time range and the full event title beside Join only. Name the active recording and explain why joining does not transcribe when a different meeting is recording. | P0 |
| REQ-035 | E2, 02b-meetings-today-quiet-day.png | Medium | Verify fixture data against the active session before showing live controls. A past date must never say Recording, and the sidebar indicator and Today live controls must read the same session state. Keep omitting an empty band. | P1 |
| REQ-036 | E3, 02c-meetings-today-folder.png | Low | Keep a folder Today band free of unrelated events. Within This week a row for today reads `Today`, not `Thu 9`, matching the place label. | P1 |
| REQ-037 | E4, 02d-meetings-today-capture-mode.png | Medium | Add a visible labeled Capture mode menu trigger to the Up next card with checked choices in MuesliActionPanel and a keyboard path by click or Return. The capture mode state must be inspectable and distinguishable from the default Today state. | P1 |
| REQ-038 | E5, 02e-meetings-today-finished.png | Medium | Keep the simple inline chronology of completed entries. Distinguish a note-only meeting from a recorded one with a spoken accessibility label and a tooltip for the small page icon instead of adding a competing Finished control. | P1 |
| REQ-039 | E6, 02f-meetings-today-finished-expanded.png | Low | Keep the selected completed preview and its checkboxes. Keep the live recording from competing with the selected plate and keep a persistent way back to the active recording through the sidebar dot. | P1 |
| REQ-040 | E7, 02g-meetings-today-finished-only.png | Medium | Keep the absence of an empty calendar gutter. A note-only preview uses a `Notes` heading and offers `Add notes` instead of `Transcript` with `No notes yet`. | P1 |
| REQ-041 | E8, 02h-meetings-today-finished-many.png | Medium | With seven finished rows keep the chronological scan, move folder metadata to a secondary line or shed repeated `Unfiled` labels so titles stay readable, and show the earlier-items affordance where it applies. | P1 |
| REQ-042 | E9, 02i-meetings-today-finished-narrow.png | Medium | When space is tight move the `2 more today` count into the event menu trigger on a separate line instead of squeezing time and title, and make the affordance read as interactive. | P1 |
| REQ-043 | E10, 02j-meetings-today-live-actions.png | Low | Keep the strong separation of Stop recording and coral Stop and discard with Return on the safe choice. Filtering the action panel keeps the meeting name as context, and Stop and discard still requires separate confirmation. | P1 |
| REQ-044 | F1, 03-meetings-empty.png | Medium | On an empty library span the unused panes, remove the competing Nothing selected pane and blank action bar, preserve both entry points, prioritize New meeting as the primary action and show Command-N as a key cap. | P1 |
| REQ-045 | F2, 11-search-results.png | High | The legacy tabbed search results view with one visible dictation, hidden meetings, no query field, a detached Clear and the meeting composer occupying the command area must not be reached from the meetings area. Route the meetings search entry to the documented global search panel defined by child 005 with grouped hits, an editable query, selection, Return, Command-K filter actions and an Escape hint, preserving the underlying draft and restoring focus on Escape. Remove the `SearchResultsView` call from `dashboard-root-view.swift`, including the app-wide `isSearchActive` branch at line 689, verify whether the legacy route still ships at build start and record the citation to child 005 for retiring `search-results-view.swift`. | P0 |
| REQ-046 | G1, 14-meetings-activity.png | Medium | Make the activity figures agree with the sidebar and footer counts or explain the counted subset with a scope-matched breakdown. Keep date groups, app tags and the distinct microphone and waveform glyphs. | P1 |
| REQ-047 | G2, 14b-meetings-activity-action-panel.png | Low | Keep Open meeting first. Name the scope submenu `Activity type` and show its current value, and separate setup commands from filters in the action panel. | P1 |
| REQ-048 | G3, 14c-meetings-privacy-on.png | Medium | Anchor the 12 point Privacy explanation to the same edge as the Privacy label, show it on focus and hover before toggling even while Privacy is off so the pause of Time Turner and Cotypist is warned of in advance, announce the change to VoiceOver and keep the persistent note while on. | P1 |

### 4.3 Cross-cutting and delivery requirements

These copy the parent rules that touch child 008 and add the design-system, review and acceptance duties.

| ID | Source | Requirement | Priority |
|----|--------|-------------|----------|
| REQ-049 | Parent CC-1 to CC-4 | Consume the one shared design-system search highlight and match count style landed by child 011. It carries one colour, weight and background treatment, explicit case and diacritic matching rules and one match count wording. Do not define a second highlight, token or count style in child 008. Selection plate, citation highlight and playback line tint stay separate states and never imitate a search match. | P0 |
| REQ-050 | Parent CC-2, CC-3 and section 5.1 ledger | Adopt the 011 shared highlight and count style at every 008 call site: `meetings-view.swift:372, 649, 683, 691, 695, 2599`, `meetings-list-layout.swift:179, 218` and `activity-feed-view.swift:33, 53, 188, 203, 216`. Pass shared terms to the meeting and activity rows, use the one count style with occurrences separate from records and fixed trailing count column, and delete private tinting. `activity-list-layout.swift:99` adopts the 011 count style. Confirm `meetings-view.swift`, `meetings-list-layout.swift` and `activity-feed-view.swift` hold no `highlighted`, `highlightTerms`, `snippetText` or `subtitleHighlights` private implementation. | P0 |
| REQ-051 | Parent build order | Read the landed 011 shared highlight, match count style, token and `DESIGN.md` contract before editing shared files. Consume the 011 names and do not duplicate them. Read the landed 005, 007 and 009 contracts before touching shared files they own. | P0 |
| REQ-052 | Parent CC-5 | Every dropdown, picker or menu in this child's surfaces goes through `MuesliActionPanel`, including the capture mode trigger, path menu, sort menu, folder action panel, global search filters and Ask actions. Never a native `NSMenu`, `NSPopUpButton`, SwiftUI `Menu`, `.pickerStyle(.menu)`, `.contextMenu` or `.popover` where a panel belongs. | P0 |
| REQ-053 | Parent CC-6 | Design-system tokens only, no raw colour, radius, spacing, type or motion literal. `DesignSystemConventionTests` and `design-system-baseline.tsv` enforce it. A new value is a theme role or component token with its manifest and `tokens.json` export. The ratchet baseline may only fall or stay. | P0 |
| REQ-054 | Parent CC-7 and CC-8 | Dark only. Everything stays on this Mac with no cloud, account, sharing or sync flow. No real names, email addresses or private meeting content in tracked files. Use invented fixtures like the renders. | P0 |
| REQ-055 | Parent CC-9 and CC-10 | No em dashes and no semicolons in prose, docs, notes and copy. Code comments explain the durable why only and never name packet, task, requirement, acceptance or checklist ids. | P1 |
| REQ-056 | Parent CC-11 | Keep existing accessibility, keyboard, focus, IME, undo and Reduce Motion behavior. Any motion or transition honors `accessibilityReduceMotion`. | P1 |
| REQ-057 | Operator design-system first rule | Use and update the design system. Update `components.json`, a component page under `app/design-system/components/` per new or changed component, `README.md`, the HTML catalogue `muesli-design-system.html`, `tokens/tokens.json` when a theme role changes and the sections of `app/design-system/DESIGN.md` this child touches. Components follow atom, molecule and organism tiers with one shared component per pattern and no page-local copies. The shared Stats line, Privacy control and Privacy note land as one shared design-system component family. | P0 |
| REQ-058 | Parent CC-12 | Update the feature catalog, manual testing playbook, changelog and architecture docs the change touches. Keep the catalog anchor, playbook scenario, convention and README image checkers at or below the build-start baseline, never above. | P0 |
| REQ-059 | Parent child acceptance | Re-render the meetings-area screens at their approved sizes, including the six board renders at 1440 by 900 and the rail at 740 by 900, update the screenshot indexes and contact sheet, and record a side-by-side check against each approved board with render paths and result in `scratch/side-by-side.md`. | P0 |
| REQ-060 | Parent child acceptance | The fork build prints its `ok` line. Two full gate runs pass with zero failures, equal test counts and counts at or above the build-start baseline. The planning floor is 3194 tests in 294 suites from the last recorded integration gate at `209853b1`. The new `MeetingsAreaDesignTests` suite and the updated suites are registered in `scripts/fork.sh` `TEST_FILTERS`. | P0 |
| REQ-061 | Parent child acceptance | `scripts/done-check.sh` passes every automated leg. Only Manual and VoiceOver rows tied to the installed app remain open for the operator. `validate.sh <folder> --strict --no-recursive` prints `RESULT: PASSED`. | P0 |
| REQ-062 | Operator design-system first rule | End the tasks with a Mistral review of component architecture, code style and comments. Apply its findings and record the review result. The checklist carries a row for component architecture, a row for code style and a row for comments. | P1 |
| REQ-063 | Parent section 5.5 | Source coverage is complete: every one of the six boards and every one of the 42 findings is a requirement here, with no finding dropped or silently superseded. | P0 |
| REQ-064 | Parent CC-14, operator amendment A7 | Common actions are always visible and clickable in the meetings area. Command-K stays as the power path, and no common action is reachable only through a shortcut menu. Return stays reserved for typing. | P1 |
| REQ-065 | Parent CC-13, parent section 5.4 item 7 | Board ledger: this child's six board rows for `Browser`, `Nested`, `Rail`, `Today`, `Matches` and `Search` are written into the machine-readable board ledger at `specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json`, set equal to the six approved boards in `builds/audit-browse` and preserving the other children's rows. Each row records its unique source id (`builds/audit-browse/project/Browser.dc.html`, `Nested.dc.html`, `Rail.dc.html`, `Today.dc.html`, `Matches.dc.html` or `Search.dc.html`) and source hash, exact viewport (1440x900 for Browser, Nested, Today, Matches and Search and 740x900 for Rail), proposed region for comparisons, fixture and state, production route, owner, test, actual render path (`app/assets/screenshots/screens/dark/01z-meetings-browser-all.png`, `01z1-meetings-browser-nested.png`, `01z2-meetings-browser-rail.png`, `01z3-meetings-today-actions.png`, `01z4-meetings-search-matches.png` or `01z5-meetings-global-search.png`) and render hash, code SHA, side-by-side decision and fixes naming every requirement the row covers across REQ-001 to REQ-048. The child closes only with two passing child gate runs, the automated done-check and the six complete rows verified by done-check leg 9. | P0 |

### 4.4 Search highlight call-site ledger for child 008

Command recorded in the parent at base head `929d6237`: `rg -n -i 'highlight|searchMatch|tint' app/muesli-native/sources`. The rows below are the 008 call sites and the adjacent rows the 008 surfaces depend on.

| Call site | Today | Required change | Owner |
|-----------|-------|-----------------|-------|
| `meetings-view.swift:372, 649, 683, 691, 695, 2599` | Stores `matchCounts`, shows `MuesliMatchCount.total` and passes a count to each meeting row. No title or preview tint. | Adopt the 011 shared highlight in title, subtitle and preview match ranges, keep one count style, pass shared terms to the row and preserve query focus. | 008 |
| `meetings-list-layout.swift:179, 218` | Row accessories append `MuesliMatchCount.accessory(matchCount)` and compute `matchCounts`. | Use the shared count style on the secondary match line and pass shared highlight terms to the row. | 008 |
| `activity-feed-view.swift:33, 53, 188, 203, 216` | Stores `searchMatchCounts` and shows `MuesliMatchCount.total`. | Adopt the shared highlight and count style in activity rows and the search bar. | 008 |
| `activity-list-layout.swift:99` | Shared activity row uses `MuesliMatchCount.accessory`. | Consume the 011 count style changed by child 011. | 011 |
| `search-results-view.swift:172, 248, 293, 295` | Private `snippetText` bolds accented matches. | Delete `snippetText` and use the shared highlight or retire the legacy route with a citation in 005 and 008. 008 only removes the meetings-area route. | 005 |
| `global-search-panel.swift:10, 11, 14, 16, 20, 57, 59, 80, 546, 710` | Local `SearchExcerptHighlight` enum with `MuesliTheme.searchMatch`. | Move the shared implementation and token into the design system with 011 and call the shared component from 005. | 005 |
| `global-search-layout.swift:127` | Row accessories show `MuesliMatchCount.accessory`. | Use the 011 count style in 005. | 005 |
| `design-system/tokens/muesli-theme.swift:299, 302, 303` | `searchMatchOpacity` and `searchMatch` are a Mist hover tint. | Replace with the one shared highlight theme token, exported to `tokens.json`. | 011 |
| `design-system/molecules/muesli-list-row.swift:92, 93, 170, 171` | `subtitleHighlights` calls the app-local `SearchExcerptHighlight.attributed`. | Point the row at the shared design-system highlight for title, subtitle and excerpt slots. Child 008 consumes this row API. | 011 |
| `design-system/molecules/muesli-search-bar.swift:47, 58, 65` | `MuesliMatchCount` defines the accessory label wording. | Own the one match count style and its test. Child 008 consumes it. | 011 |
| `design-system/atoms/muesli-field-style.swift:46, 69` | `restingText` hook lets a table cell pass tinted resting text. | Keep the hook and route its search usage through the shared highlight. | 011 |
| `muesli-inline-table.swift:76` | `MuesliInlineTextCell` `restingText` hook for a tinted search match. | Keep the hook and document its shared highlight use. | 011 |

### 4.5 Design-system touch map

| Component | Tier | Change in child 008 | Docs and proof |
|-----------|------|---------------------|----------------|
| Columns browser | 2 | Role-aware column widths, 268 point places column, 220 point ancestor cap, active column remainder, root focus versus opened place, Return naming | `components.json`, `components/columns-browser.md`, README, HTML, `DESIGN.md`, manifest and convention suites, render `01z-meetings-browser-all` and `01z1-meetings-browser-nested` |
| Path bar | 1 | Top 40 point header path, full path through nested folders, root naming and compact shortening rules | Component page, README, HTML, `DESIGN.md`, tests |
| List row | 1 | Title-first stacked meeting row, title before faces and accessories, status tags, shared highlight slots and count collapse | Component page, README, HTML, `DESIGN.md`, manifest tests |
| Avatar stack | 1 | Count-only collapse before title truncation, visible source ring on keyboard focus | Component page, README, HTML, `DESIGN.md`, tests |
| Person card | 2 | Focus enters card actions and returns to the source face on Escape, active avatar ring | Component page, README, HTML, `DESIGN.md`, tests |
| Search bar | 1 | Consumes the 011 shared highlight and match count style, preserves query focus while arrows move selection | Component page, README, HTML, `DESIGN.md`, tests |
| Card | 1 | Up next card content layout with time range above title, Join only explanation and capture trigger slot | Component page, README, HTML, `DESIGN.md`, render `01z3-meetings-today-actions` |
| Action panel | 2 | Scrolls whole groups into view, keeps meeting name context while filtering, starts on chosen item, shows disabled explanation | Component page, README, HTML, `DESIGN.md`, tests and render `01z3-meetings-today-actions` |
| Notice | 1 | Recording ownership notice and Privacy explanation presentation | Component page, README, HTML, `DESIGN.md`, tests |
| Pane header | 1 | Preview title with shared highlight ranges and facts layout | Component page, README, HTML, `DESIGN.md`, tests |
| Sort chip | 1 | Compact arrows announce field and order together on focus and hover | Component page, README, HTML, `DESIGN.md`, tests |
| Folder tile | 1 | Empty folder shows `0 meetings` below the dashed tile | Component page, README, HTML, `DESIGN.md`, tests |
| Empty state | 1 | Spans unused panes, primary New meeting with Command-N key cap and secondary entry point | Component page, README, HTML, `DESIGN.md`, render `01z-meetings-browser-all` empty state |
| Stats line | 1 | New shared component family with the figures, `MuesliPrivacyControl` and `MuesliPrivacyNote`, its 12 point explanation shown on focus and hover before toggling and announced on change | New `components/stats-line/` folder, `components.json`, README, HTML, `DESIGN.md`, tests |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: All six approved boards are built at their recorded sizes and copy, and a side-by-side check against each referenced board is recorded with render paths and result.
- **SC-002**: Every one of the 42 audit findings has a requirement and a verification path, with the 10 High, 21 Medium and 11 Low findings all covered.
- **SC-003**: The 008 search highlight call sites use the one 011 shared highlight and match count style, and no private tinting remains in the 008 surfaces.
- **SC-004**: Every changed or new component is registered in the design system with its page, README entry, HTML anchor, `DESIGN.md` section, manifest and convention proof, and the convention ratchet does not rise.
- **SC-005**: `MeetingsAreaDesignTests` and the updated suites pass in both gate runs, the build prints its `ok` line and both gates pass with zero failures, equal counts and counts at or above the build-start baseline.
- **SC-006**: The render set check passes, the four documentation checkers hold their baselines, and the six board renders and indexes are committed.
- **SC-007**: The Mistral review of component architecture, code style and comments is recorded with its findings applied.
- **SC-008**: Strict validation prints `RESULT: PASSED` and `scripts/done-check.sh` fails only on the operator's Manual and VoiceOver rows.
- **SC-009**: Common actions stay always visible and clickable in the meetings area, Command-K remains the power path, no common action is reachable only through a shortcut menu and Return stays reserved for typing.
- **SC-010**: The six 008 board rows in `../board-ledger.json` are complete and set equal to the six approved boards in `builds/audit-browse`, with source and render hashes, exact viewports, render paths, bound code SHA, Pass side-by-side decisions and fixes covering REQ-001 to REQ-048.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS AND DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Dependency | Child 011 lands the shared search highlight, match count style, tokens and `DESIGN.md` first | High | Read the landed 011 names and tests before editing shared components and reuse them without duplication |
| Dependency | Child 005 owns the global search panel internals and the legacy `search-results-view.swift` snippet | High | 008 changes only the meetings-area route and shell placement, cites 005 for panel internals and records the legacy route check at build start |
| Dependency | Child 007 owns the sidebar shell, child 009 owns chat content and shared answer tint, child 001 owns transcript search | Medium | Read each landed contract, keep shared files to the 008 shell or meetings-area behavior, and coordinate in plan and tasks |
| Risk | Column width changes regress zoomed layouts at 200 percent | High | Use `rem` and zoom-aware calculations, test 1440, 1225, 860, 740, 600 and 200 percent, and keep the pure width tests in `MeetingsAreaDesignTests` |
| Risk | Raw literals raise the design-system convention baseline | High | Use existing roles and component metrics, add tokens through the theme and manifest when needed, and keep `DesignSystemConventionTests` green |
| Risk | Row title first changes break existing browser tests and components | Medium | Update `MergedMeetingsBrowserTests` and shared `List row` tests with the row contract, keep every call site on the shared component |
| Risk | Test baseline moves as parallel children land | Medium | Capture the build-start baseline in `scratch/checker-baseline.txt` and `scratch/baseline.md`, and require both final gates to match or exceed it |
| Risk | Screenshot render set grows and index staleness fails the README image checker | Medium | Re-take the full set at the final head, update the index head, manifest and contact sheet, and run `check_set.py` and the four checkers |
| Risk | Privacy and recording state fixtures diverge from the active session | Medium | Drive live labels from one session ownership value and test fixture versus active-session state before showing live controls |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:design -->
## 7. DESIGN

The six boards in `builds/audit-browse/png/` and their `project/*.dc.html` sources are the visual source of truth. `builds/audit-browse/DESIGN-NOTES.md` carries the build notes per board: no new components beyond the shared extensions listed in section 4.5, the exact sizes of the 1440 by 900 and 740 by 900 boards, the 40 point path, the 38 point MuesliActionBar, the 44 point meeting rhythm and the 38 point command strip.

Component anatomy follows the references already named in the design-system README entries, including Untitled UI breadcrumbs, avatars, sidebar navigations and buttons, shadcn/ui card and hover-card, Radix HoverCard, React Aria GridList, Breadcrumbs, Popover and ToggleButtonGroup, and WAI-ARIA grid list and menu patterns. The new Stats line family follows the existing Notice and Switch references. No chart exists in this child, so the bklit chart reference and its motion values are not applied here.
<!-- /ANCHOR:design -->

---

<!-- ANCHOR:questions -->
## 8. OPEN QUESTIONS AND DEFAULTS

Defaults taken pending the operator in this non-interactive planning run:

1. This run writes only `008-meetings-area` on branch `design-008` and takes no documentation-scope question. Gate 3 is pre-resolved by the planning brief. The parent 115 commit is already present at `bb70798c` and is not edited.
2. Requirement ids run `REQ-001` to `REQ-065`: six board requirements, 42 finding requirements in audit order and 17 cross-cutting and delivery requirements. All start planned with acceptance rows `Unmet` and the operator rows `Deferred to the operator`.
3. Child 011 builds first. Child 008 consumes the 011 shared highlight component, theme token, match count style and `DESIGN.md` without changing their names or adding another tint.
4. Search highlight ownership is split as the parent directs. 011 defines the component, token and test. 008 adopts it in meetings and activity. 005 owns the global search panel internals and the legacy `search-results-view.swift` snippet. 009 owns the shared chat answer tint and chat window. 008 owns the floating Ask panel shell, the stats line and the meetings-area route to the 005 panel.
5. Global search route default: the meetings search entry and Command-F open the 005 panel over the preserved draft. The legacy tabbed `SearchResultsView` route is no longer reached from Meetings, and its final deletion or retirement is recorded by 005 with the 008 citation.
6. Test baseline default: the planning floor is 3194 tests in 294 suites from the last recorded integration gate at `209853b1`. The build lane records the actual build-start baseline in `scratch/baseline.md` and `scratch/checker-baseline.txt`, and the final gates and done-check use the higher of the two.
7. Render size default: the six board renders use the approved 1440 by 900 size for Browser, Nested, Today, Matches and Search, and 740 by 900 for Rail, added through the screenshot reference harness beside the existing 1225 by 800 page renders. The full set is re-taken at the final head.
8. New shared component default: the shared stats figures, Privacy control and Privacy note are promoted into the design system as the tier 1 `Stats line` component family with `MuesliStatsLine`, `MuesliPrivacyControl` and `MuesliPrivacyNote`, and every changed shared component keeps its existing component page and manifest entry up to date.
9. No new chart is added in this child, so the bklit chart motion values are not duplicated here. The chart roles are consumed only by child 002.
10. Manual and VoiceOver checks tied to the installed app stay deferred to the operator and are the only allowed open items in the done-check. No push, no install and no `--no-verify` are used.

Open questions for the operator:

- None blocking planning. The defaults above are recorded pending the operator's review.
<!-- /ANCHOR:questions -->

---

## RELATED DOCUMENTS

- **Parent phase map**: `../spec.md` and the search highlight call-site ledger in section 5.1
- **Audit source**: `builds/audit-browse/AUDIT.md`, `builds/audit-browse/DESIGN-NOTES.md`, `builds/audit-browse/png/` and `builds/audit-browse/project/`
- **Operator picks**: `proposals/astra-2026-12-19/operator-picks.md`
- **Current renders**: `app/assets/screenshots/screens/index.md` and `app/assets/screenshots/screens/dark/`
- **Design system**: `app/design-system/README.md`, `app/design-system/components.json`, `app/design-system/tokens/tokens.json`, `app/design-system/muesli-design-system.html` and `app/design-system/DESIGN.md` from 011
- **Model packets**: `../112-merged-meetings-browser/` and `../110-design-system-conformance/`
- **Board ledger**: `../board-ledger.json` populated by the build lane with the six 008 rows for Browser, Nested, Rail, Today, Matches and Search
- **Call-site scan**: `rg -n -i 'highlight|searchMatch|tint' app/muesli-native/sources`
