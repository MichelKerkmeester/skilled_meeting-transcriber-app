// ───────────────────────────────────────────────────────────────
// MODULE: Bluetooth Audio Panel
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The live device panel of the Bluetooth audio widget. Output, connected and disconnected
// devices each carry their own explicit action, so looking at the list or editing the layout
// never changes where the sound goes. Only a device button routes audio.
import SwiftUI

// MARK: - 1. MODEL
/// One paired device as the panel draws it, independent of the hardware model behind it.
struct TranscriberBluetoothAudioRow: Identifiable, Equatable, Sendable {
    let id: String
    let name: String
    let symbol: String
    let connected: Bool
    let isOutput: Bool
}

/// What the panel shows and which action each row offers.
enum TranscriberBluetoothAudioLogic {
    enum Body: Equatable, Sendable {
        case loading
        case empty
        case devices
    }

    enum RowAction: Equatable, Sendable {
        /// The sound already plays here, so the row shows a check instead of a button.
        case output
        case useAsOutput
        case connect
        case cancel
    }

    static let title = "Bluetooth audio"
    static let refreshTitle = "Refresh"
    static let loadingTitle = "Looking for devices…"
    static let emptyTitle = "No paired audio devices"
    static let emptyDetail = "Pair headphones or a speaker on this Mac."
    static let settingsTitle = "Open Bluetooth settings"
    static let retryTitle = "Try again"
    static let footnote = "These controls change sound output on this Mac."
    static let outputLabel = "Output"

    /// The loading state holds the list's height until the first read lands, so the panel never
    /// claims there are no devices before it has looked.
    static func body(hasRead: Bool, rows: [TranscriberBluetoothAudioRow]) -> Body {
        guard hasRead else { return .loading }
        return rows.isEmpty ? .empty : .devices
    }

    /// A pending device offers Cancel. Every other row keeps its own action, and the output's
    /// check never moves while another device connects.
    static func action(for row: TranscriberBluetoothAudioRow, pendingID: String?) -> RowAction {
        if row.id == pendingID { return .cancel }
        if row.isOutput { return .output }
        return row.connected ? .useAsOutput : .connect
    }

    static func status(for row: TranscriberBluetoothAudioRow, pendingID: String?) -> String {
        if row.id == pendingID { return row.connected ? "Switching…" : "Connecting…" }
        return row.connected ? "Connected" : "Disconnected"
    }

    /// Where the keyboard goes when the button it was on leaves the panel: back to the same
    /// device while its row offers an action, else the next device in order that does, else the
    /// first one. Nil means no row has a button.
    static func focusTarget(returningTo id: String, rows: [TranscriberBluetoothAudioRow], pendingID: String?) -> String? {
        let start = rows.firstIndex { $0.id == id } ?? 0
        let ordered = rows[start...] + rows[..<start]
        return ordered.first { action(for: $0, pendingID: pendingID) != .output }?.id
    }

    /// `short` is for a tile too narrow for the whole words beside the name of the device.
    static func actionTitle(_ action: RowAction, short: Bool = false) -> String? {
        switch action {
        case .output: return nil
        case .useAsOutput: return short ? "Use" : "Use as output"
        case .connect: return "Connect"
        case .cancel: return "Cancel"
        }
    }
}

/// The panel's own lengths, on the zoom scale like every other card.
enum TranscriberBluetoothAudioMetrics {
    static var inset: CGFloat { TranscriberTheme.spacing16 }
    static var rowHeight: CGFloat { rem(56) }
    /// A row inside a widget tile, whose name and state stand closer together.
    static var tileRowHeight: CGFloat { rem(38) }
    /// A stacked row with a button: the name on one line, its state and the button under it.
    static var stackedRowHeight: CGFloat { rem(46) }
    static var stackedRowGap: CGFloat { TranscriberTheme.spacing2 }
    static var iconSize: CGFloat { TranscriberTheme.glyphMedium }
    static var iconSlot: CGFloat { rem(22) }
    static var skeletonWidth: CGFloat { rem(200) }
    static var skeletonHeight: CGFloat { rem(10) }
    static var skeletonRows: Int { 3 }
    /// Loading and empty are as high as three devices, so nothing under the panel moves.
    static var placeholderHeight: CGFloat { rowHeight * CGFloat(skeletonRows) }
    /// Under this width a tile writes "Use", so the name of the device keeps its room.
    static var shortActionWidth: CGFloat { rem(260) }
}

// MARK: - 2. FOCUS SEAM
private struct TranscriberPanelFocusForcedKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    /// Buttons take the keyboard only while the Mac's keyboard navigation setting is on, which a
    /// test process cannot change. A test sets this to let the panel's controls take it anyway.
    var transcriberPanelFocusForced: Bool {
        get { self[TranscriberPanelFocusForcedKey.self] }
        set { self[TranscriberPanelFocusForcedKey.self] = newValue }
    }
}

private struct TranscriberPanelFocusModifier<Target: Hashable>: ViewModifier {
    let focus: FocusState<Target?>.Binding
    let target: Target
    @Environment(\.transcriberPanelFocusForced) private var forced

    @ViewBuilder
    func body(content: Content) -> some View {
        if forced {
            content.focusable().focused(focus, equals: target)
        } else {
            content.focused(focus, equals: target)
        }
    }
}

private struct TranscriberForcedFocusModifier: ViewModifier {
    @Environment(\.transcriberPanelFocusForced) private var forced

    @ViewBuilder
    func body(content: Content) -> some View {
        if forced { content.focusable() } else { content }
    }
}

extension View {
    /// Lets a button take the keyboard in a test that asks for it. In the app nothing changes.
    func transcriberForcedFocus() -> some View { modifier(TranscriberForcedFocusModifier()) }
}

private extension View {
    func panelFocus<Target: Hashable>(_ focus: FocusState<Target?>.Binding, _ target: Target) -> some View {
        modifier(TranscriberPanelFocusModifier(focus: focus, target: target))
    }
}

// MARK: - 3. VIEW
/// The header with Refresh, a hairline, then the loading, empty or device body and the failed
/// operation's recovery beside it.
struct TranscriberBluetoothAudioPanel: View {
    let rows: [TranscriberBluetoothAudioRow]
    var hasRead = true
    var pendingID: String? = nil
    var problem: String? = nil
    /// The device the failed operation was for, so Retry can hand the keyboard back to its row.
    var problemID: String? = nil
    var rowLimit: Int = .max
    var showsFootnote = false
    /// A full panel holds the list's height while loading or empty. A small widget tile has no
    /// room for that, so it draws the same states at their natural height.
    var reservesHeight = true
    /// False inside a widget tile, which draws the name, the glyph and Refresh in its own top row.
    var showsHeader = true
    var shortActions = false
    /// A tile too narrow for a name beside its button gives the name its own line.
    var stacked = false
    var onRefresh: () -> Void = {}
    var onUse: (TranscriberBluetoothAudioRow) -> Void = { _ in }
    var onConnect: (TranscriberBluetoothAudioRow) -> Void = { _ in }
    var onCancel: () -> Void = {}
    var onRetry: () -> Void = {}
    var onOpenSettings: () -> Void = {}

    private enum FocusTarget: Hashable {
        case refresh
        case retry
        case device(String)
    }

    @FocusState private var focus: FocusTarget?
    /// The device whose operation the keyboard started. Its button changes title or leaves while
    /// the hardware answers, so the panel remembers the row until the operation settles or the
    /// person moves to another control.
    @State private var keyboardRow: String?

    private typealias Logic = TranscriberBluetoothAudioLogic
    private typealias Metrics = TranscriberBluetoothAudioMetrics

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if showsHeader {
                header
                TranscriberDivider()
                    .padding(.top, TranscriberTheme.spacing12)
            }
            switch Logic.body(hasRead: hasRead, rows: rows) {
            case .loading:
                loading
            case .empty:
                empty
            case .devices:
                deviceList
            }
            if showsFootnote {
                Text(Logic.footnote)
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(.top, TranscriberTheme.spacing12)
            }
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .onChange(of: focus) { previous, target in
            // Focus also leaves without a target when the person moves to a control outside the
            // panel. The button it left is still there then, while a button that went away with
            // the operation is not.
            if let target {
                if target != keyboardRow.map(FocusTarget.device) { keyboardRow = nil }
            } else if let previous, isOffered(previous) {
                keyboardRow = nil
            }
        }
        .onChange(of: pendingID) { returnFocus() }
        .onChange(of: rows) {
            returnFocus()
            // The first read after the operation shows its result, so a later one moves nothing.
            if pendingID == nil { keyboardRow = nil }
        }
        .onChange(of: problem) { _, problem in
            guard problem != nil else { return }
            returnFocus()
            keyboardRow = nil
        }
    }

    /// Runs Retry and moves the keyboard from the notice, which leaves the panel, to the failed
    /// device's own button. A pointer press moves nothing.
    private func retry() {
        let fromKeyboard = focus == .retry
        onRetry()
        guard fromKeyboard, let problemID else { return }
        keyboardRow = problemID
        returnFocus()
    }

    private func returnFocus() {
        guard let row = keyboardRow else { return }
        // With no button left to return to, the keyboard is free for good. Keeping the row would
        // let a later update take it back from wherever the person went since.
        guard let target = Logic.focusTarget(returningTo: row, rows: visibleRows, pendingID: pendingID) else {
            keyboardRow = nil
            return
        }
        focus = .device(target)
    }

    private func isOffered(_ target: FocusTarget) -> Bool {
        switch target {
        case .refresh: return showsHeader
        case .retry: return problem != nil
        case .device(let id):
            return visibleRows.contains { $0.id == id && Logic.action(for: $0, pendingID: pendingID) != .output }
        }
    }

    private var visibleRows: [TranscriberBluetoothAudioRow] { Array(rows.prefix(max(1, rowLimit))) }

    private var header: some View {
        HStack(spacing: TranscriberTheme.spacing8) {
            TranscriberStoredIcon(symbol: "headphones", size: Metrics.iconSize)
                .foregroundStyle(TranscriberTheme.textPrimary)
                .accessibilityHidden(true)
            Text(Logic.title)
                .font(TranscriberTheme.headline())
                .foregroundStyle(TranscriberTheme.textPrimary)
                .lineLimit(1)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: TranscriberTheme.spacing8)
            Button(action: onRefresh) { TranscriberButtonLabel(Logic.refreshTitle, size: .compact) }
                .buttonStyle(.transcriber(.quiet, size: .compact, extendsHitArea: true))
                .foregroundStyle(TranscriberTheme.textSecondary)
                .fixedSize()
                .panelFocus($focus, .refresh)
                .help("Read the paired devices again")
        }
    }

    private var loading: some View {
        VStack(spacing: TranscriberTheme.spacing12) {
            if reservesHeight {
                TranscriberStoredIcon(symbol: "headphones", size: TranscriberTheme.glyphLarge)
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .accessibilityHidden(true)
            }
            Text(Logic.loadingTitle)
                .font(TranscriberTheme.headline())
                .foregroundStyle(TranscriberTheme.textPrimary)
            VStack(spacing: TranscriberTheme.spacing16) {
                ForEach(0..<Metrics.skeletonRows, id: \.self) { _ in
                    Capsule()
                        .fill(TranscriberTheme.surfacePrimary)
                        .frame(width: Metrics.skeletonWidth, height: Metrics.skeletonHeight)
                }
            }
            .accessibilityHidden(true)
        }
        .padding(.top, TranscriberTheme.spacing12)
        .frame(maxWidth: .infinity, minHeight: reservesHeight ? Metrics.placeholderHeight : nil)
        .accessibilityElement(children: .combine)
    }

    private var empty: some View {
        TranscriberEmptyState(symbol: "headphones", title: Logic.emptyTitle, detail: Logic.emptyDetail,
                              showsGlyph: reservesHeight) {
            Button(action: onOpenSettings) { TranscriberButtonLabel(Logic.settingsTitle) }
                .buttonStyle(.transcriber(.secondary, size: .regular))
                .fixedSize()
        }
        .frame(maxWidth: .infinity, minHeight: reservesHeight ? Metrics.placeholderHeight : nil)
    }

    private var deviceList: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(visibleRows) { row in
                deviceRow(row)
            }
            // A tile that leaves rows out says how many devices there are, so none go missing silently.
            if rows.count > visibleRows.count {
                Text("\(rows.count) devices")
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .padding(.top, TranscriberTheme.spacing4)
            }
            if let problem {
                TranscriberNotice(style: .warning, message: problem, actionTitle: Logic.retryTitle, action: retry)
                    .panelFocus($focus, .retry)
                    .padding(.top, TranscriberTheme.spacing4)
            }
        }
    }

    private func deviceRow(_ row: TranscriberBluetoothAudioRow) -> some View {
        let action = Logic.action(for: row, pendingID: pendingID)
        let status = Logic.status(for: row, pendingID: pendingID)
        return Group {
            if stacked {
                stackedContent(row, action: action, status: status)
            } else {
                lineContent(row, action: action, status: status)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("\(row.name), \(status)")
    }

    private func lineContent(_ row: TranscriberBluetoothAudioRow, action: Logic.RowAction, status: String) -> some View {
        // The icons stand on the left edge of the title, in the panel and in a tile.
        HStack(spacing: showsHeader ? TranscriberTheme.spacing12 : TranscriberTheme.spacing8) {
            icon(row)
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing2) {
                name(row)
                state(status)
            }
            Spacer(minLength: TranscriberTheme.spacing8)
            trailing(action, row: row)
        }
        .frame(minHeight: showsHeader ? Metrics.rowHeight : Metrics.tileRowHeight)
    }

    /// The name has the whole width, so it reads in full. A device with a button has its state and
    /// the button on a second line. The current output needs none, and its badge is the check
    /// alone, with its word in help and VoiceOver.
    @ViewBuilder
    private func stackedContent(_ row: TranscriberBluetoothAudioRow, action: Logic.RowAction, status: String) -> some View {
        if action == .output {
            HStack(spacing: TranscriberTheme.spacing8) {
                icon(row)
                VStack(alignment: .leading, spacing: TranscriberTheme.spacing2) {
                    name(row)
                    state(status)
                }
                Spacer(minLength: TranscriberTheme.spacing4)
                check
                    .help(Logic.outputLabel)
                    .accessibilityLabel("Current output")
            }
            .frame(minHeight: Metrics.tileRowHeight)
        } else {
            VStack(alignment: .leading, spacing: Metrics.stackedRowGap) {
                HStack(spacing: TranscriberTheme.spacing8) {
                    icon(row)
                    name(row)
                }
                HStack(spacing: 0) {
                    state(status)
                    Spacer(minLength: TranscriberTheme.spacing4)
                    actionButton(action, row: row)
                }
            }
            .frame(minHeight: Metrics.stackedRowHeight)
        }
    }

    private func icon(_ row: TranscriberBluetoothAudioRow) -> some View {
        TranscriberStoredIcon(symbol: row.symbol, size: Metrics.iconSize, weight: .line)
            .foregroundStyle(TranscriberTheme.textSecondary)
            .frame(width: showsHeader ? Metrics.iconSlot : Metrics.iconSize, alignment: .leading)
            .accessibilityHidden(true)
    }

    private func name(_ row: TranscriberBluetoothAudioRow) -> some View {
        Text(row.name)
            // A tile sets the name one step smaller, so a long device name keeps its row.
            .font(showsHeader ? TranscriberTheme.calloutSemibold() : TranscriberTheme.captionMedium())
            .foregroundStyle(TranscriberTheme.textPrimary)
            .lineLimit(1)
    }

    private func state(_ status: String) -> some View {
        Text(status)
            .font(TranscriberTheme.caption())
            .foregroundStyle(TranscriberTheme.textSecondary)
            .lineLimit(1)
    }

    private var check: some View {
        TranscriberStoredIcon(symbol: "checkmark", size: TranscriberTheme.glyphSmall, weight: .line)
            .foregroundStyle(TranscriberTheme.successText)
    }

    @ViewBuilder
    private func trailing(_ action: Logic.RowAction, row: TranscriberBluetoothAudioRow) -> some View {
        switch action {
        case .output:
            HStack(spacing: TranscriberTheme.spacing6) {
                check
                    .accessibilityHidden(true)
                Text(Logic.outputLabel)
                    .font(TranscriberTheme.callout())
                    .foregroundStyle(TranscriberTheme.textPrimary)
            }
            .fixedSize()
            .accessibilityLabel("Current output")
        case .useAsOutput, .connect, .cancel:
            actionButton(action, row: row)
        }
    }

    private func actionButton(_ action: Logic.RowAction, row: TranscriberBluetoothAudioRow) -> some View {
        Button {
            keyboardRow = action != .cancel && focus == .device(row.id) ? row.id : nil
            switch action {
            case .useAsOutput: onUse(row)
            case .connect: onConnect(row)
            case .cancel: onCancel()
            case .output: break
            }
        } label: {
            TranscriberButtonLabel(Logic.actionTitle(action, short: shortActions) ?? "")
        }
        .buttonStyle(.transcriber(.secondary, size: .regular))
        .fixedSize()
        .panelFocus($focus, .device(row.id))
        .accessibilityLabel(Logic.actionTitle(action) ?? "")
        .help(action == .cancel ? "Stop connecting to \(row.name)" : "\(Logic.actionTitle(action) ?? "") \(row.name)")
    }
}
