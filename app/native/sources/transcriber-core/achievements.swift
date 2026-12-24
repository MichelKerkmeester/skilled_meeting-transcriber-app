// ───────────────────────────────────────────────────────────────
// MODULE: Achievements
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import Foundation

// MARK: - 2. ACHIEVEMENT TRACK
/// One kind of progress the library already records. The raw value is the stable key the
/// unlock ledger and telemetry store, so it never changes when the copy does.
public enum AchievementTrack: String, CaseIterable, Codable, Sendable {
    case meetings
    case hours
    case words
    case notes
    case people
    case terms
    case templates
    case streak

    /// The tier thresholds, low to high. The first meeting and word tiers keep the old
    /// contribution milestones, 25 meetings and 1,000 words, so long-time users see the same
    /// first moment they saw before.
    public var goals: [Int] {
        switch self {
        case .meetings: [25, 50, 100, 200, 500, 1_000]
        case .hours: [1, 5, 10, 50, 100, 500]
        case .words: [1_000, 5_000, 10_000, 50_000, 100_000, 1_000_000]
        case .notes: [1, 10, 25, 50, 100, 250]
        case .people: [1, 5, 10, 25, 50, 100]
        case .terms: [1, 5, 25, 50, 100, 250]
        case .templates: [1, 2, 3, 5, 10, 20]
        case .streak: [2, 3, 7, 14, 30, 100]
        }
    }

    /// The track name shown on a locked badge and in the gallery.
    public var label: String {
        switch self {
        case .meetings: "Meetings captured"
        case .hours: "Hours transcribed"
        case .words: "Words dictated"
        case .notes: "Notes written"
        case .people: "People met"
        case .terms: "Dictionary terms"
        case .templates: "Templates used"
        case .streak: "Day streak"
        }
    }

    /// The unit for a count on this track, singular for one.
    public func unit(_ count: Int) -> String {
        let one = count == 1
        switch self {
        case .meetings: return one ? "meeting" : "meetings"
        case .hours: return one ? "hour" : "hours"
        case .words: return one ? "word" : "words"
        case .notes: return one ? "note" : "notes"
        case .people: return one ? "person" : "people"
        case .terms: return one ? "term" : "terms"
        case .templates: return one ? "template" : "templates"
        case .streak: return one ? "day" : "days"
        }
    }

    /// The past-tense verb that turns a tier into a sentence, such as "100 meetings captured".
    var verb: String {
        switch self {
        case .meetings: "captured"
        case .hours: "transcribed"
        case .words: "dictated"
        case .notes: "written"
        case .people: "met"
        case .terms: "added"
        case .templates: "used"
        case .streak: "in a row"
        }
    }
}

// MARK: - 3. ACHIEVEMENT
/// One track's standing: the live count, how many tiers are unlocked and when the highest one
/// was earned. A track with no unlocked tier is a locked badge.
public struct Achievement: Identifiable, Equatable, Sendable {
    public let track: AchievementTrack
    public let count: Int
    public let unlockedTiers: Int
    public let unlocked: Date?

    public init(track: AchievementTrack, count: Int, unlockedTiers: Int, unlocked: Date?) {
        self.track = track
        self.count = max(0, count)
        self.unlockedTiers = min(max(0, unlockedTiers), track.goals.count)
        self.unlocked = unlocked
    }

    /// The badge identity includes the tier, so a sheet showing one tier is replaced, not
    /// reused, when the next tier unlocks.
    public var id: String { "\(track.rawValue).\(unlockedTiers)" }
    public var isUnlocked: Bool { unlockedTiers > 0 }
    public var isComplete: Bool { unlockedTiers == track.goals.count }
    /// The goal of the highest unlocked tier, or of the first tier while locked.
    public var goal: Int { track.goals[max(0, unlockedTiers - 1)] }
    /// The next goal still to reach, nil once every tier is unlocked.
    public var next: Int? { isComplete ? nil : track.goals[unlockedTiers] }

    /// Progress toward the next goal from zero, full once the track is complete.
    public var progress: Double {
        guard let next else { return 1 }
        return min(1, Double(count) / Double(next))
    }

    /// The badge title: the earned tier as a sentence, or the track name while locked.
    public var title: String {
        guard isUnlocked else { return track.label }
        return Self.sentence(goal, track: track)
    }

    /// The short line under the title: the next tier's goal, or that the track is done. The
    /// progress bar beside it already says how far that is.
    public var detail: String {
        guard let next else { return "Every tier unlocked" }
        return track == .streak ? "Next: \(Self.sentence(next, track: track))" : "Next: \(next.formatted()) \(track.unit(next))"
    }

    /// The tier label, such as "Tier 3 of 6".
    public var tierLabel: String { "Tier \(unlockedTiers) of \(track.goals.count)" }

    static func sentence(_ value: Int, track: AchievementTrack) -> String {
        track == .streak
            ? "\(value.formatted())-day streak"
            : "\(value.formatted()) \(track.unit(value)) \(track.verb)"
    }
}

// MARK: - 4. ACHIEVEMENT LEDGER
/// The unlock dates, kept in the app config. A date survives a later deletion, so a tier stays
/// earned. The first complete scan seeds every tier the library already reached without a
/// celebration, so a long-time user is never shown a burst of old milestones.
public struct AchievementLedger: Codable, Equatable, Sendable {
    public private(set) var dates: [String: Date]
    public private(set) var seeded: Bool
    /// The track whose newest tier still waits for its celebration. It is stored beside the date,
    /// so an unlock with no window open to celebrate it shows on a later launch.
    public private(set) var pending: AchievementTrack?

    public init(dates: [String: Date] = [:], seeded: Bool = false) {
        self.dates = dates
        self.seeded = seeded
    }

    /// Ends the wait once the user has answered the celebration, or when an unlock stays quiet.
    public mutating func celebrated() {
        pending = nil
    }

    public struct Update: Equatable, Sendable {
        /// One badge per track, in track order.
        public let badges: [Achievement]
        /// The badge to celebrate: the highest unlocked tier no one has answered yet, or nil.
        public let celebration: Achievement?
    }

    static func key(_ track: AchievementTrack, _ goal: Int) -> String { "\(track.rawValue).\(goal)" }

    public mutating func update(_ totals: [AchievementTrack: Int], now: Date) -> Update {
        var badges: [Achievement] = []
        var best: AchievementTrack?
        var bestTier = -1
        for track in AchievementTrack.allCases {
            let count = max(0, totals[track, default: 0])
            var newest: Int?
            for (tier, goal) in track.goals.enumerated() where count >= goal && dates[Self.key(track, goal)] == nil {
                dates[Self.key(track, goal)] = now
                newest = tier
            }
            let unlockedTiers = track.goals.reduce(0) { $0 + (dates[Self.key(track, $1)] == nil ? 0 : 1) }
            let topGoal = track.goals[max(0, unlockedTiers - 1)]
            let badge = Achievement(track: track, count: count, unlockedTiers: unlockedTiers,
                                    unlocked: unlockedTiers > 0 ? dates[Self.key(track, topGoal)] : nil)
            badges.append(badge)
            // A tier that already waits counts as unlocked now, so only a higher one replaces it.
            let tier = track == pending ? unlockedTiers - 1 : newest
            if seeded, let tier, tier > bestTier { (best, bestTier) = (track, tier) }
        }
        pending = best
        seeded = true
        return Update(badges: badges, celebration: badges.first { $0.track == best })
    }
}
