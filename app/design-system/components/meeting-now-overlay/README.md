#### Meeting now overlay

The full-window Meeting now surface shown when a calendar meeting is due. Tier 2, a behaviour model and a Root with named slots. Follows Untitled UI's Modals and React Aria's Dialog.

**Anatomy.** An opaque `backgroundDeep` field holding a 472 point raised card with a 28 point inset, a 20 point corner radius and 24 points of outer clearance. The card holds one status line with the clock glyph, the countdown or elapsed label, the optional No meeting link badge and the time range at the right, then the 24 point medium title, the platform row, the attendee stack with names, a divider, the Capture block with the named switch and its source explanation, and the action group with the Join split button, Snooze 1 min and Dismiss with its Escape cap.

**Variants and sizes.** One status line replaces the former heading and separate countdown. The Capture block is always above the action group. The no-link variant adds No meeting link beside the time, shows In person and Microphone only. and keeps Transcribe only as the sole action with no platform row and no chevron menu. The card is 472 points wide inside a 520 point minimum window.

**States.** Before start the status line reads Starts in 42 sec. The started state keeps Started 2 min ago in the same single line with no second heading. Announcements fire only when the line changes. The action group wraps by measured width and its slots never move across the start boundary.

**Keyboard and accessibility.** VoiceOver enters on the title only and never on a recording action. Escape closes an open action panel first and otherwise dismisses only the overlay window. Every action is a visible native button. The chevron opens the app's Menu panel only when a join link and alternatives exist.

**Usage.**

- Use `MeetingNowOverlay` for the due-meeting overlay hosted in the dashboard window.
- Use `MuesliCallNotice` for floating call notices and `MuesliMenuTrigger` alone for a menu trigger.
- Do not add a recording action to a modal overlay without a visible capture choice above it.

Swift: `MeetingNowOverlay(candidate:defaultAction:captureMode:captureModeNotice:showsCaptureModeSwitch:onAction:onSelectCaptureMode:onDismiss:onSnooze:)` in `design-system/organisms/meeting-now-overlay.swift`. Models: `MeetingNowLogic` and `MeetingNowMetrics` in `design-system/organisms/meeting-now-overlay.swift`.

---

## Gallery

![Meeting now overlay gallery](../../../assets/screenshots/components/dark/meeting-now-overlay.png)

## Source

- [`meeting-now-overlay.swift`](../../../muesli-native/sources/muesli-native-app/design-system/organisms/meeting-now-overlay.swift)
