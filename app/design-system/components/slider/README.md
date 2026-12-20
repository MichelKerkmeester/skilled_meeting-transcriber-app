#### Slider

A continuous slider with a track, fill, marks and thumb. Tier 1, a single component. Follows React Aria's Slider and Untitled UI's Slider.

**Anatomy.** Slots: track, fill, marks and thumb. `MuesliSliderTrack` draws the rail and fill, the thumb sits at the current value and optional named marks sit at their values.

**Variants and sizes.** No variant axis. Values set the range and step, marks name optional presets, and the selection binding holds the current value. One thickness and thumb size from the slider tokens.

**States.** Rest, hover, dragged, focused and disabled. Dragging moves the thumb, focus draws the two point ring and disabled dims the track.

**Keyboard and accessibility.** Native slider semantics with the adjustable action. Arrow keys step, VoiceOver reads the label, value text and range. A continuous slider offers no discrete titles, a stepped slider does.

**Usage.**

- Use it for the folder browser icon size slider and the Dictionary threshold slider.
- Use `MuesliSteppedSlider` for a small set of named steps.

Swift: `MuesliSlider(...)` and `MuesliSliderTrack` in `muesli-slider.swift`.

---

## Gallery

![Slider gallery](../../../assets/screenshots/components/dark/slider.png)

## Source

- [`muesli-slider.swift`](../../../muesli-native/sources/muesli-native-app/design-system/molecules/muesli-slider.swift)
