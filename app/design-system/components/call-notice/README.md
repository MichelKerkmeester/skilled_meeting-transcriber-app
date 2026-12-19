#### Call notice

The floating call notice card for the call-end countdown, the post-stop Undo notice and the advisory signal-lost notice. Tier 2, a behaviour model and a Root with named slots. Follows Untitled UI's Alerts and React Aria's Dialog, and Radix's Alert Dialog for the advisory close and its consequence.

**Anatomy.** A raised card with a source glyph, a 14 point semibold title, a 12 point regular message, a 28 point action row below the message, an optional remaining-time label beside Undo, an optional close control and a 3 point timed strip along the bottom. The countdown carries the strip and no close control. The advisory notice carries the close control and never shares the timed strip. The message wraps before it ever truncates so an action can never cut off the explanation.

**Variants and sizes.** One axis, `kind`, with `countdown`, `undo` and `advisory`. The countdown shows "Recording stops in 10 seconds" over "The call ended. Keep recording to continue." with Stop now and Keep recording. The advisory shows "Meeting signal lost" over "Recording continues even if this notice closes." with Stop recording on its own row. The undo notice shows "Meeting stopped" over "Undo resumes this meeting." with Undo and its remaining time. Card widths are 344 points for the countdown and the undo notice and 416 points for the advisory notice.

**States.** The final three countdown seconds turn the title and the strip to the `warningText` role and read "1 second" singular. The strip fraction follows the remaining time. Buttons carry the shared rest, hover, pressed, focused and disabled looks of `MuesliButtonStyle`.

**Keyboard and accessibility.** No widget pattern. The title is a header, each action is a native button and the close control reads Close notice. The countdown announces each second and never takes focus. Only the advisory side can be dismissed. The close control keeps its hit space outside the card corner.

**Usage.**

- Use `MuesliCallNotice` for every floating call notice: countdown, Undo and signal loss or transcript inactivity.
- Use `MuesliNotice` for in-window notices and the action-bar toast.
- Do not draw another AppKit notice card by hand.

Swift: `MuesliCallNotice(model:onPrimary:onSecondary:onDismiss:)` in `design-system/organisms/muesli-call-notice.swift`. Models: `MuesliCallNoticeLogic`, `MuesliCallNoticeMetrics` and `MuesliCallNoticeModel` in `design-system/organisms/muesli-call-notice.swift`.

---

## Gallery

![Call notice gallery](../../../assets/screenshots/components/dark/call-notice.png)

## Source

- [`muesli-call-notice.swift`](../../../muesli-native/sources/muesli-native-app/design-system/organisms/muesli-call-notice.swift)
