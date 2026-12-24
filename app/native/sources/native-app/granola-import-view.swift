// ───────────────────────────────────────────────────────────────
// MODULE: Granola Import View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI
import UniformTypeIdentifiers
import TranscriberCore

/// The import sheet's footer in each state. Return always belongs to the one forward action and
/// Escape to Cancel, so a person who sees a bright button can press Return.
struct GranolaImportFooter: Equatable {
    enum Action: Equatable {
        case cancel, chooseExport, chooseDifferent, importRecords, done
    }

    enum Key: Equatable {
        case returnKey, escape
    }

    struct Item: Equatable {
        let action: Action
        let title: String
        var isPrimary = false
        var key: Key? = nil
    }

    let showsPrivacyNote: Bool
    let showsProgress: Bool
    /// The secondary way back to the file picker, on the left once the meetings are listed.
    let leading: Item?
    let trailing: [Item]

    static func resolve(recordCount: Int, hasReport: Bool, isBusy: Bool) -> GranolaImportFooter {
        let cancel = Item(action: .cancel, title: "Cancel", key: .escape)
        if hasReport {
            return GranolaImportFooter(showsPrivacyNote: !isBusy, showsProgress: isBusy, leading: nil,
                                       trailing: [Item(action: .done, title: "Done", isPrimary: true, key: .escape)])
        }
        if recordCount > 0 {
            let noun = recordCount == 1 ? "meeting" : "meetings"
            return GranolaImportFooter(
                showsPrivacyNote: false, showsProgress: isBusy,
                // The progress line takes this place while the import runs, so the footer fits.
                leading: isBusy ? nil : Item(action: .chooseDifferent, title: "Choose different files…"),
                trailing: [cancel, Item(action: .importRecords, title: "Import \(recordCount) \(noun)",
                                        isPrimary: true, key: .returnKey)]
            )
        }
        return GranolaImportFooter(
            showsPrivacyNote: !isBusy, showsProgress: isBusy, leading: nil,
            trailing: [cancel, Item(action: .chooseExport, title: "Choose ZIP or CSV…",
                                    isPrimary: true, key: .returnKey)]
        )
    }
}

/// What the header and the result say in each state.
enum GranolaImportCopy {
    static func subtitle(recordCount: Int, hasReport: Bool) -> String {
        if hasReport { return "Import finished" }
        if recordCount > 0 {
            let noun = recordCount == 1 ? "meeting" : "meetings"
            return "\(recordCount) \(noun) found. Check the list, then import."
        }
        return "Already have an export? Choose your files below to preview the meetings."
    }

    static func result(imported: Int) -> String {
        if imported == 0 { return "These meetings are already in \(AppIdentity.displayName)." }
        return "\(imported) \(imported == 1 ? "meeting" : "meetings") imported."
    }
}

/// The list, the busy flag, the error and the report a picture of the sheet opens with. Nil in the
/// app, which starts on the export steps and fills itself from the file picker and the import.
struct GranolaImportPreviewState {
    var records: [GranolaImportRecord] = []
    var isBusy = false
    var errorMessage: String? = nil
    var report: GranolaImportReport? = nil
}

struct GranolaImportView: View {
    let controller: TranscriberController
    @Environment(\.dismiss) private var dismiss
    @Environment(\.zoomPresentingContentSize) private var presentingContentSize
    @State private var choosingFiles = false
    @State private var records: [GranolaImportRecord]
    @State private var busy: Bool
    @State private var errorMessage: String?
    @State private var report: GranolaImportReport?

    init(controller: TranscriberController, previewState: GranolaImportPreviewState? = nil) {
        self.controller = controller
        _records = State(initialValue: previewState?.records ?? [])
        _busy = State(initialValue: previewState?.isBusy ?? false)
        _errorMessage = State(initialValue: previewState?.errorMessage)
        _report = State(initialValue: previewState?.report)
    }

    /// The export path in scalable text, so a reader who cannot read the old bitmap guide gets
    /// the same steps at their own text size.
    static let exportSteps: [(title: String, detail: String)] = [
        ("Open your workspace in Granola", "From the workspace menu, go to Settings → Profile."),
        ("Request an export", "Under Export historical data, choose Generate CSV."),
        ("Select your workspaces", "Choose Generate CSV again to confirm, then wait for the export."),
    ]

    var body: some View {
        VStack(spacing: 0) {
            header
            if let report {
                reportContent(report)
            } else if records.isEmpty {
                exportStepsCard
                    .padding(.horizontal, TranscriberTheme.spacing24)
                    .padding(.top, TranscriberTheme.spacing16)
                Spacer(minLength: 0)
            } else {
                previewList
            }
            if let errorMessage {
                Text(errorMessage)
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.destructiveText)
                    .textSelection(.enabled)
                    .padding(.horizontal, TranscriberTheme.spacing24)
                    .padding(.vertical, TranscriberTheme.spacing8)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            footer
        }
        .frame(width: sheetSize.width, height: sheetSize.height, alignment: .top)
        .foregroundStyle(TranscriberTheme.textPrimary)
        .background(TranscriberTheme.backgroundBase)
        .interactiveDismissDisabled(busy)
        .fileImporter(isPresented: $choosingFiles, allowedContentTypes: [.commaSeparatedText, .zip], allowsMultipleSelection: true) { result in
            switch result {
            case .failure(let error): errorMessage = error.localizedDescription
            case .success(let urls):
                busy = true; errorMessage = nil; records = []
                Task { @MainActor in
                    defer { busy = false }
                    do {
                        records = try await Task.detached(priority: .userInitiated) { try GranolaImport.read(files: urls) }.value
                    } catch { errorMessage = error.localizedDescription }
                }
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing4) {
            Text("Import from Granola")
                .font(TranscriberTheme.title2())
                .foregroundStyle(TranscriberTheme.textPrimary)
            Text(GranolaImportCopy.subtitle(recordCount: records.count, hasReport: report != nil))
                .font(TranscriberTheme.callout())
                .foregroundStyle(TranscriberTheme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, TranscriberTheme.spacing24)
        .padding(.top, TranscriberTheme.spacing20)
    }

    private var exportStepsCard: some View {
        TranscriberCard(style: .inset, inset: 0) {
            VStack(spacing: 0) {
                ForEach(Array(Self.exportSteps.enumerated()), id: \.offset) { index, step in
                    if index > 0 {
                        TranscriberDivider(tone: .surface)
                            .padding(.horizontal, TranscriberTheme.spacing16)
                    }
                    HStack(alignment: .center, spacing: TranscriberTheme.spacing12 + TranscriberTheme.spacing2) {
                        Text("\(index + 1)")
                            .font(TranscriberTheme.caption())
                            .foregroundStyle(TranscriberTheme.textPrimary)
                            .frame(width: GranolaImportMetrics.stepNumberSide, height: GranolaImportMetrics.stepNumberSide)
                            .background(TranscriberTheme.surfaceSelected, in: Circle())
                            .overlay {
                                Circle().strokeBorder(TranscriberTheme.listIron, lineWidth: 1)
                            }
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: TranscriberTheme.spacing4 - TranscriberTheme.hairline) {
                            Text(step.title)
                                .font(TranscriberTheme.headline())
                                .foregroundStyle(TranscriberTheme.textPrimary)
                            Text(step.detail)
                                .font(TranscriberTheme.callout())
                                .foregroundStyle(TranscriberTheme.textSecondary)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, TranscriberTheme.spacing16)
                    .frame(height: GranolaImportMetrics.stepRowHeight)
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("How to export from Granola in three steps")
    }

    private var previewList: some View {
        // Rows rest whole over the fade, and a band says when more meetings wait below.
        SidebarFadingScroll(surface: TranscriberTheme.backgroundBase,
                            cue: .words(leadingInset: TranscriberTheme.spacing24),
                            keepsSystemScroller: true,
                            bottomInset: TranscriberTheme.spacing16) {
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
                Text("Preview")
                    .font(TranscriberTheme.sectionHeading())
                    .foregroundStyle(TranscriberTheme.textTertiary)
                    .accessibilityAddTraits(.isHeader)
                    .modifier(SidebarWholeRow())
                TranscriberCard(style: .inset, inset: 0) {
                    VStack(spacing: 0) {
                        ForEach(Array(records.prefix(50).enumerated()), id: \.offset) { index, record in
                            // The divider leaves with its row, so no line stands over an empty place.
                            VStack(spacing: 0) {
                                if index > 0 {
                                    TranscriberDivider(tone: .surface)
                                        .padding(.horizontal, TranscriberTheme.spacing16)
                                }
                                previewRow(record)
                            }
                            .modifier(SidebarWholeRow())
                        }
                    }
                }
                if records.count > 50 {
                    Text("Previewing the first 50 meetings")
                        .font(TranscriberTheme.caption())
                        .foregroundStyle(TranscriberTheme.textSecondary)
                        .modifier(SidebarWholeRow())
                }
            }
            .padding(.horizontal, TranscriberTheme.spacing24)
            .padding(.vertical, TranscriberTheme.spacing16)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func previewRow(_ record: GranolaImportRecord) -> some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing4) {
            Text(record.title.isEmpty ? "Untitled document" : record.title)
                .font(TranscriberTheme.headline())
                .foregroundStyle(TranscriberTheme.textPrimary)
            Text("Created \(record.createdAt.formatted(date: .abbreviated, time: .shortened)) · \(record.workspace)")
                .font(TranscriberTheme.caption())
                .foregroundStyle(TranscriberTheme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, TranscriberTheme.spacing16)
        .padding(.vertical, TranscriberTheme.spacing8)
    }

    private func reportContent(_ report: GranolaImportReport) -> some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing16) {
            Label {
                Text(GranolaImportCopy.result(imported: report.imported))
                    .foregroundStyle(TranscriberTheme.textPrimary)
            } icon: {
                TranscriberIcon(.checkCircle, size: TranscriberTheme.glyphMedium)
                    .foregroundStyle(TranscriberTheme.successText)
            }
            .font(TranscriberTheme.font(.headline))
            Spacer(minLength: 0)
        }
        .padding(.horizontal, TranscriberTheme.spacing24)
        .padding(.top, TranscriberTheme.spacing16)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var footer: some View {
        let layout = GranolaImportFooter.resolve(recordCount: records.count, hasReport: report != nil, isBusy: busy)
        return TranscriberSheetFooter(height: 60) {
            if let leading = layout.leading {
                footerButton(leading)
            }
            if layout.showsProgress {
                ProgressView().transcriberSpinner()
                Text("Processing export…")
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textSecondary)
            }
            if layout.showsPrivacyNote {
                TranscriberIcon(.lockSimple, size: TranscriberTheme.glyphSmall)
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .accessibilityHidden(true)
                Text("Imported meetings stay on this Mac")
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textSecondary)
            }
            Spacer(minLength: TranscriberTheme.spacing8)
            ForEach(layout.trailing, id: \.title) { item in
                footerButton(item)
            }
        }
    }

    private func footerButton(_ item: GranolaImportFooter.Item) -> some View {
        Button { perform(item.action) } label: {
            TranscriberSheetActionLabel(item.title, symbol: symbol(for: item.action))
        }
        .buttonStyle(.transcriber(item.isPrimary ? .primary : .secondary))
        .keyboardShortcut(shortcut(for: item.key))
        .disabled(busy)
    }

    private func symbol(for action: GranolaImportFooter.Action) -> TranscriberPhosphorName? {
        switch action {
        case .chooseExport, .chooseDifferent: return .folderSimple
        case .cancel, .importRecords, .done: return nil
        }
    }

    private func shortcut(for key: GranolaImportFooter.Key?) -> KeyboardShortcut? {
        switch key {
        case .returnKey: return .defaultAction
        case .escape: return .cancelAction
        case nil: return nil
        }
    }

    private func perform(_ action: GranolaImportFooter.Action) {
        switch action {
        case .cancel, .done: dismiss()
        case .chooseExport, .chooseDifferent: choosingFiles = true
        case .importRecords: importRecords()
        }
    }

    /// The zoomed sheet, capped to the window that presents it and to the screen. The base is the
    /// size at actual size and below, so those steps lay out exactly as before.
    private var sheetSize: CGSize {
        TranscriberZoomWindowSizing.sheetContentSize(
            base: CGSize(width: 620, height: report != nil ? 200 : (records.isEmpty ? 360 : 620)),
            factor: TranscriberTheme.zoom.factor, screen: NSScreen.main?.visibleFrame.size,
            presenting: presentingContentSize
        )
    }

    private func importRecords() {
        busy = true; errorMessage = nil
        Task { @MainActor in
            defer { busy = false }
            do { report = try await controller.importGranolaMeetings(records) }
            catch { errorMessage = "Nothing was imported. \(error.localizedDescription)" }
        }
    }
}

// MARK: - IMPORT METRICS
private enum GranolaImportMetrics {
    static var stepNumberSide: CGFloat { rem(24) }
    static var stepRowHeight: CGFloat { rem(62) }
}
