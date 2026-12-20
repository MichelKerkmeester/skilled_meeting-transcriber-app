// ───────────────────────────────────────────────────────────────
// MODULE: Muesli Action Item Row
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// One action item in the notes reading surface or as an editable block: a checkbox, the task
// text, and fixed owner, due and timestamp chips. The editable variant opens its chip choices
// through the shared action panel and keeps the sizes of the tasks board.
import SwiftUI

// MARK: - 1. ACTION ITEM RULES

enum MuesliActionItemRowLogic {
    static let doneLabel = "Done"

    /// The due column shows Done for a completed item, otherwise the stored due label when one exists.
    static func dueText(isDone: Bool, due: String?) -> String? {
        if isDone { return doneLabel }
        let trimmed = due?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return trimmed.isEmpty ? nil : trimmed
    }

    static func dueInk(isDone: Bool) -> Color {
        isDone ? MuesliTheme.successText : MuesliTheme.textTertiary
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

struct MuesliActionItemRow: View {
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
        HStack(alignment: .center, spacing: MuesliTheme.spacing8) {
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
        .padding(.vertical, MuesliTheme.spacing4)
        .frame(minHeight: rem(showsEditableChips ? NotesEditorMetrics.taskRowHeight : MeetingPageMetrics.actionItemRowMinHeight))
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(MuesliTheme.listHairline)
                .frame(height: MuesliTheme.hairline)
                .allowsHitTesting(false)
        }
    }

    @ViewBuilder
    private var editableBody: some View {
        itemText
            .frame(maxWidth: .infinity, alignment: .leading)
        Spacer(minLength: rem(MuesliTheme.spacing8))
        editableOwnerChip
        editableDueChip
        if let timestampLabel {
            timestampChip(timestampLabel)
        }
    }

    @ViewBuilder
    private var checkbox: some View {
        let glyph: MuesliIcon = MuesliIcon(isDone ? .checkSquare : .square,
                                           size: rem(showsEditableChips ? NotesEditorMetrics.taskCheckboxSize : MeetingPageMetrics.checkboxSize),
                                           weight: isDone ? .state : .line)
        let ink = isDone ? MuesliTheme.successText : MuesliTheme.textTertiary
        if let onToggle {
            Button(action: onToggle) {
                glyph
                    .foregroundStyle(ink)
                    .frame(minWidth: rem(MeetingPageMetrics.checkboxTapSize),
                           minHeight: rem(MeetingPageMetrics.checkboxTapSize))
                    .contentShape(Rectangle())
            }
            .buttonStyle(.muesli(.quiet))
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
        let highlighted = MuesliSearchHighlightLogic.highlighted(AttributedString(text), terms: highlightTerms)
        return Text(highlighted)
            .font(MuesliTheme.font(size: showsEditableChips ? NotesEditorMetrics.taskTextSize : MeetingPageMetrics.actionTextSize))
            .foregroundStyle(isDone ? MuesliTheme.textSecondary : MuesliTheme.textPrimary)
            .strikethrough(isDone, color: MuesliTheme.textSecondary)
            .lineLimit(nil)
            .fixedSize(horizontal: false, vertical: true)
    }

    @ViewBuilder
    private var editableOwnerChip: some View {
        let name = owner?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let content = HStack(spacing: MuesliTheme.spacing4) {
            if !name.isEmpty {
                MuesliAvatar(name: name, size: rem(NotesEditorMetrics.ownerAvatarSize),
                             fontSize: NotesEditorMetrics.ownerAvatarFontSize)
                Text(name)
                    .font(MuesliTheme.font(size: NotesEditorMetrics.ownerNameSize, weight: .medium))
                    .foregroundStyle(isDone ? MuesliTheme.textSecondary : MuesliTheme.textPrimary)
                    .lineLimit(1)
                    .truncationMode(.tail)
                MuesliIcon(.caretDown, size: rem(NotesEditorMetrics.dueChipGlyphSize))
                    .foregroundStyle(MuesliTheme.textTertiary)
            } else {
                Text("Owner")
                    .font(MuesliTheme.font(size: NotesEditorMetrics.ownerNameSize))
                    .foregroundStyle(MuesliTheme.textTertiary)
            }
        }
        .padding(.leading, rem(NotesEditorMetrics.ownerChipPaddingX))
        .padding(.trailing, rem(NotesEditorMetrics.ownerChipPaddingRight))
        .frame(width: rem(NotesEditorMetrics.taskOwnerChipWidth), height: rem(NotesEditorMetrics.chipHeight))
        .background(MuesliTheme.surfacePrimary,
                    in: RoundedRectangle(cornerRadius: rem(NotesEditorMetrics.ownerChipCorner)))
        .contentShape(Rectangle())
        if let onOwner {
            Button(action: onOwner) { content }
                .buttonStyle(.muesli(.quiet))
                .help("Change owner")
                .accessibilityLabel(MuesliActionItemRowLogic.accessibilityLabel(owner: name, due: nil, timestamp: nil))
        } else {
            content
        }
    }

    @ViewBuilder
    private var editableDueChip: some View {
        let content = HStack(spacing: MuesliTheme.spacing4) {
            MuesliIcon(.calendarBlank, size: rem(NotesEditorMetrics.dueChipGlyphSize))
                .foregroundStyle(MuesliTheme.textTertiary)
            Text(due ?? "Due date")
                .font(MuesliTheme.font(size: NotesEditorMetrics.dueChipFontSize, weight: .medium))
                .foregroundStyle(due == nil ? MuesliTheme.textTertiary : MuesliTheme.textPrimary)
                .lineLimit(1)
        }
        .padding(.horizontal, rem(NotesEditorMetrics.ownerChipPaddingX))
        .frame(width: rem(NotesEditorMetrics.taskDueChipWidth), height: rem(NotesEditorMetrics.chipHeight),
               alignment: .leading)
        .background(MuesliTheme.surfacePrimary,
                    in: RoundedRectangle(cornerRadius: rem(NotesEditorMetrics.dueChipCorner)))
        .contentShape(Rectangle())
        if let onDue {
            Button(action: onDue) { content }
                .buttonStyle(.muesli(.quiet))
                .help("Change due date")
                .accessibilityLabel(MuesliActionItemRowLogic.accessibilityLabel(owner: nil, due: due, timestamp: nil))
        } else {
            content
        }
    }

    private func timestampChip(_ label: String) -> some View {
        let content = HStack(spacing: MuesliTheme.spacing4) {
            MuesliIcon(.play, size: rem(NotesEditorMetrics.timestampChipGlyphSize), weight: .state)
                .foregroundStyle(MuesliTheme.textSecondary)
            Text(label)
                .font(MuesliTheme.font(size: NotesEditorMetrics.timestampChipFontSize, weight: .medium))
                .monospacedDigit()
                .foregroundStyle(MuesliTheme.textSecondary)
                .lineLimit(1)
        }
        .padding(.horizontal, rem(NotesEditorMetrics.timestampChipPaddingX))
        .frame(height: rem(NotesEditorMetrics.chipHeight))
        .background(MuesliTheme.surfacePrimary,
                    in: RoundedRectangle(cornerRadius: rem(NotesEditorMetrics.timestampChipCorner)))
        .contentShape(Rectangle())
        return Button {
            onTimestamp?()
        } label: {
            content
        }
        .buttonStyle(.muesli(.quiet))
        .disabled(onTimestamp == nil)
        .help("Play from \(label)")
        .accessibilityLabel("Play from \(label)")
    }

    @ViewBuilder
    private var ownerColumn: some View {
        Group {
            if let owner, !owner.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                HStack(spacing: MuesliTheme.spacing4) {
                    MuesliAvatar(name: owner, size: MeetingPageMetrics.ownerAvatarSize,
                                 fontSize: MeetingPageMetrics.ownerAvatarFontSize)
                    Text(owner)
                        .font(MuesliTheme.font(size: MeetingPageMetrics.ownerNameSize, weight: .semibold))
                        .foregroundStyle(isDone ? MuesliTheme.textSecondary : MuesliTheme.textPrimary)
                        .lineLimit(1)
                }
                .padding(.horizontal, rem(MeetingPageMetrics.ownerChipPaddingX))
                .frame(height: rem(MeetingPageMetrics.ownerChipHeight))
                .background(MuesliTheme.surfacePrimary, in: Capsule())
            } else {
                Color.clear.frame(height: rem(MeetingPageMetrics.ownerChipHeight))
            }
        }
        .frame(width: rem(MeetingPageMetrics.actionOwnerColumnWidth), alignment: .leading)
    }

    @ViewBuilder
    private var dueColumn: some View {
        let label = MuesliActionItemRowLogic.dueText(isDone: isDone, due: due)
        Text(label ?? "")
            .font(MuesliTheme.captionMedium())
            .monospacedDigit()
            .foregroundStyle(MuesliActionItemRowLogic.dueInk(isDone: isDone))
            .lineLimit(1)
            .frame(width: rem(MeetingPageMetrics.actionDueColumnWidth), alignment: .leading)
            .accessibilityHidden(label == nil)
    }
}
