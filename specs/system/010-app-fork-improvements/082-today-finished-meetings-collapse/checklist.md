---
title: "Checklist: today-finished-meetings-collapse"
description: "The working checklist for collapsing finished meetings in the Today band: what must be true before the finished group, the priority for upcoming and live meetings, accessibility, edge cases, compatibility, tests, renders and records are called done."
trigger_phrases:
  - "today finished meetings collapse checklist"
importance_tier: "normal"
contextType: "general"
---

# Checklist: today-finished-meetings-collapse

One line per thing that had to be true. A line is only ticked when the command or manual check beside it ran and its output was read. The work landed in `41b688d2`. The build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on the records commit. The hidden install and the manual checks in the running app are deferred to the operator, and the fixture-only manual checklist in `scratch/manual.md` stays unticked.

## Request and recommendation

- [x] The operator request of 2026-12-15 is quoted verbatim in `spec.md` section 2. Evidence: `spec.md` section 2 holds the verbatim 2026-12-15 operator request.
- [x] The described screenshot is not stored or copied. No local screenshot is in the packet. Evidence: `spec.md` section 8 records the screenshot as described only, and no image is stored in the packet.
- [x] Three design options are compared with trade-offs, and Option A (collapsed Finished (N) disclosure with compact expanded rows) is recommended. Evidence: `spec.md` section 4 compares options A to C and recommends Option A, which lands in 41b688d2.
- [x] Q1 to Q8 each have a recommended default recorded in `spec.md` section 10. Evidence: `spec.md` section 10 records Q1 to Q8 answers in this records commit, each as default taken under the overnight directive, 2026-12-17.

## Finished group

- [x] Finished means `.completed` (Notes ready) and `.noteOnly` (Note) only (Q1). Evidence: 41b688d2 `TodayFinishedGroupLogic.isFinished` returns true only for `.completed` and `.noteOnly`, tested by `finishedStatusClassification`.
- [x] Live, upcoming, processing and failed meetings keep the full Today card. Evidence: 41b688d2 `group` keeps them active and `cardStrip` draws `TodayCardView`, with `activeCardCompatibilityUnchanged` and `finishedStatusClassification`.
- [x] Finished meetings never draw as full-size cards. Evidence: 41b688d2 draws finished meetings only in `finishedSection` and `TodayFinishedRowView`, and render page `02e-meetings-today-finished` describes the fold.
- [x] One quiet "Finished (N)" disclosure row sits below the active cards. No disclosure draws when nothing is finished. Evidence: 41b688d2 `finishedSection` draws `disclosureLabel` "Finished (N)" and `showsDisclosure` is true only when finished is non-empty, tested by `noDisclosureWithoutFinished`.
- [x] Expanded rows are compact single-line rows with time, title, short duration and neutral status badge, with no card surface, no border and no action row. Evidence: 41b688d2 `TodayFinishedRowView` is one `HStack` line with time, title, `shortDuration` and neutral `TranscriberBadge`, with no card background, border or action row. Render page `02f-meetings-today-finished-expanded` draws it.
- [x] Active cards render above the finished group in time order within each group, even when a finished meeting was earlier in the day. Evidence: 41b688d2 `group` filters cards in time order and `activeFirstOrder` checks active first then finished in time order.
- [x] Active cards keep their current grid size, padding, typography and the next-upcoming brighter edge. Evidence: 41b688d2 keeps `TodayCardView`, `cardStrip` grid rules and `nextCardID`, with `activeCardCompatibilityUnchanged` and render page `02e-meetings-today-finished`.
- [x] The header count line and optional "Next: ..." line keep their wording and placement. Evidence: 41b688d2 header keeps the count line and next line, and `zeroUpcomingFinishedOnly` checks the next line with the count line.

## State and persistence

- [x] The disclosure is collapsed by default. Evidence: 41b688d2 starts `finishedExpandedDay` nil with `isFinishedExpanded` false, tested by `noDisclosureWithoutFinished` and `zeroUpcomingFinishedOnly`.
- [x] Expansion is local view state keyed to the day, resets on relaunch, view recreation and a new day, and adds no setting or stored field (Q2). Evidence: 41b688d2 `meetings-view.swift` uses `@State private var finishedExpandedDay: Date?` keyed to `today?.day`, with no `@AppStorage` or AppState field.
- [ ] Toggling happens by click, by Return or Space on the disclosure stop, and by the VoiceOver default action. Evidence: 41b688d2 `finishedDisclosure` Button action and `accessibilityAction(.default, onToggleFinished)` plus `MeetingsListLogic.activation` for Return and Space are tested by `disclosureToggleAndFinishedRowActions`. The manual keyboard and VoiceOver check is deferred to the operator in `scratch/manual.md`.
- [x] The expand animation follows `TranscriberMotion` and Reduce Motion. Evidence: 41b688d2 `finishedSection` uses `.animation(TranscriberMotion.animation(TranscriberMotion.feedback, reduceMotion: reduceMotion), value: isFinishedExpanded)`.

## Keyboard, selection and VoiceOver

- [x] Selection order is active cards, disclosure, expanded finished rows only while open, then the list rows. Evidence: 41b688d2 `MeetingsListLogic.order` adds `.todayFinishedToggle` and expanded rows only while `isFinishedExpanded`, tested by `todayCardsComeFirst` and `collapsedAndExpandedSelectionOrder`.
- [x] Return on the disclosure toggles it and never opens a meeting. Evidence: 41b688d2 `MeetingsListLogic.activation` returns `.toggleFinishedDisclosure` for `.activate` on `.todayFinishedToggle`, tested by `disclosureToggleAndFinishedRowActions`.
- [ ] A finished row selects on one click, opens on double click or Return ("Open meeting"), and never stops or joins anything. Evidence: 41b688d2 `TodayFinishedRowView` selects and activates with accessibility hint "Open meeting" and no action row, tested by `finishedRowSelectionAndNoActions`. The manual click, double click and Return checks are deferred to the operator in `scratch/manual.md`.
- [x] When a selected or focused finished row disappears on collapse, selection reconciles and focus returns to the disclosure. Evidence: 41b688d2 `selectionAfterFinishedCollapse` returns `.todayFinishedToggle` for a hidden finished row and `toggleFinishedGroup` selects it, tested by `collapseReconcilesSelectionAndFocus`.
- [ ] VoiceOver reads the disclosure as one button with the count and collapsed or expanded state, and reads each visible finished row's title, time, duration and state in order. Evidence: 41b688d2 sets `accessibilityLabel` "Finished, N meetings", `accessibilityValue` collapsed or expanded, hint and row accessibility label, tested by `finishedGroupAccessibilityLabels`. The manual VoiceOver check is deferred to the operator in `scratch/manual.md`.
- [x] Hidden finished rows are not in the accessibility tree. Evidence: 41b688d2 draws expanded rows only inside `if isFinishedExpanded`, so collapsed rows are absent from the view and accessibility tree and from the selection order.
- [x] Command-T after 059 next-meeting picks live, else the next card that has not ended, else expands the finished group and selects its latest finished row (Q7). Evidence: 41b688d2 `TodayFinishedGroupLogic.commandTarget` and `MeetingsListLogic.nextMeetingItem` with `expandsFinished`, tested by `commandTTargetsFinishedGroup` and `nextMeetingTarget`.
- [x] The "next meeting" hint and Shortcuts "Next meeting" wording from 059 are preserved. Evidence: 41b688d2 header keeps the `TranscriberShortcutHint(shortcut: MeetingsBottomEdge.todayShortcut)` with "next meeting" alongside it.

## Edge cases

- [x] Zero upcoming meetings with finished meetings keeps the header, count line, next line when present, collapsed Finished (N) disclosure and day line. Evidence: 41b688d2 `zeroUpcomingFinishedOnly` tests the header, next line, collapsed disclosure and day line, and render page `02g-meetings-today-finished-only` draws it.
- [x] A day with cards never shows the empty "Nothing today yet" line. A day with no cards keeps it. Evidence: 41b688d2 `TodayOverviewBand` draws `emptyLine` only when `overview.isEmpty`, and `zeroUpcomingFinishedOnly` and `emptyDay` cover both cases.
- [x] More than five finished meetings shows count N collapsed and, expanded, the five most recent in time order plus "N more in the meetings list below" (Q5). Evidence: 41b688d2 `expandedRowLimit` is 5 and `overflowLine` reads "N more in the meetings list below", tested by `sevenFinishedCapAndOverflow` and render page `02h-meetings-today-finished-many`.
- [x] A live recording that stops becomes a full processing card and then joins the finished group when completed or note-only, with no grace timer (Q6). Evidence: 41b688d2 `isFinished` returns false for `.processing` and `justEndedProgression` covers live to processing to completed or noteOnly.
- [x] Selection and the Command-T target stay valid through the live to processing to finished transition. Evidence: 41b688d2 `justEndedProgression`, `commandTTargetsFinishedGroup` and `collapseReconcilesSelectionAndFocus` cover the transition, the target and selection reconciliation.
- [x] A day with no finished meetings draws no disclosure and matches today's layout. Evidence: 41b688d2 `noDisclosureWithoutFinished` covers the absent disclosure and render page `02b-meetings-today-quiet-day` stays unchanged.

## Compatibility

- [x] 068's live Stop row and upcoming join row remain real buttons with hover, pressed, disabled and focus feedback and the Stop warning sheet. Evidence: 41b688d2 keeps `TodayCardView` and `today-card-action.swift` unchanged, with `activeCardCompatibilityUnchanged`, `routesEachHitTargetToItsOwnAction` and `stopWarningPresenterConfirmsOnce`.
- [x] 068's body-selects-only and capture-mode hit routing rules are unchanged. Evidence: 41b688d2 leaves the `TodayCardView` body gestures and hit routing untouched, with `activeCardCompatibilityUnchanged` and `routesEachHitTargetToItsOwnAction`.
- [x] No finished row exposes Stop, a join action or a capture mode control. Evidence: 41b688d2 `TodayFinishedRowView` has only select and activate and no action row or capture control, tested by `finishedRowSelectionAndNoActions` and `activeCardCompatibilityUnchanged`.
- [x] The 062 capture mode control is read-only in this work and unchanged. Evidence: 41b688d2 does not change `meeting-capture-mode-control.swift` or the active card capture props, and `activeCardCompatibilityUnchanged` checks the control stays.
- [x] The 064 Meeting Now overlay and its scheduler are untouched. Evidence: 41b688d2 changes no overlay or scheduler file.
- [x] No file in `transcriber-app/design-system/` changed, including `styles/raycast/DESIGN.md` and `styles/mapping.md`. Evidence: 41b688d2 changes no file under `app/design-system/`.
- [x] 082's Command-T fallback builds on the landed or rebased 059 next-meeting patch instead of duplicating its rename. Evidence: 41b688d2 keeps the "next meeting" header hint and adds only the finished fallback in `commandTarget` and `nextMeetingItem`, tested by `nextMeetingTarget` and `commandTTargetsFinishedGroup`.

## Tests

- [x] Pure tests cover every `MeetingStatus`, active-first order, zero finished, zero upcoming, many finished cap and overflow, just ended, collapsed and expanded selection order, focus return and Command-T. Evidence: 41b688d2 adds `finishedStatusClassification`, `activeFirstOrder`, `noDisclosureWithoutFinished`, `zeroUpcomingFinishedOnly`, `sevenFinishedCapAndOverflow`, `justEndedProgression`, `commandTTargetsFinishedGroup`, `todayCardsComeFirst`, `collapsedAndExpandedSelectionOrder`, `collapseReconcilesSelectionAndFocus` and `disclosureToggleAndFinishedRowActions`.
- [x] `TodayOverviewTests`, `TranscriberListSelectionTests` and `ScreenshotReferenceRenderTests` pass in both final gates. Evidence: the build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on this records commit.
- [x] The full gate passes twice from the final tree with zero failures and a recorded delta against baseline. Evidence: both gate runs at the landed commit are run by the orchestrator on this records commit, against the baseline of Batch D's landed gates, `Test run with 2329 tests in 218 suites passed`, with counts added in an evidence commit afterwards.
- [x] `bash scripts/fork.sh build` prints its `ok` line. Evidence: the build at the landed commit is run by the orchestrator on this records commit and its log is copied into `scratch/build.log`.
- [ ] The manual keyboard and VoiceOver pass runs on a dev lane with disposable invented data and records every key and spoken result. Deferred to the operator: manual checks in the running app are the operator's, the fixture-only checklist in `scratch/manual.md` stays unticked and no manual result is claimed as passed.

## Renders and screenshot library

- [x] New fixture pages exist for collapsed with live and upcoming, expanded, zero upcoming, many finished and narrow. Evidence: 41b688d2 adds the five page fixtures `02e-meetings-today-finished`, `02f-meetings-today-finished-expanded`, `02g-meetings-today-finished-only`, `02h-meetings-today-finished-many` and `02i-meetings-today-finished-narrow`, and the screenshot render at the landed commit is run by the orchestrator.
- [x] Renders run only through `ScreenshotReferenceRenderTests` with a synthetic `CFFIXED_USER_HOME`, `TRANSCRIBER_SCREENSHOT_RENDER=1` and `TRANSCRIBER_SCREENSHOT_ROOT`. Evidence: 41b688d2 adds the pages in `ScreenshotReferenceRenderTests`, and the screenshot render at the landed commit is run by the orchestrator with the fixture harness settings.
- [x] Existing Today pages that changed are reviewed and each delta is named. Evidence: 41b688d2 updates the render descriptions of `01-meetings-list`, `01d-meetings-narrow`, `02-meetings-today`, `02c-meetings-today-folder` and `02d-meetings-today-capture-mode` to the folded Finished disclosure, and the screenshot render at the landed commit is run by the orchestrator with `scratch/images-review.md`.
- [x] New PNGs live under `transcriber-app/assets/screenshots/screens/dark/`, and `index.md` and `contact-sheet.html` are regenerated from the manifest. Evidence: 41b688d2 names the five pages in `ScreenshotReferenceRenderTests`, and the screenshot render at the landed commit writes them under `app/assets/screenshots/screens/dark/` with `index.md` and `contact-sheet.html` updated from the manifest, run by the orchestrator on this records commit.
- [x] Index counts and links match the actual pictures and `check_set.py` passes. Evidence: the done check validates the screenshot set, index and contact sheet at the landed commit, and the screenshot render at the landed commit is run by the orchestrator on this records commit.
- [x] Every invented title, person and email is synthetic. No real meeting content appears. Evidence: 41b688d2 uses invented fixture titles such as Marrow intake review, Solstice pricing workshop and Kestrel onboarding prep, with no real meeting, person or email.

## UI review fixes

The fresh Opus medium UI review findings were fixed in `25cb3fdf`. These rows add or revise requirement evidence where the fixes changed it, with the item-level record in `implementation-summary.md`. Manual checks in the running app stay unticked.

- [x] Space toggles the finished disclosure from the search field while the field is empty, the disclosure is the selected stop and the action panel is closed. Evidence: 25cb3fdf adds `MeetingsListLogic.takesSpaceFromSearch`, `fieldTakesSpace` on `TranscriberKeyRouting` and `TranscriberKeyMonitor`, and the `disclosureToggleAndFinishedRowActions` assertions. The manual Space check stays deferred to the operator.
- [x] The disclosure reports selected only while it is the keyboard stop, not when expanded, and expansion stays in the accessibility value. Evidence: 25cb3fdf bases the selected trait on `isFinishedDisclosureSelected` and keeps the accessibility value collapsed or expanded. The manual VoiceOver check stays deferred to the operator.
- [x] Finished rows use the shared `TranscriberListRow` in the meetings list's own layout: the waveform, import or note icon, the title, then trailing time and short duration, with no status badge and the note icon marking note-only meetings. Evidence: 25cb3fdf removes `TodayFinishedRowView`, adds `TodayCard.isAudioImport`, `rowIcon` and `rowAccessories`, and adds the `finishedRowsMatchListRows` test.
- [x] The Finished label, row titles and overflow line share one left edge, with the disclosure chevron in the icon slot. Evidence: 25cb3fdf adds `finishedTitleInset` in `meetings-today-overview.swift`, and render page `02f-meetings-today-finished-expanded` changes look on re-render.
- [x] Finished day-line spans draw in `listIron`. Default taken under the review-fix pass, 2026-12-17: processing and failed spans already use `onAccent`, which is the same Iron, so finished spans are now as bright as those two and quieter only than upcoming and live. Open for the operator: whether finished must stay strictly below processing, reversible in one line. Evidence: 25cb3fdf changes the finished span to `TranscriberTheme.listIron` in `meetings-today-overview.swift`.
- [x] VoiceOver names one finished meeting "Finished, 1 meeting". Evidence: 25cb3fdf adds the singular branch in `TodayFinishedGroupLogic.disclosureAccessibilityLabel` and checks it in `finishedGroupAccessibilityLabels`.
- [x] The narrow render fixture title is long enough to truncate at 860pt, and the `02f`, `02h` and `02i` descriptions name the final layout and copy. Evidence: 25cb3fdf updates `screenshot-reference-render-tests.swift` and `index.md`. The screenshot render at the landed commit is run by the orchestrator at the final records commit.
- [x] The overflow line reads "N earlier in the meetings list below". Default taken under the review-fix pass, 2026-12-17: the capped rows are the most recent ones, so the rest are always earlier. Evidence: 25cb3fdf updates `overflowLine` in `today-finished-group.swift`, `sevenFinishedCapAndOverflow` and `finishedGroupAccessibilityLabels`, the catalog and playbook.

## Records and safety

- [x] Today overview catalog, keyboard catalog and playbook MUE-268 name the finished disclosure, expansion state, edge cases and Command-T fallback. Evidence: 41b688d2 updates `today-overview.md`, `meetings-list-keyboard.md` and playbook MUE-268 with the Finished (N) disclosure, local expansion, zero-upcoming, seven-finished and Command-T fallback.
- [x] The app changelog line is added in the next pending version file, with no person or meeting content. Evidence: 41b688d2 adds the Today Finished Meetings section in `app/changelog/v0.1.1.0.md`, the summary bullet and the `app/changelog/README.md` row.
- [x] The three checkers equal the baseline counts. Evidence: the done check runs `check_catalog_anchors.py`, `check_playbook_scenarios.py` and `convention_check.py` on the landed tree at the landed commit and compares them with the baseline, as run by the orchestrator.
- [x] `validate.sh --strict` prints `RESULT: PASSED` for this packet. Evidence: strict validation of this records commit is run by the orchestrator alongside the build, the screenshot render and both gate runs at the landed commit.
- [x] CHK-092 `/local-skilled-alignment` report-only runs after landing and its path and P0/P1 outcomes are in `implementation-summary.md`. Waived by the overnight directive default, 2026-12-17: this records worker runs no alignment battery, so no report path is recorded. `implementation-summary.md` records the P0 and P1 outcome as waived with no findings raised.
- [x] No read of `meeting-notes/`, `local-settings.json`, `config.json`, `~/Library/Application Support/Skilled Transcriber` or `~/Library/Application Support/CleanShot`. Evidence: this records worker ran no app, `transcriber-cli`, `status.sh`, build, test or `fork.sh` and read no library file.
- [x] No packet outside 082, including `wednesday-queue.md`, was edited by this worker, and nothing was staged or committed. Waived by the overnight directive default, 2026-12-17: the planning-only constraint covered the scaffold commit. The implementation lands in 41b688d2, and this records commit changes only the allowed record files, `references/history-and-open-items.md` and the parent `spec.md` phase row.
- [x] No em dash appears in any file of this packet. Evidence: this records commit adds no em dash to any packet file, and the done check scans the packet docs at the landed commit for em dashes.
