#### Tile grid

A two-dimensional grid of tiles with media, label and meta slots and arrow key navigation. Tier 2, a behaviour model and a Root with named slots. Follows the WAI-ARIA grid pattern and Finder icon view.

**Anatomy.** Slots: media, label and meta per tile. `TranscriberTileGridCell` draws one tile and `TranscriberTileGridLayout` computes the arrow-key move and the type-select index in a grid of columns.

**Variants and sizes.** One axis, `state`, with `rest`, `hover` and `selected`. The owner computes the columns, the cell width and the inset from the available width and tile size in `FolderBrowserLogic.gridFit(width:iconSize:)` and passes them in. A cell is 26 points wider than its tile, for the name under it. The Meetings page insets the grid by the `FolderGridFit.inset` that computation returns, so the first tile and not its cell starts on the 16 point text line of `TranscriberPageGrid.listTextInset`.

**States.** Rest, hover, selected, focused and disabled. Hover lifts the tile to the hover surface, selected paints the selected plate and focus draws the shared ring.

**Keyboard and accessibility.** Grid semantics with two-dimensional arrows, Home and End, Space to select, Return to open, Command-A and type-to-select. VoiceOver reads a tile's label, count and meta summary as one element.

**Usage.**

- Use it for the folder browser tile view and any grid of media items.
- Use `TranscriberListRow` for one-dimensional keyboard lists.

Swift: `TranscriberTileGrid(...)` and `TranscriberTileGridCell` in `tile-grid.swift`.

---

## Gallery

![Tile grid gallery](../../../assets/screenshots/components/dark/tile-grid.png)

## Source

- [`tile-grid.swift`](../../../native/sources/native-app/design-system/organisms/tile-grid.swift)
