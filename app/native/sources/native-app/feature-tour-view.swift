// ───────────────────────────────────────────────────────────────
// MODULE: Feature Tour View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import SwiftUI

// MARK: - 2. TARGET PREFERENCE KEY
struct FeatureTourTargetPreferenceKey: PreferenceKey {
    static var defaultValue: [FeatureTourTarget: CGRect] = [:]

    static func reduce(
        value: inout [FeatureTourTarget: CGRect],
        nextValue: () -> [FeatureTourTarget: CGRect]
    ) {
        value.merge(nextValue(), uniquingKeysWith: { _, latest in latest })
    }
}

// MARK: - 3. FRAME TRACKING
struct FeatureTourFrameTracking {
    static func hasMeaningfulChange(
        from current: [FeatureTourTarget: CGRect],
        to updated: [FeatureTourTarget: CGRect],
        tolerance: CGFloat = 0.5
    ) -> Bool {
        guard Set(current.keys) == Set(updated.keys) else { return true }
        return updated.contains { target, rect in
            guard let existing = current[target] else { return true }
            return abs(existing.minX - rect.minX) > tolerance
                || abs(existing.minY - rect.minY) > tolerance
                || abs(existing.width - rect.width) > tolerance
                || abs(existing.height - rect.height) > tolerance
        }
    }
}

// MARK: - 4. HIT REGIONS
struct FeatureTourHitRegions {
    static func background(around spotlight: CGRect, in bounds: CGRect) -> [CGRect] {
        let hole = spotlight.intersection(bounds)
        guard !hole.isNull, !hole.isEmpty else { return [bounds] }
        return [
            CGRect(x: bounds.minX, y: bounds.minY, width: bounds.width, height: hole.minY - bounds.minY),
            CGRect(x: bounds.minX, y: hole.maxY, width: bounds.width, height: bounds.maxY - hole.maxY),
            CGRect(x: bounds.minX, y: hole.minY, width: hole.minX - bounds.minX, height: hole.height),
            CGRect(x: hole.maxX, y: hole.minY, width: bounds.maxX - hole.maxX, height: hole.height),
        ].filter { !$0.isEmpty }
    }
}

// MARK: - 5. CALLOUT SIZE PREFERENCE KEY
private struct FeatureTourCalloutSizePreferenceKey: PreferenceKey {
    static var defaultValue: CGSize = .zero

    static func reduce(value: inout CGSize, nextValue: () -> CGSize) {
        let next = nextValue()
        if next.width > 0, next.height > 0 {
            value = next
        }
    }
}

// MARK: - 6. CALLOUT EDGE
private enum FeatureTourCalloutEdge {
    case above
    case below
    case leading
    case trailing
}

// MARK: - 7. CALLOUT LAYOUT
struct FeatureTourCalloutLayout {
    static func position(
        spotlight: CGRect?,
        containerSize: CGSize,
        calloutSize: CGSize,
        target: FeatureTourTarget?,
        margin: CGFloat = rem(20),
        gap: CGFloat = rem(24)
    ) -> CGPoint {
        guard let spotlight, let target else {
            return CGPoint(x: containerSize.width / 2, y: containerSize.height / 2)
        }
        let bounds = CGRect(
            x: margin,
            y: margin,
            width: max(0, containerSize.width - margin * 2),
            height: max(0, containerSize.height - margin * 2)
        )
        let candidates = preferredEdges(for: target).map {
            center(for: $0, spotlight: spotlight, calloutSize: calloutSize, gap: gap)
        }

        if let fitting = candidates.first(where: {
            bounds.contains(frame(centeredAt: $0, size: calloutSize))
        }) {
            return fitting
        }

        let clamped = candidates.map {
            clamp($0, calloutSize: calloutSize, to: bounds)
        }
        return clamped.min { lhs, rhs in
            overlapArea(frame(centeredAt: lhs, size: calloutSize), spotlight)
                < overlapArea(frame(centeredAt: rhs, size: calloutSize), spotlight)
        } ?? CGPoint(x: containerSize.width / 2, y: containerSize.height / 2)
    }

    private static func preferredEdges(for target: FeatureTourTarget) -> [FeatureTourCalloutEdge] {
        switch target {
        case .meetingsSidebar, .chatSidebar, .searchSidebar:
            return [.trailing, .leading, .below, .above]
        case .granolaImport, .recordingIndicatorStyle, .computerUseShortcut, .meetingSummaryProvider, .meetingRetranscription, .dictationRecordingMode, .appleSpeechCard, .meetingPeople, .modelLibrary, .insightsEntry, .liveCaptionsSetting, .dictationProviderSetting, .parakeetFamilyCard, .bodhanFlexCard:
            return [.below, .above, .trailing, .leading]
        case .dictionarySuggestions, .cloudCleanupSetting, .streamingModels, .experimentalModels, .quillSettings, .cotypistSettings, .appFormatting, .cleanupModels, .liveDictation:
            return [.above, .below, .trailing, .leading]
        }
    }

    private static func center(
        for edge: FeatureTourCalloutEdge,
        spotlight: CGRect,
        calloutSize: CGSize,
        gap: CGFloat
    ) -> CGPoint {
        switch edge {
        case .above:
            return CGPoint(x: spotlight.midX, y: spotlight.minY - gap - calloutSize.height / 2)
        case .below:
            return CGPoint(x: spotlight.midX, y: spotlight.maxY + gap + calloutSize.height / 2)
        case .leading:
            return CGPoint(x: spotlight.minX - gap - calloutSize.width / 2, y: spotlight.midY)
        case .trailing:
            return CGPoint(x: spotlight.maxX + gap + calloutSize.width / 2, y: spotlight.midY)
        }
    }

    private static func frame(centeredAt center: CGPoint, size: CGSize) -> CGRect {
        CGRect(
            x: center.x - size.width / 2,
            y: center.y - size.height / 2,
            width: size.width,
            height: size.height
        )
    }

    private static func clamp(_ center: CGPoint, calloutSize: CGSize, to bounds: CGRect) -> CGPoint {
        CGPoint(
            x: clampedCoordinate(
                center.x,
                lower: bounds.minX + calloutSize.width / 2,
                upper: bounds.maxX - calloutSize.width / 2,
                fallback: bounds.midX
            ),
            y: clampedCoordinate(
                center.y,
                lower: bounds.minY + calloutSize.height / 2,
                upper: bounds.maxY - calloutSize.height / 2,
                fallback: bounds.midY
            )
        )
    }

    private static func clampedCoordinate(
        _ value: CGFloat,
        lower: CGFloat,
        upper: CGFloat,
        fallback: CGFloat
    ) -> CGFloat {
        guard lower <= upper else { return fallback }
        return min(max(value, lower), upper)
    }

    private static func overlapArea(_ lhs: CGRect, _ rhs: CGRect) -> CGFloat {
        let intersection = lhs.intersection(rhs)
        guard !intersection.isNull else { return 0 }
        return intersection.width * intersection.height
    }
}

// MARK: - 8. VIEW EXTENSION
extension View {
    @ViewBuilder
    func featureTourTarget(_ target: FeatureTourTarget?) -> some View {
        if let target {
            background {
                GeometryReader { proxy in
                    Color.clear.preference(
                        key: FeatureTourTargetPreferenceKey.self,
                        value: [
                            target: proxy.frame(in: .global)
                        ]
                    )
                }
            }
        } else {
            self
        }
    }
}

// MARK: - 9. OVERLAY
struct FeatureTourOverlay: View {
    let tour: FeatureTour
    let stepIndex: Int
    let spotlightRect: CGRect?
    let containerSize: CGSize
    let onBack: () -> Void
    let onNext: () -> Void
    let onDismiss: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var calloutSize: CGSize = .zero

    private var step: FeatureTourStep {
        tour.steps[stepIndex]
    }

    private var expandedSpotlight: CGRect? {
        spotlightRect?.insetBy(dx: rem(-8), dy: rem(-8))
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            if let expandedSpotlight {
                // Consume background clicks but let the real highlighted control
                // receive input, including its native popup menu.
                // Native popup controls need a real gap in the hit-test views;
                // an even-odd content shape can still intercept them on macOS.
                ForEach(Array(FeatureTourHitRegions.background(
                    around: expandedSpotlight,
                    in: CGRect(origin: .zero, size: containerSize)
                ).enumerated()), id: \.offset) { _, rect in
                    Color.clear
                        .frame(width: rect.width, height: rect.height)
                        .contentShape(Rectangle())
                        .onTapGesture {}
                        .position(x: rect.midX, y: rect.midY)
                }

                FeatureTourDimmingShape(spotlight: expandedSpotlight, cornerRadius: FeatureTourViewMetrics.spotlightCorner)
                    .fill(
                        TranscriberTheme.shadow.opacity(TranscriberTheme.opacityHeavy),
                        style: FillStyle(eoFill: true, antialiased: true)
                    )
                    .allowsHitTesting(false)

                RoundedRectangle(cornerRadius: FeatureTourViewMetrics.spotlightCorner)
                    .stroke(TranscriberTheme.accent, lineWidth: rem(2))
                    .frame(width: expandedSpotlight.width, height: expandedSpotlight.height)
                    .position(x: expandedSpotlight.midX, y: expandedSpotlight.midY)
                    .allowsHitTesting(false)
            } else {
                TranscriberTheme.shadow.opacity(TranscriberTheme.opacityHeavy)
                    .contentShape(Rectangle())
                    .onTapGesture {}
            }

            callout
                .frame(width: rem(380))
                .background {
                    GeometryReader { proxy in
                        Color.clear.preference(
                            key: FeatureTourCalloutSizePreferenceKey.self,
                            value: proxy.size
                        )
                    }
                }
                .opacity(calloutSize == .zero ? 0 : 1)
                .position(calloutPosition)
        }
        .frame(width: containerSize.width, height: containerSize.height)
        .onPreferenceChange(FeatureTourCalloutSizePreferenceKey.self) { size in
            guard abs(size.width - calloutSize.width) > 0.5
                    || abs(size.height - calloutSize.height) > 0.5 else { return }
            calloutSize = size
        }
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: step.id)
        .accessibilityElement(children: .contain)
    }

    private var callout: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing16) {
            HStack(alignment: .top, spacing: TranscriberTheme.spacing12) {
                FeatureTourIconView(icon: step.icon)
                    .font(TranscriberTheme.font(size: FeatureTourViewMetrics.calloutIconSize, weight: .semibold))
                    .foregroundStyle(TranscriberTheme.accentText)
                    .frame(width: rem(24), height: rem(24))

                VStack(alignment: .leading, spacing: TranscriberTheme.spacing6) {
                    Text(step.eyebrow)
                        .font(TranscriberTheme.metadata())
                        .foregroundStyle(TranscriberTheme.accentText)
                    Text(step.title)
                        .font(TranscriberTheme.title3Semibold())
                        .foregroundStyle(TranscriberTheme.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: TranscriberTheme.spacing8)

                Button(action: onDismiss) {
                    TranscriberIcon(.x, size: TranscriberTheme.glyphSmall)
                        .frame(width: rem(28), height: rem(28))
                }
                .buttonStyle(.transcriber(.quiet))
                .foregroundStyle(TranscriberTheme.textSecondary)
                .help("End walkthrough")
                .accessibilityLabel("End walkthrough")
            }

            Text(step.message)
                .font(TranscriberTheme.body())
                .foregroundStyle(TranscriberTheme.textSecondary)
                .lineSpacing(rem(2))
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: TranscriberTheme.spacing12) {
                Text("\(stepIndex + 1) of \(tour.steps.count)")
                    .font(TranscriberTheme.caption())
                    .monospacedDigit()
                    .foregroundStyle(TranscriberTheme.textTertiary)

                Button("Skip", action: onDismiss)
                    .buttonStyle(.plain)
                    .foregroundStyle(TranscriberTheme.textSecondary)

                Spacer()

                if stepIndex > 0 {
                    Button(action: onBack) {
                        Label { Text("Back") } icon: { TranscriberIcon(.caretLeft, size: TranscriberTheme.glyphMedium) }
                            .font(TranscriberTheme.captionSemibold())
                            .padding(.horizontal, TranscriberTheme.spacing12)
                            .frame(minHeight: rem(28))
                    }
                    .buttonStyle(.transcriber(.secondary))
                }

                Button(action: onNext) {
                    Label { Text(stepIndex == tour.steps.count - 1 ? "Done" : "Next") } icon: { TranscriberIcon((stepIndex == tour.steps.count - 1) ? .check : .caretRight, size: TranscriberTheme.glyphMedium) }
                    .font(TranscriberTheme.captionSemibold())
                    .padding(.horizontal, TranscriberTheme.spacing12)
                    .frame(minHeight: rem(28))
                }
                .buttonStyle(.transcriber(.primary))
            }
        }
        .padding(TranscriberTheme.spacing20)
        .background(TranscriberTheme.backgroundRaised)
        .clipShape(RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium))
        .overlay(
            RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium)
                .strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: 1)
        )
        .shadow(color: TranscriberTheme.shadow.opacity(TranscriberTheme.opacityMedium), radius: rem(24), x: 0, y: rem(12))
    }

    private var calloutPosition: CGPoint {
        FeatureTourCalloutLayout.position(
            spotlight: expandedSpotlight,
            containerSize: containerSize,
            calloutSize: calloutSize,
            target: step.target
        )
    }
}

// MARK: - 10. ICON VIEW
private struct FeatureTourIconView: View {
    let icon: FeatureTourIcon

    // Resolve bundled artwork once, outside geometry-driven body updates.
    private static let quill = QuillIcon.image()

    var body: some View {
        switch icon {
        case let .symbol(name):
            TranscriberStoredIcon(symbol: name, size: TranscriberTheme.glyphLarge)
        case .quill:
            Image(nsImage: Self.quill).resizable().scaledToFit()
        }
    }
}

// MARK: - 11. INVITATION VIEW
struct FeatureTourInvitationView: View {
    let tour: FeatureTour
    let onAccept: () -> Void
    let onSkip: () -> Void

    var body: some View {
        ZStack {
            TranscriberTheme.shadow.opacity(TranscriberTheme.opacityStrong)
                .contentShape(Rectangle())

            VStack(alignment: .leading, spacing: TranscriberTheme.spacing20) {
                HStack(alignment: .top, spacing: TranscriberTheme.spacing12) {
                    TranscriberIcon(.sparkle, size: TranscriberTheme.glyphLarge)
                        .foregroundStyle(TranscriberTheme.accentText)
                        .frame(width: rem(26), height: rem(26))

                    VStack(alignment: .leading, spacing: TranscriberTheme.spacing6) {
                        Text("SKILLED TRANSCRIBER \(tour.displayVersion)")
                            .font(TranscriberTheme.metadata())
                            .foregroundStyle(TranscriberTheme.accentText)
                        Text("Want a quick tour of what’s new?")
                            .font(TranscriberTheme.font(size: FeatureTourViewMetrics.invitationTitleSize, weight: .bold))
                            .foregroundStyle(TranscriberTheme.textPrimary)
                    }

                    Spacer(minLength: TranscriberTheme.spacing8)

                    Button(action: onSkip) {
                        TranscriberIcon(.x, size: TranscriberTheme.glyphSmall)
                            .frame(width: rem(24), height: rem(24))
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .help("Skip walkthrough")
                    .accessibilityLabel("Skip walkthrough")
                }

                Text("See \(tour.steps.count) additions in the places where you’ll actually use them. You can replay this later from What’s New in \(AppIdentity.displayName).")
                    .font(TranscriberTheme.body())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .lineSpacing(rem(2))
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: TranscriberTheme.spacing12) {
                    Spacer()
                    Button(action: onSkip) {
                        Text("Skip")
                            .font(TranscriberTheme.captionSemibold())
                            .padding(.horizontal, TranscriberTheme.spacing12)
                            .frame(minHeight: rem(28))
                    }
                    .buttonStyle(.transcriber(.secondary))
                    Button(action: onAccept) {
                        Label { Text("Take the Tour") } icon: { TranscriberIcon(.arrowRight, size: TranscriberTheme.glyphMedium) }
                            .font(TranscriberTheme.captionSemibold())
                            .padding(.horizontal, TranscriberTheme.spacing12)
                            .frame(minHeight: rem(28))
                    }
                    .buttonStyle(.transcriber(.primary))
                }
            }
            .padding(TranscriberTheme.spacing24)
            .frame(width: rem(460))
            .background(TranscriberTheme.backgroundRaised)
            .clipShape(RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium))
            .overlay(
                RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium)
                    .strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: 1)
            )
            .shadow(color: TranscriberTheme.shadow.opacity(TranscriberTheme.opacityMedium), radius: rem(28), x: 0, y: rem(14))
        }
    }
}

// MARK: - 12. DIMMING SHAPE
struct FeatureTourDimmingShape: Shape {
    let spotlight: CGRect
    let cornerRadius: CGFloat

    func path(in rect: CGRect) -> Path {
        var path = Path(rect)
        path.addRoundedRect(
            in: spotlight,
            cornerSize: CGSize(width: cornerRadius, height: cornerRadius)
        )
        return path
    }
}

// MARK: - 13. FEATURE TOUR METRICS
/// Sizes and the spotlight corner for the tour callout and invitation. The theme applies the
/// window zoom when it builds a font or reads a length.
private enum FeatureTourViewMetrics {
    static let calloutIconSize: CGFloat = 19
    static let invitationTitleSize: CGFloat = 21

    static var spotlightCorner: CGFloat { rem(10) }
}
