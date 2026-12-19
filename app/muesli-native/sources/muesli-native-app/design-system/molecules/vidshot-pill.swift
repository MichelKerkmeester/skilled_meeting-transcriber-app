// ───────────────────────────────────────────────────────────────
// MODULE: Vidshot Pill
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The shared feedback pill of the Vidshot capture: a raised capsule whose states are the
// recording timer, the ready-to-copy success and the retained or lost failure. The layout and
// controls live beside the capture model. This shared entry point hosts them in the design system.
import SwiftUI

struct FeedbackCapturePillView: View {
    let state: FeedbackCapturePillState
    var power: () -> Float = { -160 }
    var finish: () -> Void = {}
    var discard: () -> Void = {}
    var open: () -> Void = {}
    var repairPermission: () -> Void = {}
    var copy: (() -> Void)?
    var reduceMotionOverride: Bool?
    /// True under the notch, where the pill stays black so it merges with the cutout.
    var notch = false

    var body: some View {
        FeedbackCapturePillContent(
            state: state,
            power: power,
            finish: finish,
            discard: discard,
            open: open,
            repairPermission: repairPermission,
            copy: copy,
            reduceMotionOverride: reduceMotionOverride,
            notch: notch
        )
    }

    /// Black under the notch so the pill merges with the camera cutout, the named literal
    /// exception in DESIGN.md. Floating, the raised surface of the other floating cards.
    static func surface(notch: Bool) -> Color {
        notch ? .black : MuesliTheme.backgroundRaised
    }
}
