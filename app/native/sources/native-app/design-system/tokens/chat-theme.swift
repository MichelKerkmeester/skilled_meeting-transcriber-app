// ───────────────────────────────────────────────────────────────
// MODULE: Chat Theme
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

/// Shared visual tokens. Colors resolve in the current light/dark appearance.
/// The host app retains control over typography and surrounding page layout.
public struct TranscriberChatTheme {
    public var surface: Color
    public var border: Color
    public var accent: Color
    public var focus: Color
    public var muted: Color
    public var heading: Font
    public var subheading: Font
    /// The font of a Markdown heading by level, one to six.
    public var headingFont: (Int) -> Font
    /// Whether a Markdown heading of a level, one to six, takes the secondary ink, so a level
    /// can read apart from the one above it by ink as well as by size and weight.
    public var headingIsSecondary: (Int) -> Bool
    public var textFont: (CGFloat, Font.Weight) -> Font
    /// The monospaced font of code at a design size, so code follows the host's zoom as text does.
    public var codeFont: (CGFloat) -> Font
    /// Maps a design size to the host's zoomed size, for spacing and corner radii.
    public var metric: (CGFloat) -> CGFloat
    /// The top padding of a Markdown heading by level, in host points, so a host can give a
    /// parent heading more room than a child. The default keeps one uniform gap.
    public var headingSpacing: (Int) -> CGFloat
    /// The space between rendered Markdown blocks, and the height of a blank line, in host points.
    public var blockSpacing: CGFloat
    public var blankHeight: CGFloat

    public func font(size: CGFloat, weight: Font.Weight = .regular) -> Font {
        textFont(size, weight)
    }

    public init(
        surface: Color = .primary.opacity(0.045),
        border: Color = .primary.opacity(0.10),
        accent: Color = .accentColor,
        focus: Color? = nil,
        muted: Color = .secondary,
        textFont: @escaping (CGFloat, Font.Weight) -> Font = { .system(size: $0, weight: $1) },
        heading: Font = .title3.weight(.semibold),
        subheading: Font = .headline,
        headingFont: ((Int) -> Font)? = nil,
        headingIsSecondary: @escaping (Int) -> Bool = { $0 >= 6 },
        codeFont: @escaping (CGFloat) -> Font = { .system(size: $0, design: .monospaced) },
        metric: @escaping (CGFloat) -> CGFloat = { $0 },
        headingSpacing: @escaping (Int) -> CGFloat = { _ in 8 },
        blockSpacing: CGFloat = 7,
        blankHeight: CGFloat = 5
    ) {
        self.surface = surface
        self.border = border
        self.accent = accent
        self.focus = focus ?? accent
        self.muted = muted
        self.textFont = textFont
        self.heading = heading
        self.subheading = subheading
        // Without a scale of its own, the first level takes the heading and the rest the subheading.
        self.headingFont = headingFont ?? { $0 == 1 ? heading : subheading }
        self.headingIsSecondary = headingIsSecondary
        self.codeFont = codeFont
        self.metric = metric
        self.headingSpacing = headingSpacing
        self.blockSpacing = blockSpacing
        self.blankHeight = blankHeight
    }
}

private struct TranscriberChatThemeKey: EnvironmentKey {
    static let defaultValue = TranscriberChatTheme()
}

public extension EnvironmentValues {
    var chatTheme: TranscriberChatTheme {
        get { self[TranscriberChatThemeKey.self] }
        set { self[TranscriberChatThemeKey.self] = newValue }
    }
}

public extension View {
    /// Overrides tokens for this subtree without introducing app-specific dependencies.
    func chatTheme(_ theme: TranscriberChatTheme) -> some View {
        environment(\.chatTheme, theme)
    }
}
