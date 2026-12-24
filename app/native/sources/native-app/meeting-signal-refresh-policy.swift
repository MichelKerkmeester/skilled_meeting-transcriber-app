// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Signal Refresh Policy
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import Foundation

// MARK: - 2. MEETING DETECTION TRIGGER
enum MeetingDetectionTrigger: CaseIterable, Equatable {
    case startup
    case fallbackTimer
    case micChanged
    case cameraChanged
    case sensorAttributionChanged
    case audioAttributionChanged
    case workspaceActivated
    case calendarChanged
    case promptStateChanged
    case manualRefresh
}

// MARK: - 3. MEETING DETECTION MODE
enum MeetingDetectionMode: Equatable {
    case idle
    case suspicious
}

// MARK: - 4. MEETING MONITORING MODE
/// This is derived from the recording controller's authoritative state. It is
/// deliberately not a second, mutable recording state machine.
enum MeetingMonitoringMode: Equatable {
    case discovery
    case sourceLiveness(sessionID: Int64, source: MeetingAutoStopSource)
    case suspended(sessionID: Int64?)

    var performsEvaluation: Bool {
        switch self {
        case .discovery, .sourceLiveness:
            return true
        case .suspended:
            return false
        }
    }

    var allowsFullAudioAttribution: Bool {
        self == .discovery
    }

    /// Source liveness may recheck the CoreAudio objects retained by discovery;
    /// it never runs the full process enumeration while recording.
    var allowsTrackedAudioRefresh: Bool {
        switch self {
        case .discovery, .sourceLiveness:
            return true
        case .suspended:
            return false
        }
    }
}

// MARK: - 5. MEETING RECORDING LIFECYCLE SNAPSHOT
struct MeetingRecordingLifecycleSnapshot: Equatable {
    let phase: MeetingCapturePhase
    let sessionID: Int64?
    let autoStopSource: MeetingAutoStopSource?
    let callEndGraceSeconds: TimeInterval
    let callEndClassOverride: String
    let callEndCountdownSeconds: Int
    let callEndSilenceThresholdSeconds: TimeInterval
    let callEndMergeFloorSeconds: TimeInterval
    let callEndSplitThresholdSeconds: TimeInterval
    let meetingAutoStopEnabled: Bool

    init(
        phase: MeetingCapturePhase,
        sessionID: Int64?,
        autoStopSource: MeetingAutoStopSource?,
        callEndGraceSeconds: TimeInterval = 3,
        callEndClassOverride: String = "",
        callEndCountdownSeconds: Int = 10,
        callEndSilenceThresholdSeconds: TimeInterval = 600,
        callEndMergeFloorSeconds: TimeInterval = 10,
        callEndSplitThresholdSeconds: TimeInterval = 60,
        meetingAutoStopEnabled: Bool = true
    ) {
        self.phase = phase
        self.sessionID = sessionID
        self.autoStopSource = autoStopSource
        self.callEndGraceSeconds = callEndGraceSeconds
        self.callEndClassOverride = callEndClassOverride
        self.callEndCountdownSeconds = callEndCountdownSeconds
        self.callEndSilenceThresholdSeconds = callEndSilenceThresholdSeconds
        self.callEndMergeFloorSeconds = callEndMergeFloorSeconds
        self.callEndSplitThresholdSeconds = callEndSplitThresholdSeconds
        self.meetingAutoStopEnabled = meetingAutoStopEnabled
    }

    var isRecording: Bool { phase.isRecording }
    var isStarting: Bool { phase == .preparing }

    static let idle = MeetingRecordingLifecycleSnapshot(
        phase: .stopped, sessionID: nil, autoStopSource: nil
    )
}

// MARK: - 6. MEETING MONITORING MODE POLICY
enum MeetingMonitoringModePolicy {
    static func resolve(_ lifecycle: MeetingRecordingLifecycleSnapshot) -> MeetingMonitoringMode {
        if lifecycle.phase == .stopping {
            return .suspended(sessionID: lifecycle.sessionID)
        }

        guard lifecycle.phase != .stopped else {
            return .discovery
        }

        guard let sessionID = lifecycle.sessionID else {
            return .suspended(sessionID: nil)
        }

        if let source = lifecycle.autoStopSource {
            return .sourceLiveness(sessionID: sessionID, source: source)
        }
        return .suspended(sessionID: sessionID)
    }
}

// MARK: - 7. MEETING SIGNAL REFRESH STATE
struct MeetingSignalRefreshState: Equatable {
    var audioAttributionAttempt: MeetingAudioAttributionAttemptState?
    var lastBrowserRefreshAt: Date?
    var lastActiveTabFallbackAttemptAtByBundleID: [String: Date] = [:]
    var lastSuspicionAt: Date?
    var hasMicOrCameraSignal = false
    var hasRecentBrowserMeeting = false
    var hasActiveCandidate = false
    var hasPromptVisible = false
    var hasCalendarEvent = false
    var foregroundIsMeetingCapableApp = false

    var hasObservedActivity: Bool {
        hasMicOrCameraSignal || hasRecentBrowserMeeting || hasPromptVisible
            || hasCalendarEvent || foregroundIsMeetingCapableApp
    }
}

// MARK: - 8. MEETING AUDIO ATTRIBUTION EPISODE
enum MeetingAudioAttributionEpisode: Equatable {
    case attributedMic(bundleIDs: [String])
    case unattributedMic
}

// MARK: - 9. MEETING AUDIO ATTRIBUTION ATTEMPT STATE
struct MeetingAudioAttributionAttemptState: Equatable {
    let episode: MeetingAudioAttributionEpisode
    let attemptCount: Int
    let lastAttemptAt: Date
    var resolvedCandidate: Bool
}

// MARK: - 10. MEETING AUDIO ATTRIBUTION EVIDENCE
struct MeetingAudioAttributionEvidence: Equatable {
    let deviceMicActive: Bool
    let selfAudioActivityActive: Bool
    let externalMicBundleIDs: Set<String>

    static let inactive = MeetingAudioAttributionEvidence(
        deviceMicActive: false,
        selfAudioActivityActive: false,
        externalMicBundleIDs: []
    )

    var episode: MeetingAudioAttributionEpisode? {
        if !externalMicBundleIDs.isEmpty {
            return .attributedMic(bundleIDs: externalMicBundleIDs.sorted())
        }
        guard deviceMicActive, !selfAudioActivityActive else { return nil }
        return .unattributedMic
    }
}

// MARK: - 11. MEETING SIGNAL REFRESH DECISION
struct MeetingSignalRefreshDecision: Equatable {
    let mode: MeetingDetectionMode
    let refreshAudioAttribution: Bool
    let refreshTrackedAudioProcesses: Bool
    let audioAttributionEpisode: MeetingAudioAttributionEpisode?
    let refreshBrowserMeetings: Bool
    let fallbackInterval: TimeInterval
}

// MARK: - 12. MEETING SIGNAL REFRESH POLICY
struct MeetingSignalRefreshPolicy {
    let idleFallbackInterval: TimeInterval
    let suspiciousFallbackInterval: TimeInterval
    let debounceDelay: TimeInterval
    let suspicionTTL: TimeInterval
    let audioAttributionRetryDelay: TimeInterval
    let maximumAudioAttributionAttempts: Int
    let browserSuspiciousThrottle: TimeInterval
    let browserIdleThrottle: TimeInterval
    let activeTabFallbackThrottle: TimeInterval
    /// The pause after a look at the browser for a switch to an app that holds no meetings.
    let appSwitchThrottle: TimeInterval

    init(
        idleFallbackInterval: TimeInterval = 120,
        suspiciousFallbackInterval: TimeInterval = 3,
        debounceDelay: TimeInterval = 0.5,
        suspicionTTL: TimeInterval = 12,
        audioAttributionRetryDelay: TimeInterval = 3,
        maximumAudioAttributionAttempts: Int = 2,
        browserSuspiciousThrottle: TimeInterval = 3,
        browserIdleThrottle: TimeInterval = 120,
        activeTabFallbackThrottle: TimeInterval = 15,
        appSwitchThrottle: TimeInterval = 15
    ) {
        self.idleFallbackInterval = idleFallbackInterval
        self.suspiciousFallbackInterval = suspiciousFallbackInterval
        self.debounceDelay = debounceDelay
        self.suspicionTTL = suspicionTTL
        self.audioAttributionRetryDelay = audioAttributionRetryDelay
        self.maximumAudioAttributionAttempts = maximumAudioAttributionAttempts
        self.browserSuspiciousThrottle = browserSuspiciousThrottle
        self.browserIdleThrottle = browserIdleThrottle
        self.activeTabFallbackThrottle = activeTabFallbackThrottle
        self.appSwitchThrottle = appSwitchThrottle
    }

    func decision(
        trigger: MeetingDetectionTrigger,
        state: MeetingSignalRefreshState,
        monitoringMode: MeetingMonitoringMode,
        audioEvidence: MeetingAudioAttributionEvidence = .inactive,
        suppressAudioAttribution: Bool = false,
        now: Date
    ) -> MeetingSignalRefreshDecision {
        let suspicious = isSuspicious(state: state, now: now)
        let mode: MeetingDetectionMode = suspicious ? .suspicious : .idle
        let fallbackInterval = suspicious ? suspiciousFallbackInterval : idleFallbackInterval
        let audioEpisode = audioEvidence.episode
        let canRefreshAudio = trigger != .audioAttributionChanged
            && monitoringMode.allowsTrackedAudioRefresh
        // Prompt suppression gates the full discovery attribution only. The
        // tracked refresh re-reads the objects discovery already retained, so
        // it runs while a recording suppresses the prompt: the call-end
        // liveness read and the re-acquisition of a lost client need it.
        let refreshAudioAttribution = canRefreshAudio && !suppressAudioAttribution
            && monitoringMode.allowsFullAudioAttribution
            && shouldRefreshAudioAttribution(
                episode: audioEpisode,
                attempt: state.audioAttributionAttempt,
                now: now
            )
        let canRefreshTracked = canRefreshAudio && monitoringMode.allowsTrackedAudioRefresh
            && !refreshAudioAttribution
        let refreshTrackedAudioProcesses: Bool
        if case .sourceLiveness = monitoringMode {
            refreshTrackedAudioProcesses = canRefreshTracked
        } else {
            refreshTrackedAudioProcesses = canRefreshTracked
                && audioEpisode != nil
                && state.audioAttributionAttempt?.episode == audioEpisode
        }

        return MeetingSignalRefreshDecision(
            mode: mode,
            refreshAudioAttribution: refreshAudioAttribution,
            refreshTrackedAudioProcesses: refreshTrackedAudioProcesses,
            audioAttributionEpisode: audioEpisode,
            refreshBrowserMeetings: monitoringMode.performsEvaluation
                && shouldRefreshBrowserMeetings(trigger: trigger, state: state, mode: mode, now: now),
            fallbackInterval: fallbackInterval
        )
    }

    func allowsActiveTabFallbackProbe(for bundleID: String, state: MeetingSignalRefreshState, now: Date) -> Bool {
        guard let lastAttempt = state.lastActiveTabFallbackAttemptAtByBundleID[bundleID] else { return true }
        return now.timeIntervalSince(lastAttempt) >= activeTabFallbackThrottle
    }

    func audioAttributionAttemptState(
        after decision: MeetingSignalRefreshDecision,
        current: MeetingAudioAttributionAttemptState?,
        resolvedCandidate: Bool,
        now: Date
    ) -> MeetingAudioAttributionAttemptState? {
        guard let episode = decision.audioAttributionEpisode else { return nil }
        if var current, current.episode == episode, resolvedCandidate, !current.resolvedCandidate {
            current.resolvedCandidate = true
            return current
        }
        guard decision.refreshAudioAttribution else {
            // Recording/self-audio/prompt suppression must not consume a new
            // episode that was observed but never attributed.
            return current
        }
        let attemptCount: Int
        if let current, current.episode == episode {
            attemptCount = current.attemptCount + 1
        } else {
            attemptCount = 1
        }
        return MeetingAudioAttributionAttemptState(
            episode: episode,
            attemptCount: attemptCount,
            lastAttemptAt: now,
            resolvedCandidate: resolvedCandidate
        )
    }

    func suspicionDate(
        state: MeetingSignalRefreshState,
        now: Date,
        resolvedCandidate: MeetingCandidate?
    ) -> Date? {
        if resolvedCandidate != nil || state.hasObservedActivity {
            return now
        }

        guard let lastSuspicionAt = state.lastSuspicionAt,
              now.timeIntervalSince(lastSuspicionAt) <= suspicionTTL else {
            return nil
        }
        return lastSuspicionAt
    }

    private func isSuspicious(
        state: MeetingSignalRefreshState,
        now: Date
    ) -> Bool {
        if state.hasActiveCandidate || state.hasObservedActivity {
            return true
        }

        guard let lastSuspicionAt = state.lastSuspicionAt else { return false }
        return now.timeIntervalSince(lastSuspicionAt) <= suspicionTTL
    }

    private func shouldRefreshBrowserMeetings(
        trigger: MeetingDetectionTrigger,
        state: MeetingSignalRefreshState,
        mode: MeetingDetectionMode,
        now: Date
    ) -> Bool {
        // A meeting often opens with a switch to the browser or to a meeting app, so that one looks
        // at once. A switch between other apps can wait out a short pause.
        if trigger == .startup || (trigger == .workspaceActivated && state.foregroundIsMeetingCapableApp) {
            return true
        }

        let throttle = mode == .suspicious ? browserSuspiciousThrottle : browserIdleThrottle
        if trigger == .workspaceActivated {
            return isThrottleExpired(since: state.lastBrowserRefreshAt,
                                     throttle: min(throttle, appSwitchThrottle), now: now)
        }
        // The calendar reports once a minute, and keeps the pause of the mode: seconds while an
        // event runs, minutes on a quiet day.
        guard mode == .suspicious || trigger == .fallbackTimer || trigger == .manualRefresh
            || trigger == .calendarChanged else {
            return false
        }
        return isThrottleExpired(since: state.lastBrowserRefreshAt, throttle: throttle, now: now)
    }

    private func shouldRefreshAudioAttribution(
        episode: MeetingAudioAttributionEpisode?,
        attempt: MeetingAudioAttributionAttemptState?,
        now: Date
    ) -> Bool {
        guard let episode else { return false }
        guard let attempt, attempt.episode == episode else { return true }
        guard !attempt.resolvedCandidate,
              attempt.attemptCount < maximumAudioAttributionAttempts else {
            return false
        }
        return now.timeIntervalSince(attempt.lastAttemptAt) >= audioAttributionRetryDelay
    }

    private func isThrottleExpired(since date: Date?, throttle: TimeInterval, now: Date) -> Bool {
        guard let date else { return true }
        return now.timeIntervalSince(date) >= throttle
    }
}
