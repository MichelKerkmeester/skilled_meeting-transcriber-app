// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Notes Editor Metrics
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// Every board size and rhythm of the always-editable notes block editor, in unzoomed points.
// Callers pass lengths through `rem()` and read the semantic roles from `TranscriberTheme`.
import SwiftUI

struct NotesEditorMetrics {
    // MARK: - Document and toolbar

    static let toolbarHeight: CGFloat = 40
    static let toolbarWidth: CGFloat = 760
    static let narrowToolbarWidth: CGFloat = 624
    static let toolbarCorner: CGFloat = 8
    static let toolbarButtonHeight: CGFloat = 28
    static let toolbarButtonPaddingX: CGFloat = 8
    static let toolbarButtonCorner: CGFloat = 6
    static let toolbarPaddingX: CGFloat = 6
    static let toolbarSeparatorGap: CGFloat = 16
    static let toolbarLeadingGap: CGFloat = 6
    static let toolbarIconSize: CGFloat = 14
    static let toolbarFontSize: CGFloat = 13
    static let proseWidth: CGFloat = 720
    static let narrowContentWidth: CGFloat = 624
    static let documentTopGap: CGFloat = 44
    static let blockRowHeight: CGFloat = 40
    static let blockMenuWidth: CGFloat = 268
    static let turnIntoPanelWidth: CGFloat = 224

    // MARK: - Prose rhythm

    static let bodySize: CGFloat = 16
    static let bodyLineHeight: CGFloat = 25
    static let bodyLineSpacing: CGFloat = 6
    static let headingSize: CGFloat = 15
    static let headingGapBefore: CGFloat = 20
    static let headingGapAfter: CGFloat = 10
    static let blockGap: CGFloat = 12
    static let decisionRowHeight: CGFloat = 42
    static let decisionIndexWidth: CGFloat = 22
    static let decisionIndexSize: CGFloat = 12
    static let decisionTextSize: CGFloat = 14
    static let decisionTimeGap: CGFloat = 12

    // MARK: - Action items and chips

    static let taskRowHeight: CGFloat = 40
    static let taskRowGap: CGFloat = 8
    static let taskTextSize: CGFloat = 14
    static let taskCheckboxSize: CGFloat = 16
    static let taskCheckboxTapSize: CGFloat = 28
    static let taskTextInset: CGFloat = 28
    static let taskOwnerChipWidth: CGFloat = 120
    static let taskDueChipWidth: CGFloat = 90
    static let chipHeight: CGFloat = 22
    static let ownerChipCorner: CGFloat = 12
    static let ownerChipPaddingX: CGFloat = 6
    static let ownerChipPaddingRight: CGFloat = 2
    static let ownerAvatarSize: CGFloat = 18
    static let ownerAvatarFontSize: CGFloat = 8
    static let ownerNameSize: CGFloat = 11
    static let dueChipCorner: CGFloat = 6
    static let dueChipFontSize: CGFloat = 11
    static let dueChipGlyphSize: CGFloat = 10
    static let timestampChipPaddingX: CGFloat = 6
    static let timestampChipCorner: CGFloat = 6
    static let timestampChipFontSize: CGFloat = 12
    static let timestampChipGlyphSize: CGFloat = 10
    static let completionMeterWidth: CGFloat = 52
    static let completionMeterHeight: CGFloat = 4
    static let completionCountSize: CGFloat = 12
    static let actionHeaderHeight: CGFloat = 48
    static let actionHeaderTitleSize: CGFloat = 15
    static let actionRowHeight: CGFloat = 42
    static let groupHeaderHeight: CGFloat = 32
    static let groupHeaderAvatarSize: CGFloat = 22
    static let groupHeaderAvatarFontSize: CGFloat = 8
    static let groupHeaderChevronSize: CGFloat = 10
    static let groupHeaderNameSize: CGFloat = 13
    static let groupHeaderCountSize: CGFloat = 12
    static let groupAddRowHeight: CGFloat = 30
    static let groupAddRowFontSize: CGFloat = 13
    static let groupSpacing: CGFloat = 8

    // MARK: - Handles and drag

    static let handleStripWidth: CGFloat = 46
    static let handleOffset: CGFloat = 49
    static let handleRowOffset: CGFloat = 6
    static let handleControlSize: CGFloat = 28
    static let handlePaddingY: CGFloat = 3
    static let handleCorner: CGFloat = 6
    static let handleIconSize: CGFloat = 14
    static let handleGripDotSize: CGFloat = 3
    static let dragPreviewWidth: CGFloat = 660
    static let dragPreviewPaddingX: CGFloat = 2
    static let dragPreviewPaddingY: CGFloat = 10
    static let dragPreviewCorner: CGFloat = 12
    static let dragPreviewTiltDegrees: Double = 1
    static let dragSourceOpacity: Double = 0.46
    static let dropIndicatorHeight: CGFloat = 2
    static let dropDotSize: CGFloat = 8
    static let assignPillHeight: CGFloat = 26
    static let assignPillCorner: CGFloat = 6
    static let assignPillPaddingX: CGFloat = 8
    static let assignPillFontSize: CGFloat = 12

    // MARK: - Panels

    static let panelCorner: CGFloat = 12
    static let panelPadding: CGFloat = 6
    static let panelSearchHeight: CGFloat = 34
    static let menuRowHeight: CGFloat = 32
    static let menuRowCorner: CGFloat = 6
    static let menuRowPaddingX: CGFloat = 10
    static let menuRowGap: CGFloat = 9
    static let menuKeyCapSize: CGFloat = 11
    static let menuRowIconSize: CGFloat = 14
    static let turnIntoHeaderHeight: CGFloat = 28
    static let turnIntoRowHeight: CGFloat = 32
    static let turnIntoBadgeSize: CGFloat = 11
    static let slashPanelWidth: CGFloat = 486
    static let slashRowHeight: CGFloat = 32
    static let slashGroupLabelHeight: CGFloat = 20
    static let slashGroupLabelSize: CGFloat = 11
    static let slashColumnGap: CGFloat = 12
    static let slashPadding: CGFloat = 6
    static let slashBadgeSize: CGFloat = 11

    // MARK: - Selection bubble and suggestion card

    static let selectionBubbleWidth: CGFloat = 460
    static let selectionBubbleCorner: CGFloat = 12
    static let selectionBubblePaddingX: CGFloat = 6
    static let selectionBubblePaddingY: CGFloat = 4
    static let selectionBubbleRowHeight: CGFloat = 32
    static let selectionBubbleSkillsRowHeight: CGFloat = 36
    static let bubbleButtonHeight: CGFloat = 28
    static let bubbleButtonPaddingX: CGFloat = 8
    static let bubbleButtonCorner: CGFloat = 6
    static let bubbleGap: CGFloat = 4
    static let bubbleAnchorGap: CGFloat = 8
    static let suggestionCardWidth: CGFloat = 696
    static let suggestionCardCorner: CGFloat = 12
    static let suggestionCardInset: CGFloat = 24
    static let suggestionPaddingX: CGFloat = 12
    static let suggestionPaddingY: CGFloat = 10
    static let suggestionHeaderHeight: CGFloat = 24
    static let suggestionActionHeight: CGFloat = 28
    static let suggestionGap: CGFloat = 8
    static let suggestionCardHeight: CGFloat = 104
    static let suggestionBodySize: CGFloat = 16
    static let suggestionTitleSize: CGFloat = 12

    // MARK: - Page actions and action bars

    static let pageActionsRowHeight: CGFloat = 48
    static let pageActionsPaddingX: CGFloat = 4
    static let pageActionsGap: CGFloat = 2
    static let pageActionHeight: CGFloat = 28
    static let pageActionPaddingX: CGFloat = 6
    static let pageActionGap: CGFloat = 4
    static let pageActionCorner: CGFloat = 6
    static let pageActionFontSize: CGFloat = 12
    static let pageActionGlyphSize: CGFloat = 14
    static let actionFooterHeight: CGFloat = 38
    static let savedStatusSize: CGFloat = 11
    static let savedStatusGlyphSize: CGFloat = 10

    // MARK: - Transcript and meetings cards

    static let cardCorner: CGFloat = 12
    static let cardHeaderHeight: CGFloat = 48
    static let transcriptFindRowHeight: CGFloat = 44
    static let transcriptRowHeight: CGFloat = 42
    static let transcriptRowPadding: CGFloat = 10
    static let transcriptRowGap: CGFloat = 6
    static let transcriptRowCorner: CGFloat = 6
    static let transcriptTimestampHeight: CGFloat = 22
    static let transcriptTimestampPaddingX: CGFloat = 6
    static let transcriptAvatarSize: CGFloat = 24
    static let transcriptAvatarFontSize: CGFloat = 9
    static let transcriptSpeakerColumnWidth: CGFloat = 92
    static let transcriptMessageSize: CGFloat = 14
    static let transcriptMessageGap: CGFloat = 12
    static let meetingsSearchRowHeight: CGFloat = 44
    static let meetingsRowHeight: CGFloat = 42
    static let meetingsRowPadding: CGFloat = 10
    static let meetingsRowGap: CGFloat = 14
    static let meetingsRowCorner: CGFloat = 6
    static let meetingsFolderChipHeight: CGFloat = 22
    static let meetingsViewSwitchHeight: CGFloat = 30
    static let meetingsViewSwitchPadding: CGFloat = 2
    static let meetingsViewSwitchCorner: CGFloat = 8
    static let meetingsViewSwitchGap: CGFloat = 2
    static let narrowRailWidth: CGFloat = 68
    static let narrowPageWidth: CGFloat = 672
    static let narrowInset: CGFloat = 24
}
