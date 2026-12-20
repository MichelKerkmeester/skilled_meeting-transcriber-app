#### Folder tile

The timeline tile of the folder browser icon view, at three tiers with rest, hover, selected and empty states. Tier 1, a single component. Follows Finder icon view and Untitled UI's file tiles.

**Anatomy.** Slots: plate, timeline axis and bars, date, length, month marks and empty label. The plate draws `backgroundRaised` with a subtle white hairline and a faint eight week axis whose bars show meeting lengths, the newest in the accent.

**Variants and sizes.** Axes are `tier` (`small`, `medium`, `large`, chosen from the unzoomed width) and `state` (`rest`, `hover`, `selected`). Medium adds the newest date and large adds the length and two month marks. Empty shows an unfilled dashed plate and Unfiled keeps the filled plate with a dashed edge.

**States.** Rest, hover, selected and empty. Hover lifts the plate to `backgroundHover` with `surfaceBorder`. Selected moves to `surfaceSelected` and the `borderStrong` edge. Unfiled ends the grid.

**Keyboard and accessibility.** The enclosing grid owns the keyboard. The tile reads a spoken summary with the folder name, meeting count and latest meeting. The timeline is hidden from VoiceOver because the summary carries its facts.

**Usage.**

- Use it for folders in the folder browser icon view.
- Use `MuesliCard` for a content card and `MeetingThumbnail` for meetings inside a folder.

Swift: `FolderTile(summary:width:state:)` in `meetings-folder-browser.swift`.

---

## Gallery

![Folder tile gallery](../../../assets/screenshots/components/dark/folder-tile.png)

## Source

- [`meetings-folder-browser.swift`](../../../muesli-native/sources/muesli-native-app/design-system/organisms/meetings-folder-browser.swift)
