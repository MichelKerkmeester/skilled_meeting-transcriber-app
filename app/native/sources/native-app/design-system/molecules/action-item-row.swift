// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Action Item Row
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// One action item in the notes reading surface or as an editable block: a checkbox, the task
// text, and fixed owner, due and timestamp chips. The editable variant opens its chip choices
// through the shared action panel and keeps the sizes of the tasks board.
import SwiftUI

// MARK: - 1. ACTION ITEM RULES

enum TranscriberActionItemRowLogic {
    static let doneLabel = "Done"

    /// The due column shows Done for a completed item, otherwise the stored due label when one exists.
    static func dueText(isDone: Bool, due: String?) -> String? {
        if isDone { return doneLabel }
        let trimmed = due?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return trimmed.isEmpty ? nil : trimmed
    }

    static func dueInk(isDone: Bool) -> Color {
        isDone ? TranscriberTheme.successText : TranscriberTheme.textTertiary
    }

    /// "Today", "Tomorrow", a weekday and date inside the meeting's own week, else a short date.
    static func dueLabel(isoDate: String?, reference: Date = Date(), calendar: Calendar = .current,
                         locale: Locale = .current) -> String? {
        guard let isoDate else { return nil }
        let parts = isoDate.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return isoDate }
        var components = DateComponents()
        components.year = parts[0]
        components.month = parts[1]
        components.day = parts[2]
        guard let date = calendar.date(from: components) else { return isoDate }
        let day = calendar.startOfDay(for: date)
        let base = calendar.startOfDay(for: reference)
        let delta = calendar.dateComponents([.day], from: base, to: day).day ?? 0
        if delta == 0 { return "Today" }
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.calendar = calendar
        formatter.dateFormat = delta > 0 ? "EEE d MMM" : "d MMM"
        return formatter.string(from: date)
    }

    static func accessibilityLabel(owner: String?, due: String?, timestamp: String?) -> String {
        var parts: [String] = []
        if let owner, !owner.isEmpty { parts.append("Owner \(owner)") }
        if let due, !due.isEmpty { parts.append("Due \(due)") }
        if let timestamp, !timestamp.isEmpty { parts.append("Seek from \(timestamp)") }
        return parts.joined(separator: ", ")
    }
}

// MARK: - 2. ACTION ITEM ROW

struct TranscriberActionItemRow: View {
    let text: String
    var isDone = false
    var owner: String? = nil
    var due: String? = nil
    var highlightTerms: [String] = []
    var onToggle: (() -> Void)? = nil
    /// The editable block variant draws the 120 point owner chip, 90 point due chip and a
    /// timestamp chip that opens its choice through the action panel.
    var showsEditableChips = false
    var timestampLabel: String? = nil
    var onOwner: (() -> Void)? = nil
    var onDue: (() -> Void)? = nil
    var onTimestamp: (() -> Void)? = nil

    init(text: String, isDone: Bool = false, owner: String? = nil, due: String? = nil,
         highlightTerms: [String] = [], onToggle: (() -> Void)? = nil,
         showsEditableChips: Bool = false, timestampLabel: String? = nil,
         onOwner: (() -> Void)? = nil, onDue: (() -> Void)? = nil, onTimestamp: (() -> Void)? = nil) {
        self.text = text
        self.isDone = isDone
        self.owner = owner
        self.due = due
        self.highlightTerms = highlightTerms
        self.onToggle = onToggle
        self.showsEditableChips = showsEditableChips
        self.timestampLabel = timestampLabel
        self.onOwner = onOwner
        self.onDue = onDue
        self.onTimestamp = onTimestamp
    }

    var body: some View {
        HStack(alignment: .center, spacing: TranscriberTheme.spacing8) {
            checkbox
            if showsEditableChips {
                editableBody
            } else {
                itemText
                    .frame(maxWidth: .infinity, alignment: .leading)
                ownerColumn
                dueColumn
            }
        }
        .padding(.vertical, TranscriberTheme.spacing4)
        .frame(minHeight: rem(showsEditableChips ? NotesEditorMetrics.taskRowHeight : MeetingPageMetrics.actionItemRowMinHeight))
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(TranscriberTheme.listHairline)
                .frame(height: TranscriberTheme.hairline)
                .allowsHitTesting(false)
        }
    }

    @ViewBuilder
    private var editableBody: some View {
        itemText
            .frame(maxWidth: .infinity, alignment: .leading)
        Spacer(minLength: rem(TranscriberTheme.spacing8))
        editableOwnerChip
        editableDueChip
        if let timestampLabel {
            timestampChip(timestampLabel)
        }
    }

    @ViewBuilder
    private var checkbox: some View {
        let glyph: TranscriberIcon = TranscriberIcon(isDone ? .checkSquare : .square,
                                           size: rem(showsEditableChips ? NotesEditorMetrics.taskCheckboxSize : MeetingPageMetrics.checkboxSize),
                                           weight: isDone ? .state : .line)
        let ink = isDone ? TranscriberTheme.successText : TranscriberTheme.textTertiary
        if let onToggle {
            Button(action: onToggle) {
                glyph
                    .foregroundStyle(ink)
                    .frame(minWidth: rem(MeetingPageMetrics.checkboxTapSize),
                           minHeight: rem(MeetingPageMetrics.checkboxTapSize))
                    .contentShape(Rectangle())
            }
            .buttonStyle(.transcriber(.quiet))
            .help(isDone ? "Mark as not done" : "Mark as done")
            .accessibilityLabel(isDone ? "Mark as not done" : "Mark as done")
        } else {
            glyph
                .foregroundStyle(ink)
                .frame(width: rem(MeetingPageMetrics.checkboxTapSize),
                       height: rem(MeetingPageMetrics.checkboxTapSize))
        }
    }

    private var itemText: some View {
        let highlighted = TranscriberSearchHighlightLogic.highlighted(AttributedString(text), terms: highlightTerms)
        return Text(highlighted)
            .font(TranscriberTheme.font(size: showsEditableChips ? NotesEditorMetrics.taskTextSize : MeetingPageMetrics.actionTextSize))
            .foregroundStyle(isDone ? TranscriberTheme.textSecondary : TranscriberTheme.textPrimary)
            .strikethrough(isDone, color: TranscriberTheme.textSecondary)
            .lineLimit(nil)
            .fixedSize(horizontal: false, vertical: true)
    }

    @ViewBuilder
    private var editableOwnerChip: some View {
        let name = owner?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let content = HStack(spacing: TranscriberTheme.spacing4) {
            if !name.isEmpty {
                TranscriberAvatar(name: name, size: rem(NotesEditorMetrics.ownerAvatarSize),
                             fontSize: NotesEditorMetrics.ownerAvatarFontSize)
                Text(name)
                    .font(TranscriberTheme.font(size: NotesEditorMetrics.ownerNameSize, weight: .medium))
                    .foregroundStyle(isDone ? TranscriberTheme.textSecondary : TranscriberTheme.textPrimary)
                    .lineLimit(1)
                    .truncationMode(.tail)
                TranscriberIcon(.caretDown, size: rem(NotesEditorMetrics.dueChipGlyphSize))
                    .foregroundStyle(TranscriberTheme.textTertiary)
            } else {
                Text("Owner")
                    .font(TranscriberTheme.font(size: NotesEditorMetrics.ownerNameSize))
                    .foregroundStyle(TranscriberTheme.textTertiary)
            }
        }
        .padding(.leading, rem(NotesEditorMetrics.ownerChipPaddingX))
        .padding(.trailing, rem(NotesEditorMetrics.ownerChipPaddingRight))
        .frame(width: rem(NotesEditorMetrics.taskOwnerChipWidth), height: rem(NotesEditorMetrics.chipHeight))
        .background(TranscriberTheme.surfacePrimary,
                    in: RoundedRectangle(cornerRadius: rem(NotesEditorMetrics.ownerChipCorner)))
        .contentShape(Rectangle())
        if let onOwner {
            Button(action: onOwner) { content }
                .buttonStyle(.transcriber(.quiet))
                .help("Change owner")
                .accessibilityLabel(TranscriberActionItemRowLogic.accessibilityLabel(owner: name, due: nil, timestamp: nil))
        } else {
            content
        }
    }

    @ViewBuilder
    private var editableDueChip: some View {
        let content = HStack(spacing: TranscriberTheme.spacing4) {
            TranscriberIcon(.calendarBlank, size: rem(NotesEditorMetrics.dueChipGlyphSize))
                .foregroundStyle(TranscriberTheme.textTertiary)
            Text(due ?? "Due date")
                .font(TranscriberTheme.font(size: NotesEditorMetrics.dueChipFontSize, weight: .medium))
                .foregroundStyle(due == nil ? TranscriberTheme.textTertiary : TranscriberTheme.textPrimary)
                .lineLimit(1)
        }
        .padding(.horizontal, rem(NotesEditorMetrics.ownerChipPaddingX))
        .frame(width: rem(NotesEditorMetrics.taskDueChipWidth), height: rem(NotesEditorMetrics.chipHeight),
               alignment: .leading)
        .background(TranscriberTheme.surfacePrimary,
                    in: RoundedRectangle(cornerRadius: rem(NotesEditorMetrics.dueChipCorner)))
        .contentShape(Rectangle())
        if let onDue {
            Button(action: onDue) { content }
                .buttonStyle(.transcriber(.quiet))
                .help("Change due date")
                .accessibilityLabel(TranscriberActionItemRowLogic.accessibilityLabel(owner: nil, due: due, timestamp: nil))
        } else {
            content
        }
    }

    private func timestampChip(_ label: String) -> some View {
        let content = HStack(spacing: TranscriberTheme.spacing4) {
            TranscriberIcon(.play, size: rem(NotesEditorMetrics.timestampChipGlyphSize), weight: .state)
                .foregroundStyle(TranscriberTheme.textSecondary)
            Text(label)
                .font(TranscriberTheme.font(size: NotesEditorMetrics.timestampChipFontSize, weight: .medium))
                .monospacedDigit()
                .foregroundStyle(TranscriberTheme.textSecondary)
                .lineLimit(1)
        }
        .padding(.horizontal, rem(NotesEditorMetrics.timestampChipPaddingX))
        .frame(height: rem(NotesEditorMetrics.chipHeight))
        .background(TranscriberTheme.surfacePrimary,
                    in: RoundedRectangle(cornerRadius: rem(NotesEditorMetrics.timestampChipCorner)))
        .contentShape(Rectangle())
        return Button {
            onTimestamp?()
        } label: {
            content
        }
        .buttonStyle(.transcriber(.quiet))
        .disabled(onTimestamp == nil)
        .help("Play from \(label)")
        .accessibilityLabel("Play from \(label)")
    }

    @ViewBuilder
    private var ownerColumn: some View {
        Group {
            if let owner, !owner.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                HStack(spacing: TranscriberTheme.spacing4) {
                    TranscriberAvatar(name: owner, size: MeetingPageMetrics.ownerAvatarSize,
                                 fontSize: MeetingPageMetrics.ownerAvatarFontSize)
                    Text(owner)
                        .font(TranscriberTheme.font(size: MeetingPageMetrics.ownerNameSize, weight: .semibold))
                        .foregroundStyle(isDone ? TranscriberTheme.textSecondary : TranscriberTheme.textPrimary)
                        .lineLimit(1)
                }
                .padding(.horizontal, rem(MeetingPageMetrics.ownerChipPaddingX))
                .frame(height: rem(MeetingPageMetrics.ownerChipHeight))
                .background(TranscriberTheme.surfacePrimary, in: Capsule())
            } else {
                Color.clear.frame(height: rem(MeetingPageMetrics.ownerChipHeight))
            }
        }
        .frame(width: rem(MeetingPageMetrics.actionOwnerColumnWidth), alignment: .leading)
    }

    @ViewBuilder
    private var dueColumn: some View {
        let label = TranscriberActionItemRowLogic.dueText(isDone: isDone, due: due)
        Text(label ?? "")
            .font(TranscriberTheme.captionMedium())
            .monospacedDigit()
            .foregroundStyle(TranscriberActionItemRowLogic.dueInk(isDone: isDone))
            .lineLimit(1)
            .frame(width: rem(MeetingPageMetrics.actionDueColumnWidth), alignment: .leading)
            .accessibilityHidden(label == nil)
    }
}
