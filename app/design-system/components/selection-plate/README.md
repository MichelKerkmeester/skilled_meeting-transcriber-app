#### Selection plate

The filled plate behind a selected or hovered keyboard list row. Tier 1, a single component. Follows Raycast's selected item plate.

**Anatomy.** One slot, the plate shape behind the row. Selected rows draw a `surfaceSelected` rounded rectangle with a one point white top highlight clipped to the corners. Hovered unselected rows draw `backgroundHover`. The plate never paints at rest.

**Variants and sizes.** No variant axis. `radius` defaults to `cornerMedium`, and `TranscriberListRow` passes the 7 point row radius. `isSelected` and `isHovering` choose the state and nothing else.

**States.** Rest, hover and selected. Hover uses `backgroundHover`. Selected uses `surfaceSelected` plus the inset top highlight. Disabled is not a state.

**Keyboard and accessibility.** Decorative and hidden from hit testing and assistive technology. The row that paints it owns the button trait, the selected trait and the focus.

**Usage.**

- Use `TranscriberListRow`, `TranscriberActionRow` or `TranscriberReorderableRow` rather than painting a plate by hand.
- Use `transcriberSelectionOutline` when a selected chip or control needs a structural outline instead of a fill.

Swift: `TranscriberSelectionPlate(isSelected:isHovering:radius:)` in `design-system/molecules/list-row.swift`.

---

## Gallery

![Selection plate gallery](../../../assets/screenshots/components/dark/selection-plate.png)

## Source

- [`list-row.swift`](../../../native/sources/native-app/design-system/molecules/list-row.swift)
