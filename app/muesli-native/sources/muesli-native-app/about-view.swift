// ───────────────────────────────────────────────────────────────
// MODULE: About View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI
import MuesliCore

struct AboutView: View {
    let appState: AppState
    let onShare: (ContributionMilestoneAction) -> Void
    let onOpenManualDiagnosticReport: () -> Void
    let onSetAutomaticDiagnosticIssuePrompts: (Bool) -> Void

    static let tagline = AppIdentity.tagline

    @State private var noticesFocus: AboutNoticesFocus?
    private let githubURL = "https://github.com/MichelKerkmeester/skilled_meeting-transcriber-app"
    private let coffeeURL = "https://www.buymeacoffee.com/michelkerkmeester"
    private var actionButtonWidth: CGFloat { rem(136) }
    private var appName: String { AppIdentity.displayName }

    private var version: String {
        let v = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0.2.0"
        return "v\(v)"
    }

    private var appDataPath: String {
        AppIdentity.supportDirectoryURL.path
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: MuesliTheme.spacing32) {
                PageHeader("About \(appName)", subtitle: Self.tagline)

                if let banner = updateBanner {
                    updateBannerView(banner)
                }

                // MARK: - 1. APP INFO
                aboutSection("App info") {
                    aboutRow("Version") {
                        Text(version)
                            .font(MuesliTheme.font(size: AboutViewMetrics.versionCodeFontSize, weight: .semibold, design: .monospaced))
                            .foregroundStyle(MuesliTheme.textPrimary)
                    }

                    Divider().background(MuesliTheme.surfaceBorder)

                    aboutRow("Updates") {
                        Text(updateRowGuidance)
                            .font(MuesliTheme.callout())
                            .foregroundStyle(MuesliTheme.textSecondary)
                            .multilineTextAlignment(.trailing)
                    }
                }

                // MARK: - 2. SUPPORT
                aboutSection("Support") {
                    aboutRow("Support development") {
                        actionButton("Coffee", icon: "cup.and.saucer") {
                            if let url = URL(string: coffeeURL) { NSWorkspace.shared.open(url) }
                        }
                    }

                    Divider().background(MuesliTheme.surfaceBorder)

                    aboutRow("Source code") {
                        actionButton("GitHub", icon: "arrow.up.right.square") {
                            if let url = URL(string: githubURL) { NSWorkspace.shared.open(url) }
                        }
                    }

                    Divider().background(MuesliTheme.surfaceBorder)

                    aboutRow("Report a problem") {
                        actionButton("Open report", icon: "exclamationmark.bubble") {
                            onOpenManualDiagnosticReport()
                        }
                    }

                    Divider().background(MuesliTheme.surfaceBorder)

                    aboutRow("Automatic issue reporting prompts") {
                        Toggle("Auto reporting", isOn: Binding(
                            get: { appState.config.enableAutomaticDiagnosticIssuePrompts },
                            set: onSetAutomaticDiagnosticIssuePrompts
                        ))
                        .toggleStyle(.muesliSwitch)
                        .labelsHidden()
                        .help("Suggest opening a GitHub issue after an app error")
                        .accessibilityLabel("Automatic issue reporting prompts")
                    }
                }

                if ContributionSocialShare.completedWordMilestone(totalWords: appState.dictationStats.totalWords) != nil {
                    aboutSection("Spread the word") {
                        aboutRow("Share \(appName)") {
                            HStack(spacing: MuesliTheme.spacing12) {
                                Button("Post on X") { onShare(.tweetAboutMuesli) }
                                Button("LinkedIn") { onShare(.postOnLinkedIn) }
                            }
                            .buttonStyle(.plain)
                            .font(MuesliTheme.callout())
                            .foregroundStyle(MuesliTheme.accentText)
                        }
                    }
                }

                // MARK: - 3. DATA
                aboutSection("Data") {
                    VStack(alignment: .leading, spacing: MuesliTheme.spacing12) {
                        Text("App data directory")
                            .font(MuesliTheme.body())
                            .foregroundStyle(MuesliTheme.textPrimary)

                        HStack {
                            Text(appDataPath)
                                .font(MuesliTheme.font(size: AboutViewMetrics.pathCodeFontSize, design: .monospaced))
                                .foregroundStyle(MuesliTheme.textTertiary)
                                .lineLimit(2)
                                .truncationMode(.middle)
                                .frame(maxWidth: .infinity, alignment: .leading)

                            actionButton("Open", icon: "folder") {
                                NSWorkspace.shared.selectFile(nil, inFileViewerRootedAtPath: appDataPath)
                            }
                        }
                    }
                }

                // MARK: - 4. LICENSES
                aboutSection("Licenses") {
                    aboutRow("Skilled Transcriber") {
                        VStack(alignment: .trailing, spacing: MuesliTheme.spacing4) {
                            Text("Apache License 2.0")
                                .font(MuesliTheme.body())
                                .foregroundStyle(MuesliTheme.textPrimary)
                            Text("Copyright (c) 2026 Michel Kerkmeester")
                                .font(MuesliTheme.caption())
                                .foregroundStyle(MuesliTheme.textSecondary)
                        }
                        .multilineTextAlignment(.trailing)
                    }

                    Divider().background(MuesliTheme.surfaceBorder)

                    aboutRow("Upstream Muesli") {
                        VStack(alignment: .trailing, spacing: MuesliTheme.spacing4) {
                            Text("Based on Muesli by Pranav Hari, MIT")
                                .font(MuesliTheme.body())
                                .foregroundStyle(MuesliTheme.textPrimary)
                            Text("Copyright (c) 2026 Pranav Hari")
                                .font(MuesliTheme.caption())
                                .foregroundStyle(MuesliTheme.textSecondary)
                        }
                        .multilineTextAlignment(.trailing)
                    }

                    Divider().background(MuesliTheme.surfaceBorder)

                    aboutRow("Third-party notices") {
                        actionButton("View notices", icon: "doc.text") {
                            noticesFocus = .top
                        }
                    }

                    Divider().background(MuesliTheme.surfaceBorder)

                    aboutRow("Model terms") {
                        actionButton("View terms", icon: "cpu") {
                            noticesFocus = .modelTerms
                        }
                    }
                }

                // MARK: - 5. ACKNOWLEDGEMENTS
                aboutSection("Acknowledgements") {
                    ForEach(Array(AboutAcknowledgements.aboutPageSections().enumerated()), id: \.element.id) { item in
                        acknowledgementGroup(item.element, isFirst: item.offset == 0)
                    }
                }

                Spacer(minLength: MuesliTheme.spacing32)
            }
            .muesliPage()
            .padding(.bottom, MuesliTheme.spacing32)
        }
        .background(MuesliTheme.backgroundBase)
        .sheet(item: $noticesFocus) { focus in
            AboutNoticesView(focus: focus)
        }
    }

    // MARK: - 6. COMPONENTS

    /// A group heading in sentence case at the 11 point semibold of every Settings group heading,
    /// held close to the card it names so the gap between groups stays larger than the one inside.
    @ViewBuilder
    private func aboutSection(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: MuesliTheme.spacing8) {
            Text(title)
                .font(MuesliTheme.sectionHeading())
                .foregroundStyle(MuesliTheme.textTertiary)
                .padding(.leading, AboutViewMetrics.sectionHeadingLeadingInset)
                .accessibilityAddTraits(.isHeader)
            aboutCard(content: content)
        }
    }

    @ViewBuilder
    private func aboutCard(@ViewBuilder content: () -> some View) -> some View {
        MuesliCard(inset: MuesliTheme.spacing20) {
            VStack(alignment: .leading, spacing: 0) {
                content()
            }
        }
    }

    private struct UpdateBanner {
        let icon: String
        let title: String
        let message: String
        let tint: Color
    }

    private var updateRowGuidance: String {
        switch appState.sparkleUpdateStatus {
        case .available:
            return "Use the menu bar icon > Check for Updates..."
        case .downloaded:
            return "Use the menu bar updater to finish installation."
        case .checking, .busy, .installing:
            return "Checking..."
        case .failed:
            return "Use the menu bar icon > Check for Updates..."
        case .idle, .upToDate, .disabled:
            return "Use the menu bar icon > Check for Updates..."
        }
    }

    private var updateBanner: UpdateBanner? {
        switch appState.sparkleUpdateStatus {
        case .idle:
            return nil
        case .checking:
            return UpdateBanner(
                icon: "arrow.triangle.2.circlepath",
                title: "Checking for updates",
                message: "\(appName) is checking the appcast for the latest version.",
                tint: MuesliTheme.transcribing
            )
        case .busy(let message):
            return UpdateBanner(
                icon: "clock.arrow.circlepath",
                title: "Updater is busy",
                message: message,
                tint: MuesliTheme.transcribing
            )
        case .available(let version):
            return UpdateBanner(
                icon: "exclamationmark.triangle.fill",
                title: "\(appName) \(version) is available",
                message: "An update is available. Use the menu bar icon > Check for Updates... to open the updater.",
                tint: MuesliTheme.transcribing
            )
        case .downloaded(let version):
            return UpdateBanner(
                icon: "exclamationmark.triangle.fill",
                title: "\(appName) \(version) is ready to install",
                message: "The update is downloaded. Use the menu bar updater to finish installation.",
                tint: MuesliTheme.transcribing
            )
        case .installing(let version):
            return UpdateBanner(
                icon: "arrow.down.circle.fill",
                title: "Installing \(appName) \(version)",
                message: "Sparkle is preparing the update. \(appName) may relaunch when installation finishes.",
                tint: MuesliTheme.transcribing
            )
        case .upToDate:
            return UpdateBanner(
                icon: "checkmark.circle.fill",
                title: "\(appName) is up to date",
                message: "No newer version was found in the appcast.",
                tint: MuesliTheme.success
            )
        case .disabled(let message):
            return UpdateBanner(
                icon: "minus.circle.fill",
                title: "Updates are disabled",
                message: message,
                tint: MuesliTheme.textTertiary
            )
        case .failed(let message):
            return UpdateBanner(
                icon: "xmark.octagon.fill",
                title: "Update check failed",
                message: "\(message) Use the menu bar icon > Check for Updates... to try again.",
                tint: MuesliTheme.recording
            )
        }
    }

    @ViewBuilder
    private func updateBannerView(_ banner: UpdateBanner) -> some View {
        HStack(alignment: .top, spacing: MuesliTheme.spacing12) {
            MuesliStoredIcon(symbol: banner.icon, size: MuesliTheme.glyphLarge)
                .foregroundStyle(banner.tint)
                .frame(width: MuesliTheme.glyphLarge)

            VStack(alignment: .leading, spacing: MuesliTheme.spacing4) {
                Text(banner.title)
                    .font(MuesliTheme.headline())
                    .foregroundStyle(MuesliTheme.textPrimary)
                Text(banner.message)
                    .font(MuesliTheme.callout())
                    .foregroundStyle(MuesliTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: MuesliTheme.spacing16)
        }
        .padding(MuesliTheme.spacing16)
        .background(banner.tint.opacity(MuesliTheme.opacitySubtle))
        .clipShape(RoundedRectangle(cornerRadius: MuesliTheme.cornerMedium))
        .overlay(
            RoundedRectangle(cornerRadius: MuesliTheme.cornerMedium)
                .strokeBorder(banner.tint.opacity(MuesliTheme.opacityMedium), lineWidth: MuesliTheme.hairline)
        )
    }

    @ViewBuilder
    private func aboutRow(_ label: String, @ViewBuilder control: () -> some View) -> some View {
        HStack {
            // The label keeps its width so a long trailing value wraps instead of the label.
            Text(label)
                .font(MuesliTheme.body())
                .foregroundStyle(MuesliTheme.textPrimary)
                .layoutPriority(1)
            Spacer()
            control()
        }
        .padding(.vertical, MuesliTheme.spacing8)
    }

    /// One acknowledgement group inside the card: its heading, then its rows split by dividers.
    @ViewBuilder
    private func acknowledgementGroup(_ section: AboutAcknowledgementSection, isFirst: Bool) -> some View {
        Text(section.group.rawValue)
            .font(MuesliTheme.sectionHeading())
            .foregroundStyle(MuesliTheme.textTertiary)
            .padding(.top, isFirst ? 0 : MuesliTheme.spacing20)
            .padding(.bottom, MuesliTheme.spacing4)
            .accessibilityAddTraits(.isHeader)
        ForEach(Array(section.entries.enumerated()), id: \.element.id) { item in
            if item.offset > 0 {
                Divider().background(MuesliTheme.surfaceBorder)
            }
            if section.drawsCompactRows {
                compactAcknowledgement(item.element)
            } else {
                acknowledgement(item.element)
            }
        }
    }

    /// A one-line row with the license on the right, as the notices sheet's row header draws it.
    @ViewBuilder
    private func compactAcknowledgement(_ entry: AboutAcknowledgement) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: MuesliTheme.spacing12) {
            Text(entry.name)
                .font(MuesliTheme.body())
                .foregroundStyle(MuesliTheme.textPrimary)
                .layoutPriority(1)
            Spacer(minLength: MuesliTheme.spacing12)
            Text(entry.license)
                .font(MuesliTheme.caption())
                .foregroundStyle(MuesliTheme.textTertiary)
                .multilineTextAlignment(.trailing)
        }
        .padding(.vertical, MuesliTheme.spacing8)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private func acknowledgement(_ entry: AboutAcknowledgement) -> some View {
        VStack(alignment: .leading, spacing: MuesliTheme.spacing4) {
            Text(entry.name)
                .font(MuesliTheme.headline())
                .foregroundStyle(MuesliTheme.textPrimary)
            Text(entry.summary)
                .font(MuesliTheme.callout())
                .foregroundStyle(MuesliTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            Text("\(entry.license) · \(entry.copyright)")
                .font(MuesliTheme.caption())
                .foregroundStyle(MuesliTheme.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, MuesliTheme.spacing8)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private func actionButton(_ title: String, icon: String? = nil, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: MuesliTheme.spacing6) {
                if let icon {
                    MuesliStoredIcon(symbol: icon, size: MuesliTheme.glyphSmall)
                }
                Text(title)
                    .font(MuesliTheme.calloutMedium())
            }
            .padding(.horizontal, MuesliTheme.spacing16)
            .padding(.vertical, MuesliTheme.spacing8)
            .frame(width: actionButtonWidth)
            .frame(minHeight: MuesliTheme.controlHeight)
        }
        .buttonStyle(.muesli(.secondary))
    }
}

// MARK: - ABOUT VIEW METRICS
/// Local text sizes and insets for the About page. The theme applies the window zoom when it
/// builds a font or reads a length.
private enum AboutViewMetrics {
    static let versionCodeFontSize: CGFloat = 15
    static let pathCodeFontSize: CGFloat = 12

    static var sectionHeadingLeadingInset: CGFloat { rem(2) }
}
