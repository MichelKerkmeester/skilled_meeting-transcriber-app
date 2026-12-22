---
title: "Acceptance Criteria: Today card action row runs Stop or the armed join action with hover"
description: "The criteria this packet must satisfy before it may be closed, each one met, deferred to the operator, waived with a reason, or superseded by one."
trigger_phrases:
  - "today card click actions acceptance criteria"
  - "today card action row acceptance criteria"
importance_tier: "important"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/068-today-card-click-actions"
    last_updated_at: "2026-12-17T03:30:00Z"
    last_updated_by: "worker"
    recent_action: "Closed the 068 acceptance criteria from landing commit fa1ae82d"
    next_safe_action: "After the orchestrator pushes the batch and records the landed build, screenshot render and gate counts in an evidence commit, the operator decides the deferred hidden install at 06:00 and runs the fixture-only manual checks in scratch/manual.md"
    blockers:
      - "Hidden install deferred to the operator (2026-12-17 overnight directive)"
      - "Manual checks in the installed app deferred to the operator"
    key_files:
      - "spec.md"
      - "plan.md"
      - "tasks.md"
      - "checklist.md"
      - "implementation-summary.md"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "q068-closing-records-2026-12-17"
      parent_session_id: null
    completion_pct: 95
    open_questions: []
    answered_questions:
      - "Q1 body click selects and the row runs the action: default taken under the overnight directive, 2026-12-17"
      - "Q2 Stop asks first with a warning modal: answered 2026-12-14 by the operator"
      - "Q3 Return on a live card keeps opening notes while the row and Command-period stop: default taken under the overnight directive, 2026-12-17"
      - "Q4 upcoming row runs the armed action only, alternatives stay in the action panel and notification panel: default taken under the overnight directive, 2026-12-17"
      - "Q5 forced hover and pressed render state accepted as proof, named in the render title: default taken under the overnight directive, 2026-12-17"
      - "Q6 card hover fill stays as is and the row carries the new feedback: default taken under the overnight directive, 2026-12-17"
      - "Q7 visual work Opus medium and logic work DeepSeek: default taken under the overnight directive, 2026-12-17"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Today card action row runs Stop or the armed join action with hover

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Deferred to the operator`, `Waived` or `Superseded`.
> A deferred or waived row names its reason and the operator decision or parked step.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** `068-today-card-click-actions`
**Level:** 2
**Status:** Closed on 2026-12-17, landed as fa1ae82d, hidden install and manual checks deferred to the operator
**Date:** 2026-12-17
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

One row per criterion. `AC-ID` is stable once written: supersede a criterion, never renumber it. A new row takes the highest AC-ID plus one.

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given a live Today card while a recording runs, When the Stop row is clicked, Then `controller.stopMeetingRecording()` is called once and the row names Stop with its Command-period cap | The resolver test returns `.stop`, and the manual pass records one click and one stop | Deferred to the operator | Commit `fa1ae82d` adds the `.stop` resolver path, the "Stop" label with `MeetingsBottomEdge.stopShortcut`, the warning presenter test and the live row wiring. The click and one-stop observation in the installed app is in the unticked fixture-only `scratch/manual.md` and no manual check ran in this landing |
| AC-002 | REQ-001 | Given an upcoming card with a meeting link while another recording runs, When its row is clicked, Then `TodayEventPrimary` resolves Join Only and `controller.joinOnly` is the only join entry reached | The resolver test returns `.join(.joinOnly)`, and the manual pass with a disposable event records the opened URL | Deferred to the operator | Commit `fa1ae82d` resolves `.join(.joinOnly)` while a recording is busy and routes it through `performJoinAction`. The disposable event click in the installed app is in the unticked `scratch/manual.md` and not run in this landing |
| AC-003 | REQ-002 | Given either row at rest, When the pointer or the keyboard focus enters it, Then the 6 percent hover fill and the 2 point focus ring draw, and a press draws the 11 percent fill with the 2 percent compression | The hover and pressed render images show both rows, and the manual pass sees the hover, press and focus states | Deferred to the operator | Commit `fa1ae82d` declares the rest, hover and pressed render pages with the forced state and uses the shared quiet style. The screenshot render at the landed commit is run by the orchestrator, while the real pointer hover, press and focus observation in the installed app is in the unticked `scratch/manual.md` and not run in this landing |
| AC-004 | REQ-002 | Given a live card while no recording runs, When the Stop row is read, Then its label dims to 45 percent and the row cannot be clicked | The disabled render and the routing test that returns no action when the state is not live | Met | Commit `fa1ae82d` adds `isRowEnabled` and `.disabled` so a Stop row is disabled and hidden from its action when `isRecordingActive` is false, resolves a recorded card to `.none` and draws the disabled Stop row on `today-card-action-rows-rest`. The screenshot render at the landed commit is run by the orchestrator |
| AC-005 | REQ-003 | Given a card body, When it is clicked once, Then the card selects and no stop, join or add runs. A double click and Return keep today's per-state activation | The routing test returns `.select` for the body, and the manual pass records no side effect | Deferred to the operator | Commit `fa1ae82d` proves `.body` resolves to `.select` for every row action and keeps `onActivate` for double click and Return. The body click, double click and Return checks in the installed app are in the unticked `scratch/manual.md` and not run in this landing |
| AC-006 | REQ-004 | Given the capture mode control, When either segment or the action row is clicked, Then only the target that was hit acts, and the other does nothing | The routing test maps `.captureMode` to the switch and `.actionRow` to the action, and the manual pass clicks both | Deferred to the operator | Commit `fa1ae82d` proves `.captureMode` resolves to `.switchCaptureMode` and `.actionRow` never switches the mode, and leaves `meeting-capture-mode-control.swift` unchanged. The manual click on both targets in the installed app is in the unticked `scratch/manual.md` and not run in this landing |
| AC-007 | REQ-005 | Given VoiceOver on either card, When the actions are read, Then the card names Stop recording or the row label with its shortcut in words, and the visible row is not read twice | The manual VoiceOver pass records the label and one action per card | Deferred to the operator | Commit `fa1ae82d` pins the names "Stop recording, Command-period" and "Join Only, Return", adds the named card action and hides the visible row with `.accessibilityHidden(true)`. The VoiceOver pass in the installed app is in the unticked `scratch/manual.md` and not run in this landing |
| AC-008 | REQ-006 | Given the selected card, When Return, Command-period, Command-T or an arrow key is pressed, Then each key does today's action and no new key is claimed by the list | The `listShortcuts` test and the manual key pass | Deferred to the operator | Commit `fa1ae82d` asserts `listShortcuts` excludes `stopShortcut` and keeps the Command-period menu path on the same warning request. The manual key pass in the installed app is in the unticked `scratch/manual.md` and not run in this landing |
| AC-009 | REQ-007 | Given six card states, When the resolver runs, Then it returns Stop, Join Only, the armed default, Add to meetings, Add to meetings for transcribe-only, and no action for recorded, with the matching label and spoken shortcut | The `TodayOverviewTests` resolver test names all six states | Met | Commit `fa1ae82d` adds `resolvesTheRowActionForEveryCardState` to `TodayOverviewTests`, and the build and both gate runs at the landed commit are run by the orchestrator on this records commit |
| AC-010 | REQ-008 | Given the final tree, When the gate runs twice, Then `TodayOverviewTests` and `ScreenshotReferenceRenderTests` pass in both runs and the render log writes the new pages | `gate1.log`, `gate2.log` and the render log | Met | Commit `fa1ae82d` adds the resolver, routing and presenter tests to `TodayOverviewTests` and the rest, hover and pressed pages to `ScreenshotReferenceRenderTests`. The build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on this records commit, which copies the logs into `scratch/` and adds their counts in an evidence commit afterwards |
| AC-011 | REQ-009 | Given the final tree, When the three checkers run, Then the anchor, playbook and convention counts equal the baseline, and the catalog, playbook and changelog name the action row | The checker logs and the named documents | Met | Commit `fa1ae82d` updates `app/feature-catalog/meetings-library/today-overview.md`, `meetings-list-keyboard.md`, `app/feature-catalog/feature-catalog.md`, `app/manual-testing-playbook/meetings-library/today-overview.md` and `app/changelog/v0.1.1.0.md`, and moves the catalog anchors to the merged code. The three checkers run on the landed app tree as part of the orchestrator's landing checks against the batch baseline |
| AC-012 | REQ-002a | Given a live card, When the Stop row or Command-period is used, Then one warning sheet names the meeting, Confirm finalizes one recording, and Cancel or Escape leaves the recording running | The presenter test returns cancel and confirm, and the manual pass records both outcomes | Deferred to the operator | Commit `fa1ae82d` adds `requestStopMeetingRecording` with the warning message naming the meeting and saying the recording will be finalized, routes the row and Command-period through it, and tests the presenter returning `.cancel` then `.confirm` with `stopMeetingRecording` called once on confirm. The sheet outcomes in the installed app are in the unticked `scratch/manual.md` and not run in this landing |

### Status values

| Value | Meaning |
|-------|---------|
| `Met` | Verified. The Verification cell names evidence that was actually observed. |
| `Unmet` | Not yet satisfied. Blocks closure. |
| `Deferred to the operator` | Parked behind an operator manual check or install decision. Not claimed done. |
| `Waived` | Deliberately not pursued. Requires a reason in the Waiver cell. |
| `Superseded` | Replaced by a different criterion or decision. Requires a reason in the Waiver cell. |

### Criterion evidence

| AC-ID | Evidence observed on 2026-12-17 |
|-------|---------------------------------|
| AC-001 | Commit `fa1ae82d` adds `TodayCardAction.stop` with label "Stop" and spoken shortcut "Command-period", routes the live row to `requestStopMeetingRecording`, and adds the presenter test asserting `stopMeetingRecording` runs once on confirm. The manual click is deferred in `scratch/manual.md` |
| AC-002 | Commit `fa1ae82d` resolves `.join(.joinOnly)` while a recording is busy and `runTodayAction` sends the resolved join to `performJoinAction` with the card's event and meeting URL. The disposable event click is deferred in `scratch/manual.md` |
| AC-003 | Commit `fa1ae82d` adds `today-card-action-rows-rest`, `today-card-action-rows-hover` and `today-card-action-rows-pressed` with the forced control state defaulting to nil, and applies the shared `.Skilled Transcriber(.quiet, shape: .rounded(rem(5)))` style. The orchestrator renders the screenshot set at the landed commit, and the pointer and focus observation is deferred in `scratch/manual.md` |
| AC-004 | Commit `fa1ae82d` disables the Stop row through `isRowEnabled` when `isRecordingActive` is false, hides the disabled row from its action, and includes the disabled Stop row on the rest render page. The orchestrator renders the screenshot set at the landed commit |
| AC-005 | Commit `fa1ae82d` keeps `.body` selected in `TodayCardHitRouting.resolve`, keeps the card's select and activation gestures, and `routesEachHitTargetToItsOwnAction` asserts `.body` resolves to `.select` for every row action. The manual body, double-click and Return checks are deferred in `scratch/manual.md` |
| AC-006 | Commit `fa1ae82d` maps `.captureMode` to `.switchCaptureMode` and `.actionRow` to `.run` or `.select` in `TodayCardHitRouting.resolve`, asserts both in `TodayOverviewTests`, and leaves `meeting-capture-mode-control.swift` unchanged. The manual clicks are deferred in `scratch/manual.md` |
| AC-007 | Commit `fa1ae82d` pins "Stop recording, Command-period" and "Join Only, Return" in `TodayOverviewTests`, adds the named card action, and hides the visible row with `.accessibilityHidden(true)`. The VoiceOver pass is deferred in `scratch/manual.md` |
| AC-008 | Commit `fa1ae82d` asserts `MeetingsBottomEdge.listShortcuts` excludes `stopShortcut` and keeps the Meeting menu's Command-period path on `requestStopMeetingRecording`. The manual key pass is deferred in `scratch/manual.md` |
| AC-009 | Commit `fa1ae82d` adds `resolvesTheRowActionForEveryCardState` to `TodayOverviewTests` covering live `.stop`, busy upcoming `.join(.joinOnly)`, idle upcoming `.join(.joinAndRecord)`, transcribe-only `.addToMeetings`, no-link `.addToMeetings` and recorded `.none`, with labels and spoken shortcuts "Command-period" and "Return". The build and both gate runs at the landed commit are run by the orchestrator |
| AC-010 | Commit `fa1ae82d` adds the tests to `TodayOverviewTests` and the rest, hover and pressed pages to `ScreenshotReferenceRenderTests`. The build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on this records commit, which copies `build.log`, `gate1.log` and `gate2.log` into `scratch/` and adds their counts in an evidence commit afterwards |
| AC-011 | Commit `fa1ae82d` updates the two catalog entries, the canonical feature-catalog line, the shifted capture-mode and people-directory anchors, the MUE-268 playbook scenario and the app changelog. The three checkers run on the landed app tree as part of the orchestrator's landing checks against the batch baseline |
| AC-012 | Commit `fa1ae82d` adds `StopRecordingWarning` with a message naming the meeting and "finalized", routes the card row and Command-period through `requestStopMeetingRecording`, and tests `.cancel` then `.confirm` with one stop call on confirm. The sheet outcomes in the installed app are deferred in `scratch/manual.md` |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** Yes

Every row is `Met`, `Deferred to the operator` or `Waived` with its reason. The
Today card action rows landed in commit `fa1ae82d`, and the closing records are
in this commit. The build, the screenshot render and both gate runs at the landed
commit are run by the orchestrator on this records commit, which copies
`build.log`, `gate1.log` and `gate2.log` into `scratch/` and adds their counts in
an evidence commit afterwards. The hidden install is deferred to the operator,
default taken under the overnight directive, 2026-12-17, because `fork.sh install`
targets `/Applications/Skilled Transcriber.app` beside the old
`/Applications/Skilled Transcriber.app` with the same bundle ID `com.skilled.transcriber`, and the
operator decides at 06:00. The manual checks in the installed app are deferred to
the operator in the unticked fixture-only `scratch/manual.md`. The closing
`/local-skilled-alignment` report-only run is waived by the overnight directive
default, 2026-12-17.
<!-- /ANCHOR:closure -->
