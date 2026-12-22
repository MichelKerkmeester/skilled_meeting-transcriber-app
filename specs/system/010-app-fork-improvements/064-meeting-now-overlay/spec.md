---
title: "Feature Specification: Phase 64: meeting-now-overlay"
description: "A full window overlay inside Skilled Transcriber for the meeting that is about to start or already running: a big title, time, people, a countdown, the Join and Transcribe split button, the Live meeting and In person capture switch, Dismiss with Escape and Snooze 1 minute, with a lead time setting."
trigger_phrases:
  - "meeting now overlay"
  - "phase 64 meeting overlay"
  - "full window meeting modal"
  - "meeting starting overlay"
  - "screen blocking meeting prompt"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 64: meeting-now-overlay

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1 |
| **Status** | Closed on 2026-12-17: work landed in commit `e8836bd8`, closing records in the single records commit, the build, the screenshot render and both gate runs at the landed commit are run by the orchestrator, hidden install deferred to the operator and manual checks in the running app deferred to the operator |
| **Created** | 2026-12-14 |
| **Branch** | none, built in this clone as a local commit without a branch or push |
| **Parent Spec** | ../spec.md |
| **Phase** | 64 of 65 |
| **Predecessor** | 063-transcript-bubbles |
| **Successor** | 065-meetings-folders-navigation |
| **Handoff Criteria** | This packet validates with `RESULT: PASSED`, every open question has a recorded answer, every acceptance row is Met or Waived with its reason, the hidden install and manual checks are deferred to the operator, and the orchestrator lands the records commit. |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

**Scope Boundary**: one overlay surface inside the Skilled Transcriber dashboard window, the pure logic that decides when it is due, the setting that owns its lead time, and the hooks that reveal the window and suppress the duplicate scheduled-meeting panel. It changes the dashboard overlay layer, a new logic file, a new view file, the controller's calendar prompt path and `settings-definitions.swift`. It does not change the dashboard window chrome, the sidebar, the Meetings list, the capture engine, the notification panel's own design, or anything outside the Skilled Transcriber window.

**Dependencies**:

- `063-transcript-bubbles` at `1f54674`, the current HEAD of the nested app tree.
- `062-capture-mode-switch` for the Live meeting and In person switch. Its engine half documents the hook API at `specs/system/010-app-fork-improvements/062-capture-mode-switch/spec.md:49`: `appState.activeMeetingCaptureMode`, `appState.eventCaptureModes` and `controller.setCaptureMode(_:forEventID:)`. Until that branch lands, the overlay ships without the switch and the switch is added in the same packet after the rebase.
- The screenshot reference harness in `transcriber-app/native/tests/transcriber-tests/screenshot-reference-render-tests.swift`.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### Overview
A full window overlay inside Skilled Transcriber carries the meeting about to start or already running, with title, time, people, a countdown and the join controls.

### User Request (verbatim)

> "a promiment full app window modal / overlay when a active meeting is now, that you have
> to close to view Skilled Transcriber interface again. Similar to those apps out there that have
> dedicated apps for screen blocking if there is an active meeting"

The request asks for the interruption strength of a screen-blocking app, then narrows it
with the two decisions below: the block stays inside Skilled Transcriber, and it starts one minute before
the meeting.

### Problem Statement
A scheduled meeting reaches the person as a small non-activating panel in a screen corner (`meeting-notification-controller.swift:148-161`) that fades after 15 seconds (`meeting-notification-controller.swift:31`). It cannot bring Skilled Transcriber forward, it shows one line of title and time, and it is easy to miss while the person is in another app or on another Space. The person then joins late, or records nothing.

### Purpose
Make the meeting moment the loudest thing in Skilled Transcriber: a full window overlay that covers the Skilled Transcriber interface, states the meeting and the choice in large type, and stays until the person joins, transcribes or dismisses it. The rest of the Mac stays usable, and Skilled Transcriber comes to the front when the overlay appears, one minute before the start.

The two decisions meet at the reveal moment: the quote names the start, while the overlay is due a minute earlier. The plan reveals when the overlay first appears and lists the moment as an open question, because a hidden window would otherwise hide the overlay.

### User Decisions (2026-12-14)

| Decision | Verbatim | Consequence |
|----------|----------|-------------|
| Placement | "Inside Skilled Transcriber window" | The overlay covers the whole Skilled Transcriber window. The rest of the Mac stays usable, and Skilled Transcriber comes to the front at the reveal moment. It is not a screen-blocking panel over other apps. |
| Timing | "1 min before, until joined" | It shows 1 minute before the start and stays until the person joins, transcribes or dismisses it. It hides when the meeting ends. The lead time is a setting. |

### Content The Overlay Must Carry
- A big title, the start and end time, and the people from the event's attendees (`google-calendar-client.swift:22`).
- A countdown before the start ("Starts in 42 sec"), "Starting now" through the first minute and "Started N min ago" after it, with "Ended" at the end (revised by the UI review fixes, 2026-12-17).
- The primary split button built from `MeetingJoinDefaultAction` (`meeting-join-default-action.swift:9-28`), so Join and Transcribe, Join Only and Transcribe Only keep the labels and the armed action the rest of the app uses.
- The Live meeting and In person capture switch on the hook API from packet 062.
- A secondary Dismiss button with Escape, and Snooze 1 minute.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
Current tree, before this change:

```text
$ git log --oneline -1
1f54674 feat(transcriber-app): show the transcript as speaker bubbles with name chips

$ grep -n "dismissDuration" native/sources/native-app/meeting-notification-controller.swift | head -2
31:    private static let dismissDuration: TimeInterval = 15
92:        let duration = dismissAfter ?? Self.dismissDuration

$ grep -n "collectionBehavior" native/sources/native-app/meeting-notification-controller.swift
160:        panel.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary, .transient, .ignoresCycle]

$ grep -rn "MeetingNowOverlay" native/sources | wc -l
0
```

The existing panel is a non-activating `NSPanel` at `.screenSaver` level (`meeting-notification-controller.swift:148-161`). It never calls `NSApp.activate`, so it cannot pull the dashboard forward. The dashboard window is built and shown by `RecentHistoryWindowController.show`, which does call `makeKeyAndOrderFront`, `orderFrontRegardless` and `NSApplication.shared.activate(ignoringOtherApps: true)` (`recent-history-window-controller.swift:99-127`), but nothing on the calendar path calls it.

The calendar prompt path is `checkUpcomingCalendarNotifications` (`controller.swift:4867`), which reads the lead time at `controller.swift:4877`, builds an `UpcomingMeetingEvent` at `controller.swift:5022`, and hands it to `handleUpcomingMeeting` (`controller.swift:15664`). That handler computes the "starts in N min" label at `controller.swift:15679-15688` and shows the small panel at `controller.swift:15691`.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- A new in-window overlay view and its pure logic, mounted in `DashboardRootView` above the content, the feature tour and the global search overlay layer.
- A candidate and lifecycle model: lead time, start, snooze, dismiss, join, transcribe, meeting end, reschedule and delete.
- The trigger from the existing calendar refresh path, and one timer that re-evaluates at the lead boundary and at the end boundary.
- Bringing Skilled Transcriber to the front once per occurrence: hidden, minimized, closed window, another Space, Full Screen.
- The setting: an on and off toggle plus a lead time menu under Meetings, defined once in `settings-definitions.swift` and read through the existing config setters.
- The relationship with the existing scheduled-meeting panel: one scheduler, the overlay replaces that panel for the same event, every other notification stays.
- Tests, four screenshot states, the feature catalog entry, the manual playbook scenario and the changelog entry.
- A visual design step owned by an Opus medium designer, before the view is built.

### Out of Scope
- Covering other apps, screen blocking, a separate always-on-top window, or a menu bar countdown. The user chose "Inside Skilled Transcriber window".
- The capture engine and the switch's stored ledger. Packet 062 owns both.
- Redesigning the notification panel, the notch indicator or the menu bar item.
- The Meetings list, folders and the Today band, except for reusing their join action rules.
- Audio, transcription and summary behavior. Dismissing the overlay never stops a recording.
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | A full window overlay inside the Skilled Transcriber window shows the title, time, people, a countdown or "Started N min ago", the primary `MeetingJoinDefaultAction` split button, the capture mode switch when 062 is present, Dismiss and Snooze 1 minute (copy revised by the UI review fixes, 2026-12-17). |
| REQ-002 | The overlay is due at the configured lead time (default 1 minute) for a calendar event that is not all day and not hidden, and stays until the person joins, transcribes, dismisses or snoozes it. It hides at the event end. |
| REQ-003 | The overlay covers the whole dashboard window, including the sidebar and the bottom edge, and no dashboard control is reachable until it is closed or the person acts on it. |
| REQ-004 | Skilled Transcriber comes to the front once per occurrence, when the overlay first appears, including when the window is hidden, minimized or closed, and the Space switch the user asked for is documented and tested. |
| REQ-005 | Escape dismisses the overlay and never stops an established recording. Snooze hides it for 60 seconds and brings it back while the event is still running. |
| REQ-006 | The trigger handles overlapping meetings, back-to-back meetings, an event with no link (Transcribe only), a rescheduled event and a deleted event, with one overlay at a time. |
| REQ-007 | Tests cover the pure logic and the controller handoff, and the gate passes twice from the final tree. |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-008 | The setting is defined once in `settings-definitions.swift`, appears under Meetings, reads back through `TranscriberSettingControl`, and follows the Finite Settings rules in `transcriber-app/AGENTS.md:228-282`. |
| REQ-009 | Accessibility: VoiceOver lands on the title or the primary button, the dashboard beneath is hidden from VoiceOver while the overlay is up, Escape and Dismiss are both reachable, and Reduce Motion removes the fade. |
| REQ-010 | The scheduled-meeting panel does not also appear for the same event while the overlay owns it. Every other notification (detected meeting, processing done, Time Turner, Vidshot) is unchanged. |
| REQ-011 | Four screenshot states render from invented fixtures: before start, started, no link, narrow. |
| REQ-012 | The catalog entry, the playbook scenario, the changelog entry and the packet records are written, and the checkers hold their baseline. |

### P2 - Optional (defer with a documented reason)

| ID | Requirement |
|----|-------------|
| REQ-013 | A "Join from the overlay" path that remembers the platform and skips a second confirmation when the link is already open. |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: With a fixture event 59 seconds away, the overlay appears; at 61 seconds away, it does not.
- **SC-002**: The overlay covers the window content and Escape closes it, with the recording state unchanged before and after.
- **SC-003**: Fixtures for an all-day event, a hidden event, an event with no link, two events at the same start and two back-to-back events each produce the expected overlay or no overlay.
- **SC-004**: The four render pages exist under `screens/dark/` and show the intended state beside the designer's mock.
- **SC-005**: The gate passes twice, `fork.sh build` prints its `ok` line, and the catalog, playbook and changelog checkers pass.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:nfr -->
## 6. NON-FUNCTIONAL REQUIREMENTS

### Performance
- The countdown updates at most once per second and is isolated in a small leaf view, so the dashboard list does not re-layout each tick.
- The trigger adds no polling loop. It reuses the existing calendar refresh points and one timer rescheduled to the next boundary.
- Appearing must not block the main thread longer than one frame on the fixture render.

### Security
- No new permission, no new network call and no new credential. The overlay reads the calendar snapshot Skilled Transcriber already has.
- Attendee names come from EventKit or the Google calendar client. Email addresses are never drawn.
- The overlay never starts a recording, joins a call or changes capture mode without a person's action.

### Reliability
- A missing screen, a closed window or a failed window build falls back to the existing scheduled-meeting panel, never to a silent skip.
- A timer that fires late still shows the overlay while the event is running.
- The overlay state is derived from the current event list on every evaluation, so a deleted or rescheduled event cannot leave a stale overlay up.

### Accessibility
- VoiceOver reads the title, time, people, countdown and both actions in a sensible order.
- The dashboard beneath is removed from the accessibility tree while the overlay is up, as global search already does at `dashboard-root-view.swift:356-357`.
- Every animation follows `TranscriberMotion` and Reduce Motion (`control-styles.swift:19-37`).
<!-- /ANCHOR:nfr -->

---

<!-- ANCHOR:edge-cases -->
## 7. EDGE CASES

| Case | Expected |
|------|----------|
| All-day event | Never shown. The Today band already excludes all-day events at `meetings-today-overview.swift:101`. |
| Event hidden by the person | Never shown. `appState.visibleUpcomingCalendarEvents` filters hidden IDs at `app-state.swift:266-275`. |
| "Only show events with a meeting link" is on | An event without a link is not in the visible list, so no overlay. With the filter off, a no-link event shows Transcribe only. |
| Two events start at the same moment | One overlay, the earlier ending event first, with a quiet "1 other meeting now" line; the next appears after the first is dismissed or ends. |
| Back-to-back events, less than 1 minute apart | The overlay stays up and swaps to the next event at the boundary without a fade out and in. |
| Countdown reaches zero | The label switches to "Starting now" then "Started N min ago" without layout jump (revised by the UI review fixes, 2026-12-17). |
| Snooze at 59 seconds before start | Hidden for 60 seconds, then shown at the start, while the event is still running. |
| Snooze, then the event ends | Not shown again. |
| Dismiss, then the event is rescheduled | A new occurrence key, so the overlay may show again for the new time. |
| Dismiss, then the same event continues | Suppressed until the event ends. |
| A recording is already running | No overlay. The existing recording owns the surface. |
| Auto-record is on and the event is about to start | No overlay for that event; the existing auto-record path keeps its prompt. |
| Skilled Transcriber window is minimized | Deminiaturize, then bring to front. |
| Skilled Transcriber window is closed | Build and show the dashboard, then present the overlay. |
| Skilled Transcriber is on another Space | Activate and switch to the Skilled Transcriber Space once. |
| Skilled Transcriber is in Full Screen | Present inside the full screen window; no separate window. |
| A sheet or an alert is attached | Defer the overlay and show the scheduled-meeting panel instead, so no controls hide behind the sheet. |
| Global search is open | Close global search, then present the overlay. Escape dismisses the overlay first. |
| A meeting with no attendees | The people line is omitted; the title and time still fill the card. Direct Google API events can carry an empty attendee list (`calendar-monitor.swift:10-11`). |
| Onboarding is not complete | Do not present. Fall back to the existing panel. |
| VoiceOver is on | Focus moves into the overlay, the background is hidden, and Escape works. |
| Reduce Motion is on | No fade; the overlay appears and disappears at once. |
<!-- /ANCHOR:edge-cases -->

---

<!-- ANCHOR:complexity -->
## 8. COMPLEXITY ASSESSMENT

| Signal | Value |
|--------|-------|
| Files touched | 2 new Swift files, 1 view integration, 1 controller path, 1 settings definition, tests and renders |
| Estimated change | About 350 to 500 lines of app code |
| Data or schema change | None |
| New dependency | None |
| Level | 2, because there is one new surface, one pure policy and a scheduler, with no migration |
| Risk | Medium: focus stealing and timing are visible to every scheduled meeting |
<!-- /ANCHOR:complexity -->

---

<!-- ANCHOR:risks -->
## 9. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | Bringing Skilled Transcriber forward steals focus from another app or another Space | Annoyance on every scheduled meeting | It happens once per occurrence, a visible toggle turns it off, and Snooze or Dismiss never re-raises the window |
| Risk | The overlay and the small panel both appear | Two prompts for one meeting | One scheduler decides, and the panel is suppressed for the event the overlay owns |
| Risk | A sheet or alert sits above the overlay | The person cannot reach Dismiss | The overlay defers while a sheet or alert is attached and the panel stays as the fallback |
| Risk | 062 is not merged when this starts | The capture switch has no API | Land 062 first or ship the overlay without the switch and add it after the rebase |
| Risk | Timer drift while the Mac sleeps | The overlay shows late | Re-evaluate on app activation and on the existing calendar refresh; a late evaluation still shows while the event runs |
| Risk | VoiceOver focus escapes the overlay | The background stays reachable | Mirror global search: hide the background and suspend the key monitors (`dashboard-root-view.swift:356-357`) |
| Dependency | `063` at `1f54674` | The build starts from this tree | Rebase before building |
| Dependency | Screenshot harness | Renders need a synthetic home | Use `CFFIXED_USER_HOME` and `TRANSCRIBER_SCREENSHOT_RENDER=1` as the harness documents |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:context -->
## 10. CONTEXT

`context/README.md` records that no screenshot, mock or recording was supplied for this
packet, and quotes the request and both decisions. Nothing in that folder needs the
local-only rule today; the designer's Phase 1 mock goes there and is drawn from invented
events.

The visual input that does exist is in the app: the small scheduled-meeting panel
(`meeting-notification-controller.swift:148-161`) is the current prompt for the same
meeting, and it is the state the overlay is compared against in the before and after
renders.

<!-- /ANCHOR:context -->

---

<!-- ANCHOR:questions -->
## 11. OPEN QUESTIONS

All nine questions took the recommended default under the overnight directive, 2026-12-17. The operator answered none of them separately.

- Own toggle or ride on "Scheduled meeting notifications": its own `meeting_now_overlay` toggle under Meetings, beside its own `meeting_now_lead_time` menu. Default taken under the overnight directive, 2026-12-17.
- Lead time source: its own lead time, default 1 minute, with the choices At start, 1 minute before, 3 minutes before and 5 minutes before. Default taken under the overnight directive, 2026-12-17.
- Auto-record on: no overlay. The existing auto-record path keeps its prompt and the completion and stop notifications report the recording. Default taken under the overnight directive, 2026-12-17.
- Dismiss scope: suppress only the current occurrence, keyed by event id and start time. A rescheduled event gets a new occurrence key and may show again. Default taken under the overnight directive, 2026-12-17.
- Already in the meeting's call: the overlay shows while the event is due and no recording is running, because the person may still want transcription. The primary action stays the configured join default and the other actions sit in the dropdown. Default taken under the overnight directive, 2026-12-17.
- Space switch: yes. The reveal brings Skilled Transcriber to the front once per occurrence when the overlay first appears, including a hidden app, a minimized window, a closed window or another Space. Default taken under the overnight directive, 2026-12-17.
- Traffic lights: leave them visible. The overlay mounts inside the dashboard content and covers the sidebar and bottom edge, and Escape and Dismiss are the exits. Default taken under the overnight directive, 2026-12-17.
- Reveal moment: reveal when the overlay first appears at the lead boundary, once per occurrence, and not again at the start. Default taken under the overnight directive, 2026-12-17.
- "1 other meeting now" line: informational only, not clickable. Default taken under the overnight directive, 2026-12-17.
<!-- /ANCHOR:questions -->
