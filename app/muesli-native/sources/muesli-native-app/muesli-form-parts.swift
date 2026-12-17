// ───────────────────────────────────────────────────────────────
// MODULE: Muesli Form Parts
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: MIT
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
            Image(systemName: tone == .info ? "info.circle" : "lightbulb")
                .font(.system(size: MuesliTheme.iconSmall, weight: .medium))
                .foregroundStyle(MuesliTheme.textSecondary)
                .frame(width: MuesliTheme.iconLarge, height: MuesliTheme.iconLarge)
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

// MARK: - 4. INSERT TAG GROUP
/// One labelled set of tags that each insert a token, such as the placeholders of a layout.
/// The tags are not removable and not selectable: a click or Space runs the insert. Each tag
/// is a button, so Tab reaches it and VoiceOver reads it as "Insert {{date}}".
struct MuesliTagGroup: View {
    struct Tag: Identifiable, Equatable {
        let id: String
        let label: String
        /// A leading glyph that says who fills the token, kept small beside the label.
        var symbol: String? = nil
        var help: String? = nil
    }

    let title: String
    let tags: [Tag]
    let onInsert: (Tag) -> Void

    var body: some View {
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
}

/// One insert tag: the token in fixed pitch on the neutral surface with a hairline edge, the
/// same weight as a neutral badge, and a hover plate so it reads as pressable.
struct MuesliInsertTag: View {
    let tag: MuesliTagGroup.Tag
    let onInsert: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: onInsert) {
            HStack(spacing: rem(3)) {
                if let symbol = tag.symbol {
                    Image(systemName: symbol)
                        .font(.system(size: rem(9), weight: .semibold))
                        .foregroundStyle(MuesliTheme.textTertiary)
                        .accessibilityHidden(true)
                }
                Text(tag.label)
                    .font(MuesliTheme.font(size: 11, weight: .medium, design: .monospaced))
                    .foregroundStyle(MuesliTheme.textPrimary)
                    .lineLimit(1)
            }
            .padding(.horizontal, rem(6))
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
        let edge = MuesliFieldStyle.edge(chrome: .boxed, isFocused: isFocused, isInvalid: isInvalid)
        content
            .background(MuesliTheme.backgroundBase)
            .clipShape(RoundedRectangle(cornerRadius: MuesliTheme.cornerMedium))
            .overlay {
                if let edge {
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
