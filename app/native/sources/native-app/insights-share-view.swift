// ───────────────────────────────────────────────────────────────
// MODULE: Insights Share View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import TranscriberCore
import SwiftUI
import UniformTypeIdentifiers

// MARK: - 1. SHARE CONTENT
/// The aggregate-only text the Save image PNG carries. Built from the snapshot's totals, streaks
/// and app names and anonymous meeting type ranks, so no transcript, person, template name,
/// meeting title or address can reach it.
struct InsightsShareContent: Equatable {
    struct Stat: Equatable {
        let label: String
        let value: String
        let caption: String
    }

    struct BreakdownRow: Equatable {
        let name: String
        let detail: String
    }

    let rangeLabel: String
    let stats: [Stat]
    let streaks: [Stat]
    let apps: [BreakdownRow]
    let meetingTypes: [BreakdownRow]

    var textLines: [String] {
        [rangeLabel]
            + stats.map { "\($0.label) \($0.value) \($0.caption)" }
            + streaks.map { "\($0.label) \($0.value)" }
            + apps.map { "\($0.name) \($0.detail)" }
            + meetingTypes.map { "\($0.name) \($0.detail)" }
    }

    static func make(snapshot: InsightsSnapshot, rangeLabel: String) -> InsightsShareContent {
        let selected = snapshot.selected
        let stats = [
            Stat(label: "Words dictated", value: selected.dictationWords.formatted(),
                 caption: selected.dictationSessions == 1 ? "1 session" : "\(selected.dictationSessions.formatted()) sessions"),
            Stat(label: "Words transcribed", value: selected.meetingWords.formatted(),
                 caption: selected.meetings == 0 ? "No meetings yet" : "In meetings"),
            Stat(label: "Meetings", value: selected.meetings.formatted(),
                 caption: TranscriberDateFormatting.durationText(selected.meetingDurationSeconds)),
            Stat(label: "Dictation pace", value: "\(Int(selected.averageWPM.rounded()))",
                 caption: "Words per minute"),
        ]
        let streaks = [
            Stat(label: "Current streak", value: TranscriberDateFormatting.dayCount(snapshot.currentStreakDays), caption: ""),
            Stat(label: "All-time best", value: TranscriberDateFormatting.dayCount(snapshot.longestStreakDays), caption: ""),
        ]
        let apps = snapshot.appUsage.prefix(5).map { row in
            BreakdownRow(name: row.name, detail: "\(row.sessions.formatted()) sessions")
        }
        // Template names are user-edited free text and can hold a person's name, so the exported
        // card ranks meeting types anonymously and never writes the names.
        let types = snapshot.meetingTypeUsage.prefix(5).enumerated().map { index, row in
            BreakdownRow(name: "Type \(index + 1)", detail: "\(row.sessions.formatted()) meetings")
        }
        return InsightsShareContent(rangeLabel: rangeLabel, stats: stats, streaks: streaks, apps: Array(apps), meetingTypes: Array(types))
    }
}

// MARK: - 2. SHARE SAVE RESULT
enum InsightsShareSaveResult: Equatable, Sendable {
    case saved
    case failed(String)
}

// MARK: - 3. SHARE FILE WRITER
enum InsightsShareFileWriter {
    static func write(_ png: Data, to url: URL) -> InsightsShareSaveResult {
        do {
            try png.write(to: url, options: .atomic)
            return .saved
        } catch {
            return .failed(error.localizedDescription)
        }
    }
}

// MARK: - 4. SHARE RENDERER
/// Draws the local Save image PNG at one fixed size in points, independent of the window zoom.
@MainActor
enum InsightsShareRenderer {
    static let size = CGSize(width: 1200, height: 630)

    static func content(snapshot: InsightsSnapshot, rangeLabel: String) -> InsightsShareContent {
        InsightsShareContent.make(snapshot: snapshot, rangeLabel: rangeLabel)
    }

    static func render(snapshot: InsightsSnapshot, rangeLabel: String) -> NSImage? {
        AppFonts.registerForRenderingIfNeeded()
        let card = InsightsShareContent.make(snapshot: snapshot, rangeLabel: rangeLabel)
        let renderer = ImageRenderer(
            content: InsightsShareCard(content: card, showsNumbers: true)
                .frame(width: size.width, height: size.height)
        )
        renderer.scale = 1
        renderer.isOpaque = true
        return renderer.nsImage
    }

    static func renderTemplate() -> NSImage? {
        AppFonts.registerForRenderingIfNeeded()
        let emptyTotals = InsightsTotals(dictationWords: 0, dictationSessions: 0, meetingWords: 0, meetings: 0, averageWPM: 0)
        let snapshot = InsightsSnapshot(
            range: .twelveMonths,
            generatedAt: Date(),
            lifetime: emptyTotals,
            selected: emptyTotals,
            dailyActivity: [],
            currentStreakDays: 0,
            longestStreakDays: 0,
            activeDaysInRange: 0,
            dictationWords: [],
            meetingWords: []
        )
        let card = InsightsShareContent.make(snapshot: snapshot, rangeLabel: "YOUR RANGE")
        let renderer = ImageRenderer(
            content: InsightsShareCard(content: card, showsNumbers: false)
                .frame(width: size.width, height: size.height)
        )
        renderer.scale = 1
        renderer.isOpaque = true
        return renderer.nsImage
    }

    nonisolated static func pngData(for image: NSImage) -> Data? {
        guard let tiff = image.tiffRepresentation,
              let representation = NSBitmapImageRep(data: tiff) else { return nil }
        return representation.representation(using: .png, properties: [.compressionFactor: 0.82])
    }
}

// MARK: - 5. SHARE CARD METRICS
/// Fixed points for the exported card, which never follows the window zoom.
enum InsightsShareMetrics {
    static let padding: CGFloat = 48
    static let corner: CGFloat = 14
    static let headerGap: CGFloat = 26
    static let sectionGap: CGFloat = 22
    static let cellGap: CGFloat = 16
    static let cellPadding: CGFloat = 20
    static let titleSize: CGFloat = 30
    static let eyebrowSize: CGFloat = 13
    static let labelSize: CGFloat = 13
    static let valueSize: CGFloat = 34
    static let captionSize: CGFloat = 12
    static let footerSize: CGFloat = 13
    static let markSize: CGFloat = 15
}

// MARK: - 6. SHARE CARD
/// The aggregate activity card drawn into the exported PNG: the range, the period totals, the
/// streaks and the aggregate breakdown names, with the private-by-design footer.
private struct InsightsShareCard: View {
    let content: InsightsShareContent
    let showsNumbers: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: InsightsShareMetrics.sectionGap) {
            header
            statsRow
            HStack(alignment: .top, spacing: InsightsShareMetrics.cellGap) {
                streaksCard
                breakdownCard(title: "Dictations by app", rows: content.apps, empty: "No dictations in this period")
                breakdownCard(title: "Meetings by type", rows: content.meetingTypes, empty: "No completed meetings")
            }
            Spacer(minLength: 0)
            footer
        }
        .padding(InsightsShareMetrics.padding)
        .frame(width: InsightsShareRenderer.size.width, height: InsightsShareRenderer.size.height, alignment: .topLeading)
        .background(TranscriberTheme.backgroundBase)
        .environment(\.colorScheme, .dark)
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing6) {
                Text(content.rangeLabel.uppercased())
                    .font(TranscriberTheme.fixed.font(size: InsightsShareMetrics.eyebrowSize, weight: .semibold))
                    .tracking(1.6)
                    .foregroundStyle(TranscriberTheme.textTertiary)
                Text("Activity summary")
                    .font(TranscriberTheme.fixed.font(size: InsightsShareMetrics.titleSize, weight: .semibold))
                    .foregroundStyle(TranscriberTheme.textPrimary)
            }
            Spacer()
            Text(AppIdentity.displayName)
                .font(TranscriberTheme.fixed.font(size: InsightsShareMetrics.markSize, weight: .semibold))
                .foregroundStyle(TranscriberTheme.textSecondary)
                .padding(.horizontal, TranscriberTheme.spacing12)
                .padding(.vertical, TranscriberTheme.spacing6)
                .background(TranscriberTheme.backgroundRaised, in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium))
                .overlay {
                    RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium)
                        .strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: TranscriberTheme.hairline)
                }
        }
    }

    private var statsRow: some View {
        HStack(spacing: 0) {
            ForEach(Array(content.stats.enumerated()), id: \.offset) { index, stat in
                VStack(alignment: .leading, spacing: TranscriberTheme.spacing6) {
                    Text(stat.label)
                        .font(TranscriberTheme.fixed.font(size: InsightsShareMetrics.labelSize, weight: .medium))
                        .foregroundStyle(TranscriberTheme.textSecondary)
                    Text(showsNumbers ? stat.value : "—")
                        .font(TranscriberTheme.fixed.font(size: InsightsShareMetrics.valueSize, weight: .semibold))
                        .monospacedDigit()
                        .foregroundStyle(TranscriberTheme.textPrimary)
                    Text(stat.caption)
                        .font(TranscriberTheme.fixed.font(size: InsightsShareMetrics.captionSize, weight: .medium))
                        .foregroundStyle(TranscriberTheme.textTertiary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.leading, index == 0 ? 0 : InsightsShareMetrics.cellPadding)
                .overlay(alignment: .leading) {
                    if index > 0 {
                        Rectangle().fill(TranscriberTheme.listBorder).frame(width: 1)
                    }
                }
            }
        }
        .padding(InsightsShareMetrics.cellPadding)
        .background(TranscriberTheme.backgroundRaised, in: RoundedRectangle(cornerRadius: InsightsShareMetrics.corner))
        .overlay {
            RoundedRectangle(cornerRadius: InsightsShareMetrics.corner)
                .strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: TranscriberTheme.hairline)
        }
    }

    private var streaksCard: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing12) {
            Text("Dictation streaks")
                .font(TranscriberTheme.fixed.font(size: InsightsShareMetrics.labelSize, weight: .semibold))
                .foregroundStyle(TranscriberTheme.textPrimary)
            ForEach(Array(content.streaks.enumerated()), id: \.offset) { _, stat in
                HStack {
                    Text(stat.label)
                        .font(TranscriberTheme.fixed.font(size: InsightsShareMetrics.captionSize, weight: .medium))
                        .foregroundStyle(TranscriberTheme.textSecondary)
                    Spacer()
                    Text(showsNumbers ? stat.value : "—")
                        .font(TranscriberTheme.fixed.font(size: InsightsShareMetrics.captionSize, weight: .semibold))
                        .monospacedDigit()
                        .foregroundStyle(TranscriberTheme.textPrimary)
                }
            }
        }
        .padding(InsightsShareMetrics.cellPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(TranscriberTheme.backgroundRaised, in: RoundedRectangle(cornerRadius: InsightsShareMetrics.corner))
        .overlay {
            RoundedRectangle(cornerRadius: InsightsShareMetrics.corner)
                .strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: TranscriberTheme.hairline)
        }
    }

    private func breakdownCard(title: String, rows: [InsightsShareContent.BreakdownRow], empty: String) -> some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
            Text(title)
                .font(TranscriberTheme.fixed.font(size: InsightsShareMetrics.labelSize, weight: .semibold))
                .foregroundStyle(TranscriberTheme.textPrimary)
            if rows.isEmpty {
                Text(empty)
                    .font(TranscriberTheme.fixed.font(size: InsightsShareMetrics.captionSize, weight: .medium))
                    .foregroundStyle(TranscriberTheme.textSecondary)
            } else {
                ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                    HStack {
                        Text(row.name)
                            .font(TranscriberTheme.fixed.font(size: InsightsShareMetrics.captionSize, weight: .medium))
                            .foregroundStyle(TranscriberTheme.textPrimary)
                            .lineLimit(1)
                        Spacer()
                        Text(row.detail)
                            .font(TranscriberTheme.fixed.font(size: InsightsShareMetrics.captionSize, weight: .medium))
                            .monospacedDigit()
                            .foregroundStyle(TranscriberTheme.textSecondary)
                    }
                }
            }
        }
        .padding(InsightsShareMetrics.cellPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(TranscriberTheme.backgroundRaised, in: RoundedRectangle(cornerRadius: InsightsShareMetrics.corner))
        .overlay {
            RoundedRectangle(cornerRadius: InsightsShareMetrics.corner)
                .strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: TranscriberTheme.hairline)
        }
    }

    private var footer: some View {
        HStack {
            Text("Private by design. Made on this Mac.")
                .font(TranscriberTheme.fixed.font(size: InsightsShareMetrics.footerSize, weight: .medium))
                .foregroundStyle(TranscriberTheme.textSecondary)
            Spacer()
            Text(AppIdentity.repositoryURL.absoluteString)
                .font(TranscriberTheme.fixed.font(size: InsightsShareMetrics.footerSize, weight: .medium))
                .foregroundStyle(TranscriberTheme.accentText)
        }
    }
}
