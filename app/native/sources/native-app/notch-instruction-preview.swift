// ───────────────────────────────────────────────────────────────
// MODULE: Notch Instruction Preview
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// Stays at actual size under the main window zoom: lengths here are plain points and theme sizes
// come from `TranscriberTheme.fixed`.
#if DEBUG
import AppKit
import SwiftUI
import TranscriberCore

/// Visual sandbox only: no recording, automation, or approval side effects.
/// Keeping state above the expanded panel preserves instructions when collapsed.
struct NotchInstructionPreview: View {
    let accent: Color
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var mode = "Quill"
    @State private var phase = "Listening"
    @State private var expanded = true
    @State private var response: String?
    @State private var stageHeight: CGFloat = 340

    init(accent: Color, mode: String = "Quill", phase: String = "Listening") {
        self.accent = accent
        _mode = State(initialValue: mode)
        _phase = State(initialValue: phase)
    }

    private var instruction: String {
        mode == "Quill" ? "Make this shorter and more conversational."
            : "Find a time for the design review tomorrow."
    }
    private var modeIcon: String { mode == "Quill" ? "pencil.tip" : "cursorarrow" }

    var body: some View {
        VStack(spacing: TranscriberTheme.fixed.spacing20) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: TranscriberTheme.fixed.spacing4) {
                    Text("Expanded instruction panel").font(TranscriberTheme.fixed.headline())
                    Text(NotchInstructionLogic.sampleCaption)
                        .font(TranscriberTheme.fixed.caption()).foregroundStyle(TranscriberTheme.textSecondary)
                }
                Spacer()
                Button("Done") { dismiss() }
                    .buttonStyle(.transcriber(.quiet, shape: .rounded(TranscriberTheme.fixed.cornerSmall)))
                    .keyboardShortcut(.cancelAction)
            }
            HStack(alignment: .center) {
                // Tinted and compact: a preview option in a toolbar row beside the state trigger.
                HStack(spacing: TranscriberTheme.fixed.spacing8) {
                    Text("Mode").accessibilityHidden(true)
                    TranscriberSegmentedControl(
                        options: ["Quill", "Computer use"],
                        selection: $mode,
                        accessibilityLabel: "Mode",
                        selectedKind: .tinted,
                        size: .compact,
                        title: { $0 }
                    )
                }
                Spacer()
                // The state choices open the app's TranscriberActionPanel as a radio list with the
                // current state checked. The trigger names the state in force.
                TranscriberMenuTrigger(
                    itemID: "notch.preview.state",
                    title: NotchInstructionLogic.previewTriggerTitle(phase),
                    sections: [TranscriberActionSection(id: "preview-states", actions: NotchInstructionLogic.stateChoices.map { state in
                        TranscriberAction(id: state, title: state, symbol: "circle",
                                     mark: state == phase ? .on : .none) {
                            phase = state
                        }
                    }, kind: .radio)],
                    keepsSectionTitles: false,
                    width: 225,
                    help: NotchInstructionLogic.previewTriggerLabel,
                    variant: .list,
                    kind: .secondary
                ) {
                    HStack(spacing: TranscriberTheme.fixed.spacing8) {
                        Text(NotchInstructionLogic.previewTriggerTitle(phase))
                            .font(TranscriberTheme.fixed.captionMedium())
                            .lineLimit(1)
                        Spacer(minLength: 0)
                        TranscriberIcon(.caretDown, size: TranscriberTheme.fixed.glyphSmall)
                    }
                    .padding(.horizontal, TranscriberTheme.fixed.spacing10)
                    .frame(width: NotchInstructionMetrics.previewTriggerWidth,
                           height: TranscriberTheme.fixed.compactControlHeight)
                }
                .accessibilityIdentifier("notch.preview.trigger")
            }
            // The stage keeps its top anchor and shrinks on a short display before the caption
            // or Done can be lost.
            ZStack(alignment: .top) {
                LinearGradient(colors: [Color(white: 0.24), Color(white: 0.12)],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
                VStack(spacing: 0) {
                    HStack(spacing: 0) {
                        Button { expanded.toggle() } label: {
                            TranscriberStoredIcon(symbol: modeIcon, size: TranscriberTheme.fixed.glyphLarge)
                                .frame(width: NotchPreviewMetrics.leftWing, height: NotchPreviewMetrics.barHeight)
                        }.help(expanded ? "Collapse instruction" : "Expand instruction")
                            .accessibilityLabel(expanded ? "Collapse instruction" : "Expand instruction")
                        TranscriberTheme.hardwareBlack.frame(width: NotchPreviewMetrics.cameraWidth, height: NotchPreviewMetrics.barHeight).accessibilityHidden(true)
                        HStack(spacing: TranscriberTheme.fixed.spacing14) {
                            stateIcon
                            Button { expanded.toggle() } label: {
                                TranscriberIcon(expanded ? .caretUp : .caretDown, size: TranscriberTheme.fixed.glyphSmall)
                            }.accessibilityLabel(expanded ? "Collapse instruction" : "Expand instruction")
                        }.frame(width: NotchPreviewMetrics.rightWing, height: NotchPreviewMetrics.barHeight)
                    }
                    .background(TranscriberTheme.hardwareBlack)
                    .clipShape(UnevenRoundedRectangle(bottomLeadingRadius: expanded ? 0 : 12,
                                                      bottomTrailingRadius: expanded ? 0 : 12))
                    if expanded {
                        instructionPanel
                            .transition(.opacity.combined(with: .move(edge: .top)))
                    }
                }
                .foregroundStyle(TranscriberTheme.textPrimary)
                .buttonStyle(.transcriber(.quiet, shape: .rounded(TranscriberTheme.fixed.cornerSmall)))
                .frame(maxWidth: .infinity, alignment: .top)
                .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: expanded)
            }
            .frame(height: stageHeight)
            .clipShape(RoundedRectangle(cornerRadius: TranscriberTheme.fixed.cornerLarge))
            Text(response ?? "The panel stays centered beneath the visible bar. Collapsing it keeps the instruction.")
                .font(TranscriberTheme.fixed.caption()).foregroundStyle(TranscriberTheme.textSecondary)
        }
        .padding(TranscriberTheme.fixed.spacing24).frame(width: NotchPreviewMetrics.pageWidth)
        .frame(maxHeight: .infinity, alignment: .top)
        .background {
            GeometryReader { proxy in
                Color.clear
                    .onAppear { resizeStage(available: proxy.size.height) }
                    .onChange(of: proxy.size.height) { _, newValue in resizeStage(available: newValue) }
            }
        }
        .tint(accent)
        .onChange(of: mode) { _, _ in response = nil }
        .onChange(of: phase) { _, _ in response = nil }
        // The shared segmented switch and button styles read this to stay at actual size.
        .environment(\.transcriberZoomExempt, true)
    }

    private func resizeStage(available: CGFloat) {
        let height = NotchInstructionLogic.previewStageHeight(availableHeight: available)
        if abs(height - stageHeight) > 0.5 { stageHeight = height }
    }

    @ViewBuilder private var stateIcon: some View {
        if phase == "Listening" {
            HStack(spacing: TranscriberTheme.fixed.spacing2) {
                ForEach(0..<9) { index in
                    Capsule().fill(accent)
                        .frame(width: NotchPreviewMetrics.waveBarWidth, height: NotchPreviewMetrics.waveHeights[index])
                }
            }.accessibilityLabel("Listening")
        } else if phase == "Working" {
            ProgressView().controlSize(.small).tint(accent).accessibilityLabel("Processing")
        } else {
            TranscriberIcon(phase == "Complete" ? .record : .chatCircleDots, size: TranscriberTheme.fixed.glyphSmall, weight: phase == "Complete" ? .state : .line, badge: phase == "Complete" ? .none : .warning, label: phase)
                .foregroundStyle(accent)
        }
    }

    private var sampleResults: [NotchToolResult] {
        [
            NotchToolResult(ComputerUseTraceEvent(kind: "tool_result", title: "Tool result", body: "Opened Calendar (already running)", compactSummary: "Opened app", status: "executed")),
            NotchToolResult(ComputerUseTraceEvent(kind: "tool_result", title: "Tool result", body: "Selected tomorrow’s date", compactSummary: "Clicked target", status: "executed"))
        ].compactMap { $0 }
    }

    /// The tool results the working row draws, only while computer use works.
    private var panelResults: [NotchToolResult] {
        mode == "Computer use" && phase == "Working" ? sampleResults : []
    }

    private var panelRequiresReview: Bool { phase == "Needs approval" }

    private var panelOutcome: NotchOutcome? { phase == "Complete" ? .success : nil }

    private var panelStatus: String {
        switch phase {
        case "Needs approval": return mode == "Quill" ? "Replace selected text?" : "Create this event?"
        case "Complete": return ""
        case "Listening": return "Listening…"
        default: return "Working…"
        }
    }

    private var panelWidth: CGFloat { 440 }

    /// The panel height the controller's choice gives this state: review, outcome, then work.
    private var panelHeight: CGFloat {
        if panelRequiresReview {
            return NotchInstructionLayout.reviewHeight(instruction: instruction, status: panelStatus, width: panelWidth)
        }
        if let outcome = panelOutcome {
            return NotchInstructionLayout.outcomeHeight(instruction: instruction,
                                                        status: panelStatus.isEmpty ? outcome.title : panelStatus,
                                                        width: panelWidth)
        }
        return NotchInstructionLayout.workingHeight(instruction: instruction, toolResults: panelResults, width: panelWidth)
    }

    private var instructionPanel: some View {
        // The real panel in every mode and phase, so the sandbox draws what the notch draws
        // rather than a mock of its measures.
        NotchLiveInstructionView(instruction: instruction, status: panelStatus,
            appName: mode == "Quill" ? "Quill" : "Calendar", appIcon: nil, accent: accent,
            requiresReview: panelRequiresReview, outcome: panelOutcome, toolResults: panelResults,
            onReview: { response = "Preview review opened" },
            onCollapse: { expanded = false }, onCancel: { response = "Preview cancelled" })
            .frame(width: panelWidth, height: panelHeight)
    }
}

// MARK: - PREVIEW METRICS
/// The mock of the notch bar in the preview, at actual size.
private enum NotchPreviewMetrics {
    static let leftWing: CGFloat = 110
    static let cameraWidth: CGFloat = 180
    static let rightWing: CGFloat = 78
    static let barHeight: CGFloat = 34
    static let pageWidth: CGFloat = 700
    static let waveBarWidth: CGFloat = 2
    static let waveHeights: [CGFloat] = [5, 9, 14, 19, 15, 10, 16, 8, 4]
}
#endif
