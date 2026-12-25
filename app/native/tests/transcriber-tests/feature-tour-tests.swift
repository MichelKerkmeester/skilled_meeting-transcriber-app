// ───────────────────────────────────────────────────────────────
// MODULE: Feature Tour Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import Testing
import SwiftUI
@testable import TranscriberApp

@Suite("Feature tour")
struct FeatureTourTests {
    private let tour = FeatureTourCatalog.latest

    @Test("The tour card and its spotlight take the overlay elevation and a named, reducible motion")
    func sharedElevationAndMotion() throws {
        let source = try String(contentsOf: URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("sources/native-app/feature-tour-view.swift"), encoding: .utf8)
        #expect(source.components(separatedBy: ".transcriberElevation(.overlay)").count == 4)
        #expect(!source.contains(".shadow("))
        #expect(source.contains("TranscriberMotion.animation(TranscriberMotion.reveal, reduceMotion: reduceMotion)"))
    }

    @Test("the tour footer steps with arrows and ends with a check")
    func footerGlyphs() throws {
        let source = try String(contentsOf: URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("sources/native-app/feature-tour-view.swift"), encoding: .utf8)
        #expect(source.contains("TranscriberButtonLabel(\"Back\", leading: .arrowLeft)"))
        #expect(source.contains("TranscriberButtonLabel(\"Next\", trailing: .arrowRight)"))
        #expect(source.contains("TranscriberButtonLabel(\"Done\", leading: .check)"))
    }

    @MainActor @Test("new badges dismiss individually and remain dismissed across relaunches")
    func featureDiscoveryPersistence() throws {
        let suite = "transcriber.feature-discovery.tests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = NewFeatureDiscovery(defaults: defaults)
        #expect(NewFeature.allCases.allSatisfy(store.isNew))
        store.markUsed(.chat)
        store.markUsed(.chat)
        #expect(!store.isNew(.chat))
        #expect(store.isNew(.granolaImport))
        let reopened = NewFeatureDiscovery(defaults: try #require(UserDefaults(suiteName: suite)))
        #expect(!reopened.isNew(.chat))
        #expect(reopened.isNew(.granolaImport))
        #expect(defaults.stringArray(forKey: "featureDiscovery.0.8.6.seen") == ["chat"])
        #expect(NewFeatureDiscovery(defaults: defaults, release: "next").isNew(.chat))
        #expect(NewFeature.sidebar(.meetingChat) == .chat)
        #expect(NewFeature.sidebar(.dictations) == nil)
        #expect(NewFeature.sidebar(.settings) == nil)
        #expect(NewFeature.setting("buffered_live_dictation") == .liveDictation)
        #expect(NewFeature.setting("cotypist_enabled") == .cotypist)
        #expect(NewFeature.setting("dictation_format_preset_com.example") == .appFormatting)
        #expect(NewFeature.setting("quill_enabled") == nil)
    }

    @Test("settings tour scrolling only targets its mounted destination pane")
    func settingsScrollOwnership() {
        #expect(SettingsTourScrollRequest(target: .meetingSummaryProvider, pane: .meetings).scrollTarget == .meetingSummaryProvider)
        #expect(SettingsTourScrollRequest(target: .meetingSummaryProvider, pane: .general).scrollTarget == nil)
        #expect(SettingsTourScrollRequest(target: .quillSettings, pane: .experimental).scrollTarget == .quillSettings)
        #expect(SettingsTourScrollRequest(target: .insightsEntry, pane: .general).scrollTarget == nil)
        #expect(SettingsTourScrollRequest(target: nil, pane: .meetings).scrollTarget == nil)
        #expect(SettingsTourScrollRequest(target: .appFormatting, pane: .dictation).scrollTarget == .appFormatting)
        #expect(SettingsTourScrollRequest(target: .cotypistSettings, pane: .dictation).scrollTarget == nil)
    }

    @Test("marketing versions compare numeric components and ignore prerelease suffixes")
    func versionComparison() throws {
        #expect(try #require(MarketingVersion("0.8.3")) < #require(MarketingVersion("0.8.6")))
        #expect(try #require(MarketingVersion("0.8.6")) == #require(MarketingVersion("0.8.6.0")))
        #expect(try #require(MarketingVersion("0.8.6-preprod.2")) == #require(MarketingVersion("0.8.6")))
        #expect(MarketingVersion("not-a-version") == nil)
        #expect(MarketingVersion("999999999999999999999999.0") == nil)
        #expect(tour.displayVersion == "0.8.6")
        #expect(FeatureTour(version: "0.8.0", steps: []).displayVersion == "0.8")
    }

    @Test("target frame tracking ignores subpixel layout churn")
    func frameTrackingTolerance() {
        let current: [FeatureTourTarget: CGRect] = [
            .insightsEntry: CGRect(x: 20, y: 30, width: 200, height: 80)
        ]
        #expect(!FeatureTourFrameTracking.hasMeaningfulChange(
            from: current,
            to: [.insightsEntry: CGRect(x: 20.25, y: 30.25, width: 200, height: 80)]
        ))
        #expect(FeatureTourFrameTracking.hasMeaningfulChange(
            from: current,
            to: [.insightsEntry: CGRect(x: 21, y: 30, width: 200, height: 80)]
        ))
        #expect(FeatureTourFrameTracking.hasMeaningfulChange(
            from: current,
            to: [.meetingsSidebar: CGRect(x: 20, y: 30, width: 200, height: 80)]
        ))
    }

    @Test("callout layout uses rendered height and falls back to a visible edge")
    func calloutLayout() {
        let container = CGSize(width: 900, height: 600)
        let callout = CGSize(width: 380, height: 310)
        let bottomTarget = CGRect(x: 280, y: 500, width: 220, height: 50)

        let bottomPosition = FeatureTourCalloutLayout.position(
            spotlight: bottomTarget,
            containerSize: container,
            calloutSize: callout,
            target: .liveCaptionsSetting
        )
        #expect(bottomPosition.y < bottomTarget.minY)

        let topTarget = CGRect(x: 280, y: 30, width: 220, height: 50)
        let abovePreferred = FeatureTourCalloutLayout.position(
            spotlight: topTarget,
            containerSize: container,
            calloutSize: callout,
            target: .experimentalModels
        )
        #expect(abovePreferred.y > topTarget.maxY)

        let calloutFrame = CGRect(
            x: abovePreferred.x - callout.width / 2,
            y: abovePreferred.y - callout.height / 2,
            width: callout.width,
            height: callout.height
        )
        #expect(calloutFrame.minX >= 20)
        #expect(calloutFrame.maxX <= container.width - 20)
        #expect(calloutFrame.minY >= 20)
        #expect(calloutFrame.maxY <= container.height - 20)

        let importButton = CGRect(x: 700, y: 40, width: 100, height: 32)
        let importPosition = FeatureTourCalloutLayout.position(
            spotlight: importButton, containerSize: container,
            calloutSize: callout, target: .granolaImport
        )
        #expect(importPosition.y - callout.height / 2 > importButton.maxY)
        #expect(importPosition.x + callout.width / 2 <= container.width - 20)
    }

    // The lengths are those of 150 percent, passed in so the live zoom is never moved. The height
    // stands for wrapped words: the fewer lines a wider card needs, the lower it is.
    private func placedOverCleanupRow(
        in container: CGSize, spotlight: CGRect, height: (CGFloat) -> CGFloat
    ) -> FeatureTourCalloutPlacement {
        FeatureTourCalloutLayout.placement(
            spotlight: spotlight, containerSize: container, target: .cleanupModels, cardWidth: 570,
            margin: 30, gap: 36, minimumRoom: CGSize(width: 420, height: 300), naturalHeight: height
        )
    }

    private func wrappedCardHeight(_ width: CGFloat) -> CGFloat {
        234 + 29 * (3_000 / (width - 60)).rounded(.up)
    }

    @Test("A card that no edge holds widens beside the spotlight, and keeps the gap to it")
    func calloutWidensForLowWindow() {
        let spot = CGRect(x: 293, y: 425, width: 692, height: 78)
        let placed = placedOverCleanupRow(in: CGSize(width: 1410, height: 690), spotlight: spot,
                                          height: wrappedCardHeight)
        #expect(!placed.isCapped)
        #expect(placed.frame.width > 570)
        #expect(placed.frame.width <= 1350)
        #expect(placed.frame.height == wrappedCardHeight(placed.frame.width))
        #expect(wrappedCardHeight(placed.frame.width - 2) > spot.minY - 36 - 30, "no narrower card fits")
        #expect(placed.frame.minX >= 30 && placed.frame.maxX <= 1380)
        #expect(placed.frame.minY >= 30)
        #expect(abs(placed.frame.maxY - (spot.minY - 36)) < 0.001)
        #expect(!placed.frame.intersects(spot))
    }

    @Test("A card no width makes low enough is capped to the room, so its words scroll")
    func calloutCapsItsHeight() {
        let spot = CGRect(x: 293, y: 425, width: 692, height: 78)
        let placed = placedOverCleanupRow(in: CGSize(width: 1410, height: 690), spotlight: spot,
                                          height: { _ in 408 })
        #expect(placed.isCapped)
        #expect(placed.frame.width == 1350)
        #expect(placed.frame.height == spot.minY - 36 - 30)
        #expect(placed.frame.minY == 30)
        #expect(!placed.frame.intersects(spot))
    }

    @Test("A card that an edge holds keeps its size and place")
    func calloutKeepsItsShapeWhereItFits() {
        let spot = CGRect(x: 293, y: 480, width: 928, height: 78)
        let placed = placedOverCleanupRow(in: CGSize(width: 1225, height: 800), spotlight: spot,
                                          height: { _ in 408 })
        #expect(!placed.isCapped)
        #expect(placed.frame == CGRect(x: spot.midX - 285, y: spot.minY - 36 - 408, width: 570, height: 408))
    }

    @Test("The expanded spotlight stays inside the window at a sidebar edge")
    func spotlightStaysInsideWindow() throws {
        let container = CGSize(width: 1225, height: 800)
        let sidebar = CGRect(x: 0, y: 600, width: 195, height: 40)
        let clamped = try #require(FeatureTourSpotlightGeometry.expanded(sidebar, in: container))
        #expect(clamped.minX >= rem(4) - 0.001)
        #expect(clamped.maxX <= container.width - rem(4) + 0.001)
        #expect(clamped.minY >= rem(4) - 0.001)
        #expect(clamped.maxY <= container.height - rem(4) + 0.001)
        // The ring stays four points inside the window, so it covers the sidebar where that inset leaves it.
        let insideWindow = CGRect(origin: .zero, size: container).insetBy(dx: rem(4), dy: rem(4))
        #expect(clamped == sidebar.insetBy(dx: -rem(4), dy: -rem(4)).intersection(insideWindow))
        #expect(clamped.contains(sidebar.intersection(insideWindow)))
        let inside = CGRect(x: 200, y: 100, width: 100, height: 40)
        let grown = try #require(FeatureTourSpotlightGeometry.expanded(inside, in: container))
        #expect(grown == inside.insetBy(dx: -rem(4), dy: -rem(4)))
        #expect(FeatureTourSpotlightGeometry.expanded(CGRect(x: -500, y: -500, width: 10, height: 10),
                                                     in: container) == nil)
    }

    @Test("tour background hit region leaves the real control interactive")
    func spotlightAllowsInteraction() {
        let shape = FeatureTourDimmingShape(
            spotlight: CGRect(x: 100, y: 100, width: 200, height: 60), cornerRadius: 10
        )
        let path = shape.path(in: CGRect(x: 0, y: 0, width: 900, height: 600))
        #expect(!path.contains(CGPoint(x: 200, y: 130), eoFill: true))
        #expect(path.contains(CGPoint(x: 50, y: 50), eoFill: true))
        let regions = FeatureTourHitRegions.background(around: shape.spotlight, in: CGRect(x: 0, y: 0, width: 900, height: 600))
        #expect(!regions.contains { $0.contains(CGPoint(x: 200, y: 130)) })
        for point in [CGPoint(x: 200, y: 50), CGPoint(x: 50, y: 130), CGPoint(x: 400, y: 130), CGPoint(x: 200, y: 300)] {
            #expect(regions.filter { $0.contains(point) }.count == 1)
        }
        let clipped = FeatureTourHitRegions.background(around: CGRect(x: -20, y: -10, width: 80, height: 40), in: CGRect(x: 0, y: 0, width: 900, height: 600))
        #expect(clipped.allSatisfy { $0.minX >= 0 && $0.minY >= 0 && $0.maxX <= 900 && $0.maxY <= 600 })
        #expect(!clipped.contains { $0.contains(CGPoint(x: 20, y: 10)) })
    }

    @Test("missing meeting targets keep the callout centered and available")
    func missingMeetingTargetLayout() {
        let position = FeatureTourCalloutLayout.position(
            spotlight: nil,
            containerSize: CGSize(width: 900, height: 600),
            calloutSize: CGSize(width: 380, height: 310),
            target: .meetingRetranscription
        )
        #expect(position == CGPoint(x: 450, y: 300))
    }

    @Test("dashboard presentation waits for its first ordered layout")
    func dashboardPresentationReadiness() {
        var readiness = DashboardPresentationReadiness<String>()

        let queuedBeforeReady = readiness.enqueue("feature tour")
        let firstLayoutRequest = readiness.requestInitialLayout()
        let duplicateLayoutRequest = readiness.requestInitialLayout()
        #expect(queuedBeforeReady == [])
        #expect(firstLayoutRequest)
        #expect(!duplicateLayoutRequest)

        readiness.cancelInitialLayout()
        let retriedLayoutRequest = readiness.requestInitialLayout()
        #expect(!readiness.isReady)
        #expect(retriedLayoutRequest)

        let firstLayoutActions = readiness.completeInitialLayout()
        let readyLayoutRequest = readiness.requestInitialLayout()
        let immediateActions = readiness.enqueue("future tour")
        #expect(firstLayoutActions == ["feature tour"])
        #expect(readiness.isReady)
        #expect(!readyLayoutRequest)
        #expect(immediateActions == ["future tour"])
    }

    @Test("existing users without legacy version markers see the first feature tour")
    func legacyUpgrade() {
        #expect(FeatureTourPresentationPolicy.shouldPresentAutomatically(
            currentVersion: "0.8.6",
            previousVersion: nil,
            lastPresentedTourVersion: nil,
            hasCompletedOnboarding: true,
            tour: tour
        ))
    }

    @Test("fresh installs and pre-target versions do not see the tour")
    func ineligibleLaunches() {
        #expect(!FeatureTourPresentationPolicy.shouldPresentAutomatically(
            currentVersion: "0.8.6",
            previousVersion: nil,
            lastPresentedTourVersion: nil,
            hasCompletedOnboarding: false,
            tour: tour
        ))
        #expect(!FeatureTourPresentationPolicy.shouldPresentAutomatically(
            currentVersion: "0.8.5",
            previousVersion: "0.8.3",
            lastPresentedTourVersion: nil,
            hasCompletedOnboarding: true,
            tour: tour
        ))
    }

    @Test("upgrade crossing the target version presents once")
    func crossingTarget() {
        #expect(FeatureTourPresentationPolicy.shouldPresentAutomatically(
            currentVersion: "0.8.6-preprod.2",
            previousVersion: "0.8.5",
            lastPresentedTourVersion: "0.8.5",
            hasCompletedOnboarding: true,
            tour: tour
        ))
        #expect(!FeatureTourPresentationPolicy.shouldPresentAutomatically(
            currentVersion: "0.8.6",
            previousVersion: "0.8.5",
            lastPresentedTourVersion: "0.8.6",
            hasCompletedOnboarding: true,
            tour: tour
        ))
        #expect(!FeatureTourPresentationPolicy.shouldPresentAutomatically(
            currentVersion: "0.8.5",
            previousVersion: "0.8.3",
            lastPresentedTourVersion: nil,
            hasCompletedOnboarding: true,
            tour: tour
        ))
    }

    @Test("prerelease upgrade at the target version presents only to established users")
    func prereleaseUpgradeAtTargetVersion() {
        #expect(FeatureTourPresentationPolicy.shouldPresentAutomatically(
            currentVersion: "0.8.6-preprod.2",
            previousVersion: "0.8.6-preprod.1",
            lastPresentedTourVersion: "0.8.5",
            hasCompletedOnboarding: true,
            tour: tour
        ))
        #expect(!FeatureTourPresentationPolicy.shouldPresentAutomatically(
            currentVersion: "0.8.6-preprod.2",
            previousVersion: "0.8.6-preprod.2",
            lastPresentedTourVersion: nil,
            hasCompletedOnboarding: true,
            tour: tour
        ))
    }

    @Test("0.8.6 highlights cover the agreed features without promoting failure recovery")
    func catalogShape() {
        #expect(tour.version == "0.8.6")
        #expect(tour.steps.count == 10)
        #expect(Set(tour.steps.map(\.id)).count == tour.steps.count)
        #expect(tour.steps.map(\.target) == [
            .granolaImport, .chatSidebar, .liveDictation, .quillSettings,
            .cotypistSettings, .appFormatting, .meetingsSidebar, .searchSidebar,
            .modelLibrary, .cleanupModels,
        ])
        #expect(tour.steps.first?.id == "granola-import")
        #expect(tour.steps.first?.icon == .symbol("square.and.arrow.down"))
        #expect(FeatureTourTarget.granolaImport.navigationRoute == .meetingsBrowser)
        #expect(tour.steps.first(where: { $0.id == "quill-assistant" })?.icon == .quill)
        #expect(!tour.steps.contains { $0.id.contains("recovery") })
        #expect(FeatureTourTarget.chatSidebar.navigationRoute == .tab(.meetingChat))
        #expect(FeatureTourTarget.searchSidebar.navigationRoute == .meetingsBrowser)
        #expect(FeatureTourTarget.insightsEntry.navigationRoute == .meetingsBrowser)
        #expect(FeatureTourTarget.cleanupModels.navigationRoute == .models(.postProcessing))
    }

    @Test("models scrolling rejects superseded categories and unrelated settings targets")
    func modelsScrollOwnership() {
        #expect(ModelsTourScrollRequest(target: .modelLibrary, category: .dictation).scrollTarget == .modelLibrary)
        #expect(ModelsTourScrollRequest(target: .modelLibrary, category: .postProcessing).scrollTarget == nil)
        #expect(ModelsTourScrollRequest(target: .cleanupModels, category: .postProcessing).scrollTarget == .cleanupModels)
        #expect(ModelsTourScrollRequest(target: .cleanupModels, category: .dictation).scrollTarget == nil)
        #expect(ModelsTourScrollRequest(target: .bodhanFlexCard, category: .dictation).scrollTarget == .bodhanFlexCard)
        #expect(ModelsTourScrollRequest(target: .experimentalModels, category: .dictation).scrollTarget == .experimentalModels)
        #expect(ModelsTourScrollRequest(target: .quillSettings, category: .quill).scrollTarget == nil)
        #expect(ModelsTourScrollRequest(target: nil, category: .dictation).scrollTarget == nil)
    }

    @Test("tour sidebar destinations keep targets in both sidebar layouts")
    func sidebarTargets() {
        #expect(DashboardTab.meetingChat.sidebarFeatureTourTarget == .chatSidebar)
        #expect(DashboardTab.meetings.sidebarFeatureTourTarget == .meetingsSidebar)
        // The figures above the lists may be off, so the Insights step points at the row that is
        // always there. Meetings is the page behind it.
        #expect(DashboardTab.insights.sidebarFeatureTourTarget == .insightsEntry)
        #expect(DashboardTab.dictations.sidebarFeatureTourTarget == nil)
        #expect(DashboardTab.settings.sidebarFeatureTourTarget == nil)
    }

    /// Fails when the wide row or the rail glyph stops publishing its frame, which leaves the
    /// Insights step without a spotlight, or when something on the page publishes it instead.
    @Test("the Insights step finds its sidebar row on Meetings, wide and on the rail",
          arguments: [CGFloat(1225), 740])
    @MainActor
    func insightsStepFindsItsRow(windowWidth: CGFloat) async throws {
        @MainActor final class Log { var frame: CGRect? }
        let log = Log()
        let library = SampleLibrary.preview { library in library.controller.showMeetingsHome(folderID: nil) }
        defer { try? FileManager.default.removeItem(at: library.support) }
        let size = NSSize(width: rem(windowWidth), height: rem(800))
        let onRail = DashboardWindowLayout.usesCompactSidebar(width: size.width)
        #expect(onRail == (windowWidth == 740))
        let column = CGRect(x: 0, y: 0, width: DashboardWindowLayout.inlineWidth(for: onRail ? .rail : .inline),
                            height: size.height)
        let window = OffscreenFocusWindow(NSHostingView(rootView:
            DashboardRootView(appState: library.controller.appState, controller: library.controller)
                .onPreferenceChange(FeatureTourTargetPreferenceKey.self) { log.frame = $0[.insightsEntry] }), size: size)
        defer { window.orderOut(nil) }
        var isInColumn: Bool {
            guard let frame = log.frame, !frame.isEmpty else { return false }
            return column.insetBy(dx: -0.5, dy: -0.5).contains(frame)
        }
        // The first pass can still draw the wide column in a narrow window.
        try await window.settle { isInColumn }
        #expect(library.controller.appState.selectedTab == .meetings)
        #expect(isInColumn, "Insights frame: \(String(describing: log.frame)), column: \(column)")
    }

    @Test("settings targets follow their current settings sections")
    func settingsNavigationRoutes() {
        #expect(FeatureTourTarget.quillSettings.navigationRoute == .settings(.experimental))
        #expect(FeatureTourTarget.dictationProviderSetting.navigationRoute == .settings(.dictation))
        #expect(FeatureTourTarget.cloudCleanupSetting.navigationRoute == .settings(.dictation))
        #expect(FeatureTourTarget.liveDictation.navigationRoute == .settings(.dictation))
        #expect(FeatureTourTarget.appFormatting.navigationRoute == .settings(.dictation))
        #expect(FeatureTourTarget.cotypistSettings.navigationRoute == .settings(.experimental))
    }

    @Test("model feature-tour targets resolve routes without UI state")
    func modelNavigationRoutes() {
        #expect(FeatureTourTarget.parakeetFamilyCard.navigationRoute == .models(.dictation))
        #expect(FeatureTourTarget.bodhanFlexCard.navigationRoute == .models(.dictation))
        #expect(FeatureTourTarget.streamingModels.navigationRoute == .models(.streaming))
        #expect(FeatureTourTarget.experimentalModels.navigationRoute == .models(.dictation))
    }

    @Test("store suppresses fresh installs and presents a legacy upgrade only once")
    func storeLifecycle() throws {
        let suiteName = "FeatureTourTests.storeLifecycle.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let store = FeatureTourStore(defaults: defaults)

        #expect(store.automaticTour(
            currentVersion: "0.8.6",
            hasCompletedOnboarding: false,
            canPresent: false
        ) == nil)

        // A fresh install that later completes onboarding is already recorded at
        // 0.8.6 and does not receive a second onboarding-like flow.
        #expect(store.automaticTour(
            currentVersion: "0.8.6",
            hasCompletedOnboarding: true,
            canPresent: true
        ) == nil)

        defaults.removePersistentDomain(forName: suiteName)
        let legacyStore = FeatureTourStore(defaults: defaults)
        let presented = try #require(legacyStore.automaticTour(
            currentVersion: "0.8.6",
            hasCompletedOnboarding: true,
            canPresent: true
        ))
        legacyStore.markOffered(presented)

        #expect(legacyStore.automaticTour(
            currentVersion: "0.8.6",
            hasCompletedOnboarding: true,
            canPresent: true
        ) == nil)
    }

    @Test("permission repair defers the tour without consuming upgrade eligibility")
    func permissionRepairDeferral() throws {
        let suiteName = "FeatureTourTests.permissionRepair.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let store = FeatureTourStore(defaults: defaults)

        #expect(store.automaticTour(
            currentVersion: "0.8.6",
            hasCompletedOnboarding: true,
            canPresent: false
        ) == nil)
        #expect(store.automaticTour(
            currentVersion: "0.8.6",
            hasCompletedOnboarding: true,
            canPresent: true
        ) != nil)
    }
}
