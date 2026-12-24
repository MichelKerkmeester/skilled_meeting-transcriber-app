// ───────────────────────────────────────────────────────────────
// MODULE: Cotypist Setup Guide Controller
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// Stays at actual size under the main window zoom: lengths here are plain points and theme sizes
// come from `TranscriberTheme.fixed`.
import AppKit
import SwiftUI

/// Where the Cotypist setup guide sits relative to System Settings: beside the window when there's
/// room, so it never covers the Input Sources sheet or its add dialog (both centred on the window).
enum CotypistSetupGuideLayout {
    static let size = CGSize(width: 300, height: 290)
    static let gap: CGFloat = 14

    static func frame(besides settingsWindow: CGRect, on screen: CGRect) -> CGRect {
        let y = min(max(settingsWindow.maxY - size.height - 52, screen.minY + 12), screen.maxY - size.height - 12)
        let right = CGRect(x: settingsWindow.maxX + gap, y: y, width: size.width, height: size.height)
        if right.maxX <= screen.maxX - 8 { return right.integral }
        let left = CGRect(x: settingsWindow.minX - gap - size.width, y: y, width: size.width, height: size.height)
        if left.minX >= screen.minX + 8 { return left.integral }
        // No room either side: the bottom-left corner of the window, clear of the centred sheet.
        return CGRect(x: settingsWindow.minX + 16, y: settingsWindow.minY + 16, width: size.width, height: size.height).integral
    }
}

/// A floating guide beside System Settings for adding the Cotypist input source — the one setup
/// step macOS reserves for the user. Styled after the Accessibility drag guide; it doesn't take
/// focus, follows the Settings window, and is closed by `CotypistSetup` once setup completes.
@MainActor
final class CotypistSetupGuideController {
    var onClose: (() -> Void)?

    private let model = CotypistSetupGuideModel()
    private var panel: NSPanel?
    private var followTimer: Timer?

    func show(inputSourceName: String, suggestsRelogin: Bool) {
        model.inputSourceName = inputSourceName
        model.suggestsRelogin = suggestsRelogin
        ensurePanel()
        reposition()
        guard followTimer == nil else { return }
        let timer = Timer.scheduledTimer(withTimeInterval: 0.3, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.reposition() }
        }
        RunLoop.main.add(timer, forMode: .common)
        followTimer = timer
    }

    func dismiss() {
        followTimer?.invalidate()
        followTimer = nil
        panel?.orderOut(nil)
        panel?.close()
        panel = nil
    }

    /// Shown only while System Settings is open and frontmost, tracking its window.
    private func reposition() {
        guard let panel else { return }
        let settingsFrontmost = NSWorkspace.shared.frontmostApplication?.bundleIdentifier
            == AccessibilityPermissionGuidePresentationPolicy.systemSettingsBundleID
        guard settingsFrontmost, let window = SystemSettingsWindowLocator.mainWindowFrame() else {
            panel.orderOut(nil)
            return
        }
        let screen = NSScreen.screens.first { $0.frame.intersects(window) }?.visibleFrame ?? window
        panel.setFrame(CotypistSetupGuideLayout.frame(besides: window, on: screen), display: true)
        panel.orderFrontRegardless()
    }

    private func ensurePanel() {
        guard panel == nil else { return }
        let panel = NSPanel(contentRect: CGRect(origin: .zero, size: CotypistSetupGuideLayout.size),
                            styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        // `panel` keeps its own reference
        panel.isReleasedWhenClosed = false
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = false
        panel.hidesOnDeactivate = false
        panel.becomesKeyOnlyIfNeeded = true
        panel.level = NSWindow.Level(rawValue: NSWindow.Level.floating.rawValue + 1)
        panel.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary, .transient, .ignoresCycle]
        let view = NSHostingView(rootView: CotypistSetupGuideView(model: model) { [weak self] in
            self?.onClose?()
        }.preferredColorScheme(.dark))
        view.autoresizingMask = [.width, .height]
        panel.contentView = view
        self.panel = panel
    }
}

@MainActor
final class CotypistSetupGuideModel: ObservableObject {
    @Published var inputSourceName = ""
    @Published var suggestsRelogin = false
}

struct CotypistSetupGuideView: View {
    @ObservedObject var model: CotypistSetupGuideModel
    /// The icon of the app the guide names. The running app draws its own; a picture passes the
    /// icon built from its assets, so the row shows what macOS would list.
    var appIcon: NSImage = NSApplication.shared.applicationIconImage
    let onClose: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.fixed.spacing12) {
            HStack {
                Text("Turn on Cotypist")
                    .font(TranscriberTheme.fixed.font(size: CotypistGuideTextSize.body, weight: .semibold))
                    .foregroundStyle(TranscriberTheme.textPrimary)
                Spacer()
                Button(action: onClose) {
                    TranscriberIcon(.x, size: TranscriberTheme.fixed.glyphSmall)
                        .foregroundStyle(TranscriberTheme.textSecondary)
                        .frame(width: TranscriberTheme.fixed.controlHeight, height: TranscriberTheme.fixed.controlHeight)
                }
                .buttonStyle(.transcriber(.quiet, shape: .rounded(TranscriberTheme.fixed.cornerSmall)))
                .help("Close")
                .accessibilityLabel("Close Cotypist setup guide")
            }

            step(1, "Next to **Input Sources**, click **Edit…**")
            step(2, "Click **+** at the bottom left, then **English**")
            // A macOS quirk: the first time English is chosen, its list of input sources can be empty.
            Text("List empty? Click another language, then English again.")
                .font(TranscriberTheme.fixed.captionMedium())
                .foregroundStyle(TranscriberTheme.textSecondary)
                .padding(.leading, CotypistSetupGuideMetrics.noteLeadingInset)
                .padding(.top, -TranscriberTheme.fixed.spacing6)
                .fixedSize(horizontal: false, vertical: true)
            step(3, "Choose this, then click **Add**:")

            PermissionGuideAppRow(appName: model.inputSourceName, appIcon: appIcon)
                .frame(height: CotypistSetupGuideMetrics.rowHeight)
                .overlay(
                    RoundedRectangle(cornerRadius: TranscriberTheme.fixed.cornerMedium)
                        .stroke(TranscriberTheme.accent, style: StrokeStyle(lineWidth: 1.5, dash: [6, 4]))
                )

            if model.suggestsRelogin {
                Text("Not in the list? macOS lists new input sources after you log out and back in. Then turn Cotypist on again.")
                    .font(TranscriberTheme.fixed.captionMedium())
                    .foregroundStyle(TranscriberTheme.accentText)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                HStack(spacing: TranscriberTheme.fixed.spacing6) {
                    ProgressView()
                        .transcriberSpinner()
                    Text("Cotypist turns on as soon as it's added")
                        .font(TranscriberTheme.fixed.captionMedium())
                        .foregroundStyle(TranscriberTheme.textSecondary)
                }
            }
        }
        .padding(TranscriberTheme.fixed.spacing16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(TranscriberTheme.backgroundRaised)
        .clipShape(RoundedRectangle(cornerRadius: TranscriberTheme.fixed.cornerPanel))
        .overlay(RoundedRectangle(cornerRadius: TranscriberTheme.fixed.cornerPanel).stroke(TranscriberTheme.surfaceBorder, lineWidth: 1))
        .shadow(color: TranscriberTheme.shadow.opacity(TranscriberTheme.accentShadePressed),
                radius: TranscriberTheme.fixed.spacing12, y: TranscriberTheme.fixed.spacing4)
        .padding(CotypistSetupGuideMetrics.panelOuterInset)
        // The shared button style reads this to keep its focus ring at actual size.
        .environment(\.transcriberZoomExempt, true)
    }

    private func step(_ number: Int, _ text: LocalizedStringKey) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: TranscriberTheme.fixed.spacing8) {
            Text("\(number)")
                .font(TranscriberTheme.fixed.font(size: CotypistGuideTextSize.metadata, weight: .bold))
                .foregroundStyle(TranscriberTheme.accentText)
                .frame(width: CotypistSetupGuideMetrics.stepBadgeSide, height: CotypistSetupGuideMetrics.stepBadgeSide)
                .background(Circle().fill(TranscriberTheme.accentSubtle))
            Text(text)
                .font(TranscriberTheme.fixed.font(size: CotypistGuideTextSize.caption, weight: .medium))
                .foregroundStyle(TranscriberTheme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

// MARK: - COTYPIST SETUP GUIDE METRICS
/// Actual-size lengths for the Cotypist setup guide, which stays fixed under the window zoom.
private enum CotypistSetupGuideMetrics {
    static let noteLeadingInset: CGFloat = 26
    static let rowHeight: CGFloat = 46
    static let stepBadgeSide: CGFloat = 18
    static let panelOuterInset: CGFloat = 2
}

// MARK: - TEXT SIZES
private enum CotypistGuideTextSize {
    static let metadata: CGFloat = 11
    static let caption: CGFloat = 12
    static let body: CGFloat = 14
}
