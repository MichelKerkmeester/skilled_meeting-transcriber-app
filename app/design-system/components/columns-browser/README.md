#### Columns browser

The meetings browser's column view: one level per column, from the fixed first column of places down to the place being browsed. Tier 2, a behaviour model and a Root with named slots.

**Anatomy.** Slots in drawing order. The `place column` is always first and holds two `place row`s, All meetings and Unfiled, a hairline, then the `folders header` (Folders in 11 point `textTertiary` with a plus button that makes a folder) and the top-level folders as place rows. A place row is 36 points high: a 14 point stored icon in `textTertiary`, the name in 13 point `textPrimary`, the count in 12 point medium monospaced `textTertiary` and a `caretRight` chevron. Each later column is a `level column`: a folder's header with its own plus button, its subfolders as place rows, then its meetings as `meeting row`s under `section header`s. All meetings opens the `next event` card above its day groups: the full time range above the title, the labeled Capture mode trigger, the Join action and the explanation when joining will not transcribe. A 1 point `listHairline` separates the columns.

**Variants and sizes.** One axis, `view`, from `FolderBrowserViewMode`: `icons`, `list` and `columns`, of which this component draws `columns`. Column widths are role-aware: a sole places column takes `TranscriberBrowserMetrics.places` at 268 points, every ancestor column caps at `TranscriberBrowserMetrics.ancestor` at 220 points and the active level takes the remainder beside the 344 point preview or the 284 point compact preview through `FolderBrowserLogic.columnWidths(available:count:places:ancestor:)`. At 900 points the root is `[268, 632]` and two ancestors give `[220, 220, 460]`. A folder row is 38 points with its name over the Latest line, the newest meeting and its date. A meeting row in the last column is 44 points with its folder and match count on the secondary line, faces, time and length. In an earlier column it is the compact row with the title and the date only. The browser opens on this view while the width holds the places column and an ancestor column at the current zoom, and on List below that.

**States.** A place row takes the selection plate (`surfaceSelected`) when it is the place the next column shows, and `surfaceSelected` under the pointer. A meeting row takes the `TranscriberSelectionPlate` when selected and the hover plate under the pointer. A folder being renamed swaps its row for the inline text cell. A folder row that a meeting is dragged over accepts the drop. Columns never take a disabled state.

**Keyboard and accessibility.** Maps to the WAI-ARIA grid list. Up and Down walk the last column's order, Return or Command-Down opens a folder or a meeting, Command-Up goes to the enclosing place, typing selects by title, and Command-[ and Command-] step back and forward. Return commits an inline folder name and Escape reverts it. VoiceOver reads a folder row's spoken summary ("Workshops folder, 10 meetings, last meeting Today"), a place row's name and count, and a meeting row's title, folder, people, time and length, with the selected trait on the chosen row.

**Usage.**

- Use it for the Meetings page's column view.
- Use the List view's `FolderBrowserListRowView` rows for one level at a time in a narrow window.
- Use `TranscriberTileGrid` with `FolderTile` for folders in icon view.
- Never put meeting tiles in a column. Meetings are always meeting rows.

Swift: `TranscriberBrowserColumns(columns:width:content:)` with `FolderBrowserColumnRow` in `meetings-folder-browser.swift`, over the model `FolderBrowserLogic.columns(location:folders:summaries:meetings:query:sort:)` and `FolderBrowserLogic.columnWidths(available:count:places:ancestor:)`.

---

## Gallery

![Columns browser gallery](../../../assets/screenshots/components/dark/columns-browser.png)

## Source

- [`meetings-folder-browser.swift`](../../../native/sources/native-app/design-system/organisms/meetings-folder-browser.swift)
