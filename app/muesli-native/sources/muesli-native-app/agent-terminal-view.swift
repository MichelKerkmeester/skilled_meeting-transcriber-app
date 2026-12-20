// ───────────────────────────────────────────────────────────────
// MODULE: Agent Terminal View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import MuesliCore
import Observation
import SwiftTerm
import SwiftUI

/// Owns the one shell of the Agent terminal. The dashboard builds a fresh screen each time the
/// operator switches tabs, so the terminal view lives here and the screen only hosts it. The
/// session holds no terminal and no process until `start` runs, and `start` runs only from a click.
@MainActor @Observable
final class AgentTerminalSession: NSObject, LocalProcessTerminalViewDelegate {
    enum State: Equatable {
        case idle
        case running
        case exited(Int32?)
    }

    static let shared = AgentTerminalSession()

    private(set) var state: State = .idle
    /// Set when private mode had to escalate past SIGHUP to end a stubborn shell.
    private(set) var shellWasStillRunning = false
    @ObservationIgnored private(set) var terminalView: LocalProcessTerminalView?
    /// The font SwiftTerm picked for the current view at 100%, the base every zoom scales from.
    @ObservationIgnored private var baseFont: NSFont?
    /// The policy whose private mode ends this session. Passing one in keeps a test off the shared policy.
    @ObservationIgnored private let privacyPolicy: ContentPrivacy
    /// The delayed kill that follows SIGHUP when a shell ignores it.
    @ObservationIgnored private var privateModeKillTask: Task<Void, Never>?
    /// How long private mode waits after SIGHUP before force-ending a shell.
    static let privateModeHangupGraceMilliseconds = 500

    init(privacyPolicy: ContentPrivacy = .shared) {
        self.privacyPolicy = privacyPolicy
        super.init()
        // Quitting the app hangs the shell up, so an agent never outlives the window that showed it.
        NotificationCenter.default.addObserver(
            forName: NSApplication.willTerminateNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.hangUp() }
        }
        // Private mode turns the terminal off, so a running shell ends in the same turn the
        // mode changes, wherever its window is. The session observes the policy itself, so
        // the end does not depend on the terminal screen being visible.
        NotificationCenter.default.addObserver(
            forName: ContentPrivacy.didChangeNotification, object: nil, queue: .main
        ) { [weak self] notification in
            MainActor.assumeIsolated {
                guard let policy = notification.object as? ContentPrivacy,
                      let self, policy === self.privacyPolicy else { return }
                self.endForPrivateMode(privateMode: policy.isEnabled)
            }
        }
    }

    /// Starts the shell of the plan in a new terminal view, replacing one that has exited.
    func start(plan: AgentTerminalLaunchPlan) {
        guard state != .running else { return }
        privateModeKillTask?.cancel()
        privateModeKillTask = nil
        shellWasStillRunning = false
        let view = LocalProcessTerminalView(frame: NSRect(x: 0, y: 0, width: 800, height: 500))
        view.processDelegate = self
        terminalView = view
        baseFont = view.font
        applyZoom(MuesliTheme.zoom.factor)
        state = .running
        view.startProcess(
            executable: plan.executable, args: plan.arguments,
            environment: plan.childEnvironment, currentDirectory: plan.workingDirectory)
    }

    /// Sizes the terminal font to the zoom. Only the font changes: the view and its process stay, and
    /// SwiftTerm recomputes the cell grid and tells the shell its new size, so the output reflows.
    /// The font setter clears any selection, so it runs only when the font really differs.
    func applyZoom(_ factor: CGFloat) {
        guard let view = terminalView, let baseFont else { return }
        let target = factor == 1
            ? baseFont
            : NSFont(descriptor: baseFont.fontDescriptor, size: baseFont.pointSize * factor) ?? baseFont
        if view.font != target {
            view.font = target
        }
    }

    /// Sends the hangup a closing terminal window would send. An interactive shell ignores SIGTERM
    /// and exits on SIGHUP, taking its jobs with it.
    func hangUp() {
        guard state == .running, let pid = terminalView?.process.shellPid, pid > 0 else { return }
        kill(pid, SIGHUP)
    }

    /// Ends a running shell when private mode turns on. The flag comes from the privacy
    /// policy at the call site, so a turn-off notification never ends a shell by mistake
    /// and a test passes the flag without touching the shared policy. A shell that ignores
    /// the hangup is force-ended after a short wait so private mode leaves no live shell.
    func endForPrivateMode(privateMode: Bool) {
        guard privateMode, state == .running else { return }
        hangUp()
        guard let pid = terminalView?.process.shellPid, pid > 0 else { return }
        privateModeKillTask?.cancel()
        privateModeKillTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .milliseconds(Self.privateModeHangupGraceMilliseconds))
            guard !Task.isCancelled, let self, self.state == .running,
                  let livePid = self.terminalView?.process.shellPid, livePid == pid else { return }
            self.shellWasStillRunning = true
            if kill(-livePid, SIGKILL) != 0 {
                kill(livePid, SIGKILL)
            }
        }
    }

    func sizeChanged(source: LocalProcessTerminalView, newCols: Int, newRows: Int) {}

    func setTerminalTitle(source: LocalProcessTerminalView, title: String) {}

    func hostCurrentDirectoryUpdate(source: TerminalView, directory: String?) {}

    func processTerminated(source: TerminalView, exitCode: Int32?) {
        guard source === terminalView else { return }
        privateModeKillTask?.cancel()
        privateModeKillTask = nil
        state = .exited(exitCode)
    }

    func processFailedToStart(source: TerminalView, error: LocalProcessError) {
        guard source === terminalView else { return }
        state = .exited(nil)
    }
}

/// Shows the session's terminal view inside SwiftUI. The terminal view is the session's and not
/// this wrapper's, so leaving the tab and coming back shows the same shell.
struct AgentTerminalView: NSViewRepresentable {
    let session: AgentTerminalSession
    // A stored property, read when the parent builds this value, so a zoom change reaches
    // updateNSView. A read inside updateNSView alone would not be tracked.
    var zoom: CGFloat = MuesliTheme.zoom.factor

    func makeNSView(context: Context) -> NSView {
        let container = NSView()
        attach(to: container)
        session.applyZoom(zoom)
        return container
    }

    func updateNSView(_ container: NSView, context: Context) {
        attach(to: container)
        session.applyZoom(zoom)
    }

    private func attach(to container: NSView) {
        guard let terminal = session.terminalView, terminal.superview !== container else { return }
        terminal.removeFromSuperview()
        terminal.frame = container.bounds
        terminal.autoresizingMask = [.width, .height]
        container.addSubview(terminal)
        DispatchQueue.main.async { terminal.window?.makeFirstResponder(terminal) }
    }
}
