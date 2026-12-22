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
    static var firstLineHeight: CGFloat { rem(28) }
    static var columnSpacing: CGFloat { rem(20) }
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
/// Cards on pages that hold a few settings; the Raycast form on the Settings and Models pages,
/// where a group is a small gray heading over one-line rows with a hairline between them.
enum SettingsGroupStyle {
    case card
    case form
}

private struct SettingsGroupStyleKey: EnvironmentKey {
    static let defaultValue = SettingsGroupStyle.card
}

// MARK: - 5. SETTINGS FORM METRICS
/// The numbers of the Raycast settings form: a form inset 22 points, 46 point rows (hairline
/// included) and a heading 18 points below the row above it. The rows sit a little looser than
/// the mockup's 40, and labels and headings keep the repo type rule (14 point labels, 11 point
/// semibold headings) over the mockup's 13 and 10.5.
enum SettingsFormMetrics {
    static let formHorizontalInset: CGFloat = 22
    static let formTopInset: CGFloat = 6
    static let rowHeight: CGFloat = 46
    static let headingTopSpacing: CGFloat = 18
    /// The gap between a heading and its first row.
    static let headingBottomSpacing: CGFloat = 4
    /// A search result row pads its text this far in from its own edge, so the results list sits
    /// this much further out than the form and a found row's text lines up with the form's.
    static let resultRowInset: CGFloat = 10
    static let resultRowVerticalInset: CGFloat = 8
    static let resultColumnSpacing: CGFloat = 12
    static let resultLineSpacing: CGFloat = 2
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
        if style == .form {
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
    @ViewBuilder let content: Content
    @Environment(\.settingsGroupStyle) private var style

    var body: some View {
        if style == .form {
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
        if style == .form {
            // The form heading: sentence case and gray, at the 11 point semibold of every
            // Settings group heading.
            HStack(spacing: TranscriberTheme.spacing6) {
                Text(title)
                    .font(TranscriberTheme.sectionHeading())
                if let newFeature { NewFeatureBadge(feature: newFeature) }
            }
            .foregroundStyle(TranscriberTheme.textTertiary)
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
                    .frame(width: rem(12), height: rem(12))
            }
            Text(title)
                .font(TranscriberTheme.sectionHeading())
                .textCase(.uppercase)
                .tracking(rem(0.6))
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
    @Environment(\.settingsGroupStyle) private var style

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

    /// The form's helper subtitle is 11 points, a step under the card's caption. Warnings and
    /// errors keep the 12 point medium caption in both styles, so they never shrink to fit.
    private var font: Font {
        guard tone == .helper else { return TranscriberTheme.captionMedium() }
        return TranscriberTheme.font(size: style == .form ? 11 : 12)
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
/// Label on the leading edge, control on the trailing edge, both centred on the first line.
/// Pass `controlWidth: nil` for switches and other compact controls; they keep their intrinsic
/// width and never stack. Bounded controls move beneath the label in narrow windows.
struct SettingsRow<Control: View>: View {
    let label: String
    var description: String? = nil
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
            : AnyLayout(HStackLayout(alignment: .top, spacing: SettingsLayout.columnSpacing))
        // Keep the same children and modifiers across the breakpoint so native
        // editors preserve their first responder, selection and undo history.
        layout {
            labelColumn
                .frame(maxWidth: .infinity, alignment: .leading)
                .layoutPriority(1)
            control
                .fixedSize(horizontal: controlWidth == nil, vertical: false)
                .frame(minWidth: stacked ? nil : controlWidth,
                       maxWidth: controlWidth,
                       alignment: stacked ? .leading : .trailing)
                .frame(minHeight: SettingsLayout.firstLineHeight)
        }
        .padding(.vertical, style == .form ? SettingsFormMetrics.rowVerticalPadding : TranscriberTheme.spacing4)
    }

    private var labelColumn: some View {
        VStack(alignment: .leading, spacing: 0) {
            if !label.isEmpty {
                HStack(spacing: TranscriberTheme.spacing6) {
                    Text(label)
                        .font(TranscriberTheme.body())
                        .foregroundStyle(TranscriberTheme.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                    if let newFeature { NewFeatureBadge(feature: newFeature) }
                }
                .frame(minHeight: SettingsLayout.firstLineHeight, alignment: .leading)
            }
            if let description, !description.isEmpty {
                SettingsNote(description)
            }
            if let availability {
                TranscriberSettingControl.AvailabilitySlots(availability: availability)
                    .padding(.top, TranscriberTheme.spacing2)
            }
        }
    }
}
