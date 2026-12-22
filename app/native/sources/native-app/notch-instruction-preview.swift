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
    @State private var showContext = false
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
                Button("Done") { dismiss() }.keyboardShortcut(.cancelAction)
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
                // current state checked, under the visible "Preview state" trigger label.
                TranscriberMenuTrigger(
                    itemID: "notch.preview.state",
                    title: NotchInstructionLogic.previewTriggerLabel,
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
                        Text(NotchInstructionLogic.previewTriggerLabel)
                        Spacer()
                        TranscriberIcon(.caretDown, size: TranscriberTheme.fixed.glyphSmall)
                    }
                    .frame(width: 190)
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
                                .frame(width: 110, height: 34)
                        }.help(expanded ? "Collapse instruction" : "Expand instruction")
                            .accessibilityLabel(expanded ? "Collapse instruction" : "Expand instruction")
                        Color.black.frame(width: 180, height: 34).accessibilityHidden(true)
                        HStack(spacing: 14) {
                            stateIcon
                            Button { expanded.toggle() } label: {
                                TranscriberIcon(expanded ? .caretUp : .caretDown, size: TranscriberTheme.fixed.glyphSmall)
                            }.accessibilityLabel(expanded ? "Collapse instruction" : "Expand instruction")
                        }.frame(width: 78, height: 34)
                    }
                    .background(.black)
                    .clipShape(UnevenRoundedRectangle(bottomLeadingRadius: expanded ? 0 : 12,
                                                      bottomTrailingRadius: expanded ? 0 : 12))
                    if expanded {
                        instructionPanel
                            .transition(.opacity.combined(with: .move(edge: .top)))
                    }
                }
                .foregroundStyle(.white)
                .buttonStyle(.plain)
                .frame(maxWidth: .infinity, alignment: .top)
                .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: expanded)
            }
            .frame(height: stageHeight)
            .clipShape(RoundedRectangle(cornerRadius: TranscriberTheme.fixed.cornerLarge))
            Text("The panel stays centered beneath the visible bar. Collapsing it keeps the instruction.")
                .font(TranscriberTheme.fixed.caption()).foregroundStyle(TranscriberTheme.textSecondary)
        }
        .padding(TranscriberTheme.fixed.spacing24).frame(width: 700)
        .frame(maxHeight: .infinity, alignment: .top)
        .background {
            GeometryReader { proxy in
                Color.clear
                    .onAppear { resizeStage(available: proxy.size.height) }
                    .onChange(of: proxy.size.height) { _, newValue in resizeStage(available: newValue) }
            }
        }
        .tint(accent)
        .onChange(of: mode) { _, _ in response = nil; showContext = false }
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
            HStack(spacing: 2) {
                ForEach(0..<9) { index in
                    Capsule().fill(accent)
                        .frame(width: 2, height: [5.0, 9, 14, 19, 15, 10, 16, 8, 4][index])
                }
            }.accessibilityLabel("Listening")
        } else if phase == "Working" {
            ProgressView().controlSize(.small).tint(accent).accessibilityLabel("Processing")
        } else {
            TranscriberIcon(phase == "Complete" ? .record : .chatCircleDots, size: TranscriberTheme.fixed.glyphSmall, weight: phase == "Complete" ? .state : .line, badge: phase == "Complete" ? .none : .warning, label: phase)
                .foregroundStyle(accent)
        }
    }

    @ViewBuilder private var instructionPanel: some View {
        if mode == "Computer use", phase == "Working" {
            NotchLiveInstructionView(instruction: instruction, status: "Working…",
                appName: "Calendar", appIcon: nil, accent: accent,
                toolResults: [
                    NotchToolResult(ComputerUseTraceEvent(kind: "tool_result", title: "Tool result", body: "Opened Calendar (already running)", compactSummary: "Opened app", status: "executed")),
                    NotchToolResult(ComputerUseTraceEvent(kind: "tool_result", title: "Tool result", body: "Selected tomorrow’s date", compactSummary: "Clicked target", status: "executed"))
                ].compactMap { $0 },
                onCollapse: { expanded = false }, onCancel: { response = "Preview cancelled" })
                .frame(width: 440, height: 160)
        } else {
            instructionDetails
        }
    }

    private var instructionDetails: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(instruction).font(TranscriberTheme.fixed.font(size: 17, weight: .medium))
                .textSelection(.enabled).fixedSize(horizontal: false, vertical: true)
            if mode == "Quill" {
                DisclosureGroup("Selected text", isExpanded: $showContext) {
                    Text("We would like to arrange a review of the updated design tomorrow, if you have time.")
                        .font(TranscriberTheme.fixed.callout()).foregroundStyle(.white.opacity(0.65)).padding(.top, 8)
                }.font(TranscriberTheme.fixed.callout()).tint(accent)
            } else {
                TranscriberDivider(tone: .surface)
                HStack(spacing: 10) {
                    if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.iCal") {
                        Image(nsImage: NSWorkspace.shared.icon(forFile: url.path))
                            .resizable().frame(width: 24, height: 24)
                    } else { TranscriberIcon(.calendarBlank, size: TranscriberTheme.fixed.glyphMedium).foregroundStyle(accent) }
                    Text("Opening Calendar").font(TranscriberTheme.fixed.callout())
                }
            }
            if phase == "Needs approval" {
                TranscriberDivider(tone: .surface)
                HStack {
                    TranscriberIcon(.chatCircleDots, size: TranscriberTheme.fixed.glyphMedium, badge: .warning).foregroundStyle(accent)
                    Text(response ?? (mode == "Quill" ? "Replace selected text?" : "Create this event?"))
                        .font(TranscriberTheme.fixed.callout())
                    Spacer()
                    Button("Cancel") { response = "Preview cancelled" }
                        .buttonStyle(.bordered)
                    Button("Allow") { response = "Preview allowed" }
                        .buttonStyle(.borderedProminent).tint(accent)
                }
                Text("Preview only — these buttons do not authorize real actions.")
                    .font(TranscriberTheme.fixed.metadata()).foregroundStyle(.white.opacity(0.55))
            }
        }
        .padding(20).frame(width: 440, alignment: .leading)
        .background(Color(white: 0.055))
        .clipShape(UnevenRoundedRectangle(bottomLeadingRadius: 18, bottomTrailingRadius: 18))
        .overlay {
            UnevenRoundedRectangle(bottomLeadingRadius: 18, bottomTrailingRadius: 18)
                .strokeBorder(accent.opacity(0.35), lineWidth: 0.7).allowsHitTesting(false)
        }
    }
}
#endif
