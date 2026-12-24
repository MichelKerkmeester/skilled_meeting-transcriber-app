// ───────────────────────────────────────────────────────────────
// MODULE: Notes Page Run
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// Seeded random edits over the notes page without a view, and the checks each step has to pass. It
// uses the three pure notes files alone, so `scripts/checks/check_notes_page.sh` compiles and runs
// it in seconds, without the app and without a window.
import Foundation
#if canImport(TranscriberApp)
@testable import TranscriberApp
#endif

/// SplitMix64, so a seed gives the same notes and edits on every run.
struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) { state = seed }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var value = state
        value = (value ^ (value >> 30)) &* 0xBF58_476D_1CE4_E5B9
        value = (value ^ (value >> 27)) &* 0x94D0_49BB_1331_11EB
        return value ^ (value >> 31)
    }

    mutating func chance(_ oneIn: Int) -> Bool { Int.random(in: 0..<oneIn, using: &self) == 0 }
}

// MARK: - 1. NOTES TO EDIT

enum NotesRandomText {
    static let blocks: [String] = [
        "Alpha", "a", "Zoë 👩‍👩‍👧 and 🇳🇱", "e\u{301}", "😀", "One\nTwo", "**Bold\nover two**", "Mail ada@example.com #4 2025", "See [Doc](https://example.com) and **bold**",
        "**Lead** then *lean* and `code`", "Agreed [03:45](#t=225) here", "# Title", "## Head 🎯", "### **Deep**",
        "- a", "- **b** c", "- 😀", "* star", "1. Ship [03:45](#t=225)", "2. Keep it", "- [ ] Draft it",
        "- [x] Send it @owner(sam) @due(2025-10-09) [08:41](#t=521)", "- [ ] Read [Doc](https://example.com) @owner(ada)",
        "---", "***", "_____", "> Quote", "> One\n> Two", "> [!NOTE]\n> Mind this", "  - in\n  - deep", "  - lone", "- a\n  - b\n  - c", "007. Bond", "- [ ] ", "- ", "- [ ] Pay @owner(Ada) @due(soon)",
        "- [x] Read a\\*b @owner(sam) [08:41](#t=521)", "![Chart](https://example.com/c.png) here", "Title\n===", "- - -", "<div>\nRaw\n</div>",
        "- [ ] Two @owner(ada) @owner(sam) [01:02](#t=62) [03:04](#t=184)", "1. [03:45](#t=225)", "> a\\*b **c**",
        "<details open>\n<summary>**Wide**</summary>\n\nBody one\n\n- Body two\n</details>",
        "<details><summary>Same line</summary>\nBody\n</details>", "<details>\nIntro\n<summary>Late</summary>\nTail</details>",
        "| a | b |\n|---|---|\n| 1 | 2 |", "#### Low", "Escaped \\* star", "00:10 Topic",
        "```swift\nlet a = 1\n\nlet b = 2\n```", "<details>\n<summary>More</summary>\n\nBody\n</details>",
    ]

    static func randomNotes(using random: inout SeededGenerator) -> String {
        let ending = random.chance(4) ? "\r\n" : "\n"
        var source = random.chance(8) ? "\n" : ""
        let count = Int.random(in: 1...9, using: &random)
        for index in 0..<count {
            source += blocks.randomElement(using: &random)!
            if index < count - 1 {
                source += ["\n", "\n", "\n\n", "\n\n", "\n\n\n"].randomElement(using: &random)!
            } else if !random.chance(3) {
                source += "\n"
            }
        }
        return source.replacingOccurrences(of: "\n", with: ending)
    }

    static let insertions = [
        "x", "x", "y", " ", "\n", "\n", "😀", "e\u{301}", "👩‍👩‍👧", "New\n", "One\nTwo", "Intro\n---\n", "Intro\n---\nMore",
        "---", "***\n", "___", "-", "\n\n", "\nTail", "Mid\n\nway", "[Doc](https://example.com)", "**loud**", "\r\n", "a\r\nb\r\n",
        "\t", "  ", "*", "**", "`", "#", "# ", " #", "- ", "1. ", "- [ ] ", "> ", "|", "/", "\n/", "\n\n/", "\\*", "@owner(ada)", " @due(2025-01-02)", " @owner(Sam)",
        " [01:01](#t=61)", "```", "```\nq", "~~~", "=", "\n===", "<", "2025. ", "[", "](", "~~", "</details>", "<details>", "\n  - sub", "A\n\n- b\n1. c",
    ]
}

// MARK: - 2. CHECKS

/// What has to hold after every step, for the page alone and for the page in the text view.
enum NotesEditChecks {

    // MARK: A text edit

    /// What a text edit did that it may not do. `isExact` tells whether the page shows exactly the
    /// text a plain text field would show. Changes count in the text before the step.
    static func editProblem(from before: NotesBlockPage, to after: NotesBlockPage, changes: [NotesTextChange],
                            selection: NSRange) -> (problem: String?, isExact: Bool) {
        var expected = before.shownText as NSString
        for change in changes.sorted(by: { $0.range.location > $1.range.location }) {
            expected = expected.replacingCharacters(in: change.range, with: NotesBlockPage.normalizedLineEndings(change.insertedText)) as NSString
        }
        let isExact = expected.isEqual(to: after.shownText)
        if isExact, let change = changes.first, changes.count == 1 {
            let caret = change.range.location + NotesBlockPage.normalizedLineEndings(change.insertedText).utf16.count
            if selection != NSRange(location: caret, length: 0) { return ("caret at \(selection)", isExact) }
        } else if !isExact, !differsOnlyInMarks(after.shownText, expected as String),
                  // Text can come to show its signs. The letters are counted below, so nothing is lost or doubled.
                  !holdsInOrder(expected as String, in: after.shownText),
                  !(changes.count > 1 && gainsTaskDetail(from: before, to: after)) {
            return ("text differs, expected \((expected as String).debugDescription)", isExact)
        }
        let now = Dictionary(uniqueKeysWithValues: after.document.blocks.map { ($0.id, $0) })
        for block in before.document.blocks where before.blockRanges[block.id] == nil && now[block.id]?.ending(with: "") != block.ending(with: "") {
            return ("hidden block lost: \(block.source.debugDescription)", isExact)
        }
        var removed = Letters()
        for block in before.visibleBlocks {
            guard let place = before.blockRanges[block.id] else { return ("a block had no range", isExact) }
            let touching = changes.filter { NSMaxRange(place) >= $0.range.location && place.location <= NSMaxRange($0.range) }
            if touching.isEmpty, let problem = untouchedProblem(block, now: now[block.id]) { return (problem, isExact) }
            let left = NSMutableString(string: before.displayText(for: block))
            for change in touching.sorted(by: { $0.range.location > $1.range.location }) {
                let part = NSIntersectionRange(change.range, place)
                if part.length > 0 { left.deleteCharacters(in: NSRange(location: part.location - place.location, length: part.length)) }
            }
            // The details of a row go only with the whole row.
            if now[block.id]?.kind != block.kind, touching.contains(where: { $0.range.length > 0 }), (left as String).isBlankText {
                removed.add(details(of: block))
                // A block link inside the time splits it, and each part has the address.
                if let time = block.chipTime { removed.add(String(repeating: "#t=\(time.seconds)", count: block.inline?.anchors.count ?? 0)) }
            }
            for change in touching {
                let own = NSRange(location: change.range.location - place.location, length: change.range.length)
                removed.add(addressesInside(own, of: block))
            }
        }
        for change in changes { removed.add((before.shownText as NSString).substring(with: change.range)) }
        return (lettersProblem(from: before.document, to: after.document, removed: removed,
                               added: Letters(changes.map(\.insertedText).joined())), isExact)
    }

    /// Whether a task took text on the page as its owner, date or time. Text dragged to a place inside
    /// that text then stands beside it, so only the letters can be compared.
    private static func gainsTaskDetail(from before: NotesBlockPage, to after: NotesBlockPage) -> Bool {
        let now = Dictionary(uniqueKeysWithValues: after.document.blocks.map { ($0.id, $0) })
        return before.document.blocks.contains { block in
            guard let old = block.task, let new = now[block.id]?.task else { return false }
            return (new.ownerSlug != nil && new.ownerSlug != old.ownerSlug) || (new.dueDate != nil && new.dueDate != old.dueDate)
                || (new.timestamp != nil && new.timestamp != old.timestamp)
        }
    }

    /// Only the last block of the notes may gain or lose the line ending that follows it.
    static func untouchedProblem(_ block: NotesBlock, now: NotesBlock?) -> String? {
        guard let now else { return "untouched block lost: \(block.source.debugDescription)" }
        return now.ending(with: "") == block.ending(with: "") ? nil : "untouched block changed: \(block.source.debugDescription)"
    }

    /// The addresses of the links whose whole text stands inside a range of a block's text.
    static func addressesInside(_ range: NSRange, of block: NotesBlock) -> String {
        var location = 0
        var result = ""
        for run in block.drawnInline.runs {
            let place = NSRange(location: location, length: run.text.utf16.count)
            location = NSMaxRange(place)
            // The range can begin above this block, so its place is compared as plain numbers.
            // A block link inside the text splits it, and each part has the address.
            let parts = 1 + (block.inline?.anchors.count ?? 0)
            if let link = run.link, range.location <= place.location, NSMaxRange(place) <= range.location + range.length {
                // Two links side by side with the same address read as one and are saved as two.
                let written = block.serializedSource(lineEnding: "\n").components(separatedBy: "](\(link))").count - 1
                result += String(repeating: link, count: max(parts, written))
            }
        }
        return result
    }

    static func details(of block: NotesBlock) -> String {
        (block.task?.suffix ?? "") + (block.chipTime?.markdown ?? "") + (block.code?.info ?? "") + (block.calloutKind ?? "")
    }

    // MARK: A command

    /// What a command may do to the notes. Everything a rule does not name has to stay as it was.
    enum Rule: Equatable {
        /// Changes marks, ids or task details beside the text. The page shows the same text.
        case keepsText
        /// Changes what kind of block the text stands in. Its letters keep their order.
        case keepsLetters
        case becomesTask(owner: String?)
        case link(String)
        /// Adds text, and takes the letters that narrowed the slash menu.
        case adds(String, takes: String = "")
        /// Puts text in place of all or a part of a block's text.
        case replaces(NSRange, String)
        case deletesBlock, duplicatesBlock
        case moves
        case setsOwner(String?), setsDue(String?)
    }

    /// What one command did that its rule does not allow. `targets` are the blocks it was run on.
    static func commandProblem(from before: NotesBlockPage, to after: NotesBlockPage, rule: Rule, targets: Set<UUID>) -> String? {
        let now = Dictionary(uniqueKeysWithValues: after.document.blocks.map { ($0.id, $0) })
        for block in before.document.blocks where !targets.contains(block.id) {
            // A code block that never closed is closed before another block can stand below it.
            if let code = block.code, code.closingFenceLine == nil { continue }
            if let problem = untouchedProblem(block, now: now[block.id]) { return problem }
        }
        var removed = Letters()
        var added = Letters()
        var mayAdd = Letters()
        for block in before.document.blocks where targets.contains(block.id) {
            let saved = block.serializedSource(lineEnding: "\n")
            switch rule {
            case .deletesBlock: removed.add(saved)
            case .duplicatesBlock: added.add(saved)
            case .replaces(let range, _):
                removed.add((block.renderedText as NSString).substring(with: range))
                removed.add(addressesInside(range, of: block))
            case .link: removed.add(block.drawnInline.runs.compactMap(\.link).joined())
            case .moves: removed.add(block.task?.ownerSlug.map { "@owner(\($0))" } ?? "")
            case .setsOwner: removed.add(block.task?.ownerSlug.map { "@owner(\($0))" } ?? "")
            case .setsDue: removed.add(block.task?.dueDate.map { "@due(\($0))" } ?? "")
            case .keepsText, .keepsLetters, .becomesTask, .adds: break
            }
        }
        switch rule {
        case .adds(let text, let letters):
            added.add(text)
            removed.add(letters)
        case .replaces(_, let text): added.add(text)
        // A link over marks and lines has its address once in each part.
        case .link(let url): mayAdd.add(String(repeating: url, count: 200))
        case .setsOwner(let owner): mayAdd.add(owner.map { "@owner(\($0))" } ?? "")
        // Every line that became an action item has the owner.
        case .becomesTask(let owner):
            mayAdd.add(String(repeating: owner.map { "@owner(\($0))" } ?? "", count: after.document.blocks.count))
        case .setsDue(let date): mayAdd.add(date.map { "@due(\($0))" } ?? "")
        case .moves: mayAdd.add("@owner(ada-vale) @owner(sam-reed) @owner(ada) @owner(sam)")
        case .keepsText, .keepsLetters, .deletesBlock, .duplicatesBlock: break
        }
        switch rule {
        case .keepsText, .link, .setsOwner, .setsDue:
            // Spaces at the ends of a line are no text, and a block link can stand on a line of its own.
            func lines(_ text: String) -> [String] {
                text.replacingOccurrences(of: "[x]", with: "[ ]").components(separatedBy: "\n")
                    .map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
            }
            // Signs typed as Markdown take their form with the first command, as they do on a load. The
            // other blocks were compared whole above.
            func shown(_ blocks: [NotesBlock]) -> String { blocks.map(before.displayText).joined(separator: "\n") }
            let known = Set(before.document.blocks.map(\.id)).subtracting(targets)
            let old = before.document.blocks.filter { targets.contains($0.id) }
            let loaded = old.flatMap { NotesBlockDocument.parse($0.serializedSource(lineEnding: before.document.lineEnding)).blocks }
            let new = shown(after.document.blocks.filter { !known.contains($0.id) })
            guard ![shown(old), shown(loaded)].contains(where: { lines(new) == lines($0)
                || lines(withoutMarks(new, links: anyLink)) == lines(withoutMarks($0, links: anyLink)) }) else { break }
            return "the text on the page changed"
        case .keepsLetters, .becomesTask:
            // Details of a row turn into text at the end of its first line, so they are left out.
            func order(_ page: NotesBlockPage, detailsFirst: Bool) -> String {
                withoutMarks(page.shownText.replacingOccurrences(of: lineMarkers, with: "", options: .regularExpression), links: anyLink,
                             detailsFirst: detailsFirst).filter { $0.isLetter && !"xX".contains($0) }
            }
            let was = before.shownText.replacingOccurrences(of: lineMarkers, with: "", options: .regularExpression)
            let isShown = after.shownText.replacingOccurrences(of: lineMarkers, with: "", options: .regularExpression)
            // Text that comes to show its signs or an address, or stops doing so, has more or fewer letters.
            if [true, false].allSatisfy({ order(after, detailsFirst: $0) != order(before, detailsFirst: $0) }),
               !holdsInOrder(was, in: isShown), !holdsInOrder(isShown, in: was) { return "the letters on the page changed order" }
        case .adds, .replaces, .deletesBlock, .duplicatesBlock, .moves: break
        }
        return lettersProblem(from: before.document, to: after.document, removed: removed, added: added, mayAdd: mayAdd)
    }

    // MARK: The page

    /// What is wrong with a page whatever led to it.
    static func pageProblem(_ page: NotesBlockPage, selection: NSRange) -> String? {
        let document = page.document
        let shown = page.shownText as NSString
        if NSMaxRange(selection) > shown.length { return "caret out of range: \(selection)" }
        if document.gaps.count != max(0, document.blocks.count - 1) { return "\(document.gaps.count) gaps for \(document.blocks.count) blocks" }
        if Set(document.blocks.map(\.id)).count != document.blocks.count { return "two blocks share an id" }
        var drawn: [String] = []
        for block in page.visibleBlocks {
            guard let range = page.blockRanges[block.id], NSMaxRange(range) <= shown.length else { return "block has no range" }
            let text = shown.substring(with: range)
            // Text on the page that its block does not hold would never be saved.
            if !text.isIdentical(to: page.displayText(for: block)) { return "the page shows \(text.debugDescription) for \(page.displayText(for: block).debugDescription)" }
            drawn.append(text)
        }
        if !drawn.joined(separator: "\n").isIdentical(to: page.shownText) { return "the block ranges do not cover the text" }
        return reloadProblem(document, shown: page.shownText) ?? reachProblem(document) ?? reachProblem(NotesBlockDocument.parse(document.serialized()))
    }

    // MARK: Letters

    /// How often each letter, digit and emoji stands in a text.
    struct Letters {
        private(set) var counts: [Unicode.Scalar: Int] = [:]

        init(_ text: String = "") { add(text) }

        mutating func add(_ text: String) {
            for scalar in text.unicodeScalars where scalar.properties.isAlphabetic || scalar.properties.numericType != nil
                || (scalar.value > 0x2000 && scalar.properties.isEmoji) {
                counts[scalar, default: 0] += 1
            }
        }

        mutating func add(_ other: Letters) { counts.merge(other.counts, uniquingKeysWith: +) }

        /// The letters this text has more of than the other one.
        func missing(from other: Letters) -> String {
            counts.filter { $0.value > other.counts[$0.key, default: 0] }.map { "\($0.value - other.counts[$0.key, default: 0])x\($0.key)" }.sorted().joined(separator: " ")
        }
    }

    static let tags = #"<span data-color="[^"\n]*">|</span>|</?u>|<a id="[^"\n]*"></a>|</?details[^>\n]*>|</?summary>"#
    /// Signs that make a line its kind. A command may change them, so they do not count as letters.
    private static let lineMarkers = #"(?m)^[ \t]*[0-9]+[.)](?=[ \t]|$)|^[ \t]*[-*+][ \t]+\[[xX]\]|^ {0,3}> ?\[![A-Z0-9-]+\]"#
    private static let markers = lineMarkers + #"|^(?:`{3,}|~{3,}).*$"#

    /// The letters of the text alone. A tag typed as text counts in no comparison that would need it.
    static func textLetters(of saved: String) -> Letters {
        Letters([tags, markers].reduce(saved) { $0.replacingOccurrences(of: $1, with: "", options: .regularExpression) })
    }

    /// Every letter that was saved is still saved, except the ones the step removed, and nothing is
    /// saved twice.
    static func lettersProblem(from previous: NotesBlockDocument, to document: NotesBlockDocument, removed: Letters, added: Letters,
                               mayAdd: Letters = Letters()) -> String? {
        let before = previous.serialized()
        let after = document.serialized()
        var allowed = Letters(before)
        allowed.add(added)
        var kept = Letters(after)
        kept.add(removed)
        var wanted = Self.textLetters(of: before)
        wanted.add(added)
        // A link split over two lines or by a mark has its address in each part, and two that meet
        // with the same address have it once.
        for part in Set(before.components(separatedBy: "](").dropFirst()) {
            let address = String(repeating: String(part.prefix { $0 != ")" && $0 != "\n" }), count: 40)
            allowed.add(address)
            if after.contains("](\(part.prefix { $0 != ")" && $0 != "\n" }))") { kept.add(address) }
        }
        let lost = wanted.missing(from: kept)
        if !lost.isEmpty { return "letters lost: \(lost)" }
        allowed.add(mayAdd)
        let extra = Self.textLetters(of: after).missing(from: allowed)
        return extra.isEmpty ? nil : "letters doubled: \(extra)"
    }

    /// The page can reach every letter a block saves, and a mark an edit wrote closes on its line.
    private static func reachProblem(_ document: NotesBlockDocument) -> String? {
        for block in document.blocks {
            let source = block.serializedSource(lineEnding: "\n")
            var reached = Letters(block.renderedText + (block.inline?.canonicalMarkdown ?? "") + (block.task?.suffix ?? "") + details(of: block))
            reached.add("x" + String(source.prefix { $0.isNumber }))
            // Two links side by side with the same address have it once when they are written again.
            reached.add(String(repeating: Set(block.inline?.runs.compactMap(\.link) ?? []).sorted().joined(), count: 9))
            let missing = Letters(source.replacingOccurrences(of: Self.tags, with: "", options: .regularExpression)).missing(from: reached)
            if !missing.isEmpty { return "saved out of reach of the page: \(missing) in \(source.debugDescription)" }
            if block.isDirty, let run = block.inline?.runs.first(where: { $0.text.contains("\n") && ($0.link != nil || $0.color != nil || !$0.styles.isEmpty) }) {
                return "a mark runs over a line end: \(run.text.debugDescription)"
            }
        }
        return nil
    }

    /// What a block shows, one entry for each line that holds text.
    private struct Line: Equatable, CustomStringConvertible {
        var kind: String
        var text: String
        var task: NotesTaskMetadata?

        var description: String { "\(kind) \(text.debugDescription)" + (task.map { " " + $0.suffix } ?? "") }
    }

    private static func lines(of block: NotesBlock) -> [Line] {
        let text = block.kind == .divider ? block.displayText : block.renderedText
        return text.components(separatedBy: "\n").enumerated().compactMap { index, line in
            let shown = line.trimmingCharacters(in: .whitespaces)
            let hasTask = index == 0 && block.kind == .task
            guard !shown.isEmpty else { return nil }
            let kind: String
            switch block.kind {
            case .paragraph, .opaque: kind = "text"
            // A second line in these kinds saves as a line of text under the first.
            case .heading, .bulletedList, .numberedList, .task: kind = index == 0 ? block.kind.identifier : "text"
            case .quote, .callout, .codeBlock, .toggle, .divider: kind = block.kind.identifier
            }
            return Line(kind: kind, text: shown, task: hasTask ? block.task : nil)
        }
    }

    /// The saved notes load back to the same lines, kinds and task details, and no block changes
    /// how the block beside it loads.
    private static func reloadProblem(_ document: NotesBlockDocument, shown: String) -> String? {
        let saved = document.serialized()
        let loaded = NotesBlockDocument.parse(saved)
        if loaded.serialized() != saved { return "a load and save changed the notes" }
        var expected: [Line] = []
        let shownLines = document.blocks.flatMap(Self.lines)
        for block in document.blocks {
            let ownBlocks = NotesBlockDocument.parse(block.serializedSource(lineEnding: document.lineEnding)).blocks
            let own = ownBlocks.flatMap(Self.lines)
            let shown = Self.lines(of: block)
            if own != shown {
                // Text that itself reads as Markdown, such as a typed dash and space, takes that
                // form on a load. Every other line has to load as it is shown.
                let readsAsMarkdown: Bool
                switch block.kind {
                case .paragraph, .opaque: readsAsMarkdown = true
                case .heading, .bulletedList, .numberedList, .task:
                    // Single dashes with spaces between them are a rule in Markdown, also in a list item.
                    let isRule = shown.first?.text.allSatisfy { "-* ".contains($0) } == true
                    readsAsMarkdown = own.first == shown.first || isRule || shown.first?.kind == "text" || ownBlocks.first?.kind == .opaque(.unmodeledInline)
                        // A checkbox typed at the start of a list item makes it a task.
                        || (block.kind == .bulletedList && ownBlocks.first?.kind == .task)
                // A quote left with a callout sign on its first line is one.
                case .quote: readsAsMarkdown = block.text.hasPrefix("[!")
                // A closing tag typed into a toggle ends it, and the lines then show as their source.
                case .toggle: readsAsMarkdown = ["details>", "<details"].contains(where: block.renderedText.contains)
                case .callout, .codeBlock, .divider: readsAsMarkdown = false
                }
                guard readsAsMarkdown else { return "a \(block.kind.identifier) loads as \(own), shown \(shown)" }
            }
            expected += own
        }
        let actual = loaded.blocks.flatMap(Self.lines)
        // A line the editor does not model, such as one with a backslash escape or one that starts
        // with a space, shows the signs of its marks after a load. Loose stars on two lines of one
        // paragraph can also pair up then.
        let showsSigns = shown.contains { "*[`~<".contains($0) } || loaded.blocks.contains {
            [.opaque(.unmodeledInline), .opaque(.setextHeading), .opaque(.looseList), .opaque(.nestedList)].contains($0.kind)
        }
        // A tag or fence can pair up with one further down on a load, and the lines between them then show
        // as its text. No letter changes place.
        let holdsTag = ["<details", "</details", "<summary", "```", "~~~"].contains(where: shown.contains)
        func letters(_ lines: [Line]) -> String {
            withoutMarks(lines.map(\.text).joined(separator: "\n").replacingOccurrences(of: lineMarkers, with: "", options: .regularExpression), links: anyLink)
        }
        if holdsTag, holdsInOrder(letters(expected), in: letters(actual)) || holdsInOrder(letters(actual), in: letters(expected)) { return nil }
        if actual != expected, actual != shownLines, !showsSigns || Self.plainLines(actual) != Self.plainLines(expected) { return "the notes load as \(actual)\n    want   \(expected)" }
        return nil
    }

    private static let anyLink = #"\[([^\[\]]*)\]\([^)\s\[]*\)"#
    /// A whole link only, for text where half of another link stands in front of it.
    private static let wholeLink = #"\[([^\]\[]*)\]\((?:https://example\.com[A-Za-z0-9./_%]*|#t=[0-9]+)\)"#

    /// A loose bracket can stand in an address as well.
    private static let looseLink = #"\[([^\[\]]*)\]\([^)\s]*\)"#

    private static func differsOnlyInMarks(_ one: String, _ other: String) -> Bool {
        for links in [anyLink, wholeLink, looseLink] {
            for detailsFirst in [true, false] where withoutMarks(one, links: links, detailsFirst: detailsFirst) == withoutMarks(other, links: links, detailsFirst: detailsFirst) {
                return true
            }
        }
        // An opened fence leaves the page, and its line with it.
        guard other.contains("```") || other.contains("~~~") else { return false }
        func letters(_ text: String) -> String {
            let plain = text.replacingOccurrences(of: lineMarkers + #"|^ {0,3}(?:#{1,6}|[-*+>])(?=[ \t]|$)"#, with: "", options: .regularExpression)
            return withoutMarks(plain, links: anyLink).filter { !$0.isWhitespace }
        }
        return letters(one) == letters(other)
    }

    /// Whether every letter of one text stands in the other one in the same order.
    private static func holdsInOrder(_ one: String, in other: String) -> Bool {
        [{ withoutMarks($0, links: anyLink) }, { $0 }].contains { (plain: (String) -> String) in
            var rest = plain(other).filter(\.isLetter)[...]
            return plain(one).filter(\.isLetter).allSatisfy { letter in
                guard let place = rest.firstIndex(of: letter) else { return false }
                rest = rest[rest.index(after: place)...]
                return true
            }
        }
    }

    private static func plainLines(_ lines: [Line]) -> [String] {
        withoutMarks(lines.map(\.text).joined(separator: "\n"), links: anyLink).components(separatedBy: "\n").filter { !$0.isEmpty }
    }

    /// The text without the signs that turn into marks and the task details that show as chips, for
    /// steps where an edit reveals or hides those.
    private static func withoutMarks(_ text: String, links: String, detailsFirst: Bool = true) -> String {
        var result = text
        let details = (#" ?@(owner|due)\([^()\n]*\)"#, "")
        let signs = [("[*`~]", ""), (#"<span data-color="[^"\n]*">|</span>|<a id="[^"\n]*"></a>"#, ""), (tags, "")]
            + (detailsFirst ? [details, (links, "$1")] : [(links, "$1"), details])
            + [(#"#t=[0-9]*|https://example\.com[A-Za-z0-9./_%]*"#, ""), (#"[*`~\[\]()]"#, ""), (#" ?[0-9]+:[0-9]+"#, ""), ("[0-9:]", "")]
        for (pattern, template) in signs {
            result = result.replacingOccurrences(of: pattern, with: template, options: .regularExpression)
        }
        return result.components(separatedBy: "\n").map { $0.trimmingCharacters(in: .whitespaces) }.joined(separator: "\n")
    }
}

// MARK: - 3. THE RUN

/// One set of notes edited on the page alone, with the undo steps the editor would record. A
/// failure names the notes before the step and the step that broke them.
struct NotesPageRun {
    enum Step {
        /// One or more changes at once, as the text view reports them. Typing, Return, Backspace,
        /// Delete, paste, cut, dragged text and several places deleted at once are all this. The
        /// ranges count in the text before the step, and either end can go first.
        case edit([NotesTextChange], selection: NSRange, lastFirst: Bool = true)
        /// Text typed where the step before left the caret.
        case type(String)
        /// Text in composition, where the first change tells no more than the place.
        case compose(NSRange, first: String, final: String)
        case command(NotesBlockCommand, selection: NSRange)
        /// A choice in the menu that a typed slash opened, with the letters typed behind it.
        case slashMenu(NotesSlashCommand)
        /// The context rail comes or goes, and the chapter lines leave the text or come back.
        case chapterLines(hidden: Bool)
        /// Saves the notes and loads them again.
        case reload
        case undo
        case redo
    }

    private(set) var page: NotesBlockPage
    private(set) var selection = NSRange(location: 0, length: 0)
    /// The line the slash menu is open for, until a step that types none of its letters.
    private(set) var slashBlockID: UUID?
    private var slashLetters = ""
    /// How often a choice in that menu was made.
    private(set) var slashMenusUsed = 0
    private(set) var textSteps = 0
    private(set) var exactSteps = 0
    /// The names of the undo steps recorded, which tells which commands really ran.
    private(set) var actionNames: Set<String> = []
    private var typingRun: NotesTypingRun?
    private var undoSteps: [(page: NotesBlockPage, selection: NSRange, name: String)] = []
    private var redoSteps: [(page: NotesBlockPage, selection: NSRange, name: String)] = []

    var canUndo: Bool { !undoSteps.isEmpty }
    var canRedo: Bool { !redoSteps.isEmpty }

    init(source: String, hidesChapterLines: Bool = true) {
        page = NotesBlockPage(document: NotesBlockDocument.parse(source), presentation: .rendered, hidesChapterLines: hidesChapterLines)
    }

    mutating func step(_ step: Step) -> String? {
        let before = page
        let problem: String?
        let menu = slashBlockID
        slashBlockID = nil
        defer { if slashBlockID == nil { leaveSlashMenu() } }
        switch step {
        case .edit(let changes, let start, let lastFirst):
            problem = edit(changes, selection: start, lastFirst: lastFirst)
            // Letters behind the slash narrow the menu, which stays open for them.
            if let menu, slashBlockID == nil, start.length == 0, changes.count == 1, changes[0].insertedText.count == 1,
               let letters = page.typedText(after: "/", in: menu, selection: selection), Self.slashQuery.hasPrefix(letters) {
                (slashBlockID, slashLetters) = (menu, letters)
            }
        case .type(let text):
            problem = edit([NotesTextChange(range: selection, insertedText: text)], selection: selection, lastFirst: true)
        case .compose(let range, let first, let final): problem = compose(range, first: first, final: final)
        case .command(let command, let start): problem = run(command, selection: start)
        case .slashMenu(let choice): problem = choose(choice, menu: menu)
        case .chapterLines(let hidden):
            selection = page.setHidesChapterLines(hidden, keeping: selection)
            typingRun = nil
            let unseen = page.document.blocks.contains { page.blockRanges[$0.id] == nil }
            problem = page.document != before.document ? "chapter lines changed the notes" : (unseen && !hidden ? "a line stayed out of view" : nil)
        case .reload:
            let saved = page.document.serialized()
            self = NotesPageRun(source: saved, continuing: self)
            problem = page.document.serialized() == saved ? nil : "a load changed the notes"
        case .undo: problem = undo()
        case .redo: problem = redo()
        }
        guard let failure = problem ?? NotesEditChecks.pageProblem(page, selection: selection) else { return nil }
        return "\(failure)\n    step   \(step)\n    notes  \(before.document.serialized().debugDescription)"
            + "\n    kinds  \(before.document.blocks.map(\.kind.identifier))"
            + "\n    shown  \(before.shownText.debugDescription)\n    now    \(page.shownText.debugDescription)"
            + "\n    saves  \(page.document.serialized().debugDescription)"
    }

    /// A command that changes nothing on the page still closes the menu of the editor.
    mutating func leaveSlashMenu() {
        slashBlockID = nil
        slashLetters = ""
    }

    private init(source: String, continuing run: NotesPageRun) {
        self.init(source: source, hidesChapterLines: run.page.hidesChapterLines)
        slashMenusUsed = run.slashMenusUsed
        textSteps = run.textSteps
        exactSteps = run.exactSteps
        actionNames = run.actionNames
    }

    // MARK: Text

    private mutating func edit(_ changes: [NotesTextChange], selection start: NSRange, lastFirst: Bool) -> String? {
        var text = page.shownText as NSString
        // Each change is told in places of the text the ones before it left.
        var ordered = changes.sorted { ($0.range.location > $1.range.location) == lastFirst }
        if !lastFirst {
            var moved = 0
            ordered = ordered.map { change in
                defer { moved += change.insertedText.utf16.count - change.range.length }
                return NotesTextChange(range: NSRange(location: change.range.location + moved, length: change.range.length),
                                       insertedText: change.insertedText)
            }
        }
        // Notes that hide text have fewer places than the step counts on, which is a fault and no crash.
        for change in ordered {
            guard NSMaxRange(change.range) <= text.length else { return "the page has no text at \(change.range)" }
            text = text.replacingCharacters(in: change.range, with: change.insertedText) as NSString
        }
        let caret = (ordered.last?.range.location ?? 0) + (ordered.last?.insertedText.utf16.count ?? 0)
        return take(text as String, reported: ordered, expected: changes, start: start, caret: caret, isComposition: false)
    }

    private mutating func compose(_ range: NSRange, first: String, final: String) -> String? {
        let text = (page.shownText as NSString).replacingCharacters(in: range, with: final)
        return take(text, reported: [NotesTextChange(range: range, insertedText: first)],
                    expected: [NotesTextChange(range: range, insertedText: final)], start: range,
                    caret: range.location + final.utf16.count, isComposition: true)
    }

    /// What the text view does with an edit, in the same order.
    private mutating func take(_ text: String, reported: [NotesTextChange], expected: [NotesTextChange], start: NSRange,
                               caret: Int, isComposition: Bool) -> String? {
        let before = page
        let taken = page.takeEdit(text, changes: reported, selection: NSRange(location: caret, length: 0))
        selection = taken.selection
        slashBlockID = taken.slashBlockID
        if let problem = slashProblem(isTyped: reported.last?.insertedText.hasSuffix("/") == true) { return problem }
        if !taken.needsDrawing, !page.shownText.isIdentical(to: text) { return "the text view was not told to draw the page" }
        if page.document.blocks != before.document.blocks {
            let run = NotesTypingRun.following(typingRun, changes: reported, isComposition: isComposition, wasRedrawn: taken.needsDrawing,
                                               caret: selection.location)
            typingRun = run.next
            if run.continues, reported.contains(where: { $0.insertedText.unicodeScalars.contains("\n") }) {
                return "new lines share the undo step of the text typed before them"
            }
            if run.continues {
                redoSteps = []
            } else {
                record((before, start, "Typing"))
            }
        }
        textSteps += 1
        let result = NotesEditChecks.editProblem(from: before, to: page, changes: expected, selection: selection)
        if result.isExact { exactSteps += 1 }
        return result.problem
    }

    private mutating func record(_ step: (page: NotesBlockPage, selection: NSRange, name: String)) {
        undoSteps.append(step)
        redoSteps = []
        actionNames.insert(step.name)
    }

    /// The menu opens for a typed slash that is alone on its line, in its own block, and for every such
    /// line of plain text. A quote, code and a toggle keep the slash, and so does a line that is a link.
    /// A slash that a deletion leaves alone opens nothing.
    private func slashProblem(isTyped: Bool) -> String? {
        if let slashBlockID {
            guard isTyped else { return "the slash menu opened although no slash was typed" }
            guard let range = page.blockRanges[slashBlockID], (page.shownText as NSString).substring(with: range) == "/",
                  selection == NSRange(location: NSMaxRange(range), length: 0) else { return "the slash menu opened for another line" }
            return nil
        }
        let text = page.shownText as NSString
        guard isTyped, selection.length == 0, let block = page.block(at: selection.location), let range = page.blockRanges[block.id], block.kind == .paragraph,
              text.paragraphRange(for: selection).length <= 2, selection.location > range.location,
              text.substring(with: NSRange(location: selection.location - 1, length: 1)) == "/",
              selection.location == text.length || text.character(at: selection.location) == 10,
              selection.location == 1 || text.character(at: selection.location - 2) == 10,
              !block.drawnInline.runs.contains(where: { $0.link != nil }), block.drawnInline.anchors.isEmpty else { return nil }
        return "the slash menu did not open"
    }

    // MARK: Commands

    /// Puts a block in place of the slash and its letters. Nothing else on the page changes, and no
    /// slash stays.
    private mutating func choose(_ choice: NotesSlashCommand, menu: UUID?) -> String? {
        guard let menu else { return "no slash menu is open" }
        let before = page
        if let problem = run(.insertBlock(choice, menu, playheadSeconds: 720, letters: slashLetters), selection: selection) { return problem }
        slashMenusUsed += 1
        func slashes(_ page: NotesBlockPage) -> Int { page.shownText.filter { $0 == "/" }.count }
        return slashes(page) == slashes(before) - 1 ? nil : "the slash of the menu stayed in the notes"
    }

    private mutating func run(_ command: NotesBlockCommand, selection start: NSRange) -> String? {
        let before = page
        selection = start
        guard let done = page.perform(command, selection: start) else {
            return page == before ? Self.idleProblem(command, on: before, selection: start) : "a command without a step changed the page"
        }
        selection = done.selection
        switch command {
        // A letter behind the dashes would undo the divider, so the caret goes to the empty line below it.
        case .insertBlock(.block(.divider), _, _, _):
            if let block = page.block(at: selection.location), !block.isEmptyLine { return "the caret is not on an empty line below the divider" }
        case .insertBlock(_, let id, _, _), .addLine(let id, _):
            guard let block = page.blockRanges[done.addedID ?? id], selection != NSRange(location: NSMaxRange(block), length: 0) else { break }
            return "the caret is at \(selection) and not behind the block that was put in"
        default: break
        }
        typingRun = nil
        record((before, start, command.actionName))
        let (rule, targets) = Self.rule(for: command, on: before, selection: start)
        if let problem = NotesEditChecks.commandProblem(from: before, to: page, rule: rule, targets: targets) { return problem }
        // One command is one step back and one step forward, to exactly the same notes and page.
        let after = page
        if let problem = undo() ?? redo() { return problem }
        return page == after ? nil : "undo and redo gave another page"
    }

    /// What each command may do. A new command does not compile until it has a rule here.
    static func rule(for command: NotesBlockCommand, on page: NotesBlockPage,
                     selection: NSRange) -> (rule: NotesEditChecks.Rule, targets: Set<UUID>) {
        func selected() -> Set<UUID> {
            Set(page.visibleBlocks.map(\.id).filter { page.blockRanges[$0].map { NSIntersectionRange($0, selection).length > 0 } ?? false })
        }
        // A line of other blocks stays as it is. Without a selection the block with the caret changes.
        func touched() -> Set<UUID> {
            selected().union(selected().isEmpty ? page.block(at: selection.location).map { [$0.id] } ?? [] : [])
        }
        switch command {
        case .mark: return (.keepsText, selected())
        case .link(let url):
            return (.link(url.replacingOccurrences(of: "(", with: "%28").replacingOccurrences(of: ")", with: "%29")), selected())
        case .turnInto(let id, _): return (.keepsLetters, [id])
        case .turnSelectionInto: return (.keepsLetters, touched())
        case .makeActionItem(let owner): return (.becomesTask(owner: owner), touched())
        case .insertTimestamp(let id, let time, _): return (.adds(time.markdown), [id])
        case .insertBlock(let slash, let id, let seconds, let letters):
            let time = "[\(NotesTimestampLink.format(seconds: seconds))](#t=\(seconds))"
            switch slash {
            case .timestamp, .transcript: return (.adds(time, takes: letters), [id])
            case .actionItem, .block: return (.adds("", takes: letters), [id])
            case .actionItemFor(let owner): return (.adds("@owner(\(owner))", takes: letters), [id])
            case .transcriptQuote(let text, let seconds):
                return (.adds("\(text) [\(NotesTimestampLink.format(seconds: seconds))](#t=\(seconds))", takes: letters), [id])
            }
        case .addLine(let id, let text): return (.adds(text), [id])
        case .toggleTask(let id), .addAnchor(let id), .color(let id, _): return (.keepsText, [id])
        case .editText(let id, let text):
            let shown = page.document.blocks.first { $0.id == id }?.renderedText ?? ""
            return (.replaces(NSRange(location: 0, length: shown.utf16.count), text), [id])
        case .setOwner(let id, let owner): return (.setsOwner(owner), [id])
        case .setDueDate(let id, let date): return (.setsDue(date), [id])
        case .duplicate(let id): return (.duplicatesBlock, [id])
        case .delete(let id): return (.deletesBlock, [id])
        case .move(let id, _), .dropTask(let id, _, _): return (.moves, [id])
        case .addTask(_, let owner): return (.adds(owner.map { "@owner(\($0))" } ?? ""), [])
        case .acceptSuggestion(let id, let range, let replacement, let original):
            let shown = page.document.blocks.first { $0.id == id }?.renderedText ?? ""
            var place: NSRange? = range ?? NSRange(location: 0, length: shown.utf16.count)
            if let original { place = NotesBlockInteractions.placeOfSuggestion(from: original, range: range, in: shown) }
            guard let place else { return (.adds(replacement), []) }
            return (.replaces(place, replacement), [id])
        }
    }

    /// A command that changes nothing although it was asked for something it always can do.
    private static func idleProblem(_ command: NotesBlockCommand, on page: NotesBlockPage, selection: NSRange) -> String? {
        switch command {
        case .delete(let id):
            // Taking away an empty line of empty notes leaves the same notes.
            return page.document.blocks.first { $0.id == id }?.serializedSource(lineEnding: "\n").isBlankText == true ? nil : "Delete Block did nothing"
        case .insertTimestamp, .duplicate, .addTask, .addLine: return "\(command.actionName) did nothing"
        case .acceptSuggestion(let id, let range, _, let original?):
            // An answer whose text is gone still has to come into the notes.
            let shown = page.document.blocks.first { $0.id == id }?.renderedText ?? ""
            return NotesBlockInteractions.placeOfSuggestion(from: original, range: range, in: shown) == nil ? "Accept did nothing" : nil
        case .insertBlock(let slash, let id, _, _):
            // An empty block asked for on an empty line of its kind is already there.
            if case .block = slash, page.document.blocks.first(where: { $0.id == id })?.renderedText.isEmpty == true { return nil }
            if slash == .actionItem, page.document.blocks.first(where: { $0.id == id })?.renderedText.isEmpty == true { return nil }
            return "\(command.actionName) did nothing"
        default: return nil
        }
    }

    // MARK: Undo

    private mutating func undo() -> String? {
        guard let last = undoSteps.popLast() else { return nil }
        redoSteps.append((page, selection, last.name))
        show(last)
        typingRun = nil
        return nil
    }

    /// A step holds the page as it was, and the rail decides now which lines it shows.
    private mutating func show(_ step: (page: NotesBlockPage, selection: NSRange, name: String)) {
        let hides = page.hidesChapterLines
        page = step.page
        selection = page.setHidesChapterLines(hides, keeping: step.selection)
    }

    private mutating func redo() -> String? {
        guard let next = redoSteps.popLast() else { return nil }
        undoSteps.append((page, selection, next.name))
        show(next)
        typingRun = nil
        return nil
    }
}

// MARK: - 4. RANDOM STEPS

private extension NotesBlock {
    var isEmptyLine: Bool { kind == .paragraph && renderedText.isEmpty }
}

extension NotesPageRun {
    /// One random step, half of them commands.
    func randomStep(using random: inout SeededGenerator) -> Step {
        let text = page.shownText as NSString
        func character(before place: Int) -> NSRange? { place > 0 ? text.rangeOfComposedCharacterSequence(at: place - 1) : nil }
        func character(after place: Int) -> NSRange? { place < text.length ? text.rangeOfComposedCharacterSequence(at: place) : nil }
        func replacing(_ range: NSRange, _ inserted: String) -> Step {
            .edit([NotesTextChange(range: range, insertedText: inserted)], selection: range)
        }
        // The menu is open right after its slash was typed, and a letter for it or a choice in it is the
        // likely next step.
        if slashBlockID != nil, !random.chance(4) {
            if random.chance(3), let letter = Self.slashQuery.dropFirst(slashLetters.count).first { return replacing(selection, String(letter)) }
            return .slashMenu(Self.slashChoices.randomElement(using: &random)!)
        }
        let place = randomSelection(using: &random)
        switch Int.random(in: 0..<40, using: &random) {
        case 0, 1, 2: return .undo
        case 3: return .redo
        case 4...6: return replacing(place, "")
        case 7...9: return character(before: place.location).map { replacing($0, "") } ?? .undo
        case 10: return character(after: place.location).map { replacing($0, "") } ?? .undo
        // Typing on from the caret, which is where most keys land.
        case 11...14: return replacing(selection, ["x", "y", " ", "\n", "*", "`"].randomElement(using: &random)!)
        case 15...20: return replacing(place, NotesRandomText.insertions.randomElement(using: &random)!)
        case 21: return .compose(place, first: "n", final: ["にほん", "né", "n", ""].randomElement(using: &random)!)
        case 22:
            // Text dragged to another place of the page, which the text view reports as two changes.
            let target = randomSelection(using: &random).location
            guard place.length > 0, target < place.location || target > NSMaxRange(place) else { return .reload }
            return .edit([NotesTextChange(range: place, insertedText: ""),
                          NotesTextChange(range: NSRange(location: target, length: 0), insertedText: text.substring(with: place))],
                         selection: place, lastFirst: random.chance(2))
        case 23:
            // Several places deleted at once, as a selection of columns does.
            var apart: [NSRange] = []
            for range in (0..<3).map({ _ in randomSelection(using: &random) }).sorted(by: { $0.location < $1.location }) where range.length > 0 {
                if apart.last.map({ NSMaxRange($0) < range.location }) ?? true { apart.append(range) }
            }
            guard let first = apart.first else { return .reload }
            return .edit(apart.map { NotesTextChange(range: $0, insertedText: "") }, selection: first, lastFirst: random.chance(2))
        case 24: return random.chance(2) ? .reload : .chapterLines(hidden: !page.hidesChapterLines)
        default:
            guard let command = randomCommand(selection: place, using: &random) else { return .undo }
            return .command(command, selection: place)
        }
    }

    /// What the run types behind a slash. The menu has rows for each part of it.
    static let slashQuery = "text"
    static let slashChoices: [NotesSlashCommand] = [.timestamp, .actionItem, .actionItemFor("ada-vale"), .transcript,
                                                    .transcriptQuote(text: "Said it", seconds: 61)] + NotesBlockTypeTarget.allCases.map { .block($0) }

    /// Every place a caret can stand, with the ends of each block more often than the rest.
    func randomSelection(using random: inout SeededGenerator) -> NSRange {
        let string = page.shownText as NSString
        let ends = [0, string.length] + page.visibleBlocks.compactMap { page.blockRanges[$0.id] }.flatMap { [$0.location, NSMaxRange($0)] }
        func place() -> Int {
            let raw = random.chance(2) ? ends.randomElement(using: &random)! : Int.random(in: 0...string.length, using: &random)
            return raw < string.length ? string.rangeOfComposedCharacterSequence(at: raw).location : raw
        }
        let start = place()
        guard random.chance(2) else { return NSRange(location: start, length: 0) }
        let end = place()
        return NSRange(location: min(start, end), length: abs(end - start))
    }

    /// A random command on a random row. A menu opens on any row, not only the one with the caret.
    private func randomCommand(selection: NSRange, using random: inout SeededGenerator) -> NotesBlockCommand? {
        guard let block = page.visibleBlocks.randomElement(using: &random) else { return nil }
        let id = block.id
        let people = ["Ada Vale", "Sam Reed"]
        let owner = [nil, "ada-vale", "sam-reed"].randomElement(using: &random)!
        switch Int.random(in: 0..<19, using: &random) {
        case 0: return .mark([.bold, .italic, .underline, .strikethrough, .inlineCode].randomElement(using: &random)!)
        case 1: return .link(["https://example.com/q", "https://example.com/a_(b)"].randomElement(using: &random)!)
        case 2:
            let kind = NotesBlockTypeTarget.allCases.randomElement(using: &random)!
            return random.chance(2) ? .turnInto(id, kind) : .turnSelectionInto(kind)
        case 3: return .makeActionItem(inheritedOwnerSlug: owner)
        case 4:
            return .insertTimestamp(id, NotesTimestampLink(seconds: 720, display: "12:00"),
                                    caret: Int.random(in: 0...block.renderedText.utf16.count, using: &random))
        case 5:
            return .insertBlock(Self.slashChoices.randomElement(using: &random)!, id, playheadSeconds: 720)
        case 6: return .toggleTask(id)
        case 7: return .setOwner(id, owner)
        case 8: return .setDueDate(id, [nil, "2025-10-10"].randomElement(using: &random)!)
        case 9: return .duplicate(id)
        case 10: return .delete(id)
        case 11: return .move(id, NotesBlockInteractions.moveTargets(in: page.document, blockID: id, people: people).randomElement(using: &random)!)
        case 12: return .dropTask(id, ownerSlug: owner, index: Int.random(in: 0...page.document.blocks.count, using: &random))
        case 13: return .color(id, ([nil] + NotesTextColor.allCases.map { $0 }).randomElement(using: &random)!)
        case 14: return .addAnchor(id)
        case 15: return .addTask(after: random.chance(3) ? nil : id, ownerSlug: owner)
        case 16: return .addLine(below: id, "[14:03:20] ")
        case 17:
            guard block.kind == .task, !block.renderedText.isEmpty else { return nil }
            return .editText(id, block.renderedText + " more")
        default:
            guard block.kind != .divider, !block.renderedText.isEmpty else { return nil }
            let part = page.selectedPart(selection)
            let range = part?.block.id == id && (part?.range.length ?? 0) > 0 ? part?.selection : nil
            let asked = (block.renderedText as NSString).substring(with: range ?? NSRange(location: 0, length: block.renderedText.utf16.count))
            // The line can have changed while the answer was written.
            let original = Int.random(in: 0..<3, using: &random) == 0 ? asked + " before" : asked
            return .acceptSuggestion(id, range: range, replacement: ["Better", "Two\nlines", "**Bold** text"].randomElement(using: &random)!, original: original)
        }
    }
}

/// Runs seeds one after another and gathers what failed.
struct NotesPageRandomRun {
    /// Each seed goes on to other notes after this many steps, so the notes stay small and varied.
    static let stepsPerNotes = 40

    private(set) var failures: [String] = []
    private(set) var steps = 0
    private(set) var textSteps = 0
    private(set) var exactSteps = 0
    /// How often the slash menu was used for a slash typed on the page.
    private(set) var slashMenusUsed = 0
    private(set) var actionNames: Set<String> = []

    init(seeds: Range<UInt64>, stepsPerSeed: Int) {
        for seed in seeds {
            var random = SeededGenerator(seed: seed)
            var step = 0
            var failed = false
            while step < stepsPerSeed, !failed { autoreleasepool {
                var run = NotesPageRun(source: NotesRandomText.randomNotes(using: &random))
                for _ in 0..<min(Self.stepsPerNotes, stepsPerSeed - step) {
                    if let problem = run.step(run.randomStep(using: &random)) {
                        failures.append("seed \(seed) step \(step): \(problem)")
                        failed = true
                        break
                    }
                    step += 1
                }
                textSteps += run.textSteps
                exactSteps += run.exactSteps
                slashMenusUsed += run.slashMenusUsed
                actionNames.formUnion(run.actionNames)
            } }
            steps += step
        }
    }

    /// The name of the undo step of every command. A run that never made one of them proves nothing
    /// about it.
    static let knownActions: Set<String> = [
        "Typing", "Bold", "Italic", "Underline", "Strikethrough", "Inline code", "Link", "Turn Into", "Make Action Item",
        "Insert Timestamp", "Insert Block", "Toggle Task", "Change Owner", "Change Due Date", "Duplicate Block", "Delete Block",
        "Move Block", "Move Task", "Color", "Copy Link to Block", "Add Action Item", "Accept Suggestion", "Add Line",
    ]

    var summary: String {
        "\(steps) steps, \(exactSteps) of \(textSteps) text edits showed exactly the expected text, \(failures.count) seeds failed"
    }
}

// MARK: - 5. TIME

/// How long one key and one command take in a long list of lines the editor keeps as their source.
/// Only the stand-alone script asks for it, because it needs an optimized build to say anything.
enum NotesPageTime {
    static let lines = 300
    static let limit: Duration = .milliseconds(50)

    /// Every key and command that takes longer than the limit. A loaded Mac slows single runs down,
    /// so the fastest of five counts.
    static func problems() -> [String] {
        // A tag above the list takes in every line below it, the longest reach an edit can have.
        ["", "<div>", "<details>"].flatMap { tag -> [String] in
            let list = Array(repeating: "- file\\_name is done\n", count: lines).joined()
            var page = NotesBlockPage(document: NotesBlockDocument.parse(list), presentation: .rendered)
            if !tag.isEmpty { page = typing(tag + "\n", at: 0, in: page) }
            let id = page.document.blocks[lines / 2].id
            let end = page.blockRanges[id].map(NSMaxRange) ?? 0
            let name = tag.isEmpty ? "\(lines) lines" : "\(lines) lines below \(tag)"
            return [
                problem("a key in \(name)") { _ = typing("x", at: end, in: page) },
                problem("Duplicate in \(name)") {
                    var copy = page
                    _ = copy.perform(.duplicate(id), selection: NSRange(location: end, length: 0))
                },
            ].compactMap { $0 }
        }
    }

    private static func problem(_ name: String, _ work: () -> Void) -> String? {
        let clock = ContinuousClock()
        let fastest = (0..<5).map { _ in clock.measure(work) }.min() ?? .zero
        return fastest > limit ? "\(name) took \(fastest), more than \(limit)" : nil
    }

    private static func typing(_ text: String, at place: Int, in page: NotesBlockPage) -> NotesBlockPage {
        var page = page
        let range = NSRange(location: place, length: 0)
        let shown = (page.shownText as NSString).replacingCharacters(in: range, with: text)
        _ = page.takeEdit(shown, changes: [NotesTextChange(range: range, insertedText: text)],
                          selection: NSRange(location: place + text.utf16.count, length: 0))
        return page
    }
}
