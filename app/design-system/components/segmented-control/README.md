#### Segmented control

A row of mutually exclusive choices, such as the folder browser's view modes, the Meetings and People switch or the onboarding meeting start sentence. Tier 1, a single configurable component with two styles. Follows Untitled UI's Button group for the track and segment anatomy, React Aria's ToggleButtonGroup for single selection, Ark UI's Segment Group for the radio group parts and Mantine's SegmentedControl for the sliding indicator.

**Anatomy.** Five slots: `segments` is the track, `segment icon` is an optional glyph, `segment label` is the 12 point label, `key cap` is the optional shortcut hint in the keyed style and `indicator` is the sliding chosen plate. In the switch style the track is `surfacePrimary` at 8 points and the chosen segment draws its button kind, in the keyed style the track is `backgroundRaised` at corner 8 and 28 points high with a `surfaceBorder` edge and the chosen segment sits on an `accent` plate with `onAccent` ink.

**Variants and sizes.** `symbol`, `size`, `fillsWidth`, `selectedKind` and `unset` are switch-only. `fillsWidth` stretches the switch track to its column and gives every segment an equal share of that width. `style` has `switch` and `keyed`. `size` has `regular` (26 point segment in a 30 point track, for a control alone in its row) and `compact` (18 point segment in a 22 point track, for a dense panel). `control(_:)` takes a `TranscriberControlSize` and makes the whole track exactly 22, 28 or 36 points high, for a switch that shares a row with buttons and fields. `selectedKind` is the button kind the chosen switch segment takes: `primary`, `recording`, `secondary`, `raised`, `tinted`, `destructive`, `destructiveTinted` or `quiet`. A compact segment draws 18 points high inside its 22-point track and takes clicks 3 points above and below that segment, for a 24-point target. Regular draws 26 points inside 30. Control-sized segments draw control height - 4. The vertical outset is `max(0, 24 - plainSegmentHeight) / 2`. Keyed draws the title and optional key cap on the regular 28-point track with its own accent plate. No production screen uses keyed today. It appears only in screenshot-gallery and test code.

**States.** Rest, hover, pressed, focused, selected and disabled come from the shared button style in the switch style. The chosen segment takes its kind, and a `tinted` choice adds the selection outline so the state never rests on the tint alone. Focus rings appear only when keyboard navigation reaches a segment, never after a mouse click. An `unset` option is a distinct unset state: the chat inspector's Provider default segment keeps a quieter secondary face with primary text and the selection outline, and reads Default to VoiceOver rather than a chosen value, and Custom takes the regular chosen face while it reveals the creativity slider. One label weight serves both states, so choosing never shifts a segment's width. The keyed style slides its indicator between segments and honours Reduce Motion. Disabled segments draw in `textTertiary` and keep the selection outline for every kind, so the chosen segment stays visible and never reads dimmer than its neighbours. A disabled segment draws no plate or edge of its own, since the track is its plate.

**Keyboard and accessibility.** Maps to the WAI-ARIA radio group in single selection. The arrows move to the adjacent segment and choose it, wrapping at the ends, and Home and End jump to the first and last. Each segment is a Button, so with macOS Keyboard navigation on Tab reaches it and Space or Return chooses it. A click moves the keyboard to the segment only then. Otherwise the keyboard stays where it was, so a click never selects a text field of the page. VoiceOver reads the group label, then each segment's name with the selected trait on the chosen one.

**Usage.**

- Use it for two or three views or modes that switch in place.
- Use the `regular` size for the onboarding Ask me and Manual meeting start choice.
- Use the `keyed` style where each segment shows its own key cap on a page header.
- Pass `fillsWidth: true` in a narrow panel that stacks several switches, so their tracks share one width and every segment takes an equal share.
- Use the Menu panel through `TranscriberMenuButton` for four or more choices.

Swift: `TranscriberSegmentedControl(options:selection:accessibilityLabel:selectedKind:size:style:fillsWidth:title:symbol:shortcut:accessibilityTitle:unset:)` in `segmented-control.swift`, with the radio group model `TranscriberSegmentedControlLogic`.

---

## Gallery

![Segmented control gallery](../../../assets/screenshots/components/dark/segmented-switch.png)

## Source

- [`segmented-control.swift`](../../../native/sources/native-app/design-system/molecules/segmented-control.swift)
