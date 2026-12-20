#### Sheet footer

The fixed footer bar at the bottom of a sheet, holding leading status and trailing actions on a raised surface. Tier 1, a single component with a content slot. Follows the app's action bar and dialog footer pattern in the design system.

**Anatomy.** Slots in drawing order: the `content` row, which may hold leading status text or an icon, a flexible spacer and trailing buttons, the `height` in unzoomed points, and the `horizontal inset` in unzoomed points. The bar paints `backgroundRaised` and a one point `MuesliDivider` in the `list` tone along its top edge. Its height and inset scale with the window zoom through `rem`.

**Variants and sizes.** No enum axis. Callers choose the height and inset in unzoomed points: 60 points with a 24 point inset for an import sheet with status text, and 50 points with a 16 or 20 point inset for a picker or review sheet. The bar otherwise fills the sheet's width.

**States.** Rest only. The bar itself is not a control and has no hover, focus or disabled state. The buttons it holds keep their own Muesli button states.

**Keyboard and accessibility.** No widget pattern of its own. The bar is a plain container, and its buttons keep their native button roles, key equivalents and Tab order. VoiceOver reads the leading status as static text and each action by its label.

**Usage.**

- Use it as the fixed bottom bar of a sheet that holds a row of status text or actions.
- Use `MuesliActionBar` for the top bar of a library page and `MuesliListRow` for a list row inside the sheet body.
- Pass the height and horizontal inset in unzoomed points so each sheet keeps its density at every zoom.

Swift: `MuesliSheetFooter(height:horizontalPadding:content:)` in `design-system/molecules/muesli-sheet-footer.swift`.

---

## Gallery

![Sheet footer gallery](../../../assets/screenshots/components/dark/sheet-footer.png)

## Source

- [`muesli-sheet-footer.swift`](../../../muesli-native/sources/muesli-native-app/design-system/molecules/muesli-sheet-footer.swift)
