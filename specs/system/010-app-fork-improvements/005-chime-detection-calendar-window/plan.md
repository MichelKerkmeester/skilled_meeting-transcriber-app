---
title: "Implementation Plan: Phase 5: chime-detection-calendar-window"
description: "Add a second grace period for calendar auto-record and pass it at both controller sites."
trigger_phrases:
  - "chime detection calendar window plan"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 5: chime-detection-calendar-window

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift 6 toolchain on macOS, SwiftPM package `transcriber-app/native/TranscriberNative`, bash for `scripts/fork.sh` |
| **Framework** | Foundation only. The policy is plain value logic |
| **Storage** | None |
| **Testing** | Swift Testing suites in `TranscriberTests`, run with `swift test --filter 'MeetingCandidateResolverTests|MeetingNotificationControllerTests|GoogleCalendarTests'` |

### Overview
Add a second grace constant for calendar auto-record and pass it at the two controller sites. Prove it with policy tests, then check a late start and a Slack huddle in the installed app. The Chime half of the first plan was dropped by the operator on 2026-12-05.

### Patch
- **File**: `transcriber-app/fork/patches/0007-late-calendar-auto-record.patch`
- **Size estimate**: S, about 40 source lines and 160 test lines in 2 source files
- **Applies after**: every patch with a lower number. It is saved in the authoring clone on top of them.
- **Patch 0001**: This phase adds a new patch and does not amend 0001. Patch 0001 keeps its one purpose, the auto-record of detected meetings. This patch touches `TranscriberController.swift` at lines 4876-4880 and 4897-4899. The nearest hunk of 0001 is at lines 4826-4830, 46 lines above, so no hunk overlaps. `Models.swift` is untouched.

### Unknowns
- Whether calendar auto-record is on in the operator's config. The manual check only applies when it is.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [ ] `ls transcriber-app/fork/patches | wc -l` prints 6, so every earlier patch is saved
- [ ] The anchor checks in `tasks.md` Phase 1 print the lines this plan quotes
- [ ] `git status --short -- transcriber-app scripts/fork.sh` shows only changes that earlier phases of this packet made

### Definition of Done
- [ ] All acceptance criteria met
- [ ] `gate 'MeetingCandidateResolverTests|MeetingNotificationControllerTests|GoogleCalendarTests'` exits 0 and its last lines say `passed`
- [ ] `bash scripts/fork.sh build` ends with a line that starts with `ok` and names `fork settings`
- [ ] Docs updated (spec/plan/tasks)
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
Second grace period beside the first

### Key Components
- **`ScheduledMeetingNotificationPolicy.autoRecordGracePeriod`**: Without a second constant, widening the window would also widen the start prompt.
- **`TranscriberController` calendar loop**: Two call sites pass the constant.

### Data Flow
The calendar timer asks the policy for auto-record candidates with the wider window, the controller checks the window again after the call-assertion read and then asks or records.
### Design Contract

Added by the final review of 2026-12-05, so the implementation needs no guesswork. The names and the wording below are binding.

- **No Chime.** The operator dropped Chime detection on 2026-12-05. The patch adds no `chime` case, no normalizer branch and no `dedicatedApps` row. A search of the saved patch for `chime`, without case, finds nothing.
- **Grace period.** `static let autoRecordGracePeriod: TimeInterval = 600` beside `startPromptGracePeriod`. `autoRecordCandidates(from:now:hiddenEventIDs:gracePeriod:)` gets the new last parameter with the default `startPromptGracePeriod`, so existing callers and tests keep today's 90 seconds.
- **End-date bound.** Inside `autoRecordCandidates` the filter becomes `shouldShowStartTimePrompt(for: event, now: now, hiddenEventIDs: hiddenEventIDs, gracePeriod: gracePeriod) && (gracePeriod <= startPromptGracePeriod || now < event.endDate)`. A longer grace never starts a recording for an event that has already ended.
- **Controller.** Pass `gracePeriod: ScheduledMeetingNotificationPolicy.autoRecordGracePeriod` to `autoRecordCandidates` at line 4876 and to `shouldShowStartTimePrompt` at line 4897. The call at line 5066 stays as it is. The second check has no end-date bound, because the first filter already dropped ended events in the same pass.
- **Tests.** The three calendar tests build their events with `UnifiedCalendarEvent(...)` directly, as the helper at `MeetingNotificationControllerTests.swift:383-398` does, because that helper fixes the end date at 30 minutes:
  - `autoRecordCandidatesAcceptLateStart`: an event that started 180 seconds ago and ends in 27 minutes is returned with `gracePeriod: autoRecordGracePeriod` and is not returned with the default.
  - `autoRecordCandidatesStopAtEventEnd`: an event that started 300 seconds ago and ended 60 seconds ago is not returned with `gracePeriod: autoRecordGracePeriod`.
  - `startPromptKeepsNinetySecondWindow`: `shouldShowStartTimePrompt` with its default is true 89 seconds after the start and false 91 seconds after it. This test also passes before the change. It guards the prompt window.
- **Handled while recording (amendment of 2026-12-05, ADR-002).** `static func lateAutoRecordEvents(from:now:hiddenEventIDs:) -> [UnifiedCalendarEvent]` returns `autoRecordCandidates(..., gracePeriod: autoRecordGracePeriod)` filtered to `startDate <= now - startPromptGracePeriod`. The controller adds one statement after `scheduleRecordingConflictNotification()` in the `if isMeetingRecording()` branch: `autoRecordedCalendarEventIDs.formUnion(lateAutoRecordEvents(...).map { notificationKey(id: $0.id, startDate: $0.startDate) })`. The helper holds the constant, so `grep -c 'autoRecordGracePeriod'` on the controller still prints 2. Events inside the first 90 seconds stay with the conflict notice. The tests are `lateAutoRecordEventsIncludeLateStart`, `lateAutoRecordEventsBoundaries`, `lateAutoRecordEventsSkipEndedEvent` and `lateAutoRecordEventsRequireJoinableEvent`.

<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:affected-surfaces -->
## FIX ADDENDUM: AFFECTED SURFACES

| Surface | Current Role | Action | Verification |
|---------|--------------|--------|--------------|
| `autoRecordDetectedMeetingIfEnabled` from patch 0001 | Consumer of the raw value | unchanged | `AppConfigTests` and the Slack check |
| `TranscriberController.swift:5066` | Second consumer of `autoRecordCandidates`, for the conflict notice | unchanged, keeps 90 seconds | Test `startPromptKeepsNinetySecondWindow` |
| `MeetingAssertionAutoStop.swift:82` | Auto-stop targets | unchanged | Out of scope |
<!-- /ANCHOR:affected-surfaces -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`. It owns the Setup, Implementation and Verification phase checkboxes and task state.

Setup rebuilds the authoring clone and re-reads `ScheduledMeetingNotificationPolicy.swift:21-22` and both controller sites. Implementation edits the policy and two sites in `TranscriberController.swift`, then saves patch 0007. Verification runs the three suites and `bash scripts/fork.sh build`. The phase ends with a commit and push on the operator's go-ahead.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

The one command is `gate 'MeetingCandidateResolverTests|MeetingNotificationControllerTests|GoogleCalendarTests'`. It must exit 0 and end with a `passed` line. `gate` is defined in the `tasks.md` notation block and runs the same sync and `swift test` call as `run_tests` in `scripts/fork.sh`.

| Test Type | Scope | Tools |
|-----------|-------|-------|
| Unit | Window, end bound and unchanged prompt in `MeetingNotificationControllerTests` | Swift Testing |
| Regression | `MeetingCandidateResolverTests`, unchanged, as a guard that detection is left alone | Swift Testing |
| Integration | `GoogleCalendarTests`, which already calls `autoRecordCandidates` at line 575 | Swift Testing |
| Manual | Late app start and one Slack huddle after install point B | Skilled Transcriber |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|------------|------|--------|-------------------|
| Swift toolchain and `swift test` | External | Green | No test can run and the phase stops |
| Network access to `github.com/the upstream project` for the authoring clone | External | Green | The patch cannot be saved with upstream blob ids |
| "Apple Development" signing identity for `fork.sh build` | Internal | Green | The build refuses with exit 2 |
| Skilled Transcriber closed for `fork.sh install` | Internal | Operator step | The install refuses with exit 2 and the user-visible check waits |
| Patch 0001 and phase 001 | Internal | Green | This patch cannot be saved on the right base |
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: A recording starts for a meeting the operator did not join, or a Slack huddle no longer auto-records.
- **Procedure**: Run `git apply --directory=transcriber-app --reverse transcriber-app/fork/patches/0007-late-calendar-auto-record.patch`, delete that patch file, remove this phase's entries from the test filter list in `scripts/fork.sh` and its row in `transcriber-app/fork/README.md`. Then run `bash scripts/fork.sh build`. If the patch was already installed, the operator quits Skilled Transcriber and the session runs the undo line that `fork.sh install` printed, which restores the dated app backup from `~/Library/Application Support/transcriber-fork/backups/` and the dated config backup. A fresh `bash scripts/fork.sh install` of the rebuilt app is the other route. No later phase changes these lines. Dropping this patch needs no other patch to be saved again.
<!-- /ANCHOR:rollback -->

---

<!-- ANCHOR:phase-deps -->
## L2: PHASE DEPENDENCIES

```
Setup ──► Implementation ──► Verification
```

| Phase | Depends On | Blocks |
|-------|------------|--------|
| Setup | Phase 004 for patch order, patch 0001 and phase 001 for the base | Implementation |
| Implementation | Setup | Verification |
| Verification | Implementation | Phase 006 |
<!-- /ANCHOR:phase-deps -->

---
