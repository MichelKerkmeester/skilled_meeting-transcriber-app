// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Call Boundary Policy
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import Foundation

// MARK: - 2. CALL BOUNDARY POLICY
/// Decides whether the next detected call belongs to the running meeting or
/// starts a new one. The observed gap comes from media evidence, so a resolver
/// session identity or a tracker quiet window cannot force a merge.
enum MeetingCallBoundaryPolicy {
    enum Decision: Equatable, Sendable {
        case merge
        case newMeeting
        case tooShortToKnow
    }

    static let defaultMergeFloor: TimeInterval = 10
    static let defaultSplitThreshold: TimeInterval = 60

    static func decide(
        gap: TimeInterval?,
        mergeFloor: TimeInterval = defaultMergeFloor,
        splitThreshold: TimeInterval = defaultSplitThreshold,
        platformChanged: Bool = false
    ) -> Decision {
        guard let gap, gap.isFinite, gap >= 0 else { return .tooShortToKnow }
        let floor = max(0, mergeFloor)
        let threshold = max(floor, splitThreshold)
        if platformChanged { return .newMeeting }
        if gap >= threshold { return .newMeeting }
        if gap < floor { return .merge }
        return .merge
    }

    /// A handoff only starts the next recording when the boundary is a new
    /// meeting and the previous recording actually stopped.
    static func shouldStartNextMeeting(decision: Decision, stopSucceeded: Bool) -> Bool {
        stopSucceeded && decision == .newMeeting
    }
}
