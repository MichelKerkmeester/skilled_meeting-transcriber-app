// ───────────────────────────────────────────────────────────────
// MODULE: Urgency Motion
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// Veil source: Sources/Veil/Urgency.swift lines 6-249
import AppKit
import SwiftUI

/// How close the meeting is, so reactive artwork can build up to its start. Every value comes
/// from the time alone, so renders and tests step through it deterministically.
struct OverlayUrgency: Equatable, Sendable {
    let start: Date

    /// The build-up starts this long before the meeting.
    static let window: TimeInterval = TranscriberTheme.MotionTokens.urgencyWindow

    /// Zero until a minute out, rising to one at the start, then settling to a quarter so a late
    /// overlay stays calm.
    func level(at now: Date) -> Double {
        let remaining = start.timeIntervalSince(now)
        if remaining > 0 {
            let x = max(0, 1 - remaining / Self.window)
            return x * x
        }
        return max(0.25, 1 + remaining / TranscriberTheme.MotionTokens.settleAfterStart)
    }

    /// When the build-up begins.
    var buildUpStart: Date { start.addingTimeInterval(-Self.window) }

    /// After this the level has settled, so animated layers can rest.
    var settled: Date { start.addingTimeInterval(TranscriberTheme.MotionTokens.settleAfterStart) }

    /// Seconds since the meeting started, or nil before it.
    func sinceStart(_ now: Date) -> TimeInterval? {
        let seconds = now.timeIntervalSince(start)
        return seconds >= 0 ? seconds : nil
    }

    /// Extra animation time from running faster as the start nears. It is the integral of the
    /// level, so motion speeds up smoothly instead of jumping.
    func extraTime(at now: Date, k: Double = 1.5) -> Double {
        let remaining = start.timeIntervalSince(now)
        if remaining >= Self.window { return 0 }
        if remaining > 0 {
            let x = Self.window - remaining
            return k * x * x * x / (3 * Self.window * Self.window)
        }
        let y = -remaining
        let after = y < 6 ? y - y * y / 16 : 3.75 + 0.25 * (y - 6)
        return k * (Self.window / 3 + after)
    }

    /// A slow breath that quickens as the start gets closer, from 0 to 1.
    func pulse(at now: Date) -> Double {
        let warped = now.timeIntervalSince(start) + extraTime(at: now)
        return 0.5 - 0.5 * cos(2 * .pi * 0.5 * warped)
    }

    /// A single bounce just after the start, from 0 to 1, then 0.
    func pop(at now: Date) -> Double {
        guard let since = sinceStart(now), since < 0.9 else { return 0 }
        return sin(.pi * since / 0.9) * exp(-2.5 * since)
    }

    /// The urgency clock for an overlay, or nil when the theme does not react or Reduce Motion is on.
    static func forOverlay(start: Date, reactive: Bool, reduceMotion: Bool) -> OverlayUrgency? {
        guard reactive, !reduceMotion else { return nil }
        return OverlayUrgency(start: start)
    }
}

/// Where a meeting sits relative to now, in steps a layout can design for.
enum OverlayMeetingPhase: Equatable, Sendable {
    case calm
    case approach
    case final
    case go
    case late

    static func at(remaining: TimeInterval) -> OverlayMeetingPhase {
        if remaining > 300 { return .calm }
        if remaining > 60 { return .approach }
        if remaining > 0 { return .final }
        if remaining > -OverlayMoment.goLength { return .go }
        return .late
    }
}

/// Everything a layout needs to react to the countdown at one instant, built from the clock alone.
struct OverlayMoment: Equatable, Sendable {
    static let goLength: TimeInterval = TranscriberTheme.MotionTokens.goMoment

    /// Seconds until the start, negative once it has started.
    let remaining: TimeInterval
    let phase: OverlayMeetingPhase
    /// Build-up from 0 to 1.
    let level: Double
    /// Breath from 0 to 1 that quickens near the start.
    let pulse: Double
    /// Progress from 0 to 1 through the go moment, nil outside it.
    let go: Double?

    init(start: Date, now: Date, urgency: OverlayUrgency?) {
        remaining = start.timeIntervalSince(now)
        phase = .at(remaining: remaining)
        level = urgency?.level(at: now) ?? 0
        pulse = urgency?.pulse(at: now) ?? 0
        go = urgency != nil && phase == .go ? -remaining / Self.goLength : nil
    }

    /// "0:51", "12:04", or "+2:13" once started.
    var clock: String {
        let seconds = Int(abs(remaining).rounded())
        let text = seconds >= 3600
            ? String(format: "%d:%02d:%02d", seconds / 3600, seconds / 60 % 60, seconds % 60)
            : String(format: "%d:%02d", seconds / 60, seconds % 60)
        return remaining < -0.5 ? "+" + text : text
    }
}

/// The system Reduce Motion state, with an override for tests and renders.
enum OverlayMotion {
    static var systemReduced: Bool { NSWorkspace.shared.accessibilityDisplayShouldReduceMotion }

    @MainActor static var reduceMotionOverride: Bool?

    @MainActor static var reduced: Bool { reduceMotionOverride ?? systemReduced }

    static func isReduced(reduceMotion: Bool? = nil) -> Bool {
        if let reduceMotion { return reduceMotion }
        return systemReduced
    }

    /// Nil under Reduce Motion so every animation built from the motion tokens turns off.
    static func animation(_ animation: Animation, reduceMotion: Bool) -> Animation? {
        reduceMotion ? nil : animation
    }

    /// The entrance animation for a style, or nil under Reduce Motion.
    static func entranceAnimation(_ style: EntranceStyle, reduceMotion: Bool) -> Animation? {
        guard !reduceMotion else { return nil }
        let tokens = TranscriberTheme.MotionTokens.self
        switch style {
        case .rise:
            return .spring(duration: tokens.riseDuration, bounce: tokens.riseBounce).delay(tokens.entranceDelay)
        case .bloom:
            return .spring(duration: tokens.bloomDuration, bounce: tokens.bloomBounce).delay(tokens.entranceDelay)
        case .drift:
            return TranscriberTheme.EasingTokens.standard.animation(duration: tokens.driftDuration).delay(tokens.driftDelay)
        case .drop:
            return .spring(duration: tokens.dropDuration, bounce: tokens.dropBounce).delay(tokens.entranceDelay)
        case .typewriter:
            return TranscriberTheme.EasingTokens.linear.animation(duration: tokens.typewriterDuration)
        }
    }

    /// True when an animated artwork layer should move. Reduce Motion, a frozen render moment and
    /// the static quality tier all hold the artwork still.
    static func artworkAnimates(
        quality: OverlayArtworkQuality,
        reduceMotion: Bool,
        frozenNow: Date?,
        animate: Bool = true
    ) -> Bool {
        animate && quality != .still && frozenNow == nil && !reduceMotion
    }
}

private struct OverlayUrgencyKey: EnvironmentKey {
    static let defaultValue: OverlayUrgency? = nil
}

extension EnvironmentValues {
    /// The urgency clock for animated artwork and glow, computed by the overlay host.
    var overlayUrgency: OverlayUrgency? {
        get { self[OverlayUrgencyKey.self] }
        set { self[OverlayUrgencyKey.self] = newValue }
    }
}

private struct OverlayArtworkThemeOverrideKey: EnvironmentKey {
    static let defaultValue: OverlayTheme? = nil
}

private struct OverlayArtworkQualityOverrideKey: EnvironmentKey {
    static let defaultValue: OverlayArtworkQuality? = nil
}

extension EnvironmentValues {
    /// A theme supplied by a render or test instead of the stored selection.
    var overlayArtworkThemeOverride: OverlayTheme? {
        get { self[OverlayArtworkThemeOverrideKey.self] }
        set { self[OverlayArtworkThemeOverrideKey.self] = newValue }
    }

    /// A quality tier supplied by a render or test instead of the stored one.
    var overlayArtworkQualityOverride: OverlayArtworkQuality? {
        get { self[OverlayArtworkQualityOverrideKey.self] }
        set { self[OverlayArtworkQualityOverrideKey.self] = newValue }
    }
}

/// A glow that grows as the meeting gets close. Without urgency or under Reduce Motion it is a
/// steady shadow at the resting strength.
struct OverlayUrgencyGlow: ViewModifier {
    let color: Color
    let base: Double
    let radius: CGFloat
    var boost: Double = TranscriberTheme.ArtworkTokens.glowBoost
    var urgency: OverlayUrgency? = nil

    @Environment(\.overlayUrgency) private var environmentUrgency
    @Environment(\.meetingNowFrozenNow) private var frozenNow
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.overlayArtworkQualityOverride) private var qualityOverride

    private var activeUrgency: OverlayUrgency? { urgency ?? environmentUrgency }
    private var qualityTier: OverlayArtworkQuality { qualityOverride ?? OverlayArtworkQuality.resolved() }

    @ViewBuilder
    func body(content: Content) -> some View {
        let tokens = TranscriberTheme.ArtworkTokens.self
        if let activeUrgency, !reduceMotion, frozenNow == nil, OverlayMotion.artworkAnimates(quality: qualityTier, reduceMotion: reduceMotion, frozenNow: frozenNow) {
            TimelineView(.periodic(from: .now, by: 0.25)) { context in
                let level = activeUrgency.level(at: context.date)
                content.shadow(
                    color: color.opacity(min(1, base + boost * level)),
                    radius: radius * (1 + tokens.glowRadiusGrowth * level)
                )
            }
        } else {
            let moment = frozenNow ?? Date()
            let level = (activeUrgency != nil && !reduceMotion) ? activeUrgency?.level(at: moment) ?? 0 : 0
            content.shadow(
                color: color.opacity(min(1, base + boost * level)),
                radius: radius * (1 + tokens.glowRadiusGrowth * level)
            )
        }
    }
}

/// Drawn over the background: an accent glow from the edges that breathes faster as the start
/// nears, then a sweep of light at the moment it starts. Reduce Motion removes both.
struct OverlayUrgencyLayer: View {
    let urgency: OverlayUrgency?
    let accent: Color
    var quality: OverlayArtworkQuality = .full

    @Environment(\.meetingNowFrozenNow) private var frozenNow
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        if let urgency, !reduceMotion {
            if let frozen = frozenNow {
                Canvas { context, size in draw(&context, size, urgency: urgency, now: frozen) }
                    .allowsHitTesting(false)
            } else if OverlayMotion.artworkAnimates(quality: quality, reduceMotion: reduceMotion, frozenNow: nil) {
                TimelineView(.animation) { timeline in
                    Canvas { context, size in draw(&context, size, urgency: urgency, now: timeline.date) }
                        .allowsHitTesting(false)
                }
            } else {
                Canvas { context, size in draw(&context, size, urgency: urgency, now: urgency.start) }
                    .allowsHitTesting(false)
            }
        }
    }

    private func draw(_ context: inout GraphicsContext, _ size: CGSize, urgency: OverlayUrgency, now: Date) {
        let level = urgency.level(at: now)
        let pulse = urgency.pulse(at: now)
        let since = urgency.sinceStart(now)
        let full = Path(CGRect(origin: .zero, size: size))
        let extent = max(size.width, size.height)
        if level > 0.005 {
            context.fill(full, with: .radialGradient(
                Gradient(colors: [.clear, accent.opacity(0.26 * level * (0.6 + 0.4 * pulse))]),
                center: CGPoint(x: size.width / 2, y: size.height / 2),
                startRadius: extent * 0.3,
                endRadius: extent * 0.8
            ))
        }
        if let since, since < TranscriberTheme.MotionTokens.urgencySweep {
            let progress = since / TranscriberTheme.MotionTokens.urgencySweep
            context.fill(full, with: .color(accent.opacity(0.16 * exp(-4 * since))))
            let band = size.width * 0.4
            let x = -band + progress * (size.width + band * 2)
            context.fill(Path(CGRect(x: x - band, y: 0, width: band * 2, height: size.height)), with: .linearGradient(
                Gradient(colors: [.clear, accent.opacity(0.32 * (1 - progress)), .clear]),
                startPoint: CGPoint(x: x - band, y: 0),
                endPoint: CGPoint(x: x + band, y: 0)
            ))
        }
    }
}

/// How the overlay's content looks before it has arrived. `shown` animates it into place.
struct OverlayEntranceEffect: ViewModifier {
    let style: EntranceStyle
    let shown: Bool
    let reduceMotion: Bool

    func body(content: Content) -> some View {
        if reduceMotion {
            content
        } else {
            switch style {
            case .rise:
                content.scaleEffect(shown ? 1 : 0.94).opacity(shown ? 1 : 0).blur(radius: shown ? 0 : 8)
            case .bloom:
                content.scaleEffect(shown ? 1 : 1.08).opacity(shown ? 1 : 0).blur(radius: shown ? 0 : 24)
            case .drift:
                content.offset(y: shown ? 0 : 36).opacity(shown ? 1 : 0).blur(radius: shown ? 0 : 4)
            case .drop:
                content.offset(y: shown ? 0 : -140).opacity(shown ? 1 : 0)
            case .typewriter:
                content.opacity(shown ? 1 : 0)
            }
        }
    }
}

/// Join stays quiet until the meeting is this close.
extension OverlayArtworkContext {
    static let joinEmphasisLead: TimeInterval = 15 * 60

    func isWhileOff(at now: Date) -> Bool {
        candidate.event.startDate.timeIntervalSince(now) >= Self.joinEmphasisLead
    }
}
