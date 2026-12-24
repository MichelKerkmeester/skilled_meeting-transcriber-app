// ───────────────────────────────────────────────────────────────
// MODULE: Shimmer
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

/// A readable status label with a subtle highlight sweep. It owns no timer and
/// communicates no progress beyond the host's supplied text. Reduce Motion
/// removes the animated layer; VoiceOver reads the baseline text only once.
public struct TranscriberShimmer: View {
    private let text: String
    @Environment(\.transcriberReducedMotion) private var hostReducesMotion
    private var reduceMotion: Bool { TranscriberMotion.isReduced(host: hostReducesMotion) }

    public init(_ text: String) {
        self.text = text
    }

    public var body: some View {
        Text(verbatim: text)
            .overlay {
                if !reduceMotion {
                    TranscriberShimmerSweep(text: text)
                        .accessibilityHidden(true)
                        .allowsHitTesting(false)
                }
            }
    }
}

private struct TranscriberShimmerSweep: View {
    let text: String
    @State private var isSweeping = false

    var body: some View {
        GeometryReader { geometry in
            // The light moves inside a plate that stands still. A plate that travels would stretch
            // the frame VoiceOver outlines around the words.
            LinearGradient(
                colors: [.clear, .primary.opacity(0.38), .clear],
                startPoint: UnitPoint(x: isSweeping ? 1 : -0.65, y: 0.5),
                endPoint: UnitPoint(x: isSweeping ? 1.65 : 0, y: 0.5)
            )
            .frame(width: geometry.size.width, height: geometry.size.height)
            .mask {
                Text(verbatim: text)
                    .frame(width: geometry.size.width, height: geometry.size.height, alignment: .leading)
            }
            .clipped()
        }
        .onAppear {
            withAnimation(.linear(duration: TranscriberChartMotion.shimmerSweep)
                .repeatForever(autoreverses: false)) {
                isSweeping = true
            }
        }
    }
}

/// The block form of the shimmer: a quiet placeholder shape with a diagonal light passing over
/// it, for skeletons that hold the place of a card, a row or a button. Reduce Motion keeps the
/// plain shape. The host announces the loading once, so the block stays out of accessibility.
struct TranscriberShimmerBlock: View {
    var cornerRadius: CGFloat = TranscriberTheme.cornerMedium
    @State private var isSweeping = false
    @Environment(\.transcriberReducedMotion) private var hostReducesMotion
    private var reduceMotion: Bool { TranscriberMotion.isReduced(host: hostReducesMotion) }

    /// The light covers this share of the block and leans by this many degrees.
    private static let bandShare: CGFloat = 0.45
    private static let bandLean: Double = 18
    private static let bandOpacity: Double = 0.07

    var body: some View {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            .fill(TranscriberTheme.surfaceSelected)
            .overlay {
                if !reduceMotion {
                    GeometryReader { geometry in
                        let width = geometry.size.width
                        LinearGradient(
                            colors: [.clear, TranscriberTheme.textPrimary.opacity(Self.bandOpacity), .clear],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                        .frame(width: width * Self.bandShare, height: geometry.size.height * 2)
                        .rotationEffect(.degrees(Self.bandLean))
                        .offset(x: isSweeping ? width * 1.2 : -width * 0.7, y: -geometry.size.height / 2)
                    }
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .accessibilityHidden(true)
            .allowsHitTesting(false)
            .onAppear {
                guard !reduceMotion else { return }
                withAnimation(.linear(duration: TranscriberChartMotion.shimmerSweep).repeatForever(autoreverses: false)) { isSweeping = true }
            }
    }
}
