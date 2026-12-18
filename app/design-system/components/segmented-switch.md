#### Segmented switch

A segmented picker for a small closed set of views or ranges. Tier 1, a single component. Follows Untitled UI's Button groups and the WAI-ARIA radio group pattern.

**Anatomy.** Segments in a rounded track. Each segment holds a label and optional glyph. The selected segment draws the selection fill, tinted or solid by `selectedKind`.

**Variants and sizes.** Axes are `size` (`regular`, `compact`) and `selectedKind` (the button style kinds, default `secondary` or `tinted`). Supports symbols and titles or titles alone.

**States.** Rest, hover, pressed, focused and disabled. The selected segment keeps its fill. Focus draws the shared two point ring.

**Keyboard and accessibility.** Radio group semantics. Arrow keys move the selection, Space or Return activates, VoiceOver reads the group label and each segment title with its selected value. The control keeps one focus stop.

**Usage.**

- Use it for a two or three option view switch such as Notes and Transcript or Date and Folder.
- Use `MuesliUnderlineTabs` for page tabs and `MuesliKeyedSegments` for a tab with shortcut keys.

Swift: `MuesliSegmentedSwitch(options:selection:accessibilityLabel:selectedKind:size:title:symbol:)` in `muesli-segmented-switch.swift`.
