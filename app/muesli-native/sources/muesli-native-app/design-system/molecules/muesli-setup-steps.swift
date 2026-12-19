// ───────────────────────────────────────────────────────────────
// MODULE: Muesli Setup Steps
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

// MARK: - 1. STEP MODEL
enum MuesliSetupStep: Int, CaseIterable, Hashable, Sendable {
    case welcome = 0
    case model = 1
    case shortcut = 2
    case permissions = 3
    case meetings = 4
    case dictationTest = 5
    case finish = 6

    var title: String {
        switch self {
        case .welcome: return "Welcome"
        case .model: return "Speech model"
        case .shortcut: return "Shortcut"
        case .permissions: return "Permissions"
        case .meetings: return "Meetings"
        case .dictationTest: return "Try it"
        case .finish: return "Finish"
        }
    }
}

enum MuesliSetupStepStatus: Equatable {
    case completed
    case current
    case upcoming
}

/// The rail state for one use case: the active steps in reading order and the step on screen.
struct MuesliSetupStepsModel: Equatable {
    let activeSteps: [MuesliSetupStep]
    let currentStep: MuesliSetupStep

    var countLabel: String {
        MuesliSetupStepsLogic.countLabel(activeSteps: activeSteps, currentStep: currentStep)
    }

    func status(for step: MuesliSetupStep) -> MuesliSetupStepStatus {
        MuesliSetupStepsLogic.status(of: step, activeSteps: activeSteps, currentStep: currentStep)
    }

    func number(for step: MuesliSetupStep) -> Int? {
        activeSteps.firstIndex(of: step).map { $0 + 1 }
    }
}

/// Resolution rules kept free of views so every use case and the shared Permissions and
/// Meetings pair can be proven without a window.
enum MuesliSetupStepsLogic {
    static let railWidth: CGFloat = 195
    static let railHairlineWidth: CGFloat = 1
    static let sharedCurrentPair: [MuesliSetupStep] = [.permissions, .meetings]

    static func sharedCurrentSteps(
        activeSteps: [MuesliSetupStep],
        currentStep: MuesliSetupStep
    ) -> [MuesliSetupStep] {
        let pair = sharedCurrentPair.filter { activeSteps.contains($0) }
        if pair.count == 2, pair.contains(currentStep) { return pair }
        return [currentStep]
    }

    static func status(
        of step: MuesliSetupStep,
        activeSteps: [MuesliSetupStep],
        currentStep: MuesliSetupStep
    ) -> MuesliSetupStepStatus {
        guard let index = activeSteps.firstIndex(of: step) else { return .upcoming }
        let current = sharedCurrentSteps(activeSteps: activeSteps, currentStep: currentStep)
        if current.contains(step) { return .current }
        let currentIndex = current.compactMap { activeSteps.firstIndex(of: $0) }.min() ?? 0
        return index < currentIndex ? .completed : .upcoming
    }

    static func countLabel(activeSteps: [MuesliSetupStep], currentStep: MuesliSetupStep) -> String {
        let total = max(activeSteps.count, 1)
        let current = sharedCurrentSteps(activeSteps: activeSteps, currentStep: currentStep)
        let indices = current.compactMap { activeSteps.firstIndex(of: $0) }
        guard let first = indices.min(), let last = indices.max() else { return "1 of \(total)" }
        if first == last { return "\(first + 1) of \(total)" }
        return "\(first + 1)–\(last + 1) of \(total)"
    }

    static func statusWord(_ status: MuesliSetupStepStatus) -> String {
        switch status {
        case .completed: return "Completed"
        case .current: return "Current"
        case .upcoming: return "Upcoming"
        }
    }
}

// MARK: - 2. SETUP STEPS RAIL
/// The left Setup rail of the onboarding window: brand mark and wordmark, setup count, the
/// active steps with completion marks and the persistent privacy promise at the foot.
struct MuesliSetupSteps: View {
    let model: MuesliSetupStepsModel

    enum Metrics {
        static let brandTopPadding: CGFloat = 24
        static let brandSidePadding: CGFloat = 16
        static let brandSpacing: CGFloat = 10
        static let brandMarkSize: CGFloat = 28
        static let brandTitleSize: CGFloat = 15
        static let brandTitleLineHeight: CGFloat = 21
        static let brandToSetupSpacing: CGFloat = 48
        static let setupSidePadding: CGFloat = 20
        static let setupBottomPadding: CGFloat = 12
        static let headerLabelSize: CGFloat = 12
        static let headerCountSize: CGFloat = 12
        static let rowHeight: CGFloat = 40
        static let rowSideMargin: CGFloat = 8
        static let rowVerticalMargin: CGFloat = 2
        static let rowHorizontalPadding: CGFloat = 12
        static let rowIndicatorSize: CGFloat = 20
        static let rowIndicatorNumberSize: CGFloat = 11
        static let rowIndicatorCheckSize: CGFloat = 14
        static let rowSpacing: CGFloat = 12
        static let rowLabelSize: CGFloat = 13
        static let privacySpacing: CGFloat = 6
        static let privacyTopPadding: CGFloat = 16
        static let privacyBottomPadding: CGFloat = 24
        static let privacyTitleSize: CGFloat = 12
        static let privacyBodySize: CGFloat = 12
        static let privacyLineHeight: CGFloat = 18
        static let lockGlyphSize: CGFloat = 16
        static let lockSpacing: CGFloat = 8
        static let brandMarkSideRatio: CGFloat = 0.72
        static let brandMarkCornerRatio: CGFloat = 0.18
        static let brandBarSpacingRatio: CGFloat = 0.06
        static let brandBarWidthRatio: CGFloat = 0.065
        static let brandBarReferenceHeight: CGFloat = 28
    }

    var body: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 0) {
                brandRow
                Color.clear.frame(height: rem(Metrics.brandToSetupSpacing))
                setupHeader
                ForEach(Array(model.activeSteps.enumerated()), id: \.element) { index, step in
                    stepRow(step, number: index + 1)
                }
                Spacer(minLength: 0)
                privacyBlock
            }
            .frame(width: rem(MuesliSetupStepsLogic.railWidth), alignment: .leading)
            Rectangle()
                .fill(MuesliTheme.listHairline)
                .frame(width: MuesliTheme.hairline)
                .accessibilityHidden(true)
        }
        .frame(width: rem(MuesliSetupStepsLogic.railWidth + MuesliSetupStepsLogic.railHairlineWidth))
        .frame(maxHeight: .infinity, alignment: .top)
        .background(MuesliTheme.backgroundBase)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Setup steps")
    }

    private var brandRow: some View {
        HStack(alignment: .center, spacing: rem(Metrics.brandSpacing)) {
            SetupStepsBrandMark()
                .frame(width: rem(Metrics.brandMarkSize), height: rem(Metrics.brandMarkSize))
                .accessibilityHidden(true)
            Text("Transcriber")
                .font(MuesliTheme.font(size: Metrics.brandTitleSize, weight: .semibold))
                .foregroundStyle(MuesliTheme.textPrimary)
                .frame(height: rem(Metrics.brandTitleLineHeight))
        }
        .padding(.top, MuesliTheme.spacing24)
        .padding(.horizontal, rem(Metrics.brandSidePadding))
    }

    private var setupHeader: some View {
        HStack(spacing: MuesliTheme.spacing8) {
            Text("Setup")
                .font(MuesliTheme.font(size: Metrics.headerLabelSize, weight: .semibold))
                .foregroundStyle(MuesliTheme.textSecondary)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
            Text(model.countLabel)
                .font(MuesliTheme.font(size: Metrics.headerCountSize, weight: .medium))
                .foregroundStyle(MuesliTheme.listAsh)
                .monospacedDigit()
                .accessibilityLabel("Step \(model.countLabel)")
        }
        .padding(.horizontal, rem(Metrics.setupSidePadding))
        .padding(.bottom, rem(Metrics.setupBottomPadding))
        .accessibilityElement(children: .combine)
    }

    private func stepRow(_ step: MuesliSetupStep, number: Int) -> some View {
        let status = model.status(for: step)
        return HStack(spacing: rem(Metrics.rowSpacing)) {
            stepIndicator(number: number, status: status)
            Text(step.title)
                .font(MuesliTheme.font(size: Metrics.rowLabelSize,
                                      weight: status == .current ? .semibold : .medium))
                .foregroundStyle(rowLabelInk(status))
                .lineLimit(1)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, MuesliTheme.spacing12)
        .frame(height: rem(Metrics.rowHeight))
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            status == .current ? MuesliTheme.surfaceSelected : Color.clear,
            in: RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall)
        )
        .padding(.horizontal, rem(Metrics.rowSideMargin))
        .padding(.vertical, rem(Metrics.rowVerticalMargin))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(step.title), \(MuesliSetupStepsLogic.statusWord(status))")
    }

    @ViewBuilder
    private func stepIndicator(number: Int, status: MuesliSetupStepStatus) -> some View {
        ZStack {
            switch status {
            case .completed:
                Circle()
                    .fill(MuesliTheme.accent)
                MuesliIcon(.check, size: rem(Metrics.rowIndicatorCheckSize), weight: .line)
                    .foregroundStyle(MuesliTheme.onAccent)
            case .current:
                Circle()
                    .fill(MuesliTheme.accent)
                Text("\(number)")
                    .font(MuesliTheme.font(size: Metrics.rowIndicatorNumberSize, weight: .semibold))
                    .foregroundStyle(MuesliTheme.onAccent)
                    .monospacedDigit()
            case .upcoming:
                Circle()
                    .strokeBorder(MuesliTheme.listBorder, lineWidth: MuesliTheme.hairline)
                Text("\(number)")
                    .font(MuesliTheme.font(size: Metrics.rowIndicatorNumberSize, weight: .semibold))
                    .foregroundStyle(MuesliTheme.listAsh)
                    .monospacedDigit()
            }
        }
        .frame(width: rem(Metrics.rowIndicatorSize), height: rem(Metrics.rowIndicatorSize))
        .accessibilityHidden(true)
    }

    private func rowLabelInk(_ status: MuesliSetupStepStatus) -> Color {
        switch status {
        case .current: return MuesliTheme.textPrimary
        case .completed: return MuesliTheme.textSecondary
        case .upcoming: return MuesliTheme.listAsh
        }
    }

    private var privacyBlock: some View {
        VStack(alignment: .leading, spacing: rem(Metrics.privacySpacing)) {
            HStack(spacing: rem(Metrics.lockSpacing)) {
                MuesliIcon(.lockSimple, size: rem(Metrics.lockGlyphSize))
                    .foregroundStyle(MuesliTheme.textSecondary)
                    .accessibilityHidden(true)
                Text("On this Mac")
                    .font(MuesliTheme.font(size: Metrics.privacyTitleSize, weight: .semibold))
                    .foregroundStyle(MuesliTheme.textPrimary)
            }
            Text("Your audio and text stay on this device.")
                .font(MuesliTheme.font(size: Metrics.privacyBodySize))
                .foregroundStyle(MuesliTheme.textSecondary)
                .lineSpacing(rem(Metrics.privacyLineHeight - Metrics.privacyBodySize))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.top, rem(Metrics.privacyTopPadding))
        .padding(.bottom, rem(Metrics.privacyBottomPadding))
        .overlay(alignment: .top) {
            Rectangle()
                .fill(MuesliTheme.listHairline)
                .frame(height: MuesliTheme.hairline)
                .accessibilityHidden(true)
        }
        .padding(.horizontal, rem(Metrics.setupSidePadding))
        .accessibilityElement(children: .combine)
    }
}

// MARK: - 3. BRAND MARK
private struct SetupStepsBrandMark: View {
    private static let barHeights: [CGFloat] = [2.4, 8.2, 15.2, 5.8, 3.5]

    var body: some View {
        let metrics = MuesliSetupSteps.Metrics.self
        GeometryReader { proxy in
            let side = min(proxy.size.width, proxy.size.height) * metrics.brandMarkSideRatio
            ZStack {
                RoundedRectangle(cornerRadius: side * metrics.brandMarkCornerRatio)
                    .fill(MuesliTheme.recordingFill)
                    .frame(width: side, height: side)
                    .rotationEffect(.degrees(45))
                HStack(alignment: .center, spacing: proxy.size.width * metrics.brandBarSpacingRatio) {
                    ForEach(Array(Self.barHeights.enumerated()), id: \.offset) { _, height in
                        Capsule()
                            .fill(MuesliTheme.backgroundBase)
                            .frame(width: proxy.size.width * metrics.brandBarWidthRatio,
                                   height: height / metrics.brandBarReferenceHeight * proxy.size.height)
                    }
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
    }
}
