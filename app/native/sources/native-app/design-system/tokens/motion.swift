// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Motion
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Observation
import SwiftUI

/// The motion of the app's chrome: short feedback that is removed entirely under Reduce Motion.
/// Charts read `TranscriberChartMotion` and the overlay artwork `TranscriberTheme.MotionTokens`.
/// Durations are seconds and never follow the zoom.
enum TranscriberMotion {
    static let feedbackDuration: TimeInterval = 0.12
    static let navigationDuration: TimeInterval = 0.15
    static let revealDuration: TimeInterval = 0.20
    static let pressInDuration: TimeInterval = 0.06
    static let pressReleaseDuration: TimeInterval = 0.14

    /// A color that answers the pointer or a switch that moves its knob.
    static let feedback = Animation.easeOut(duration: feedbackDuration)
    /// A selection or a page that changes place.
    static let navigation = Animation.easeInOut(duration: navigationDuration)
    /// A part of a page or a panel that appears or leaves.
    static let reveal = Animation.easeOut(duration: revealDuration)
    /// Press compression settles almost at once and releases quickly. The action never waits for it.
    static let pressIn = Animation.easeOut(duration: pressInDuration)
    static let pressRelease = Animation.easeOut(duration: pressReleaseDuration)
    /// Visual scale of a pressed control. Layout and hit regions keep their full size.
    static let pressedScale: CGFloat = 0.98

    static func animation(_ base: Animation, reduceMotion: Bool) -> Animation? {
        reduceMotion ? nil : base
    }

    /// Pressed colors appear immediately; leaving the pressed state fades back.
    static func stateColorAnimation(pressed: Bool, reduceMotion: Bool) -> Animation? {
        reduceMotion || pressed ? nil : feedback
    }

    /// For actions outside a view body, where the environment value is not at hand.
    static var prefersReducedMotion: Bool {
        setting.isReduced
    }

    /// Whether a part drops its motion: a render host's answer for one part of a picture, else
    /// the shared setting.
    static func isReduced(host: Bool?) -> Bool {
        host ?? setting.isReduced
    }

    /// The shared setting, so a render host forces Reduce Motion for a picture and the motion
    /// helpers read the same answer as the system setting would give.
    static let setting = TranscriberMotionSetting()

    /// `withAnimation` that applies the change immediately under Reduce Motion.
    @discardableResult
    static func perform<Result>(_ base: Animation = navigation, _ body: () throws -> Result) rethrows -> Result {
        try withAnimation(prefersReducedMotion ? nil : base, body)
    }
}

// MARK: - REDUCE MOTION
private struct TranscriberReducedMotionKey: EnvironmentKey {
    static let defaultValue: Bool? = nil
}

extension EnvironmentValues {
    /// Set by a render host to draw one part with or without motion beside parts that keep the
    /// shared setting, which the macOS environment value cannot do because it is read only.
    var transcriberReducedMotion: Bool? {
        get { self[TranscriberReducedMotionKey.self] }
        set { self[TranscriberReducedMotionKey.self] = newValue }
    }
}

/// The macOS Reduce Motion setting as the app reads it. A render host cannot switch the system
/// setting, so it sets `forced`. Changed on the main thread only, and not actor isolated
/// so the nonisolated motion helpers can read it.
@Observable
final class TranscriberMotionSetting: @unchecked Sendable {
    /// Nil follows the system setting.
    var forced: Bool?
    private var system = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
    @ObservationIgnored private var observer: (any NSObjectProtocol)?

    var isReduced: Bool { forced ?? system }

    init() {
        observer = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.accessibilityDisplayOptionsDidChangeNotification, object: nil, queue: .main
        ) { [weak self] _ in
            self?.system = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        }
    }
}
