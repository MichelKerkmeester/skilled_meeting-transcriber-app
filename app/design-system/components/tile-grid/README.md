#### Tile grid

A two-dimensional grid of tiles with media, label and meta slots and arrow key navigation. Tier 2, a behaviour model and a Root with named slots. Follows Finder icon view and the app's single-selection button pattern.

**Anatomy.** Slots: media, label and meta per tile. `TranscriberTileGridCell` draws one tile and `TranscriberTileGridLayout` computes the arrow-key move and the type-select index in a grid of columns.

**Variants and sizes.** One axis, `state`, with `rest`, `hover` and `selected`. The owner computes the columns, the cell width and the inset from the available width and tile size in `FolderBrowserLogic.gridFit(width:iconSize:)` and passes them in. The nominal `FolderIconSize.cellWidth` is the tile width plus 2 times the 13 point `cellSideRoom`, 26 points in total. `FolderBrowserLogic.gridFit` can shrink that side room and returns the actual `cellWidth` as tile plus twice its computed side. The Meetings page insets the grid by the `FolderGridFit.inset` that computation returns, so the first tile and not its cell starts on the 16 point text line of `TranscriberPageGrid.listTextInset`.

**States.** Tiles have rest, hover and selected states and single selection.

**Keyboard and accessibility.** Cells expose the button trait and the selected trait when chosen. Their accessibility default action opens the item. `MeetingsView` supplies two-dimensional arrows, Return and type-to-select. `FolderBrowserLogic` and `TranscriberTileGridLayout` compute the moves and type-select index.

**Usage.**

- Use it for the folder browser tile view and any grid of media items.
- Use `TranscriberListRow` for one-dimensional keyboard lists.

Swift: `TranscriberTileGrid(...)` and `TranscriberTileGridCell` in `tile-grid.swift`.

---

## Gallery

![Tile grid gallery](../../../assets/screenshots/components/dark/tile-grid.png)

## Source

- [`tile-grid.swift`](../../../native/sources/native-app/design-system/organisms/tile-grid.swift)
