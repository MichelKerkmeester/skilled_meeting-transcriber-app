// ───────────────────────────────────────────────────────────────
// MODULE: Indicator Waveform Dynamics
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation

/// Shared by the floating pill and notch. Rendering remains owned by each surface.
enum IndicatorWaveformDynamics {
    /// The largest bar move that cannot be seen, in points. A difference under this is treated as
    /// arrived, so a level that is still settling does not keep redrawing itself.
    static let unseenBarMovement: CGFloat = 0.01
    /// The largest change of opacity that cannot be seen.
    static let unseenOpacityChange: Float = 0.001
    /// The tallest travel any bar of either indicator makes, in points. Every bar height is a
    /// part of a range no taller than this, so an amplitude difference times this bounds what
    /// any bar would move.
    static let tallestBarTravel: CGFloat = 14

    /// What one bar was last drawn with, so a tick that would draw the same bar again can skip
    /// the write and the shadow path it would have made. Colours are kept as their components
    /// because that is all a comparison of two draws needs.
    struct DrawnBar {
        var frame: CGRect
        var cornerRadius: CGFloat
        var shadowOpacity: Float
        var opacity: Float
        var isHidden: Bool
        var backgroundComponents: [CGFloat]?
        var shadowComponents: [CGFloat]?

        /// Whether drawing `candidate` over this bar would change anything a person can see.
        func isUnseenChange(to candidate: DrawnBar) -> Bool {
            guard isHidden == candidate.isHidden,
                  backgroundComponents == candidate.backgroundComponents,
                  shadowComponents == candidate.shadowComponents,
                  abs(frame.minX - candidate.frame.minX) <= unseenBarMovement,
                  abs(frame.minY - candidate.frame.minY) <= unseenBarMovement,
                  abs(frame.width - candidate.frame.width) <= unseenBarMovement,
                  abs(frame.height - candidate.frame.height) <= unseenBarMovement,
                  abs(cornerRadius - candidate.cornerRadius) <= unseenBarMovement,
                  abs(shadowOpacity - candidate.shadowOpacity) <= unseenOpacityChange,
                  abs(opacity - candidate.opacity) <= unseenOpacityChange
            else { return false }
            return true
        }
    }

    /// Classic capsule dimensions, also used by the notch's standing waveform.
    static func standingBarFrame(index: Int, count: Int = 5, amplitude: CGFloat, bounds: CGRect, overlapsMeeting: Bool = false) -> CGRect {
        guard count > 0, index >= 0, index < count else { return .zero }
        let bounds = overlapsMeeting
            ? CGRect(x: bounds.maxX - 85, y: bounds.minY, width: 27, height: bounds.height) : bounds
        let naturalWidth = CGFloat(count * 6 - 3)
        let scale = min(1, max(0, bounds.width) / naturalWidth)
        let width: CGFloat = 3 * scale
        let spacing: CGFloat = 3 * scale
        let total = CGFloat(count) * width + CGFloat(max(0, count - 1)) * spacing
        let height = min(bounds.height, 3 + 11 * max(0, min(1, amplitude)))
        return CGRect(x: bounds.midX - total / 2 + CGFloat(index) * (width + spacing),
                      y: bounds.midY - height / 2, width: width, height: height)
    }

    static func amplitude(decibels: Float) -> CGFloat {
        guard decibels.isFinite else { return 0 }
        return max(0, min(1, CGFloat(decibels + 68) / 38))
    }

    static func smooth(_ amplitude: CGFloat, previous: CGFloat) -> CGFloat {
        let next = 0.48 * amplitude + 0.52 * previous
        // The smoothing never reaches its target on its own. Once what is left of the way there
        // would move every bar by less than can be seen, the level has arrived and stands there.
        // The ticking keeps its pace, so the first new bar after silence is drawn at once.
        return abs(amplitude - next) * tallestBarTravel <= unseenBarMovement ? amplitude : next
    }

    static func standingWeight(index: Int, count: Int) -> CGFloat {
        let profile: [CGFloat] = [0.6, 0.85, 1, 0.85, 0.6]
        guard count > 1 else { return 1 }
        let position = CGFloat(index) / CGFloat(count - 1) * 4
        let lower = min(3, max(0, Int(position)))
        let fraction = position - CGFloat(lower)
        return profile[lower] + (profile[lower + 1] - profile[lower]) * fraction
    }
}
