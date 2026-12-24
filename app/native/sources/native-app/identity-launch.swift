// ───────────────────────────────────────────────────────────────
// MODULE: Identity Launch
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import AVFoundation
import AppKit
import ApplicationServices
import Contacts
import EventKit
import SwiftUI
import TranscriberCore

// MARK: - 2. IDENTITY LAUNCH
/// Settles the library an earlier build kept under its former name, before the app opens any store.
/// Only the installed app does this: a development build has a folder of its own.
@MainActor
public enum IdentityLaunch {
    /// What a stopped copy tells the person, and whether the app may go on.
    struct Notice: Equatable {
        let title: String
        let message: String
        let buttons: [String]
        /// Permissions the notice lists, each with its own button.
        var access: [ForgottenAccess] = []
    }

    nonisolated private static var isInstalledApp: Bool {
        Bundle.main.bundleIdentifier == "com.skilled.transcriber"
            && AppIdentity.supportDirectoryURL == TranscriberPaths.defaultSupportDirectoryURL()
    }

    /// True while a library waits for the app's own launch to copy it.
    nonisolated public static var isWaitingForLibrary: Bool {
        isInstalledApp && IdentityBootstrap.hasLibraryToCopy()
    }

    nonisolated static func notice(for outcome: IdentityBootstrap.Outcome) -> Notice? {
        let name = AppIdentity.displayName
        switch outcome {
        case .ready:
            return nil
        case .migrated(let summary):
            var parts = ["Your earlier library stays where it was. macOS sees \(name) as a new app and has forgotten the permissions below. Grant the ones you use again, here or later in System Settings."]
            if !summary.failedModels.isEmpty {
                parts.append("These downloads could not be copied: \(summary.failedModels.joined(separator: ", ")). \(name) tries again at its next launches, or you can download them again in Settings.")
            }
            if !summary.leftBehind.isEmpty {
                parts.append("These damaged backups hold data of a removed feature and stay only in the earlier library: \(summary.leftBehind.joined(separator: ", ")).")
            }
            if !summary.setAside.isEmpty {
                parts.append("What was still in the current folder is now in \(name) Backups in Application Support, in \(summary.setAside.count == 1 ? "the folder" : "these folders"): \(summary.setAside.joined(separator: ", ")).")
            }
            return Notice(title: "Your library is in its new place", message: parts.joined(separator: "\n\n"), buttons: ["Continue"],
                          access: IdentityBootstrap.accessToGrantAgain.compactMap(ForgottenAccess.init(rawValue:)))
        case .conflict:
            return Notice(title: "\(name) found two libraries",
                          message: "An earlier version left a library, and the current folder already holds another one. They are never merged, and nothing was changed. Quit to look at both folders in Application Support, or keep using the current library. The earlier one stays where it is.",
                          buttons: ["Quit", "Use current library"])
        case .legacyAppRunning:
            return Notice(title: "Quit the earlier version first",
                          message: "The earlier version of this app or its command is still running and can change its library during the copy. Quit it, then try again.",
                          buttons: ["Try again", "Quit"])
        case .libraryInUse(let programs):
            return Notice(title: "Your earlier library is in use",
                          message: "\(programs.joined(separator: ", ")) still has the earlier library open and can change it during the copy. Close it or wait until it is done, then try again. Nothing was changed.",
                          buttons: ["Try again", "Quit"])
        case .currentLibraryMissing:
            return Notice(title: "Your library is not in its folder",
                          message: "\(name) already copied the earlier library once, but its folder in Application Support is gone or empty now. Work done since that copy was in that folder. Quit and put it back, or copy the earlier library again.",
                          buttons: ["Quit", "Copy the earlier library again"])
        case .earlierLibraryUsed:
            return Notice(title: "The earlier version was used again",
                          message: "The earlier version was opened after its library was copied. Meetings and notes it saved since then are only in its own library. To have one here, export its recording there and import it in \(name).",
                          buttons: ["Continue"])
        case .failed(let reason):
            return Notice(title: "Your library was not copied",
                          message: "\(reason)\n\nYour earlier library is unchanged.",
                          buttons: ["Try again", "Quit"])
        }
    }

    enum Step: Equatable { case open, quit, retry, keepCurrent, copyAgain, acknowledge }

    /// What the app does after the person answered a notice. Every stop can be tried again.
    nonisolated static func step(after outcome: IdentityBootstrap.Outcome, choice: Int) -> Step {
        switch outcome {
        case .ready, .migrated: .open
        case .earlierLibraryUsed: .acknowledge
        case .conflict: choice == 1 ? .keepCurrent : .quit
        case .currentLibraryMissing: choice == 1 ? .copyAgain : .quit
        case .legacyAppRunning, .libraryInUse, .failed: choice == 0 ? .retry : .quit
        }
    }

    /// The question about sign-ins macOS keeps closed for a build with a new signature.
    nonisolated static func keychainNotice() -> Notice {
        Notice(title: "Keep your sign-ins?",
               message: "Your sign-ins and API keys were saved by an earlier version, and macOS asks before \(AppIdentity.displayName) may read them. Choose Allow and confirm in the macOS prompts, or sign in again later in Settings.",
               buttons: ["Allow", "Not now"])
    }

    /// Returns false when the app has to quit instead of opening a library.
    static func settleLibrary(_ application: NSApplication) -> Bool {
        guard isInstalledApp else { return true }
        let environment = IdentityBootstrap.Environment.live(isLegacyAppRunning: {
            !NSRunningApplication.runningApplications(withBundleIdentifier: LegacyIdentityTable.bundleIdentifier).isEmpty
        })
        while true {
            let outcome: IdentityBootstrap.Outcome
            if IdentityBootstrap.copiesFiles(environment) {
                application.setActivationPolicy(.regular)
                let copiesLibrary = IdentityBootstrap.hasLibraryToCopy(environment)
                outcome = withProgress(application, IdentityLaunchView(copiesLibrary: copiesLibrary)) { IdentityBootstrap.ensureReady(environment) }
                // The progress window read the zoom before the copied preference existed.
                TranscriberTheme.zoom.reload()
            } else {
                outcome = IdentityBootstrap.ensureReady(environment)
            }
            let choice = notice(for: outcome).map { ask($0, application) } ?? 0
            do {
                switch step(after: outcome, choice: choice) {
                case .open: return settleSignIns(environment, application)
                case .quit: return false
                case .retry: continue
                case .copyAgain: try IdentityBootstrap.copyLibraryAgain(environment)
                case .keepCurrent:
                    try IdentityBootstrap.keepCurrentLibrary(environment)
                    return settleSignIns(environment, application)
                case .acknowledge:
                    try IdentityBootstrap.acknowledgeEarlierUse(environment)
                    return settleSignIns(environment, application)
                }
            } catch {
                _ = ask(Notice(title: "Your choice could not be saved", message: error.localizedDescription, buttons: ["Quit"]), application)
                return false
            }
        }
    }

    private static func settleSignIns(_ environment: IdentityBootstrap.Environment, _ application: NSApplication) -> Bool {
        if !IdentityBootstrap.accountsToAskFor(environment).isEmpty {
            IdentityBootstrap.copyLockedCredentials(allowed: ask(keychainNotice(), application) == 0, environment)
        }
        return true
    }

    private static func ask(_ notice: Notice, _ application: NSApplication) -> Int {
        let alert = NSAlert()
        alert.messageText = notice.title
        alert.informativeText = notice.message
        for button in notice.buttons { alert.addButton(withTitle: button) }
        if !notice.access.isEmpty { alert.accessoryView = accessoryView(notice.access) }
        application.activate(ignoringOtherApps: true)
        return alert.runModal().rawValue - NSApplication.ModalResponse.alertFirstButtonReturn.rawValue
    }

    static func accessoryView(_ access: [ForgottenAccess]) -> NSView {
        let view = NSHostingView(rootView: ForgottenAccessList(access: access))
        view.frame = NSRect(origin: .zero, size: view.fittingSize)
        return view
    }

    /// Runs the copy off the main thread and keeps a small window alive meanwhile.
    private static func withProgress(_ application: NSApplication, _ view: IdentityLaunchView,
                                     _ work: @escaping () -> IdentityBootstrap.Outcome) -> IdentityBootstrap.Outcome {
        let window = NSWindow(contentViewController: NSHostingController(rootView: view))
        window.styleMask = [.titled]
        window.title = AppIdentity.displayName
        window.isReleasedWhenClosed = false
        window.appearance = NSAppearance(named: .darkAqua)
        window.center()
        window.makeKeyAndOrderFront(nil)
        application.activate(ignoringOtherApps: true)
        final class Box: @unchecked Sendable {
            private let lock = NSLock()
            private var stored: IdentityBootstrap.Outcome?
            var value: IdentityBootstrap.Outcome? {
                get { lock.withLock { stored } }
                set { lock.withLock { stored = newValue } }
            }
        }
        let box = Box()
        Thread.detachNewThread { box.value = work() }
        while box.value == nil { RunLoop.main.run(mode: .default, before: Date(timeIntervalSinceNow: 0.05)) }
        window.orderOut(nil)
        return box.value ?? .ready
    }
}

// MARK: - 3. IDENTITY LAUNCH VIEW
/// The window of a launch that copies a library, or the downloads an earlier copy left open.
struct IdentityLaunchView: View {
    var copiesLibrary = true

    var body: some View {
        LaunchProgressView(
            headline: copiesLibrary ? "Moving in your library" : "Moving in your downloads",
            message: copiesLibrary
                ? "Your meetings, dictations and settings are copied to their new place once. The originals stay where they are."
                : "Downloaded models that could not be copied before are tried again. Your library is already in place.")
    }
}

// MARK: - 4. LAUNCH PROGRESS VIEW
/// The one face of the windows a launch shows while it copies: the app's spinner, a headline and
/// an optional line, on the ground and with the sides of a sheet.
struct LaunchProgressView: View {
    static let width: CGFloat = 380

    let headline: String
    var message: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing12) {
            HStack(spacing: TranscriberTheme.spacing12) {
                ProgressView()
                    .transcriberSpinner()
                    .accessibilityHidden(true)
                Text(headline)
                    .font(TranscriberTheme.headline())
                    .foregroundStyle(TranscriberTheme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let message {
                Text(message)
                    .font(TranscriberTheme.body())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(TranscriberTheme.spacing24)
        .frame(width: rem(Self.width), alignment: .leading)
        .background(TranscriberTheme.backgroundBase)
        .environment(\.colorScheme, .dark)
    }
}

// MARK: - 4. FORGOTTEN ACCESS
/// One permission macOS tied to the earlier identity. The raw values are the names of
/// `IdentityBootstrap.accessToGrantAgain`.
enum ForgottenAccess: String, CaseIterable, Identifiable {
    case microphone = "Microphone"
    case accessibility = "Accessibility"
    case screenRecording = "Screen Recording"
    case calendars = "Calendars"
    case contacts = "Contacts"
    case automation = "Automation"
    case loginItem = "opening at login"
    case inputSource = "the typing input source"
    case shortcuts = "Shortcuts"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .loginItem: "Open at login"
        case .inputSource: "Typing input source"
        default: rawValue
        }
    }

    /// The page of System Settings, or the app, where the person gives this back.
    var destination: URL {
        let privacy = "x-apple.systempreferences:com.apple.preference.security?"
        let address = switch self {
        case .microphone: privacy + "Privacy_Microphone"
        case .accessibility: privacy + "Privacy_Accessibility"
        case .screenRecording: privacy + "Privacy_ScreenCapture"
        case .calendars: privacy + "Privacy_Calendars"
        case .contacts: privacy + "Privacy_Contacts"
        case .automation: privacy + "Privacy_Automation"
        case .loginItem: "x-apple.systempreferences:com.apple.LoginItems-Settings.extension"
        case .inputSource: "x-apple.systempreferences:com.apple.Keyboard-Settings.extension"
        case .shortcuts: "shortcuts://"
        }
        return URL(string: address)!
    }

    /// True while macOS still shows its own question for this one.
    static func stillAsks(_ access: ForgottenAccess) -> Bool {
        switch access {
        case .microphone: AVCaptureDevice.authorizationStatus(for: .audio) == .notDetermined
        case .calendars: EKEventStore.authorizationStatus(for: .event) == .notDetermined
        case .contacts: CNContactStore.authorizationStatus(for: .contacts) == .notDetermined
        case .accessibility: !AXIsProcessTrusted()
        case .screenRecording: !CGPreflightScreenCaptureAccess()
        case .automation, .loginItem, .inputSource, .shortcuts: false
        }
    }

    static func ask(_ access: ForgottenAccess) {
        switch access {
        case .microphone: AVCaptureDevice.requestAccess(for: .audio) { _ in }
        case .calendars: EKEventStore().requestFullAccessToEvents { _, _ in }
        case .contacts: CNContactStore().requestAccess(for: .contacts) { _, _ in }
        case .accessibility:
            _ = AXIsProcessTrustedWithOptions([kAXTrustedCheckOptionPrompt.takeUnretainedValue(): true] as CFDictionary)
        case .screenRecording: _ = CGRequestScreenCaptureAccess()
        case .automation, .loginItem, .inputSource, .shortcuts: break
        }
    }

    /// What the button does: asks while macOS still asks, and otherwise opens the place.
    func grant(stillAsks: (ForgottenAccess) -> Bool = ForgottenAccess.stillAsks,
               ask: (ForgottenAccess) -> Void = ForgottenAccess.ask,
               open: (URL) -> Void = { NSWorkspace.shared.open($0) }) {
        if stillAsks(self) { ask(self) } else { open(destination) }
    }
}

/// The rows of the library notice: a permission and the button that gives it back.
struct ForgottenAccessList: View {
    let access: [ForgottenAccess]

    var body: some View {
        VStack(spacing: TranscriberTheme.spacing6) {
            ForEach(access) { item in
                HStack(spacing: TranscriberTheme.spacing8) {
                    Text(item.label)
                        .font(TranscriberTheme.callout())
                        .foregroundStyle(TranscriberTheme.textPrimary)
                    Spacer(minLength: TranscriberTheme.spacing8)
                    let verb = item == .shortcuts ? "Open" : "Grant"
                    Button { item.grant() } label: { TranscriberButtonLabel(verb) }
                        .buttonStyle(.transcriber(.secondary, size: .compact))
                        .accessibilityLabel("\(verb) \(item.label)")
                }
            }
        }
        .padding(TranscriberTheme.spacing12)
        .frame(width: ForgottenAccessMetrics.listWidth)
        .background(TranscriberTheme.backgroundRaised, in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium))
    }
}

// MARK: - ACCESS LIST METRICS
private enum ForgottenAccessMetrics {
    static var listWidth: CGFloat { rem(280) }
}
