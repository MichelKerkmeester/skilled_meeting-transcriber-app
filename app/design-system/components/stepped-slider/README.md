#### Stepped slider

A slider that picks one of a small list of named steps, with an optional unset state. Tier 1, a single component. Follows Untitled UI's Slider and React Aria's Slider marks.

**Anatomy.** Slots: label, current value, track, marks and thumb. Each mark is a named step on the track. Every `TranscriberSliderTrack` mark is a 2 by 8 point `Capsule` tick centred on the 4 point track, standing 2 points above and below it. Marks at or before the current index use `textSecondary`. Later marks use `textTertiary`. All marks use `textTertiary` when the index is nil. A disabled reason shows under the control when the slider cannot move.

**Variants and sizes.** No variant axis. Steps carry a value and title, `unsetTitle` names the default state, and `disabledReason` disables the control with its explanation. One width from the form column. The empty part of the track draws `borderStrong` and a mark not yet passed `textTertiary`, so the track shows on a raised panel. In the chat inspector, Provider default and Custom are separate segmented options. Provider default makes `chatCreativity` nil and hides the slider, leaving the provider's own sampling. Custom makes it non-nil and reveals the slider.

**States.** Rest, dragged, focused, disabled and unset. Dragging moves the thumb and selects a step. Keyboard navigation draws the accent focus ring on the thumb, and a mouse drag leaves none. Arrow keys step. A nil selection draws the hollow thumb at the middle step with `unsetTitle`.

**Keyboard and accessibility.** Native slider semantics with the adjustable action. Left and Right move between steps. VoiceOver reads the label and the current step title. When the slider cannot move it reads Off with the disabled reason. The marks are hidden from assistive technology.

**Usage.**

- Use it for a small ordered choice such as model capability or creativity.
- Use `TranscriberSlider` for a continuous value.

Swift: `TranscriberSteppedSlider(label:steps:selection:unsetTitle:disabledReason:showsHeading:)` in `stepped-slider.swift`.

`showsHeading: false` draws the track alone for a form row whose label and value stand beside it.

---

## Gallery

![Stepped slider gallery](../../../assets/screenshots/components/dark/stepped-slider.png)

## Source

- [`stepped-slider.swift`](../../../native/sources/native-app/design-system/molecules/stepped-slider.swift)
