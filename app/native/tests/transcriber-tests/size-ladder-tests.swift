// ───────────────────────────────────────────────────────────────
// MODULE: Size Ladder Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import Testing
@testable import TranscriberApp

/// The ladder is closed: a new step is a decision, so the steps are listed here and a change to
/// one of them has to change this list too. The fluid lengths are pure, so each limit and the one
/// scaling by the zoom are checked without a window.
@MainActor
@Suite("Size ladder")
struct SizeLadderTests {
    @Test("control, row, face and glyph steps are the listed ones")
    func steps() {
        #expect(TranscriberControlSize.allCases.map(\.height) == [22, 28, 36])
        #expect(TranscriberRowHeight.allCases.map(\.height) == [28, 32, 36, 44])
        #expect(TranscriberAvatarSize.allCases.map(\.side) == [18, 22, 24, 36])
        #expect(TranscriberAvatarSize.allCases.map(\.initialsSize) == [8, 9, 9, 12])
        let fixed = TranscriberMetrics.fixed
        #expect([fixed.glyphMicro, fixed.glyphSmall, fixed.glyphMedium, fixed.glyphLarge, fixed.glyphDisplay]
            == [10, 14, 16, 20, 32])
    }

    @Test("the shared lists and controls stand on the ladder")
    func componentsUseTheLadder() {
        #expect(TranscriberListMetrics.rowHeight == TranscriberRowHeight.list.height)
        #expect(TranscriberListMetrics.avatarRowHeight == TranscriberRowHeight.twoLine.height)
        #expect(TranscriberListMetrics.actionPanelRowHeight == TranscriberRowHeight.menu.height)
        #expect(TranscriberListMetrics.actionPanelAvatarSize == TranscriberAvatarSize.row.side)
        #expect(TranscriberBrowserMetrics.avatar == TranscriberAvatarSize.face.side)
        #expect(MeetingPageMetrics.folderChipHeight == TranscriberControlSize.regular.height)
    }

    @Test("clamp holds the minimum below, follows the share between and holds the maximum above")
    func clampLimits() {
        #expect(TranscriberFluidLength.clamp(16, 10, 24) == 16)
        #expect(TranscriberFluidLength.clamp(16, 20, 24) == 20)
        #expect(TranscriberFluidLength.clamp(16, 40, 24) == 24)
        #expect(TranscriberFluidLength.clamp(30, 40, 24) == 30)
        let gutter = TranscriberFluidLength.pageGutter
        #expect(gutter.points(width: 300, factor: 1) == 16)
        #expect(gutter.points(width: 500, factor: 1) == 20)
        #expect(gutter.points(width: 2_000, factor: 1) == 24)
    }

    @Test("the width is compared unzoomed and the result is scaled once")
    func zoomAppliedOnce() {
        let gutter = TranscriberFluidLength.pageGutter
        // 750 points at 150 percent are a page of 500, so the gutter of 500 scaled once.
        #expect(gutter.points(width: 750, factor: 1.5) == 30)
        #expect(gutter.points(width: 300, factor: 1.5) == 24)
        #expect(gutter.points(width: 3_000, factor: 2) == 48)
        #expect(gutter.points(width: 517, factor: 1) == 21)
    }

    @Test("a width that is not measured yet takes the size of the wide page")
    func unmeasuredWidth() {
        #expect(TranscriberFluidLength.pageGutter.points(width: 0, factor: 1.5) == 36)
        #expect(TranscriberFluidLength.columns(width: 0, column: 240, gap: 12, limit: 3, factor: 1) == 3)
    }

    @Test("columns fit by the unzoomed width, between one and the limit")
    func columnCounts() {
        func count(_ width: CGFloat, factor: CGFloat = 1) -> Int {
            TranscriberFluidLength.columns(width: width, column: 240, gap: 12, limit: 3, factor: factor)
        }
        #expect(count(620) == 2)
        #expect(count(930, factor: 1.5) == 2)
        #expect(count(744) == 3)
        #expect(count(743) == 2)
        #expect(count(200) == 1)
        #expect(count(3_000) == 3)
    }
}
