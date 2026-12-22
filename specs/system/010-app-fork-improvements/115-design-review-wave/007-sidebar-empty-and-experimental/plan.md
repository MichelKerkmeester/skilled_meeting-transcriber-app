---
title: "Implementation Plan: Phase 007: sidebar, empty states and experimental surfaces"
description: "How the audit-experimental boards land: shared update badge, prompt key cap and blocker notice first, then the sidebar update row and count contract, the Time Turner setup and populated states, the Vidshots blockers and action bar, the empty Meetings, People, Dictations and Dictionary states, the compact Meetings rail and overlay checks, docs, renders, build, two gates and done-check."
trigger_phrases:
  - "sidebar empty states experimental plan"
  - "time turner setup card plan"
  - "vidshots blocked reason plan"
  - "compact meetings rail plan"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 007: sidebar, empty states and experimental surfaces

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language** | Swift 6, SwiftUI and AppKit, Swift Testing |
| **Package** | `app/native`, targets `TranscriberCore` and `TranscriberApp` |
| **Gate** | `scripts/fork.sh` `TEST_FILTERS`, run twice by the fork gate script |
| **Clone** | `/Users/michelkerkmeester/transcriber-recovery/lanes/design-007/src`, branch `design-007` from the recorded 011 foundation commit |
| **Design source** | `/Users/michelkerkmeester/transcriber-recovery/builds/audit-experimental/` boards, `AUDIT.md`, `DESIGN-NOTES.md`, `operator-picks.md` |
| **Test floor** | 3234 tests, the last recorded full gate on the integration line, pending the two build gates |

### Overview

The child lands after 011 and before 008. Shared design-system work comes first: the `TranscriberUpdateBadge` atom, the prompt size on `TranscriberKeyCap`, the blocker presentation on `TranscriberNotice`, their manifest, README, HTML, component folder READMEs, DESIGN.md sections and gallery renders. `sidebar-view.swift` then consumes the update badge in the Settings row and hardens the count and New tag behaviour. `time-turner-page.swift`, `time-turner-view.swift` and a new `time-turner-setup-card.swift` hold the pristine setup card, the populated header and the action bar wiring. `activity-feed-view.swift` holds the Vidshots blockers, the central ready state, the distinct permission and audio-busy recovery messages and the picker Escape. `people-view.swift`, `dictations-view.swift` and `dictionary-view.swift` hold the empty state and suggestion work. `meetings-view.swift`, `meetings-list-layout.swift` and `meetings-folder-browser.swift` hold the pristine empty library and the compact rail list beside the preview. The dashboard root passes meetings chrome to Time Turner and Vidshots so their bottom action bars draw through `TranscriberActionBar`. Common actions stay always visible and clickable with Command-K as the power path and no common action reachable only through a shortcut menu (CC-9). The six approved boards close through the six 007 board rows written into `../board-ledger.json` (REQ-030).
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready

- [ ] The six approved boards, `AUDIT.md` and `DESIGN-NOTES.md` are read and their board sizes and copy are recorded in `scratch/boards.md`.
- [ ] Child 011 has landed and its `app/design-system/DESIGN.md`, shared search highlight component and token, chart roles, new shared components and A1 component folders at `app/design-system/components/<name>/README.md` are read before the first write, and the 011 foundation commit SHA is recorded in `scratch/011-contract.md` as `foundation=<40 hex commit>`.
- [ ] The baseline gate count, `TEST_FILTERS`, `design-system-baseline.tsv`, the four doc checker outputs and the native menu boundary counts from the 011 foundation SHA are recorded in `scratch/baseline.md`.

### Definition of Done

- [ ] All 29 source requirements, the board ledger requirement REQ-030 and 9 cross-cutting requirements are met and traced to tasks and acceptance rows.
- [ ] Build log carries the fork `ok` line and `build exit=0` under a bound head. Two gate runs pass at or above 3234 tests with zero failures and equal counts.
- [ ] The six approved boards have re-rendered counterparts and a recorded side-by-side check result. `check_set.py` passes with plain `python3`.
- [ ] The six 007 board rows for History, Vidshots, Library, People, Dictation and Rail are complete in `../board-ledger.json`, set equal to the approved source set with source and render hashes, exact viewports, bound code SHA and Pass side-by-side decisions covering REQ-001 to REQ-029.
- [ ] `scripts/done-check.sh` passes every automated leg. Only Manual and VoiceOver rows remain open for the operator.
- [ ] `validate.sh specs/system/010-app-fork-improvements/115-design-review-wave/007-sidebar-empty-and-experimental --strict --no-recursive` prints exactly one `RESULT: PASSED`.
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern

Extend the shared design system first, consume it from each surface view, keep state and pure decisions in testable models beside the views, and verify through tests, renders and doc checkers. No page-local component copies and no raw design literals in counted files.

### Key Components

- **Update badge.** New `TranscriberUpdateBadge` in `design-system/atoms/update-badge.swift` with a `Size` axis of `label` and `indicator`. The Mist capsule stays the sidebar's one update treatment. The label size draws the arrow glyph and word, the indicator size draws the compact mark only. Both carry the same accessible label and value. `SidebarView.settingsFootItem` uses it and reserves the icon and Settings label width first, so the badge drops to its indicator before the label can truncate.
- **Prompt key cap.** `TranscriberKeyCap(glyph:size:)` in `design-system/atoms/key-cap.swift` gains `Size` `inline` (the existing 11 point cap) and `prompt` (the taller cap from the Dictation board, with the raised lip and 6 point radius). `TranscriberShortcutHint` stays inline. `dictations-view.swift` passes the configured dictation key label in the prompt size.
- **Blocker notice.** `TranscriberNotice` in `design-system/molecules/notice.swift` gains `Presentation.blocker`, a raised 472 point card with a leading glyph, title, message and optional primary action. `VidshotsPage` uses it for the off, permission and audio-busy states. Time Turner can reuse it for permission recovery if the existing ambient state calls for it.
- **Sidebar counts and discovery tags.** `SidebarRowAccessory.accessory` keeps the trailing accessory column at a fixed width. `hoveredTab` plus a focus state track hover and keyboard focus so the shortcut hint replaces the count in the same column in both cases. `NewFeatureBadge` reads the observable `NewFeatureDiscovery` and disappears after the destination action marks the feature used. The Settings row tooltip and accessibility value carry the update availability.
- **Time Turner.** `TimeTurnerPage` computes a pristine state from capture off and an empty history store, not from the selected day alone, using the visual memory controller's history availability. In the pristine state the page draws the 55 point header with the "Time Turner" title and "Screen history off" chip, the centered `TimeTurnerSetupCard`, and the bottom action bar, while the date controls, tabs, search and expand controls stay out of the tree. `TimeTurnerSetupCard` in `time-turner-setup-card.swift` composes `TranscriberCard`, `TranscriberListRow`-based explanation rows and a primary button. The card opens the existing `TimeTurnerSetupView` sheet at the introduction step. Cancelling returns focus to the "Set up Time Turner" button through a focus state. On return from setup or permission steps the controller rechecks ambient permission without enabling capture. A populated page keeps its browsing, aligns title, date and capture controls in one row when wide, stacks the date when narrow, and keeps the action bar.
- **Vidshots.** `VidshotsPage` models the visible state as off, permission blocked, audio busy, ready, recording or list. Off, permission and busy read the configured enable flag and the controller state and render the centered title, subtitle and blocker notice. The blocker action opens Settings on the Experimental pane at the Vidshot anchor. Ready puts the primary Start Vidshot in the same central group until the first recording. The action bar content publishes through `MeetingsListChrome`, `chrome.actionsRequest` toggles the panel, and `TranscriberActionPanelState.overlay(root:panel:)` draws it from the currently valid setup or capture command and the shared sidebar rows. Escape in the picker returns to the ready group.
- **Empty states.** `TranscriberEmptyState` stays the one borderless empty component, and `TranscriberCreationActions` in `design-system/molecules/creation-actions.swift` owns the shared New meeting with its Command-N key cap and Import audio pair, with its titles and shortcut, for the empty Meetings library and empty People page. People replaces its local outlined tile and command line with `TranscriberEmptyState`, consumes the shared pair, adds an unnamed-meeting route only when a transcript still holds a generic speaker label with no applied name, and hides scope and sort chips when the collection is truly empty. Dictations replaces its local stack with `TranscriberEmptyState` and an action slot holding the gesture row and Change shortcut. The gesture label reads the configured hotkey and the push-to-talk or toggle wording. Dictionary keeps its layout, adds the suggestions description line and combines the label and switch for VoiceOver, centers the empty state below suggestions and keeps the Import button focus ring and shortcuts.
- **Empty Meetings and compact rail.** `MeetingsView` gains a pristine library branch that merges the results and preview into one content pane, keeps the folder column and folder add action, shows one total, hides unavailable history, sort and scope controls, and restores the saved layout after the first creation. At compact width the browser resolves to one list level and List by default while keeping the explicit Columns choice and horizontal navigation. The compact and preview thresholds in `MeetingsCompactRailLogic` follow the live zoom factor through `TranscriberMetrics` like `DashboardWindowLayout.usesCompactSidebar` and keep an explicit factor overload for tests. The wide branch keeps the compact sort chip below 940 points and reads `MeetingBrowserLogic.emptyStateActions` directly. The list rows draw the title first and the status, folder and duration line below. The preview stays at 243 points at 740 points and hides first when it would squeeze titles. The path bar keeps the whole scope. The footer publishes the count and duration, Open meeting, Ask and Actions through `TranscriberActionBar`.
- **Action bar wiring.** `MeetingsBottomEdge.layout` allows Time Turner and Vidshots to show the action bar without the chat composer taking page space. `dashboard-root-view.swift` hands `meetingsChrome` to both pages. Each page publishes a `MeetingsActionBarContent` whose lead is the privacy note via the bar notice slot, with Ask and Actions on the right. `TranscriberActionPanel` hosts the page actions through the existing overlay and controller. Common actions stay always visible and clickable with Command-K as the power path, no common action is reachable only through a shortcut menu and Return stays reserved for typing (CC-9).
- **Board ledger.** 007 writes its six board rows for History, Vidshots, Library, People, Dictation and Rail into `../board-ledger.json` with `child` set to `007-sidebar-empty-and-experimental`. Each row records the board name, source id and SHA-256 hash from `builds/audit-experimental/project/`, exact viewport (1440x900 for History, Vidshots, Library and People, 740x900 for Dictation and Rail), comparison region, fixture, state, production route, owner, test, rendered PNG path (`24-time-turner`, `25-vidshots`, `03-meetings-empty`, `13-people-empty`, `16-dictations-empty` and `01z-meetings-compact-rail-740`) and SHA-256 hash under `app/assets/screenshots/screens/dark/`, code SHA bound to the rendered code, Pass side-by-side decision and `fixes` naming every requirement id the row covers so REQ-001 to REQ-029 and all 23 findings map across the six rows. Done-check leg 9 verifies the rows.
- **Search boundary.** 007 defines no search highlight. Where a file it edits also holds call sites from the parent ledger, the task touches only the findings and leaves `SearchExcerptHighlight`, `TranscriberMatchCount`, `highlightTerms` and match tint untouched. Any new surface that shows search results uses 011's shared component and token.

### Shared component and docs ledger

All component pages follow 011's A1 layout at `app/design-system/components/<name>/README.md` with its five headings and relative symlinks to the real Swift files and gallery PNG.

| Component | Change | Manifest | README | HTML | Page | Gallery |
|-----------|--------|----------|--------|------|------|---------|
| Update badge | New atom `TranscriberUpdateBadge`, axis `size` `label` and `indicator` | Add | Add `#### Update badge` with five headings | Add `id="update-badge"` | Add `components/update-badge/README.md` | Add `update-badge` shot and index rows |
| Key cap | Add `size` axis `inline` and `prompt` | Update axis and slots | Update `#### Key cap` variants and usage | Refresh `id="key-cap"` specimen | Update `components/key-cap/README.md` | Refresh `key-cap` shot with both sizes |
| Notice | Add `presentation` `blocker` | Update axis and usage | Update Notice entry with the blocker anatomy | Refresh `id="notice"` specimen | Update `components/notice/README.md` | Refresh `notice` shot |
| Empty state | No code change, paired action usage in docs | Keep | Update usage with the two-button and gesture examples | Refresh `id="empty-state"` specimen | Update `components/empty-state/README.md` if usage text changes | Refresh `empty-state` shot if needed |
| Sidebar | Update badge slot uses the new atom | Keep slots | Update `#### Sidebar` update row and focus hint | Refresh `id="sidebar"` specimen | Update `components/sidebar/README.md` | Refresh `sidebar` shot |
| Creation actions | New molecule `TranscriberCreationActions` shared by empty Meetings and People | Add | Add `#### Creation actions` with five headings | Add `id="creation-actions"` | Add `components/creation-actions/README.md` | Add `creation-actions` shot and index rows |

### Data Flow

Sidebar state flows from `appState` and `TranscriberUpdateBadge` is a pure view of the existing update CTA. Time Turner state reads `appState.config.timeTurnerEnabled`, the visual memory catalog history and ambient permission. Vidshots state reads `controller.config.enableFeedbackCapture`, `controller.feedbackCapture` and the pill state blockers. Meetings state reads the meeting library and folder browser settings, with the compact width resolved from the unzoomed window width. No new persistent data is written. The only stored interaction touched is the existing `NewFeatureDiscovery` seen set.

### Ordering Dependencies

- 011 first supplies `DESIGN.md`, the one search highlight component and token, chart roles and any other new shared token.
- 109 supplied the compact overlay surface, presentation model and dismiss layer this child verifies and extends.
- 112 supplied the merged meetings browser, columns, path bar and preview this child makes compact and pristine.
- 008 builds after this child and reads the compact rail and empty library contract before changing the Meetings area.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

1. **Setup** reads the six approved boards and findings, reads 011's landed design system and search highlight, records the 011 foundation commit SHA and the baseline checkers, native menu boundary counts and test floor, and pins every file and line the tasks name.
2. **Implementation** lands the shared component variants and docs first, then the sidebar update row and counts, Time Turner, Vidshots, the empty People, Dictations, Dictionary and Meetings states, the compact rail and overlay contract, action bar wiring, tests and docs.
3. **Verification** runs the build, two full gates, the full screenshot render with the side-by-side board check and the six rows written into `../board-ledger.json`, doc checkers, done-check, strict validator, then the Mistral review of component architecture, code style and comments, with every fix re-verified and committed.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

`DesignReviewExperimentalTests` in `design-review-experimental-tests.swift` covers the pure and view-state decisions: the sidebar update row shrink order and accessibility value, the New tag retirement and count column, the compact rail tooltip and focus ring, Time Turner pristine versus history-present choice, populated header width choice, focus return and permission recheck without enabling, Vidshots blocker states and action panel command, picker Escape, the shared `TranscriberActionPanelState.overlay(root:panel:)` builder and toggle, the empty Meetings, People, Dictations and Dictionary copy and action routes, the unnamed speaker route filtered by applied names against transcript labels, the wide Meetings search band and the compact rail width choice, title-first row content and preview hide order. The existing `ResponsiveSidebarTests`, `SidebarSectionTests`, `SidebarHitAreaTests`, `TimeTurnerFocusZoomTests`, `FeedbackCaptureTranscriptTests`, `PeopleViewModelTests`, `MergedMeetingsBrowserTests` and `DictionaryBrowserTests` are extended where their behavior changes. The design-system suites prove manifest parity, catalog pages, token export and the ratchet. The render suite proves the visual boards, `check_set.py` proves the set links and non-blank pictures and the doc checkers prove the catalog, playbook, convention and README image baselines. Done-check leg 9 proves the six board ledger rows and source and render hashes. Manual and VoiceOver rows require the installed app and stay with the operator.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

- `../011-component-library-and-search-highlight/` supplies the shared design-system components, the search highlight component and token, chart roles and `app/design-system/DESIGN.md`.
- `../006-floating-surfaces/` is the preceding build phase and `../008-meetings-area/` is the next, reading this child's compact rail and empty library contract.
- The landed 109 responsive sidebar overlay, the landed 112 merged meetings browser and the existing design-system components `TranscriberEmptyState`, `TranscriberCard`, `TranscriberListRow`, `TranscriberActionBar`, `TranscriberActionPanel`, `TranscriberPaneHeader`, `TranscriberKeyCap`, `TranscriberNotice` and `TranscriberBadge`.
- The approved boards, `AUDIT.md`, `DESIGN-NOTES.md` and `operator-picks.md` under `/Users/michelkerkmeester/transcriber-recovery/builds/audit-experimental/` and `/Users/michelkerkmeester/transcriber-recovery/proposals/astra-2026-12-19/`.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

Nothing is pushed or installed. The child is a local commit chain on branch `design-007`. Reverting the child commits restores the previous sidebar, Time Turner, Vidshots, empty state, Meetings compact layout and design-system entries. No database write, recording edit, transcript change, folder change or persistent preference migration is part of this packet. The only stored interaction is the existing `NewFeatureDiscovery` seen set, which is additive and does not affect data. Dropping the branch removes the packet entirely.
<!-- /ANCHOR:rollback -->
