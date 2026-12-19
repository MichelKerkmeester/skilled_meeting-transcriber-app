// ───────────────────────────────────────────────────────────────
// MODULE: Granola Import View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI
import UniformTypeIdentifiers
import MuesliCore

struct GranolaImportView: View {
    let controller: MuesliController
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
                    .padding(.horizontal, MuesliTheme.spacing24)
                    .padding(.top, MuesliTheme.spacing16)
                Spacer(minLength: 0)
            } else {
                previewList
            }
            if let errorMessage {
                Text(errorMessage)
                    .font(MuesliTheme.caption())
                    .foregroundStyle(MuesliTheme.destructiveText)
                    .textSelection(.enabled)
                    .padding(.horizontal, MuesliTheme.spacing24)
                    .padding(.vertical, MuesliTheme.spacing8)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            footer
        }
        .frame(width: sheetSize.width, height: sheetSize.height, alignment: .top)
        .foregroundStyle(MuesliTheme.textPrimary)
        .background(MuesliTheme.backgroundBase)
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
        VStack(alignment: .leading, spacing: MuesliTheme.spacing4) {
            Text("Import from Granola")
                .font(MuesliTheme.title2())
                .foregroundStyle(MuesliTheme.textPrimary)
            Text("Already have an export? Choose your files below to preview the meetings.")
                .font(MuesliTheme.callout())
                .foregroundStyle(MuesliTheme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, MuesliTheme.spacing24)
        .padding(.top, MuesliTheme.spacing20)
    }

    private var exportStepsCard: some View {
        MuesliCard(style: .inset, inset: 0) {
            VStack(spacing: 0) {
                ForEach(Array(Self.exportSteps.enumerated()), id: \.offset) { index, step in
                    if index > 0 {
                        MuesliDivider(tone: .surface)
                    }
                    HStack(alignment: .center, spacing: rem(14)) {
                        Text("\(index + 1)")
                            .font(MuesliTheme.caption())
                            .foregroundStyle(MuesliTheme.textPrimary)
                            .frame(width: rem(24), height: rem(24))
                            .background(MuesliTheme.surfaceSelected, in: Circle())
                            .overlay {
                                Circle().strokeBorder(MuesliTheme.listIron, lineWidth: 1)
                            }
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: rem(3)) {
                            Text(step.title)
                                .font(MuesliTheme.headline())
                                .foregroundStyle(MuesliTheme.textPrimary)
                            Text(step.detail)
                                .font(MuesliTheme.callout())
                                .foregroundStyle(MuesliTheme.textSecondary)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, MuesliTheme.spacing16)
                    .frame(height: rem(62))
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("How to export from Granola in three steps")
    }

    private var previewList: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: MuesliTheme.spacing8) {
                Text("Preview")
                    .font(MuesliTheme.sectionHeading())
                    .foregroundStyle(MuesliTheme.textTertiary)
                    .accessibilityAddTraits(.isHeader)
                ForEach(Array(records.prefix(50).enumerated()), id: \.offset) { _, record in
                    VStack(alignment: .leading, spacing: rem(4)) {
                        Text(record.title.isEmpty ? "Untitled document" : record.title)
                            .font(MuesliTheme.headline())
                            .foregroundStyle(MuesliTheme.textPrimary)
                        Text("Created \(record.createdAt.formatted(date: .abbreviated, time: .shortened)) · \(record.workspace)")
                            .font(MuesliTheme.caption())
                            .foregroundStyle(MuesliTheme.textSecondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    MuesliDivider(tone: .surface)
                }
                if records.count > 50 {
                    Text("Previewing the first 50 meetings")
                        .font(MuesliTheme.caption())
                        .foregroundStyle(MuesliTheme.textSecondary)
                }
            }
            .padding(MuesliTheme.spacing20)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func reportContent(_ report: GranolaImportReport) -> some View {
        VStack(alignment: .leading, spacing: MuesliTheme.spacing16) {
            Label {
                Text(report.imported > 0
                     ? "Your meetings have been imported."
                     : "These meetings are already in \(AppIdentity.displayName).")
            } icon: {
                MuesliIcon(.checkCircle, size: MuesliTheme.glyphMedium)
            }
            .font(MuesliTheme.font(.headline))
            Spacer(minLength: 0)
        }
        .padding(.horizontal, MuesliTheme.spacing24)
        .padding(.top, MuesliTheme.spacing16)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var footer: some View {
        HStack(spacing: MuesliTheme.spacing8) {
            if busy {
                ProgressView().controlSize(MuesliTheme.controlSize(.small))
                Text("Processing export…")
                    .font(MuesliTheme.caption())
                    .foregroundStyle(MuesliTheme.textSecondary)
            }
            MuesliIcon(.lockSimple, size: MuesliTheme.glyphSmall)
                .foregroundStyle(MuesliTheme.textSecondary)
                .accessibilityHidden(true)
            Text("Imported meetings stay on this Mac")
                .font(MuesliTheme.caption())
                .foregroundStyle(MuesliTheme.textSecondary)
            Spacer(minLength: MuesliTheme.spacing8)
            if report != nil {
                Button { dismiss() } label: { footerButton("Done") }
                    .buttonStyle(.muesli(.primary))
                    .keyboardShortcut(.cancelAction)
                    .disabled(busy)
            } else if !records.isEmpty {
                Button { choosingFiles = true } label: {
                    footerButton("Choose different files…", systemImage: "folder")
                }
                .buttonStyle(.muesli(.secondary))
                .keyboardShortcut(.defaultAction)
                .disabled(busy)
                Button { importRecords() } label: {
                    footerButton("Import \(records.count) meetings")
                }
                .buttonStyle(.muesli(.primary))
                .disabled(records.isEmpty || busy)
            } else {
                Button { dismiss() } label: { footerButton("Cancel") }
                    .buttonStyle(.muesli(.secondary))
                    .keyboardShortcut(.cancelAction)
                    .disabled(busy)
                Button { choosingFiles = true } label: {
                    footerButton("Choose ZIP or CSV…", systemImage: "folder")
                }
                .buttonStyle(.muesli(.primary))
                .keyboardShortcut(.defaultAction)
                .disabled(busy)
            }
        }
        .padding(.horizontal, MuesliTheme.spacing24)
        .frame(height: rem(60))
        .background(MuesliTheme.backgroundRaised)
        .overlay(alignment: .top) {
            MuesliDivider(tone: .list)
        }
    }

    private func footerButton(_ title: String, systemImage: String? = nil) -> some View {
        HStack(spacing: MuesliTheme.spacing6) {
            if let systemImage {
                MuesliStoredIcon(symbol: systemImage, size: MuesliTheme.glyphSmall)
            }
            Text(title)
                .font(MuesliTheme.headline())
                .lineLimit(1)
        }
        .padding(.horizontal, MuesliTheme.spacing12)
        .frame(minHeight: rem(28))
    }

    /// The zoomed sheet, capped to the window that presents it and to the screen. The base is the
    /// size at actual size and below, so those steps lay out exactly as before.
    private var sheetSize: CGSize {
        MuesliZoomWindowSizing.sheetContentSize(
            base: CGSize(width: 620, height: report != nil ? 200 : (records.isEmpty ? 360 : 620)),
            factor: MuesliTheme.zoom.factor, screen: NSScreen.main?.visibleFrame.size,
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
