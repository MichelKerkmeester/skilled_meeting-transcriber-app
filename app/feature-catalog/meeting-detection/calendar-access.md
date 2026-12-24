---
title: "Calendar access"
description: "The app asks for full macOS Calendar access and shows whether that access is allowed."
trigger_phrases:
  - "calendar access"
  - "allow calendar access"
  - "calendar permission"
  - "full calendar access"
version: 1.0.0.0
---

# Calendar access

## 1. OVERVIEW

The app asks for full macOS Calendar access and shows whether that access is allowed.

A person meets it in the "Calendars" row under Settings > General > Permissions and in the "Calendars on this Mac" card under Settings > Meetings > Calendars. Onboarding asks in its calendar step. The background calendar monitor starts only when access is already granted, so it never prompts on its own.

---

## 2. HOW IT WORKS

`CalendarPermissionState` in `calendar-integration-views.swift` holds the macOS authorization status for onboarding, the Meetings pane and the General permissions row. `granted` is true once macOS reports full access and `canRequest` is true only while macOS has not answered, so a status read never prompts. A request asks through `requestFullAccessToEvents`. `calendarAccessDidChange` on the controller then syncs the calendar monitor and refreshes the calendars and the upcoming events.

The "Calendars" row under Settings > General > Permissions carries the description "Used to show upcoming meetings and reminders." It reads "Granted" beside a small green dot while access exists. Without access the row offers a button titled "Grant" while macOS can still ask and "Open System Settings" once it cannot, beside an arrow button whose help reads "Open in System Settings". Both open the Calendars pane of Privacy & Security. The "Calendars on this Mac" card under Settings > Meetings > Calendars shows the same state either as "Access granted" with a check or as a notice that reads "Calendar access is off. Allow it to show meetings from calendars on your Mac." while macOS can still ask and "Calendar access is off in macOS." once it cannot, with the action "Allow access" or "Review access". The Settings screen rereads the state when a pane is selected, when the app becomes active and on first display.

Onboarding includes a calendar step titled "Bring in your calendar" when the setup is for meetings. Its "Calendar access" row reads "Allowed", "Off" or "Waiting for macOS" and offers "Allow access" while macOS can still ask or "Open Settings" once it cannot. A grant calls `calendarAccessDidChange`.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/calendar-integration-views.swift` | Shared | line 44: CalendarPermissionState holds the authorization status and requests access, and `CalendarMacCard` draws the "Calendars on this Mac" card |
| `native/sources/native-app/settings-view.swift` | Handler | Shows the "Calendars" row under General > Permissions and the "Calendars on this Mac" card under Meetings > Calendars |
| `native/sources/native-app/onboarding-view.swift` | Handler | Shows the "Calendar access" row in the calendar step and handles its action |
| `native/sources/native-app/controller.swift` | Handler | `calendarAccessDidChange` syncs the monitor and refreshes the calendar data after a grant |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/calendar-permission-state-tests.swift` | Automated test | Covers permission reads, explicit requests, denied states and refresh tracking |

---

## 4. SOURCE METADATA

- Group: Meeting detection
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `meeting-detection/calendar-access.md`
- Origin: upstream

Related references:
- [calendar-monitor.md](calendar-monitor.md) - Reads events and attendees from the local calendar
- [calendar-include-hide.md](calendar-include-hide.md) - Chooses which calendars supply meetings
