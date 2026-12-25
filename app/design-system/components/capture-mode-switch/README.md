#### Capture mode switch

The one control that picks how a meeting listens, Live meeting or In person. Tier 1, a single component. Follows React Aria's ToggleButtonGroup and Ark UI's Segment Group, with the Untitled UI toggles as the visual reference.

**Anatomy.** A track holding one segment per available mode, each segment a glyph and, in the named style, a visible label. The selected segment sits on the tinted plate with its selection outline. The track has a 1 point `surfaceBorder` edge on `surfacePrimary`. Live meeting draws `person.2.wave.2`, two people with sound arcs. In person draws `person.2`, the same two people without arcs. Each segment draws one symbol at every size, so the two stay apart at 14 points.

**Variants and sizes.** One axis, `style`, with `icon` and `named`, and one axis, `size`, with `mini` and `compact`. The track with its 2 point inset stands at a control height, so each segment is that height less 4. The `icon` style draws the glyph pair in segments of 20 by 18 points in mini and 26 by 18 in compact, a track 22 high, and takes a press over 24. The `named` style draws the labels "Live meeting" and "In person" in fixed segments of 132 and 112 points. Its track is 30 points high alone in its row, with segments of 26, and 28 with `standsAlone: false`, beside another control, with segments of 24. A no-link event offers the In person segment alone.

**States.** Rest, hover, pressed, focused and selected come from `TranscriberButtonStyle`. A disabled control draws its glyphs in `textTertiary`. The selected mode reads in `accentText` and every other mode in `textSecondary`.

**Keyboard and accessibility.** Two radio-like buttons. Return or Space activates the focused segment, and the selected segment carries the selected trait. VoiceOver reads the control label Capture mode, its value as the mode label and each segment by its visible label. The tooltip names the consequence and the Command-L switch.

**Usage.**

- Use `MeetingCaptureModeSwitch` wherever a meeting's listening mode is chosen: Today cards, the floating transcript and the Meeting now overlay.
- Use the `named` style in the Meeting now overlay so the source decision is never left to an icon alone.
- Do not build an icon-only mode selector for the overlay.

Swift: `MeetingCaptureModeSwitch(mode:size:style:modes:notice:standsAlone:onSelect:)` in `design-system/molecules/capture-mode-switch.swift`. Models: `MeetingCaptureModeControl` in `design-system/molecules/capture-mode-switch.swift`.

---

## Gallery

![Capture mode switch gallery](../../../assets/screenshots/components/dark/capture-mode-switch.png)

## Source

- [`capture-mode-switch.swift`](../../../native/sources/native-app/design-system/molecules/capture-mode-switch.swift)
