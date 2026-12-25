// ───────────────────────────────────────────────────────────────
// MODULE: Settings Row Layout
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import SwiftUI

// MARK: - 2. SETTINGS LAYOUT
/// Shared Settings layout. Roles and sizes follow the shared typography roles.
enum SettingsLayout {
    /// Bounded column for menus, text fields and compound controls. Switches use their intrinsic width.
    static var controlWidth: CGFloat { rem(275) }
    /// Height of a row's first line. Labels and controls are centred in it, so controls
    /// line up with the label rather than with the label and its description.
    static var firstLineHeight: CGFloat { TranscriberTheme.controlHeight }
    static var columnSpacing: CGFloat { TranscriberTheme.spacing20 }
    /// Content narrower than this stacks bounded controls beneath their labels.
    /// Scales with zoom, so the breakpoint compares in unzoomed points like a CSS media query.
    static var stackedContentWidth: CGFloat { rem(540) }

    /// Whether a page whose form is `contentWidth` wide stacks its bounded controls. On the
    /// Settings page the form sits beside the 190 point section list, so this is the form
    /// column's width, not the window's.
    static func stacksControls(contentWidth: CGFloat) -> Bool {
        contentWidth < stackedContentWidth
    }
}

// MARK: - 3. SETTINGS ENVIRONMENT
private struct SettingsStacksControlsKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    /// Set once by the Settings page from its content width; rows do not measure themselves.
    var settingsStacksControls: Bool {
        get { self[SettingsStacksControlsKey.self] }
        set { self[SettingsStacksControlsKey.self] = newValue }
    }

    /// How the settings pieces below draw a group. Cards stay the default for every other page.
    var settingsGroupStyle: SettingsGroupStyle {
        get { self[SettingsGroupStyleKey.self] }
        set { self[SettingsGroupStyleKey.self] = newValue }
    }
}

// MARK: - 4. SETTINGS GROUP STYLE
/// Three looks for a group of settings. Cards suit pages that hold a few settings. The Raycast
/// form on the Models and Shortcuts pages draws a small gray heading over one-line rows with a
/// hairline between them. The form in cards on the Settings page puts each group's rows in one
/// raised card.
enum SettingsGroupStyle {
    case card
    case form
    case formCard

    /// The form styles share the heading, row height, note size and switch size.
    var isForm: Bool { self != .card }
}

private struct SettingsGroupStyleKey: EnvironmentKey {
    static let defaultValue = SettingsGroupStyle.card
}

// MARK: - 5. SETTINGS FORM METRICS
/// The numbers of the settings form: a form inset at the page grid's gutter, 46 point rows (60
/// with a description, hairline included) and a heading 18 points below the row above it. Labels
/// are 14 points, headings 12 semibold and descriptions 12.
enum SettingsFormMetrics {
    static let formHorizontalInset: CGFloat = TranscriberPageGrid.gutter
    static let formTopInset: CGFloat = 6
    static let rowHeight: CGFloat = 46
    /// A row whose label has one line of description, hairline included.
    static let describedRowHeight: CGFloat = 60
    /// The gap between a label and its description.
    static let descriptionSpacing: CGFloat = 3
    /// A label column taller than this has three text lines or more, so its control stands on the
    /// first line. One or two lines centre it.
    static let tallLabelHeight: CGFloat = 46
    /// The icon beside a card group's heading.
    static let headingIconSide: CGFloat = 12
    /// A label's line. The control of a tall row is centred on it.
    static let labelLineHeight: CGFloat = 17
    static let headingTopSpacing: CGFloat = 18
    /// The gap between a heading and its first row.
    static let headingBottomSpacing: CGFloat = 4
    /// A search result row pads its text this far in from its own edge, so the results list sits
    /// this much further out than the form and a found row's text lines up with the form's.
    static let resultRowInset: CGFloat = 10
    static let resultRowVerticalInset: CGFloat = 8
    static let resultColumnSpacing: CGFloat = 12
    /// The form in cards: the heading's gap above and below, its inset past the card edge and the
    /// rows' inset inside the card.
    static let cardHeadingTopSpacing: CGFloat = 24
    static let cardHeadingBottomSpacing: CGFloat = 8
    static let cardHeadingInset: CGFloat = 4
    static let cardRowInset: CGFloat = 16
    /// What a card keeps above its first row and under its last one, so a control there never
    /// stands against the card's edge. The rows keep their own height.
    static let cardRowsVerticalInset: CGFloat = 3
    /// The loading placeholder's bars: a heading bar and row bars, in unzoomed points.
    static let skeletonHeadingHeight: CGFloat = 10
    static let skeletonBarHeight: CGFloat = 10
    static let skeletonHeadingLineHeight: CGFloat = 15
    /// A search source group's card on the Settings page: its inset around the row plates and
    /// its gap to the next group heading.
    static let resultCardInset: CGFloat = 6
    static let resultCardBottomSpacing: CGFloat = 8
    /// The space above and below content in a card that is not a row, and the tighter one for a
    /// notice or a disclosure that carries its own box or indent.
    static let cardBlockInset: CGFloat = 16
    static let cardBlockCompactInset: CGFloat = 12
    /// The gap above a card whose group shows no heading.
    static let headinglessTopSpacing: CGFloat = 16
    /// The results list's own inset: the form's, less the row's.
    static var resultListInset: CGFloat { formHorizontalInset - resultRowInset }

    /// Vertical padding that centres a first line of `SettingsLayout.firstLineHeight` in a row
    /// whose hairline is the last of its 40 points, as a CSS border-box row draws it.
    static var rowVerticalPadding: CGFloat { (rem(rowHeight) - 1 - SettingsLayout.firstLineHeight) / 2 }
}

// MARK: - 6. SETTINGS DIVIDER
/// The hairline between two settings rows.
struct SettingsDivider: View {
    @Environment(\.settingsGroupStyle) private var style

    var body: some View {
        if style.isForm {
            Rectangle().fill(TranscriberTheme.listHairline).frame(height: 1)
        } else {
            TranscriberDivider()
        }
    }
}

// MARK: - 7. SETTINGS GROUP
/// A heading over a group of settings rows: a card in the default style, a heading over
/// hairline-separated rows ending in a hairline in the form style. `anchor` names the heading
/// so a search result can scroll to it.
struct SettingsGroup<Content: View>: View {
    let title: String
    var icon: NSImage? = nil
    var newFeature: NewFeature? = nil
    var anchor: String? = nil
    /// False in cards whose content names itself. The group keeps its anchor and its name for
    /// VoiceOver.
    var showsHeading = true
    @ViewBuilder let content: Content
    @Environment(\.settingsGroupStyle) private var style

    var body: some View {
        if style == .formCard, !showsHeading {
            anchored(
                TranscriberCard(style: .raised, inset: 0) {
                    VStack(alignment: .leading, spacing: 0) { content }
                        .padding(.horizontal, rem(SettingsFormMetrics.cardRowInset))
                        .padding(.vertical, rem(SettingsFormMetrics.cardRowsVerticalInset))
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.top, rem(SettingsFormMetrics.headinglessTopSpacing))
                .accessibilityElement(children: .contain)
                .accessibilityLabel(title))
        } else if style == .formCard {
            VStack(alignment: .leading, spacing: 0) {
                heading
                    .padding(.leading, rem(SettingsFormMetrics.cardHeadingInset))
                    .padding(.top, rem(SettingsFormMetrics.cardHeadingTopSpacing))
                    .padding(.bottom, rem(SettingsFormMetrics.cardHeadingBottomSpacing))
                TranscriberCard(style: .raised, inset: 0) {
                    VStack(alignment: .leading, spacing: 0) { content }
                        .padding(.horizontal, rem(SettingsFormMetrics.cardRowInset))
                        .padding(.vertical, rem(SettingsFormMetrics.cardRowsVerticalInset))
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        } else if style == .form {
            VStack(alignment: .leading, spacing: 0) {
                heading
                    .padding(.top, rem(SettingsFormMetrics.headingTopSpacing))
                    .padding(.bottom, rem(SettingsFormMetrics.headingBottomSpacing))
                VStack(alignment: .leading, spacing: 0) { content }
                    .frame(maxWidth: .infinity, alignment: .leading)
                SettingsDivider()
            }
        } else {
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
                heading
                TranscriberCard(style: .inset, inset: TranscriberTheme.spacing16) {
                    VStack(alignment: .leading, spacing: 0) { content }
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
    }

    @ViewBuilder
    private func anchored(_ group: some View) -> some View {
        if let anchor {
            group.id(anchor)
        } else {
            group
        }
    }

    @ViewBuilder
    private var heading: some View {
        if let anchor {
            SettingsSectionHeading(title: title, icon: icon, newFeature: newFeature).id(anchor)
        } else {
            SettingsSectionHeading(title: title, icon: icon, newFeature: newFeature)
        }
    }
}

// MARK: - 8. SETTINGS SECTION HEADING
/// Section heading above a Settings card or Models group.
struct SettingsSectionHeading: View {
    let title: String
    var icon: NSImage? = nil
    var newFeature: NewFeature? = nil
    @Environment(\.settingsGroupStyle) private var style

    var body: some View {
        if style.isForm {
            // The form heading: sentence case and gray, at the 12 point semibold of every
            // Settings group heading.
            HStack(spacing: TranscriberTheme.spacing6) {
                Text(title)
                    .font(TranscriberTheme.captionSemibold())
                if let newFeature { NewFeatureBadge(feature: newFeature) }
            }
            .foregroundStyle(TranscriberTheme.textSecondary)
            .accessibilityAddTraits(.isHeader)
        } else {
            cardHeading
        }
    }

    private var cardHeading: some View {
        HStack(spacing: TranscriberTheme.spacing6) {
            if let icon {
                Image(nsImage: icon)
                    .renderingMode(.template)
                    .resizable()
                    .scaledToFit()
                    .frame(width: rem(SettingsFormMetrics.headingIconSide),
                           height: rem(SettingsFormMetrics.headingIconSide))
            }
            // The settings group heading of every style: 12 semibold in textSecondary, sentence
            // case, as the form style draws it.
            Text(title)
                .font(TranscriberTheme.captionSemibold())
            if let newFeature { NewFeatureBadge(feature: newFeature) }
        }
        .foregroundStyle(TranscriberTheme.textSecondary)
        .padding(.leading, TranscriberTheme.spacing2)
        .accessibilityAddTraits(.isHeader)
    }
}

// MARK: - 9. SETTINGS NOTE
/// Helper or status text. Wraps instead of truncating.
struct SettingsNote: View {
    enum Tone {
        case helper
        case warning
        case error
    }

    let text: String
    var tone: Tone = .helper

    init(_ text: String, tone: Tone = .helper) {
        self.text = text
        self.tone = tone
    }

    var body: some View {
        Text(text)
            .font(font)
            .foregroundStyle(color)
            .frame(maxWidth: .infinity, alignment: .leading)
            .fixedSize(horizontal: false, vertical: true)
    }

    /// Helper text is 12 points in every style. Warnings and errors add the medium weight.
    private var font: Font {
        tone == .helper ? TranscriberTheme.caption() : TranscriberTheme.captionMedium()
    }

    private var color: Color {
        switch tone {
        case .helper: TranscriberTheme.textSecondary
        case .warning: TranscriberTheme.warningText
        case .error: TranscriberTheme.destructiveText
        }
    }
}

// MARK: - 10. SETTINGS ROW
/// Label on the leading edge, control on the trailing edge, centred on label and description
/// together. From three text lines on, the first control stands on the first line and anything
/// under it follows down.
/// Pass `controlWidth: nil` for switches and other compact controls; they keep their intrinsic
/// width and never stack. Bounded controls move beneath the label in narrow windows.
struct SettingsRow<Control: View>: View {
    let label: String
    var description: String? = nil
    /// A description that waits for the person reads as a warning.
    var descriptionTone: SettingsNote.Tone = .helper
    /// The availability slots from a setting definition, drawn in the label column so a
    /// blocked setting keeps its reason and recovery action beside the label.
    var availability: TranscriberSettingAvailability? = nil
    var controlWidth: CGFloat? = SettingsLayout.controlWidth
    var newFeature: NewFeature? = nil
    @ViewBuilder let control: Control

    @Environment(\.settingsStacksControls) private var stacksControls
    @Environment(\.settingsGroupStyle) private var style

    var body: some View {
        let stacked = stacksControls && controlWidth != nil
        let layout = stacked
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: TranscriberTheme.spacing8))
            : AnyLayout(SettingsRowColumns(spacing: SettingsLayout.columnSpacing,
                                           tallHeight: tallHeight,
                                           firstLineCentre: rem(SettingsFormMetrics.labelLineHeight) / 2,
                                           firstControlHeight: SettingsLayout.firstLineHeight,
                                           rowPadding: verticalPadding))
        // Keep the same children and modifiers across the breakpoint so native
        // editors preserve their first responder, selection and undo history.
        layout {
            labelColumn
                .frame(maxWidth: .infinity, alignment: .leading)
                .layoutPriority(1)
            control
                .fixedSize(horizontal: controlWidth == nil, vertical: false)
                // Stacked, the fixed cap can be wider than the column, so the control caps at
                // the width the column proposes instead.
                .frame(minWidth: stacked ? nil : controlWidth,
                       maxWidth: stacked ? nil : controlWidth,
                       alignment: stacked ? .leading : .trailing)
                .frame(minHeight: SettingsLayout.firstLineHeight)
        }
        .padding(.vertical, verticalPadding)
        .frame(minHeight: style.isForm && isDescribed ? rem(SettingsFormMetrics.describedRowHeight) - 1 : nil)
    }

    /// A recovery button in the label column is a control high, not a line of text high, so it
    /// raises the height at which the column counts as three lines.
    private var tallHeight: CGFloat {
        let button = availability?.recovery == nil
            ? 0 : TranscriberTheme.controlHeight - TranscriberTheme.compactControlHeight
        return rem(SettingsFormMetrics.tallLabelHeight) + button
    }

    private var isDescribed: Bool { !(description ?? "").isEmpty || availability != nil }

    private var verticalPadding: CGFloat {
        guard style.isForm else { return TranscriberTheme.spacing4 }
        return isDescribed ? TranscriberTheme.spacing12 : SettingsFormMetrics.rowVerticalPadding
    }

    private var labelColumn: some View {
        VStack(alignment: .leading, spacing: style.isForm ? rem(SettingsFormMetrics.descriptionSpacing) : 0) {
            if !label.isEmpty {
                HStack(spacing: TranscriberTheme.spacing6) {
                    Text(label)
                        .font(TranscriberTheme.body())
                        .foregroundStyle(TranscriberTheme.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                    if let newFeature { NewFeatureBadge(feature: newFeature) }
                }
                .frame(minHeight: style.isForm && isDescribed ? nil : SettingsLayout.firstLineHeight, alignment: .leading)
            }
            if let description, !description.isEmpty {
                SettingsNote(description, tone: descriptionTone)
            }
            if let availability {
                TranscriberSettingControl.AvailabilitySlots(availability: availability)
            }
        }
    }
}

/// Where the control of a wide row stands against its label column.
enum SettingsRowPlacement {
    /// The control's top, measured from the label column's top. A short column centres the whole
    /// control on itself. A tall one puts the middle of the first control on the first line, so a
    /// status and its button under a menu hang below it instead of pulling the menu above the label.
    static func controlTop(labelHeight: CGFloat, controlHeight: CGFloat, tallHeight: CGFloat,
                           firstLineCentre: CGFloat, firstControlHeight: CGFloat) -> CGFloat {
        guard labelHeight > tallHeight else { return (labelHeight - controlHeight) / 2 }
        return firstLineCentre - min(controlHeight, firstControlHeight) / 2
    }

    /// The height a row adds above its label column for a control that rises above it. Under a
    /// tall column the control first uses the row's own padding, so the words keep the same room
    /// above and below. Beside a short column the row grows by the whole rise, or a control taller
    /// than the words would end nearer to one edge of the row than to the other.
    static func rise(controlTop: CGFloat, labelHeight: CGFloat, tallHeight: CGFloat,
                     rowPadding: CGFloat) -> CGFloat {
        let overhang = max(0, -controlTop)
        return labelHeight > tallHeight ? max(0, overhang - rowPadding) : overhang
    }
}

/// The label and control of a wide row. The control takes its own width first and the label the
/// rest, as before.
private struct SettingsRowColumns: Layout {
    let spacing: CGFloat
    let tallHeight: CGFloat
    let firstLineCentre: CGFloat
    let firstControlHeight: CGFloat
    /// The padding the row puts above and below this layout.
    let rowPadding: CGFloat

    private func measure(_ proposal: ProposedViewSize, _ subviews: Subviews) -> (label: CGSize, control: CGSize) {
        let control = subviews[1].sizeThatFits(ProposedViewSize(width: proposal.width, height: nil))
        let room = proposal.width.map { max(0, $0 - control.width - spacing) }
        return (subviews[0].sizeThatFits(ProposedViewSize(width: room, height: nil)), control)
    }

    private func controlTop(label: CGSize, control: CGSize) -> CGFloat {
        SettingsRowPlacement.controlTop(labelHeight: label.height, controlHeight: control.height,
                                        tallHeight: tallHeight, firstLineCentre: firstLineCentre,
                                        firstControlHeight: firstControlHeight)
    }

    private func rise(label: CGSize, controlTop: CGFloat) -> CGFloat {
        SettingsRowPlacement.rise(controlTop: controlTop, labelHeight: label.height,
                                  tallHeight: tallHeight, rowPadding: rowPadding)
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard subviews.count == 2 else { return .zero }
        let size = measure(proposal, subviews)
        let top = controlTop(label: size.label, control: size.control)
        let height = max(size.label.height, top + size.control.height) + rise(label: size.label, controlTop: top)
        return CGSize(width: proposal.width ?? size.label.width + spacing + size.control.width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard subviews.count == 2 else { return }
        let size = measure(ProposedViewSize(width: bounds.width, height: nil), subviews)
        let top = controlTop(label: size.label, control: size.control)
        let origin = bounds.minY + rise(label: size.label, controlTop: top)
        subviews[0].place(at: CGPoint(x: bounds.minX, y: origin), anchor: .topLeading,
                          proposal: ProposedViewSize(width: max(0, bounds.width - size.control.width - spacing),
                                                     height: size.label.height))
        subviews[1].place(at: CGPoint(x: bounds.maxX, y: origin + top), anchor: .topTrailing,
                          proposal: ProposedViewSize(width: size.control.width, height: size.control.height))
    }
}

// MARK: - 11. SETTINGS CARD BLOCK
/// Content in a settings card that is not a row: a notice, a picker, a grid or a list. A row
/// pads itself, so without this such content would sit on the card's edge. The card already
/// insets it at the sides. Pages without cards add nothing.
struct SettingsCardBlock<Content: View>: View {
    /// The space above and below in unzoomed points.
    var inset: CGFloat = SettingsFormMetrics.cardBlockInset
    @ViewBuilder let content: Content
    @Environment(\.settingsGroupStyle) private var style

    var body: some View {
        VStack(alignment: .leading, spacing: 0) { content }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, style == .formCard ? rem(inset) : 0)
    }
}

// MARK: - 12. SETTINGS FORM SKELETON
/// The form's loading placeholder: a heading bar over a card of rows for each of the first two
/// groups, on the same insets and row height as the form in cards, so the rows land without a
/// jump when loading ends. Each row ends in a short bar where its control will stand, at a
/// switch's or a menu's width. In a narrow form a menu row stacks its two bars as the loaded row
/// stacks its menu under its words. VoiceOver hears one Loading settings label, never the bars,
/// and with Reduce Motion the bars hold still.
struct SettingsFormSkeleton: View {
    /// The control a row's trailing bar stands for, in unzoomed points.
    enum Trailing {
        case toggle, menu

        /// The size of the control that lands there: the form switch, or a form menu.
        var width: CGFloat { self == .toggle ? 36 : 275 }
        var height: CGFloat { self == .toggle ? 20 : 28 }
    }

    /// The heading bar width and each row's label bar width and control, in unzoomed points,
    /// mixed the way the first real cards are.
    static let groups: [(heading: CGFloat, rows: [(label: CGFloat, control: Trailing)])] = [
        (156, [(326, .toggle), (400, .toggle)]),
        (188, [(312, .menu), (416, .menu), (252, .toggle), (386, .menu), (356, .toggle), (236, .toggle)]),
    ]

    @Environment(\.settingsStacksControls) private var stacksControls

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(Self.groups.enumerated()), id: \.offset) { _, group in
                bar(width: group.heading, height: SettingsFormMetrics.skeletonHeadingHeight)
                    // The bar stands in the height of the heading's line, so the card does not move.
                    .frame(height: rem(SettingsFormMetrics.skeletonHeadingLineHeight))
                    .padding(.leading, rem(SettingsFormMetrics.cardHeadingInset))
                    .padding(.top, rem(SettingsFormMetrics.cardHeadingTopSpacing))
                    .padding(.bottom, rem(SettingsFormMetrics.cardHeadingBottomSpacing))
                TranscriberCard(style: .raised, inset: 0) {
                    VStack(alignment: .leading, spacing: 0) {
                        ForEach(Array(group.rows.enumerated()), id: \.offset) { _, row in
                            skeletonRow(label: row.label, control: row.control)
                        }
                    }
                    .padding(.horizontal, rem(SettingsFormMetrics.cardRowInset))
                    .padding(.vertical, rem(SettingsFormMetrics.cardRowsVerticalInset))
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Loading settings")
    }

    private func skeletonRow(label: CGFloat, control: Trailing) -> some View {
        // A switch keeps its width and never stacks, in the form and here.
        let stacked = stacksControls && control == .menu
        let layout = stacked
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: TranscriberTheme.spacing8))
            : AnyLayout(HStackLayout(spacing: rem(SettingsFormMetrics.cardRowInset)))
        return layout {
            bar(width: label, height: SettingsFormMetrics.skeletonBarHeight)
                // Stacked, the bar stands in the height of the label's line, as the words will.
                .frame(height: stacked ? SettingsLayout.firstLineHeight : nil)
                .layoutPriority(1)
            if !stacked { Spacer(minLength: 0) }
            TranscriberShimmerBlock(cornerRadius: TranscriberTheme.cornerSmall)
                .frame(width: stacked ? nil : rem(control.width), height: rem(control.height))
        }
        .padding(.vertical, stacked ? SettingsFormMetrics.rowVerticalPadding : 0)
        .frame(maxWidth: .infinity, minHeight: rem(SettingsFormMetrics.rowHeight), alignment: .leading)
    }

    private func bar(width: CGFloat, height: CGFloat) -> some View {
        TranscriberShimmerBlock(cornerRadius: TranscriberTheme.cornerSmall)
            .frame(maxWidth: rem(width), minHeight: rem(height), maxHeight: rem(height))
    }
}
