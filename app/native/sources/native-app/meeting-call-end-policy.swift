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
    case likely(MeetingEndReason)
    case alive
    case unknown

    var reason: MeetingEndReason? {
        switch self {
        case .ended(let reason): return reason
        case .likely(let reason): return reason
        case .alive, .unknown: return nil
        }
    }
}

// MARK: - 8. AUTO STOP ACTION
enum MeetingAutoStopAction: Equatable, Sendable {
    case none
    case warnOnly
    case stopNow
    case countdown

    var logName: String {
        switch self {
        case .none: return "none"
        case .warnOnly: return "warn_only"
        case .stopNow: return "stop_now"
        case .countdown: return "countdown"
        }
    }
}

// MARK: - 9. CALL END REPORT STATE
enum MeetingCallEndReportUpdate: Equatable, Sendable {
    case newEnd
    case repeatedEnd
    case becameAlive
    case none
}

struct MeetingCallEndEvidence: Equatable, Sendable {
    enum Certainty: Equatable, Sendable {
        case certain
        case likely
    }

    let certainty: Certainty
    let signal: MeetingEndSignalKind
    let corroboratingSignal: MeetingEndSignalKind?
}

/// One armed recording reports each kind of end evidence once. Evidence that was
/// reported stays silent on later polls, also after other evidence came between,
/// and a decision that sees the call alive re-arms every kind.
struct MeetingCallEndReportState: Equatable, Sendable {
    private var reported: [MeetingCallEndEvidence] = []
    /// The certain ends a countdown may be running on. Weaker signals withdraw them all, because one
    /// that stayed behind would keep its own return quiet.
    private var standingEnds: [MeetingCallEndEvidence] = []

    var hasReportedEnd: Bool { !reported.isEmpty }

    mutating func observe(
        _ decision: MeetingCallEndDecision,
        callSeenAlive: Bool = true
    ) -> MeetingCallEndReportUpdate {
        switch decision {
        case .ended(let reason):
            let evidence = MeetingCallEndEvidence(
                certainty: .certain,
                signal: reason.signal,
                corroboratingSignal: reason.corroboratingSignal
            )
            let update = report(evidence)
            if update == .newEnd { standingEnds.append(evidence) }
            return update
        case .likely(let reason):
            let evidence = MeetingCallEndEvidence(
                certainty: .likely,
                signal: reason.signal,
                corroboratingSignal: reason.corroboratingSignal
            )
            // The certain end no longer holds, so its countdown must hear of it even
            // when this likely end was reported before, and a later certain end counts anew.
            if !standingEnds.isEmpty {
                reported.removeAll { standingEnds.contains($0) }
                standingEnds = []
                _ = report(evidence)
                return .newEnd
            }
            return report(evidence)
        case .alive:
            guard hasReportedEnd, callSeenAlive else { return .none }
            reset()
            return .becameAlive
        case .unknown:
            return .none
        }
    }

    private mutating func report(_ evidence: MeetingCallEndEvidence) -> MeetingCallEndReportUpdate {
        guard !reported.contains(evidence) else { return .repeatedEnd }
        reported.append(evidence)
        return .newEnd
    }

    /// Returns true when this scheduled silence end is a new report for the
    /// evidence, so a fresh silence run reports once and a repeat stays quiet.
    mutating func shouldReportEnd(_ reason: MeetingEndReason) -> Bool {
        report(MeetingCallEndEvidence(
            certainty: .certain,
            signal: reason.signal,
            corroboratingSignal: reason.corroboratingSignal
        )) == .newEnd
    }

    /// Sound returning re-arms a reported silence end for the next quiet run.
    mutating func observeActivity(signal: MeetingEndSignalKind) -> Bool {
        guard reported.contains(where: { $0.signal == signal }) else { return false }
        reported.removeAll { $0.signal == signal }
        return true
    }

    /// Keep recording leaves the same evidence quiet, while a later fresh
    /// silence run is a new report.
    mutating func noteKeepRecording() {
        standingEnds = []
        reported.removeAll { $0.signal == .silence }
    }

    mutating func reset() {
        reported = []
        standingEnds = []
    }
}

// MARK: - 10. CALL END POLICY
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
                ? rule(.reliable, .inputRelease, requiresTracked: true)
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

    private enum SignalOutcome {
        case held
        case active
        case pending
        case unobserved
        case unavailable(TimeInterval)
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
        switch signalOutcome(rule.primarySignal, signals: signals, grace: grace, now: now) {
        case .held:
            break
        case .active, .pending, .unobserved:
            return .alive
        case .unavailable:
            if let corroborating = rule.corroboratingSignal,
               case .held = signalOutcome(corroborating, signals: signals, grace: grace, now: now) {
                return .likely(endReason(
                    rule: rule,
                    signals: signals,
                    signal: corroborating,
                    corroboratingSignal: nil
                ))
            }
            return .unknown
        }

        guard let corroborating = rule.corroboratingSignal else {
            let reason = endReason(
                rule: rule,
                signals: signals,
                signal: rule.primarySignal,
                corroboratingSignal: nil
            )
            // A single camera or assertion signal is only a likely end. Slack
            // stays the one reliable source with no second signal.
            if rule.sourceClass == .reliable, rule.primarySignal == .inputRelease {
                return .ended(reason)
            }
            return .likely(reason)
        }

        let corroboration = signalOutcome(corroborating, signals: signals, grace: grace, now: now)
        if let closed = closedBrowserCall(
            rule: rule, room: corroboration, signals: signals, grace: grace, now: now
        ) {
            return closed
        }
        switch rule.sourceClass {
        case .reliable:
            switch corroboration {
            case .held:
                return .ended(endReason(
                    rule: rule,
                    signals: signals,
                    signal: rule.primarySignal,
                    corroboratingSignal: corroborating
                ))
            case .active:
                return .alive
            case .pending:
                return .alive
            case .unobserved:
                return .likely(endReason(
                    rule: rule,
                    signals: signals,
                    signal: rule.primarySignal,
                    corroboratingSignal: nil
                ))
            case .unavailable(let elapsed):
                if elapsed >= grace {
                    return .likely(endReason(
                        rule: rule,
                        signals: signals,
                        signal: rule.primarySignal,
                        corroboratingSignal: nil
                    ))
                }
                return .unknown
            }
        case .corroborated, .unreliable:
            switch corroboration {
            case .held:
                return .ended(endReason(
                    rule: rule,
                    signals: signals,
                    signal: rule.primarySignal,
                    corroboratingSignal: corroborating
                ))
            case .active where corroborating == .roomGone:
                // A left call can keep its address open, so the room alone does
                // not say that the call goes on once its connection has closed.
                return .likely(endReason(
                    rule: rule,
                    signals: signals,
                    signal: rule.primarySignal,
                    corroboratingSignal: nil
                ))
            case .active, .pending:
                return .alive
            case .unobserved, .unavailable:
                return .likely(endReason(
                    rule: rule,
                    signals: signals,
                    signal: rule.primarySignal,
                    corroboratingSignal: nil
                ))
            }
        }
    }

    /// A browser call that let go of the microphone, judged by its call
    /// connection while the room does not prove an end. The page shown after
    /// leaving can keep the address of the call, and many browsers do not show
    /// their tabs, so the room cannot decide here. A mute keeps the connection
    /// open, so only a closed one ends the call. Nil leaves the rule as it is.
    private static func closedBrowserCall(
        rule: MeetingEndRule,
        room: SignalOutcome,
        signals: MeetingEndSignals,
        grace: TimeInterval,
        now: Date
    ) -> MeetingCallEndDecision? {
        guard rule.primarySignal == .inputRelease, rule.corroboratingSignal == .roomGone else { return nil }
        if case .held = room { return nil }
        switch signalOutcome(.assertionClear, signals: signals, grace: grace, now: now) {
        case .held:
            return .ended(endReason(
                rule: rule,
                signals: signals,
                signal: .inputRelease,
                corroboratingSignal: .assertionClear
            ))
        case .active, .pending:
            return .alive
        case .unobserved, .unavailable:
            return nil
        }
    }

    private static func endReason(
        rule: MeetingEndRule,
        signals: MeetingEndSignals,
        signal: MeetingEndSignalKind,
        corroboratingSignal: MeetingEndSignalKind?
    ) -> MeetingEndReason {
        var ignored: [String] = []
        if rule.primarySignal == .inputRelease && signals.inputReleased {
            if signals.assertion == .held { ignored.append("assertion") }
            if signals.sensorMicPositive { ignored.append("sensor_attribution") }
        }
        return MeetingEndReason(
            source: rule.source,
            sourceClass: rule.sourceClass,
            signal: signal,
            corroboratingSignal: corroboratingSignal,
            ignoredPositiveSignals: ignored
        )
    }

    private static func signalOutcome(
        _ signal: MeetingEndSignalKind,
        signals: MeetingEndSignals,
        grace: TimeInterval,
        now: Date
    ) -> SignalOutcome {
        switch evaluate(signal, signals: signals, grace: grace, now: now) {
        case .some(true):
            return .held
        case .some(false):
            if isStillActive(signal, signals: signals) { return .active }
            if let since = endedSince(signal, signals: signals) {
                return now.timeIntervalSince(since) >= grace ? .held : .pending
            }
            return .unobserved
        case .none:
            let elapsed = unknownSince(signal, signals: signals).map { max(0, now.timeIntervalSince($0)) } ?? 0
            return .unavailable(elapsed)
        }
    }

    private static func endedSince(_ signal: MeetingEndSignalKind, signals: MeetingEndSignals) -> Date? {
        switch signal {
        case .inputRelease: return signals.input == .released ? signals.inputReleasedSince : nil
        case .assertionClear: return signals.assertion == .cleared ? signals.assertionClearedSince : nil
        case .cameraClear: return signals.camera == .cleared ? signals.cameraClearedSince : nil
        case .roomGone: return signals.room == .gone ? signals.roomGoneSince : nil
        case .silence: return nil
        }
    }

    private static func unknownSince(_ signal: MeetingEndSignalKind, signals: MeetingEndSignals) -> Date? {
        switch signal {
        case .assertionClear: return signals.assertionUnknownSince
        case .cameraClear: return signals.cameraUnknownSince
        case .roomGone: return signals.roomUnknownSince
        case .inputRelease, .silence: return nil
        }
    }

    /// Whether the signals themselves show the call alive, rather than just a
    /// signal that stopped short of its grace. A new end report needs this.
    static func callSeenAlive(signals: MeetingEndSignals, rule: MeetingEndRule) -> Bool {
        if isStillActive(rule.primarySignal, signals: signals) { return true }
        // A browser call that is joined again muted shows only its open connection.
        if rule.corroboratingSignal == .roomGone,
           isStillActive(.assertionClear, signals: signals) { return true }
        if let corroborating = rule.corroboratingSignal,
           isStillActive(corroborating, signals: signals) { return true }
        return false
    }

    private static func isStillActive(_ signal: MeetingEndSignalKind, signals: MeetingEndSignals) -> Bool {
        switch signal {
        case .inputRelease: return signals.input == .running
        case .assertionClear: return signals.assertion == .held
        case .cameraClear: return signals.camera == .held
        case .roomGone: return signals.room == .present
        case .silence: return false
        }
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
        switch decision {
        case .ended(let reason):
            guard autoStopEnabled else { return .warnOnly }
            // Reloading the page of a call closes its connection too, so an end
            // without the room leaves time to keep the recording.
            if rule.corroboratingSignal == .roomGone, reason.corroboratingSignal == .assertionClear {
                return .countdown
            }
            switch rule.sourceClass {
            case .reliable: return .stopNow
            case .corroborated, .unreliable: return .countdown
            }
        case .likely:
            return .warnOnly
        case .alive, .unknown:
            return .none
        }
    }
}

// MARK: - UNDO AFTER A CALL END STOP
/// What Undo does after the app stopped a recording by itself. The stopped meeting is processing for
/// longer than the notice lives, so waiting for it would leave the rest of the call unrecorded.
enum MeetingCallEndUndoPolicy {
    enum Action: Equatable, Sendable {
        case wait, keepCurrentRecording, resume, startFollowUp, fail
    }

    /// How long Undo waits for the stopped capture to let go of the audio device.
    static let captureReleaseLimit: TimeInterval = 10

    static func action(
        isStopping: Bool, isRecordingOrStarting: Bool, canResume: Bool, limitReached: Bool
    ) -> Action {
        if isStopping { return limitReached ? .fail : .wait }
        if isRecordingOrStarting { return .keepCurrentRecording }
        return canResume ? .resume : .startFollowUp
    }
}
