---
title: "Implementation Plan: Phase 42: auto-record-calendar-calls"
description: "How calendar auto-record learns to record a detected call that is the calendar meeting: pure policy functions tested first, the two controller paths wired to them, and Aside added to the meeting browser lists."
trigger_phrases:
  - "auto record calendar calls plan"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 42: auto-record-calendar-calls

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift on macOS, Swift Testing |
| **Clone** | `~/transcriber-recovery/042`, a clone of the nested repo at `250fa18` |
| **Cache** | `~/Library/Caches/transcriber-fork-recovery-042` |
| **Work folder** | `~/transcriber-recovery/042-work`: gate and build logs |
| **Testing** | The gate (`TEST_FILTERS` of `scripts/fork.sh`) through `039-work/bin/gate.sh`, `fork.sh build` |

### Overview
Two pure functions in `ScheduledMeetingNotificationPolicy` carry the decision. `autoRecordDecision` gains `detectedCallMatchesEvent` and a `recordDetectedCall` result. `shouldAutoRecordDetectedCall` decides the detected path: a listed platform, or calendar auto-record with a matching event, when nothing records, no attempt was made for the session and no calendar prompt is up. The controller computes the match with the existing room matcher and falls back to the prompt when a start fails.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] Both auto-record paths, the room matcher and the browser lists read
- [x] Aside's scripting dictionary checked for `window`, `active tab` and `URL`

### Definition of Done
- [x] New tests fail on the old sources and pass after
- [x] Gate twice; `fork.sh build` prints `ok`
- [x] `scratch/042.patch` applies to `250fa18`
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

- Detected path (`autoRecordDetectedMeetingIfEnabled`): `matchingCalendarEvent(for:)` selects an event whose room equals the call's and that is running or starts within five minutes, so a late join matches while the event runs.
- Calendar path (`checkUpcomingCalendarNotifications`): a detected call in the event's room returns `recordDetectedCall`; the controller starts it through `startRecordingFromDetectedMeeting`, so auto-stop follows the call, and asks if the start fails.
- Aside: Chromium scripting suite with the same `active tab` and `URL` codes as Chrome, so the existing ScriptingBridge probe reads it.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

### Phase 1: Tests first
Policy, late join and Aside tests in three suites already in the gate; a filtered run on the old sources must fail.

### Phase 2: Implementation
Policy functions, controller wiring, Aside lines.

### Phase 3: Verify and hand back
Gate twice, build, patch with `git apply --check` on a fresh `250fa18` checkout, strict validation.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

- `MeetingNotificationControllerTests`: the decision table with the matched-call row; the detected-path table (toggle on and off, unmatched, platform-listed, recording, attempted, calendar prompt up).
- `GoogleCalendarTests`: an event that started past the 600 second window still matches a call in its room and records; after its end it does not.
- `MeetingCandidateResolverTests`: an Aside helper holding the microphone resolves to an Aside browser candidate; Aside is in the detector and ScriptingBridge lists.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

- No workers; the change is small enough to write by hand.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

Nothing is applied to main. If the patch is applied and must be undone, `git apply -R scratch/042.patch` restores the tree; no config key is added, so an older build reads the same config.
<!-- /ANCHOR:rollback -->
