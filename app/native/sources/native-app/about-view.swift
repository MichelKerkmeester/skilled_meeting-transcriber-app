// ───────────────────────────────────────────────────────────────
// MODULE: About View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI
import TranscriberCore

struct AboutView: View {
    let appState: AppState
    let onShare: (ContributionMilestoneAction) -> Void
    let onOpenManualDiagnosticReport: () -> Void
    let onSetAutomaticDiagnosticIssuePrompts: (Bool) -> Void
    /// Invokes the app's existing updater. The Settings page wires the controller's own update
    /// check here, so the version block opens the updater directly instead of naming a path.
    var onOpenUpdater: (() -> Void)? = nil

    static let tagline = AppIdentity.tagline

    @Environment(\.transcriberPageWidth) private var pageWidth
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

    /// The fallback guidance of a failed update check for a block without a button, naming the menu
    /// bar path the installed updater still answers to.
    static let menuBarUpdateGuidance = "Use Check for Updates in the menu bar icon to try again."

    var body: some View {
        // The same column, insets and grouped cards as the other Settings sections, so switching
        // from General to About shifts nothing.
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                // The heading is the one every section wears, at their height, with the tagline
                // under it.
                SettingsPaneTitle(title: "About \(appName)")
                    .padding(.top, TranscriberTheme.spacing16)
                Text(Self.tagline)
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)

                versionCard
                    .padding(.top, TranscriberTheme.spacing16)

                // MARK: - 1. SUPPORT
                SettingsGroup(title: "Support") {
                    SettingsRow(label: "Support development", controlWidth: nil) {
                        HStack(spacing: TranscriberTheme.spacing8) {
                            actionButton("Coffee", trailing: .arrowUpRight) {
                                if let url = URL(string: coffeeURL) { NSWorkspace.shared.open(url) }
                            }
                            actionButton("Source code", trailing: .arrowUpRight) {
                                if let url = URL(string: githubURL) { NSWorkspace.shared.open(url) }
                            }
                        }
                    }

                    SettingsDivider()

                    SettingsRow(label: "Report a problem", controlWidth: nil) {
                        actionButton("Open report") {
                            onOpenManualDiagnosticReport()
                        }
                    }

                    SettingsDivider()

                    SettingsRow(label: "Automatic issue reporting prompts", controlWidth: nil) {
                        Toggle("Auto reporting", isOn: Binding(
                            get: { appState.config.enableAutomaticDiagnosticIssuePrompts },
                            set: onSetAutomaticDiagnosticIssuePrompts
                        ))
                        .toggleStyle(.transcriberSwitch)
                        .labelsHidden()
                        .help("Suggest opening a GitHub issue after an app error")
                        .accessibilityLabel("Automatic issue reporting prompts")
                    }
                }

                // MARK: - 2. LOCAL DATA AND LICENSES
                SettingsGroup(title: "Local data and licenses") {
                    SettingsRow(label: "App data", controlWidth: nil) {
                        openDataFolderButton
                    }

                    SettingsDivider()

                    aboutLinkRow("App licenses", detail: "Apache License 2.0 · Based on work by Pranav Hari, MIT",
                                 help: "Open the license documents and third-party notices") {
                        noticesFocus = .top
                    }

                    SettingsDivider()

                    aboutLinkRow("Third-party notices", detail: "Libraries and fonts",
                                 help: "Open third-party notices and the bundled licenses") {
                        noticesFocus = .thirdParty
                    }

                    SettingsDivider()

                    aboutLinkRow("Model terms", detail: "Licenses and usage policies",
                                 help: "Open the model licenses and usage policies") {
                        noticesFocus = .modelTerms
                    }

                    SettingsDivider()

                    // The whole row opens the credits, as the link rows above it do.
                    Button {
                        showsAcknowledgements.toggle()
                    } label: {
                        SettingsRow(label: "Acknowledgements", controlWidth: nil) {
                            HStack(spacing: TranscriberTheme.spacing8) {
                                Text("\(AboutAcknowledgements.acknowledgements.count) libraries and models")
                                    .font(TranscriberTheme.caption())
                                    .foregroundStyle(TranscriberTheme.textSecondary)
                                TranscriberIcon(.caretDown, size: TranscriberTheme.glyphSmall)
                                    .foregroundStyle(TranscriberTheme.textTertiary)
                                    .rotationEffect(.degrees(showsAcknowledgements ? 180 : 0))
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.transcriber(.quiet, compresses: false))
                    .accessibilityLabel("Acknowledgements")
                    .accessibilityValue(showsAcknowledgements ? "Expanded" : "Collapsed")
                }

                if showsAcknowledgements {
                    SettingsGroup(title: "Acknowledgements") {
                        VStack(alignment: .leading, spacing: 0) {
                            ForEach(Array(AboutAcknowledgements.aboutPageSections().enumerated()), id: \.element.id) { item in
                                acknowledgementGroup(item.element, isFirst: item.offset == 0)
                            }
                        }
                        .padding(.vertical, TranscriberTheme.spacing12)
                    }
                }

                if ContributionSocialShare.completedWordMilestone(totalWords: appState.dictationStats.totalWords) != nil {
                    SettingsGroup(title: "Spread the word") {
                        SettingsRow(label: "Share \(appName)", controlWidth: nil) {
                            HStack(spacing: TranscriberTheme.spacing8) {
                                actionButton("Post on X", trailing: .arrowUpRight) { onShare(.tweetAboutTranscriber) }
                                actionButton("LinkedIn", trailing: .arrowUpRight) { onShare(.postOnLinkedIn) }
                            }
                        }
                    }
                }
            }
            .environment(\.settingsGroupStyle, .formCard)
            .frame(maxWidth: SettingsPageMetrics.formWidth)
            .padding(.horizontal, TranscriberFluidLength.pageGutter.points(width: pageWidth))
            .padding(.top, rem(SettingsFormMetrics.formTopInset))
            .padding(.bottom, TranscriberTheme.spacing32)
            .frame(maxWidth: .infinity)
        }
        .background(TranscriberTheme.backgroundBase)
        .sheet(item: $noticesFocus) { focus in
            AboutNoticesView(focus: focus)
        }
    }

    // MARK: - VERSION BLOCK

    /// One version card: an icon, a title and one line, with the one button that invokes the
    /// app's existing updater directly. The line is the installed version, or the
    /// updater's reason when it has one, and the version then joins the title.
    @ViewBuilder
    private var versionCard: some View {
        let block = versionBlock
        TranscriberCard(style: .raised, inset: rem(SettingsFormMetrics.cardRowInset)) {
            HStack(alignment: .center, spacing: TranscriberTheme.spacing12) {
                TranscriberStoredIcon(symbol: block.systemImage, size: TranscriberTheme.glyphLarge)
                    .foregroundStyle(block.updateAvailable ? TranscriberTheme.info
                        : (block.showsWarningTone ? TranscriberStatusTone.warning.ink : TranscriberTheme.successText))
                    .frame(width: TranscriberTheme.glyphDisplay, height: TranscriberTheme.glyphDisplay)
                VStack(alignment: .leading, spacing: TranscriberTheme.spacing2) {
                    // The reason names the way out, so it wraps to two lines and is never cut. The
                    // installed version moves up to the title then, so the cards below jump one
                    // line at most between two update states.
                    if let reason = Self.reasonLine(block) {
                        ViewThatFits(in: .horizontal) {
                            HStack(alignment: .firstTextBaseline, spacing: TranscriberTheme.spacing8) {
                                versionTitle(block)
                                installedText(block)
                            }
                            VStack(alignment: .leading, spacing: TranscriberTheme.spacing2) {
                                versionTitle(block)
                                installedText(block)
                            }
                        }
                        Text(reason)
                            .font(TranscriberTheme.callout())
                            .foregroundStyle(TranscriberTheme.textSecondary)
                            .lineLimit(2)
                            .fixedSize(horizontal: false, vertical: true)
                    } else {
                        versionTitle(block)
                        installedText(block)
                    }
                }
                Spacer(minLength: TranscriberTheme.spacing12)
                if let updaterTitle = block.updaterTitle {
                    actionButton(updaterTitle, trailing: .arrowRight) {
                        if let onOpenUpdater { onOpenUpdater() }
                    }
                    .fixedSize()
                    .help("Open the updater")
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func versionTitle(_ block: AboutVersionBlock) -> some View {
        Text(block.title)
            .font(TranscriberTheme.headline())
            .foregroundStyle(TranscriberTheme.textPrimary)
    }

    private func installedText(_ block: AboutVersionBlock) -> some View {
        Text(block.installedLine)
            .font(TranscriberTheme.callout())
            .foregroundStyle(TranscriberTheme.textSecondary)
            .lineLimit(1)
    }

    /// The reason line: what the updater says. The menu bar path joins it only where a failed
    /// check has no button of its own, since a button that tries again says it already. Nil when
    /// the state has nothing to add, so the installed line stands alone under the title.
    static func reasonLine(_ block: AboutVersionBlock) -> String? {
        var parts: [String] = []
        if let message = block.message { parts.append(message) }
        if block.showsUpdateFallback, block.updaterTitle == nil { parts.append(menuBarUpdateGuidance) }
        return parts.isEmpty ? nil : parts.joined(separator: " ")
    }

    /// The one line under the title: what the updater says and the version that is installed.
    static func versionLine(_ block: AboutVersionBlock) -> String {
        var parts: [String] = []
        if let reason = reasonLine(block) { parts.append(reason) }
        parts.append(block.installedLine)
        return parts.joined(separator: " ")
    }

    // MARK: - COMPONENTS

    /// A row that opens the notices sheet: the whole settings row is the button, its name with the
    /// supporting line beneath it and a trailing chevron.
    private func aboutLinkRow(_ label: String, detail: String, help: String,
                              action: @escaping () -> Void) -> some View {
        Button(action: action) {
            SettingsRow(label: label, description: detail, controlWidth: nil) {
                TranscriberIcon(.caretRight, size: TranscriberTheme.glyphSmall)
                    .foregroundStyle(TranscriberTheme.textTertiary)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.transcriber(.quiet, compresses: false))
        .help(help)
        .accessibilityLabel("\(label), \(detail)")
    }

    /// One acknowledgement group inside the card: its heading, then its rows split by dividers.
    @ViewBuilder
    private func acknowledgementGroup(_ section: AboutAcknowledgementSection, isFirst: Bool) -> some View {
        Text(section.group.rawValue)
            .font(TranscriberTheme.sectionHeading())
            .foregroundStyle(TranscriberTheme.textTertiary)
            .padding(.top, isFirst ? 0 : TranscriberTheme.spacing16)
            .padding(.bottom, TranscriberTheme.spacing4)
            .accessibilityAddTraits(.isHeader)
        ForEach(Array(section.entries.enumerated()), id: \.element.id) { item in
            if item.offset > 0 {
                SettingsDivider()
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
        HStack(alignment: .firstTextBaseline, spacing: TranscriberTheme.spacing12) {
            Text(entry.name)
                .font(TranscriberTheme.body())
                .foregroundStyle(TranscriberTheme.textPrimary)
                .layoutPriority(1)
            Spacer(minLength: TranscriberTheme.spacing12)
            Text(entry.license)
                .font(TranscriberTheme.caption())
                .foregroundStyle(TranscriberTheme.textTertiary)
                .multilineTextAlignment(.trailing)
        }
        .padding(.vertical, TranscriberTheme.spacing6)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private func acknowledgement(_ entry: AboutAcknowledgement) -> some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing4) {
            Text(entry.name)
                .font(TranscriberTheme.headline())
                .foregroundStyle(TranscriberTheme.textPrimary)
            Text(entry.summary)
                .font(TranscriberTheme.callout())
                .foregroundStyle(TranscriberTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            Text("\(entry.license) · \(entry.copyright)")
                .font(TranscriberTheme.caption())
                .foregroundStyle(TranscriberTheme.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, TranscriberTheme.spacing6)
        .accessibilityElement(children: .combine)
    }

    private func actionButton(_ title: String, trailing: TranscriberPhosphorName? = nil,
                              action: @escaping () -> Void) -> some View {
        Button(action: action) {
            TranscriberButtonLabel(title, trailing: trailing)
        }
        .buttonStyle(.transcriber(.secondary, size: .regular))
    }

    /// The one button with a glyph before its words, on the padded label's own measures.
    private var openDataFolderButton: some View {
        Button {
            NSWorkspace.shared.selectFile(nil, inFileViewerRootedAtPath: appDataPath)
        } label: {
            HStack(spacing: TranscriberTheme.spacing6) {
                TranscriberStoredIcon(symbol: "folder", size: TranscriberTheme.glyphSmall)
                Text("Open data folder")
                    .font(TranscriberTheme.captionMedium())
            }
            .padding(.horizontal, TranscriberTheme.spacing10)
            .frame(minHeight: TranscriberTheme.controlHeight)
        }
        .buttonStyle(.transcriber(.secondary, size: .regular))
    }
}
