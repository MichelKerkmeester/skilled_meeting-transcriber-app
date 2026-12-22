// ───────────────────────────────────────────────────────────────
// MODULE: Search Results View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI
import TranscriberCore

private enum SearchTab: String, CaseIterable {
    case dictations = "Dictations"
    case meetings = "Meetings"
}

struct SearchResultsView: View {
    let appState: AppState
    let controller: TranscriberController

    @State private var selectedTab: SearchTab = .dictations

    private var totalCount: Int {
        appState.searchResultDictations.count + appState.searchResultMeetings.count
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            Divider().foregroundStyle(TranscriberTheme.surfaceBorder)

            if totalCount == 0 {
                emptyState
            } else {
                tabContent
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    // MARK: - 1. HEADER WITH TABS

    @ViewBuilder
    private var header: some View {
        HStack(spacing: 0) {
            tabButton(.dictations, count: appState.searchResultDictations.count)
            tabButton(.meetings, count: appState.searchResultMeetings.count)
            Spacer()
            Button {
                controller.clearSearch()
            } label: {
                Text("Clear")
                    .font(TranscriberTheme.callout())
                    .foregroundStyle(TranscriberTheme.accentText)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Clear search")
        }
        .padding(.horizontal, TranscriberTheme.spacing20)
        .padding(.vertical, TranscriberTheme.spacing12)
    }

    @ViewBuilder
    private func tabButton(_ tab: SearchTab, count: Int) -> some View {
        let isSelected = selectedTab == tab
        Button {
            TranscriberMotion.perform { selectedTab = tab }
        } label: {
            HStack(spacing: TranscriberTheme.spacing6) {
                Text(tab.rawValue)
                    .font(TranscriberTheme.callout())
                    .foregroundStyle(isSelected ? TranscriberTheme.textPrimary : TranscriberTheme.textTertiary)
                Text("\(count)")
                    .font(TranscriberTheme.metadata())
                    .foregroundStyle(isSelected ? TranscriberTheme.accentText : TranscriberTheme.textTertiary)
                    .padding(.horizontal, TranscriberTheme.spacing6)
                    .padding(.vertical, TranscriberTheme.spacing2)
                    .background(isSelected ? TranscriberTheme.accentSubtle : TranscriberTheme.backgroundRaised)
                    .clipShape(Capsule())
            }
            .padding(.horizontal, TranscriberTheme.spacing12)
            .padding(.vertical, TranscriberTheme.spacing8)
            .background(isSelected ? TranscriberTheme.backgroundHover : Color.clear)
            .clipShape(RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall))
            // An unselected tab has a clear fill, which would leave its padding unclickable.
            .contentShape(RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    // MARK: - 2. TAB CONTENT

    @ViewBuilder
    private var tabContent: some View {
        switch selectedTab {
        case .dictations:
            if appState.searchResultDictations.isEmpty {
                noResultsForTab("dictations")
            } else {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 0) {
                        ForEach(appState.searchResultDictations) { record in
                            SearchDictationRow(
                                record: record,
                                query: appState.searchQuery,
                                onCopy: {
                                    NSPasteboard.general.clearContents()
                                    NSPasteboard.general.setString(record.rawText, forType: .string)
                                },
                                onCopyTrace: record.computerUseTrace == nil ? nil : {
                                    NSPasteboard.general.clearContents()
                                    NSPasteboard.general.setString(
                                        ComputerUseTraceFormatter.debugText(for: record),
                                        forType: .string
                                    )
                                }
                            )
                        }
                    }
                    .padding(.vertical, TranscriberTheme.spacing8)
                }
            }
        case .meetings:
            if appState.searchResultMeetings.isEmpty {
                noResultsForTab("meetings")
            } else {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 0) {
                        ForEach(appState.searchResultMeetings) { record in
                            SearchMeetingRow(record: record, query: appState.searchQuery) {
                                controller.showMeetingDocument(id: record.id)
                            }
                        }
                    }
                    .padding(.vertical, TranscriberTheme.spacing8)
                }
            }
        }
    }

    // MARK: - 3. EMPTY STATES

    private var emptyState: some View {
        TranscriberEmptyState(symbol: "magnifyingglass", title: "No results for \"\(appState.searchQuery)\"")
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    @ViewBuilder
    private func noResultsForTab(_ name: String) -> some View {
        VStack(spacing: TranscriberTheme.spacing8) {
            Text("No matching \(name)")
                .font(TranscriberTheme.body())
                .foregroundStyle(TranscriberTheme.textSecondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - 4. DICTATION ROW

private struct SearchDictationRow: View {
    let record: DictationRecord
    let query: String
    let onCopy: () -> Void
    var onCopyTrace: (() -> Void)? = nil

    @State private var isHovered = false

    var body: some View {
        let terms = TranscriberSearchHighlightLogic.terms(in: query)
        HStack(alignment: .top, spacing: TranscriberTheme.spacing12) {
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing4) {
                Text(MeetingBrowserLogic.formatStartTime(record.timestamp))
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textTertiary)
                Text(TranscriberSearchHighlightLogic.attributed(
                    GlobalSearchMatchText.excerptWindow(record.rawText, terms: terms),
                    terms: terms, font: TranscriberTheme.callout()))
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .font(TranscriberTheme.callout())
                    .lineLimit(3)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            if let targetAppName = record.targetAppName {
                TargetApplicationIconView(
                    appName: targetAppName,
                    bundleIdentifier: record.targetAppBundleID,
                    size: rem(18)
                )
            }

            HStack(spacing: TranscriberTheme.spacing2) {
                if record.computerUseTrace != nil, let onCopyTrace {
                    Button(action: onCopyTrace) {
                        TranscriberIcon(.clipboardText, size: TranscriberTheme.glyphSmall)
                            .foregroundStyle(TranscriberTheme.textTertiary)
                            .frame(width: rem(28), height: rem(28))
                    }
                    .buttonStyle(.transcriber(.quiet))
                    .help("Copy CUA trace")
                }

                Button(action: onCopy) {
                    TranscriberIcon(.copy, size: TranscriberTheme.glyphSmall)
                        .foregroundStyle(TranscriberTheme.textTertiary)
                        .frame(width: rem(28), height: rem(28))
                }
                .buttonStyle(.transcriber(.quiet))
                .help("Copy")
                .accessibilityLabel("Copy")
            }
            .opacity(isHovered ? 1 : 0)
        }
        .padding(.horizontal, TranscriberTheme.spacing20)
        .padding(.vertical, TranscriberTheme.spacing12)
        .background(isHovered ? TranscriberTheme.backgroundHover : Color.clear)
        .contentShape(Rectangle())
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.15)) { isHovered = hovering }
        }
        .onTapGesture(perform: onCopy)
    }

}

// MARK: - 5. MEETING ROW

private struct SearchMeetingRow: View {
    let record: MeetingRecord
    let query: String
    let onSelect: () -> Void

    @State private var isHovered = false

    var body: some View {
        let terms = TranscriberSearchHighlightLogic.terms(in: query)
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing4) {
            Text(TranscriberSearchHighlightLogic.attributed(record.title, terms: terms, font: TranscriberTheme.headline()))
                .font(TranscriberTheme.headline())
                .foregroundStyle(TranscriberTheme.textPrimary)
                .lineLimit(1)
            HStack(spacing: TranscriberTheme.spacing8) {
                Text(MeetingBrowserLogic.formatStartTime(record.startTime))
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textTertiary)
                Text("\u{2022}")
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textTertiary)
                Text(formatDuration(record.durationSeconds))
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textTertiary)
            }
            let matchField = bestMatchField()
            if !matchField.isEmpty {
                Text(TranscriberSearchHighlightLogic.attributed(
                    GlobalSearchMatchText.excerptWindow(matchField, terms: terms),
                    terms: terms, font: TranscriberTheme.callout()))
                    .font(TranscriberTheme.callout())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .lineLimit(2)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, TranscriberTheme.spacing20)
        .padding(.vertical, TranscriberTheme.spacing12)
        .background(isHovered ? TranscriberTheme.backgroundHover : Color.clear)
        .contentShape(Rectangle())
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.15)) { isHovered = hovering }
        }
        .onTapGesture(perform: onSelect)
    }

    private func bestMatchField() -> String {
        let q = query.lowercased()
        if record.title.lowercased().contains(q) {
            return MeetingPreviewText.plainText(
                from: record.formattedNotes.isEmpty ? record.rawTranscript : record.formattedNotes
            )
        }
        if record.formattedNotes.lowercased().contains(q) {
            return MeetingPreviewText.plainText(from: record.formattedNotes)
        }
        if record.rawTranscript.lowercased().contains(q) {
            return MeetingPreviewText.plainText(from: record.rawTranscript)
        }
        return ""
    }

    private func formatDuration(_ seconds: Double) -> String {
        let rounded = Int(seconds.rounded())
        if rounded < 60 { return "\(rounded)s" }
        let m = rounded / 60
        let s = rounded % 60
        if m < 60 { return s > 0 ? "\(m)m \(s)s" : "\(m)m" }
        let h = m / 60
        let rm = m % 60
        return rm > 0 ? "\(h)h \(rm)m" : "\(h)h"
    }
}

// MARK: - 6. SHARED HIGHLIGHT
// Search results draw their matches through the shared TranscriberSearchHighlight logic, so a match
// reads the same here as in global search and every other list.
