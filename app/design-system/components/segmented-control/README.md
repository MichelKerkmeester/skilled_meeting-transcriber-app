#### Segmented control

A row of mutually exclusive choices, such as the folder browser's view modes, the settings window's toolbar or the onboarding meeting start sentence. Tier 1, a single configurable component with two styles. Follows Untitled UI's Button group for the track and segment anatomy, React Aria's ToggleButtonGroup for single selection, Ark UI's Segment Group for the radio group parts and Mantine's SegmentedControl for the sliding indicator.

**Anatomy.** Five slots: `segments` is the track, `segment icon` is an optional glyph, `segment label` is the 12 point label, `key cap` is the optional shortcut hint in the keyed style and `indicator` is the sliding chosen plate. In the switch style the track is `surfacePrimary` at 8 points and the chosen segment draws its button kind, in the keyed style the track is `backgroundRaised` at corner 7 with a `listBorder` edge and the chosen segment sits on an `accent` plate with `onAccent` ink.

**Variants and sizes.** Three axes. `style` has `switch` and `keyed`. `size` has `regular` (26 point segment in a 30 point track), `compact` (20 point segment in a 24 point track) and `setup` (28 point segment in a 34 point track with a 3 point well and 8 point radii, used by the onboarding Ask me and Manual sentence setting). `selectedKind` is the button kind the chosen switch segment takes: `primary`, `recording`, `secondary`, `raised`, `tinted`, `destructive`, `destructiveTinted` or `quiet`.

**States.** Rest, hover, pressed, focused, selected and disabled come from the shared button style in the switch style. The chosen segment takes its kind, and a `tinted` choice adds the selection outline so the state never rests on the tint alone. An `unset` option is a distinct unset state: the chat inspector's Provider default segment keeps a quieter secondary face and reads Default to VoiceOver rather than a chosen value, and Custom takes the regular chosen face while it reveals the creativity slider. One label weight serves both states, so choosing never shifts a segment's width. The keyed style slides its indicator between segments and honours Reduce Motion. Disabled segments draw in `textSecondary` and keep the selection outline for every kind, so the chosen segment stays visible and never reads dimmer than its neighbours.

**Keyboard and accessibility.** Maps to the WAI-ARIA radio group in single selection. The arrows move to the adjacent segment and choose it, wrapping at the ends, and Home and End jump to the first and last. Each segment is a Button, so Tab reaches it and Space or Return chooses it. VoiceOver reads the group label, then each segment's name with the selected trait on the chosen one.

**Usage.**

- Use it for two or three views or modes that switch in place.
- Use the `setup` size for the onboarding Ask me and Manual meeting start choice.
- Use the `keyed` style where each segment shows its own key cap on a page header.
- Use the Menu panel through `MuesliMenuButton` for four or more choices.

Swift: `MuesliSegmentedControl(options:selection:accessibilityLabel:selectedKind:size:style:title:symbol:shortcut:accessibilityTitle:)` in `muesli-segmented-control.swift`, with the radio group model `MuesliSegmentedControlLogic`.

---

## Gallery

![Segmented control gallery](../../../assets/screenshots/components/dark/segmented-switch.png)

## Source

- [`muesli-segmented-control.swift`](../../../muesli-native/sources/muesli-native-app/design-system/molecules/muesli-segmented-control.swift)
