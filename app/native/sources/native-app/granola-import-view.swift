// ───────────────────────────────────────────────────────────────
// MODULE: Granola Import View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI
import UniformTypeIdentifiers
import TranscriberCore

struct GranolaImportView: View {
    let controller: TranscriberController
    @Environment(\.dismiss) private var dismiss
    @Environment(\.zoomPresentingContentSize) private var presentingContentSize
    @State private var choosingFiles = false
    @State private var records: [GranolaImportRecord] = []
    @State private var busy = false
    @State private var errorMessage: String?
    @State private var report: GranolaImportReport?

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
            Text("Already have an export? Choose your files below to preview the meetings.")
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
                    }
                    HStack(alignment: .center, spacing: TranscriberTheme.spacing12 + TranscriberTheme.spacing2) {
                        Text("\(index + 1)")
                            .font(TranscriberTheme.caption())
                            .foregroundStyle(TranscriberTheme.textPrimary)
                            .frame(width: rem(24), height: rem(24))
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
                    .frame(height: rem(62))
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("How to export from Granola in three steps")
    }

    private var previewList: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
                Text("Preview")
                    .font(TranscriberTheme.sectionHeading())
                    .foregroundStyle(TranscriberTheme.textTertiary)
                    .accessibilityAddTraits(.isHeader)
                ForEach(Array(records.prefix(50).enumerated()), id: \.offset) { _, record in
                    VStack(alignment: .leading, spacing: TranscriberTheme.spacing4) {
                        Text(record.title.isEmpty ? "Untitled document" : record.title)
                            .font(TranscriberTheme.headline())
                            .foregroundStyle(TranscriberTheme.textPrimary)
                        Text("Created \(record.createdAt.formatted(date: .abbreviated, time: .shortened)) · \(record.workspace)")
                            .font(TranscriberTheme.caption())
                            .foregroundStyle(TranscriberTheme.textSecondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    TranscriberDivider(tone: .surface)
                }
                if records.count > 50 {
                    Text("Previewing the first 50 meetings")
                        .font(TranscriberTheme.caption())
                        .foregroundStyle(TranscriberTheme.textSecondary)
                }
            }
            .padding(TranscriberTheme.spacing20)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func reportContent(_ report: GranolaImportReport) -> some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing16) {
            Label {
                Text(report.imported > 0
                     ? "Your meetings have been imported."
                     : "These meetings are already in \(AppIdentity.displayName).")
            } icon: {
                TranscriberIcon(.checkCircle, size: TranscriberTheme.glyphMedium)
            }
            .font(TranscriberTheme.font(.headline))
            Spacer(minLength: 0)
        }
        .padding(.horizontal, TranscriberTheme.spacing24)
        .padding(.top, TranscriberTheme.spacing16)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var footer: some View {
        TranscriberSheetFooter(height: 60) {
            if busy {
                ProgressView().controlSize(TranscriberTheme.controlSize(.small))
                Text("Processing export…")
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textSecondary)
            }
            TranscriberIcon(.lockSimple, size: TranscriberTheme.glyphSmall)
                .foregroundStyle(TranscriberTheme.textSecondary)
                .accessibilityHidden(true)
            Text("Imported meetings stay on this Mac")
                .font(TranscriberTheme.caption())
                .foregroundStyle(TranscriberTheme.textSecondary)
            Spacer(minLength: TranscriberTheme.spacing8)
            if report != nil {
                Button { dismiss() } label: { footerButton("Done") }
                    .buttonStyle(.transcriber(.primary))
                    .keyboardShortcut(.cancelAction)
                    .disabled(busy)
            } else if !records.isEmpty {
                Button { choosingFiles = true } label: {
                    footerButton("Choose different files…", systemImage: "folder")
                }
                .buttonStyle(.transcriber(.secondary))
                .keyboardShortcut(.defaultAction)
                .disabled(busy)
                Button { importRecords() } label: {
                    footerButton("Import \(records.count) meetings")
                }
                .buttonStyle(.transcriber(.primary))
                .disabled(records.isEmpty || busy)
            } else {
                Button { dismiss() } label: { footerButton("Cancel") }
                    .buttonStyle(.transcriber(.secondary))
                    .keyboardShortcut(.cancelAction)
                    .disabled(busy)
                Button { choosingFiles = true } label: {
                    footerButton("Choose ZIP or CSV…", systemImage: "folder")
                }
                .buttonStyle(.transcriber(.primary))
                .keyboardShortcut(.defaultAction)
                .disabled(busy)
            }
        }
    }

    private func footerButton(_ title: String, systemImage: String? = nil) -> some View {
        HStack(spacing: TranscriberTheme.spacing6) {
            if let systemImage {
                TranscriberStoredIcon(symbol: systemImage, size: TranscriberTheme.glyphSmall)
            }
            Text(title)
                .font(TranscriberTheme.headline())
                .lineLimit(1)
        }
        .padding(.horizontal, TranscriberTheme.spacing12)
        .frame(minHeight: rem(28))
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
