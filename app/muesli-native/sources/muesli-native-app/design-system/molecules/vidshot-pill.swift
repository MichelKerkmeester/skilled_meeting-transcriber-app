// ───────────────────────────────────────────────────────────────
// MODULE: Vidshot Pill
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The shared feedback pill of the Vidshot capture: a raised capsule whose states are the
// recording timer, the ready-to-copy success and the retained or lost failure. Its state,
// presentation rules, metrics and drawing live here so the molecule owns its implementation.
import Foundation
import SwiftUI

enum FeedbackCapturePillState: Equatable {
    case preparing
    case recording(seconds: Int, deadMicrophone: Bool)
    case processing
    case ready
    case recovered
    case copied(partial: String?)
    case readyToCopy(partial: String?)
    case blocked(permission: String)
    case busy(activity: String)
    case failed(stage: String, message: String, retainedMedia: Bool)

    var isRecording: Bool {
        switch self { case .recording: true; default: false }
    }
    var isComplete: Bool {
        switch self { case .ready, .recovered, .copied, .readyToCopy, .failed: true; default: false }
    }
    var title: String {
        switch self {
        case .preparing: "Preparing Vidshot"
        case .recording(let seconds, _): String(format: "%d:%02d", seconds / 60, seconds % 60)
        case .processing: "Processing"
        case .ready: "Ready"
        case .recovered: "Recovered"
        case .copied(let partial): "Copied" + (partial.map { " · \($0)" } ?? "")
        case .readyToCopy(let partial): "Ready" + (partial.map { " · \($0)" } ?? "")
        case .blocked(let permission): "Vidshot needs \(permission)"
        case .busy(let activity): "\(activity) first"
        case .failed(let stage, let message, _): "\(stage) failed: \(message)"
        }
    }
    /// Whether a failed capture kept its local recording, nil for every other state.
    var failureRetainedMedia: Bool? {
        if case .failed(_, _, let retained) = self { return retained }
        return nil
    }

    /// Whether the recording state reports a confirmed disconnected microphone.
    var isMicrophoneDead: Bool {
        if case .recording(_, let dead) = self { return dead }
        return false
    }

    static func microphoneIsDead(lastSample: Date?, startedAt: Date, now: Date) -> Bool {
        now.timeIntervalSince(lastSample ?? startedAt) >= 0.6
    }
}

enum FeedbackCapturePillLogic {
    enum Tone: Equatable, Sendable {
        case neutral
        case warning
        case recording
    }

    struct Action: Equatable, Sendable {
        enum Kind: Equatable, Sendable {
            case primary
            case secondary
            case quiet
        }

        enum Role: Equatable, Hashable, Sendable {
            case copy
            case open
            case openVidshot
            case discard
            case finish
            case settings
        }

        let label: String
        let role: Role
        let kind: Kind
        let isEnabled: Bool
    }

    struct Presentation: Equatable, Sendable {
        let title: String
        let detail: String?
        let actions: [Action]
        let tone: Tone
        let showsWarningGlyph: Bool
        let showsMicrophoneCue: Bool
    }

    static let savedWithoutTranscriptTitle = "Vidshot saved without transcript"
    static let missingModelDetail = "Transcription model isn't loaded."
    static let openVidshotLabel = "Open Vidshot"
    static let lostTitle = "Vidshot not saved"
    static let lostDetailPrefix = "The recording was not saved."
    static let discardLabel = "Discard"
    static let discardHelp = "Discard Vidshot and delete this recording"
    static let deadMicrophoneCue = "No microphone signal"
    static let finishLabel = "Finish"
    static let copyLabel = "Copy"
    static let openLabel = "Open"
    static let openSettingsLabel = "Open Settings"

    /// True when a failure message names a transcription model that is not loaded.
    static func isMissingModel(_ message: String) -> Bool {
        let lower = message.lowercased()
        guard lower.contains("model") else { return false }
        return lower.contains("not loaded") || lower.contains("isn't loaded") || lower.contains("isn’t loaded")
            || lower.contains("not available")
    }

    /// What survived, first: a retained recording keeps the saved-without-transcript headline and
    /// a lost one reports the loss without promising recovery.
    static func failureHeadline(retainedMedia: Bool) -> String {
        retainedMedia ? savedWithoutTranscriptTitle : lostTitle
    }

    /// The short stage-specific reason. The missing-model retained branch reads the approved
    /// "Transcription model isn't loaded." diagnostic detail itself lives in the opened Vidshot.
    static func failureDetail(stage: String, message: String, retainedMedia: Bool) -> String {
        guard retainedMedia else {
            let reason = message.trimmingCharacters(in: .whitespacesAndNewlines)
            return reason.isEmpty ? "\(lostDetailPrefix) \(stage) failed." : "\(lostDetailPrefix) \(reason)"
        }
        return isMissingModel(message) ? missingModelDetail : message
    }

    /// The controls a failure offers: Open Vidshot only when the local recording is retained,
    /// otherwise no recovery action at all.
    static func failureActions(retainedMedia: Bool) -> [Action] {
        retainedMedia
            ? [Action(label: openVidshotLabel, role: .openVidshot, kind: .primary, isEnabled: true)]
            : []
    }

    /// The ready actions: Copy is the main action whenever a copy callback exists, Open the next.
    /// Copy is dim only for genuine unavailability.
    static func readyActions(copyAvailable: Bool) -> [Action] {
        [
            Action(label: copyLabel, role: .copy, kind: .primary, isEnabled: copyAvailable),
            Action(label: openLabel, role: .open, kind: .secondary, isEnabled: true),
        ]
    }

    /// The pill's presentation for one state. Dismissing or hiding the transient panel never
    /// discards media, and only the explicit Discard control marks the capture for discard.
    static func presentation(for state: FeedbackCapturePillState, copyAvailable: Bool) -> Presentation {
        switch state {
        case .failed(let stage, let message, let retained):
            return Presentation(
                title: failureHeadline(retainedMedia: retained),
                detail: failureDetail(stage: stage, message: message, retainedMedia: retained),
                actions: failureActions(retainedMedia: retained),
                tone: .warning,
                showsWarningGlyph: true,
                showsMicrophoneCue: false
            )
        case .recording(_, let dead):
            return Presentation(
                title: state.title,
                detail: nil,
                actions: [
                    Action(label: discardLabel, role: .discard, kind: .quiet, isEnabled: true),
                    Action(label: finishLabel, role: .finish, kind: .secondary, isEnabled: true),
                ],
                tone: .recording,
                showsWarningGlyph: false,
                showsMicrophoneCue: dead
            )
        case .ready, .recovered, .copied, .readyToCopy:
            return Presentation(
                title: state.title,
                detail: nil,
                actions: readyActions(copyAvailable: copyAvailable),
                tone: .neutral,
                showsWarningGlyph: false,
                showsMicrophoneCue: false
            )
        case .blocked:
            return Presentation(
                title: state.title,
                detail: nil,
                actions: [Action(label: openSettingsLabel, role: .settings, kind: .secondary, isEnabled: true)],
                tone: .neutral,
                showsWarningGlyph: false,
                showsMicrophoneCue: false
            )
        case .preparing, .processing, .busy:
            return Presentation(title: state.title, detail: nil, actions: [], tone: .neutral,
                                showsWarningGlyph: false, showsMicrophoneCue: false)
        }
    }

    /// A quiet microphone keeps the waveform; a confirmed disconnected microphone shows a text
    /// cue beside it so the state never rests on a row of red dots alone.
    static func microphoneCue(dead: Bool) -> String? {
        dead ? deadMicrophoneCue : nil
    }
}

enum FeedbackCapturePillMetrics {
    static let capsuleRadius: CGFloat = 26
    static let horizontalPadding: CGFloat = 14
    static let verticalPadding: CGFloat = 10
    static let spacing: CGFloat = 8
    static let actionSpacing: CGFloat = 10
    static let readyActionGap: CGFloat = 14
    static let detailSpacing: CGFloat = 2
    static let warningGlyph: CGFloat = 18
    static let titleSize: CGFloat = 13
    static let detailSize: CGFloat = 12
    static let actionReservedWidth: CGFloat = 108
    static let actionHeight: CGFloat = 26
    static let failureMinHeight: CGFloat = 67
}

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
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var presentation: FeedbackCapturePillLogic.Presentation {
        FeedbackCapturePillLogic.presentation(for: state, copyAvailable: copy != nil)
    }

    var body: some View {
        HStack(alignment: .center, spacing: FeedbackCapturePillMetrics.spacing) {
            switch state {
            case .preparing, .processing:
                VidshotIcon().frame(width: MuesliTheme.fixed.glyphSmall, height: MuesliTheme.fixed.glyphSmall)
                ProgressView().controlSize(.small)
                titleText(presentation.title)
            case .recording(_, let dead):
                discardButton
                VidshotIcon().frame(width: MuesliTheme.fixed.glyphSmall, height: MuesliTheme.fixed.glyphSmall)
                Circle().fill(MuesliTheme.recording).frame(width: 7, height: 7)
                if let cue = FeedbackCapturePillLogic.microphoneCue(dead: dead) {
                    Text(cue)
                        .font(MuesliTheme.fixed.font(size: FeedbackCapturePillMetrics.detailSize, weight: .medium))
                        .foregroundStyle(MuesliTheme.textPrimary)
                        .accessibilityLabel(cue)
                } else {
                    NotchWaveform(power: power, scrolling: false, reduceMotion: reduceMotionOverride ?? reduceMotion,
                                  accent: RecordingIndicatorPalette.accent)
                        .frame(width: 36, height: 18).accessibilityLabel("Microphone level")
                }
                titleText(presentation.title)
                finishButton
            case .failed:
                failureContent
            case .blocked:
                VidshotIcon().frame(width: MuesliTheme.fixed.glyphSmall, height: MuesliTheme.fixed.glyphSmall)
                titleText(presentation.title)
                actionButton(presentation.actions.first)
            case .ready, .recovered, .copied, .readyToCopy:
                readyContent
            case .busy:
                titleText(presentation.title)
            }
        }
        .font(MuesliTheme.fixed.font(size: FeedbackCapturePillMetrics.detailSize, weight: .medium))
        .foregroundStyle(MuesliTheme.textPrimary)
        .padding(.horizontal, FeedbackCapturePillMetrics.horizontalPadding)
        .padding(.vertical, FeedbackCapturePillMetrics.verticalPadding)
        .frame(minHeight: isFailure ? FeedbackCapturePillMetrics.failureMinHeight : nil)
        .background(FeedbackCapturePillView.surface(notch: notch),
                    in: RoundedRectangle(cornerRadius: FeedbackCapturePillMetrics.capsuleRadius))
        .overlay {
            if !notch {
                RoundedRectangle(cornerRadius: FeedbackCapturePillMetrics.capsuleRadius)
                    .strokeBorder(MuesliTheme.surfaceBorder, lineWidth: 1)
                    .allowsHitTesting(false)
            }
        }
        .environment(\.muesliZoomExempt, true)
    }

    private var isFailure: Bool {
        if case .failed = state { return true }
        return false
    }

    /// The approved failure capsule: an amber warning glyph, the saved-without-transcript
    /// headline over its short reason, and the trailing Open Vidshot primary pill with reserved
    /// width. A lost recording shows no recovery action at all.
    private var failureContent: some View {
        HStack(alignment: .center, spacing: FeedbackCapturePillMetrics.actionSpacing) {
            MuesliIcon(.warning, size: FeedbackCapturePillMetrics.warningGlyph, weight: .state)
                .foregroundStyle(MuesliTheme.warningText)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: FeedbackCapturePillMetrics.detailSpacing) {
                Text(presentation.title)
                    .font(MuesliTheme.fixed.font(size: FeedbackCapturePillMetrics.titleSize, weight: .semibold))
                    .foregroundStyle(MuesliTheme.textPrimary)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
                if let detail = presentation.detail {
                    Text(detail)
                        .font(MuesliTheme.fixed.font(size: FeedbackCapturePillMetrics.detailSize))
                        .foregroundStyle(MuesliTheme.textSecondary)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: FeedbackCapturePillMetrics.actionSpacing)
            ForEach(presentation.actions, id: \.role) { action in
                actionButton(action, reservedWidth: FeedbackCapturePillMetrics.actionReservedWidth)
            }
        }
    }

    /// Ready status on the left, its Copy and Open actions apart by spacing on the right. Copy
    /// is the main action when a copy callback exists and dim only for genuine unavailability.
    private var readyContent: some View {
        HStack(spacing: FeedbackCapturePillMetrics.spacing) {
            VidshotIcon().frame(width: MuesliTheme.fixed.glyphSmall, height: MuesliTheme.fixed.glyphSmall)
            titleText(presentation.title)
            Spacer(minLength: FeedbackCapturePillMetrics.readyActionGap)
            ForEach(presentation.actions, id: \.role) { action in
                actionButton(action)
            }
        }
    }

    private func titleText(_ text: String) -> some View {
        Text(text)
            .font(MuesliTheme.fixed.font(size: FeedbackCapturePillMetrics.detailSize, weight: .medium))
            .fixedSize(horizontal: false, vertical: true)
    }

    @ViewBuilder
    private func actionButton(_ action: FeedbackCapturePillLogic.Action?, reservedWidth: CGFloat? = nil) -> some View {
        if let action {
            let kind: MuesliButtonStyle.Kind = {
                switch action.kind {
                case .primary: return action.isEnabled ? .primary : .secondary
                case .secondary: return .secondary
                case .quiet: return .quiet
                }
            }()
            Button {
                perform(action.role)
            } label: {
                Text(action.label)
                    .font(MuesliTheme.fixed.font(size: FeedbackCapturePillMetrics.detailSize, weight: .medium))
                    .padding(.horizontal, reservedWidth == nil ? 0 : MuesliTheme.fixed.spacing8)
                    .frame(minWidth: reservedWidth, minHeight: FeedbackCapturePillMetrics.actionHeight)
                    .contentShape(Rectangle())
            }
            .disabled(!action.isEnabled)
            .buttonStyle(.muesli(kind, size: .compact, shape: .capsule))
            .accessibilityLabel(action.label)
        }
    }

    private func perform(_ role: FeedbackCapturePillLogic.Action.Role) {
        switch role {
        case .copy: copy?()
        case .open: open()
        case .openVidshot: open()
        case .discard: discard()
        case .finish: finish()
        case .settings: repairPermission()
        }
    }

    /// The recording pill's destructive control, labelled Discard with its consequence in the
    /// help and accessibility text. Hiding the transient pill never discards the capture.
    private var discardButton: some View {
        Button {
            discard()
        } label: {
            HStack(spacing: MuesliTheme.fixed.spacing4) {
                MuesliIcon(.x, size: MuesliTheme.fixed.glyphSmall)
                Text(FeedbackCapturePillLogic.discardLabel)
            }
        }
        .buttonStyle(.muesli(.quiet, size: .compact, shape: .rounded(MuesliTheme.cornerSmall)))
        .accessibilityLabel(FeedbackCapturePillLogic.discardHelp)
        .help(FeedbackCapturePillLogic.discardHelp)
    }

    private var finishButton: some View {
        Button(FeedbackCapturePillLogic.finishLabel, action: finish)
            .buttonStyle(.muesli(.secondary, size: .compact, shape: .capsule))
            .font(MuesliTheme.fixed.font(size: FeedbackCapturePillMetrics.detailSize, weight: .medium))
            .frame(minHeight: FeedbackCapturePillMetrics.actionHeight)
            .accessibilityLabel(FeedbackCapturePillLogic.finishLabel)
    }

    /// Black under the notch so the pill merges with the camera cutout, the named literal
    /// exception in DESIGN.md. Floating, the raised surface of the other floating cards.
    static func surface(notch: Bool) -> Color {
        notch ? .black : MuesliTheme.backgroundRaised
    }
}
