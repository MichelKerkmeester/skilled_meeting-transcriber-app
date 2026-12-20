#### Stepped slider

A slider that picks one of a small list of named steps, with an optional unset state. Tier 1, a single component. Follows Untitled UI's Slider and React Aria's Slider marks.

**Anatomy.** Slots: label, current value, track, marks and thumb. Each mark is a named step on the track. A disabled reason shows under the control when the slider cannot move.

**Variants and sizes.** No variant axis. Steps carry a value and title, `unsetTitle` names the default state, and `disabledReason` disables the control with its explanation. One width from the form column. In the chat settings inspector the creativity control shows Provider default as the unset state and reveals the slider only under Custom.

**States.** Rest, hover, pressed, focused, disabled and unset. Dragging moves the thumb and selects a step. Arrow keys step. Provider default draws the hollow thumb at the middle step with the Provider default title, and choosing it again after an adjustment is the way back to the provider's own sampling.

**Keyboard and accessibility.** Native slider semantics with the adjustable action. Left and Right move between steps, VoiceOver reads the label, the current step title and the disabled reason. The marks are named to assistive technology.

**Usage.**

- Use it for a small ordered choice such as model capability or creativity.
- Use `MuesliSlider` for a continuous value.

Swift: `MuesliSteppedSlider(label:steps:selection:unsetTitle:disabledReason:)` in `muesli-stepped-slider.swift`.

---

## Gallery

![Stepped slider gallery](../../../assets/screenshots/components/dark/stepped-slider.png)

## Source

- [`muesli-stepped-slider.swift`](../../../muesli-native/sources/muesli-native-app/design-system/molecules/muesli-stepped-slider.swift)
