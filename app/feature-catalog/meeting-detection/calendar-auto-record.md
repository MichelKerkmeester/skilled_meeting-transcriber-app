---
title: "Calendar auto-record"
description: "Calendar auto-record starts a meeting recording when a calendar event with a join link begins, and asks first when a call may already be active."
trigger_phrases:
  - "calendar auto-record"
  - "auto-record calendar meetings"
  - "start recording from a calendar event"
  - "automatic meeting recording"
version: 1.0.0.0
---

# Calendar auto-record

## 1. OVERVIEW

Calendar auto-record starts a meeting recording when a calendar event with a join link begins, and asks first when a call may already be active.

A person turns it on in Settings, on the "Meetings" pane under "Recording", with the "Auto-record calendar meetings" switch. In this fork, calendar auto-record also acts on an event that has already started, up to `autoRecordGracePeriod` after its start.

---

## 2. HOW IT WORKS

With `autoRecordMeetings` on, `checkUpcomingCalendarNotifications` on `TranscriberController` asks `autoRecordCandidates` in `ScheduledMeetingNotificationPolicy` for the events that qualify. A candidate must pass `isJoinableMeeting`, so it needs a `meetingURL`, and it must not be all-day or hidden. The events come from `calendarEventsToActOn`, so a meeting counts only while macOS Calendar or a connected account vouches for it with an answer of at most 150 seconds old, both when it is found and again right before the recording starts. The call passes `autoRecordGracePeriod`, so an event that started up to that window before the check still qualifies. An event that has ended is dropped.

For each new candidate the app calls `autoRecordDecision`. A running recording stays as it is. A detected call in the event's own room gives `recordDetectedCall` and is recorded at once. Any other detected call, or a call assertion that reports a meeting, gives `askBeforeRecording` and a panel with the event title over its state and time, with the split button of the default join action. A failed assertion read leaves the value unknown and gives the same decision and panel. When neither a detected call nor a call assertion is present the app starts the meeting recording at once and marks the event as handled.

While a recording runs, `markLateAutoRecordEventsHandled` marks the events from `lateAutoRecordEvents` as handled in `CalendarMeetingKeys`. Those are the events that started after `startPromptGracePeriod` and before `autoRecordGracePeriod`, so they do not open a second prompt.

A meeting that has a recording never gets another one by itself, whoever started or stopped the first. A recording started by hand, from the hotkey, the menu bar, **New recording** or Shortcuts, counts for the meeting whose call is on at that moment. A finished meeting that is resumed counts as itself when the call that is on fits it, and else for the meeting of that call. A meeting counts as recorded once capture runs. In calendar auto-record's `.startRecording` branch, the handled mark is written before `startMeetingRecording` is called. A failed or cancelled attempt does not clear that mark, so subsequent candidate guards reject the event. A call joined more than five minutes early counts for the meeting in its room from the start of that meeting on. One recording counts for one meeting. Detection rests while a recording by hand runs. A call that turns up within 30 seconds after the stop asks first, unless it is another call than the one seen at the start. That time is longer after a discard or a dictation, since it ends 15 seconds after detection looks again. The same holds for a recording that was started for a meeting's link while detection never saw its call, as with a call in a desktop app after **Stop, Join, Record**. A call that cannot be the one behind that link still records. When the recording had found no meeting, the first one that ran during it and fits that call then counts as recorded, also when it has ended since. While the recorded call goes on, its meeting stays on past its end and starts nothing by itself, also when it is recorded by hand a second time or resumed. That also holds for a detected call that is or may be the call of such a meeting or of a hidden one, which then asks through the normal prompt. The next meeting in the same room is recorded from its own start on, and not before. A call without a link in the second of two meetings on one service counts as the second one's from its start on. The same meeting on several calendars counts as one, so the mark holds whichever copy is shown next. Two entries in one calendar are two meetings, so each of them has its own mark. A meeting that moves by five minutes or more counts as new.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/scheduled-meeting-notification-policy.swift` | Shared | line 166: lateAutoRecordEvents lists the late events a running recording marks as handled |
| `native/sources/native-app/controller.swift` | Handler | line 5052: markLateAutoRecordEventsHandled marks the late events as handled while a recording runs |
| `native/sources/native-app/calendar-meetings.swift` | Shared | `CalendarMeetings` decides which meetings may be acted on and `CalendarMeetingKeys` remembers what was done with them |
| `native/sources/native-app/models.swift` | Shared | line 2171: autoRecordMeetings stores the switch |
| `native/sources/native-app/settings-definitions.swift` | Shared | Declares the `auto_record_meetings` toggle labelled "Auto-record calendar meetings" |
| `native/sources/native-app/settings-view.swift` | Handler | Renders the "Recording" section with the "Auto-record calendar meetings" row |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/meeting-notification-controller-tests.swift` | Automated test | Checks the auto-record candidates, the late event window, the recording decision, which meeting a recording by hand counts for and that a cancelled start counts for none |
| `native/tests/transcriber-tests/calendar-meetings-tests.swift` | Automated test | Checks that a hidden or handled meeting stays so on every calendar and that an old answer starts nothing |

---

## 4. SOURCE METADATA

- Group: Meeting detection
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `meeting-detection/calendar-auto-record.md`
- Origin: fork-changed (late-calendar-auto-record)

Related references:
- [scheduled-meeting-notifications.md](scheduled-meeting-notifications.md) - Reminds about a meeting before the recording starts
- [auto-record-detected.md](auto-record-detected.md) - Auto-records a detected call instead of a calendar event
