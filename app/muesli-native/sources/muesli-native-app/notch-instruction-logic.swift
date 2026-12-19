// ───────────────────────────────────────────────────────────────
// MODULE: Notch Instruction Logic
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The pure copy, transition and focus rules of the live instruction review state and the
// notch preview. Kept away from the view so the focus handoff, the Space guard and the stage
// sizing are testable without a window.
import Foundation
import CoreGraphics

enum NotchInstructionLogic {
    /// The approved Review board sizing: a 420 by 184 surface around a 388 by 152 panel. The
    /// live notch panel keeps its hardware-centered width; the rendered review state uses these.
    static let reviewSurfaceWidth: CGFloat = 420
    static let reviewSurfaceHeight: CGFloat = 184
    static let reviewPanelWidth: CGFloat = 388
    static let reviewPanelHeight: CGFloat = 152

    static let reviewLead = "Review needed"
    static let reviewAction = "Review in app"
    static let dismissTitle = "Dismiss"
    static let cancelTitle = "Cancel"
    static let previewTriggerLabel = "Preview state"
    static let sampleCaption = "Visual preview · sample content · no actions are executed"
    static let collapseLabel = "Collapse instruction"
    static let expandLabel = "Expand instruction"
    static let stateChoices = ["Listening", "Working", "Needs approval", "Complete"]
    static let spaceKeyCode: UInt16 = 49

    /// Where keyboard focus lands when the instruction state changes.
    enum FocusTarget: Equatable, Sendable {
        case cancel
        case reviewInApp
    }

    static func focusTarget(requiresReview: Bool) -> FocusTarget {
        requiresReview ? .reviewInApp : .cancel
    }

    /// True when Working changes to the review state. That transition moves focus to Review in
    /// app and arms the Space guard.
    static func isReviewHandoff(previousRequiresReview: Bool, nextRequiresReview: Bool) -> Bool {
        !previousRequiresReview && nextRequiresReview
    }

    /// A Space press held from the former Cancel position cannot activate Dismiss after the
    /// handoff. The guard lifts once the key has been released and pressed again.
    static func dismissActivationAllowed(heldSpaceFromCancel: Bool) -> Bool {
        !heldSpaceFromCancel
    }

    /// The latest safe operation summary on one line, falling back to the status word when no
    /// summary exists.
    static func workingSummary(status: String, toolResults: [String]) -> String {
        guard let latest = toolResults.last(where: { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) else {
            return status
        }
        return latest
    }

    /// The stage shrinks on a short display before the caption or Done is lost: the caption and
    /// Done reserve their height first and the stage takes what is left, down to its minimum.
    static func previewStageHeight(availableHeight: CGFloat, ideal: CGFloat = 340, reserved: CGFloat = 176, minimum: CGFloat = 140) -> CGFloat {
        min(ideal, max(minimum, availableHeight - reserved))
    }

    /// The menu mark of the preview state choices: the current state is checked.
    static func checkedStateIndex(_ state: String) -> Int? {
        stateChoices.firstIndex(of: state)
    }
}

/// The component metrics of the actual-size notch live instruction panel.
enum NotchInstructionMetrics {
    static let horizontalPadding: CGFloat = 18
    static let verticalPadding: CGFloat = 10
    static let panelRadius: CGFloat = 18
    static let accentBorderWidth: CGFloat = 0.75
    static let accentBorderOpacity: Double = 0.5
    static let appIconSize: CGFloat = 18
    static let instructionSize: CGFloat = 13
    static let toolResultSize: CGFloat = 10
    static let toolResultMinHeight: CGFloat = 28
    static let reviewLeadSize: CGFloat = 13
    static let primaryActionSize: CGFloat = 13
    static let quietButtonMinHeight: CGFloat = 24
    static let primaryPressedOpacity: Double = 0.85
}
