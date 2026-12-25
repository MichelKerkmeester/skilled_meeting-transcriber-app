// ───────────────────────────────────────────────────────────────
// MODULE: Achievement Card
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import SwiftUI
import TranscriberCore

// MARK: - 2. TRACK APPEARANCE
/// Each track keeps one glyph and one categorical chart colour everywhere it shows, so a badge
/// in the celebration, the gallery and the detail card reads as the same badge. A measure that
/// Insights also totals takes the colour of its total.
extension AchievementTrack {
    var glyph: TranscriberPhosphorName {
        switch self {
        case .meetings: .userSound
        case .hours: .clock
        case .words: .microphone
        case .notes: .notePencil
        case .people: .identificationCard
        case .terms: .bookOpen
        case .templates: .fileText
        case .streak: .fire
        }
    }

    var color: Color {
        switch self {
        case .words: TranscriberTheme.chartCategory2
        case .hours: TranscriberTheme.chartCategory1
        case .meetings: TranscriberTheme.chartCategory5
        case .streak: TranscriberTheme.chartCategory3
        case .notes: TranscriberTheme.chartCategory4
        case .people: TranscriberTheme.chartCategory6
        case .terms: TranscriberTheme.chartCategory7
        case .templates: TranscriberTheme.chartCategory5
        }
    }
}

// MARK: - 3. ACHIEVEMENT LOGIC
/// The pure presentation rules the card and gallery share.
enum AchievementPresentation {
    /// The gallery caption, such as "3 of 8 unlocked".
    static func unlockedCaption(_ badges: [Achievement]) -> String {
        "\(badges.filter(\.isUnlocked).count) of \(badges.count) unlocked"
    }

    /// The order of the tiles in a gallery two across. Tiles that touch, corners included, must
    /// not share a colour, and every locked tile is the same grey. The given order stands where it
    /// already keeps that, else the first order closest to it that does. With more alike tiles than
    /// rows can part, no order does, and the given one stands. Four across keeps the given order.
    static func galleryOrder(_ badges: [Achievement], columns: Int) -> [Achievement] {
        guard columns == 2 else { return badges }
        // A locked tile has no track colour, so all of them count as one.
        func clash(_ first: Achievement, _ second: Achievement) -> Bool {
            if !first.isUnlocked || !second.isUnlocked { return first.isUnlocked == second.isUnlocked }
            return first.track.color == second.track.color
        }
        let rows = (badges.count + 1) / 2
        guard badges.filter({ !$0.isUnlocked }).count <= (rows + 1) / 2 else { return badges }
        var placed: [Achievement] = []
        func place(_ rest: [Achievement]) -> Bool {
            guard !rest.isEmpty else { return true }
            let row = placed.count / 2
            for (index, badge) in rest.enumerated() {
                // Two across, a tile touches its row neighbour and both tiles of the row above.
                let touching = placed.indices.filter { $0 / 2 >= row - 1 }
                guard !touching.contains(where: { clash(placed[$0], badge) }) else { continue }
                placed.append(badge)
                var others = rest
                others.remove(at: index)
                if place(others) { return true }
                placed.removeLast()
            }
            return false
        }
        return place(badges) ? placed : badges
    }

    /// The unlock line under a badge title, or nil for a locked badge.
    static func unlockedLine(_ badge: Achievement) -> String? {
        badge.unlocked.map { "Unlocked \($0.formatted(.dateTime.day().month(.abbreviated).year()))" }
    }

    /// The progress line toward the next tier, such as "120 of 200".
    static func progressLine(_ badge: Achievement) -> String {
        guard let next = badge.next else { return "\(badge.count.formatted()) \(badge.track.unit(badge.count))" }
        return "\(badge.count.formatted()) of \(next.formatted())"
    }

    /// The second line of a gallery tile once a tier is earned: the date, then how close the next
    /// tier is, or that none is left. Counts from a thousand up are compact and round down, so a
    /// tile never shows a goal as reached before it is.
    static func tileLine(_ badge: Achievement, now: Date = Date()) -> String? {
        badge.unlocked.map { date in
            let short = Date.FormatStyle.dateTime.day().month(.abbreviated)
            // A date from another year names it.
            let sameYear = Calendar.current.isDate(date, equalTo: now, toGranularity: .year)
            let day = date.formatted(sameYear ? short : short.year())
            guard let next = badge.next else { return "\(day) · Every tier" }
            let compact = IntegerFormatStyle<Int>.number.notation(.compactName).rounded(rule: .down)
            // Unbreakable spaces, so a narrow tile breaks after the date and never inside the count.
            return "\(day) · \(badge.count.formatted(compact))\u{00A0}of\u{00A0}\(next.formatted(compact))"
        }
    }

    /// The celebration line under the tier title: a thank-you that names the app. The bar under
    /// it states the next tier.
    static func celebrationLine(_ badge: Achievement) -> String {
        "Thanks for making \(AppIdentity.displayName) part of your day."
    }

    /// The detail line: the unlock date when earned, then what the next tier asks.
    static func detailLine(_ badge: Achievement) -> String {
        [unlockedLine(badge), badge.detail].compactMap { $0 }.joined(separator: ". ")
    }

    /// Which support asks a card still shows: a click on either one is remembered, so the card
    /// stops asking for what the user already gave.
    static func supportActions(starClicked: Bool, coffeeClicked: Bool) -> [ContributionMilestoneAction] {
        var actions: [ContributionMilestoneAction] = []
        if !starClicked { actions.append(.githubStar) }
        if !coffeeClicked { actions.append(.buyMeCoffee) }
        return actions
    }
}

// MARK: - 4. ACHIEVEMENT BADGE
/// The round badge: the track glyph on a tinted disc inside a ring that fills toward the next
/// tier. A locked badge is grey with a lock and keeps its progress ring.
struct AchievementBadge: View {
    let badge: Achievement
    var large = false

    @State private var revealed = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var size: CGFloat { large ? TranscriberChartMetrics.badgeSizeLarge : TranscriberChartMetrics.badgeSize }
    private var tint: Color { badge.isUnlocked ? badge.track.color : TranscriberTheme.textTertiary }

    var body: some View {
        ZStack {
            Circle()
                .fill(tint.opacity(badge.isUnlocked ? TranscriberTheme.opacityLight : TranscriberTheme.opacitySubtle))
            Circle()
                .stroke(TranscriberTheme.listBorder, lineWidth: TranscriberChartMetrics.badgeRingWidth)
            Circle()
                .trim(from: 0, to: revealed ? badge.progress : 0)
                .stroke(tint, style: StrokeStyle(lineWidth: TranscriberChartMetrics.badgeRingWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
            TranscriberIcon(badge.isUnlocked ? badge.track.glyph : .lockSimple,
                            size: large ? TranscriberTheme.glyphDisplay : TranscriberTheme.glyphLarge)
                .foregroundStyle(badge.isUnlocked ? tint : TranscriberTheme.textTertiary)
        }
        .frame(width: size, height: size)
        .onAppear {
            guard !revealed else { return }
            if reduceMotion { revealed = true; return }
            withAnimation(TranscriberChartMotion.revealAnimation(reduceMotion: reduceMotion)) { revealed = true }
        }
        .accessibilityHidden(true)
    }
}

/// The measures of the card that no chart shares.
private enum AchievementCardMetrics {
    /// Narrow enough that the thank-you breaks into two lines with several words on the last.
    static var celebrationWidth: CGFloat { rem(260) }
    /// The narrowest tile of two across: the badge and room for a title and its second line, each
    /// over two lines. The gallery takes one column only on a page that cannot hold two of these.
    static var tileTwoUpMinWidth: CGFloat { rem(144) }
}

// MARK: - 5. ACHIEVEMENT CARD
/// The achievement modal. As the celebration it names the newly unlocked tier and offers
/// View in Insights and Later. As the detail card in Insights it shows the tier steps, the
/// unlock date and Share image. Both carry the star and coffee asks the user has not given.
struct AchievementCard: View {
    let badge: Achievement
    let supportActions: [ContributionMilestoneAction]
    let onSupport: (ContributionMilestoneAction) -> Void
    let onDismiss: () -> Void
    let onPrimary: () -> Void
    var celebration = false
    /// Why Share image cannot run yet, such as a period with nothing to draw. Nil enables it.
    var primaryUnavailable: String? = nil

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: TranscriberTheme.spacing12) {
                AchievementBadge(badge: badge, large: true)
                    .padding(.bottom, TranscriberTheme.spacing4)
                Text(celebration ? "Achievement unlocked" : (badge.isUnlocked ? badge.tierLabel : "Locked"))
                    .font(TranscriberTheme.sectionHeading())
                    .foregroundStyle(badge.isUnlocked ? badge.track.color : TranscriberTheme.textTertiary)
                Text(badge.title)
                    .font(TranscriberTheme.title3Semibold())
                    .foregroundStyle(TranscriberTheme.textPrimary)
                    .multilineTextAlignment(.center)
                Text(subtitle)
                    .font(TranscriberTheme.callout())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: celebration ? AchievementCardMetrics.celebrationWidth : nil)
                progress
                tierSteps
                if !supportActions.isEmpty { supportRow }
            }
            .padding(TranscriberTheme.spacing24)
            TranscriberSheetFooter(height: 56) {
                Button(action: onDismiss) { footerLabel(celebration ? "Later" : "Close") }
                    .buttonStyle(.transcriber(.secondary))
                    .keyboardShortcut(.cancelAction)
                Spacer()
                Button(action: onPrimary) { footerLabel(celebration ? "View in Insights" : "Share image") }
                    .buttonStyle(.transcriber(.primary))
                    .keyboardShortcut(.defaultAction)
                    .disabled(primaryUnavailable != nil)
                    .help(primaryUnavailable ?? "")
                    .accessibilityHint(primaryUnavailable ?? "")
            }
        }
        .frame(width: TranscriberChartMetrics.achievementCardWidth)
        .background(TranscriberTheme.backgroundRaised)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(celebration ? "Achievement unlocked, \(badge.title)" : "Achievement, \(badge.title)")
    }

    /// The shared button style leaves label padding to the caller, as every sheet footer does.
    private func footerLabel(_ title: String) -> some View {
        Text(title)
            .font(TranscriberTheme.headline())
            .lineLimit(1)
            .padding(.horizontal, TranscriberTheme.spacing12)
            .frame(minHeight: TranscriberTheme.controlHeight)
    }

    private var subtitle: String {
        celebration ? AchievementPresentation.celebrationLine(badge) : AchievementPresentation.detailLine(badge)
    }

    private var progress: some View {
        VStack(spacing: TranscriberTheme.spacing6) {
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(TranscriberTheme.listBorder)
                    Capsule().fill(badge.isUnlocked ? badge.track.color : TranscriberTheme.textTertiary)
                        .frame(width: proxy.size.width * badge.progress)
                }
            }
            .frame(height: TranscriberChartMetrics.tierPipSize / 2)
            HStack {
                Text(badge.isComplete ? "Every tier" : "Next tier")
                Spacer()
                Text(AchievementPresentation.progressLine(badge)).monospacedDigit()
            }
            .font(TranscriberTheme.metadata())
            .foregroundStyle(TranscriberTheme.textTertiary)
        }
        .padding(.top, TranscriberTheme.spacing4)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Progress, \(AchievementPresentation.progressLine(badge))")
    }

    private var tierSteps: some View {
        // The first and last tier stand on the edges of the bar above them.
        HStack(spacing: 0) {
            ForEach(Array(badge.track.goals.enumerated()), id: \.offset) { tier, goal in
                if tier > 0 { Spacer(minLength: TranscriberTheme.spacing6) }
                VStack(alignment: tier == 0 ? .leading : tier == badge.track.goals.count - 1 ? .trailing : .center,
                       spacing: TranscriberTheme.spacing4) {
                    Circle()
                        .fill(tier < badge.unlockedTiers ? badge.track.color : TranscriberTheme.listBorder)
                        .frame(width: TranscriberChartMetrics.tierPipSize, height: TranscriberChartMetrics.tierPipSize)
                    Text(goal.formatted(.number.notation(.compactName)))
                        .font(TranscriberTheme.metadata())
                        .monospacedDigit()
                        .foregroundStyle(tier < badge.unlockedTiers ? TranscriberTheme.textSecondary : TranscriberTheme.textTertiary)
                }
            }
        }
        // The spacers may only spread the tiers once the row takes the whole width of the bar.
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(badge.tierLabel)
    }

    private var supportRow: some View {
        VStack(spacing: TranscriberTheme.spacing8) {
            TranscriberDivider(tone: .list)
            Text("Enjoying \(AppIdentity.displayName)? Support it")
                .font(TranscriberTheme.metadata())
                .foregroundStyle(TranscriberTheme.textTertiary)
            HStack(spacing: TranscriberTheme.spacing8) {
                ForEach(supportActions, id: \.self) { action in
                    Button { onSupport(action) } label: {
                        HStack(spacing: TranscriberTheme.spacing6) {
                            TranscriberIcon(action == .githubStar ? .star : .coffee, size: TranscriberTheme.glyphSmall)
                            Text(action == .githubStar ? "Star on GitHub" : "Buy Me a Coffee")
                                .font(TranscriberTheme.captionMedium())
                        }
                        .frame(maxWidth: .infinity, minHeight: TranscriberTheme.controlHeight)
                    }
                    .buttonStyle(.transcriber(.secondary))
                }
            }
        }
        .padding(.top, TranscriberTheme.spacing8)
    }
}

// MARK: - 6. ACHIEVEMENT GALLERY
/// The Achievements section of Insights: one tile per track, unlocked tiles in their colour
/// with the unlock date, locked tiles grey with a bar toward their first tier. A tile opens
/// its detail card.
struct AchievementGallery: View {
    let badges: [Achievement]
    var narrow = false
    /// The tile a picture draws under the pointer or the focus ring.
    var restingTile: (track: AchievementTrack, state: TranscriberPictureState)? = nil
    let onSelect: (Achievement) -> Void

    var body: some View {
        TranscriberCard(style: .raised, inset: InsightsPageMetrics.cardPadding) {
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing16) {
                HStack(alignment: .firstTextBaseline) {
                    Text("Achievements")
                        .font(TranscriberTheme.paneTitle())
                        .foregroundStyle(TranscriberTheme.textPrimary)
                    Spacer()
                    Text(AchievementPresentation.unlockedCaption(badges))
                        .font(TranscriberTheme.captionMedium())
                        .foregroundStyle(TranscriberTheme.textSecondary)
                }
                // Eight tracks fill four columns or two. Any count between leaves a hole. Two across
                // wrap their words, so one column is left to a page two tiles cannot share.
                ViewThatFits(in: .horizontal) {
                    tiles(columns: 4)
                    tiles(columns: 2)
                    tiles(columns: 1)
                }
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func tiles(columns: Int) -> some View {
        EqualCells(columns: columns, columnSpacing: TranscriberTheme.spacing8, rowSpacing: TranscriberTheme.spacing8) {
            ForEach(AchievementPresentation.galleryOrder(badges, columns: columns)) { badge in
                // Four across asks for whole lines. Two across ask for the least width of a tile
                // alone, and their words wrap inside it.
                tile(badge, wraps: columns < 4)
                    .frame(minWidth: columns == 4 ? TranscriberChartMetrics.achievementTileMinWidth
                           : columns == 2 ? AchievementCardMetrics.tileTwoUpMinWidth : nil)
            }
        }
    }

    private func tile(_ badge: Achievement, wraps: Bool) -> some View {
        Button { onSelect(badge) } label: {
            HStack(spacing: TranscriberTheme.spacing8) {
                AchievementBadge(badge: badge)
                VStack(alignment: .leading, spacing: TranscriberTheme.spacing4) {
                    Text(badge.title)
                        .font(TranscriberTheme.calloutMedium())
                        .foregroundStyle(badge.isUnlocked ? TranscriberTheme.textPrimary : TranscriberTheme.textSecondary)
                        .lineLimit(wraps ? 2 : 1)
                        .truncationMode(.tail)
                        .minimumScaleFactor(InsightsPageMetrics.tileTitleMinimumScale)
                        // An ideal width of nothing leaves the words out of the fit test.
                        .frame(minWidth: 0, idealWidth: wraps ? 0 : nil, maxWidth: .infinity, alignment: .leading)
                    if let line = AchievementPresentation.tileLine(badge) {
                        Text(line)
                            .font(TranscriberTheme.metadata())
                            .monospacedDigit()
                            .foregroundStyle(TranscriberTheme.textTertiary)
                            .lineLimit(wraps ? 2 : 1)
                            .minimumScaleFactor(InsightsPageMetrics.tileTitleMinimumScale)
                            .frame(minWidth: 0, idealWidth: wraps ? 0 : nil, maxWidth: .infinity, alignment: .leading)
                    } else {
                        HStack(spacing: TranscriberTheme.spacing6) {
                            GeometryReader { proxy in
                                ZStack(alignment: .leading) {
                                    Capsule().fill(TranscriberTheme.listBorder)
                                    Capsule().fill(TranscriberTheme.textTertiary)
                                        .frame(width: proxy.size.width * badge.progress)
                                }
                            }
                            .frame(height: TranscriberChartMetrics.tierPipSize / 2)
                            Text(AchievementPresentation.progressLine(badge))
                                .font(TranscriberTheme.metadata())
                                .monospacedDigit()
                                .foregroundStyle(TranscriberTheme.textTertiary)
                                .fixedSize()
                        }
                    }
                }
            }
            .padding(TranscriberTheme.spacing12)
            .frame(maxWidth: .infinity, alignment: .leading)
            // Inside the label, so the border and the hover plate fill the cell and a row's tiles match.
            .frame(maxHeight: .infinity)
            // No fill of its own: the card under it has the same one, and the hover plate shows.
            .overlay {
                RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium)
                    .strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: TranscriberTheme.hairline)
            }
            .contentShape(RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium))
        }
        .buttonStyle(.transcriber(.quiet))
        .transcriberPictureState(restingTile?.track == badge.track ? restingTile?.state : nil)
        .help(badge.detail)
        // The tile drops the year and shortens large counts, so VoiceOver reads both in full.
        .accessibilityLabel([badge.title, AchievementPresentation.unlockedLine(badge),
                             AchievementPresentation.progressLine(badge)].compactMap { $0 }.joined(separator: ", "))
        .accessibilityHint("Opens the achievement details")
    }
}
