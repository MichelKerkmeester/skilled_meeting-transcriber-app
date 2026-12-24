#### Sheet footer

The fixed footer bar at the bottom of a sheet, holding leading status and trailing actions on a raised surface. Tier 1, a single component with a content slot. Follows the app's action bar and dialog footer pattern in the design system.

**Anatomy.** Slots in drawing order: the `content` row, which may hold leading status text or an icon, a flexible spacer and trailing buttons, the `height` in unzoomed points and the `horizontal inset` as an already-scaled theme spacing token. The bar paints `backgroundRaised` and a one point `TranscriberDivider` in the `list` tone along its top edge. The bar scales the height with the window zoom through `rem` and uses the inset raw.

**Variants and sizes.** No enum axis. The caller passes the height in unzoomed points and the inset as a theme spacing token. The default inset is `spacing24`. An import sheet with status text is 60 points high with `spacing24`. The screen source picker, the new-meeting contact sheet, the cleanup prompts manager and the split confirmation are 60 points high with the same inset. The speaker assignment and backfill review sheets are 50 points high with `spacing16` or `spacing20`. Acknowledgements and the achievement card are 56 points high. The incident report and participants sheets pass a metric height. The bar otherwise fills the sheet's width.

**States.** Rest only. The bar itself is not a control and has no hover, focus or disabled state. The buttons it holds keep their own Skilled Transcriber button states.

**Keyboard and accessibility.** No widget pattern of its own. The bar is a plain container, and its buttons keep their native button roles, key equivalents and Tab order. VoiceOver reads the leading status as static text and each action by its label.

**Usage.**

- Use it as the fixed bottom bar of a sheet that holds a row of status text or actions.
- Use `TranscriberActionBar` for the top bar of a library page and `TranscriberListRow` for a list row inside the sheet body.
- Pass the height in unzoomed points and the horizontal inset as an already-scaled theme spacing token, so each sheet keeps its density at every zoom.

A button in a sheet takes `TranscriberSheetActionLabel(_:symbol:)` as its label: `captionMedium` text, 10 point sides, 28 points high and an optional leading glyph, inside a `.transcriber(...)` button style.

Swift: `TranscriberSheetFooter(height:horizontalPadding:content:)` and `TranscriberSheetActionLabel` in `design-system/molecules/sheet-footer.swift`.

---

## Gallery

![Sheet footer gallery](../../../assets/screenshots/components/dark/sheet-footer.png)

## Source

- [`sheet-footer.swift`](../../../native/sources/native-app/design-system/molecules/sheet-footer.swift)
