// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber List Row
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import CoreText
import SwiftUI

// MARK: - 1. LIST ROW
extension VerticalAlignment {
    private enum TranscriberLeadingTextBaseline: AlignmentID {
        static func defaultValue(in context: ViewDimensions) -> CGFloat { context[.firstTextBaseline] }
    }

    /// The baseline of a list row's leading time, for what a caller starts on the row's own line.
    static let transcriberLeadingTextBaseline = VerticalAlignment(TranscriberLeadingTextBaseline.self)
}

/// The numbers of a Raycast list: one 36 point line per item, a 13 point title and a 56 point
/// time column.
enum TranscriberListMetrics {
    // The title sizes stay sizes: a row's title weight follows its state, which no type role does.
    // They are unscaled, since `TranscriberTheme.font(size:)` applies the zoom.
    static let rowHeight = TranscriberRowHeight.list.height
    static let titleSize: CGFloat = 13
    static let leadingTextWidth: CGFloat = 56
    /// What a one line row keeps of a long title before its folder chip has to leave.
    static let leastTitleWidth: CGFloat = 96
    /// The side inset of a list row's content. A row drawn without a plate may pass zero.
    static let rowInset: CGFloat = 10
    /// The point size of a trailing column's text, the metadata face.
    static let columnTextSize: CGFloat = 11
    /// A stacked two-line row title, such as the speaker picker's person name.
    static let stackedTitleSize: CGFloat = 14
    /// The box a row's leading glyph or swatch stands in.
    static let iconBoxSide: CGFloat = 15
    /// The live status dot and the slightly wider open ring of an ended one.
    static let dotSide: CGFloat = 6
    static let ringSide: CGFloat = 7
    /// The white of the inset top highlight on a selected row and on the action panel.
    static let topHighlightOpacity = TranscriberTheme.topHighlightOpacity
    /// The action panel's own numbers, shared by the panel and the anchored menu placement so
    /// the measured panel and its placement cannot drift apart.
    static let actionPanelWidth: CGFloat = 330
    static let actionPanelSearchHeight: CGFloat = 34
    /// The back row of a panel child page, matching its 28 point minimum height.
    static let actionPanelBackRowHeight: CGFloat = 28
    /// The shortest a bounded command list may become while its filter and footer stay visible.
    static let minimumActionPanelListHeight: CGFloat = 96
    /// The key line under a panel's list, the height of a compact control.
    static let actionPanelFooterHeight: CGFloat = 26
    /// The wider panel of a picker whose rows carry badges, such as the chat's model picker.
    static let pickerPanelWidth: CGFloat = 420
    static let actionPanelHairline: CGFloat = 1
    static let actionPanelScrollCap: CGFloat = 340
    static let actionPanelRowHeight = TranscriberRowHeight.menu.height
    /// The initials of a person row in a panel, inside its 32 points.
    static let actionPanelAvatarSize = TranscriberAvatarSize.row.side
    static let actionPanelAvatarFontSize = TranscriberAvatarSize.row.initialsSize
    /// The More below line under a list that is longer than its panel.
    static let actionPanelMoreHeight: CGFloat = 24
    static let actionPanelPadding: CGFloat = 6
    /// A row carrying an avatar stack grows to leave room for the faces and their hover ring.
    static let avatarRowHeight = TranscriberRowHeight.twoLine.height
    static var actionPanelMaxHeight: CGFloat {
        actionPanelSearchHeight + actionPanelHairline + actionPanelScrollCap
    }
    /// A row with a description line under its title, as a skill or a template lists.
    static let actionPanelTwoLineRowHeight: CGFloat = 46
    /// The panel of a list whose rows carry a description line, such as Chat's skills menu.
    static let describedPanelWidth: CGFloat = 440
    /// The notice part above the list before it is measured: a two-line callout and its margins.
    static let actionPanelNoticeHeight: CGFloat = 76
    /// The preview part under the list before it is measured: two lines of text and padding.
    static let actionPanelPreviewHeight: CGFloat = 58
    /// The drag handle's slot in a reorderable row, wide enough to grab with the pointer.
    static let reorderHandleWidth: CGFloat = 20
    /// The hit area of a caret at the end of a row.
    static let caretHitSize: CGFloat = 24
    /// The line that shows where a dragged row would land.
    static let dropLineHeight: CGFloat = 2
    /// A meter accessory's track and fill, and the trailing columns beside it.
    static var meterHeight: CGFloat { rem(6) }
    static var meterRadius: CGFloat { rem(4) }
    static var meterMinWidth: CGFloat { rem(40) }
    static var statWidth: CGFloat { rem(32) }
    static var percentWidth: CGFloat { rem(44) }
    /// The taller setup row used by the onboarding permission and quick-reference cards.
    static let setupRowHeight: CGFloat = 64
    /// The setup row of a card that holds four rows, so the fourth stays in view.
    static let setupCompactRowHeight: CGFloat = 56
    /// The setup row carrying an inline control, such as the onboarding meeting start choice.
    static let setupControlRowHeight: CGFloat = 68
    static let setupHorizontalPadding: CGFloat = 16
    static let setupSpacing: CGFloat = 12
    static let setupTextSpacing: CGFloat = 4
    static let setupTitleSize: CGFloat = 13
    static let setupSubtitleSize: CGFloat = 12
    static let setupAccessorySpacing: CGFloat = 8
    static let setupStatusSpacing: CGFloat = 4
    static let setupStatusGlyphSize: CGFloat = 15
    static let setupStatusSize: CGFloat = 12
    static let setupActionHeight: CGFloat = 28
}

enum TranscriberListIcon: Hashable {
    case symbol(String)
    case avatar(String)
    /// A plain 15 point Iron square with a 4 point radius, for an item the row names by its title.
    case swatch
    /// A glyph in the hue of a state, such as a recording or a failed item. The label names the
    /// state to VoiceOver when no text of the row does.
    case status(String, TranscriberBadgeTone, label: String = "")
}

/// A trailing column of a list row. A time and a length are as wide as the widest value they can
/// show, so values of one kind end on one x down the list and a missing value keeps its place.
enum TranscriberListColumn: Hashable, Sendable {
    /// A result's short date, as wide as the widest short date the locale shows, so dates line
    /// up across rows and no date is cut at the column's edge.
    case date
    /// A weekday with its day, such as Wed 28, or a clock time.
    case time
    /// A recorded length, up to `longestLength`.
    case length
    /// A search's match count, up to `longestMatchCount`, so every row's excerpt truncates at
    /// one x however the count's digits grow.
    case matchCount

    static let longestLength = "10:59:00"
    static let longestMatchCount = "99 matches"

    /// True for a column whose values never run past its samples, so it draws at one fixed width.
    var usesFixedWidth: Bool {
        switch self {
        case .date, .matchCount: return true
        case .time, .length: return false
        }
    }

    /// The widest values the time column shows in `locale`: every weekday with a two-digit day,
    /// and the clock at the hours that can carry the widest hour or day period.
    static func timeSamples(locale: Locale) -> [String] {
        let zone = TimeZone(identifier: "UTC") ?? .current
        var day = Date.FormatStyle().weekday(.abbreviated).day()
        day.locale = locale
        day.timeZone = zone
        var clock = Date.FormatStyle(date: .omitted, time: .shortened)
        clock.locale = locale
        clock.timeZone = zone
        // 22 to 28 January 1970 hold every weekday once.
        let days = (21...27).map { Date(timeIntervalSince1970: Double($0) * 86_400 + 43_200).formatted(day) }
        let clocks = [0, 10, 12, 20, 22].map { Date(timeIntervalSince1970: Double($0) * 3_600 + 3_480).formatted(clock) }
        return days + clocks
    }

    /// The short dates a result row shows: every month once at a two-digit day, in the day and
    /// month form the search rows draw, so the widest month abbreviation of the locale sets the
    /// column and a date never cuts at its edge.
    static func dateSamples(locale: Locale) -> [String] {
        let zone = TimeZone(identifier: "UTC") ?? .current
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        var style = Date.FormatStyle().day().month(.abbreviated)
        style.locale = locale
        style.timeZone = zone
        return (1...12).compactMap { month in
            calendar.date(from: DateComponents(year: 2026, month: month, day: 28))
        }.map { $0.formatted(style) }
    }

    @MainActor private static var measured: [String: CGFloat] = [:]

    /// The column's width in points at the current zoom.
    @MainActor
    func width(locale: Locale = .current) -> CGFloat {
        let key = "\(self) \(locale.identifier) \(TranscriberTheme.zoom.factor)"
        if let width = Self.measured[key] { return width }
        let samples: [String]
        switch self {
        case .date: samples = Self.dateSamples(locale: locale)
        case .time: samples = Self.timeSamples(locale: locale)
        case .length: samples = [Self.longestLength]
        case .matchCount: samples = [Self.longestMatchCount]
        }
        let width = samples.map { Self.tabularWidth($0) }.max() ?? 0
        Self.measured[key] = width
        return width
    }

    /// The width of `text` as a column draws it, in the metadata face with tabular figures.
    static func tabularWidth(_ text: String) -> CGFloat {
        let base = AppFonts.font(size: TranscriberTheme.textSize(TranscriberListMetrics.columnTextSize),
                                 weight: .medium)
        let descriptor = base.fontDescriptor.addingAttributes([.featureSettings: [[
            NSFontDescriptor.FeatureKey.typeIdentifier: kNumberSpacingType,
            NSFontDescriptor.FeatureKey.selectorIdentifier: kMonospacedNumbersSelector,
        ]]])
        let font = NSFont(descriptor: descriptor, size: base.pointSize) ?? base
        return ceil((text as NSString).size(withAttributes: [.font: font]).width)
    }
}

enum TranscriberListAccessory: Hashable {
    case tag(String, TranscriberBadgeTone)
    case folder(String)
    case text(String)
    /// A metadata value in a right-aligned trailing column, such as a result's date, a meeting's
    /// time or its length. An empty value keeps the column's place.
    case column(String, TranscriberListColumn = .date)
    /// A small gray symbol, read to VoiceOver by its label.
    case symbol(String, label: String)
    case shortcut(TranscriberShortcut)
    /// A 6 point status dot where a chip has no room, read to VoiceOver by its label.
    case dot(TranscriberBadgeTone, label: String)
    /// A 7 point open ring in the same hue, for a status that ended, so it never reads as a live dot.
    case ring(TranscriberBadgeTone, label: String)
    /// A flexible meter track and fill between the title and the trailing columns, as a ranking
    /// breakdown row draws its share. The label names the fraction to VoiceOver.
    case meter(Double, label: String)
    /// A meter filled in a chart colour, for a breakdown whose rows each carry a series hue.
    case tintedMeter(Double, color: Color, label: String)
    /// A trailing count column in the primary ink and tabular figures.
    case stat(String)
    /// A trailing percentage column in the secondary ink and tabular figures.
    case percent(String)
    /// A trailing status label with an optional state glyph, such as a granted permission.
    case status(String, symbol: String?, tone: TranscriberBadgeTone)
    /// A trailing inline action button, such as a permission request.
    case action(String)
    /// A quiet text hint before a shortcut cap, such as Hold.
    case hint(String)
    /// A compact chip key cap such as a chosen dictation shortcut.
    case keyCap(String)
}

/// The state badge a row draws before its second line.
struct TranscriberRowBadge: Equatable {
    var text: String
    var tone: TranscriberBadgeTone
}

/// The caret at the end of a row that has more to show than its line holds. It takes its own
/// click, so the text opens without knowing a key.
struct TranscriberRowCaret {
    var isExpanded: Bool
    /// What the caret opens, such as "full dictation", for the tooltip and VoiceOver.
    var label: String
    var onToggle: () -> Void
}

/// The line over the row a dragged one would land in front of.
struct TranscriberDropLine: View {
    var body: some View {
        Rectangle()
            .fill(TranscriberTheme.accentText)
            .frame(height: rem(TranscriberListMetrics.dropLineHeight))
            .allowsHitTesting(false)
    }
}

/// The selected plate of a keyboard list: the selected surface gray with a one point white line
/// along its top inside edge, so a selected row is lighter than its neighbours and keeps a
/// key-cap edge without outshining the text on it.
struct TranscriberSelectionPlate: View {
    let isSelected: Bool
    var isHovering = false
    var radius: CGFloat = TranscriberTheme.cornerMedium
    /// True on a raised panel or sheet, where the hover fill of the page cannot be seen, so
    /// hover lays the shared white overlay over the surface.
    var onRaisedSurface = false

    var body: some View {
        ZStack {
            if isSelected {
                RoundedRectangle(cornerRadius: radius)
                    .fill(TranscriberTheme.surfaceSelected)
                    .transcriberTopHighlight(radius: radius)
                    .overlay {
                        // The fill alone is too quiet under Increase Contrast, so an edge names the row.
                        if TranscriberTheme.increasesContrast {
                            RoundedRectangle(cornerRadius: radius)
                                .strokeBorder(TranscriberTheme.textSecondary, lineWidth: 1)
                        }
                    }
            } else if isHovering {
                RoundedRectangle(cornerRadius: radius)
                    .fill(onRaisedSurface ? TranscriberTheme.textPrimary.opacity(TranscriberTheme.stateOverlayHover)
                                          : TranscriberTheme.backgroundHover)
            }
        }
        .allowsHitTesting(false)
    }
}

/// The text a row draws beside and under its title, each line with its own search matches. It
/// names the place of every line, where the older inputs named it by which flag was set.
struct TranscriberRowDetail: Equatable {
    struct Line: Equatable {
        var text: String
        /// Words of a search to mark in this line.
        var highlights: [String] = []
    }

    /// Beside the title, on the first line.
    var inline: Line? = nil
    /// On its own line under the title.
    var below: Line? = nil
    /// A search result excerpt after the title text.
    var excerpt: Line? = nil

    static func inline(_ text: String, highlights: [String] = []) -> TranscriberRowDetail {
        TranscriberRowDetail(inline: Line(text: text, highlights: highlights))
    }

    static func below(_ text: String, highlights: [String] = []) -> TranscriberRowDetail {
        TranscriberRowDetail(below: Line(text: text, highlights: highlights))
    }

    static func excerpt(_ text: String, highlights: [String] = []) -> TranscriberRowDetail {
        TranscriberRowDetail(excerpt: Line(text: text, highlights: highlights))
    }
}

/// One line resolved from `detail` or from the older inputs, so the row draws from one place.
struct TranscriberRowLines: Equatable {
    /// How the line under the title is set.
    enum BelowForm: Equatable {
        /// The secondary line of a title-first meeting row. `detail.below` draws in this form.
        case titleFirst
        /// The meta line of a chat history row, in Ash with a small inset above and below.
        case meta
        /// The subtitle of a row with a 14 point title.
        case stacked
        /// The subtitle of a template row, set tight under its title.
        case under
    }

    var inline: TranscriberRowDetail.Line? = nil
    var below: TranscriberRowDetail.Line? = nil
    var belowForm: BelowForm? = nil
    var excerpt: TranscriberRowDetail.Line? = nil

    /// `detail` wins over the older inputs. Among the older inputs the meta line comes first,
    /// then the title-first line, then a subtitle placed under the title, and a row with a line
    /// under its title from them draws no inline subtitle.
    static func resolve(
        detail: TranscriberRowDetail?,
        subtitle: String?, subtitleHighlights: [String],
        subtitleBelowTitle: Bool, stacksSubtitle: Bool,
        subtitleLine: String?, subtitleLineHighlights: [String],
        metaLine: String?, metaLineHighlights: [String],
        excerpt: String?, excerptHighlights: [String]
    ) -> TranscriberRowLines {
        typealias Line = TranscriberRowDetail.Line
        var lines = TranscriberRowLines()
        let ownSubtitle = subtitle.flatMap { $0.isEmpty ? nil : Line(text: $0, highlights: subtitleHighlights) }
        if let below = detail?.below, !below.text.isEmpty {
            lines.below = below
            lines.belowForm = .titleFirst
            lines.inline = detail?.inline ?? (subtitleBelowTitle || stacksSubtitle ? nil : ownSubtitle)
        } else if let metaLine, !metaLine.isEmpty {
            lines.below = Line(text: metaLine, highlights: metaLineHighlights)
            lines.belowForm = .meta
        } else if let subtitleLine {
            lines.below = Line(text: subtitleLine, highlights: subtitleLineHighlights)
            lines.belowForm = .titleFirst
        } else if subtitleBelowTitle || stacksSubtitle, let ownSubtitle {
            lines.below = ownSubtitle
            lines.belowForm = stacksSubtitle ? .stacked : .under
        } else {
            lines.inline = detail?.inline ?? ownSubtitle
        }
        if let own = detail?.excerpt, !own.text.isEmpty {
            lines.excerpt = own
        } else if let excerpt, !excerpt.isEmpty {
            lines.excerpt = Line(text: excerpt, highlights: excerptHighlights)
        }
        return lines
    }
}

/// One line per item: a 16 point icon, the title, an optional subtitle and the accessories on
/// the right. A click selects, a double click or return runs the primary action.
struct TranscriberListRow: View {
    enum Layout: Equatable {
        case list, setup
    }

    let icon: TranscriberListIcon?
    let title: String
    var subtitle: String? = nil
    /// The lines beside and under the title. The older line inputs below forward to the same
    /// places and lose to it.
    var detail: TranscriberRowDetail? = nil
    /// Draws the subtitle on its own line under the title, for a list whose rows carry
    /// secondary metadata such as a template's default status or layout kind.
    var subtitleBelowTitle = false
    /// Draws the subtitle on a second line under the title, for a 44 point row with a meeting cue.
    var stacksSubtitle = false
    /// Optional third line for a search result excerpt, hidden when nil.
    var excerpt: String? = nil
    /// A secondary line under the title, for a title-first meeting row: the folder and match count.
    var subtitleLine: String? = nil
    /// The state of the item before the secondary line, for a row too tight to carry it at its end.
    var subtitleBadge: TranscriberRowBadge? = nil
    /// Words of a search to highlight on the secondary line.
    var subtitleLineHighlights: [String] = []
    /// A secondary meta line under the title, as chat history rows show the message count and time.
    var metaLine: String? = nil
    /// Words of a search to highlight on the meta line.
    var metaLineHighlights: [String] = []
    /// A fixed title column width, as a ranking breakdown row aligns its names above the meters.
    var titleColumnWidth: CGFloat? = nil
    /// Words of a search to highlight in the title, so a reader sees why a row came back.
    var titleHighlights: [String] = []
    /// True marks a title's matches only where they are whole words, for a row whose match count
    /// was made word by word. A row listed for part of a word keeps marking that part.
    var titleMatchesWholeWords = false
    /// Words of a search to highlight in the subtitle, so a reader sees why a row came back.
    var subtitleHighlights: [String] = []
    /// Words of a search to highlight in the excerpt line.
    var excerptHighlights: [String] = []
    /// A gray accessory before the icon in tabular figures, such as the time of an activity feed row.
    var leadingText: String? = nil
    var accessories: [TranscriberListAccessory] = []
    /// The trailing avatar slot, type-erased so the row stays a molecule and never names the
    /// browser's person views.
    var avatars: AnyView? = nil
    /// The title ink. A row inside a detail pane takes the pane's softer text, as Raycast draws it.
    var titleInk: Color = TranscriberTheme.textPrimary
    /// The row's height in unzoomed points when a surface needs a taller row than the list default.
    var rowHeight: CGFloat? = nil
    /// The title weight. Rows keep the shared medium default unless a surface such as the chat
    /// history asks for the stronger semibold title.
    var titleWeight: Font.Weight = .medium
    let isSelected: Bool
    var accessibilityHint: String = "Open"
    /// A static row shows its content without click, double-tap, hover or button actions, for a
    /// display-only list such as the review sheet's eligible recordings.
    var isInteractive = true
    var layout: Layout = .list
    /// The side inset of the row's content in unzoomed points.
    var horizontalInset: CGFloat = TranscriberListMetrics.rowInset
    /// A custom trailing view for the setup layout, such as a hint beside a shortcut cap.
    var trailing: AnyView? = nil
    /// Runs when the row's trailing action accessory is pressed.
    var onAccessoryAction: (() -> Void)? = nil
    /// A caret after the accessories that opens and closes what the row holds.
    var caret: TranscriberRowCaret? = nil
    /// Keeps the room of a caret on a row without one, so the columns before it hold one x down a
    /// list that mixes rows with and without details.
    var reservesCaretSlot = false
    /// True while a dragged row would land in front of this one.
    var showsDropLine = false
    /// True for a row of a raised panel or sheet.
    var onRaisedSurface = false
    /// False for a row whose caller lights a taller plate, around the line and what it opens.
    var drawsPlate = true
    /// Reports the drawn width of the trailing accessories, for a caller that sets text beside them.
    var onEndWidthChange: ((CGFloat) -> Void)? = nil
    let onSelect: () -> Void
    let onActivate: () -> Void
    @State private var isHovering = false
    @Environment(\.transcriberForcedInteractionState) private var forced
    @Environment(\.transcriberLooksEnabled) private var environmentLooksEnabled
    @Environment(\.isFocused) private var isFocused

    /// A disabled row draws its texts in the tertiary ink and its shapes at the disabled
    /// strength, once each, in place of dimming the whole row.
    private var looksDisabled: Bool { !environmentLooksEnabled || forced == .disabled }
    private func ink(_ color: Color) -> Color { looksDisabled ? TranscriberTheme.textTertiary : color }
    private var shapeOpacity: Double { looksDisabled ? TranscriberTheme.disabledGraphic : 1 }

    private var showsSelected: Bool { isSelected || forced == .selected }
    private var showsHovering: Bool { isHovering || forced == .hover || forced == .pressed }

    @ViewBuilder
    var body: some View {
        if layout == .setup {
            setupRow
        } else {
            listRow
        }
    }

    /// A row whose parts are all words is one element. One with faces or a caret keeps them apart,
    /// because each has something of its own to say or do.
    @ViewBuilder
    private var listRow: some View {
        if avatars == nil && caret == nil {
            // The parts are joined first. A trait or an action set before would make a button of
            // each part, and of several joined buttons VoiceOver names the first alone.
            if isInteractive {
                spokenAsButton(clickableContent.accessibilityElement(children: .combine))
            } else {
                rowContent.accessibilityElement(children: .combine)
            }
        } else if isInteractive {
            spokenAsButton(clickableContent).accessibilityElement(children: .contain)
        } else {
            rowContent.accessibilityElement(children: .contain)
        }
    }

    private var clickableContent: some View {
        rowContent
            .contentShape(Rectangle())
            .onTapGesture(count: 2, perform: onActivate)
            .simultaneousGesture(TapGesture().onEnded { onSelect() })
            .onHover { isHovering = $0 }
    }

    private func spokenAsButton(_ content: some View) -> some View {
        content
            .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
            .accessibilityAction(.default, onActivate)
            .accessibilityHint(accessibilityHint)
    }

    /// Whether a tag keeps its whole word and the title is cut first. A row with a second line
    /// gives its tags up first, so its title keeps the first line.
    static func keepsTagsWhole(under belowForm: TranscriberRowLines.BelowForm?) -> Bool {
        belowForm == nil
    }

    private var lines: TranscriberRowLines {
        TranscriberRowLines.resolve(
            detail: detail,
            subtitle: subtitle, subtitleHighlights: subtitleHighlights,
            subtitleBelowTitle: subtitleBelowTitle, stacksSubtitle: stacksSubtitle,
            subtitleLine: subtitleLine, subtitleLineHighlights: subtitleLineHighlights,
            metaLine: metaLine, metaLineHighlights: metaLineHighlights,
            excerpt: excerpt, excerptHighlights: excerptHighlights)
    }

    /// The name on the row's folder chip, nil for a row without one.
    private var folderName: String? {
        for case .folder(let name) in accessories { return name }
        return nil
    }

    /// Nil leaves a text alone. In a row with a folder chip the lines beside and under the title
    /// ask for nothing, so they never decide that the chip has to leave.
    private var spareTextWidth: CGFloat? { folderName == nil ? nil : 0 }

    private var rowContent: some View {
        let lines = self.lines
        return Group {
            if let folderName {
                // The chip stands whole or not at all. Its name stays in the row's help, and
                // VoiceOver reads it where the chip stood.
                ViewThatFits(in: .horizontal) {
                    rowStack(lines, showsFolder: true)
                    rowStack(lines, showsFolder: false)
                        .help("Folder \(folderName)")
                        .overlay(alignment: .trailing) { spokenFolder(folderName) }
                }
            } else {
                rowStack(lines, showsFolder: true)
            }
        }
        .padding(.horizontal, rem(horizontalInset))
        .padding(.vertical, lines.belowForm == .meta ? TranscriberTheme.spacing4 : 0)
        .frame(maxWidth: .infinity,
               minHeight: rem(rowHeight ?? ((avatars == nil && lines.belowForm == nil) ? TranscriberListMetrics.rowHeight : TranscriberListMetrics.avatarRowHeight)),
               alignment: .leading)
        .background {
            if drawsPlate {
                TranscriberSelectionPlate(isSelected: showsSelected, isHovering: showsHovering,
                                     radius: TranscriberTheme.cornerMedium, onRaisedSurface: onRaisedSurface)
            }
        }
        .transcriberFocusRing(RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium),
                              isFocused: isFocused, placement: .inside)
        .overlay(alignment: .top) {
            if showsDropLine { TranscriberDropLine() }
        }
    }

    /// The folder of a row whose chip left, drawing nothing and taking no room.
    private func spokenFolder(_ name: String) -> some View {
        Color.clear
            .frame(width: TranscriberTheme.hairline, height: TranscriberTheme.hairline)
            .accessibilityElement()
            .accessibilityLabel("Folder \(name)")
            .allowsHitTesting(false)
    }

    private func rowStack(_ lines: TranscriberRowLines, showsFolder: Bool) -> some View {
        let trailing = trailingAccessories(showsFolder: showsFolder)
        let hasTrailing = !trailing.isEmpty || avatars != nil
        // A row with nothing at its end gives that room to its words.
        let hasEnd = hasTrailing || caret != nil || reservesCaretSlot
        // Words that share their line with a badge need every point, so their column takes the
        // room up to the end itself and no spring stands between them.
        let wordsFill = subtitleBadge != nil && lines.belowForm == .titleFirst
        return HStack(spacing: TranscriberTheme.spacing10) {
            if let leadingText {
                Text(leadingText)
                    .font(TranscriberTheme.caption())
                    .monospacedDigit()
                    .foregroundStyle(ink(TranscriberTheme.listAsh))
                    .lineLimit(1)
                    .frame(width: rem(TranscriberListMetrics.leadingTextWidth), alignment: .leading)
                    .alignmentGuide(.transcriberLeadingTextBaseline) { $0[.firstTextBaseline] }
            }
            if let icon {
                iconView(icon)
            }
            switch lines.belowForm {
            case .meta?:
                VStack(alignment: .leading, spacing: TranscriberTheme.spacing2) {
                    titleLine(lines)
                    lineText(lines.below, font: TranscriberTheme.metadata())
                        .font(TranscriberTheme.metadata())
                        .foregroundStyle(ink(TranscriberTheme.listAsh))
                        .lineLimit(1)
                        .truncationMode(.tail)
                        .transcriberAsksAtMost(spareTextWidth)
                }
                .layoutPriority(2)
            case .titleFirst?:
                // The title claims its width first in the title-first form, so the faces collapse
                // and the secondary accessories give way before the title truncates.
                stackedTitle(String(title), lines: lines)
                    .frame(maxWidth: wordsFill ? .infinity : nil, alignment: .leading)
                    .layoutPriority(2)
            case .stacked?, .under?:
                let stacked = lines.belowForm == .stacked
                VStack(alignment: .leading, spacing: stacked ? TranscriberTheme.spacing2 : 0) {
                    let size = stacked ? TranscriberListMetrics.stackedTitleSize : TranscriberListMetrics.titleSize
                    titleText(String(title), size: size)
                        .font(TranscriberTheme.font(size: size, weight: titleWeight))
                        .foregroundStyle(ink(titleInk))
                        .lineLimit(1)
                        .truncationMode(.tail)
                    lineText(lines.below, font: TranscriberTheme.metadata())
                        .font(TranscriberTheme.metadata())
                        .foregroundStyle(ink(TranscriberTheme.textSecondary))
                        .lineLimit(1)
                        .truncationMode(.tail)
                        .transcriberAsksAtMost(spareTextWidth)
                }
                // Both lines hold the title column, so a long second line never moves the meters.
                .frame(width: titleColumnWidth, alignment: .leading)
                .layoutPriority(2)
            case nil:
                titleText(String(title))
                    .font(TranscriberTheme.font(size: TranscriberListMetrics.titleSize, weight: titleWeight))
                    .foregroundStyle(ink(titleInk))
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .frame(width: titleColumnWidth, alignment: .leading)
                    .transcriberAsksAtMost(folderName == nil ? nil : rem(TranscriberListMetrics.leastTitleWidth))
                    .layoutPriority(2)
                inlineText(lines.inline)
            }
            if let excerpt = lines.excerpt {
                lineText(excerpt, font: TranscriberTheme.caption())
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(ink(TranscriberTheme.textSecondary))
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .transcriberAsksAtMost(spareTextWidth)
            }
            if let meter = accessories.first(where: \.isMeter) {
                accessoryView(meter)
            } else if hasEnd && !wordsFill {
                Spacer(minLength: TranscriberTheme.spacing8)
            }
            if hasTrailing {
                HStack(spacing: TranscriberTheme.spacing8) {
                    ForEach(trailing, id: \.self) { accessory in
                        accessoryView(accessory)
                    }
                    avatars
                        .opacity(shapeOpacity)
                    ForEach(Array((avatars == nil ? [] : accessories.filter { !$0.isMeter && $0.isClockOrDuration }).enumerated()), id: \.offset) { _, accessory in
                        accessoryView(accessory)
                    }
                }
                // The trailing stack stays flexible for every row, replacing
                // `.fixedSize(horizontal: !isTitleFirst, vertical: false)`, so the folder and
                // metadata chips truncate first, the faces can collapse, and a status badge or
                // time column stays whole beside the higher-priority title. On a one line row
                // the tags hold their whole word themselves, so there the title gives way.
                .layoutPriority(1)
                .modifier(TranscriberRowEndMeasure(report: onEndWidthChange))
            }
            if let caret {
                caretButton(caret)
            } else if reservesCaretSlot {
                Color.clear.frame(width: rem(TranscriberListMetrics.caretHitSize),
                                  height: rem(TranscriberListMetrics.caretHitSize))
            }
        }
    }

    /// What stands before the faces. Beside faces a time and a length stand after them.
    private func trailingAccessories(showsFolder: Bool) -> [TranscriberListAccessory] {
        accessories.filter { accessory in
            if accessory.isMeter || (accessory.isFolder && !showsFolder) { return false }
            return avatars == nil || !accessory.isClockOrDuration
        }
    }

    private func caretButton(_ caret: TranscriberRowCaret) -> some View {
        Button(action: caret.onToggle) {
            TranscriberIcon(.caretDown, size: TranscriberTheme.glyphSmall)
                .foregroundStyle(ink(TranscriberTheme.textTertiary))
                .rotationEffect(.degrees(caret.isExpanded ? 180 : 0))
                .frame(width: rem(TranscriberListMetrics.caretHitSize), height: rem(TranscriberListMetrics.caretHitSize))
                .contentShape(Rectangle())
        }
        .buttonStyle(.transcriber(.quiet))
        .help(caret.isExpanded ? "Hide \(caret.label)" : "Show \(caret.label)")
        .accessibilityLabel(caret.label)
        .accessibilityValue(caret.isExpanded ? "Expanded" : "Collapsed")
    }

    private var setupContainsAction: Bool {
        if trailing != nil { return true }
        return accessories.contains {
            if case .action = $0 { return true }
            return false
        }
    }

    @ViewBuilder
    private var setupRow: some View {
        if setupContainsAction {
            setupContent.accessibilityElement(children: .contain)
        } else {
            setupContent.accessibilityElement(children: .combine)
        }
    }

    private var setupContent: some View {
        HStack(alignment: .center, spacing: rem(TranscriberListMetrics.setupSpacing)) {
            if let icon {
                setupIconView(icon)
            }
            VStack(alignment: .leading, spacing: rem(TranscriberListMetrics.setupTextSpacing)) {
                Text(title)
                    .font(TranscriberTheme.calloutSemibold())
                    .foregroundStyle(ink(titleInk))
                    .lineLimit(1)
                if let subtitle, !subtitle.isEmpty {
                    Text(subtitle)
                        .font(TranscriberTheme.font(size: TranscriberListMetrics.setupSubtitleSize))
                        .foregroundStyle(ink(TranscriberTheme.textSecondary))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: rem(TranscriberListMetrics.setupAccessorySpacing))
            if let trailing {
                trailing
            } else {
                HStack(spacing: rem(TranscriberListMetrics.setupAccessorySpacing)) {
                    ForEach(accessories, id: \.self) { accessory in
                        setupAccessoryView(accessory)
                    }
                }
                .fixedSize(horizontal: true, vertical: false)
            }
        }
        .padding(.horizontal, rem(TranscriberListMetrics.setupHorizontalPadding))
        .frame(maxWidth: .infinity, minHeight: rem(rowHeight ?? TranscriberListMetrics.setupRowHeight), alignment: .leading)
    }

    @ViewBuilder
    private func setupIconView(_ icon: TranscriberListIcon) -> some View {
        switch icon {
        case .symbol(let name):
            TranscriberStoredIcon(symbol: name, size: TranscriberTheme.glyphLarge)
                .foregroundStyle(ink(TranscriberTheme.textSecondary))
                .frame(width: TranscriberTheme.glyphLarge, height: TranscriberTheme.glyphLarge)
                .accessibilityHidden(true)
        case .avatar(let name):
            TranscriberAvatar(name: name)
                .opacity(shapeOpacity)
        case .status(let name, let tone, let label):
            TranscriberStoredIcon(symbol: name, size: TranscriberTheme.glyphLarge,
                                  label: label.isEmpty ? nil : label)
                .foregroundStyle(ink(Self.setupStatusColor(tone)))
                .frame(width: TranscriberTheme.glyphLarge, height: TranscriberTheme.glyphLarge)
        case .swatch:
            RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall)
                .fill(TranscriberTheme.listIron)
                .opacity(shapeOpacity)
                .frame(width: TranscriberTheme.glyphLarge, height: TranscriberTheme.glyphLarge)
                .accessibilityHidden(true)
        }
    }

    @ViewBuilder
    private func setupAccessoryView(_ accessory: TranscriberListAccessory) -> some View {
        switch accessory {
        case .status(let text, let symbol, let tone):
            setupStatusAccessory(text, symbol: symbol, tone: tone)
        case .action(let title):
            setupActionAccessory(title)
        case .hint(let text):
            setupHintAccessory(text)
        case .keyCap(let text):
            TranscriberKeyCap(glyph: text, style: .chip)
        case .shortcut(let shortcut):
            TranscriberShortcutHint(shortcut: shortcut, style: .chip, spaced: true)
        default:
            accessoryView(accessory)
        }
    }

    @ViewBuilder
    private func meterAccessory(_ fraction: Double, color: Color, label: String) -> some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: TranscriberListMetrics.meterRadius)
                    .fill(TranscriberTheme.listBorder)
                RoundedRectangle(cornerRadius: TranscriberListMetrics.meterRadius)
                    .fill(color)
                    .frame(width: max(0, geometry.size.width * min(1, max(0, fraction))))
            }
        }
        .frame(minWidth: TranscriberListMetrics.meterMinWidth, maxWidth: .infinity, minHeight: TranscriberListMetrics.meterHeight, maxHeight: TranscriberListMetrics.meterHeight)
        .accessibilityLabel(label)
    }

    private func setupStatusAccessory(_ text: String, symbol: String?, tone: TranscriberBadgeTone) -> some View {
        HStack(spacing: rem(TranscriberListMetrics.setupStatusSpacing)) {
            if let symbol {
                TranscriberStoredIcon(symbol: symbol, size: rem(TranscriberListMetrics.setupStatusGlyphSize))
                    .foregroundStyle(ink(Self.setupStatusColor(tone)))
                    .accessibilityHidden(true)
            }
            Text(text)
                .font(TranscriberTheme.font(size: TranscriberListMetrics.setupStatusSize,
                                      weight: tone == .success ? .semibold : .medium))
                .foregroundStyle(ink(tone == .success ? TranscriberTheme.successText : Self.setupStatusColor(tone)))
                .lineLimit(1)
        }
    }

    private func setupActionAccessory(_ title: String) -> some View {
        Button {
            onAccessoryAction?()
        } label: {
            TranscriberButtonLabel(title, size: .regular)
                .frame(height: rem(TranscriberListMetrics.setupActionHeight))
        }
        .buttonStyle(.transcriber(.secondary))
        .fixedSize()
    }

    private func setupHintAccessory(_ text: String) -> some View {
        Text(text)
            .font(TranscriberTheme.font(size: TranscriberListMetrics.setupStatusSize, weight: .medium))
            .foregroundStyle(ink(TranscriberTheme.textSecondary))
            .lineLimit(1)
    }

    private static func setupStatusColor(_ tone: TranscriberBadgeTone) -> Color {
        switch tone {
        case .success: return TranscriberTheme.successText
        case .warning: return TranscriberTheme.warningText
        case .destructive: return TranscriberTheme.destructiveText
        case .info: return TranscriberTheme.info
        case .accent: return TranscriberTheme.accentText
        case .neutral: return TranscriberTheme.listAsh
        }
    }

    @ViewBuilder
    private func titleText(_ title: String, size: CGFloat = TranscriberListMetrics.titleSize) -> some View {
        let marks = titleHighlights.isEmpty ? [] : TranscriberSearchHighlightLogic.ranges(
            in: title, terms: titleHighlights, wholeWords: titleMatchesWholeWords)
        if marks.isEmpty {
            Text(title)
        } else {
            TranscriberRowMarkedTitle(title: title, marks: marks, size: size, weight: titleWeight)
        }
    }

    /// The title with an inline subtitle after it, for the first line of a two-line row.
    private func titleLine(_ lines: TranscriberRowLines) -> some View {
        HStack(spacing: TranscriberTheme.spacing10) {
            titleText(String(title))
                .font(TranscriberTheme.font(size: TranscriberListMetrics.titleSize, weight: titleWeight))
                .foregroundStyle(ink(titleInk))
                .lineLimit(1)
                .truncationMode(.tail)
            inlineText(lines.inline)
        }
    }

    @ViewBuilder
    private func inlineText(_ line: TranscriberRowDetail.Line?) -> some View {
        if let line {
            lineText(line, font: TranscriberTheme.callout())
                .font(TranscriberTheme.callout())
                .foregroundStyle(ink(TranscriberTheme.textSecondary))
                .lineLimit(1)
                .truncationMode(.tail)
                .transcriberAsksAtMost(spareTextWidth)
        }
    }

    /// The title-first stacked cell: the title keeps the whole first line and the secondary line
    /// carries the folder and the match count, so a long title never shrinks for metadata.
    private func stackedTitle(_ title: String, lines: TranscriberRowLines) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            titleLine(lines)
            HStack(spacing: TranscriberTheme.spacing6) {
                if let subtitleBadge {
                    TranscriberBadge(text: subtitleBadge.text, tone: subtitleBadge.tone,
                                     neutralInk: ink(TranscriberTheme.textSecondary))
                        .opacity(shapeOpacity)
                }
                lineText(lines.below, font: TranscriberTheme.metadata())
                    .font(TranscriberTheme.metadata())
                    .foregroundStyle(ink(TranscriberTheme.textSecondary))
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .transcriberAsksAtMost(spareTextWidth)
            }
        }
    }

    /// A line's text, with its search matches marked by the shared highlight.
    private func lineText(_ line: TranscriberRowDetail.Line?, font: Font) -> Text {
        guard let line else { return Text(verbatim: "") }
        guard !line.highlights.isEmpty else { return Text(line.text) }
        return Text(TranscriberSearchHighlightLogic.attributed(line.text, terms: line.highlights, font: font))
    }

    @ViewBuilder
    private func iconView(_ icon: TranscriberListIcon) -> some View {
        switch icon {
        case .symbol(let name):
            TranscriberStoredIcon(symbol: name, size: TranscriberTheme.glyphSmall)
                .foregroundStyle(ink(TranscriberTheme.textSecondary))
                .frame(width: rem(TranscriberListMetrics.iconBoxSide), height: rem(TranscriberListMetrics.iconBoxSide))
                .accessibilityHidden(true)
        case .avatar(let name):
            TranscriberAvatar(name: name)
                .opacity(shapeOpacity)
        case .status(let name, let tone, let label):
            TranscriberStoredIcon(symbol: name, size: TranscriberTheme.glyphSmall,
                                  label: label.isEmpty ? nil : label)
                .foregroundStyle(ink(Self.setupStatusColor(tone)))
                .frame(width: rem(TranscriberListMetrics.iconBoxSide), height: rem(TranscriberListMetrics.iconBoxSide))
        case .swatch:
            RoundedRectangle(cornerRadius: TranscriberTheme.cornerTiny)
                .fill(TranscriberTheme.listIron)
                .opacity(shapeOpacity)
                .frame(width: rem(TranscriberListMetrics.iconBoxSide), height: rem(TranscriberListMetrics.iconBoxSide))
                .accessibilityHidden(true)
        }
    }

    @ViewBuilder
    private func accessoryView(_ accessory: TranscriberListAccessory) -> some View {
        switch accessory {
        case .tag(let text, let tone):
            // A neutral tag may truncate by itself, which on a one line row would leave an app's
            // name as one letter beside a long title.
            TranscriberBadge(text: text, tone: looksDisabled ? .neutral : tone, neutralInk: ink(TranscriberTheme.textSecondary))
                .fixedSize(horizontal: Self.keepsTagsWhole(under: lines.belowForm), vertical: false)
        case .folder(let name):
            // Protected as a tag is. Where it does not fit whole, the row leaves it out.
            TranscriberBadge(text: name, tone: .neutral, neutralInk: ink(TranscriberTheme.textSecondary))
                .fixedSize(horizontal: Self.keepsTagsWhole(under: lines.belowForm), vertical: false)
                .accessibilityLabel("Folder \(name)")
        case .text(let text):
            Text(text)
                .font(TranscriberTheme.metadata())
                .monospacedDigit()
                .foregroundStyle(ink(TranscriberTheme.listAsh))
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
        case .column(let text, let column):
            let value = Text(text)
                .font(TranscriberTheme.metadata())
                .monospacedDigit()
                .foregroundStyle(ink(TranscriberTheme.listAsh))
                .lineLimit(1)
            if column.usesFixedWidth {
                value.frame(width: column.width(), alignment: .trailing)
                    .fixedSize(horizontal: true, vertical: false)
            } else {
                // A minimum and not a fixed width, so a value longer than the samples grows
                // instead of being cut.
                value.frame(minWidth: column.width(), alignment: .trailing)
                    .fixedSize(horizontal: true, vertical: false)
                    .accessibilityHidden(text.isEmpty)
            }
        case .symbol(let name, let label):
            TranscriberStoredIcon(symbol: name, size: TranscriberTheme.glyphSmall, label: label)
                .foregroundStyle(ink(TranscriberTheme.listAsh))
                .help(label)
        case .shortcut(let shortcut):
            TranscriberShortcutHint(shortcut: shortcut)
                .opacity(shapeOpacity)
        case .dot(let tone, let label):
            Circle()
                .fill(Self.dotColor(tone))
                .opacity(shapeOpacity)
                .frame(width: rem(TranscriberListMetrics.dotSide), height: rem(TranscriberListMetrics.dotSide))
                .help(label)
                .accessibilityLabel(label)
        case .ring(let tone, let label):
            Circle()
                .strokeBorder(Self.dotColor(tone), lineWidth: rem(1.5))
                .opacity(shapeOpacity)
                .frame(width: rem(TranscriberListMetrics.ringSide), height: rem(TranscriberListMetrics.ringSide))
                .help(label)
                .accessibilityLabel(label)
        case .meter(let fraction, let label):
            meterAccessory(fraction, color: TranscriberTheme.textSecondary, label: label)
                .opacity(shapeOpacity)
        case .tintedMeter(let fraction, let color, let label):
            meterAccessory(fraction, color: color, label: label)
                .opacity(shapeOpacity)
        case .stat(let text):
            Text(text)
                .font(TranscriberTheme.calloutMedium())
                .monospacedDigit()
                .foregroundStyle(ink(TranscriberTheme.textPrimary))
                .lineLimit(1)
                .frame(width: TranscriberListMetrics.statWidth, alignment: .trailing)
        case .percent(let text):
            Text(text)
                .font(TranscriberTheme.captionMedium())
                .monospacedDigit()
                .foregroundStyle(ink(TranscriberTheme.textSecondary))
                .lineLimit(1)
                .frame(width: TranscriberListMetrics.percentWidth, alignment: .trailing)
        case .status(let text, let symbol, let tone):
            setupStatusAccessory(text, symbol: symbol, tone: tone)
        case .action(let title):
            setupActionAccessory(title)
        case .hint(let text):
            setupHintAccessory(text)
        case .keyCap(let text):
            TranscriberKeyCap(glyph: text, style: .chip)
                .opacity(shapeOpacity)
        }
    }

    /// Coral for live, amber for working, green for done, as the color ledger assigns them.
    static func dotColor(_ tone: TranscriberBadgeTone) -> Color {
        switch tone {
        case .destructive: return TranscriberTheme.recording
        case .warning: return TranscriberTheme.warningText
        case .success: return TranscriberTheme.successText
        case .info: return TranscriberTheme.info
        case .accent, .neutral: return TranscriberTheme.listAsh
        }
    }
}

/// Measures a row's trailing accessories only where a caller asks, so other rows carry no geometry read.
private struct TranscriberRowEndMeasure: ViewModifier {
    let report: ((CGFloat) -> Void)?

    @ViewBuilder
    func body(content: Content) -> some View {
        if let report {
            content.onGeometryChange(for: CGFloat.self) { $0.size.width } action: { report($0) }
        } else {
            content
        }
    }
}

private extension TranscriberListAccessory {
    var isClockOrDuration: Bool {
        if case .text = self { return true }
        if case .column(_, let column) = self { return column != .date }
        return false
    }

    var isMeter: Bool {
        if case .meter = self { return true }
        if case .tintedMeter = self { return true }
        return false
    }

    var isFolder: Bool {
        if case .folder = self { return true }
        return false
    }
}

// MARK: - 2. MARKED TITLE
/// The letters of a title that stand before an ellipsis in a width, with the matches they still
/// hold. The matches are found in the whole title, so a cut word never turns into a whole one.
enum TranscriberRowTitleCut {
    static func visible(_ title: String, marks: [Range<String.Index>], width: CGFloat,
                        font: NSFont, markFont: NSFont) -> (letters: String, marks: [Range<String.Index>]) {
        func cut(to count: Int) -> (letters: String, marks: [Range<String.Index>]) {
            var letters = String(title.prefix(count))
            while letters.last?.isWhitespace == true { letters.removeLast() }
            let kept = marks.compactMap { mark -> Range<String.Index>? in
                let lower = title.distance(from: title.startIndex, to: mark.lowerBound)
                let upper = min(title.distance(from: title.startIndex, to: mark.upperBound), letters.count)
                guard lower < upper else { return nil }
                return letters.index(letters.startIndex, offsetBy: lower)..<letters.index(letters.startIndex, offsetBy: upper)
            }
            return (letters, kept)
        }
        func drawnWidth(_ count: Int) -> CGFloat {
            let part = cut(to: count)
            let drawn = NSMutableAttributedString(string: part.letters + "\u{2026}", attributes: [.font: font])
            for mark in part.marks {
                drawn.addAttribute(.font, value: markFont, range: NSRange(mark, in: part.letters))
            }
            return drawn.size().width
        }
        var fits = 0
        var over = title.count
        while over - fits > 1 {
            let middle = (fits + over) / 2
            if drawnWidth(middle) <= width { fits = middle } else { over = middle }
        }
        return cut(to: fits)
    }
}

/// A row title with search matches. One too long for its room is cut before it is marked, so the
/// ellipsis never wears the plate of a match. VoiceOver reads the whole title.
private struct TranscriberRowMarkedTitle: View {
    let title: String
    let marks: [Range<String.Index>]
    let size: CGFloat
    let weight: Font.Weight

    var body: some View {
        // The hidden line takes the room a plain title would, and the drawn one stands in it.
        marked(title, marks)
            .hidden()
            .overlay(alignment: .leading) {
                GeometryReader { room in
                    ViewThatFits(in: .horizontal) {
                        marked(title, marks).fixedSize()
                        cutTitle(to: room.size.width).fixedSize()
                    }
                    .frame(width: room.size.width, height: room.size.height, alignment: .leading)
                }
            }
            .accessibilityRepresentation { Text(title) }
    }

    private func marked(_ text: String, _ ranges: [Range<String.Index>]) -> Text {
        Text(attributed(text, ranges))
    }

    private func attributed(_ text: String, _ ranges: [Range<String.Index>]) -> AttributedString {
        TranscriberSearchHighlightLogic.attributed(text, ranges: ranges,
                                                   font: TranscriberTheme.font(size: size, weight: weight))
    }

    private func cutTitle(to width: CGFloat) -> Text {
        let part = TranscriberRowTitleCut.visible(
            title, marks: marks, width: width,
            font: TranscriberTheme.nativeFont(size: size, weight: weight),
            markFont: TranscriberTheme.nativeFont(size: size, weight: TranscriberSearchHighlightLogic.matchWeight))
        return Text(attributed(part.letters, part.marks) + AttributedString("\u{2026}"))
    }
}

// MARK: - 3. FOLDER CHIP ROOM
/// Caps what a view asks for while the row is measured, where no width is offered yet. Once the
/// row is laid out the view takes whatever it is offered, as without the cap.
private struct TranscriberCappedIdealWidth: Layout {
    let cap: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard let child = subviews.first else { return .zero }
        let size = child.sizeThatFits(proposal)
        guard proposal.width == nil else { return size }
        return CGSize(width: min(size.width, cap), height: size.height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        subviews.first?.place(at: bounds.origin, proposal: ProposedViewSize(bounds.size))
    }
}

private extension View {
    /// Nil leaves the view as it is.
    @ViewBuilder
    func transcriberAsksAtMost(_ cap: CGFloat?) -> some View {
        if let cap {
            TranscriberCappedIdealWidth(cap: cap) { self }
        } else {
            self
        }
    }
}
