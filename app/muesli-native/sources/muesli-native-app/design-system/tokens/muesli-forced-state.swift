// ───────────────────────────────────────────────────────────────
// MODULE: Muesli Forced State
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

/// A fixed interaction state for the render galleries and the debug Components screen, which
/// cannot hover or press a view. Nil follows the pointer and the keyboard; chrome reads this value
/// in place of its private hover and press state when it is set.
enum MuesliForcedInteractionState: Hashable {
    case rest, hover, pressed, focused, disabled, selected
}

private struct MuesliForcedInteractionStateKey: EnvironmentKey {
    static let defaultValue: MuesliForcedInteractionState? = nil
}

extension EnvironmentValues {
    var muesliForcedInteractionState: MuesliForcedInteractionState? {
        get { self[MuesliForcedInteractionStateKey.self] }
        set { self[MuesliForcedInteractionStateKey.self] = newValue }
    }
}
