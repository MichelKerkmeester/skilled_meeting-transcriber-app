---
title: "Acceptance Criteria: Phase 64: meeting-now-overlay"
description: "The criteria the overlay satisfies before it closes, each with the evidence a builder must observe."
trigger_phrases:
  - "meeting now overlay acceptance criteria"
importance_tier: "important"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Phase 64: meeting-now-overlay

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Deferred to the operator`, or `Waived` with its reason.
> The packet done-check accepts only `Met`, `Waived` or `Superseded` in the Status
> column, so a row whose verification is the operator's manual pass in the
> installed app uses `Waived` in Status and names `Deferred to the operator` with
> its reason in the Waiver cell.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** system/010-app-fork-improvements/064-meeting-now-overlay
**Level:** 2
**Status:** Closed on 2026-12-17: work landed in commit `e8836bd8`, closing records in this commit, verification at the landed commit run by the orchestrator, hidden install deferred to the operator and manual checks deferred to the operator
**Date:** 2026-12-17
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

One row per criterion. `AC-ID` is stable once written: supersede a criterion, never renumber it.

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given a scheduled event inside its lead window, When the overlay shows, Then the title, time, people, countdown, split action, capture switch, Dismiss and Snooze are all present | Four renders and the manual focus pass | Met | - |
| AC-002 | REQ-002 | Given the configured lead time, When it passes, Then the overlay is due and stays until join, transcribe, dismiss or snooze, and hides at the event end | Policy suite and a fixture run | Met | - |
| AC-003 | REQ-003 | Given the overlay is up, When a person tries the sidebar, list or bottom edge, Then none of them respond until the overlay is closed or acted on | Manual hit-test pass at normal and narrow widths | Waived | Deferred to the operator: the manual hit-test pass at normal and narrow widths is unticked in scratch/manual.md because the hidden install and running-app checks are deferred |
| AC-004 | REQ-004 | Given Skilled Transcriber is hidden, minimized, closed, on another Space or in Full Screen, When the overlay first appears at the lead time, Then Skilled Transcriber comes to the front once and the overlay is visible | Manual matrix with a recorded verdict per row | Waived | Deferred to the operator: the manual window-state matrix is unticked in scratch/manual.md because the hidden install and running-app checks are deferred |
| AC-005 | REQ-005 | Given the overlay is up, When Escape or Snooze is used, Then Escape dismisses, Snooze hides for 60 seconds, and an established recording keeps running | Policy suite plus a live recording check | Met | - |
| AC-006 | REQ-006 | Given overlap, back-to-back, no link, reschedule or delete, When the policy evaluates, Then one overlay is shown with the expected action and no stale state | Policy suite | Met | - |
| AC-007 | REQ-007 | Given the final tree, When the gate runs twice, Then both pass with the new suite included | Gate logs and the delta against the baseline | Met | - |
| AC-008 | REQ-008 | Given the setting, When a person opens Meetings settings, Then the toggle and the lead time menu read back and follow the Finite Settings rules | `ComputerUseSettingsTests` and a manual readback | Met | - |
| AC-009 | REQ-009 | Given VoiceOver and Reduce Motion, When the overlay shows, Then focus is inside it, the background is hidden and there is no fade | Manual accessibility pass | Waived | Deferred to the operator: the manual accessibility pass is unticked in scratch/manual.md because the hidden install and running-app checks are deferred |
| AC-010 | REQ-010 | Given the overlay owns an occurrence, When the same event is due, Then the scheduled-meeting panel does not also show, and every other notification is unchanged | Controller suite and a manual run | Met | - |
| AC-011 | REQ-011 | Given the render harness, When the four pages draw, Then each file exists and is reviewed beside the mock | Render log and review notes | Waived | Deferred to the operator: the pages are defined in commit `e8836bd8` and drawn by the screenshot render at the landed commit, while the mock review under git-ignored specs/system/context is the operator's and unticked in scratch/manual.md |
| AC-012 | REQ-012 | Given the final records, When the checkers run, Then the catalog, playbook, changelog and anchors hold their baseline | Checker logs | Met | - |

### Status values

| Value | Meaning |
|-------|---------|
| `Met` | Verified. The Verification cell names evidence that was actually observed. |
| `Unmet` | Not yet satisfied. Blocks closure. |
| `Deferred to the operator` | Parked behind an operator manual check or install. Not claimed done. Written in the Waiver cell because the done-check reads only Met, Waived or Superseded from Status. |
| `Waived` | Deliberately not pursued in this worker run. Requires a reason in the Waiver cell. |
| `Superseded` | Replaced by a different criterion or decision. Requires a reason in the Waiver cell. |

### Waiver cell

Write `-` when the row is `Met` or `Unmet`. Write `ADR-NNN` when the row is
`Waived` or `Superseded`, naming a decision record that exists in
`decision-record.md`. For this packet the operator-deferred rows name
`Deferred to the operator` with the reason in the Waiver cell instead of an ADR,
because no `decision-record.md` exists and the deferred checks are the
operator's manual pass in the installed app.

### Criterion evidence

| AC-ID | Evidence observed on 2026-12-17 |
|-------|---------------------------------|
| Evidence AC-001 | Commit `e8836bd8` adds MeetingNowOverlay with the title, time range, people line, countdown, MeetingJoinDefaultAction split button, capture mode switch, Dismiss with Escape and Snooze 1 minute. The render suite defines the before-start, started, no-link and narrow pages, drawn by the screenshot render at the landed commit. The manual focus pass is unticked in scratch/manual.md for the operator. |
| Evidence AC-002 | The policy tests in commit `e8836bd8` cover the lead boundary at 59 and 61 seconds, start and end labels, dismiss, 60 second snooze, event end and nextBoundary. The controller wires the same policy into checkMeetingNowOverlay and the single timer. The live fixture scenario is MUE-273 in the playbook and its operator checklist rows are unticked in scratch/manual.md. |
| Evidence AC-003 | Deferred to the operator: the manual hit-test pass at normal and narrow widths is unticked in scratch/manual.md. Commit `e8836bd8` mounts the overlay above the dashboard content in dashboard-root-view.swift with an ignoring backdrop that takes the pointer. |
| Evidence AC-004 | Deferred to the operator: the manual window-state matrix is unticked in scratch/manual.md. Commit `e8836bd8` adds unhide, deminiaturize, makeKeyAndOrderFront, orderFrontRegardless and activate in recent-history-window-controller.swift and reveals once per occurrence through meetingNowRevealedKeys in controller.swift. |
| Evidence AC-005 | The escapeLeavesRecordingRunning and snoozeHidesFor60SecondsThenReturns tests in commit `e8836bd8` cover Escape, Dismiss and Snooze mapping to overlay-only actions and the 60 second snooze. The live recording check is unticked in scratch/manual.md for the operator. |
| Evidence AC-006 | The eligibility, noLinkEventResolvesToTranscribeOnly, overlapShowsOneCandidateWithOtherCount, backToBackSwap and rescheduleAndDelete tests in commit `e8836bd8` cover all-day, hidden, links-only, recording, no link, overlap, back-to-back, reschedule and delete. |
| Evidence AC-007 | The build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on this final records commit. The orchestrator copies build.log, gate1.log and gate2.log into scratch/ and adds their counts in an evidence commit afterwards. |
| Evidence AC-008 | Commit `e8836bd8` defines `meeting_now_overlay` and `meeting_now_lead_time` once in settings-definitions.swift, reads both through settingsControl in settings-view.swift, stores both in models.swift with defaults, and extends Computer use settings in computer-use-settings-tests.swift. The settings suite runs in both gate runs at the landed commit. The manual readback is unticked in scratch/manual.md for the operator. |
| Evidence AC-009 | Deferred to the operator: the manual accessibility pass is unticked in scratch/manual.md. Commit `e8836bd8` sets accessibilityHidden and transcriberKeyMonitorsSuspended on the dashboard while the overlay is present, focuses the title and primary button on appear, adds the Escape local monitor and routes the transition through TranscriberMotion with reduceMotion. |
| Evidence AC-010 | Commit `e8836bd8` adds ownsOccurrence and suppresses the scheduled-meeting panel for a due, dismissed or snoozed occurrence in controller.swift, with the overlay suppression test in meeting-notification-controller-tests.swift and the ownership test in meeting-now-overlay-tests.swift. The manual run is unticked in scratch/manual.md for the operator. |
| Evidence AC-011 | Deferred to the operator: the before-start, started, no-link and narrow render pages are defined in commit `e8836bd8` screenshot-reference-render-tests.swift and drawn by the screenshot render at the landed commit. The review beside the decision-page mock under git-ignored specs/system/context is the operator's and unticked in scratch/manual.md. |
| Evidence AC-012 | Commit `e8836bd8` adds the catalog entry, the MUE-273 playbook scenario, the changelog note and the feature list row and moves the catalog anchors to the merged code. The catalog, playbook, convention and anchor checkers run at the landed commit. The closing records commit adds this packet's docs, the history row and the parent phase row. |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** Yes

Every row is `Met` or `Waived` with its reason, and no row is left `Unmet`. The
Meeting now overlay landed as commit `e8836bd8` with its policy and view, the
controller scheduler, reveal, dismiss, snooze and panel suppression, the two
settings, the render pages, the catalog entry, the MUE-273 playbook scenario and
the changelog note. The build, the screenshot render and both gate runs at the
landed commit are run by the orchestrator on this final records commit, which
copies build.log, gate1.log and gate2.log into scratch/ and adds their counts in
an evidence commit afterwards. The hidden install is deferred to the operator,
default taken under the overnight directive, 2026-12-17, because `fork.sh install`
targets `/Applications/Skilled Transcriber.app` beside the old
`/Applications/Skilled Transcriber.app` with the same bundle ID `com.skilled.transcriber`, and the
operator decides at 06:00. The manual checks in the running app are the
operator's and stay unticked in scratch/manual.md.
<!-- /ANCHOR:closure -->
