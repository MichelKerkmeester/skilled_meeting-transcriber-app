// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Forced State
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Observation
import SwiftUI

/// A fixed interaction state for the render galleries and the debug Components screen, which
/// cannot hover or press a view. Nil follows the pointer and the keyboard; chrome reads this value
/// in place of its private hover and press state when it is set.
enum TranscriberForcedInteractionState: Hashable {
    case rest, hover, pressed, focused, disabled, selected
}

/// The look a screen hands on for a picture. The screen only passes it to `transcriberPictureState`, and the
/// design system alone reads it.
typealias TranscriberPictureState = TranscriberForcedInteractionState

extension View {
    /// Draws the view in the state a picture asks for, and leaves it alone while nothing is asked.
    func transcriberPictureState(_ state: TranscriberPictureState?) -> some View {
        transformEnvironment(\.transcriberForcedInteractionState) { current in
            if let state { current = state }
        }
    }
}

private struct TranscriberForcedInteractionStateKey: EnvironmentKey {
    static let defaultValue: TranscriberForcedInteractionState? = nil
}

private struct TranscriberCoveredByPanelKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    var transcriberForcedInteractionState: TranscriberForcedInteractionState? {
        get { self[TranscriberForcedInteractionStateKey.self] }
        set { self[TranscriberForcedInteractionStateKey.self] = newValue }
    }

    /// True for a page that a modal panel of the same window covers. The page is disabled to keep
    /// the keyboard out of it, and the scrim alone dims it, so its controls keep their look.
    var transcriberCoveredByPanel: Bool {
        get { self[TranscriberCoveredByPanelKey.self] }
        set { self[TranscriberCoveredByPanelKey.self] = newValue }
    }

    /// What a control style reads in place of `isEnabled` to choose its look. A picture that
    /// forces the disabled state dims the same words and key caps a real disabled control dims.
    var transcriberLooksEnabled: Bool {
        (isEnabled || transcriberCoveredByPanel) && transcriberForcedInteractionState != .disabled
    }
}

/// What a control answers to at this moment. A style fills it with its real inputs and draws from
/// the answers, so a gallery's forced state can only replace an input and never adds a look that
/// the app itself does not show.
struct TranscriberInteraction: Equatable {
    var isHovered = false
    var isPressed = false
    /// Focus that shows, after the rule of `TranscriberKeyboardFocus`.
    var isFocused = false
    var isEnabled = true
    var forced: TranscriberForcedInteractionState? = nil

    /// False when the control is disabled, or drawn as disabled in a gallery.
    var looksEnabled: Bool { isEnabled && forced != .disabled }

    var showsHover: Bool {
        looksEnabled && (forced.map { $0 == .hover } ?? isHovered)
    }

    var showsPressed: Bool {
        looksEnabled && (forced.map { $0 == .pressed } ?? isPressed)
    }

    var showsFocus: Bool {
        looksEnabled && (isFocused || forced == .focused)
    }

    /// The one state a button face draws. Hover, focus and a forced selection share a face.
    var state: TranscriberControlState {
        TranscriberControlState(isEnabled: looksEnabled, isPressed: showsPressed,
                                isHighlighted: showsHover || showsFocus || forced == .selected)
    }

    /// The strength of the neutral wash over a fill that keeps its color, such as a switch track.
    var overlayOpacity: Double {
        if showsPressed { return TranscriberTheme.stateOverlayPressed }
        return showsHover ? TranscriberTheme.stateOverlayHover : 0
    }
}

// MARK: - INCREASE CONTRAST
/// The macOS Increase Contrast setting as the theme reads it. A render host cannot switch the
/// system setting, so it sets `forced`. Changed on the main thread only, and not actor isolated
/// so the nonisolated theme roles can read it.
@Observable
final class TranscriberContrastSetting: @unchecked Sendable {
    /// Nil follows the system setting.
    var forced: Bool?
    private var system = NSWorkspace.shared.accessibilityDisplayShouldIncreaseContrast
    @ObservationIgnored private var observer: (any NSObjectProtocol)?

    var isIncreased: Bool { forced ?? system }

    init() {
        observer = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.accessibilityDisplayOptionsDidChangeNotification, object: nil, queue: .main
        ) { [weak self] _ in
            self?.system = NSWorkspace.shared.accessibilityDisplayShouldIncreaseContrast
        }
    }
}
