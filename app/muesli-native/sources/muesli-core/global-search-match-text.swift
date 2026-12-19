// ───────────────────────────────────────────────────────────────
// MODULE: Global Search Match Text
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// How many times a search matches in one item, and which sentence a result row shows for it.
// The index marks every match it made with two control characters, so the count and the
// sentence come from the index's own match instead of a second scan with other rules.
// MARK: - 1. IMPORTS
import Foundation

// MARK: - 2. MATCH SUMMARY
/// What a result row shows about its match: how often the query matches in the item and one
/// sentence that holds a match, empty when no sentence outside the title and the attendee list
/// holds one.
public struct GlobalSearchMatchSummary: Sendable, Equatable {
    public let count: Int
    public let excerpt: String

    public init(count: Int, excerpt: String) {
        self.count = count
        self.excerpt = excerpt
    }
}

// MARK: - 3. MARKED TEXT
public enum GlobalSearchMatchText {
    /// Put before and after each match by the index's highlight function. Neither character can
    /// be typed into a transcript or a note, so a mark always means a match.
    public static let open: Character = "\u{1}"
    public static let close: Character = "\u{2}"
    /// How much of the sentence an excerpt keeps around the first match. The short lead trims the
    /// opening words first and reserves the window for the text after the hit, so the detail that
    /// tells two results apart, such as a date after the match, survives in a one-line row.
    static let excerptLead = 12
    static let excerptTrail = 36

    /// The number of marked matches in `text`, read from its UTF-8 bytes.
    public static func markCount<S: StringProtocol>(_ text: S) -> Int {
        text.utf8.reduce(0) { $1 == 0x01 ? $0 + 1 : $0 }
    }

    /// The summary of one item from its marked title and text. `attendeeLines` is how many lines
    /// at the end of the text list the meeting's attendees: their names match a person's search
    /// without the meeting mentioning them, so those lines neither count nor give the excerpt.
    /// Pass nil for `title` when the title is a copy of the text or a fixed label. The excerpt is
    /// the first marked sentence of the notes, else the first of the transcript, and a line that
    /// lists attendees or email addresses never gives it. The text is read once, line by line in
    /// UTF-8, so a long transcript costs one pass.
    public static func summary(title: String?, text: String, attendeeLines: Int = 0) -> GlobalSearchMatchSummary {
        var lines = text.utf8.split(separator: 0x0A, omittingEmptySubsequences: false)
        if attendeeLines > 0 { lines.removeLast(min(attendeeLines, lines.count)) }
        var count = title.map { markCount($0) } ?? 0
        var notesSentence: String?
        var transcriptSentence: String?
        for bytes in lines {
            let marks = bytes.reduce(0) { $1 == 0x01 ? $0 + 1 : $0 }
            guard marks > 0 else { continue }
            count += marks
            guard notesSentence == nil else { continue }
            let line = Substring(bytes)
            let isTranscript = transcriptPrefix(in: line) != nil
            if isTranscript && transcriptSentence != nil { continue }
            guard !isListLine(line), let sentence = sentence(in: line) else { continue }
            if isTranscript { transcriptSentence = sentence } else { notesSentence = sentence }
        }
        return GlobalSearchMatchSummary(count: count, excerpt: notesSentence ?? transcriptSentence ?? "")
    }

    /// The sentence around the first match of a marked line, without the line's timestamp,
    /// speaker or list mark and without the marks, cut at word breaks to about 40 characters
    /// before the match and 100 after it. Nil when the only match is in the speaker's name.
    static func sentence(in line: Substring) -> String? {
        var body = line
        if let prefix = transcriptPrefix(in: body) { body = body[prefix.upperBound...] }
        if let mark = listMarkPrefix(in: body) { body = body[mark.upperBound...] }
        let characters = Array(body)
        guard let first = characters.firstIndex(of: open) else { return nil }
        let terminators: Set<Character> = [".", "!", "?"]
        var start = 0
        var index = first - 1
        while index > 0 {
            if characters[index].isWhitespace && terminators.contains(characters[index - 1]) {
                start = index + 1
                break
            }
            index -= 1
        }
        var end = characters.count
        index = first
        while index < characters.count {
            if terminators.contains(characters[index])
                && (index + 1 == characters.count || characters[index + 1].isWhitespace) {
                end = index + 1
                break
            }
            index += 1
        }
        let sentence = shortened(Array(characters[start..<end]), around: first - start)
        let plain = String(sentence.filter { $0 != open && $0 != close })
            .split(whereSeparator: \.isWhitespace).joined(separator: " ")
        return plain.isEmpty ? nil : plain
    }

    /// The text cut to the shared excerpt window around the first match of any term, at word
    /// breaks, with an ellipsis where text was left out. A text that holds no match comes back
    /// unchanged so its caller draws it plain.
    public static func excerptWindow(_ text: String, terms: [String]) -> String {
        guard !terms.isEmpty else { return text }
        let markedText = marked(text, terms: terms)
        guard let openIndex = markedText.firstIndex(of: open) else { return text }
        let matchOffset = markedText.distance(from: markedText.startIndex, to: openIndex)
        return String(shortened(Array(text), around: matchOffset))
    }

    /// The sentence cut to a window of `excerptLead + excerptTrail` characters around the first
    /// hit, at word breaks, with an ellipsis where text was left out. The short lead trims opening
    /// words first so text after the match survives. When the window runs past either end of the
    /// sentence it slides back inside, so a match near the start keeps as much text after it as
    /// the window holds and a match near the end still shows the hit.
    private static func shortened(_ sentence: [Character], around match: Int) -> [Character] {
        guard sentence.count > excerptLead + excerptTrail else { return sentence }
        var lower = max(0, match - excerptLead)
        var upper = min(sentence.count, match + excerptTrail)
        while lower > 0 && !sentence[lower - 1].isWhitespace { lower -= 1 }
        while upper < sentence.count && !sentence[upper].isWhitespace { upper += 1 }
        var cut = Array(sentence[lower..<upper])
        if lower > 0 { cut.insert(contentsOf: "… ", at: 0) }
        if upper < sentence.count { cut.append(contentsOf: " …") }
        return cut
    }

    /// A line that lists people rather than says something: an attendee or recipient label, or
    /// an email address.
    static func isListLine<S: StringProtocol>(_ line: S) -> Bool {
        let plain = String(line.filter { $0 != open && $0 != close })
        let lowered = plain.trimmingCharacters(in: .whitespaces).lowercased()
        let labels = ["attendees", "attendee", "participants", "invitees", "guests", "to:", "cc:", "bcc:", "from:"]
        if labels.contains(where: { lowered.hasPrefix($0) }) { return true }
        return plain.split(whereSeparator: { $0.isWhitespace || $0 == "," || $0 == ";" }).contains { isEmailAddress($0) }
    }

    /// A snippet without the lines that list people, its other lines joined with a space.
    public static func withoutListLines(_ snippet: String) -> String {
        let lines = snippet.split(separator: "\n", omittingEmptySubsequences: true)
        guard lines.count > 1 || lines.contains(where: { isListLine($0) }) else { return snippet }
        return lines.filter { !isListLine($0) }.map { $0.trimmingCharacters(in: .whitespaces) }.joined(separator: " ")
    }

    /// A word shaped like an email address: text, an at sign, a domain with a dot and a two
    /// letter or longer ending.
    private static func isEmailAddress(_ word: Substring) -> Bool {
        let trimmed = word.trimmingCharacters(in: CharacterSet(charactersIn: "<>()[]\"'."))
        let parts = trimmed.split(separator: "@", omittingEmptySubsequences: false)
        guard parts.count == 2, !parts[0].isEmpty, let dot = parts[1].lastIndex(of: ".") else { return false }
        let ending = parts[1][parts[1].index(after: dot)...]
        return parts[1].startIndex < dot && ending.count >= 2 && ending.allSatisfy(\.isLetter)
    }

    /// The `[00:01:02] Speaker:` start of a transcript line, when the line has one: a bracketed
    /// time, then a speaker name of up to 40 characters and a colon when one follows.
    static func transcriptPrefix(in line: Substring) -> Range<Substring.Index>? {
        var index = line.firstIndex { !$0.isWhitespace } ?? line.endIndex
        guard index < line.endIndex, line[index] == "[",
              let closing = line[index...].firstIndex(of: "]") else { return nil }
        let time = line[line.index(after: index)..<closing].split(separator: ":", omittingEmptySubsequences: false)
        guard (2...3).contains(time.count),
              time.allSatisfy({ !$0.isEmpty && $0.count <= 2 && $0.allSatisfy(\.isNumber) }) else { return nil }
        index = skippingSpaces(in: line, from: line.index(after: closing))
        if let colon = line[index...].prefix(41).firstIndex(of: ":"),
           colon > index, !line[index..<colon].contains(where: { $0 == "[" || $0 == "]" }) {
            index = skippingSpaces(in: line, from: line.index(after: colon))
        }
        return line.startIndex..<index
    }

    /// A Markdown heading, bullet, checkbox or number at the start of a notes line.
    private static func listMarkPrefix(in line: Substring) -> Range<Substring.Index>? {
        let start = skippingSpaces(in: line, from: line.startIndex)
        guard start < line.endIndex else { return nil }
        var index = start
        let first = line[index]
        if first == "#" {
            while index < line.endIndex, line[index] == "#" { index = line.index(after: index) }
        } else if first == "-" || first == "*" || first == "+" {
            index = line.index(after: index)
            let box = skippingSpaces(in: line, from: index)
            if line[box...].hasPrefix("[ ]") || line[box...].hasPrefix("[x]") || line[box...].hasPrefix("[X]") {
                index = line.index(box, offsetBy: 3)
            }
        } else if first.isNumber {
            while index < line.endIndex, line[index].isNumber { index = line.index(after: index) }
            guard index < line.endIndex, line[index] == "." || line[index] == ")" else { return nil }
            index = line.index(after: index)
        } else {
            return nil
        }
        guard index < line.endIndex, line[index].isWhitespace else { return nil }
        return line.startIndex..<skippingSpaces(in: line, from: index)
    }

    private static func skippingSpaces(in line: Substring, from index: Substring.Index) -> Substring.Index {
        line[index...].firstIndex { !$0.isWhitespace } ?? line.endIndex
    }

    // MARK: - 4. MARKING PLAIN TEXT
    /// `text` with every case and diacritic insensitive occurrence of any term marked, the way
    /// the index marks its matches, for a source the index does not hold, such as screen history.
    public static func marked(_ text: String, terms: [String]) -> String {
        var found: [Range<String.Index>] = []
        for term in terms where !term.isEmpty {
            var start = text.startIndex
            while start < text.endIndex,
                  let match = text.range(of: term, options: [.caseInsensitive, .diacriticInsensitive],
                                         range: start..<text.endIndex) {
                found.append(match)
                start = match.upperBound
            }
        }
        guard !found.isEmpty else { return text }
        found.sort { $0.lowerBound < $1.lowerBound }
        var merged: [Range<String.Index>] = []
        for range in found {
            if let last = merged.last, range.lowerBound <= last.upperBound {
                merged[merged.count - 1] = last.lowerBound..<max(last.upperBound, range.upperBound)
            } else {
                merged.append(range)
            }
        }
        var result = ""
        var cursor = text.startIndex
        for range in merged {
            result += text[cursor..<range.lowerBound]
            result.append(open)
            result += text[range]
            result.append(close)
            cursor = range.upperBound
        }
        result += text[cursor...]
        return result
    }
}
