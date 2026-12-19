#### Capture mode switch

The one control that picks how a meeting listens, Live meeting or In person. Tier 1, a single component. Follows React Aria's ToggleButtonGroup and Ark UI's Segment Group, with the Untitled UI toggles as the visual reference.

**Anatomy.** A track holding one segment per available mode, each segment a glyph and, in the named style, a visible label. The selected segment sits on the tinted plate with its selection outline. The track has a 1 point `surfaceBorder` edge on `surfacePrimary`.

**Variants and sizes.** One axis, `style`, with `icon` and `named`, and one axis, `size`, with `mini` and `compact`. The `icon` style draws the compact glyph pair at 20 by 14 points in mini and 26 by 20 in compact. The `named` style draws the labels "Live meeting" and "In person" in fixed segments of 132 and 112 points at 26 points high. A no-link event offers the In person segment alone.

**States.** Rest, hover, pressed, focused and selected come from `MuesliButtonStyle`. A disabled control draws its glyphs in `textTertiary`. The selected mode reads in `accentText` and every other mode in `textSecondary`.

**Keyboard and accessibility.** Two radio-like buttons. Return or Space activates the focused segment, and the selected segment carries the selected trait. VoiceOver reads the control label Capture mode, its value as the mode label and each segment by its visible label. The tooltip names the consequence and the Command-L switch.

**Usage.**

- Use `MeetingCaptureModeSwitch` wherever a meeting's listening mode is chosen: Today cards, the meeting header, the floating transcript and the Meeting now overlay.
- Use the `named` style in the Meeting now overlay so the source decision is never left to an icon alone.
- Do not build an icon-only mode selector for the overlay.

Swift: `MeetingCaptureModeSwitch(mode:size:style:modes:notice:onSelect:)` in `design-system/molecules/muesli-capture-mode-switch.swift`. Models: `MeetingCaptureModeControl` in `design-system/molecules/muesli-capture-mode-switch.swift`.

---

## Gallery

![Capture mode switch gallery](../../../assets/screenshots/components/dark/capture-mode-switch.png)

## Source

- [`muesli-capture-mode-switch.swift`](../../../muesli-native/sources/muesli-native-app/design-system/molecules/muesli-capture-mode-switch.swift)
