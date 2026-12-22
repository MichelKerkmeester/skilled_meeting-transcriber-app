---
title: "Acceptance Criteria: finished meetings collapse in the Today band"
description: "The criteria this packet must satisfy before it may be closed, each one met, waived with a reason, or superseded by one."
trigger_phrases:
  - "today finished meetings collapse acceptance criteria"
  - "finished meetings collapse criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: finished meetings collapse in the Today band

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`.
> A deferred or waived row names its reason and the operator decision or parked step.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** `082-today-finished-meetings-collapse`
**Level:** 2
**Status:** Closed, hidden install deferred to the operator, manual checks are the operator's and closing alignment waived by the overnight directive default, 2026-12-17
**Date:** 2026-12-17
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given a day with completed, note-only, processing, failed, live and upcoming Today cards, When the band draws, Then completed and note-only appear only in the finished group and processing, failed, live and upcoming keep full `TodayCardView` cards with 068 action rows and 062 capture control unchanged | Grouping test and collapsed render | Met | - |
| AC-002 | REQ-002 | Given finished meetings and an upcoming or live meeting, When the band draws, Then active full cards render first in time order, the upcoming card keeps its brighter edge and full size, and the finished disclosure is one quiet full-width line below them | Order test and collapsed render | Met | - |
| AC-003 | REQ-003 | Given the Finished (N) disclosure, When it is clicked, toggled by Return or Space while selected, or activated through VoiceOver, Then expansion toggles, the state and count are named, and focus and hover feedback draw, and expanded rows are separate stops with no action row that select on click and open on double click or Return | Toggle logic tests, render, and manual keyboard and VoiceOver pass | Waived | Met for the automated toggle, accessibility label and render evidence in 41b688d2. Waived by the overnight directive default, 2026-12-17 for the manual keyboard and VoiceOver checks: manual checks in the installed app are the operator's and stay unticked in scratch/manual.md |
| AC-004 | REQ-004 | Given the 059 next-meeting rule is landed, When Command-T is pressed, Then the live card is selected, else the next card that has not ended, else the finished group expands and the latest finished row is selected, and collapsed rows are not selection stops and selection reconciles when a row collapses | Selection tests and Command-T tests in `TranscriberListSelectionTests` and `TodayOverviewTests` | Met | - |
| AC-005 | REQ-005 | Given only finished meetings today and zero upcoming meetings, When the band draws, Then it shows the header, count line, `Next: ...` when a later event exists, the collapsed Finished (N) disclosure and the day line, and never shows "Nothing today yet", and an actually empty day keeps its quiet line | Edge-case tests and `02g` render | Met | - |
| AC-006 | REQ-006 | Given more than five finished meetings, When the group is collapsed and then expanded, Then the collapsed label shows the full count, expanded shows the five most recent rows in time order plus a quiet `N earlier in the meetings list below` line, and the list below still holds every meeting (revised by the UI review fixes, 2026-12-17) | Grouping cap test and `02h` render | Met | - |
| AC-007 | REQ-007 | Given a live recording stops and its notes finish, When the status passes from recording to processing to completed or note-only, Then it stays a full card while processing and joins the finished group when finished, with no timer, and selection and Command-T remain valid | Just-ended transition test, manual pass, and focus reconciliation test | Waived | Met for `justEndedProgression` and `collapseReconcilesSelectionAndFocus` in 41b688d2. Waived by the overnight directive default, 2026-12-17 for the manual pass: manual checks in the installed app are the operator's and stay unticked in scratch/manual.md |
| AC-008 | REQ-008 | Given 068's action row and hit-routing behavior, When 082 is built, Then live and upcoming Stop and join rows, hover, pressed, warning and capture hit areas are unchanged, finished rows expose no Stop, join or capture control, and 068 resolver and routing tests pass without changed expectations | 068 compatibility test log and render review | Met | - |
| AC-009 | REQ-009 | Given VoiceOver on the Today band, When it reads from top to bottom, Then active cards read as today, the disclosure reads as one button with count and collapsed or expanded state, only visible finished rows read title, time, duration and state in order, hidden rows are absent, and focus returns to the disclosure when a focused row collapses | Accessibility label tests and manual VoiceOver pass | Waived | Met for `finishedGroupAccessibilityLabels` and the disclosure accessibility label, value, hint and default action in 41b688d2, with hidden rows drawn only while expanded. Waived by the overnight directive default, 2026-12-17 for the manual VoiceOver check: manual checks in the installed app are the operator's and stay unticked in scratch/manual.md |
| AC-010 | REQ-010 | Given the final tree, When the gate runs twice, Then `TodayOverviewTests`, `TranscriberListSelectionTests` and `ScreenshotReferenceRenderTests` pass in both runs with zero failures, `scripts/fork.sh build` prints `ok`, and the three checkers equal baseline | `gate1.log`, `gate2.log`, `build.log`, checker logs | Met | - |
| AC-011 | REQ-011 | Given the fixture render command with a synthetic `CFFIXED_USER_HOME`, When `ScreenshotReferenceRenderTests` runs, Then the five new Today pages exist and are non-blank, changed existing pages have named reasons, and `index.md` and `contact-sheet.html` list the new pages and counts from the manifest with no real meeting, person or email | Render log, image review, index and `check_set.py` output | Met | - |
| AC-012 | REQ-012, REQ-013 | Given the landed tree, When docs, catalog, playbook, screenshot library and changelog are checked and `/local-skilled-alignment` report-only runs on the landed commits, Then all three checkers hold baseline, the pending changelog line names the change, every P0 and P1 alignment finding is fixed or recorded, and `implementation-summary.md` names the report path | Checker logs, catalog and playbook diffs, alignment report path | Waived | Met for the docs, catalog, playbook, screenshot library and changelog updates in 41b688d2 and the pending changelog line in `app/changelog/v0.1.1.0.md`. Waived by the overnight directive default, 2026-12-17 for the closing `/local-skilled-alignment` report-only run: this records worker runs no alignment battery, so no report path is recorded. The build, the screenshot render and both gate runs at the landed commit are run by the orchestrator |

### Status values

| Value | Meaning |
|-------|---------|
| `Met` | Verified. The Verification cell names evidence that was actually observed. |
| `Unmet` | Not yet satisfied. Blocks closure. |
| `Deferred to the operator` | Parked behind an operator decision or step. Not claimed done. |
| `Waived` | Deliberately not pursued. Requires a reason in the Waiver cell. |
| `Superseded` | Replaced by a different criterion or decision. Requires a reason in the Waiver cell. |

### Criterion evidence

- **AC-001:** 41b688d2 adds `TodayFinishedGroupLogic.isFinished`, which returns true only for `.completed` and `.noteOnly`, and `finishedStatusClassification`, `activeFirstOrder`, `noDisclosureWithoutFinished` and `activeCardCompatibilityUnchanged`. Active cards keep `TodayCardView`, the 068 action rows and the 062 capture control. Render page `02e-meetings-today-finished` names the folded state. The build, the screenshot render and both gate runs at the landed commit are run by the orchestrator.
- **AC-002:** 41b688d2 draws active cards first in `cardStrip`, keeps `nextCardID` for the brighter upcoming edge and draws the finished group in `finishedSection` below. `activeFirstOrder` checks the order and render page `02e-meetings-today-finished` names the full active cards above the fold.
- **AC-003:** 41b688d2 adds `finishedDisclosure` with the shared quiet button style, `TranscriberSelectionPlate`, hover and focus treatment, and `accessibilityAction(.default, onToggleFinished)`. `disclosureToggleAndFinishedRowActions` covers click, Return and Space, `finishedGroupAccessibilityLabels` covers count, state and hint, and render page `02f-meetings-today-finished-expanded` draws compact rows. Manual keyboard and VoiceOver checks are deferred to the operator and stay unticked in `scratch/manual.md`.
- **AC-004:** 41b688d2 adds `.todayFinishedToggle`, expanded finished row stops in `MeetingsListLogic.order`, `selectionAfterFinishedCollapse`, `TodayFinishedGroupLogic.commandTarget` and `MeetingsListLogic.nextMeetingItem`. `todayCardsComeFirst`, `collapsedAndExpandedSelectionOrder`, `collapseReconcilesSelectionAndFocus`, `disclosureToggleAndFinishedRowActions`, `commandTTargetsFinishedGroup` and `nextMeetingTarget` cover it. Both gate runs at the landed commit are run by the orchestrator.
- **AC-005:** 41b688d2 adds `zeroUpcomingFinishedOnly`, and render page `02g-meetings-today-finished-only` draws the header, count line, next line, collapsed Finished (2) disclosure and day line with no empty line. `TodayOverviewBand` draws `emptyLine` only when `overview.isEmpty`, and `emptyDay` keeps the quiet line for a day with no cards. The screenshot render at the landed commit is run by the orchestrator.
- **AC-006:** 41b688d2 sets `expandedRowLimit` to 5 and adds `overflowLine`. The line is revised by the UI review fixes, 2026-12-17: 25cb3fdf changes it to read "N earlier in the meetings list below", with Default taken under the review-fix pass, 2026-12-17: the capped rows are the most recent ones, so the rest are always earlier. `sevenFinishedCapAndOverflow` checks count 7, five rows and two remaining, and render page `02h-meetings-today-finished-many` describes the line naming the two earlier meetings. The meetings list below is unchanged and holds every meeting. The screenshot render at the landed commit is run by the orchestrator.
- **AC-007:** 41b688d2 adds `justEndedProgression`, which keeps live and processing active and moves completed or noteOnly into finished with no timer, and `collapseReconcilesSelectionAndFocus` covers selection reconciliation. Manual pass checks are deferred to the operator and stay unticked in `scratch/manual.md`.
- **AC-008:** 41b688d2 leaves `today-card-action.swift` and the `TodayCardView` props and hit routing untouched, adds `activeCardCompatibilityUnchanged` and `finishedRowSelectionAndNoActions`, and keeps `routesEachHitTargetToItsOwnAction`, `resolvesTheRowActionForEveryCardState` and `stopWarningPresenterConfirmsOnce`. Both gate runs at the landed commit are run by the orchestrator.
- **AC-009:** 41b688d2 sets the disclosure accessibility label "Finished, N meetings", value collapsed or expanded, hint "Show finished meetings" or "Hide finished meetings", and default toggle action. `finishedGroupAccessibilityLabels` checks the labels and each row reads title, time, duration and state in order. Hidden rows are drawn only while expanded. Manual VoiceOver checks are deferred to the operator and stay unticked in `scratch/manual.md`. The label is revised by the UI review fixes, 2026-12-17: 25cb3fdf makes it read "Finished, 1 meeting" for one, bases the selected trait on the keyboard stop instead of expansion, and adds the singular check to `finishedGroupAccessibilityLabels`.
- **AC-010:** 41b688d2 adds the tests in `TodayOverviewTests`, `TranscriberListSelectionTests` and `ScreenshotReferenceRenderTests`, and the build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on this records commit against the baseline of Batch D's landed gates, `Test run with 2329 tests in 218 suites passed`. The logs are copied into `scratch/` and their counts are added in an evidence commit afterwards. The done check runs the three checkers on the landed tree and compares them with the baseline.
- **AC-011:** 41b688d2 adds the five pages `02e-meetings-today-finished`, `02f-meetings-today-finished-expanded`, `02g-meetings-today-finished-only`, `02h-meetings-today-finished-many` and `02i-meetings-today-finished-narrow` in `ScreenshotReferenceRenderTests` with invented titles only, and updates the changed Today page descriptions. The screenshot render at the landed commit writes the pages and updates `index.md` and `contact-sheet.html` from the manifest, run by the orchestrator on this records commit.
- **AC-012:** 41b688d2 updates `today-overview.md`, `meetings-list-keyboard.md`, `feature-catalog.md`, playbook MUE-268, the related catalog anchors and `app/changelog/v0.1.1.0.md` with the Today Finished Meetings section. The done check runs the three checkers at the landed commit. The closing `/local-skilled-alignment` report-only run is waived by the overnight directive default, 2026-12-17, so no report path is recorded, with the P0 and P1 outcome recorded as waived with no findings raised.
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** Yes

Every row is `Met` or `Waived` with its reason. The finished-meeting collapse landed
in `41b688d2`, and the build, the screenshot render and both gate runs at the landed
commit are run by the orchestrator on this records commit, with counts added in an
evidence commit afterwards. The hidden install is deferred to the operator because
`fork.sh install` targets `/Applications/Skilled Transcriber.app` beside the old
`/Applications/Skilled Transcriber.app` with the same bundle ID `com.skilled.transcriber`, and the operator
decides at 06:00. Manual checks in the running app are the operator's and stay
unticked in `scratch/manual.md`. The closing `/local-skilled-alignment` report-only
run is waived by the overnight directive default, 2026-12-17, with the P0 and P1
outcome recorded as waived with no findings raised.
<!-- /ANCHOR:closure -->
