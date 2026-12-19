---
title: "Acceptance Criteria: Phase 007: sidebar, empty states and experimental surfaces"
description: "The closure criteria for the audit-experimental child: every board and finding requirement, the cross-cutting rules and the operator manual rows, each with its verification path."
trigger_phrases:
  - "sidebar empty states experimental acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Phase 007: sidebar, empty states and experimental surfaces

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when every row below is `Met`, `Deferred to the operator`, `Waived` or `Superseded`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Packet** | `system/010-app-fork-improvements/115-design-review-wave/007-sidebar-empty-and-experimental` |
| **Scope** | Audit-experimental boards and findings: Time Turner, Vidshots, the sidebar update row, empty Meetings, People, Dictations and Dictionary, the compact Meetings rail and overlay, shared design-system components, docs, tests, renders, build, two gates and done-check |
| **Status** | Done: closed on 2026-12-19 in the design lane, manual checks in the running app deferred to the operator |
| **Evidence** | `scripts/done-check.sh`, `scratch/` logs, the named tests, re-rendered screens, `scratch/side-by-side.md` and `../board-ledger.json` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given Time Turner with capture off and no history, When the page draws, Then the 564 point setup card shows the exact title, detail, three explanation rows, footer and Set up Time Turner primary, the header shows the Screen history off chip and the action bar shows the privacy note, Ask and Actions, with no date tab search or expand control | `DesignReviewExperimentalTests.timeTurnerSetupCardForEmptyHistory`, render `24-time-turner`, board History | Met | - |
| AC-002 | REQ-002 | Given Vidshots disabled, When the page draws, Then the centered title and subtitle sit above the 472 point blocker card with Open settings and the action bar shows the privacy note, Ask and Actions, with no dim corner Start | `DesignReviewExperimentalTests.vidshotsBlockedOpensExperimental`, render `25-vidshots`, board Vidshots | Met | - |
| AC-003 | REQ-003 | Given an empty Meetings library, When the page draws, Then one merged pane holds the 252 point folder column and centered empty state, the footer shows 0 meetings once, no Nothing selected pane appears and the sidebar Settings row shows the whole label with the compact Update capsule | `DesignReviewExperimentalTests.emptyMeetingsSinglePane`, render `03-meetings-empty`, board Library | Met | - |
| AC-004 | REQ-004 | Given an empty People page, When it draws, Then the shared borderless empty state shows the exact title, detail and New meeting Command-N plus Import audio actions, the footer shows the voice sample note with Ask and Actions, and no outlined tile, sort, scope or command line appears | `DesignReviewExperimentalTests.emptyPeopleStartingPoints`, render `13-people-empty`, board People | Met | - |
| AC-005 | REQ-005 | Given Dictations empty at 740 by 900 with the 68 point rail, When the page draws, Then the empty state shows Dictate into any text field, the cursor line, the prompt key cap with the configured binding and the Change shortcut button above the No dictations yet footer with Ask and Actions | `DesignReviewExperimentalTests.emptyDictationsShowsHoldAndRelease`, render `16-dictations-empty`, board Dictation | Met | - |
| AC-006 | REQ-006 | Given compact Meetings at 740 by 900, When the browser draws, Then the 68 point rail sits beside the path header, view switch, 50 point search row with sort and scope chips, one title-first list level and the 243 point preview, and the footer shows the count, Open meeting, Ask and Actions without duplicate scope context | `DesignReviewExperimentalTests.compactRailTitleFirstRows`, render `01z-meetings-compact-rail-740`, board Rail | Met | - |
| AC-007 | REQ-007 | Given capture off and an empty Time Turner store, When the page draws, Then the setup card replaces the date controls and explains focused-window capture, local retention and exclusions before confirmation, and any saved history keeps saved days browsable | `timeTurnerSetupCardForEmptyHistory`, `timeTurnerHistoryKeepsBrowsing` | Met | - |
| AC-008 | REQ-008 | Given Vidshots recording is unavailable or ready, When the blocker or central Start draws, Then the reason sits beside Open settings which opens Experimental at the Vidshot setting, availability rechecks on return and ready Start holds the same central position | `vidshotsBlockedOpensExperimental`, `vidshotsReadyStartIsCentral` | Met | - |
| AC-009 | REQ-009 | Given People is empty, When the empty state draws, Then it offers New meeting and Import audio, and when a transcript still holds a generic speaker label with no applied name it offers a route to that meeting | `emptyPeopleStartingPoints`, `emptyPeopleUnnamedMeetingRoute`, `modelReadsAppliedSpeakerNames` | Met | - |
| AC-010 | REQ-010 | Given Dictations is empty, When the empty state draws, Then it names the cursor target, the hold and release gesture and the Change shortcut action, and the action opens the dictation shortcut setting | `emptyDictationsShowsHoldAndRelease`, `emptyDictationsChangeShortcutRoute` | Met | - |
| AC-011 | REQ-011 | Given the 196 point sidebar has a pending update, When the row draws, Then icon and label keep one line, the Update badge shrinks to its indicator before the label truncates, the row announces availability and the click still opens Settings | `sidebarUpdateRowKeepsLabelWhole`, `sidebarUpdateAnnouncesAvailability`, render `23e-sidebar-settings-update` | Met | - |
| AC-012 | REQ-012 | Given compact Meetings, When the window is narrow at any zoom, Then one list level shows title first with metadata below, optional chips leave before a name, the preview hides before titles are squeezed and an explicit Columns choice works with horizontal navigation | `compactRailTitleFirstRows`, `compactRailSingleListLevel`, `compactRailExplicitColumnsHorizontal`, `compactRailHidesPreviewBeforeTitles` | Met | - |
| AC-013 | REQ-013 | Given a populated Time Turner page, When the window is wide or narrow, Then title, date and capture controls share one row when wide, the date stacks when needed, search and expand hide when nothing can be inspected and the four-level stack is gone | `timeTurnerPopulatedHeaderAlignment` | Met | - |
| AC-014 | REQ-014 | Given Time Turner, When the user reaches the bottom or cancels setup or returns from permissions, Then Ask and Actions are reachable, setup is the first content action, focus returns to Set up Time Turner and permission rechecks without enabling capture | `timeTurnerActionBarAndFocusReturn`, `timeTurnerPermissionRecheckDoesNotEnable` | Met | - |
| AC-015 | REQ-015 | Given Vidshots is blocked, When the blocker draws, Then Record a Vidshot appears once, narration and window or region are explained, the group is centered and missing permissions and audio busy show distinct recovery messages | `vidshotsBlockersDifferByCause`, render `25-vidshots` | Met | - |
| AC-016 | REQ-016 | Given Vidshots, When the user opens actions or cancels the picker, Then Ask and Actions show in the bar, the action panel names the valid setup or capture command and Escape returns to Start | `vidshotsActionPanelValidCommand`, `vidshotsPickerEscapeReturnsToStart` | Met | - |
| AC-017 | REQ-017 | Given a pristine Meetings library, When it draws and the first creation finishes, Then results and preview are one pane, folder creation and All meetings stay, one total shows, the saved view restores and no Nothing selected pane draws | `emptyMeetingsSinglePane`, `emptyMeetingsActionsAndShortcut` | Met | - |
| AC-018 | REQ-018 | Given empty Meetings or a filtered miss, When the user acts, Then New meeting is primary with Command-N, Import audio is secondary, both come from the shared creation pair, `MeetingBrowserLogic.emptyStateActions` drives the choice directly, Command-N works outside text fields and Clear filters appears on a filtered miss | `emptyMeetingsActionsAndShortcut`, `emptyMeetingsFilteredMissOffersClearFilters`, `emptyMeetingsSharesActionsAndCompactSearchBand`, `emptyStatesShareCreationActions` | Met | - |
| AC-019 | REQ-019 | Given empty People, When it draws, Then the shared borderless state uses task-weight copy, command syntax stays in help, local voice samples are explained, the same creation pair as Meetings offers New meeting with Command-N and Import audio, and any suggestion prompt is quoted as a control | `emptyPeopleStartingPoints`, `emptyStatesShareCreationActions`, render `13-people-empty` | Met | - |
| AC-020 | REQ-020 | Given empty Dictations, When it draws or a prerequisite is missing, Then counts, filters and tips are absent and a missing shortcut or microphone permission has its own actionable state | `emptyDictationsMissingStates` | Met | - |
| AC-021 | REQ-021 | Given the Dictionary suggestions row, When it draws and VoiceOver reads it, Then a short description sits near the label and the label and switch value read together with the hint | `dictionarySuggestionsExplainAndAnnounce` | Met | - |
| AC-022 | REQ-022 | Given the compact Meetings footer and path, When narrow, Then duplicate scope context drops first, the current scope stays whole in the path without a leading ellipsis and Open meeting, Ask and Actions remain | `compactRailPathKeepsScope`, `compactRailFooterCommands` | Met | - |
| AC-023 | REQ-023 | Given a pristine Meetings library, When it draws, Then unavailable back, forward, sort and scope tools are hidden and the saved view preference is intact | `emptyMeetingsHidesUnavailableTools` | Met | - |
| AC-024 | REQ-024 | Given an empty People collection, When it draws and the user navigates by keyboard, Then Everyone and sorting are hidden, an active filter resets on a populated list, activation works and focus returns from a speaker route | `emptyPeopleHidesSortAndScope`, `emptyPeopleKeyboardAndFocusReturn` | Met | - |
| AC-025 | REQ-025 | Given Dictations, When it draws, Then the prompt key cap shows the configured binding, matches the footer key-cap language and announces key plus hold or press and release behaviour together | `emptyDictationsKeyMatchesBinding` | Met | - |
| AC-026 | REQ-026 | Given empty Dictionary, When it draws and the user uses keys or cancels, Then it centers below suggestions, Import shows a focus ring as a button, Command-N and Shift-Command-I run the controls' actions and focus returns | `dictionaryEmptyCenteredAndKeyboardActions`, render `18-dictionary-empty` | Met | - |
| AC-027 | REQ-027 | Given the sidebar, When a destination is visited, hovered or focused, Then its New tag retires after the visit, the count column does not shift when the shortcut appears and the shortcut hint shows on keyboard focus | `sidebarNewTagRetiresAfterVisit`, `sidebarCountColumnStableOnHoverAndFocus` | Met | - |
| AC-028 | REQ-028 | Given the 68 point rail, When a symbol is hovered or focused, Then its named tooltip and 2 point focus ring show, Show sidebar with Control-Command-S names the toggle and no permanent label is added | `compactRailTooltipAndFocusRing` | Met | - |
| AC-029 | REQ-029 | Given the compact overlay, When opened and dismissed, Then the raised surface, scrim and detail geometry hold, the toggle keeps a 26 point target, Hide sidebar with Control-Command-S shows on focus, Escape and outside click dismiss without activating the dimmed meeting, Tab stays inside, focus returns to the rail toggle and the wide choice restores at 760 points | `compactOverlayFocusAndDismissContract`, `ResponsiveSidebarTests` | Met | - |
| AC-030 | CC-1 | Given every file this child edits, When the diff scans for search highlight code, Then 007 adds no private highlight, tint, snippet helper or match count copy and the 004 and 008 call sites are untouched | done-check leg 5, `git diff` from the 011 foundation SHA recorded in `scratch/011-contract.md` against `app/muesli-native/sources` | Met | - |
| AC-031 | CC-2 | Given the new and changed surfaces, When menus open, Then every dropdown, sort chip, scope chip and action panel uses MuesliActionPanel and no native menu, pop-up button, picker or new popover is added | done-check leg 5, `ItemContextMenuConventionTests` | Met | - |
| AC-032 | CC-3 | Given the built components, When the manifest, README, HTML, component pages, DESIGN.md and tokens are read, Then every new or changed component has its tier entry, five-heading page, HTML anchor, README entry and token role | `DesignSystemManifestTests`, `DesignSystemCatalogTests`, `DesignTokenExportTests` | Met | - |
| AC-033 | CC-4 | Given 011 has landed, When the first write begins, Then the shared highlight, chart roles, new tokens and DESIGN.md names are read and consumed without duplication | `scratch/011-contract.md`, task T002 | Met | - |
| AC-034 | CC-5 | Given the packet and diff, When scanned for privacy and prose, Then everything stays Dark and local, no real name or email is tracked and no em dash or semicolon appears in prose, docs, notes or copy | done-check leg 7, `rg` scan | Met | - |
| AC-035 | CC-6 | Given the source diff, When reviewed, Then code follows sk-code style and comments explain the durable why with no packet, task, requirement or acceptance ids | done-check leg 5, Mistral review | Met | - |
| AC-036 | CC-7 | Given keyboard, focus, IME, undo and Reduce Motion paths, When the changed surfaces are exercised, Then existing behaviour is preserved and any motion honours accessibilityReduceMotion | `DesignReviewExperimentalTests`, `ResponsiveSidebarTests` | Met | - |
| AC-037 | CC-8 | Given the final tree, When the build, two gates, render set, side-by-side board check, doc checkers, done-check and strict validator run, Then all pass except the operator rows and the validator prints one RESULT: PASSED | `scratch/build.log`, `scratch/gate1.log`, `scratch/gate2.log`, `scratch/render.log`, `scratch/done-check.log`, validator output | Met | - |
| AC-038 | REQ-030 | Given the wave board ledger, When this child closes, Then the six rows for 007 in `specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json` are complete and set equal to the six approved source boards History, Vidshots, Library, People, Dictation and Rail, each with child `007-sidebar-empty-and-experimental`, unique source id and SHA-256 source hash, exact viewport (1440x900 for History, Vidshots, Library and People and 740x900 for Dictation and Rail), region, fixture, state, route, owner, test, render path and SHA-256 render hash, code SHA bound to the rendered code, Pass side-by-side decision and fixes covering REQ-001 to REQ-029 and all 23 findings, with the other children's rows intact and done-check leg 9 passing | done-check leg 9, `scratch/side-by-side.md`, `../board-ledger.json` | Met | - |
| AC-039 | CC-9 | Given the Time Turner, Vidshots, empty Meetings, empty People, empty Dictations and compact Rail surfaces, When each draws and its keys run, Then common actions stay always visible and clickable in their action bars and footers, Command-K remains the power path, no common action is reachable only through a shortcut menu and Return stays reserved for typing | done-check legs 4 and 5, `DesignReviewExperimentalTests.timeTurnerActionBarAndFocusReturn`, `vidshotsActionBarShowsPrivacyAskActions`, `compactRailFooterCommands`, renders `24-time-turner`, `25-vidshots`, `03-meetings-empty`, `01z-meetings-compact-rail-740` | Met | - |
| AC-040 | REQ-029, CC-7 | Given the installed app, When the operator runs the Manual and VoiceOver rows, Then the compact overlay focus and dismiss paths, the keyboard shortcut and the voice announcements match the packet | `scratch/manual.md` rows | Deferred to the operator | Needs the installed app when nothing is recording |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

This packet is closed on 2026-12-19 in the design lane after three review fix rounds. AC-001 to AC-039 are Met with the named tests, renders, ledger rows and logs. AC-040 is Deferred to the operator after an install when nothing is recording.
<!-- /ANCHOR:closure -->
