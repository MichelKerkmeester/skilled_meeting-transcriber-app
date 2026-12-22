# Decision, round four: minimal dark folder tiles

The operator reviewed round three and wrote: "Lets go for more minimal dark folders that dont literally need to look like folders". Asked which round-three style came closest, they answered: "nah sorry give more design proposals". So none of round three's A, B or C stands, and this round proposes six new tiles.

Open `mockups/index.html` for the overview, `mockups/comparison/comparison.png` for all six side by side at the default size, or a tile's own `index.html` for its two screens. Every screen is a PNG beside its HTML. The research with every link is `research/round-4.md`. All titles, folders and people are placeholders.

## 1. What stays

Round two's layout stays whole: the toolbar view switch, the sort button, the location row, the folded Today line, the foot path bar with the icon size slider, the preview pane with the folder summary, the column view, the sidebar click and the keys. Round three's three size tiers stay too: small under 64 points, medium 64 to 119, large 120 and up, drawn at 48, 96 and 144, so no word drops below 11 points. The sidebar keeps its folder glyph, which packet 095 owns.

## 2. What every tile shares

- **A flat dark plate, no folder silhouette.** The plate is `backgroundRaised` with a white hairline at `opacitySubtle`, the same build as `transcriberCard`. Its width-to-height ratio is 1 to 0.78.
- **Radius by tier.** `cornerSmall` 6 at small, `cornerMedium` 8 at medium, `cornerLarge` 16 at large.
- **Hover** lifts the plate to `backgroundHover` and the edge to `surfaceBorder`. **Selected** puts it on `surfaceSelected` with the `borderStrong` edge, and the name gets round three's pill. Each specimen sheet shows rest, hover, selected and selected large.
- **Empty** is an unfilled plate with a dashed edge and the word "Empty" from medium up. **Unfiled** keeps the filled plate with a dashed edge and stays last.
- **List and column rows** get an 18 point mini plate carrying the tile's own mark, plus round three's Latest column. The selected row sits on `surfaceSelected`.
- **No hue, no shadow, no gradient.** Marks are white at the opacity set or Mist. Only tile E may show a hue, as a category tag.

## 3. The six tiles

### A. Outline and count (`mockups/a-outline/`)

The count sits large and light in the bottom left, a recency dot in the top right: filled Mist for a meeting in the last seven days, a ring for older. The info line under the name shows the last date instead of the count, so nothing is said twice. Large adds "2d ago".

- For: the calmest and most legible, and it scales to any number of folders.
- Against: the count is the only preview. Two folders of 12 meetings look the same.

### B. Timeline (`mockups/b-timeline/`)

The lower half of the plate is a faint eight-week timeline: one thin bar per meeting at its date, its height the meeting's length, the newest bar in Mist. Medium adds the newest date in the top left. Large adds the newest length and the month marks.

- For: every folder looks different, and the difference means something: how busy it is, how long its meetings run and how recent the last one was. It needs no text at small and never truncates.
- Against: Dailies, with about forty meetings in eight weeks, reads as a dense comb. Very old folders show an empty axis.

### C. Hairline rows (`mockups/c-rows/`)

The newest three meetings as hairline rows. Small: a bar per row. Medium: each row's date and a length bar. Large: the three titles.

- For: the most literal preview. The rows match the list view's rhythm.
- Against: at medium it is three dates, which is the preview pane's job. It is the busiest tile on a full grid, and titles only fit at large.

### D. Monogram (`mockups/d-monogram/`)

The folder's initials, large and light, with seven dots under them that fill for the meetings of the last two weeks. Large adds the newest title.

- For: the strongest identity. A grid of initials scans fast by name.
- Against: the initials repeat the name printed under the tile. Folders whose names start alike get the same initials. The dots are a thin preview.

### E. Dot and age (`mockups/e-dot/`)

The quietest tile: a dot in the top left and the age of the newest meeting in the bottom left ("2d ago", "1w ago"). The dot is Mist and takes a colour only when the operator tags the folder. A meeting today draws a ring around it. Large adds the newest title.

- For: the most minimal of the six. Tags give the operator a way to group folders by colour, as Linear and Arc do.
- Against: the default plate is almost empty, so without tags every folder looks alike. The colour ledger reserves blue, green, amber and coral for status, so tag hues would need a new rationed set (Q2).

### F. Two layers (`mockups/f-layers/`)

One flat card with up to two cards behind it in two tones of the surface ladder: none for one meeting, one for a few, two for ten or more. The front card shows the newest date and length at medium, and the newest title at large.

- For: it still reads as "a container with things in it" without drawing a folder.
- Against: it is round three's stack made flat, which the operator has seen. The back cards add a third surface tone that the palette does not have yet.

## 4. Recommendation

Build B, the timeline.

The reasons:

1. It is the only tile whose preview is about meetings themselves: when they happened and how long they ran. Every other tile previews a number, a date or a name, which the info line and the preview pane already carry.
2. It keeps a real preview at all three sizes without a single truncated word. At small it is a pattern, at medium a pattern plus the newest date, at large the newest date, its length and the months.
3. Every folder looks different, so the grid scans. A's counts, E's dots and D's letters make a grid of near-identical plates.
4. It is minimal in the way the operator asked: one flat plate, one hairline, thin bars in white at 0.40, one Mist bar. No silhouette, no paper, no extra palette value.

Two things carry over from the others:

- From A: the recency reading. The newest bar is Mist, so "how recent" reads at small without the date.
- From E: an optional tag dot in the top right, if the operator answers Q2 with yes. Off by default.

Runner-up: A, for an operator who prefers the calmest grid over the richest preview.

## 5. How each would be built

All six are one SwiftUI view, `FolderTile(summary:width:state:)`, in the planned `meetings-folder-browser.swift`, with the tier picked from the unzoomed width as round three planned. The plate is a `RoundedRectangle` with `TranscriberTheme.cornerSmall`, `cornerMedium` or `cornerLarge`, filled with `backgroundRaised`, `backgroundHover` or `surfaceSelected` and stroked with `Color.white.opacity(opacitySubtle)`, `surfaceBorder` or `borderStrong`. Text uses `TranscriberTheme.metadata()` in `textSecondary` or `textTertiary`. Every length goes through `rem`. The planned `FolderSummary` in `meetings-list-layout.swift` feeds it.

| Tile | What the view draws | Extra tokens or data |
| --- | --- | --- |
| A | Count `Text` in `title1` weight 400 (`largeTitle` at large), a `Circle` filled `accent` or stroked `textTertiary` | `FolderSummary.newestDate`, the count |
| B | A `Canvas` with one capsule per meeting, white at `opacityMedium`, the newest in `accent`, over a `opacitySubtle` axis | `FolderSummary.recentMeetings`: date and length of each meeting in the last 56 days, rolled up from subfolders. Replaces round three's "lengths of the newest twelve" |
| C | Three rows in a `VStack` with `listHairline` dividers, capsules or `Text` per tier | The newest three, already planned |
| D | Initials `Text` in `title1` weight 500, a row of seven `Circle`s | The meetings of the last 14 days. Initials derived from the name |
| E | One `Circle` in `accent` or the tag colour, an age `Text` | A per-folder tag, a new stored field, and a ledger change for tag hues |
| F | Two back `RoundedRectangle`s offset by `spacing4`, the front plate | A third surface tone between `backgroundRaised` and `surfacePrimary`, a new palette value and a `mapping.md` line |

B, A, C and D add no palette value. Round three's two paper greys are no longer needed, so the palette and `mapping.md` change that round three planned drops out.

## 6. Open questions for the operator

| # | Question | Default if not answered |
| --- | --- | --- |
| Q1 | Timeline window: eight weeks as mocked, or four? | Eight weeks. Four leaves quiet folders blank |
| Q2 | Allow a colour tag per folder? Blue, green, amber and coral mean status in the colour ledger, so tags would need their own rationed hues | No tags in the first build |
| Q3 | Keep the newest date on the medium tile, or bars only? | Keep it. It is the one fact a folder grid is scanned for |
| Q4 | Round two's and three's questions: view keys, per-folder view memory, default icon size | Their defaults |
