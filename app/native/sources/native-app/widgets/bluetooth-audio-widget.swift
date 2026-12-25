// ───────────────────────────────────────────────────────────────
// MODULE: Bluetooth Audio Widget
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// Veil source: Sources/Veil/BluetoothAudio.swift lines 494-602
import SwiftUI

// The widget draws its device rows and permission states from Sources/Veil/BluetoothAudio.swift
// lines 494-602 on the design system roles, through the shared Bluetooth audio panel.
// The denied state's Settings link follows the nearby list at lines 642-644. No nearby search is
// ported, so paired devices pair in System Settings and no scan runs at any time.

// MARK: - 1. METRICS

/// Which devices a tile of a given size shows.
@MainActor
enum BluetoothAudioTileLogic {
    static let mostRows = 5

    /// Under this width a row has no room for a device's name beside its button, so it stacks.
    static var narrowWidth: CGFloat { rem(220) }
    /// How far a narrow tile's rows reach into its padding on the button's side, so the state of a
    /// device reads whole beside Connect and the count line keeps the name of the output whole.
    static var narrowReach: CGFloat { TranscriberTheme.spacing4 }
    static var countHeight: CGFloat { TranscriberTheme.compactControlHeight }

    private static func height(of device: BluetoothAudio.Device, pendingID: String?, narrow: Bool) -> CGFloat {
        let hasButton = !device.isOutput || device.id == pendingID
        return narrow && hasButton ? TranscriberBluetoothAudioMetrics.stackedRowHeight : TranscriberBluetoothAudioMetrics.tileRowHeight
    }

    /// The devices shown in `room`, in the order given. Only whole rows show, and the count line
    /// takes its room when rows are left out. The first device with a button is chosen before the
    /// others, so a low tile never keeps every action behind the count.
    static func shown(_ devices: [BluetoothAudio.Device], pendingID: String?, room: CGFloat, narrow: Bool) -> [BluetoothAudio.Device] {
        // Scaled lengths are fractions of a point, so a row that fits exactly must not drop out.
        let room = room + 0.5
        let heights = devices.map { height(of: $0, pendingID: pendingID, narrow: narrow) }
        if devices.count <= mostRows, heights.reduce(0, +) <= room { return devices }
        let lead = devices.firstIndex { !$0.isOutput || $0.id == pendingID }
        let order = (lead.map { [$0] } ?? []) + devices.indices.filter { $0 != lead }
        var chosen: Set<Int> = []
        var used = countHeight
        for index in order {
            guard chosen.count < mostRows, chosen.isEmpty || used + heights[index] <= room else { break }
            chosen.insert(index)
            used += heights[index]
        }
        return devices.indices.filter(chosen.contains).map { devices[$0] }
    }
}

// MARK: - 2. VIEW

/// Paired headphones and speakers in the shared device panel, inside the arrangement every widget
/// tile has. Each row carries its own explicit action, so only a device button changes where the
/// sound goes. Permission is asked only from the Allow button, and the widget shows sample rows
/// with inert actions in previews and renders.
@MainActor
struct BluetoothAudioWidgetView: View {
    let spot: WidgetSpot
    @ObservedObject var source: BluetoothAudio
    let live: Bool

    private typealias Logic = TranscriberBluetoothAudioLogic
    private typealias Metrics = TranscriberBluetoothAudioMetrics

    /// The current output leads. A tile with room for one row shows a device with a button, and
    /// the count line under it names the output.
    private var devices: [BluetoothAudio.Device] {
        let list = live ? source.devices : BluetoothAudio.samples
        return list.filter(\.isOutput) + list.filter { !$0.isOutput }
    }

    private var isBlocked: Bool { live && source.access != .allowed }
    private var hasProblem: Bool { live && source.problem != nil }

    var body: some View {
        WidgetTile(title: TranscriberBluetoothAudioLogic.title, symbol: WidgetSpot.Kind.bluetooth.symbol, align: spot.align,
                   actionTitle: isBlocked ? nil : TranscriberBluetoothAudioLogic.refreshTitle,
                   onAction: { if live { source.refresh() } }) {
            if isBlocked {
                let denied = source.access == .denied
                WidgetMessage(text: denied ? "Bluetooth is off for \(AppIdentity.displayName)" : "Switch the sound to your headphones here",
                              action: denied ? "Review access" : "Allow Bluetooth") {
                    if denied { source.openSettings() } else { source.requestAccess() }
                }
            } else if devices.isEmpty, !hasProblem {
                // The panel's own words for this need more height than a tile has.
                if live, !source.hasRead {
                    WidgetMessage(text: TranscriberBluetoothAudioLogic.loadingTitle)
                } else {
                    WidgetMessage(text: TranscriberBluetoothAudioLogic.emptyTitle, action: "Open Settings") {
                        if live { source.openSettings() }
                    }
                }
            } else {
                GeometryReader { proxy in deviceTile(in: proxy.size) }
            }
        }
    }

    private var pendingID: String? { live ? source.switching : nil }

    /// The rows follow the room. One panel stays in place for every size and row count, so the
    /// keyboard keeps its device while the list changes. A narrow tile stacks its rows. A failed step
    /// takes the room of one row for its notice, which the panel draws.
    private func deviceTile(in size: CGSize) -> some View {
        let narrow = size.width < BluetoothAudioTileLogic.narrowWidth
        let room = size.height - (hasProblem ? Metrics.tileRowHeight : 0)
        let shown = BluetoothAudioTileLogic.shown(devices, pendingID: pendingID, room: room, narrow: narrow)
        return VStack(alignment: .leading, spacing: 0) {
            panel(shown, stacked: narrow, shortActions: size.width < Metrics.shortActionWidth)
                .padding(.trailing, narrow ? -BluetoothAudioTileLogic.narrowReach : 0)
            if shown.count < devices.count {
                countButton(shown: shown)
                    .padding(.trailing, narrow ? -BluetoothAudioTileLogic.narrowReach : 0)
            }
        }
    }

    private static func row(_ device: BluetoothAudio.Device) -> TranscriberBluetoothAudioRow {
        TranscriberBluetoothAudioRow(id: device.id, name: device.name, symbol: device.symbol,
                                     connected: device.connected, isOutput: device.isOutput)
    }

    private func panel(_ shown: [BluetoothAudio.Device], stacked: Bool, shortActions: Bool) -> some View {
        TranscriberBluetoothAudioPanel(
            rows: shown.map(Self.row),
            hasRead: live ? source.hasRead : true,
            pendingID: pendingID,
            problem: live ? source.problem?.text : nil,
            problemID: live ? source.problem?.id : nil,
            reservesHeight: false,
            showsHeader: false,
            shortActions: shortActions,
            stacked: stacked,
            onUse: { use($0) },
            onConnect: { connect($0) },
            onCancel: { if live { source.cancelSwitch() } },
            onRetry: { if live { source.retry() } },
            onOpenSettings: { if live { source.openSettings() } }
        )
    }

    private func use(_ row: TranscriberBluetoothAudioRow) {
        if live, let device = device(row) { source.switchTo(device) }
    }

    private func connect(_ row: TranscriberBluetoothAudioRow) {
        if live, let device = device(row) { source.connect(device) }
    }

    private func device(_ row: TranscriberBluetoothAudioRow) -> BluetoothAudio.Device? {
        source.devices.first { $0.id == row.id }
    }

    // MARK: Count

    /// How many devices there are when rows are left out, so none go missing silently, and the way
    /// to all of them. It names the current output when that device's own row is among those left out.
    private func countButton(shown: [BluetoothAudio.Device]) -> some View {
        let count = "\(devices.count) devices"
        let hidden = devices.first { device in device.isOutput && !shown.contains { $0.id == device.id } }
        return Button {
            if live { source.openSettings() }
        } label: {
            HStack(spacing: TranscriberTheme.spacing4) {
                if let hidden {
                    TranscriberStoredIcon(symbol: "checkmark", size: TranscriberTheme.glyphSmall, weight: .line)
                        .foregroundStyle(TranscriberTheme.successText)
                    Text(hidden.name).lineLimit(1)
                    Text("·")
                }
                Text(count).fixedSize()
            }
            .font(TranscriberTheme.caption())
            .foregroundStyle(TranscriberTheme.textSecondary)
            .padding(.horizontal, TranscriberTheme.spacing8)
        }
        .buttonStyle(.transcriber(.quiet, size: .compact, bordered: false))
        // The words stand on the rows' left edge, and the plate reaches into the tile's padding.
        .padding(.horizontal, -TranscriberTheme.spacing8)
        .help(Logic.settingsTitle)
        .accessibilityLabel([hidden.map { "Current output \($0.name)" }, count, Logic.settingsTitle]
            .compactMap { $0 }.joined(separator: ", "))
    }
}
