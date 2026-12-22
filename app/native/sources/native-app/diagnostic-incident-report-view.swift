// ───────────────────────────────────────────────────────────────
// MODULE: Diagnostic Incident Report View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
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
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing20) {
            HStack(alignment: .top, spacing: TranscriberTheme.spacing12) {
                TranscriberIcon(isManualReport ? .chatCircleDots : .warning, size: TranscriberTheme.glyphLarge, weight: .state, badge: isManualReport ? .warning : .none)
                    .foregroundStyle(isManualReport ? TranscriberTheme.accentText : TranscriberTheme.warningText)
                VStack(alignment: .leading, spacing: TranscriberTheme.spacing4) {
                    Text(isManualReport ? "Report a Problem" : "Diagnostic Failure Detected")
                        .font(TranscriberTheme.title3())
                        .foregroundStyle(TranscriberTheme.textPrimary)
                    Text(isManualReport ? "\(AppIdentity.displayName) can prepare an anonymized GitHub issue for you to review before opening it." : "\(AppIdentity.displayName) detected a hard failure in \(incident.stage.rawValue). You can review the anonymized report before opening a GitHub issue.")
                        .font(TranscriberTheme.callout())
                        .foregroundStyle(TranscriberTheme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            if !isManualReport {
                VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
                    diagnosticSummaryRow("Failure", value: incident.kind.title)
                    diagnosticSummaryRow("Stage", value: incident.stage.rawValue)
                    diagnosticSummaryRow("Model", value: incident.model)
                    diagnosticSummaryRow("Error", value: incident.errorDisplayIdentifier)
                    diagnosticSummaryRow("Meaning", value: incident.errorFingerprint.summary)
                }
                .padding(TranscriberTheme.spacing12)
                .background(TranscriberTheme.transcribing.opacity(TranscriberTheme.opacitySubtle))
                .clipShape(RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall))
                .overlay(
                    RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall)
                        .stroke(TranscriberTheme.transcribing.opacity(TranscriberTheme.opacityLight), lineWidth: 1)
                )
            }

            Text("Only allowlisted diagnostic categories and a random incident ID are included. No transcript, audio, meeting title, calendar title, clipboard contents, screen text, API keys, auth tokens, local file paths, raw error messages, raw logs, or database contents are included.")
                .font(TranscriberTheme.caption())
                .foregroundStyle(TranscriberTheme.textTertiary)
                .fixedSize(horizontal: false, vertical: true)

            ScrollView {
                Text(incident.issueBody)
                    .font(TranscriberTheme.font(size: DiagnosticIncidentReportMetrics.bodyFontSize, design: .monospaced))
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(TranscriberTheme.spacing12)
            }
            .frame(minHeight: rem(240))
            .background(TranscriberTheme.backgroundRaised)
            .clipShape(RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall))
            .overlay(
                RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall)
                    .stroke(TranscriberTheme.surfaceBorder, lineWidth: 1)
            )

            HStack {
                Spacer()
                Button("Not Now") {
                    onDismiss()
                }
                Button("Open GitHub Issue") {
                    onOpenIssue()
                }
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(TranscriberTheme.spacing24)
        .frame(minWidth: sheetSize(560, 460).width, idealWidth: sheetSize(640, 460).width,
               maxWidth: sheetSize(720, 460).width, minHeight: sheetSize(560, 460).height)
        .background(TranscriberTheme.backgroundBase)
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
                .frame(width: rem(56), alignment: .leading)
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
}
