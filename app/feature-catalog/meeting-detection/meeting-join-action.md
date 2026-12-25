---
title: "Default join action"
description: "The default join action sets which of the three meeting actions is armed on the primary button of the meeting panel and on the Today band of the Meetings page."
trigger_phrases:
  - "default join action"
  - "default meeting join action"
  - "join and transcribe"
  - "transcribe only"
version: 1.0.0.0
---

# Default join action

## 1. OVERVIEW

The default join action sets which of the three meeting actions is armed on the primary button of the meeting panel and on the Today band of the Meetings page.

A person sets it in Settings, on the "Meetings" pane under "Meeting notifications", in the "Default action" row. The stored action is used by the calendar notification panel and by the upcoming cards of the Today band and its folded Up next line.

---

## 2. HOW IT WORKS

`MeetingJoinDefaultAction` holds `joinAndRecord`, `joinOnly` and `recordOnly`. `buttonLabel` gives the labels "Join & transcribe", "Join only" and "Transcribe only", and `symbolName` gives the icon of each action. `fallback` is `joinAndRecord`, and `meetingJoinDefaultAction` on `AppConfig` starts from it, so an install without a saved value keeps "Join & transcribe".

`resolved` picks the action that the prompt can run, from the two availability flags the panel passes. A prompt without a join link falls back to `recordOnly`, because a calendar event without a meeting link can still be transcribed. `availableAlternatives` returns the other actions that the prompt can run, and the panel puts them behind the chevron next to the primary button. An empty list leaves a plain single button.

`MeetingNotificationController` arms the primary button with the resolved action and runs the handler for it. On the Meetings list, `eventPrimary` (`TodayEventPrimary.resolve`) makes the resolved action the primary action of an upcoming card with a meeting link while nothing records: its label shows on the card and in the action bar with the Return key, and the other two sit in the action panel. While a recording runs or starts, `TodayEventPrimary` keeps the part of the default that does not record: "Join & transcribe" and "Join only" defaults offer "Join only", a "Transcribe only" default offers "Add to meetings", and the panel lists no action that would start a second recording. The row's caption in Settings reads "Used in notifications and on Today's upcoming meetings." under Transcribe only and adds "Joining in another browser? Choose Transcribe only." under the two joining defaults. Each one goes to the controller through `performJoinAction`. The value is saved in the config under `meeting_join_default_action`.

A Google Meet link opens under the Google account of the meeting, not under the first account the browser is signed in to. `MeetingJoinLink` puts that address in the link. It comes from the person's own guest entry, else from the calendar or the connected Google account. When one meeting stands in a work and a private calendar, the work address goes first. Links of other call apps are opened unchanged, and so is a Meet link whose event names no address. The detail panel's Join button and the Today cards use the same link.

Transcribe only wears the waveform of a meeting, in the prompt's menu as on Meeting now and the Meetings menus.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/meeting-join-default-action.swift` | Shared | line 10: MeetingJoinDefaultAction declares the three actions, their labels and the fallbacks |
| `native/sources/native-app/meeting-join-link.swift` | Shared | Puts the Google account of the meeting in a Meet link before it opens |
| `native/sources/native-app/meeting-notification-controller.swift` | Handler | line 89: show arms the primary button and fills the chevron dropdown |
| `native/sources/native-app/meetings-view.swift` | Handler | line 916: eventPrimary arms an upcoming card and the Up next line with the resolved action |
| `native/sources/native-app/meetings-today-overview.swift` | Shared | line 579: TodayEventPrimary picks the card's action from the default and the recording state |
| `native/sources/native-app/models.swift` | Shared | line 2179: meetingJoinDefaultAction stores the chosen action |
| `native/sources/native-app/settings-definitions.swift` | Shared | Declares the `meeting_join_action` menu labelled "Default meeting join action" |
| `native/sources/native-app/settings-view.swift` | Handler | Renders the "Default action" row in the "Meeting notifications" section |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/meeting-notification-controller-tests.swift` | Automated test | Checks the resolved action, the dropdown alternatives, the labels and the saved default |
| `native/tests/transcriber-tests/meeting-join-link-tests.swift` | Automated test | Checks the account in a Meet link, the order of accounts and that other links stay |
| `native/tests/transcriber-tests/meeting-detail-chrome-tests.swift` | Automated test | Checks an upcoming card's action and alternatives with and without a recording running |

---

## 4. SOURCE METADATA

- Group: Meeting detection
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `meeting-detection/meeting-join-action.md`
- Origin: upstream

Related references:
- [scheduled-meeting-notifications.md](scheduled-meeting-notifications.md) - Shows the reminder panel that carries this button
- [meeting-links-only.md](meeting-links-only.md) - Decides which events with a link reach the calendar surfaces
