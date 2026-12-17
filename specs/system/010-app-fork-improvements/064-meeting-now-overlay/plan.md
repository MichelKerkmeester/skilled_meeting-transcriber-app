---
title: "Implementation Plan: Phase 64: meeting-now-overlay"
description: "How the meeting overlay is built: pure candidate and lifecycle logic, one scheduler on the existing calendar path, a designer-owned full window view mounted above the dashboard, the lead time setting, the reveal, the panel suppression, then tests, renders and records."
trigger_phrases:
  - "meeting now overlay plan"
  - "meeting overlay architecture"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 64: meeting-now-overlay

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift, SwiftUI and AppKit on macOS, Swift Testing |
| **Base** | `063-transcript-bubbles` at `1f54674` |
| **Surfaces** | Dashboard window, calendar prompt path, settings definitions |
| **Storage** | None; the lead time and toggle are config keys in the existing store |
| **Testing** | The gate, `fork.sh build`, the screenshot render, the catalog, playbook and convention checkers |

### Overview
The overlay is a new in-window SwiftUI surface, fed by a pure policy that answers one question: which calendar event, if any, owns the meeting moment right now. The controller asks that policy at the existing calendar refresh points and at two boundaries (lead time and event end), then reveals the dashboard and publishes an overlay state. The view draws the title, time, people, countdown, the `MeetingJoinDefaultAction` split button, the capture switch, Dismiss and Snooze.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [ ] `063` at `1f54674` is the base and the tree builds.
- [ ] The designer's visual spec covers before start, started, no link and narrow, at the shared tokens.
- [ ] Packet 062's hook API is either on the branch or the switch is explicitly deferred.
- [ ] The four baseline renders and the checker counts are captured before the change.

### Definition of Done
- [ ] The gate passes twice from the final tree, with a delta against the baseline.
- [ ] `fork.sh build` prints its `ok` line.
- [ ] The four renders exist and are set beside the designer's mock.
- [ ] The catalog, playbook, changelog and convention checkers pass.
- [ ] No recording, join or capture action happens without a person's click.
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### New: `meeting-now-overlay-logic.swift`
- `MeetingNowPhase` (`before`, `started`, `ended`), `MeetingNowCandidate` (event, phase, occurrence key, people line, time label, other meeting count).
- `MeetingNowLeadTime` enum and its seconds, modelled on `ScheduledMeetingNotificationLeadTime` (`scheduled-meeting-notification-lead-time.swift:6-24`).
- `MeetingNowLogic.candidate(events:now:leadTime:hiddenEventIDs:dismissedKeys:snoozedUntil:isRecording:isStarting:)`. It reads the same visible-event contract as the rest of the app: all-day and hidden events are out (`app-state.swift:266-275`, `meetings-today-overview.swift:101`), and an event with no link resolves to Transcribe only through `MeetingJoinDefaultAction.resolved(hasJoinAndRecord:hasJoinOnly:)` (`meeting-join-default-action.swift:41-52`).
- `MeetingNowLogic.nextBoundary(...)` returns the next lead, start or end instant for the one timer.
- `occurrenceKey(id:startDate:)` copies the controller's `id|epoch` dedup key (`muesli-controller.swift:4887-4893`) so dismiss, snooze and reschedule agree with the existing notification path.
- `peopleLine(attendees:)` reads `CalendarAttendee.displayName` (`calendar-monitor.swift:12-30`) and caps the line at four names plus a count. Emails are never formatted.

### New: `meeting-now-overlay-view.swift`
- `MeetingNowOverlay` draws the whole window: a dimmed `MuesliTheme.backgroundDeep` field, the card, the title at page scale, the time line, the people line, the countdown, the split primary button, the capture switch, Dismiss and Snooze.
- The split button follows `MeetingJoinDefaultAction.buttonLabel` and `availableAlternatives` (`meeting-join-default-action.swift:19-70`), the same rules the panel uses (`meeting-notification-controller.swift:99-109`).
- The countdown is its own `TimelineView` or leaf state, so the list and the sidebar do not invalidate each second.
- The card uses the shared tokens and shapes from `MuesliTheme` and the type hierarchy in `muesli-app/AGENTS.md:145-197`. No new color, radius or font.
- Reduce Motion uses `MuesliMotion.animation` and `MuesliMotion.prefersReducedMotion` (`muesli-control-styles.swift:19-37`).
- Accessibility mirrors global search: the base content takes `.accessibilityHidden` and the key monitors are suspended (`dashboard-root-view.swift:352-360`). Focus is set to the title or the primary button on appear. Escape is a local key monitor that only runs while the overlay is up.

### Mount: `dashboard-root-view.swift`
- Add the overlay as the last `.overlay` on the dashboard content, above the feature tour and global search layers, with `zIndex(102)`.
- Publish the overlay state through `AppState` so the root view does not reach into the controller.
- The overlay is inside the window, so it covers the sidebar and the bottom edge and cannot cover a sheet or another app.

### Controller: `muesli-controller.swift`
- Add `meetingNowOverlay` state and handlers: `presentMeetingNowOverlay`, `dismissMeetingNowOverlay`, `snoozeMeetingNowOverlay`, `meetingNowOverlayDidAct`.
- Call `checkMeetingNowOverlay()` from the same places the calendar prompt check runs (`muesli-controller.swift:3546`, `4755`, `4769`, `4783`), and from one `meetingNowTimer` rescheduled to `nextBoundary`.
- Include `config.showMeetingNowOverlay` in `shouldRunMeetingFeatureMonitors` (`muesli-controller.swift:4825-4829`) and in `shouldRunCalendarMonitor` (`muesli-controller.swift:4831-4833`), so the calendar snapshot is refreshed when the overlay is the only meeting feature that is on. Without this, turning scheduled notifications off would also silence the overlay.
- Reveal: reuse `RecentHistoryWindowController.show` (`recent-history-window-controller.swift:99-127`), which already orders the window front and activates the app. Add a deminiaturize step before `makeKeyAndOrderFront`, because the window can be miniaturized today and `show()` does not deminiaturize it. Guard the reveal with `ensureOnboardingBeforeDashboard` (`muesli-controller.swift:6373-6376`); when it refuses, leave the scheduled-meeting panel as the fallback.
- Suppression: in `handleUpcomingMeeting` (`muesli-controller.swift:15664`), when the policy says the overlay owns this occurrence, set the overlay state and return before `meetingNotification.show` (`muesli-controller.swift:15691`). Keep `isShowingCalendarNotification` false while the overlay owns it, so the completion notification path is not blocked. Every other caller of `meetingNotification.show` is unchanged.
- Auto-record and an active recording keep their current guards (`muesli-controller.swift:15670-15673`); the overlay never competes with a live recording.

### Settings: `muesli-settings-definitions.swift`
- Add `toggle("meeting_now_overlay", "Meeting overlay", \.showMeetingNowOverlay)` and `menu("meeting_now_lead_time", "Meeting overlay lead time", MeetingNowLeadTime.allCases, \.meetingNowLeadTime)`, beside the meeting reminder controls at `muesli-settings-definitions.swift:636-665`.
- Add the two config fields where `meetingJoinDefaultAction` lives (`models.swift:2329`), their coding keys (`models.swift:2557`) and their decodes (`models.swift:2796-2798`), so the definition readback and `publishConfig()` stay consistent.

### Capture switch (062 dependency)
- Read `appState.eventCaptureModes[eventID]` and `controller.setCaptureMode(_:forEventID:)` as packet 062 documents.
- If 062 is not on the base, the overlay ships with the switch hidden behind a capability flag and the same packet adds it after the rebase. The visual step reserves its place either way.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:affected-surfaces -->
## 4. AFFECTED SURFACES

| Surface | File | Change | Risk |
|---------|------|--------|------|
| Overlay policy | `sources/muesli-native-app/meeting-now-overlay-logic.swift` | New pure logic | Low |
| Overlay view | `sources/muesli-native-app/meeting-now-overlay-view.swift` | New SwiftUI surface | Medium, visual |
| Dashboard root | `sources/muesli-native-app/dashboard-root-view.swift` | Mount the overlay, hide the background from VoiceOver | Medium, modal focus |
| Controller | `sources/muesli-native-app/muesli-controller.swift` | Scheduler, reveal, dismiss, snooze, panel suppression | High, timing |
| Window | `sources/muesli-native-app/recent-history-window-controller.swift` | Deminiaturize before show | Low |
| Settings | `sources/muesli-native-app/muesli-settings-definitions.swift` | Toggle and lead time menu | Low |
| Config | `sources/muesli-native-app/models.swift` | Two keys, coding keys and decodes | Low |
| Tests | `tests/muesli-tests/meeting-now-overlay-tests.swift` | New suite | Low |
| Renders | `tests/muesli-tests/screenshot-reference-render-tests.swift` | Four pages | Low |
| Docs | `feature-catalog/meeting-detection/`, `manual-testing-playbook/meeting-detection/`, `changelog/` | Entry, scenario and note | Low |
<!-- /ANCHOR:affected-surfaces -->

---

<!-- ANCHOR:phases -->
## 5. IMPLEMENTATION PHASES

### Phase 1: Design and baseline
The Opus medium designer reads `muesli-app/AGENTS.md`, `design-system/styles/mapping.md` and the decisions page conventions, then writes a visual spec and a mock for before start, started, no link and narrow. In parallel, capture the four baseline renders and the checker counts.

### Phase 2: Policy and scheduler
Write `meeting-now-overlay-logic.swift` with its tests first. Then wire the controller: the two config keys, the timer, the reveal, dismiss and snooze, and the panel suppression. This phase needs no view work and can be tested headless.

### Phase 3: View and integration
Build `meeting-now-overlay-view.swift` from the designer's spec, using 062's switch when it is available. Mount it in `DashboardRootView`, add the accessibility isolation and Escape monitor, and add the deminiaturize step to the window show path.

### Phase 4: Records and verification
Add the four render pages, the catalog entry, the playbook scenario and the changelog note. Run the gate twice, the build, the checkers and the render, then write the packet summary.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 6. TESTING STRATEGY

### New suite: `meeting-now-overlay-tests.swift`
- Lead boundary: 61 seconds before start is quiet, 59 seconds shows the candidate.
- Start boundary: "starts in" becomes "starting now" becomes "started N min ago" without a gap.
- Lifecycle: dismiss suppresses the occurrence; snooze returns at the start; both clear at the end.
- Eligibility: all-day, hidden, links-only and a running recording each return no candidate.
- No link: the primary is Transcribe only and the dropdown is empty.
- Overlap: two events at one start produce one candidate and the right other-meeting count.
- Back-to-back: the candidate swaps at the boundary and keeps the overlay up.
- Reschedule and delete: a changed start makes a new key; a removed event clears the candidate.
- Timer: `nextBoundary` names lead, start and end, and never a date in the past.
- People line: four names plus a count, no email, and the empty case.

### Existing suites to extend
- `meeting-notification-controller-tests.swift`: the panel is not shown for an occurrence the overlay owns.
- `meetings-list-layout-tests.swift` or `meetings-navigation-tests.swift`: the primary resolution stays the same for the Today band and the overlay, because both read `MeetingJoinDefaultAction`.

### Gate and manual checks
- Add the new suite name to `TEST_FILTERS` in the fork's `scripts/fork.sh`, as the fork README describes at `muesli-app/fork/README.md:139-142`.
- Manual: hidden window, minimized window, closed window, another Space, Full Screen, a sheet open, global search open, VoiceOver on and Reduce Motion on. Record each on the dev lane named in the report.
- Unit tests cannot prove focus, hit testing or VoiceOver order, so the manual pass is part of the definition of done (`muesli-app/AGENTS.md:221-226`).
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 7. DEPENDENCIES

- Packet 062 for the capture switch and its hook API.
- The calendar snapshot from `refreshUpcomingCalendarEvents` (`muesli-controller.swift:4646`) and the existing event window setting.
- The screenshot harness and its synthetic home requirement.
- No new package, model or permission.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:phase-deps -->
## 8. PHASE DEPENDENCIES

| Phase | Needs | Blocks |
|-------|-------|--------|
| 1 Design and baseline | Nothing but the tree | Phase 3 |
| 2 Policy and scheduler | Phase 1 baseline, 062 documented API | Phase 3 |
| 3 View and integration | Phase 1 mock, Phase 2 state | Phase 4 |
| 4 Records and verification | Phases 2 and 3 | Handoff |
<!-- /ANCHOR:phase-deps -->

---

<!-- ANCHOR:rollback -->
## 9. ROLLBACK PLAN

The work lives on its own branch and is not applied to main. Reverting the branch commit removes the overlay, the two config keys, the tests and the renders. Removing the keys leaves no stored data behind, because both read through defaults when absent. No database migration runs and no recording is touched, so rollback cannot lose a meeting.
<!-- /ANCHOR:rollback -->
