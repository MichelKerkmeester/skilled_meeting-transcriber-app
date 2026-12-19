---
title: "Meeting now overlay"
description: "The Meeting now overlay covers the whole Skilled Transcriber window when a calendar meeting is about to start or already running, with its title, time, people, countdown, join or transcribe action, capture switch, Dismiss and Snooze."
trigger_phrases:
  - "meeting now overlay"
  - "meeting overlay"
  - "meeting starting prompt"
  - "meeting now lead time"
version: 1.0.0.0
---

# Meeting now overlay

## 1. OVERVIEW

The Meeting now overlay covers the whole Skilled Transcriber window when a calendar meeting is about to start or already running.

A person sets it in Settings, on the **Meetings** pane under **Meeting notifications**, with the **Meeting overlay** switch and the **Overlay lead time** menu. The overlay appears one minute before the start by default. It shows the meeting title, the start and end time, the attendee names, a countdown that becomes **Starting now** and then **Started N min ago**, the platform a known link opens, the split join or transcribe action, the Live meeting and In person capture switch labelled **Capture**, **Snooze 1 min** and **Dismiss** with Escape. An opaque field covers the window behind the card, so only the meeting shows.

---

## 2. HOW IT WORKS

`MeetingNowLeadTime` holds the choices `at_start`, `one_minute`, `three_minutes` and `five_minutes`, and `seconds` turns each choice into a `TimeInterval`. `MeetingNowLogic.candidate` filters the visible calendar events with the same rules as the rest of the app: an all-day event, a hidden event and an event without a link while **Only show events with a meeting link** is on never show. A running recording or an event handled by auto-record also yields no overlay. A candidate is due from the lead boundary until the event end, and a dismissed occurrence stays quiet while a snooze hides it for 60 seconds.

One overlay shows at a time. Overlapping events pick the earliest start, and for equal starts the earlier ending event; the card carries an informational count of the other due meetings. Back-to-back events swap the card at the event boundary without closing the overlay. A rescheduled event receives a new `id|epoch` occurrence key, so an earlier dismissal does not carry over to the new time, and a deleted event clears the overlay on the next evaluation. The people line shows at most four attendee names plus a count and never draws an email address.

An event with no meeting link resolves through `MeetingJoinDefaultAction.resolved` to **Transcribe only** and leaves the dropdown empty. An event with a link keeps the configured default action as the primary button and the other two actions in the dropdown. The capture switch reads `MeetingCaptureModeControl.eventMode` from `appState.eventCaptureModes` and calls `controller.setCaptureMode(_:forEventID:)`, so the chosen mode is the one its recording starts in.

The card follows the approved Meeting board: a 472 point raised card with a 28 point inset, a 20 point corner radius and 24 points of outer clearance. One stable status line carries the clock glyph, the countdown or elapsed label, the No meeting link badge when the event has no link and the time range at the right. Below it sit the 24 point medium title, the platform row, the attendee stack with names, a divider, the Capture block with named Live meeting and In person segments and the source explanation "Records call audio and your microphone." or "Records your microphone only.", then Join & transcribe, Snooze 1 min and Dismiss with its Escape cap. The Capture block always sits above the action group and the action slots stay fixed across the start boundary. A no-link event shows No meeting link, In person and Microphone only., keeps Transcribe only as the sole action and omits the platform row and the chevron menu. Escape closes an open action panel first and the VoiceOver entry lands on the title only. Repeated announcements are suppressed when the status line does not change. `MeetingNowOverlay` in `design-system/organisms/meeting-now-overlay.swift` draws the approved card.

`checkMeetingNowOverlay` runs from the calendar refresh, on app activation and from one timer rescheduled to the next lead, start, end or snooze boundary. `presentMeetingNowOverlay` brings the Skilled Transcriber window forward once per occurrence, including a hidden app, a minimized window and a closed window, and closes global search first. Escape and Dismiss only clear the overlay and never stop an established recording. While the overlay owns an occurrence, `handleUpcomingMeeting` and the starting-now timer suppress the scheduled-meeting panel for that event; a sheet, an incomplete onboarding or a missing window leaves the panel as the fallback. The dashboard content beneath the overlay is hidden from VoiceOver and its key monitors are suspended while the overlay is up. The overlay settings decode to their defaults when an older config omits them.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `muesli-native/sources/muesli-native-app/design-system/organisms/meeting-now-overlay.swift` | Shared | line 16: MeetingNowLeadTime defines the lead choices; line 53: MeetingNowCandidate holds the due event and its lines; line 96: MeetingNowLogic selects the candidate and next boundary; line 169: peopleLine caps names and hides emails |
| `muesli-native/sources/muesli-native-app/design-system/organisms/meeting-now-overlay.swift` | Handler | line 665: MeetingNowOverlay draws the opaque full-window field, the approved card, status line, platform, attendee stack, named Capture block and action group |
| `muesli-native/sources/muesli-native-app/dashboard-root-view.swift` | Handler | line 453: MeetingNowOverlay mounts above the dashboard, hides the background from VoiceOver and suspends key monitors |
| `muesli-native/sources/muesli-native-app/muesli-controller.swift` | Handler | line 4857: checkMeetingNowOverlay evaluates the policy and schedules one timer; presentMeetingNowOverlay, dismissMeetingNowOverlay, snoozeMeetingNowOverlay and meetingNowOverlayDidAct own the lifecycle and panel suppression |
| `muesli-native/sources/muesli-native-app/recent-history-window-controller.swift` | Handler | line 123: NSApplication unhides and line 122: window deminiaturizes before the dashboard is ordered front |
| `muesli-native/sources/muesli-native-app/app-state.swift` | Shared | line 281: meetingNowOverlay publishes the candidate to the window |
| `muesli-native/sources/muesli-native-app/models.swift` | Shared | line 2180: showMeetingNowOverlay and line 2331: meetingNowLeadTime store the settings with their coding keys and defaults |
| `muesli-native/sources/muesli-native-app/muesli-settings-definitions.swift` | Shared | line 167: toggle declares `meeting_now_overlay`; line 643: menu declares `meeting_now_lead_time` |
| `muesli-native/sources/muesli-native-app/settings-view.swift` | Handler | line 3322: settingsControl shows the Meeting overlay switch and the Overlay lead time menu in Meeting notifications |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `muesli-native/tests/muesli-tests/meeting-now-overlay-tests.swift` | Automated test | Checks the lead boundary, start and end labels, eligibility, no-link action, overlap, back-to-back swap, reschedule and delete, people line, config defaults, dismiss, snooze, Escape, ownership and next boundary |
| `muesli-native/tests/muesli-tests/meeting-notification-controller-tests.swift` | Automated test | Checks that the overlay owns a due, dismissed or snoozed occurrence so the scheduled panel stays quiet |
| `muesli-native/tests/muesli-tests/floating-surfaces-tests.swift` | Automated test | Checks the status line, source explanations, no-link variant, capture block order, action wrapping, stable action slots, Escape layering and announcement suppression |
| `muesli-native/tests/muesli-tests/computer-use-settings-tests.swift` | Automated test | Checks that both overlay settings read back through the shared definitions and persist |
| `muesli-native/tests/muesli-tests/screenshot-reference-render-tests.swift` | Render suite | Draws the before start, started, no link and narrow overlay pages from invented fixtures |

---

## 4. SOURCE METADATA

- Group: Meeting detection
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `meeting-detection/meeting-now-overlay.md`
- Origin: fork-added (meeting-now-overlay)

Related references:
- [scheduled-meeting-notifications.md](scheduled-meeting-notifications.md) - Keeps the small panel as the fallback for events the overlay does not own
- [meeting-join-action.md](meeting-join-action.md) - Decides the primary action and the dropdown labels
- [../meeting-recording/capture-mode.md](../meeting-recording/capture-mode.md) - Supplies the Live meeting and In person switch and its hook
