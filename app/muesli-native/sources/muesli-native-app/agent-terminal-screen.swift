// ───────────────────────────────────────────────────────────────
// MODULE: Agent Terminal Screen
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import AppKit
import SwiftUI

// MARK: - 2. AGENT TERMINAL SCREEN
/// The Terminal face of the separate chat window. It starts a login shell in the operator's agent
/// folder and nothing before the click on Start, so opening the window, in either mode, never
/// launches a process. The start policy, the permanent notice and the private-mode face are
/// pure values the screen consults, so a test reaches every rule without a window.
struct AgentTerminalScreen: View {
    let appState: AppState
    let controller: MuesliController
    private let session = AgentTerminalSession.shared
    @State private var notice: AgentTerminalNotice?

    private var folder: String { appState.config.agentTerminalFolder }
    private var skillFolder: String { appState.config.agentTerminalSkillFolder }

    /// The exit code of the finished shell, when the session holds one.
    private var exitedCode: Int32? {
        if case .exited(let code) = session.state { return code }
        return nil
    }

    private var sessionExited: Bool {
        if case .exited = session.state { return true }
        return false
    }

    /// The face the screen draws, decided before any view builds, so the body stays a pure switch.
    private var face: AgentTerminalScreenFace {
        AgentTerminalScreenPolicy.face(
            privateMode: appState.privateMode,
            sessionRunning: session.state == .running,
            sessionExited: sessionExited
        )
    }

    var body: some View {
        let face = self.face
        VStack(spacing: 0) {
            if AgentTerminalScreenPolicy.noticeVisible(in: face) {
                AgentTerminalContentNoticeView()
            }
            switch face {
            case .setup:
                AgentTerminalSetupView(
                    agentFolder: folder,
                    skillFolder: skillFolder,
                    notice: notice,
                    onChooseAgentFolder: chooseAgentFolder,
                    onChooseSkillFolder: chooseSkillFolder,
                    onPrepare: prepare,
                    onStart: start
                )
            case .running:
                AgentTerminalView(session: session)
            case .exited:
                VStack(spacing: 0) {
                    AgentTerminalView(session: session)
                    AgentTerminalExitedBar(code: exitedCode, onRestart: start)
                }
            case .disabledPrivateMode:
                AgentTerminalDisabledView(stillRunning: session.shellWasStillRunning)
            }
        }
        .onChange(of: appState.privateMode) { _, isPrivate in
            guard isPrivate else { return }
            AccessibilityNotification.Announcement(
                AgentTerminalScreenPolicy.disabledTitle + ". " + AgentTerminalScreenPolicy.disabledDetail
            ).post()
        }
    }

    private func start() {
        // The Start and Restart buttons are the operator's action. The policy still refuses
        // while private mode is on, so no path starts a shell the operator did not ask for.
        switch AgentTerminalStartPolicy.decide(trigger: .operatorAction, privateMode: appState.privateMode) {
        case .allowed:
            do {
                session.start(plan: try AgentTerminalLaunchPlan.make(config: appState.config))
                notice = nil
            } catch {
                notice = AgentTerminalNotice(message: error.localizedDescription, isError: true)
            }
        case .refused(let refusal):
            notice = AgentTerminalNotice(message: refusal.reason, isError: true)
        }
    }

    private func prepare() {
        do {
            let result = try AgentTerminalFolderPreparer.prepare(folder: folder, skillFolder: skillFolder)
            notice = AgentTerminalNotice(
                message: result.changed
                    ? "Prepared the agent folder. Agents started there find the \(AppIdentity.displayName) skill."
                    : "The agent folder was already prepared.",
                isError: false
            )
        } catch {
            notice = AgentTerminalNotice(message: error.localizedDescription, isError: true)
        }
    }

    private func chooseAgentFolder() {
        chooseFolder(title: "Choose the agent folder", current: folder) { path in
            controller.updateConfig { $0.agentTerminalFolder = path }
        }
    }

    private func chooseSkillFolder() {
        chooseFolder(title: "Choose the \(AppIdentity.displayName) skill folder", current: skillFolder) { path in
            controller.updateConfig { $0.agentTerminalSkillFolder = path }
        }
    }

    private func chooseFolder(title: String, current: String, onPick: @escaping (String) -> Void) {
        let panel = NSOpenPanel()
        panel.title = title
        panel.prompt = "Choose"
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.canCreateDirectories = true
        panel.allowsMultipleSelection = false
        if !current.isEmpty {
            panel.directoryURL = URL(fileURLWithPath: current).deletingLastPathComponent()
        }
        NSApp.activate()
        if let window = NSApp.keyWindow ?? NSApp.mainWindow {
            panel.beginSheetModal(for: window) { response in
                guard response == .OK, let url = panel.url else { return }
                onPick(url.path)
            }
        } else {
            panel.begin { response in
                guard response == .OK, let url = panel.url else { return }
                onPick(url.path)
            }
        }
    }
}

// MARK: - 3. AGENT TERMINAL NOTICE
/// The outcome of the last Prepare or failed Start, shown under the folders until the next action.
struct AgentTerminalNotice: Equatable {
    let message: String
    let isError: Bool
}

// MARK: - 4. AGENT TERMINAL SETUP VIEW
/// The idle face of the Agent terminal. It takes plain values and closures, so it draws without an
/// app state or a controller, and it starts nothing itself: every action is the caller's closure.
struct AgentTerminalSetupView: View {
    let agentFolder: String
    let skillFolder: String
    let notice: AgentTerminalNotice?
    let onChooseAgentFolder: () -> Void
    let onChooseSkillFolder: () -> Void
    let onPrepare: () -> Void
    let onStart: () -> Void

    /// Wide enough for a home-relative path on one line, narrow enough to read as one column.
    static var columnWidth: CGFloat { rem(560) }
    /// Below this pane width a row's button moves under its text, so the text keeps a readable measure.
    static var compactWidth: CGFloat { rem(480) }
    /// One width for every row action, so Choose, Change and Prepare line up as a single column.
    static var actionWidth: CGFloat { rem(120) }
    /// The row icon tile, which also sets the notice's glyph column so both texts share one edge.
    private static var iconSize: CGFloat { rem(32) }

    private var canPrepare: Bool { !agentFolder.isEmpty && !skillFolder.isEmpty }
    private var canStart: Bool { !agentFolder.isEmpty }

    var body: some View {
        GeometryReader { proxy in
            let compact = proxy.size.width < Self.compactWidth
            ScrollView {
                column(compact: compact)
                    .frame(maxWidth: Self.columnWidth)
                    .padding(.horizontal, compact ? MuesliTheme.spacing16 : MuesliTheme.pageInset)
                    .padding(.top, MuesliTheme.spacing32)
                    // The extra bottom inset lifts the column a little above the middle, where an
                    // empty state reads as placed rather than dropped.
                    .padding(.bottom, MuesliTheme.spacing32 * 2)
                    .frame(maxWidth: .infinity, minHeight: proxy.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .background(MuesliTheme.backgroundBase)
        .onChange(of: notice) { _, newNotice in
            // The notice appears away from keyboard focus, so VoiceOver hears it only when told.
            guard let newNotice else { return }
            AccessibilityNotification.Announcement(Self.spokenNotice(newNotice)).post()
        }
    }

    private func column(compact: Bool) -> some View {
        VStack(spacing: MuesliTheme.spacing24) {
            header
            VStack(spacing: MuesliTheme.spacing12) {
                foldersCard(compact: compact)
                libraryCard(compact: compact)
                if let notice {
                    noticeLine(notice)
                }
            }
            startSection
        }
    }

    // MARK: - 5. HEADER
    private var header: some View {
        VStack(spacing: MuesliTheme.spacing16) {
            MuesliCard(style: .raised, inset: 0) {
                MuesliIcon(.terminalWindow, size: MuesliTheme.glyphMedium, weight: .line)
                    .foregroundStyle(MuesliTheme.accentText)
                    .frame(width: rem(34), height: rem(34))
            }
            .accessibilityHidden(true)
            VStack(spacing: MuesliTheme.spacing8) {
                Text("Agent terminal")
                    .font(MuesliTheme.title2())
                    .foregroundStyle(MuesliTheme.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Text("Run claude, opencode or pi from your agent folder.")
                    .font(MuesliTheme.body())
                    .foregroundStyle(MuesliTheme.textSecondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - 6. FOLDERS CARD
    private func foldersCard(compact: Bool) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            setupRow(
                symbol: "folder",
                title: "Agent folder",
                detail: nil,
                value: .path(agentFolder),
                compact: compact
            ) {
                // While nothing is chosen this is the screen's next step, so it carries the tint.
                chooseButton(path: agentFolder, folderName: "agent folder", isNextStep: agentFolder.isEmpty, action: onChooseAgentFolder)
            }
            rowDivider
            setupRow(
                symbol: "folder.badge.gearshape",
                title: "Skill folder",
                detail: nil,
                value: .path(skillFolder),
                compact: compact
            ) {
                chooseButton(path: skillFolder, folderName: "skill folder", isNextStep: false, action: onChooseSkillFolder)
            }
        }
        .background(MuesliTheme.backgroundRaised)
        .clipShape(RoundedRectangle(cornerRadius: MuesliTheme.cornerMedium))
        .overlay(
            RoundedRectangle(cornerRadius: MuesliTheme.cornerMedium)
                .strokeBorder(MuesliTheme.surfaceBorder, lineWidth: 1)
        )
    }

    /// The separate card row that states the whole-library consequence beside its own action.
    private func libraryCard(compact: Bool) -> some View {
        let layout = compact
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: MuesliTheme.spacing8))
            : AnyLayout(HStackLayout(alignment: .center, spacing: MuesliTheme.spacing12))
        return MuesliCard(style: .inset, inset: 0) {
            layout {
                HStack(alignment: compact ? .top : .center, spacing: MuesliTheme.spacing12) {
                    rowIcon("link")
                    VStack(alignment: .leading, spacing: MuesliTheme.spacing2) {
                        Text("Link your entire meeting library")
                            .font(MuesliTheme.headline())
                            .foregroundStyle(MuesliTheme.textPrimary)
                        Text("This adds AGENTS.md and links the skill and all saved meetings. Agents in this folder can read every meeting.")
                            .font(MuesliTheme.caption())
                            .foregroundStyle(MuesliTheme.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                Button(action: onPrepare) {
                    actionLabel("Prepare folder")
                }
                .buttonStyle(.muesli(.secondary))
                .fixedSize()
                .disabled(!canPrepare)
                .accessibilityLabel("Link your entire meeting library and prepare the folder")
                .padding(.leading, compact ? Self.iconSize + MuesliTheme.spacing12 : 0)
            }
            .padding(.horizontal, MuesliTheme.spacing16)
            .padding(.vertical, MuesliTheme.spacing12)
        }
    }

    private var rowDivider: some View {
        Rectangle()
            .fill(MuesliTheme.surfaceBorder)
            .frame(height: 1)
            .padding(.leading, MuesliTheme.spacing16 + Self.iconSize + MuesliTheme.spacing12)
            .accessibilityHidden(true)
    }

    /// What a row shows under its description: a chosen path, or nothing for an action row.
    private enum RowValue {
        case path(String)
        case none
    }

    private func setupRow<Action: View>(
        symbol: String,
        title: String,
        detail: String?,
        value: RowValue,
        compact: Bool,
        @ViewBuilder action: () -> Action
    ) -> some View {
        let layout = compact
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: MuesliTheme.spacing8))
            : AnyLayout(HStackLayout(alignment: .center, spacing: MuesliTheme.spacing12))
        return layout {
            HStack(alignment: compact ? .top : .center, spacing: MuesliTheme.spacing12) {
                rowIcon(symbol)
                rowText(title: title, detail: detail, value: value)
            }
            action()
                .padding(.leading, compact ? Self.iconSize + MuesliTheme.spacing12 : 0)
        }
        .padding(.horizontal, MuesliTheme.spacing16)
        .padding(.vertical, MuesliTheme.spacing12)
    }

    /// The glyph stays neutral in every state: whether a step is done is said in words below it,
    /// so the words alone carry it even when accent and secondary text are close in lightness.
    private func rowIcon(_ symbol: String) -> some View {
        MuesliStoredIcon(symbol: symbol, size: MuesliTheme.glyphMedium)
            .foregroundStyle(MuesliTheme.textSecondary)
            .frame(width: Self.iconSize, height: Self.iconSize)
            .background(MuesliTheme.surfacePrimary, in: RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall))
            .accessibilityHidden(true)
    }

    private func rowText(title: String, detail: String?, value: RowValue) -> some View {
        VStack(alignment: .leading, spacing: MuesliTheme.spacing2) {
            Text(title)
                .font(MuesliTheme.headline())
                .foregroundStyle(MuesliTheme.textPrimary)
            if let detail, !detail.isEmpty {
                Text(detail)
                    .font(MuesliTheme.caption())
                    .foregroundStyle(MuesliTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if case .path(let path) = value {
                pathLabel(path)
                    .padding(.top, MuesliTheme.spacing2)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private func pathLabel(_ path: String) -> some View {
        if path.isEmpty {
            Text("Not chosen")
                .font(MuesliTheme.caption())
                .foregroundStyle(MuesliTheme.textTertiary)
        } else {
            Text((path as NSString).abbreviatingWithTildeInPath)
                .font(MuesliTheme.font(size: AgentTerminalScreenMetrics.pathFontSize, design: .monospaced))
                .foregroundStyle(MuesliTheme.textSecondary)
                .lineLimit(1)
                .truncationMode(.middle)
                .help(path)
                .accessibilityLabel(path)
                .textSelection(.enabled)
                .focusable()
        }
    }

    private func chooseButton(path: String, folderName: String, isNextStep: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            actionLabel(path.isEmpty ? "Choose…" : "Change…")
        }
        .buttonStyle(.muesli(isNextStep ? .tinted : .secondary))
        .fixedSize()
        .accessibilityLabel(path.isEmpty ? "Choose the \(folderName)" : "Change the \(folderName)")
    }

    private func actionLabel(_ title: String) -> some View {
        Text(title)
            .font(MuesliTheme.captionMedium())
            .lineLimit(1)
            .padding(.horizontal, MuesliTheme.spacing12)
            .frame(width: Self.actionWidth, height: rem(28))
    }

    // MARK: - 7. NOTICE
    private func noticeLine(_ notice: AgentTerminalNotice) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: MuesliTheme.spacing12) {
            MuesliIcon((notice.isError) ? .warning : .checkCircle, size: MuesliTheme.glyphSmall, weight: .state)
                .frame(width: Self.iconSize)
                .accessibilityHidden(true)
            Text(notice.message)
                .font(MuesliTheme.captionMedium())
                .frame(maxWidth: .infinity, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
        }
        .foregroundStyle(notice.isError ? MuesliTheme.destructiveText : MuesliTheme.successText)
        .padding(.horizontal, MuesliTheme.spacing16)
        .padding(.vertical, MuesliTheme.spacing8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            notice.isError ? MuesliTheme.recording.opacity(MuesliTheme.destructiveTintRest) : MuesliTheme.backgroundRaised,
            in: RoundedRectangle(cornerRadius: MuesliTheme.cornerMedium)
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Self.spokenNotice(notice))
    }

    private static func spokenNotice(_ notice: AgentTerminalNotice) -> String {
        notice.isError ? "Error: \(notice.message)" : notice.message
    }

    // MARK: - 8. START
    private var startSection: some View {
        VStack(spacing: MuesliTheme.spacing8) {
            Button(action: onStart) {
                HStack(spacing: MuesliTheme.spacing6) {
                    MuesliIcon(.play, size: MuesliTheme.glyphSmall, weight: .state)
                    Text("Start shell")
                        .font(MuesliTheme.bodyMedium())
                }
                .padding(.horizontal, MuesliTheme.spacing24)
                .frame(minWidth: rem(128), minHeight: rem(36))
            }
            .buttonStyle(.muesli(.primary))
            .fixedSize()
            .disabled(!canStart)
            .accessibilityLabel("Start shell in the agent folder")
            Text(AgentTerminalScreenPolicy.startCaption)
                .font(MuesliTheme.caption())
                .foregroundStyle(MuesliTheme.textSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - 9. AGENT TERMINAL EXITED BAR
/// The strip under a shell that has ended. Restart is the caller's closure, so nothing restarts by itself.
struct AgentTerminalExitedBar: View {
    let code: Int32?
    let onRestart: () -> Void

    var body: some View {
        HStack(spacing: MuesliTheme.spacing8) {
            MuesliIcon(.stopCircle, size: MuesliTheme.glyphMedium)
                .foregroundStyle(MuesliTheme.textTertiary)
                .accessibilityHidden(true)
            Text(code.map { "The shell ended with exit code \($0)." } ?? "The shell ended.")
                .font(MuesliTheme.callout())
                .foregroundStyle(MuesliTheme.textSecondary)
                .lineLimit(1)
                .truncationMode(.tail)
            Spacer(minLength: MuesliTheme.spacing12)
            Button(action: onRestart) {
                HStack(spacing: MuesliTheme.spacing6) {
                    MuesliIcon(.arrowClockwise, size: MuesliTheme.glyphSmall)
                    Text("Restart")
                        .font(MuesliTheme.captionMedium())
                }
                .padding(.horizontal, MuesliTheme.spacing12)
                .frame(height: rem(28))
            }
            .buttonStyle(.muesli(.primary))
            .fixedSize()
            .accessibilityLabel("Restart the agent terminal")
        }
        .padding(.horizontal, MuesliTheme.spacing16)
        .padding(.vertical, MuesliTheme.spacing8)
        .background(MuesliTheme.backgroundRaised)
        .overlay(alignment: .top) {
            Rectangle()
                .fill(MuesliTheme.surfaceBorder)
                .frame(height: 1)
                .accessibilityHidden(true)
        }
    }
}

// MARK: - 10. AGENT TERMINAL CONTENT NOTICE
/// The permanent notice about where content goes, drawn at the top of every face of the
/// screen. It carries no dismiss control, so no state can hide it, and its wording is the
/// one constant the guardrail tests pin.
struct AgentTerminalContentNoticeView: View {
    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: MuesliTheme.spacing12) {
            MuesliIcon(.warning, size: MuesliTheme.glyphSmall, weight: .line)
                .foregroundStyle(MuesliTheme.warningText)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: MuesliTheme.spacing2) {
                Text(AgentTerminalContentNotice.lead)
                    .font(MuesliTheme.caption().weight(.semibold))
                    .foregroundStyle(MuesliTheme.textPrimary)
                Text(AgentTerminalContentNotice.detail)
                    .font(MuesliTheme.caption())
                    .foregroundStyle(MuesliTheme.textSecondary)
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, MuesliTheme.spacing16)
        .padding(.vertical, MuesliTheme.spacing12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(MuesliTheme.backgroundRaised)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(MuesliTheme.surfaceBorder)
                .frame(height: 1)
                .accessibilityHidden(true)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(AgentTerminalContentNotice.text)
    }
}

// MARK: - 11. AGENT TERMINAL DISABLED VIEW
/// The face the screen shows while private mode is on. It names private mode first, explains
/// that Terminal is unavailable and where to review the setting, and never turns private mode off
/// by itself. The screen draws the same permanent notice above it that every other face carries.
struct AgentTerminalDisabledView: View {
    var stillRunning = false

    var body: some View {
        VStack(spacing: MuesliTheme.spacing12) {
            Spacer(minLength: 0)
            MuesliIcon(.eyeSlash, size: MuesliTheme.glyphDisplay, weight: .display)
                .foregroundStyle(MuesliTheme.textTertiary)
                .accessibilityHidden(true)
            Text(AgentTerminalScreenPolicy.disabledTitle)
                .font(MuesliTheme.title3())
                .foregroundStyle(MuesliTheme.textPrimary)
                .multilineTextAlignment(.center)
            Text(AgentTerminalScreenPolicy.disabledDetail)
                .font(MuesliTheme.body())
                .foregroundStyle(MuesliTheme.textSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: rem(420))
            if stillRunning {
                Text(AgentTerminalScreenPolicy.stillRunningMessage)
                    .font(MuesliTheme.caption())
                    .foregroundStyle(MuesliTheme.textSecondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: rem(420))
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, MuesliTheme.pageInset)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(MuesliTheme.backgroundBase)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(stillRunning
            ? AgentTerminalScreenPolicy.disabledMessage + " " + AgentTerminalScreenPolicy.stillRunningMessage
            : AgentTerminalScreenPolicy.disabledMessage)
    }
}

// MARK: - 12. AGENT TERMINAL SCREEN METRICS
/// The monospaced size of the chosen shell path, in unzoomed points for the theme to scale.
private enum AgentTerminalScreenMetrics {
    static let pathFontSize: CGFloat = 12
}
