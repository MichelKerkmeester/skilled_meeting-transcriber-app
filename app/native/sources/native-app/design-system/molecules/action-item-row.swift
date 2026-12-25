// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Action Item Row
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// One action item in the notes reading surface or as an editable block: a checkbox, the task
// text, and fixed owner, due and timestamp chips. The editable variant opens its chip choices
// through the shared action panel and keeps the sizes of the approved picture. A narrow column takes
// the stacked layout, which gives the text the full width. The chips of one task never stand wider
// than their column.
import SwiftUI

// MARK: - 1. ACTION ITEM RULES

enum TranscriberActionItemLayout: Equatable, Sendable {
    /// The text beside a fixed owner column and a fixed date column.
    case columns
    /// The text on the full width, with owner and date on a second line when they have a value.
    case stacked
}

/// The widths the chips of one task take on one line, and the gap between them.
struct TranscriberTaskChipWidths: Equatable, Sendable {
    var owner: CGFloat
    var due: CGFloat
    var gap: CGFloat
}

enum TranscriberActionItemRowLogic {
    static let doneLabel = "Done"

    /// The least room for the words of a task, in plain points. With less, the chips of every
    /// row of the list take their own line.
    static let wordsMinWidth: CGFloat = 200

    /// Whether the chips go under the words, from the room the words would have beside them in
    /// plain points. A list asks once, so all its rows agree.
    static func chipsGoBelow(wordsRoom: CGFloat) -> Bool { wordsRoom < wordsMinWidth }

    /// The widest time a chip holds, which keeps its column when a task has a shorter one or none.
    static let widestTime = "1:02:03"

    /// The chips of a task never take more than their room. What gives way, in order: the width the
    /// date column keeps beyond its date, then the gap, then the end of the owner's name. The time
    /// stays whole, so it ends on the row's line. A nil width is a chip the row does not draw.
    static func chipWidths(room: CGFloat, owner: CGFloat?, due: CGFloat?, dueMinimum: CGFloat, time: CGFloat?,
                           gap: CGFloat, tightGap: CGFloat) -> TranscriberTaskChipWidths {
        let shown = [owner, due, time].compactMap { $0 }
        let joints = CGFloat(max(shown.count - 1, 0))
        var widths = TranscriberTaskChipWidths(owner: owner ?? 0, due: due ?? 0, gap: gap)
        var over = shown.reduce(0, +) + joints * gap - room
        guard over > 0 else { return widths }
        let fromDue = min(over, max(widths.due - dueMinimum, 0))
        widths.due -= fromDue
        over -= fromDue
        if joints > 0 {
            let fromGaps = min(over, joints * max(gap - tightGap, 0))
            widths.gap -= fromGaps / joints
            over -= fromGaps
        }
        widths.owner -= min(over, widths.owner)
        return widths
    }

    /// How far the middle of a capital stands above the baseline of the 14 point task text, in
    /// plain points. A stacked row hangs the middle of its checkbox there: on the first line, or
    /// between the two lines when the words take exactly two.
    static let checkboxAboveBaseline: CGFloat = 5

    /// The due column shows Done for a completed item, otherwise the stored due label when one exists.
    static func dueText(isDone: Bool, due: String?) -> String? {
        if isDone { return doneLabel }
        let trimmed = due?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return trimmed.isEmpty ? nil : trimmed
    }

    /// The owner of a stacked row, or nil when there is none, so no empty chip takes a line.
    static func stackedOwner(_ owner: String?) -> String? {
        let trimmed = owner?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return trimmed.isEmpty ? nil : trimmed
    }

    /// The date of a stacked row. A finished row shows no Done word, its tick and strike say it.
    static func stackedDue(isDone: Bool, due: String?) -> String? {
        isDone ? nil : dueText(isDone: false, due: due)
    }

    /// What VoiceOver reads for the text of a stacked row, which has no Done column to read.
    static func stackedTextLabel(text: String, isDone: Bool) -> String {
        isDone ? "\(text), \(doneLabel)" : text
    }

    /// The ink of a date in its chip. A finished task keeps its chips grey, so only its tick is green.
    static func dueInk(isDone: Bool) -> Color {
        isDone ? TranscriberTheme.textTertiary : TranscriberTheme.textSecondary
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

/// Every length here is scaled once. `NotesEditorMetrics` and `MeetingPageMetrics` hold plain
/// points as `static let`, so they go through `rem(_:)`. A `TranscriberTheme` token is a
/// `static var` that is scaled already, and a size for `font(size:)` stays plain.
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
    /// The read-only row's layout. The editable block keeps its chips in one line.
    var layout: TranscriberActionItemLayout = .columns
    /// False for a list whose tasks carry no owner or date at all, so no empty column stands
    /// beside the words. A mixed list keeps its columns so its rows stay aligned.
    var keepsEmptyColumns = true

    init(text: String, isDone: Bool = false, owner: String? = nil, due: String? = nil,
         highlightTerms: [String] = [], onToggle: (() -> Void)? = nil,
         showsEditableChips: Bool = false, timestampLabel: String? = nil,
         onOwner: (() -> Void)? = nil, onDue: (() -> Void)? = nil, onTimestamp: (() -> Void)? = nil,
         layout: TranscriberActionItemLayout = .columns, keepsEmptyColumns: Bool = true) {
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
        self.layout = layout
        self.keepsEmptyColumns = keepsEmptyColumns
    }

    private var isStacked: Bool { layout == .stacked && !showsEditableChips }

    var body: some View {
        HStack(alignment: isStacked ? .firstTextBaseline : .center, spacing: TranscriberTheme.spacing8) {
            // Only the stacked row aligns on a baseline. The tap frame is taller than a text line,
            // so aligning tops would put the tick below the first line.
            // A stacked row takes only the box into its height, or the tap frame would push the
            // first line down. The click keeps the whole frame.
            checkbox
                .padding(.vertical, isStacked
                    ? -(rem(MeetingPageMetrics.checkboxTapSize) - rem(NotesEditorMetrics.taskCheckboxSize)) / 2 : 0)
                .alignmentGuide(.firstTextBaseline) {
                    $0[VerticalAlignment.center] + rem(TranscriberActionItemRowLogic.checkboxAboveBaseline)
                }
            if showsEditableChips {
                editableBody
            } else if isStacked {
                stackedBody
            } else {
                itemText
                    .frame(maxWidth: .infinity, alignment: .leading)
                TranscriberTaskChips(owner: owner,
                                     due: TranscriberActionItemRowLogic.stackedDue(isDone: isDone, due: due),
                                     isDone: isDone, reservesTime: false,
                                     keepsEmptyColumns: keepsEmptyColumns)
                    .allowsHitTesting(false)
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

    private var stackedBody: some View {
        let name = TranscriberActionItemRowLogic.stackedOwner(owner)
        let date = TranscriberActionItemRowLogic.stackedDue(isDone: isDone, due: due)
        return VStack(alignment: .leading, spacing: TranscriberTheme.spacing4) {
            // Exactly two lines of words centre the tick between them, as in the sample preview.
            // The guide stands on the framed text, a direct child of this stack, so the stack
            // hands the halfway baseline to the row. A guide inside the frame is absorbed by it
            // and the tick stays on the first line.
            itemText
                .frame(maxWidth: .infinity, alignment: .leading)
                .alignmentGuide(.firstTextBaseline) {
                    TranscriberSampleNotesPreview.rowBaseline(first: $0[.firstTextBaseline],
                                                              last: $0[.lastTextBaseline], height: $0.height)
                }
            if name != nil || date != nil {
                TranscriberTaskChips(owner: name, due: date, isDone: isDone, reservesTime: false,
                                     keepsEmptyColumns: false)
                    .allowsHitTesting(false)
            }
        }
    }

    @ViewBuilder
    private var editableBody: some View {
        itemText
            .frame(maxWidth: .infinity, alignment: .leading)
        Spacer(minLength: TranscriberTheme.spacing8)
        TranscriberTaskChips(owner: owner, due: due, timestamp: timestampLabel, isDone: isDone,
                             onOwner: onOwner, onDue: onDue, onTimestamp: onTimestamp)
    }

    /// The tick of the notes editor, so a finished task wears one face on both surfaces. It stands on
    /// the row's left edge with the words one task column in, while the click keeps a larger frame
    /// that hangs over both sides of the box.
    private var checkbox: some View {
        Group {
            if let onToggle {
                Button(action: onToggle) {
                    NotesTickFace(isOn: isDone)
                        .frame(minWidth: rem(MeetingPageMetrics.checkboxTapSize),
                               minHeight: rem(MeetingPageMetrics.checkboxTapSize))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.transcriber(.quiet))
                .help(isDone ? "Mark as not done" : "Mark as done")
                .accessibilityLabel(isDone ? "Mark as not done" : "Mark as done")
            } else {
                NotesTickFace(isOn: isDone)
                    .frame(height: rem(MeetingPageMetrics.checkboxTapSize))
            }
        }
        .frame(width: rem(NotesEditorMetrics.taskCheckboxSize))
        // The row's own gap completes the column.
        .frame(width: NotesListSign.column - TranscriberTheme.spacing8, alignment: .leading)
    }

    private var itemText: some View {
        let highlighted = TranscriberSearchHighlightLogic.highlighted(AttributedString(text), terms: highlightTerms)
        return Text(highlighted)
            .font(TranscriberTheme.font(size: showsEditableChips ? NotesEditorMetrics.taskTextSize : MeetingPageMetrics.actionTextSize))
            .foregroundStyle(isDone ? TranscriberTheme.textSecondary : TranscriberTheme.textPrimary)
            .strikethrough(isDone, color: TranscriberTheme.textSecondary)
            .lineLimit(nil)
            .fixedSize(horizontal: false, vertical: true)
            // A finished row says Done for VoiceOver, since no column word stands beside its tick.
            .accessibilityLabel(TranscriberActionItemRowLogic.stackedTextLabel(text: text, isDone: isDone))
    }

}

// MARK: - 3. TASK CHIPS

/// The owner, date and time of one task, in fixed columns so they line up down a list. A field
/// without a value has no plate at rest, and a task without a time keeps the time column. In a
/// column too narrow for all of them the chips give way as `chipWidths` says.
struct TranscriberTaskChips: View {
    var owner: String? = nil
    var due: String? = nil
    var timestamp: String? = nil
    var isDone = false
    var onOwner: (() -> Void)? = nil
    var onDue: (() -> Void)? = nil
    var onTimestamp: (() -> Void)? = nil
    /// False for a list whose tasks never have a time, so no empty column stands at its end.
    var reservesTime = true
    /// False lets a read-only row draw only the values it has instead of keeping every column.
    var keepsEmptyColumns = true
    /// True lets the owner chip grow past its column to name the whole owner, so a long name
    /// moves the chips to their own line instead of cutting the name.
    var ownerTakesFullName = false
    /// True drops the owner chip's least width, for a row that keeps no date column beside it.
    var ownerHugsName = false
    /// False for a meeting with no recording to play: a time draws no play glyph and says Seek,
    /// and still leads to its place in the transcript.
    var playsTimes = true

    private var name: String { owner?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "" }

    var body: some View {
        TaskChipsLine(gap: rem(NotesEditorMetrics.taskRowGap), tightGap: TranscriberTheme.spacing4,
                      ownerColumn: rem(NotesEditorMetrics.taskOwnerChipWidth),
                      dueColumn: rem(NotesEditorMetrics.taskDueChipWidth),
                      ownerTakesFullName: ownerTakesFullName, ownerHugsName: ownerHugsName) {
            if keepsEmptyColumns || !name.isEmpty {
                ownerChip.layoutValue(key: TaskChipSlotKey.self, value: .owner)
            }
            if keepsEmptyColumns || due != nil {
                dueChip.layoutValue(key: TaskChipSlotKey.self, value: .due)
            }
            if reservesTime || timestamp != nil {
                // Times end on the edge of the column, short ones too.
                ZStack(alignment: .trailing) {
                    TranscriberTimeLink(time: TranscriberActionItemRowLogic.widestTime, isChip: true, action: {})
                        .disabled(true)
                        .hidden()
                        .accessibilityHidden(true)
                    if let timestamp {
                        TranscriberTimeLink(time: timestamp, verb: playsTimes ? .play : .seek, showsGlyph: playsTimes,
                                            isChip: true, action: onTimestamp)
                    }
                }
                .layoutValue(key: TaskChipSlotKey.self, value: .time)
            }
        }
        // Words beside the chips wrap before the chips give anything up.
        .layoutPriority(1)
    }

    @ViewBuilder
    private var ownerChip: some View {
        let content = HStack(spacing: TranscriberTheme.spacing4) {
            if !name.isEmpty {
                TranscriberAvatar(name: name, size: NotesEditorMetrics.ownerAvatarSize,
                             fontSize: NotesEditorMetrics.ownerAvatarFontSize)
                Text(name)
                    .font(TranscriberTheme.font(size: NotesEditorMetrics.ownerNameSize, weight: .medium))
                    .foregroundStyle(isDone ? TranscriberTheme.textSecondary : TranscriberTheme.textPrimary)
                    .lineLimit(1)
                    .truncationMode(.tail)
                // The caret promises a choice, so a chip that opens nothing has none.
                if onOwner != nil {
                    TranscriberIcon(.caretDown, size: rem(NotesEditorMetrics.dueChipGlyphSize))
                        .foregroundStyle(TranscriberTheme.textTertiary)
                }
            } else if onOwner != nil {
                Text("Owner")
                    .font(TranscriberTheme.font(size: NotesEditorMetrics.ownerNameSize))
                    .foregroundStyle(TranscriberTheme.textTertiary)
            }
        }
        .padding(.leading, rem(NotesEditorMetrics.ownerChipPaddingX))
        .padding(.trailing, rem(NotesEditorMetrics.ownerChipPaddingRight))
        // The line of chips decides the width, so the name can end in dots in a narrow column.
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(height: rem(NotesEditorMetrics.chipHeight))
        .clipped()
        .background(name.isEmpty ? Color.clear : TranscriberTheme.surfacePrimary,
                    in: RoundedRectangle(cornerRadius: rem(NotesEditorMetrics.ownerChipCorner)))
        .contentShape(Rectangle())
        if let onOwner {
            Button(action: onOwner) { content }
                .buttonStyle(.transcriber(.quiet))
                .help("Change owner")
                .accessibilityLabel("Owner, \(name.isEmpty ? "none" : name)")
        } else {
            content
        }
    }

    @ViewBuilder
    private var dueChip: some View {
        let content = HStack(spacing: TranscriberTheme.spacing4) {
            // Without a date and without a choice the chip only keeps its column.
            if due != nil || onDue != nil {
                TranscriberIcon(.calendarBlank, size: rem(NotesEditorMetrics.dueChipGlyphSize))
                    .foregroundStyle(TranscriberTheme.textTertiary)
                Text(due ?? "Due date")
                    .font(TranscriberTheme.font(size: NotesEditorMetrics.dueChipFontSize, weight: .medium))
                    .foregroundStyle(due == nil ? TranscriberTheme.textTertiary
                                               : TranscriberActionItemRowLogic.dueInk(isDone: isDone))
                    .lineLimit(1)
            }
        }
        .padding(.horizontal, rem(NotesEditorMetrics.ownerChipPaddingX))
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(height: rem(NotesEditorMetrics.chipHeight))
        .background(due == nil ? Color.clear : TranscriberTheme.surfacePrimary,
                    in: RoundedRectangle(cornerRadius: rem(NotesEditorMetrics.dueChipCorner)))
        .contentShape(Rectangle())
        if let onDue {
            Button(action: onDue) { content }
                .buttonStyle(.transcriber(.quiet))
                .help("Change due date")
                .accessibilityLabel("Due date, \(due ?? "none")")
        } else {
            content
        }
    }
}

// MARK: - 4. LINE OF CHIPS

private enum TaskChipSlot {
    case owner
    case due
    case time
}

private struct TaskChipSlotKey: LayoutValueKey {
    static let defaultValue: TaskChipSlot? = nil
}

/// The chips of one task on one line that is never wider than the room it is offered. Every length
/// comes in scaled.
private struct TaskChipsLine: Layout {
    let gap: CGFloat
    let tightGap: CGFloat
    let ownerColumn: CGFloat
    let dueColumn: CGFloat
    let ownerTakesFullName: Bool
    let ownerHugsName: Bool

    private func plan(room: CGFloat, subviews: Subviews) -> (widths: [CGFloat], gap: CGFloat) {
        let slots = subviews.map { $0[TaskChipSlotKey.self] }
        let natural = subviews.map { $0.sizeThatFits(.unspecified).width }
        var owner: CGFloat?
        var due: CGFloat?
        var dueMinimum: CGFloat = 0
        var time: CGFloat?
        for (slot, width) in zip(slots, natural) {
            switch slot {
            case .owner?:
                let least = ownerHugsName ? width : max(width, ownerColumn)
                owner = ownerTakesFullName ? least : min(least, ownerColumn)
            case .due?:
                due = dueColumn
                dueMinimum = min(width, dueColumn)
            case .time?:
                time = width
            case nil:
                break
            }
        }
        let fit = TranscriberActionItemRowLogic.chipWidths(room: room, owner: owner, due: due, dueMinimum: dueMinimum,
                                                           time: time, gap: gap, tightGap: tightGap)
        let widths = zip(slots, natural).map { slot, width -> CGFloat in
            switch slot {
            case .owner?: return fit.owner
            case .due?: return fit.due
            case .time?, nil: return width
            }
        }
        return (widths, fit.gap)
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let line = plan(room: proposal.width ?? .infinity, subviews: subviews)
        let width = line.widths.reduce(0, +) + line.gap * CGFloat(max(line.widths.count - 1, 0))
        let height = subviews.map { $0.sizeThatFits(.unspecified).height }.max() ?? 0
        return CGSize(width: width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let line = plan(room: bounds.width, subviews: subviews)
        var x = bounds.minX
        for (subview, width) in zip(subviews, line.widths) {
            subview.place(at: CGPoint(x: x, y: bounds.midY), anchor: .leading,
                          proposal: ProposedViewSize(width: width, height: bounds.height))
            x += width + line.gap
        }
    }

    /// A row that aligns its parts on the words' baseline takes the baseline of the first chip with
    /// text, as a stack would.
    func explicitAlignment(of guide: VerticalAlignment, in bounds: CGRect, proposal: ProposedViewSize,
                           subviews: Subviews, cache: inout ()) -> CGFloat? {
        guard guide == .firstTextBaseline || guide == .lastTextBaseline else { return nil }
        for subview in subviews {
            let size = subview.dimensions(in: .unspecified)
            if let baseline = size[explicit: guide] { return (bounds.height - size.height) / 2 + baseline }
        }
        return nil
    }
}
