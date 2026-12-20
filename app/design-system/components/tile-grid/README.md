#### Tile grid

A two-dimensional grid of tiles with media, label and meta slots and arrow key navigation. Tier 1, a single component. Follows the WAI-ARIA grid pattern and Finder icon view.

**Anatomy.** Slots: media, label and meta per tile. `MuesliTileGridCell` draws one tile and `MuesliTileGridLayout` computes the row and column placement for the width.

**Variants and sizes.** One axis, `state`, with `rest`, `hover` and `selected`. The grid computes columns from the available width and tile size.

**States.** Rest, hover, selected, focused and disabled. Hover lifts the tile to the hover surface, selected paints the selected plate and focus draws the shared ring.

**Keyboard and accessibility.** Grid semantics with two-dimensional arrows, Home and End, Space to select, Return to open, Command-A and type-to-select. VoiceOver reads a tile's label, count and meta summary as one element.

**Usage.**

- Use it for the folder browser tile view and any grid of media items.
- Use `MuesliListRow` for one-dimensional keyboard lists.

Swift: `MuesliTileGrid(...)` and `MuesliTileGridCell` in `muesli-tile-grid.swift`.

---

## Gallery

![Tile grid gallery](../../../assets/screenshots/components/dark/tile-grid.png)

## Source

- [`muesli-tile-grid.swift`](../../../muesli-native/sources/muesli-native-app/design-system/organisms/muesli-tile-grid.swift)
