// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Chat Citation View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI
import TranscriberCore

struct MeetingChatDocumentTarget {
    let citation: MeetingChatCitation
    let sessionID: UUID
    var showsTranscript: Bool { citation.kind == .transcript }
    func locate(in text: String) -> NSRange? {
        let ns = text as NSString; let range = citation.range.nsRange
        if range.location >= 0, range.length >= 0, range.location <= ns.length, range.length <= ns.length - range.location,
           ns.substring(with: range) == citation.excerpt { return range }
        let found = ns.range(of: citation.excerpt)
        return found.location == NSNotFound ? nil : found
    }
    static func transcriptMessageID(in text: String, range: NSRange) -> Int? {
        guard range.location >= 0, range.location < (text as NSString).length else { return nil }
        var nextID = 0
        var result: Int?
        text.enumerateSubstrings(in: text.startIndex..<text.endIndex, options: .byLines) { line, lineRange, _, _ in
            guard let line, !line.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
            let original = NSRange(lineRange, in: text)
            if range.location >= original.location && range.location < original.location + original.length { result = nextID }
            nextID += 1
        }
        return result
    }
}

struct MeetingChatCitationView: View {
    /// The popover over an answer, the room for its excerpt and the excerpt's line gap.
    private static let popoverWidth: CGFloat = 440
    private static let excerptMaximumHeight: CGFloat = 300
    private static let excerptLineSpacing: CGFloat = 5

    let citation: MeetingChatCitation
    let coordinator: MeetingChatCoordinator
    let onOpen: () -> Void
    var follow: SpeakerSourcesFollow = { await SpeakerNameCitationText.followShownExcerpts(for: $0, databaseURL: $1, apply: $2) }
    @State private var checked = false
    @State private var available = false
    @State private var changed = false
    @State private var shownExcerpt: String?
    var body: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing12) {
            Label { Text(citation.kind.label) } icon: { TranscriberIcon(.fileText, size: TranscriberTheme.glyphSmall) }
                .font(TranscriberTheme.font(.caption).weight(.medium)).foregroundStyle(TranscriberTheme.textSecondary)
            Text(citation.title).font(TranscriberTheme.title3())
            Text("\(citation.startDate.formatted(date: .abbreviated, time: .shortened)) · \(citation.kind.label)\(citation.timestamp.map { " · \($0)" } ?? "")")
                .font(TranscriberTheme.caption()).foregroundStyle(TranscriberTheme.textSecondary)
            ScrollView {
                Text(shownExcerpt ?? citation.excerpt).font(TranscriberTheme.reading()).lineSpacing(rem(Self.excerptLineSpacing)).textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading).padding(TranscriberTheme.spacing12)
            }.frame(maxHeight: rem(Self.excerptMaximumHeight)).background(TranscriberTheme.backgroundDeep, in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium))
            if changed { Text("This source changed since the answer was written.").font(TranscriberTheme.font(.caption)).foregroundStyle(TranscriberTheme.warningText) }
            if checked && !available { Text("This source is no longer available.").font(TranscriberTheme.font(.caption)) }
            Button(action: onOpen) {
                Label { Text("Open in meeting") } icon: { TranscriberIcon(.arrowUpRight, size: TranscriberTheme.glyphSmall) }
                    .font(TranscriberTheme.captionMedium())
                    .padding(.horizontal, rem(TranscriberControlSize.regular.sidePadding))
            }.buttonStyle(.transcriber(.primary, size: .regular)).disabled(!available).accessibilityIdentifier("meeting-chat-open-source")
        }
        .padding(TranscriberTheme.spacing20).frame(width: rem(Self.popoverWidth))
        .task(id: "\(citation.id)|\(coordinator.sourceMutationVersion)") {
            let source = await coordinator.source(citation.meetingID)
            available = source != nil; changed = source?.revision != citation.revision; checked = true
            await follow([citation], coordinator.store.databaseURL) { shownExcerpt = $0[citation.sourceKey] }
        }
    }
}

/// Preserve answer citation numbers while grouping repeated references to one meeting.
struct MeetingChatSourceGroup: Identifiable {
    struct Passage: Identifiable {
        let number: Int
        let citation: MeetingChatCitation
        var id: String { citation.sourceKey }
        var preview: String { preview(showing: nil) }
        /// One line of the shown excerpt, or of the stored one.
        func preview(showing shown: String?) -> String {
            (shown ?? citation.excerpt).split(whereSeparator: \.isWhitespace).joined(separator: " ")
        }
    }
    let id: Int64
    let title: String
    let startDate: Date
    var passages: [Passage]

    static func grouped(_ citations: [MeetingChatCitation]) -> [Self] {
        var groups: [Self] = []
        var indices: [Int64: Int] = [:]
        for (index, citation) in citations.enumerated() {
            let passage = Passage(number: index + 1, citation: citation)
            if let groupIndex = indices[citation.meetingID] {
                groups[groupIndex].passages.append(passage)
            } else {
                indices[citation.meetingID] = groups.count
                groups.append(.init(id: citation.meetingID, title: citation.title, startDate: citation.startDate, passages: [passage]))
            }
        }
        return groups
    }
    static func label(for citations: [MeetingChatCitation]) -> String {
        let meetings = Set(citations.map(\.meetingID)).count
        return "\(meetings) meeting\(meetings == 1 ? "" : "s") · \(citations.count) passage\(citations.count == 1 ? "" : "s")"
    }
}

/// Keeps the shown excerpts of an open sources list current until its task ends.
typealias SpeakerSourcesFollow = @MainActor ([MeetingChatCitation], URL, @MainActor ([String: String]) -> Void) async -> Void

struct MeetingChatSourcesView: View {
    let citations: [MeetingChatCitation]
    var databaseURL: URL? = nil
    let onSelect: (MeetingChatCitation) -> Void
    var initiallyExpanded = false
    var follow: SpeakerSourcesFollow = { await SpeakerNameCitationText.followShownExcerpts(for: $0, databaseURL: $1, apply: $2) }
    @State private var shownExcerpts: [String: String] = [:]

    var body: some View {
        TranscriberDisclosure(title: MeetingChatSourceGroup.label(for: citations), icon: .bookOpen, initiallyExpanded: initiallyExpanded) {
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing12) {
                ForEach(MeetingChatSourceGroup.grouped(citations)) { group in
                    VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
                        HStack(alignment: .firstTextBaseline, spacing: TranscriberTheme.spacing8) {
                            TranscriberIcon(.fileText, size: TranscriberTheme.glyphMedium).foregroundStyle(TranscriberTheme.textSecondary)
                            Text(group.title).font(TranscriberTheme.font(.callout).weight(.medium)).lineLimit(2)
                            Spacer(minLength: 0)
                            Text(group.startDate, format: .dateTime.month(.abbreviated).day().year())
                                .font(TranscriberTheme.font(.caption2)).foregroundStyle(TranscriberTheme.textSecondary).fixedSize()
                        }
                        ForEach(group.passages) { passage in
                            let preview = passage.preview(showing: shownExcerpts[passage.citation.sourceKey])
                            TranscriberSourcePassage(number: passage.number,
                                metadata: passage.citation.kind.label + (passage.citation.timestamp.map { " · \($0)" } ?? ""),
                                preview: preview,
                                action: { onSelect(passage.citation) })
                                .help("Read passage \(passage.number) from \(group.title)")
                                .accessibilityLabel("Passage \(passage.number), \(passage.citation.kind.label)\(passage.citation.timestamp.map { ", \($0)" } ?? ""): \(preview)")
                                .accessibilityIdentifier("meeting-chat-passage-\(passage.citation.sourceKey)")
                        }
                    }
                }
            }.padding(.top, TranscriberTheme.spacing8)
                .task(id: citations.map(\.sourceKey).joined(separator: "|")) {
                    guard let databaseURL else { return }
                    await follow(citations, databaseURL) { shownExcerpts = $0 }
                }
        }
    }
}
