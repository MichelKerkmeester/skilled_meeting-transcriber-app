// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Skeleton Row
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

/// The loading stand-in for list rows of a known layout: a glyph block, a title bar and a trailing
/// bar on the edges and heights of the row, so nothing jumps when the content arrives. All blocks
/// appear together and so sweep together. VoiceOver hears the list once, never the bars.
///
/// A row that carries its own controls passes `controls`: a plate, a rule and two lines, then one
/// bar for each thing at the far end, which go under the lines where the row itself would wrap.
struct TranscriberSkeletonRows: View {
    enum Height: CGFloat {
        /// A plain list row.
        case single = 36
        /// A row with faces or a second line.
        case double = 44
    }

    /// The parts of a row that has controls at its far end. Every length is the one the row
    /// itself draws, so it already follows the zoom.
    struct Controls {
        /// The block at the start, such as a labelled check box.
        var plate: CGSize
        /// The rule between plate and lines. It sets the height of the row's content.
        var ruleHeight: CGFloat
        /// The bars at the far end in reading order, such as a status and a button.
        var trailing: [CGSize]
        /// What plate and lines keep before the far end goes under them.
        var leadingMinimum: CGFloat
        /// The space above and below the content of a row.
        var verticalPadding: CGFloat
        /// Words in place of the first row's title bar, for a wait that says what it waits for.
        var caption: String? = nil
    }

    var count = 4
    var height: Height = .single
    /// What VoiceOver reads for the whole block.
    var label = "Loading"
    var controls: Controls? = nil

    /// Title widths in points at 100 percent, mixed so the bars do not read as a table.
    private static let titleWidths: [CGFloat] = [220, 168, 264, 196]

    var body: some View {
        VStack(spacing: 0) {
            ForEach(0..<max(count, 0), id: \.self) { index in
                if let controls {
                    if index > 0 {
                        Rectangle()
                            .fill(TranscriberTheme.listHairline)
                            .frame(height: TranscriberTheme.hairline)
                    }
                    controlRow(index, controls)
                } else {
                    plainRow(index)
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
    }

    private func plainRow(_ index: Int) -> some View {
        HStack(spacing: TranscriberTheme.spacing8) {
            block(width: 16, height: 16)
            lines(index)
            Spacer(minLength: 0)
            block(width: 44, height: 10)
        }
        .padding(.horizontal, TranscriberTheme.spacing16)
        .frame(height: rem(height.rawValue))
    }

    private func controlRow(_ index: Int, _ controls: Controls) -> some View {
        let leading = HStack(spacing: TranscriberTheme.spacing12) {
            fixedBlock(controls.plate)
            Rectangle()
                .fill(TranscriberTheme.surfaceBorder)
                .frame(width: TranscriberTheme.hairline, height: controls.ruleHeight)
            if index == 0, let caption = controls.caption {
                VStack(alignment: .leading, spacing: TranscriberTheme.spacing6) {
                    Text(caption)
                        .font(TranscriberTheme.caption())
                        .foregroundStyle(TranscriberTheme.textSecondary)
                        .lineLimit(1)
                    if height == .double { block(width: 120, height: 8) }
                }
            } else {
                lines(index)
            }
        }
        let trailing = HStack(spacing: TranscriberTheme.spacing12) {
            ForEach(Array(controls.trailing.enumerated()), id: \.offset) { _, size in
                fixedBlock(size)
            }
        }
        return ViewThatFits(in: .horizontal) {
            HStack(spacing: TranscriberTheme.spacing12) {
                leading.frame(minWidth: controls.leadingMinimum, idealWidth: controls.leadingMinimum,
                              maxWidth: .infinity, alignment: .leading)
                trailing
            }
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
                leading
                trailing.frame(maxWidth: .infinity, alignment: .trailing)
            }
        }
        .padding(.vertical, controls.verticalPadding)
    }

    private func lines(_ index: Int) -> some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing6) {
            block(width: Self.titleWidths[index % Self.titleWidths.count], height: 10)
            if height == .double { block(width: 120, height: 8) }
        }
    }

    /// A block of a size the caller has already scaled.
    private func fixedBlock(_ size: CGSize) -> some View {
        TranscriberShimmerBlock(cornerRadius: TranscriberTheme.cornerSmall)
            .frame(width: size.width, height: size.height)
    }

    private func block(width: CGFloat, height: CGFloat) -> some View {
        TranscriberShimmerBlock(cornerRadius: TranscriberTheme.cornerSmall)
            .frame(maxWidth: rem(width), minHeight: rem(height), maxHeight: rem(height))
    }
}
