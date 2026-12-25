#### Meeting now overlay

The full-display Meeting now veil for a due calendar meeting. Tier 2, a behaviour model and a Root with named slots. Follows Untitled UI's Modals and React Aria's Dialog.

**Anatomy.** A borderless veil that covers the whole active display above every app and the menu bar, with the theme artwork as decoration around a 472 point raised card with a 28 point inset, a 20 point corner radius and 24 points of outer clearance. The status holds the clock glyph and the countdown or elapsed label, the No meeting link badge when there is none and the time range. A card narrower than its 472 points stacks the countdown, the range and the badge. The full card's status keeps one layout from the countdown to the end of the event, chosen from the longest line the clock can show. When the badge does not fit beside the time on the full card, it takes its own line below, and then the time range does too. A card narrower than its 472 points, on a display that cannot hold it, always stacks the countdown, the time range and the badge on lines of their own. When another meeting is due at the same time, a line under the people names it with Also now and counts the rest. Below sit the 24 point medium title, platform row, attendee stack with names, divider, the Capture block with its label on its own line above the named switch and the source explanation, the microphone notice when access is off, and the action group with Join split at the left and Snooze 1 min and Dismiss with its Escape cap at the right.

**Variants and sizes.** The Capture block always precedes the action group, and its label never shares a line with the switch. The no-link variant adds the No meeting link badge, names In person on the Capture line with Microphone only. and keeps Transcribe only as the sole action with no platform row and no chevron menu. The blocked variant adds the warning notice with Review access, reads Nothing is recorded until access is on. under the switch and keeps Join only with no chevron. The card grows with the main window zoom as one where the display holds it, and keeps actual size where the display cannot hold it. The artwork behind it stays at actual size. On a display too narrow for one row of actions the primary spans its row and Snooze and Dismiss group below it. The card shrinks with 24 points of clearance on a display narrower than itself.

**States.** The status line reads Starts in 42 sec before start and Started 2 min ago after, in one line with announcements only when it moves between upcoming, the final seconds and started. In the last three seconds the clock glyph and line turn `warningText` and keep their words. A card with the microphone blocked looks for access each second, so the usual source line returns by itself once access is on. The Options state opens the action panel below the chevron with the two alternate actions.

**Keyboard and accessibility.** VoiceOver enters on the title only. Escape closes an open action panel first and otherwise dismisses only the veil. The veil takes the keyboard and the pointer together without activating the app, so nothing reaches the covered app and that app stays frontmost behind it. Every key but Escape stops at the veil until Tab enters the card, so a leftover Return or Space never joins or records. The first key it stops brings Press Tab to use the keyboard in a capsule 12 points under the card. VoiceOver hears it once, no button moves and Tab takes it away. When another app comes forward the veil takes the keyboard back and waits for Tab again, except from its own menu, an app alert or a macOS password prompt. A window on another display is not covered and keeps the keyboard, and so do the desktop and a search panel there. The veil steps aside for an app alert and returns when it closes. Every action is a visible native control.

**Usage.** Use `MeetingNowOverlay` inside `MeetingDisplayPanel` for the due-meeting veil. Use `TranscriberCallNotice` for call notices and `TranscriberMenuTrigger` alone for a menu trigger. Swift: `MeetingNowOverlay(candidate:defaultAction:captureMode:microphoneBlocked:previewOptions:previewKeyboardHint:onReview:captureModeNotice:showsCaptureModeSwitch:onAction:onSelectCaptureMode:onDismiss:onSnooze:)` in `design-system/organisms/meeting-now-overlay.swift`.

---

## Gallery

![Meeting now overlay gallery](../../../assets/screenshots/components/dark/meeting-now-overlay.png)

## Source

- [`meeting-now-overlay.swift`](../../../native/sources/native-app/design-system/organisms/meeting-now-overlay.swift)
