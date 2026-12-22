---
title: "Feature Specification: Phase 5: chime-detection-calendar-window"
description: "Calendar auto-record only starts within 90 seconds of the event start. The Chime detection half was dropped by the operator on 2026-12-05."
trigger_phrases:
  - "chime detection calendar window"
  - "phase 5 chime detection calendar window"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 5: chime-detection-calendar-window

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P2 |
| **Status** | Done: closed on 2026-12-18 in the recC lane, manual checks in the running app deferred to the operator |
| **Created** | 2026-12-05 |
| **Branch** | `main` |
| **Parent Spec** | ../spec.md |
| **Phase** | 5 of 10 |
| **Predecessor** | 004-template-transfer-snapshot-fallback |
| **Successor** | 006-summary-language-length-guard |
| **Handoff Criteria** | `transcriber-app/fork/patches/0007-late-calendar-auto-record.patch` is saved and applied to the tree, the gate filter `MeetingCandidateResolverTests|MeetingNotificationControllerTests|GoogleCalendarTests` passes and `bash scripts/fork.sh build` ends with its `ok` line |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

This is **Phase 5** of the Skilled Transcriber app fork improvements specification. It covers research item 10 and ships as one fork patch. Research item 9, Amazon Chime detection, was dropped by the operator's decision of 2026-12-05, because the operator does not join Chime calls. `decision-record.md` holds it as ADR-001. The folder and the patch keep their names, which still say Chime.

**Scope Boundary**: The scheduled meeting policy and three places in `TranscriberController.swift`: the two call sites and one line in the recording branch of the calendar check. The platform enum, the URL normalizer and the notification controller are not touched.

**Scope amendment of 2026-12-05**: The operator approved fixing a regression the final review of the patch found, in this phase ("Fix it, then commit"). The wider window re-offers an event after a recording that the calendar loop did not start, because only the loop writes `autoRecordedCalendarEventIDs`. The fix adds the policy helper `lateAutoRecordEvents` and one statement in the `if isMeetingRecording()` branch of `checkUpcomingCalendarNotifications`. The statement has no unit seam, because the calendar loop is private. `decision-record.md` holds it as ADR-002.

**Dependencies**:
- Patch 0001, which also changes `TranscriberController.swift` and is applied first
- Phase 001, whose patch also changes `TranscriberController.swift` and is applied first

**Deliverables**:
- Patch file `transcriber-app/fork/patches/0007-late-calendar-auto-record.patch`, saved with `git diff --full-index` on top of every earlier patch
- Test filter `MeetingCandidateResolverTests|MeetingNotificationControllerTests|GoogleCalendarTests` added to the gate in `scripts/fork.sh`
- Patch row in `transcriber-app/fork/README.md` section 2

**Patch decision for files shared with patch 0001**: This phase adds a new patch and does not amend 0001. Patch 0001 keeps its one purpose, the auto-record of detected meetings. This patch touches `TranscriberController.swift` at lines 4876-4880 and 4897-4899. The nearest hunk of 0001 is at lines 4826-4830, 46 lines above, so no hunk overlaps. `Models.swift` is untouched.

**Upstream overlap**: None of #638, #642, #644, #648, #611, #413 or #526. The research relates item 10 to #801 and #218, which are about the auto-record setting and not about the 90 second window.

**Repin conflict risk**: Medium. `TranscriberController.swift` is in #642, #644 and #648, and this patch stacks on 0001 and on phase 001 in that file. `ScheduledMeetingNotificationPolicy.swift` is absent from those file lists as read on 2026-12-05. If upstream ships #801, the fork README says to return to the upstream app, and this patch goes with 0001.

**User-visible check after install**: With calendar auto-record on, open Skilled Transcriber three minutes after a calendar meeting with a join link began: the confirmation prompt appears or the recording starts. A Slack huddle still starts recording at once, which proves patch 0001 still works.

**Worth patching**: Yes, when calendar auto-record is on. The Chime half is dropped by decision.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
Calendar auto-record considers an event only while it started less than 90 seconds ago (`ScheduledMeetingNotificationPolicy.swift:22,83-91`), so a laptop opened three minutes into a meeting records nothing. The controller checks the same window a second time at `TranscriberController.swift:4897-4899`.

### Purpose
Calendar auto-record still acts when the app sees the event up to ten minutes late.

### Research Claims Checked
- Item 9, confirmed and then dropped. `grep -c chime` prints 2 for `CalendarMonitor.swift` and 0 for `MeetingCandidateResolver.swift`, so a Chime call is never a detected meeting. The operator does not join Chime calls and dropped this half on 2026-12-05. This phase adds no Chime code.
- Item 10, confirmed. `startPromptGracePeriod` is 90 at line 22 and `autoRecordCandidates` at lines 55-71 filters through `shouldShowStartTimePrompt`. The controller checks the same window a second time at `TranscriberController.swift:4897-4899`, which the research does not name. A wider window must reach both places.
- The dedup set outlives the wider window: `TranscriberController.swift:4863` prunes keys only after one hour.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
$ grep -c chime transcriber-app/native/TranscriberNative/Sources/TranscriberApp/CalendarMonitor.swift transcriber-app/native/TranscriberNative/Sources/TranscriberApp/MeetingCandidateResolver.swift
transcriber-app/native/TranscriberNative/Sources/TranscriberApp/CalendarMonitor.swift:2
transcriber-app/native/TranscriberNative/Sources/TranscriberApp/MeetingCandidateResolver.swift:0
$ sed -n 22p transcriber-app/native/TranscriberNative/Sources/TranscriberApp/ScheduledMeetingNotificationPolicy.swift
    static let startPromptGracePeriod: TimeInterval = 90
$ sed -n 4863p transcriber-app/native/TranscriberNative/Sources/TranscriberApp/TranscriberController.swift
        let cutoff = now.addingTimeInterval(-3600)
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Add `autoRecordGracePeriod` of 600 seconds and use it for calendar auto-record only, never past the event's end
- Pass the wider window at the candidate filter and at the second check in `TranscriberController.swift`
- Mark a joinable event that started 90 to 600 seconds ago and has not ended as handled while a recording runs, so it is not offered again when the recording stops

### Out of Scope
- A user-maintained domain list - the research eliminated it, because the built-in table carries per-provider rules
- Amazon Chime detection - dropped by the operator on 2026-12-05, because no Chime call occurs here. The enum case, the URL normalizer branch, the notification mapping and the `dedicatedApps` row are not built
- A wider window for the start prompt - only auto-record misses a late start, and a late prompt is noise
- A change to `transcriber-app/fork/settings.json` - nothing in this phase needs one

### Files to Change

Source paths are relative to the system folder. `$S` is `transcriber-app/native/TranscriberNative/Sources` and `$T` is `transcriber-app/native/TranscriberNative/Tests/TranscriberTests`. Line ranges are those of the pinned tree at `v0.8.6` with patches 0001 and 0002 applied.

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `$S/TranscriberApp/ScheduledMeetingNotificationPolicy.swift` | Modify | Lines 21-22 new constant, 55-71 grace parameter, 83-91 end-date bound, new helper `lateAutoRecordEvents` |
| `$S/TranscriberApp/TranscriberController.swift` | Modify | Lines 4876-4880 and 4897-4899 pass the auto-record window. One statement in the `if isMeetingRecording()` branch near line 4852 marks late events as handled |
| `$T/MeetingNotificationControllerTests.swift` | Modify | Tests for the late window, the end bound, the unchanged prompt window and `lateAutoRecordEvents` |
| `scripts/fork.sh` | Modify | Three suites added to the test filter list. `MeetingCandidateResolverTests` stays in it as a guard that detection is left alone |
| `transcriber-app/fork/README.md` | Modify | Patch row and patch count |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS
REQ ids run in one sequence across the P0 and P1 tables. A new requirement takes the highest REQ id plus one. validate.sh does not link ids between files.

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | Dropped on 2026-12-05 by ADR-001. Was: a URL on a `chime.aws` host normalizes to platform `chime`. |
| REQ-002 | Dropped on 2026-12-05 by ADR-001. Was: every exhaustive switch over `MeetingCandidate.Platform` handles the new case. |
| REQ-003 | `autoRecordCandidates` returns an event that started up to 600 seconds ago when called with the auto-record window, and never one whose end date has passed. |
| REQ-004 | The start prompt and the conflict notice keep the 90 second window: `shouldShowStartTimePrompt` and `autoRecordCandidates` without a grace argument behave as before. |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-005 | Both controller sites use the auto-record window: the candidate filter at `TranscriberController.swift:4876-4880` and the second check at `TranscriberController.swift:4897-4899`. |
| REQ-006 | Patch 0001 still works: a detected Slack huddle starts recording without a prompt. |
| REQ-007 | Dropped on 2026-12-05 by ADR-001. Was: the Chime desktop app joins `dedicatedApps` only with a verified bundle id. |
| REQ-008 | The patch adds no Chime code: a search of the saved patch for `chime`, without case, finds nothing. |
| REQ-009 | Added on 2026-12-05 by ADR-002. While a recording runs, `lateAutoRecordEvents` returns the joinable, visible events that started 90 to 600 seconds ago and have not ended, and the controller adds their keys to `autoRecordedCalendarEventIDs`. An event inside the first 90 seconds, a longer one, an ended one, one without a join link and a hidden one are not returned. |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: `gate 'MeetingCandidateResolverTests|MeetingNotificationControllerTests|GoogleCalendarTests'` exits 0 and ends with a `passed` line.
- **SC-002**: After install point B, Skilled Transcriber opened three minutes into a calendar meeting acts on it, and a Slack huddle still auto-records.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Dependency | Patch 0001 and phase 001 in `TranscriberController.swift` | This patch is saved on top of both | The authoring clone applies them first. A drop of either means saving this patch again |
| Risk | A late start records a meeting the operator chose to skip | Med | The window is 10 minutes and ends at the event's end. `autoRecordDecision` at lines 10-14 asks first whenever a call is detected or asserted |
| Risk | A recording the operator started by hand leaves no dedup key, so the event is offered again when it stops | Med | Fixed by REQ-009. A recording shorter than the 60 second calendar tick can still miss the marking |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:nfr -->
## L2: NON-FUNCTIONAL REQUIREMENTS
<!-- /ANCHOR:nfr -->

### Performance
- **NFR-P01**: N/A: the policy runs on the existing calendar timer and adds one comparison per event.

### Security
- **NFR-S01**: No new data leaves the app. The platform name is logged to stderr as today.

### Reliability
- **NFR-R01**: An event without an end date cannot occur: `CalendarMonitor.swift:177` skips it.

---

<!-- ANCHOR:edge-cases -->
## L2: EDGE CASES

- Empty input: No calendar events: no candidate and no recording, as today.
- Maximum input: An event that started 600 seconds ago exactly is not a candidate. One second less is.
- Failure path: An event already recorded is skipped through `autoRecordedCalendarEventIDs`, which keeps keys for one hour.
<!-- /ANCHOR:edge-cases -->

---

<!-- ANCHOR:complexity -->
## L2: COMPLEXITY ASSESSMENT

| Dimension | Score | Notes |
|-----------|-------|-------|
| Scope | 5/25 | 2 source files, about 70 lines with tests |
| Risk | 9/25 | Changes when a recording starts, and stacks on patch 0001 |
| Research | 5/20 | One second call site found. One half dropped by the operator |
| **Total** | **22/70** | **Level 2** |
<!-- /ANCHOR:complexity -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

- Answered on 2026-12-05: the operator does not join Amazon Chime calls, so the Chime half is dropped. See ADR-001 in `decision-record.md`.
- Is 600 seconds the right late window? It is a judgment. A shorter value keeps more caution, a longer one catches later starts.
<!-- /ANCHOR:questions -->

---
