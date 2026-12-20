---
title: "Tasks: Phase 007: sidebar, empty states and experimental surfaces"
description: "Ordered tasks for the audit-experimental child: read the boards and 011 first, land shared components and docs, build the sidebar, Time Turner, Vidshots, empty states and compact rail, verify with renders, build, two gates, done-check, validator and the Mistral review."
trigger_phrases:
  - "sidebar empty states experimental tasks"
  - "time turner setup card tasks"
  - "vidshots blocked reason tasks"
  - "compact meetings rail tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 007: sidebar, empty states and experimental surfaces

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:notation -->
## Task Notation

| Prefix | Meaning |
|--------|---------|
| `[ ]` | Open, planned for the build lane |
| `[x]` | Done, with the evidence named on the line |
| `[O]` | The operator's, in the installed app |

**Task Format**: `T### Description (file path). Verify: <command> prints <expected output>`
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Read the six approved audit-experimental boards, `AUDIT.md`, `DESIGN-NOTES.md` and `operator-picks.md`, and record the board sizes, copy and finding ids (`/Users/michelkerkmeester/muesli-recovery/builds/audit-experimental/`). Verify: `ls` shows `History.dc.html`, `Vidshots.dc.html`, `Library.dc.html`, `People.dc.html`, `Dictation.dc.html` and `Rail.dc.html`, and `rg -o '\*\*[A-Za-z][0-9]\*\*' AUDIT.md | sort -u | wc -l` prints 23. Evidence: scratch/boards.md lists the six boards, sizes, copy and findings.
- [x] T002 Read the landed 011 design-system contract before any write: `app/design-system/DESIGN.md`, the shared search highlight component and token, the chart roles, new tokens, the A1 component folder layout at `app/design-system/components/<name>/README.md` with relative symlinks, `components.json`, `README.md`, `muesli-design-system.html` and the component pages, then record the 011 foundation commit SHA the build forks from with one `foundation=<40 hex commit>` line and the landed component and token symbols used by this child in `scratch/011-contract.md` (`specs/system/010-app-fork-improvements/115-design-review-wave/007-sidebar-empty-and-experimental/scratch/011-contract.md`). Verify: `sed -n 's/^foundation=//p' specs/system/010-app-fork-improvements/115-design-review-wave/007-sidebar-empty-and-experimental/scratch/011-contract.md | grep -Eqx '[0-9a-f]{40}'` exits 0, `scratch/011-contract.md` names the landed component and token symbols used by this child, and `rg` finds the shared highlight symbol in the design-system sources. Evidence: scratch/011-contract.md records foundation=c15b6179ad05baff023bf8b5a7064246c2f98e87 and the consumed names.
- [x] T003 Capture the baseline from the recorded 011 foundation commit: current head, `scripts/fork.sh` `TEST_FILTERS`, `design-system-baseline.tsv`, test floor, the four doc checker outputs (`app/fork/conversion/`) and the native menu boundary counts read from that SHA. Verify: `scratch/baseline.md` records the foundation SHA, the four counts and the native menu boundary counts, and `rg -n 'TEST_FILTERS' scripts/fork.sh` resolves. Evidence: scratch/baseline.md records the floor, TEST_FILTERS, baseline and checker counts.
- [x] T004 Re-pin every file and line named in `spec.md` and `plan.md` in the current tree. Verify: every path in the Files to Change table resolves and `rg -n` finds the cited symbols in `sidebar-view.swift`, `time-turner-page.swift`, `time-turner-view.swift`, `activity-feed-view.swift`, `people-view.swift`, `dictations-view.swift`, `dictionary-view.swift`, `meetings-view.swift` and `meetings-list-layout.swift`. Evidence: every named path resolves, sidebar-view.swift in the design-system organisms tier.
- [x] T005 Confirm the search highlight ledger boundary for this child. Verify: `rg -n -i 'highlight|searchMatch|tint' app/muesli-native/sources` has no call site owned by 007 in the parent ledger and `scratch/search-boundary.md` lists the 004 and 008 call sites in the shared files this child edits. Evidence: scratch/search-boundary.md records the 004 and 008 call sites left untouched.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T006 Create the shared `MuesliUpdateBadge` atom with the `Size` axis of `label` and `indicator`, an arrow glyph, one accessibility label and value for both sizes, and theme-role styling only (`app/muesli-native/sources/muesli-native-app/design-system/atoms/muesli-update-badge.swift`). Verify: `swift test --package-path app/muesli-native --filter DesignSystemManifestTests` prints zero parity findings after the manifest entry lands and `rg -n 'struct MuesliUpdateBadge'` resolves. Evidence: DesignSystemManifestTests and DesignReviewExperimentalTests.sidebarUpdateRowKeepsLabelWhole pass.
- [x] T007 Add the `prompt` size to `MuesliKeyCap` while keeping `inline` as the default for every existing caller, using theme roles for fill, edge, lip and radius (`app/muesli-native/sources/muesli-native-app/design-system/atoms/muesli-key-cap.swift`). Verify: the key-cap component tests and `DesignSystemConventionTests` pass and no existing call site needs a new argument. Evidence: DesignSystemManifestTests, key-cap component tests and DesignReviewExperimentalTests.emptyDictationsKeyMatchesBinding pass.
- [x] T008 Add `Presentation.blocker` to `MuesliNotice` as the raised blocker card with leading glyph, title, message and optional primary action (`app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-notice.swift`). Verify: the notice component tests cover the blocker rendering and the manifest parity test sees the new presentation value. Evidence: notice component tests and DesignReviewExperimentalTests.vidshotsBlockedOpensExperimental pass.
- [x] T009 Update the design-system manifest, README entries, HTML catalogue, component folder READMEs and gallery shots for Update badge, Key cap, Notice, Empty state usage and Sidebar (`app/design-system/components.json`, `README.md`, `muesli-design-system.html`, `components/update-badge/README.md`, `components/key-cap/README.md`, `components/notice/README.md`, `components/empty-state/README.md`, `components/sidebar/README.md`, `screenshot-reference-render-tests.swift`). Keep each page in the 011 A1 component folder layout with its five headings and relative symlinks to the Swift files and gallery PNG. Verify: `DesignSystemManifestTests`, `DesignSystemCatalogTests` and `DesignSystemComponentsTests` pass with the new `update-badge` shot linked in the component index and contact sheet, and `test -f app/design-system/components/update-badge/README.md` exits 0. Evidence: DesignSystemCatalogTests passes with components/update-badge/README.md and its two symlinks and gallery.
- [x] T010 Add any shared theme role the new components need to `app/design-system/tokens/muesli-theme.swift` and keep component-local metrics in their design-system files, then regenerate the token export. Verify: `MUESLI_WRITE_TOKENS=1 swift test --package-path app/muesli-native --filter DesignTokenExportTests` and a plain `DesignTokenExportTests` run pass with `tokens.json` matching. Evidence: DesignTokenExportTests passes with no new token needed and unchanged tokens.json.
- [x] T011 Update the design-system style reference sections this child touches in `app/design-system/DESIGN.md`: component tiers, key cap prompt size, notice blocker, update badge, empty state action pairings, sidebar update row and compact rail notes, and point at the 011 component folders `components/update-badge/README.md`, `components/key-cap/README.md` and `components/notice/README.md`. Verify: the updated sections name the new components and their component folder README paths and `rg` finds no stale flat component list. Evidence: app/design-system/DESIGN.md names the three variants and the compact rail.
- [x] T012 Rework the sidebar Settings row to use `MuesliUpdateBadge`, reserve the icon and whole label first, shrink the badge to its indicator before any label truncation and announce availability on the row through accessibility label or value and tooltip while keeping the click destination (`app/muesli-native/sources/muesli-native-app/sidebar-view.swift`). Verify: `DesignReviewExperimentalTests.sidebarUpdateRowKeepsLabelWhole`, `sidebarUpdateAnnouncesAvailability` pass and the `23e-sidebar-settings-update` render shows one line. Evidence: sidebarUpdateRowKeepsLabelWhole, sidebarUpdateAnnouncesAvailability and render 23e show the one-line row.
- [x] T013 Keep the sidebar count column at a stable width when hover reveals the shortcut, expose the same hint on keyboard focus and retire each New tag after its destination is visited (`app/muesli-native/sources/muesli-native-app/sidebar-view.swift`, `new-feature-badge.swift`, `sidebar-order.swift`). Verify: `DesignReviewExperimentalTests.sidebarCountColumnStableOnHoverAndFocus` and `sidebarNewTagRetiresAfterVisit` pass. Evidence: sidebarCountColumnStableOnHoverAndFocus and sidebarNewTagRetiresAfterVisit pass.
- [x] T014 Keep the 68 point rail and 196 point compact overlay and complete the overlay contract: named tooltips on hover and focus, 2 point focus ring, Show and Hide sidebar with Control-Command-S revealed on focus, 26 point overlay toggle target, Escape and outside click dismiss without activating the dimmed meeting, Tab stays inside, focus returns to the rail toggle and the remembered wide choice restores at 760 points (`app/muesli-native/sources/muesli-native-app/sidebar-view.swift`, `dashboard-sidebar-presentation.swift`, `dashboard-sidebar-overlay.swift`). Verify: `ResponsiveSidebarTests` and `DesignReviewExperimentalTests.compactRailTooltipAndFocusRing` and `DesignReviewExperimentalTests.compactOverlayFocusAndDismissContract` pass and the `01t` render keeps its geometry. Evidence: compactOverlayFocusAndDismissContract, compactRailTooltipAndFocusRing and ResponsiveSidebarTests pass.
- [x] T015 Add the pristine Time Turner state: capture off and empty history show the 564 point setup card with the exact board copy and three explanation rows, the header title and Screen history off chip, no date controls, tabs, search or expand controls, and saved days stay browsable whenever history exists (`app/muesli-native/sources/muesli-native-app/time-turner-page.swift`, `time-turner-view.swift`, `time-turner-setup-card.swift`). Verify: `DesignReviewExperimentalTests.timeTurnerSetupCardForEmptyHistory` and `timeTurnerHistoryKeepsBrowsing` pass and the `24-time-turner` render matches the History board. Evidence: timeTurnerSetupCardForEmptyHistory and render 24-time-turner match the History board.
- [x] T016 Rework the populated Time Turner header so title, date and capture controls share one row when wide, the date stacks only when needed and the four-level stack above the card is gone (`app/muesli-native/sources/muesli-native-app/time-turner-page.swift`). Verify: `DesignReviewExperimentalTests.timeTurnerPopulatedHeaderAlignment` passes at a wide and a narrow width and the populated render shows one row. Evidence: timeTurnerPopulatedHeaderAlignment passes at wide and narrow widths.
- [x] T017 Wire the Time Turner bottom action bar through the dashboard chrome, make setup the first content action, return focus to Set up Time Turner on cancel and recheck permissions on return without enabling capture (`app/muesli-native/sources/muesli-native-app/time-turner-page.swift`, `time-turner-view.swift`, `dashboard-root-view.swift`, `meetings-list-layout.swift`). Verify: `DesignReviewExperimentalTests.timeTurnerActionBarAndFocusReturn` and `timeTurnerPermissionRecheckDoesNotEnable` pass and the app bar shows the privacy note, Ask Command-J and Actions Command-K. Evidence: timeTurnerActionBarAndFocusReturn and timeTurnerPermissionRecheckDoesNotEnable pass.
- [x] T018 Build the Vidshots disabled state: centered "Record a Vidshot" title and subtitle, the 472 point blocker card with "Vidshot is off", "Turn it on in Settings under Experimental." and "Open settings" opening Settings on the Experimental pane at the Vidshot setting, no dim corner Start, and the bottom action bar with the privacy note, Ask and Actions (`app/muesli-native/sources/muesli-native-app/activity-feed-view.swift`, `dashboard-root-view.swift`, `meetings-list-layout.swift`). Verify: `DesignReviewExperimentalTests.vidshotsBlockedOpensExperimental` and `vidshotsActionBarShowsPrivacyAskActions` pass and the `25-vidshots` render matches the Vidshots board. Evidence: vidshotsBlockedOpensExperimental and vidshotsActionBarShowsPrivacyAskActions pass, render 25-vidshots matches.
- [x] T019 Add the Vidshots ready state and recovery variants: enabled with no recording places Start Vidshot in the same central position, the copy explains microphone narration and the window or region choice, missing permissions and another activity using audio each get their own recovery message and action, the action panel offers the currently valid setup or capture command and Escape in the picker returns to Start (`app/muesli-native/sources/muesli-native-app/activity-feed-view.swift`, `feedback-capture-pill-state.swift`, `feedback-capture-picker.swift`). Verify: `DesignReviewExperimentalTests.vidshotsReadyStartIsCentral`, `vidshotsBlockersDifferByCause`, `vidshotsActionPanelValidCommand` and `vidshotsPickerEscapeReturnsToStart` pass. Evidence: vidshotsReadyStartIsCentral, vidshotsBlockersDifferByCause, vidshotsActionPanelValidCommand and vidshotsPickerEscapeReturnsToStart pass.
- [x] T020 Rework the pristine Meetings library: merge results and preview into one pane, keep the 252 point folder column with All meetings selected, Unfiled and the Folders add action, show one "0 meetings" total, the exact empty copy and primary New meeting with Command-N key cap plus secondary Import audio, offer Clear filters on a filtered miss, hide unavailable back, forward, sort and scope tools, keep Command-N outside text fields and restore the selected layout or saved view after creation (`app/muesli-native/sources/muesli-native-app/meetings-view.swift`, `meetings-list-layout.swift`). Verify: `DesignReviewExperimentalTests.emptyMeetingsSinglePane`, `emptyMeetingsActionsAndShortcut`, `emptyMeetingsFilteredMissOffersClearFilters` and `emptyMeetingsHidesUnavailableTools` pass and the `03-meetings-empty` render matches the Library board. Evidence: emptyMeetingsSinglePane, emptyMeetingsActionsAndShortcut, emptyMeetingsFilteredMissOffersClearFilters and emptyMeetingsHidesUnavailableTools pass, render 03-meetings-empty matches.
- [x] T021 Build the compact Meetings rail layout: at compact width show one list level beside the 243 point preview at 740 points, resolve List by default while keeping an explicit Columns choice with horizontal navigation, show the header path "Meetings" then "All meetings", the 50 point search row with its placeholder, the Last meeting sort chip and All meetings scope chip through `MuesliActionPanel`, title-first rows with status, folder and duration below, hide the preview before squeezing titles and keep active recordings identifiable (`app/muesli-native/sources/muesli-native-app/meetings-view.swift`, `meetings-list-layout.swift`, `meetings-folder-browser.swift`). Verify: `DesignReviewExperimentalTests.compactRailTitleFirstRows`, `compactRailSingleListLevel`, `compactRailExplicitColumnsHorizontal` and `compactRailHidesPreviewBeforeTitles` pass and the new 740 by 900 render matches the Rail board. Evidence: compactRailTitleFirstRows, compactRailSingleListLevel, compactRailExplicitColumnsHorizontal and compactRailHidesPreviewBeforeTitles pass, render 01z-meetings-compact-rail-740 matches.
- [x] T022 Make the compact Meetings footer drop duplicate scope context first, keep the whole scope in the path without a leading ellipsis and show count and duration, Open meeting with Return, Ask Command-J and Actions Command-K through `MuesliActionBar` (`app/muesli-native/sources/muesli-native-app/meetings-view.swift`, `meetings-folder-browser.swift`, `meetings-list-layout.swift`). Verify: `DesignReviewExperimentalTests.compactRailPathKeepsScope` and `compactRailFooterCommands` pass and the Render shows the footer as the board draws it. Evidence: compactRailPathKeepsScope and compactRailFooterCommands pass.
- [x] T023 Rework empty People to the shared borderless `MuesliEmptyState` with the exact copy, primary New meeting with Command-N key cap and secondary Import audio, a route to a meeting with unnamed speakers when transcripts exist, the local voice sample note, no outlined icon tile, sort or scope chips in the truly empty state, no CLI command in the body, a filter reset on populated lists and keyboard activation with focus return from a speaker route (`app/muesli-native/sources/muesli-native-app/people-view.swift`). Verify: `DesignReviewExperimentalTests.emptyPeopleStartingPoints`, `emptyPeopleUnnamedMeetingRoute`, `emptyPeopleHidesSortAndScope` and `emptyPeopleKeyboardAndFocusReturn` pass and the `13-people-empty` render matches the People board. Evidence: emptyPeopleStartingPoints, emptyPeopleUnnamedMeetingRoute, emptyPeopleHidesSortAndScope and emptyPeopleKeyboardAndFocusReturn pass, render 13-people-empty matches.
- [x] T024 Rework empty Dictations to the shared `MuesliEmptyState` with the gesture row and prompt key cap reading the configured binding and hold or press and release wording, Change shortcut opening the dictation shortcut setting, no counts, filters or formatting tip before the first dictation, distinct missing shortcut and missing microphone permission states and the footer "No dictations yet" with Ask and Actions (`app/muesli-native/sources/muesli-native-app/dictations-view.swift`, `design-system/atoms/muesli-key-cap.swift`). Verify: `DesignReviewExperimentalTests.emptyDictationsShowsHoldAndRelease`, `emptyDictationsKeyMatchesBinding`, `emptyDictationsChangeShortcutRoute` and `emptyDictationsMissingStates` pass and the `16-dictations-empty` render matches the Dictation board. Evidence: emptyDictationsShowsHoldAndRelease, emptyDictationsKeyMatchesBinding, emptyDictationsChangeShortcutRoute and emptyDictationsMissingStates pass, render 16-dictations-empty matches.
- [x] T025 Update the Dictionary suggestions row to explain near its label what turning suggestions on does and expose the label with the switch value and hint to VoiceOver, center the empty Dictionary state below suggestions, give Import a visible focus ring as a button and let Command-N and Shift-Command-I invoke the same actions as the controls with focus return after cancellation (`app/muesli-native/sources/muesli-native-app/dictionary-view.swift`, `dictionary-browser-views.swift`). Verify: `DesignReviewExperimentalTests.dictionarySuggestionsExplainAndAnnounce` and `dictionaryEmptyCenteredAndKeyboardActions` pass and the `18-dictionary-empty` render shows the centered state below suggestions. Evidence: dictionarySuggestionsExplainAndAnnounce and dictionaryEmptyCenteredAndKeyboardActions pass, render 18-dictionary-empty matches.
- [x] T026 Verify the search highlight boundary in every touched shared file and consume the 011 shared highlight and count style if any new surface shows search results (`app/muesli-native/sources/muesli-native-app/`). Verify: `git diff "$(sed -n 's/^foundation=//p' specs/system/010-app-fork-improvements/115-design-review-wave/007-sidebar-empty-and-experimental/scratch/011-contract.md)" -- app/muesli-native/sources` shows no added `highlighted`, `highlightTerms`, `snippetText`, `subtitleHighlights`, `searchMatch` or `MuesliMatchCount` use from this child, and the 011 highlight tests pass. Evidence: diff from the foundation adds no private highlight, tint, helper or count use.
- [x] T027 Update the docs the change touches: feature catalog and manual testing playbook entries for the sidebar, sidebar overlay, updates, Time Turner, Vidshots gallery and capture, Dictations history and hotkey, Dictionary suggestions, People page, Meetings screen, folder browser and empty states, plus `app/changelog/v0.1.1.0.md`, `app/ARCHITECTURE.md` and the catalog anchors its edits shift (`app/feature-catalog/`, `app/manual-testing-playbook/`, `app/changelog/v0.1.1.0.md`, `app/ARCHITECTURE.md`). Verify: `check_playbook_scenarios.py` prints `violations=0`, `convention_check.py` prints `violations=0`, `check_catalog_anchors.py` stays at or below the recorded 40 violations and the README image check passes after the render update. Evidence: catalog violations=0, playbook violations=0, convention violations=0 and README images RESULT: PASS.
- [x] T028 Add `DesignReviewExperimentalTests` to `scripts/fork.sh` `TEST_FILTERS` and write the suite with the named tests from T012 to T025 (`app/muesli-native/tests/muesli-tests/design-review-experimental-tests.swift`, `scripts/fork.sh`). Verify: `rg -n 'DesignReviewExperimentalTests' scripts/fork.sh` resolves and `swift test --package-path app/muesli-native --filter DesignReviewExperimentalTests` passes. Evidence: DesignReviewExperimentalTests is in scripts/fork.sh TEST_FILTERS and its 37 tests pass.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T029 Run the fork build and record the log. Verify: `bash scripts/fork.sh build` ends with the fork `ok` line and `build exit=0` in `scratch/build.log` under a `head=<sha>` line. Evidence: scratch/build.log holds the fork ok line, build exit=0 and the bound head.
- [x] T030 Run the full gate twice. Verify: `scratch/gate1.log` and `scratch/gate2.log` both end `gate exit=0`, print zero failures, show equal test counts at or above 3234 and list the design-system suites and `Design review experimental` passed. Evidence: scratch/gate1.log and scratch/gate2.log pass with zero failures, equal counts and the five suites.
- [x] T031 Run the full screenshot render under a synthetic home, rebuild the screenshot indexes and contact sheets, run `check_set.py` with plain `python3` and record the side-by-side check against the six approved boards. Verify: `scratch/render.log` carries `SCREENSHOT-RENDER wrote <n> pictures`, `render exit=0` and no recorded issue, `scratch/check-set.log` prints `RESULT: PASS` and `scratch/boards.md` names the render path and result for all six boards. Evidence: scratch/render.log has SCREENSHOT-RENDER wrote 273 pictures, render exit=0 and no recorded issue. check-set.log prints RESULT: PASS. scratch/side-by-side.md and scratch/boards.md record the six comparisons.
- [x] T032 Write this child's six board rows for History, Vidshots, Library, People, Dictation and Rail into the wave board ledger at `specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json`, set equal to the approved source set in `builds/audit-experimental` and preserving the other children's rows. Each row records `child` as `007-sidebar-empty-and-experimental`, `board` as History, Vidshots, Library, People, Dictation or Rail, `source_id` as `builds/audit-experimental/project/<Board>.dc.html` and `source_hash` as the SHA-256 of that file, `viewport` as `1440x900` for History, Vidshots, Library and People and `740x900` for Dictation and Rail, `region`, `fixture`, `state`, `route`, `owner`, `test`, `render_path` as `app/assets/screenshots/screens/dark/<shot>.png` where History is `24-time-turner`, Vidshots is `25-vidshots`, Library is `03-meetings-empty`, People is `13-people-empty`, Dictation is `16-dictations-empty` and Rail is `01z-meetings-compact-rail-740`, `render_hash` as the SHA-256 of that PNG, `code_sha` as the 40 hex build head bound to the rendered code, `side_by_side` as `Pass` with any difference and its fix named in `fixes` and `fixes` as a list naming every requirement id the row covers so REQ-001 to REQ-029 and all 23 findings map across the six rows (`specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json`). Verify: `python3 -m json.tool specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json` exits 0 and `bash specs/system/010-app-fork-improvements/115-design-review-wave/007-sidebar-empty-and-experimental/scripts/done-check.sh 2>&1 | grep -c '^OK board ledger'` prints 1. Evidence: board-ledger.json holds the six 007 rows with hashes and code SHA and done-check leg 9 passes.
- [x] T033 Run `scripts/done-check.sh` and write `scratch/manual.md` with the operator rows. Verify: `scratch/done-check.log` has no automated FAIL and every remaining FAIL is a Manual or VoiceOver row. Evidence: scratch/done-check.log has no automated FAIL and only Manual and VoiceOver rows open.
- [x] T034 Write `implementation-summary.md` when the work lands and run strict validation. Verify: `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/010-app-fork-improvements/115-design-review-wave/007-sidebar-empty-and-experimental --strict --no-recursive` prints exactly one `RESULT: PASSED`. Evidence: implementation-summary.md is written and validate.sh --strict --no-recursive prints RESULT: PASSED.
- [x] T035 Run the Mistral review of the child's component architecture, code style and comments over the full diff, fix every finding and re-run the affected checks. Verify: `scratch/mistral-review.md` records the three review areas with zero open findings and the re-run build, gate or test logs pass after every fix. Evidence: scratch/mistral-review.md records zero open findings and the re-run gates pass.
- [x] T036 Apply the review fix round: present the Vidshots, Time Turner and pristine Meetings panels through `MuesliActionPanelOverlay`, extend `MuesliPaneHeader` to the shared full-width page header and consume it from the four empty pages, delete the unwired page logic and assert the shipped decision paths (`app/muesli-native/sources/muesli-native-app/`, `app/muesli-native/tests/muesli-tests/design-review-experimental-tests.swift`, `app/design-system/`). Verify: both gate logs print `Test run with 3278 tests in 300 suites passed` with zero failures, `scratch/render.log` carries the refreshed renders, `scratch/check-set.log` prints `RESULT: PASS` and `scratch/done-check.log` has no automated FAIL. Evidence: scratch/build.log, gate1.log, gate2.log, render.log, check-set.log and done-check.log.
- [x] T037 Apply the second review fix round: scale the compact rail and preview thresholds with the live zoom factor through `MuesliMetrics` in `MeetingsCompactRailLogic`, extract `MuesliCreationActions` as the shared design-system molecule for the New meeting Command-N and Import audio pair with its copy and shortcut owned once, consume it from the empty People and pristine Meetings pages, add its manifest entry, component folder README, gallery render and design-system docs, and update the tests, catalog anchors, renders, records and board ledger bindings (`app/muesli-native/sources/muesli-native-app/meetings-list-layout.swift`, `meetings-view.swift`, `people-view.swift`, `design-system/molecules/muesli-creation-actions.swift`, `app/design-system/`, `app/muesli-native/tests/muesli-tests/design-review-experimental-tests.swift`, `screenshot-reference-render-tests.swift`). Verify: `DesignReviewExperimentalTests.compactRailSingleListLevel`, `compactRailHidesPreviewBeforeTitles` and `emptyStatesShareCreationActions` pass, `DesignSystemManifestTests` and `DesignSystemCatalogTests` pass with the `creation-actions` folder and gallery, both gate logs pass with zero failures and equal counts at or above 3279 tests, the re-taken renders pass `check_set.py`, and `scratch/done-check.log` has no automated FAIL. Evidence: scratch/build.log, gate1.log, gate2.log, render.log, check-set.log, done-check.log and implement-summary review round 2 notes.
- [x] T038 Apply the third review fix round: build the shared `MuesliActionPanelState.overlay(root:panel:)` and `toggle()` on the action panel state with the root sections, replace the three page-local overlay assemblies and duplicate toggle functions in Vidshots, Time Turner and the pristine Meetings library, filter the empty People route by applied speaker names against generic transcript labels with the names loaded in `PeopleViewModel.reload`, restore the compact sort chip below 940 points in the wide Meetings branch, call `MeetingBrowserLogic.emptyStateActions` directly and delete the pass-through wrapper, update the action-panel docs, catalog entries and tests, and refresh the renders, ledger and records (`app/muesli-native/sources/muesli-native-app/design-system/organisms/muesli-action-panel.swift`, `activity-feed-view.swift`, `time-turner-page.swift`, `meetings-view.swift`, `meetings-list-layout.swift`, `people-view.swift`, `people-view-model.swift`, `muesli-core/speaker-identity-store.swift`, `app/muesli-native/tests/muesli-tests/`, `app/design-system/`, `app/feature-catalog/`). Verify: `sharedPanelsAndPageHeaders`, `emptyPeopleUnnamedMeetingRoute`, `modelReadsAppliedSpeakerNames`, `emptyMeetingsSharesActionsAndCompactSearchBand`, `emptyMeetingsActionsAndShortcut` pass, both gate logs pass with zero failures and equal counts at or above 3281 tests, the re-taken renders pass `check_set.py`, and `scratch/done-check.log` has no automated FAIL. Evidence: scratch/build.log, gate1.log, gate2.log, render.log, check-set.log, done-check.log and implementation-summary review round 3 notes.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- Every `[x]` line names its evidence.
- The operator manual and VoiceOver rows remain the only open items.
- Every requirement REQ-001 to REQ-030 and CC-1 to CC-9 is met and traced.
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: `spec.md`
- **Plan**: `plan.md`
- **Working checklist**: `checklist.md`
- **Closure gate**: `acceptance-criteria.md`
<!-- /ANCHOR:cross-refs -->

---

## Verification Checklist

<!-- ANCHOR:protocol -->
## Verification Protocol

| Priority | Handling | Completion Impact |
|----------|----------|-------------------|
| **[P0]** | Hard blocker | Cannot claim done until complete |
| **[P1]** | Required | Complete or get operator approval |
| **[P2]** | Optional | Can defer with a documented reason |
<!-- /ANCHOR:protocol -->

---

<!-- ANCHOR:pre-impl -->
## Pre-Implementation

- [ ] CHK-101 [P0] The six approved boards, all 23 findings, CC-9 visible actions and the board ledger are mapped to requirements REQ-001 to REQ-030 in `spec.md`
- [ ] CHK-102 [P0] The 011 landed design-system contract, A1 component folder layout and search highlight are read before the first write, and the 011 foundation commit SHA is recorded in `scratch/011-contract.md`
- [ ] CHK-103 [P1] The foundation SHA, baseline gate count, checker counts, native menu boundary counts and current file references are recorded in `scratch/`
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [ ] CHK-110 [P0] `DesignSystemConventionTests` passes with the ratchet and no raw value added to a counted file
- [ ] CHK-111 [P0] No native `NSMenu`, `NSPopUpButton`, SwiftUI `Menu`, `.pickerStyle(.menu)`, `.contextMenu` or new `.popover` is added
- [ ] CHK-112 [P0] No private search highlight, tint, snippet helper or match count copy is added, done-check leg 5 rejects any added `highlighted`, `searchMatch` or `MuesliMatchCount` line and the 004 and 008 call sites stay untouched
- [ ] CHK-113 [P1] Code follows sk-code style and comments explain the durable why with no packet, task, requirement or acceptance ids
- [ ] CHK-114 [P1] Accessibility, keyboard, focus, IME, undo and Reduce Motion behaviour is preserved
- [ ] CHK-115 [P1] Common actions stay always visible and clickable, Command-K stays the power path, no common action is reachable only through a shortcut menu and Return stays reserved for typing
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing

- [ ] CHK-120 [P0] `DesignReviewExperimentalTests` passes and is listed in `scripts/fork.sh` `TEST_FILTERS`
- [ ] CHK-121 [P0] `DesignSystemManifestTests`, `DesignSystemCatalogTests`, `DesignSystemComponentsTests`, `DesignTokenExportTests` and `DesignSystemConventionTests` pass
- [ ] CHK-122 [P0] Two full gate runs pass at or above 3234 tests with zero failures and equal counts
- [ ] CHK-123 [P0] `check_set.py` passes on the re-rendered screenshot set with plain `python3`
- [ ] CHK-124 [P0] The side-by-side board check records a result and render path for each of the six approved boards
- [ ] CHK-125 [P0] The six board ledger rows for History, Vidshots, Library, People, Dictation and Rail are complete in `../board-ledger.json`, set equal to the six approved boards, with source id and SHA-256 hash, exact viewport, render path and SHA-256 hash, bound code SHA, Pass side-by-side decision and fixes covering REQ-001 to REQ-029 and all 23 findings
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security And Privacy

- [ ] CHK-130 [P1] No real name, email address or private meeting content is in a tracked file and all fixture names stay invented
- [ ] CHK-131 [P1] No third-party image is tracked and the approved boards are referenced by path rather than copied as images
- [ ] CHK-132 [P1] Everything stays local to this Mac with no cloud, account, sharing or sync flow added
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [ ] CHK-140 [P0] Design-system manifest, README, HTML catalogue, component pages, DESIGN.md and tokens align with the built components
- [ ] CHK-141 [P0] Feature catalog, manual testing playbook, changelog, ARCHITECTURE and README image checks keep their baselines
- [ ] CHK-142 [P0] `validate.sh` on this packet prints `RESULT: PASSED`
- [ ] CHK-143 [P0] No em dash and no semicolon appears in prose, docs, notes or copy
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [ ] CHK-150 [P1] New shared components live under `app/muesli-native/sources/muesli-native-app/design-system/` and page-specific helpers stay in the page file that owns them
- [ ] CHK-151 [P1] Packet docs, scripts and build scratch logs live in this packet folder and no temporary output is left in tracked paths
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Mistral Review

- [ ] CHK-160 [P0] Mistral review of component architecture: one shared component per pattern, correct atom and molecule tiers, no page-local copies, tokens and reuse aligned
- [ ] CHK-161 [P0] Mistral review of code style: sk-code structure, naming, testability and reduced duplication
- [ ] CHK-162 [P0] Mistral review of comments: durable why only, clear and accurate, no packet, task, requirement or acceptance ids
- [ ] CHK-163 [P0] Every Mistral review finding is fixed and the re-run checks, gates and done-check pass

## Verification Summary

- All automated checks and both gates pass. The only open items are the operator's Manual and VoiceOver rows in `scratch/manual.md`.
<!-- /ANCHOR:summary -->
