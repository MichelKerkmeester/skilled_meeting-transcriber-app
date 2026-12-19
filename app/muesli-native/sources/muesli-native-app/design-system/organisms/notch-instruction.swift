// ───────────────────────────────────────────────────────────────
// MODULE: Notch Instruction
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The live instruction panel under the notch. Its working state keeps the textSecondary spinner,
// the latest safe operation summary and a pinned Cancel. Its review state leads with "Review
// needed" and gives Review in app the sole primary action on one baseline with Dismiss.
import AppKit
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

    /// The control keyboard focus rests on. Working pins Cancel. The review handoff moves it to
    /// Review in app so a held Space from the former Cancel position cannot dismiss the result.
    enum FocusedControl: Hashable {
        case collapse
        case cancel
        case review
    }

    @FocusState private var focusedControl: FocusedControl?
    @State private var reviewArmed = true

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

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            header
            ScrollView {
                Text(instruction).font(MuesliTheme.fixed.font(size: 13, weight: .medium))
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            MuesliDivider(tone: .surface)
            if requiresReview {
                reviewBlock
            } else {
                workingRow
                toolResultRows
            }
        }
        .padding(.horizontal, 18).padding(.vertical, 10)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(white: 0.055))
        .clipShape(UnevenRoundedRectangle(bottomLeadingRadius: 18, bottomTrailingRadius: 18))
        .overlay {
            UnevenRoundedRectangle(bottomLeadingRadius: 18, bottomTrailingRadius: 18)
                .strokeBorder(accent.opacity(0.5), lineWidth: 0.75).allowsHitTesting(false)
        }
        .font(MuesliTheme.fixed.callout())
        .foregroundStyle(.white).tint(accent).preferredColorScheme(.dark)
        // Shared types inside the panel read this to stay at actual size.
        .environment(\.muesliZoomExempt, true)
        .onAppear { syncFocus() }
        .onChange(of: requiresReview) { _, _ in handOffReviewIfNeeded() }
    }

    private var header: some View {
        HStack(spacing: 6) {
            if let appIcon {
                Image(nsImage: appIcon).resizable().frame(width: 18, height: 18)
            } else {
                MuesliStoredIcon(symbol: "square.and.pencil", size: MuesliTheme.fixed.glyphSmall)
                    .foregroundStyle(.white.opacity(0.65))
            }
            Text(appName.isEmpty ? "Instruction" : appName)
                .font(MuesliTheme.fixed.caption())
                .foregroundStyle(.white.opacity(0.65))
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
        HStack(spacing: 8) {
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

    @ViewBuilder
    private var toolResultRows: some View {
        if !requiresReview && outcome == nil {
            ForEach(toolResults.suffix(3)) { result in
                HStack(alignment: .top, spacing: 6) {
                    MuesliIcon(result.failed ? .warningCircle : .checkCircle, size: MuesliTheme.fixed.glyphSmall,
                               label: result.failed ? "Tool did not complete" : "Tool response")
                        .foregroundStyle(result.failed ? MuesliTheme.warningText : accent)
                    Text(result.message)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .font(MuesliTheme.fixed.font(size: 10))
                .foregroundStyle(.white.opacity(0.75))
                .frame(minHeight: 28, alignment: .top)
                .help("Full response available in Dictations")
            }
        }
    }

    /// Review state: the amber warning and "Review needed" lead line, then Dismiss and Review in
    /// app grouped on one baseline with Review in app as the sole primary action. It never
    /// claims the edit was applied.
    private var reviewBlock: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                MuesliIcon(.warning, size: MuesliTheme.fixed.glyphSmall, weight: .state)
                    .foregroundStyle(MuesliTheme.warningText)
                Text(NotchInstructionLogic.reviewLead)
                    .font(MuesliTheme.fixed.font(size: 13, weight: .semibold))
                    .foregroundStyle(MuesliTheme.warningText)
                Spacer()
            }
            HStack(spacing: 12) {
                Spacer(minLength: 8)
                Button(NotchInstructionLogic.dismissTitle, action: onCancel)
                    .buttonStyle(MuesliQuietFocusButtonStyle())
                    .focused($focusedControl, equals: .cancel)
                    .disabled(!reviewArmed)
                Button(action: onReview) {
                    HStack(spacing: 4) {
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
        switch NotchInstructionLogic.focusTarget(isWorking: !showsOutcomeRow) {
        case .cancel: focusedControl = .cancel
        case .reviewInApp:
            focusedControl = .review
            armReviewAfterHandoff()
        case .collapseTrigger: focusedControl = .collapse
        }
    }

    private func handOffReviewIfNeeded() {
        guard NotchInstructionLogic.isReviewHandoff(previousRequiresReview: !requiresReview,
                                                     nextRequiresReview: requiresReview) else { return }
        focusedControl = .review
        armReviewAfterHandoff()
    }

    /// While the guard is armed, a Space held from the former Cancel position cannot activate
    /// Dismiss. It lifts after a moment so a fresh press still dismisses.
    private func armReviewAfterHandoff() {
        reviewArmed = false
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { reviewArmed = true }
    }
}

/// A quiet button with a visible keyboard focus ring for the notch review and collapse
/// controls. The notch panel draws at actual size, so no window zoom applies.
private struct MuesliQuietFocusButtonStyle: ButtonStyle {
    @Environment(\.isFocused) private var isFocused

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(configuration.isPressed ? MuesliTheme.textSecondary : MuesliTheme.textPrimary)
            .padding(.horizontal, 8)
            .frame(minHeight: 24)
            .background(configuration.isPressed ? MuesliTheme.surfacePrimary : Color.clear)
            .clipShape(RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall))
            .overlay {
                if isFocused {
                    RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall)
                        .strokeBorder(MuesliTheme.accentText, lineWidth: 2)
                        .padding(-2)
                }
            }
    }
}

/// The one primary treatment of the review state: the Mist fill with dark ink and the arrow
/// glyph. It is a button style so the shared focus ring and disabled state stay consistent.
private struct MuesliReviewPrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(MuesliTheme.fixed.font(size: 13, weight: .semibold))
            .foregroundStyle(MuesliTheme.onAccent)
            .padding(.horizontal, 12)
            .frame(minHeight: 28)
            .background(MuesliTheme.defaultAccent.opacity(configuration.isPressed ? 0.85 : 1))
            .clipShape(RoundedRectangle(cornerRadius: MuesliTheme.cornerMedium))
    }
}
