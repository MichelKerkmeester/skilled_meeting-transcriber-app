// ───────────────────────────────────────────────────────────────
// MODULE: Recording Indicator Style Preference
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// Maps the saved indicator anchor and hover preferences to the three recording indicator
// styles without resetting anyone's selection. The shared picker, its model and its metrics
// live in design-system/organisms/muesli-recording-indicator-picker.swift.
import Foundation

extension AppConfig {
    // Interpret existing preferences without resetting anyone's selection.
    var recordingIndicatorStyle: RecordingIndicatorStyle {
        if indicatorAnchor == .notch { return .notch }
        return indicatorHoverStyle == .shortcutPill ? .minimal : .classic
    }

    mutating func selectRecordingIndicatorStyle(_ style: RecordingIndicatorStyle) {
        if style == .notch {
            if indicatorAnchor != .notch { savedFloatingIndicatorAnchor = indicatorAnchor }
            indicatorAnchor = .notch
        } else {
            if indicatorAnchor == .notch {
                indicatorAnchor = savedFloatingIndicatorAnchor.flatMap { $0 == .notch ? nil : $0 } ?? .topCenter
            }
            indicatorHoverStyle = style == .minimal ? .shortcutPill : .classic
        }
    }
}
