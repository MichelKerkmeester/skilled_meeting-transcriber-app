#### Folder tile

The timeline tile of the folder browser icon view, at three tiers with rest, hover, selected and empty states. Tier 1, a single component. Follows Finder icon view and Untitled UI's file tiles.

**Anatomy.** Slots: plate, timeline axis and bars, date, length and month marks. The plate draws `backgroundRaised` with a subtle white hairline and a faint eight week axis whose bars show meeting lengths, the newest in the accent.

**Variants and sizes.** Axes are `tier` (`small`, `medium`, `large`, chosen from the unzoomed width) and `state` (`rest`, `hover`, `selected`). Medium adds the newest date and large adds the length and two month marks. Empty shows an unfilled dashed plate with no text on the tile at any tier, and the page's info line under the name reads `0 meetings` through `FolderBrowserLogic.tileInfoLabel(_:)`. Unfiled keeps the filled plate with a dashed edge.

**States.** Rest, hover, selected and empty. Hover lifts the plate to `backgroundHover` with `surfaceBorder`. Selected moves to `surfaceSelected` and the `borderStrong` edge. An empty tile keeps the dashed edge, `borderStrong` when selected. Unfiled is a pinned full row above the folder tiles, not a tile at the end of the grid.

**Keyboard and accessibility.** The enclosing grid owns the keyboard. The tile reads a spoken summary with the folder name, meeting count and latest meeting, and an empty folder reads "Empty folder" even though the tile has no visible label. The timeline is hidden from VoiceOver because the summary carries its facts.

**Usage.**

- Use it for folders in the folder browser icon view.
- Use `TranscriberCard` for a content card and `TranscriberListRow` for the meeting rows inside a folder.

Swift: `FolderTile(summary:width:state:)` in `meetings-folder-browser.swift`, with `FolderBrowserLogic.tileInfoLabel(_:)` for the `0 meetings` info line.

---

## Gallery

![Folder tile gallery](../../../assets/screenshots/components/dark/folder-tile.png)

## Source

- [`meetings-folder-browser.swift`](../../../native/sources/native-app/design-system/organisms/meetings-folder-browser.swift)
