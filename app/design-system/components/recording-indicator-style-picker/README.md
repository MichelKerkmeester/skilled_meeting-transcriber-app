#### Recording indicator style picker

The Settings picker that chooses the floating recording indicator style. Tier 2, a behaviour model and a Root with named slots. Follows Untitled UI's Toggles and React Aria's ToggleButtonGroup, with React Aria's Dialog for the radio group semantics.

**Anatomy.** The Recording indicator title, which a page with its own heading leaves out through `showsTitle`, one shared header row with Style, At rest and Recording, each over its column, then three full-width selectable rows of 166 points with a 12 point radius. In the stacked layout the header row leaves out Style and keeps only At rest and Recording over the previews. Each row holds a radio, the style name in 14 point semibold and its description in 12 point regular on the left, and two inert 150 by 124 point dark preview fields on the right. The selected row carries the 2 point defaultAccent inset border. `accent` is accepted but currently unused for drawing. The selected border uses `defaultAccent`. The selected radio and keyboard focus use `accentText`. The previews use their fixed theme roles. The Notch previews draw the menu bar strip with the camera housing against the top edge, and Recording hangs the 136 by 30 listening bar directly below it.

**Variants and sizes.** Three rows: Classic with "A compact floating capsule.", Minimal with "A quiet bar until you start recording." and Notch with "Activity around your camera notch.". Classic and Minimal keep both previews even where they match while recording. The picker follows the window zoom like the page around it. On a page too narrow for the columns each row puts its previews under its name.

**States.** The selected row carries the selected trait, the radio mark and the inset border. Keyboard navigation draws a separate 2 point accentText ring outside the row so focus and selection never look the same, and a mouse click leaves none. The preview fields use dark token roles with white and recording role controls and are inert.

**Keyboard and accessibility.** A radio group: Space selects the focused row and the radio mark plus the inset border carry selection beside the trait. VoiceOver reads the style name, Selected or Not selected and the description as the hint. The previews are hidden from VoiceOver and the state labels appear once in the shared header row.

**Usage.**

- Use `RecordingIndicatorStylePicker` in Settings for the recording indicator style.
- Use `TranscriberSegmentedControl` for a compact inline choice.
- Do not lay the styles in an adaptive grid with a spare slot.

Swift: `RecordingIndicatorStylePicker(selection:accent:showsTitle:onSelect:)` in `design-system/organisms/recording-indicator-picker.swift`. Model: `RecordingIndicatorStyleLogic` in `design-system/organisms/recording-indicator-picker.swift`.

---

## Gallery

![Recording indicator style picker gallery](../../../assets/screenshots/components/dark/recording-indicator-style-picker.png)

## Source

- [`recording-indicator-picker.swift`](../../../native/sources/native-app/design-system/organisms/recording-indicator-picker.swift)
