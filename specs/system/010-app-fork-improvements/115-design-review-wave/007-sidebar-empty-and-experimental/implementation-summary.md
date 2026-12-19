---
title: "Implementation Summary: Phase 007 sidebar, empty states and experimental surfaces"
description: "The audit-experimental child lands the sidebar update row and counts, Time Turner setup and header, Vidshots blockers and ready state, the empty Meetings, People, Dictations and Dictionary states, the compact Meetings rail, the shared update badge, prompt key cap, blocker notice, creation actions and action panel overlay builder, tests, docs, renders, six board ledger rows and verification records."
trigger_phrases:
  - "sidebar empty states experimental implementation summary"
  - "phase 007 implementation summary"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/115-design-review-wave/007-sidebar-empty-and-experimental"
    last_updated_at: "2026-12-19T22:45:00Z"
    last_updated_by: "design-007"
    recent_action: "Closed the third review fix round with all review findings fixed"
    next_safe_action: "Hand the compact rail and pristine library contract to child 008"
    blockers: []
    key_files:
      - "scratch/build.log"
      - "scratch/gate1.log"
      - "scratch/gate2.log"
      - "scratch/render.log"
      - "scratch/check-set.log"
      - "scratch/side-by-side.md"
      - "scratch/manual.md"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "design-007-build-2026-12-19"
      parent_session_id: null
    completion_pct: 100
    open_questions: []
    answered_questions:
      - "The sidebar Settings row shows the update badge at label size while the whole label fits and drops to the indicator before truncation"
      - "Time Turner with capture off and empty history shows the 564 point setup card, saved history stays browsable"
      - "Vidshots blocked states use the 472 point blocker notice, ready Start keeps the central position"
      - "The compact Meetings rail resolves to one title-first List level beside the 243 point preview and hides the preview before squeezing titles"
---
<!-- SPECKIT_TEMPLATE_SOURCE: impl-summary-core | v2.4 -->
# Implementation Summary: Phase 007 sidebar, empty states and experimental surfaces

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## Status

Done: closed on 2026-12-19 in the design lane at code head 1aa52231187370fc2f67218797a8e73c09cffac8 with three review fix rounds landed, with the wave parent floor met at 3281 tests. Manual checks in the running app and VoiceOver checks are deferred to the operator in `scratch/manual.md`. The six approved boards, 23 findings and four shared component variants are built and proven.

<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:what-built -->
## What was built

### Shared design system

- `app/muesli-native/sources/muesli-native-app/design-system/atoms/muesli-update-badge.swift:11` adds `MuesliUpdateBadge` with the `Size` axis `label` and `indicator`, one accessibility label and value for both sizes and theme roles only. `app/design-system/components/update-badge/README.md` is its five-heading component page with symlinks to the Swift source and the dedicated `update-badge.png` gallery render.
- `app/muesli-native/sources/muesli-native-app/design-system/atoms/muesli-key-cap.swift:12` adds the `prompt` size beside the unchanged `inline` default. `prompt` is the raised cap with a two point lip, `cornerSmall` radius, `callout` text and `listBorder` edge.
- `app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-notice.swift:26` adds `Presentation.blocker` and `app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-notice.swift:236` draws the raised 472 point blocker card with a leading status glyph, semibold title, secondary message and optional primary action.
- `app/design-system/components.json` registers Update badge, the Key cap and Notice axes and Creation actions. `app/design-system/README.md`, `app/design-system/muesli-design-system.html`, the key-cap, notice, empty-state, creation-actions and sidebar component pages, and sections 4 and 5 of `app/design-system/DESIGN.md` document the variants, empty state pairings, update row and compact rail.

### Sidebar, requests REQ-011, REQ-027, REQ-028 and REQ-029

- `app/muesli-native/sources/muesli-native-app/sidebar-order.swift:171` holds `SidebarUpdateRowLogic` and the fixed `SidebarRowAccessory.trailingColumnWidth` at line 151. `SidebarRowAccessory.accessory` at line 156 accepts keyboard focus and returns the same shortcut hint on hover and focus.
- `app/muesli-native/sources/muesli-native-app/design-system/organisms/sidebar-view.swift:601` draws the Settings row with the icon and whole label first and the `MuesliUpdateBadge` at label size, dropping to indicator size inside `ViewThatFits` before the label could truncate. The row announces update availability through its accessibility value and tooltip at line 619 and keeps its Settings destination. `sidebar-view.swift:749` pins the accessory column. `NewFeatureDiscovery` retires each New tag once its destination is visited. `SidebarToggleButton.targetSize` at `sidebar-view.swift:13` is 26 points and the rail tooltips name Show or Hide sidebar with Control-Command-S. The compact overlay keeps its raised 196 point surface, scrim, unchanged detail width, Escape and outside click dismiss, focus return and 760 point restore.

### Time Turner, requests REQ-001, REQ-007, REQ-013 and REQ-014

- `app/muesli-native/sources/muesli-native-app/time-turner-setup-card.swift:13` builds `TimeTurnerSetupCard` from `MuesliCard`, the exact board copy, the three explanation rows with their glyphs and the Set up Time Turner primary action.
- `app/muesli-native/sources/muesli-native-app/time-turner-page.swift:11` holds `TimeTurnerPageLogic` with the pristine rule, header layout and inspection rule. `time-turner-page.swift:128` draws the pristine page with the 55 point header and Screen history off chip, the centered card and the action bar. `time-turner-page.swift:177` rechecks ambient access and returns focus to the setup button on dismiss without enabling capture. `time-turner-page.swift:365` holds the page actions for the Command-K panel.
- `app/muesli-native/sources/muesli-native-app/time-turner-view.swift` omits search and expand controls when a day has nothing to inspect.

### Vidshots, requests REQ-002, REQ-008, REQ-015 and REQ-016

- `app/muesli-native/sources/muesli-native-app/activity-feed-view.swift:442` holds `VidshotsPageLogic` with the off, permission, busy, ready, recording and list states and the exact board copy. `activity-feed-view.swift:543` draws the header with no corner Start when blocked, the centered title and subtitle, the 472 point blocker notice with Open settings to Experimental at the Vidshot anchor, the same central position for Start Vidshot when ready, distinct permission and audio-busy recovery copy and actions, Escape in the picker returning to Start, the action panel with the currently valid command and the bottom action bar with the privacy note, Ask Command-J and Actions Command-K.

### Empty Meetings and compact rail, requests REQ-003, REQ-006, REQ-012, REQ-017, REQ-018, REQ-022 and REQ-023

- `app/muesli-native/sources/muesli-native-app/meetings-list-layout.swift:2310` holds `MeetingsCompactRailLogic` with the 243 point preview, the 424 point minimum list, the preview-before-squeeze threshold at 667, the zoom-scaled `compactDetailWidthThreshold` at line 2319, the live-factor `isCompactWidth` and `showsPreview` overloads at lines 2321 and 2331 with explicit factor forms at lines 2327 and 2335, the title-first row model, the whole-scope path parts and the footer total and commands. `meetings-list-layout.swift:2417` holds `MeetingsEmptyLibraryLogic` for the pristine library and its single footer total, with the shared creation titles owned by `MuesliCreationActions` and no pass-through action wrapper. `meetings-view.swift:1168` calls `MeetingBrowserLogic.emptyStateActions` directly.
- `app/muesli-native/sources/muesli-native-app/meetings-view.swift:2718` draws the pristine library with the 252 point folder column, All meetings selected, Unfiled and the Folders add action beside the single merged empty pane with exact copy, the shared `MuesliCreationActions` pair at line 1174 and no separate Nothing selected pane. `meetings-view.swift:2905` draws the compact rail with the whole-scope path header and view switch, the search row with Last meeting sort and All meetings scope chips, one title-first list level, the 243 point preview when it fits at line 2924 and the footer with the count and duration, Open meeting, Ask and Actions. `meetings-view.swift:2854` draws the shared path header, the wide branch keeps the compact sort chip through `width < rem(940)` at line 1422, and the folder browser checks the live-zoom threshold at line 1410.

### Empty People, Dictations and Dictionary, requests REQ-004, REQ-005, REQ-009, REQ-010, REQ-019, REQ-020, REQ-021, REQ-024, REQ-025 and REQ-026

- `app/muesli-native/sources/muesli-native-app/people-view.swift:13` holds `PeopleEmptyStateLogic`. `people-view.swift:972` draws the shared borderless empty state and line 980 consumes `MuesliCreationActions` for New meeting with Command-N and Import audio, with the unnamed-meeting route filtered by `unnamedSpeakerMeeting(in:speakerNamesByMeeting:)` at line 27 only when a transcript still holds a generic speaker label with no applied name, the local voice sample note and help-only command syntax. `people-view.swift:297` draws the full-width empty People header, line 344 puts the empty state in the table column, and the load task at line 131 returns focus from a speaker route. `PeopleViewModel` stores applied speaker names by meeting at `people-view-model.swift:143`, loads them in `reload()` at line 221 through `DictationStore.speakerDisplayNamesByMeeting()` at `speaker-identity-store.swift:2245`, and the empty state passes them at `people-view.swift:982`.
- `app/muesli-native/sources/muesli-native-app/dictations-view.swift:14` holds `DictationsEmptyStateLogic`. `dictations-view.swift:454` draws Dictate into any text field, Place your cursor where you want the text., the gesture row with the configured binding in the prompt key cap, Change shortcut opening the dictation shortcut setting, missing microphone permission and missing shortcut states, and the No dictations yet footer while metrics, filters and tips stay hidden until a first session.
- `app/muesli-native/sources/muesli-native-app/dictionary-view.swift:23` holds `DictionarySuggestionCopy` and `dictionary-view.swift:38` `DictionaryEmptyCopy`. `dictionary-view.swift:506` puts the short suggestions description beside the label and gives VoiceOver the label, switch value and hint together. `dictionary-view.swift:386` centers the empty state below suggestions with a primary Add word Command-N, a bordered Import dictionary Shift-Command-I with the shared focus ring, and focus return after cancelling the file panel.

### Action bar wiring and search boundary, requests CC-1, CC-2, CC-6, CC-7, CC-9

- `app/muesli-native/sources/muesli-native-app/meetings-list-layout.swift:375` lets Time Turner and Vidshots keep the bottom action bar without the chat composer. `app/muesli-native/sources/muesli-native-app/dashboard-root-view.swift:640` opens the chat window for their Ask and sends Actions to the page panel. `dashboard-root-view.swift:658` hides the Dictations formatting tip while the list is empty.
- No search highlight call site is added. The diff from the foundation contains no added `highlighted`, `highlightTerms`, `snippetText`, `subtitleHighlights`, `searchMatch` or `MuesliMatchCount` line. Search stays with 004, 008, 009, 010 and 011.

### First review fix round

- Panels: Vidshots, Time Turner and the pristine Meetings library present their Command-K panels through `MuesliActionPanelOverlay` with `onQueryChanged` and `onDismiss` instead of private ZStack and `MuesliActionPanel` copies (`activity-feed-view.swift:745`, `time-turner-page.swift:372`, `meetings-view.swift:2833`). The Vidshots copy for the list state now carries Start Vidshot (`activity-feed-view.swift:509`) so the shipped panel names the valid capture command.
- Header: `MuesliPaneHeader` extends to the full-width page header with the leading icon slot, `fixedHeight`, `horizontalInset`, `showsBottomHairline`, `combinesAccessibility` and `trailing` (`design-system/molecules/muesli-pane-header.swift:28`) plus `MuesliPaneHeaderMetrics.pageHeight` 55 and `pageInset` 24 (`:17`). Dictations (`dictations-view.swift:188`), People (`people-view.swift:299`), Vidshots (`activity-feed-view.swift:594`) and pristine Time Turner (`time-turner-page.swift:137`) consume it. The Time Turner status chip uses the shared `MuesliBadge` and the shared header supplies the `paneTitle` role.
- Dead logic: removed `SidebarUpdateRowLogic.BadgeSize`, `badgeSize` and `fitsIndicator` (`sidebar-order.swift:172`), `TimeTurnerPageLogic.HeaderLayout`, `headerLayout` and the unused `headerHeight` with `singleRowMinimumWidth` wired into the ViewThatFits row (`time-turner-page.swift:45,248`), `VidshotsPageLogic.presentationAfterPickerDismissal` and `actionPanelCommands` (`activity-feed-view.swift:442`), `PeopleEmptyStateLogic.Route`, `routes` and `hidesScopeAndSort` (`people-view.swift:13`) and `DictionarySuggestionCopy.accessibilityLabel(isOn:)`, `DictionaryEmptyCopy.focusRingWidth` and `actionShortcuts` (`dictionary-view.swift:23,34`). `DesignReviewExperimentalTests` asserts the decision paths the views run, including `sharedPanelsAndPageHeaders` (`design-review-experimental-tests.swift:575`).
- Docs and anchors: `app/design-system/components/pane-header/README.md` and `app/design-system/DESIGN.md` describe the page header form and shared overlay ownership, `components.json` records the trailing slot and the HTML catalogue entry matches. The feature catalog anchors and the generated metadata are refreshed.

### Second review fix round

- Zoom-aware compact rail: `MeetingsCompactRailLogic` names `compactDetailWidthThreshold` at `meetings-list-layout.swift:2319` and scales both it and the preview threshold through `MuesliMetrics(factor:).rem` at lines 2327 and 2335, with live-factor `isCompactWidth(detailWidth:)` and `showsPreview(detailWidth:)` wrappers at lines 2321 and 2331 so the calls at `meetings-view.swift:1410` and `meetings-view.swift:2924` follow the live zoom factor like `DashboardWindowLayout.usesCompactSidebar`. The 200 percent Meetings render `01c-meetings-chat-panel-200.png` now resolves to the compact rail with the preview hidden.
- Shared creation actions: new `app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-creation-actions.swift:12` declares `MuesliCreationActions` with `newMeetingTitle`, `importAudioTitle` and `newMeetingShortcut` owned once, a primary New meeting carrying its Command-N key cap, a secondary Import audio, the disabled state while recording and the quick-note and transcript-import hints. Empty People (`people-view.swift:974`) and the pristine Meetings library (`meetings-view.swift:1174`) consume it with no page-local button pair, and the pristine action panel titles read the shared copy at `meetings-view.swift:2834` while `MeetingsBottomEdge.newMeetingShortcut` aliases the shared shortcut at `meetings-list-layout.swift:337`. The duplicated `newMeetingTitle` and `importAudioTitle` members are removed from `PeopleEmptyStateLogic` and `MeetingsEmptyLibraryLogic`.
- Design-system records: `components.json:697` registers Creation actions with its README anchor, HTML anchor, component page and `creation-actions` gallery. `app/design-system/components/creation-actions/README.md` carries the five headings and symlinks to the Swift source and gallery, the HTML catalogue and README entry document the component, `DESIGN.md:130` names it in the empty-state contract and the compact rail note names the zoom-scaled thresholds. The changelog, architecture note and people-page and meetings-screen catalog entries name the shared pair and threshold semantics, with the shifted catalog anchors refreshed to violations 0.
- Tests: `DesignReviewExperimentalTests.compactRailSingleListLevel` at `design-review-experimental-tests.swift:376` and `compactRailHidesPreviewBeforeTitles` at line 403 prove both thresholds at factors 1 and 2 and the named constant, and `emptyStatesShareCreationActions` at line 453 proves both pages consume the shared molecule with no page-local copy or duplicated logic members. The screenshot fixture `creation-actions` at `screenshot-reference-render-tests.swift:2604` draws the pair at rest and with New meeting disabled.

### Third review fix round

- Shared overlay builder: `MuesliActionPanelState.overlay(root:panel:)` at `design-system/organisms/muesli-action-panel.swift:363` builds the Command-K overlay from a page's root sections, resolving the page, query and selection through the state and routing a chosen row back through `run`, and `toggle()` at `:274` flips the panel for the action bar and shortcut. Vidshots (`activity-feed-view.swift:564`), Time Turner (`time-turner-page.swift:131` and `:223`) and the pristine Meetings library (`meetings-view.swift:2730`) consume it, with the page-local `actionPanelOverlay`, `simpleActionPanelOverlay` and duplicate `togglePanel` functions deleted.
- Unnamed speaker route: `PeopleEmptyStateLogic.unnamedSpeakerMeeting(in:speakerNamesByMeeting:)` at `people-view.swift:27` checks the transcript's generic speaker labels against the applied names resolved by `SpeakerNameLayer.displayName`, so a meeting whose speakers are all named or whose transcript holds no generic label is skipped. `PeopleViewModel` reads the applied names grouped by meeting through `DictationStore.speakerDisplayNamesByMeeting()` at `speaker-identity-store.swift:2245` and stores them at `people-view-model.swift:143` for `people-view.swift:982`.
- Search band and actions: `meetings-view.swift:1422` restores `searchRow(compact: width < rem(940))` in the wide branch so the compact sort chip covers the band below 940 points, and `meetings-view.swift:1168` calls `MeetingBrowserLogic.emptyStateActions` directly after removing the pass-through `MeetingsEmptyLibraryLogic.actions` wrapper at `meetings-list-layout.swift:2417`.
- Docs and tests: `app/design-system/DESIGN.md:132` and `app/design-system/components/action-panel/README.md` document the shared builder, toggle and overlay assembly, and the architecture note, changelog and shifted catalog entries align. `DesignReviewExperimentalTests.sharedPanelsAndPageHeaders` at `design-review-experimental-tests.swift:628`, `emptyPeopleUnnamedMeetingRoute` at `:480` and `emptyMeetingsSharesActionsAndCompactSearchBand` at `:333` plus `PeopleViewModelTests.modelReadsAppliedSpeakerNames` at `people-view-model-tests.swift:229` cover the round.

### Tests, docs, renders and ledger

- `app/muesli-native/tests/muesli-tests/design-review-experimental-tests.swift` holds `DesignReviewExperimentalTests` with the 41 named tests and `PeopleViewModelTests` adds `modelReadsAppliedSpeakerNames`, at `scripts/fork.sh` `TEST_FILTERS`.
- Feature catalog entries for sidebar, sidebar overlay, updates, Time Turner, Vidspot gallery, Dictations history, Dictionary suggestions, People, Meetings screen and folder browser are updated with anchors at violations 0. The manual testing playbook adds the design wave checks with scenarios at violations 0. `app/changelog/v0.1.1.0.md` and `app/ARCHITECTURE.md` name the changes. Convention violations are 0 and README images pass.
- Renders are redrawn with the repo harness: 187 screen states and 87 component galleries, including `01z-meetings-compact-rail-740.png`, `update-badge.png` and `creation-actions.png`. The first review round re-took `24-time-turner.png`, `25-vidshots.png`, `03-meetings-empty.png`, `13-people-empty.png`, `16-dictations-empty.png` and the `pane-header.png` gallery. The second review round re-took `01c-meetings-chat-panel-200.png`, `01s-sidebar-compact-rail-600.png`, `01t-sidebar-compact-overlay-600.png`, `01w-browser-rail.png`, `01z-meetings-compact-rail-740.png`, `03-meetings-empty.png`, `13-people-empty.png` and the `creation-actions.png` gallery. The third review round re-took `24-time-turner.png`, `25-vidshots.png`, `03-meetings-empty.png`, `13-people-empty.png` and the `action-panel.png` gallery, with the four screen pictures byte-identical to the previous round. Indexes and contact sheets are regenerated with Head 1aa52231187370fc2f67218797a8e73c09cffac8 and `check_set.py` prints `RESULT: PASS` over 274 pictures.
- `specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json` gains the six 007 rows for History, Vidshots, Library, People, Dictation and Rail with source and render SHA-256 hashes, exact viewports, bound code SHA, Pass side-by-side decisions and fixes covering REQ-001 to REQ-029 while preserving the four 011 rows. The third review round rebinds the six rows to code SHA 1aa52231187370fc2f67218797a8e73c09cffac8 and the current render hashes, with the Library and People routes naming `MuesliCreationActions` and the Rail route naming the zoom-scaled thresholds.

<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:verification -->
## Verification

- Build: `scratch/build.log` starts with `head=1aa52231187370fc2f67218797a8e73c09cffac8`, prints the fork `ok` line and ends `build exit=0`.
- Gate 1: `scratch/gate1.log` head `1aa52231187370fc2f67218797a8e73c09cffac8`, `Test run with 3281 tests in 300 suites passed`, zero failures, `gate exit=0 seconds=167`.
- Gate 2: `scratch/gate2.log` head `1aa52231187370fc2f67218797a8e73c09cffac8`, `Test run with 3281 tests in 300 suites passed`, zero failures, `gate exit=0 seconds=83`.
- Render: `scratch/render.log` binds the code head, prints `SCREENSHOT-RENDER wrote 5 pictures` for the re-taken `24-time-turner`, `25-vidshots`, `03-meetings-empty`, `13-people-empty` and `action-panel` gallery, and `render exit=0` with no recorded issue. `scratch/check-set.log` prints `RESULT: PASS` with plain python3 over 274 pictures, no blank and no missing link. `scratch/side-by-side.md` records the six board comparisons.
- `scripts/done-check.sh` automated legs pass, with only the Manual and VoiceOver rows in `scratch/manual.md` open for the operator.
- Validator: `validate.sh` on this packet with `--strict --no-recursive` prints one `RESULT: PASSED` with Errors 0 and Warnings 0.
- Mistral review: `scratch/mistral-review.md` records the component architecture, code style and comment reviews with zero open findings after the fixes.

<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:manual -->
## Operator manual and VoiceOver rows

The seven rows in `scratch/manual.md` need the installed Skilled Transcriber build when nothing is recording: compact overlay Tab containment and Escape or outside dismiss, focus return and 760 point restore, the Settings update row announcement, Time Turner setup focus and permission recheck without enabling capture, Vidshots blockers and picker Escape, the empty state buttons and keys, and the VoiceOver readings for the update row, Dictation gesture, Dictionary suggestions and truncation notices. They stay open for the operator.

<!-- /ANCHOR:manual -->

---

<!-- ANCHOR:integrator -->
## Integrator requests

- Register the 007 status as Done in the parent `115-design-review-wave/spec.md` phase map at the code commit, leave the 011 row as landed.
- Keep the six 007 rows in `board-ledger.json` with the four 011 rows when merging other children.
- Preserve the shared design-system additions in `components.json`, the README and HTML entries, `DESIGN.md`, the update-badge and creation-actions folders and design-system docs when resolving merges with 011 and later children.
- Readers of the compact rail and pristine library contract in 008 should consume `MeetingsCompactRailLogic` and `MeetingsEmptyLibraryLogic` from `meetings-list-layout.swift`, the shared `MuesliCreationActions` creation pair, the shared `MuesliActionPanelState.overlay(root:panel:)` builder and the landed renders `01z-meetings-compact-rail-740.png`, `03-meetings-empty.png`, `01s-sidebar-compact-rail-600.png` and `01t-sidebar-compact-overlay-600.png`.
- Keep `MuesliActionPanelState.overlay(root:panel:)` and `toggle()` in the shared action panel, and keep `DictationStore.speakerDisplayNamesByMeeting()` for readers that need applied speaker names grouped by meeting.
- The catalog anchor lines shifted in touched files are refreshed to violations 0, below the planning baseline of 40, and the playbook is at 0.

<!-- /ANCHOR:integrator -->

---

<!-- ANCHOR:how-delivered -->
## How It Was Delivered

The shared variants, sidebar work, Time Turner, Vidshots, empty states, compact rail, tests, design-system docs and the test catalog landed in commits 6d00114ef52c28eeeb8c6af236a17f88e40e363b and e4fb98c24172b2e83839109b5ab93ddd57c7009c on branch bd-007 from the 011 foundation commit c15b6179ad05baff023bf8b5a7064246c2f98e87. The renders, indexes and contact sheets landed in commits 537f7ee8bb863f698e340c04e9f72f2373d46d12 and 7edf1839fc8c49862628645eda52c1ab594ddec6. The packet records, board ledger rows and verification logs landed in the closing records commit. The first review fix round landed in code commit cebd9d757c727fe7f2c62fb110eb3e91c826583c with its refreshed renders, ledger bindings, logs and records in the review records commit. The second review fix round landed in code commit 330d6f3a7917f223651a9f1cc0834d74c049e99d with its re-taken renders, rebased ledger rows, verification logs and records in the follow-up records commit. The third review fix round landed in code commit 1aa52231187370fc2f67218797a8e73c09cffac8 with its refreshed renders, rebased ledger rows, verification logs and records in the final follow-up commit. Every commit carries the packet Spec trailer and a body. The build ran in the bd-007 cache, the two gate runs ran in the recovery app cache, and the renders ran in the bd-007 render cache.

<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:decisions -->
## Key Decisions

- `MuesliUpdateBadge` is the one update capsule with `label` and `indicator` sizes. The Settings row reserves the icon and whole label first and drops the badge to the indicator before truncating.
- Time Turner shows the pristine 564 point setup card only while capture is off and the history store has no saved moments. Any saved history keeps browsing, and permissions recheck on return without enabling capture.
- Vidshots uses the shared `MuesliNotice` blocker presentation for recording off, missing permissions and a busy microphone, with distinct copy and remedies, and keeps Start Vidshot in the central position once ready.
- Empty Meetings, People, Dictations and Dictionary reuse `MuesliEmptyState` and `MuesliKeyCap` prompt size, and the empty Meetings and People pages consume `MuesliCreationActions` for the New meeting with Command-N and Import audio pair with its titles and shortcut owned once. The compact Meetings rail resolves to one title-first List level beside the 243 point preview, hides the preview before squeezing titles and honors an explicit Columns pick with horizontal navigation, with its compact and preview thresholds scaling through `MuesliMetrics` with the live zoom factor.
- `MuesliPaneHeader` owns both the detail pane header and the full-width 55 point page header with its leading icon, bottom hairline and trailing chip or control slot. The empty Dictations, People, Vidshots and pristine Time Turner pages consume it, and the Time Turner chip uses `MuesliBadge`.
- Vidshots, Time Turner and the pristine Meetings library present their Command-K panels through `MuesliActionPanelState.overlay(root:panel:)` at `design-system/organisms/muesli-action-panel.swift:363`, which resolves the page, query and selection from the root sections and routes the chosen row back through the state. `toggle()` owns the action bar and shortcut flip. The page tests assert the shipped view paths rather than parallel width or command math.
- The empty People route opens a meeting only when its transcript still holds a generic speaker label that no applied speaker name resolves, using the applied names `PeopleViewModel` loads through `DictationStore.speakerDisplayNamesByMeeting()`. Named meetings and transcripts without generic labels are skipped.
- No search highlight call site is added. The existing 004, 008, 009, 010 and 011 call sites stay untouched.

<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

- The seven operator Manual and VoiceOver rows in `scratch/manual.md` await an installed build and are not ticked.
- The render fixtures draw the New tags from the shared discovery state left by the harness order, so the selected fixture tab can still show its New tag in a still capture where the board render starts clean. The tag retirement itself is covered by `DesignReviewExperimentalTests.sidebarNewTagRetiresAfterVisit`.
- The pending update capsule is proven in render `23e-sidebar-settings-update` because the empty library fixture of `03-meetings-empty` carries no queued update.
- The compact rail gate runs prove the thresholds at factors 1 and 2 headless. The installed app manual check for the 200 percent zoomed Meetings window stays with the operator in `scratch/manual.md`.

<!-- /ANCHOR:limitations -->
