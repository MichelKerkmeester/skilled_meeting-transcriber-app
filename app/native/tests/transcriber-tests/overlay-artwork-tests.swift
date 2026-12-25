// ───────────────────────────────────────────────────────────────
// MODULE: Overlay Artwork Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import Metal
import TranscriberCore
import SwiftUI
import Testing
@testable import TranscriberApp

private let artworkFixedNow = Date(timeIntervalSinceReferenceDate: 1_000_000)

/// Snapshot, compile and motion checks for the ported overlay artwork: animated backgrounds,
/// Metal shaders with their Canvas fallback, every composition at the fixed snapshot sizes, the
/// urgency clock and Reduce Motion.
@MainActor
@Suite("Overlay artwork", .serialized)
struct OverlayArtworkTests {
    private static let fixedSizes = [
        CGSize(width: 1120, height: 790),
        CGSize(width: 520, height: 600),
    ]

    // MARK: - Fixtures

    private func candidate(secondsAhead: TimeInterval = 42) -> MeetingNowCandidate {
        let start = artworkFixedNow.addingTimeInterval(secondsAhead)
        let names: [String] = ["Ada Lovelace", "Grace Hopper", "Alan Turing"]
        let attendees = names.compactMap { name in
            CalendarAttendee(identifier: "fixture-\(name)", displayName: name, emailAddress: nil)
        }
        let event = UnifiedCalendarEvent(
            id: "fixture-artwork-meeting",
            title: "Fixture artwork review",
            startDate: start,
            endDate: start.addingTimeInterval(1_800),
            isAllDay: false,
            source: .eventKit,
            meetingURL: URL(string: "https://meet.example.com/abc-defg-hij"),
            attendees: attendees
        )
        guard let candidate = MeetingNowLogic.candidate(
            events: [event],
            now: artworkFixedNow,
            leadTime: MeetingNowLeadTime.oneMinute.seconds
        ) else {
            fatalError("the fixture meeting is not due")
        }
        return candidate
    }

    private func context(
        candidate: MeetingNowCandidate,
        urgency: OverlayUrgency? = nil
    ) -> OverlayArtworkContext {
        let defaultAction = MeetingJoinDefaultAction.joinAndRecord
        return OverlayArtworkContext(
            candidate: candidate,
            primaryAction: candidate.primaryAction(for: defaultAction),
            alternatives: candidate.alternativeActions(for: defaultAction),
            platformName: MeetingNowLogic.platformName(for: candidate.event.meetingURL),
            captureMode: .call,
            captureModeNotice: nil,
            showsCaptureModeSwitch: MeetingNowCapabilities.hasCaptureModeSwitch,
            showsHints: true,
            urgency: urgency,
            onAction: { _ in },
            onSelectCaptureMode: { _ in },
            onDismiss: {},
            onSnooze: {}
        )
    }

    private func render<V: View>(_ view: V, size: CGSize, frozenNow: Date? = artworkFixedNow) -> CGImage? {
        let content = view
            .frame(width: size.width, height: size.height)
            .environment(\.meetingNowFrozenNow, frozenNow)
            .environment(\.colorScheme, .dark)
        let renderer = ImageRenderer(content: content)
        renderer.scale = 1
        return renderer.cgImage
    }

    // MARK: - Backgrounds

    @Test("every animated background and every built-in theme renders at the fixed snapshot sizes")
    func backgroundsRenderAtFixedSizes() throws {
        let theme = OverlayThemeCatalog.named("midnight")
        let colors = OverlayEffectColors(theme: theme)
        let urgency = OverlayUrgency(start: artworkFixedNow.addingTimeInterval(42))
        let canvasKinds: [AnimatedKind] = [.aurora, .starfield, .scanlines, .rain, .synthwave, .fog]
        for kind in canvasKinds {
            let layer = OverlayAnimatedLayer(kind: kind, colors: colors, animate: false, urgency: urgency, now: artworkFixedNow)
            for size in Self.fixedSizes {
                let image = try #require(render(layer, size: size), "\(kind.rawValue) drew nothing at \(size.width)x\(size.height)")
                #expect(image.width == Int(size.width) && image.height == Int(size.height))
            }
        }

        for builtIn in OverlayThemeCatalog.builtIn {
            let background = OverlayBackgroundView(
                theme: builtIn,
                quality: .still,
                animate: false,
                urgency: OverlayUrgency(start: artworkFixedNow.addingTimeInterval(42)),
                now: artworkFixedNow
            )
            for size in Self.fixedSizes {
                let image = try #require(render(background, size: size), "\(builtIn.id) background drew nothing at \(size.width)x\(size.height)")
                #expect(image.width == Int(size.width) && image.height == Int(size.height))
            }
        }
    }

    @Test("a blur theme over the live desktop uses blurred, see-through or opaque ground")
    func desktopGroundMatchesTheThemeAndTransparencySetting() {
        for theme in OverlayThemeCatalog.builtIn {
            let dim = min(1, max(theme.style.dim, TranscriberTheme.ArtworkTokens.desktopDimFloor))
            let blurred: OverlayDesktopGround = theme.style.background == .blur ? .blurred(dim: dim) : .opaque
            #expect(OverlayBackgroundView.desktopGround(style: theme.style, coversDesktop: true, reduceTransparency: false) == blurred,
                    "\(theme.id)")
            let seeThrough: OverlayDesktopGround = theme.style.background == .blur
                ? .seeThrough(dim: TranscriberTheme.ArtworkTokens.desktopDimReducedTransparency)
                : .opaque
            #expect(OverlayBackgroundView.desktopGround(style: theme.style, coversDesktop: true, reduceTransparency: true) == seeThrough,
                    "\(theme.id)")
            #expect(OverlayBackgroundView.desktopGround(style: theme.style, coversDesktop: false, reduceTransparency: false) == .opaque)
            #expect(OverlayBackgroundView.desktopGround(style: theme.style, coversDesktop: false, reduceTransparency: true) == .opaque)
        }
        var bright = ThemeStyle()
        bright.dim = 0
        #expect(OverlayBackgroundView.desktopGround(style: bright, coversDesktop: true, reduceTransparency: false)
            == .blurred(dim: TranscriberTheme.ArtworkTokens.desktopDimFloor))
        bright.dim = 0.9
        #expect(OverlayBackgroundView.desktopGround(style: bright, coversDesktop: true, reduceTransparency: false)
            == .blurred(dim: 0.9))
        #expect(OverlayBackgroundView.desktopGround(style: bright, coversDesktop: true, reduceTransparency: true)
            == .seeThrough(dim: TranscriberTheme.ArtworkTokens.desktopDimReducedTransparency))
    }

    // MARK: - Shaders

    @Test("the Metal shader source compiles and the Canvas fallback renders without Metal")
    func shadersCompileAndFallBack() throws {
        if let device = OverlayShaderPipelines.device {
            let library = try OverlayShaderPipelines.compiledLibrary(device: device)
            #expect(library.makeFunction(name: "v_main") != nil)
            #expect(library.makeFunction(name: "f_main") != nil)
            #expect(OverlayShaderPipelines.makePipeline(device: device) != nil)
            let theme = OverlayThemeCatalog.named("molten")
            let uniforms = OverlayShaderUniformsBuilder.make(
                kind: .liquid,
                theme: theme,
                urgency: OverlayUrgency(start: artworkFixedNow.addingTimeInterval(42)),
                at: artworkFixedNow,
                size: CGSize(width: 96, height: 64)
            )
            let snapshot = OverlayShaderPipelines.snapshot(uniforms, width: 96, height: 64)
            #expect(snapshot != nil)
        } else {
            let choice = OverlayShaderRendererChoice.choice(
                kind: .liquid,
                quality: .full,
                pipelineAvailable: false,
                animate: true,
                reduceMotion: false,
                frozenNow: nil
            )
            #expect(choice == .canvasFallback(.aurora))
        }

        for kind in OverlayShaderKind.allCases {
            let choice = OverlayShaderRendererChoice.choice(
                kind: kind,
                quality: .full,
                pipelineAvailable: false,
                animate: true,
                reduceMotion: false,
                frozenNow: nil
            )
            #expect(choice == .canvasFallback(kind.fallback))
        }

        let theme = OverlayThemeCatalog.named("midnight")
        for kind in [OverlayShaderKind.liquid, .silk, .nebula, .ink, .rain, .starfield, .aurora, .fog, .synthwave] {
            let fallback = OverlayShaderLayer(kind: kind, theme: theme, quality: .full, animate: false,
                                              urgency: OverlayUrgency(start: artworkFixedNow.addingTimeInterval(42)),
                                              now: artworkFixedNow, forceFallback: true)
            for size in Self.fixedSizes {
                let image = try #require(render(fallback, size: size), "\(kind) fallback drew nothing at \(size.width)x\(size.height)")
                #expect(image.width == Int(size.width) && image.height == Int(size.height))
            }
        }
    }

    @Test("the quality tiers choose a fallback and the render scale steps down on slow frames")
    func qualityTiersAndScaleAdaptation() throws {
        let suite = "overlay-artwork-quality-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        #expect(OverlayArtworkQuality.resolved(defaults: defaults) == .full)
        OverlayArtworkQuality.store(.reduced, defaults: defaults)
        #expect(OverlayArtworkQuality.resolved(defaults: defaults) == .reduced)
        OverlayArtworkQuality.store(.still, defaults: defaults)
        #expect(OverlayArtworkQuality.resolved(defaults: defaults) == .still)

        #expect(OverlayArtworkQuality.tier(forFrameTimeMilliseconds: 0.5) == .full)
        #expect(OverlayArtworkQuality.tier(forFrameTimeMilliseconds: 3.0) == .reduced)
        #expect(OverlayArtworkQuality.tier(forFrameTimeMilliseconds: 6.0) == .still)
        #expect(OverlayArtworkQuality.full.shaderScaleCeiling > OverlayArtworkQuality.reduced.shaderScaleCeiling)

        #expect(OverlayShaderRendererChoice.choice(kind: .liquid, quality: .still, pipelineAvailable: true,
                                                   animate: true, reduceMotion: false, frozenNow: nil) == .canvasFallback(.aurora))
        #expect(OverlayShaderRendererChoice.choice(kind: .liquid, quality: .full, pipelineAvailable: true,
                                                   animate: true, reduceMotion: true, frozenNow: nil) == .canvasFallback(.aurora))
        #expect(OverlayShaderRendererChoice.choice(kind: .liquid, quality: .full, pipelineAvailable: true,
                                                   animate: true, reduceMotion: false, frozenNow: artworkFixedNow) == .stillFrame)
        #expect(OverlayShaderRendererChoice.choice(kind: .liquid, quality: .full, pipelineAvailable: true,
                                                   animate: true, reduceMotion: false, frozenNow: nil) == .metal)

        var controller = OverlayShaderScaleController(ceiling: 0.5)
        let startScale = controller.scale
        let lowered = controller.update(frameTimeMilliseconds: 3.0, now: 1)
        #expect(lowered)
        #expect(controller.scale < startScale)
        for step in 0..<20 {
            _ = controller.update(frameTimeMilliseconds: 10.0, now: Double(step + 2))
        }
        #expect(controller.scale == CGFloat(TranscriberTheme.ArtworkTokens.shaderScaleFloor))
        #expect(controller.wantsStaticFallback)

        var raising = OverlayShaderScaleController(ceiling: 1.0)
        #expect(raising.scale == CGFloat(TranscriberTheme.ArtworkTokens.shaderScaleStandard))
        let firstCheap = raising.update(frameTimeMilliseconds: 0.2, now: 10)
        let secondCheap = raising.update(frameTimeMilliseconds: 0.2, now: 12.5)
        #expect(!firstCheap)
        #expect(secondCheap)
        #expect(raising.scale > CGFloat(TranscriberTheme.ArtworkTokens.shaderScaleStandard))
    }

    @Test("the artwork quality choice stores the selected tier")
    func artworkQualityStoresSelection() throws {
        let suite = "overlay-artwork-setting-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        #expect(AppearanceThemesActions.artworkQuality(defaults: defaults) == .full)
        AppearanceThemesActions.setArtworkQuality(.still, defaults: defaults)
        #expect(AppearanceThemesActions.artworkQuality(defaults: defaults) == .still)
        #expect(OverlayArtworkQuality.resolved(defaults: defaults) == .still)
        AppearanceThemesActions.setArtworkQuality(.reduced, defaults: defaults)
        #expect(AppearanceThemesActions.artworkQuality(defaults: defaults) == .reduced)
    }

    // MARK: - Compositions

    @Test("every composition renders at the fixed snapshot sizes inside the overlay artwork")
    func compositionsRenderAtFixedSizes() throws {
        let candidate = candidate()
        let context = context(candidate: candidate, urgency: OverlayUrgency(start: candidate.event.startDate))
        #expect(OverlayComposition.allCases.count == ThemeLayout.allCases.count)
        for composition in OverlayComposition.allCases {
            #expect(OverlayComposition(layout: composition.layout) == composition)
            for size in Self.fixedSizes {
                let image = try #require(render(OverlayCompositionView(composition: composition, context: context), size: size),
                                         "\(composition.rawValue) drew nothing at \(size.width)x\(size.height)")
                #expect(image.width == Int(size.width) && image.height == Int(size.height))
                print("OVERLAY-ARTWORK-RENDER \(composition.rawValue) \(Int(size.width))x\(Int(size.height))")
            }
        }

        for theme in OverlayThemeCatalog.builtIn {
            let composition = OverlayComposition(layout: theme.style.layout)
            let stage = ZStack {
                OverlayBackgroundView(theme: theme, quality: .still, animate: false,
                                      urgency: OverlayUrgency(start: candidate.event.startDate),
                                      now: artworkFixedNow)
                OverlayCompositionView(composition: composition, context: context)
            }
            for size in Self.fixedSizes {
                let image = try #require(render(stage, size: size), "\(theme.id) stage drew nothing at \(size.width)x\(size.height)")
                #expect(image.width == Int(size.width) && image.height == Int(size.height))
            }
        }
    }

    // MARK: - Urgency and Reduce Motion

    @Test("urgency motion intensifies toward the start and Reduce Motion removes it")
    func urgencyMotionAndReducedMotion() throws {
        let start = artworkFixedNow.addingTimeInterval(42)
        let urgency = OverlayUrgency(start: start)
        #expect(urgency.level(at: start.addingTimeInterval(-61)) == 0)
        #expect(urgency.level(at: start.addingTimeInterval(-60)) == 0)
        #expect(urgency.level(at: start) == 1)
        #expect(abs(urgency.level(at: start.addingTimeInterval(8)) - 0.25) < 0.0001)
        #expect(urgency.level(at: start.addingTimeInterval(-10)) > urgency.level(at: start.addingTimeInterval(-30)))
        #expect(urgency.extraTime(at: start.addingTimeInterval(-30)) > 0)
        #expect(urgency.sinceStart(start.addingTimeInterval(-1)) == nil)
        #expect(urgency.sinceStart(start) == 0)

        #expect(OverlayMeetingPhase.at(remaining: 400) == .calm)
        #expect(OverlayMeetingPhase.at(remaining: 200) == .approach)
        #expect(OverlayMeetingPhase.at(remaining: 30) == .final)
        #expect(OverlayMeetingPhase.at(remaining: -0.5) == .go)
        #expect(OverlayMeetingPhase.at(remaining: -5) == .late)

        let moment = OverlayMoment(start: start, now: artworkFixedNow, urgency: urgency)
        #expect(moment.phase == .final)
        #expect(moment.clock == "0:42")
        #expect(OverlaySpelledCountdown.text(for: moment) == "In forty-two seconds")

        #expect(OverlayUrgency.forOverlay(start: start, reactive: true, reduceMotion: true) == nil)
        #expect(OverlayUrgency.forOverlay(start: start, reactive: false, reduceMotion: false) == nil)
        #expect(OverlayUrgency.forOverlay(start: start, reactive: true, reduceMotion: false) != nil)

        for style in EntranceStyle.allCases {
            #expect(OverlayMotion.entranceAnimation(style, reduceMotion: true) == nil)
            #expect(OverlayMotion.entranceAnimation(style, reduceMotion: false) != nil)
        }
        #expect(OverlayMotion.animation(.linear(duration: 0.2), reduceMotion: true) == nil)
        #expect(OverlayMotion.animation(.linear(duration: 0.2), reduceMotion: false) != nil)
        #expect(!OverlayMotion.artworkAnimates(quality: .full, reduceMotion: true, frozenNow: nil))
        #expect(!OverlayMotion.artworkAnimates(quality: .still, reduceMotion: false, frozenNow: nil))
        #expect(!OverlayMotion.artworkAnimates(quality: .full, reduceMotion: false, frozenNow: artworkFixedNow))
        #expect(OverlayMotion.artworkAnimates(quality: .full, reduceMotion: false, frozenNow: nil))

        let candidate = candidate()
        let reducedContext = context(candidate: candidate, urgency: nil)
        let theme = OverlayThemeCatalog.named("aurora")
        let reducedStage = ZStack {
            OverlayBackgroundView(theme: theme, quality: .full, animate: true, urgency: nil)
            OverlayCompositionView(composition: OverlayComposition(layout: theme.style.layout), context: reducedContext)
        }
        let reducedImage = try #require(render(reducedStage, size: CGSize(width: 1120, height: 790), frozenNow: nil),
                                        "the reduced motion overlay drew nothing")
        #expect(reducedImage.width == 1120)
    }
}
