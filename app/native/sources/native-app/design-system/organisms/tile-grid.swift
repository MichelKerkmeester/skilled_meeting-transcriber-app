// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Tile Grid
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// A grid of selectable tiles, as Finder's icon view draws one: media over a label and one line
// of metadata per item, hover and selected states, single click to select, double click or
// Return to open, and a pure layout that the arrow keys and type-to-select walk in two
// dimensions.
// MARK: - 1. IMPORTS
import SwiftUI

// MARK: - 2. GRID LAYOUT
enum TranscriberTileGridDirection: Equatable, Sendable {
    case left, right, up, down
}

/// How the arrow keys and type-to-select walk a grid of tiles.
enum TranscriberTileGridLayout {
    /// The tile one arrow move lands on in a grid of `columns`. Left and right step one tile and
    /// stay inside their row; up and down keep the column and clamp at the first and last row.
    /// With nothing selected, left and up go to the last tile and right and down to the first.
    static func moved(_ index: Int?, count: Int, columns: Int, direction: TranscriberTileGridDirection) -> Int? {
        guard count > 0 else { return nil }
        let step = max(columns, 1)
        guard let index, (0..<count).contains(index) else {
            return direction == .left || direction == .up ? count - 1 : 0
        }
        switch direction {
        case .left:
            return index % step == 0 ? index : index - 1
        case .right:
            return index % step == step - 1 || index == count - 1 ? index : index + 1
        case .up:
            return index - step >= 0 ? index - step : index
        case .down:
            return index + step < count ? index + step : index
        }
    }

    /// The same move in a grid of two sections, where the second section starts a new row at
    /// `sectionStart` as Finder starts its files below its folders. Left and Right stay inside
    /// their section's row. Up and Down cross between the sections and keep the column, landing
    /// on the nearest tile when the row on the other side is shorter.
    static func moved(_ index: Int?, count: Int, columns: Int, sectionStart: Int,
                      direction: TranscriberTileGridDirection) -> Int? {
        guard sectionStart > 0, sectionStart < count else {
            return moved(index, count: count, columns: columns, direction: direction)
        }
        let step = max(columns, 1)
        guard let index, (0..<count).contains(index) else {
            return moved(nil, count: count, columns: step, direction: direction)
        }
        let firstLastRow = (sectionStart - 1) / step * step
        if index < sectionStart {
            if direction == .down, index >= firstLastRow {
                return min(sectionStart + index % step, min(count, sectionStart + step) - 1)
            }
            return moved(index, count: sectionStart, columns: step, direction: direction)
        }
        let local = index - sectionStart
        if direction == .up, local < step {
            return min(firstLastRow + local, sectionStart - 1)
        }
        return moved(local, count: count - sectionStart, columns: step, direction: direction)
            .map { sectionStart + $0 }
    }

    /// Type-to-select: the next item whose title starts with the typed prefix, searching on from
    /// the current one and wrapping round. Nil when nothing matches.
    static func typeSelectIndex(titles: [String], prefix: String, from current: Int?) -> Int? {
        guard !prefix.isEmpty, !titles.isEmpty else { return nil }
        let start = current ?? -1
        for offset in 1...titles.count {
            let index = (start + offset) % titles.count
            if titles[index].range(of: prefix, options: [.caseInsensitive, .diacriticInsensitive, .anchored]) != nil {
                return index
            }
        }
        return nil
    }
}

// MARK: - 3. TILE PLATE
/// The plate every tile's media draws on, so a folder tile and a meeting page lift and select
/// the same way: `backgroundRaised` with a faint white hairline at rest, `backgroundHover` with
/// the `surfaceBorder` edge under the pointer, `surfaceSelected` with the `borderStrong` edge
/// when chosen.
extension TranscriberTileState {
    var plateFill: Color {
        switch self {
        case .rest: return TranscriberTheme.backgroundRaised
        case .hover: return TranscriberTheme.backgroundHover
        case .selected: return TranscriberTheme.surfaceSelected
        }
    }

    var plateEdge: Color {
        switch self {
        case .rest: return TranscriberTheme.textPrimary.opacity(TranscriberTheme.opacitySubtle)
        case .hover: return TranscriberTheme.surfaceBorder
        case .selected: return TranscriberTheme.borderStrong
        }
    }
}

// MARK: - 4. GRID CELL
/// One tile of the grid: the media slot, the label slot and the meta slot stacked, with hover
/// and selected state passed to all three so the media plate, the name pill and the info line
/// change together. A click selects, a double click opens.
struct TranscriberTileGridCell<Media: View, Label: View, Meta: View>: View {
    let isSelected: Bool
    let accessibilityLabel: String
    let onSelect: () -> Void
    let onOpen: () -> Void
    let media: (TranscriberTileState) -> Media
    let label: (TranscriberTileState) -> Label
    let meta: (TranscriberTileState) -> Meta
    @State private var isHovered = false

    init(isSelected: Bool, accessibilityLabel: String, onSelect: @escaping () -> Void, onOpen: @escaping () -> Void,
         @ViewBuilder media: @escaping (TranscriberTileState) -> Media,
         @ViewBuilder label: @escaping (TranscriberTileState) -> Label,
         @ViewBuilder meta: @escaping (TranscriberTileState) -> Meta) {
        self.isSelected = isSelected
        self.accessibilityLabel = accessibilityLabel
        self.onSelect = onSelect
        self.onOpen = onOpen
        self.media = media
        self.label = label
        self.meta = meta
    }

    private var state: TranscriberTileState {
        isSelected ? .selected : (isHovered ? .hover : .rest)
    }

    var body: some View {
        VStack(spacing: TranscriberTheme.spacing6) {
            media(state)
            label(state)
            meta(state)
        }
        .frame(maxWidth: .infinity, alignment: .top)
        .contentShape(Rectangle())
        .onTapGesture(count: 2, perform: onOpen)
        .simultaneousGesture(TapGesture().onEnded { onSelect() })
        .onHover { isHovered = $0 }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
        .accessibilityAction(.default, onOpen)
    }
}

// MARK: - 5. TILE GRID
/// The Root of the tile grid: a fixed column count of cells at one cell width. The owner passes
/// the media, label and meta of each item and what open does. The selection binding is the one
/// source of the chosen tile, written by a click here and by the page's arrow keys alike, as
/// React Aria's GridList keeps `selectedKeys` with `onSelectionChange`. Each cell carries its
/// item's id, so a page can scroll the chosen tile into view.
struct TranscriberTileGrid<Item: Identifiable, Media: View, Label: View, Meta: View>: View {
    let items: [Item]
    @Binding var selection: Item.ID?
    let columns: Int
    /// The cell width in base points at 100 percent zoom; the grid scales it with `rem`.
    let itemWidth: CGFloat
    var spacing: CGFloat = TranscriberTheme.spacing12
    var rowSpacing: CGFloat = TranscriberTheme.spacing16
    let accessibilityLabel: (Item) -> String
    let media: (Item, TranscriberTileState) -> Media
    let label: (Item, TranscriberTileState) -> Label
    let meta: (Item, TranscriberTileState) -> Meta
    let onOpen: (Item) -> Void

    init(items: [Item], selection: Binding<Item.ID?>, columns: Int, itemWidth: CGFloat,
         spacing: CGFloat = TranscriberTheme.spacing12, rowSpacing: CGFloat = TranscriberTheme.spacing16,
         accessibilityLabel: @escaping (Item) -> String,
         @ViewBuilder media: @escaping (Item, TranscriberTileState) -> Media,
         @ViewBuilder label: @escaping (Item, TranscriberTileState) -> Label,
         @ViewBuilder meta: @escaping (Item, TranscriberTileState) -> Meta,
         onOpen: @escaping (Item) -> Void) {
        self.items = items
        self._selection = selection
        self.columns = columns
        self.itemWidth = itemWidth
        self.spacing = spacing
        self.rowSpacing = rowSpacing
        self.accessibilityLabel = accessibilityLabel
        self.media = media
        self.label = label
        self.meta = meta
        self.onOpen = onOpen
    }

    var body: some View {
        LazyVGrid(
            columns: Array(repeating: GridItem(.fixed(rem(itemWidth)), spacing: spacing, alignment: .top),
                           count: max(columns, 1)),
            alignment: .leading,
            spacing: rowSpacing
        ) {
            ForEach(items) { item in
                TranscriberTileGridCell(
                    isSelected: item.id == selection,
                    accessibilityLabel: accessibilityLabel(item),
                    onSelect: { selection = item.id },
                    onOpen: { onOpen(item) },
                    media: { media(item, $0) },
                    label: { label(item, $0) },
                    meta: { meta(item, $0) }
                )
                .id(item.id)
            }
        }
    }
}
