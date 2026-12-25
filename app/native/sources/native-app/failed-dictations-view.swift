// ───────────────────────────────────────────────────────────────
// MODULE: Failed Dictations View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import SwiftUI

struct FailedDictationsView: View {
    let appState: AppState
    let controller: TranscriberController
    /// The recording the person folded out or in. Nil until a caret is pressed.
    @State private var choice: UUID??
    /// The row a picture opens as the user's own choice, the state a press on the caret sets.
    /// Only the screenshot reference writes this key, so the running app never reads it.
    @Environment(\.failedDictationsChosenRow) private var chosenRow: UUID?
    @State private var windowHeight: CGFloat = 0
    @State private var top: CGFloat = 0
    @State private var noticeHeight: CGFloat = 0
    @State private var pendingDiscard: FailedDictation?
    @State private var contentHeight: CGFloat = 0
    /// Where each row of the open and folded recordings stands in the content.
    @State private var rowFrames: [String: CGRect] = [:]

    /// The room from the top of this block to the foot of the window, zero until it is measured.
    private var freeHeight: CGFloat { windowHeight > 0 ? max(windowHeight - top, 0) : 0 }

    private var expandedID: UUID? {
        if let choice { return choice }
        // Every row starts folded. A picture's chosen row stands as a caret press left it.
        return chosenRow
    }

    private var canRetry: Bool {
        appState.recoveringDictationID == nil && appState.dictationState == .idle
            && appState.activeAudioImportCount == 0 && appState.modelFileMutationCount == 0
            && !appState.isMeetingRecording && !appState.isMeetingStarting
    }

    private var canDiscard: Bool {
        appState.recoveringDictationID == nil && appState.activeAudioImportCount == 0
    }

    var body: some View {
        if !appState.failedDictations.isEmpty {
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
                TranscriberNotice(
                    style: .warning,
                    title: "Recordings to recover",
                    message: "Failed recordings stay on this Mac until recovered or discarded. Retry uses your selected local model and saves text to history."
                )
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { noticeHeight = $0 }
                // The cap hides recordings, so the list says that it goes on and rests on whole lines.
                SidebarFadingScroll(surface: TranscriberTheme.backgroundBase, keepsSystemScroller: true,
                                    fadesBelow: !FailedDictationsLayout.restsOnWholeRow(
                                        contentHeight: contentHeight, cap: scrollCap,
                                        rows: Array(rowFrames.values), band: TranscriberTheme.spacing24)) {
                    VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
                        ForEach(appState.failedDictations) { record in
                            recording(record)
                        }
                    }
                    .onGeometryChange(for: CGFloat.self) { geometry in
                        geometry.size.height
                    } action: { height in
                        contentHeight = height
                    }
                    // Measured in the content, which is the scroll's own space at rest. A height that
                    // followed the scroll position would move the sign under the pointer.
                    .coordinateSpace(.named(FailedDictationsMetrics.contentSpace))
                }
                // Three folded rows and the sign at rest, so the list under the card keeps its room in a
                // zoomed window.
                .frame(height: FailedDictationsLayout.blockHeight(
                    contentHeight: contentHeight, cap: scrollCap, rows: Array(rowFrames.values),
                    band: TranscriberTheme.spacing24))
            }
            .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).minY } action: { top = $0 }
            .background { FailedDictationsWindowReader { windowHeight = $0 }.accessibilityHidden(true) }
            .confirmationDialog("Discard this failed recording?", isPresented: Binding(
                get: { pendingDiscard != nil }, set: { if !$0 { pendingDiscard = nil } }
            ), titleVisibility: .visible, presenting: pendingDiscard) { record in
                Button("Discard recording", role: .destructive) {
                    controller.discardFailedDictation(record)
                    pendingDiscard = nil
                }
            }
        }
    }

    private var scrollCap: CGFloat {
        FailedDictationsLayout.scrollCap(
            preferred: expandedID == nil ? FailedDictationsMetrics.restingHeight : FailedDictationsMetrics.openHeight,
            freeHeight: freeHeight,
            // The notice, the gap under it and the page's room under the block.
            around: noticeHeight + TranscriberTheme.spacing8 + TranscriberTheme.spacing12,
            factor: TranscriberTheme.zoom.factor,
            // As tall as the band the list's "More below" stands in.
            band: TranscriberTheme.spacing24)
    }

    private func recording(_ record: FailedDictation) -> some View {
        let isOpen = expandedID == record.id
        let day = record.startedAt.formatted(date: .abbreviated, time: .shortened)
        return VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
            HStack(spacing: TranscriberTheme.spacing8) {
                Button {
                    choice = .some(isOpen ? nil : record.id)
                } label: {
                    HStack(spacing: TranscriberTheme.spacing6) {
                        TranscriberIcon(isOpen ? .caretDown : .caretRight, size: TranscriberTheme.glyphSmall)
                            .foregroundStyle(TranscriberTheme.textTertiary)
                        Text(day)
                            .font(TranscriberTheme.captionMedium())
                            .foregroundStyle(TranscriberTheme.textPrimary)
                            .monospacedDigit()
                            .lineLimit(1)
                    }
                    .frame(minHeight: TranscriberTheme.controlHeight)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.transcriber(.quiet))
                .accessibilityLabel(day)
                .accessibilityValue(isOpen ? "Expanded" : "Collapsed")
                Spacer(minLength: TranscriberTheme.spacing8)
                if appState.recoveringDictationID == record.id {
                    ProgressView()
                        .transcriberSpinner()
                        .accessibilityLabel("Recovering")
                    button("Cancel") { controller.cancelDictationRecovery() }
                } else {
                    button("Retry locally") { controller.retryFailedDictation(record) }
                        .disabled(!canRetry)
                    Button { pendingDiscard = record } label: {
                        TranscriberButtonLabel("Discard\u{2026}")
                            .foregroundStyle(TranscriberTheme.destructiveText)
                    }
                    .buttonStyle(.transcriber(.quiet, size: .regular))
                    .disabled(!canDiscard)
                }
            }
            .modifier(wholeRow("\(record.id) head"))
            if isOpen {
                Text(record.failureMessage)
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .modifier(wholeRow("\(record.id) reason"))
                if let partial = record.partialTranscript {
                    Text("Available transcript (may be incomplete)")
                        .font(TranscriberTheme.captionMedium())
                        .foregroundStyle(TranscriberTheme.textSecondary)
                        .modifier(wholeRow("\(record.id) partial title"))
                    Text(partial)
                        .font(TranscriberTheme.body())
                        .textSelection(.enabled)
                        .fixedSize(horizontal: false, vertical: true)
                        .modifier(wholeRow("\(record.id) partial"))
                }
                MeetingRecordingPlayerView(recordingPath: controller.failedDictationAudioURL(record).path)
                    .modifier(wholeRow("\(record.id) player"))
                button("Show recording in Finder") { controller.revealFailedDictation(record) }
                    .modifier(wholeRow("\(record.id) reveal"))
            }
        }
    }

    /// A row the block draws only while it stands whole, and whose place it remembers under `key`.
    private func wholeRow(_ key: String) -> FailedDictationsRow {
        FailedDictationsRow { rowFrames[key] = $0 }
    }

    private func button(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) { TranscriberButtonLabel(title) }
            .buttonStyle(.transcriber(.secondary, size: .regular))
    }
}

/// Holds a row back while the block's edge would cut it, and reports its frame in the content.
private struct FailedDictationsRow: ViewModifier {
    /// Nil once the row has left the content.
    let report: (CGRect?) -> Void

    func body(content: Content) -> some View {
        content
            .modifier(SidebarWholeRow())
            .onGeometryChange(for: CGRect.self) {
                $0.frame(in: .named(FailedDictationsMetrics.contentSpace))
            } action: { report($0) }
            .onDisappear { report(nil) }
    }
}

// MARK: - FAILED DICTATIONS CHOSEN ROW
/// The opened row a picture carries as the user's choice, the state a press on the caret sets.
/// Only the screenshot reference writes this key, so the compact rule of the running app is
/// untouched by it.
private struct FailedDictationsChosenRowKey: EnvironmentKey {
    static let defaultValue: UUID? = nil
}

extension EnvironmentValues {
    var failedDictationsChosenRow: UUID? {
        get { self[FailedDictationsChosenRowKey.self] }
        set { self[FailedDictationsChosenRowKey.self] = newValue }
    }
}

// MARK: - FAILED DICTATIONS LAYOUT
/// How the recovery block gives way in a short pane, so the list under it stays in sight.
enum FailedDictationsLayout {
    /// The day heading and one row of the list, in plain points.
    static let listRoom: CGFloat = 30 + 36
    /// One folded recording, in plain points.
    static let leastHeight: CGFloat = 28

    /// The height the block takes: all of the recordings where they fit under `cap`, else down to the
    /// last row that stands whole, with `band` under it, so no blank room stands over "More below".
    /// A row taller than the viewport is drawn cut, so one that starts in sight keeps the whole cap.
    static func blockHeight(contentHeight: CGFloat, cap: CGFloat, rows: [CGRect], band: CGFloat) -> CGFloat {
        guard contentHeight > cap else { return contentHeight }
        guard let last = wholeRowEnd(rows: rows, viewport: cap - band) else { return cap }
        return min(last + band, cap)
    }

    /// Whether the cut block ends right under a whole row. Nothing is cut there, so it takes no
    /// fade, which would cover that row.
    static func restsOnWholeRow(contentHeight: CGFloat, cap: CGFloat, rows: [CGRect], band: CGFloat) -> Bool {
        contentHeight > cap && wholeRowEnd(rows: rows, viewport: cap - band) != nil
    }

    /// Where the last row that stands whole in `viewport` ends. Nil where a row too tall for it
    /// starts in sight, or no row ends in it.
    private static func wholeRowEnd(rows: [CGRect], viewport: CGFloat) -> CGFloat? {
        guard !rows.contains(where: { $0.height > viewport && $0.minY < viewport }) else { return nil }
        return rows.map(\.maxY).filter { $0 <= viewport + 0.5 }.max()
    }

    /// The most the recordings may take, with the band under them that says more hide below.
    /// `preferred` is the room for the recordings alone, `band` that band as drawn and `around`
    /// what the block draws besides both. A `freeHeight` of zero is not measured yet.
    static func scrollCap(preferred: CGFloat, freeHeight: CGFloat, around: CGFloat, factor: CGFloat,
                          band: CGFloat = 0) -> CGFloat {
        guard freeHeight > 0 else { return preferred + band }
        return max(min(preferred + band, freeHeight - around - listRoom * factor), leastHeight * factor + band)
    }
}

/// Reports the height of the window's content, and again when the window is resized.
private struct FailedDictationsWindowReader: NSViewRepresentable {
    let onChange: (CGFloat) -> Void

    func makeNSView(context: Context) -> ReaderView { ReaderView() }

    func updateNSView(_ view: ReaderView, context: Context) {
        view.onChange = onChange
        view.report()
    }

    @MainActor
    final class ReaderView: NSView {
        var onChange: (CGFloat) -> Void = { _ in }
        private var reported: CGFloat = 0

        override func hitTest(_ point: NSPoint) -> NSView? { nil }

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            NotificationCenter.default.removeObserver(self, name: NSWindow.didResizeNotification, object: nil)
            guard let window else { return }
            NotificationCenter.default.addObserver(self, selector: #selector(windowResized),
                                                   name: NSWindow.didResizeNotification, object: window)
            report()
        }

        @objc private func windowResized() { report() }

        /// Waits one turn, so no state changes while SwiftUI is still drawing.
        func report() {
            Task { @MainActor [weak self] in
                guard let self, let height = self.window?.contentView?.bounds.height, height != self.reported else { return }
                self.reported = height
                self.onChange(height)
            }
        }
    }
}

// MARK: - FAILED DICTATIONS METRICS
/// The height of the recovery list. The theme applies the window zoom when it reads a length.
private enum FailedDictationsMetrics {
    static let contentSpace = "failedDictations"
    static var restingHeight: CGFloat { rem(100) }
    static var openHeight: CGFloat { rem(200) }
}
