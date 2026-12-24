// ───────────────────────────────────────────────────────────────
// MODULE: Browser Meeting Activity Collector Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import Testing
@testable import TranscriberApp

@Suite("BrowserMeetingActivityCollector")
struct BrowserMeetingActivityCollectorTests {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    @Test("ScriptingBridge browser allowlist stays aligned with meeting browser resolver")
    func scriptingBridgeBrowserAllowlistStaysAlignedWithMeetingBrowserResolver() {
        #expect(
            BrowserMeetingActivityCollector.scriptingBridgeActiveTabBrowserBundleIDs
                == Set(MeetingCandidateResolver.browserApps.keys)
        )
    }

    private func chrome(isActive: Bool) -> RunningAppSnapshot {
        RunningAppSnapshot(
            bundleID: "com.google.Chrome",
            appName: "Chrome",
            processIdentifier: 1234,
            isActive: isActive
        )
    }

    private func brave(isActive: Bool) -> RunningAppSnapshot {
        RunningAppSnapshot(
            bundleID: "com.brave.Browser",
            appName: "Brave Browser",
            processIdentifier: 4321,
            isActive: isActive
        )
    }

    @Test("a background meeting tab keeps the room present and unreadable tabs stay unknown")
    func backgroundTabRoomPresence() {
        let normalized = MeetingURLNormalizer.normalize("https://meet.google.com/aaa-bbbb-ccc")!
        let app = chrome(isActive: true)
        var tabs: [String?]? = ["https://example.com", normalized.url]
        let collector = BrowserMeetingActivityCollector(roomTabsProbeProvider: { _ in tabs })
        #expect(collector.openRoomPresence(
            normalizedURL: normalized.url,
            browserBundleID: app.bundleID,
            runningApps: [app]
        ) == true)

        tabs = ["https://example.com"]
        #expect(collector.openRoomPresence(
            normalizedURL: normalized.url,
            browserBundleID: app.bundleID,
            runningApps: [app]
        ) == false)

        tabs = ["https://example.com", nil]
        #expect(collector.openRoomPresence(
            normalizedURL: normalized.url,
            browserBundleID: app.bundleID,
            runningApps: [app]
        ) == nil)

        tabs = nil
        #expect(collector.openRoomPresence(
            normalizedURL: normalized.url,
            browserBundleID: app.bundleID,
            runningApps: [app]
        ) == nil)
    }

    private final class TabNode {
        let role: String?
        let tabs: [TabNode]?
        let children: [TabNode]?
        init(_ role: String?, tabs: [TabNode]? = nil, children: [TabNode]? = nil) {
            self.role = role
            self.tabs = tabs
            self.children = children
        }
    }

    private func walk(_ window: TabNode, isExpired: () -> Bool = { false }) -> [TabNode]? {
        BrowserTabGroupWalk.tabs(in: window, role: { $0.role }, tabs: { $0.tabs },
                                 children: { $0.children }, isExpired: isExpired)
    }

    @Test("every tab group of a window is read and one unreadable group leaves the room unknown")
    func tabWalkReadsEveryGroup() {
        let first = TabNode("AXTab")
        let meeting = TabNode("AXTab")
        let readable = TabNode("AXTabGroup", tabs: [first])
        let nested = TabNode("AXGroup", children: [TabNode("AXTabGroup", children: [meeting])])
        let all = walk(TabNode("AXWindow", children: [readable, nested]))
        #expect(all?.count == 2)
        #expect(all?.contains { $0 === meeting } == true)
        #expect(walk(TabNode("AXWindow", children: [readable, TabNode("AXTabGroup")])) == nil)
        #expect(walk(TabNode("AXWindow", children: [TabNode("AXGroup")])) == nil)
        #expect(walk(TabNode("AXWindow", children: [readable]), isExpired: { true }) == nil)
    }

    @Test("a failed read beside a readable tab group leaves the room unknown")
    func tabWalkFailedReadIsUnknown() {
        let readable = TabNode("AXTabGroup", tabs: [TabNode("AXTab")])
        // A button without children is no failed read.
        #expect(walk(TabNode("AXWindow", children: [readable, TabNode("AXButton", children: [])]))?.count == 1)
        #expect(walk(TabNode("AXWindow", children: [readable, TabNode("AXGroup")])) == nil)
        #expect(walk(TabNode("AXWindow", children: [readable, TabNode(nil, children: [])])) == nil)
        #expect(walk(TabNode("AXWindow", children: [readable, TabNode("AXTabGroup", children: [])])) == nil)
        let nested = TabNode("AXGroup", children: [TabNode("AXTabGroup")])
        #expect(walk(TabNode("AXWindow", children: [readable, nested])) == nil)
        #expect(walk(TabNode("AXWindow")) == nil)
        // The time runs out during the last read.
        var checks = 0
        #expect(walk(TabNode("AXWindow", children: [readable]), isExpired: { checks += 1; return checks > 2 }) == nil)
        #expect(checks == 3)
    }

    @Test("a front non-meeting document without a tab strip is unknown, not gone")
    func frontDocumentOnlyRoomPresenceIsUnknown() {
        let normalized = MeetingURLNormalizer.normalize("https://meet.google.com/aaa-bbbb-ccc")!
        let app = chrome(isActive: true)
        let collector = BrowserMeetingActivityCollector(
            documentURLProbeProvider: { _ in .nonMeetingDocument(isFocused: true) }
        )
        #expect(collector.openRoomPresence(
            normalizedURL: normalized.url,
            browserBundleID: app.bundleID,
            runningApps: [app]
        ) == nil)
    }

    @Test("automation failure does not invent a meeting and recovers on a later lookup")
    func automationFailureThenRecovery() async {
        var result: BrowserActiveTabProbeResult = .failed(-1743)
        let collector = BrowserMeetingActivityCollector(
            documentURLProbeProvider: { _ in .noDocumentURL },
            activeTabProbeResultProvider: { _ in result }
        )
        let failed = await collector.collect(runningApps: [chrome(isActive: true)], refresh: true, now: now)
        #expect(failed.isEmpty)
        result = .url("https://meet.google.com/pwm-txwq-txy")
        let recovered = await collector.collect(runningApps: [chrome(isActive: true)], refresh: true, now: now.addingTimeInterval(1))
        #expect(recovered.first?.platform == .googleMeet)
    }

    @Test("refresh probes inactive uncached browsers")
    func refreshProbesInactiveUncachedBrowsers() async {
        let collector = BrowserMeetingActivityCollector(
            focusedDocumentURLProvider: { app in
                app.bundleID == "com.google.Chrome" ? "https://meet.google.com/pwm-txwq-txy" : nil
            }
        )

        let meetings = await collector.collect(
            runningApps: [chrome(isActive: false)],
            refresh: true,
            now: now,
            shouldAttemptActiveTabFallback: { _ in false }
        )

        #expect(meetings.map(\.normalizedID) == ["googleMeet:meet.google.com/pwm-txwq-txy"])
        #expect(meetings.first?.isFocused == false)
    }

    @Test("refresh clears stale cached room when focused document is not a meeting URL")
    func refreshClearsStaleCachedRoomWhenFocusedDocumentIsNotMeetingURL() async {
        var focusedURL: String? = "https://meet.google.com/pwm-txwq-txy"
        let collector = BrowserMeetingActivityCollector(
            focusedDocumentURLProvider: { _ in focusedURL }
        )

        let first = await collector.collect(
            runningApps: [chrome(isActive: true)],
            refresh: true,
            now: now,
            shouldAttemptActiveTabFallback: { _ in false }
        )

        focusedURL = "https://example.com"
        let second = await collector.collect(
            runningApps: [chrome(isActive: false)],
            refresh: true,
            now: now.addingTimeInterval(1),
            shouldAttemptActiveTabFallback: { _ in false }
        )
        let cachedAfterFailedRefresh = await collector.collect(
            runningApps: [chrome(isActive: false)],
            refresh: false,
            now: now.addingTimeInterval(2),
            shouldAttemptActiveTabFallback: { _ in false }
        )

        #expect(first.count == 1)
        #expect(second.isEmpty)
        #expect(cachedAfterFailedRefresh.isEmpty)
    }

    @Test("refresh falls through to active-tab fallback when document URL is not a meeting")
    func refreshFallsThroughToActiveTabFallbackWhenDocumentURLIsNotMeeting() async {
        let collector = BrowserMeetingActivityCollector(
            focusedDocumentURLProvider: { _ in "https://example.com" },
            activeTabURLProvider: { _ in "https://meet.google.com/pwm-txwq-txy" }
        )

        let meetings = await collector.collect(
            runningApps: [chrome(isActive: false)],
            refresh: true,
            now: now,
            shouldAttemptActiveTabFallback: { _ in true }
        )

        #expect(meetings.map(\.normalizedID) == ["googleMeet:meet.google.com/pwm-txwq-txy"])
    }

    @Test("refresh prefers listed meeting URL over focused non-meeting document")
    func refreshPrefersListedMeetingURLOverFocusedNonMeetingDocument() async {
        let collector = BrowserMeetingActivityCollector(
            focusedDocumentURLProvider: { _ in "https://example.com" },
            documentURLProbeProvider: { _ in
                .meeting(
                    MeetingURLNormalizer.normalize("https://meet.google.com/pwm-txwq-txy")!,
                    isFocused: false
                )
            }
        )

        let meetings = await collector.collect(
            runningApps: [chrome(isActive: true)],
            refresh: true,
            now: now,
            shouldAttemptActiveTabFallback: { _ in false }
        )

        #expect(meetings.map(\.normalizedID) == ["googleMeet:meet.google.com/pwm-txwq-txy"])
        #expect(meetings.first?.isFocused == false)
    }

    @Test("refresh skips cached room when ordinary active-tab fallback probe is throttled")
    func refreshSkipsCachedRoomWhenOrdinaryActiveTabFallbackProbeIsThrottled() async {
        var activeTabURL: String? = "https://meet.google.com/pwm-txwq-txy"
        let collector = BrowserMeetingActivityCollector(
            activeTabURLProvider: { _ in activeTabURL }
        )

        let first = await collector.collect(
            runningApps: [chrome(isActive: false)],
            refresh: true,
            now: now,
            shouldAttemptActiveTabFallback: { _ in true }
        )

        activeTabURL = nil
        let second = await collector.collect(
            runningApps: [chrome(isActive: false)],
            refresh: true,
            now: now.addingTimeInterval(1),
            shouldAttemptActiveTabFallback: { _ in false }
        )
        let cachedAfterSkippedRefresh = await collector.collect(
            runningApps: [chrome(isActive: false)],
            refresh: false,
            now: now.addingTimeInterval(2),
            shouldAttemptActiveTabFallback: { _ in false }
        )

        #expect(first.count == 1)
        #expect(second.isEmpty)
        #expect(cachedAfterSkippedRefresh.map(\.normalizedID) == ["googleMeet:meet.google.com/pwm-txwq-txy"])
    }

    @Test("refresh returns cached room when active-tab fallback times out")
    func refreshReturnsCachedRoomWhenActiveTabFallbackTimesOut() async {
        var activeTabResult: BrowserActiveTabProbeResult = .url("https://meet.google.com/pwm-txwq-txy")
        var documentURLProbe: BrowserDocumentURLProbeResult = .noDocumentURL
        let collector = BrowserMeetingActivityCollector(
            documentURLProbeProvider: { _ in documentURLProbe },
            activeTabProbeResultProvider: { _ in activeTabResult }
        )

        let first = await collector.collect(
            runningApps: [chrome(isActive: true)],
            refresh: true,
            now: now,
            shouldAttemptActiveTabFallback: { _ in true }
        )

        activeTabResult = .timedOut
        let second = await collector.collect(
            runningApps: [chrome(isActive: true)],
            refresh: true,
            now: now.addingTimeInterval(1),
            shouldAttemptActiveTabFallback: { _ in true }
        )
        let cachedAfterTimeout = await collector.collect(
            runningApps: [chrome(isActive: true)],
            refresh: false,
            now: now.addingTimeInterval(2),
            shouldAttemptActiveTabFallback: { _ in false }
        )
        let throttledAfterTimeout = await collector.collect(
            runningApps: [chrome(isActive: true)],
            refresh: true,
            now: now.addingTimeInterval(3),
            shouldAttemptActiveTabFallback: { _ in false }
        )

        documentURLProbe = .nonMeetingDocument(isFocused: false)
        let throttledAfterBackgroundNonMeetingDocument = await collector.collect(
            runningApps: [chrome(isActive: true)],
            refresh: true,
            now: now.addingTimeInterval(4),
            shouldAttemptActiveTabFallback: { _ in false }
        )

        documentURLProbe = .nonMeetingDocument(isFocused: true)
        let clearedByNonMeetingDocument = await collector.collect(
            runningApps: [chrome(isActive: true)],
            refresh: true,
            now: now.addingTimeInterval(5),
            shouldAttemptActiveTabFallback: { _ in false }
        )
        let cachedAfterNonMeetingDocument = await collector.collect(
            runningApps: [chrome(isActive: true)],
            refresh: false,
            now: now.addingTimeInterval(6),
            shouldAttemptActiveTabFallback: { _ in false }
        )

        #expect(first.count == 1)
        #expect(second.map(\.normalizedID) == ["googleMeet:meet.google.com/pwm-txwq-txy"])
        #expect(cachedAfterTimeout.map(\.normalizedID) == ["googleMeet:meet.google.com/pwm-txwq-txy"])
        #expect(throttledAfterTimeout.map(\.normalizedID) == ["googleMeet:meet.google.com/pwm-txwq-txy"])
        #expect(throttledAfterBackgroundNonMeetingDocument.map(\.normalizedID) == ["googleMeet:meet.google.com/pwm-txwq-txy"])
        #expect(clearedByNonMeetingDocument.isEmpty)
        #expect(cachedAfterNonMeetingDocument.isEmpty)
    }

    @Test("refresh clears cache when active-tab fallback probe runs and finds no meeting URL")
    func refreshClearsCacheWhenActiveTabFallbackProbeFindsNoMeetingURL() async {
        var activeTabURL: String? = "https://meet.google.com/pwm-txwq-txy"
        let collector = BrowserMeetingActivityCollector(
            activeTabURLProvider: { _ in activeTabURL }
        )

        let first = await collector.collect(
            runningApps: [chrome(isActive: false)],
            refresh: true,
            now: now,
            shouldAttemptActiveTabFallback: { _ in true }
        )

        activeTabURL = "https://example.com"
        let second = await collector.collect(
            runningApps: [chrome(isActive: false)],
            refresh: true,
            now: now.addingTimeInterval(1),
            shouldAttemptActiveTabFallback: { _ in true }
        )
        let cachedAfterFailedRefresh = await collector.collect(
            runningApps: [chrome(isActive: false)],
            refresh: false,
            now: now.addingTimeInterval(2),
            shouldAttemptActiveTabFallback: { _ in false }
        )

        #expect(first.count == 1)
        #expect(second.isEmpty)
        #expect(cachedAfterFailedRefresh.isEmpty)
    }

    @Test("refresh clears cache when active-tab fallback has no URL")
    func refreshClearsCacheWhenActiveTabFallbackHasNoURL() async {
        var activeTabURL: String? = "https://meet.google.com/pwm-txwq-txy"
        let collector = BrowserMeetingActivityCollector(
            activeTabURLProvider: { _ in activeTabURL }
        )

        let first = await collector.collect(
            runningApps: [chrome(isActive: false)],
            refresh: true,
            now: now,
            shouldAttemptActiveTabFallback: { _ in true }
        )

        activeTabURL = nil
        let second = await collector.collect(
            runningApps: [chrome(isActive: false)],
            refresh: true,
            now: now.addingTimeInterval(1),
            shouldAttemptActiveTabFallback: { _ in true }
        )
        let cachedAfterMissingURL = await collector.collect(
            runningApps: [chrome(isActive: false)],
            refresh: false,
            now: now.addingTimeInterval(2),
            shouldAttemptActiveTabFallback: { _ in false }
        )

        #expect(first.count == 1)
        #expect(second.isEmpty)
        #expect(cachedAfterMissingURL.isEmpty)
    }

    @Test("refresh skips active-tab fallback when fallback is disabled")
    func refreshSkipsActiveTabFallbackWhenFallbackIsDisabled() async {
        var didAttemptActiveTabFallbackProbe = false
        let collector = BrowserMeetingActivityCollector(activeTabFallbackEnabled: false)

        let meetings = await collector.collect(
            runningApps: [brave(isActive: false)],
            refresh: true,
            now: now,
            shouldAttemptActiveTabFallback: { _ in
                didAttemptActiveTabFallbackProbe = true
                return true
            }
        )

        #expect(meetings.isEmpty)
        #expect(didAttemptActiveTabFallbackProbe == false)
    }

    @Test("refresh preserves cache when fallback is disabled and document URL is unavailable")
    func refreshPreservesCacheWhenFallbackIsDisabledAndDocumentURLIsUnavailable() async {
        var focusedURL: String? = "https://meet.google.com/pwm-txwq-txy"
        let collector = BrowserMeetingActivityCollector(
            focusedDocumentURLProvider: { _ in focusedURL },
            activeTabFallbackEnabled: false
        )

        let first = await collector.collect(
            runningApps: [chrome(isActive: true)],
            refresh: true,
            now: now,
            shouldAttemptActiveTabFallback: { _ in true }
        )

        focusedURL = nil
        let second = await collector.collect(
            runningApps: [chrome(isActive: true)],
            refresh: true,
            now: now.addingTimeInterval(1),
            shouldAttemptActiveTabFallback: { _ in true }
        )
        let cachedAfterUnavailableDocument = await collector.collect(
            runningApps: [chrome(isActive: true)],
            refresh: false,
            now: now.addingTimeInterval(2),
            shouldAttemptActiveTabFallback: { _ in false }
        )

        #expect(first.count == 1)
        #expect(second.isEmpty)
        #expect(cachedAfterUnavailableDocument.map(\.normalizedID) == ["googleMeet:meet.google.com/pwm-txwq-txy"])
    }

    @Test("non-refresh pass can reuse recent cached browser room")
    func nonRefreshPassCanReuseRecentCachedRoom() async {
        var focusedURL: String? = "https://meet.google.com/pwm-txwq-txy"
        let collector = BrowserMeetingActivityCollector(
            focusedDocumentURLProvider: { _ in focusedURL }
        )

        _ = await collector.collect(
            runningApps: [chrome(isActive: true)],
            refresh: true,
            now: now,
            shouldAttemptActiveTabFallback: { _ in false }
        )

        focusedURL = nil
        let cached = await collector.collect(
            runningApps: [chrome(isActive: false)],
            refresh: false,
            now: now.addingTimeInterval(1),
            shouldAttemptActiveTabFallback: { _ in false }
        )

        #expect(cached.map(\.normalizedID) == ["googleMeet:meet.google.com/pwm-txwq-txy"])
        #expect(cached.first?.isFocused == false)
    }

    @Test("non-refresh pass does not promote cached background room to focused")
    func nonRefreshPassDoesNotPromoteCachedBackgroundRoomToFocused() async {
        let collector = BrowserMeetingActivityCollector(
            activeTabURLProvider: { _ in "https://meet.google.com/pwm-txwq-txy" }
        )

        _ = await collector.collect(
            runningApps: [chrome(isActive: false)],
            refresh: true,
            now: now,
            shouldAttemptActiveTabFallback: { _ in true }
        )

        let cached = await collector.collect(
            runningApps: [chrome(isActive: true)],
            refresh: false,
            now: now.addingTimeInterval(1),
            shouldAttemptActiveTabFallback: { _ in false }
        )

        #expect(cached.map(\.normalizedID) == ["googleMeet:meet.google.com/pwm-txwq-txy"])
        #expect(cached.first?.isFocused == false)
    }
}
