// ───────────────────────────────────────────────────────────────
// MODULE: Target Application Icon View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import SwiftUI
import TranscriberCore

@MainActor
private enum TargetApplicationIconResolver {
    private static let cache = NSCache<NSString, NSImage>()

    static func icon(bundleIdentifier: String?) -> NSImage? {
        guard let bundleIdentifier = bundleIdentifier?
            .trimmingCharacters(in: .whitespacesAndNewlines),
              !bundleIdentifier.isEmpty else {
            return nil
        }

        let key = bundleIdentifier as NSString
        if let cached = cache.object(forKey: key) {
            return cached
        }

        let runningURL = NSRunningApplication
            .runningApplications(withBundleIdentifier: bundleIdentifier)
            .first?
            .bundleURL
        guard let applicationURL = runningURL
                ?? NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleIdentifier) else {
            return nil
        }

        let icon = NSWorkspace.shared.icon(forFile: applicationURL.path)
        cache.setObject(icon, forKey: key)
        return icon
    }
}

struct TargetApplicationIconView: View {
    let appName: String
    let bundleIdentifier: String?
    var size: CGFloat = TranscriberTheme.glyphLarge

    private var accessibilityText: String {
        "Dictated into \(appName)"
    }

    var body: some View {
        Group {
            if let icon = TargetApplicationIconResolver.icon(bundleIdentifier: bundleIdentifier) {
                Image(nsImage: icon)
                    .resizable()
                    .scaledToFit()
            } else {
                TranscriberIcon(.selection, size: size * 0.74)
                    .foregroundStyle(TranscriberTheme.textTertiary)
                    .frame(width: size, height: size)
                    .background(TranscriberTheme.surfacePrimary)
                    .clipShape(RoundedRectangle(cornerRadius: size * 0.22))
            }
        }
        .frame(width: size, height: size)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
        .help(accessibilityText)
    }
}

struct TargetApplicationFilterMenu: View {
    let applications: [DictationTargetApplication]
    let selection: DictationTargetApplication?
    let onSelect: (DictationTargetApplication?) -> Void
    /// Drawn as the scope chip of a search bar, "All apps ▾", rather than a quiet filter label.
    var asScopeChip = false

    /// All apps first, a separator, then the apps A to Z, each as a radio row.
    private var sections: [TranscriberActionSection] {
        let sorted = applications.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        return [
            TranscriberActionSection(id: "target-all-apps", actions: [
                TranscriberAction(id: "target-all", title: "All apps", symbol: "square.grid.2x2",
                             mark: selection == nil ? .on : .off) { onSelect(nil) },
            ], kind: .radio),
            TranscriberActionSection(id: "target-apps", actions: sorted.map { application in
                TranscriberAction(id: "target-\(application.id)", title: application.name, symbol: "app-window",
                             mark: selection?.id == application.id ? .on : .off) { onSelect(application) }
            }, kind: .radio),
        ]
    }

    private var helpText: String {
        selection.map { "Showing dictations for \($0.name)" } ?? "Filter by destination app"
    }

    var body: some View {
        if asScopeChip {
            TranscriberMenuTrigger(itemID: "target-app-filter", title: "Destination application filter",
                              sections: sections, keepsSectionTitles: true, help: helpText, variant: .list) {
                TranscriberScopeChipLabel(title: selection?.name ?? "All apps")
                    .transcriberScopeChip()
            }
            .accessibilityLabel("Destination application filter")
        } else {
            quietMenu
        }
    }

    private var quietMenu: some View {
        TranscriberMenuTrigger(itemID: "target-app-filter-quiet", title: "Destination application filter",
                          sections: sections, keepsSectionTitles: true, help: helpText, variant: .list) {
            HStack(spacing: TranscriberTheme.spacing6) {
                if let selection {
                    TargetApplicationIconView(
                        appName: selection.name,
                        bundleIdentifier: selection.bundleID,
                        size: TranscriberTheme.glyphMedium
                    )
                    Text(selection.name)
                        .font(TranscriberTheme.metadata())
                        .lineLimit(1)
                } else {
                    TranscriberTheme.menuLabelSymbol("square.grid.2x2")
                        .font(TranscriberTheme.symbolFont(size: TargetApplicationIconMetrics.filterSymbolSize))
                    Text("Apps")
                        .font(TranscriberTheme.metadata())
                }
            }
            .foregroundStyle(selection == nil ? TranscriberTheme.textTertiary : TranscriberTheme.accentText)
            .padding(.horizontal, TranscriberTheme.spacing8)
            .padding(.vertical, TranscriberTheme.spacing4)
            .background(selection == nil ? Color.clear : TranscriberTheme.accent.opacity(TranscriberTheme.opacitySubtle))
            .clipShape(Capsule())
            .fixedSize()
        }
        .help(helpText)
        .accessibilityLabel("Destination application filter")
        .accessibilityValue(selection?.name ?? "All apps")
    }
}

// MARK: - TARGET APPLICATION ICON VIEW METRICS
/// Local metrics for the destination application filter. The theme applies the window zoom when
/// it reads a length.
private enum TargetApplicationIconMetrics {
    static var filterSymbolSize: CGFloat { rem(11) }
}
