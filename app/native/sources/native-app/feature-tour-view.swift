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

// MARK: - 5. CALLOUT PLACEMENT
struct FeatureTourCalloutPlacement: Equatable {
    var frame: CGRect
    /// The room is lower than the card, so its words scroll.
    var isCapped: Bool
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
    /// The middle of a card of a fixed size. See `placement` for a card that can change its shape.
    static func position(
        spotlight: CGRect?,
        containerSize: CGSize,
        calloutSize: CGSize,
        target: FeatureTourTarget?,
        margin: CGFloat = FeatureTourViewMetrics.calloutMargin,
        gap: CGFloat = FeatureTourViewMetrics.calloutGap
    ) -> CGPoint {
        let frame = placement(
            spotlight: spotlight, containerSize: containerSize, target: target,
            cardWidth: calloutSize.width, margin: margin, gap: gap,
            naturalHeight: { _ in calloutSize.height }
        ).frame
        return CGPoint(x: frame.midX, y: frame.midY)
    }

    /// Where the card stands and how large it is. It keeps its own size beside the spotlight where
    /// an edge holds it. Where none does, it takes the roomiest edge and fits that room, first by
    /// widening so the words take fewer lines, then by a cap under which they scroll. The card never
    /// covers the spotlight while any edge has room for its title, its buttons and a few lines.
    static func placement(
        spotlight: CGRect?,
        containerSize: CGSize,
        target: FeatureTourTarget?,
        cardWidth: CGFloat,
        margin: CGFloat = FeatureTourViewMetrics.calloutMargin,
        gap: CGFloat = FeatureTourViewMetrics.calloutGap,
        minimumRoom: CGSize = FeatureTourViewMetrics.calloutMinimumRoom,
        naturalHeight: (CGFloat) -> CGFloat
    ) -> FeatureTourCalloutPlacement {
        let bounds = CGRect(
            x: margin,
            y: margin,
            width: max(0, containerSize.width - margin * 2),
            height: max(0, containerSize.height - margin * 2)
        )
        let width = min(cardWidth, bounds.width)
        let height = naturalHeight(width)
        let middle = CGPoint(x: containerSize.width / 2, y: containerSize.height / 2)
        let onScreen = CGSize(width: width, height: min(height, bounds.height))

        guard let spotlight, let target else {
            return FeatureTourCalloutPlacement(
                frame: frame(centeredAt: middle, size: onScreen), isCapped: height > bounds.height
            )
        }

        let size = CGSize(width: width, height: height)
        let edges = preferredEdges(for: target)
        let centers = edges.map {
            center(for: $0, spotlight: spotlight, calloutSize: size, gap: gap)
        }
        // Half a point of slack, so a card that stands exactly at the gap is not read as too close.
        let keepClear = spotlight.insetBy(dx: 0.5 - gap, dy: 0.5 - gap)
        let held = centers.first { bounds.contains(frame(centeredAt: $0, size: size)) }
            // A card may slide along its edge as long as it keeps its distance.
            ?? centers.map { clamp($0, calloutSize: size, to: bounds) }.first {
                let slid = frame(centeredAt: $0, size: size)
                return bounds.contains(slid) && !slid.intersects(keepClear)
            }
        if let held {
            return FeatureTourCalloutPlacement(frame: frame(centeredAt: held, size: size), isCapped: false)
        }

        let rooms = edges
            .map { (edge: $0, rect: room(beside: spotlight, on: $0, in: bounds, gap: gap)) }
            .filter { $0.rect.width >= min(minimumRoom.width, width) && $0.rect.height >= minimumRoom.height }
        let wideRooms = rooms.filter { $0.rect.width >= width }
        let roomiest = (wideRooms.isEmpty ? rooms : wideRooms).max {
            $0.rect.width * $0.rect.height < $1.rect.width * $1.rect.height
        }
        if let roomiest {
            let fittedWidth = fittingWidth(
                from: min(width, roomiest.rect.width), upTo: roomiest.rect.width,
                height: roomiest.rect.height, naturalHeight: naturalHeight
            )
            let natural = naturalHeight(fittedWidth)
            let fitted = CGSize(width: fittedWidth, height: min(natural, roomiest.rect.height))
            let beside = center(for: roomiest.edge, spotlight: spotlight, calloutSize: fitted, gap: gap)
            return FeatureTourCalloutPlacement(
                frame: frame(centeredAt: clamp(beside, calloutSize: fitted, to: roomiest.rect), size: fitted),
                isCapped: natural > roomiest.rect.height
            )
        }

        // The spotlight leaves no usable room on any side, so the card overlaps it as little as it can.
        let clamped = edges.map {
            clamp(center(for: $0, spotlight: spotlight, calloutSize: onScreen, gap: gap),
                  calloutSize: onScreen, to: bounds)
        }
        let leastCovering = clamped.min { lhs, rhs in
            overlapArea(frame(centeredAt: lhs, size: onScreen), spotlight)
                < overlapArea(frame(centeredAt: rhs, size: onScreen), spotlight)
        } ?? middle
        return FeatureTourCalloutPlacement(
            frame: frame(centeredAt: leastCovering, size: onScreen), isCapped: height > bounds.height
        )
    }

    /// The narrowest width whose card is no higher than `height`, or the widest one when none is.
    private static func fittingWidth(
        from narrowest: CGFloat,
        upTo widest: CGFloat,
        height: CGFloat,
        naturalHeight: (CGFloat) -> CGFloat
    ) -> CGFloat {
        if naturalHeight(narrowest) <= height { return narrowest }
        if naturalHeight(widest) > height { return widest }
        var tooNarrow = narrowest
        var fits = widest
        while fits - tooNarrow > 1 {
            let width = (tooNarrow + fits) / 2
            if naturalHeight(width) <= height {
                fits = width
            } else {
                tooNarrow = width
            }
        }
        return fits
    }

    /// The part of `bounds` on one side of the spotlight that keeps the gap to it.
    private static func room(
        beside spotlight: CGRect,
        on edge: FeatureTourCalloutEdge,
        in bounds: CGRect,
        gap: CGFloat
    ) -> CGRect {
        var left = bounds.minX, right = bounds.maxX, top = bounds.minY, bottom = bounds.maxY
        switch edge {
        case .above: bottom = min(bottom, spotlight.minY - gap)
        case .below: top = max(top, spotlight.maxY + gap)
        case .leading: right = min(right, spotlight.minX - gap)
        case .trailing: left = max(left, spotlight.maxX + gap)
        }
        return CGRect(x: left, y: top, width: max(0, right - left), height: max(0, bottom - top))
    }

    private static func preferredEdges(for target: FeatureTourTarget) -> [FeatureTourCalloutEdge] {
        switch target {
        case .meetingsSidebar, .chatSidebar, .searchSidebar, .insightsEntry:
            return [.trailing, .leading, .below, .above]
        case .granolaImport, .recordingIndicatorStyle, .computerUseShortcut, .meetingSummaryProvider, .meetingRetranscription, .dictationRecordingMode, .appleSpeechCard, .meetingPeople, .modelLibrary, .liveCaptionsSetting, .dictationProviderSetting, .parakeetFamilyCard, .bodhanFlexCard:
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
/// Keeps the spotlight ring and its two point stroke inside the window, even when the target sits
/// against an edge such as the sidebar's outer margin. The ring stands close to its target, so it
/// stays in the gap to a heading above the row, and it keeps the same margin to every window edge.
enum FeatureTourSpotlightGeometry {
    static let outset: CGFloat = 4
    static let edgeInset: CGFloat = 4

    static func expanded(_ spotlight: CGRect, in containerSize: CGSize) -> CGRect? {
        let bounds = CGRect(origin: .zero, size: containerSize)
            .insetBy(dx: rem(edgeInset), dy: rem(edgeInset))
        let grown = spotlight.insetBy(dx: -rem(outset), dy: -rem(outset))
        let clamped = grown.intersection(bounds)
        guard !clamped.isNull, !clamped.isEmpty else { return nil }
        return clamped
    }
}

struct FeatureTourOverlay: View {
    let tour: FeatureTour
    let stepIndex: Int
    let spotlightRect: CGRect?
    let containerSize: CGSize
    let onBack: () -> Void
    let onNext: () -> Void
    let onDismiss: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var step: FeatureTourStep {
        tour.steps[stepIndex]
    }

    private var expandedSpotlight: CGRect? {
        guard let spotlightRect else { return nil }
        return FeatureTourSpotlightGeometry.expanded(spotlightRect, in: containerSize)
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
                    .transcriberElevation(.overlay)
                    .frame(width: expandedSpotlight.width, height: expandedSpotlight.height)
                    .position(x: expandedSpotlight.midX, y: expandedSpotlight.midY)
                    .allowsHitTesting(false)
            } else {
                TranscriberTheme.shadow.opacity(TranscriberTheme.opacityHeavy)
                    .contentShape(Rectangle())
                    .onTapGesture {}
            }

            FeatureTourCalloutHost(
                spotlight: expandedSpotlight,
                target: step.target,
                cardWidth: FeatureTourViewMetrics.cardWidth,
                margin: FeatureTourViewMetrics.calloutMargin,
                gap: FeatureTourViewMetrics.calloutGap,
                minimumRoom: FeatureTourViewMetrics.calloutMinimumRoom
            ) {
                callout
            }
        }
        .frame(width: containerSize.width, height: containerSize.height)
        .animation(TranscriberMotion.animation(TranscriberMotion.reveal, reduceMotion: reduceMotion), value: step.id)
        .accessibilityElement(children: .contain)
    }

    private var callout: some View {
        TranscriberCard(inset: TranscriberTheme.spacing20) {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing16) {
            HStack(alignment: .top, spacing: TranscriberTheme.spacing12) {
                FeatureTourIconView(icon: step.icon)
                    .font(TranscriberTheme.font(size: FeatureTourViewMetrics.calloutIconSize, weight: .semibold))
                    .foregroundStyle(TranscriberTheme.accentText)
                    .frame(width: FeatureTourViewMetrics.calloutIconSide, height: FeatureTourViewMetrics.calloutIconSide)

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
                        .frame(width: TranscriberTheme.controlHeight, height: TranscriberTheme.controlHeight)
                }
                .buttonStyle(.transcriber(.quiet))
                .foregroundStyle(TranscriberTheme.textSecondary)
                .keyboardShortcut(.cancelAction)
                .help("End walkthrough")
                .accessibilityLabel("End walkthrough")
            }

            // A card capped to its room keeps the title and the buttons and scrolls the words.
            ViewThatFits(in: .vertical) {
                message
                SidebarFadingScroll(surface: TranscriberTheme.backgroundRaised) { message }
            }

            HStack(spacing: TranscriberTheme.spacing12) {
                Text("\(stepIndex + 1) of \(tour.steps.count)")
                    .font(TranscriberTheme.caption())
                    .monospacedDigit()
                    .foregroundStyle(TranscriberTheme.textTertiary)

                Button(action: onDismiss) { TranscriberButtonLabel("Skip") }
                    .buttonStyle(.transcriber(.quiet, size: .regular))
                    .foregroundStyle(TranscriberTheme.textSecondary)

                Spacer()

                if stepIndex > 0 {
                    Button(action: onBack) { TranscriberButtonLabel("Back", leading: .caretLeft) }
                        .buttonStyle(.transcriber(.secondary, size: .regular))
                }

                Button(action: onNext) {
                    if stepIndex == tour.steps.count - 1 {
                        TranscriberButtonLabel("Done", leading: .check)
                    } else {
                        TranscriberButtonLabel("Next", trailing: .caretRight)
                    }
                }
                .buttonStyle(.transcriber(.primary, size: .regular))
                .keyboardShortcut(.defaultAction)
            }
        }
        }
        .transcriberElevation(.overlay)
    }

    private var message: some View {
        Text(step.message)
            .font(TranscriberTheme.body())
            .foregroundStyle(TranscriberTheme.textSecondary)
            .lineSpacing(TranscriberTheme.spacing2)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Gives the card the size and the place the window has room for. It measures the card at each
/// width it tries, so the choice never waits a pass for a size to be reported back.
private struct FeatureTourCalloutHost: Layout {
    let spotlight: CGRect?
    let target: FeatureTourTarget?
    let cardWidth: CGFloat
    let margin: CGFloat
    let gap: CGFloat
    let minimumRoom: CGSize

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        proposal.replacingUnspecifiedDimensions()
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard let card = subviews.first else { return }
        let placement = FeatureTourCalloutLayout.placement(
            spotlight: spotlight, containerSize: bounds.size, target: target, cardWidth: cardWidth,
            margin: margin, gap: gap, minimumRoom: minimumRoom,
            naturalHeight: { card.sizeThatFits(ProposedViewSize(width: $0, height: nil)).height }
        )
        card.place(
            at: CGPoint(x: bounds.minX + placement.frame.midX, y: bounds.minY + placement.frame.midY),
            anchor: .center,
            proposal: ProposedViewSize(width: placement.frame.width,
                                       height: placement.isCapped ? placement.frame.height : nil)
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

            TranscriberCard(inset: TranscriberTheme.spacing20) {
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing20) {
                HStack(alignment: .top, spacing: TranscriberTheme.spacing12) {
                    TranscriberIcon(.sparkle, size: TranscriberTheme.glyphLarge)
                        .foregroundStyle(TranscriberTheme.accentText)
                        .frame(width: FeatureTourViewMetrics.invitationIconSide,
                               height: FeatureTourViewMetrics.invitationIconSide)

                    VStack(alignment: .leading, spacing: TranscriberTheme.spacing6) {
                        Text("\(AppIdentity.displayName) \(tour.displayVersion)")
                            .font(TranscriberTheme.metadata())
                            .foregroundStyle(TranscriberTheme.accentText)
                        Text("Want a quick tour of what’s new?")
                            .font(TranscriberTheme.font(size: FeatureTourViewMetrics.invitationTitleSize, weight: .bold))
                            .foregroundStyle(TranscriberTheme.textPrimary)
                    }

                    Spacer(minLength: TranscriberTheme.spacing8)

                    Button(action: onSkip) {
                        TranscriberIcon(.x, size: TranscriberTheme.glyphSmall)
                            .frame(width: TranscriberTheme.controlHeight, height: TranscriberTheme.controlHeight)
                    }
                    .buttonStyle(.transcriberIcon(size: .compact))
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .keyboardShortcut(.cancelAction)
                    .help("Skip walkthrough")
                    .accessibilityLabel("Skip walkthrough")
                }

                Text("See \(tour.steps.count) additions in the places where you’ll actually use them. You can replay this later from What’s New in \(AppIdentity.displayName).")
                    .font(TranscriberTheme.body())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .lineSpacing(TranscriberTheme.spacing2)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: TranscriberTheme.spacing8) {
                    Spacer()
                    Button(action: onSkip) { TranscriberButtonLabel("Skip") }
                        .buttonStyle(.transcriber(.secondary, size: .regular))
                    Button(action: onAccept) { TranscriberButtonLabel("Take the tour", trailing: .arrowRight) }
                        .buttonStyle(.transcriber(.primary, size: .regular))
                        .keyboardShortcut(.defaultAction)
                }
            }
            // The card is 380 wide, so its content takes what the inset leaves.
            .frame(width: FeatureTourViewMetrics.cardWidth - 2 * TranscriberTheme.spacing20)
            }
            .transcriberElevation(.overlay)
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
enum FeatureTourViewMetrics {
    static let calloutIconSize: CGFloat = 19
    static let invitationTitleSize: CGFloat = 21

    static var spotlightCorner: CGFloat { rem(10) }
    static var cardWidth: CGFloat { rem(380) }
    /// The room the card keeps to the window's edge, and to the spotlight.
    static var calloutMargin: CGFloat { rem(20) }
    static var calloutGap: CGFloat { rem(24) }
    /// The least room beside the spotlight that still holds the title, the buttons and a few lines.
    static var calloutMinimumRoom: CGSize { CGSize(width: rem(280), height: rem(200)) }
    static var calloutIconSide: CGFloat { rem(24) }
    static var invitationIconSide: CGFloat { rem(26) }
}
