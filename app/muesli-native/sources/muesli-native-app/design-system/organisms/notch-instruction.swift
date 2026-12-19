// ───────────────────────────────────────────────────────────────
// MODULE: Notch Instruction
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The live instruction panel under the notch and its behaviour model. Its working state keeps
// the textSecondary spinner, the latest safe operation summary and a pinned Cancel. Its review
// state leads with "Review needed" and gives Review in app the sole primary action on one
// baseline with Dismiss. A finished outcome that needs no review shows its outcome glyph,
// status and Dismiss instead of the working row.
import AppKit
import CoreGraphics
import Foundation
import SwiftUI

struct NotchLiveInstructionView: View {
    let instruction: String
    let status: String
    let appName: String
    let appIcon: NSImage?
    let accent: Color
    var requiresReview = false
    var outcome: NotchOutcome? = nil
    var toolResults: [NotchToolResult] = []
    var onReview: () -> Void = {}
    let onCollapse: () -> Void
    let onCancel: () -> Void

    /// The control keyboard focus rests on. Working pins Cancel, a finished outcome without
    /// review pins Dismiss, and the review handoff moves it to Review in app so a held Space
    /// from the former Cancel position cannot dismiss the result.
    enum FocusedControl: Hashable {
        case collapse
        case cancel
        case review
    }

    @FocusState private var focusedControl: FocusedControl?
    /// True while the Space key is down. Dismiss stays disabled for as long as a press started
    /// at the former Cancel position is still held, and lifts as soon as the key is released.
    @State private var spaceHeldFromCancel = false
    @State private var spaceMonitor: Any?

    init(instruction: String, status: String, appName: String, appIcon: NSImage?, accent: Color,
         requiresReview: Bool = false, outcome: NotchOutcome? = nil, toolResults: [NotchToolResult] = [],
         onReview: @escaping () -> Void = {}, onCollapse: @escaping () -> Void, onCancel: @escaping () -> Void) {
        self.instruction = instruction
        self.status = status
        self.appName = appName
        self.appIcon = appIcon
        self.accent = accent
        self.requiresReview = requiresReview
        self.outcome = outcome
        self.toolResults = toolResults
        self.onReview = onReview
        self.onCollapse = onCollapse
        self.onCancel = onCancel
    }

    private var showsOutcomeRow: Bool { outcome != nil || requiresReview }

    private var summaryLine: String {
        NotchInstructionLogic.workingSummary(status: status, toolResults: toolResults.map(\.message))
    }

    private var outcomeSummary: String {
        status.isEmpty ? (outcome?.title ?? "") : status
    }

    var body: some View {
        VStack(alignment: .leading, spacing: MuesliTheme.fixed.spacing6) {
            header
            ScrollView {
                Text(instruction)
                    .font(MuesliTheme.fixed.font(size: NotchInstructionMetrics.instructionSize, weight: .medium))
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            MuesliDivider(tone: .surface)
            if showsOutcomeRow {
                if requiresReview {
                    reviewBlock
                } else {
                    outcomeRow
                }
            } else {
                workingRow
                toolResultRows
            }
        }
        .padding(.horizontal, NotchInstructionMetrics.horizontalPadding)
        .padding(.vertical, NotchInstructionMetrics.verticalPadding)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(MuesliTheme.backgroundBase)
        .clipShape(UnevenRoundedRectangle(bottomLeadingRadius: NotchInstructionMetrics.panelRadius,
                                          bottomTrailingRadius: NotchInstructionMetrics.panelRadius))
        .overlay {
            UnevenRoundedRectangle(bottomLeadingRadius: NotchInstructionMetrics.panelRadius,
                                   bottomTrailingRadius: NotchInstructionMetrics.panelRadius)
                .strokeBorder(accent.opacity(NotchInstructionMetrics.accentBorderOpacity),
                              lineWidth: NotchInstructionMetrics.accentBorderWidth)
                .allowsHitTesting(false)
        }
        .font(MuesliTheme.fixed.callout())
        .foregroundStyle(MuesliTheme.textPrimary)
        .tint(accent)
        .preferredColorScheme(.dark)
        // Shared types inside the panel read this to stay at actual size.
        .environment(\.muesliZoomExempt, true)
        .onAppear {
            installSpaceMonitor()
            syncSpaceGuard()
            syncFocus()
        }
        .onDisappear { removeSpaceMonitor() }
        .onChange(of: requiresReview) { _, _ in handOffReviewIfNeeded() }
    }

    private var header: some View {
        HStack(spacing: MuesliTheme.fixed.spacing6) {
            if let appIcon {
                Image(nsImage: appIcon).resizable()
                    .frame(width: NotchInstructionMetrics.appIconSize, height: NotchInstructionMetrics.appIconSize)
            } else {
                MuesliStoredIcon(symbol: "square.and.pencil", size: MuesliTheme.fixed.glyphSmall)
                    .foregroundStyle(MuesliTheme.textSecondary)
            }
            Text(appName.isEmpty ? "Instruction" : appName)
                .font(MuesliTheme.fixed.caption())
                .foregroundStyle(MuesliTheme.textSecondary)
            Spacer()
            Button(action: onCollapse) {
                MuesliIcon(.caretUp, size: MuesliTheme.fixed.glyphSmall)
                    .contentShape(Rectangle())
            }
            .buttonStyle(MuesliQuietFocusButtonStyle())
            .focused($focusedControl, equals: .collapse)
            .accessibilityLabel(NotchInstructionLogic.collapseLabel)
            .help(NotchInstructionLogic.collapseLabel)
        }
    }

    /// Working state: the textSecondary spinner stays legible on black, the latest safe
    /// operation summary sits on one line and Cancel stays pinned beside it.
    private var workingRow: some View {
        HStack(spacing: MuesliTheme.fixed.spacing8) {
            ProgressView()
                .controlSize(.small)
                .tint(MuesliTheme.textSecondary)
                .accessibilityLabel("Processing")
            Text(summaryLine)
                .font(MuesliTheme.fixed.caption())
                .lineLimit(1)
                .truncationMode(.tail)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button(NotchInstructionLogic.cancelTitle, action: onCancel)
                .buttonStyle(.bordered)
                .focused($focusedControl, equals: .cancel)
        }
    }

    /// A finished outcome without review: its outcome glyph, status and Dismiss. It never draws
    /// the working spinner, Cancel or a Review in app action that is not part of this state.
    private var outcomeRow: some View {
        HStack(spacing: MuesliTheme.fixed.spacing8) {
            if let outcome {
                MuesliIcon(outcome == .success ? .checkCircle : .warningCircle,
                           size: MuesliTheme.fixed.glyphSmall, weight: .state)
                    .foregroundStyle(outcomeTint(outcome))
                    .accessibilityHidden(true)
            }
            Text(outcomeSummary)
                .font(MuesliTheme.fixed.caption())
                .lineLimit(2)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button(NotchInstructionLogic.dismissTitle, action: onCancel)
                .buttonStyle(MuesliQuietFocusButtonStyle())
                .focused($focusedControl, equals: .cancel)
        }
    }

    private func outcomeTint(_ outcome: NotchOutcome) -> Color {
        switch outcome {
        case .success: return MuesliTheme.successText
        case .needsInput: return MuesliTheme.warningText
        case .failure: return MuesliTheme.recordingFill
        }
    }

    private var toolResultRows: some View {
        ForEach(toolResults.suffix(3)) { result in
            HStack(alignment: .top, spacing: MuesliTheme.fixed.spacing6) {
                MuesliIcon(result.failed ? .warningCircle : .checkCircle, size: MuesliTheme.fixed.glyphSmall,
                           label: result.failed ? "Tool did not complete" : "Tool response")
                    .foregroundStyle(result.failed ? MuesliTheme.warningText : accent)
                Text(result.message)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .font(MuesliTheme.fixed.font(size: NotchInstructionMetrics.toolResultSize))
            .foregroundStyle(MuesliTheme.textSecondary)
            .frame(minHeight: NotchInstructionMetrics.toolResultMinHeight, alignment: .top)
            .help("Full response available in Dictations")
        }
    }

    /// Review state: the amber warning and "Review needed" lead line, then Dismiss and Review in
    /// app grouped on one baseline with Review in app as the sole primary action. It never
    /// claims the edit was applied.
    private var reviewBlock: some View {
        VStack(alignment: .leading, spacing: MuesliTheme.fixed.spacing8) {
            HStack(spacing: MuesliTheme.fixed.spacing6) {
                MuesliIcon(.warning, size: MuesliTheme.fixed.glyphSmall, weight: .state)
                    .foregroundStyle(MuesliTheme.warningText)
                Text(NotchInstructionLogic.reviewLead)
                    .font(MuesliTheme.fixed.font(size: NotchInstructionMetrics.reviewLeadSize, weight: .semibold))
                    .foregroundStyle(MuesliTheme.warningText)
                Spacer()
            }
            HStack(spacing: MuesliTheme.fixed.spacing12) {
                Spacer(minLength: MuesliTheme.fixed.spacing8)
                Button(NotchInstructionLogic.dismissTitle, action: onCancel)
                    .buttonStyle(MuesliQuietFocusButtonStyle())
                    .focused($focusedControl, equals: .cancel)
                    .disabled(!NotchInstructionLogic.dismissActivationAllowed(heldSpaceFromCancel: spaceHeldFromCancel))
                Button(action: onReview) {
                    HStack(spacing: MuesliTheme.fixed.spacing4) {
                        Text(NotchInstructionLogic.reviewAction)
                        MuesliIcon(.arrowUpRight, size: MuesliTheme.fixed.glyphSmall)
                    }
                }
                .buttonStyle(MuesliReviewPrimaryButtonStyle())
                .focused($focusedControl, equals: .review)
            }
        }
    }

    private func syncFocus() {
        switch NotchInstructionLogic.focusTarget(requiresReview: requiresReview) {
        case .cancel: focusedControl = .cancel
        case .reviewInApp: focusedControl = .review
        }
    }

    private func handOffReviewIfNeeded() {
        guard NotchInstructionLogic.isReviewHandoff(previousRequiresReview: !requiresReview,
                                                     nextRequiresReview: requiresReview) else { return }
        focusedControl = .review
        syncSpaceGuard()
    }

    /// Reads the real Space key state so the guard also covers a press that began before the
    /// view appeared or before this controller saw a key event.
    private func syncSpaceGuard() {
        spaceHeldFromCancel = CGEventSource.keyState(.combinedSessionState,
                                                     key: CGKeyCode(NotchInstructionLogic.spaceKeyCode))
    }

    private func installSpaceMonitor() {
        guard spaceMonitor == nil else { return }
        spaceMonitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .keyUp]) { event in
            guard event.keyCode == NotchInstructionLogic.spaceKeyCode else { return event }
            spaceHeldFromCancel = event.type == .keyDown
            return event
        }
    }

    private func removeSpaceMonitor() {
        if let spaceMonitor {
            NSEvent.removeMonitor(spaceMonitor)
        }
        spaceMonitor = nil
    }
}

/// A quiet button with a visible keyboard focus ring for the notch review and collapse
/// controls. The notch panel draws at actual size, so no window zoom applies.
private struct MuesliQuietFocusButtonStyle: ButtonStyle {
    @Environment(\.isFocused) private var isFocused

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(configuration.isPressed ? MuesliTheme.textSecondary : MuesliTheme.textPrimary)
            .padding(.horizontal, MuesliTheme.fixed.spacing8)
            .frame(minHeight: NotchInstructionMetrics.quietButtonMinHeight)
            .background(configuration.isPressed ? MuesliTheme.surfacePrimary : Color.clear)
            .clipShape(RoundedRectangle(cornerRadius: MuesliTheme.fixed.cornerSmall))
            .overlay {
                if isFocused {
                    RoundedRectangle(cornerRadius: MuesliTheme.fixed.cornerSmall)
                        .strokeBorder(MuesliTheme.accentText, lineWidth: MuesliTheme.fixed.focusRingWidth)
                        .padding(-MuesliTheme.fixed.focusRingGap)
                }
            }
    }
}

/// The one primary treatment of the review state: the Mist fill with dark ink and the arrow
/// glyph. It is a button style so the shared focus ring and disabled state stay consistent.
private struct MuesliReviewPrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(MuesliTheme.fixed.font(size: NotchInstructionMetrics.primaryActionSize, weight: .semibold))
            .foregroundStyle(MuesliTheme.onAccent)
            .padding(.horizontal, MuesliTheme.fixed.spacing12)
            .frame(minHeight: MuesliTheme.fixed.controlHeight)
            .background(MuesliTheme.defaultAccent.opacity(configuration.isPressed ? NotchInstructionMetrics.primaryPressedOpacity : 1))
            .clipShape(RoundedRectangle(cornerRadius: MuesliTheme.fixed.cornerMedium))
    }
}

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
