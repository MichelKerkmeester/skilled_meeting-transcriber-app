// ───────────────────────────────────────────────────────────────
// MODULE: Notes Block Document
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation

// MARK: - 1. INLINE MODEL

/// The inline marks the notes editor understands. Every mark has one canonical delimiter pair so
/// an edited run serializes without ambiguity.
struct NotesInlineStyle: OptionSet, Equatable, Hashable, Sendable {
    let rawValue: UInt16

    static let bold = NotesInlineStyle(rawValue: 1 << 0)
    static let italic = NotesInlineStyle(rawValue: 1 << 1)
    static let underline = NotesInlineStyle(rawValue: 1 << 2)
    static let strikethrough = NotesInlineStyle(rawValue: 1 << 3)
    static let inlineCode = NotesInlineStyle(rawValue: 1 << 4)

    /// The name of a single mark.
    var title: String {
        switch self {
        case .bold: return "Bold"
        case .italic: return "Italic"
        case .underline: return "Underline"
        case .strikethrough: return "Strikethrough"
        case .inlineCode: return "Inline code"
        default: return "Style"
        }
    }
}

struct NotesInlineRun: Equatable, Sendable {
    var text: String
    var styles: NotesInlineStyle
    var link: String?
    var color: String?
}

extension NotesInlineRun {
    /// Whether a character is one of the signs that write this run's marks or its link.
    func reads(_ sign: Character) -> Bool { withoutMarks(readBy: sign) != self }

    /// The run without the marks a character is a sign of.
    func withoutMarks(readBy sign: Character) -> NotesInlineRun {
        var plain = self
        switch sign {
        case "[", "]", "(", ")": plain.link = nil
        case "*": plain.styles.subtract([.bold, .italic])
        case "~": plain.styles.remove(.strikethrough)
        case "`": plain.styles.remove(.inlineCode)
        default: break
        }
        return plain
    }
}

struct NotesInlineSpan: Equatable, Sendable {
    var contentRange: NSRange
    var styles: NotesInlineStyle
    var link: String?
    var color: String?
}

struct NotesInlineAnchor: Equatable, Sendable {
    var offset: Int
    var id: String
}

struct NotesInlineContent: Equatable, Sendable {
    var runs: [NotesInlineRun] = []
    var spans: [NotesInlineSpan] = []
    var anchors: [NotesInlineAnchor] = []
    var containsUnmodeledSyntax: Bool = false

    var plainText: String { runs.map(\.text).joined() }

    var plainUTF16Length: Int {
        runs.reduce(0) { $0 + ($1.text as NSString).length }
    }

    /// Renders the runs with the documented delimiter pairs. Unmodeled constructs never reach
    /// here because their block keeps its exact source slice.
    var canonicalMarkdown: String {
        let orderedAnchors = anchors.sorted { $0.offset < $1.offset }
        var anchorIndex = 0
        var output = ""
        var cursor = 0

        func anchorMarkup(_ anchor: NotesInlineAnchor) -> String {
            "<a id=\"\(anchor.id)\"></a>"
        }

        func render(_ text: String, like run: NotesInlineRun) -> String {
            guard !text.isEmpty else { return "" }
            if let sign = text.firstIndex(where: { run.reads($0) }) {
                // A sign that is part of the text can end the mark or link early, and what follows it
                // would show the signs that close it or leave the page as an address. So they stand
                // around it on both sides, unless the text reads back as it is.
                let whole = NotesInlineRun(text: text, styles: run.styles, link: run.link, color: run.color)
                let markdown = markup(text, like: run)
                if NotesInlineParser.parse(markdown).runs == [whole] { return markdown }
                return render(String(text[..<sign]), like: run) + render(String(text[sign]), like: run.withoutMarks(readBy: text[sign]))
                    + render(String(text[text.index(after: sign)...]), like: run)
            }
            if !run.styles.contains(.inlineCode), !run.styles.isDisjoint(with: [.bold, .italic, .strikethrough]) {
                // These delimiters do not open or close beside a space, so a space at either end
                // of the run moves outside them. Inside, the mark would read back as typed stars.
                let core = text.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !core.isEmpty else {
                    // A link or color on spaces alone still holds its address or name.
                    var plainer = run
                    plainer.styles.subtract([.bold, .italic, .strikethrough])
                    return markup(text, like: plainer)
                }
                if core != text, let range = text.range(of: core) {
                    return String(text[..<range.lowerBound]) + render(core, like: run) + String(text[range.upperBound...])
                }
            }
            return markup(text, like: run)
        }

        func markup(_ text: String, like run: NotesInlineRun) -> String {
            var rendered = text
            if run.styles.contains(.inlineCode) {
                rendered = "`\(rendered)`"
            } else {
                if run.styles.contains(.bold), run.styles.contains(.italic) {
                    rendered = "***\(rendered)***"
                } else if run.styles.contains(.bold) {
                    rendered = "**\(rendered)**"
                } else if run.styles.contains(.italic) {
                    rendered = "*\(rendered)*"
                }
                if run.styles.contains(.strikethrough) {
                    rendered = "~~\(rendered)~~"
                }
                if run.styles.contains(.underline) {
                    rendered = "<u>\(rendered)</u>"
                }
            }
            if let link = run.link {
                rendered = "[\(rendered)](\(link))"
            }
            if let color = run.color {
                rendered = "<span data-color=\"\(color)\">\(rendered)</span>"
            }
            return rendered
        }

        for run in runs {
            let runString = run.text as NSString
            let runLength = runString.length
            var segmentStart = 0
            while anchorIndex < orderedAnchors.count, orderedAnchors[anchorIndex].offset <= cursor + runLength {
                var anchorOffset = max(segmentStart, min(runLength, orderedAnchors[anchorIndex].offset - cursor))
                // An anchor never stands inside a character, because both halves of it would be lost.
                if anchorOffset < runLength { anchorOffset = max(segmentStart, runString.rangeOfComposedCharacterSequence(at: anchorOffset).location) }
                if anchorOffset > segmentStart {
                    let piece = runString.substring(with: NSRange(location: segmentStart, length: anchorOffset - segmentStart))
                    output += render(piece, like: run)
                    segmentStart = anchorOffset
                }
                output += anchorMarkup(orderedAnchors[anchorIndex])
                anchorIndex += 1
            }
            if segmentStart < runLength {
                let piece = runString.substring(with: NSRange(location: segmentStart, length: runLength - segmentStart))
                output += render(piece, like: run)
            }
            cursor += runLength
        }
        while anchorIndex < orderedAnchors.count {
            output += anchorMarkup(orderedAnchors[anchorIndex])
            anchorIndex += 1
        }
        return output
    }
}

// MARK: - 2. INLINE PARSER

enum NotesInlineParser {
    private static let colorPrefix = "<span data-color=\""

    static func parse(_ source: String) -> NotesInlineContent {
        var content = NotesInlineContent()
        let text = source as NSString
        parse(text, range: NSRange(location: 0, length: text.length), styles: [], link: nil, color: nil, into: &content)
        return content
    }

    /// The parsed text, or nil when it holds syntax the editor does not model and so has to show
    /// and save as it stands.
    static func parseModeled(_ source: String) -> NotesInlineContent? {
        let content = parse(source)
        return content.containsUnmodeledSyntax ? nil : content
    }

    /// The parsed text in a form that saves and loads back as itself, with every mark closed on the
    /// line it opened on. Loose signs beside a mark can pair up another way once the marks are
    /// written out, so the text is read until it holds.
    static func parseSettled(_ source: String) -> NotesInlineContent {
        var content = parse(source).closingMarksAtLineEnds
        var markdown = source
        for _ in 0..<4 {
            let written = content.canonicalMarkdown
            guard written != markdown else { break }
            markdown = written
            content = parse(written).closingMarksAtLineEnds
        }
        return content
    }

    private static func parse(
        _ source: NSString,
        range: NSRange,
        styles: NotesInlineStyle,
        link: String?,
        color: String?,
        into content: inout NotesInlineContent
    ) {
        let limit = NSMaxRange(range)
        var index = range.location
        var buffer = ""

        func flush() {
            appendRun(buffer, styles: styles, link: link, color: color, into: &content)
            buffer = ""
        }

        while index < limit {
            let unit = source.character(at: index)

            // Backslash escapes and hard breaks stay unmodeled so their slice is never rewritten.
            if unit == 92 {
                if index + 1 < limit {
                    let next = source.character(at: index + 1)
                    if next == 10 || next == 13 || isASCIIPunctuation(next) {
                        content.containsUnmodeledSyntax = true
                    }
                } else {
                    content.containsUnmodeledSyntax = true
                }
                buffer += source.substring(with: NSRange(location: index, length: 1))
                index += 1
                continue
            }

            // An image is unmodeled inline syntax and keeps its source slice.
            if unit == 33, index + 1 < limit, source.character(at: index + 1) == 91 {
                if let end = imageEnd(source, from: index, limit: limit) {
                    content.containsUnmodeledSyntax = true
                    buffer += source.substring(with: NSRange(location: index, length: end - index))
                    index = end
                    continue
                }
            }

            // Angle bracket tokens cover anchors, underline, color and raw tags.
            if unit == 60 {
                if hasPrefix("<a id=\"", in: source, at: index, limit: limit),
                   let close = find("\"></a>", in: source, from: index + 7, limit: limit),
                   case let identifier = source.substring(with: NSRange(location: index + 7, length: close.location - (index + 7))),
                   isAttributeValue(identifier) {
                    flush()
                    content.anchors.append(NotesInlineAnchor(offset: utf16Length(of: content.runs), id: identifier))
                    index = NSMaxRange(close)
                    continue
                }
                if hasPrefix("<u>", in: source, at: index, limit: limit),
                   let close = find("</u>", in: source, from: index + 3, limit: limit) {
                    flush()
                    let inner = NSRange(location: index + 3, length: close.location - (index + 3))
                    let spanStyles = styles.union(.underline)
                    content.spans.append(NotesInlineSpan(contentRange: inner, styles: spanStyles, link: link, color: color))
                    parse(source, range: inner, styles: spanStyles, link: link, color: color, into: &content)
                    index = NSMaxRange(close)
                    continue
                }
                if hasPrefix(colorPrefix, in: source, at: index, limit: limit),
                   let quoteClose = find("\">", in: source, from: index + (colorPrefix as NSString).length, limit: limit),
                   let spanClose = find("</span>", in: source, from: NSMaxRange(quoteClose), limit: limit),
                   case let nameStart = index + (colorPrefix as NSString).length,
                   case let colorName = source.substring(with: NSRange(location: nameStart, length: quoteClose.location - nameStart)),
                   isAttributeValue(colorName) {
                    let inner = NSRange(location: NSMaxRange(quoteClose), length: spanClose.location - NSMaxRange(quoteClose))
                    flush()
                    content.spans.append(NotesInlineSpan(contentRange: inner, styles: styles, link: link, color: colorName))
                    parse(source, range: inner, styles: styles, link: link, color: colorName, into: &content)
                    index = NSMaxRange(spanClose)
                    continue
                }
                if index + 1 < limit, isTagStart(source.character(at: index + 1)) {
                    content.containsUnmodeledSyntax = true
                }
                buffer += "<"
                index += 1
                continue
            }

            // Inline code content stays literal between single backticks.
            if unit == 96 {
                if let close = find("`", in: source, from: index + 1, limit: limit), close.location > index + 1 {
                    flush()
                    let inner = NSRange(location: index + 1, length: close.location - (index + 1))
                    let innerText = source.substring(with: inner)
                    let spanStyles = styles.union(.inlineCode)
                    content.spans.append(NotesInlineSpan(contentRange: inner, styles: spanStyles, link: link, color: color))
                    appendRun(innerText, styles: spanStyles, link: link, color: color, into: &content)
                    index = NSMaxRange(close)
                    continue
                }
            }

            // Combined bold and italic uses the triple star delimiter.
            if unit == 42, index + 2 < limit, hasPrefix("***", in: source, at: index, limit: limit) {
                if let close = find("***", in: source, from: index + 3, limit: limit), close.location > index + 3 {
                    flush()
                    let inner = NSRange(location: index + 3, length: close.location - (index + 3))
                    let spanStyles = styles.union([.bold, .italic])
                    content.spans.append(NotesInlineSpan(contentRange: inner, styles: spanStyles, link: link, color: color))
                    parse(source, range: inner, styles: spanStyles, link: link, color: color, into: &content)
                    index = NSMaxRange(close)
                    continue
                }
            }

            // Strong emphasis wraps its inner range recursively.
            if unit == 42, index + 1 < limit, source.character(at: index + 1) == 42 {
                if let close = find("**", in: source, from: index + 2, limit: limit),
                   close.location > index + 2,
                   !isWhitespace(source.character(at: index + 2)),
                   !isWhitespace(source.character(at: close.location - 1)) {
                    flush()
                    let inner = NSRange(location: index + 2, length: close.location - (index + 2))
                    let spanStyles = styles.union(.bold)
                    content.spans.append(NotesInlineSpan(contentRange: inner, styles: spanStyles, link: link, color: color))
                    parse(source, range: inner, styles: spanStyles, link: link, color: color, into: &content)
                    index = NSMaxRange(close)
                    continue
                }
            }

            // Strikethrough uses a double tilde pair.
            if unit == 126, index + 1 < limit, source.character(at: index + 1) == 126 {
                if let close = find("~~", in: source, from: index + 2, limit: limit),
                   close.location > index + 2,
                   !isWhitespace(source.character(at: index + 2)),
                   !isWhitespace(source.character(at: close.location - 1)) {
                    flush()
                    let inner = NSRange(location: index + 2, length: close.location - (index + 2))
                    let spanStyles = styles.union(.strikethrough)
                    content.spans.append(NotesInlineSpan(contentRange: inner, styles: spanStyles, link: link, color: color))
                    parse(source, range: inner, styles: spanStyles, link: link, color: color, into: &content)
                    index = NSMaxRange(close)
                    continue
                }
            }

            // Emphasis uses a single star pair with no space inside the delimiters.
            if unit == 42 {
                if let close = find("*", in: source, from: index + 1, limit: limit),
                   close.location > index + 1,
                   !isWhitespace(source.character(at: index + 1)),
                   !isWhitespace(source.character(at: close.location - 1)) {
                    flush()
                    let inner = NSRange(location: index + 1, length: close.location - (index + 1))
                    let spanStyles = styles.union(.italic)
                    content.spans.append(NotesInlineSpan(contentRange: inner, styles: spanStyles, link: link, color: color))
                    parse(source, range: inner, styles: spanStyles, link: link, color: color, into: &content)
                    index = NSMaxRange(close)
                    continue
                }
            }

            // A link label parses recursively while the destination stays raw text.
            if unit == 91 {
                // The bracket next to the text opens the link, so a loose one before it stays text.
                if let closeBracket = find("]", in: source, from: index + 1, limit: limit),
                   closeBracket.location + 1 < limit, find("[", in: source, from: index + 1, limit: closeBracket.location) == nil,
                   source.character(at: closeBracket.location + 1) == 40,
                   let closeParen = find(")", in: source, from: closeBracket.location + 2, limit: limit) {
                    let destination = source.substring(
                        with: NSRange(location: closeBracket.location + 2, length: closeParen.location - (closeBracket.location + 2))
                    )
                    let labelRange = NSRange(location: index + 1, length: closeBracket.location - (index + 1))
                    // A link without a text to click would leave the page with its address.
                    if isAddress(destination), !parse(source.substring(with: labelRange)).runs.isEmpty {
                        flush()
                        content.spans.append(NotesInlineSpan(contentRange: labelRange, styles: styles, link: destination, color: color))
                        parse(source, range: labelRange, styles: styles, link: destination, color: color, into: &content)
                        index = NSMaxRange(closeParen)
                        continue
                    }
                }
            }

            let characterRange = source.rangeOfComposedCharacterSequence(at: index)
            let bounded = NSIntersectionRange(characterRange, NSRange(location: index, length: limit - index))
            if bounded.length > 0 {
                buffer += source.substring(with: bounded)
                index = NSMaxRange(bounded)
            } else {
                buffer += source.substring(with: NSRange(location: index, length: 1))
                index += 1
            }
        }
        flush()
    }

    private static func appendRun(
        _ text: String,
        styles: NotesInlineStyle,
        link: String?,
        color: String?,
        into content: inout NotesInlineContent
    ) {
        guard !text.isEmpty else { return }
        if let last = content.runs.indices.last {
            let existing = content.runs[last]
            if existing.styles == styles, existing.link == link, existing.color == color {
                content.runs[last].text += text
                return
            }
        }
        content.runs.append(NotesInlineRun(text: text, styles: styles, link: link, color: color))
    }

    private static func utf16Length(of runs: [NotesInlineRun]) -> Int {
        runs.reduce(0) { $0 + ($1.text as NSString).length }
    }

    private static func hasPrefix(_ literal: String, in source: NSString, at index: Int, limit: Int) -> Bool {
        let length = (literal as NSString).length
        guard index >= 0, index + length <= limit else { return false }
        return source.substring(with: NSRange(location: index, length: length)) == literal
    }

    private static func find(_ literal: String, in source: NSString, from start: Int, limit: Int) -> NSRange? {
        guard start <= limit else { return nil }
        let range = source.range(of: literal, options: [], range: NSRange(location: start, length: limit - start))
        return range.location == NSNotFound ? nil : range
    }

    private static func isWhitespace(_ unit: unichar) -> Bool {
        unit == 32 || unit == 9 || unit == 10 || unit == 13
    }

    private static func isASCIIPunctuation(_ unit: unichar) -> Bool {
        switch unit {
        case 33, 34, 35, 36, 37, 38, 39, 40, 41, 42, 43, 44, 45, 46, 47,
             58, 59, 60, 61, 62, 63, 64, 91, 92, 93, 94, 95, 96, 123, 124, 125, 126:
            return true
        default:
            return false
        }
    }

    private static func isTagStart(_ unit: unichar) -> Bool {
        (unit >= 65 && unit <= 90) || (unit >= 97 && unit <= 122) || unit == 47 || unit == 33 || unit == 63
    }

    /// Whether the text between the quotes of a tag is its value. A tag left open further up would
    /// otherwise take in all the text up to the next one, which then leaves the page.
    private static func isAttributeValue(_ text: String) -> Bool {
        !text.isEmpty && !text.contains { "\"<>".contains($0) || $0.isWhitespace }
    }

    /// Whether the text in a link's brackets is an address. One never runs over a line break, into
    /// the next link or past a space, except for a title in quotes behind it. Anything else would
    /// leave the page as part of a link nobody made.
    private static func isAddress(_ text: String) -> Bool {
        guard !text.isEmpty, !text.utf16.contains(10), !text.contains("](") else { return false }
        guard !text.hasPrefix("<"), let space = text.firstIndex(where: \.isWhitespace) else { return true }
        return text[space...].first { !$0.isWhitespace }.map { "\"'".contains($0) } ?? false
    }

    private static func imageEnd(_ source: NSString, from start: Int, limit: Int) -> Int? {
        guard let bracketClose = find("](", in: source, from: start + 2, limit: limit),
              let closeParen = find(")", in: source, from: NSMaxRange(bracketClose), limit: limit) else { return nil }
        return NSMaxRange(closeParen)
    }
}

// MARK: - 3. TASK METADATA

enum NotesClock {
    /// The seconds of a clock such as 03:45 or 1:02:05, or nil when the text is no clock.
    static func seconds(_ token: String) -> TimeInterval? {
        let parts = token.split(separator: ":", omittingEmptySubsequences: false)
        guard parts.count == 2 || parts.count == 3 else { return nil }
        var values: [Int] = []
        for part in parts {
            guard part.count <= 2, part.allSatisfy(\.isNumber), let value = Int(part) else { return nil }
            values.append(value)
        }
        if values.count == 2 {
            guard values[1] < 60 else { return nil }
            return TimeInterval(values[0] * 60 + values[1])
        }
        guard values[1] < 60, values[2] < 60 else { return nil }
        return TimeInterval(values[0] * 3600 + values[1] * 60 + values[2])
    }
}

struct NotesTimestampLink: Equatable, Sendable {
    let seconds: Int
    let display: String

    var markdown: String { "[\(display)](#t=\(seconds))" }

    static func format(seconds: Int) -> String {
        let clamped = max(0, seconds)
        return String(format: "%02d:%02d", clamped / 60, clamped % 60)
    }

    static func parse(label: String, destination: String) -> NotesTimestampLink? {
        guard destination.hasPrefix("#t="), let seconds = Int(destination.dropFirst(3)), seconds >= 0 else { return nil }
        let parts = label.split(separator: ":", omittingEmptySubsequences: false)
        guard parts.count == 2 || parts.count == 3, parts.allSatisfy({ !$0.isEmpty && $0.allSatisfy(\.isNumber) }) else { return nil }
        return NotesTimestampLink(seconds: seconds, display: label)
    }
}

struct NotesTaskMetadata: Equatable, Sendable {
    var isChecked: Bool = false
    var ownerSlug: String?
    var dueDate: String?
    var timestamp: NotesTimestampLink?

    var suffix: String {
        var parts: [String] = []
        if let ownerSlug { parts.append("@owner(\(ownerSlug))") }
        if let dueDate { parts.append("@due(\(dueDate))") }
        if let timestamp { parts.append(timestamp.markdown) }
        return parts.joined(separator: " ")
    }

    static func isValidOwnerSlug(_ slug: String) -> Bool {
        !slug.isEmpty && slug.allSatisfy { ($0 >= "a" && $0 <= "z") || ($0 >= "0" && $0 <= "9") || $0 == "-" }
    }

    static func isValidDueDate(_ value: String) -> Bool {
        let parts = value.split(separator: "-", omittingEmptySubsequences: false)
        guard parts.count == 3, parts[0].count == 4, parts[1].count == 2, parts[2].count == 2 else { return false }
        return parts.allSatisfy { $0.allSatisfy(\.isNumber) }
    }

    static func slug(for name: String) -> String {
        var output = ""
        var pendingDash = false
        for character in name.lowercased() {
            if (character >= "a" && character <= "z") || (character >= "0" && character <= "9") {
                if pendingDash, !output.isEmpty { output.append("-") }
                output.append(character)
                pendingDash = false
            } else {
                pendingDash = true
            }
        }
        return output
    }

    static func displayName(for slug: String, people: [String]) -> String {
        if let person = people.first(where: { Self.slug(for: $0) == slug }) { return person }
        return slug.split(separator: "-").map { $0.prefix(1).uppercased() + $0.dropFirst() }.joined(separator: " ")
    }

    /// Splits trailing metadata tokens from the visible task body. Tokens in the middle of the
    /// text are left alone because they are ordinary prose. So is a token the task has no place
    /// for, such as a second owner or a date that is no date, because a detail that is neither
    /// kept nor shown would be lost with the next edit.
    static func parseTaskContent(_ rawContent: String) -> (body: String, metadata: NotesTaskMetadata) {
        var remaining = rawContent.trimmingCharacters(in: .whitespaces)
        var metadata = NotesTaskMetadata()
        while true {
            if metadata.ownerSlug == nil, let owner = trailingToken("@owner(", in: remaining), isValidOwnerSlug(owner.value) {
                metadata.ownerSlug = owner.value
                remaining = owner.before
            } else if metadata.dueDate == nil, let due = trailingToken("@due(", in: remaining), isValidDueDate(due.value) {
                metadata.dueDate = due.value
                remaining = due.before
            } else if metadata.timestamp == nil, let time = trailingTimestamp(in: remaining) {
                metadata.timestamp = time.link
                remaining = time.before
            } else {
                return (remaining, metadata)
            }
        }
    }

    private static func trailingToken(_ prefix: String, in text: String) -> (value: String, before: String)? {
        guard text.hasSuffix(")"), let start = text.range(of: prefix, options: .backwards) else { return nil }
        let before = text[..<start.lowerBound]
        guard before.isEmpty || before.last?.isWhitespace == true else { return nil }
        let value = String(text[start.upperBound...].dropLast())
        guard !value.isEmpty, !value.contains(where: \.isWhitespace) else { return nil }
        return (value, String(before).trimmingCharacters(in: .whitespaces))
    }

    private static func trailingTimestamp(in text: String) -> (link: NotesTimestampLink, before: String)? {
        guard text.hasSuffix(")"), let marker = text.range(of: "](#t=", options: .backwards),
              let openBracket = text[..<marker.lowerBound].lastIndex(of: "[") else { return nil }
        let label = String(text[text.index(after: openBracket)..<marker.lowerBound])
        let digits = String(text[marker.upperBound...].dropLast())
        guard !digits.isEmpty, digits.allSatisfy(\.isNumber) else { return nil }
        let before = text[..<openBracket]
        // The link is written back from its parts, so it is a detail only when that gives the same text.
        guard before.isEmpty || before.last?.isWhitespace == true,
              let link = NotesTimestampLink.parse(label: label, destination: "#t=\(digits)"),
              String(link.seconds) == digits else { return nil }
        return (link, String(before).trimmingCharacters(in: .whitespaces))
    }
}

// MARK: - 4. BLOCK MODEL

enum NotesOpaqueReason: String, Equatable, Sendable, CaseIterable {
    case unmodeledInline
    case setextHeading
    case table
    case deepHeading
    case nestedList
    case looseList
    case rawHTML
    case thematicBreak
}

enum NotesBlockKind: Equatable, Sendable {
    case paragraph
    case heading(level: Int)
    case bulletedList
    case numberedList
    case task
    case quote
    case callout
    case divider
    case codeBlock
    case toggle
    case opaque(NotesOpaqueReason)

    var isModeled: Bool {
        if case .opaque = self { return false }
        return true
    }

    var identifier: String {
        switch self {
        case .paragraph: return "paragraph"
        case .heading(let level): return "heading\(level)"
        case .bulletedList: return "bulletedList"
        case .numberedList: return "numberedList"
        case .task: return "task"
        case .quote: return "quote"
        case .callout: return "callout"
        case .divider: return "divider"
        case .codeBlock: return "codeBlock"
        case .toggle: return "toggle"
        case .opaque(let reason): return "opaque.\(reason.rawValue)"
        }
    }
}

enum NotesBlockAccessibilityRole: String, Equatable, Sendable {
    case heading
    case paragraph
    case listItem
    case task
    case quote
    case callout
    case code
    case toggle
    case divider
    case text
}

enum NotesListMarker: Equatable, Sendable {
    case bullet(Character)
    case numbered(number: Int, delimiter: Character)
}

struct NotesCodePayload: Equatable, Sendable {
    var fence: String
    var info: String
    var bodyLines: [String]
    var closingFenceLine: String?

    var bodyText: String { bodyLines.joined(separator: "\n") }

    mutating func close() { closingFenceLine = closingFenceLine ?? fence }

    /// Closes a fence that a line of text opened. What stands beside its signs is text and no
    /// language, so it becomes the first line of the code and stays on the page.
    mutating func closeAroundText() {
        close()
        let beside = info.trimmingCharacters(in: .whitespaces)
        info = ""
        if !beside.isEmpty || bodyLines.isEmpty { bodyLines.insert(beside, at: 0) }
    }
}

/// A toggle always stands open on the page: its summary is the first line and its body the lines
/// below it, so no edit can reach text the reader does not see.
struct NotesTogglePayload: Equatable, Sendable {
    /// The `<details>` line as it was read, with any attribute it holds.
    var opening = "<details>"
    var summary: String
    var bodyLines: [String]

    var body: String { bodyLines.joined(separator: "\n") }
    var displayText: String { ([summary] + bodyLines).joined(separator: "\n") }

    mutating func setDisplayText(_ text: String) {
        let lines = text.components(separatedBy: "\n")
        summary = lines[0]
        bodyLines = Array(lines.dropFirst())
    }
}

struct NotesBlock: Equatable, Sendable, Identifiable {
    let id: UUID
    var kind: NotesBlockKind
    var source: String
    var trailingTerminator: String
    var text: String
    var inline: NotesInlineContent?
    var task: NotesTaskMetadata?
    var listMarker: NotesListMarker?
    var calloutKind: String?
    var code: NotesCodePayload?
    var toggle: NotesTogglePayload?
    var isDirty: Bool = false

    var accessibilityRole: NotesBlockAccessibilityRole {
        switch kind {
        case .paragraph: return .paragraph
        case .heading: return .heading
        case .bulletedList, .numberedList: return .listItem
        case .task: return .task
        case .quote: return .quote
        case .callout: return .callout
        case .codeBlock: return .code
        case .toggle: return .toggle
        case .divider: return .divider
        case .opaque: return .text
        }
    }

    var plainText: String {
        switch kind {
        case .task:
            return task == nil ? text : text
        case .toggle:
            return toggle?.displayText ?? text
        default:
            return inline?.plainText ?? text
        }
    }

    var accessibilityLabel: String {
        switch kind {
        case .heading(let level):
            return "Heading \(level), \(plainText)"
        case .paragraph, .opaque:
            return plainText
        case .bulletedList:
            return "Bullet, \(plainText)"
        case .numberedList:
            return "Numbered, \(plainText)"
        case .task:
            let state = (task?.isChecked ?? false) ? "checked" : "unchecked"
            var parts = ["Task, \(state), \(plainText)"]
            if let owner = task?.ownerSlug { parts.append("owner \(owner)") }
            if let due = task?.dueDate { parts.append("due \(due)") }
            if let timestamp = task?.timestamp { parts.append("timestamp \(timestamp.display)") }
            return parts.joined(separator: ", ")
        case .quote:
            return "Quote, \(plainText)"
        case .callout:
            return "Callout, \(plainText)"
        case .codeBlock:
            return "Code, \(plainText)"
        case .toggle:
            return "Toggle, \(plainText)"
        case .divider:
            return "Divider"
        }
    }

    /// The text the editor's single text view draws for this block. Block markers live in the
    /// model; inline delimiter characters stay in the editable text so editing never shifts the
    /// caret while a mark is typed.
    var displayText: String {
        switch kind {
        case .paragraph, .heading, .bulletedList, .numberedList, .quote, .callout:
            return text
        case .task:
            var value = text
            let suffix = task?.suffix ?? ""
            if !suffix.isEmpty { value += " " + suffix }
            return value
        case .divider:
            return text.isEmpty ? "---" : text
        case .codeBlock:
            return code?.bodyText ?? ""
        case .toggle, .opaque:
            return sourceLines
        }
    }

    /// The source without its line ending, with line feeds between its lines. The text view and
    /// every edit read lines by line feeds alone, whatever ending the notes were stored with.
    var sourceLines: String {
        String(source.dropLast(trailingTerminator.count)).withLineEnding("\n")
    }

    /// Takes edited text as the source, written with the line ending the notes are stored with. The
    /// other fields are read from it again, so none of them still holds the text from the load.
    mutating func setSourceLines(_ lines: String, lineEnding: String) {
        source = lines.withLineEnding(lineEnding) + trailingTerminator
        isDirty = false
        let own = NotesBlockDocument.parse(lines).blocks
        text = own.count == 1 ? own[0].text : lines
        if case .opaque = kind {
            kind = .opaque(.unmodeledInline)
            if own.count == 1, case .opaque = own[0].kind { kind = own[0].kind }
        }
        task = own.count == 1 ? own[0].task : nil
        inline = nil
    }

    /// Whether a load goes on reading plain lines below this block as part of it.
    var runsOn: Bool {
        switch kind {
        case .paragraph, .opaque: return true
        // Another tag in a toggle leaves it open, and its lines then run on like any other tag.
        case .toggle: return renderedText.lowercased().contains("details")
        // Only the first line belongs to the marker, and a tag can stand on a line under it.
        case .heading, .bulletedList, .numberedList, .task: return renderedText.contains("\n")
        default: return false
        }
    }

    /// The lines a load reads for the block, each with its line ending.
    fileprivate var loadedSource: String {
        let source = serializedSource(lineEnding: "\n").withLineEnding("\n")
        return source.endsWithLineFeed ? source : source + "\n"
    }

    /// A list item or heading on one line. It ends with its line and never belongs to the block
    /// above it, so two of them always load apart.
    fileprivate var isMarkedLine: Bool {
        let source = loadedSource
        return source.firstIndex(of: "\n") == source.index(before: source.endIndex) && NotesBlockDocument.beginsMarkedLine(String(source.dropLast()))
    }

    fileprivate var isOpenToggle: Bool {
        kind == .opaque(.rawHTML) && source.trimmingCharacters(in: .whitespaces).lowercased().hasPrefix("<details")
    }

    func serializedSource(lineEnding: String) -> String {
        guard isDirty, kind.isModeled else { return source }
        return renderFromModel(lineEnding: lineEnding)
    }

    func canonicalRenderedSource(lineEnding: String) -> String {
        guard kind.isModeled else { return source }
        return renderFromModel(lineEnding: lineEnding)
    }

    private func renderFromModel(lineEnding: String) -> String {
        var lines: [String] = []
        switch kind {
        case .paragraph:
            let content = inline?.canonicalMarkdown ?? text
            lines = content.components(separatedBy: "\n")
        case .heading(let level):
            var content = (inline?.canonicalMarkdown ?? text).components(separatedBy: "\n")
            // Signs at the end of a heading line close it and are not text, so a heading that ends
            // in them gets a closing sign of its own.
            if content[0].range(of: #"\s#+\s*$"#, options: .regularExpression) != nil { content[0] += " #" }
            lines = [String(repeating: "#", count: max(1, min(level, 3))) + " " + content[0]] + content.dropFirst()
        case .bulletedList:
            let marker: Character = {
                if case .bullet(let character) = listMarker { return character }
                return "-"
            }()
            lines = ["\(marker) \(inline?.canonicalMarkdown ?? text)"]
        case .numberedList:
            var number = 1
            var delimiter: Character = "."
            if case .numbered(let value, let mark) = listMarker {
                number = value
                delimiter = mark
            }
            // A number written as 007 keeps its form while it is the same number.
            let written = String(source.prefix { $0.isASCII && $0.isNumber })
            let label = Int(written) == number ? written : String(number)
            lines = ["\(label)\(delimiter) \(inline?.canonicalMarkdown ?? text)"]
        case .task:
            var marker: Character = "-"
            if case .bullet(let character) = listMarker { marker = character }
            let state = (task?.isChecked ?? false) ? "x" : " "
            lines = ["\(marker) [\(state)] \(taskMarkdown)"]
        case .quote:
            lines = contentMarkdown.components(separatedBy: "\n").map { $0.isEmpty ? ">" : "> \($0)" }
        case .callout:
            lines = ["> [!\(calloutKind ?? "NOTE")]"]
            if !contentMarkdown.isEmpty {
                lines += contentMarkdown.components(separatedBy: "\n").map { $0.isEmpty ? ">" : "> \($0)" }
            }
        case .divider:
            lines = [text.isEmpty ? "---" : text]
        case .codeBlock:
            guard let payload = code else { return source }
            // A line of code that looks like the fence would end the block early, so the fence grows.
            var fence = payload.fence
            while let sign = fence.first, payload.bodyLines.contains(where: { NotesBlockDocument.isClosingFence($0, marker: fence) }) {
                fence.append(sign)
            }
            lines = [fence + payload.info] + payload.bodyLines
            if let closing = payload.closingFenceLine { lines.append(fence == payload.fence ? closing : fence) }
        case .toggle:
            guard let payload = toggle else { return source }
            lines = [payload.opening, "<summary>\(payload.summary)</summary>"]
            if !payload.bodyLines.allSatisfy(\.isEmpty) { lines += [""] + payload.bodyLines }
            lines.append("</details>")
        case .opaque:
            return source
        }
        return lines.joined(separator: "\n").withLineEnding(lineEnding) + trailingTerminator
    }
}

// MARK: - 5. TASK VIEWS

struct NotesTaskProgress: Equatable, Sendable {
    var completed: Int
    var total: Int

    var fraction: Double { total == 0 ? 0 : Double(completed) / Double(total) }
    var label: String { "\(completed) of \(total) complete" }
}

struct NotesTaskItem: Equatable, Identifiable, Sendable {
    let blockID: UUID
    let index: Int
    let text: String
    let isChecked: Bool
    let ownerSlug: String?
    let dueDate: String?
    let timestamp: NotesTimestampLink?
    let inline: NotesInlineContent?

    var id: UUID { blockID }
}

struct NotesOwnerGroup: Equatable, Identifiable, Sendable {
    let slug: String?
    let displayName: String
    let tasks: [NotesTaskItem]

    var id: String { slug ?? "__unassigned__" }

    var progress: NotesTaskProgress {
        NotesTaskProgress(completed: tasks.filter(\.isChecked).count, total: tasks.count)
    }
}

// MARK: - 6. DOCUMENT

struct NotesBlockDocument: Equatable, Sendable {
    var blocks: [NotesBlock]
    var prefix: String
    var gaps: [String]
    var suffix: String
    let lineEnding: String

    init(source: String) {
        self = Self.parse(source)
    }

    init(blocks: [NotesBlock], prefix: String, gaps: [String], suffix: String, lineEnding: String) {
        self.blocks = blocks
        self.prefix = prefix
        self.gaps = gaps
        self.suffix = suffix
        self.lineEnding = lineEnding
    }

    var isEmpty: Bool { blocks.isEmpty }

    func serialized() -> String {
        guard !blocks.isEmpty else { return prefix + suffix }
        var output = prefix
        for (index, block) in blocks.enumerated() {
            output += block.serializedSource(lineEnding: lineEnding)
            if index < gaps.count { output += gaps[index] }
        }
        return output + suffix
    }

    /// Renders every modeled block from its parsed fields and leaves opaque blocks as their
    /// exact source slice. Used to measure how much of the mapped surface is truly modeled.
    func canonicalRendered() -> String {
        guard !blocks.isEmpty else { return prefix + suffix }
        var output = prefix
        for (index, block) in blocks.enumerated() {
            output += block.canonicalRenderedSource(lineEnding: lineEnding)
            if index < gaps.count { output += gaps[index] }
        }
        return output + suffix
    }

    func blockIndex(id: UUID) -> Int? {
        blocks.firstIndex { $0.id == id }
    }

    func taskItems() -> [NotesTaskItem] {
        blocks.enumerated().compactMap { index, block in
            guard case .task = block.kind, let metadata = block.task else { return nil }
            return NotesTaskItem(
                blockID: block.id,
                index: index,
                text: block.plainText,
                isChecked: metadata.isChecked,
                ownerSlug: metadata.ownerSlug,
                dueDate: metadata.dueDate,
                timestamp: metadata.timestamp,
                inline: block.inline
            )
        }
    }

    func taskProgress() -> NotesTaskProgress {
        let tasks = taskItems()
        var completed = tasks.filter(\.isChecked).count
        var total = tasks.count
        // A task nested under another item is read only in the note, but it is still a task of
        // the note, so the count above the list includes it.
        for block in blocks where block.kind == .opaque(.nestedList) {
            guard let items = NotesNestedList.items(in: block.sourceLines) else { continue }
            for item in items {
                if case .task(let metadata) = item.mark {
                    total += 1
                    if metadata.isChecked { completed += 1 }
                }
            }
        }
        return NotesTaskProgress(completed: completed, total: total)
    }

    func ownerGroups(people: [String]) -> [NotesOwnerGroup] {
        let tasks = taskItems()
        var slugs: [String?] = []
        var seen = Set<String>()
        for person in people {
            let slug = NotesTaskMetadata.slug(for: person)
            guard tasks.contains(where: { $0.ownerSlug == slug }) else { continue }
            if seen.insert(slug).inserted { slugs.append(slug) }
        }
        for task in tasks {
            let slug = task.ownerSlug
            let key = slug ?? "__unassigned__"
            if seen.insert(key).inserted { slugs.append(slug) }
        }
        return slugs.map { slug in
            let grouped = tasks.filter { $0.ownerSlug == slug }
            let name: String
            if let slug {
                name = NotesTaskMetadata.displayName(for: slug, people: people)
            } else {
                name = "Unassigned"
            }
            return NotesOwnerGroup(slug: slug, displayName: name, tasks: grouped)
        }
    }

    static func parse(_ loaded: String) -> NotesBlockDocument {
        let source = loaded.droppingNullCharacters
        let ns = source as NSString
        let lines = SourceLine.split(ns)
        guard !lines.isEmpty else {
            return NotesBlockDocument(blocks: [], prefix: source, gaps: [], suffix: "", lineEnding: "\n")
        }
        let lineEnding = lines.first(where: { !$0.terminator.isEmpty })?.terminator ?? "\n"
        var blocks: [NotesBlock] = []
        var blockStarts: [Int] = []
        var blockEnds: [Int] = []

        var index = 0
        while index < lines.count {
            if lines[index].isBlank {
                index += 1
                continue
            }
            let start = index
            let built = buildBlock(lines: lines, at: index)
            let block = built.block
            blocks.append(block)
            blockStarts.append(start)
            blockEnds.append(built.endIndex)
            index = built.endIndex
        }

        guard !blocks.isEmpty else {
            return NotesBlockDocument(blocks: [], prefix: source, gaps: [], suffix: "", lineEnding: lineEnding)
        }

        let starts = blockStarts.map { lines[$0].fullRange.location }
        let ends = blockEnds.map { NSMaxRange(lines[$0 - 1].fullRange) }
        let prefix = ns.substring(with: NSRange(location: 0, length: starts[0]))
        var gaps: [String] = []
        for position in 0..<(blocks.count - 1) {
            let gapRange = NSRange(location: ends[position], length: starts[position + 1] - ends[position])
            gaps.append(ns.substring(with: gapRange))
        }
        let suffixLength = ns.length - ends[blocks.count - 1]
        let suffix = ns.substring(with: NSRange(location: ends[blocks.count - 1], length: max(0, suffixLength)))
        return NotesBlockDocument(blocks: blocks, prefix: prefix, gaps: gaps, suffix: suffix, lineEnding: lineEnding)
    }

    /// Puts a blank line between blocks that an edit brought together and a load would read as other
    /// blocks: two quotes, a table beside a line of text, or a tag above a task.
    ///
    /// One pass goes down the lines without a gap. `above` holds what can still take in the next
    /// line, most often nothing, so a long list costs one look at each line and not a new reading of
    /// all lines above it.
    mutating func separateMergingBlocks(in indices: Range<Int>? = nil) {
        let first = max(0, indices?.lowerBound ?? 0)
        var end = min(indices?.upperBound ?? gaps.count, gaps.count)
        // A tag above lines of text reaches as far down as those lines go.
        while end < gaps.count, end > 0, gaps[end - 1].isEmpty, blocks[end].runsOn { end += 1 }
        end = min(end, blocks.count - 1)
        guard first < end else { return }
        var start = first
        while start > 0, gaps[start - 1].isEmpty, blocks[start - 1].runsOn, blocks[start].runsOn { start -= 1 }
        var above: OpenText?
        for index in start..<end {
            let upper = blocks[index], lower = blocks[index + 1]
            if above != nil, !(upper.runsOn && blocks[index - 1].runsOn) { above = nil }
            guard gaps[index].isEmpty else {
                above = nil
                continue
            }
            if above == nil, upper.isMarkedLine, lower.isMarkedLine { continue }
            let open = above ?? OpenText(text: upper.loadedSource)
            let other = lower.loadedSource
            let one = open.text(beside: other)
            let joined = Self.parse(one + other)
            if index >= first, Self.merges(upper, lower, one: one, other: other, joined: joined) {
                gaps[index] = lineEnding
                above = nil
            } else {
                above = open.adding(other, joined: joined)
            }
        }
    }

    private static func merges(_ upper: NotesBlock, _ lower: NotesBlock, one: String, other: String, joined: NotesBlockDocument) -> Bool {
        guard !upper.loadedSource.isBlankText, !other.isBlankText else { return false }
        switch (upper.kind, lower.kind) {
        case (.quote, .quote), (.quote, .callout), (.callout, .quote), (.callout, .callout):
            return true
        case (.opaque(.table), .paragraph), (.opaque(.table), .opaque(.unmodeledInline)):
            if other.components(separatedBy: "\n")[0].contains("|") { return true }
        default:
            break
        }
        let apart = parse(one).loadedLines + parse(other).loadedLines
        return joined.loadedLines != apart && parse(one + "\n" + other).loadedLines == apart
    }

    /// The end of a run of lines without a gap, from the last block a load reads there. A load goes
    /// from top to bottom, so only that block can take in the line that comes next.
    private struct OpenText {
        let text: String
        /// Whether all of it is one tag, which takes in every line down to the next gap.
        var isTag = false

        /// The part a load has to see to read `other` below it. What stands under a tag does not
        /// matter, unless the end of a toggle turns up.
        func text(beside other: String) -> String {
            guard isTag, !other.lowercased().contains("</details>"), let lineEnd = text.firstIndex(of: "\n") else { return text }
            return String(text[...lineEnd])
        }

        /// What is open once `other` stands below as well, or nothing when only `other` itself is.
        func adding(_ other: String, joined: NotesBlockDocument) -> OpenText? {
            let whole = text + other
            if joined.blocks.count == 1, joined.blocks[0].kind == .opaque(.rawHTML), joined.prefix.isEmpty, joined.suffix.isEmpty,
               !other.lowercased().contains("</details>") {
                return OpenText(text: whole, isTag: true)
            }
            let loaded = isTag ? NotesBlockDocument.parse(whole) : joined
            // A toggle without its end can still find it further down.
            guard let first = loaded.blocks.firstIndex(where: \.isOpenToggle) ?? loaded.blocks.indices.last else { return OpenText(text: whole) }
            let open = loaded.blocks.indices[first...].map { loaded.blocks[$0].source + (loaded.gaps.indices.contains($0) ? loaded.gaps[$0] : "") }
            let left = open.joined() + loaded.suffix
            return left == other ? nil : OpenText(text: left)
        }
    }

    /// What a load draws, one entry for each line. Lines of plain text and lines kept as their
    /// source read the same, whichever block holds them.
    private var loadedLines: [String] {
        blocks.flatMap { block -> [String] in
            let kind: String
            switch block.kind {
            case .paragraph: kind = block.isChapterMarker ? "chapter" : "text"
            case .opaque(.table): kind = "table"
            case .opaque: kind = "text"
            default: kind = block.kind.identifier
            }
            return (block.kind == .divider ? block.displayText : block.renderedText).components(separatedBy: "\n").map { "\(kind) \($0)" }
        }
    }

    // MARK: Settling an edit

    /// The notes after a command, with every block the command changed in the form a load of the
    /// saved notes gives it. A command describes the blocks it wants. This is the one place that
    /// turns them into blocks, so the page never shows a state that saving cannot hold. `pieces`
    /// names the blocks a changed block became, in order.
    func settled(from old: NotesBlockDocument) -> (document: NotesBlockDocument, pieces: [UUID: [UUID]]) {
        let known = Dictionary(old.blocks.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        var result = NotesBlockDocument(blocks: [], prefix: prefix, gaps: [], suffix: suffix, lineEnding: lineEnding)
        var pieces: [UUID: [UUID]] = [:]
        var pending = ""
        for (index, original) in blocks.enumerated() {
            var block = original
            // A code block that never closed takes in every block below it.
            if index < blocks.count - 1, block.code != nil, block.code?.closingFenceLine == nil {
                block.code?.close()
                block.isDirty = true
            }
            // The last block may gain or lose its line ending without any change to what it holds.
            var loaded = known[block.id]?.ending(with: block.trailingTerminator) == block ? nil : Self.parse(block.serializedSource(lineEnding: lineEnding))
            if block.code == nil, let last = loaded?.blocks.indices.last, var code = loaded?.blocks[last].code, code.closingFenceLine == nil {
                code.closeAroundText()
                loaded?.blocks[last].code = code
                loaded?.blocks[last].text = code.bodyText
                loaded?.blocks[last].isDirty = true
            }
            let parts: NotesBlockDocument
            if let loaded, !loaded.blocks.isEmpty {
                parts = loaded
            } else {
                parts = NotesBlockDocument(blocks: [block], prefix: "", gaps: [], suffix: "", lineEnding: lineEnding)
            }
            if index == 0 { result.prefix += parts.prefix } else { result.gaps.append(pending + parts.prefix) }
            result.gaps += parts.gaps
            for (position, part) in parts.blocks.enumerated() { result.blocks.append(position == 0 ? part.identified(as: block.id) : part) }
            pieces[block.id] = [block.id] + parts.blocks.dropFirst().map(\.id)
            pending = parts.suffix + (gaps.indices.contains(index) ? gaps[index] : "")
        }
        result.suffix = pending + suffix
        result.separateMergingBlocks()
        return (result, pieces)
    }

    // MARK: Block building

    private struct SourceLine {
        let fullRange: NSRange
        let raw: String
        let content: String
        let terminator: String

        var isBlank: Bool {
            content.trimmingCharacters(in: .whitespaces).isEmpty
        }

        static func split(_ source: NSString) -> [SourceLine] {
            var lines: [SourceLine] = []
            let length = source.length
            var location = 0
            while location < length {
                var cursor = location
                while cursor < length, source.character(at: cursor) != 10 { cursor += 1 }
                let terminator: String
                let contentEnd: Int
                if cursor < length {
                    if cursor > location, source.character(at: cursor - 1) == 13 {
                        terminator = "\r\n"
                        contentEnd = cursor - 1
                    } else {
                        terminator = "\n"
                        contentEnd = cursor
                    }
                    let fullLength = cursor + 1 - location
                    let content = source.substring(with: NSRange(location: location, length: contentEnd - location))
                    let raw = source.substring(with: NSRange(location: location, length: fullLength))
                    lines.append(SourceLine(fullRange: NSRange(location: location, length: fullLength), raw: raw, content: content, terminator: terminator))
                    location = cursor + 1
                } else {
                    terminator = ""
                    contentEnd = length
                    let content = source.substring(with: NSRange(location: location, length: contentEnd - location))
                    let raw = source.substring(with: NSRange(location: location, length: contentEnd - location))
                    lines.append(SourceLine(fullRange: NSRange(location: location, length: contentEnd - location), raw: raw, content: content, terminator: terminator))
                    location = length
                }
            }
            if length == 0 { return [] }
            // A source ending in a newline has no trailing empty line because its terminator is
            // owned by the last content line, so the slice join is byte exact.
            return lines
        }
    }

    private struct BuiltBlock {
        let block: NotesBlock
        let endIndex: Int
    }

    private static func makeBlock(
        kind: NotesBlockKind,
        lines: [SourceLine],
        start: Int,
        end: Int,
        text: String = "",
        inline: NotesInlineContent? = nil,
        task: NotesTaskMetadata? = nil,
        listMarker: NotesListMarker? = nil,
        calloutKind: String? = nil,
        code: NotesCodePayload? = nil,
        toggle: NotesTogglePayload? = nil
    ) -> BuiltBlock {
        let source = lines[start..<end].map(\.raw).joined()
        let block = NotesBlock(
            id: UUID(),
            kind: kind,
            source: source,
            trailingTerminator: lines[end - 1].terminator,
            text: text,
            inline: inline,
            task: task,
            listMarker: listMarker,
            calloutKind: calloutKind,
            code: code,
            toggle: toggle
        )
        return BuiltBlock(block: block, endIndex: end)
    }

    private static func buildBlock(lines: [SourceLine], at start: Int) -> BuiltBlock {
        let line = lines[start]
        let content = line.content
        let trimmed = content.trimmingCharacters(in: .whitespaces)

        // Fenced code block at column zero. Indented fences belong to list continuations and keep
        // their source slice instead of being pulled out as a top-level fence.
        if let fence = fenceMarker(in: content) {
            var closeIndex: Int?
            var cursor = start + 1
            while cursor < lines.count {
                if isClosingFence(lines[cursor].content, marker: fence) {
                    closeIndex = cursor
                    break
                }
                cursor += 1
            }
            let end = closeIndex.map { $0 + 1 } ?? lines.count
            let bodyEnd = closeIndex ?? lines.count
            let bodyLines = (start + 1..<bodyEnd).map { lines[$0].content }
            let info = String(content.dropFirst(fence.count))
            let payload = NotesCodePayload(
                fence: fence,
                info: info,
                bodyLines: bodyLines,
                closingFenceLine: closeIndex.map { lines[$0].content }
            )
            return makeBlock(kind: .codeBlock, lines: lines, start: start, end: end, text: bodyLines.joined(separator: "\n"), code: payload)
        }

        // Toggle block in HTML details form.
        if trimmed.lowercased().hasPrefix("<details") {
            var closeIndex: Int?
            var cursor = start + 1
            while cursor < lines.count {
                let line = lines[cursor].content.lowercased()
                if line.contains("</details>") {
                    closeIndex = cursor
                    break
                }
                // Another toggle starts before this one ends, so the closing tag is not its own.
                if line.contains("<details") { break }
                cursor += 1
            }
            // Only the plain form is a toggle. Any other one, such as one with text beside a tag, holds
            // text the model has no place for and shows as its source, down to the next blank line as
            // other tags do. So an edit of its tags never takes in the blocks below it.
            if let closeIndex, let payload = togglePayload(lines[start...closeIndex].map(\.content)) {
                return makeBlock(kind: .toggle, lines: lines, start: start, end: closeIndex + 1, text: payload.displayText, toggle: payload)
            }
            let end = min(consumeHTMLBlock(lines: lines, at: start), closeIndex.map { $0 + 1 } ?? lines.count)
            return makeBlock(kind: .opaque(.rawHTML), lines: lines, start: start, end: end, text: trimmed)
        }

        // GFM table: header line plus delimiter row plus pipe rows.
        // A bare dash run under a line that holds a pipe is a divider, never a one-cell delimiter.
        // A heading, list item or quote never heads a table, even when its text holds a pipe.
        if content.contains("|"), !startsBlockConstruct(content), start + 1 < lines.count, isTableDelimiter(lines[start + 1].content),
           !isDividerLine(lines[start + 1].content) {
            var end = start + 2
            while end < lines.count, !lines[end].isBlank, lines[end].content.contains("|") { end += 1 }
            return makeBlock(kind: .opaque(.table), lines: lines, start: start, end: end, text: trimmed)
        }

        // Setext heading: a plain line followed by an equals or dash underline. A dash run of
        // three or more is a divider line, so it never underlines the line above it.
        if start + 1 < lines.count, isSetextUnderline(lines[start + 1].content), !isDividerLine(lines[start + 1].content), !startsBlockConstruct(content) {
            return makeBlock(kind: .opaque(.setextHeading), lines: lines, start: start, end: start + 2, text: content)
        }

        // Quote and callout share the blockquote prefix.
        if isQuoteLine(content) {
            var end = start
            while end < lines.count, isQuoteLine(lines[end].content) { end += 1 }
            var stripped: [String] = []
            for index in start..<end {
                stripped.append(stripQuotePrefix(lines[index].content))
            }
            if let first = stripped.first, let callout = calloutMarker(in: first) {
                var contentLines: [String] = []
                if !callout.remainder.trimmingCharacters(in: .whitespaces).isEmpty {
                    contentLines.append(callout.remainder.trimmingCharacters(in: .whitespaces))
                }
                if stripped.count > 1 { contentLines += stripped.dropFirst() }
                let text = contentLines.joined(separator: "\n")
                return makeBlock(
                    kind: .callout,
                    lines: lines,
                    start: start,
                    end: end,
                    text: text,
                    inline: NotesInlineParser.parseModeled(text),
                    calloutKind: callout.kind
                )
            }
            let text = stripped.joined(separator: "\n")
            return makeBlock(kind: .quote, lines: lines, start: start, end: end, text: text,
                             inline: NotesInlineParser.parseModeled(text))
        }

        // A chapter marker line starts its own block so the editor can hide it from the prose
        // while the stored line and its line ending stay byte exact.
        if !content.hasPrefix(" "), !content.hasPrefix("\t"), isChapterMarkerLine(content) {
            return makeBlock(kind: .paragraph, lines: lines, start: start, end: start + 1, text: content,
                             inline: NotesInlineParser.parse(content))
        }

        // Divider and unmodeled thematic breaks.
        if isDividerLine(content) {
            return makeBlock(kind: .divider, lines: lines, start: start, end: start + 1, text: trimmed)
        }
        if isOpaqueThematicBreak(content) {
            return makeBlock(kind: .opaque(.thematicBreak), lines: lines, start: start, end: start + 1, text: trimmed)
        }

        // ATX headings: levels one to three are modeled and deeper levels keep their slice.
        if let heading = headingInfo(content) {
            if heading.level <= 3 {
                let inline = NotesInlineParser.parse(heading.text)
                if inline.containsUnmodeledSyntax {
                    return makeBlock(kind: .opaque(.unmodeledInline), lines: lines, start: start, end: start + 1, text: heading.text)
                }
                return makeBlock(kind: .heading(level: heading.level), lines: lines, start: start, end: start + 1, text: heading.text, inline: inline)
            }
            return makeBlock(kind: .opaque(.deepHeading), lines: lines, start: start, end: start + 1, text: heading.text)
        }

        // Indented lines are nested list items, loose continuations or indented fences. They stay
        // opaque so nested and loose list structure is never rewritten by an edit.
        if content.hasPrefix(" ") || content.hasPrefix("\t") {
            var end = start
            while end < lines.count, !lines[end].isBlank, lines[end].content.hasPrefix(" ") || lines[end].content.hasPrefix("\t") {
                end += 1
            }
            let firstTrimmed = lines[start].content.trimmingCharacters(in: .whitespaces)
            let reason: NotesOpaqueReason = beginsListItem(firstTrimmed) ? .nestedList : .looseList
            return makeBlock(kind: .opaque(reason), lines: lines, start: start, end: end, text: lines[start].content)
        }

        // Tasks before plain bullets because the checkbox marker follows the bullet marker.
        if let parsed = taskInfo(content) {
            var metadata = parsed.metadata
            metadata.isChecked = parsed.checked
            let inline = NotesInlineParser.parse(parsed.body)
            if inline.containsUnmodeledSyntax {
                return makeBlock(kind: .opaque(.unmodeledInline), lines: lines, start: start, end: start + 1, text: parsed.body, task: metadata)
            }
            return makeBlock(
                kind: .task,
                lines: lines,
                start: start,
                end: start + 1,
                text: parsed.body,
                inline: inline,
                task: metadata,
                listMarker: .bullet(parsed.marker)
            )
        }

        if let parsed = bulletInfo(content) {
            let inline = NotesInlineParser.parse(parsed.text)
            if inline.containsUnmodeledSyntax {
                return makeBlock(kind: .opaque(.unmodeledInline), lines: lines, start: start, end: start + 1, text: parsed.text)
            }
            return makeBlock(
                kind: .bulletedList,
                lines: lines,
                start: start,
                end: start + 1,
                text: parsed.text,
                inline: inline,
                listMarker: .bullet(parsed.marker)
            )
        }

        if let parsed = numberedInfo(content) {
            let inline = NotesInlineParser.parse(parsed.text)
            if inline.containsUnmodeledSyntax {
                return makeBlock(kind: .opaque(.unmodeledInline), lines: lines, start: start, end: start + 1, text: parsed.text)
            }
            return makeBlock(
                kind: .numberedList,
                lines: lines,
                start: start,
                end: start + 1,
                text: parsed.text,
                inline: inline,
                listMarker: .numbered(number: parsed.number, delimiter: parsed.delimiter)
            )
        }

        // Raw HTML block outside details and the inline extension tags. A paragraph that starts
        // with an anchor, color span or underline keeps its inline model.
        if (trimmed.hasPrefix("<") || trimmed.hasPrefix("<!--")) && !startsWithInlineExtensionMarkup(trimmed) {
            let end = consumeHTMLBlock(lines: lines, at: start)
            return makeBlock(kind: .opaque(.rawHTML), lines: lines, start: start, end: end, text: trimmed)
        }

        // Paragraph: consecutive plain continuation lines until a blank or another block start.
        var end = start + 1
        while end < lines.count {
            let next = lines[end]
            if next.isBlank { break }
            let nextContent = next.content
            if nextContent.hasPrefix(" ") || nextContent.hasPrefix("\t") { break }
            if startsBlockConstruct(nextContent) { break }
            if isSetextUnderline(nextContent) { break }
            end += 1
        }
        let paragraphText = (start..<end).map { lines[$0].content }.joined(separator: "\n")
        let inline = NotesInlineParser.parse(paragraphText)
        if inline.containsUnmodeledSyntax {
            return makeBlock(kind: .opaque(.unmodeledInline), lines: lines, start: start, end: end, text: paragraphText)
        }
        return makeBlock(kind: .paragraph, lines: lines, start: start, end: end, text: paragraphText, inline: inline)
    }

    // MARK: Line classification helpers

    private static func togglePayload(_ lines: [String]) -> NotesTogglePayload? {
        let opening = lines[0].trimmingCharacters(in: .whitespaces)
        guard opening.lowercased() == "<details>" || opening.lowercased().hasPrefix("<details "),
              opening.firstIndex(of: ">") == opening.index(before: opening.endIndex),
              lines[lines.count - 1].trimmingCharacters(in: .whitespaces).lowercased() == "</details>" else { return nil }
        var inner = Array(lines[1..<(lines.count - 1)])
        while inner.first?.isBlankText == true { inner.removeFirst() }
        while inner.last?.isBlankText == true { inner.removeLast() }
        guard let first = inner.first?.trimmingCharacters(in: .whitespaces), first.lowercased().hasPrefix("<summary>"),
              first.lowercased().hasSuffix("</summary>"), first.count >= 19 else { return nil }
        var body = Array(inner.dropFirst())
        while body.first?.isBlankText == true { body.removeFirst() }
        return NotesTogglePayload(opening: lines[0], summary: String(first.dropFirst(9).dropLast(10)), bodyLines: body)
    }

    private static func fenceMarker(in content: String) -> String? {
        guard let first = content.first, first == "`" || first == "~" else { return nil }
        var count = 0
        for character in content {
            if character == first { count += 1 } else { break }
        }
        guard count >= 3 else { return nil }
        let marker = String(repeating: String(first), count: count)
        let info = String(content.dropFirst(count))
        if first == "`", info.contains("`") { return nil }
        return marker
    }

    fileprivate static func isClosingFence(_ content: String, marker: String) -> Bool {
        let trimmed = content.trimmingCharacters(in: .whitespaces)
        guard let first = marker.first, let trimmedFirst = trimmed.first, trimmedFirst == first else { return false }
        let count = trimmed.prefix { $0 == first }.count
        guard count >= marker.count else { return false }
        return trimmed.dropFirst(count).allSatisfy { $0 == " " || $0 == "\t" }
    }

    private static func isTableDelimiter(_ content: String) -> Bool {
        var value = content.trimmingCharacters(in: .whitespaces)
        guard value.contains("|") || value.contains("-") else { return false }
        if value.hasPrefix("|") { value.removeFirst() }
        if value.hasSuffix("|") { value.removeLast() }
        let cells = value.split(separator: "|", omittingEmptySubsequences: false).map { $0.trimmingCharacters(in: .whitespaces) }
        guard !cells.isEmpty else { return false }
        for cell in cells {
            var body = cell
            if body.hasPrefix(":") { body.removeFirst() }
            if body.hasSuffix(":") { body.removeLast() }
            guard body.count >= 3, body.allSatisfy({ $0 == "-" }) else { return false }
        }
        return true
    }

    private static func isSetextUnderline(_ content: String) -> Bool {
        let trimmed = content.trimmingCharacters(in: .whitespaces)
        // A lone dash with a space after it is a list item without text, the form an emptied item
        // saves in, and stays one under a line of text too.
        guard !trimmed.isEmpty, !(trimmed == "-" && beginsListItem(content)) else { return false }
        let first = trimmed.first!
        guard first == "=" || first == "-" else { return false }
        return trimmed.allSatisfy { $0 == first }
    }

    private static func isChapterMarkerLine(_ content: String) -> Bool {
        let trimmed = content.trimmingCharacters(in: .whitespaces)
        guard let space = trimmed.firstIndex(where: { $0 == " " || $0 == "\t" }) else { return false }
        let token = String(trimmed[..<space])
        guard NotesClock.seconds(token) != nil else { return false }
        return !trimmed[trimmed.index(after: space)...].trimmingCharacters(in: .whitespaces).isEmpty
    }

    private static func isQuoteLine(_ content: String) -> Bool {
        var spaces = 0
        for character in content {
            if character == " " {
                spaces += 1
                if spaces > 3 { return false }
            } else {
                return character == ">"
            }
        }
        return false
    }

    private static func stripQuotePrefix(_ content: String) -> String {
        var value = content
        while value.first == " " { value.removeFirst() }
        if value.first == ">" { value.removeFirst() }
        if value.first == " " { value.removeFirst() }
        return value
    }

    private static func calloutMarker(in line: String) -> (kind: String, remainder: String)? {
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        guard trimmed.hasPrefix("[!"), let close = trimmed.firstIndex(of: "]") else { return nil }
        let kindStart = trimmed.index(trimmed.startIndex, offsetBy: 2)
        let kind = String(trimmed[kindStart..<close])
        guard !kind.isEmpty, kind.allSatisfy({ $0.isUppercase || $0.isNumber || $0 == "-" }) else { return nil }
        let remainder = String(trimmed[trimmed.index(after: close)...])
        return (kind, remainder)
    }

    /// A line of three or more of the same marker. Spaces after the run never show, so they do not
    /// change what the line is.
    static func isDividerLine(_ content: String) -> Bool {
        let run = content.trimmingCharacters(in: .whitespaces)
        guard let marker = run.first, content.first == marker, "*-_".contains(marker) else { return false }
        return run.count >= 3 && run.allSatisfy { $0 == marker }
    }

    private static func isOpaqueThematicBreak(_ content: String) -> Bool {
        let trimmed = content.trimmingCharacters(in: .whitespaces)
        guard let marker = content.first, !trimmed.isEmpty else { return false }
        // One marker, a space and text with an unbroken run is a list item that holds that text.
        if "-*".contains(marker), beginsListItem(content), content.contains(String([marker, marker])) { return false }
        let compact = trimmed.filter { $0 != " " && $0 != "\t" }
        guard compact.count >= 3, let first = compact.first, first == "*" || first == "_" || first == "-" else { return false }
        return compact.allSatisfy { $0 == first }
    }

    private static func headingInfo(_ content: String) -> (level: Int, text: String)? {
        guard content.first == "#" else { return nil }
        var count = 0
        for character in content {
            if character == "#" { count += 1 } else { break }
        }
        guard (1...6).contains(count) else { return nil }
        guard content.count == count || content.dropFirst(count).first == " " || content.dropFirst(count).first == "\t" else { return nil }
        var text = String(content.dropFirst(count)).trimmingCharacters(in: .whitespaces)
        if let range = text.range(of: #"\s+#+\s*$"#, options: .regularExpression) {
            text.removeSubrange(range)
        }
        return (count, text)
    }

    private static func beginsListItem(_ trimmed: String) -> Bool {
        guard let first = trimmed.first else { return false }
        if "-*+".contains(first) {
            let rest = trimmed.dropFirst()
            return rest.first == " " || rest.first == "\t"
        }
        var digits = 0
        for character in trimmed {
            if character.isNumber { digits += 1 } else { break }
        }
        guard digits > 0 else { return false }
        let rest = trimmed.dropFirst(digits)
        guard let delimiter = rest.first, delimiter == "." || delimiter == ")" else { return false }
        let after = rest.dropFirst()
        return after.first == " " || after.first == "\t"
    }

    fileprivate static func beginsMarkedLine(_ content: String) -> Bool {
        beginsListItem(content) || headingInfo(content) != nil
    }

    private static func taskInfo(_ content: String) -> (marker: Character, checked: Bool, body: String, metadata: NotesTaskMetadata)? {
        guard let marker = content.first, "-*+".contains(marker) else { return nil }
        var cursor = content.index(after: content.startIndex)
        guard cursor < content.endIndex, content[cursor] == " " || content[cursor] == "\t" else { return nil }
        while cursor < content.endIndex, content[cursor] == " " || content[cursor] == "\t" { cursor = content.index(after: cursor) }
        let rest = content[cursor...]
        guard rest.hasPrefix("["), rest.count >= 3 else { return nil }
        let afterOpen = rest.index(after: rest.startIndex)
        let stateIndex = afterOpen
        let closeBracket = rest.index(after: stateIndex)
        guard rest[closeBracket] == "]" else { return nil }
        let state = rest[stateIndex]
        guard state == " " || state == "x" || state == "X" else { return nil }
        let afterClose = rest.index(after: closeBracket)
        if afterClose < rest.endIndex {
            guard rest[afterClose] == " " || rest[afterClose] == "\t" else { return nil }
        }
        var raw = String(rest[afterClose...])
        raw = raw.trimmingCharacters(in: .whitespaces)
        let parsed = NotesTaskMetadata.parseTaskContent(raw)
        let checked = state == "x" || state == "X"
        return (marker, checked, parsed.body, parsed.metadata)
    }

    private static func bulletInfo(_ content: String) -> (marker: Character, text: String)? {
        guard let marker = content.first, "-*+".contains(marker) else { return nil }
        let rest = content.dropFirst()
        guard rest.first == " " || rest.first == "\t" else { return nil }
        let text = rest.drop { $0 == " " || $0 == "\t" }
        return (marker, String(text))
    }

    private static func numberedInfo(_ content: String) -> (number: Int, delimiter: Character, text: String)? {
        var digits = 0
        for character in content {
            if character.isASCII, character.isNumber { digits += 1 } else { break }
        }
        guard digits > 0, digits <= 9 else { return nil }
        let afterDigits = content.index(content.startIndex, offsetBy: digits)
        guard afterDigits < content.endIndex else { return nil }
        let delimiter = content[afterDigits]
        guard delimiter == "." || delimiter == ")" else { return nil }
        let afterDelimiter = content.index(after: afterDigits)
        guard afterDelimiter < content.endIndex, content[afterDelimiter] == " " || content[afterDelimiter] == "\t" else { return nil }
        let number = Int(content[..<afterDigits]) ?? 1
        let text = content[afterDelimiter...].drop { $0 == " " || $0 == "\t" }
        return (number, delimiter, String(text))
    }

    private static func startsWithInlineExtensionMarkup(_ trimmed: String) -> Bool {
        trimmed.hasPrefix("<a id=\"") || trimmed.hasPrefix("<span data-color=\"") || trimmed.hasPrefix("<u>")
    }

    private static func startsBlockConstruct(_ content: String) -> Bool {
        if fenceMarker(in: content) != nil { return true }
        if content.trimmingCharacters(in: .whitespaces).lowercased().hasPrefix("<details") { return true }
        if isQuoteLine(content) { return true }
        if isDividerLine(content) || isOpaqueThematicBreak(content) { return true }
        if headingInfo(content) != nil { return true }
        if beginsListItem(content) { return true }
        let trimmed = content.trimmingCharacters(in: .whitespaces)
        if trimmed.hasPrefix("<") || trimmed.hasPrefix("<!--") { return true }
        return false
    }

    private static func consumeHTMLBlock(lines: [SourceLine], at start: Int) -> Int {
        var end = start + 1
        while end < lines.count, !lines[end].isBlank, !isDividerLine(lines[end].content) { end += 1 }
        return end
    }
}


// MARK: - 7. EDITOR PRESENTATION HELPERS

enum NotesTextColor: String, CaseIterable, Equatable, Sendable {
    case amber
    case coral
    case green
    case blue
    case violet

    var title: String { rawValue.capitalized }
}

extension NotesBlock {
    /// The source timestamp a block carries, either through task metadata or an inline seek link.
    var timestampLink: NotesTimestampLink? {
        if let taskTimestamp = task?.timestamp { return taskTimestamp }
        if let inline {
            for run in inline.runs {
                guard let link = run.link, link.hasPrefix("#t="),
                      let parsed = NotesTimestampLink.parse(label: run.text, destination: link) else { continue }
                return parsed
            }
        }
        let pattern = try? NSRegularExpression(pattern: #"\[([0-9]{1,2}:[0-9]{2}(?::[0-9]{2})?)\]\(#t=([0-9]+)\)"#)
        let haystack = text as NSString
        if let match = pattern?.firstMatch(in: text, options: [], range: NSRange(location: 0, length: haystack.length)),
           match.numberOfRanges > 2 {
            let label = haystack.substring(with: match.range(at: 1))
            let seconds = haystack.substring(with: match.range(at: 2))
            return NotesTimestampLink.parse(label: label, destination: "#t=\(seconds)")
        }
        return nil
    }

    /// A chapter marker line starts with a clock and a title. The editor keeps it in the stored
    /// notes for the context rail while hiding it from the editable prose. The rail reads plain and
    /// heading lines alone, so a list item or quote that starts with a clock always stays in view.
    var isChapterMarker: Bool {
        switch kind {
        case .paragraph, .heading: break
        default: return false
        }
        let plain = (inline?.plainText ?? text).trimmingCharacters(in: .whitespaces)
        guard let space = plain.firstIndex(where: { $0 == " " || $0 == "\t" }) else { return false }
        let token = String(plain[..<space])
        guard NotesClock.seconds(token) != nil else { return false }
        return !plain[plain.index(after: space)...].trimmingCharacters(in: .whitespaces).isEmpty
    }

    /// A task's text with its owner, due date and time at the end of the first line, the only place
    /// a load reads them from.
    private var taskMarkdown: String {
        let content = inline?.canonicalMarkdown ?? text
        let lineEnd = content.firstIndex(of: "\n") ?? content.endIndex
        let line = [String(content[..<lineEnd]), task?.suffix ?? ""].filter { !$0.isEmpty }.joined(separator: " ")
        return line + content[lineEnd...]
    }

    /// Gives the block edited text in the form a load of its saved lines gives it. Every edit of a
    /// block that shows marks ends here, so its text, its marks and its task details have one source.
    mutating func setInline(_ content: NotesInlineContent) {
        isDirty = true
        let markdown = content.closingMarksAtLineEnds.canonicalMarkdown
        switch kind {
        case .heading, .bulletedList, .numberedList, .task:
            // A second line saves as a line of its own, so each part reads its marks alone.
            let lineEnd = markdown.firstIndex(of: "\n") ?? markdown.endIndex
            var line = String(markdown[..<lineEnd])
            if let metadata = task {
                // Two parts of a time that meet are one time, which can end the line as a detail.
                line = NotesInlineParser.parseSettled(line).canonicalMarkdown
                // Task details at the end of the line are details again once the notes load. One the
                // task has no place left for stays in the text.
                let parsed = NotesTaskMetadata.parseTaskContent([line, metadata.suffix].filter { !$0.isEmpty }.joined(separator: " "))
                if parsed.metadata.suffix != metadata.suffix {
                    line = parsed.body
                    task = parsed.metadata
                    task?.isChecked = metadata.isChecked
                }
            }
            var parsed = NotesInlineParser.parseSettled(line)
            if lineEnd < markdown.endIndex {
                parsed.append(NotesInlineParser.parseSettled(String(markdown[lineEnd...])))
            }
            inline = parsed
            text = parsed.canonicalMarkdown
        case .quote, .callout:
            text = NotesInlineParser.parseSettled(markdown).canonicalMarkdown
            inline = NotesInlineParser.parseModeled(text)
        default:
            let parsed = NotesInlineParser.parseSettled(markdown)
            text = parsed.canonicalMarkdown
            inline = parsed
        }
    }

    /// Whether the block's text can hold marks, links and colors.
    var takesMarks: Bool {
        switch kind {
        case .paragraph, .heading, .bulletedList, .numberedList, .task, .quote, .callout: return true
        case .divider, .codeBlock, .toggle, .opaque: return false
        }
    }

    /// The block with other text on the page. Marks stay on their characters, and a line that turns
    /// into a divider or stops being one changes its kind. `edited` is that text with its marks, for
    /// an edit that knows which characters it left alone.
    func settingRenderedText(_ display: String, lineEnding: String, edited: NotesInlineContent? = nil) -> NotesBlock {
        var updated = self
        switch kind {
        case .paragraph, .opaque, .divider:
            // The address of a linked dash has no place in a divider.
            if NotesBlockDocument.isDividerLine(display), !(edited ?? drawnInline.edited(to: display)).runs.contains(where: { $0.link != nil }) {
                updated.kind = .divider
                updated.text = display
                updated.inline = nil
                updated.task = nil
                updated.isDirty = true
                return updated
            }
        default:
            break
        }
        switch kind {
        case .paragraph, .heading, .bulletedList, .numberedList, .quote, .callout, .task:
            // The edit is measured against the drawn text, so marks and the chip's time stay put.
            let edited = edited ?? drawnInline.edited(to: display)
            updated.setInline(NotesInlineContent(runs: restoringChipTime(to: edited.runs), anchors: edited.anchors))
        case .codeBlock:
            updated.code?.bodyLines = display.components(separatedBy: "\n")
            updated.text = display
            updated.isDirty = true
        case .toggle:
            updated.toggle?.setDisplayText(display)
            updated.text = display
            updated.isDirty = true
        case .divider:
            updated.kind = .paragraph
            updated.setInline(NotesInlineParser.parse(display))
        case .opaque:
            updated.setSourceLines(display, lineEnding: lineEnding)
        }
        return updated
    }

    /// The same block under another identity.
    func identified(as id: UUID) -> NotesBlock {
        NotesBlock(id: id, kind: kind, source: source, trailingTerminator: trailingTerminator, text: text, inline: inline,
                   task: task, listMarker: listMarker, calloutKind: calloutKind, code: code, toggle: toggle, isDirty: isDirty)
    }

    /// The block with another line ending, in the source it saves as well.
    func ending(with terminator: String) -> NotesBlock {
        guard terminator != trailingTerminator else { return self }
        var updated = self
        updated.source = source.dropLast(trailingTerminator.count) + terminator
        updated.trailingTerminator = terminator
        return updated
    }

    /// The block's text as Markdown without its block marker, for text that moves to another block.
    var contentMarkdown: String {
        switch kind {
        case .task:
            return taskMarkdown
        case .paragraph, .heading, .bulletedList, .numberedList, .quote, .callout:
            return inline?.canonicalMarkdown ?? text
        case .codeBlock:
            return code?.bodyText ?? text
        case .toggle:
            return toggle?.displayText ?? text
        case .divider:
            return text
        case .opaque:
            return sourceLines
        }
    }

    /// What a block of another kind takes over: all of the text as Markdown, without the marker that
    /// makes the block its kind, and the task details beside it. A block kept as its source is read
    /// from that source now, never from what it held when the notes loaded.
    var transfer: (markdown: String, task: NotesTaskMetadata?) {
        switch kind {
        case .divider, .opaque(.thematicBreak):
            return ("", nil)
        case .task:
            return (inline?.canonicalMarkdown ?? text, task)
        case .opaque:
            let own = NotesBlockDocument.parse(sourceLines).blocks
            guard own.count == 1 else { return (sourceLines, nil) }
            switch own[0].kind {
            case .opaque(.unmodeledInline), .opaque(.deepHeading), .opaque(.setextHeading): return (own[0].text, own[0].task)
            case .opaque: return (sourceLines, nil)
            default: return own[0].transfer
            }
        default:
            return (contentMarkdown, nil)
        }
    }

    /// The inline content the text view draws. A block that never parsed its marks draws its text
    /// as it stands, and a numbered line leaves out the time its chip shows.
    var drawnInline: NotesInlineContent {
        guard let inline else {
            return NotesInlineContent(runs: text.isEmpty ? [] : [NotesInlineRun(text: text, styles: [], link: nil, color: nil)])
        }
        guard let index = chipTimeRunIndex else { return inline }
        var drawn = inline
        drawn.runs.remove(at: index)
        if index > 0, drawn.runs[index - 1].text.hasSuffix(" ") {
            drawn.runs[index - 1].text.removeLast()
        }
        drawn.spans = drawn.derivedSpans
        return drawn
    }

    /// The seek link drawn as a chip beside a numbered line. Every other kind has no chip, so its
    /// time stays in the text.
    var chipTime: NotesTimestampLink? {
        guard let inline, let index = chipTimeRunIndex else { return nil }
        return NotesTimestampLink.parse(label: inline.runs[index].text, destination: inline.runs[index].link ?? "")
    }

    /// The run of a seek link that ends the first line of a numbered item.
    private var chipTimeRunIndex: Int? {
        guard kind == .numberedList, let runs = inline?.runs,
              let index = runs.indices.first(where: { runs[$0].text.contains("\n") || runs[$0].link?.hasPrefix("#t=") == true }),
              !runs[index].text.contains("\n"), let link = runs[index].link,
              NotesTimestampLink.parse(label: runs[index].text, destination: link) != nil,
              runs.index(after: index) == runs.endIndex || runs[index + 1].text.hasPrefix("\n") else { return nil }
        return index
    }

    /// The inline content after the drawn runs were edited, with the chip's time back at the end
    /// of the first line. An emptied line keeps its time, as an emptied task keeps its details.
    func restoringChipTime(to runs: [NotesInlineRun]) -> [NotesInlineRun] {
        guard let inline, let index = chipTimeRunIndex else { return runs }
        let time = inline.runs[index]
        var result: [NotesInlineRun] = []
        var isPlaced = false
        for run in runs {
            guard !isPlaced, let lineEnd = run.text.firstIndex(of: "\n") else {
                result.append(run)
                continue
            }
            var before = run
            before.text = String(run.text[..<lineEnd])
            var after = run
            after.text = String(run.text[lineEnd...])
            result += before.text.isEmpty ? [] : [before]
            result += Self.spacedTime(time, after: result) + [after]
            isPlaced = true
        }
        return isPlaced ? result : result + Self.spacedTime(time, after: result)
    }

    private static func spacedTime(_ time: NotesInlineRun, after runs: [NotesInlineRun]) -> [NotesInlineRun] {
        runs.allSatisfy(\.text.isEmpty) ? [time] : [NotesInlineRun(text: " ", styles: [], link: nil, color: nil), time]
    }

    /// A range of the drawn text as a range of the full plain text, which still holds the time.
    func plainRange(forDrawn range: NSRange) -> NSRange {
        guard let index = chipTimeRunIndex, let inline else { return range }
        let hidden = inline.plainUTF16Length - drawnInline.plainUTF16Length
        let lineEnd = inline.runs[...index].reduce(0) { $0 + ($1.text as NSString).length } - hidden
        func shifted(_ offset: Int) -> Int { offset > lineEnd ? offset + hidden : offset }
        let start = shifted(range.location)
        return NSRange(location: start, length: shifted(NSMaxRange(range)) - start)
    }

    /// The plain rendered text the editor's text view draws for this block. Inline delimiters are
    /// presentation, so the view draws styled runs without them. Task metadata, block markers and
    /// the time of a numbered line are drawn beside the text.
    var renderedText: String {
        switch kind {
        case .task, .paragraph, .heading, .bulletedList, .numberedList, .quote, .callout:
            return drawnInline.plainText
        case .codeBlock:
            return code?.bodyText ?? text
        case .toggle:
            return toggle?.displayText ?? text
        case .divider:
            return ""
        case .opaque:
            return sourceLines
        }
    }
}

extension String {
    /// Whether two texts are the same characters in the same form. The plain comparison also takes an
    /// accented letter for a letter with a loose accent, which has another length on the page.
    func isIdentical(to other: String) -> Bool { utf16.elementsEqual(other.utf16) }

    /// The text with every carriage return and line feed pair or lone line feed as one ending.
    func withLineEnding(_ ending: String) -> String {
        let lines = replacingOccurrences(of: "\r\n", with: "\n", options: .literal)
        return ending == "\n" ? lines : lines.replacingOccurrences(of: "\n", with: ending, options: .literal)
    }

    /// Whether the text ends with a line feed, also one that follows a carriage return and so
    /// belongs to the same character.
    var endsWithLineFeed: Bool { utf16.last == 10 }

    var isBlankText: Bool { trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    var droppingLineFeed: String { (self as NSString).substring(to: utf16.count - 1) }

    /// The text without null characters. They have no sign on the page, and a store that reads a text
    /// up to the first one would lose everything behind it.
    var droppingNullCharacters: String {
        guard utf8.contains(0) else { return self }
        var text = self
        text.unicodeScalars.removeAll { $0.value == 0 }
        return text
    }
}

/// How many characters an edit left alone at the start and at the end of a text. The two texts alone
/// do not tell it: of two equal letters, only one of them linked, either can be the one that went.
struct NotesKeptText: Equatable, Sendable {
    let start: Int
    let end: Int
}

extension NotesInlineContent {
    /// The content with every mark closed at the end of a line, for blocks whose second line saves
    /// as a line of its own. A mark that ran on would leave half of its signs on each line.
    var closingMarksAtLineEnds: NotesInlineContent {
        guard runs.contains(where: { $0.text.contains("\n") && ($0.link != nil || $0.color != nil || !$0.styles.isEmpty) }) else { return self }
        var closed = self
        closed.runs = runs.flatMap { run -> [NotesInlineRun] in
            let lines = run.text.components(separatedBy: "\n")
            return lines.enumerated().flatMap { index, line -> [NotesInlineRun] in
                var part = run
                part.text = line
                let lineBreak = NotesInlineRun(text: "\n", styles: [], link: nil, color: nil)
                return (index == 0 ? [] : [lineBreak]) + (line.isEmpty ? [] : [part])
            }
        }
        closed.spans = closed.derivedSpans
        return closed
    }

    /// How much of the text an edit left alone at its start and at its end.
    private func unchangedEnds(editedTo newText: NSString, keeping kept: NotesKeptText?) -> (prefix: Int, suffix: Int) {
        let oldText = plainText as NSString
        let shared = min(oldText.length, newText.length)
        if let kept {
            let prefix = min(kept.start, shared)
            return (prefix, min(kept.end, shared - prefix))
        }
        var prefix = 0
        while prefix < shared, oldText.character(at: prefix) == newText.character(at: prefix) { prefix += 1 }
        // Two emoji can share the first half of their code, and a mark that began between the
        // halves would break both.
        if prefix > 0, UTF16.isLeadSurrogate(newText.character(at: prefix - 1)) { prefix -= 1 }
        var suffix = 0
        while suffix < shared - prefix,
              oldText.character(at: oldText.length - suffix - 1) == newText.character(at: newText.length - suffix - 1) {
            suffix += 1
        }
        if suffix > 0, UTF16.isTrailSurrogate(newText.character(at: newText.length - suffix)) { suffix -= 1 }
        return (prefix, suffix)
    }

    /// The marks and block links after an edit of the text, before they are read as a load would.
    func edited(to newText: String, keeping kept: NotesKeptText? = nil) -> NotesInlineContent {
        let ends = unchangedEnds(editedTo: newText as NSString, keeping: kept)
        return NotesInlineContent(runs: runs(editedTo: newText, ends), anchors: anchors(editedTo: newText, ends))
    }

    /// The block links after an edit of the text, each beside the characters it stood beside.
    private func anchors(editedTo newText: String, _ ends: (prefix: Int, suffix: Int)) -> [NotesInlineAnchor] {
        let new = newText as NSString
        let (prefix, suffix) = ends
        let oldLength = plainUTF16Length
        return anchors.map { anchor in
            if anchor.offset <= prefix { return anchor }
            let moved = anchor.offset >= oldLength - suffix ? anchor.offset + new.length - oldLength : prefix
            return NotesInlineAnchor(offset: moved, id: anchor.id)
        }
    }

    /// Keeps existing inline mark ranges when rendered text is edited, shifting each span by the
    /// edit delta so marks stay on their characters and typing inside styled text keeps them.
    private func runs(editedTo newText: String, _ ends: (prefix: Int, suffix: Int)) -> [NotesInlineRun] {
        let ns = newText as NSString
        let length = ns.length
        let spans = derivedSpans.filter { $0.contentRange.length > 0 }
        guard !spans.isEmpty, length > 0 else {
            return [NotesInlineRun(text: newText, styles: [], link: nil, color: nil)]
        }
        let oldLength = plainUTF16Length
        let (prefix, suffix) = ends
        let oldTailStart = oldLength - suffix
        // A mark that started or ended inside the replaced text keeps only what is left of it, so
        // new text takes a mark only when the mark stood on both sides. Text typed right before a
        // mark follows the text before it. At the start of a line it takes the mark, but never a link.
        let followsPlainText = prefix == oldTailStart && prefix > 0 && ns.character(at: prefix - 1) != 10
        func shifted(_ offset: Int, isStart: Bool) -> Int {
            if offset <= prefix { return offset }
            if offset >= oldTailStart { return offset + (length - oldLength) }
            return isStart ? length - suffix : prefix
        }
        let mappedSpans = spans.map { span -> NotesInlineSpan in
            var mapped = span
            var start = shifted(span.contentRange.location, isStart: true)
            if start == prefix, followsPlainText || (prefix == oldTailStart && span.link != nil) { start = length - suffix }
            let end = shifted(NSMaxRange(span.contentRange), isStart: false)
            mapped.contentRange = NSRange(location: start, length: max(0, end - start))
            return mapped
        }.filter { $0.contentRange.length > 0 }
        var boundaries = Set<Int>([0, length])
        for span in mappedSpans {
            boundaries.insert(min(max(0, span.contentRange.location), length))
            boundaries.insert(min(max(0, span.contentRange.location + span.contentRange.length), length))
        }
        let sorted = boundaries.sorted()
        var runs: [NotesInlineRun] = []
        for index in 0..<(sorted.count - 1) {
            let start = sorted[index]
            let end = sorted[index + 1]
            guard end > start else { continue }
            var styles: NotesInlineStyle = []
            var link: String?
            var color: String?
            for span in mappedSpans where span.contentRange.location < end && span.contentRange.location + span.contentRange.length > start {
                styles.formUnion(span.styles)
                if let spanLink = span.link, link == nil { link = spanLink }
                if let spanColor = span.color, color == nil { color = spanColor }
            }
            runs.append(NotesInlineRun(text: ns.substring(with: NSRange(location: start, length: end - start)),
                                       styles: styles, link: link, color: color))
        }
        return runs
    }

    /// Puts other content after this one.
    mutating func append(_ other: NotesInlineContent) {
        let length = plainUTF16Length
        anchors += other.anchors.map { NotesInlineAnchor(offset: $0.offset + length, id: $0.id) }
        runs += other.runs
        containsUnmodeledSyntax = containsUnmodeledSyntax || other.containsUnmodeledSyntax
        spans = derivedSpans
    }

    /// Rebuilds spans from runs when a block edit produced runs without parser spans.
    var derivedSpans: [NotesInlineSpan] {
        var offset = 0
        var result: [NotesInlineSpan] = []
        for run in runs {
            let length = (run.text as NSString).length
            if length > 0, !run.styles.isEmpty || run.link != nil || run.color != nil {
                result.append(NotesInlineSpan(contentRange: NSRange(location: offset, length: length),
                                              styles: run.styles, link: run.link, color: run.color))
            }
            offset += length
        }
        return result
    }
}
