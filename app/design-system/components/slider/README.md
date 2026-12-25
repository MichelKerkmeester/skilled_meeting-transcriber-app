#### Slider

A continuous slider with a track, fill, marks and thumb. Tier 1, a single component. Follows React Aria's Slider and Untitled UI's Slider.

**Anatomy.** Slots: track, fill, marks and thumb. `TranscriberRangeSliderTrack` draws them in the range form and `TranscriberSliderTrack` draws them in the step form. The thumb sits at the current value and optional named marks sit at their values. Every `TranscriberSliderTrack` mark is a 2 by 8 point `Capsule` tick centred on the 4 point track, standing 2 points above and below it. Marks at or before the current index use `textSecondary`. Later marks use `textTertiary`. All marks use `textTertiary` when the index is nil.

**Variants and sizes.** No variant axis. Values set the range and step, marks name optional presets, and the selection binding holds the current value. One thickness and thumb size from the slider tokens. The empty part of the track draws `borderStrong` and a mark not yet passed `textTertiary`, so the track shows on a raised panel.

**States.** Rest, dragged and focused. Dragging moves the thumb, keyboard navigation draws the shared `transcriberFocusRing` on the thumb and a mouse drag leaves none.

**Keyboard and accessibility.** Native slider semantics with the adjustable action. Arrow keys step, VoiceOver reads the label, value text and range. A continuous slider offers no discrete titles, a stepped slider does.

**Usage.**

- Use it for the folder browser icon size slider and the Dictionary threshold slider.
- Use `TranscriberSteppedSlider` for a small set of named steps.

Swift: `TranscriberSlider(...)` and `TranscriberRangeSliderTrack` in `slider.swift`, sharing `TranscriberSliderTrack` in `stepped-slider.swift` with `TranscriberSteppedSlider`.

---

## Gallery

![Slider gallery](../../../assets/screenshots/components/dark/slider.png)

## Source

- [`slider.swift`](../../../native/sources/native-app/design-system/molecules/slider.swift)
