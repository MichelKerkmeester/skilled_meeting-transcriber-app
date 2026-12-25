// ───────────────────────────────────────────────────────────────
// MODULE: Notch Instruction
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The live instruction panel under the notch and its behaviour model. Its working state keeps
// the textSecondary spinner, one status word and a pinned Cancel, with the finished operations
// listed below. Its review state leads with "Review needed", says why, and gives Review in app
// the sole primary action on one baseline with Dismiss. A finished outcome that needs no review shows its outcome glyph,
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

    private var reviewReason: String? {
        NotchInstructionLogic.reviewReason(status: status, instruction: instruction)
    }

    private var outcomeSummary: String {
        status.isEmpty ? (outcome?.title ?? "") : status
    }

    var body: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.fixed.spacing6) {
            header
            request
            TranscriberDivider(tone: .surface)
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
        // One black with the camera housing above, so bar and panel are one shape.
        .background(TranscriberTheme.hardwareBlack)
        .notchPanel(radius: NotchInstructionMetrics.panelRadius, accent: accent)
        // No font here: a button label takes an inherited font over the type of its size.
        .foregroundStyle(TranscriberTheme.textPrimary)
        .tint(accent)
        .preferredColorScheme(.dark)
        // Shared types inside the panel read this to stay at actual size.
        .environment(\.transcriberZoomExempt, true)
        .onAppear {
            installSpaceMonitor()
            syncSpaceGuard()
            syncFocus()
        }
        .onDisappear { removeSpaceMonitor() }
        .onChange(of: requiresReview) { _, _ in handOffReviewIfNeeded() }
    }

    /// The request stands as it is while it fits. A longer one scrolls, and its last lines fade so
    /// the cut reads as more to come.
    private var request: some View {
        ViewThatFits(in: .vertical) {
            NotchInstructionText(instruction: instruction)
                .fixedSize(horizontal: false, vertical: true)
            ScrollView {
                NotchInstructionText(instruction: instruction)
            }
            // The viewport stops on a whole line and the fade over its last line lies inside the
            // panel, so the cut reads as more to come and never as a half glyph line.
            .frame(maxHeight: NotchInstructionLayout.wholeLineRequestMaxHeight)
            .mask {
                VStack(spacing: 0) {
                    Rectangle()
                    LinearGradient(colors: [TranscriberTheme.textPrimary, TranscriberTheme.textPrimary.opacity(0)],
                                   startPoint: .top, endPoint: .bottom)
                        .frame(height: NotchInstructionMetrics.requestFadeHeight)
                }
            }
        }
        .frame(maxHeight: .infinity, alignment: .top)
    }

    private var header: some View {
        HStack(spacing: TranscriberTheme.fixed.spacing6) {
            if let appIcon {
                Image(nsImage: appIcon).resizable()
                    .frame(width: NotchInstructionMetrics.appIconSize, height: NotchInstructionMetrics.appIconSize)
            } else {
                TranscriberStoredIcon(symbol: "square.and.pencil", size: TranscriberTheme.fixed.glyphSmall)
                    .foregroundStyle(TranscriberTheme.textSecondary)
            }
            Text(appName.isEmpty ? "Instruction" : appName)
                .font(TranscriberTheme.fixed.caption())
                .foregroundStyle(TranscriberTheme.textSecondary)
            Spacer()
            Button(action: onCollapse) {
                TranscriberIcon(.caretUp, size: TranscriberTheme.fixed.glyphSmall)
                    .frame(width: TranscriberTheme.fixed.compactControlHeight,
                           height: TranscriberTheme.fixed.compactControlHeight)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.transcriber(.quiet, size: .compact, shape: .rounded(TranscriberTheme.fixed.cornerSmall)))
            .focused($focusedControl, equals: .collapse)
            .accessibilityLabel(NotchInstructionLogic.collapseLabel)
            .help(NotchInstructionLogic.collapseLabel)
        }
    }

    /// Working state: the textSecondary spinner stays legible on black, one status line says
    /// that work goes on and Cancel stays pinned beside it.
    private var workingRow: some View {
        HStack(spacing: TranscriberTheme.fixed.spacing8) {
            ProgressView()
                .transcriberSpinner()
                .tint(TranscriberTheme.textSecondary)
                .accessibilityLabel("Processing")
            Text(summaryLine)
                .font(TranscriberTheme.fixed.caption())
                .lineLimit(1)
                .truncationMode(.tail)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button(action: onCancel) {
                TranscriberButtonLabel(NotchInstructionLogic.cancelTitle, size: .compact)
            }
            .buttonStyle(.transcriber(.secondary, size: .compact))
            .focused($focusedControl, equals: .cancel)
        }
    }

    /// A finished outcome without review: its outcome glyph, status and Dismiss. It never draws
    /// the working spinner, Cancel or a Review in app action that is not part of this state.
    private var outcomeRow: some View {
        HStack(spacing: TranscriberTheme.fixed.spacing8) {
            if let outcome {
                TranscriberIcon(outcome == .success ? .checkCircle : .warningCircle,
                           size: TranscriberTheme.fixed.glyphSmall, weight: .state)
                    .foregroundStyle(outcomeTint(outcome))
                    .accessibilityHidden(true)
            }
            Text(outcomeSummary)
                .font(TranscriberTheme.fixed.caption())
                .lineLimit(2)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button(action: onCancel) {
                TranscriberButtonLabel(NotchInstructionLogic.dismissTitle, size: .compact)
            }
            .buttonStyle(.transcriber(.quiet, size: .compact))
            .focused($focusedControl, equals: .cancel)
        }
    }

    private func outcomeTint(_ outcome: NotchOutcome) -> Color {
        switch outcome {
        case .success: return TranscriberTheme.successText
        case .needsInput: return TranscriberTheme.warningText
        case .failure: return TranscriberTheme.recordingFill
        }
    }

    private var toolResultRows: some View {
        ForEach(toolResults.suffix(3)) { result in
            NotchToolResultRow(result: result, accent: accent)
        }
    }

    /// Review state: the amber warning and "Review needed" lead line, the reason the outcome gave,
    /// then Dismiss and Review in app grouped on one baseline with Review in app as the sole
    /// primary action. It never claims the edit was applied.
    private var reviewBlock: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.fixed.spacing8) {
            HStack(spacing: TranscriberTheme.fixed.spacing6) {
                TranscriberIcon(.warning, size: TranscriberTheme.fixed.glyphSmall, weight: .state)
                    .foregroundStyle(TranscriberTheme.warningText)
                Text(NotchInstructionLogic.reviewLead)
                    .font(TranscriberTheme.fixed.font(size: NotchInstructionMetrics.reviewLeadSize, weight: .semibold))
                    .foregroundStyle(TranscriberTheme.warningText)
                Spacer()
            }
            if let reviewReason {
                NotchReviewReasonText(reason: reviewReason)
            }
            HStack(spacing: TranscriberTheme.fixed.spacing12) {
                Spacer(minLength: TranscriberTheme.fixed.spacing8)
                Button(action: onCancel) {
                    TranscriberButtonLabel(NotchInstructionLogic.dismissTitle, size: .compact)
                }
                .buttonStyle(.transcriber(.quiet, size: .compact))
                // Dismiss is a quiet word beside the one bright filled action, as the Quill
                // footer inks its quiet actions.
                .foregroundStyle(TranscriberTheme.textSecondary)
                .focused($focusedControl, equals: .cancel)
                .disabled(!NotchInstructionLogic.dismissActivationAllowed(heldSpaceFromCancel: spaceHeldFromCancel))
                Button(action: onReview) {
                    TranscriberButtonLabel(NotchInstructionLogic.reviewAction, trailing: .arrowUpRight)
                }
                .buttonStyle(.transcriber(.primary, size: .regular))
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

/// The request under the header. The panel measures the same text it draws, so its height follows
/// the words.
private struct NotchInstructionText: View {
    let instruction: String

    var body: some View {
        Text(instruction)
            .font(TranscriberTheme.fixed.font(size: NotchInstructionMetrics.instructionSize, weight: .medium))
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// One finished operation under the working row. The panel measures the same row it draws.
private struct NotchToolResultRow: View {
    let result: NotchToolResult
    let accent: Color

    var body: some View {
        HStack(alignment: .top, spacing: TranscriberTheme.fixed.spacing8) {
            TranscriberIcon(result.failed ? .warningCircle : .checkCircle, size: TranscriberTheme.fixed.glyphSmall,
                            label: result.failed ? "Tool did not complete" : "Tool response")
                .foregroundStyle(result.failed ? TranscriberTheme.warningText : accent)
                // The spinner's width, so these words and the status word above start on one line.
                .frame(width: TranscriberSpinnerMetrics.side)
            Text(result.message)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .font(TranscriberTheme.fixed.font(size: NotchInstructionMetrics.toolResultSize))
        .foregroundStyle(TranscriberTheme.textSecondary)
        // The words stand in the middle of their row, so the panel does not end in an empty band.
        .frame(minHeight: NotchInstructionMetrics.toolResultMinHeight, alignment: .leading)
        .help("Full response available in Dictations")
    }
}

/// The edge of a panel that hangs from the camera: its sides and its round bottom, and no line at
/// the top, where the black runs on into the bar.
struct NotchPanelEdge: Shape {
    let radius: CGFloat

    func path(in rect: CGRect) -> Path {
        // Half a hairline inside, so the clip leaves the whole line.
        let box = rect.insetBy(dx: NotchInstructionMetrics.accentBorderWidth / 2,
                               dy: NotchInstructionMetrics.accentBorderWidth / 2)
        var path = Path()
        path.move(to: CGPoint(x: box.minX, y: rect.minY))
        path.addArc(tangent1End: CGPoint(x: box.minX, y: box.maxY),
                    tangent2End: CGPoint(x: box.maxX, y: box.maxY), radius: radius)
        path.addArc(tangent1End: CGPoint(x: box.maxX, y: box.maxY),
                    tangent2End: CGPoint(x: box.maxX, y: rect.minY), radius: radius)
        path.addLine(to: CGPoint(x: box.maxX, y: rect.minY))
        return path
    }
}

extension View {
    /// The shape and edge of a panel that hangs from the camera. Every such panel takes both
    /// from here, so the family reads as one, and only its corner radius is its own.
    func notchPanel(radius: CGFloat, accent: Color) -> some View {
        clipShape(UnevenRoundedRectangle(bottomLeadingRadius: radius, bottomTrailingRadius: radius))
            .overlay {
                NotchPanelEdge(radius: radius)
                    .stroke(accent.opacity(NotchInstructionMetrics.accentBorderOpacity),
                            lineWidth: NotchInstructionMetrics.accentBorderWidth)
                    .allowsHitTesting(false)
            }
    }
}

/// Why the review is needed, in two lines at most with the full text in the tooltip.
private struct NotchReviewReasonText: View {
    let reason: String

    var body: some View {
        Text(reason)
            .font(TranscriberTheme.fixed.caption())
            .foregroundStyle(TranscriberTheme.textSecondary)
            .lineLimit(NotchInstructionMetrics.reviewReasonLines)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .help(reason)
    }
}

/// The height of the live panel in every state. It follows the request and what stands under it, so
/// no line is cut and no empty band is left, and a long request scrolls once it reaches its limit.
@MainActor
enum NotchInstructionLayout {
    static func reviewHeight(instruction: String, status: String, width: CGFloat) -> CGFloat {
        let textWidth = max(1, width - 2 * NotchInstructionMetrics.horizontalPadding)
        let reason = NotchInstructionLogic.reviewReason(status: status, instruction: instruction)
        return reviewHeight(
            instructionHeight: fittedHeight(NotchInstructionText(instruction: instruction), width: textWidth),
            reasonHeight: reason.map { fittedHeight(NotchReviewReasonText(reason: $0), width: textWidth) } ?? 0)
    }

    /// The fixed parts around the two texts: the padding, the header, the divider, the lead line,
    /// the actions and the gaps between them.
    static func reviewHeight(instructionHeight: CGFloat, reasonHeight: CGFloat) -> CGFloat {
        let blockGap = TranscriberTheme.fixed.spacing8
        let block = NotchInstructionMetrics.reviewLeadHeight + blockGap + TranscriberTheme.fixed.controlHeight
        return ceil(chrome(instructionHeight: instructionHeight) + block
            + (reasonHeight > 0 ? reasonHeight + blockGap : 0))
    }

    /// The working state: the spinner row and the finished operations under it.
    static func workingHeight(instruction: String, toolResults: [NotchToolResult], width: CGFloat) -> CGFloat {
        let textWidth = max(1, width - 2 * NotchInstructionMetrics.horizontalPadding)
        return workingHeight(
            instructionHeight: fittedHeight(NotchInstructionText(instruction: instruction), width: textWidth),
            resultHeights: toolResults.suffix(3).map {
                fittedHeight(NotchToolResultRow(result: $0, accent: TranscriberTheme.textPrimary), width: textWidth)
            })
    }

    static func workingHeight(instructionHeight: CGFloat, resultHeights: [CGFloat]) -> CGFloat {
        let rows = resultHeights.reduce(0) {
            $0 + TranscriberTheme.fixed.spacing6 + max($1, NotchInstructionMetrics.toolResultMinHeight)
        }
        return ceil(chrome(instructionHeight: instructionHeight) + TranscriberTheme.fixed.compactControlHeight + rows)
    }

    /// A finished outcome without review: its status in two lines at most beside Dismiss.
    static func outcomeHeight(instruction: String, status: String, width: CGFloat) -> CGFloat {
        let textWidth = max(1, width - 2 * NotchInstructionMetrics.horizontalPadding)
        let summary = Text(status).font(TranscriberTheme.fixed.caption()).lineLimit(2)
        return ceil(chrome(instructionHeight: fittedHeight(NotchInstructionText(instruction: instruction), width: textWidth))
            + max(TranscriberTheme.fixed.compactControlHeight,
                  fittedHeight(summary, width: max(1, textWidth - NotchInstructionMetrics.outcomeTrailingWidth))))
    }

    /// The padding, the header, the request, the divider and the gaps between them.
    private static func chrome(instructionHeight: CGFloat) -> CGFloat {
        let gap = TranscriberTheme.fixed.spacing6
        return 2 * NotchInstructionMetrics.verticalPadding
            + TranscriberTheme.fixed.compactControlHeight + gap
            + clippedRequestHeight(instructionHeight)
            + gap + TranscriberTheme.fixed.hairline + gap
    }

    /// The height of one line of the request, measured from the same text the panel draws, so a
    /// clip can fall between two lines and never through a glyph.
    static var requestLineHeight: CGFloat {
        max(1, fittedHeight(NotchInstructionText(instruction: "Ag"), width: 1_000))
    }

    /// The most the request viewport takes: whole lines within the maximum.
    static var wholeLineRequestMaxHeight: CGFloat {
        let line = requestLineHeight
        return max(line, floor(NotchInstructionMetrics.instructionMaxHeight / line) * line)
    }

    /// The request height the panel allots: the fitted height, capped at whole lines within the
    /// maximum, so a scrolling request is cut between two lines.
    static func clippedRequestHeight(_ instructionHeight: CGFloat) -> CGFloat {
        min(instructionHeight, wholeLineRequestMaxHeight)
    }

    private static func fittedHeight(_ text: some View, width: CGFloat) -> CGFloat {
        let measure = NSHostingView(rootView: text.frame(width: width).fixedSize(horizontal: false, vertical: true))
        return ceil(measure.fittingSize.height)
    }
}

enum NotchInstructionLogic {
    /// The approved Review board sizing: a 420 by 184 surface around a 152 point panel. The
    /// panel width is the instruction width of the live notch, which the galleries read from
    /// NotchInstructionMetrics. The rendered review state keeps these surface and height values.
    static let reviewSurfaceWidth: CGFloat = 420
    static let reviewSurfaceHeight: CGFloat = 184
    static let reviewPanelHeight: CGFloat = 152

    static let reviewLead = "Review needed"
    static let reviewAction = "Review in app"
    static let workingStatus = "Working"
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

    /// The line beside the spinner. Finished operations are listed below it with their check, so
    /// the line only says that work goes on. Without a list it keeps the status it was given.
    static func workingSummary(status: String, toolResults: [String]) -> String {
        let listsResults = toolResults.contains { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        return listsResults ? workingStatus : status
    }

    /// The reason under the lead line, or nil when it would repeat the lead or the request that
    /// already stands in the panel.
    static func reviewReason(status: String, instruction: String) -> String? {
        let reason = status.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !reason.isEmpty, reason != reviewLead,
              reason != instruction.trimmingCharacters(in: .whitespacesAndNewlines) else { return nil }
        return reason
    }

    /// The stage shrinks on a short display before the caption or Done is lost: the caption and
    /// Done reserve their height first and the stage takes what is left, down to its minimum.
    static func previewStageHeight(availableHeight: CGFloat, ideal: CGFloat = 340, reserved: CGFloat = 176, minimum: CGFloat = 140) -> CGFloat {
        min(ideal, max(minimum, availableHeight - reserved))
    }

    /// "Preview state: Listening", so the trigger says which state is drawn.
    static func previewTriggerTitle(_ state: String) -> String { "\(previewTriggerLabel): \(state)" }

    /// The menu mark of the preview state choices: the current state is checked.
    static func checkedStateIndex(_ state: String) -> Int? {
        stateChoices.firstIndex(of: state)
    }
}

/// The component metrics of the actual-size notch live instruction panel.
enum NotchInstructionMetrics {
    /// The width the controller gives the panel under the cutout, before the screen clamp.
    static let instructionWidth: CGFloat = 440
    static let horizontalPadding: CGFloat = 18
    static let verticalPadding: CGFloat = 10
    static let panelRadius: CGFloat = 18
    static let accentBorderWidth: CGFloat = 0.75
    static let accentBorderOpacity: Double = 0.5
    static let appIconSize: CGFloat = 18
    static let instructionSize: CGFloat = 13
    static let toolResultSize: CGFloat = 12
    static let toolResultMinHeight: CGFloat = 28
    static let reviewLeadSize: CGFloat = 13
    /// The line of the lead: its 14 point glyph and 13 point words share 16 points.
    static let reviewLeadHeight: CGFloat = 16
    static let reviewReasonLines = 2
    /// Four lines of the request. A longer one scrolls.
    static let instructionMaxHeight: CGFloat = 64
    /// The fade over the last line of a request that scrolls.
    static let requestFadeHeight = TranscriberTheme.fixed.spacing12
    /// What the outcome glyph, Dismiss and their gaps take beside the status.
    static let outcomeTrailingWidth: CGFloat = 100
    /// Wide enough for the longest state name of the debug preview.
    static let previewTriggerWidth: CGFloat = 212
}
