// ───────────────────────────────────────────────────────────────
// MODULE: Feedback Capture Pill View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// Stays at actual size under the main window zoom: lengths here are plain points and theme sizes
// come from `MuesliTheme.fixed`. The pill content draws every Vidshot state from the shared
// logic model; the design-system entry point hosts it.
import SwiftUI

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

struct FeedbackCapturePillContent: View {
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
}
