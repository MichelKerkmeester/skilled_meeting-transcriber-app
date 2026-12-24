// ───────────────────────────────────────────────────────────────
// MODULE: Markdown Layout
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

/// Layout pieces every Markdown renderer shares, so a table, a code block and a quote read the
/// same in a chat answer and in a host's own notes view.
public enum TranscriberMarkdownLayout {
    /// Lists and quotes step in for this many levels at most. A deeper level keeps its place in
    /// the parsed document but draws at this indent, so a narrow column keeps room for text.
    public static let maxIndentDepth = 4

    /// The located blocks and list layout of the last few answers drawn, newest first, so a view
    /// update that leaves an answer as it was does not parse it again. A streamed answer still
    /// parses once per new piece of text, since each piece makes a new document.
    @MainActor private static var recent: [(markdown: String, blocks: [TranscriberMarkdownLocatedBlock], lists: TranscriberMarkdownListLayout)] = []
    private static let recentLimit = 8

    /// The blocks of `markdown`, from the few documents kept or parsed now.
    @MainActor public static func cachedBlocks(_ markdown: String) -> [TranscriberMarkdownLocatedBlock] {
        cachedDocument(markdown).blocks
    }

    /// The blocks of `markdown` and their list layout, from the few documents kept or worked out now.
    @MainActor public static func cachedDocument(_ markdown: String) -> (blocks: [TranscriberMarkdownLocatedBlock], lists: TranscriberMarkdownListLayout) {
        if let hit = recent.firstIndex(where: { $0.markdown == markdown }) {
            let entry = recent.remove(at: hit)
            recent.insert(entry, at: 0)
            return (entry.blocks, entry.lists)
        }
        let blocks = TranscriberMarkdownBlock.parseLocated(markdown)
        let lists = TranscriberMarkdownListLayout(blocks)
        recent.insert((markdown, blocks, lists), at: 0)
        if recent.count > recentLimit { recent.removeLast() }
        return (blocks, lists)
    }
}

/// What a renderer needs beyond the blocks to keep a loose list item in one piece and the numbers
/// of a list in one column, worked out in one walk over the blocks.
public struct TranscriberMarkdownListLayout: Equatable, Sendable {
    /// Blank lines inside a loose item: a run of blank lines between an item, or a block an item
    /// holds, and a block an item holds, such as the item's second paragraph. A renderer draws
    /// them as nothing at all, so the paragraph sits as close to its own item as two items sit.
    public var itemBlanks: Set<Int>
    /// Blocks an item holds that the next item at that depth or above follows straight after,
    /// with no blank line between. A renderer gives them a blank line's room below, so the loose
    /// item ends before the next one starts instead of the paragraph reading as the next item's.
    public var heldEnds: Set<Int>
    /// For each numbered item, and each block a numbered item holds, the widest number of that
    /// list. Every number of a list sits in a column that wide, so the text of item 10 starts
    /// where the text of item 9 does, and a block the item holds starts there too.
    public var numberColumns: [Int: String]

    public init(itemBlanks: Set<Int> = [], heldEnds: Set<Int> = [], numberColumns: [Int: String] = [:]) {
        self.itemBlanks = itemBlanks
        self.heldEnds = heldEnds
        self.numberColumns = numberColumns
    }

    public init(_ blocks: [TranscriberMarkdownLocatedBlock]) {
        var itemBlanks = Set<Int>()
        var heldEnds = Set<Int>()
        // The list each item belongs to, by depth: a list keeps going while items of one kind
        // follow at its depth, and ends at a block outside every list.
        var open: [(group: Int, ordered: Bool)] = []
        var groupOf: [Int: Int] = [:]
        var holderGroup: [Int: Int] = [:]
        var widest: [Int: String] = [:]
        var groups = 0
        var index = 0
        while index < blocks.count {
            let located = blocks[index]
            if located.block == .blank {
                var end = index
                while end < blocks.count, blocks[end].block == .blank { end += 1 }
                if index > 0, end < blocks.count, blocks[end].listDepth != nil,
                   blocks[index - 1].listDepth != nil || Self.isItem(blocks[index - 1].block) {
                    itemBlanks.formUnion(index..<end)
                }
                index = end
                continue
            }
            if case .listItem(let item) = located.block {
                // An item inside a quote that an item holds belongs to the quote's own list, so it
                // leaves the outer list's columns alone.
                if located.listDepth == nil || located.quoteDepth == 0 {
                    let ordered = item.marker.isNumbered
                    if open.count > item.depth + 1 { open.removeLast(open.count - item.depth - 1) }
                    if open.count == item.depth + 1, open[item.depth].ordered != ordered { open.removeLast() }
                    if open.count < item.depth + 1 {
                        while open.count < item.depth { open.append((-1, false)) }
                        open.append((groups, ordered))
                        groups += 1
                    }
                    let group = open[item.depth].group
                    groupOf[index] = group
                    if case .ordered(let number) = item.marker, number.count > (widest[group]?.count ?? 0) {
                        widest[group] = number
                    }
                }
            } else if let depth = located.listDepth {
                if open.count > depth + 1 { open.removeLast(open.count - depth - 1) }
                if open.indices.contains(depth), open[depth].ordered { holderGroup[index] = open[depth].group }
                if index + 1 < blocks.count, case .listItem(let next) = blocks[index + 1].block, next.depth <= depth,
                   blocks[index + 1].listDepth == nil {
                    heldEnds.insert(index)
                }
            } else {
                open.removeAll()
            }
            index += 1
        }
        var numberColumns: [Int: String] = [:]
        for (block, group) in groupOf { if let number = widest[group] { numberColumns[block] = number } }
        for (block, group) in holderGroup { if let number = widest[group] { numberColumns[block] = number } }
        self.init(itemBlanks: itemBlanks, heldEnds: heldEnds, numberColumns: numberColumns)
    }

    private static func isItem(_ block: TranscriberMarkdownBlock) -> Bool {
        if case .listItem = block { return true }
        return false
    }

    /// The block indices a renderer draws, in order: every block but the blank lines inside a
    /// loose item.
    public func drawnIndices(count: Int) -> [Int] {
        itemBlanks.isEmpty ? Array(0..<count) : (0..<count).filter { !itemBlanks.contains($0) }
    }
}

extension TranscriberMarkdownListItem.Marker {
    /// Whether the item is numbered.
    public var isNumbered: Bool {
        if case .ordered = self { return true }
        return false
    }
}

/// A number in the number column of its list: a hidden copy of the list's widest number sets the
/// column's width, and the number sits at its trailing edge, so every number of the list ends in
/// one place and every item's text starts in one place. Digits take one width each.
public struct TranscriberMarkdownNumberMark: View {
    private let number: String
    private let widest: String?
    private let minWidth: CGFloat

    public init(_ number: String, widest: String?, minWidth: CGFloat) {
        self.number = number
        self.widest = widest
        self.minWidth = minWidth
    }

    /// Whether a list's numbers stay in the mark column that bullets and tasks share: a list of
    /// one digit does, even where its glyphs are a point wider, so every item's text starts in
    /// one line. A list that reaches two digits widens the column for all its numbers.
    public static func keepsMarkColumn(widest: String) -> Bool { widest.count <= 2 }

    public var body: some View {
        ZStack(alignment: .trailing) {
            if let widest, widest != number {
                Text(verbatim: widest).hidden().accessibilityHidden(true)
            }
            Text(verbatim: number)
        }
        .monospacedDigit()
        .fixedSize()
        // The column's own width lets a number that is a point too wide reach out to the left
        // instead of pushing the text.
        .frame(width: Self.keepsMarkColumn(widest: widest ?? number) ? minWidth : nil, alignment: .trailing)
        .frame(minWidth: minWidth, alignment: .trailing)
    }
}

/// Starts a block a numbered item holds at that item's text column: the block steps in by
/// `leading`, then by a hidden number column as wide as `TranscriberMarkdownNumberMark` draws for the
/// same list, then by `spacing`, so the block lines up with the item's text however wide the
/// numbers grow. The hidden column takes no height, so a rule keeps its own.
public struct TranscriberMarkdownNumberIndent: ViewModifier {
    private let widest: String
    private let font: Font?
    private let leading: CGFloat
    private let minWidth: CGFloat
    private let spacing: CGFloat

    public init(widest: String, font: Font?, leading: CGFloat, minWidth: CGFloat, spacing: CGFloat) {
        self.widest = widest
        self.font = font
        self.leading = leading
        self.minWidth = minWidth
        self.spacing = spacing
    }

    public func body(content: Content) -> some View {
        HStack(alignment: .top, spacing: spacing) {
            TranscriberMarkdownNumberMark(widest, widest: nil, minWidth: minWidth)
                .font(font)
                .frame(height: 0)
                .hidden()
                .accessibilityHidden(true)
            content
        }
        .padding(.leading, leading)
    }
}

/// The mark of a bullet item: a filled dot, and a ring one level in, alternating with depth,
/// so a nested list reads apart from its parent in every renderer.
public struct TranscriberMarkdownBulletMark<Style: ShapeStyle>: View {
    private let depth: Int
    private let style: Style
    private let dotSize: CGFloat
    private let ringSize: CGFloat

    public init(depth: Int, style: Style, dotSize: CGFloat, ringSize: CGFloat) {
        self.depth = depth
        self.style = style
        self.dotSize = dotSize
        self.ringSize = ringSize
    }

    public var body: some View {
        if depth % 2 == 0 {
            Circle().fill(style).frame(width: dotSize, height: dotSize)
        } else {
            Circle().strokeBorder(style, lineWidth: 1).frame(width: ringSize, height: ringSize)
        }
    }
}

/// A code block or a table on a raised surface with one hairline edge. Content that fits the
/// width offered draws as it is. Wider content scrolls sideways inside the box with no scroll
/// bar, so the box keeps the same padding with any scroller setting, and a fade at the trailing
/// edge shows that more is there. The surface and the edge sit outside the scroll view, so the
/// rounded edge stays whole while the content moves.
public struct TranscriberMarkdownBox<Content: View>: View {
    private let surface: Color
    private let edge: Color
    private let edgeWidth: CGFloat
    private let cornerRadius: CGFloat
    private let fadeWidth: CGFloat
    private let fillsWidth: Bool
    private let content: () -> Content

    /// - Parameters:
    ///   - fillsWidth: Whether a box that fits spans the full width, as a code block does, or
    ///     hugs its content, as a table does.
    ///   - content: The box content, drawn once as it fits and once inside the scroller. A
    ///     table asked for its width with no offer reports its narrowest layout, so the copy that
    ///     scrolls overflows the pane as little as it can.
    public init(surface: Color, edge: Color, edgeWidth: CGFloat = 1, cornerRadius: CGFloat, fadeWidth: CGFloat = 24,
                fillsWidth: Bool, @ViewBuilder content: @escaping () -> Content) {
        self.surface = surface
        self.edge = edge
        self.edgeWidth = edgeWidth
        self.cornerRadius = cornerRadius
        self.fadeWidth = fadeWidth
        self.fillsWidth = fillsWidth
        self.content = content
    }

    public var body: some View {
        ViewThatFits(in: .horizontal) {
            framed(content().frame(maxWidth: fillsWidth ? .infinity : nil, alignment: .leading))
            framed(scrolling)
        }
    }

    /// The content in a sideways scroll view. Room as wide as the fade follows the content, so
    /// scrolled to its end the last column sits clear of the fade.
    private var scrolling: some View {
        ScrollView(.horizontal) {
            content().padding(.trailing, fadeWidth)
        }
        .scrollIndicators(.never)
        .overlay(alignment: .trailing) {
            LinearGradient(colors: [surface.opacity(0), surface], startPoint: .leading, endPoint: .trailing)
                .frame(width: fadeWidth)
                .allowsHitTesting(false)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func framed(_ inner: some View) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius)
        return inner
            .background(surface, in: shape)
            .clipShape(shape)
            .overlay(shape.strokeBorder(edge, lineWidth: edgeWidth).allowsHitTesting(false))
    }
}

/// Lays a table's cells out in columns. The subviews are the cells, row after row with the
/// header cells first and `columns` cells to a row, and then one word probe per column: the
/// column's words, one to a line and hidden, in the cell's font and padding
/// (`TranscriberMarkdownTable.probeWords`), so the probe is as wide as the widest word as drawn.
///
/// A column takes its widest cell's width up to `maxColumnWidth`. When the columns are wider
/// together than the width offered, each keeps its widest word and, where the width holds it,
/// its whole header. The one column of long text narrows first, and when more have to narrow
/// each gives up room in proportion to how far it can, never below `minColumnWidth` or the
/// column's widest word, so a long cell wraps inside the pane instead of being cut at its edge,
/// and no word breaks in two (`columnWidths(natural:...)`).
///
/// The widths each cell and probe ask for are measured once per set of subviews and kept in the
/// layout's cache, and the row heights are kept for the last column widths, so the passes that
/// size and then place the table, and the two copies `TranscriberMarkdownBox` offers, measure no cell twice
/// for the same widths.
/// Asked for its size with no width offered, as `ViewThatFits` and a sideways scroll view ask,
/// the table reports every column at its floor: the box picks the copy that wraps whenever the
/// floors fit, and when they do not, the copy that scrolls is as narrow as the words allow.
/// A host that scrolls a wide table sideways passes `prefersNaturalWidth`, and the copy asked
/// with no width offered reports every column at its natural width instead, so the scroller
/// reveals each column at its readable width rather than one word to a line.
///
/// Each cell is placed at its column's width and its row's height, so a cell that fills what
/// it is given can draw its row's divider along its top edge.
public struct TranscriberMarkdownTableLayout: Layout {
    public var columns: Int
    public var maxColumnWidth: CGFloat
    public var minColumnWidth: CGFloat
    /// True for a host that scrolls the table sideways: asked with no width offered, the table
    /// reports its natural column widths instead of its floors.
    public var prefersNaturalWidth: Bool
    /// The least the column of long text keeps while a short column still has room above its
    /// widest word. Zero keeps the plain sharing.
    public var longColumnFloor: CGFloat

    public init(columns: Int, maxColumnWidth: CGFloat, minColumnWidth: CGFloat, prefersNaturalWidth: Bool = false,
                longColumnFloor: CGFloat = 0) {
        self.columns = columns
        self.maxColumnWidth = maxColumnWidth
        self.minColumnWidth = minColumnWidth
        self.prefersNaturalWidth = prefersNaturalWidth
        self.longColumnFloor = longColumnFloor
    }

    public struct Cache {
        /// The width each column's widest cell asks for, up to the cap.
        var natural: [CGFloat]
        /// The width of each column's widest word.
        var words: [CGFloat]
        /// The width each column's header cell asks for on one line, up to the cap.
        var headers: [CGFloat]
        var heights: (widths: [CGFloat], heights: [CGFloat])?
    }

    public func makeCache(subviews: Subviews) -> Cache {
        guard columns > 0 else { return Cache(natural: [], words: [], headers: [], heights: nil) }
        var natural = [CGFloat](repeating: 0, count: columns)
        for index in 0..<cellCount(subviews) {
            natural[index % columns] = max(natural[index % columns], min(subviews[index].sizeThatFits(.unspecified).width, maxColumnWidth))
        }
        let words = subviews.suffix(probeCount(subviews)).map { $0.sizeThatFits(.unspecified).width }
        // The header cells are the first row of cells.
        let headers = (0..<min(columns, cellCount(subviews))).map { index in
            min(subviews[index].sizeThatFits(.unspecified).width, maxColumnWidth)
        }
        return Cache(natural: natural, words: words, headers: headers, heights: nil)
    }

    public func updateCache(_ cache: inout Cache, subviews: Subviews) {
        cache = makeCache(subviews: subviews)
    }

    public func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout Cache) -> CGSize {
        let widths = columnWidths(offered: proposal.width, cache: cache)
        let heights = rowHeights(widths, subviews: subviews, cache: &cache)
        return CGSize(width: widths.reduce(0, +), height: heights.reduce(0, +))
    }

    public func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout Cache) {
        let widths = columnWidths(offered: bounds.width, cache: cache)
        let heights = rowHeights(widths, subviews: subviews, cache: &cache)
        for probe in subviews.suffix(probeCount(subviews)) {
            probe.place(at: bounds.origin, proposal: .zero)
        }
        var y = bounds.minY
        for row in heights.indices {
            var x = bounds.minX
            for column in widths.indices {
                let index = row * columns + column
                guard index < cellCount(subviews) else { break }
                subviews[index].place(at: CGPoint(x: x, y: y), anchor: .topLeading,
                                      proposal: ProposedViewSize(width: widths[column], height: heights[row]))
                x += widths[column]
            }
            y += heights[row]
        }
    }

    /// The word probes are the last `columns` subviews.
    private func probeCount(_ subviews: Subviews) -> Int {
        min(columns, subviews.count)
    }

    private func cellCount(_ subviews: Subviews) -> Int {
        subviews.count - probeCount(subviews)
    }

    private func columnWidths(offered: CGFloat?, cache: Cache) -> [CGFloat] {
        guard columns > 0 else { return [] }
        // With no width offered, a natural-width host gets the readable columns, not the floors.
        if prefersNaturalWidth, offered == nil || offered?.isFinite == false {
            return cache.natural
        }
        return Self.columnWidths(natural: cache.natural, longestWords: cache.words, headers: cache.headers,
                                 minColumnWidth: minColumnWidth, offered: offered, longColumnFloor: longColumnFloor)
    }

    /// The width of each column, given the width each column's widest cell asks for, the width
    /// of its widest word and that of its header. Columns that fit keep their widths. When they
    /// do not fit, every column first gets a floor, `minColumnWidth` or its widest word,
    /// whichever is wider, and then its whole header where the room left holds it, the cheapest
    /// header first, so a header wraps before the table has to scroll. The rest is shared by how
    /// much of its content each column still lacks, so a short column stops at its content. When
    /// one column alone can give up the room, the others keep their widths and that column takes
    /// what is left. With no width offered, or when even the words do not fit, every column takes
    /// its widest word, so a table that has to scroll overflows by as little as its words allow.
    /// Where that sharing would leave the column of long text under `longColumnFloor`, the short
    /// columns give it their room above their widest words first, and their headers may wrap,
    /// since a long cell that stacks one word to a line reads worse than a header on two.
    public static func columnWidths(natural: [CGFloat], longestWords: [CGFloat], headers: [CGFloat] = [],
                                    minColumnWidth: CGFloat, offered: CGFloat?,
                                    longColumnFloor: CGFloat = 0) -> [CGFloat] {
        let shared = sharedWidths(natural: natural, longestWords: longestWords, headers: headers,
                                  minColumnWidth: minColumnWidth, offered: offered)
        guard longColumnFloor > 0, offered?.isFinite == true,
              let long = natural.indices.max(by: { natural[$0] < natural[$1] }) else { return shared }
        let need = min(natural[long], longColumnFloor) - shared[long]
        // Short is at most two thirds of the long column's content, so two columns of long text
        // never take from each other.
        let spare = natural.indices.map { column -> CGFloat in
            guard column != long, natural[column] <= natural[long] * 2 / 3 else { return 0 }
            let word = longestWords.indices.contains(column) ? longestWords[column] : 0
            return max(0, shared[column] - min(natural[column], max(minColumnWidth, word)))
        }
        let total = spare.reduce(0, +)
        guard need > 0, total > 0 else { return shared }
        let taken = min(need, total)
        return natural.indices.map { column in
            column == long ? shared[column] + taken : shared[column] - taken * spare[column] / total
        }
    }

    private static func sharedWidths(natural: [CGFloat], longestWords: [CGFloat], headers: [CGFloat],
                                     minColumnWidth: CGFloat, offered: CGFloat?) -> [CGFloat] {
        let wordFloors = natural.indices.map { column in
            min(natural[column], max(minColumnWidth, longestWords.indices.contains(column) ? longestWords[column] : 0))
        }
        guard let offered, offered.isFinite else { return wordFloors }
        let naturalTotal = natural.reduce(0, +)
        if naturalTotal <= offered { return natural }
        let headerFloors = natural.indices.map { column in
            max(wordFloors[column], min(natural[column], headers.indices.contains(column) ? headers[column] : 0))
        }
        var floors = wordFloors
        var spare = offered - wordFloors.reduce(0, +)
        for column in natural.indices.sorted(by: { headerFloors[$0] - wordFloors[$0] < headerFloors[$1] - wordFloors[$1] })
        where headerFloors[column] - wordFloors[column] <= spare {
            spare -= headerFloors[column] - wordFloors[column]
            floors[column] = headerFloors[column]
        }
        let floorTotal = floors.reduce(0, +)
        if floorTotal >= offered { return floors }
        // The level one shared cap would stop at, found by halving: the total only grows with
        // it, from the floors, which fit, to the natural widths, which do not.
        func total(_ level: CGFloat) -> CGFloat {
            natural.indices.reduce(0) { $0 + max(floors[$1], min(natural[$1], level)) }
        }
        var low: CGFloat = 0
        var high = natural.max() ?? 0
        for _ in 0..<40 {
            let middle = (low + high) / 2
            if total(middle) > offered { high = middle } else { low = middle }
        }
        if natural.filter({ $0 > low }).count <= 1 {
            return natural.indices.map { max(floors[$0], min(natural[$0], low)) }
        }
        let share = (offered - floorTotal) / (naturalTotal - floorTotal)
        return natural.indices.map { floors[$0] + (natural[$0] - floors[$0]) * share }
    }

    private func rowHeights(_ widths: [CGFloat], subviews: Subviews, cache: inout Cache) -> [CGFloat] {
        guard columns > 0 else { return [] }
        if let kept = cache.heights, kept.widths == widths { return kept.heights }
        let cells = cellCount(subviews)
        let rows = (cells + columns - 1) / columns
        let heights = (0..<rows).map { row in
            (0..<columns).reduce(CGFloat(0)) { tallest, column in
                let index = row * columns + column
                guard index < cells else { return tallest }
                return max(tallest, subviews[index].sizeThatFits(ProposedViewSize(width: widths[column], height: nil)).height)
            }
        }
        cache.heights = (widths, heights)
        return heights
    }
}

/// Quote bars beside a block that sits in a quote: one bar per level, each level stepping the
/// block in by `inset`. A bar runs on through the `gap` below its block when the next block is
/// quoted at least as deep, so a quote of several blocks reads as one bar.
public struct TranscriberMarkdownQuoteBars: ViewModifier {
    let depth: Int
    let nextDepth: Int
    let barWidth: CGFloat
    let inset: CGFloat
    let gap: CGFloat
    let color: Color

    public init(depth: Int, nextDepth: Int, barWidth: CGFloat, inset: CGFloat, gap: CGFloat, color: Color) {
        self.depth = depth
        self.nextDepth = nextDepth
        self.barWidth = barWidth
        self.inset = inset
        self.gap = gap
        self.color = color
    }

    public func body(content: Content) -> some View {
        let shown = min(depth, TranscriberMarkdownLayout.maxIndentDepth)
        if shown == 0 {
            content
        } else {
            content
                .padding(.leading, CGFloat(shown) * inset)
                .overlay(alignment: .topLeading) {
                    ZStack(alignment: .topLeading) {
                        // Square ends, so the bar of one block meets the next without a notch.
                        ForEach(0..<shown, id: \.self) { level in
                            Rectangle()
                                .fill(color)
                                .frame(width: barWidth)
                                .padding(.bottom, level < nextDepth ? -gap : 0)
                                .offset(x: CGFloat(level) * inset)
                        }
                    }
                }
        }
    }
}

extension TranscriberMarkdownTable {
    /// Each column's words, header included, once each and one to a line, with the inline
    /// markers that do not draw taken out, for the word probes `TranscriberMarkdownTableLayout` reads.
    /// Every word is in the probe, since a short word of wide letters can draw wider than a
    /// long word of narrow ones, and a probe of one line per word is as wide as the widest.
    public var probeWords: [String] {
        header.indices.map { column in
            var seen = Set<String>()
            var words: [String] = []
            for row in [header] + rows where row.indices.contains(column) {
                for word in row[column].split(whereSeparator: { $0 == " " || $0 == "\n" || $0 == "\t" }) {
                    let shown = word.filter { !"*_~`".contains($0) }
                    if !shown.isEmpty, seen.insert(shown).inserted { words.append(shown) }
                }
            }
            return words.joined(separator: "\n")
        }
    }
}

extension TranscriberMarkdownTable.Alignment {
    public var textAlignment: TextAlignment {
        switch self {
        case .leading: return .leading
        case .center: return .center
        case .trailing: return .trailing
        }
    }

    public var horizontalAlignment: HorizontalAlignment {
        switch self {
        case .leading: return .leading
        case .center: return .center
        case .trailing: return .trailing
        }
    }
}
