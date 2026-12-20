#### Notice

One notice model for the four in-window notices and the action-bar toast. Tier 1, a single component. Follows Untitled UI's Alert and Toast primitives, translated into the Raycast surface roles.

**Anatomy.** A style, an optional title, a message, an optional detail line and optional actions. The panel style draws a tinted tag with an optional leading glyph. The failure panel adds the warning glyph and the stronger red-tint edge. The warning panel adds the warning glyph, the warning tint and border and an optional trailing Retry action. The progress banner draws a small progress indicator, a semibold title, a detail line, an optional trailing action, a hairline divider and `ProgressStatusRow` status rows, all inside the raised card chrome. The bar style draws one line with an optional leading glyph, an inline title in primary ink, an optional secondary action and an optional close button.

**Variants and sizes.** One axis, `style`, with `info`, `success`, `failure`, `warning` and `progress`. `presentation` picks `panel`, `bar`, `banner`, `toast` or `progressBanner`. `detail` adds the secondary detail line. `statusRows` adds the `ProgressStatusRow` rows of the progress banner. `actionTitle` and `action` add one action, including a trailing Retry on failure, warning and progress panels, the outlined Remove line repair on a layout error, and Back to meetings on the progress banner, `onDismiss` adds the close button and `dismissHelp` names it. `symbol` overrides the leading glyph. There is one text size per presentation from the type ramp.
**States.** Rest only. An enabled or disabled action follows the shared secondary button style. A progress notice is moving by nature and is announced as a status. The progress banner shows a determinate amber bar and a `mm:ss of mm:ss transcribed` count only when the local engine reports processed audio seconds, and otherwise shows an indeterminate indicator with the word Transcribing and no made-up count. The Summary row reads Waiting for transcript, Queued, Summarizing, Done or Summary failed.

**Keyboard and accessibility.** No widget pattern. The message is read as text, the action is a native button, and the close button carries the dismiss label. A progress notice labels its spinner Preparing transcription. A notice never carries meaning in its hue alone, the message says the state in words.

**Usage.**

- Use `MuesliNotice` for an inline update, error, success or progress notice and for an action-bar toast or invitation.
- Use `MuesliCallNotice` for floating call notices, the call-end countdown, Undo and the advisory signal-lost notice.
- Use `MuesliBadge` for a small static state label and `MuesliCallout` for a guided-form callout with rich content.
- Do not build a new notice view per screen.

Swift: `MuesliNotice(style:title:message:...)` in `design-system/molecules/muesli-notice.swift`.

---

## Gallery

![Notice gallery](../../../assets/screenshots/components/dark/notice.png)

## Source

- [`muesli-notice.swift`](../../../muesli-native/sources/muesli-native-app/design-system/molecules/muesli-notice.swift)
