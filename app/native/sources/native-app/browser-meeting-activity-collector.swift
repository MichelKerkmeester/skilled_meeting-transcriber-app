// ───────────────────────────────────────────────────────────────
// MODULE: Browser Meeting Activity Collector
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import AppKit
import ApplicationServices
import Foundation
import ScriptingBridge
import os.log

// MARK: - 2. RUNNING APP SNAPSHOT
struct RunningAppSnapshot: Sendable {
    let bundleID: String
    let appName: String
    let processIdentifier: pid_t
    let isActive: Bool
}

// MARK: - TAB GROUP WALK
/// Collects the tabs of every tab group near the top of a window. One part that cannot be read
/// makes the whole answer unknown, because the meeting may stand in it. The closures answer nil for
/// a failed read and an empty list for an element that has nothing.
enum BrowserTabGroupWalk {
    static let depthLimit = 2

    static func tabs<Element>(
        in window: Element,
        role: (Element) -> String?,
        tabs: (Element) -> [Element]?,
        children: (Element) -> [Element]?,
        isExpired: () -> Bool
    ) -> [Element]? {
        var found: [Element] = []
        var sawGroup = false

        /// Answers false when a failed read or the time left makes the walk incomplete.
        func collect(_ parent: Element, depth: Int) -> Bool {
            guard depth < depthLimit else { return true }
            guard let elements = children(parent) else { return false }
            for element in elements {
                if isExpired() { return false }
                guard let name = role(element), !isExpired() else { return false }
                if name == "AXTabGroup" || name == "AXTabBar" {
                    guard let group = tabs(element) ?? children(element), !group.isEmpty else { return false }
                    sawGroup = true
                    found += group
                } else if !collect(element, depth: depth + 1) {
                    return false
                }
            }
            return true
        }

        guard collect(window, depth: 0), sawGroup, !isExpired() else { return nil }
        return found
    }
}

// MARK: - 3. BROWSER MEETING ACTIVITY COLLECTOR
// Not thread-safe; MeetingSignalCollector owns this collector from a single actor context.
final class BrowserMeetingActivityCollector {
    private static let logger = Logger(subsystem: "com.skilled.transcriber.native", category: "MeetingDetection")
    private let browserBundleIDs = Set(MeetingCandidateResolver.browserApps.keys)
    private let cachedMeetingTTL: TimeInterval
    private let focusedDocumentURLProvider: ((RunningAppSnapshot) -> String?)?
    private let documentURLProbeProvider: ((RunningAppSnapshot) -> BrowserDocumentURLProbeResult)?
    private let activeTabURLProviderOverride: ((RunningAppSnapshot) -> String?)?
    private let activeTabProbeResultProvider: ((RunningAppSnapshot) -> BrowserActiveTabProbeResult)?
    private let roomTabsProbeProvider: ((RunningAppSnapshot) -> [String?]?)?
    private let activeTabFallbackEnabled: Bool
    private var cachedMeetings: [String: CachedBrowserMeeting] = [:]
    private var activeTabFallbacksAwaitingFreshResult: Set<String> = []
    private var loggedAutomationFailures: Set<String> = []

    init(
        cachedMeetingTTL: TimeInterval = 30,
        focusedDocumentURLProvider: ((RunningAppSnapshot) -> String?)? = nil,
        documentURLProbeProvider: ((RunningAppSnapshot) -> BrowserDocumentURLProbeResult)? = nil,
        activeTabURLProvider: ((RunningAppSnapshot) -> String?)? = nil,
        activeTabProbeResultProvider: ((RunningAppSnapshot) -> BrowserActiveTabProbeResult)? = nil,
        activeTabFallbackEnabled: Bool = true,
        roomTabsProbeProvider: ((RunningAppSnapshot) -> [String?]?)? = nil
    ) {
        self.cachedMeetingTTL = cachedMeetingTTL
        self.focusedDocumentURLProvider = focusedDocumentURLProvider
        self.documentURLProbeProvider = documentURLProbeProvider
        self.activeTabURLProviderOverride = activeTabURLProvider
        self.activeTabProbeResultProvider = activeTabProbeResultProvider
        self.activeTabFallbackEnabled = activeTabFallbackEnabled
        self.roomTabsProbeProvider = roomTabsProbeProvider
    }

    func collect(
        runningApps: [RunningAppSnapshot],
        refresh: Bool,
        now: Date = Date(),
        shouldAttemptActiveTabFallback: (String) -> Bool = { _ in true }
    ) async -> [BrowserMeetingContext] {
        let browserApps = runningApps.filter { browserBundleIDs.contains($0.bundleID) }
        let runningBrowserIDs = Set(browserApps.map(\.bundleID))

        pruneCache(runningBrowserIDs: runningBrowserIDs, now: now)
        guard refresh else {
            return cachedContexts(runningApps: browserApps)
        }

        var liveMeetings: [BrowserMeetingContext] = []
        for app in browserApps {
            let probeResult = await probeFocusedMeetingURL(
                for: app,
                shouldAttemptActiveTabFallback: shouldAttemptActiveTabFallback
            )

            switch probeResult {
            case .meeting(let normalized, let isFocused):
                let context = BrowserMeetingContext(
                    bundleID: app.bundleID,
                    appName: app.appName,
                    pid: app.processIdentifier,
                    url: normalized.url,
                    normalizedID: normalized.id,
                    platform: normalized.platform,
                    isFocused: isFocused
                )
                cachedMeetings[app.bundleID] = CachedBrowserMeeting(context: context, observedAt: now)
                activeTabFallbacksAwaitingFreshResult.remove(app.bundleID)
                liveMeetings.append(context)
            case .noMeeting:
                cachedMeetings.removeValue(forKey: app.bundleID)
                activeTabFallbacksAwaitingFreshResult.remove(app.bundleID)
            case .inconclusive:
                activeTabFallbacksAwaitingFreshResult.insert(app.bundleID)
                if let cached = cachedMeetings[app.bundleID] {
                    liveMeetings.append(context(cached.context, runningApps: browserApps))
                }
            case .skipped:
                if activeTabFallbacksAwaitingFreshResult.contains(app.bundleID),
                   let cached = cachedMeetings[app.bundleID] {
                    liveMeetings.append(context(cached.context, runningApps: browserApps))
                }
            }
        }

        // Refresh passes return fresh probe results unless the active-tab
        // fallback is inconclusive. Follow-up throttled skips may reuse the
        // TTL-bound cache only until a fresh active-tab result resolves that
        // inconclusive state.
        return liveMeetings
    }

    private func probeFocusedMeetingURL(
        for app: RunningAppSnapshot,
        shouldAttemptActiveTabFallback: (String) -> Bool
    ) async -> BrowserMeetingURLProbeResult {
        var observedFocusedNonMeetingDocumentURL = false
        if let focusedDocumentURLProvider {
            if let rawURL = focusedDocumentURLProvider(app) {
                if let normalized = MeetingURLNormalizer.normalize(rawURL) {
                    return .meeting(normalized, isFocused: app.isActive)
                }
                observedFocusedNonMeetingDocumentURL = true
            }
        }

        let documentURLProbe = documentURLProbeProvider?(app) ?? axDocumentURLProbe(for: app)
        switch documentURLProbe {
        case .meeting(let normalized, let isFocused):
            return .meeting(normalized, isFocused: app.isActive && isFocused)
        case .nonMeetingDocument(let isFocused):
            if isFocused {
                observedFocusedNonMeetingDocumentURL = true
            }
        case .noDocumentURL:
            break
        }

        guard activeTabFallbackEnabled || activeTabURLProviderOverride != nil || activeTabProbeResultProvider != nil else {
            return observedFocusedNonMeetingDocumentURL ? .noMeeting : .skipped
        }
        guard shouldAttemptActiveTabFallback(app.bundleID) else {
            return observedFocusedNonMeetingDocumentURL ? .noMeeting : .skipped
        }
        let activeTabResult = await activeTabURL(for: app)
        if case .failed(let code) = activeTabResult {
            let key = "\(app.bundleID):\(code)"
            if loggedAutomationFailures.insert(key).inserted {
                Self.logger.notice("Browser active-tab lookup failed for \(app.bundleID, privacy: .public), error code \(code, privacy: .public)")
            }
        }
        guard case .url(let url) = activeTabResult else {
            if case .timedOut = activeTabResult {
                return observedFocusedNonMeetingDocumentURL ? .noMeeting : .inconclusive
            }
            return .noMeeting
        }
        guard let normalized = MeetingURLNormalizer.normalize(url) else {
            return .noMeeting
        }
        return .meeting(normalized, isFocused: app.isActive)
    }

    private func pruneCache(runningBrowserIDs: Set<String>, now: Date) {
        cachedMeetings = cachedMeetings.filter { bundleID, cached in
            runningBrowserIDs.contains(bundleID) && now.timeIntervalSince(cached.observedAt) <= cachedMeetingTTL
        }
        activeTabFallbacksAwaitingFreshResult.formIntersection(cachedMeetings.keys)
    }

    private func cachedContexts(runningApps: [RunningAppSnapshot]) -> [BrowserMeetingContext] {
        cachedMeetings.values.map { cached in
            context(cached.context, runningApps: runningApps)
        }
    }

    private func context(
        _ cached: BrowserMeetingContext,
        runningApps: [RunningAppSnapshot]
    ) -> BrowserMeetingContext {
        let app = runningApps.first { $0.bundleID == cached.bundleID }
        return BrowserMeetingContext(
            bundleID: cached.bundleID,
            appName: app?.appName ?? cached.appName,
            pid: app?.processIdentifier ?? cached.pid,
            url: cached.url,
            normalizedID: cached.normalizedID,
            platform: cached.platform,
            isFocused: cached.isFocused && (app?.isActive ?? false)
        )
    }

    /// Whether a window or any tab of the browser still holds this room. The
    /// front document alone hides a meeting tab behind another tab, so when
    /// the browser offers its tab strip every tab is read. Only an enumerated
    /// tab strip with no matching room proves the room gone. A probe that
    /// cannot see every tab stays unknown, so a background tab never reads as
    /// a lost room.
    func openRoomPresence(
        normalizedURL: String,
        browserBundleID: String,
        runningApps: [RunningAppSnapshot]
    ) -> Bool? {
        guard let app = runningApps.first(where: { $0.bundleID == browserBundleID }) else { return false }
        if let provider = roomTabsProbeProvider {
            return roomPresenceFromTabs(provider(app), normalizedURL: normalizedURL)
        }
        if let provider = documentURLProbeProvider {
            switch provider(app) {
            case .meeting(let normalized, _):
                return normalized.url == normalizedURL ? true : nil
            case .nonMeetingDocument, .noDocumentURL:
                return nil
            }
        }
        return axOpenRoomPresence(normalizedURL: normalizedURL, app: app)
    }

    private func roomPresenceFromTabs(_ tabs: [String?]?, normalizedURL: String) -> Bool? {
        guard let tabs else { return nil }
        for rawURL in tabs {
            guard let rawURL else { return nil }
            if let normalized = MeetingURLNormalizer.normalize(rawURL), normalized.url == normalizedURL {
                return true
            }
        }
        return false
    }

    /// One look at the tabs may take this long. A browser that answers slower stays unknown.
    private static let roomWalkLimit: TimeInterval = 1.5
    private static let roomReplyLimit: Float = 0.5

    private func axOpenRoomPresence(normalizedURL: String, app: RunningAppSnapshot) -> Bool? {
        let axApp = AXUIElementCreateApplication(app.processIdentifier)
        let deadline = Date().addingTimeInterval(Self.roomWalkLimit)
        let isExpired = { Date() >= deadline }
        AXUIElementSetMessagingTimeout(axApp, Self.roomReplyLimit)
        var windowsRef: CFTypeRef?
        guard AXUIElementCopyAttributeValue(axApp, kAXWindowsAttribute as CFString, &windowsRef) == .success,
              let windows = windowsRef as? [AXUIElement] else { return nil }
        if windows.isEmpty { return false }
        var allWindowsProvenGone = true
        for window in windows {
            if isExpired() { return nil }
            AXUIElementSetMessagingTimeout(window, Self.roomReplyLimit)
            let frontDocumentURL = axDocumentURLString(from: window)
            if let rawURL = frontDocumentURL {
                if let normalized = MeetingURLNormalizer.normalize(rawURL), normalized.url == normalizedURL {
                    return true
                }
            }
            let frontDocumentReadable = frontDocumentURL != nil
            guard let tabs = axTabElements(in: window, isExpired: isExpired) else {
                allWindowsProvenGone = false
                continue
            }
            var allTabsReadable = true
            for tab in tabs {
                if isExpired() { return nil }
                AXUIElementSetMessagingTimeout(tab, Self.roomReplyLimit)
                guard let rawURL = axTabURLString(from: tab) else {
                    allTabsReadable = false
                    continue
                }
                if let normalized = MeetingURLNormalizer.normalize(rawURL), normalized.url == normalizedURL {
                    return true
                }
            }
            if !allTabsReadable || (tabs.isEmpty && !frontDocumentReadable) {
                allWindowsProvenGone = false
            }
        }
        return allWindowsProvenGone ? false : nil
    }

    private func axDocumentURLString(from element: AXUIElement) -> String? {
        var valueRef: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, kAXDocumentAttribute as CFString, &valueRef) == .success else {
            return nil
        }
        if let string = valueRef as? String, !string.isEmpty { return string }
        if let url = valueRef as? URL { return url.absoluteString }
        return nil
    }

    private func axTabElements(in window: AXUIElement, isExpired: () -> Bool) -> [AXUIElement]? {
        if let direct = axElementArray(kAXTabsAttribute, from: window) { return direct }
        return BrowserTabGroupWalk.tabs(
            in: window,
            role: {
                // The limit holds for one element only, so each one gets it before its first read.
                AXUIElementSetMessagingTimeout($0, Self.roomReplyLimit)
                return axString(kAXRoleAttribute, from: $0)
            },
            tabs: { axElementArray(kAXTabsAttribute, from: $0) },
            children: { axChildren(of: $0) },
            isExpired: isExpired
        )
    }

    private func axTabURLString(from tab: AXUIElement) -> String? {
        if let documentURL = axDocumentURLString(from: tab) { return documentURL }
        var valueRef: CFTypeRef?
        guard AXUIElementCopyAttributeValue(tab, kAXURLAttribute as CFString, &valueRef) == .success else {
            return nil
        }
        if let url = valueRef as? URL { return url.absoluteString }
        if let string = valueRef as? String, !string.isEmpty { return string }
        return nil
    }

    private func axElementArray(_ attribute: String, from element: AXUIElement) -> [AXUIElement]? {
        var valueRef: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, attribute as CFString, &valueRef) == .success,
              let array = valueRef as? [AXUIElement] else { return nil }
        return array
    }

    /// Nil only when the read failed. An element that has no children answers with an empty list.
    private func axChildren(of element: AXUIElement) -> [AXUIElement]? {
        var valueRef: CFTypeRef?
        switch AXUIElementCopyAttributeValue(element, kAXChildrenAttribute as CFString, &valueRef) {
        case .success: return valueRef as? [AXUIElement]
        case .noValue, .attributeUnsupported: return []
        default: return nil
        }
    }

    private func axString(_ attribute: String, from element: AXUIElement) -> String? {
        var valueRef: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, attribute as CFString, &valueRef) == .success else {
            return nil
        }
        return valueRef as? String
    }

    private func axDocumentURLProbe(for app: RunningAppSnapshot) -> BrowserDocumentURLProbeResult {
        let axApp = AXUIElementCreateApplication(app.processIdentifier)
        AXUIElementSetMessagingTimeout(axApp, Self.roomReplyLimit)
        var observedFocusedNonMeetingDocumentURL = false
        var observedBackgroundNonMeetingDocumentURL = false
        var probedWindowIDs = Set<CFHashCode>()

        if let window = axWindowAttribute(kAXFocusedWindowAttribute, from: axApp) {
            probedWindowIDs.insert(CFHash(window))
            switch documentURLProbe(from: window, isFocused: true) {
            case .meeting(let normalized, let isFocused):
                return .meeting(normalized, isFocused: isFocused)
            case .nonMeetingDocument:
                observedFocusedNonMeetingDocumentURL = true
            case .noDocumentURL:
                break
            }
        }
        if let window = axWindowAttribute(kAXMainWindowAttribute, from: axApp) {
            if probedWindowIDs.insert(CFHash(window)).inserted {
                switch documentURLProbe(from: window, isFocused: false) {
                case .meeting(let normalized, let isFocused):
                    return .meeting(normalized, isFocused: isFocused)
                case .nonMeetingDocument:
                    observedBackgroundNonMeetingDocumentURL = true
                case .noDocumentURL:
                    break
                }
            }
        }

        var windowsRef: CFTypeRef?
        guard AXUIElementCopyAttributeValue(axApp, kAXWindowsAttribute as CFString, &windowsRef) == .success,
              let windows = windowsRef as? [AXUIElement] else {
            if observedFocusedNonMeetingDocumentURL {
                return .nonMeetingDocument(isFocused: true)
            }
            return observedBackgroundNonMeetingDocumentURL ? .nonMeetingDocument(isFocused: false) : .noDocumentURL
        }

        for window in windows {
            guard probedWindowIDs.insert(CFHash(window)).inserted else {
                continue
            }
            switch documentURLProbe(from: window, isFocused: false) {
            case .meeting(let normalized, let isFocused):
                return .meeting(normalized, isFocused: isFocused)
            case .nonMeetingDocument:
                observedBackgroundNonMeetingDocumentURL = true
            case .noDocumentURL:
                continue
            }
        }

        if observedFocusedNonMeetingDocumentURL {
            return .nonMeetingDocument(isFocused: true)
        }
        return observedBackgroundNonMeetingDocumentURL ? .nonMeetingDocument(isFocused: false) : .noDocumentURL
    }

    private func axWindowAttribute(_ attribute: String, from app: AXUIElement) -> AXUIElement? {
        var windowRef: CFTypeRef?
        guard AXUIElementCopyAttributeValue(app, attribute as CFString, &windowRef) == .success,
              let window = windowRef,
              CFGetTypeID(window) == AXUIElementGetTypeID() else {
            return nil
        }
        // CFGetTypeID above verifies this bridge before the force cast.
        return (window as! AXUIElement)
    }

    private func documentURLProbe(from window: AXUIElement, isFocused: Bool) -> BrowserDocumentURLProbeResult {
        // The limit of the app does not hold for its windows.
        AXUIElementSetMessagingTimeout(window, Self.roomReplyLimit)
        var documentRef: CFTypeRef?
        guard AXUIElementCopyAttributeValue(window, kAXDocumentAttribute as CFString, &documentRef) == .success,
              let rawURL = documentRef as? String else {
            return .noDocumentURL
        }

        if let normalized = MeetingURLNormalizer.normalize(rawURL) {
            return .meeting(normalized, isFocused: isFocused)
        }
        return .nonMeetingDocument(isFocused: isFocused)
    }

    private func activeTabURL(for app: RunningAppSnapshot) async -> BrowserActiveTabProbeResult {
        if let activeTabProbeResultProvider {
            return activeTabProbeResultProvider(app)
        }
        if let activeTabURLProviderOverride {
            return activeTabURLProviderOverride(app).map(BrowserActiveTabProbeResult.url) ?? .noURL
        }
        return await Self.activeTabURLViaScriptingBridge(for: app, deadline: Self.activeTabFallbackDeadline)
    }

    private static let activeTabFallbackDeadline: TimeInterval = 1.8
    private static let appleEventTicksPerSecond = 60
    private static let scriptingBridgeTimeoutSlackTicks = 12
    private static let scriptingBridgeTimeoutTicks = Int(
        (activeTabFallbackDeadline * Double(appleEventTicksPerSecond)).rounded(.up)
    ) + scriptingBridgeTimeoutSlackTicks

    private static func activeTabURLViaScriptingBridge(
        for app: RunningAppSnapshot,
        deadline: TimeInterval
    ) async -> BrowserActiveTabProbeResult {
        await withCheckedContinuation { continuation in
            let completion = BrowserActiveTabProbeCompletion(continuation)
            DispatchQueue.global(qos: .utility).async {
                completion.resume(Self.activeTabURLViaScriptingBridgeSync(for: app))
            }
            DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + deadline) {
                completion.resume(.timedOut)
            }
        }
    }

    private static func activeTabURLViaScriptingBridgeSync(for app: RunningAppSnapshot) -> BrowserActiveTabProbeResult {
        // Target the existing process by PID. Bundle-id targets can relaunch a
        // browser after the user quits it, which passive detection must avoid.
        guard browserSupportsScriptingBridgeActiveTab(app.bundleID),
              let browser = SBApplication(processIdentifier: app.processIdentifier),
              browser.isRunning else {
            return .noURL
        }

        let errorDelegate = BrowserScriptingBridgeErrorDelegate()
        browser.delegate = errorDelegate
        // SBApplication.timeout is in Apple Event ticks (1/60 s). Keep the
        // ScriptingBridge timeout slightly above the 1.8 s outer deadline so
        // the async fallback reports .timedOut before a stalled Apple Event
        // can return nil and clear cache state.
        browser.timeout = Self.scriptingBridgeTimeoutTicks

        guard let windows = browser.value(forKey: "windows") as? SBElementArray,
              let frontWindow = windows.firstObject as? NSObject else {
            return errorDelegate.errorCode.map(BrowserActiveTabProbeResult.failed) ?? .noURL
        }

        let tabKey = app.bundleID == "com.apple.Safari" ? "currentTab" : "activeTab"
        guard let activeTab = frontWindow.value(forKey: tabKey) as? NSObject else {
            return errorDelegate.errorCode.map(BrowserActiveTabProbeResult.failed) ?? .noURL
        }

        if let url = activeTab.value(forKey: "URL") as? String { return .url(url) }
        return errorDelegate.errorCode.map(BrowserActiveTabProbeResult.failed) ?? .noURL
    }

    // Keep aligned with MeetingCandidateResolver.browserApps in
    // app/native/sources/native-app/meeting-candidate-resolver.swift.
    // This remains an explicit allowlist because these bundle IDs are known to
    // expose window and active-tab URL fields through ScriptingBridge.
    static let scriptingBridgeActiveTabBrowserBundleIDs: Set<String> = [
        "com.apple.Safari",
        "com.google.Chrome",
        "com.brave.Browser",
        "company.thebrowser.Browser",
        "com.microsoft.edgemac",
        "at.studio.AsideBrowser",
    ]

    private static func browserSupportsScriptingBridgeActiveTab(_ bundleID: String) -> Bool {
        scriptingBridgeActiveTabBrowserBundleIDs.contains(bundleID)
    }
}

// MARK: - 4. BROWSER MEETING URL PROBE RESULT
private enum BrowserMeetingURLProbeResult {
    case meeting(NormalizedMeetingURL, isFocused: Bool)
    case noMeeting
    case inconclusive
    case skipped
}

// MARK: - 5. BROWSER DOCUMENT URL PROBE RESULT
enum BrowserDocumentURLProbeResult {
    case meeting(NormalizedMeetingURL, isFocused: Bool)
    case nonMeetingDocument(isFocused: Bool)
    case noDocumentURL
}

// MARK: - 6. BROWSER ACTIVE TAB PROBE RESULT
enum BrowserActiveTabProbeResult {
    case url(String)
    case noURL
    case timedOut
    case failed(Int)
}

// MARK: - 7. CACHED BROWSER MEETING
private struct CachedBrowserMeeting {
    let context: BrowserMeetingContext
    let observedAt: Date
}

// MARK: - 8. BROWSER SCRIPTING BRIDGE ERROR DELEGATE
private final class BrowserScriptingBridgeErrorDelegate: NSObject, SBApplicationDelegate {
    private(set) var errorCode: Int?
    func eventDidFail(_ event: UnsafePointer<AppleEvent>, withError error: Error) -> Any? {
        errorCode = (error as NSError).code
        return nil
    }
}

// MARK: - 9. BROWSER ACTIVE TAB PROBE COMPLETION
private final class BrowserActiveTabProbeCompletion: @unchecked Sendable {
    private let lock = NSLock()
    private var continuation: CheckedContinuation<BrowserActiveTabProbeResult, Never>?

    init(_ continuation: CheckedContinuation<BrowserActiveTabProbeResult, Never>) {
        self.continuation = continuation
    }

    func resume(_ value: BrowserActiveTabProbeResult) {
        lock.lock()
        let continuation = continuation
        self.continuation = nil
        lock.unlock()

        continuation?.resume(returning: value)
    }
}
