// ───────────────────────────────────────────────────────────────
// MODULE: Bluetooth Audio
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// Veil source: Sources/Veil/BluetoothAudio.swift lines 16-492
import AppKit
import CoreAudio
import CoreBluetooth
import Combine
import Foundation
import IOBluetooth
import os

// The connector follows Sources/Veil/BluetoothAudio.swift lines 286-317 and the permission asker
// lines 472-492. Hardware sits behind `BluetoothAudioSourceing` and the permission request behind
// an injected asker factory so tests use a fake and nothing asks at launch. Reads run off the main
// thread and only while a live Bluetooth widget is on screen.

// MARK: - 1. TIMING AND LOG

/// The refresh pace of the paired device read while a live widget is watching.
enum BluetoothAudioTiming {
    static let refreshInterval: TimeInterval = 4
    static let refreshTolerance: TimeInterval = 1
    static let connectTimeout: TimeInterval = 20
    static let outputAttemptInterval: TimeInterval = 0.3
    static let outputAttempts = 34
}

private let bluetoothLog = Logger(subsystem: "com.skilled.transcriber", category: "bluetooth")

// MARK: - 2. HARDWARE SEAM

/// What the Bluetooth source needs from the machine: the permission setting, paired audio
/// devices, connecting, switching the sound output and disconnecting. The system implementation
/// uses IOBluetooth and CoreAudio; tests inject a fake.
protocol BluetoothAudioSourceing: AnyObject, Sendable {
    /// Bluetooth permission as macOS has it. Only reads the setting; never asks.
    func currentAccess() -> BluetoothAudio.Access
    /// Paired audio devices as the system reports them, with connected and output state.
    func readDevices() -> [BluetoothAudio.Device]
    /// Starts connecting a device. Returns false when the connection could not start and calls
    /// `completion` on the main queue with the result.
    func connect(_ device: BluetoothAudio.Device, completion: @escaping (Bool) -> Void) -> Bool
    /// Makes a connected device the sound output, waiting for its audio device to appear.
    func setOutput(_ device: BluetoothAudio.Device, completion: @escaping (Bool) -> Void)
    /// Closes the device connection; the sound falls back to whatever macOS picks.
    func disconnect(_ device: BluetoothAudio.Device)
    /// Opens the Bluetooth permission pane in System Settings.
    func openBluetoothSettings()
}

/// The object that keeps an unanswered permission request alive until macOS reports the answer.
protocol BluetoothPermissionAsking: AnyObject {}

// MARK: - 3. SOURCE

/// Paired Bluetooth headphones and speakers, AirPods first, for the Bluetooth audio widget: which
/// are connected and which one the sound goes to, and switching to one with a click by connecting
/// it and then making it the output. Only reads Bluetooth while a live widget is on screen, asks
/// permission only when the operator presses Allow, and reads off the main thread.
@MainActor
final class BluetoothAudio: ObservableObject {
    static let shared = BluetoothAudio()

    struct Device: Identifiable, Equatable, Sendable {
        /// The Bluetooth address, "aa-bb-cc-dd-ee-ff".
        let id: String
        let name: String
        let connected: Bool
        /// The sound is going to it.
        let isOutput: Bool

        var symbol: String {
            let n = name.lowercased()
            if n.contains("airpods max") { return "airpodsmax" }
            if n.contains("airpods pro") { return "airpodspro" }
            if n.contains("airpods") { return "airpods" }
            if n.contains("beats") { return "beats.headphones" }
            if n.contains("speaker") || n.contains("homepod") || n.contains("sonos") { return "hifispeaker.fill" }
            return "headphones"
        }
    }

    /// Whether Skilled Transcriber may use Bluetooth.
    enum Access: Equatable, Sendable {
        case unknown, allowed, denied
    }

    @Published private(set) var access: Access
    @Published private(set) var devices: [Device] = []
    /// The one being switched to, while it connects.
    @Published private(set) var switching: String?
    /// Why the last switch did not work out, by device.
    @Published private(set) var problem: (id: String, text: String)?
    /// Whether the paired list has been read once, so a widget can hold its rows' height with a
    /// loading state instead of claiming there are no devices.
    @Published private(set) var hasRead = false

    /// What the last failed operation was, so Retry repeats exactly that and nothing more.
    private var failed: (device: Device, routes: Bool)?
    /// Bumped on every switch and on cancel, so a late hardware answer for an abandoned switch
    /// can never change the output or the visible state.
    private var switchGeneration = 0

    static let samples: [Device] = [
        Device(id: "s1", name: "AirPods Pro", connected: true, isOutput: true),
        Device(id: "s2", name: "AirPods Max", connected: false, isOutput: false),
        Device(id: "s3", name: "Kitchen speaker", connected: false, isOutput: false),
    ]

    private let source: BluetoothAudioSourceing
    private let makeAsker: (@escaping () -> Void) -> BluetoothPermissionAsking
    private var asker: BluetoothPermissionAsking?
    private var watchers = 0
    private var timer: Timer?
    private var reading = false
    /// Where paired devices and Core Audio are read, so the main thread never waits on them.
    nonisolated private static let queue = DispatchQueue(label: "com.skilled.transcriber.bluetooth-audio", qos: .utility)

    init(
        source: BluetoothAudioSourceing = SystemBluetoothAudioSource(),
        makeAsker: @escaping (@escaping () -> Void) -> BluetoothPermissionAsking = { BluetoothAsker(answered: $0) }
    ) {
        self.source = source
        self.makeAsker = makeAsker
        self.access = source.currentAccess()
    }

    /// Asks for Bluetooth permission without blocking. Only called from the operator's Allow button.
    func requestAccess() {
        guard access == .unknown, asker == nil else { return }
        let asker = makeAsker { [weak self] in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.asker = nil
                self.access = self.source.currentAccess()
                if self.access == .allowed, self.watchers > 0 { self.startReading() }
            }
        }
        self.asker = asker
    }

    /// Marks a live Bluetooth widget on screen and starts reading when Bluetooth is allowed.
    func start() {
        watchers += 1
        let now = source.currentAccess()
        if now != access { access = now }
        startReading()
    }

    private func startReading() {
        guard timer == nil, access == .allowed, watchers > 0 else { return }
        refresh()
        let timer = Timer(timeInterval: BluetoothAudioTiming.refreshInterval, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.refresh() }
        }
        timer.tolerance = BluetoothAudioTiming.refreshTolerance
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    /// Marks a live Bluetooth widget gone; the last one stops the read timer.
    func stop() {
        watchers = max(0, watchers - 1)
        guard watchers == 0 else { return }
        timer?.invalidate()
        timer = nil
    }

    var watcherCount: Int { watchers }
    var isReading: Bool { timer != nil }

    /// Reads the paired devices again, off the main thread, and shows them when they changed.
    func refresh() {
        guard access == .allowed, !reading, watchers > 0 else { return }
        reading = true
        let source = self.source
        Self.queue.async { [weak self] in
            let list = BluetoothAudio.sorted(source.readDevices())
            DispatchQueue.main.async {
                MainActor.assumeIsolated {
                    guard let self else { return }
                    self.reading = false
                    if list != self.devices { self.devices = list }
                    if !self.hasRead { self.hasRead = true }
                }
            }
        }
    }

    /// The paired headphones and speakers: AirPods first, then whatever is connected, then by name.
    nonisolated static func sorted(_ list: [Device]) -> [Device] {
        list.sorted { a, b in
            let ka = (a.name.lowercased().contains("airpods") ? 0 : 1, a.connected ? 0 : 1, a.name, a.id)
            let kb = (b.name.lowercased().contains("airpods") ? 0 : 1, b.connected ? 0 : 1, b.name, b.id)
            return ka < kb
        }
    }

    /// Connects the device if it is not connected, then sends the sound to it. Nothing waits: the
    /// hardware seam reports back when the connection and the output change finish.
    func switchTo(_ device: Device) {
        bluetoothLog.info("switch to \(device.name, privacy: .private): asked")
        begin(device, routes: true)
    }

    /// Connects the device without moving the sound, so routing stays a separate, explicit step.
    func connect(_ device: Device) {
        bluetoothLog.info("connect \(device.name, privacy: .private): asked")
        begin(device, routes: false)
    }

    /// Stops waiting for a pending connection. The last confirmed output stays where it was.
    func cancelSwitch() {
        guard switching != nil else { return }
        switchGeneration += 1
        switching = nil
        problem = nil
        failed = nil
        refresh()
    }

    /// Repeats the operation that failed, beside the row it failed on.
    func retry() {
        guard let failed else { return }
        let current = devices.first { $0.id == failed.device.id } ?? failed.device
        begin(current, routes: failed.routes)
    }

    /// The device noun the unavailable message names, from the same name rule as the row glyph.
    static func unavailableText(for device: Device) -> String {
        let noun = device.symbol == "hifispeaker.fill" ? "Speaker" : "Device"
        return "\(noun) unavailable. Check its power and range."
    }

    private func begin(_ device: Device, routes: Bool) {
        guard switching == nil, access == .allowed else { return }
        switchGeneration += 1
        let generation = switchGeneration
        switching = device.id
        problem = nil
        failed = nil
        if device.connected {
            if routes {
                sendSound(to: device, routes: routes, generation: generation)
            } else {
                finishSwitch(problem: nil, for: device, routes: routes, generation: generation)
            }
            return
        }
        let started = source.connect(device) { [weak self] ok in
            MainActor.assumeIsolated {
                guard let self else { return }
                guard ok else {
                    self.finishSwitch(problem: Self.unavailableText(for: device), for: device,
                                      routes: routes, generation: generation)
                    return
                }
                if routes {
                    self.sendSound(to: device, routes: routes, generation: generation)
                } else {
                    self.finishSwitch(problem: nil, for: device, routes: routes, generation: generation)
                }
            }
        }
        if !started {
            finishSwitch(problem: Self.unavailableText(for: device), for: device, routes: routes, generation: generation)
        }
    }

    private func sendSound(to device: Device, routes: Bool, generation: Int) {
        guard generation == switchGeneration else { return }
        source.setOutput(device) { [weak self] ok in
            MainActor.assumeIsolated {
                self?.finishSwitch(problem: ok ? nil : "Connected, but the sound didn't switch", for: device,
                                   routes: routes, generation: generation)
            }
        }
    }

    private func finishSwitch(problem text: String?, for device: Device, routes: Bool, generation: Int) {
        guard generation == switchGeneration else { return }
        switching = nil
        problem = text.map { (device.id, $0) }
        failed = text == nil ? nil : (device, routes)
        refresh()
    }

    /// Disconnects the device; the sound goes back to whatever macOS picks.
    func disconnect(_ device: Device) {
        guard access == .allowed else { return }
        bluetoothLog.info("disconnect \(device.name, privacy: .private)")
        source.disconnect(device)
        refresh()
    }

    /// Shows a newly paired device straight away.
    func paired() { refresh() }

    /// Opens the Bluetooth permission pane in System Settings.
    func openSettings() {
        source.openBluetoothSettings()
    }
}

// MARK: - 4. SYSTEM HARDWARE

/// The system Bluetooth and audio source: IOBluetooth for paired audio devices and connecting,
/// Core Audio for the default output and CoreBluetooth for the permission setting. Stateless
/// between calls apart from the active connection and output wait on the main run loop.
final class SystemBluetoothAudioSource: BluetoothAudioSourceing, @unchecked Sendable {
    private var connector: BluetoothConnector?
    private var outputWait: Timer?

    func currentAccess() -> BluetoothAudio.Access {
        switch CBManager.authorization {
        case .allowedAlways: return .allowed
        case .notDetermined: return .unknown
        default: return .denied
        }
    }

    func readDevices() -> [BluetoothAudio.Device] {
        let output = Self.defaultOutputUID()?.lowercased() ?? ""
        let paired = (IOBluetoothDevice.pairedDevices() as? [IOBluetoothDevice]) ?? []
        let audio = paired.filter { $0.deviceClassMajor == UInt32(kBluetoothDeviceClassMajorAudio) }
        return audio.compactMap { device -> BluetoothAudio.Device? in
            guard let address = device.addressString?.lowercased() else { return nil }
            let connected = device.isConnected()
            return BluetoothAudio.Device(
                id: address,
                name: device.name ?? "Headphones",
                connected: connected,
                isOutput: connected && output.contains(address)
            )
        }
    }

    func connect(_ device: BluetoothAudio.Device, completion: @escaping (Bool) -> Void) -> Bool {
        guard let hardware = IOBluetoothDevice(addressString: device.id) else { return false }
        let connector = BluetoothConnector(device: hardware) { [weak self] status in
            self?.connector = nil
            guard status == kIOReturnSuccess else {
                bluetoothLog.error("connect \(device.name, privacy: .private) failed: \(status)")
                completion(false)
                return
            }
            completion(true)
        }
        self.connector = connector
        guard connector.start() else {
            self.connector = nil
            return false
        }
        return true
    }

    /// Makes a connected device the sound output once its sound device has appeared, polling a
    /// few times a second because the audio device shows up a moment after the connection.
    func setOutput(_ device: BluetoothAudio.Device, completion: @escaping (Bool) -> Void) {
        outputWait?.invalidate()
        var tries = 0
        let timer = Timer(timeInterval: BluetoothAudioTiming.outputAttemptInterval, repeats: true) { [weak self] timer in
            MainActor.assumeIsolated {
                tries += 1
                if let id = Self.audioDevice(address: device.id, name: device.name) {
                    timer.invalidate()
                    let ok = Self.setDefaultOutput(id)
                    self?.outputWait = nil
                    bluetoothLog.info("sound to \(device.name, privacy: .private): \(ok ? "done" : "refused")")
                    completion(ok)
                } else if tries >= BluetoothAudioTiming.outputAttempts {
                    timer.invalidate()
                    self?.outputWait = nil
                    bluetoothLog.error("no sound device appeared for \(device.name, privacy: .private)")
                    completion(false)
                }
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        outputWait = timer
        timer.fire()
    }

    func disconnect(_ device: BluetoothAudio.Device) {
        guard let hardware = IOBluetoothDevice(addressString: device.id) else { return }
        // Closing does not wait on the device.
        _ = hardware.closeConnection()
    }

    func openBluetoothSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Bluetooth") {
            NSWorkspace.shared.open(url)
        }
    }

    // MARK: Core Audio

    private static func address(
        _ selector: AudioObjectPropertySelector,
        _ scope: AudioObjectPropertyScope = kAudioObjectPropertyScopeGlobal
    ) -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(mSelector: selector, mScope: scope, mElement: kAudioObjectPropertyElementMain)
    }

    private static func string(_ id: AudioObjectID, _ selector: AudioObjectPropertySelector) -> String? {
        var a = address(selector)
        var value: Unmanaged<CFString>?
        var size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
        guard AudioObjectGetPropertyData(id, &a, 0, nil, &size, &value) == noErr, let v = value else { return nil }
        return v.takeRetainedValue() as String
    }

    static func defaultOutputUID() -> String? {
        var a = address(kAudioHardwarePropertyDefaultOutputDevice)
        var id = AudioObjectID(0)
        var size = UInt32(MemoryLayout<AudioObjectID>.size)
        guard AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &a, 0, nil, &size, &id) == noErr else {
            return nil
        }
        return string(id, kAudioDevicePropertyDeviceUID)
    }

    /// The output device for a Bluetooth address (its UID has the address in it), or failing that
    /// its name.
    static func audioDevice(address bt: String, name: String) -> AudioObjectID? {
        var a = address(kAudioHardwarePropertyDevices)
        var size: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(AudioObjectID(kAudioObjectSystemObject), &a, 0, nil, &size) == noErr else {
            return nil
        }
        var ids = [AudioObjectID](repeating: 0, count: Int(size) / MemoryLayout<AudioObjectID>.size)
        guard AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &a, 0, nil, &size, &ids) == noErr else {
            return nil
        }
        let outputs = ids.filter { id in
            var s = address(kAudioDevicePropertyStreams, kAudioObjectPropertyScopeOutput)
            var n: UInt32 = 0
            return AudioObjectGetPropertyDataSize(id, &s, 0, nil, &n) == noErr && n > 0
        }
        return outputs.first { string($0, kAudioDevicePropertyDeviceUID)?.lowercased().contains(bt) == true }
            ?? outputs.first { string($0, kAudioObjectPropertyName) == name }
    }

    static func setDefaultOutput(_ id: AudioObjectID) -> Bool {
        var device = id
        let size = UInt32(MemoryLayout<AudioObjectID>.size)
        var a = address(kAudioHardwarePropertyDefaultOutputDevice)
        let ok = AudioObjectSetPropertyData(AudioObjectID(kAudioObjectSystemObject), &a, 0, nil, size, &device) == noErr
        // System sounds follow, as when a device is picked in the menu bar.
        var s = address(kAudioHardwarePropertyDefaultSystemOutputDevice)
        _ = AudioObjectSetPropertyData(AudioObjectID(kAudioObjectSystemObject), &s, 0, nil, size, &device)
        return ok
    }
}

// MARK: - 5. CONNECTOR

/// Opens a connection to a device without waiting: IOBluetooth reports back on the main run loop.
private final class BluetoothConnector: NSObject {
    private let device: IOBluetoothDevice
    private let done: (IOReturn) -> Void
    private var finished = false

    init(device: IOBluetoothDevice, done: @escaping (IOReturn) -> Void) {
        self.device = device
        self.done = done
    }

    /// False if the connection could not even start.
    func start() -> Bool {
        let result = device.openConnection(self)
        guard result == kIOReturnSuccess else {
            bluetoothLog.error("openConnection refused: \(result)")
            return false
        }
        // A device that never answers still gets an answer from us.
        DispatchQueue.main.asyncAfter(deadline: .now() + BluetoothAudioTiming.connectTimeout) { [weak self] in
            self?.complete(kIOReturnTimeout)
        }
        return true
    }

    @objc func connectionComplete(_ device: IOBluetoothDevice!, status: IOReturn) {
        complete(status)
    }

    private func complete(_ status: IOReturn) {
        guard Thread.isMainThread else {
            DispatchQueue.main.async { [self] in complete(status) }
            return
        }
        guard !finished else { return }
        finished = true
        done(status)
    }
}

// MARK: - 6. PERMISSION ASKER

/// Asks macOS for Bluetooth permission: making a central manager shows the prompt, and its first
/// state update comes once the operator answered. Never waits.
final class BluetoothAsker: NSObject, CBCentralManagerDelegate, BluetoothPermissionAsking {
    private var manager: CBCentralManager?
    /// Called on the main queue (the manager's).
    private let answered: () -> Void

    init(answered: @escaping () -> Void) {
        self.answered = answered
        super.init()
        manager = CBCentralManager(delegate: self, queue: .main, options: [CBCentralManagerOptionShowPowerAlertKey: false])
    }

    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        // Still waiting on the person while it is undetermined.
        guard CBManager.authorization != .notDetermined else { return }
        manager?.delegate = nil
        manager = nil
        answered()
    }
}
