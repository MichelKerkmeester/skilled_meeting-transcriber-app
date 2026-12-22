// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Templates View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import AppKit
import SwiftUI
import UniformTypeIdentifiers
import TranscriberCore

// MARK: - 2. TEMPLATES PAGE LOGIC
/// Pure page helpers behind the Templates page: duplicate naming, bounded moves, dirty and save
/// checks, import banner mapping and fixture preview selection.
enum MeetingTemplatesPageLogic {
    enum MoveDirection {
        case up
        case down
    }

    struct Draft: Equatable {
        var id: String?
        var name: String
        var prompt: String
        var icon: String
        var skeleton: String

        init(
            id: String? = nil,
            name: String = "",
            prompt: String = "",
            icon: String = MeetingTemplates.customIconFallback,
            skeleton: String = ""
        ) {
            self.id = id
            self.name = name
            self.prompt = prompt
            self.icon = icon
            self.skeleton = skeleton
        }

        init(template: CustomMeetingTemplate) {
            self.init(
                id: template.id,
                name: template.name,
                prompt: template.prompt,
                icon: MeetingTemplates.normalizedCustomIcon(named: template.icon),
                skeleton: template.skeleton ?? ""
            )
        }
    }

    struct SaveCheck: Equatable {
        let nameError: Bool
        let contentError: Bool
        let skeletonDiagnostics: [MeetingTemplateSkeletonDiagnostic]
        let normalizedSkeleton: String?
        let canSave: Bool
    }

    struct ImportBanner: Equatable {
        let message: String
        let isError: Bool
    }

    static let listColumnWidth: CGFloat = 270
    /// The list column grows with the page up to this width, so a wide window gives the list a
    /// share of the room instead of leaving it a thin strip beside a stretched editor.
    static let listColumnMaxWidth: CGFloat = 320
    /// The list's share of the page width between its minimum and maximum.
    static let listColumnShare: CGFloat = 0.24

    /// The list column's width in zoomed points for a page `width` in zoomed points: a quarter of
    /// the page, never narrower than the 270 point list nor wider than 320 points.
    static func listColumnWidth(pageWidth width: CGFloat, scale: CGFloat = TranscriberTheme.zoom.factor) -> CGFloat {
        min(max(width * listColumnShare, listColumnWidth * scale), listColumnMaxWidth * scale)
    }
    /// The list column's inset above its first section heading, in unzoomed points.
    static let listTopInset: CGFloat = 4
    /// Where the detail beside the list starts: the list's inset plus the heading's own top
    /// padding, so the editor's first row and the list's first heading share a top edge.
    static var detailTopInset: CGFloat { rem(listTopInset) + TranscriberListSectionHeader.topInset }
    static let singleColumnThreshold: CGFloat = 900
    static let minimumWindowWidth: CGFloat = DashboardWindowLayout.minimumContentWidth
    static let minimumWindowHeight: CGFloat = DashboardWindowLayout.minimumContentHeight

    static func showsSingleColumn(width: CGFloat) -> Bool {
        width < singleColumnThreshold
    }

    static func duplicatedName(for name: String, existingNames: [String]) -> String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let base = trimmed.isEmpty ? "Template Copy" : "\(trimmed) Copy"
        let existing = Set(existingNames.map { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() })
        if !existing.contains(base.lowercased()) { return base }
        var suffix = 2
        while existing.contains("\(base) \(suffix)".lowercased()) {
            suffix += 1
        }
        return "\(base) \(suffix)"
    }

    static func destinationIndex(from index: Int, direction: MoveDirection, count: Int) -> Int? {
        guard count > 1, index >= 0, index < count else { return nil }
        let target = direction == .up ? index - 1 : index + 1
        guard target >= 0, target < count else { return nil }
        return target
    }

    static func moved<T>(_ items: [T], at index: Int, direction: MoveDirection) -> [T] {
        guard let target = destinationIndex(from: index, direction: direction, count: items.count) else {
            return items
        }
        var copy = items
        let item = copy.remove(at: index)
        copy.insert(item, at: target)
        return copy
    }

    static func isDirty(draft: Draft, original: Draft?) -> Bool {
        if let original {
            return draft != original
        }
        return !draft.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || !draft.prompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || !draft.skeleton.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || draft.icon != MeetingTemplates.customIconFallback
    }

    static func normalizedSkeletonText(_ skeleton: String) -> String? {
        let trimmed = skeleton.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    static func validateSave(name: String, prompt: String, skeleton: String) -> SaveCheck {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedPrompt = prompt.trimmingCharacters(in: .whitespacesAndNewlines)
        let normalizedSkeleton = normalizedSkeletonText(skeleton)
        let diagnostics = MeetingTemplateSkeletonValidator.validate(normalizedSkeleton)
        let nameError = trimmedName.isEmpty
        let contentError = trimmedPrompt.isEmpty && normalizedSkeleton == nil
        return SaveCheck(
            nameError: nameError,
            contentError: contentError,
            skeletonDiagnostics: diagnostics,
            normalizedSkeleton: normalizedSkeleton,
            canSave: !nameError && !contentError && diagnostics.isEmpty
        )
    }

    static func defaultTemplateIDAfterDelete(deletedID: String, currentDefaultID: String) -> String {
        deletedID == currentDefaultID ? MeetingTemplates.autoID : currentDefaultID
    }

    static func reconciledSelection(
        selectedID: String?,
        previousOrder: [String],
        newOrder: [String],
        starterIDs: [String]
    ) -> String? {
        guard let selectedID else { return nil }
        if newOrder.contains(selectedID) { return selectedID }
        if let oldIndex = previousOrder.firstIndex(of: selectedID) {
            let survivors = Set(newOrder)
            if let after = previousOrder[(oldIndex + 1)...].first(where: survivors.contains) { return after }
            if let before = previousOrder[..<oldIndex].last(where: survivors.contains) { return before }
        }
        return starterIDs.first ?? newOrder.first
    }

    static func importBanner(for message: String) -> ImportBanner {
        let lower = message.lowercased()
        let isError = lower.hasPrefix("could not") || lower.contains("newer version")
        return ImportBanner(message: message, isError: isError)
    }

    static func defaultFixture() -> MeetingTemplatePreviewFixture {
        MeetingTemplateSkeleton.fixtures[0]
    }

    static func fixture(id: String) -> MeetingTemplatePreviewFixture {
        MeetingTemplateSkeleton.fixtures.first { $0.id == id } ?? defaultFixture()
    }

    static func skeletonContainsPlaceholder(_ skeleton: String) -> Bool {
        MeetingTemplateSkeletonParser.parse(skeleton).tokens.contains { token in
            if case .literal = token { return false }
            return true
        }
    }

    /// One heading the instructions ask for: its level, two or three, and its title.
    struct PromptHeading: Equatable {
        let level: Int
        let title: String
    }

    /// The level-two and level-three headings of the instructions, in order. A heading inside a
    /// fenced code block is an example, not a section, so fences are skipped.
    static func promptHeadings(_ prompt: String) -> [PromptHeading] {
        var headings: [PromptHeading] = []
        var inFence = false
        for line in prompt.replacingOccurrences(of: "\r\n", with: "\n").components(separatedBy: "\n") {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("```") {
                inFence.toggle()
                continue
            }
            guard !inFence else { continue }
            let level: Int
            if trimmed.hasPrefix("### ") {
                level = 3
            } else if trimmed.hasPrefix("## ") {
                level = 2
            } else {
                continue
            }
            let title = String(trimmed.dropFirst(level + 1)).trimmingCharacters(in: .whitespaces)
            if !title.isEmpty { headings.append(PromptHeading(level: level, title: title)) }
        }
        return headings
    }

    /// The section titles an instruction-only template asks the model for, which the preview
    /// lists instead of echoing the instructions.
    static func promptHeadingOutline(_ prompt: String) -> [String] {
        promptHeadings(prompt).map(\.title)
    }

    /// The model placeholder a heading gets when a layout is made from the instructions. Only
    /// three sections have one, so any other heading keeps the text written under it.
    static func modelPlaceholder(forHeading title: String) -> MeetingTemplatePlaceholder? {
        let lower = title.lowercased()
        if lower.contains("action") { return .action_items }
        if lower.contains("decision") { return .decisions }
        if lower.contains("summary") || lower.contains("overview") { return .summary }
        return nil
    }

    /// How many headings of the instructions would get no generated content in a layout made
    /// from them, which the heading helper states before it is used.
    static func sectionsWithoutModelPlaceholder(_ prompt: String) -> Int {
        promptHeadings(prompt).filter { modelPlaceholder(forHeading: $0.title) == nil }.count
    }

    /// A layout made from the instructions' level-two and level-three headings, each heading
    /// kept at its level, under the app-filled title, date and attendees lines.
    static func skeletonFromPromptHeadings(_ prompt: String) -> String? {
        let headings = promptHeadings(prompt)
        guard !headings.isEmpty else { return nil }
        var skeleton = "# {{title}}\n\nDate: {{date}}\nAttendees: {{attendees}}\n"
        for heading in headings {
            skeleton += "\n\(String(repeating: "#", count: heading.level)) \(heading.title)\n"
            if let placeholder = modelPlaceholder(forHeading: heading.title) {
                skeleton += "\(placeholder.token)\n"
            }
        }
        return skeleton.trimmingCharacters(in: .whitespacesAndNewlines) + "\n"
    }

    /// The heading helper's note: how many headings it found, which three sections the model
    /// can fill and how many headings would keep only the text written under them.
    static func headingHelperNote(headingCount: Int, withoutPlaceholder: Int) -> (lead: String, rest: String) {
        let lead = "Your instructions contain \(headingCount) \(headingCount == 1 ? "heading" : "headings")."
        let copies = "Create layout from headings copies \(headingCount == 1 ? "it" : "them") here."
        let fillable = modelFilledTitles.joined(separator: ", ")
        let limit: String
        if withoutPlaceholder == 0 {
            limit = "Each one gets a placeholder the model fills."
        } else {
            let sections = withoutPlaceholder == 1 ? "1 section" : "\(withoutPlaceholder) sections"
            limit = "Only \(fillable) have a placeholder the model fills, so \(withoutPlaceholder == headingCount ? "" : "the other ")\(sections) would keep the text you write under \(withoutPlaceholder == 1 ? "it" : "them"). Keep instructions only if you want the model to write every section."
        }
        return (lead, "\(copies) \(limit)")
    }

    /// The three sections the model fills when a layout is made from the instructions.
    static var modelFilledTitles: [String] {
        [MeetingTemplatePlaceholder.summary, .action_items, .decisions].map { placeholder in
            switch placeholder {
            case .summary: return "Summary"
            case .action_items: return "Action items"
            case .decisions: return "Decisions"
            default: return placeholder.rawValue
            }
        }
    }

    static func starterSkeleton() -> String {
        "# {{title}}\n\nDate: {{date}}\nAttendees: {{attendees}}\n\n## Summary\n{{summary}}\n\n## Action Items\n{{action_items}}\n\n## Decisions\n{{decisions}}\n"
    }

    /// The row the preview sample switch names: the short sample label, not the fixture title.
    static func previewSampleTitle(for id: String) -> String {
        switch id {
        case "fixture-planning-session": return "Planning session"
        case "fixture-customer-call": return "Customer call"
        default: return fixture(id: id).title
        }
    }

    /// The preview's no-model notice: the sample meeting comes from this Mac and runs without a
    /// model.
    static let previewSampleNotice = "This preview uses a sample on this Mac. It runs without a model."

    /// The fallback when the caret of the skeleton editor is out of reach: the token goes on a
    /// line of its own at the end, never glued to the last heading.
    static func appendingPlaceholder(_ token: String, to skeleton: String) -> String {
        if skeleton.isEmpty || skeleton.hasSuffix("\n") { return skeleton + token }
        return skeleton + "\n" + token
    }

    /// The line under the skeleton editor that counts the placeholder errors, with the verb
    /// agreeing with the count.
    static func validationSummary(errorCount: Int) -> String {
        errorCount == 1
            ? "1 placeholder error blocks saving."
            : "\(errorCount) placeholder errors block saving."
    }

    /// The count line the action bar shows, such as "2 custom, 6 starters".
    static func countLine(customCount: Int, starterCount: Int) -> String {
        "\(customCount) custom, \(starterCount) \(starterCount == 1 ? "starter" : "starters")"
    }

    // MARK: Validation repair, preview and mode

    /// The one-based line and token a layout diagnostic points at, mapped from the validator's
    /// character offsets so the repair names and clears the exact line.
    struct DiagnosticLine: Equatable {
        let line: Int
        let text: String
        let token: String?
    }

    static func diagnosticLine(for diagnostic: MeetingTemplateSkeletonDiagnostic, in skeleton: String) -> DiagnosticLine? {
        guard let line = TranscriberLineNumberedEditorLogic.line(forCharacterOffset: diagnostic.range.lowerBound,
                                                             in: skeleton),
              let text = TranscriberLineNumberedEditorLogic.line(at: line, in: skeleton) else { return nil }
        return DiagnosticLine(line: line, text: text, token: diagnostic.token)
    }

    /// The error notice shown above the layout editor: it names the unknown placeholder and
    /// offers the one-click Remove line repair.
    static let removeLineTitle = "Remove line"
    static let goToErrorTitle = "Go to error"

    struct ValidationNotice: Equatable {
        let title: String
        let message: String
        let actionTitle: String
    }

    static func validationNotice(for diagnostic: MeetingTemplateSkeletonDiagnostic) -> ValidationNotice {
        let token = diagnostic.token ?? ""
        if diagnostic.isUnknownPlaceholder {
            return ValidationNotice(title: "Unknown placeholder \(token)",
                                    message: "Remove this line, or replace \(token) with one of the allowed placeholders.",
                                    actionTitle: removeLineTitle)
        }
        return ValidationNotice(title: diagnostic.message,
                                message: "Fix the placeholder on its line, or use \(removeLineTitle).",
                                actionTitle: removeLineTitle)
    }

    /// Removes only the standalone offending line when the line holds nothing else, or the
    /// diagnosed occurrence from that line otherwise, so every other line of the draft is
    /// preserved and an earlier copy of the token on the same line is left alone.
    static func removingOffendingLine(for diagnostic: MeetingTemplateSkeletonDiagnostic, in skeleton: String) -> String {
        guard let info = diagnosticLine(for: diagnostic, in: skeleton) else { return skeleton }
        var lines = skeleton.components(separatedBy: "\n")
        let index = info.line - 1
        guard lines.indices.contains(index) else { return skeleton }
        let token = diagnostic.token ?? ""
        if !token.isEmpty, info.text.trimmingCharacters(in: .whitespaces) == token {
            lines.remove(at: index)
            return lines.joined(separator: "\n")
        }
        guard !token.isEmpty else { return skeleton }
        let lineStart = lines[..<index].reduce(0) { $0 + $1.count + 1 }
        let lower = diagnostic.range.lowerBound - lineStart
        let upper = diagnostic.range.upperBound - lineStart
        let line = lines[index]
        guard lower >= 0, lower < upper, upper <= line.count else { return skeleton }
        let lowerIndex = line.index(line.startIndex, offsetBy: lower)
        let upperIndex = line.index(line.startIndex, offsetBy: upper)
        var repaired = line
        repaired.removeSubrange(lowerIndex..<upperIndex)
        lines[index] = repaired
        return lines.joined(separator: "\n")
    }

    /// Maps a validator character range to the UTF-16 range an AppKit text view selects, so
    /// non-ASCII text before the error never shifts the caret or splits a surrogate pair.
    static func utf16SelectionRange(for range: Range<Int>, in text: String) -> NSRange {
        let characters = Array(text)
        let lower = min(max(range.lowerBound, 0), characters.count)
        let upper = min(max(range.upperBound, lower), characters.count)
        let location = (String(characters[..<lower]) as NSString).length
        let length = (String(characters[lower..<upper]) as NSString).length
        return NSRange(location: location, length: length)
    }

    /// The action bar's count while the layout is invalid: "1 layout error".
    static func layoutErrorCount(_ count: Int) -> String {
        count == 1 ? "1 layout error" : "\(count) layout errors"
    }

    static func barDetail(customCount: Int, starterCount: Int, layoutErrors: Int) -> String {
        layoutErrors > 0 ? layoutErrorCount(layoutErrors) : countLine(customCount: customCount, starterCount: starterCount)
    }

    /// Edit and Preview are view modes of the one unsaved draft: switching never saves or
    /// changes the draft, and the editor selection is restored when Edit comes back.
    enum DetailMode: Hashable, Equatable {
        case edit, preview

        var title: String { self == .edit ? "Edit" : "Preview" }
    }

    static func sampleNotesContent(fixture: MeetingTemplatePreviewFixture) -> SampleNotesContent {
        let decisions = fixture.decisions.components(separatedBy: "\n").compactMap { line -> String? in
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            guard trimmed.hasPrefix("- ") || trimmed.hasPrefix("* ") else { return nil }
            return String(trimmed.dropFirst(2)).trimmingCharacters(in: .whitespaces)
        }
        let baseDate = previewBaseDate(fixture.date)
        let actionItems = fixture.actionItems.components(separatedBy: "\n").enumerated().compactMap { lineIndex, line -> SampleNotesActionItem? in
            var trimmed = line.trimmingCharacters(in: .whitespaces)
            guard trimmed.hasPrefix("- [") else { return nil }
            var isChecked = false
            if trimmed.hasPrefix("- [x]") || trimmed.hasPrefix("- [X]") { isChecked = true }
            trimmed = String(trimmed.dropFirst(5)).trimmingCharacters(in: .whitespaces)
            var owner: String? = nil
            if let colon = trimmed.range(of: ": ") {
                let prefix = String(trimmed[..<colon.lowerBound]).trimmingCharacters(in: .whitespaces)
                if !prefix.isEmpty {
                    owner = prefix
                    trimmed = String(trimmed[colon.upperBound...]).trimmingCharacters(in: .whitespaces)
                }
            }
            return SampleNotesActionItem(title: trimmed, owner: owner,
                                         due: previewDueLabel(baseDate: baseDate, offsetDays: 3 * (lineIndex + 1)),
                                         isChecked: isChecked)
        }
        return SampleNotesContent(title: fixture.title, date: previewDateLabel(fixture.date),
                                  attendees: fixture.attendees, summary: fixture.summary,
                                  decisions: decisions, actionItems: actionItems)
    }

    private static func previewBaseDate(_ raw: String?) -> Date? {
        guard let raw = raw?.trimmingCharacters(in: .whitespacesAndNewlines), !raw.isEmpty else { return nil }
        let parser = DateFormatter()
        parser.locale = Locale(identifier: "en_US_POSIX")
        parser.dateFormat = "yyyy-MM-dd"
        return parser.date(from: raw)
    }

    /// The short due date of a sample action item, derived from the sample meeting's date so the
    /// invented fixture carries owner and date beside every checkbox.
    private static func previewDueLabel(baseDate: Date?, offsetDays: Int) -> String? {
        guard let baseDate, let due = Calendar(identifier: .gregorian).date(byAdding: .day, value: offsetDays, to: baseDate) else { return nil }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_GB")
        formatter.dateFormat = "d MMM"
        return formatter.string(from: due)
    }

    /// Converts an ISO fixture date to the reading order the sample notes card shows, such as
    /// "14 October 2026", returning the raw value when it is not an ISO date.
    static func previewDateLabel(_ raw: String?) -> String? {
        guard let raw = raw?.trimmingCharacters(in: .whitespacesAndNewlines), !raw.isEmpty else { return nil }
        let parser = DateFormatter()
        parser.locale = Locale(identifier: "en_US_POSIX")
        parser.dateFormat = "yyyy-MM-dd"
        guard let date = parser.date(from: raw) else { return raw }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_GB")
        formatter.dateFormat = "d MMMM yyyy"
        return formatter.string(from: date)
    }

    /// The short height of the Instructions field, sized to its content so a short instruction
    /// leaves room for the layout and its error instead of holding a fixed empty well.
    static func instructionsMinHeight(text: String) -> CGFloat {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return rem(64) }
        let lines = trimmed.components(separatedBy: "\n").count + max(0, trimmed.count / 72)
        return min(max(rem(64), rem(24) + CGFloat(lines) * rem(16)), rem(130))
    }

    /// The secondary line a template list row shows below its name, instead of badges that
    /// squeeze the title.
    static func listMetadata(isDefault: Bool, hasLayout: Bool, isStarter: Bool) -> String? {
        if isDefault { return "Default for new meetings" }
        guard !isStarter else { return nil }
        return hasLayout ? "Custom layout" : "Instructions only"
    }

    /// Whether a starter row carries the one Fallback cue, and the detail callout explaining
    /// Auto's fallback role once near Auto.
    static func starterRowFallbackCue(kind: MeetingTemplateKind) -> Bool {
        kind == .auto
    }

    static func starterDetailBadges(kind: MeetingTemplateKind, isDefault: Bool, category: String?) -> [String] {
        var badges: [String] = []
        if let category { badges.append(category) }
        badges.append("Starter")
        if isDefault { badges.append("Default") }
        return badges
    }

    enum StarterBlock: Equatable { case instructions, layout }
    enum StarterBlockChrome: Equatable { case reading, codeWell }

    /// The row focus returns to after Back in the narrow layout: the still-selected row, or
    /// the first listed row when that selection is gone.
    static func focusAfterBack(selectedID: String?, order: [String]) -> String? {
        if let selectedID, order.contains(selectedID) { return selectedID }
        return order.first
    }

    /// Starter Instructions read as reading text; only the literal Output layout uses the
    /// monospaced code well.
    static func starterChrome(for block: StarterBlock) -> StarterBlockChrome {
        block == .instructions ? .reading : .codeWell
    }

    /// The selection the page opens with when nothing is selected yet. With no custom templates
    /// the detail pane shows Auto rather than a second empty state beside the empty list.
    static func initialSelection(current: String?, hasDraft: Bool, customIDs: [String]) -> String? {
        guard current == nil, !hasDraft, customIDs.isEmpty else { return current }
        return MeetingTemplates.autoID
    }

    enum PrimaryAction: Equatable {
        case save
        case edit
        case duplicate
        case goToError

        var title: String {
            switch self {
            case .save: return "Save"
            case .edit: return "Edit template"
            case .duplicate: return "Duplicate to edit"
            case .goToError: return "Go to error"
            }
        }
    }

    /// The action the bar's primary button and Return run: Save for a changed or new draft,
    /// Edit for a stored custom template, and Duplicate to edit for a read-only starter. While
    /// the layout is invalid Save is disabled in the header and this becomes Go to error.
    static func primaryAction(hasDraft: Bool, isNewDraft: Bool, isDirty: Bool, starterSelected: Bool,
                              hasLayoutErrors: Bool = false) -> PrimaryAction? {
        if hasDraft {
            if hasLayoutErrors { return .goToError }
            return isDirty || isNewDraft ? .save : .edit
        }
        return starterSelected ? .duplicate : nil
    }

    // MARK: Order and copy

    /// The list and keyboard order: the operator's custom templates first, then the starters,
    /// so Up and Down walk the rows in the order the screen shows them.
    static func listOrder(customIDs: [String], starterIDs: [String]) -> [String] {
        customIDs + starterIDs
    }

    /// The one line under the Starters heading.
    static let startersNote = "Read-only. Duplicate one to change it."

    /// What the Auto starter is for, since its name suggests it picks a template.
    static let autoNote = (
        lead: "Auto is the general fallback.",
        rest: "It is used when a meeting has no template and no default is set, and when the default template is deleted. It does not choose a template for you."
    )

    /// What every starter's detail says about editing it.
    static let starterNote = (
        lead: "Starters are read-only.",
        rest: "Duplicate one to change it. Your copy appears under Custom and will not pick up later changes to the starter."
    )

    /// The rule between the two text blocks, as the summary call applies it.
    static let layoutRule = "When a layout is set the model must follow it, and your instructions guide the content. Leave it empty and your instructions decide the layout."

    static let instructionsCaption = "What the model should write and how"

    /// The help line of the Instructions block, which depends on whether a layout decides the headings.
    static func instructionsHelp(hasLayout: Bool) -> String {
        hasLayout
            ? "Sent with every summary, before the layout. Describe focus and tone. The layout below decides the headings."
            : "Sent with every summary. Write the sections you want, what goes in each and the tone. Placeholders such as {{title}} are not filled here."
    }

    /// The help line of the Output layout block.
    static func layoutHelp(hasLayout: Bool) -> String {
        hasLayout
            ? "The model keeps these headings in this order and replaces each placeholder. Any other line is kept as you wrote it."
            : "The exact headings and order of the notes. " + layoutRule
    }

    static let emptyLayoutHint = "Empty. This template uses the layout written in its instructions."
    static let chipNote = "Click a chip to insert it at the cursor. Placeholders only work in the layout."

    /// The status line under the name, such as "Custom template · Default for new meetings ·
    /// Edited, not saved".
    static func statusLine(isNew: Bool, isDefault: Bool, isDirty: Bool) -> String {
        var parts = [isNew ? "New template" : "Custom template"]
        if !isNew { parts.append(isDefault ? "Default for new meetings" : "Not the default") }
        if isDirty { parts.append(isNew ? "Not saved" : "Edited, not saved") }
        return parts.joined(separator: " · ")
    }

    static let defaultSwitchTitle = "Use for new meetings"

    /// The line under the default switch, which says what the switch does in its current state.
    static func defaultSwitchHelp(isSaved: Bool, isOn: Bool, currentDefaultName: String?) -> String {
        guard isSaved else { return "Save the template first." }
        if isOn { return "New meetings start with this template." }
        let current = currentDefaultName ?? "Auto"
        return "Off. New meetings use \(current)."
    }

    /// The preview intro for a template with no layout: the output depends on the meeting.
    static func outlineIntro(sectionCount: Int) -> String {
        sectionCount == 0
            ? "With instructions only, the exact output depends on the meeting. Your instructions name no sections, so the model decides the layout."
            : "With instructions only, the exact output depends on the meeting. These are the sections the model is asked for:"
    }
}

/// What Escape does on the Templates page once no menu or panel holds the key: a dirty draft is
/// discarded like the bar Cancel, and with nothing to discard the narrow layout leaves the detail.
/// A page with neither lets the key go.
enum TemplatesEscapeOrder {
    enum Action: Equatable { case discardDraft, leaveDetail, none }

    static func action(isDirty: Bool, narrowShowsDetail: Bool) -> Action {
        if isDirty { return .discardDraft }
        if narrowShowsDetail { return .leaveDetail }
        return .none
    }
}

// MARK: - 2b. KEYS
/// The keys the Templates page answers itself, shown beside their actions in the bar and panel.
enum TemplatesShortcuts {
    static let actions = MeetingsBottomEdge.actionsShortcut
    static let newTemplate = MeetingsBottomEdge.newMeetingShortcut
    static let duplicate = TranscriberShortcut("d", .command)
    static let delete = MeetingsBottomEdge.deleteShortcut
    static let importFile = TranscriberShortcut("i", [.command, .shift])
    static let exportFile = TranscriberShortcut("e", .command)
}

// MARK: - 3. BANNER MESSAGE
private struct TemplatesBannerMessage: Identifiable, Equatable {
    let id = UUID()
    let message: String
    let isError: Bool
}

// MARK: - 4. TEMPLATES PAGE
/// The Templates page, laid out as the other library lists: a list column with the operator's
/// custom templates above the read-only starters, a detail pane for reading a starter or editing
/// a custom template as a guided stack of instructions, output layout and preview, and the action
/// bar with the count, New template, the primary action and the Command-K panel. The page labels
/// the stored prompt and skeleton as Instructions and Output layout.
struct TemplatesPage: View {
    let appState: AppState
    let controller: TranscriberController
    /// The dashboard sidebar the Command-K panel offers to show or hide. Absent outside the
    /// dashboard, so a page drawn on its own lists no sidebar row.
    @Environment(DashboardSidebarPresentation.self) private var dashboardSidebar: DashboardSidebarPresentation?
    @Environment(\.templatesPageRenderState) private var renderState

    private enum PendingAction: Equatable {
        case select(String)
        case newDraft
        case duplicate(String)
        case backToList
    }

    @State private var selection: String?
    @State private var draft: MeetingTemplatesPageLogic.Draft?
    @State private var pendingAction: PendingAction?
    @State private var templateToDelete: CustomMeetingTemplate?
    @State private var banner: TemplatesBannerMessage?
    @State private var isImporting = false
    @State private var previewFixtureID: String = MeetingTemplatesPageLogic.defaultFixture().id
    @State private var detailMode: MeetingTemplatesPageLogic.DetailMode = .edit
    @State private var showInstructionTail = false
    @State private var showNameError = false
    @State private var showContentError = false
    @State private var saveError: String?
    @State private var narrowShowsDetail = false
    @State private var skeletonFocusRequest = 0
    @State private var savedSkeletonSelection: NSRange?
    @State private var panel = TranscriberActionPanelState()
    @State private var showIconPicker = false
    @State private var iconAnchor = TranscriberMenuAnchorModel()
    /// Set when the operator chose to keep an instruction-only template, which hides the
    /// heading helper until another template is opened.
    @State private var keepsInstructionsOnly = false
    @FocusState private var nameFocused: Bool
    @FocusState private var skeletonFocused: Bool
    @FocusState private var promptFocused: Bool
    @FocusState private var listRowFocus: String?

    private var customTemplates: [CustomMeetingTemplate] {
        appState.config.customMeetingTemplates
    }

    private var starters: [MeetingTemplateDefinition] {
        [MeetingTemplates.auto] + MeetingTemplates.builtIns
    }

    private var defaultID: String {
        appState.config.defaultMeetingTemplateID
    }

    private var orderedIDs: [String] {
        MeetingTemplatesPageLogic.listOrder(customIDs: customTemplates.map(\.id), starterIDs: starters.map(\.id))
    }

    private var selectedDefinition: MeetingTemplateDefinition? {
        if let starter = starters.first(where: { $0.id == selection }) {
            return starter
        }
        if let custom = customTemplates.first(where: { $0.id == selection }) {
            return MeetingTemplates.customDefinition(from: custom)
        }
        return nil
    }

    private var storedDraft: MeetingTemplatesPageLogic.Draft? {
        guard let id = draft?.id, let template = customTemplates.first(where: { $0.id == id }) else {
            return nil
        }
        return MeetingTemplatesPageLogic.Draft(template: template)
    }

    private var isDirty: Bool {
        guard let draft else { return false }
        return MeetingTemplatesPageLogic.isDirty(draft: draft, original: storedDraft)
    }

    private var draftBinding: Binding<MeetingTemplatesPageLogic.Draft> {
        Binding(
            get: { draft ?? MeetingTemplatesPageLogic.Draft() },
            set: { draft = $0 }
        )
    }

    private var isNewDraft: Bool {
        draft != nil && draft?.id == nil
    }

    private var currentLayoutDiagnostics: [MeetingTemplateSkeletonDiagnostic] {
        guard let draft else { return [] }
        return MeetingTemplatesPageLogic.validateSave(name: draft.name, prompt: draft.prompt,
                                                     skeleton: draft.skeleton).skeletonDiagnostics
    }

    private var currentErrorCount: Int { currentLayoutDiagnostics.count }

    private var primaryAction: MeetingTemplatesPageLogic.PrimaryAction? {
        MeetingTemplatesPageLogic.primaryAction(
            hasDraft: draft != nil,
            isNewDraft: isNewDraft,
            isDirty: isDirty,
            starterSelected: draft == nil && starters.contains { $0.id == selection },
            hasLayoutErrors: currentErrorCount > 0
        )
    }

    var body: some View {
        let root = actionSections()
        let detailText = draft != nil && detailMode == .preview
            ? "Preview · \(MeetingTemplatesPageLogic.previewSampleTitle(for: previewFixtureID))"
            : MeetingTemplatesPageLogic.barDetail(customCount: customTemplates.count,
                                                  starterCount: starters.count,
                                                  layoutErrors: currentErrorCount)
        let editingDraft = draft != nil
        return VStack(spacing: 0) {
            // The page has no header of its own, so the action bar is its header and draws the rule.
            TranscriberActionBar(
                title: "Templates",
                detail: detailText,
                secondaryLabel: editingDraft ? nil : "New template",
                secondaryShortcut: editingDraft ? nil : TemplatesShortcuts.newTemplate,
                onSecondary: { beginNewTemplate() },
                primaryLabel: primaryAction?.title,
                onPrimary: { runPrimary() },
                primaryShortcut: detailMode == .preview ? TranscriberShortcut("s", .command) : .returnKey,
                onActions: { togglePanel() },
                onClose: editingDraft ? { cancelDraft() } : nil,
                closeLabel: "Cancel",
                placement: .headerWithRule
            )
            pageContent
                .overlay(alignment: .bottomTrailing) {
                    if panel.isOpen { panelOverlay(root) }
                }
        }
        .background(TranscriberTheme.backgroundBase)
        .transcriberKeyMonitor(
            isActive: templateToDelete == nil && pendingAction == nil,
            editorShortcuts: [TemplatesShortcuts.actions]
        ) { command, focus in
            handleKey(command, focus: focus, root: root)
        }
        .onChange(of: panel.query) { _, _ in panel.selection = nil }
        .onChange(of: detailMode) { previous, current in
            if current == .preview {
                captureEditorSelection()
            } else if previous == .preview {
                restoreEditorSelection()
            }
        }
        .onChange(of: appState.config.customMeetingTemplates.map(\.id)) { previous, current in
            reconcileSelection(previousCustomIDs: previous, currentCustomIDs: current)
        }
        .onAppear {
            applyRenderStateIfNeeded()
            selection = MeetingTemplatesPageLogic.initialSelection(
                current: selection,
                hasDraft: draft != nil,
                customIDs: customTemplates.map(\.id)
            )
        }
        .onDisappear { panel.close() }
        .alert(
            "Discard unsaved changes?",
            isPresented: Binding(
                get: { pendingAction != nil },
                set: { if !$0 { pendingAction = nil } }
            )
        ) {
            Button("Cancel", role: .cancel) {
                pendingAction = nil
            }
            Button("Discard", role: .destructive) {
                let action = pendingAction
                pendingAction = nil
                if let action { run(action) }
            }
        } message: {
            Text("Your edits to this template have not been saved.")
        }
        .alert(
            "Delete \"\(templateToDelete?.name ?? "")\"?",
            isPresented: Binding(
                get: { templateToDelete != nil },
                set: { if !$0 { templateToDelete = nil } }
            )
        ) {
            Button("Cancel", role: .cancel) {
                templateToDelete = nil
            }
            Button("Delete", role: .destructive) {
                confirmDelete()
            }
        } message: {
            Text("This template will be permanently removed. Existing meetings will keep their saved template snapshot.")
        }
    }

    private var pageContent: some View {
        GeometryReader { proxy in
            let singleColumn = MeetingTemplatesPageLogic.showsSingleColumn(width: proxy.size.width)
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing12) {
                if let banner {
                    bannerView(banner)
                }
                if singleColumn {
                    if narrowShowsDetail {
                        // One column: the editor keeps the shared editor width and centres, so a
                        // narrow window never stretches its fields edge to edge.
                        detailPane(singleColumn: true)
                            .frame(maxWidth: TranscriberTheme.editorColumnMaxWidth)
                            .frame(maxWidth: .infinity, alignment: .top)
                    } else {
                        listColumn()
                    }
                } else {
                    HStack(alignment: .top, spacing: 0) {
                        listColumn()
                            .frame(width: MeetingTemplatesPageLogic.listColumnWidth(pageWidth: proxy.size.width))
                            .padding(.trailing, TranscriberTheme.spacing16)
                        Rectangle()
                            .fill(TranscriberTheme.listHairline)
                            .frame(width: TranscriberTheme.hairline)
                        // The editor takes the shared editor width and centres in the room
                        // beside the list, with the same gutter on both sides of the rule, so a
                        // wide window balances the two columns instead of stretching the fields.
                        detailPane(singleColumn: false)
                            .frame(maxWidth: TranscriberTheme.editorColumnMaxWidth)
                            .padding(.horizontal, TranscriberTheme.spacing32)
                            .frame(maxWidth: .infinity, alignment: .top)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                }
            }
            // The page sits against the sidebar like the other library lists rather than
            // centring in the wide-page cap, which left a dead band beside the list.
            .padding(.horizontal, singleColumn ? TranscriberTheme.pageInset : TranscriberTheme.spacing24)
            .padding(.top, TranscriberTheme.spacing16)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }

    // MARK: - 5. ACTION PANEL

    /// The Command-K panel: the selected template's actions first, then the page's own.
    private func actionSections() -> [TranscriberActionSection] {
        var sections: [TranscriberActionSection] = []
        if draft == nil, let starter = starters.first(where: { $0.id == selection }) {
            var actions = [
                TranscriberAction(id: "duplicate", title: "Duplicate to edit", symbol: "plus.square.on.square",
                             shortcut: TemplatesShortcuts.duplicate) { requestDuplicate(starter.id) },
            ]
            if defaultID != starter.id {
                actions.append(TranscriberAction(id: "set-default", title: "Set as default", symbol: "star") {
                    controller.updateDefaultMeetingTemplate(id: starter.id)
                })
            }
            sections.append(TranscriberActionSection(id: "starter", title: starter.title, actions: actions))
        } else if let id = draft?.id, let template = customTemplates.first(where: { $0.id == id }) {
            let index = customTemplates.firstIndex(where: { $0.id == id })
            var actions: [TranscriberAction] = []
            if isDirty {
                actions.append(TranscriberAction(id: "save", title: "Save", symbol: "checkmark") { persistDraft() })
            }
            if defaultID != id {
                actions.append(TranscriberAction(id: "set-default", title: "Set as default", symbol: "star") {
                    controller.updateDefaultMeetingTemplate(id: id)
                })
            }
            actions.append(TranscriberAction(id: "duplicate", title: "Duplicate", symbol: "plus.square.on.square",
                                        shortcut: TemplatesShortcuts.duplicate) { requestDuplicate(id) })
            actions.append(TranscriberAction(id: "move-up", title: "Move up", symbol: "arrow.up",
                                        isEnabled: !isDirty && index != 0) {
                moveTemplate(id: id, direction: .up)
            })
            actions.append(TranscriberAction(id: "move-down", title: "Move down", symbol: "arrow.down",
                                        isEnabled: !isDirty && index != customTemplates.count - 1) {
                moveTemplate(id: id, direction: .down)
            })
            sections.append(TranscriberActionSection(id: "template", title: template.name, actions: actions))
            sections.append(TranscriberActionSection(id: "template-delete", actions: [
                TranscriberAction(id: "delete", title: "Delete…", symbol: "trash",
                             shortcut: TemplatesShortcuts.delete, role: .destructive,
                             isEnabled: !isDirty) {
                    templateToDelete = template
                },
            ]))
        } else if isNewDraft {
            sections.append(TranscriberActionSection(id: "draft", title: "New template", actions: [
                TranscriberAction(id: "save", title: "Save", symbol: "checkmark") { persistDraft() },
                TranscriberAction(id: "cancel", title: "Cancel", symbol: "xmark") { cancelDraft() },
            ]))
        }
        sections.append(TranscriberActionSection(id: "page", title: "Templates", actions: [
            TranscriberAction(id: "new", title: "New template", symbol: "plus",
                         shortcut: TemplatesShortcuts.newTemplate) { beginNewTemplate() },
            TranscriberAction(id: "import", title: "Import templates…", symbol: "square.and.arrow.down",
                         shortcut: TemplatesShortcuts.importFile, isEnabled: !isImporting) { importTemplates() },
            TranscriberAction(id: "export", title: "Export templates…", symbol: "square.and.arrow.up",
                         shortcut: TemplatesShortcuts.exportFile,
                         isEnabled: !customTemplates.isEmpty) { exportTemplates() },
        ]))
        sections.append(contentsOf: DashboardSidebarCommand.panelSections(dashboardSidebar))
        return sections
    }

    private func togglePanel() {
        if panel.isOpen {
            panel.close()
        } else {
            panel.open()
        }
    }

    private func runPanelAction(_ action: TranscriberAction) {
        guard let action = panel.run(action) else { return }
        action.perform()
    }

    private func panelOverlay(_ root: [TranscriberActionSection]) -> some View {
        ZStack(alignment: TranscriberActionBarPlacement.header.panelAlignment) {
            Color.clear
                .contentShape(Rectangle())
                .onTapGesture { panel.close() }
                .accessibilityHidden(true)
            TranscriberActionPanel(
                pageTitle: panel.pageTitle,
                sections: panel.visibleSections(root: root),
                selectedID: panel.selectedID(root: root),
                query: $panel.query,
                onRun: runPanelAction
            )
            .transcriberActionPanelInset()
        }
    }

    @ViewBuilder
    private func bannerView(_ banner: TemplatesBannerMessage) -> some View {
        HStack(alignment: .top, spacing: TranscriberTheme.spacing8) {
            TranscriberIcon((banner.isError) ? .warning : .info, size: TranscriberTheme.glyphSmall)
                .accessibilityHidden(true)
            Text(banner.message)
                .font(TranscriberTheme.callout())
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            Button {
                self.banner = nil
            } label: {
                TranscriberIcon(.x, size: TranscriberTheme.glyphSmall)
                    .frame(width: rem(28), height: rem(28))
            }
            .buttonStyle(.transcriber(.quiet))
            .accessibilityLabel("Dismiss message")
        }
        .foregroundStyle(banner.isError ? TranscriberTheme.destructiveText : TranscriberTheme.textSecondary)
        .padding(.horizontal, TranscriberTheme.spacing12)
        .padding(.vertical, TranscriberTheme.spacing8)
        .background(TranscriberTheme.backgroundRaised, in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium))
        .overlay {
            RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium)
                .strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: TranscriberTheme.hairline)
        }
    }

    // MARK: - 6. LIST COLUMN

    @ViewBuilder
    private func listColumn() -> some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 0) {
                TranscriberListSectionHeader(title: "Custom")
                if customTemplates.isEmpty {
                    TranscriberEmptyState(
                        symbol: "doc.text",
                        title: "No custom templates yet",
                        detail: "Create a template to reuse your meeting instructions and output layout."
                    ) {
                        HStack(spacing: TranscriberTheme.spacing8) {
                            Button { beginNewTemplate() } label: {
                                buttonLabel("New template")
                            }
                            .buttonStyle(.transcriber(.secondary))
                            Button { importTemplates() } label: {
                                buttonLabel("Import", weight: .regular)
                            }
                            .buttonStyle(.transcriber(.quiet))
                            .disabled(isImporting)
                        }
                    }
                    .padding(.horizontal, TranscriberTheme.spacing8)
                    .padding(.top, TranscriberTheme.spacing16)
                    .padding(.bottom, TranscriberTheme.spacing24)
                } else {
                    ForEach(customTemplates) { template in
                        customRow(template)
                    }
                }
                TranscriberListSectionHeader(title: "Starters")
                Text(MeetingTemplatesPageLogic.startersNote)
                    .font(TranscriberTheme.metadata())
                    .foregroundStyle(TranscriberTheme.textTertiary)
                    .padding(.horizontal, TranscriberTheme.spacing8)
                    .padding(.bottom, TranscriberTheme.spacing6)
                    .frame(maxWidth: .infinity, alignment: .leading)
                ForEach(starters) { definition in
                    starterRow(definition)
                }
            }
            .padding(.horizontal, TranscriberTheme.spacing6)
            .padding(.top, rem(MeetingTemplatesPageLogic.listTopInset))
            .padding(.bottom, TranscriberTheme.spacing12)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func starterRow(_ definition: MeetingTemplateDefinition) -> some View {
        let isSelected = selection == definition.id && draft == nil
        var accessories: [TranscriberListAccessory] = []
        if MeetingTemplatesPageLogic.starterRowFallbackCue(kind: definition.kind) {
            accessories.append(.tag("Fallback", .neutral))
        }
        // Every built-in starter carries a skeleton, so a chip on starters would say nothing
        // and cost title width; the detail pane and VoiceOver still name it.
        let label = "\(definition.title), \(kindLabel(definition.kind)) starter\(definition.kind == .auto ? ", fallback" : "")\(defaultID == definition.id ? ", default" : ""), \(definition.skeleton == nil ? "no output layout" : "has output layout")"
        let subtitle = MeetingTemplatesPageLogic.listMetadata(isDefault: defaultID == definition.id,
                                                             hasLayout: definition.skeleton != nil,
                                                             isStarter: true)
        return TranscriberListRow(
            icon: .symbol(definition.icon),
            title: definition.title,
            subtitle: subtitle,
            subtitleBelowTitle: true,
            accessories: accessories,
            isSelected: isSelected,
            accessibilityHint: "View starter",
            onSelect: { requestSelection(definition.id) },
            onActivate: { requestSelection(definition.id) }
        )
        .focusable()
        .focused($listRowFocus, equals: definition.id)
        .help(definition.title)
        .accessibilityLabel(Text(label))
    }

    private func customRow(_ template: CustomMeetingTemplate) -> some View {
        let isSelected = selection == template.id && draft?.id == template.id
        // Secondary metadata sits on its own line below the name instead of squeezing the title.
        let label = "\(template.name), custom\(defaultID == template.id ? ", default" : ""), \(template.skeleton == nil ? "no output layout" : "has output layout")"
        let subtitle = MeetingTemplatesPageLogic.listMetadata(isDefault: defaultID == template.id,
                                                             hasLayout: template.skeleton != nil,
                                                             isStarter: false)
        let index = customTemplates.firstIndex(where: { $0.id == template.id })
        return TranscriberListRow(
            icon: .symbol(MeetingTemplates.normalizedCustomIcon(named: template.icon)),
            title: template.name,
            subtitle: subtitle,
            subtitleBelowTitle: true,
            accessories: [],
            isSelected: isSelected,
            accessibilityHint: "Edit template",
            onSelect: { requestSelection(template.id) },
            onActivate: {
                requestSelection(template.id)
                nameFocused = true
            }
        )
        .focusable()
        .focused($listRowFocus, equals: template.id)
        .help(template.name)
        .accessibilityLabel(Text(label))
        .transcriberItemContextMenu(
            itemID: Self.menuItemID(template.id),
            title: template.name,
            sections: templateMenuSections(template, index: index),
            onSelect: { requestSelection(template.id) }
        )
        .accessibilityAction(named: "Move up") {
            moveTemplate(id: template.id, direction: .up)
        }
        .accessibilityAction(named: "Move down") {
            moveTemplate(id: template.id, direction: .down)
        }
        .draggable(template.id)
        .dropDestination(for: String.self) { items, _ in
            guard !isDirty,
                  let sourceID = items.first,
                  let targetIndex = customTemplates.firstIndex(where: { $0.id == template.id }),
                  sourceID != template.id else { return false }
            return controller.moveCustomMeetingTemplate(id: sourceID, toIndex: targetIndex)
        }
    }

    /// The registry id of a custom template row, which the context-menu key opens by.
    static func menuItemID(_ id: String) -> String { "template-\(id)" }

    /// The actions a custom template row offers in the anchored item menu: edit and duplicate,
    /// then reorder, then delete. Reorder and delete wait while the draft has unsaved edits.
    private func templateMenuSections(_ template: CustomMeetingTemplate, index: Int?) -> [TranscriberActionSection] {
        [
            TranscriberActionSection(id: "template", title: template.name, actions: [
                TranscriberAction(id: "edit", title: "Edit", symbol: "pencil") { requestSelection(template.id) },
                TranscriberAction(id: "duplicate", title: "Duplicate", symbol: "plus.square.on.square") {
                    requestDuplicate(template.id)
                },
            ]),
            TranscriberActionSection(id: "order", actions: [
                TranscriberAction(id: "move-up", title: "Move up", symbol: "arrow.up",
                             isEnabled: !isDirty && index != 0) {
                    moveTemplate(id: template.id, direction: .up)
                },
                TranscriberAction(id: "move-down", title: "Move down", symbol: "arrow.down",
                             isEnabled: !isDirty && index != customTemplates.count - 1) {
                    moveTemplate(id: template.id, direction: .down)
                },
            ]),
            TranscriberActionSection(id: "delete", actions: [
                TranscriberAction(id: "delete", title: "Delete…", symbol: "trash", role: .destructive,
                             isEnabled: !isDirty) {
                    templateToDelete = template
                },
            ]),
        ]
    }

    // MARK: - 7. DETAIL PANE

    /// The compact Back control, shared by the narrow detail header row.
    private var backButton: some View {
        Button { requestBack() } label: {
            HStack(spacing: TranscriberTheme.spacing6) {
                TranscriberIcon(.caretLeft, size: TranscriberTheme.glyphMedium)
                Text("Back")
            }
            .font(TranscriberTheme.callout())
            .padding(.horizontal, TranscriberTheme.spacing8)
            .frame(minHeight: rem(28))
        }
        .buttonStyle(.transcriber(.quiet))
        .accessibilityLabel("Back to templates")
    }

    @ViewBuilder
    private func detailPane(singleColumn: Bool) -> some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing12) {
            if draft != nil {
                editorHeader(singleColumn: singleColumn)
                ScrollView {
                    VStack(alignment: .leading, spacing: TranscriberTheme.spacing16) {
                        if detailMode == .preview {
                            previewBody()
                        } else {
                            editorPane()
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.bottom, TranscriberTheme.spacing16)
                }
            } else {
                if singleColumn { backButton }
                ScrollView {
                    VStack(alignment: .leading, spacing: TranscriberTheme.spacing16) {
                        if let definition = selectedDefinition {
                            starterDetail(definition)
                        } else {
                            noSelectionState
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.bottom, TranscriberTheme.spacing16)
                }
            }
        }
        // Beside the list the detail starts where the list's first section heading starts, the
        // list's own top inset plus the heading's top padding, so the two columns share a top
        // edge instead of the editor pressing against the window's top.
        .padding(.top, singleColumn ? 0 : MeetingTemplatesPageLogic.detailTopInset)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    /// The detail header: the persistent Edit and Preview switch, the unsaved-changes marker and
    /// Save. Cancel lives in the action bar with its Escape hint, as on the other edit screens.
    /// In the narrow layout Back shares the same row. Save stays disabled while a layout error
    /// remains, and the bar primary becomes Go to error.
    @ViewBuilder
    private func editorHeader(singleColumn: Bool) -> some View {
        let disabledSave = currentErrorCount > 0
        HStack(spacing: TranscriberTheme.spacing8) {
            if singleColumn { backButton }
            TranscriberSegmentedControl(
                options: [MeetingTemplatesPageLogic.DetailMode.edit, .preview],
                selection: $detailMode,
                accessibilityLabel: "Edit or preview",
                selectedKind: .tinted,
                size: .compact,
                title: { $0.title }
            )
            Spacer(minLength: TranscriberTheme.spacing8)
            if isDirty {
                Text("Unsaved changes")
                    .font(TranscriberTheme.metadata())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .lineLimit(1)
            }
            Button { persistDraft() } label: { buttonLabel("Save") }
                .buttonStyle(.transcriber(.primary))
                .disabled(disabledSave)
                .help(disabledSave ? "Fix the layout error before saving" : "Save the template")
        }
    }

    /// Leaving the narrow detail with unsaved changes asks before discarding them.
    private func requestBack() {
        guard isDirty else {
            performBack()
            return
        }
        pendingAction = .backToList
    }

    private func performBack() {
        narrowShowsDetail = false
        let target = MeetingTemplatesPageLogic.focusAfterBack(selectedID: selection, order: orderedIDs)
        DispatchQueue.main.async {
            listRowFocus = target
        }
    }

    @ViewBuilder
    private var noSelectionState: some View {
        TranscriberEmptyState(
            symbol: "doc.text",
            title: "Select a template or create one",
            detail: "Choose a starter or custom template on the left, or create a new template."
        )
        .padding(.top, TemplatesViewMetrics.emptyStateTopInset)
    }

    @ViewBuilder
    private func starterDetail(_ definition: MeetingTemplateDefinition) -> some View {
        let hasLayout = !(definition.skeleton ?? "").isEmpty
        let badges = MeetingTemplatesPageLogic.starterDetailBadges(kind: definition.kind,
                                                                   isDefault: defaultID == definition.id,
                                                                   category: definition.category)
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing20) {
            HStack(alignment: .top, spacing: TranscriberTheme.spacing12) {
                TranscriberStoredIcon(symbol: definition.icon, size: TranscriberTheme.glyphLarge)
                    .foregroundStyle(TranscriberTheme.accentText)
                    .frame(width: rem(36), height: rem(36))
                    .background(TranscriberTheme.accentSubtle, in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: TranscriberTheme.spacing4) {
                    Text(definition.title)
                        .font(TranscriberTheme.title2())
                        .foregroundStyle(TranscriberTheme.textPrimary)
                        .accessibilityAddTraits(.isHeader)
                    HStack(spacing: TranscriberTheme.spacing8) {
                        ForEach(badges, id: \.self) { badge in
                            TranscriberBadge(text: badge, tone: badge == "Default" ? .accent : .neutral)
                        }
                    }
                }
                Spacer(minLength: 0)
                if defaultID != definition.id {
                    Button {
                        controller.updateDefaultMeetingTemplate(id: definition.id)
                    } label: {
                        buttonLabel("Set as default")
                    }
                    .buttonStyle(.transcriber(.secondary))
                }
                Button {
                    beginDuplicate(id: definition.id)
                } label: {
                    buttonLabel("Duplicate to edit")
                }
                .buttonStyle(.transcriber(.primary))
                .help("Copy this starter into a new custom template")
            }
            if definition.kind == .auto {
                TranscriberCallout(TranscriberCallout.lead(MeetingTemplatesPageLogic.autoNote.lead, MeetingTemplatesPageLogic.autoNote.rest))
            }
            // Instructions read as reading text and only the literal layout keeps the code well.
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
                TranscriberFormSectionHeader("Instructions", caption: MeetingTemplatesPageLogic.instructionsCaption)
                readOnlyText(definition.promptBody, design: .default,
                             chrome: MeetingTemplatesPageLogic.starterChrome(for: .instructions))
            }
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
                if let skeleton = definition.skeleton, hasLayout {
                    TranscriberFormSectionHeader("Output layout")
                    readOnlyText(skeleton, design: .monospaced,
                                 chrome: MeetingTemplatesPageLogic.starterChrome(for: .layout))
                } else {
                    TranscriberFormSectionHeader(
                        "Output layout",
                        help: "None. \(definition.title) uses the layout written in its instructions."
                    )
                }
            }
        }
        .frame(maxWidth: TranscriberTheme.editorColumnMaxWidth, alignment: .leading)
    }

    /// A button's label in the shared geometry: the style draws its chrome around the padding
    /// and height set here, so the label owns them rather than the button.
    private func buttonLabel(_ title: String, weight: Font.Weight = .medium) -> some View {
        Text(title)
            .font(TemplatesViewMetrics.buttonLabelFont(weight))
            .lineLimit(1)
            .padding(.horizontal, TemplatesViewMetrics.buttonLabelHorizontalInset)
            .frame(minHeight: rem(28))
    }

    /// A starter's text as read-only content: Instructions read as plain reading text, while the
    /// literal Output layout keeps the monospaced code well. It carries no accessibility label,
    /// because a label on static text replaces what VoiceOver reads, and the section header
    /// above already names the block as a heading.
    @ViewBuilder
    private func readOnlyText(_ text: String, design: Font.Design,
                              chrome: MeetingTemplatesPageLogic.StarterBlockChrome) -> some View {
        let content = Text(text)
            .font(TranscriberTheme.font(size: TemplatesViewMetrics.readOnlyTextSize, design: design))
            .foregroundStyle(TranscriberTheme.textPrimary)
            .textSelection(.enabled)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
        if chrome == .codeWell {
            content
                .padding(TranscriberTheme.spacing12)
                .transcriberTextArea()
        } else {
            content
        }
    }

    // MARK: - 8. EDITOR

    /// The editor of a custom template as one guided column: the icon and name with a status
    /// line, the default switch with its effect spelled out, then Instructions, Output layout and
    /// Preview, each named for what it does with one line of help.
    @ViewBuilder
    private func editorPane() -> some View {
        let current = draftBinding.wrappedValue
        let check = MeetingTemplatesPageLogic.validateSave(
            name: current.name,
            prompt: current.prompt,
            skeleton: current.skeleton
        )
        let diagnostics = check.skeletonDiagnostics
        let normalizedSkeleton = check.normalizedSkeleton
        let headingSkeleton = MeetingTemplatesPageLogic.skeletonFromPromptHeadings(current.prompt)

        VStack(alignment: .leading, spacing: TranscriberTheme.spacing20) {
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing6) {
                HStack(alignment: .center, spacing: TranscriberTheme.spacing8) {
                    iconButton(current: current)
                    TextField("", text: draftBinding.name)
                        .textFieldStyle(.plain)
                        .focused($nameFocused)
                        .transcriberField(
                            "Customer follow-up",
                            value: current.name,
                            isFocused: nameFocused,
                            isInvalid: showNameError,
                            font: TranscriberTheme.title3(),
                            accessibilityLabel: "Template name"
                        )
                        .onChange(of: current.name) { _, newValue in
                            if !newValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                showNameError = false
                            }
                        }
                }
                HStack(spacing: TranscriberTheme.spacing8) {
                    Text(MeetingTemplatesPageLogic.statusLine(
                        isNew: current.id == nil,
                        isDefault: current.id.map { $0 == defaultID } ?? false,
                        isDirty: isDirty
                    ))
                    .font(TranscriberTheme.metadata())
                    .foregroundStyle(TranscriberTheme.textTertiary)
                    if let saveError {
                        Text(saveError)
                            .font(TranscriberTheme.metadata())
                            .foregroundStyle(TranscriberTheme.destructiveText)
                    }
                    Spacer(minLength: 0)
                    if current.id == nil {
                        TranscriberMenuButton(
                            itemID: "templates-start-from",
                            title: "Start from a starter",
                            sections: startFromSections()
                        )
                    }
                }
                .padding(.leading, TemplatesViewMetrics.headerStatusLeadingInset)
                if showNameError {
                    Text("Enter a template name.")
                        .font(TranscriberTheme.caption())
                        .foregroundStyle(TranscriberTheme.destructiveText)
                        .padding(.leading, TemplatesViewMetrics.headerStatusLeadingInset)
                }
            }

            defaultSwitchRow(current: current)

            instructionsEditor(current: current, normalizedSkeleton: normalizedSkeleton,
                               headingSkeleton: headingSkeleton)

            layoutEditor(
                current: current,
                diagnostics: diagnostics,
                normalizedSkeleton: normalizedSkeleton
            )
        }
        .frame(maxWidth: TranscriberTheme.editorColumnMaxWidth, alignment: .leading)
    }

    /// The rows of the Start from a starter menu: the starters, then the custom templates.
    private func startFromSections() -> [TranscriberActionSection] {
        var sections = [
            TranscriberActionSection(id: "starters", title: "Starters", actions: starters.map { definition in
                TranscriberAction(id: "start-\(definition.id)", title: definition.title, symbol: definition.icon) {
                    startDraft(from: definition)
                }
            }),
        ]
        if !customTemplates.isEmpty {
            sections.append(TranscriberActionSection(id: "custom", title: "Custom", actions: customTemplates.map { template in
                TranscriberAction(id: "start-\(template.id)", title: template.name,
                             symbol: MeetingTemplates.normalizedCustomIcon(named: template.icon)) {
                    startDraft(from: MeetingTemplates.customDefinition(from: template))
                }
            }))
        }
        return sections
    }

    /// The icon as a button left of the name. It opens the icon grid in a titled popover, so the
    /// choice sits where the icon shows rather than behind a disclosure under the form.
    private func iconButton(current: MeetingTemplatesPageLogic.Draft) -> some View {
        Button {
            showIconPicker = true
        } label: {
            TranscriberStoredIcon(symbol: current.icon, size: TranscriberTheme.glyphLarge)
                .foregroundStyle(TranscriberTheme.accentText)
                .frame(width: rem(36), height: rem(36))
        }
        .buttonStyle(.transcriber(.raised))
        .transcriberMenuAnchor(iconAnchor)
        .help("Choose an icon")
        .accessibilityLabel("Icon, \(selectedIconLabel(current.icon))")
        .accessibilityHint("Opens the icon picker")
        .onChange(of: showIconPicker) { _, show in
            if show {
                presentIconPicker()
            } else {
                TranscriberCustomPanelHost.shared.close(notify: false)
            }
        }
    }

    /// The icon grid on the floating Menu panel surface, below the icon button.
    private func presentIconPicker() {
        TranscriberCustomPanelHost.shared.present(width: 280, anchor: .list(trigger: iconAnchor.screenFrame),
                                             parent: iconAnchor.window,
                                             onDismiss: { showIconPicker = false }) {
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
                TranscriberPopoverTitle(title: "Icon", detail: selectedIconLabel(draftBinding.wrappedValue.icon))
                iconPicker(draftBinding.icon)
            }
            .padding(TranscriberTheme.spacing12)
            .frame(width: rem(280))
            .accessibilityElement(children: .contain)
            .accessibilityLabel("Icon picker")
        }
    }

    /// The default switch as a card: what it does on the left, the switch on the right, and the
    /// effect of its current state spelled out under the title.
    @ViewBuilder
    private func defaultSwitchRow(current: MeetingTemplatesPageLogic.Draft) -> some View {
        let storedID = current.id.flatMap { id in customTemplates.contains(where: { $0.id == id }) ? id : nil }
        let isOn = storedID.map { defaultID == $0 } ?? false
        let currentDefaultName = (starters.first { $0.id == defaultID }?.title)
            ?? customTemplates.first { $0.id == defaultID }?.name
        TranscriberCard(inset: TranscriberTheme.spacing12) {
        HStack(alignment: .center, spacing: TranscriberTheme.spacing12) {
            VStack(alignment: .leading, spacing: TemplatesViewMetrics.defaultSwitchTextSpacing) {
                Text(MeetingTemplatesPageLogic.defaultSwitchTitle)
                    .font(TranscriberTheme.callout())
                    .foregroundStyle(storedID == nil ? TranscriberTheme.textSecondary : TranscriberTheme.textPrimary)
                Text(MeetingTemplatesPageLogic.defaultSwitchHelp(
                    isSaved: storedID != nil,
                    isOn: isOn,
                    currentDefaultName: currentDefaultName
                ))
                .font(TranscriberTheme.caption())
                .foregroundStyle(TranscriberTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Toggle(
                MeetingTemplatesPageLogic.defaultSwitchTitle,
                isOn: Binding(
                    get: { isOn },
                    set: { newValue in
                        guard let storedID else { return }
                        if newValue {
                            controller.updateDefaultMeetingTemplate(id: storedID)
                        } else if defaultID == storedID {
                            controller.updateDefaultMeetingTemplate(id: MeetingTemplates.autoID)
                        }
                    }
                )
            )
            .labelsHidden()
            .toggleStyle(.transcriberSwitch)
            .disabled(storedID == nil)
        }
        }

    }

    @ViewBuilder
    private func instructionsEditor(
        current: MeetingTemplatesPageLogic.Draft,
        normalizedSkeleton: String?,
        headingSkeleton: String?
    ) -> some View {
        let trimmedPrompt = current.prompt.trimmingCharacters(in: .whitespacesAndNewlines)
        let headingCount = MeetingTemplatesPageLogic.promptHeadings(current.prompt).count
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
            TranscriberFormSectionHeader(
                "Instructions",
                caption: MeetingTemplatesPageLogic.instructionsCaption,
                help: MeetingTemplatesPageLogic.instructionsHelp(hasLayout: normalizedSkeleton != nil)
            )
            TextEditor(text: draftBinding.prompt)
                .font(TranscriberTheme.caption())
                .foregroundStyle(TranscriberTheme.textPrimary)
                .scrollContentBackground(.hidden)
                .focused($promptFocused)
                .frame(minHeight: MeetingTemplatesPageLogic.instructionsMinHeight(text: current.prompt))
                .padding(TranscriberTheme.spacing8)
                .transcriberTextArea(
                    isFocused: promptFocused,
                    isInvalid: showContentError && trimmedPrompt.isEmpty && normalizedSkeleton == nil
                )
                .accessibilityLabel("Instructions")
            if trimmedPrompt.isEmpty && normalizedSkeleton != nil {
                Text("No instructions. The output layout is sent alone.")
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textTertiary)
            }
            if showContentError && trimmedPrompt.isEmpty && normalizedSkeleton == nil {
                Text("Write instructions or an output layout for this template.")
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.destructiveText)
            }
            if normalizedSkeleton == nil, !keepsInstructionsOnly, let headingSkeleton {
                let note = MeetingTemplatesPageLogic.headingHelperNote(
                    headingCount: headingCount,
                    withoutPlaceholder: MeetingTemplatesPageLogic.sectionsWithoutModelPlaceholder(current.prompt)
                )
                TranscriberCallout(TranscriberCallout.lead(note.lead, note.rest), tone: .suggestion) {
                    HStack(spacing: TranscriberTheme.spacing8) {
                        Button {
                            var updated = current
                            updated.skeleton = headingSkeleton
                            draft = updated
                        } label: {
                            buttonLabel("Create layout from headings")
                        }
                        .buttonStyle(.transcriber(.secondary))
                        Button {
                            keepsInstructionsOnly = true
                        } label: {
                            buttonLabel("Keep instructions only", weight: .regular)
                        }
                        .buttonStyle(.transcriber(.quiet))
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func layoutEditor(
        current: MeetingTemplatesPageLogic.Draft,
        diagnostics: [MeetingTemplateSkeletonDiagnostic],
        normalizedSkeleton: String?
    ) -> some View {
        let errorLine = diagnostics.first.flatMap {
            MeetingTemplatesPageLogic.diagnosticLine(for: $0, in: current.skeleton)?.line
        }
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
            TranscriberFormSectionHeader(
                "Output layout",
                tag: "Optional",
                help: MeetingTemplatesPageLogic.layoutHelp(hasLayout: normalizedSkeleton != nil)
            )

            VStack(alignment: .leading, spacing: TranscriberTheme.spacing6) {
                TranscriberTagGroup(
                    title: "Filled by the app",
                    tags: placeholderTags(MeetingTemplatePlaceholder.appFilled),
                    onInsert: { insertPlaceholder($0.label, into: current) }
                )
                TranscriberTagGroup(
                    title: "Written by the model",
                    tags: placeholderTags(MeetingTemplatePlaceholder.modelFilled),
                    onInsert: { insertPlaceholder($0.label, into: current) }
                )
            }

            if let first = diagnostics.first {
                let notice = MeetingTemplatesPageLogic.validationNotice(for: first)
                let lineText = MeetingTemplatesPageLogic.diagnosticLine(for: first, in: current.skeleton)
                    .map { "Line \($0.line): \($0.text)" }
                TranscriberNotice(
                    style: .failure,
                    presentation: .panel,
                    title: notice.title,
                    message: lineText.map { "\(notice.message) \($0)" } ?? notice.message,
                    actionTitle: notice.actionTitle,
                    action: {
                        guard let latest = draft else { return }
                        var updated = latest
                        updated.skeleton = MeetingTemplatesPageLogic.removingOffendingLine(for: first,
                                                                                          in: latest.skeleton)
                        draft = updated
                    }
                )
            }

            TranscriberLineNumberedEditor(
                text: draftBinding.skeleton,
                highlightedLine: errorLine,
                minHeight: rem(normalizedSkeleton == nil ? 60 : 170),
                placeholder: MeetingTemplatesPageLogic.emptyLayoutHint,
                accessibilityLabel: "Output layout",
                focusRequest: skeletonFocusRequest
            )

            Text(MeetingTemplatesPageLogic.chipNote)
                .font(TranscriberTheme.caption())
                .foregroundStyle(TranscriberTheme.textTertiary)

            if let normalizedSkeleton, !MeetingTemplatesPageLogic.skeletonContainsPlaceholder(normalizedSkeleton) {
                Text("This layout has no placeholders.")
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textTertiary)
            }
        }
    }

    /// The placeholders of one filler as insert tags, with the model's own description as help.
    private func placeholderTags(_ placeholders: [MeetingTemplatePlaceholder]) -> [TranscriberTagGroup.Tag] {
        placeholders.map { placeholder in
            TranscriberTagGroup.Tag(
                id: placeholder.rawValue,
                label: placeholder.token,
                symbol: placeholder.filler == .model ? "sparkle" : nil,
                help: placeholder.legendDescription.map { "The model writes \($0)" }
                    ?? "The app fills this from the meeting."
            )
        }
    }

    /// The Preview view mode: a reading-type sample notes card rendered from the invented
    /// fixture, with the sample switch, the no-model notice and the exact model input kept
    /// behind What is sent to the model. It never edits or saves the draft.
    @ViewBuilder
    private func previewBody() -> some View {
        let current = draftBinding.wrappedValue
        let check = MeetingTemplatesPageLogic.validateSave(name: current.name, prompt: current.prompt,
                                                           skeleton: current.skeleton)
        let normalizedSkeleton = check.normalizedSkeleton
        let fixture = MeetingTemplatesPageLogic.fixture(id: previewFixtureID)
        let content = MeetingTemplatesPageLogic.sampleNotesContent(fixture: fixture)
        let tailText = MeetingTemplateSkeleton.instructionTail(
            prompt: current.prompt,
            skeleton: normalizedSkeleton,
            fixture: fixture
        )
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing16) {
            HStack(alignment: .center, spacing: TranscriberTheme.spacing8) {
                TranscriberStoredIcon(symbol: current.icon, size: TranscriberTheme.glyphLarge)
                    .foregroundStyle(TranscriberTheme.accentText)
                    .frame(width: rem(32), height: rem(32))
                    .background(TranscriberTheme.accentSubtle, in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall))
                    .accessibilityHidden(true)
                Text(current.name)
                    .font(TranscriberTheme.title2())
                    .foregroundStyle(TranscriberTheme.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 0)
                if let id = current.id, id == defaultID {
                    TranscriberBadge(text: "Default", tone: .neutral)
                }
            }
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
                HStack(spacing: TranscriberTheme.spacing8) {
                    Text("Sample meeting")
                        .font(TranscriberTheme.metadata())
                        .foregroundStyle(TranscriberTheme.textSecondary)
                    Spacer(minLength: TranscriberTheme.spacing8)
                    TranscriberSegmentedControl(
                        options: MeetingTemplateSkeleton.fixtures.map(\.id),
                        selection: $previewFixtureID,
                        accessibilityLabel: "Sample meeting",
                        selectedKind: .tinted,
                        size: .compact,
                        title: { id in MeetingTemplatesPageLogic.previewSampleTitle(for: id) }
                    )
                }
                HStack(alignment: .firstTextBaseline, spacing: TranscriberTheme.spacing6) {
                    TranscriberStoredIcon(symbol: "info", size: TranscriberTheme.glyphSmall)
                        .foregroundStyle(TranscriberTheme.textTertiary)
                        .accessibilityHidden(true)
                    Text(MeetingTemplatesPageLogic.previewSampleNotice)
                        .font(TranscriberTheme.caption())
                        .foregroundStyle(TranscriberTheme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            TranscriberSampleNotesPreview(content: content)
            DisclosureGroup("What is sent to the model", isExpanded: $showInstructionTail) {
                Text(tailText)
                    .font(TranscriberTheme.font(size: TemplatesViewMetrics.templateCodeSize, design: .monospaced))
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(TranscriberTheme.spacing12)
                    .transcriberTextArea()
                    .padding(.top, TranscriberTheme.spacing6)
            }
            .font(TranscriberTheme.caption())
        }
        .frame(maxWidth: TranscriberTheme.editorColumnMaxWidth, alignment: .leading)
    }

    @ViewBuilder
    private func iconPicker(_ selection: Binding<String>) -> some View {
        let columns = [
            GridItem(.adaptive(minimum: rem(36), maximum: rem(36)), spacing: TranscriberTheme.spacing6),
        ]
        let currentIcon = selection.wrappedValue
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
            LazyVGrid(columns: columns, alignment: .leading, spacing: TranscriberTheme.spacing6) {
                ForEach(MeetingTemplates.customIconOptions) { icon in
                    Button {
                        selection.wrappedValue = icon.symbolName
                    } label: {
                        TranscriberStoredIcon(symbol: icon.symbolName, size: TranscriberTheme.glyphMedium)
                            .foregroundStyle(
                                currentIcon == icon.symbolName
                                    ? TranscriberTheme.accentText
                                    : TranscriberTheme.textSecondary
                            )
                            .frame(maxWidth: .infinity, minHeight: rem(28))
                            .background(
                                RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall)
                                    .fill(
                                        currentIcon == icon.symbolName
                                            ? TranscriberTheme.accent.opacity(TranscriberTheme.opacitySubtle)
                                            : TranscriberTheme.backgroundRaised
                                    )
                            )
                            .overlay {
                                RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall)
                                    .strokeBorder(
                                        currentIcon == icon.symbolName
                                            ? TranscriberTheme.accent.opacity(TranscriberTheme.opacityMedium)
                                            : TranscriberTheme.surfaceBorder,
                                        lineWidth: TranscriberTheme.hairline
                                    )
                            }
                    }
                    .buttonStyle(.plain)
                    .help(icon.label)
                    .accessibilityLabel(icon.label)
                    .accessibilityAddTraits(currentIcon == icon.symbolName ? .isSelected : [])
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func selectedIconLabel(_ icon: String) -> String {
        MeetingTemplates.customIconOptions.first(where: { $0.symbolName == icon })?.label ?? "Custom"
    }

    private func kindLabel(_ kind: MeetingTemplateKind) -> String {
        switch kind {
        case .auto: return "Auto"
        case .builtin: return "Built-in"
        case .custom: return "Custom"
        }
    }

    // MARK: - 9. ACTIONS AND STATE

    private func applyRenderStateIfNeeded() {
        guard let renderState else { return }
        if let renderDraft = renderState.draft {
            selection = renderState.selection ?? renderDraft.id
            draft = renderDraft
            narrowShowsDetail = true
        } else if let selection = renderState.selection {
            applySelection(selection)
        }
        if let previewFixtureID = renderState.previewFixtureID {
            self.previewFixtureID = previewFixtureID
        }
        if let detailMode = renderState.detailMode {
            self.detailMode = detailMode
        }
        if renderState.showInstructionTail {
            showInstructionTail = true
        }
    }

    private func requestSelection(_ id: String) {
        if isDirty {
            pendingAction = .select(id)
            return
        }
        applySelection(id)
    }

    private func applySelection(_ id: String) {
        selection = id
        keepsInstructionsOnly = false
        detailMode = .edit
        showNameError = false
        showContentError = false
        saveError = nil
        if let custom = customTemplates.first(where: { $0.id == id }) {
            draft = MeetingTemplatesPageLogic.Draft(template: custom)
        } else {
            draft = nil
        }
        narrowShowsDetail = true
    }

    private func beginNewTemplate() {
        if isDirty {
            pendingAction = .newDraft
            return
        }
        startNewDraft()
    }

    private func startNewDraft() {
        selection = nil
        keepsInstructionsOnly = false
        detailMode = .edit
        draft = MeetingTemplatesPageLogic.Draft()
        showNameError = false
        showContentError = false
        saveError = nil
        narrowShowsDetail = true
    }

    private func requestDuplicate(_ id: String) {
        if isDirty {
            pendingAction = .duplicate(id)
            return
        }
        beginDuplicate(id: id)
    }

    private func beginDuplicate(id: String) {
        detailMode = .edit
        let source: MeetingTemplatesPageLogic.Draft
        if let starter = starters.first(where: { $0.id == id }) {
            source = MeetingTemplatesPageLogic.Draft(
                id: nil,
                name: starter.title,
                prompt: starter.promptBody,
                icon: starter.icon,
                skeleton: starter.skeleton ?? ""
            )
        } else if let custom = customTemplates.first(where: { $0.id == id }) {
            source = MeetingTemplatesPageLogic.Draft(
                id: nil,
                name: custom.name,
                prompt: custom.prompt,
                icon: custom.icon,
                skeleton: custom.skeleton ?? ""
            )
        } else {
            return
        }
        let unique = MeetingTemplatesPageLogic.duplicatedName(
            for: source.name,
            existingNames: customTemplates.map(\.name)
        )
        selection = nil
        draft = MeetingTemplatesPageLogic.Draft(
            id: nil,
            name: unique,
            prompt: source.prompt,
            icon: source.icon,
            skeleton: source.skeleton
        )
        showNameError = false
        showContentError = false
        saveError = nil
        narrowShowsDetail = true
    }

    private func startDraft(from definition: MeetingTemplateDefinition) {
        detailMode = .edit
        let unique = MeetingTemplatesPageLogic.duplicatedName(
            for: definition.title,
            existingNames: customTemplates.map(\.name)
        )
        selection = nil
        draft = MeetingTemplatesPageLogic.Draft(
            id: nil,
            name: unique,
            prompt: definition.promptBody,
            icon: definition.icon,
            skeleton: definition.skeleton ?? ""
        )
        showNameError = false
        showContentError = false
        saveError = nil
        narrowShowsDetail = true
    }

    private func run(_ action: PendingAction) {
        switch action {
        case .select(let id):
            applySelection(id)
        case .newDraft:
            startNewDraft()
        case .duplicate(let id):
            beginDuplicate(id: id)
        case .backToList:
            performBack()
        }
    }

    private func persistDraft() {
        guard let current = draft else { return }
        let check = MeetingTemplatesPageLogic.validateSave(
            name: current.name,
            prompt: current.prompt,
            skeleton: current.skeleton
        )
        showNameError = check.nameError
        showContentError = check.contentError
        guard check.canSave else {
            AccessibilityNotification.Announcement("Cannot save the template yet.").post()
            return
        }
        let trimmedName = current.name.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedPrompt = current.prompt.trimmingCharacters(in: .whitespacesAndNewlines)
        let savedID: String
        if let id = current.id {
            guard customTemplates.contains(where: { $0.id == id }) else {
                saveError = "This template no longer exists."
                return
            }
            let saved = controller.updateCustomMeetingTemplate(
                id: id,
                name: trimmedName,
                prompt: trimmedPrompt,
                icon: current.icon,
                skeleton: check.normalizedSkeleton
            )
            guard saved else {
                saveError = "Could not save the template to config.json."
                return
            }
            savedID = id
        } else {
            guard let newID = controller.createCustomMeetingTemplate(
                name: trimmedName,
                prompt: trimmedPrompt,
                icon: current.icon,
                skeleton: check.normalizedSkeleton
            ) else {
                saveError = "Could not save the template to config.json."
                return
            }
            savedID = newID
        }
        let savedTemplate = CustomMeetingTemplate(
            id: savedID,
            name: trimmedName,
            prompt: trimmedPrompt,
            icon: current.icon,
            skeleton: check.normalizedSkeleton
        )
        selection = savedID
        draft = MeetingTemplatesPageLogic.Draft(template: savedTemplate)
        saveError = nil
        showNameError = false
        showContentError = false
        nameFocused = false
        AccessibilityNotification.Announcement("Template saved.").post()
    }

    private func cancelDraft() {
        if let id = draft?.id, let custom = customTemplates.first(where: { $0.id == id }) {
            draft = MeetingTemplatesPageLogic.Draft(template: custom)
        } else {
            draft = nil
        }
        showNameError = false
        showContentError = false
        saveError = nil
        nameFocused = false
    }

    private func confirmDelete() {
        guard let template = templateToDelete else { return }
        let previousCustomIDs = customTemplates.map(\.id)
        let remainingCustomIDs = customTemplates.filter { $0.id != template.id }.map(\.id)
        let selectedWasDeleted = selection == template.id || draft?.id == template.id
        controller.deleteCustomMeetingTemplate(id: template.id)
        templateToDelete = nil
        guard selectedWasDeleted else { return }
        let next = MeetingTemplatesPageLogic.reconciledSelection(
            selectedID: selection ?? template.id,
            previousOrder: previousCustomIDs,
            newOrder: remainingCustomIDs,
            starterIDs: starters.map(\.id)
        ) ?? MeetingTemplates.autoID
        applySelection(next)
    }

    private func moveTemplate(id: String, direction: MeetingTemplatesPageLogic.MoveDirection) {
        guard !isDirty else { return }
        _ = controller.moveCustomMeetingTemplate(id: id, direction: direction)
    }

    private func reconcileSelection(previousCustomIDs: [String], currentCustomIDs: [String]) {
        guard let currentID = draft?.id ?? (selection.flatMap { previousCustomIDs.contains($0) ? $0 : nil }),
              !currentCustomIDs.contains(currentID) else { return }
        let next = MeetingTemplatesPageLogic.reconciledSelection(
            selectedID: currentID,
            previousOrder: previousCustomIDs,
            newOrder: currentCustomIDs,
            starterIDs: starters.map(\.id)
        ) ?? MeetingTemplates.autoID
        applySelection(next)
    }

    private func handleKey(
        _ command: TranscriberListCommand,
        focus: TranscriberKeyRouting.Focus,
        root: [TranscriberActionSection]
    ) -> Bool {
        if TranscriberContextMenuCoordinator.isAnyOpen { return false }
        if panel.isOpen { return handlePanelKey(command, root: root) }
        switch command {
        case .moveUp:
            guard focus == .none else { return false }
            if let next = TranscriberListSelection.moved(selection ?? draft?.id, in: orderedIDs, by: -1) {
                requestSelection(next)
            }
            return true
        case .moveDown:
            guard focus == .none else { return false }
            if let next = TranscriberListSelection.moved(selection ?? draft?.id, in: orderedIDs, by: 1) {
                requestSelection(next)
            }
            return true
        case .activate:
            guard focus == .none, primaryAction != nil else { return false }
            runPrimary()
            return true
        case .escape:
            let action = TemplatesEscapeOrder.action(isDirty: isDirty, narrowShowsDetail: narrowShowsDetail)
            if action == .discardDraft { cancelDraft() } else if action == .leaveDetail { narrowShowsDetail = false } else { return false }
            return true
        case .itemMenu:
            guard focus == .none, let selected = selection,
                  customTemplates.contains(where: { $0.id == selected }) else { return false }
            return TranscriberSecondaryClickRegistry.shared.trigger(itemID: Self.menuItemID(selected))
        case .shortcut(let shortcut):
            if shortcut == TemplatesShortcuts.actions {
                togglePanel()
                return true
            }
            guard focus == .none,
                  let action = TranscriberActionPanelLogic.action(for: shortcut, in: root) else { return false }
            action.perform()
            return true
        }
    }

    private func handlePanelKey(_ command: TranscriberListCommand, root: [TranscriberActionSection]) -> Bool {
        switch command {
        case .moveUp, .moveDown:
            panel.move(by: command == .moveUp ? -1 : 1, root: root)
            return true
        case .activate:
            let current = panel.selectedID(root: root)
            if let action = TranscriberActionPanelLogic.flattened(panel.visibleSections(root: root)).first(where: { $0.id == current }) {
                runPanelAction(action)
            }
            return true
        case .escape:
            panel.back()
            return true
        case .itemMenu:
            return false
        case .shortcut(let shortcut):
            if shortcut == TemplatesShortcuts.actions {
                panel.close()
                return true
            }
            guard let action = TranscriberActionPanelLogic.action(for: shortcut, in: panel.currentSections(root: root)) else {
                return false
            }
            runPanelAction(action)
            return true
        }
    }

    /// The bar's primary button and Return in the list run the same action.
    private func runPrimary() {
        switch primaryAction {
        case .save:
            persistDraft()
        case .edit:
            narrowShowsDetail = true
            nameFocused = true
        case .duplicate:
            if let selection { requestDuplicate(selection) }
        case .goToError:
            goToError()
        case nil:
            break
        }
    }

    /// Jumps to the first invalid layout line: returns to Edit when Preview is showing, takes
    /// the keyboard in the layout editor and puts the caret on the offending token.
    private func goToError() {
        guard let current = draft else { return }
        let check = MeetingTemplatesPageLogic.validateSave(name: current.name, prompt: current.prompt,
                                                           skeleton: current.skeleton)
        guard let first = check.skeletonDiagnostics.first,
              let info = MeetingTemplatesPageLogic.diagnosticLine(for: first, in: current.skeleton) else { return }
        detailMode = .edit
        skeletonFocusRequest += 1
        let selection = MeetingTemplatesPageLogic.utf16SelectionRange(for: first.range, in: current.skeleton)
        DispatchQueue.main.async {
            guard let editor = NSApp.keyWindow?.firstResponder as? NSTextView,
                  !editor.isFieldEditor,
                  editor.string == current.skeleton else { return }
            editor.setSelectedRange(selection)
        }
        AccessibilityNotification.Announcement("Line \(info.line)").post()
    }

    /// Puts a placeholder at the caret of the skeleton editor through the text view itself, so
    /// undo and the selection behave as for typed text. When the editor does not hold the caret
    /// the token goes on its own line at the end, and the editor takes focus.
    private func insertPlaceholder(_ token: String, into current: MeetingTemplatesPageLogic.Draft) {
        if let editor = NSApp.keyWindow?.firstResponder as? NSTextView,
           !editor.isFieldEditor,
           editor.string == current.skeleton {
            editor.insertText(token, replacementRange: editor.selectedRange())
            return
        }
        var updated = current
        updated.skeleton = MeetingTemplatesPageLogic.appendingPlaceholder(token, to: current.skeleton)
        draft = updated
        skeletonFocusRequest += 1
    }

    /// Remembers the layout editor's selection while Preview shows, so returning to Edit keeps
    /// the caret where it was.
    private func captureEditorSelection() {
        guard let current = draft,
              let editor = NSApp.keyWindow?.firstResponder as? NSTextView,
              !editor.isFieldEditor,
              editor.string == current.skeleton else { return }
        savedSkeletonSelection = editor.selectedRange()
    }

    private func restoreEditorSelection() {
        skeletonFocusRequest += 1
        guard let current = draft, let range = savedSkeletonSelection else { return }
        DispatchQueue.main.async {
            guard let editor = NSApp.keyWindow?.firstResponder as? NSTextView,
                  !editor.isFieldEditor,
                  editor.string == current.skeleton else { return }
            let length = (editor.string as NSString).length
            let location = min(max(range.location, 0), length)
            editor.setSelectedRange(NSRange(location: location, length: min(range.length, length - location)))
        }
    }

    // MARK: - 10. IMPORT AND EXPORT

    private func importTemplates() {
        let panel = NSOpenPanel()
        panel.title = "Import \(AppIdentity.displayName) Templates"
        panel.message = "Choose a JSON template file"
        panel.prompt = "Import"
        panel.allowedContentTypes = [.json]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.canCreateDirectories = false
        presentFilePanel(panel) { url in
            isImporting = true
            let task = controller.importTemplates(from: url) { message in
                let mapped = MeetingTemplatesPageLogic.importBanner(for: message)
                banner = TemplatesBannerMessage(message: mapped.message, isError: mapped.isError)
                isImporting = false
            }
            if task == nil {
                isImporting = false
                banner = TemplatesBannerMessage(message: "An import is already running.", isError: true)
            }
        }
    }

    private func exportTemplates() {
        let panel = NSSavePanel()
        panel.title = "Export \(AppIdentity.displayName) Templates"
        panel.prompt = "Export"
        panel.nameFieldStringValue = "transcriber-templates.json"
        panel.allowedContentTypes = [.json]
        panel.canCreateDirectories = true
        presentFilePanel(panel) { url in
            controller.exportTemplates(to: url) { message in
                let mapped = MeetingTemplatesPageLogic.importBanner(for: message)
                banner = TemplatesBannerMessage(message: mapped.message, isError: mapped.isError)
            }
        }
    }

    private func presentFilePanel(_ panel: NSSavePanel, onPick: @escaping (URL) -> Void) {
        NSApp.activate()
        if let window = NSApp.keyWindow ?? NSApp.mainWindow {
            panel.beginSheetModal(for: window) { response in
                guard response == .OK, let url = panel.url else { return }
                onPick(url)
            }
        } else {
            panel.begin { response in
                guard response == .OK, let url = panel.url else { return }
                onPick(url)
            }
        }
    }
}

// MARK: - 11. SCREENSHOT RENDER STATE
/// The state the screenshot reference opens the Templates page in, such as a selected template,
/// an edited draft or a chosen preview fixture. The app never sets one.
struct TemplatesPageRenderState: Equatable {
    var selection: String?
    var draft: MeetingTemplatesPageLogic.Draft?
    var previewFixtureID: String?
    var detailMode: MeetingTemplatesPageLogic.DetailMode? = nil
    var showInstructionTail = false
}

private struct TemplatesPageRenderStateKey: EnvironmentKey {
    static let defaultValue: TemplatesPageRenderState? = nil
}

extension EnvironmentValues {
    var templatesPageRenderState: TemplatesPageRenderState? {
        get { self[TemplatesPageRenderStateKey.self] }
        set { self[TemplatesPageRenderStateKey.self] = newValue }
    }
}

// MARK: - XCODE PREVIEW
#if DEBUG
#Preview("Templates", traits: .fixedLayout(width: 1225, height: 800)) {
    let library = SampleLibrary.preview { library in
        SampleLibrary.installCustomTemplates(in: library.controller)
    }
    return TemplatesPage(appState: library.controller.appState, controller: library.controller)
        .environment(\.templatesPageRenderState, TemplatesPageRenderState(selection: SampleLibrary.structuredTemplateID))
}
#endif

// MARK: - 12. TEMPLATES VIEW METRICS
/// Local lengths and text sizes for the templates list, editor and preview. The theme applies the
/// window zoom when it builds a font or reads a length.
private enum TemplatesViewMetrics {
    static let buttonLabelSize: CGFloat = 12
    static let readOnlyTextSize: CGFloat = 12
    static let templateCodeSize: CGFloat = 12

    static func buttonLabelFont(_ weight: Font.Weight) -> Font {
        TranscriberTheme.metrics.font(size: buttonLabelSize, weight: weight)
    }

    static func readOnlyTextFont(design: Font.Design) -> Font {
        TranscriberTheme.metrics.font(size: readOnlyTextSize, design: design)
    }

    static var emptyStateTopInset: CGFloat { rem(64) }
    static var buttonLabelHorizontalInset: CGFloat { rem(10) }
    static var headerStatusLeadingInset: CGFloat { rem(44) }
    static var defaultSwitchTextSpacing: CGFloat { rem(2) }
    static var outlineRowSpacing: CGFloat { rem(3) }
}
