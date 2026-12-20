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
}

struct NotesInlineRun: Equatable, Sendable {
    var text: String
    var styles: NotesInlineStyle
    var link: String?
    var color: String?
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
                let anchorOffset = max(segmentStart, min(runLength, orderedAnchors[anchorIndex].offset - cursor))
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
                   close.location > index + 7 {
                    flush()
                    let identifier = source.substring(with: NSRange(location: index + 7, length: close.location - (index + 7)))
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
                   let spanClose = find("</span>", in: source, from: NSMaxRange(quoteClose), limit: limit) {
                    let nameRange = NSRange(
                        location: index + (colorPrefix as NSString).length,
                        length: quoteClose.location - (index + (colorPrefix as NSString).length)
                    )
                    let colorName = source.substring(with: nameRange)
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
                if let closeBracket = find("]", in: source, from: index + 1, limit: limit),
                   closeBracket.location + 1 < limit,
                   source.character(at: closeBracket.location + 1) == 40,
                   let closeParen = find(")", in: source, from: closeBracket.location + 2, limit: limit) {
                    let destination = source.substring(
                        with: NSRange(location: closeBracket.location + 2, length: closeParen.location - (closeBracket.location + 2))
                    )
                    if !destination.isEmpty {
                        flush()
                        let labelRange = NSRange(location: index + 1, length: closeBracket.location - (index + 1))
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

    private static func imageEnd(_ source: NSString, from start: Int, limit: Int) -> Int? {
        guard let bracketClose = find("](", in: source, from: start + 2, limit: limit),
              let closeParen = find(")", in: source, from: NSMaxRange(bracketClose), limit: limit) else { return nil }
        return NSMaxRange(closeParen)
    }
}

// MARK: - 3. TASK METADATA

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
    /// text are left alone because they are ordinary prose.
    static func parseTaskContent(_ rawContent: String) -> (body: String, metadata: NotesTaskMetadata) {
        var remaining = rawContent.trimmingCharacters(in: .whitespaces)
        var metadata = NotesTaskMetadata()
        var changed = true
        while changed {
            changed = false
            if let slug = stripTrailing(prefix: "@owner(", suffix: ")", from: &remaining), isValidOwnerSlug(slug) {
                metadata.ownerSlug = slug
                changed = true
            } else if let date = stripTrailing(prefix: "@due(", suffix: ")", from: &remaining), isValidDueDate(date) {
                metadata.dueDate = date
                changed = true
            } else if let timestamp = stripTrailingTimestamp(from: &remaining) {
                metadata.timestamp = timestamp
                changed = true
            }
        }
        return (remaining.trimmingCharacters(in: .whitespaces), metadata)
    }

    private static func stripTrailing(prefix: String, suffix: String, from text: inout String) -> String? {
        let trimmed = text.trimmingCharacters(in: .whitespaces)
        guard trimmed.hasSuffix(suffix), let start = trimmed.range(of: prefix, options: .backwards) else { return nil }
        let valueStart = start.upperBound
        let valueEnd = trimmed.index(trimmed.endIndex, offsetBy: -suffix.count)
        guard valueStart <= valueEnd else { return nil }
        let before = trimmed[..<start.lowerBound]
        guard before.isEmpty || before.last?.isWhitespace == true else { return nil }
        let value = String(trimmed[valueStart..<valueEnd])
        guard !value.isEmpty, !value.contains(where: \.isWhitespace) else { return nil }
        text = String(before).trimmingCharacters(in: .whitespaces)
        return value
    }

    private static func stripTrailingTimestamp(from text: inout String) -> NotesTimestampLink? {
        let trimmed = text.trimmingCharacters(in: .whitespaces)
        guard trimmed.hasSuffix(")"), let marker = trimmed.range(of: "](#t=", options: .backwards) else { return nil }
        guard let openBracket = trimmed[..<marker.lowerBound].lastIndex(of: "[") else { return nil }
        let label = String(trimmed[trimmed.index(after: openBracket)..<marker.lowerBound])
        let digitsStart = marker.upperBound
        let digitsEnd = trimmed.index(before: trimmed.endIndex)
        guard digitsStart <= digitsEnd else { return nil }
        let digits = String(trimmed[digitsStart..<digitsEnd])
        guard !digits.isEmpty, digits.allSatisfy(\.isNumber) else { return nil }
        let before = trimmed[..<openBracket]
        guard before.isEmpty || before.last?.isWhitespace == true else { return nil }
        guard let link = NotesTimestampLink.parse(label: label, destination: "#t=\(digits)") else { return nil }
        text = String(before).trimmingCharacters(in: .whitespaces)
        return link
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
}

struct NotesTogglePayload: Equatable, Sendable {
    var summary: String
    var body: String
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
            return toggle?.summary ?? text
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
            return String(source.dropLast(trailingTerminator.count))
        }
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
            let content = (inline?.canonicalMarkdown ?? text).replacingOccurrences(of: "\n", with: lineEnding)
            lines = [String(repeating: "#", count: max(1, min(level, 3))) + " " + content]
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
            lines = ["\(number)\(delimiter) \(inline?.canonicalMarkdown ?? text)"]
        case .task:
            var marker: Character = "-"
            if case .bullet(let character) = listMarker { marker = character }
            let state = (task?.isChecked ?? false) ? "x" : " "
            let content = inline?.canonicalMarkdown ?? text
            var line = "\(marker) [\(state)] "
            if !content.isEmpty { line += content }
            if let suffix = task?.suffix, !suffix.isEmpty {
                line += content.isEmpty ? suffix : " " + suffix
            }
            lines = [line]
        case .quote:
            if text.isEmpty {
                lines = [">"]
            } else {
                lines = text.components(separatedBy: "\n").map { $0.isEmpty ? ">" : "> \($0)" }
            }
        case .callout:
            lines = ["> [!\(calloutKind ?? "NOTE")]"]
            if !text.isEmpty {
                lines += text.components(separatedBy: "\n").map { $0.isEmpty ? ">" : "> \($0)" }
            }
        case .divider:
            lines = [text.isEmpty ? "---" : text]
        case .codeBlock:
            guard let payload = code else { return source }
            lines = [payload.fence + payload.info] + payload.bodyLines
            if let closing = payload.closingFenceLine { lines.append(closing) }
        case .toggle:
            guard let payload = toggle else { return source }
            lines = ["<details>", "<summary>\(payload.summary)</summary>"]
            if !payload.body.isEmpty {
                lines.append("")
                lines += payload.body.components(separatedBy: "\n")
            }
            lines.append("</details>")
        case .opaque:
            return source
        }
        return lines.joined(separator: lineEnding) + trailingTerminator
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
        return NotesTaskProgress(completed: tasks.filter(\.isChecked).count, total: tasks.count)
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

    static func parse(_ source: String) -> NotesBlockDocument {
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
                if lines[cursor].content.lowercased().contains("</details>") {
                    closeIndex = cursor
                    break
                }
                cursor += 1
            }
            if let closeIndex {
                let end = closeIndex + 1
                let inner = (start + 1..<closeIndex).map { lines[$0].content }
                var summary = ""
                var summaryLineIndex: Int?
                for (offset, value) in inner.enumerated() {
                    let trimmedValue = value.trimmingCharacters(in: .whitespaces)
                    if trimmedValue.lowercased().hasPrefix("<summary>"), trimmedValue.lowercased().hasSuffix("</summary>") {
                        summary = String(trimmedValue.dropFirst(9).dropLast(10))
                        summaryLineIndex = offset
                        break
                    }
                }
                var bodyLines: [String] = []
                if let summaryLineIndex {
                    bodyLines = Array(inner[(summaryLineIndex + 1)...])
                } else {
                    bodyLines = inner
                }
                while bodyLines.first?.trimmingCharacters(in: .whitespaces).isEmpty == true { bodyLines.removeFirst() }
                while bodyLines.last?.trimmingCharacters(in: .whitespaces).isEmpty == true { bodyLines.removeLast() }
                let payload = NotesTogglePayload(summary: summary, body: bodyLines.joined(separator: "\n"))
                return makeBlock(kind: .toggle, lines: lines, start: start, end: end, text: summary, toggle: payload)
            }
            let end = consumeHTMLBlock(lines: lines, at: start)
            return makeBlock(kind: .opaque(.rawHTML), lines: lines, start: start, end: end, text: trimmed)
        }

        // GFM table: header line plus delimiter row plus pipe rows.
        if content.contains("|"), start + 1 < lines.count, isTableDelimiter(lines[start + 1].content) {
            var end = start + 2
            while end < lines.count, !lines[end].isBlank, lines[end].content.contains("|") { end += 1 }
            return makeBlock(kind: .opaque(.table), lines: lines, start: start, end: end, text: trimmed)
        }

        // Setext heading: a plain line followed by an equals or dash underline.
        if start + 1 < lines.count, isSetextUnderline(lines[start + 1].content), !startsBlockConstruct(content) {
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
                return makeBlock(
                    kind: .callout,
                    lines: lines,
                    start: start,
                    end: end,
                    text: contentLines.joined(separator: "\n"),
                    calloutKind: callout.kind
                )
            }
            return makeBlock(kind: .quote, lines: lines, start: start, end: end, text: stripped.joined(separator: "\n"))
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
            let inline = NotesInlineParser.parse(parsed.body)
            if inline.containsUnmodeledSyntax {
                return makeBlock(kind: .opaque(.unmodeledInline), lines: lines, start: start, end: start + 1, text: parsed.body)
            }
            var metadata = parsed.metadata
            metadata.isChecked = parsed.checked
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

    private static func isClosingFence(_ content: String, marker: String) -> Bool {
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
        guard !trimmed.isEmpty else { return false }
        let first = trimmed.first!
        guard first == "=" || first == "-" else { return false }
        return trimmed.allSatisfy { $0 == first }
    }

    private static func isChapterMarkerLine(_ content: String) -> Bool {
        let trimmed = content.trimmingCharacters(in: .whitespaces)
        guard let space = trimmed.firstIndex(where: { $0 == " " || $0 == "\t" }) else { return false }
        let token = String(trimmed[..<space])
        guard ContextRailModel.clockSeconds(token) != nil else { return false }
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

    private static func isDividerLine(_ content: String) -> Bool {
        guard content.allSatisfy({ $0 == "-" }) else { return false }
        return content.count >= 3
    }

    private static func isOpaqueThematicBreak(_ content: String) -> Bool {
        let trimmed = content.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return false }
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
            if character.isNumber { digits += 1 } else { break }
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
        while end < lines.count, !lines[end].isBlank { end += 1 }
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
    /// notes for the context rail while hiding it from the editable prose.
    var isChapterMarker: Bool {
        let plain = (inline?.plainText ?? text).trimmingCharacters(in: .whitespaces)
        guard let space = plain.firstIndex(where: { $0 == " " || $0 == "\t" }) else { return false }
        let token = String(plain[..<space])
        guard ContextRailModel.clockSeconds(token) != nil else { return false }
        return !plain[plain.index(after: space)...].trimmingCharacters(in: .whitespaces).isEmpty
    }

    /// The plain rendered text the editor's text view draws for this block. Inline delimiters are
    /// presentation, so the view draws styled runs without them. Task metadata, block markers and
    /// trailing seek links are drawn as chips beside the text.
    var renderedText: String {
        switch kind {
        case .task:
            return inline?.plainText ?? text
        case .paragraph, .heading, .bulletedList, .numberedList, .quote, .callout:
            var plain = inline?.plainText ?? text
            if let timestamp = timestampLink, let range = plain.range(of: timestamp.display, options: .backwards) {
                plain.removeSubrange(range)
                plain = plain.trimmingCharacters(in: .whitespaces)
            }
            return plain
        case .codeBlock:
            return code?.bodyText ?? text
        case .toggle:
            return toggle?.summary ?? text
        case .divider:
            return ""
        case .opaque:
            return String(source.dropLast(trailingTerminator.count))
        }
    }
}

extension NotesInlineContent {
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
