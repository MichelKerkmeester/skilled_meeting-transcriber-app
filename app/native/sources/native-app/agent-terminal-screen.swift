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
    let controller: TranscriberController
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
                AgentTerminalDisabledView(stillRunning: session.shellWasStillRunning,
                                          onShowPrivacySwitch: showPrivacySwitch)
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
                try AgentTerminalFolderPreparer.refreshGuide(in: folder)
                session.start(plan: try AgentTerminalLaunchPlan.make(config: appState.config))
                notice = nil
            } catch {
                notice = AgentTerminalNotice(message: error.localizedDescription, isError: true)
            }
        case .refused(let refusal):
            notice = AgentTerminalNotice(message: refusal.reason, isError: true)
        }
    }

    /// The Privacy switch stands on the Meetings page, so the button opens the main window there.
    /// It changes nothing: only the person turns private mode off.
    private func showPrivacySwitch() {
        controller.showMeetingsHome()
        controller.openHistoryWindow(tab: .meetings)
    }

    private func prepare() {
        controller.adoptMovedSkillPaths()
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
    /// The least width of Start shell, in unzoomed points.
    private static let startButtonMinimumWidth: CGFloat = 128

    let agentFolder: String
    let skillFolder: String
    let notice: AgentTerminalNotice?
    let onChooseAgentFolder: () -> Void
    let onChooseSkillFolder: () -> Void
    let onPrepare: () -> Void
    let onStart: () -> Void

    /// Wide enough for a home-relative path on one line, narrow enough to read as one column.
    static var columnWidth: CGFloat { rem(592) }
    /// Below this pane width a row's button moves under its text, so the text keeps a readable measure.
    static var compactWidth: CGFloat { rem(560) }
    /// The row icon tile, which also sets the notice's glyph column so both texts share one edge.
    private static var iconSize: CGFloat { rem(32) }

    private var canPrepare: Bool { !agentFolder.isEmpty && !skillFolder.isEmpty }
    private var canStart: Bool { !agentFolder.isEmpty }

    var body: some View {
        GeometryReader { proxy in
            let compact = proxy.size.width < Self.compactWidth
            // The column as drawn where it fits, then with tighter gaps, and only in a window too
            // low even for those a scroll that rests on whole parts.
            ViewThatFits(in: .vertical) {
                placed(column(compact: compact, gaps: .roomy), gaps: .roomy)
                    .frame(maxHeight: .infinity)
                placed(column(compact: compact, gaps: .tight), gaps: .tight)
                    .frame(maxHeight: .infinity)
                AgentTerminalRestingScroll {
                    placed(column(compact: compact, gaps: .tight), gaps: .tight)
                        .coordinateSpace(name: AgentTerminalScreenMetrics.columnSpace)
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
        .background(TranscriberTheme.backgroundBase)
        .onChange(of: notice) { _, newNotice in
            // The notice appears away from keyboard focus, so VoiceOver hears it only when told.
            guard let newNotice else { return }
            AccessibilityNotification.Announcement(Self.spokenNotice(newNotice)).post()
        }
    }

    private func column(compact: Bool, gaps: AgentTerminalColumnGaps) -> some View {
        VStack(spacing: gaps.section) {
            header(gaps: gaps)
                .agentTerminalRestEdge()
            VStack(spacing: gaps.cards) {
                foldersCard(compact: compact)
                libraryCard(compact: compact)
                    .agentTerminalRestEdge()
                if let notice {
                    noticeLine(notice)
                        .agentTerminalRestEdge()
                }
            }
            startSection
        }
    }

    /// The column at its width and insets. The deeper bottom inset of the roomy form lifts it a
    /// little above the middle, where an empty state reads as placed rather than dropped.
    private func placed(_ column: some View, gaps: AgentTerminalColumnGaps) -> some View {
        column
            .frame(maxWidth: Self.columnWidth)
            .padding(.horizontal, TranscriberTheme.pageInset)
            .padding(.top, gaps.top)
            .padding(.bottom, gaps.bottom)
            .frame(maxWidth: .infinity)
    }

    // MARK: - 5. HEADER
    private func header(gaps: AgentTerminalColumnGaps) -> some View {
        VStack(spacing: gaps.header) {
            // The size and fill of the row tiles below, so the glyph reads as one of their family.
            TranscriberIcon(.terminalWindow, size: TranscriberTheme.glyphMedium, weight: .line)
                .foregroundStyle(TranscriberTheme.accentText)
                .frame(width: Self.iconSize, height: Self.iconSize)
                .background(TranscriberTheme.surfacePrimary, in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium))
                .accessibilityHidden(true)
            VStack(spacing: gaps.headerText) {
                Text("Agent terminal")
                    .font(TranscriberTheme.title2())
                    .foregroundStyle(TranscriberTheme.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Text("Run claude, opencode or pi from your agent folder.")
                    .font(TranscriberTheme.body())
                    .foregroundStyle(TranscriberTheme.textSecondary)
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
            .agentTerminalRestEdge()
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
            .agentTerminalRestEdge()
        }
        .background(TranscriberTheme.backgroundRaised)
        .clipShape(RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium))
        .overlay(
            RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium)
                .strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: 1)
        )
    }

    /// The separate card row that states the whole-library consequence beside its own action.
    private func libraryCard(compact: Bool) -> some View {
        let layout = compact
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: TranscriberTheme.spacing8))
            : AnyLayout(HStackLayout(alignment: .top, spacing: TranscriberTheme.spacing12))
        return TranscriberCard(style: .inset, inset: 0) {
            layout {
                HStack(alignment: .top, spacing: TranscriberTheme.spacing12) {
                    rowIcon("link")
                    VStack(alignment: .leading, spacing: TranscriberTheme.spacing2) {
                        Text("Link your entire meeting library")
                            .font(TranscriberTheme.headline())
                            .foregroundStyle(TranscriberTheme.textPrimary)
                        Text("This adds AGENTS.md and links the skill and all saved meetings. Agents in this folder can read every meeting.")
                            .font(TranscriberTheme.caption())
                            .foregroundStyle(TranscriberTheme.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                Button(action: onPrepare) {
                    TranscriberButtonLabel("Prepare folder")
                }
                .buttonStyle(.transcriber(.secondary, size: .regular))
                .fixedSize()
                .disabled(!canPrepare)
                .accessibilityLabel("Link your entire meeting library and prepare the folder")
                .padding(.leading, compact ? Self.iconSize + TranscriberTheme.spacing12 : 0)
            }
            .padding(.horizontal, TranscriberTheme.spacing16)
            .padding(.vertical, TranscriberTheme.spacing12)
        }
    }

    private var rowDivider: some View {
        Rectangle()
            .fill(TranscriberTheme.surfaceBorder)
            .frame(height: 1)
            .padding(.leading, TranscriberTheme.spacing16 + Self.iconSize + TranscriberTheme.spacing12)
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
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: TranscriberTheme.spacing8))
            : AnyLayout(HStackLayout(alignment: .center, spacing: TranscriberTheme.spacing12))
        return layout {
            HStack(alignment: compact ? .top : .center, spacing: TranscriberTheme.spacing12) {
                rowIcon(symbol)
                rowText(title: title, detail: detail, value: value)
            }
            action()
                .padding(.leading, compact ? Self.iconSize + TranscriberTheme.spacing12 : 0)
        }
        .padding(.horizontal, TranscriberTheme.spacing16)
        .padding(.vertical, TranscriberTheme.spacing12)
    }

    /// The glyph stays neutral in every state: whether a step is done is said in words below it,
    /// so the words alone carry it even when accent and secondary text are close in lightness.
    private func rowIcon(_ symbol: String) -> some View {
        TranscriberStoredIcon(symbol: symbol, size: TranscriberTheme.glyphMedium)
            .foregroundStyle(TranscriberTheme.textSecondary)
            .frame(width: Self.iconSize, height: Self.iconSize)
            .background(TranscriberTheme.surfacePrimary, in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium))
            .accessibilityHidden(true)
    }

    private func rowText(title: String, detail: String?, value: RowValue) -> some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing2) {
            Text(title)
                .font(TranscriberTheme.headline())
                .foregroundStyle(TranscriberTheme.textPrimary)
            if let detail, !detail.isEmpty {
                Text(detail)
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if case .path(let path) = value {
                pathLabel(path)
                    .padding(.top, TranscriberTheme.spacing2)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private func pathLabel(_ path: String) -> some View {
        if path.isEmpty {
            Text("Not chosen")
                .font(TranscriberTheme.caption())
                .foregroundStyle(TranscriberTheme.textTertiary)
        } else {
            Text((path as NSString).abbreviatingWithTildeInPath)
                .font(TranscriberTheme.font(size: AgentTerminalScreenMetrics.pathFontSize, design: .monospaced))
                .foregroundStyle(TranscriberTheme.textSecondary)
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
            TranscriberButtonLabel(path.isEmpty ? "Choose…" : "Change…")
        }
        .buttonStyle(.transcriber(isNextStep ? .tinted : .secondary, size: .regular))
        .fixedSize()
        .accessibilityLabel(path.isEmpty ? "Choose the \(folderName)" : "Change the \(folderName)")
    }

    // MARK: - 7. NOTICE
    private func noticeLine(_ notice: AgentTerminalNotice) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: TranscriberTheme.spacing12) {
            TranscriberIcon((notice.isError) ? .warning : .checkCircle, size: TranscriberTheme.glyphMedium, weight: .state)
                .frame(width: Self.iconSize)
                .accessibilityHidden(true)
            Text(notice.message)
                .font(TranscriberTheme.captionMedium())
                .frame(maxWidth: .infinity, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
        }
        .foregroundStyle(notice.isError ? TranscriberTheme.destructiveText : TranscriberTheme.successText)
        .padding(.horizontal, TranscriberTheme.spacing16)
        .padding(.vertical, TranscriberTheme.spacing8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            notice.isError ? TranscriberTheme.recording.opacity(TranscriberTheme.destructiveTintRest) : TranscriberTheme.backgroundRaised,
            in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium)
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Self.spokenNotice(notice))
    }

    private static func spokenNotice(_ notice: AgentTerminalNotice) -> String {
        notice.isError ? "Error: \(notice.message)" : notice.message
    }

    // MARK: - 8. START
    private var startSection: some View {
        VStack(spacing: TranscriberTheme.spacing8) {
            Button(action: onStart) {
                HStack(spacing: TranscriberTheme.spacing6) {
                    TranscriberIcon(.play, size: TranscriberTheme.glyphSmall, weight: .state)
                    Text("Start shell")
                        .font(TranscriberControlSize.large.font())
                }
                .padding(.horizontal, TranscriberTheme.spacing24)
                .frame(minWidth: rem(Self.startButtonMinimumWidth))
            }
            .buttonStyle(.transcriber(.primary, size: .large))
            .fixedSize()
            .disabled(!canStart)
            .accessibilityLabel("Start shell in the agent folder")
            .agentTerminalRestEdge()
            Text(AgentTerminalScreenPolicy.startCaption)
                .font(TranscriberTheme.caption())
                .foregroundStyle(TranscriberTheme.textSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .agentTerminalRestEdge()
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
        HStack(spacing: TranscriberTheme.spacing8) {
            TranscriberIcon(.stopCircle, size: TranscriberTheme.glyphMedium)
                .foregroundStyle(TranscriberTheme.textTertiary)
                .accessibilityHidden(true)
            Text(code.map { "The shell ended with exit code \($0)." } ?? "The shell ended.")
                .font(TranscriberTheme.callout())
                .foregroundStyle(TranscriberTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: TranscriberTheme.spacing12)
            Button(action: onRestart) {
                HStack(spacing: TranscriberTheme.spacing6) {
                    TranscriberIcon(.arrowClockwise, size: TranscriberTheme.glyphSmall)
                    Text("Restart")
                        .font(TranscriberTheme.captionMedium())
                }
                .padding(.horizontal, rem(TranscriberControlSize.regular.sidePadding))
            }
            .buttonStyle(.transcriber(.primary, size: .regular))
            .fixedSize()
            .accessibilityLabel("Restart the agent terminal")
        }
        .padding(.horizontal, TranscriberTheme.pageInset)
        .padding(.vertical, TranscriberTheme.spacing8)
        .background(TranscriberTheme.backgroundRaised)
        .overlay(alignment: .top) {
            Rectangle()
                .fill(TranscriberTheme.surfaceBorder)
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
        HStack(alignment: .firstTextBaseline, spacing: TranscriberTheme.spacing12) {
            TranscriberIcon(.warning, size: TranscriberTheme.glyphMedium, weight: .line)
                .foregroundStyle(TranscriberTheme.warningText)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing2) {
                Text(AgentTerminalContentNotice.lead)
                    .font(TranscriberTheme.caption().weight(.semibold))
                    .foregroundStyle(TranscriberTheme.textPrimary)
                Text(AgentTerminalContentNotice.detail)
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textSecondary)
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, TranscriberTheme.pageInset)
        .padding(.vertical, TranscriberTheme.spacing12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(TranscriberTheme.backgroundRaised)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(TranscriberTheme.surfaceBorder)
                .frame(height: 1)
                .accessibilityHidden(true)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(AgentTerminalContentNotice.text)
    }
}

// MARK: - 11. AGENT TERMINAL DISABLED VIEW
/// The face the screen shows while Privacy mode is on. It names the mode first, explains
/// that Terminal is unavailable and where to review the setting, offers a way to the switch and
/// never turns the mode off by itself. The screen draws the same permanent notice above it that
/// every other face carries.
struct AgentTerminalDisabledView: View {
    static let showSwitchTitle = "Show Privacy switch"

    var stillRunning = false
    var onShowPrivacySwitch: () -> Void = {}

    var body: some View {
        // The shared empty page: its words and its button stay separate elements, so VoiceOver and
        // Tab both reach the button.
        TranscriberEmptyState(symbol: "eye.slash", title: AgentTerminalScreenPolicy.disabledTitle, detail: detail) {
            Button(action: onShowPrivacySwitch) { TranscriberButtonLabel(Self.showSwitchTitle) }
                .buttonStyle(.transcriber(.secondary, size: .regular))
                .fixedSize()
        }
        .padding(.horizontal, TranscriberTheme.pageInset)
        .transcriberEmptyPlacement()
        .background(TranscriberTheme.backgroundBase)
    }

    /// Where to turn the mode off and, once, that a stubborn shell had to be ended.
    private var detail: String {
        stillRunning
            ? AgentTerminalScreenPolicy.disabledDetail + "\n" + AgentTerminalScreenPolicy.stillRunningMessage
            : AgentTerminalScreenPolicy.disabledDetail
    }
}

// MARK: - 12. AGENT TERMINAL SCREEN METRICS
/// The monospaced size of the chosen shell path, in unzoomed points for the theme to scale.
private enum AgentTerminalScreenMetrics {
    static let pathFontSize: CGFloat = 12
    /// The space the setup column's parts report their bottom edges in.
    static let columnSpace = "agentTerminal.column"
    /// The space the resting scroll measures the column against.
    static let viewportSpace = "agentTerminal.viewport"
}

// MARK: - 13. SETUP COLUMN GAPS
/// The room between the parts of the setup column, from the shared spacing ladder.
private struct AgentTerminalColumnGaps {
    let top: CGFloat
    let bottom: CGFloat
    let section: CGFloat
    let cards: CGFloat
    let header: CGFloat
    let headerText: CGFloat

    static var roomy: AgentTerminalColumnGaps {
        .init(top: TranscriberTheme.spacing32, bottom: TranscriberTheme.spacing32 * 2,
              section: TranscriberTheme.spacing24, cards: TranscriberTheme.spacing12,
              header: TranscriberTheme.spacing16, headerText: TranscriberTheme.spacing8)
    }

    static var tight: AgentTerminalColumnGaps {
        .init(top: TranscriberTheme.spacing8, bottom: TranscriberTheme.spacing8,
              section: TranscriberTheme.spacing12, cards: TranscriberTheme.spacing8,
              header: TranscriberTheme.spacing8, headerText: TranscriberTheme.spacing4)
    }
}

// MARK: - 14. RESTING SCROLL
/// The bottom edge of every part of the column, in drawn points from its top.
private struct AgentTerminalRestEdges: PreferenceKey {
    static let defaultValue: [CGFloat] = []

    static func reduce(value: inout [CGFloat], nextValue: () -> [CGFloat]) {
        value.append(contentsOf: nextValue())
    }
}

private extension View {
    /// Names this view's foot as a place the resting scroll may stop.
    func agentTerminalRestEdge() -> some View {
        background(GeometryReader { proxy in
            Color.clear.preference(key: AgentTerminalRestEdges.self,
                                   value: [proxy.frame(in: .named(AgentTerminalScreenMetrics.columnSpace)).maxY])
        })
    }
}

/// A setup column taller than its window: at rest it ends under the last whole part, over the More
/// below line, which goes once the end is in view. A scrolled column fades at the edges it cuts.
private struct AgentTerminalRestingScroll<Content: View>: View {
    @ViewBuilder let content: () -> Content
    /// The parts' bottom edges in unzoomed points.
    @State private var edges: [CGFloat] = []
    /// The column's top and bottom against the viewport, in drawn points.
    @State private var start: CGFloat = 0
    @State private var end: CGFloat = .greatestFiniteMagnitude

    var body: some View {
        GeometryReader { proxy in
            let fit = TranscriberActionPanelLogic.listFit(edges: edges, cap: proxy.size.height / rem(1))
            let rows: CGFloat? = fit.continues ? fit.rowsHeight : nil
            let showsEnd = rows.map { TranscriberActionPanelLogic.listEndIsInView(end: end / rem(1), rowsHeight: $0) } ?? true
            let isScrolled = start < -TranscriberTheme.hairline
            VStack(spacing: 0) {
                ScrollView {
                    content()
                        .onGeometryChange(for: CGRect.self) {
                            $0.frame(in: .named(AgentTerminalScreenMetrics.viewportSpace))
                        } action: {
                            start = $0.minY
                            end = $0.maxY
                        }
                }
                .coordinateSpace(name: AgentTerminalScreenMetrics.viewportSpace)
                .scrollBounceBehavior(.basedOnSize)
                .frame(maxHeight: rows.map { rem($0 + (showsEnd ? TranscriberListMetrics.actionPanelMoreHeight : 0)) } ?? .infinity)
                .overlay(alignment: .top) {
                    if rows != nil, isScrolled { fade(from: .top, to: .bottom) }
                }
                .overlay(alignment: .bottom) {
                    if isScrolled, !showsEnd { fade(from: .bottom, to: .top) }
                }
                if !showsEnd { TranscriberActionPanelMore() }
            }
            .frame(maxHeight: .infinity, alignment: .top)
        }
        .onPreferenceChange(AgentTerminalRestEdges.self) { found in
            edges = found.map { $0 / rem(1) }.sorted()
        }
    }

    private func fade(from: UnitPoint, to: UnitPoint) -> some View {
        LinearGradient(colors: [TranscriberTheme.backgroundBase, TranscriberTheme.backgroundBase.opacity(0)],
                       startPoint: from, endPoint: to)
            .frame(height: rem(TranscriberListMetrics.actionPanelFadeHeight))
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}
