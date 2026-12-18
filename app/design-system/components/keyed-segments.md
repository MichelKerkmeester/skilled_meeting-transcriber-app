#### Keyed segments

A segmented control whose segments carry numeric key shortcuts, such as Command-1 and Command-2. Tier 1, a single component. Follows the same radio group pattern as the segmented switch.

**Anatomy.** Slots: segments, segment label and optional key cap. Each segment shows a label and a shortcut hint.

**Variants and sizes.** No variant axis. Options are any hashable values with a title and optional shortcut. One size from the control height.

**States.** Rest, hover, pressed, focused, selected and disabled as the segmented switch.

**Keyboard and accessibility.** Radio group semantics with arrow keys and Space or Return. The number key shortcuts select their segment. VoiceOver reads the label and key cap.

**Usage.**

- Use it inside a pane switcher that has number shortcuts, such as the meeting detail tabs.
- Use `MuesliSegmentedSwitch` for a plain two option switch.

Swift: `MuesliKeyedSegments(options:selection:accessibilityLabel:title:shortcut:)` in `muesli-keyed-segments.swift`.
