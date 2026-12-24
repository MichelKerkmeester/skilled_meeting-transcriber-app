// ───────────────────────────────────────────────────────────────
// MODULE: Agent Terminal Start Policy
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation

/// Why a start of the Agent terminal was asked for. Only the operator's own action may start
/// a shell, so a restored state, an opened tab or a prepared folder never launches a process.
enum AgentTerminalStartTrigger: String, CaseIterable {
    case operatorAction
    case appLaunch
    case tabOpen
    case folderPreparation
    case settingChange
    case restoredState
}

/// The reason a start was refused, worded for the screen.
enum AgentTerminalStartRefusal: Equatable {
    case notAnOperatorAction
    case privateModeOn

    var reason: String {
        switch self {
        case .notAnOperatorAction:
            "The agent terminal starts only when you click Start."
        case .privateModeOn:
            AgentTerminalScreenPolicy.disabledMessage
        }
    }
}

/// What the policy answered: allowed, or refused with the reason the screen shows.
enum AgentTerminalStartDecision: Equatable {
    case allowed
    case refused(AgentTerminalStartRefusal)
}

/// The one rule the screen consults before it starts a shell. It is a pure function over the
/// trigger and the private-mode flag, so a test reaches every path without a window. Refusal
/// is the default: an unknown trigger refuses.
enum AgentTerminalStartPolicy {
    static func decide(
        trigger: AgentTerminalStartTrigger,
        privateMode: Bool
    ) -> AgentTerminalStartDecision {
        // Private mode is named first, because it turns the whole screen off.
        if privateMode { return .refused(.privateModeOn) }
        guard trigger == .operatorAction else { return .refused(.notAnOperatorAction) }
        return .allowed
    }

    /// A trigger read from outside the app, such as a restored value. An unknown value refuses.
    static func decide(triggerRawValue: String, privateMode: Bool) -> AgentTerminalStartDecision {
        guard let trigger = AgentTerminalStartTrigger(rawValue: triggerRawValue) else {
            return .refused(.notAnOperatorAction)
        }
        return decide(trigger: trigger, privateMode: privateMode)
    }
}

/// The permanent notice about where content goes. One place, so the screen cannot show a
/// different wording than the test pins. It claims no enforcement: a shell can run anything.
/// Computed, not a stored constant, so the app name interpolates from the bundle identity like
/// every other user-facing string and no source line hard-codes it.
enum AgentTerminalContentNotice {
    /// The lead sentence: where the agent's files and transcriber-cli output go.
    static let lead = "Agents send files and transcriber-cli output to their own model provider."
    /// The second sentence: the summary setting does not apply, inherited permissions are probable
    /// and the notice cannot restrict shell commands.
    static let detail = "The summary model setting doesn't apply. A shell may inherit the app's microphone, contacts, calendar and automation permissions. This notice cannot restrict shell commands."
    static var text: String { lead + " " + detail }
}

/// The faces the terminal screen can draw. Private mode turns the screen off whatever the
/// session holds, and the notice shows in every face, so nobody can dismiss it.
enum AgentTerminalScreenFace: Equatable, CaseIterable {
    case setup
    case running
    case exited
    case disabledPrivateMode
}

/// What the screen and the sidebar consult, decided before any view draws.
enum AgentTerminalScreenPolicy {
    /// The lead of the private-mode face: private mode is on and the app never turns it off by itself.
    static let disabledTitle = "Privacy mode is on"
    /// The second line: Terminal is unavailable and where private mode is turned off.
    static let disabledDetail = "Terminal is unavailable. Turn Privacy mode off with the switch on Meetings."
    /// What the screen shows instead of the terminal while private mode is on. It names
    /// private mode first, so the reason is never ambiguous.
    static let disabledMessage = disabledTitle + ". " + disabledDetail
    /// The line shown after private mode had to force a shell that ignored the hangup to end.
    static let stillRunningMessage = "The shell was still running after it was asked to end, so it was killed."
    /// The caption under the Start shell button: what the click launches and who chooses the agent.
    static let startCaption = "Opens a shell in the agent folder. You choose which agent to run."

    /// Private mode wins over every session state, so the disabled message names it first.
    static func face(
        privateMode: Bool,
        sessionRunning: Bool,
        sessionExited: Bool
    ) -> AgentTerminalScreenFace {
        if privateMode { return .disabledPrivateMode }
        if sessionRunning { return .running }
        if sessionExited { return .exited }
        return .setup
    }

    /// The notice shows in every face the screen can draw, including the disabled one. The
    /// switch is exhaustive on purpose: a new face must choose its notice visibility here.
    static func noticeVisible(in face: AgentTerminalScreenFace) -> Bool {
        switch face {
        case .setup, .running, .exited, .disabledPrivateMode:
            true
        }
    }

    /// The sidebar hides the Terminal row while private mode is on, in the full sidebar and
    /// in the collapsed rail alike.
    static func sidebarItemVisible(privateMode: Bool) -> Bool {
        !privateMode
    }
}
