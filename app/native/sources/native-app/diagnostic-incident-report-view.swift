// ───────────────────────────────────────────────────────────────
// MODULE: Diagnostic Incident Report View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import SwiftUI

struct DiagnosticIncidentReportView: View {
    let incident: DiagnosticIncident
    let onOpenIssue: () -> Void
    let onDismiss: () -> Void
    @Environment(\.zoomPresentingContentSize) private var presentingContentSize

    private var isManualReport: Bool {
        incident.kind == .manualReport
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
                .padding([.horizontal, .top], TranscriberTheme.spacing24)
                .padding(.bottom, TranscriberTheme.spacing16)

            ScrollView {
                VStack(alignment: .leading, spacing: TranscriberTheme.spacing16) {
                    if !isManualReport {
                        summary
                    }

                    Text("Only allowlisted diagnostic categories and a random incident ID are included. No transcript, audio, meeting title, calendar title, clipboard contents, screen text, API keys, auth tokens, local file paths, raw error messages, raw logs, or database contents are included.")
                        .font(TranscriberTheme.caption())
                        .foregroundStyle(TranscriberTheme.textTertiary)
                        .fixedSize(horizontal: false, vertical: true)

                    issuePreview
                }
                .padding(.horizontal, TranscriberTheme.spacing24)
                .padding(.bottom, TranscriberTheme.spacing16)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            // A cut line fades into the sheet above the footer instead of ending mid-glyph.
            .mask {
                VStack(spacing: 0) {
                    Rectangle().fill(TranscriberTheme.backgroundBase)
                    LinearGradient(colors: [TranscriberTheme.backgroundBase,
                                            TranscriberTheme.backgroundBase.opacity(0)],
                                   startPoint: .top, endPoint: .bottom)
                        .frame(height: rem(DiagnosticIncidentReportMetrics.footerFadeHeight))
                }
            }

            TranscriberSheetFooter(height: DiagnosticIncidentReportMetrics.footerHeight) {
                Spacer()
                Button(action: onDismiss) {
                    TranscriberSheetActionLabel("Not now")
                }
                .buttonStyle(.transcriber(.secondary))
                .keyboardShortcut(.cancelAction)
                Button(action: onOpenIssue) {
                    TranscriberSheetActionLabel("Open GitHub issue")
                }
                .buttonStyle(.transcriber(.primary))
                .keyboardShortcut(.defaultAction)
            }
        }
        .frame(minWidth: sheetSize(DiagnosticSheetBase.minimumWidth, DiagnosticSheetBase.height).width,
               idealWidth: sheetSize(DiagnosticSheetBase.idealWidth, DiagnosticSheetBase.height).width,
               maxWidth: sheetSize(DiagnosticSheetBase.maximumWidth, DiagnosticSheetBase.height).width,
               minHeight: sheetSize(DiagnosticSheetBase.minimumWidth, DiagnosticSheetBase.height).height)
        .background(TranscriberTheme.backgroundBase)
    }

    private var header: some View {
        HStack(alignment: .top, spacing: TranscriberTheme.spacing12) {
            TranscriberIcon(isManualReport ? .chatCircleDots : .warning, size: TranscriberTheme.glyphLarge, weight: .state, badge: isManualReport ? .warning : .none)
                .foregroundStyle(isManualReport ? TranscriberTheme.accentText : TranscriberTheme.destructiveText)
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing4) {
                Text(isManualReport ? "Report a problem" : "Diagnostic failure detected")
                    .font(TranscriberTheme.title3())
                    .foregroundStyle(TranscriberTheme.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Text(isManualReport ? "\(AppIdentity.displayName) can prepare an anonymized GitHub issue for you to review before opening it." : "\(AppIdentity.displayName) detected a hard failure in \(incident.stage.rawValue). You can review the anonymized report before opening a GitHub issue.")
                    .font(TranscriberTheme.callout())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var summary: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
            diagnosticSummaryRow("Failure", value: incident.kind.title)
            diagnosticSummaryRow("Stage", value: incident.stage.rawValue)
            diagnosticSummaryRow("Model", value: incident.model)
            diagnosticSummaryRow("Error", value: incident.errorDisplayIdentifier)
            diagnosticSummaryRow("Meaning", value: incident.errorFingerprint.summary)
        }
        .padding(TranscriberTheme.spacing12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(TranscriberTheme.destructiveText.opacity(TranscriberTheme.statusFill))
        .clipShape(RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium))
        .overlay(
            RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium)
                .stroke(TranscriberTheme.destructiveText.opacity(TranscriberTheme.statusBorder), lineWidth: 1)
        )
    }

    /// The whole issue text. It scrolls with the body, so the footer never covers it.
    private var issuePreview: some View {
        Text(incident.issueBody)
            .font(TranscriberTheme.font(size: DiagnosticIncidentReportMetrics.bodyFontSize, design: .monospaced))
            .lineSpacing(issueLineSpacing)
            .foregroundStyle(TranscriberTheme.textSecondary)
            .textSelection(.enabled)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(TranscriberTheme.spacing12)
            .background(TranscriberTheme.backgroundRaised)
            .clipShape(RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium))
            .overlay(
                RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium)
                    .stroke(TranscriberTheme.surfaceBorder, lineWidth: 1)
            )
    }

    /// The face's own line height does not grow by the zoom factor, so the spacing makes up the
    /// difference and every zoom fits the same lines of the report into the sheet.
    private var issueLineSpacing: CGFloat {
        let font = TranscriberTheme.nativeFont(size: DiagnosticIncidentReportMetrics.bodyFontSize, design: .monospaced)
        return max(0, rem(DiagnosticIncidentReportMetrics.bodyLinePitch) - NSLayoutManager().defaultLineHeight(for: font))
    }

    /// The sheet grows with the zoom as a window does, but stays inside the window that presents
    /// it, falling back to the screen when there is none. The base is in unzoomed points and is the
    /// size at actual size.
    private func sheetSize(_ width: CGFloat, _ height: CGFloat) -> CGSize {
        TranscriberZoomWindowSizing.sheetContentSize(base: CGSize(width: width, height: height),
                                                factor: TranscriberTheme.zoom.factor,
                                                screen: NSScreen.main?.visibleFrame.size,
                                                presenting: presentingContentSize)
    }

    @ViewBuilder
    private func diagnosticSummaryRow(_ label: String, value: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: TranscriberTheme.spacing12) {
            Text(label)
                .font(TranscriberTheme.captionMedium())
                .foregroundStyle(TranscriberTheme.textTertiary)
                .frame(width: DiagnosticSheetBase.factColumn, alignment: .leading)
            Text(value)
                .font(TranscriberTheme.caption())
                .foregroundStyle(TranscriberTheme.textSecondary)
                .lineLimit(2)
                .truncationMode(.middle)
                .textSelection(.enabled)
            Spacer(minLength: 0)
        }
    }
}

// MARK: - DIAGNOSTIC INCIDENT REPORT VIEW METRICS
/// Local monospaced body size for the diagnostic incident report. The theme applies the window
/// zoom when it builds the font.
private enum DiagnosticIncidentReportMetrics {
    static let bodyFontSize: CGFloat = 12
    /// From one line of the report to the next, at actual size.
    static let bodyLinePitch: CGFloat = 15
    static let footerHeight: CGFloat = 60
    static let footerFadeHeight: CGFloat = 24
}

// MARK: - SHEET BASE SIZES
/// The report sheet's sizes at actual size. The zoom grows the first four through the sheet rule.
private enum DiagnosticSheetBase {
    static let minimumWidth: CGFloat = 480
    static let idealWidth: CGFloat = 640
    static let maximumWidth: CGFloat = 720
    static let height: CGFloat = 460
    static var factColumn: CGFloat { rem(56) }
}
