---
title: "Implementation Plan: Phase 008: meetings area"
description: "How the meetings area lands: adopt the 011 shared search highlight and match count style, rebuild the browser columns and rows on shared metrics, fix root focus, person card focus, folder views and menus, Today and capture ownership, the compact rail and Ask panel shell, activity figures and Privacy, the global search route to 005, the design system and docs, the six board renders, two gates and the done-check."
trigger_phrases:
  - "meetings area design plan"
  - "meetings area implementation plan"
  - "browser column widths plan"
  - "today capture ownership plan"
  - "meetings activity privacy plan"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 008: meetings area

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift 6, SwiftUI and AppKit, Swift Testing, Python checkers, Markdown and HTML |
| **Package** | `app/native`, targets `TranscriberCore` and `TranscriberApp` |
| **Gate** | `scripts/fork.sh` `TEST_FILTERS`, run twice through the shared `gate.sh` queue |
| **Clone** | `~/transcriber-recovery/lanes/design-008/src`, branch `design-008` for planning. Build lane forks from the 011 foundation commit and reads the 005, 007 and 009 contracts through the integrator |
| **Baseline** | Planning floor 3194 tests in 294 suites at the last recorded integration gate `209853b1`, re-measured at build start and recorded in `scratch/baseline.md` |
| **Source** | `builds/audit-browse` with six boards, `AUDIT.md` and `DESIGN-NOTES.md` |

### Overview

The work runs in one ordered pass from the landed 011 contract. First read the shared search highlight, match count style, tokens and `DESIGN.md` that 011 lands, and capture the build-start test and checker baselines. Then implement the meetings-area surfaces in the order that keeps shared contracts stable: metrics and pure width logic, the shared list row and preview facts, focus and menus, Today and capture, the 009 and 007 shell boundaries, the 005 search route, the activity and Privacy stats line, and the 011 highlight adoption. Then update the design system, documentation and tests. Finally render the six approved boards, record the side-by-side check and the six board rows in `../board-ledger.json`, build, gate twice, run the four checkers, run the Mistral review of component architecture, code style and comments, run the done-check and validate the packet.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready

- [x] Planning head `bb70798c` read and the parent ledger and source audit table mapped to requirements.
- [x] Child 011 landed: shared search highlight component, theme token, match count style, tests and `app/design-system/DESIGN.md` read.
- [x] Child 005, 007 and 009 contracts read through the integrator where the build touches shared files.
- [x] Build-start test count, same commit baseline, checker counts and render set recorded in `scratch/baseline.md` and `scratch/checker-baseline.txt`.

### Definition of Done

- [x] All 65 requirements met, all acceptance rows Met or deferred to the operator.
- [x] Common actions stay visible and clickable, Command-K stays the power path, no common action is reachable only through a shortcut menu and Return stays reserved for typing.
- [x] The six 008 board rows in `../board-ledger.json` are complete and set equal to the six approved boards in `builds/audit-browse`.
- [x] Six board renders and the re-taken full screenshot set pass `scripts/check_set.py`, and `scratch/side-by-side.md` records the check against each approved board.
- [x] Build prints the fork `ok` line with `build exit=0`.
- [x] Two bound gate runs pass with zero failures, equal counts and counts at or above the build-start baseline.
- [x] The four documentation checkers hold or lower their baselines and no convention ratchet count rises.
- [x] Mistral review of component architecture, code style and comments is recorded with findings applied.
- [x] `scripts/done-check.sh` passes every automated leg and its only FAILs are the Manual and VoiceOver rows in `scratch/manual.md`.
- [x] `validate.sh <folder> --strict --no-recursive` prints `RESULT: PASSED`.
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern

Pure browser, search and activity logic feeding shared design-system components. One component per pattern, no page-local row, card, notice or control copies. Theme roles and component metrics only, scaled through `rem` and the zoom factor.

### Key Components

- **Browser metrics.** `TranscriberBrowserMetrics` in `person-card.swift` already holds the 220 point column minimum, 344 point preview, 284 point compact preview, 40 point header, 44 point meeting row, 24 point avatar and three-face limit. Add the board roles: `places = 268`, `ancestor = 220`, `rail = 68`, and any preview, panel or row metric the boards need. All values are unzoomed points passed through `rem`.
- **Column allocation.** Replace the even-share `FolderBrowserLogic.columnWidth(available:count:minimum:maximum:)` call in `TranscriberBrowserColumns` with a pure role-aware `FolderBrowserLogic.columnWidths(...)`: a 268 point places column when it is the only place column, a 220 point cap for every ancestor column, the active level takes the remainder, and the 344 point preview or 284 point compact preview sits outside the columns. Keep the horizontal scroll to the last column. The old 330 point `MeetingsListLogic.detailPaneWidth` ceiling stays for its other consumer and stops capping browser columns.
- **Meeting rows.** Extend `TranscriberListRow` with a title-first stacked variant used by meetings, matches and activity. The title takes the first line and layout priority. The secondary line carries the folder, the `Unfiled · N matches` count and metadata. Status labels stay visible and tagged. The avatar stack collapses to a count before the title truncates, with folder and secondary metadata shed first. Row height is 44 points, section headers 28 points and the path header 40 points.
- **Root focus and path.** `FolderBrowserLogic.columns` and the path bar distinguish root focus from an opened place. All meetings focused at the root draws a focus treatment without the selected plate of an opened place and without selecting a blank next column. Return reads `Open All meetings` until rows appear. The path menu root is `Open library root`, keeps Unfiled near the top, shows counts and marks the active destination. The preview facts reuse `Unfiled` and never `None`.
- **Person card focus.** `TranscriberPersonTrigger` and `TranscriberPersonCard` keep the hover delay and three actions. A source ring marks the face that owns the card, focus can enter the card actions, and Escape closes the card and restores focus to that source face.
- **Folder views and menus.** `FolderBrowserLogic` owns the tile, list and menu rules: empty tile `0 meetings`, list drop order with Latest collapsing first, direct versus descendant meeting counts, `Folder icon size` naming, slider endpoint accessibility, compact sort announcement with field and order, sort menu initial focus on the chosen key, action panel creation separated from View and arrow navigation that reveals whole groups.
- **Preview notes and overflow.** `MeetingsDetailPane` keeps the pinned facts, quote rule and checkboxes. A wide markdown table and code block get intrinsic width, visible horizontal scroll affordance and keyboard access. The folded people count and copy glyph carry labels that name the hidden people and the exact copy result. Note-only previews use `Notes` and `Add notes`.
- **Today and capture ownership.** One session ownership value decides whether the selected meeting shows Pause recording and Stop recording or a `TranscriberNotice` naming the active recording and a way back. The Up next card is `TranscriberCard` content with the complete time range above the title, full title, Join only explanation and a labeled Capture mode trigger through `TranscriberActionPanel` with checked choices. Finished rows keep their chronology, note-only and recorded states carry spoken labels and tooltips, the `2 more today` count moves into the menu trigger on a tight line, today's row within This week reads `Today`, the sidebar dot is persistent and live controls read the active session, never stale fixture state.
- **Compact rail and Ask shell.** At 740 points the 68 point rail leaves one 672 point list and hides the preview. List stays selected when the preview drops out, and Columns does not return automatically at a smaller width. The path bar, meta and footer scope shorten in the order duration total first, footer scope next, preserving command labels and key caps. The floating Ask shell in `chat-popover-chrome.swift`, `chat-popover-metrics.swift` and the `meeting-chat-view.swift` header keeps its frame clear of the command bar, uses `Choose meetings` for an unscoped draft and a removable source chip, moves infrequent configuration into Actions, uses one level and a shortened path at 520 points, drops totals before controls and recalculates preview eligibility from zoom-adjusted space at 200 percent. Draft restoration and selected-row scrolling belong to the shell. The shared chat answer tint and chat window stay with 009.
- **Activity, stats line and Privacy.** Promote the stats figures, `PrivacyStatlineControl` and `PrivacyStatlineNote` from `activity-list-layout.swift` and `activity-list-components.swift` into the shared design-system Stats line family, `TranscriberStatsLine`, `TranscriberPrivacyControl` and `TranscriberPrivacyNote` in `design-system/molecules/stats-line.swift`. The figures either match the sidebar and footer or show a scope-matched breakdown. The activity scope submenu is `Activity type` with its current value, setup commands are separated from filters, and the 12 point Privacy explanation anchors to the Privacy label, appears on focus and hover before toggling even while off, announces changes and stays persistent while on.
- **Search highlight adoption.** Consume the 011 shared highlight and `TranscriberMatchCount` style at the 008 call sites in `meetings-view.swift`, `meetings-list-layout.swift` and `activity-feed-view.swift`. Pass shared terms to rows and the preview, keep the meeting or scope total separate from occurrence totals, put per-item counts on the secondary line, preserve query focus while arrows move selection and remove private tinting. `TranscriberListRow` and `TranscriberSearchBar` already point at the shared component after 011.
- **Global search route.** The meetings search entry and Command-F open the 005 `GlobalSearchPanel` over the mounted draft, with Escape restoring focus. The legacy `SearchResultsView` is no longer reached from the meetings area. 008 edits the route in `dashboard-root-view.swift` and the meetings entry points, while 005 owns the panel internals and the removal or retirement of `search-results-view.swift` and its `snippetText`.
- **Empty library.** `MeetingsView` spans the unused panes behind one `TranscriberEmptyState` with New meeting as the primary action, Command-N shown as a key cap, the secondary entry point kept, and no Nothing selected pane or blank action bar competing with the empty state.
- **Common actions and board ledger.** Every meetings-area action bar and panel keeps common actions visible and clickable, with Command-K as the power path through `MeetingsBottomEdge.actionsShortcut` and `TranscriberActionBar`, no common action reachable only through a shortcut or context menu and Return reserved for typing. The six board rows for Browser, Nested, Rail, Today, Matches and Search are written into `../board-ledger.json`, set equal to the six approved boards in `builds/audit-browse`, with source and render hashes, exact viewports, render paths, bound code SHA, Pass side-by-side decisions and fixes covering REQ-001 to REQ-048.

### Data Flow

Meeting, folder, people and session state flow into pure logic in `meetings-list-layout.swift`, `activity-list-layout.swift` and the browser metrics. The page passes widths, zoom and match ranges from the 011 shared highlight service into shared design-system components: `TranscriberBrowserColumns`, `TranscriberPathBar`, `TranscriberListRow`, `TranscriberAvatarStack`, `TranscriberPersonCard`, `TranscriberCard`, `TranscriberActionPanel`, `TranscriberNotice`, `TranscriberPaneHeader`, `TranscriberSortChip`, `TranscriberStatsLine` and `TranscriberEmptyState`. The 005 panel receives its query and draft from the meetings route. Renders draw the same pure states the tests pin.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

1. **Setup.** Read the landed 011, 005, 007 and 009 contracts, capture the build-start baseline in `scratch/baseline.md` and `scratch/checker-baseline.txt`, confirm every call site and source finding, and record the legacy search route check.
2. **Implementation.** Land the pure browser metrics and width logic, shared row and preview changes, focus and menus, Today and capture ownership, rail and Ask shell behavior, activity stats line and Privacy, the 005 global search route and the 011 highlight adoption, with tests beside each change.
3. **Design system and docs.** Register and document every new or changed component in `components.json`, component pages, README, HTML catalogue and `DESIGN.md`, update the feature catalog, playbook, changelog and architecture docs, and keep the checkers at their baselines.
4. **Verification.** Add and re-take the six approved-size board renders and affected screens, record the side-by-side check and write the six board rows in `../board-ledger.json`, run the build, two gate runs, the checkers, the Mistral review of component architecture, code style and comments, the done-check and strict validation, and write `implementation-summary.md`.

The ordered task checkboxes and Verify clauses live in `tasks.md`.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

| Test Type | Scope | Tools |
|-----------|-------|-------|
| Unit | Column widths at 1440, 1225, 860, 740, 600 and 200 percent zoom, nested ancestor caps, row title priority and avatar collapse, root focus and Return naming, folder counts, menu focus and labels, Today card range, session ownership, activity figures and scope, Privacy control state, highlight range mapping and count wording | Swift Testing in `MeetingsAreaDesignTests` and the updated `MergedMeetingsBrowserTests`, `ActivityRowTests`, `ActivityHeaderTests`, `DesignSystemComponentsTests` and `DesignSystemManifestTests` |
| Integration | Search highlight adoption across meetings, preview and activity, search route to the 005 panel over a preserved draft, Ask shell width and zoom rules, sidebar rail and overlay behavior, accessibility labels and focus return | Swift Testing host suites and `MeetingsAreaDesignTests` |
| Render | Six approved board renders at 1440 by 900 and 740 by 900, affected page renders, indexes and contact sheet, side-by-side comparison record | `ScreenshotReferenceRenderTests`, `scripts/check_set.py`, `scratch/side-by-side.md` |
| Manual | Installed app Manual and VoiceOver rows for keyboard, focus, VoiceOver announcements, Privacy toggle, person card and action panel | Operator rows in `scratch/manual.md`, deferred to the operator |

The new `MeetingsAreaDesignTests` suite lives in `app/native/tests/transcriber-tests/meetings-area-design-tests.swift`, declared `@Suite("Meetings area design")` and registered in `scripts/fork.sh` `TEST_FILTERS` in the same commit. Named tests include `columnWidthsGiveTheActiveLevelTheRemainder`, `nestedColumnsKeepDatesAndPath`, `rootFocusDiffersFromOpenedPlace`, `rowTitleSurvivesBeforeAvatarsCollapse`, `meetingSearchUsesSharedHighlight`, `activityCountsUseSharedStyle`, `upNextShowsFullTimeRangeAndJoinExplanation`, `actionPanelExplainsRecordingOwnership` and `privacyExplainsBeforeToggle`. The build prints its `ok` line. Both gate runs pass with zero failures, equal counts and counts at or above the build-start baseline. The render set check and the four documentation checkers hold their baselines.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

- Child 011: shared search highlight component, theme token, match count style, their tests and `app/design-system/DESIGN.md`.
- Child 005: global search panel internals, result grouping, excerpts, actions, sort and counts, and the legacy `search-results-view.swift` snippet retirement.
- Child 007: sidebar shell for the compact rail and overlay, with the 008 meetings-area behavior layered on its contract.
- Child 009: shared chat answer tint and chat window inside the Ask panel shell.
- Child 001: meeting page and transcript find bar, sharing the preview notes renderer contract.
- Existing app surfaces: `TranscriberBrowserMetrics`, `FolderBrowserLogic`, `MeetingsListLogic`, `TranscriberListRow`, `TranscriberPathBar`, `TranscriberActionPanel`, `TranscriberActionBar`, `TranscriberCard`, `TranscriberNotice`, `TranscriberEmptyState`, `TranscriberPaneHeader`, `TranscriberAvatarStack`, `TranscriberPersonCard`, `ChatPopoverChrome`, `ChatPopoverMetrics`, `ActivityStatsLogic`, `PrivacyStatlineControl` and the screenshot harness.
- The app rules in `local-skills/local-skilled-transcriber/SKILL.md` and its SwiftUI design-system, component and testing references.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

Trigger: the operator does not want a meetings-area change, a board interpretation, or a shared component change. Revert the packet commits on its build branch with `git revert`. The work changes no database schema, live library file, stored data migration or installed app. Page and component behavior returns to the pre-packet head, and the stored settings and meetings are untouched. Because the build branch is local and never pushed, dropping the branch also undoes the work. The render set returns to its prior commit with the same revert.
<!-- /ANCHOR:rollback -->
