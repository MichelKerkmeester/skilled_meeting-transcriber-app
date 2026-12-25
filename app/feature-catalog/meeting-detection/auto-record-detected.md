---
title: "Auto-record detected meetings"
description: "A detected meeting starts recording at once when its platform is listed in the auto-record configuration."
trigger_phrases:
  - "auto-record detected meetings"
  - "auto record detected meeting"
  - "auto_record_detected_meeting_platforms"
  - "start recording without the detection prompt"
version: 1.0.0.0
---

# Auto-record detected meetings

## 1. OVERVIEW

A detected meeting starts recording at once when its platform is listed in the auto-record configuration.

In this fork, a platform in the list starts a recording without a click on the detection prompt. The list is stored in the config field `autoRecordDetectedMeetingPlatforms` under the key `auto_record_detected_meeting_platforms`.

---

## 2. HOW IT WORKS

The meeting monitor sends a detected candidate to `onPromptCandidateChanged`. The controller calls `autoRecordDetectedMeetingIfEnabled` before it calls `presentMeetingDetection`. The automatic start happens when the platform raw value is in `autoRecordDetectedMeetingPlatforms`, or when `autoRecordMeetings` is on and the call's room matches a calendar event that a source vouches for with an answer of at most 150 seconds old. A call of a hidden meeting, or of one that already has a recording, never starts by itself and shows the prompt instead. Either way the start also needs a detected session with no earlier automatic attempt, no visible calendar notification, no active recording and no recording that is starting.

`detectedCallMatch` in `ScheduledMeetingNotificationPolicy` decides whose call it is. In one room a hidden or recorded meeting that is running comes first, then another running meeting, then a hidden or recorded one whose call still goes on, then the meeting that starts within five minutes. `CalendarMeetingKeys` keeps such a done meeting past its end until its call has been gone for five minutes, and counts it from an hour before its start for someone who joins early. A desktop call has no link, and only Google Meet and Zoom links name their room. A call that may therefore belong to a done meeting on the same service asks as well. That does not hold back a meeting that a calendar says is running on that service now, when the done one is past its end or has yet to start, so the second of two meetings back to back is recorded and its call does not keep the first one on. A done entry without a link of a known service, such as a hidden focus block, holds back only a call that has no link and no known service either. A done meeting with a link of its own on each calendar knows its call by any of them, also after one of those accounts is switched off during the call. When the app records a call, `recordedMeeting` names the one calendar meeting that then counts as recorded once the recording captures, also for one started by hand while the call is on. `RecordedCall` holds that choice, and what the calendars said at the start for a call that is first seen after the recording. That meeting gets no **switch recording?** question at its start either. It is the meeting whose room the call is in. Without a clear room it is the meeting that runs on the service, or the one that starts within five minutes when none runs and no hidden or recorded one is still on. The next of two meetings back to back therefore keeps its own recording when the first call is recorded shortly before it.

The function records the attempt in `autoRecordAttemptedSuppressionID` and calls `startRecordingFromDetectedMeeting`. An automatic start takes the title of the meeting the decision named, and a click takes it from a matching event in the list. When no event matches, it uses the app name for an unknown platform and the platform display name otherwise. It starts the recording through `startMeetingRecordingFromEntryPoint` with the detected candidate as the auto-stop source and `startOrigin` set to `.detectedPrompt`, then tells the meeting monitor that recording started.

If the start fails, the controller refreshes the meeting monitor and falls through to `presentMeetingDetection` and the prompt path. Each detected session gets one automatic attempt. A non-empty list also counts as a reason to run the meeting monitor. An empty list leaves the prompt path in place for every platform, except a call that calendar auto-record matches to an event.

While a recording runs, `MeetingCallBoundaryPolicy` compares the observed gap since the last media evidence with the stored merge floor (10 seconds by default) and split threshold (60 seconds by default). A gap under the merge floor, or between the merge floor and the split threshold, keeps one recording. A gap at or past the split threshold, or a switch to another meeting platform, is a new meeting. A next call in the room of a hidden meeting ends the recording and starts none. The pending recording switch in the controller is shared by the calendar switch and the detected-call boundary, so the finished meeting transcribes before the next recording starts, and a failed stop leaves the old recording running with no new row.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/controller.swift` | Handler | line 13987: autoRecordDetectedMeetingIfEnabled decides and starts the automatic recording |
| `native/sources/native-app/scheduled-meeting-notification-policy.swift` | Shared | `detectedCallMatch` names the meeting a call belongs to, or that it is a done one, and `RecordedCall` the meeting a recording counts for |
| `native/sources/native-app/meeting-call-boundary-policy.swift` | Shared | line 12: MeetingCallBoundaryPolicy decides merge or a new meeting from the observed gap |
| `native/sources/native-app/models.swift` | Shared | `autoRecordDetectedMeetingPlatforms` stores the platform list under `auto_record_detected_meeting_platforms` |
| `native/sources/native-app/meeting-candidate-resolver.swift` | Shared | `MeetingCandidate` holds the platform, app name and `suppressionID` used by the guard |
| `native/sources/native-app/meeting-auto-stop-policy.swift` | Shared | `MeetingAutoStopSource` carries the detected candidate into the recording |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/calendar-meetings-tests.swift` | Automated test | Checks that the call of a hidden or recorded meeting starts nothing, beside the next meeting in its room, without a link and past its end, and that it holds back neither the next meeting on its service nor any call for want of a link |
| `native/tests/transcriber-tests/models-tests.swift` | Automated test | Checks the default and the config round trip for `autoRecordDetectedMeetingPlatforms` |

---

## 4. SOURCE METADATA

- Group: Meeting detection
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `meeting-detection/auto-record-detected.md`
- Origin: fork-added (auto-record-detected-meetings)

Related references:
- [detection-notification.md](detection-notification.md) - Shows the prompt when a meeting is detected
- [auto-stop-meeting.md](auto-stop-meeting.md) - Stops the recording when the call signal disappears
- [call-end-detection.md](call-end-detection.md) - Reads each source's end signal and class
- [../meetings-library/split-recording.md](../meetings-library/split-recording.md) - Splits one stored long recording
