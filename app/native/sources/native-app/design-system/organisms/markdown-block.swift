// ───────────────────────────────────────────────────────────────
// MODULE: Markdown Block
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation

/// Local Markdown block parsing in one pass over the lines. No HTML execution or external
/// resource loading: inline text is handed back as written for the caller to style.
///
/// A line break in the source stays a line break, so a paragraph is one source line. That keeps
/// typed notes laid out as they were typed, and it lets a caller map a block back to its line.
public enum TranscriberMarkdownBlock: Equatable, Sendable {
    /// An empty line, kept so a renderer can space paragraphs as the source does.
    case blank
    /// An ATX heading (`#` to `######`) or a setext heading (a line underlined by `===` or `---`).
    case heading(level: Int, text: String)
    case paragraph(String)
    case listItem(TranscriberMarkdownListItem)
    /// A line of text inside a quote. Any other block inside a quote keeps its own kind, and its
    /// located block carries the quote's depth.
    case quote(String)
    /// A thematic break: three or more `-`, `*` or `_` alone on a line.
    case rule
    /// Fenced code, its lines verbatim. `language` is the first word of the info string.
    case code(language: String?, text: String)
    case table(TranscriberMarkdownTable)

    /// The blocks of `markdown`, in order.
    public static func parse(_ markdown: String) -> [Self] {
        parseLocated(markdown).map(\.block)
    }

    /// The blocks of `markdown`, each with the source lines it came from.
    public static func parseLocated(_ markdown: String) -> [TranscriberMarkdownLocatedBlock] {
        var parser = TranscriberMarkdownParser(lines: lines(of: markdown))
        return parser.run()
    }

    /// The source lines the parser counts. Lines split at line feeds and a carriage return
    /// before one is dropped, so a line index means the same line however the file was saved.
    public static func lines(of markdown: String) -> [String] {
        markdown.components(separatedBy: "\n").map { $0.hasSuffix("\r") ? String($0.dropLast()) : $0 }
    }
}

public struct TranscriberMarkdownListItem: Equatable, Sendable {
    public enum Marker: Equatable, Sendable {
        case bullet
        /// The number the list counts to at this item and the delimiter the source used, as
        /// "3." or "3)". Items count up from the first item's number, as CommonMark does.
        case ordered(String)
        case task(checked: Bool)
    }

    /// How deep the item nests: 0 for a top-level item, one more per indented level.
    public var depth: Int
    public var marker: Marker
    /// The item's text. Indented lines that continue the item follow after a line break.
    public var text: String

    public init(depth: Int, marker: Marker, text: String) {
        self.depth = depth
        self.marker = marker
        self.text = text
    }
}

public struct TranscriberMarkdownTable: Equatable, Sendable {
    public enum Alignment: Equatable, Sendable { case leading, center, trailing }

    public var header: [String]
    /// One alignment per column, from the colons of the delimiter row.
    public var alignments: [Alignment]
    /// Body rows, each padded or cut to the header's column count.
    public var rows: [[String]]

    public init(header: [String], alignments: [Alignment], rows: [[String]]) {
        self.header = header
        self.alignments = alignments
        self.rows = rows
    }
}

public struct TranscriberMarkdownLocatedBlock: Equatable, Sendable {
    public var block: TranscriberMarkdownBlock
    /// The source lines of the block, counted as `TranscriberMarkdownBlock.lines(of:)` splits them.
    public var lines: Range<Int>
    /// How many quotes hold the block: 0 outside any quote, 1 under `>` and 2 under `> >`.
    public var quoteDepth: Int
    /// For a block that is not a list item but is indented under one, such as an item's second
    /// paragraph after a blank line or code inside an item, the depth of the item that holds it.
    /// A renderer draws the block at that item's text column. Nil for a block outside any list.
    /// A block inside a quote that a list item holds carries the item's depth, so the quote's
    /// bar steps in with the item.
    public var listDepth: Int?

    public init(block: TranscriberMarkdownBlock, lines: Range<Int>, quoteDepth: Int = 0, listDepth: Int? = nil) {
        self.block = block
        self.lines = lines
        self.quoteDepth = quoteDepth
        self.listDepth = listDepth
    }
}

// MARK: - PARSER
/// Each line is looked at a fixed number of times, and once more for each quote that holds it,
/// so the parse stays linear in the length of the document.
private struct TranscriberMarkdownParser {
    /// One open list level: the indentation of its markers and, for an ordered list, the number
    /// its next item takes.
    private struct ListLevel {
        var indent: Int
        var ordered: Bool
        var delimiter: Character
        var next: Int
    }

    /// Quotes nest this deep at most. Past it the markers stay in the text, so a line of many
    /// `>` cannot make the parse repeat itself once per marker.
    static let maxQuoteDepth = 8

    let lines: [String]
    /// How many quotes hold these lines. Inside a quote a line of text is a quote line.
    let quoteDepth: Int
    private var index = 0
    private var result: [TranscriberMarkdownLocatedBlock] = []
    private var levels: [ListLevel] = []

    init(lines: [String], quoteDepth: Int = 0) {
        self.lines = lines
        self.quoteDepth = quoteDepth
    }

    mutating func run() -> [TranscriberMarkdownLocatedBlock] {
        while index < lines.count {
            let raw = lines[index]
            let indent = Self.indentWidth(raw)
            let text = Self.trimmed(raw)
            if text.isEmpty {
                // An empty line inside a quote keeps the quote going, as `>` alone does.
                emit(quoteDepth > 0 ? .quote("") : .blank, count: 1)
            } else if text.hasPrefix(">"), quoteDepth < Self.maxQuoteDepth {
                readQuote(listDepth: endList(unlessIndented: indent))
            } else if let fence = Self.openingFence(text) {
                readCode(fence: fence, indent: indent, listDepth: endList(unlessIndented: indent))
            } else if let heading = Self.atxHeading(text) {
                emit(.heading(level: heading.level, text: heading.text), count: 1, listDepth: endList(unlessIndented: indent))
            } else if Self.isRule(text) {
                emit(.rule, count: 1, listDepth: endList(unlessIndented: indent))
            } else if let table = readTable(header: text) {
                emit(.table(table.table), count: table.lineCount, listDepth: endList(unlessIndented: indent))
            } else if let marker = Self.listMarker(text), !marker.content.isEmpty || !levels.isEmpty {
                // A marker alone is an empty item while a list is open, so the list keeps going.
                // Outside a list it stays text, as a lone "-" or "1." in a paragraph is.
                readListItem(marker, indent: indent)
            } else {
                readParagraph(text, indent: indent)
            }
        }
        return result
    }

    private mutating func emit(_ block: TranscriberMarkdownBlock, count: Int, listDepth: Int? = nil) {
        result.append(TranscriberMarkdownLocatedBlock(block: block, lines: index..<(index + count), quoteDepth: quoteDepth,
                                             listDepth: listDepth))
        index += count
    }

    /// A block that is not a list item ends the open list, unless it is indented under it. An
    /// indented block belongs to the deepest item whose marker sits left of it, so any list
    /// nested deeper than that item ends, and the depth of that item comes back for the block
    /// to carry. Nil when the list ended.
    @discardableResult
    private mutating func endList(unlessIndented indent: Int) -> Int? {
        guard let first = levels.first, indent > first.indent else {
            levels.removeAll()
            return nil
        }
        while let last = levels.last, last.indent >= indent { levels.removeLast() }
        return levels.count - 1
    }

    // MARK: Code
    private mutating func readCode(fence: (character: Character, length: Int, language: String?), indent: Int, listDepth: Int?) {
        var end = index + 1
        var code: [String] = []
        while end < lines.count, !Self.closesFence(lines[end], character: fence.character, length: fence.length) {
            code.append(Self.dropIndent(lines[end], upTo: indent))
            end += 1
        }
        // An unclosed fence runs to the end of the document, as CommonMark has it.
        let count = (end < lines.count ? end + 1 : end) - index
        emit(.code(language: fence.language, text: code.joined(separator: "\n")), count: count, listDepth: listDepth)
    }

    // MARK: Quotes
    /// A run of `>` lines is one quote. Each line loses one `>` and the space after it, and the
    /// run parses as a document of its own, so a list, a heading, code or a quote inside the
    /// quote keeps its shape. One stripped line stands for one source line, so every block still
    /// names the lines it came from. A quote under a list item hands the item's depth to every
    /// block inside it.
    private mutating func readQuote(listDepth: Int?) {
        var inner: [String] = []
        var end = index
        while end < lines.count, let stripped = Self.quoteStripped(lines[end]) {
            inner.append(stripped)
            end += 1
        }
        var nested = TranscriberMarkdownParser(lines: inner, quoteDepth: quoteDepth + 1)
        for located in nested.run() {
            let shifted = (located.lines.lowerBound + index)..<(located.lines.upperBound + index)
            result.append(TranscriberMarkdownLocatedBlock(block: located.block, lines: shifted, quoteDepth: located.quoteDepth,
                                                 listDepth: listDepth ?? located.listDepth))
        }
        index = end
    }

    // MARK: Table
    /// Whether the line at `position` opens a table, so it cannot continue a list item.
    private func startsTable(at position: Int) -> Bool {
        guard position + 1 < lines.count else { return false }
        return Self.tableStart(Self.trimmed(lines[position]), delimiterLine: lines[position + 1]) != nil
    }

    private func readTable(header text: Substring) -> (table: TranscriberMarkdownTable, lineCount: Int)? {
        guard index + 1 < lines.count, let start = Self.tableStart(text, delimiterLine: lines[index + 1]) else { return nil }
        let header = start.header
        var rows: [[String]] = []
        var next = index + 2
        // A table runs to a blank line or the start of another block, as GFM has it, so a body
        // line with no pipe is a row of one cell.
        while next < lines.count {
            let line = Self.trimmed(lines[next])
            guard !line.isEmpty, !Self.startsBlock(line) else { break }
            var cells = Self.tableCells(line) ?? [Self.breakingLineTags(line.replacingOccurrences(of: "\\|", with: "|"))]
            if cells.count > header.count { cells.removeLast(cells.count - header.count) }
            while cells.count < header.count { cells.append("") }
            rows.append(cells)
            next += 1
        }
        return (TranscriberMarkdownTable(header: header, alignments: start.alignments, rows: rows), next - index)
    }

    // MARK: Lists
    private mutating func readListItem(_ marker: ListMarker, indent: Int) {
        while let last = levels.last, last.indent > indent { levels.removeLast() }
        var number = marker.number ?? 1
        if let last = levels.last, last.indent == indent {
            // A sibling continues its list's count, and a different kind of marker starts a new list.
            if last.ordered == marker.ordered, last.delimiter == marker.delimiter {
                number = last.ordered ? last.next : number
            }
            levels.removeLast()
        }
        levels.append(ListLevel(indent: indent, ordered: marker.ordered, delimiter: marker.delimiter, next: number + 1))
        let depth = levels.count - 1

        var parts = [String(marker.content)]
        var end = index + 1
        // An indented line straight after the item that starts no block of its own continues it.
        // The parts are joined once at the end, so a long item costs no more than its length.
        while end < lines.count {
            let line = lines[end]
            let continuation = Self.trimmed(line)
            guard !continuation.isEmpty, Self.indentWidth(line) > indent, !Self.startsBlock(continuation),
                  !startsTable(at: end) else { break }
            parts[parts.count - 1] = Self.droppingHardBreak(parts[parts.count - 1])
            parts.append(String(continuation))
            end += 1
        }
        var text = parts.joined(separator: "\n")
        let kind: TranscriberMarkdownListItem.Marker
        if marker.ordered {
            // A box after a number stays text, so only a bullet's box ticks, as the notes'
            // checkbox toggle reads the stored line.
            kind = .ordered("\(number)\(marker.delimiter)")
        } else if let task = Self.taskState(text) {
            kind = .task(checked: task.checked)
            text = String(task.text)
        } else {
            kind = .bullet
        }
        // The loop above already took the backslash off each line that another line follows, so a
        // backslash that ends the item is text, as it is at the end of a paragraph.
        emit(.listItem(TranscriberMarkdownListItem(depth: depth, marker: kind, text: text)), count: end - index)
    }

    // MARK: Paragraphs
    private mutating func readParagraph(_ text: Substring, indent: Int) {
        let listDepth = endList(unlessIndented: indent)
        // A line of pipes alone is a broken table row, not a heading's text.
        if levels.isEmpty, index + 1 < lines.count, let level = Self.setextLevel(lines[index + 1]),
           text.contains(where: { $0 != "|" && $0 != " " && $0 != "\t" }) {
            emit(.heading(level: level, text: String(text)), count: 2)
            return
        }
        var paragraph = Self.breakingLineTags(String(text))
        // A trailing backslash breaks the line before the next one. The break is already there,
        // so only the backslash goes.
        if index + 1 < lines.count {
            let next = Self.trimmed(lines[index + 1])
            if !next.isEmpty, !Self.startsBlock(next) { paragraph = Self.droppingHardBreak(paragraph) }
        }
        emit(quoteDepth > 0 ? .quote(paragraph) : .paragraph(paragraph), count: 1, listDepth: listDepth)
    }
}

// MARK: - LINE RULES
extension TranscriberMarkdownParser {
    fileprivate struct ListMarker {
        var ordered: Bool
        var delimiter: Character
        var number: Int?
        var content: Substring
    }

    /// Columns of leading whitespace, a tab counting as four.
    static func indentWidth(_ line: String) -> Int {
        var width = 0
        for character in line {
            if character == " " { width += 1 } else if character == "\t" { width += 4 } else { break }
        }
        return width
    }

    static func trimmed<S: StringProtocol>(_ line: S) -> Substring {
        let text = Substring(line)
        guard let start = text.firstIndex(where: { $0 != " " && $0 != "\t" }) else { return "" }
        let end = text.lastIndex(where: { !$0.isWhitespace }) ?? start
        return text[start...end]
    }

    /// Whether a trimmed line opens a block of its own, so it cannot continue a paragraph,
    /// a list item or a table.
    static func startsBlock(_ text: Substring) -> Bool {
        openingFence(text) != nil || atxHeading(text) != nil || isRule(text)
            || text.hasPrefix(">") || listMarker(text) != nil
    }

    static func droppingHardBreak(_ text: String) -> String {
        let slashes = text.reversed().prefix { $0 == "\\" }.count
        return slashes % 2 == 1 ? String(text.dropLast()) : text
    }

    static func dropIndent(_ line: String, upTo indent: Int) -> String {
        var dropped = 0
        var start = line.startIndex
        while start < line.endIndex, dropped < indent, line[start] == " " {
            dropped += 1
            start = line.index(after: start)
        }
        return String(line[start...])
    }

    static func openingFence(_ text: Substring) -> (character: Character, length: Int, language: String?)? {
        guard let first = text.first, first == "`" || first == "~" else { return nil }
        let length = text.prefix { $0 == first }.count
        guard length >= 3 else { return nil }
        let info = trimmed(text.dropFirst(length))
        // A backtick fence's info string holds no backtick, so a one-line code span stays inline.
        if first == "`", info.contains("`") { return nil }
        let language = info.split(whereSeparator: { $0 == " " || $0 == "\t" }).first.map(String.init)
        return (first, length, language)
    }

    static func closesFence(_ line: String, character: Character, length: Int) -> Bool {
        let text = trimmed(line)
        let count = text.prefix { $0 == character }.count
        return count >= length && count == text.count
    }

    static func atxHeading(_ text: Substring) -> (level: Int, text: String)? {
        let level = text.prefix { $0 == "#" }.count
        guard (1...6).contains(level) else { return nil }
        let rest = text.dropFirst(level)
        guard rest.isEmpty || rest.first == " " || rest.first == "\t" else { return nil }
        var content = trimmed(rest)
        // An optional closing run of hashes, set off by a space, is not part of the heading.
        let closing = content.reversed().prefix { $0 == "#" }.count
        if closing > 0 {
            let body = content.dropLast(closing)
            if body.isEmpty { content = "" } else if body.last == " " || body.last == "\t" { content = trimmed(body) }
        }
        return (level, String(content))
    }

    static func isRule(_ text: Substring) -> Bool {
        guard let first = text.first, first == "-" || first == "*" || first == "_" else { return false }
        var count = 0
        for character in text {
            if character == first { count += 1 } else if character != " " && character != "\t" { return false }
        }
        return count >= 3
    }

    /// The heading level a setext underline gives the line above it, or nil when the line is
    /// no underline. Two deliberate departures from CommonMark: an underline needs three marks,
    /// so a short `--` under a line stays text, and only the one line straight above it becomes
    /// the heading, since every source line here is a paragraph of its own.
    static func setextLevel(_ line: String) -> Int? {
        guard indentWidth(line) < 4 else { return nil }
        let text = trimmed(line)
        guard text.count >= 3, let first = text.first, first == "=" || first == "-",
              text.allSatisfy({ $0 == first }) else { return nil }
        return first == "=" ? 1 : 2
    }

    /// A quote line without its leading whitespace, its `>` and one space or tab after it, or
    /// nil when the line is no quote line. The rest is kept as written, so code inside a quote
    /// stays verbatim and a list inside it keeps its indentation.
    static func quoteStripped(_ line: String) -> String? {
        guard let marker = line.firstIndex(where: { $0 != " " && $0 != "\t" }), line[marker] == ">" else { return nil }
        var rest = line[line.index(after: marker)...]
        if rest.first == " " || rest.first == "\t" { rest = rest.dropFirst() }
        return String(rest)
    }

    static func listMarker(_ text: Substring) -> ListMarker? {
        guard let first = text.first else { return nil }
        if first == "-" || first == "*" || first == "+" {
            let rest = text.dropFirst()
            // A marker alone is an empty item, which the parser takes only while a list is open.
            guard rest.isEmpty || rest.first == " " || rest.first == "\t" else { return nil }
            return ListMarker(ordered: false, delimiter: first, number: nil, content: trimmed(rest))
        }
        let digits = text.prefix { $0.isASCII && $0.isNumber }
        guard (1...9).contains(digits.count) else { return nil }
        let rest = text.dropFirst(digits.count)
        guard let delimiter = rest.first, delimiter == "." || delimiter == ")" else { return nil }
        let afterDelimiter = rest.dropFirst()
        guard afterDelimiter.isEmpty || afterDelimiter.first == " " || afterDelimiter.first == "\t" else { return nil }
        return ListMarker(ordered: true, delimiter: delimiter, number: Int(digits), content: trimmed(afterDelimiter))
    }

    /// The box of a task item, `[ ]`, `[x]` or `[X]` followed by a space or the line's end.
    static func taskState(_ text: String) -> (checked: Bool, text: Substring)? {
        let characters = Array(text.prefix(4))
        guard characters.count >= 3, characters[0] == "[", characters[2] == "]",
              characters.count == 3 || characters[3] == " " || characters[3] == "\t" else { return nil }
        let checked: Bool
        switch characters[1] {
        case " ": checked = false
        case "x", "X": checked = true
        default: return nil
        }
        return (checked, trimmed(text.dropFirst(3)))
    }

    /// The header cells and column alignments when `text` and the line after it open a table:
    /// `text` splits into cells and the next line is a delimiter row of as many cells.
    static func tableStart(_ text: Substring, delimiterLine: String) -> (header: [String], alignments: [TranscriberMarkdownTable.Alignment])? {
        guard text.contains("|"), let header = tableCells(text),
              let delimiters = tableCells(trimmed(delimiterLine)), header.count == delimiters.count else { return nil }
        var alignments: [TranscriberMarkdownTable.Alignment] = []
        for cell in delimiters {
            guard let alignment = columnAlignment(cell) else { return nil }
            alignments.append(alignment)
        }
        return (header, alignments)
    }

    static func columnAlignment(_ cell: String) -> TranscriberMarkdownTable.Alignment? {
        let leading = cell.hasPrefix(":")
        let trailing = cell.count > 1 && cell.hasSuffix(":")
        let dashes = cell.dropFirst(leading ? 1 : 0).dropLast(trailing ? 1 : 0)
        guard !dashes.isEmpty, dashes.allSatisfy({ $0 == "-" }) else { return nil }
        if leading && trailing { return .center }
        return trailing ? .trailing : .leading
    }

    /// The cells of a table row, or nil when the line holds no unescaped pipe. An escaped pipe
    /// is part of its cell, and a pipe inside a code span does not split the cell. A backtick
    /// that never closes is plain text, so the row splits as if it held no code span. A `<br>`
    /// outside a code span breaks the line inside its cell, as models write it in a table.
    static func tableCells(_ text: Substring) -> [String]? {
        let split = splitCells(text, honoringCodeSpans: true)
        return split.unclosedSpan ? splitCells(text, honoringCodeSpans: false).cells : split.cells
    }

    private static func splitCells(_ text: Substring, honoringCodeSpans: Bool) -> (cells: [String]?, unclosedSpan: Bool) {
        let characters = Array(text)
        var cells: [String] = []
        var cell = ""
        var position = 0
        var openSpan: Int?
        var delimiters = 0
        while position < characters.count {
            let character = characters[position]
            if character == "\\", position + 1 < characters.count {
                let next = characters[position + 1]
                if next != "|" { cell.append("\\") }
                cell.append(next)
                position += 2
                continue
            }
            if character == "`", honoringCodeSpans {
                var run = 1
                while position + run < characters.count, characters[position + run] == "`" { run += 1 }
                if openSpan == run { openSpan = nil } else if openSpan == nil { openSpan = run }
                cell += String(repeating: "`", count: run)
                position += run
                continue
            }
            if character == "<", openSpan == nil, let length = lineBreakTagLength(characters, at: position) {
                cell.append("\n")
                position += length
                continue
            }
            if character == "|", openSpan == nil {
                cells.append(String(trimmed(cell)))
                cell = ""
                delimiters += 1
            } else {
                cell.append(character)
            }
            position += 1
        }
        if openSpan != nil { return (nil, true) }
        cells.append(String(trimmed(cell)))
        guard delimiters > 0 else { return (nil, false) }
        if text.hasPrefix("|"), cells.first == "" { cells.removeFirst() }
        if text.hasSuffix("|"), cells.last == "", cells.count > 1 { cells.removeLast() }
        return (cells.isEmpty ? nil : cells, false)
    }

    /// The text with each `<br>` outside a code span turned into a line break, as a table cell
    /// reads it, so a model's `<br>` breaks a paragraph's line on every surface instead of
    /// showing as a tag. A backtick that never closes is plain text, as in a table row.
    static func breakingLineTags(_ text: String) -> String {
        guard text.range(of: "<br", options: .caseInsensitive) != nil else { return text }
        let characters = Array(text)
        func replaced(honoringCodeSpans: Bool) -> String? {
            var output = ""
            var position = 0
            var openSpan: Int?
            while position < characters.count {
                let character = characters[position]
                if character == "`", honoringCodeSpans {
                    var run = 1
                    while position + run < characters.count, characters[position + run] == "`" { run += 1 }
                    if openSpan == run { openSpan = nil } else if openSpan == nil { openSpan = run }
                    output += String(repeating: "`", count: run)
                    position += run
                    continue
                }
                if character == "<", openSpan == nil, let length = lineBreakTagLength(characters, at: position) {
                    output.append("\n")
                    position += length
                    continue
                }
                output.append(character)
                position += 1
            }
            return openSpan == nil ? output : nil
        }
        return replaced(honoringCodeSpans: true) ?? replaced(honoringCodeSpans: false) ?? text
    }

    /// The length of a `<br>`, `<br/>` or `<br />` tag in any case at `position`, or nil.
    private static func lineBreakTagLength(_ characters: [Character], at position: Int) -> Int? {
        guard position + 3 < characters.count, characters[position + 1].lowercased() == "b",
              characters[position + 2].lowercased() == "r" else { return nil }
        var next = position + 3
        while next < characters.count, characters[next] == " " { next += 1 }
        if next < characters.count, characters[next] == "/" { next += 1 }
        guard next < characters.count, characters[next] == ">" else { return nil }
        return next + 1 - position
    }
}
