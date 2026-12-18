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

The meeting monitor sends a detected candidate to `onPromptCandidateChanged`. The controller calls `autoRecordDetectedMeetingIfEnabled` before it calls `presentMeetingDetection`. The automatic start happens when the platform raw value is in `autoRecordDetectedMeetingPlatforms`, or when `autoRecordMeetings` is on and the call's room matches a calendar event. Either way the start also needs a detected session with no earlier automatic attempt, no visible calendar notification, no active recording and no recording that is starting.

The function records the attempt in `autoRecordAttemptedSuppressionID` and calls `startRecordingFromDetectedMeeting`. That function takes the title from a matching calendar event. When no event matches, it uses the app name for an unknown platform and the platform display name otherwise. It starts the recording through `startMeetingRecordingFromEntryPoint` with the detected candidate as the auto-stop source and `startOrigin` set to `.detectedPrompt`, then tells the meeting monitor that recording started.

If the start fails, the controller refreshes the meeting monitor and falls through to `presentMeetingDetection` and the prompt path. Each detected session gets one automatic attempt. A non-empty list also counts as a reason to run the meeting monitor. An empty list leaves the prompt path in place for every platform, except a call that calendar auto-record matches to an event.

While a recording runs, `MeetingCallBoundaryPolicy` compares the observed gap since the last media evidence with the stored merge floor (10 seconds by default) and split threshold (60 seconds by default). A gap under the floor or between the floors keeps one recording; a gap at or past the split threshold, or a switch to another meeting platform, is a new meeting. The pending recording switch in the controller is shared by the calendar switch and the detected-call boundary, so the finished meeting transcribes before the next recording starts, and a failed stop leaves the old recording running with no new row.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `muesli-native/sources/muesli-native-app/muesli-controller.swift` | Handler | line 12528: autoRecordDetectedMeetingIfEnabled decides and starts the automatic recording |
| `muesli-native/sources/muesli-native-app/meeting-call-boundary-policy.swift` | Shared | line 12: MeetingCallBoundaryPolicy decides merge or a new meeting from the observed gap |
| `muesli-native/sources/muesli-native-app/models.swift` | Shared | `autoRecordDetectedMeetingPlatforms` stores the platform list under `auto_record_detected_meeting_platforms` |
| `muesli-native/sources/muesli-native-app/meeting-candidate-resolver.swift` | Shared | `MeetingCandidate` holds the platform, app name and `suppressionID` used by the guard |
| `muesli-native/sources/muesli-native-app/meeting-auto-stop-policy.swift` | Shared | `MeetingAutoStopSource` carries the detected candidate into the recording |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `muesli-native/tests/muesli-tests/models-tests.swift` | Automated test | Checks the default and the config round trip for `autoRecordDetectedMeetingPlatforms` |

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
