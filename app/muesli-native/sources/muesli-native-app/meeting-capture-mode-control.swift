// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Capture Mode Control
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The live switch state of the capture mode control, between the click and the engine's answer.
// The shared control, its copy rules and its segment button live in
// design-system/molecules/muesli-capture-mode-switch.swift.
import MuesliCore
import SwiftUI

// MARK: - 3. LIVE SWITCH STATE
/// A switch of the live meeting, between the click and the engine's answer. The engine applies
/// a switch asynchronously and may refuse it, for example when call audio cannot start; a
/// refusal leaves the meeting in its old mode, and this state names that so the control can say
/// it. The mode itself always comes from the engine, so a refused switch reads back the old one.
struct MeetingCaptureModeSwitchState: Equatable {
    /// The mode asked for while the engine works on it.
    private(set) var pending: MeetingCaptureMode?
    /// The mode the engine last refused, shown until the next request or until it times out.
    private(set) var refused: MeetingCaptureMode?

    var isSwitching: Bool { pending != nil }

    /// What the control shows: the confirmed mode the engine reports. A pending request is
    /// named by the notice instead, so the selector keeps reading the actual recording source
    /// until the switch succeeds.
    func displayed(active: MeetingCaptureMode?) -> MeetingCaptureMode? {
        active
    }

    /// Starts a switch. False when nothing records, a switch is already running or the meeting
    /// already records in that mode, so the caller sends nothing to the engine.
    mutating func request(_ mode: MeetingCaptureMode, active: MeetingCaptureMode?) -> Bool {
        guard let active, pending == nil, mode != active else { return false }
        pending = mode
        refused = nil
        return true
    }

    /// The engine's answer. A refusal keeps the asked-for mode as the notice.
    mutating func finish(applied: Bool) {
        if !applied { refused = pending }
        pending = nil
    }

    mutating func clearNotice() {
        refused = nil
    }

    /// Retry repeats the failed request once, clearing the notice and asking for the mode that
    /// was refused. Returns false when there is nothing to retry or nothing records.
    mutating func retry(active: MeetingCaptureMode?) -> Bool {
        guard let target = refused else { return false }
        refused = nil
        return request(target, active: active)
    }

    /// "Couldn't switch to Live meeting" after a refusal, nil otherwise.
    var notice: String? {
        refused.map { "Couldn't switch to \($0.label)" }
    }

    func presentation(active: MeetingCaptureMode?) -> MeetingCaptureModePresentation {
        let shown = displayed(active: active)
        return MeetingCaptureModePresentation(
            mode: shown, isSwitching: isSwitching, notice: active == nil ? nil : notice,
            requestedMode: pending, trailingDetail: shown.map(MeetingCaptureModeControl.sourceDetail(for:)),
            retryMode: active == nil ? nil : refused)
    }
}

/// What the live surfaces draw: the confirmed mode, whether a switch is in flight, the refusal
/// notice and the Retry path beside the source line the mode records.
struct MeetingCaptureModePresentation: Equatable {
    var mode: MeetingCaptureMode?
    var isSwitching = false
    var notice: String?
    var requestedMode: MeetingCaptureMode? = nil
    var trailingDetail: String? = nil
    var retryMode: MeetingCaptureMode? = nil

    /// The title of the pending progress notice: "Switching to Live meeting…".
    var pendingTitle: String {
        "Switching to \(requestedMode?.label ?? mode?.toggled.label ?? MeetingCaptureMode.call.label)…"
    }

    /// The message under the pending title: "Waiting for call audio.".
    var pendingMessage: String { MeetingCaptureModeControl.pendingMessage }

    /// The refusal message under the failed request title: "Call audio is off.".
    var refusalMessage: String? { notice == nil ? nil : MeetingCaptureModeControl.refusalMessage }

    /// Whether a Retry action is offered for this refusal.
    var canRetry: Bool { notice != nil && retryMode != nil }
}
