#### Selection plate

The filled plate behind a selected or hovered keyboard list row. Tier 1, a single component. Follows Raycast's selected item plate.

**Anatomy.** One slot, the plate shape behind the row. Selected rows draw a `surfaceSelected` rounded rectangle with a one point white top highlight clipped to the corners. Hovered unselected rows draw `backgroundHover`. The plate never paints at rest.

**Variants and sizes.** No variant axis. `radius` defaults to `cornerMedium`, and `TranscriberListRow` passes the same 8 points. `isSelected` and `isHovering` choose the state, and `onRaisedSurface` picks the hover of a panel or sheet.

**States.** Rest, hover and selected. Hover uses `backgroundHover` on the page and the `stateOverlayHover` white overlay on a raised surface, where the page fill cannot be seen. Selected uses `surfaceSelected` plus the inset top highlight, and a one point `textSecondary` edge under Increase Contrast. Disabled is not a state.

**Keyboard and accessibility.** Decorative and hidden from hit testing and assistive technology. The row that paints it owns the button trait, the selected trait and the focus.

**Usage.**

- Use `TranscriberListRow`, `TranscriberActionRow` or `TranscriberReorderableRow` rather than painting a plate by hand.
- Use `transcriberSelectionOutline` when a selected chip or control needs a structural outline instead of a fill.

Swift: `TranscriberSelectionPlate(isSelected:isHovering:radius:onRaisedSurface:)` in `design-system/molecules/list-row.swift`.

---

## Gallery

![Selection plate gallery](../../../assets/screenshots/components/dark/selection-plate.png)

## Source

- [`list-row.swift`](../../../native/sources/native-app/design-system/molecules/list-row.swift)
