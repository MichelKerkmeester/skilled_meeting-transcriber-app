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
    /// Invokes the app's existing updater. The settings window wires the controller's own update
    /// check here, so the version block opens the updater directly instead of naming a path.
    var onOpenUpdater: (() -> Void)? = nil

    static let tagline = AppIdentity.tagline

    @State private var noticesFocus: AboutNoticesFocus?
    @State private var showsAcknowledgements = false
    private let githubURL = "https://github.com/MichelKerkmeester/skilled_meeting-transcriber-app"
    private let coffeeURL = "https://www.buymeacoffee.com/michelkerkmeester"
    private var appName: String { AppIdentity.displayName }

    private var installedVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0.2.0"
    }

    private var appDataPath: String {
        AppIdentity.supportDirectoryURL.path
    }

    private var versionBlock: AboutVersionBlock {
        AboutVersionLogic.block(installedVersion: installedVersion, status: appState.sparkleUpdateStatus)
    }

    /// The fallback guidance the version block shows when an update check fails, naming the menu
    /// bar path the installed updater still answers to.
    static let menuBarUpdateGuidance = "Use the menu bar icon > Check for Updates..."

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: MuesliTheme.spacing20) {
                // The pane header names the app and shows the tagline under it.
                MuesliPaneHeader(title: "About \(appName)", subtitle: Self.tagline)

                versionCard

                // MARK: - 1. SUPPORT
                aboutSection("Support") {
                    aboutRow("Support development") {
                        HStack(spacing: MuesliTheme.spacing8) {
                            actionButton("Coffee", icon: "cup.and.saucer") {
                                if let url = URL(string: coffeeURL) { NSWorkspace.shared.open(url) }
                            }
                            actionButton("Source code", icon: "arrow.up.right.square") {
                                if let url = URL(string: githubURL) { NSWorkspace.shared.open(url) }
                            }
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

                // MARK: - 2. LOCAL DATA AND LICENSES
                aboutSection("Local data and licenses") {
                    aboutRow("App data") {
                        actionButton("Open data folder", icon: "folder") {
                            NSWorkspace.shared.selectFile(nil, inFileViewerRootedAtPath: appDataPath)
                        }
                    }

                    Divider().background(MuesliTheme.surfaceBorder)

                    aboutRow("App licenses") {
                        Button {
                            noticesFocus = .top
                        } label: {
                            HStack(spacing: MuesliTheme.spacing8) {
                                Text("Apache License 2.0 · Based on Muesli by Pranav Hari, MIT")
                                    .font(MuesliTheme.callout())
                                    .foregroundStyle(MuesliTheme.textSecondary)
                                MuesliIcon(.caretRight, size: MuesliTheme.glyphSmall)
                                    .foregroundStyle(MuesliTheme.textTertiary)
                            }
                        }
                        .buttonStyle(.muesli(.quiet, compresses: false))
                        .help("Open the license documents and third-party notices")
                        .accessibilityLabel("App licenses, Apache 2.0 and Upstream Muesli MIT")
                    }

                    Divider().background(MuesliTheme.surfaceBorder)

                    aboutRow("Third-party notices") {
                        Button {
                            noticesFocus = .top
                        } label: {
                            HStack(spacing: MuesliTheme.spacing8) {
                                Text("Libraries and fonts")
                                    .font(MuesliTheme.callout())
                                    .foregroundStyle(MuesliTheme.textSecondary)
                                MuesliIcon(.caretRight, size: MuesliTheme.glyphSmall)
                                    .foregroundStyle(MuesliTheme.textTertiary)
                            }
                        }
                        .buttonStyle(.muesli(.quiet, compresses: false))
                        .help("Open third-party notices and the bundled licenses")
                        .accessibilityLabel("Third-party notices, libraries and fonts")
                    }

                    Divider().background(MuesliTheme.surfaceBorder)

                    aboutRow("Model terms") {
                        Button {
                            noticesFocus = .modelTerms
                        } label: {
                            HStack(spacing: MuesliTheme.spacing8) {
                                Text("Model terms")
                                    .font(MuesliTheme.callout())
                                    .foregroundStyle(MuesliTheme.textSecondary)
                                MuesliIcon(.caretRight, size: MuesliTheme.glyphSmall)
                                    .foregroundStyle(MuesliTheme.textTertiary)
                            }
                        }
                        .buttonStyle(.muesli(.quiet, compresses: false))
                        .accessibilityLabel("Model terms")
                    }

                    Divider().background(MuesliTheme.surfaceBorder)

                    aboutRow("Acknowledgements") {
                        Button {
                            showsAcknowledgements.toggle()
                        } label: {
                            HStack(spacing: MuesliTheme.spacing8) {
                                Text("\(AboutAcknowledgements.acknowledgements.count) libraries and models")
                                    .font(MuesliTheme.callout())
                                    .foregroundStyle(MuesliTheme.textSecondary)
                                MuesliIcon(.caretDown, size: MuesliTheme.glyphSmall)
                                    .foregroundStyle(MuesliTheme.textTertiary)
                                    .rotationEffect(.degrees(showsAcknowledgements ? 180 : 0))
                            }
                        }
                        .buttonStyle(.muesli(.quiet, compresses: false))
                        .accessibilityLabel("Acknowledgements")
                        .accessibilityValue(showsAcknowledgements ? "Expanded" : "Collapsed")
                    }
                }

                if showsAcknowledgements {
                    aboutSection("Acknowledgements") {
                        ForEach(Array(AboutAcknowledgements.aboutPageSections().enumerated()), id: \.element.id) { item in
                            acknowledgementGroup(item.element, isFirst: item.offset == 0)
                        }
                    }
                }

                if ContributionSocialShare.completedWordMilestone(totalWords: appState.dictationStats.totalWords) != nil {
                    aboutSection("Spread the word") {
                        aboutRow("Share \(appName)") {
                            HStack(spacing: MuesliTheme.spacing12) {
                                Button("Post on X") { onShare(.tweetAboutMuesli) }
                                Button("LinkedIn") { onShare(.postOnLinkedIn) }
                            }
                            .buttonStyle(.muesli(.quiet, compresses: false))
                            .font(MuesliTheme.callout())
                            .foregroundStyle(MuesliTheme.accentText)
                        }
                    }
                }

                Spacer(minLength: MuesliTheme.spacing24)
            }
            .muesliPage()
            .padding(.bottom, MuesliTheme.spacing32)
        }
        .background(MuesliTheme.backgroundBase)
        .sheet(item: $noticesFocus) { focus in
            AboutNoticesView(focus: focus)
        }
    }

    // MARK: - VERSION BLOCK

    /// One version card naming the available and installed versions together, with the one
    /// Open updater action that invokes the app's existing updater directly.
    @ViewBuilder
    private var versionCard: some View {
        let block = versionBlock
        MuesliCard(inset: MuesliTheme.spacing16) {
            HStack(alignment: .center, spacing: MuesliTheme.spacing12) {
                MuesliStoredIcon(symbol: block.systemImage, size: MuesliTheme.glyphLarge)
                    .foregroundStyle(block.updateAvailable ? MuesliTheme.info : MuesliTheme.successText)
                    .frame(width: rem(32), height: rem(32))
                VStack(alignment: .leading, spacing: MuesliTheme.spacing2) {
                    Text(block.title)
                        .font(MuesliTheme.headline())
                        .foregroundStyle(MuesliTheme.textPrimary)
                    if let message = block.message {
                        Text(message)
                            .font(MuesliTheme.callout())
                            .foregroundStyle(MuesliTheme.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    if block.title == "Update check failed" {
                        Text("\(Self.menuBarUpdateGuidance) to try again.")
                            .font(MuesliTheme.caption())
                            .foregroundStyle(MuesliTheme.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Text(block.installedLine)
                        .font(MuesliTheme.caption())
                        .foregroundStyle(MuesliTheme.textSecondary)
                }
                Spacer(minLength: MuesliTheme.spacing12)
                if let updaterTitle = block.updaterTitle {
                    Button {
                        if let onOpenUpdater { onOpenUpdater() }
                    } label: {
                        HStack(spacing: MuesliTheme.spacing6) {
                            Text(updaterTitle)
                                .font(MuesliTheme.font(size: 13, weight: .medium))
                            MuesliIcon(.arrowRight, size: MuesliTheme.glyphSmall)
                        }
                        .padding(.horizontal, MuesliTheme.spacing12)
                        .frame(minHeight: MuesliTheme.controlHeight)
                    }
                    .buttonStyle(.muesli(.secondary))
                    .fixedSize()
                    .help("Open the updater")
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    // MARK: - COMPONENTS

    /// A group heading in sentence case at the 11 point semibold of every Settings group heading,
    /// held close to the card it names so the gap between groups stays larger than the one inside.
    @ViewBuilder
    private func aboutSection(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: MuesliTheme.spacing8) {
            Text(title)
                .font(MuesliTheme.sectionHeading())
                .foregroundStyle(MuesliTheme.textTertiary)
                .padding(.leading, rem(2))
                .accessibilityAddTraits(.isHeader)
            aboutCard(content: content)
        }
    }

    @ViewBuilder
    private func aboutCard(@ViewBuilder content: () -> some View) -> some View {
        MuesliCard(inset: MuesliTheme.spacing16) {
            VStack(alignment: .leading, spacing: 0) {
                content()
            }
        }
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
        .padding(.vertical, MuesliTheme.spacing6)
    }

    /// One acknowledgement group inside the card: its heading, then its rows split by dividers.
    @ViewBuilder
    private func acknowledgementGroup(_ section: AboutAcknowledgementSection, isFirst: Bool) -> some View {
        Text(section.group.rawValue)
            .font(MuesliTheme.sectionHeading())
            .foregroundStyle(MuesliTheme.textTertiary)
            .padding(.top, isFirst ? 0 : MuesliTheme.spacing16)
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
        .padding(.vertical, MuesliTheme.spacing6)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private func acknowledgement(_ entry: AboutAcknowledgement) -> some View {
        VStack(alignment: .leading, spacing: MuesliTheme.spacing4) {
            Text(entry.name)
                .font(MuesliTheme.font(size: 14, weight: .semibold))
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
        .padding(.vertical, MuesliTheme.spacing6)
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
                    .font(MuesliTheme.font(size: 13, weight: .medium))
            }
            .padding(.horizontal, MuesliTheme.spacing12)
            .padding(.vertical, MuesliTheme.spacing6)
            .frame(minWidth: rem(84))
            .frame(minHeight: MuesliTheme.controlHeight)
        }
        .buttonStyle(.muesli(.secondary))
    }
}
