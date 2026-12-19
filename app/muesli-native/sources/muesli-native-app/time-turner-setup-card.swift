// ───────────────────────────────────────────────────────────────
// MODULE: Time Turner Setup Card
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI
import AIElementsSwift
import MuesliCore

// MARK: - 1. SETUP CARD
/// The pristine Time Turner page explains focused-window screenshots, local retention and app
/// exclusions before asking for confirmation. The card is centered in the page and built from
/// the shared card, glyph, text and button roles, so it follows the window zoom and theme.
struct TimeTurnerSetupCard: View {
    let onSetUp: () -> Void
    var setupFocus: FocusState<Bool>.Binding? = nil

    private var cardWidth: CGFloat { rem(TimeTurnerPageLogic.setupCardWidth) }

    var body: some View {
        MuesliCard(style: .inset, inset: 0, border: MuesliTheme.surfaceBorder) {
            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: MuesliTheme.spacing8) {
                    Text(TimeTurnerPageLogic.setupTitle)
                        .font(MuesliTheme.title2())
                        .foregroundStyle(MuesliTheme.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(TimeTurnerPageLogic.setupDetail)
                        .font(MuesliTheme.body())
                        .foregroundStyle(MuesliTheme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.horizontal, MuesliTheme.spacing24)
                .padding(.vertical, MuesliTheme.spacing24)
                .frame(maxWidth: .infinity, alignment: .leading)

                ForEach(Array(TimeTurnerPageLogic.setupRows.enumerated()), id: \.offset) { _, row in
                    explanationRow(row)
                }

                footer
            }
        }
        .frame(width: cardWidth)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(TimeTurnerPageLogic.setupTitle)
    }

    private func explanationRow(_ row: TimeTurnerPageLogic.SetupRow) -> some View {
        HStack(alignment: .center, spacing: MuesliTheme.spacing16) {
            MuesliIcon(row.icon, size: MuesliTheme.glyphLarge)
                .foregroundStyle(MuesliTheme.textSecondary)
                .frame(width: rem(20), height: rem(20))
            VStack(alignment: .leading, spacing: rem(5)) {
                Text(row.title)
                    .font(MuesliTheme.headline())
                    .foregroundStyle(MuesliTheme.textPrimary)
                Text(row.detail)
                    .font(MuesliTheme.callout())
                    .foregroundStyle(MuesliTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, MuesliTheme.spacing24)
        .padding(.vertical, MuesliTheme.spacing16)
        .overlay(alignment: .top) {
            Rectangle()
                .fill(MuesliTheme.listBorder)
                .frame(height: MuesliTheme.hairline)
                .allowsHitTesting(false)
        }
        .accessibilityElement(children: .combine)
    }

    private var footer: some View {
        HStack(spacing: MuesliTheme.spacing8) {
            Text(TimeTurnerPageLogic.setupFooter)
                .font(MuesliTheme.caption())
                .foregroundStyle(MuesliTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: MuesliTheme.spacing8)
            setupButton
        }
        .padding(.horizontal, MuesliTheme.spacing24)
        .padding(.vertical, MuesliTheme.spacing20)
        .overlay(alignment: .top) {
            Rectangle()
                .fill(MuesliTheme.listBorder)
                .frame(height: MuesliTheme.hairline)
                .allowsHitTesting(false)
        }
    }

    @ViewBuilder
    private var setupButton: some View {
        if let setupFocus {
            button.focused(setupFocus)
        } else {
            button
        }
    }

    private var button: some View {
        Button(action: onSetUp) {
            HStack(spacing: rem(7)) {
                Text(TimeTurnerPageLogic.setupAction)
                    .font(MuesliTheme.caption().weight(.semibold))
                MuesliIcon(.arrowRight, size: MuesliTheme.glyphSmall)
            }
            .padding(.horizontal, MuesliTheme.spacing12)
            .frame(minHeight: MuesliTheme.controlHeight)
        }
        .buttonStyle(.muesli(.primary))
        .fixedSize()
        .accessibilityHint("Opens the Time Turner setup steps")
    }
}
