#### Vidshot pill

The floating feedback pill of the Vidshot capture across its recording, ready, blocked and failure states. Tier 2, a behaviour model and a Root with named slots. Follows Untitled UI's Alerts and Buttons and Radix's Alert Dialog for the destructive discard confirmation wording.

**Anatomy.** A raised capsule with a 26 point radius. The failure state holds an 18 point amber warning glyph, the 13 point semibold status title, the 12 point regular detail and a trailing primary pill action with reserved width. The recording state holds the labelled Discard control, the capture glyph, the red dot, either the waveform or the No microphone signal cue, the elapsed time and Finish. The ready state holds the status and the Copy and Open actions separated by spacing.

**Variants and sizes.** One state axis, the `FeedbackCapturePillState` cases. The failure capsule is at least 67 points high. Retained failures show Open Vidshot as the primary pill and a lost save omits the recovery action. Copy is primary when a copy callback exists and dim only for genuine unavailability.

**States.** Rest, hover, pressed, focused and disabled come from the shared button styles. The focused action draws the shared focus ring. Dismissing or hiding the transient pill never discards media and only the explicit Discard control marks it for discard. A confirmed disconnected microphone shows a text cue beside a quiet waveform.

**Keyboard and accessibility.** Every control is a visible native button. Discard carries the help and accessibility text Discard Vidshot and delete this recording. Copy announces Copied feedback inline. VoiceOver reads the status title, its detail and the actions in order.

**Usage.**

- Use `FeedbackCapturePillView` for the floating and notch Vidshot feedback pill.
- Use `MuesliNotice` for in-window status notices.
- Do not use an unlabelled cross for the discard action.

Swift: `FeedbackCapturePillView(state:power:finish:discard:open:repairPermission:copy:reduceMotionOverride:notch:)` in `design-system/molecules/vidshot-pill.swift`. Models: `FeedbackCapturePillLogic` in `feedback-capture-pill-logic.swift` and `FeedbackCapturePillState` in `feedback-capture-pill-state.swift`.

---

## Gallery

![Vidshot pill gallery](../../../assets/screenshots/components/dark/vidshot-pill.png)

## Source

- [`vidshot-pill.swift`](../../../muesli-native/sources/muesli-native-app/design-system/molecules/vidshot-pill.swift)
