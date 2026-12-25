// ───────────────────────────────────────────────────────────────
// MODULE: Appearance View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// Veil source: Sources/Veil/AppearanceView.swift lines 24-661
import AppKit
import SwiftUI
import UniformTypeIdentifiers

/// The Appearance page's actions, kept apart from the view so the listing, applying,
/// importing and exporting rules are testable without a window.
enum AppearanceThemesActions {
    static func themes(for tier: ThemeTier, defaults: UserDefaults = .standard) -> [OverlayTheme] {
        switch tier {
        case .designed: return OverlayThemeCatalog.designed
        case .minimal: return OverlayThemeCatalog.minimal
        case .custom: return OverlayThemeCatalog.customThemes(defaults: defaults)
        }
    }

    static func apply(_ themeID: String, defaults: UserDefaults = .standard) -> Bool {
        OverlayThemeCatalog.setSelected(themeID, defaults: defaults)
    }

    /// Imports a `.veiltheme` file into the user's library and makes it the active theme.
    static func importTheme(data: Data, defaults: UserDefaults = .standard) -> Result<OverlayTheme, ThemeSharing.Failure> {
        do {
            let (name, style) = try ThemeSharing.read(data)
            guard let id = OverlayThemeLibrary.add(name: name, style: style, defaults: defaults) else {
                return .failure(.lightTheme)
            }
            guard OverlayThemeCatalog.setSelected(id, defaults: defaults) else {
                return .failure(.unreadable)
            }
            return .success(OverlayThemeCatalog.named(id, defaults: defaults))
        } catch let failure as ThemeSharing.Failure {
            return .failure(failure)
        } catch {
            return .failure(.unreadable)
        }
    }

    static func exportTheme(_ theme: OverlayTheme) -> Data? {
        theme.exportData
    }

    /// Imports the file at `url`, refusing an oversized file before reading it into memory.
    static func importFile(at url: URL, defaults: UserDefaults = .standard) -> Result<OverlayTheme, ThemeSharing.Failure> {
        if let values = try? url.resourceValues(forKeys: [.fileSizeKey]),
           let size = values.fileSize,
           size > ThemeSharing.maxFileBytes {
            return .failure(.tooBig)
        }
        guard let data = try? Data(contentsOf: url) else {
            return .failure(.unreadable)
        }
        return importTheme(data: data, defaults: defaults)
    }

    static func deleteButtonLabel(for name: String) -> String {
        "Delete \(name)"
    }

    static func artworkQuality(defaults: UserDefaults = .standard) -> OverlayArtworkQuality {
        OverlayArtworkQuality.resolved(defaults: defaults)
    }

    static func setArtworkQuality(_ quality: OverlayArtworkQuality, defaults: UserDefaults = .standard) {
        OverlayArtworkQuality.store(quality, defaults: defaults)
    }
}

/// Sizes of the Appearance page, kept in one place so the tile grid scales with the zoom.
enum AppearanceThemesMetrics {
    static var tileMinimumWidth: CGFloat { rem(150) }
    static var thumbnailHeight: CGFloat { rem(84) }
    static var selectionRingWidth: CGFloat { rem(2) }
    static var thumbnailTitleWidth: CGFloat { rem(52) }
    static var thumbnailLineWidth: CGFloat { rem(34) }
    static var thumbnailButtonWidth: CGFloat { rem(38) }
    static var thumbnailSecondaryWidth: CGFloat { rem(24) }
    static var thumbnailTitleHeight: CGFloat { rem(6) }
    static var thumbnailLineHeight: CGFloat { rem(4) }
    static var thumbnailButtonHeight: CGFloat { rem(14) }
}

/// The Appearance page body: the three tiers, a grid of themes with artwork thumbnails, an
/// apply action per theme, and import and export of `.veiltheme` files. Chrome here reads the
/// design-system roles only. The theme's own colours appear inside `AppearanceThemeThumbnail`.
@MainActor
struct AppearanceThemesView: View {
    let defaults: UserDefaults
    @State private var tier: ThemeTier
    @State private var selectedThemeID: String
    @State private var artworkQuality: OverlayArtworkQuality
    @State private var message: String?

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let selected = OverlayThemeCatalog.selectedID(defaults: defaults)
        _selectedThemeID = State(initialValue: selected)
        _tier = State(initialValue: OverlayThemeCatalog.named(selected, defaults: defaults).tier)
        _artworkQuality = State(initialValue: AppearanceThemesActions.artworkQuality(defaults: defaults))
    }

    private var themesInTier: [OverlayTheme] {
        AppearanceThemesActions.themes(for: tier, defaults: defaults)
    }

    private var selectedTheme: OverlayTheme {
        OverlayThemeCatalog.named(selectedThemeID, defaults: defaults)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing12) {
            HStack(spacing: TranscriberTheme.spacing12) {
                TranscriberSegmentedControl(
                    options: ThemeTier.allCases,
                    selection: $tier,
                    accessibilityLabel: "Theme tier",
                    size: .control(.regular),
                    title: { $0.label }
                )
                Spacer(minLength: TranscriberTheme.spacing8)
                Button { importFile() } label: { TranscriberButtonLabel("Import…") }
                    .buttonStyle(.transcriber(.secondary, size: .compact))
                Button { exportSelected() } label: { TranscriberButtonLabel("Export…") }
                    .buttonStyle(.transcriber(.secondary, size: .compact))
                    .disabled(selectedTheme.tier == .designed)
            }
            HStack(spacing: TranscriberTheme.spacing12) {
                Text("Overlay artwork quality")
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                Spacer(minLength: TranscriberTheme.spacing8)
                TranscriberSegmentedControl(
                    options: OverlayArtworkQuality.allCases,
                    selection: $artworkQuality,
                    accessibilityLabel: "Overlay artwork quality",
                    size: .control(.regular),
                    title: { $0.label }
                )
            }
            .onChange(of: artworkQuality) { _, value in
                AppearanceThemesActions.setArtworkQuality(value, defaults: defaults)
            }
            if themesInTier.isEmpty {
                Text("No themes of your own yet. Import a .veiltheme file to add one.")
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .padding(.vertical, TranscriberTheme.spacing8)
            } else {
                LazyVGrid(
                    columns: [GridItem(.adaptive(minimum: AppearanceThemesMetrics.tileMinimumWidth),
                                       spacing: TranscriberTheme.spacing12, alignment: .top)],
                    alignment: .leading,
                    spacing: TranscriberTheme.spacing12
                ) {
                    ForEach(themesInTier) { theme in
                        AppearanceThemeTile(
                            theme: theme,
                            isSelected: theme.id == selectedThemeID,
                            onSelect: { apply(theme) },
                            onDelete: theme.tier == .custom ? { delete(theme) } : nil
                        )
                    }
                }
            }
            if let message {
                Text(message)
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textSecondary)
            }
            Text("Themes restyle the meeting overlay artwork only. Settings, lists and every other window keep the app's design roles.")
                .font(TranscriberTheme.caption())
                .foregroundStyle(TranscriberTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func apply(_ theme: OverlayTheme) {
        guard AppearanceThemesActions.apply(theme.id, defaults: defaults) else { return }
        selectedThemeID = theme.id
        message = "Using \(theme.name)."
    }

    private func delete(_ theme: OverlayTheme) {
        OverlayThemeLibrary.delete(theme.id, defaults: defaults)
        if selectedThemeID == theme.id {
            let fallback = OverlayThemeCatalog.defaultThemeID
            _ = AppearanceThemesActions.apply(fallback, defaults: defaults)
            selectedThemeID = fallback
        }
        message = "Deleted \(theme.name)."
    }

    private func importFile() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [UTType(filenameExtension: ThemeSharing.fileTypeExtension) ?? .json]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.message = "Choose a .veiltheme file to import"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        switch AppearanceThemesActions.importFile(at: url, defaults: defaults) {
        case .success(let theme):
            selectedThemeID = theme.id
            tier = .custom
            message = "Imported \(theme.name)."
        case .failure(let failure):
            message = failure.errorDescription
        }
    }

    private func exportSelected() {
        let theme = selectedTheme
        guard let data = AppearanceThemesActions.exportTheme(theme) else {
            message = "This theme cannot be exported."
            return
        }
        let panel = NSSavePanel()
        panel.allowedContentTypes = [UTType(filenameExtension: ThemeSharing.fileTypeExtension) ?? .json]
        panel.nameFieldStringValue = "\(theme.name).\(ThemeSharing.fileTypeExtension)"
        panel.message = "Export this theme as a .veiltheme file"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try data.write(to: url)
            message = "Exported \(theme.name)."
        } catch {
            message = "Could not export \(theme.name)."
        }
    }
}

/// One theme tile: the artwork thumbnail, the name, an In use badge on the active theme and a
/// delete action for the user's own themes.
private struct AppearanceThemeTile: View {
    let theme: OverlayTheme
    let isSelected: Bool
    let onSelect: () -> Void
    let onDelete: (() -> Void)?

    var body: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing6) {
            Button(action: onSelect) {
                VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
                    AppearanceThemeThumbnail(theme: theme)
                        .frame(height: AppearanceThemesMetrics.thumbnailHeight)
                        .clipShape(RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium))
                        .overlay {
                            RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium)
                                .strokeBorder(isSelected ? TranscriberTheme.accent : TranscriberTheme.surfaceBorder,
                                              lineWidth: isSelected ? AppearanceThemesMetrics.selectionRingWidth : TranscriberTheme.hairline)
                        }
                    HStack(spacing: TranscriberTheme.spacing6) {
                        Text(theme.name)
                            .font(TranscriberTheme.captionMedium())
                            .foregroundStyle(TranscriberTheme.textPrimary)
                            .lineLimit(1)
                        Spacer(minLength: 0)
                        if isSelected {
                            TranscriberBadge(text: "In use", tone: .accent)
                        }
                    }
                    Text(theme.tier.label)
                        .font(TranscriberTheme.metadata())
                        .foregroundStyle(TranscriberTheme.textTertiary)
                }
                .padding(TranscriberTheme.spacing8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.transcriber(.quiet, size: .compact))
            .accessibilityLabel(isSelected ? "\(theme.name), in use" : theme.name)
            if let onDelete {
                Button("Delete theme", role: .destructive, action: onDelete)
                    .buttonStyle(.transcriber(.quiet, size: .compact))
                    .font(TranscriberTheme.metadata())
                    .foregroundStyle(TranscriberTheme.destructiveText)
                    .accessibilityLabel(AppearanceThemesActions.deleteButtonLabel(for: theme.name))
            }
        }
    }
}

/// The only view on the Appearance page that reads a theme's own colours: a small artwork
/// preview drawn from the theme's artwork palette, behind the theme's artwork flag. Every
/// other view on the page reads the design-system roles, which `theme.chrome` resolves.
struct AppearanceThemeThumbnail: View {
    let theme: OverlayTheme

    private var artwork: OverlayThemeArtwork {
        theme.artwork
    }

    var body: some View {
        ZStack(alignment: .leading) {
            background
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing6) {
                RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall)
                    .fill(artwork.color(for: .text))
                    .frame(width: AppearanceThemesMetrics.thumbnailTitleWidth,
                           height: AppearanceThemesMetrics.thumbnailTitleHeight)
                RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall)
                    .fill(artwork.color(for: .text).opacity(TranscriberTheme.opacityStrong))
                    .frame(width: AppearanceThemesMetrics.thumbnailLineWidth,
                           height: AppearanceThemesMetrics.thumbnailLineHeight)
                Spacer(minLength: 0)
                HStack(spacing: TranscriberTheme.spacing4) {
                    RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall)
                        .fill(artwork.color(for: .accent))
                        .frame(width: AppearanceThemesMetrics.thumbnailButtonWidth,
                               height: AppearanceThemesMetrics.thumbnailButtonHeight)
                    RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall)
                        .fill(artwork.color(for: .card))
                        .frame(width: AppearanceThemesMetrics.thumbnailSecondaryWidth,
                               height: AppearanceThemesMetrics.thumbnailButtonHeight)
                }
            }
            .padding(TranscriberTheme.spacing8)
        }
    }

    @ViewBuilder
    private var background: some View {
        if theme.style.background == .gradient {
            LinearGradient(
                colors: [artwork.color(for: .background), artwork.color(for: .backgroundSecondary)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        } else {
            artwork.color(for: .background)
        }
    }
}
