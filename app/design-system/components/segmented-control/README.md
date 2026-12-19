#### Segmented control

A row of two or three mutually exclusive choices, such as the folder browser's Icons, List and Columns or the settings window's toolbar. Tier 1, a single configurable component with two styles.

**Anatomy.** Five slots: `segments` is the track that groups the buttons, `segment icon` is an optional 12 point glyph, `segment label` is the 12 point label, `key cap` is the optional shortcut hint in the keyed style, and `indicator` is the sliding chosen plate. An icon-only segment draws no label and names itself through `accessibilityTitle`, which VoiceOver reads and the hover tooltip shows. In the switch style the track is `surfacePrimary` at `cornerSmall`, and the chosen segment draws its button kind. In the keyed style the track is `backgroundRaised` at corner 7 with a `listBorder` edge, and the chosen segment sits on an `accent` plate with `onAccent` ink.

**Variants and sizes.** Three axes. `style` has `switch` (forms and toolbars) and `keyed` (page headers with key caps). `size` has `regular` and `compact`, 30 and 24 points high in the switch style. `selectedKind` is the button kind the chosen switch segment takes: `primary`, `recording`, `secondary`, `raised`, `tinted`, `destructive`, `destructiveTinted` or `quiet`. The keyed style draws its own accent plate. The folder browser uses `compact` and `tinted`. The other segments rest on the `quiet` kind.

**States.** Rest, hover, pressed, focused, selected and disabled come from the shared button style in the switch style. The chosen segment takes its kind, and a `tinted` choice adds the selection outline so the state never rests on the tint alone. An `unset` option is a distinct unset state: the chat inspector's Provider default segment keeps a quieter secondary face and reads Default to VoiceOver rather than a chosen value, and Custom takes the regular chosen face while it reveals the creativity slider. One label weight serves both states, so choosing never shifts a segment's width. The keyed style slides its indicator between segments and honours Reduce Motion. Disabled segments draw in `textTertiary`.

**Keyboard and accessibility.** Maps to the WAI-ARIA radio group in single selection. The arrows move to the adjacent segment and choose it, wrapping at the ends, and Home and End jump to the first and last. Each segment is a Button, so Tab reaches it and Space or Return chooses it. VoiceOver reads the group label, then each segment's name with the selected trait on the chosen one. A page may add keys, as the folder browser does with Control-Command-1, 2 and 3.

**Usage.**

- Use it for two or three views or modes that switch in place.
- Use the `keyed` style where each segment shows its own key cap on a page header.
- Use the Menu panel through `MuesliMenuButton` for four or more choices.

Swift: `MuesliSegmentedControl(options:selection:accessibilityLabel:selectedKind:size:style:title:symbol:shortcut:accessibilityTitle:)` in `muesli-segmented-control.swift`, with the radio group model `MuesliSegmentedControlLogic`.

---

## Gallery

![Segmented control gallery](../../../assets/screenshots/components/dark/segmented-switch.png)

## Source

- [`muesli-segmented-control.swift`](../../../muesli-native/sources/muesli-native-app/design-system/molecules/muesli-segmented-control.swift)
