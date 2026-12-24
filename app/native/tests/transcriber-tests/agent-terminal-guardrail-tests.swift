// ───────────────────────────────────────────────────────────────
// MODULE: Agent Terminal Guardrail Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Darwin
import Foundation
import TranscriberCore
import Testing
@testable import TranscriberApp

/// Counts app termination notification deliveries, so a test can tell an environment
/// kill from a product result. The count is read and written under a lock because the
/// delivery block runs on the main queue while the test reads it between awaits.
private final class TerminationDeliveryCounter: @unchecked Sendable {
    private let lock = NSLock()
    private var count = 0
    func delivered() { lock.lock(); count += 1; lock.unlock() }
    func read() -> Int { lock.lock(); defer { lock.unlock() }; return count }
}

@MainActor
@Suite("Agent terminal guardrails")
struct AgentTerminalGuardrailTests {
    // MARK: - Start policy

    @Test("App launch refuses a start")
    func refusesAppLaunch() {
        #expect(AgentTerminalStartPolicy.decide(trigger: .appLaunch, privateMode: false)
            == .refused(.notAnOperatorAction))
    }

    @Test("Opening the tab refuses a start")
    func refusesTabOpen() {
        #expect(AgentTerminalStartPolicy.decide(trigger: .tabOpen, privateMode: false)
            == .refused(.notAnOperatorAction))
    }

    @Test("Preparing the folder refuses a start")
    func refusesFolderPreparation() {
        #expect(AgentTerminalStartPolicy.decide(trigger: .folderPreparation, privateMode: false)
            == .refused(.notAnOperatorAction))
    }

    @Test("Changing the setting refuses a start")
    func refusesSettingChange() {
        #expect(AgentTerminalStartPolicy.decide(trigger: .settingChange, privateMode: false)
            == .refused(.notAnOperatorAction))
    }

    @Test("A restored state refuses a start")
    func refusesRestoredState() {
        #expect(AgentTerminalStartPolicy.decide(trigger: .restoredState, privateMode: false)
            == .refused(.notAnOperatorAction))
    }

    @Test("The operator's own action allows a start while private mode is off")
    func allowsOperatorAction() {
        #expect(AgentTerminalStartPolicy.decide(trigger: .operatorAction, privateMode: false) == .allowed)
    }

    @Test("Private mode refuses the operator's action and names private mode first")
    func refusesInPrivateMode() {
        #expect(AgentTerminalStartPolicy.decide(trigger: .operatorAction, privateMode: true)
            == .refused(.privateModeOn))
        #expect(AgentTerminalStartRefusal.privateModeOn.reason == AgentTerminalScreenPolicy.disabledMessage)
        // Every other trigger refuses too, and private mode is still the reason named first.
        for trigger in AgentTerminalStartTrigger.allCases where trigger != .operatorAction {
            #expect(AgentTerminalStartPolicy.decide(trigger: trigger, privateMode: true)
                == .refused(.privateModeOn))
        }
    }

    @Test("An unknown trigger value refuses, because refusal is the default")
    func refusesUnknownTrigger() {
        #expect(AgentTerminalStartPolicy.decide(triggerRawValue: "something-new", privateMode: false)
            == .refused(.notAnOperatorAction))
        #expect(AgentTerminalStartPolicy.decide(triggerRawValue: "operatorAction", privateMode: false) == .allowed)
    }

    // MARK: - Notice

    @Test("The notice leads with the agent's provider, keeps the permission caveat and claims no enforcement")
    func noticeNamesWhereContentGoes() {
        let text = AgentTerminalContentNotice.text
        // What an agent reads goes to that agent's own provider, not the summary backend.
        #expect(text.contains("own model provider"))
        #expect(text.contains("transcriber-cli"))
        #expect(text.hasPrefix("Agents send files and transcriber-cli output to their own model provider."))
        // The summary setting does not apply and the inherited permissions stay an inference.
        #expect(text.contains("summary model setting doesn't apply"))
        #expect(text.contains("may inherit"))
        // The notice is a warning, not a control.
        #expect(text.contains("cannot restrict shell commands"))
        #expect(!text.contains("`"))
    }

    @Test("The notice is visible in every state the screen can draw")
    func noticeVisibleInEveryState() {
        for face in AgentTerminalScreenFace.allCases {
            #expect(AgentTerminalScreenPolicy.noticeVisible(in: face), "the notice must show in \(face)")
        }
        #expect(AgentTerminalScreenFace.allCases.contains(.setup))
        #expect(AgentTerminalScreenFace.allCases.contains(.running))
        #expect(AgentTerminalScreenFace.allCases.contains(.exited))
    }

    // MARK: - Private mode

    @Test("Private mode turns the screen off whatever the session holds")
    func privateModeTurnsTheScreenOff() {
        #expect(AgentTerminalScreenPolicy.face(privateMode: true, sessionRunning: true, sessionExited: false)
            == .disabledPrivateMode)
        #expect(AgentTerminalScreenPolicy.face(privateMode: true, sessionRunning: false, sessionExited: true)
            == .disabledPrivateMode)
        #expect(AgentTerminalScreenPolicy.face(privateMode: true, sessionRunning: false, sessionExited: false)
            == .disabledPrivateMode)
    }

    @Test("Without private mode the face follows the session state")
    func faceFollowsTheSession() {
        #expect(AgentTerminalScreenPolicy.face(privateMode: false, sessionRunning: false, sessionExited: false) == .setup)
        #expect(AgentTerminalScreenPolicy.face(privateMode: false, sessionRunning: true, sessionExited: false) == .running)
        #expect(AgentTerminalScreenPolicy.face(privateMode: false, sessionRunning: false, sessionExited: true) == .exited)
    }

    @Test("The sidebar hides the Terminal row only while private mode is on")
    func sidebarHidesTheTerminalRow() {
        #expect(AgentTerminalScreenPolicy.sidebarItemVisible(privateMode: true) == false)
        #expect(AgentTerminalScreenPolicy.sidebarItemVisible(privateMode: false) == true)
    }

    @Test("The Terminal notice names the separate library link row and its consequence at the action")
    func terminalNoticeNamesLibraryLink() throws {
        let screen = try Self.appSource("agent-terminal-screen.swift")
        #expect(screen.contains("Link your entire meeting library"))
        #expect(screen.contains("This adds AGENTS.md and links the skill and all saved meetings. Agents in this folder can read every meeting."))
        #expect(screen.contains("Prepare folder"))
        #expect(screen.contains("private func libraryCard"))
        #expect(screen.contains("libraryCard(compact: compact)"))
        #expect(screen.contains("AgentTerminalContentNotice.lead"))
        #expect(screen.contains("AgentTerminalContentNotice.detail"))
        #expect(!AgentTerminalContentNotice.text.contains("`"))
        let rule = AgentTerminalContentNotice.lead + " " + AgentTerminalContentNotice.detail
        #expect(rule == AgentTerminalContentNotice.text)
    }

    @Test("The Start shell copy says what it launches and stays separate from folder preparation")
    func terminalStartCopySeparatesShell() throws {
        #expect(AgentTerminalScreenPolicy.startCaption == "Opens a shell in the agent folder. You choose which agent to run.")
        let screen = try Self.appSource("agent-terminal-screen.swift")
        #expect(screen.contains("Text(\"Start shell\")"))
        #expect(screen.contains("Text(AgentTerminalScreenPolicy.startCaption)"))
        #expect(screen.contains("Run claude, opencode or pi from your agent folder."))
        #expect(!screen.contains("Nothing runs until you click Start."))
        #expect(!screen.contains("Folder setup"))
        let folders = try #require(screen.range(of: "foldersCard(compact: compact)"))
        let library = try #require(screen.range(of: "libraryCard(compact: compact)"))
        let start = try #require(screen.range(of: "private var startSection"))
        #expect(folders.lowerBound < library.lowerBound && library.lowerBound < start.lowerBound)
    }

    @Test("Terminal paths middle-truncate with the full path on hover, focus and VoiceOver and named Change buttons")
    func terminalPathsTruncateWithAccessibleNames() throws {
        let screen = try Self.appSource("agent-terminal-screen.swift")
        let path = try #require(screen.range(of: "private func pathLabel"))
        let pathText = String(screen[path.lowerBound...].prefix(900))
        #expect(pathText.contains(".lineLimit(1)"))
        #expect(pathText.contains(".truncationMode(.middle)"))
        #expect(pathText.contains(".help(path)"))
        #expect(pathText.contains(".accessibilityLabel(path)"))
        #expect(pathText.contains(".focusable()"))
        let choose = try #require(screen.range(of: "private func chooseButton"))
        let chooseText = String(screen[choose.lowerBound...].prefix(700))
        #expect(chooseText.contains("Change the \\(folderName)"))
        #expect(chooseText.contains("Choose the \\(folderName)"))
        #expect(screen.contains("folderName: \"agent folder\""))
        #expect(screen.contains("folderName: \"skill folder\""))
        // Preparation outcomes are both handled and announced through the notice line.
        #expect(screen.contains("already prepared"))
        #expect(screen.contains("AccessibilityNotification.Announcement(Self.spokenNotice(newNotice))"))
        #expect(screen.contains("noticeLine(notice)"))
    }

    @Test("Private mode leads the face, announces the change and leaves no hidden setup control in the tab order")
    func privateModeLeadsAndAnnounces() throws {
        #expect(AgentTerminalScreenPolicy.disabledTitle == "Privacy mode is on")
        #expect(AgentTerminalScreenPolicy.disabledDetail == "Terminal is unavailable. Turn Privacy mode off with the switch on Meetings.")
        #expect(AgentTerminalScreenPolicy.disabledMessage == "Privacy mode is on. Terminal is unavailable. Turn Privacy mode off with the switch on Meetings.")
        let screen = try Self.appSource("agent-terminal-screen.swift")
        #expect(screen.contains("title: AgentTerminalScreenPolicy.disabledTitle"))
        #expect(screen.contains("AgentTerminalScreenPolicy.disabledDetail"))
        #expect(screen.contains(".onChange(of: appState.privateMode)"))
        #expect(screen.contains("AccessibilityNotification.Announcement("))
        #expect(screen.contains("case .disabledPrivateMode:"))
        #expect(screen.contains("AgentTerminalScreenPolicy.stillRunningMessage"))
        #expect(screen.contains("session.shellWasStillRunning"))
        // Guards a page that names a switch and leaves the person to find it, and a button that
        // VoiceOver cannot reach because the whole face was combined into one element.
        #expect(screen.contains("onShowPrivacySwitch: showPrivacySwitch"))
        #expect(screen.contains("controller.openHistoryWindow(tab: .meetings)"))
        #expect(AgentTerminalDisabledView.showSwitchTitle == "Show Privacy switch")
        #expect(!screen.contains("setPrivateMode"))
        #expect(AgentTerminalScreenPolicy.stillRunningMessage.contains("still running"))
        // The face switch replaces setup and Start controls rather than hiding them in place.
        #expect(!screen.contains(".opacity(appState.privateMode"))
        #expect(!screen.contains(".hidden()"))
        let policy = try Self.appSource("agent-terminal-start-policy.swift")
        #expect(policy.contains("disabledTitle"))
        #expect(policy.contains("disabledDetail"))
    }

    @Test("Private mode ends a running shell and a turn-off leaves it alone")
    func privateModeEndsARunningShell() async throws {
        // A session and policy of its own keep this test off the shared terminal and policy.
        let policy = ContentPrivacy(enabled: false)
        let session = AgentTerminalSession(privacyPolicy: policy)
        let folder = FileManager.default.temporaryDirectory
            .appendingPathComponent("agent-terminal-guardrail-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        // A harmless shell that waits on its input until it is hung up.
        session.start(plan: AgentTerminalLaunchPlan(
            executable: "/bin/sh",
            arguments: ["-c", "exec cat"],
            workingDirectory: folder.path,
            environment: ["PATH": "/usr/bin:/bin"]
        ))
        let terminal = try #require(session.terminalView)
        // SwiftTerm publishes the pid when the fork completes, so wait briefly for it.
        var pid: pid_t = 0
        for _ in 0..<100 {
            pid = terminal.process.shellPid
            if pid > 0 { break }
            try? await Task.sleep(for: .milliseconds(50))
        }
        try #require(pid > 0 && parentPID(of: pid) == getpid(), "the test did not start its own shell")
        // A failed requirement below must not leave the test's shell behind.
        defer {
            if kill(pid, 0) == 0, parentPID(of: pid) == getpid() { kill(pid, SIGKILL) }
        }
        #expect(session.state == .running)

        // A direct turn-off call leaves the shell alone.
        session.endForPrivateMode(privateMode: false)
        #expect(session.state == .running)

        // Turning the policy on posts its change and the session hangs the shell up in that turn.
        policy.setEnabled(true)
        for _ in 0..<100 {
            if session.state != .running { break }
            try? await Task.sleep(for: .milliseconds(50))
        }
        #expect(session.state != .running)
        #expect(!session.shellWasStillRunning)
    }

    @Test("Private mode kills a shell that ignores SIGHUP after a short wait and records that it was still running")
    func privateModeKillsAShellThatIgnoresHangup() async throws {
        let policy = ContentPrivacy(enabled: false)
        let session = AgentTerminalSession(privacyPolicy: policy)
        let folder = FileManager.default.temporaryDirectory
            .appendingPathComponent("agent-terminal-stubborn-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let marker = folder.appendingPathComponent("hangup-ignored")
        // The shell ignores the hangup and execs sleep so the direct child inherits the ignore.
        // The sleep far outlasts a starved gate, because a shell that ends on its own first
        // leaves nothing for private mode to kill.
        session.start(plan: AgentTerminalLaunchPlan(
            executable: "/bin/sh",
            arguments: ["-c", "trap '' HUP; touch '\(marker.path)'; exec /bin/sleep 3600"],
            workingDirectory: folder.path,
            environment: ["PATH": "/usr/bin:/bin"]
        ))
        let terminal = try #require(session.terminalView)
        var pid: pid_t = 0
        for _ in 0..<100 {
            pid = terminal.process.shellPid
            if pid > 0 && FileManager.default.fileExists(atPath: marker.path) { break }
            try? await Task.sleep(for: .milliseconds(50))
        }
        try #require(pid > 0 && parentPID(of: pid) == getpid(), "the test did not start its own shell")
        try #require(FileManager.default.fileExists(atPath: marker.path), "the shell did not install its hangup trap")
        defer {
            if kill(pid, 0) == 0, parentPID(of: pid) == getpid() { kill(pid, SIGKILL) }
        }
        #expect(session.state == .running)
        #expect(!session.shellWasStillRunning)

        policy.setEnabled(true)
        for _ in 0..<150 {
            if session.state != .running { break }
            try? await Task.sleep(for: .milliseconds(20))
        }
        #expect(session.state != .running)
        #expect(session.shellWasStillRunning)
        #expect(kill(pid, 0) != 0)
        #expect(AgentTerminalScreenPolicy.stillRunningMessage.contains("still running"))
        session.endForPrivateMode(privateMode: false)
        #expect(!session.shellWasStillRunning)
    }

    /// zsh is the shell of a Mac account. It answers the hangup with exit code 1, where sh ends by
    /// the signal, and an exit code once called off the end of the job.
    @Test("Private mode kills a foreground job that ignores SIGHUP in its own process group", arguments: [
        ["/bin/sh", "-i"], ["/bin/zsh", "-f", "-i"],
    ])
    func privateModeKillsStubbornForegroundJob(shell: [String]) async throws {
        // A loaded gate runs unrelated tests that post the app termination notification,
        // and every live Agent terminal session hangs its shell up on such a post. When
        // that lands while this test's shell runs its foreground job, the shell dies and
        // the job is reparented, so the parent check fails for a reason outside the
        // product. Rebuild the fixture when that signature appears (a termination
        // delivery during this attempt and the shell gone before private mode was
        // enabled) and keep every assertion at full strength against a shell this test
        // started itself. A shell that dies without such a delivery still fails.
        let terminations = TerminationDeliveryCounter()
        let terminationToken = NotificationCenter.default.addObserver(
            forName: NSApplication.willTerminateNotification, object: nil, queue: .main
        ) { _ in terminations.delivered() }
        defer { NotificationCenter.default.removeObserver(terminationToken) }
        for attempt in 1...3 {
            let deliveriesAtStart = terminations.read()
            let policy = ContentPrivacy(enabled: false)
            let session = AgentTerminalSession(privacyPolicy: policy)
            let folder = FileManager.default.temporaryDirectory
                .appendingPathComponent("agent-terminal-foreground-\(UUID().uuidString)", isDirectory: true)
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            defer { try? FileManager.default.removeItem(at: folder) }
            let jobFile = folder.appendingPathComponent("job.pid")
            let script = folder.appendingPathComponent("job.sh")
            try "#!/bin/sh\ntrap '' HUP\necho $$ > '\(jobFile.path)'\nexec /bin/sleep 3600\n"
                .write(to: script, atomically: true, encoding: .utf8)
            try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: script.path)
            var shellPid: pid_t = 0
            var jobPid: pid_t = 0
            defer {
                if jobPid > 0, kill(jobPid, 0) == 0 { kill(-jobPid, SIGKILL); kill(jobPid, SIGKILL) }
                if shellPid > 0, kill(shellPid, 0) == 0, parentPID(of: shellPid) == getpid() { kill(shellPid, SIGKILL) }
            }
            session.start(plan: AgentTerminalLaunchPlan(
                executable: shell[0],
                arguments: Array(shell.dropFirst()),
                workingDirectory: folder.path,
                environment: ["PATH": "/usr/bin:/bin"]
            ))
            let terminal = try #require(session.terminalView)
            let shellDeadline = Date().addingTimeInterval(5)
            while shellPid <= 0 && Date() < shellDeadline {
                shellPid = terminal.process.shellPid
                if shellPid > 0 { break }
                try? await Task.sleep(for: .milliseconds(50))
            }
            try #require(shellPid > 0 && parentPID(of: shellPid) == getpid(), "the test did not start its own shell")
            // The wait that matters is for the job to appear. Poll the job file and the parent relation together on a
            // wall clock deadline, because a loaded gate stretches fixed sleeps far past
            // their nominal duration. One starved sleep can outlast the whole deadline, so
            // giving up also takes a minimum number of looks. An interactive shell flushes its
            // input while it sets up line editing, so a line sent before that is lost and goes
            // out again until the job appears. A repeat behind the running job waits unread.
            var nextSend = Date.distantPast
            let jobDeadline = Date().addingTimeInterval(30)
            var looks = 0
            while Date() < jobDeadline || looks < 40 {
                looks += 1
                if jobPid <= 0, Date() >= nextSend {
                    terminal.send(txt: "\(script.path)\n")
                    nextSend = Date().addingTimeInterval(2)
                }
                if let text = try? String(contentsOf: jobFile, encoding: .utf8),
                   let parsed = pid_t(text.trimmingCharacters(in: .whitespacesAndNewlines)), parsed > 0 {
                    jobPid = parsed
                    if parentPID(of: jobPid) == shellPid { break }
                }
                if !isRunning(shellPid) { break }
                try? await Task.sleep(for: .milliseconds(50))
            }
            if terminations.read() > deliveriesAtStart && !isRunning(shellPid) && attempt < 3 {
                continue
            }
            try #require(jobPid > 0 && parentPID(of: jobPid) == shellPid, "the shell did not start its foreground job")
            #expect(getpgid(jobPid) != getpgid(shellPid), "job control must place the foreground job in its own group")
            #expect(session.state == .running)
            policy.setEnabled(true)
            for _ in 0..<150 {
                if kill(jobPid, 0) != 0 { break }
                try? await Task.sleep(for: .milliseconds(20))
            }
            #expect(kill(jobPid, 0) != 0)
            return
        }
        Issue.record("the environment kept killing the test shell before private mode could run")
    }

    // MARK: - Wiring

    @Test("No path starts a shell except the operator's action, and every guardrail is wired")
    func noPathStartsAShellExceptTheOperatorAction() throws {
        let sources = try Self.terminalSources()
        #expect(!sources.isEmpty)
        // The process start sits only in the session wrapper the Start action reaches.
        for (name, text) in sources {
            if name != "agent-terminal-view.swift" {
                #expect(!text.contains("startProcess"), "\(name) starts a process")
                #expect(!text.contains("LocalProcessTerminalView("), "\(name) builds a terminal view")
            }
        }
        let view = try #require(sources.first { $0.name == "agent-terminal-view.swift" }?.text)
        #expect(view.contains("startProcess"))
        #expect(view.contains("ContentPrivacy.didChangeNotification"))
        #expect(view.contains("endForPrivateMode"))
        #expect(view.contains("SIGKILL"))
        #expect(view.contains("tcgetpgrp"))
        #expect(view.contains("duplicatePrimaryDescriptor"))
        #expect(view.contains("shellWasStillRunning"))
        // The screen consults the start policy and the screen policy, not the session directly.
        let screen = try #require(sources.first { $0.name == "agent-terminal-screen.swift" }?.text)
        #expect(screen.contains("AgentTerminalStartPolicy.decide"))
        #expect(screen.contains("AgentTerminalScreenPolicy.face"))
        #expect(screen.contains("AgentTerminalScreenPolicy.noticeVisible"))
        #expect(screen.contains("AgentTerminalContentNotice.text"))
        // The sidebar hides the Terminal row through the same policy.
        let sidebar = try Self.appSource("design-system/organisms/sidebar-view.swift")
        #expect(sidebar.contains("AgentTerminalScreenPolicy.sidebarItemVisible"))
        // The privacy policy posts its change, so the end does not depend on a visible screen.
        let privacy = try Self.coreSource("content-privacy.swift")
        #expect(privacy.contains("didChangeNotification"))
        #expect(privacy.contains("NotificationCenter.default.post"))
    }

    // MARK: - Helpers

    private func parentPID(of pid: pid_t) -> pid_t? {
        var info = kinfo_proc()
        var size = MemoryLayout<kinfo_proc>.stride
        var mib: [Int32] = [CTL_KERN, KERN_PROC, KERN_PROC_PID, pid]
        guard sysctl(&mib, u_int(mib.count), &info, &size, nil, 0) == 0, size > 0 else { return nil }
        return info.kp_eproc.e_ppid
    }

    /// kill(pid, 0) still answers for a zombie, so the stat field decides whether the
    /// process is really alive.
    private func isRunning(_ pid: pid_t) -> Bool {
        guard pid > 0, kill(pid, 0) == 0 else { return false }
        var info = kinfo_proc()
        var size = MemoryLayout<kinfo_proc>.stride
        var mib: [Int32] = [CTL_KERN, KERN_PROC, KERN_PROC_PID, pid]
        guard sysctl(&mib, u_int(mib.count), &info, &size, nil, 0) == 0, size > 0 else { return false }
        return info.kp_proc.p_stat != SZOMB
    }

    /// The package root of the running test bundle, so a source scan reads the same tree
    /// the tests were built from, in the clone and in the gate's cache copy alike.
    private static var packageRoot: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
    }

    private static func terminalSources() throws -> [(name: String, text: String)] {
        let folder = packageRoot.appendingPathComponent("sources/native-app")
        let names = (try? FileManager.default.subpathsOfDirectory(atPath: folder.path)) ?? []
        return try names
            .filter { $0.hasPrefix("agent-terminal-") && $0.hasSuffix(".swift") }
            .sorted()
            .map { (name: $0, text: try String(contentsOf: folder.appendingPathComponent($0), encoding: .utf8)) }
    }

    private static func appSource(_ name: String) throws -> String {
        try String(
            contentsOf: packageRoot.appendingPathComponent("sources/native-app").appendingPathComponent(name),
            encoding: .utf8
        )
    }

    private static func coreSource(_ name: String) throws -> String {
        try String(
            contentsOf: packageRoot.appendingPathComponent("sources/transcriber-core").appendingPathComponent(name),
            encoding: .utf8
        )
    }
}
