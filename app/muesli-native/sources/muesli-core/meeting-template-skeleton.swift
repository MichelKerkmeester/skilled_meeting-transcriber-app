// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Template Skeleton
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import Foundation

// MARK: - 2. PLACEHOLDER
/// The placeholders a structured template skeleton may use. The app fills the first three from
/// meeting context; the summary model fills the last three from the transcript and notes.
package enum MeetingTemplatePlaceholder: String, CaseIterable, Hashable, Sendable {
    case title
    case date
    case attendees
    case summary
    case action_items
    case decisions

    package enum Filler: String, Sendable {
        case app
        case model
    }

    package var token: String {
        switch self {
        case .title: return "{{title}}"
        case .date: return "{{date}}"
        case .attendees: return "{{attendees}}"
        case .summary: return "{{summary}}"
        case .action_items: return "{{action_items}}"
        case .decisions: return "{{decisions}}"
        }
    }

    package var filler: Filler {
        switch self {
        case .title, .date, .attendees: return .app
        case .summary, .action_items, .decisions: return .model
        }
    }

    package var isAppFilled: Bool { filler == .app }

    package static let appFilled: [Self] = [.title, .date, .attendees]
    package static let modelFilled: [Self] = [.summary, .action_items, .decisions]

    /// One-line instruction for the model legend. App placeholders carry none.
    package var legendDescription: String? {
        switch self {
        case .title, .date, .attendees:
            return nil
        case .summary:
            return "a concise 2 to 3 sentence overview of why the meeting happened and what it concluded."
        case .action_items:
            return "markdown task list lines starting \"- [ ]\", with owner and timing when mentioned."
        case .decisions:
            return "markdown bullet lines of decisions reached, with owner in parentheses when mentioned."
        }
    }
}

// MARK: - 3. DIAGNOSTIC
package struct MeetingTemplateSkeletonDiagnostic: Equatable, Sendable {
    package enum Code: Equatable, Sendable {
        case unknownPlaceholder(String)
        case malformedPlaceholder
        case unclosedPlaceholder
        case tooLong
    }

    package let code: Code
    /// Character offsets into the skeleton, so an editor can mark the offending token.
    package let range: Range<Int>
    package let message: String
    package let token: String?

    package init(code: Code, range: Range<Int>, message: String, token: String? = nil) {
        self.code = code
        self.range = range
        self.message = message
        self.token = token
    }

    package var isUnknownPlaceholder: Bool {
        if case .unknownPlaceholder = code { return true }
        return false
    }

    package var isMalformedPlaceholder: Bool {
        if case .malformedPlaceholder = code { return true }
        return false
    }

    package var isUnclosedPlaceholder: Bool {
        if case .unclosedPlaceholder = code { return true }
        return false
    }

    package var isTooLong: Bool {
        if case .tooLong = code { return true }
        return false
    }
}

// MARK: - 4. TOKEN
package enum MeetingTemplateSkeletonToken: Equatable, Sendable {
    case literal(String)
    case placeholder(MeetingTemplatePlaceholder)
    case unknownPlaceholder(String)
    case malformed(String)
    case unclosed(String)
}

// MARK: - 5. PARSER
/// Scans a skeleton left to right. `{{{{` yields a literal `{{` and `}}}}` yields a literal `}}`
/// before any placeholder is matched, so a template author can write a literal token in output.
package enum MeetingTemplateSkeletonParser {
    package struct Result: Equatable, Sendable {
        package let tokens: [MeetingTemplateSkeletonToken]
        package let diagnostics: [MeetingTemplateSkeletonDiagnostic]
    }

    package static func parse(_ text: String) -> Result {
        let characters = Array(text)
        let count = characters.count
        var tokens: [MeetingTemplateSkeletonToken] = []
        var diagnostics: [MeetingTemplateSkeletonDiagnostic] = []
        var literal = ""
        var index = 0

        func flushLiteral() {
            guard !literal.isEmpty else { return }
            tokens.append(.literal(literal))
            literal = ""
        }

        while index < count {
            if matches(characters, at: index, "{{{{") {
                literal += "{{"
                index += 4
                continue
            }
            if matches(characters, at: index, "}}}}") {
                literal += "}}"
                index += 4
                continue
            }
            if characters[index] == "{", index + 1 < count, characters[index + 1] == "{" {
                let start = index
                var close = index + 2
                var foundClose = false
                while close + 1 < count {
                    if characters[close] == "}", characters[close + 1] == "}" {
                        foundClose = true
                        break
                    }
                    close += 1
                }
                guard foundClose else {
                    flushLiteral()
                    let raw = String(characters[start..<count])
                    let range = start..<count
                    diagnostics.append(MeetingTemplateSkeletonDiagnostic(
                        code: .unclosedPlaceholder,
                        range: range,
                        message: "Unclosed placeholder at position \(start + 1): \(raw). Close it with }}.",
                        token: raw
                    ))
                    tokens.append(.unclosed(raw))
                    index = count
                    continue
                }
                let raw = String(characters[start..<(close + 2)])
                let name = String(characters[(start + 2)..<close])
                let range = start..<(close + 2)
                flushLiteral()
                if isValidName(name) {
                    if let placeholder = MeetingTemplatePlaceholder(rawValue: name) {
                        tokens.append(.placeholder(placeholder))
                    } else {
                        let nearest = nearestPlaceholderName(to: name)
                        let suggestion = nearest.map { " Nearest allowed placeholder: {{\($0)}}." } ?? ""
                        diagnostics.append(MeetingTemplateSkeletonDiagnostic(
                            code: .unknownPlaceholder(name),
                            range: range,
                            message: "Unknown placeholder \(raw).\(suggestion)",
                            token: raw
                        ))
                        tokens.append(.unknownPlaceholder(name))
                    }
                } else {
                    var message = "Malformed placeholder \(raw). Use {{name}} with a lowercase name such as {{title}}."
                    if let nearest = nearestPlaceholderName(to: name) {
                        message += " Nearest allowed placeholder: {{\(nearest)}}."
                    }
                    diagnostics.append(MeetingTemplateSkeletonDiagnostic(
                        code: .malformedPlaceholder,
                        range: range,
                        message: message,
                        token: raw
                    ))
                    tokens.append(.malformed(raw))
                }
                index = close + 2
                continue
            }
            literal.append(characters[index])
            index += 1
        }
        flushLiteral()
        return Result(tokens: tokens, diagnostics: diagnostics)
    }

    package static func isValidName(_ name: String) -> Bool {
        guard let first = name.first, first >= "a", first <= "z" else { return false }
        for character in name.dropFirst() {
            if character >= "a", character <= "z" { continue }
            if character >= "0", character <= "9" { continue }
            if character == "_" { continue }
            return false
        }
        return true
    }

    package static func nearestPlaceholderName(to name: String) -> String? {
        let candidates = MeetingTemplatePlaceholder.allCases.map(\.rawValue)
        let target = name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return candidates.min { lhs, rhs in
            distance(lhs, target) < distance(rhs, target)
        }
    }

    private static func distance(_ lhs: String, _ rhs: String) -> Int {
        let a = Array(lhs)
        let b = Array(rhs)
        if a.isEmpty { return b.count }
        if b.isEmpty { return a.count }
        var previous = Array(0...b.count)
        var current = [Int](repeating: 0, count: b.count + 1)
        for i in 1...a.count {
            current[0] = i
            for j in 1...b.count {
                let cost = a[i - 1] == b[j - 1] ? 0 : 1
                current[j] = min(previous[j] + 1, current[j - 1] + 1, previous[j - 1] + cost)
            }
            previous = current
        }
        return previous[b.count]
    }

    private static func matches(_ characters: [Character], at index: Int, _ literal: String) -> Bool {
        let expected = Array(literal)
        guard index + expected.count <= characters.count else { return false }
        for offset in 0..<expected.count where characters[index + offset] != expected[offset] {
            return false
        }
        return true
    }
}

// MARK: - 6. VALIDATOR
package enum MeetingTemplateSkeletonValidator {
    package static let maximumByteLength = 16_384
    package static let maximumLengthLabel = "16 KB"

    /// Empty and whitespace-only skeletons are prompt-only templates, not skeletons.
    package static func normalized(_ skeleton: String?) -> String? {
        guard let skeleton, !skeleton.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return nil
        }
        return skeleton
    }

    package static func validate(_ skeleton: String?) -> [MeetingTemplateSkeletonDiagnostic] {
        guard let skeleton = normalized(skeleton) else { return [] }
        var diagnostics = MeetingTemplateSkeletonParser.parse(skeleton).diagnostics
        if skeleton.utf8.count > maximumByteLength {
            diagnostics.append(MeetingTemplateSkeletonDiagnostic(
                code: .tooLong,
                range: 0..<skeleton.count,
                message: "The output skeleton is over \(maximumLengthLabel) (\(maximumByteLength) bytes). Shorten it before saving.",
                token: nil
            ))
        }
        return diagnostics
    }

    package static func isValid(_ skeleton: String?) -> Bool {
        validate(skeleton).isEmpty
    }

    package static func firstMessage(_ diagnostics: [MeetingTemplateSkeletonDiagnostic]) -> String? {
        diagnostics.first?.message
    }
}

// MARK: - 7. FILL CONTEXT
package struct MeetingTemplateFillContext: Equatable, Sendable {
    package var title: String?
    package var date: String?
    package var attendees: [String]

    package init(title: String? = nil, date: String? = nil, attendees: [String] = []) {
        self.title = title
        self.date = date
        self.attendees = attendees
    }

    package init(
        title: String?,
        startDate: Date?,
        attendees: [String],
        dateFormatter: (Date) -> String = { MeetingTemplateSkeleton.formatDate($0) }
    ) {
        self.title = title
        self.date = startDate.map(dateFormatter)
        self.attendees = attendees
    }

    package var renderedTitle: String {
        let trimmed = title?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return trimmed.isEmpty ? "Untitled meeting" : trimmed
    }

    package var renderedDate: String {
        let trimmed = date?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return trimmed.isEmpty ? "Date not recorded" : trimmed
    }

    package var renderedAttendees: String {
        let names = attendees
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        return names.isEmpty ? "None noted." : names.joined(separator: ", ")
    }
}

// MARK: - 8. PREVIEW FIXTURE
/// Invented meeting data for the preview. It never reads the operator's library.
package struct MeetingTemplatePreviewFixture: Identifiable, Equatable, Sendable {
    package let id: String
    package let title: String
    package let date: String?
    package let attendees: [String]
    package let summary: String
    package let actionItems: String
    package let decisions: String

    package init(
        id: String,
        title: String,
        date: String?,
        attendees: [String],
        summary: String,
        actionItems: String,
        decisions: String
    ) {
        self.id = id
        self.title = title
        self.date = date
        self.attendees = attendees
        self.summary = summary
        self.actionItems = actionItems
        self.decisions = decisions
    }

    package var fillContext: MeetingTemplateFillContext {
        MeetingTemplateFillContext(title: title, date: date, attendees: attendees)
    }
}

// MARK: - 9. RENDERER
package enum MeetingTemplateSkeleton {
    package static let skeletonInstruction = "Use this output skeleton exactly. Keep every heading, list marker and literal line in order. Do not add headings outside the skeleton. Replace each model placeholder with the meeting content; do not output its braces. If a model placeholder has no content, write \"None noted.\""

    package static let previewSampleNotice = "Model placeholders show sample content from an invented fixture."

    package static let fixturePlanningSession = MeetingTemplatePreviewFixture(
        id: "fixture-planning-session",
        title: "Fixture Planning Session",
        date: "2026-10-14",
        attendees: ["Fixture Owner", "Fixture Reviewer"],
        summary: "The fixture team agreed on the launch checklist and split the remaining review work between the two owners.",
        actionItems: "- [ ] Fixture Owner: review the launch checklist\n- [ ] Fixture Reviewer: confirm the fixture date",
        decisions: "- Launch checklist approved (Fixture Owner)\n- Fixture date set to 2026-10-14 (Fixture Reviewer)"
    )

    package static let fixtureCustomerCall = MeetingTemplatePreviewFixture(
        id: "fixture-customer-call",
        title: "Fixture Customer Call",
        date: nil,
        attendees: ["Fixture Owner"],
        summary: "The fixture customer asked for a follow-up on the sample rollout and confirmed the current setup works.",
        actionItems: "- [ ] Fixture Owner: send the follow-up summary",
        decisions: "- Keep the sample rollout plan unchanged (Fixture Customer)"
    )

    package static let fixtures: [MeetingTemplatePreviewFixture] = [
        fixturePlanningSession,
        fixtureCustomerCall,
    ]

    package static var defaultFixture: MeetingTemplatePreviewFixture {
        fixtures[0]
    }

    package static func formatDate(_ date: Date, locale: Locale = .current, timeZone: TimeZone = .current) -> String {
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.timeZone = timeZone
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter.string(from: date)
    }

    package static var modelLegendLines: [String] {
        MeetingTemplatePlaceholder.modelFilled.compactMap { placeholder in
            guard let description = placeholder.legendDescription else { return nil }
            return "- \(placeholder.token): \(description)"
        }
    }

    package static func renderAppPlaceholders(skeleton: String, context: MeetingTemplateFillContext) -> String {
        let parsed = MeetingTemplateSkeletonParser.parse(skeleton)
        var result = ""
        for token in parsed.tokens {
            switch token {
            case .literal(let text):
                result += text
            case .placeholder(let placeholder):
                switch placeholder {
                case .title: result += context.renderedTitle
                case .date: result += context.renderedDate
                case .attendees: result += context.renderedAttendees
                case .summary, .action_items, .decisions: result += placeholder.token
                }
            case .unknownPlaceholder(let name):
                result += "{{\(name)}}"
            case .malformed(let text):
                result += text
            case .unclosed(let text):
                result += text
            }
        }
        return result
    }

    /// Builds the template portion appended after the base instructions. Prompt-only templates do
    /// not call this, so their instruction text stays byte-identical.
    package static func instructionBlock(
        prompt: String,
        skeleton: String,
        context: MeetingTemplateFillContext
    ) -> String {
        let promptPortion = templatePromptPortion(prompt)
        let skeletonBlock = [
            skeletonInstruction,
            "Model placeholders:\n" + modelLegendLines.joined(separator: "\n"),
            "Output skeleton:\n" + renderAppPlaceholders(skeleton: skeleton, context: context),
        ].joined(separator: "\n\n")
        if let promptPortion, !promptPortion.isEmpty {
            return "\n\n" + promptPortion + "\n\n" + skeletonBlock
        }
        return "\n\n" + skeletonBlock
    }

    package static func preview(skeleton: String, fixture: MeetingTemplatePreviewFixture) -> String {
        let parsed = MeetingTemplateSkeletonParser.parse(skeleton)
        let context = fixture.fillContext
        var result = ""
        for token in parsed.tokens {
            switch token {
            case .literal(let text):
                result += text
            case .placeholder(let placeholder):
                switch placeholder {
                case .title: result += context.renderedTitle
                case .date: result += context.renderedDate
                case .attendees: result += context.renderedAttendees
                case .summary: result += fixture.summary
                case .action_items: result += fixture.actionItems
                case .decisions: result += fixture.decisions
                }
            case .unknownPlaceholder(let name):
                result += "{{\(name)}}"
            case .malformed(let text):
                result += text
            case .unclosed(let text):
                result += text
            }
        }
        return result
    }

    package static func preview(
        template: MeetingTemplateSnapshot,
        fixture: MeetingTemplatePreviewFixture
    ) -> String {
        guard let skeleton = MeetingTemplateSkeletonValidator.normalized(template.skeleton),
              MeetingTemplateSkeletonValidator.isValid(skeleton) else {
            return template.prompt
        }
        return preview(skeleton: skeleton, fixture: fixture)
    }

    package static func instructionTail(
        prompt: String,
        skeleton: String?,
        fixture: MeetingTemplatePreviewFixture
    ) -> String {
        if let skeleton = MeetingTemplateSkeletonValidator.normalized(skeleton),
           MeetingTemplateSkeletonValidator.isValid(skeleton) {
            return instructionBlock(prompt: prompt, skeleton: skeleton, context: fixture.fillContext)
                .trimmingCharacters(in: .whitespacesAndNewlines)
        }
        guard !prompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return "" }
        return ("Follow this note template exactly:\n\n" + prompt)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func templatePromptPortion(_ prompt: String) -> String? {
        let marker = "\n\nWrite the notes in "
        if let range = prompt.range(of: marker, options: .backwards), prompt.hasSuffix(".") {
            let sentence = String(prompt[range.upperBound...])
            if !sentence.contains("\n"), sentence.count <= 60 {
                let core = String(prompt[..<range.lowerBound])
                if core.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    return "Write the notes in " + sentence
                }
                return "Follow this note template exactly:\n\n" + core + "\n\nWrite the notes in " + sentence
            }
        }
        if prompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return nil
        }
        return "Follow this note template exactly:\n\n" + prompt
    }
}
