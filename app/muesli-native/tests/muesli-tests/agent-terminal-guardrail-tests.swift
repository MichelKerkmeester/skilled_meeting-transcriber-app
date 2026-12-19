// ───────────────────────────────────────────────────────────────
// MODULE: Agent Terminal Guardrail Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Darwin
import Foundation
import MuesliCore
import Testing
@testable import MuesliNativeApp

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

    @Test("The notice names where content goes and claims no enforcement")
    func noticeNamesWhereContentGoes() {
        let text = AgentTerminalContentNotice.text
        // What an agent reads goes to that agent's own provider, not the summary backend.
        #expect(text.contains("own model provider"))
        #expect(text.contains("muesli-cli"))
        // The prepared folder links the whole library folder.
        #expect(text.contains("links the whole meeting library folder"))
        // The inherited permissions carry the word probably, because that is an inference.
        #expect(text.contains("probably"))
        // The notice is a warning, not a control.
        #expect(text.contains("cannot"))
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

    /// The package root of the running test bundle, so a source scan reads the same tree
    /// the tests were built from, in the clone and in the gate's cache copy alike.
    private static var packageRoot: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
    }

    private static func terminalSources() throws -> [(name: String, text: String)] {
        let folder = packageRoot.appendingPathComponent("sources/muesli-native-app")
        let names = (try? FileManager.default.subpathsOfDirectory(atPath: folder.path)) ?? []
        return try names
            .filter { $0.hasPrefix("agent-terminal-") && $0.hasSuffix(".swift") }
            .sorted()
            .map { (name: $0, text: try String(contentsOf: folder.appendingPathComponent($0), encoding: .utf8)) }
    }

    private static func appSource(_ name: String) throws -> String {
        try String(
            contentsOf: packageRoot.appendingPathComponent("sources/muesli-native-app").appendingPathComponent(name),
            encoding: .utf8
        )
    }

    private static func coreSource(_ name: String) throws -> String {
        try String(
            contentsOf: packageRoot.appendingPathComponent("sources/muesli-core").appendingPathComponent(name),
            encoding: .utf8
        )
    }
}
