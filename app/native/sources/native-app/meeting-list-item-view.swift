// ───────────────────────────────────────────────────────────────
// MODULE: Meeting List Item View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI
import TranscriberCore

struct MeetingListItemView: View {
    let record: MeetingRecord
    let isSelected: Bool
    let hasFollowUps: Bool
    /// Changes when the system locale does, so the row redraws its formatted date without losing its @State.
    let localeVersion: Int
    let folders: [MeetingFolder]
    let browsedFolderID: Int64?
    private let folderByID: [Int64: MeetingFolder]
    private let folderIDsWithChildren: Set<Int64>
    let onSelect: () -> Void
    let onMove: (Int64?) -> Void
    let onCreateFolderAndMove: ((String) -> Void)?
    let onDelete: (() -> Void)?
    @State private var isHovering = false
    /// Delete is revealed by hover or keyboard focus, never left invisible but focused.
    @FocusState private var isDeleteFocused: Bool
    @State private var showDeleteConfirmation = false
    @State private var showFolderPopover = false
    @State private var showNewFolderPrompt = false
    @State private var newFolderName = ""

    init(
        record: MeetingRecord,
        isSelected: Bool,
        hasFollowUps: Bool,
        localeVersion: Int = 0,
        folders: [MeetingFolder],
        browsedFolderID: Int64? = nil,
        onSelect: @escaping () -> Void,
        onMove: @escaping (Int64?) -> Void,
        onCreateFolderAndMove: ((String) -> Void)?,
        onDelete: (() -> Void)?
    ) {
        self.record = record
        self.isSelected = isSelected
        self.hasFollowUps = hasFollowUps
        self.localeVersion = localeVersion
        self.folders = folders
        self.browsedFolderID = browsedFolderID
        self.folderByID = Dictionary(uniqueKeysWithValues: folders.map { ($0.id, $0) })
        self.folderIDsWithChildren = Set(folders.compactMap(\.parentID))
        self.onSelect = onSelect
        self.onMove = onMove
        self.onCreateFolderAndMove = onCreateFolderAndMove
        self.onDelete = onDelete
    }

    private var currentFolderName: String? {
        guard let fid = record.folderID, fid != browsedFolderID else { return nil }
        guard let folder = folderByID[fid] else { return nil }
        // Build breadcrumb path: "Grandparent / Parent / Folder"
        var parts: [String] = [folder.name]
        var current = folder.parentID
        var seen: Set<Int64> = [folder.id]
        while let pid = current, let parent = folderByID[pid], seen.insert(pid).inserted {
            parts.insert(parent.name, at: 0)
            current = parent.parentID
        }
        return parts.joined(separator: " / ")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
            HStack(alignment: .top) {
                // The row keeps its tap gesture because it hosts the folder and delete buttons;
                // the title is its keyboard and VoiceOver entry point.
                Text(record.title)
                    .font(TranscriberTheme.headline())
                    .foregroundStyle(TranscriberTheme.textPrimary)
                    .lineLimit(2)
                    .transcriberRowActivation(isSelected: isSelected, action: onSelect)
                    .accessibilityHint("Open meeting")

                Spacer(minLength: rem(4))

                HStack(spacing: TranscriberTheme.spacing6) {
                    relationshipIndicators
                    if !folders.isEmpty {
                        folderMenuButton
                    }
                    if onDelete != nil {
                        deleteButton
                    }
                }
            }

            HStack(spacing: TranscriberTheme.spacing4) {
                if record.status != .completed {
                    statusBadge
                    Text("\u{2022}")
                        .font(TranscriberTheme.caption())
                        .foregroundStyle(TranscriberTheme.textTertiary)
                }
                Text(formatMeta())
                    .font(TranscriberTheme.caption())
                    .monospacedDigit()
                    .foregroundStyle(TranscriberTheme.textSecondary)

                if let sourceIndicator = sourceIndicator {
                    sourceIndicator
                }

                // Current folder badge
                if let name = currentFolderName {
                    Text("\u{2022}")
                        .font(TranscriberTheme.caption())
                        .foregroundStyle(TranscriberTheme.textTertiary)
                    HStack(spacing: MeetingListItemMetrics.folderBadgeSpacing) {
                        TranscriberIcon(.folderSimple, size: TranscriberTheme.glyphSmall)
                        Text(name)
                            .font(TranscriberTheme.caption())
                    }
                    .foregroundStyle(TranscriberTheme.accentText)
                }
            }

            Text(previewText())
                .font(TranscriberTheme.body())
                .foregroundStyle(TranscriberTheme.textSecondary)
                .lineLimit(2)
        }
        .padding(TranscriberTheme.spacing16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(isSelected ? TranscriberTheme.accentSubtle : (isHovering ? TranscriberTheme.backgroundHover : Color.clear))
        .clipShape(RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall))
        .transcriberSelectionOutline(isSelected)
        .overlay(alignment: .bottom) {
            Rectangle().fill(TranscriberTheme.surfaceBorder).frame(height: 1)
                .padding(.horizontal, TranscriberTheme.spacing16)
        }
        .contentShape(Rectangle())
        .onTapGesture(perform: onSelect)
        .onHover { isHovering = $0 }
        .alert(MeetingDeleteCopy.title, isPresented: $showDeleteConfirmation) {
            Button(MeetingDeleteCopy.button, role: .destructive) { onDelete?() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text(MeetingDeleteCopy.message(meetingTitle: record.title))
        }
    }

    // MARK: - 1. FOLDER MENU BUTTON

    @ViewBuilder
    private var relationshipIndicators: some View {
        if record.followUpToID != nil || hasFollowUps {
            HStack(spacing: TranscriberTheme.spacing4) {
                if record.followUpToID != nil {
                    relationshipIcon(
                        "arrow.turn.down.right",
                        help: "Follow-up meeting"
                    )
                }
                if hasFollowUps {
                    relationshipIcon(
                        "arrow.triangle.branch",
                        help: "Has follow-up meetings"
                    )
                }
            }
        }
    }

    private func relationshipIcon(_ systemName: String, help: String) -> some View {
        TranscriberStoredIcon(symbol: systemName, size: TranscriberTheme.glyphSmall, label: help)
            .foregroundStyle(TranscriberTheme.accentText)
            .frame(width: rem(28), height: rem(28))
            .help(help)
    }

    private func folderBreadcrumb(_ folder: MeetingFolder) -> String {
        var parts: [String] = [folder.name]
        var current = folder.parentID
        var seen: Set<Int64> = [folder.id]
        while let pid = current, let parent = folderByID[pid], seen.insert(pid).inserted {
            parts.insert(parent.name, at: 0)
            current = parent.parentID
        }
        return parts.joined(separator: " / ")
    }

    @ViewBuilder
    private var folderMenuButton: some View {
        TranscriberMenuTrigger(itemID: "meeting-row.folder.\(record.id)",
                          title: "Move \(record.title) to folder",
                          sections: folderRowSections(), keepsSectionTitles: true,
                          placeholder: "Search folders…", emptyMessage: "No matching folders",
                          help: "Move to folder", kind: .quiet) {
            TranscriberIcon((record.folderID != nil) ? .folderSimple : .folderSimplePlus, size: TranscriberTheme.glyphSmall, weight: (record.folderID != nil) ? .state : .line)
                .foregroundStyle(
                    record.folderID != nil
                        ? TranscriberTheme.accentText
                        : (isHovering ? TranscriberTheme.textSecondary : TranscriberTheme.textTertiary)
                )
                .frame(width: rem(28), height: rem(28))
        }
        .fixedSize()
        .alert("New Folder", isPresented: $showNewFolderPrompt) {
            TextField("Folder name", text: $newFolderName)
            Button("Create") {
                let trimmed = newFolderName.trimmingCharacters(in: .whitespacesAndNewlines)
                if !trimmed.isEmpty {
                    onCreateFolderAndMove?(trimmed)
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Create a new folder and move this meeting into it.")
        }
    }

    private func folderRowSections() -> [TranscriberActionSection] {
        TranscriberFolderSections.sections(idPrefix: "meeting-row-folder", folders: folders,
                                      selected: record.folderID, onPick: { folderID, _ in
            onMove(folderID)
        }, onNewFolder: onCreateFolderAndMove == nil ? nil : {
            newFolderName = ""
            showNewFolderPrompt = true
        })
    }

    @ViewBuilder
    private var deleteButton: some View {
        let isRevealed = isHovering || isDeleteFocused
        Button {
            showDeleteConfirmation = true
        } label: {
            TranscriberIcon(.trash, size: TranscriberTheme.glyphSmall)
                .foregroundStyle(isRevealed ? TranscriberTheme.destructiveText : TranscriberTheme.textTertiary)
                .frame(width: rem(28), height: rem(28))
        }
        .buttonStyle(.transcriber(.quiet))
        .focused($isDeleteFocused)
        .opacity(isRevealed ? 1 : 0)
        .help("Delete meeting")
        .accessibilityLabel("Delete \(record.title)")
    }

    // MARK: - 2. FORMATTING

    private var statusBadge: some View {
        TranscriberBadge(text: record.status.displayLabel, tone: record.status.badgeTone)
    }

    private var sourceIndicator: AnyView? {
        if record.source == .granolaImport,
           let browsedFolderID, folderByID[browsedFolderID]?.name == "Granola" { return nil }
        if let label = SyncOriginDisplay.badgeLabel(forMeetingSource: record.source) {
            return AnyView(SyncOriginBadge(label: label, help: SyncOriginDisplay.help(forMeetingSource: record.source)))
        }
        if isImportedAudio {
            return AnyView(sourceBadge(icon: "square.and.arrow.down", label: "Imported", help: "Imported audio"))
        }
        if hasSavedRecording {
            return AnyView(sourceBadge(icon: "waveform", label: "Recording", help: "Saved recording available"))
        }
        return nil
    }

    private var isImportedAudio: Bool {
        record.source == .audioImport || hasLegacyImportedRecordingPath
    }

    private var hasLegacyImportedRecordingPath: Bool {
        guard let savedRecordingPath = record.savedRecordingPath else { return false }
        let filename = URL(fileURLWithPath: savedRecordingPath).lastPathComponent
        let pattern = #"^\d{4}-\d{2}-\d{2}T\d{2}-\d{2}-\d{2}_.+_[0-9A-Fa-f]{8}\.wav$"#
        return filename.range(of: pattern, options: .regularExpression) != nil
    }

    private var hasSavedRecording: Bool {
        guard let savedRecordingPath = record.savedRecordingPath else { return false }
        return !savedRecordingPath.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private func sourceBadge(icon: String, label: String, help: String) -> some View {
        TranscriberBadge(
            text: label,
            tone: isImportedAudio ? .accent : .neutral,
            symbol: icon
        )
        .help(help)
        .accessibilityLabel(help)
    }

    private func formatMeta() -> String {
        let time = MeetingBrowserLogic.formatStartTime(record.startTime)
        if record.source == .granolaImport { return "Created \(time)" }
        let duration = formatDuration(record.durationSeconds)
        return "\(time)  \u{2022}  \(duration)"
    }

    private func formatDuration(_ seconds: Double) -> String {
        let rounded = Int(seconds.rounded())
        if rounded >= 3600 {
            return "\(rounded / 3600)h \((rounded % 3600) / 60)m"
        }
        if rounded >= 60 {
            let m = rounded / 60
            let s = rounded % 60
            return s == 0 ? "\(m)m" : "\(m)m \(s)s"
        }
        return "\(rounded)s"
    }

    private func previewText() -> String {
        let source: String
        if !record.manualNotes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
           record.status != .completed {
            source = record.manualNotes
        } else {
            source = record.formattedNotes.isEmpty ? record.rawTranscript : record.formattedNotes
        }
        return MeetingPreviewText.snippet(from: source)
    }

}

private extension MeetingStatus {
    /// The badge hue a row shows for this state, matching the hue its dot already uses: red while
    /// it records or needs attention, amber while it works, green when it is done, neutral for a note.
    var badgeTone: TranscriberBadgeTone {
        switch self {
        case .recording, .failed: return .destructive
        case .processing: return .warning
        case .completed: return .success
        case .noteOnly: return .neutral
        }
    }
}

// MARK: - MEETING LIST ITEM METRICS
/// Local spacing in the folder badge of a meeting list item. The theme applies the window zoom
/// when it reads a length.
private enum MeetingListItemMetrics {
    static var folderBadgeSpacing: CGFloat { rem(2) }
}
