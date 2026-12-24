// ───────────────────────────────────────────────────────────────
// MODULE: Bluetooth Audio Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import SwiftUI
import Testing
@testable import TranscriberApp

/// The Bluetooth audio widget: the paired device list and its order, connected and output state,
/// click to connect and switch through a fake source, permission asked only from Allow, the
/// denied state, the rendered device rows and the widget kind in the editor gallery and store.
@MainActor
@Suite("Bluetooth audio", .serialized)
struct BluetoothAudioTests {
    // MARK: - Fixtures

    private func makeAudio(
        access: BluetoothAudio.Access = .allowed,
        devices: [BluetoothAudio.Device] = []
    ) -> (audio: BluetoothAudio, source: FakeBluetoothAudioSource, factory: FakeAskerFactory) {
        let source = FakeBluetoothAudioSource()
        source.setAccess(access)
        source.setDevices(devices)
        let factory = FakeAskerFactory()
        let audio = BluetoothAudio(source: source, makeAsker: { factory.makeAsker($0) })
        return (audio, source, factory)
    }

    private func render<V: View>(_ view: V, size: CGSize) -> CGImage? {
        let content = view
            .frame(width: size.width, height: size.height)
            .environment(\.colorScheme, .dark)
        let renderer = ImageRenderer(content: content)
        renderer.scale = 1
        return renderer.cgImage
    }

    private func waitUntil(_ condition: @escaping @MainActor () -> Bool) async {
        for _ in 0..<200 {
            if condition() { return }
            try? await Task.sleep(nanoseconds: 5_000_000)
        }
    }

    // MARK: - Device list

    @Test("a live widget reads devices only while it is on screen")
    func widgetStopsReadingOffScreen() async {
        _ = NSApplication.shared
        let (audio, _, _) = makeAudio()
        let size = NSSize(width: 320, height: 200)
        let widget = WidgetView(spot: WidgetSpot(kind: .bluetooth), data: WidgetData(), bluetooth: audio, live: true)
        let host = NSHostingView(rootView: AnyView(widget.frame(width: size.width, height: size.height)))
        host.frame = NSRect(origin: .zero, size: size)
        let window = NSWindow(contentRect: host.frame, styleMask: [.borderless], backing: .buffered, defer: false)
        window.contentView = host
        defer { window.contentView = nil }
        host.layoutSubtreeIfNeeded()
        await waitUntil { audio.watcherCount == 1 }
        #expect(audio.isReading)
        host.rootView = AnyView(Color.clear)
        host.layoutSubtreeIfNeeded()
        await waitUntil { audio.watcherCount == 0 }
        #expect(audio.watcherCount == 0 && !audio.isReading)
    }

    @Test("paired devices sort AirPods first then connected then name and carry connected and output state")
    func deviceListAndState() async throws {
        let fixtures = [
            BluetoothAudio.Device(id: "aa", name: "Kitchen speaker", connected: false, isOutput: false),
            BluetoothAudio.Device(id: "bb", name: "AirPods Max", connected: false, isOutput: false),
            BluetoothAudio.Device(id: "cc", name: "Beats Studio", connected: true, isOutput: false),
            BluetoothAudio.Device(id: "dd", name: "AirPods Pro", connected: true, isOutput: true),
        ]
        let (audio, source, _) = makeAudio(devices: fixtures)
        #expect(audio.devices.isEmpty)
        #expect(source.readCount == 0)
        audio.start()
        await waitUntil { audio.devices.count == 4 }
        #expect(audio.devices.map(\.id) == ["dd", "bb", "cc", "aa"])
        #expect(audio.devices.first?.connected == true)
        #expect(audio.devices.first?.isOutput == true)
        #expect(audio.devices.last?.connected == false)
        #expect(audio.devices.last?.isOutput == false)
        #expect(audio.devices.map(\.symbol) == ["airpodspro", "airpodsmax", "beats.headphones", "hifispeaker.fill"])
        #expect(audio.watcherCount == 1)
        #expect(audio.isReading)
        audio.stop()
        #expect(audio.watcherCount == 0)
        #expect(!audio.isReading)
        #expect(BluetoothAudio.sorted(fixtures).map(\.id) == ["dd", "bb", "cc", "aa"])
        #expect(BluetoothAudio.Device(id: "x", name: "Office", connected: false, isOutput: false).symbol == "headphones")
    }

    @Test("reads happen only while a live widget watches and only when Bluetooth is allowed")
    func readsRunOnlyWhileWatching() async throws {
        let (audio, source, _) = makeAudio(devices: BluetoothAudio.samples)
        #expect(!audio.isReading)
        audio.refresh()
        try? await Task.sleep(nanoseconds: 50_000_000)
        #expect(source.readCount == 0)
        #expect(audio.devices.isEmpty)

        audio.start()
        await waitUntil { audio.devices.count == BluetoothAudio.samples.count }
        #expect(audio.isReading)
        #expect(source.readCount == 1)
        audio.stop()
        #expect(!audio.isReading)
        audio.refresh()
        try? await Task.sleep(nanoseconds: 50_000_000)
        #expect(source.readCount == 1)

        let (unknownAudio, unknownSource, _) = makeAudio(access: .unknown, devices: BluetoothAudio.samples)
        #expect(unknownAudio.access == .unknown)
        unknownAudio.start()
        try? await Task.sleep(nanoseconds: 50_000_000)
        #expect(!unknownAudio.isReading)
        #expect(unknownSource.readCount == 0)
        #expect(unknownAudio.devices.isEmpty)
        unknownAudio.stop()

        let (deniedAudio, deniedSource, _) = makeAudio(access: .denied)
        deniedAudio.start()
        try? await Task.sleep(nanoseconds: 50_000_000)
        #expect(!deniedAudio.isReading)
        #expect(deniedSource.readCount == 0)
        deniedAudio.stop()
    }

    // MARK: - Switch

    @Test("clicking a row switches the output through the fake source and reports problems")
    func switchFlow() async throws {
        let outputDevice = BluetoothAudio.Device(id: "aa", name: "AirPods Pro", connected: true, isOutput: true)
        let connected = BluetoothAudio.Device(id: "bb", name: "Beats Studio", connected: true, isOutput: false)
        let speaker = BluetoothAudio.Device(id: "cc", name: "Kitchen speaker", connected: false, isOutput: false)
        let (audio, source, _) = makeAudio(devices: [outputDevice, connected, speaker])
        audio.start()
        await waitUntil { audio.devices.count == 3 }

        source.holdOutput = true
        audio.switchTo(connected)
        #expect(audio.switching == connected.id)
        #expect(source.outputRequests == [connected.id])
        #expect(audio.problem == nil)
        source.pendingOutput?(true)
        #expect(audio.switching == nil)
        #expect(audio.problem == nil)

        source.holdConnect = true
        source.holdOutput = true
        audio.switchTo(speaker)
        #expect(audio.switching == speaker.id)
        #expect(source.connectRequests == [speaker.id])
        source.pendingConnect?(true)
        #expect(audio.switching == speaker.id)
        #expect(source.outputRequests == [connected.id, speaker.id])
        source.pendingOutput?(false)
        #expect(audio.switching == nil)
        #expect(audio.problem?.id == speaker.id)
        #expect(audio.problem?.text == "Connected, but the sound didn't switch")

        source.holdConnect = false
        source.holdOutput = false
        source.connectSucceeds = false
        audio.switchTo(speaker)
        #expect(audio.problem?.id == speaker.id)
        #expect(audio.problem?.text == "Speaker unavailable. Check its power and range.")
        #expect(audio.switching == nil)

        audio.disconnect(connected)
        #expect(source.disconnectRequests == [connected.id])
        audio.stop()
    }

    @Test("connect only connects, cancel abandons a pending connection and retry repeats the failed step")
    func explicitConnectCancelRetry() async throws {
        let outputDevice = BluetoothAudio.Device(id: "aa", name: "AirPods Pro", connected: true, isOutput: true)
        let speaker = BluetoothAudio.Device(id: "cc", name: "Kitchen speaker", connected: false, isOutput: false)
        let (audio, source, _) = makeAudio(devices: [outputDevice, speaker])
        #expect(!audio.hasRead)
        audio.start()
        await waitUntil { audio.hasRead && audio.devices.count == 2 }

        audio.connect(speaker)
        #expect(source.connectRequests == [speaker.id])
        #expect(source.outputRequests.isEmpty)
        #expect(audio.switching == nil)

        source.holdConnect = true
        audio.connect(speaker)
        #expect(audio.switching == speaker.id)
        audio.cancelSwitch()
        #expect(audio.switching == nil)
        source.pendingConnect?(false)
        #expect(audio.problem == nil)

        source.holdConnect = false
        source.connectSucceeds = false
        audio.switchTo(speaker)
        #expect(audio.problem?.id == speaker.id)
        source.connectSucceeds = true
        audio.retry()
        #expect(audio.problem == nil)
        #expect(source.outputRequests == [speaker.id])
        audio.stop()
    }

    @Test("the panel offers Cancel while connecting, keeps the output check and holds a loading state before the first read")
    func panelLogic() {
        typealias Logic = TranscriberBluetoothAudioLogic
        let output = TranscriberBluetoothAudioRow(id: "aa", name: "Studio headphones", symbol: "headphones", connected: true, isOutput: true)
        let earbuds = TranscriberBluetoothAudioRow(id: "bb", name: "Desk earbuds", symbol: "headphones", connected: true, isOutput: false)
        let speaker = TranscriberBluetoothAudioRow(id: "cc", name: "Kitchen speaker", symbol: "hifispeaker.fill", connected: false, isOutput: false)
        #expect(Logic.body(hasRead: false, rows: [output]) == .loading)
        #expect(Logic.body(hasRead: true, rows: []) == .empty)
        #expect(Logic.body(hasRead: true, rows: [output]) == .devices)
        #expect(Logic.action(for: output, pendingID: nil) == .output)
        #expect(Logic.action(for: earbuds, pendingID: nil) == .useAsOutput)
        #expect(Logic.action(for: speaker, pendingID: nil) == .connect)
        #expect(Logic.action(for: speaker, pendingID: "cc") == .cancel)
        #expect(Logic.action(for: output, pendingID: "cc") == .output)
        #expect(Logic.status(for: speaker, pendingID: "cc") == "Connecting…")
        #expect(Logic.status(for: speaker, pendingID: nil) == "Disconnected")
        #expect(Logic.status(for: earbuds, pendingID: nil) == "Connected")
    }

    @Test("keyboard focus returns to the failed device after Try again and stays on it when the retry settles",
          arguments: [false, true])
    @MainActor
    func retryReturnsTheKeyboard(stacked: Bool) async throws {
        let model = PanelFocusModel()
        model.stacked = stacked
        let probe = PanelFocusWindow(model)
        defer { probe.close() }
        await probe.settle()

        try await probe.focus("Try again")
        #expect(probe.focused == ["Try again"])
        try await probe.press("Try again")
        #expect(model.log == ["retry"])
        // The notice left the panel and the row now offers Cancel.
        #expect(probe.focused == ["Cancel"])

        model.settle(problem: nil)
        await probe.settle()
        // The speaker connected, so its button now routes the sound.
        #expect(probe.focused == ["Use as output"])
        #expect(probe.focusedRow == "cc")
    }

    @Test("a second failure keeps the keyboard on the device and a pointer press never takes it")
    @MainActor
    func retryFailsAgainAndPointerPress() async throws {
        let model = PanelFocusModel()
        let probe = PanelFocusWindow(model)
        defer { probe.close() }
        await probe.settle()

        try await probe.press("Try again")
        #expect(model.log == ["retry"])
        #expect(probe.focused.isEmpty)
        model.settle(problem: "Speaker unavailable. Check its power and range.")
        await probe.settle()
        #expect(probe.focused.isEmpty)

        try await probe.focus("Try again")
        try await probe.press("Try again")
        model.settle(problem: "Speaker unavailable. Check its power and range.")
        await probe.settle()
        #expect(probe.focused == ["Connect"])
        #expect(probe.focusedRow == "cc")
    }

    @Test("the panel never takes the keyboard back from a field outside it")
    @MainActor
    func settledOperationLeavesAnotherFieldAlone() async throws {
        for problem in [nil, "Speaker unavailable. Check its power and range."] {
            let model = PanelFocusModel()
            let probe = PanelFocusWindow(model)
            defer { probe.close() }
            await probe.settle()
            try await probe.focus("Try again")
            try await probe.press("Try again")
            #expect(probe.focused == ["Cancel"])

            // The person moves on to the inspector field while the speaker still connects.
            try await probe.typeInField("Desk")
            #expect(probe.focused.allSatisfy { $0 == "Label" })
            model.settle(problem: problem)
            await probe.settle()
            // Only the panel's own controls count here. SwiftUI may end the field's editing itself
            // when it lays out an offscreen window again, and that takes the keyboard to no button.
            #expect(probe.focused.allSatisfy { $0 == "Label" }, "\(probe.keyboardHolder)")
            #expect(probe.focusedRow == nil)
            #expect(model.label == "Desk")
        }
    }

    @Test("a device button keeps air between its label and its border")
    @MainActor
    func deviceButtonPadding() async throws {
        let probe = PanelFocusWindow(PanelFocusModel())
        defer { probe.close() }
        await probe.settle()
        let label = NSAttributedString(string: "Use as output", attributes: [
            .font: TranscriberTheme.nativeFont(size: 11, weight: .medium),
        ]).size().width
        let button = try probe.frame("Use as output").width
        #expect(button >= label + 2 * TranscriberTheme.spacing8)
    }

    @Test("focus moves to the next device with a button when the restored row has none")
    func focusTargetSkipsTheOutput() {
        let rows = ["aa", "bb", "cc"].map {
            TranscriberBluetoothAudioRow(id: $0, name: $0, symbol: "headphones", connected: true, isOutput: $0 == "cc")
        }
        #expect(TranscriberBluetoothAudioLogic.focusTarget(returningTo: "bb", rows: rows, pendingID: nil) == "bb")
        #expect(TranscriberBluetoothAudioLogic.focusTarget(returningTo: "cc", rows: rows, pendingID: nil) == "aa")
        #expect(TranscriberBluetoothAudioLogic.focusTarget(returningTo: "cc", rows: [rows[2]], pendingID: nil) == nil)
    }

    // MARK: - Permission

    @Test("permission is asked only from Allow and the denied state opens settings")
    func permissionAskedOnlyOnAllow() async throws {
        let (audio, source, factory) = makeAudio(access: .unknown, devices: BluetoothAudio.samples)
        #expect(audio.access == .unknown)
        #expect(factory.askCount == 0)
        #expect(!audio.isReading)
        source.setAccess(.allowed)
        audio.requestAccess()
        #expect(factory.askCount == 1)
        factory.answer()
        #expect(audio.access == .allowed)
        #expect(factory.askCount == 1)
        #expect(!audio.isReading)
        audio.requestAccess()
        #expect(factory.askCount == 1)
        #expect(source.readCount == 0)

        let (pending, pendingSource, pendingFactory) = makeAudio(access: .unknown)
        pending.requestAccess()
        pending.requestAccess()
        #expect(pendingFactory.askCount == 1)
        pendingSource.setAccess(.denied)
        pendingFactory.answer()
        #expect(pending.access == .denied)
        pending.requestAccess()
        #expect(pendingFactory.askCount == 1)
        pending.openSettings()
        #expect(pendingSource.settingsOpened == 1)
        pending.start()
        pending.switchTo(BluetoothAudio.samples[0])
        #expect(pending.switching == nil)
        #expect(pendingSource.connectRequests.isEmpty)
        #expect(pendingSource.outputRequests.isEmpty)
        pending.stop()
        #expect(pendingSource.readCount == 0)
    }

    // MARK: - Widget renders

    @Test("the widget renders sample device rows and the allow and denied permission states")
    func widgetRenders() async throws {
        let spot = WidgetSpot(kind: .bluetooth)
        let size = WidgetView.natural(spot)
        #expect(size == CGSize(width: 280, height: 170))
        let fixedNow = Date(timeIntervalSinceReferenceDate: 1_000_000_000)

        let preview = makeAudio(access: .unknown)
        let sampleView = WidgetView(spot: spot, bluetooth: preview.audio, live: false, now: fixedNow)
        let sampleImage = try #require(render(sampleView, size: size), "bluetooth sample drew nothing")
        #expect(sampleImage.width == Int(size.width) && sampleImage.height == Int(size.height))
        print("BLUETOOTH-RENDER sample \(sampleImage.width)x\(sampleImage.height)")

        let (unknownAudio, _, unknownFactory) = makeAudio(access: .unknown)
        #expect(unknownFactory.askCount == 0)
        let unknownView = WidgetView(spot: spot, bluetooth: unknownAudio, live: true, now: fixedNow)
        let unknownImage = try #require(render(unknownView, size: size), "bluetooth unknown drew nothing")
        #expect(unknownFactory.askCount == 0)
        print("BLUETOOTH-RENDER unknown \(unknownImage.width)x\(unknownImage.height)")

        let (deniedAudio, deniedSource, _) = makeAudio(access: .denied)
        let deniedView = WidgetView(spot: spot, bluetooth: deniedAudio, live: true, now: fixedNow)
        let deniedImage = try #require(render(deniedView, size: size), "bluetooth denied drew nothing")
        #expect(deniedSource.readCount == 0)
        print("BLUETOOTH-RENDER denied \(deniedImage.width)x\(deniedImage.height)")

        let fixtures = [
            BluetoothAudio.Device(id: "aa", name: "Kitchen speaker", connected: false, isOutput: false),
            BluetoothAudio.Device(id: "bb", name: "AirPods Max", connected: false, isOutput: false),
            BluetoothAudio.Device(id: "cc", name: "Beats Studio", connected: true, isOutput: false),
            BluetoothAudio.Device(id: "dd", name: "AirPods Pro", connected: true, isOutput: true),
        ]
        let (allowedAudio, allowedSource, _) = makeAudio(devices: fixtures)
        allowedAudio.start()
        await waitUntil { allowedAudio.devices.count == 4 }
        let allowedView = WidgetView(spot: spot, bluetooth: allowedAudio, live: true, now: fixedNow)
        let allowedImage = try #require(render(allowedView, size: size), "bluetooth allowed drew nothing")
        #expect(allowedSource.readCount >= 1)
        print("BLUETOOTH-RENDER allowed \(allowedImage.width)x\(allowedImage.height)")
        allowedAudio.stop()

        var resized = spot
        resized.w = 320
        resized.h = 200
        let resizedView = WidgetView(spot: resized, bluetooth: preview.audio, live: false, now: fixedNow)
        let resizedImage = try #require(
            render(resizedView, size: CGSize(width: 320, height: 200)),
            "bluetooth resized drew nothing"
        )
        #expect(resizedImage.width == 320 && resizedImage.height == 200)
        print("BLUETOOTH-RENDER resized \(resizedImage.width)x\(resizedImage.height)")
    }

    @Test("the Bluetooth kind joins the widget system, editor gallery and placement store")
    func widgetKindRegistered() async throws {
        #expect(WidgetSpot.Kind.allCases.contains(.bluetooth))
        #expect(WidgetSpot.Kind.bluetooth.label == "Bluetooth audio")
        #expect(WidgetSpot.Kind.bluetooth.symbol == "headphones")
        #expect(WidgetOptions.styles(for: .bluetooth).isEmpty)
        #expect(WidgetView.natural(WidgetSpot(kind: .bluetooth)) == CGSize(width: 280, height: 170))
        #expect(WidgetView.topAligned(WidgetSpot(kind: .bluetooth)))
        let spot = WidgetSpot(kind: .bluetooth)
        let limits = WidgetSpot.sizeLimits(.bluetooth, spot.look)
        #expect(limits.min == CGSize(width: 200, height: 110))

        let name = "bluetooth-layout-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let session = WidgetEditSession(store: MyWidgets(defaults: defaults))
        session.add(.bluetooth)
        session.save()
        let reloaded = WidgetEditSession(store: MyWidgets(defaults: defaults))
        #expect(reloaded.widgets.map(\.kind) == [.bluetooth])
        #expect(reloaded.widgets.first?.isSized == true)

        let home = WidgetEditSession(store: MyWidgets(defaults: defaults))
        home.screen = .home
        home.add(.bluetooth)
        home.save()
        #expect(MyWidgets(defaults: defaults).widgets(.home).map(\.kind) == [.bluetooth])
    }
}

// MARK: - Fake source

/// A fake Bluetooth source that records every request and answers with fixtures, so no test
/// touches IOBluetooth, CoreAudio or a permission prompt.
final class FakeBluetoothAudioSource: BluetoothAudioSourceing, @unchecked Sendable {
    private let lock = NSLock()
    private var storedAccess: BluetoothAudio.Access = .allowed
    private var storedDevices: [BluetoothAudio.Device] = []
    private var storedReadCount = 0
    private var storedConnectRequests: [String] = []
    private var storedOutputRequests: [String] = []
    private var storedDisconnectRequests: [String] = []
    private var storedSettingsOpened = 0

    var connectStarts = true
    var connectSucceeds = true
    var outputSucceeds = true
    var holdConnect = false
    var holdOutput = false
    var pendingConnect: ((Bool) -> Void)?
    var pendingOutput: ((Bool) -> Void)?

    private func locked<T>(_ body: () -> T) -> T {
        lock.lock()
        defer { lock.unlock() }
        return body()
    }

    func setAccess(_ value: BluetoothAudio.Access) {
        locked { storedAccess = value }
    }

    var access: BluetoothAudio.Access { locked { storedAccess } }

    func setDevices(_ value: [BluetoothAudio.Device]) {
        locked { storedDevices = value }
    }

    var devices: [BluetoothAudio.Device] { locked { storedDevices } }
    var readCount: Int { locked { storedReadCount } }
    var connectRequests: [String] { locked { storedConnectRequests } }
    var outputRequests: [String] { locked { storedOutputRequests } }
    var disconnectRequests: [String] { locked { storedDisconnectRequests } }
    var settingsOpened: Int { locked { storedSettingsOpened } }

    func currentAccess() -> BluetoothAudio.Access { access }

    func readDevices() -> [BluetoothAudio.Device] {
        locked {
            storedReadCount += 1
            return storedDevices
        }
    }

    func connect(_ device: BluetoothAudio.Device, completion: @escaping (Bool) -> Void) -> Bool {
        locked { storedConnectRequests.append(device.id) }
        if holdConnect {
            pendingConnect = completion
        } else {
            completion(connectSucceeds)
        }
        return connectStarts
    }

    func setOutput(_ device: BluetoothAudio.Device, completion: @escaping (Bool) -> Void) {
        locked { storedOutputRequests.append(device.id) }
        if holdOutput {
            pendingOutput = completion
        } else {
            completion(outputSucceeds)
        }
    }

    func disconnect(_ device: BluetoothAudio.Device) {
        locked { storedDisconnectRequests.append(device.id) }
    }

    func openBluetoothSettings() {
        locked { storedSettingsOpened += 1 }
    }
}

/// The empty object that keeps a fake permission request pending until the test answers it.
final class FakeBluetoothAsker: BluetoothPermissionAsking {}

/// Records each permission request and holds the answered callback so a test can decide the
/// operator's answer and the access state macOS reports.
final class FakeAskerFactory {
    private(set) var askCount = 0
    private(set) var answered: (() -> Void)?

    func makeAsker(_ answered: @escaping () -> Void) -> BluetoothPermissionAsking {
        askCount += 1
        self.answered = answered
        return FakeBluetoothAsker()
    }

    func answer() {
        let callback = answered
        answered = nil
        callback?()
    }
}

// MARK: - PANEL FOCUS PROBE

/// A window that behaves as key without ever being ordered onto the screen.
private final class KeyWindow: NSWindow {
    override var canBecomeKey: Bool { true }
    override var isKeyWindow: Bool { true }
    override var isVisible: Bool { true }
}

/// Hosts the panel in a window that acts as key, so SwiftUI moves the real keyboard focus.
@MainActor
private final class PanelFocusWindow {
    private let window: KeyWindow
    private let host: NSHostingView<PanelFocusProbe>

    init(_ model: PanelFocusModel) {
        _ = NSApplication.shared
        let frame = NSRect(x: 0, y: 0, width: 436, height: 320)
        window = KeyWindow(contentRect: frame, styleMask: [.borderless], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        host = NSHostingView(rootView: PanelFocusProbe(model: model))
        host.sizingOptions = []
        window.contentView = host
    }

    private var nodes: [RenderedAccessibilityNode] {
        _ = renderedText(host)
        return RenderedAccessibilityNode.all(host)
    }

    /// The labels of the controls that hold the keyboard focus.
    var focused: [String] { nodes.filter(\.isFocused).compactMap(\.label) }

    /// The device whose row holds the focused control, found by the row that contains it.
    var focusedRow: String? {
        let row = nodes.first { node in
            (node.label ?? "").contains(", ") && RenderedAccessibilityNode.all(node.node).contains(where: \.isFocused)
        }
        return PanelFocusModel.initialRows.first { (row?.label ?? "").hasPrefix($0.name) }?.id
    }

    func focus(_ label: String) async throws {
        try #require(nodes.first { $0.label == label }).focus()
        await settle()
    }

    /// Moves the keyboard to the text field and types, as the widget inspector beside the panel is
    /// used. The move goes through SwiftUI alone: it replays a move that AppKit made first, and on
    /// a busy machine that replay ends the editing it was meant to start.
    func typeInField(_ text: String) async throws {
        host.rootView.model.wantsField = true
        for _ in 0..<200 where !(typing && host.rootView.model.fieldHasFocus) { await settle() }
        let editor = try #require(window.firstResponder as? NSTextView)
        editor.insertText(text, replacementRange: NSRange(location: NSNotFound, length: 0))
        await settle()
    }

    /// Whether a text field's editor holds the keyboard.
    var typing: Bool { (window.firstResponder as? NSTextView)?.isFieldEditor == true }

    /// Where the keyboard is, for a failure message.
    var keyboardHolder: String {
        "\(window.firstResponder.map { String(describing: Swift.type(of: $0)) } ?? "none") focused=\(focused)"
    }

    func frame(_ label: String) throws -> CGRect {
        let node = try #require(nodes.first { $0.label == label })
        return try #require(node.node.value(forKey: "accessibilityFrame") as? NSValue).rectValue
    }

    func press(_ label: String) async throws {
        #expect(try #require(nodes.first { $0.label == label }).press())
        await settle()
    }

    func settle() async {
        for _ in 0..<8 {
            host.layoutSubtreeIfNeeded()
            await Task.yield()
            try? await Task.sleep(for: .milliseconds(20))
        }
    }

    func close() {
        window.contentView = nil
        window.close()
    }
}

@MainActor
@Observable
private final class PanelFocusModel {
    static let initialRows = [
        TranscriberBluetoothAudioRow(id: "aa", name: "Studio headphones", symbol: "headphones", connected: true, isOutput: true),
        TranscriberBluetoothAudioRow(id: "bb", name: "Desk earbuds", symbol: "headphones", connected: true, isOutput: false),
        TranscriberBluetoothAudioRow(id: "cc", name: "Kitchen speaker", symbol: "hifispeaker.fill", connected: false, isOutput: false),
    ]
    var rows = PanelFocusModel.initialRows
    /// The form a narrow widget tile draws.
    var stacked = false
    var pendingID: String?
    var problem: String? = "Speaker unavailable. Check its power and range."
    var log: [String] = []
    var label = ""
    var wantsField = false
    var fieldHasFocus = false

    func retry() {
        log.append("retry")
        pendingID = "cc"
        problem = nil
    }

    /// The hardware answers: the speaker connected, or it failed again.
    func settle(problem: String?) {
        pendingID = nil
        self.problem = problem
        guard problem == nil else { return }
        rows[2] = TranscriberBluetoothAudioRow(id: "cc", name: "Kitchen speaker", symbol: "hifispeaker.fill", connected: true, isOutput: false)
    }
}

private struct PanelFocusProbe: View {
    @Bindable var model: PanelFocusModel
    @FocusState private var fieldFocused: Bool

    var body: some View {
        VStack {
            TranscriberBluetoothAudioPanel(
                rows: model.rows, pendingID: model.pendingID, problem: model.problem,
                problemID: model.problem == nil ? nil : "cc", stacked: model.stacked, onRetry: { model.retry() }
            )
            TextField("Label", text: $model.label)
                .focused($fieldFocused)
                .onChange(of: fieldFocused) { _, focused in model.fieldHasFocus = focused }
                .onChange(of: model.wantsField) { _, wanted in fieldFocused = wanted }
        }
        .environment(\.transcriberPanelFocusForced, true)
    }
}
