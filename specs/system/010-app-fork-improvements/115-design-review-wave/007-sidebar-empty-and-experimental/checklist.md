---
title: "Checklist: Phase 007: sidebar, empty states and experimental surfaces"
description: "The working checklist for the audit-experimental child: what must be true before it is called done, and how each line is proven."
trigger_phrases:
  - "sidebar empty states experimental checklist"
  - "time turner setup card checklist"
  - "vidshots blocked reason checklist"
  - "compact meetings rail checklist"
importance_tier: "normal"
contextType: "general"
---

# Checklist: Phase 007: sidebar, empty states and experimental surfaces

One line per thing that had to be true. A line is ticked only when the command or check beside it ran and its output was read. The planning lines are ticked in the design lane on 2026-12-19. The build lines stay unticked until the build lane runs and reads its own evidence.

## Planning

- [x] CHK-001 Packet docs authored: `spec.md`, `plan.md`, `tasks.md`, `acceptance-criteria.md`, `checklist.md`, `description.json`, `graph-metadata.json` and `scripts/done-check.sh`. Met: the files exist in this packet and validate strictly.
- [x] CHK-002 The six approved audit-experimental boards and all 23 findings are mapped to requirements REQ-001 to REQ-029 and the board ledger requirement REQ-030. Met: section 4.3 of `spec.md`.
- [x] CHK-003 Cross-cutting requirements CC-1 to CC-9 are recorded, with zero search highlight call sites owned by 007 and the CC-9 visible common actions rule recorded. Met: sections 4.2 and 4.4 of `spec.md`.
- [x] CHK-004 Planning defaults are recorded as default, pending operator. Met: section 8 of `spec.md`.

## Shared design system

- [x] CHK-010 [P0] `TranscriberUpdateBadge` exists as a tier 1 atom with `label` and `indicator` sizes, one accessible label and value, and theme-role styling. Met: `DesignSystemManifestTests`, `DesignReviewExperimentalTests.sidebarUpdateRowKeepsLabelWhole`.
- [x] CHK-011 [P0] `TranscriberKeyCap` has the `prompt` size beside the unchanged `inline` default. Met: key-cap component tests and `DesignReviewExperimentalTests.emptyDictationsKeyMatchesBinding`.
- [x] CHK-012 [P0] `TranscriberNotice` has the `blocker` presentation with glyph, title, message and primary action. Met: notice component tests, `DesignReviewExperimentalTests.vidshotsBlockedOpensExperimental`.
- [x] CHK-013 [P0] Manifest, README entries, HTML anchors, component pages, DESIGN.md sections, tokens export and component gallery renders align. Met: `DesignSystemManifestTests`, `DesignSystemCatalogTests`, `DesignTokenExportTests`.
- [x] CHK-014 [P0] `DesignSystemConventionTests` passes with the ratchet and no raw value added to a counted file. Met: gate log.

## Sidebar

- [x] CHK-020 [P0] The Settings row keeps the icon and whole label on one line, the Update badge shrinks to its indicator before truncation, availability is announced on the row and the click opens the update destination. Met: `sidebarUpdateRowKeepsLabelWhole`, `sidebarUpdateAnnouncesAvailability`, render `23e-sidebar-settings-update`.
- [x] CHK-021 [P0] New tags retire after their destination is visited, the count column stays stable on hover and keyboard focus shows the same shortcut hint. Met: `sidebarNewTagRetiresAfterVisit`, `sidebarCountColumnStableOnHoverAndFocus`.
- [x] CHK-022 [P1] Rail symbols keep named tooltips on hover and focus, the 2 point focus ring and the Show sidebar Control-Command-S hint. Met: `compactRailTooltipAndFocusRing`.
- [x] CHK-023 [P0] The compact overlay keeps its surface, scrim, detail geometry, 26 point toggle, focus reveal, Escape and outside dismiss, Tab containment, focus return and 760 point restore. Met: `compactOverlayFocusAndDismissContract`, `ResponsiveSidebarTests`, render `01t`.

## Time Turner

- [x] CHK-030 [P0] Capture off with empty history shows the 564 point setup card with the exact copy, the Screen history off chip, the action bar and no date, tab, search or expand controls. Met: `timeTurnerSetupCardForEmptyHistory`, render `24-time-turner`, board History.
- [x] CHK-031 [P0] Any saved history keeps saved days browsable. Met: `timeTurnerHistoryKeepsBrowsing`.
- [x] CHK-032 [P1] Populated wide header aligns title, date and capture controls in one row, stacks only when needed and omits search and expand when nothing can be inspected. Met: `timeTurnerPopulatedHeaderAlignment`.
- [x] CHK-033 [P1] Action bar keeps Ask and Actions, setup is the first content action, focus returns to Set up Time Turner on cancel and permission rechecks without auto-enabling capture. Met: `timeTurnerActionBarAndFocusReturn`, `timeTurnerPermissionRecheckDoesNotEnable`.

## Vidshots

- [x] CHK-040 [P0] Disabled Vidshots shows the centered title and subtitle above the 472 point blocker card with Open settings to Experimental and the action bar. Met: `vidshotsBlockedOpensExperimental`, render `25-vidshots`, board Vidshots.
- [x] CHK-041 [P0] Enabled with no recording puts Start Vidshot in the same central position and removes the dim corner button. Met: `vidshotsReadyStartIsCentral`.
- [x] CHK-042 [P1] Copy names narration and window or region once, the group is centered and missing permissions and audio busy have distinct recovery messages. Met: `vidshotsBlockersDifferByCause`.
- [x] CHK-043 [P1] Action panel names the valid setup or capture command and picker Escape returns to Start. Met: `vidshotsActionPanelValidCommand`, `vidshotsPickerEscapeReturnsToStart`.

## Empty Meetings and compact rail

- [x] CHK-050 [P0] Pristine Meetings uses one merged pane, keeps the 252 point folder column and folder add, shows one 0 meetings total and no Nothing selected pane. Met: `emptyMeetingsSinglePane`, render `03-meetings-empty`, board Library.
- [x] CHK-051 [P0] New meeting is primary with Command-N, Import audio is secondary, `MeetingBrowserLogic.emptyStateActions` drives the choice directly, Command-N works outside text fields and Clear filters appears on a filtered miss. Met: `emptyMeetingsActionsAndShortcut`, `emptyMeetingsFilteredMissOffersClearFilters`, `emptyMeetingsSharesActionsAndCompactSearchBand`.
- [x] CHK-052 [P1] Unavailable history, sort and scope tools hide in the pristine state and the saved view preference stays intact. Met: `emptyMeetingsHidesUnavailableTools`.
- [x] CHK-053 [P0] Compact Meetings shows one title-first list level beside the 243 point preview at 740 points, keeps the explicit Columns choice with horizontal navigation and hides the preview before squeezing titles. Met: `compactRailTitleFirstRows`, `compactRailSingleListLevel`, `compactRailExplicitColumnsHorizontal`, `compactRailHidesPreviewBeforeTitles`, render `01z-meetings-compact-rail-740`, board Rail.
- [x] CHK-054 [P1] Compact footer drops duplicate scope context first, keeps the whole scope in the path and shows count, Open meeting, Ask and Actions. Met: `compactRailPathKeepsScope`, `compactRailFooterCommands`.

## Empty People, Dictations and Dictionary

- [x] CHK-060 [P0] Empty People uses the shared borderless state, keeps task-weight copy and offers New meeting and Import audio with an unnamed meeting route only when a transcript still holds a generic speaker label with no applied name. Met: `emptyPeopleStartingPoints`, `emptyPeopleUnnamedMeetingRoute`, `modelReadsAppliedSpeakerNames`, render `13-people-empty`, board People.
- [x] CHK-061 [P1] Empty People hides scope and sort chips, resets an active filter on a populated list, keeps command syntax in help and returns focus from a speaker route. Met: `emptyPeopleHidesSortAndScope`, `emptyPeopleKeyboardAndFocusReturn`.
- [x] CHK-062 [P0] Empty Dictations shows the shared state with the gesture row, the real binding in the prompt key cap, the Change shortcut route and the No dictations yet footer. Met: `emptyDictationsShowsHoldAndRelease`, `emptyDictationsKeyMatchesBinding`, `emptyDictationsChangeShortcutRoute`, render `16-dictations-empty`, board Dictation.
- [x] CHK-063 [P1] Empty Dictations hides counts, filters and tips and gives a missing shortcut or microphone permission its own actionable state. Met: `emptyDictationsMissingStates`.
- [x] CHK-064 [P1] Dictionary suggestions explains near its label and VoiceOver reads label and switch value together. Met: `dictionarySuggestionsExplainAndAnnounce`.
- [x] CHK-065 [P1] Empty Dictionary centers below suggestions, Import keeps a visible focus ring as a button, Command-N and Shift-Command-I run the same actions and focus returns after cancel. Met: `dictionaryEmptyCenteredAndKeyboardActions`, render `18-dictionary-empty`.

## Cross-cutting, docs and verification

- [x] CHK-070 [P0] No private search highlight, tint, snippet helper or match count copy is added, done-check leg 5 rejects any added `highlighted`, `searchMatch` or `TranscriberMatchCount` line and the 004 and 008 call sites stay untouched. Met: done-check leg 5.
- [x] CHK-071 [P0] Every new or changed menu goes through TranscriberActionPanel and no native dropdown is added. Met: done-check leg 5.
- [x] CHK-072 [P0] No em dash and no semicolon appears in prose, docs, notes or copy and no real name or email is tracked. Met: done-check leg 7.
- [x] CHK-073 [P0] Feature catalog, manual testing playbook, changelog, ARCHITECTURE, DESIGN.md and README image checks stay at baseline. Met: done-check leg 7.
- [x] CHK-074 [P0] The six approved boards are re-rendered and a side-by-side check records the render path and result. Met: `scratch/boards.md`, `scratch/render.log`, `scratch/check-set.log`.
- [x] CHK-075 [P0] Build prints its ok line and two gate runs pass at or above 3234 tests with zero failures and equal counts. Met: `scratch/build.log`, `scratch/gate1.log`, `scratch/gate2.log`.
- [x] CHK-076 [P0] `scripts/done-check.sh` has no automated FAIL and only Manual and VoiceOver rows remain open. Met: `scratch/done-check.log`.
- [x] CHK-077 [P0] `validate.sh --strict --no-recursive` prints `RESULT: PASSED`. Met: validator output.
- [x] CHK-078 [P0] The six board ledger rows for History, Vidshots, Library, People, Dictation and Rail are complete in `../board-ledger.json`, set equal to the six approved boards, with source id and SHA-256 hash, exact viewport, render path and SHA-256 hash, bound code SHA, Pass side-by-side decision and fixes covering REQ-001 to REQ-029 and all 23 findings. Met: done-check leg 9.
- [x] CHK-079 [P1] Common actions stay always visible and clickable on the Time Turner, Vidshots, empty Meetings, compact Rail and empty People and Dictations surfaces, Command-K stays the power path, no common action is reachable only through a shortcut menu and Return stays reserved for typing. Met: done-check legs 4 and 5, changed renders.

## Mistral review

- [x] CHK-080 [P0] Mistral review of component architecture: one shared component per pattern, correct tiers, no page-local copies and token reuse. Met: `scratch/mistral-review.md`.
- [x] CHK-081 [P0] Mistral review of code style: sk-code structure, naming, testability and duplication. Met: `scratch/mistral-review.md`.
- [x] CHK-082 [P0] Mistral review of comments: durable why only, accurate and no packet, task, requirement or acceptance ids. Met: `scratch/mistral-review.md`.
- [x] CHK-083 [P0] Every Mistral review finding is fixed and the affected checks, build, gates and done-check pass again. Met: `scratch/mistral-review.md` and final logs.
- [x] CHK-084 [P0] Every P0 and P1 finding in the first review round is fixed: the three page panels use `TranscriberActionPanelOverlay`, the four empty pages share the full-width `TranscriberPaneHeader`, the unwired page logic is deleted and its tests assert the shipped decision paths. Met: both gates print 3278 tests in 300 suites passed, refreshed renders, `scratch/check-set.log` and `scratch/done-check.log`.
- [x] CHK-085 [P0] Every P0 and P1 finding in the second review round is fixed: `MeetingsCompactRailLogic` scales its compact and preview thresholds through `TranscriberMetrics` with the live zoom factor and exposes a factor overload, `TranscriberCreationActions` owns the New meeting with Command-N and Import audio pair and both the empty People and pristine Meetings pages consume it with no page-local pair or duplicated copy, its manifest entry, component folder page, gallery render and docs align, and both gates pass at 3279 tests. Met: `compactRailSingleListLevel`, `compactRailHidesPreviewBeforeTitles`, `emptyStatesShareCreationActions`, `DesignSystemManifestTests`, `DesignSystemCatalogTests`, `scratch/check-set.log` and `scratch/done-check.log`.
- [x] CHK-086 [P0] Every P0 and P1 finding in the third review round is fixed, with both P2 findings closed: `TranscriberActionPanelState.overlay(root:panel:)` and `toggle()` own the shared Command-K overlay assembly and all three page-local overlay copies and duplicate toggle functions are deleted, the empty People route filters on applied speaker names against the transcript labels with the names loaded in the People read, the wide Meetings branch keeps the compact sort chip below 940 points, and `MeetingBrowserLogic.emptyStateActions` is called directly with no pass-through wrapper. Met: `sharedPanelsAndPageHeaders`, `emptyPeopleUnnamedMeetingRoute`, `modelReadsAppliedSpeakerNames`, `emptyMeetingsSharesActionsAndCompactSearchBand`, refreshed renders, `scratch/check-set.log` and `scratch/done-check.log`.

## Operator rows

- [ ] CHK-090 Manual and VoiceOver rows in `scratch/manual.md`. Open: the operator's, after an install when nothing is recording.
