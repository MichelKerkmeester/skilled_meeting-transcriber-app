// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Forced State
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

/// A fixed interaction state for the render galleries and the debug Components screen, which
/// cannot hover or press a view. Nil follows the pointer and the keyboard; chrome reads this value
/// in place of its private hover and press state when it is set.
enum TranscriberForcedInteractionState: Hashable {
    case rest, hover, pressed, focused, disabled, selected
}

private struct TranscriberForcedInteractionStateKey: EnvironmentKey {
    static let defaultValue: TranscriberForcedInteractionState? = nil
}

extension EnvironmentValues {
    var transcriberForcedInteractionState: TranscriberForcedInteractionState? {
        get { self[TranscriberForcedInteractionStateKey.self] }
        set { self[TranscriberForcedInteractionStateKey.self] = newValue }
    }
}
