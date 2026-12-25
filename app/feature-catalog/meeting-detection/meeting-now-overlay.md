---
title: "Meeting now overlay"
description: "The Meeting now overlay is a veil over the whole active display, above every app and the menu bar, when a calendar meeting is about to start or already running."
trigger_phrases:
  - "meeting now overlay"
  - "meeting overlay"
  - "meeting starting prompt"
  - "meeting now lead time"
  - "overlay artwork"
version: 1.2.0.0
---

# Meeting now overlay

## 1. OVERVIEW

The Meeting now overlay is a veil over the whole active display, above every app and the menu bar, when a calendar meeting is about to start or already running.

A person sets it in Settings, on the **Meetings** pane under **Meeting notifications**, with the **Meeting overlay** switch and the **Overlay lead time** menu. The overlay appears one minute before the start by default. It shows the meeting title, the start and end time, the attendee names, a countdown that becomes **Starting now** and then **Started N min ago**, the platform a known link opens, the **Capture** label with the Live meeting and In person switch on the line below it, the split join or transcribe action, **Snooze 1 min** and **Dismiss** with Escape. The veil covers the whole display in its own borderless panel, so the decision cannot hide behind another app, and it takes the keyboard and every click without activating Skilled Transcriber, so nothing lands in the covered app and that app stays frontmost behind it. Behind the card, the selected theme draws its animated or Metal shader background, while the card and every control stay opaque and on the design tokens.

---

## 2. HOW IT WORKS

`MeetingNowLeadTime` holds the choices `at_start`, `one_minute`, `three_minutes` and `five_minutes`, and `seconds` turns each choice into a `TimeInterval`. `MeetingNowLogic.candidate` filters the visible calendar events with the same rules as the rest of the app: an all-day event, a hidden event and an event without a link while **Only show events with a meeting link** is on never show. A running or starting recording yields no overlay. When Auto-record calendar meetings is on, `isEligible` rejects every event with a link, whether or not it was already handled, so that event yields no overlay. An event on a connected account opens the overlay only once that account has confirmed it, and an overlay that is already open stays while its event is listed. A candidate is due from the lead boundary until the event end, and a dismissed occurrence stays quiet while a snooze hides it for 60 seconds.

One overlay shows at a time. Overlapping events pick the earliest start, and for equal starts the earlier ending event; the card carries an informational count of the other due meetings. Back-to-back events swap the card at the event boundary without closing the overlay. A rescheduled event receives a new `id|epoch` occurrence key, so an earlier dismissal does not carry over to the new time, and a deleted event clears the overlay on the next evaluation. The people line shows at most four attendee names plus a count and never draws an email address.

An event with no meeting link resolves through `MeetingJoinDefaultAction.resolved` to **Transcribe only** and leaves the dropdown empty. An event with a link keeps the configured default action as the primary button and the other two actions in the dropdown. The capture switch reads `MeetingCaptureModeControl.eventMode` from `appState.eventCaptureModes` and calls `controller.setCaptureMode(_:forEventID:)`, so the chosen mode is the one its recording starts in.

`checkMeetingNowOverlay` runs from the calendar refresh, on app activation and from one timer rescheduled to the next lead, start, end or snooze boundary. `presentMeetingNowOverlay` shows `MeetingDisplayPanel` across the display under the pointer, including while the app is hidden or its window is closed, and keeps it on that display for the occurrence. It closes global search when the veil covers the dashboard. The panel sits one level above the menu bar and below the pop-up menu level, so the Join options panel still opens above it, and it joins every space and full-screen app. The panel floats, so it becomes key while another app is active. When another app comes forward, `reclaimKeyboard` takes the keyboard back after that app settled and the gate waits for Tab again. The veil's own menu, an app alert and a macOS password prompt keep the keyboard. So does a window on another display, which the veil does not cover, and the veil looks again each second while that window has it. `VeilKeyboardRule` decides which window that is from the surest sign it has. With Accessibility access that is the focused element, which also names a search panel of an app that is not in front. Then comes the last click beside the veil on the desktop or a floating window, which counts until another app comes forward, that window closes, the app shows another document or a click lands on a document or the Dock. Then comes the focused window of the app in front, then its frontmost document, and only then one of its floating windows, so a floating video never stands in for the document. An unknown place counts as covered. A dashboard on another display keeps its shortcuts, its VoiceOver content, an open search and an open sheet. Dictation, Quill and Computer Use send their text and keys to the window that holds the keyboard, so the veil stays away while one of them works, steps aside when one starts and comes back half a second after the last keys left (`isDeliveringToFrontApp`). Every key but Escape stops at the veil until Tab enters the card, so typing left over from the covered app never joins or records. Escape and Dismiss only clear the overlay and never stop an established recording. While the overlay owns an occurrence, `handleUpcomingMeeting` and the starting-now timer suppress the scheduled-meeting panel for that event. A sheet on a dashboard behind the veil, an app alert, running dictation work or an incomplete onboarding leaves the panel as the fallback at the start time. A due veil that waits for an alert or a sheet looks again every half second, so it appears right after the dialog closes, and an alert that opens over the veil moves it aside. The dashboard content beneath the veil, while the veil covers its window, is hidden from VoiceOver and its key monitors are suspended while the veil is up. The overlay settings decode to their defaults when an older config omits them.

The card follows the approved Meeting board: a 472 point raised card with a 28 point inset, a 20 point corner radius and 24 points of outer clearance. The status carries the clock glyph, the countdown or elapsed label, the No meeting link badge when the event has no link and the time range at the right. `widestTimeLabels` reserves the longest line the clock can show, so the layout holds from the countdown to the end and no tick moves the buttons. When the badge does not fit beside the time, as at 125 percent zoom, it takes its own line below, and at still larger sizes the time range does too. Below it sit the 24 point medium title, the platform row, the attendee stack with names, a divider, the Capture block with its label on its own line above the named Live meeting and In person segments, so the switch can never squeeze the label, and the source explanation "Records call audio and your microphone." or "Microphone only.", then Join & transcribe at the left with Snooze 1 min and Dismiss with its Escape cap at the right. The Capture block always sits above the action group and the action slots stay fixed across the start boundary. With microphone access granted, a no-link event shows the No meeting link badge, names In person on the Capture line with Microphone only., keeps Transcribe only as the sole action and omits the platform row and the chevron menu. When macOS denies the microphone on an event with a link, the warning reads "Microphone access is off." with "Review access", which opens the microphone pane of System Settings. Join only is the sole primary action and the explanation reads "Nothing is recorded until access is on." A no-link event offers no primary action while the microphone is blocked. In the last three seconds before the start the clock glyph and line turn amber and keep their words. When the zoomed labels no longer fit one row, as at 125 percent zoom, the primary spans its row and Snooze and Dismiss group below it, and the card shrinks on a display narrower than itself. Escape closes an open action panel first and the VoiceOver entry lands on the title only. The status line announces only when it moves between upcoming, the final seconds and started. `MeetingNowOverlay` in `design-system/organisms/meeting-now-overlay.swift` draws the approved card.

The artwork host reads the selected theme from the theme engine. Its background layer draws the theme's solid, gradient or fallback picture fill. For a blur theme such as Midnight with **Reduce transparency** off, it draws the desktop blurred until no text can be read and darkened by at least 55 percent. With **Reduce transparency** on, it draws the sharp desktop through a plain dark layer at 75 percent opacity without a blur view. A preview with no desktop behind it keeps the opaque ground. The background then draws the animated Canvas effect or the Metal shader effects (`liquid`, `silk`, `nebula`, `ink`, `rain`, `starfield`, `aurora`, `fog`, `synthwave`), then tint, grain, vignette and the urgency glow. The shaders compile from source at first use against a GPU frame budget. A Mac without Metal, a compile failure or the static quality tier falls back to the Canvas effect. `OverlayArtworkQuality` stores the `full`, `reduced` or `static` tier in `overlayArtworkQuality` UserDefaults, and the Overlay artwork quality segmented control in Settings, Appearance, Themes calls `OverlayArtworkQuality.store`. `OverlayShaderScaleController` classifies measured GPU frame time through `OverlayArtworkQuality.tier(forFrameTimeMilliseconds:)` and steps the render scale between the shader tier tokens as frames slow down or speed up. The resolved tier reaches `OverlayBackgroundView` and its urgency layer as a value, and the urgency glow reads the host-set quality environment, so the static tier holds the artwork, the urgency layer and the glow still together. The Meeting now veil draws the same opaque card on every theme, so time and actions never sit over changing light. `OverlayCompositionView` is exercised by `overlay-artwork-tests.swift`. `AppearanceThemeThumbnail` draws the Settings thumbnails. `OverlayThemePreview` renders `MeetingNowOverlay` directly for connector previews. `OverlayUrgency` computes the level and pulse from the time to the start, and `OverlayMotion` turns every entrance and urgency animation off under Reduce Motion. A frozen render moment draws the same still frames for snapshots.

A split button is one face with one hairline between its halves, which are square where they meet.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/design-system/organisms/meeting-now-overlay.swift` | Shared | line 19: MeetingNowLeadTime defines the lead choices; line 56: MeetingNowCandidate holds the due event and its lines; line 102: MeetingNowLogic selects the candidate and next boundary; line 183: peopleLine caps names and hides emails |
| `native/sources/native-app/design-system/organisms/meeting-now-overlay.swift` | Handler | line 939: MeetingNowOverlay draws the approved card, status line, platform, attendee stack, named Capture block, microphone notice and action group over the selected theme's artwork layer |
| `native/sources/native-app/design-system/organisms/meeting-now-overlay.swift` | Handler | line 1554: MeetingDisplayPanel covers the active display above every app |
| `native/sources/native-app/design-system/organisms/meeting-now-overlay.swift` | Handler | line 1749: MeetingDisplayContent feeds the card from the app state and the microphone access |
| `native/sources/native-app/veil-keyboard.swift` | Shared | VeilKeyboardRule picks the window that has the keyboard; VeilKeyboardReader reads the windows, the clicked window and the Accessibility focus |
| `native/sources/native-app/overlay-artwork/animated-backgrounds.swift` | Shared | OverlayBackgroundView, OverlayAnimatedLayer and OverlayArtworkQuality draw the theme backgrounds, Canvas effects and quality tiers |
| `native/sources/native-app/overlay-artwork/shader-background.swift` | Shared | OverlayShaderPipelines, OverlayShaderLayer and OverlayShaderScaleController compile and draw the Metal effects, fall back to Canvas and hold the frame budget |
| `native/sources/native-app/overlay-artwork/compositions.swift` | Shared | OverlayComposition, OverlayCompositionView and the shared card parts lay out the classic and twelve designed compositions on the design system tokens |
| `native/sources/native-app/appearance-view.swift` | Handler | AppearanceThemeThumbnail draws the Settings theme thumbnails |
| `native/sources/native-app/overlay-theme-preview.swift` | Handler | OverlayThemePreview renders MeetingNowOverlay directly for connector previews |
| `native/sources/native-app/overlay-artwork/urgency-motion.swift` | Shared | OverlayUrgency, OverlayMoment and OverlayMotion run the urgency clock, entrance effects and Reduce Motion rules |
| `native/sources/native-app/dashboard-root-view.swift` | Handler | line 1002: transcriberKeyMonitorsSuspended and accessibilityHidden quiet the dashboard while the veil is up |
| `native/sources/native-app/controller.swift` | Handler | line 5232: checkMeetingNowOverlay evaluates the policy and schedules one timer; presentMeetingNowOverlay, dismissMeetingNowOverlay, snoozeMeetingNowOverlay and meetingNowOverlayDidAct own the lifecycle and panel suppression |
| `native/sources/native-app/app-state.swift` | Shared | line 367: meetingNowOverlay publishes the candidate to the window |
| `native/sources/native-app/models.swift` | Shared | line 2180: showMeetingNowOverlay and line 2426: meetingNowLeadTime store the settings with their coding keys and defaults |
| `native/sources/native-app/settings-definitions.swift` | Shared | line 173: toggle declares `meeting_now_overlay`; line 675: menu declares `meeting_now_lead_time` |
| `native/sources/native-app/settings-view.swift` | Handler | line 3705: settingsControl shows the Meeting overlay switch and the Overlay lead time menu in Meeting notifications |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/meeting-now-overlay-tests.swift` | Automated test | Checks the lead boundary, start and end labels, eligibility, no-link action, overlap, back-to-back swap, reschedule and delete, people line, config defaults, dismiss, snooze, Escape, the final-seconds urgency, the blocked Join only action, the veil panel's configuration, its key routing across displays and alerts, the rule that finds the keyboard, a dashboard on another display, its buttons holding their place while the clock runs and its compact actions, ownership and next boundary |
| `native/tests/transcriber-tests/meeting-notification-controller-tests.swift` | Automated test | Checks that the overlay owns a due, dismissed or snoozed occurrence so the scheduled panel stays quiet |
| `native/tests/transcriber-tests/computer-use-settings-tests.swift` | Automated test | Checks that both overlay settings read back through the shared definitions and persist |
| `native/tests/transcriber-tests/floating-surfaces-tests.swift` | Automated test | Checks the status line, source explanations, no-link variant, capture block order, stable action slots, Escape layering and announcement suppression |
| `native/tests/transcriber-tests/overlay-artwork-tests.swift` | Automated test | Checks every animated background and every built-in theme at the fixed snapshot sizes, the Metal shader compile and Canvas fallback, the quality tiers and scale controller, every overlay composition at the fixed sizes, the urgency clock and Reduce Motion |
| `native/tests/transcriber-tests/screenshot-reference-render-tests.swift` | Automated test | Draws the veil before the start, started, without a link at 100 and 125 percent zoom, with compact actions at 125 percent zoom, with the Options panel open over Terminal, in person over Aurora, soon over Lo-fi Rain, in the final seconds over Nebula and with the microphone blocked, from invented fixtures |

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
