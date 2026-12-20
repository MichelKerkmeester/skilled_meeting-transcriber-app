// ───────────────────────────────────────────────────────────────
// MODULE: Muesli Form Parts
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The parts a guided editing form shares: a section header that names a block and says in one
// line what it does, an inline callout that explains a rule or offers a next step, a group of
// insert tags that put a token at the caret, the title of a popover that holds a picker, and
// the well of a multi-line field.
// The anatomy follows Untitled UI's input label with hint text, its Alert, Tags and Textarea, with
// React Aria's TagGroup for the tag keyboard. Every value is a theme role or a rem step.
// MARK: - 1. IMPORTS
import SwiftUI

// MARK: - 2. SECTION HEADER
/// The header of one block of a form: a title, an optional tag such as "Optional", a short
/// caption beside the title, one line of help under it and an optional trailing control.
/// The title is a heading for VoiceOver, so the rotor walks a long form block by block.
struct MuesliFormSectionHeader<Trailing: View>: View {
    let title: String
    var tag: String? = nil
    var caption: String? = nil
    var help: String? = nil
    let trailing: Trailing

    init(
        _ title: String,
        tag: String? = nil,
        caption: String? = nil,
        help: String? = nil,
        @ViewBuilder trailing: () -> Trailing
    ) {
        self.title = title
        self.tag = tag
        self.caption = caption
        self.help = help
        self.trailing = trailing()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: MuesliTheme.spacing4) {
            HStack(alignment: .firstTextBaseline, spacing: MuesliTheme.spacing8) {
                Text(title)
                    .font(MuesliTheme.headline())
                    .foregroundStyle(MuesliTheme.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                if let tag {
                    MuesliBadge(text: tag, tone: .neutral, neutralInk: MuesliTheme.textSecondary)
                }
                if let caption {
                    Text(caption)
                        .font(MuesliTheme.metadata())
                        .foregroundStyle(MuesliTheme.textTertiary)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
                trailing
            }
            if let help {
                Text(help)
                    .font(MuesliTheme.caption())
                    .foregroundStyle(MuesliTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }
}

extension MuesliFormSectionHeader where Trailing == EmptyView {
    init(_ title: String, tag: String? = nil, caption: String? = nil, help: String? = nil) {
        self.init(title, tag: tag, caption: caption, help: help) { EmptyView() }
    }
}

// MARK: - 3. CALLOUT
/// An inline note inside a form or a detail pane: a glyph, a message whose lead words may be
/// bold, and up to two actions under it. It explains a rule or offers a next step and never
/// blocks the form. The tone only picks the glyph, so an explanation does not read as a
/// warning: a callout carries no state hue, as a card does not.
struct MuesliCallout<Actions: View>: View {
    enum Tone {
        case info
        case suggestion
    }

    let message: Text
    var tone: Tone = .info
    let actions: Actions

    init(_ message: Text, tone: Tone = .info, @ViewBuilder actions: () -> Actions) {
        self.message = message
        self.tone = tone
        self.actions = actions()
    }

    var body: some View {
        HStack(alignment: .top, spacing: MuesliTheme.spacing8) {
            MuesliIcon((tone == .info) ? .info : .lightbulb, size: MuesliTheme.glyphSmall)
                .foregroundStyle(MuesliTheme.textSecondary)
                .frame(width: MuesliTheme.glyphMedium, height: MuesliTheme.glyphMedium)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: MuesliTheme.spacing8) {
                message
                    .font(MuesliTheme.caption())
                    .foregroundStyle(MuesliTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityAddTraits(.isStaticText)
                actions
            }
        }
        .padding(.horizontal, MuesliTheme.spacing12)
        .padding(.vertical, MuesliTheme.spacing8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(MuesliTheme.backgroundRaised, in: RoundedRectangle(cornerRadius: MuesliTheme.cornerMedium))
        .overlay {
            RoundedRectangle(cornerRadius: MuesliTheme.cornerMedium)
                .strokeBorder(MuesliTheme.surfaceBorder, lineWidth: MuesliTheme.hairline)
                .allowsHitTesting(false)
        }
        .accessibilityElement(children: .contain)
    }
}

extension MuesliCallout where Actions == EmptyView {
    init(_ message: Text, tone: Tone = .info) {
        self.init(message, tone: tone) { EmptyView() }
    }
}

extension MuesliCallout where Actions == EmptyView {
    /// A message whose lead words are set in the medium weight, then the rest in the body ink,
    /// such as "Starters are read-only. Duplicate one to change it."
    static func lead(_ lead: String, _ rest: String) -> Text {
        Text(lead).fontWeight(.semibold).foregroundStyle(MuesliTheme.textPrimary) + Text(" " + rest)
    }
}

// MARK: - 4. TAG GROUP
/// The pure rules of a tag group: which tag an arrow key moves focus to, which one takes the
/// focus when the focused tag is removed, and how many tags show before the overflow count.
enum MuesliTagGroupLogic {
    /// The tag index an arrow key moves focus to, clamped at the ends of the list.
    static func steppedIndex(from index: Int, by offset: Int, count: Int) -> Int? {
        guard count > 0, index >= 0, index < count else { return nil }
        return min(max(index + offset, 0), count - 1)
    }

    /// The index that takes the focus after the tag at `index` is removed, or nil when none
    /// remains. The next tag slides into place, or the last one when the removed tag ended the
    /// list.
    static func indexAfterRemoving(_ index: Int, remaining count: Int) -> Int? {
        guard count > 0 else { return nil }
        return min(max(index, 0), count - 1)
    }

    /// The tags that show and how many are left over the limit, such as "Tags" in a table cell.
    static func visible<T>(_ items: [T], limit: Int) -> (shown: [T], overflow: Int) {
        guard limit > 0 else { return ([], items.count) }
        return (Array(items.prefix(limit)), max(items.count - limit, 0))
    }

    /// How many tags a row carries before the chips give way to one count trigger. Three or
    /// more at a narrow or zoomed width keep the column readable as "N tags" and open the full
    /// names in the shared panel instead of clipping each chip.
    static let countTriggerThreshold = 3

    /// Whether a tag cell draws one count trigger instead of chips.
    static func collapsesToCountTrigger(count: Int) -> Bool {
        count >= countTriggerThreshold
    }

    /// The count trigger's label: "3 tags" or "1 tag".
    static func countTriggerLabel(_ count: Int) -> String {
        count == 1 ? "1 tag" : "\(count) tags"
    }
}

/// One labelled set of tags. In the insert style the tags put a token at the caret, such as the
/// placeholders of a layout: they are not removable and not selectable, and a click or Space
/// runs the insert. In the removable style the tags are chips a reader walks with the arrow
/// keys and removes with Delete, followed by an optional trailing add button, as a React Aria
/// TagGroup does. In the count trigger style the group collapses to one "N tags" button that
/// opens the full names in the tags panel instead of clipping chips. Each tag is a button, so
/// Tab reaches it and VoiceOver reads it as "Insert {{date}}" or as its tag name with a remove
/// action.
struct MuesliTagGroup: View {
    enum Style: Equatable {
        case insert, removable
        /// One count trigger, such as "3 tags", that opens the full tag names in the tags panel
        /// instead of clipping chips that would not fit.
        case countTrigger
    }

    struct Tag: Identifiable, Equatable {
        let id: String
        let label: String
        /// A leading glyph that says who fills the token, kept small beside the label.
        var symbol: String? = nil
        var help: String? = nil
    }

    let title: String
    let tags: [Tag]
    var onInsert: (Tag) -> Void = { _ in }
    var style: Style = .insert
    var onRemove: ((Tag) -> Void)? = nil
    var onAdd: (() -> Void)? = nil
    /// The count trigger style's action: opens the full tag names in the tags panel.
    var onOpen: (() -> Void)? = nil
    /// Whether the trailing add button shows, used to hide it until the pointer or selection
    /// reaches the row. The button stays reachable by keyboard either way.
    var showsAdd = true
    /// How many tags show before the overflow count, or nil to show them all.
    var visibleLimit: Int? = nil
    @FocusState private var focusedTagID: String?

    /// The insert group, where each tag runs an insert and the closure is the last argument so a
    /// trailing closure keeps binding to the insert action.
    init(title: String, tags: [Tag], onInsert: @escaping (Tag) -> Void) {
        self.title = title
        self.tags = tags
        self.onInsert = onInsert
    }

    /// The removable group: tags walked with the arrow keys, removed with Delete, and an
    /// optional trailing add button.
    init(
        title: String,
        tags: [Tag],
        style: Style,
        onRemove: ((Tag) -> Void)? = nil,
        onAdd: (() -> Void)? = nil,
        showsAdd: Bool = true,
        visibleLimit: Int? = nil
    ) {
        self.title = title
        self.tags = tags
        self.style = style
        self.onRemove = onRemove
        self.onAdd = onAdd
        self.showsAdd = showsAdd
        self.visibleLimit = visibleLimit
    }

    /// The count trigger style: one "N tags" button that opens the full tag names in the tags
    /// panel instead of drawing chips that would clip.
    init(tags: [Tag], onOpen: @escaping () -> Void) {
        self.title = ""
        self.tags = tags
        self.style = .countTrigger
        self.onOpen = onOpen
    }

    var body: some View {
        switch style {
        case .insert: insertBody
        case .removable: removableBody
        case .countTrigger: countTriggerBody
        }
    }

    /// The count trigger: one "N tags" button with its chevron that opens the full tag names in
    /// the tags panel, so the column reads as a count instead of clipped chips.
    private var countTriggerBody: some View {
        HStack {
            Button {
                onOpen?()
            } label: {
                HStack(spacing: MuesliTheme.spacing4) {
                    Text(MuesliTagGroupLogic.countTriggerLabel(tags.count))
                        .font(MuesliTheme.captionMedium())
                        .foregroundStyle(MuesliTheme.textPrimary)
                        .lineLimit(1)
                    MuesliTheme.menuLabelSymbol("chevron.down", ink: MuesliTheme.textSecondary)
                }
                .padding(.horizontal, MuesliTheme.spacing6)
                .frame(minHeight: rem(22))
                .background(MuesliTheme.surfacePrimary, in: RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall))
                .overlay {
                    RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall)
                        .strokeBorder(MuesliTheme.surfaceBorder, lineWidth: MuesliTheme.hairline)
                        .allowsHitTesting(false)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.muesli(.quiet))
            .help("Show all \(tags.count) tags")
            .accessibilityLabel(MuesliTagGroupLogic.countTriggerLabel(tags.count))
            .accessibilityHint("Opens the full tag names")
            Spacer(minLength: 0)
        }
    }

    private var insertBody: some View {
        HStack(alignment: .center, spacing: MuesliTheme.spacing6) {
            Text(title)
                .font(MuesliTheme.metadata())
                .foregroundStyle(MuesliTheme.textTertiary)
                .lineLimit(1)
                .fixedSize()
                .accessibilityHidden(true)
            ForEach(tags) { tag in
                MuesliInsertTag(tag: tag) { onInsert(tag) }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(title)
    }

    @ViewBuilder
    private var removableBody: some View {
        let visible = MuesliTagGroupLogic.visible(tags, limit: visibleLimit ?? tags.count)
        HStack(alignment: .center, spacing: MuesliTheme.spacing4) {
            ForEach(Array(visible.shown.enumerated()), id: \.element.id) { index, tag in
                MuesliRemovableTag(tag: tag, isFocused: focusedTagID == tag.id)
                    .focusable()
                    .focused($focusedTagID, equals: tag.id)
                    .onKeyPress(.leftArrow) {
                        moveFocus(from: index, by: -1, shown: visible.shown)
                        return .handled
                    }
                    .onKeyPress(.rightArrow) {
                        moveFocus(from: index, by: 1, shown: visible.shown)
                        return .handled
                    }
                    .onKeyPress(.delete) {
                        removeTag(tag, at: index, shown: visible.shown)
                        return .handled
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(tag.label)
                    .accessibilityHint(tag.help ?? "Press Delete to remove this tag")
                    .accessibilityAction(named: "Remove \(tag.label)") {
                        removeTag(tag, at: index, shown: visible.shown)
                    }
            }
            if visible.overflow > 0 {
                Text("+\(visible.overflow)")
                    .font(MuesliTheme.metadata())
                    .foregroundStyle(MuesliTheme.listAsh)
                    .accessibilityHidden(true)
            }
            if let onAdd {
                Button(action: onAdd) {
                    MuesliIcon(.plus, size: MuesliTheme.glyphSmall)
                        .foregroundStyle(MuesliTheme.textSecondary)
                        .frame(width: rem(18), height: rem(18))
                        .background(MuesliTheme.surfacePrimary, in: RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .opacity(showsAdd ? 1 : 0)
                .help("Edit tags")
                .accessibilityLabel("Edit tags")
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(title)
    }

    private func moveFocus(from index: Int, by offset: Int, shown: [Tag]) {
        guard let next = MuesliTagGroupLogic.steppedIndex(from: index, by: offset, count: shown.count) else { return }
        focusedTagID = shown[next].id
    }

    private func removeTag(_ tag: Tag, at index: Int, shown: [Tag]) {
        let remaining = shown.filter { $0.id != tag.id }
        if let next = MuesliTagGroupLogic.indexAfterRemoving(index, remaining: remaining.count) {
            focusedTagID = remaining[next].id
        } else {
            focusedTagID = nil
        }
        onRemove?(tag)
    }
}

/// One removable tag: the neutral chip drawn like a badge, with the accent ring while the
/// keyboard rests on it. It carries no click action of its own, because Delete or its VoiceOver remove
/// action takes it out of the group.
struct MuesliRemovableTag: View {
    let tag: MuesliTagGroup.Tag
    let isFocused: Bool

    var body: some View {
        HStack(spacing: MuesliFormPartsMetrics.tagContentSpacing) {
            if let symbol = tag.symbol {
                MuesliStoredIcon(symbol: symbol, size: MuesliTheme.glyphSmall)
                    .foregroundStyle(MuesliTheme.textTertiary)
                    .accessibilityHidden(true)
            }
            Text(tag.label)
                .font(MuesliTheme.metadata())
                .foregroundStyle(MuesliTheme.textSecondary)
                .lineLimit(1)
        }
        .padding(.horizontal, MuesliTheme.spacing6)
        .frame(minHeight: MuesliTheme.compactControlHeight)
        .background(MuesliTheme.surfacePrimary, in: RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall))
        .overlay {
            RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall)
                .strokeBorder(isFocused ? MuesliTheme.accentText : MuesliTheme.surfaceBorder, lineWidth: MuesliTheme.hairline)
                .allowsHitTesting(false)
        }
    }
}

/// One insert tag: the token in fixed pitch on the neutral surface with a hairline edge, the
/// same weight as a neutral badge, and a hover plate so it reads as pressable.
struct MuesliInsertTag: View {
    let tag: MuesliTagGroup.Tag
    let onInsert: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: onInsert) {
            HStack(spacing: MuesliFormPartsMetrics.tagContentSpacing) {
                if let symbol = tag.symbol {
                    MuesliStoredIcon(symbol: symbol, size: MuesliTheme.glyphSmall)
                        .foregroundStyle(MuesliTheme.textTertiary)
                        .accessibilityHidden(true)
                }
                Text(tag.label)
                    .font(MuesliTheme.font(size: MuesliFormPartsMetrics.insertTagFontSize, weight: .medium, design: .monospaced))
                    .foregroundStyle(MuesliTheme.textPrimary)
                    .lineLimit(1)
            }
            .padding(.horizontal, MuesliTheme.spacing6)
            .frame(minHeight: MuesliTheme.compactControlHeight)
            .background(isHovered ? MuesliTheme.backgroundHover : MuesliTheme.surfacePrimary,
                        in: RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall))
            .overlay {
                RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall)
                    .strokeBorder(MuesliTheme.surfaceBorder, lineWidth: MuesliTheme.hairline)
                    .allowsHitTesting(false)
            }
            .contentShape(RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall))
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .help(tag.help ?? "Insert \(tag.label) at the cursor")
        .accessibilityLabel("Insert \(tag.label)")
        .accessibilityHint(tag.help ?? "")
    }
}

// MARK: - 5. POPOVER TITLE
/// The title part of a popover that holds a picker, so VoiceOver says what opened and the
/// popover reads as a small titled dialog rather than a loose grid.
struct MuesliPopoverTitle: View {
    let title: String
    var detail: String? = nil

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: MuesliTheme.spacing8) {
            Text(title)
                .font(MuesliTheme.captionMedium())
                .foregroundStyle(MuesliTheme.textPrimary)
                .accessibilityAddTraits(.isHeader)
            if let detail {
                Text(detail)
                    .font(MuesliTheme.caption())
                    .foregroundStyle(MuesliTheme.textTertiary)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
        }
    }
}

// MARK: - 6. TEXT AREA
/// The well of a multi-line field and of read-only text shown in its place: the base surface
/// with the field radius and the edge of `MuesliFieldStyle`, so an editor, its preview and the
/// read-only copy of a starter read as the same kind of box as a one-line field. The edge
/// follows the field's states: the resting edge, the focus ring and the invalid edge.
struct MuesliTextAreaChrome: ViewModifier {
    var isFocused = false
    var isInvalid = false

    func body(content: Content) -> some View {
        content
            .background(MuesliTheme.backgroundBase)
            .clipShape(RoundedRectangle(cornerRadius: MuesliTheme.cornerMedium))
            .overlay {
                // Every edge the field style draws at once, so a focused invalid well keeps its
                // destructive edge together with the focus ring, as the single-line editor does.
                ForEach(Array(MuesliFieldStyle.edges(chrome: .boxed, isFocused: isFocused, isInvalid: isInvalid).enumerated()), id: \.offset) { _, edge in
                    RoundedRectangle(cornerRadius: MuesliTheme.cornerMedium)
                        .strokeBorder(edge.color, lineWidth: edge.width)
                        .allowsHitTesting(false)
                }
            }
    }
}

extension View {
    /// Draws the text-area well around a multi-line editor or a block of read-only text.
    func muesliTextArea(isFocused: Bool = false, isInvalid: Bool = false) -> some View {
        modifier(MuesliTextAreaChrome(isFocused: isFocused, isInvalid: isInvalid))
    }
}

// MARK: - MUESLI FORM PARTS METRICS
/// Local metrics for the guided editing form parts. The theme applies the window zoom when it
/// reads a length.
private enum MuesliFormPartsMetrics {
    static let insertTagFontSize: CGFloat = 11

    static var tagContentSpacing: CGFloat { rem(3) }
}
