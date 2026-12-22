// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Call End Policy
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import Foundation

// MARK: - 2. END SOURCE CLASS
enum MeetingEndSourceClass: String, CaseIterable, Equatable, Sendable {
    case reliable
    case corroborated
    case unreliable

    var label: String {
        switch self {
        case .reliable: return "Reliable"
        case .corroborated: return "Corroborated"
        case .unreliable: return "Unreliable"
        }
    }
}

// MARK: - 3. CALL SOURCES
enum MeetingCallEndSource: String, CaseIterable, Equatable, Sendable {
    case slackDesktop = "slack_desktop"
    case slackBrowser = "slack_browser"
    case meetBrowser = "meet_browser"
    case zoomApp = "zoom_app"
    case zoomWeb = "zoom_web"
    case teamsApp = "teams_app"
    case teamsWeb = "teams_web"
    case webexApp = "webex_app"
    case webexWeb = "webex_web"
    case faceTime = "facetime"
    case otherDevice = "other_device"

    var label: String {
        switch self {
        case .slackDesktop: return "Slack app"
        case .slackBrowser: return "Slack in a browser"
        case .meetBrowser: return "Google Meet in a browser"
        case .zoomApp: return "Zoom app"
        case .zoomWeb: return "Zoom in a browser"
        case .teamsApp: return "Teams app"
        case .teamsWeb: return "Teams in a browser"
        case .webexApp: return "Webex app"
        case .webexWeb: return "Webex in a browser"
        case .faceTime: return "FaceTime"
        case .otherDevice: return "Other audio device"
        }
    }
}

// MARK: - 4. SIGNAL KIND
enum MeetingEndSignalKind: String, Equatable, Sendable {
    case inputRelease = "input_release"
    case assertionClear = "assertion_clear"
    case cameraClear = "camera_clear"
    case roomGone = "room_gone"
    case silence = "silence"
}

// MARK: - 5. END RULE
struct MeetingEndRule: Equatable, Sendable {
    let source: MeetingCallEndSource
    let sourceClass: MeetingEndSourceClass
    let primarySignal: MeetingEndSignalKind
    let corroboratingSignal: MeetingEndSignalKind?
    let overrideKey: String
    let requiresTrackedClient: Bool
}

// MARK: - 6. END REASON
struct MeetingEndReason: Equatable, Sendable {
    let source: MeetingCallEndSource
    let sourceClass: MeetingEndSourceClass
    let signal: MeetingEndSignalKind
    let corroboratingSignal: MeetingEndSignalKind?
    let ignoredPositiveSignals: [String]

    var logLine: String {
        var parts = [
            "call_end",
            "source=\(source.rawValue)",
            "class=\(sourceClass.rawValue)",
            "signal=\(signal.rawValue)"
        ]
        if let corroboratingSignal { parts.append("corroborated_by=\(corroboratingSignal.rawValue)") }
        if !ignoredPositiveSignals.isEmpty {
            parts.append("ignored_positive=\(ignoredPositiveSignals.joined(separator: ","))")
        }
        return parts.joined(separator: " ")
    }
}

// MARK: - 7. END DECISION
enum MeetingCallEndDecision: Equatable, Sendable {
    case ended(MeetingEndReason)
    case alive
    case unknown

    var reason: MeetingEndReason? {
        if case .ended(let reason) = self { return reason }
        return nil
    }
}

// MARK: - 8. AUTO STOP ACTION
enum MeetingAutoStopAction: Equatable, Sendable {
    case none
    case warnOnly
    case stopNow
    case countdown
}

// MARK: - 9. CALL END POLICY
enum MeetingCallEndPolicy {
    static let overrideKey = "call_end_class_override"

    static func source(for source: MeetingAutoStopSource) -> MeetingCallEndSource {
        let bundle = source.sourceBundleID
        if let bundle {
            let same = MeetingAutoStopPolicy.bundleIDsReferToSameApp
            if same(bundle, "com.tinyspeck.slackmacgap") { return .slackDesktop }
            if same(bundle, "us.zoom.xos") { return .zoomApp }
            if ["com.microsoft.teams2", "com.microsoft.teams"].contains(where: { same(bundle, $0) }) { return .teamsApp }
            if ["com.webex.meetingmanager", "com.cisco.webexmeetingsapp"].contains(where: { same(bundle, $0) }) { return .webexApp }
            if same(bundle, "com.apple.FaceTime") { return .faceTime }
            if MeetingCandidateResolver.browserApps.keys.contains(where: { same(bundle, $0) }) {
                if let platform = MeetingURLNormalizer.normalize(source.normalizedURL ?? "")?.platform {
                    switch platform {
                    case .slack: return .slackBrowser
                    case .zoom: return .zoomWeb
                    case .teams: return .teamsWeb
                    case .webex: return .webexWeb
                    case .googleMeet: return .meetBrowser
                    case .facetime, .whatsApp, .unknown: return .meetBrowser
                    }
                }
                return .meetBrowser
            }
        }
        return .otherDevice
    }

    static func hasEndRule(for source: MeetingAutoStopSource?) -> Bool {
        guard let source else { return false }
        return source.sourceBundleID != nil || source.normalizedURL != nil
    }

    static func classOverride(from raw: String) -> [MeetingCallEndSource: MeetingEndSourceClass] {
        var result: [MeetingCallEndSource: MeetingEndSourceClass] = [:]
        for entry in raw.split(separator: ",") {
            let parts = entry.split(separator: "=", maxSplits: 1).map { $0.trimmingCharacters(in: .whitespaces) }
            guard parts.count == 2,
                  let source = MeetingCallEndSource(rawValue: parts[0]),
                  let value = MeetingEndSourceClass(rawValue: parts[1]) else { continue }
            result[source] = value
        }
        return result
    }

    static func rule(
        for source: MeetingAutoStopSource,
        trackedClientAvailable: Bool = true,
        override: String = ""
    ) -> MeetingEndRule {
        let endSource = Self.source(for: source)
        let base = defaultRule(for: endSource, trackedClientAvailable: trackedClientAvailable)
        if let replacement = classOverride(from: override)[endSource] {
            return MeetingEndRule(
                source: base.source,
                sourceClass: replacement,
                primarySignal: base.primarySignal,
                corroboratingSignal: base.corroboratingSignal,
                overrideKey: base.overrideKey,
                requiresTrackedClient: base.requiresTrackedClient
            )
        }
        return base
    }

    static func defaultRule(
        for source: MeetingCallEndSource,
        trackedClientAvailable: Bool = true
    ) -> MeetingEndRule {
        func rule(
            _ sourceClass: MeetingEndSourceClass,
            _ primary: MeetingEndSignalKind,
            _ corroborating: MeetingEndSignalKind? = nil,
            requiresTracked: Bool = false
        ) -> MeetingEndRule {
            MeetingEndRule(
                source: source,
                sourceClass: sourceClass,
                primarySignal: primary,
                corroboratingSignal: corroborating,
                overrideKey: overrideKey,
                requiresTrackedClient: requiresTracked
            )
        }
        switch source {
        case .slackDesktop:
            return trackedClientAvailable
                ? rule(.reliable, .inputRelease, .assertionClear, requiresTracked: true)
                : rule(.unreliable, .silence)
        case .slackBrowser, .meetBrowser, .zoomWeb, .teamsWeb, .webexWeb:
            return trackedClientAvailable
                ? rule(.reliable, .inputRelease, .roomGone, requiresTracked: true)
                : rule(.unreliable, .assertionClear, .roomGone)
        case .zoomApp, .teamsApp, .webexApp:
            return trackedClientAvailable
                ? rule(.reliable, .inputRelease, .assertionClear, requiresTracked: true)
                : rule(.corroborated, .assertionClear)
        case .faceTime:
            return trackedClientAvailable
                ? rule(.reliable, .inputRelease, .cameraClear, requiresTracked: true)
                : rule(.corroborated, .cameraClear)
        case .otherDevice:
            return rule(.unreliable, .silence)
        }
    }

    static func decide(
        signals: MeetingEndSignals,
        rule: MeetingEndRule,
        grace: TimeInterval,
        now: Date
    ) -> MeetingCallEndDecision {
        guard signals.hasObservation else { return .unknown }
        if rule.primarySignal == .silence {
            return .unknown
        }
        guard let primary = evaluate(
            rule.primarySignal,
            signals: signals,
            grace: grace,
            now: now
        ) else {
            return .unknown
        }
        guard primary else { return .alive }

        if rule.sourceClass == .corroborated, let corroborating = rule.corroboratingSignal {
            guard let extra = evaluate(corroborating, signals: signals, grace: 0, now: now), extra else {
                return .alive
            }
        }

        var ignored: [String] = []
        if rule.primarySignal == .inputRelease && signals.inputReleased {
            if signals.assertion == .held { ignored.append("assertion") }
            if signals.sensorMicPositive { ignored.append("sensor_attribution") }
        }
        let reason = MeetingEndReason(
            source: rule.source,
            sourceClass: rule.sourceClass,
            signal: rule.primarySignal,
            corroboratingSignal: rule.corroboratingSignal,
            ignoredPositiveSignals: ignored
        )
        return .ended(reason)
    }

    /// Returns nil when the signal cannot be observed, false when present or not
    /// yet past grace, true when the calibrated end signal holds.
    private static func evaluate(
        _ signal: MeetingEndSignalKind,
        signals: MeetingEndSignals,
        grace: TimeInterval,
        now: Date
    ) -> Bool? {
        switch signal {
        case .inputRelease:
            guard signals.trackedClientAvailable else { return nil }
            switch signals.input {
            case .unknown: return nil
            case .running: return false
            case .released:
                guard signals.inputObservedRunning, let since = signals.inputReleasedSince else { return false }
                return now.timeIntervalSince(since) >= grace
            }
        case .assertionClear:
            switch signals.assertion {
            case .unknown: return nil
            case .held: return false
            case .cleared:
                guard signals.assertionObservedHeld, let since = signals.assertionClearedSince else { return false }
                return now.timeIntervalSince(since) >= grace
            }
        case .cameraClear:
            switch signals.camera {
            case .unknown: return nil
            case .held: return false
            case .cleared:
                guard signals.cameraObservedHeld, let since = signals.cameraClearedSince else { return false }
                return now.timeIntervalSince(since) >= grace
            }
        case .roomGone:
            switch signals.room {
            case .unknown: return nil
            case .present: return false
            case .gone:
                guard signals.roomObservedPresent, let since = signals.roomGoneSince else { return false }
                return now.timeIntervalSince(since) >= grace
            }
        case .silence:
            return nil
        }
    }

    static func action(
        decision: MeetingCallEndDecision,
        rule: MeetingEndRule,
        autoStopEnabled: Bool
    ) -> MeetingAutoStopAction {
        guard case .ended = decision else { return .none }
        guard autoStopEnabled else { return .warnOnly }
        switch rule.sourceClass {
        case .reliable: return .stopNow
        case .corroborated, .unreliable: return .countdown
        }
    }
}
