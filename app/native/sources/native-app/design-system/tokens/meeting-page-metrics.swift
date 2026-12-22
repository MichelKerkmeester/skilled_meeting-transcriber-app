// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Meeting Page Metrics
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The shared sizes of the meeting page and the components it places. Values are unzoomed points
// and callers pass them through `rem()` so every length follows the window zoom.
import SwiftUI

struct MeetingPageMetrics {
    // MARK: - Page frame

    static let headerHeight: CGFloat = 104
    static let readingMaxWidth: CGFloat = 720
    static let contentColumnWidth: CGFloat = 760
    static let narrowContentColumnWidth: CGFloat = 624
    static let contextRailWidth: CGFloat = 344
    static let recordingBarHeight: CGFloat = 68
    static let processingBannerMaxWidth: CGFloat = 960
    static let processingNotesMaxWidth: CGFloat = 760
    static let narrowBreakpoint: CGFloat = 760
    static let transcriptSpeakerColumnWidth: CGFloat = 118
    static let playerCardHeight: CGFloat = 58
    static let pathBarHeight: CGFloat = 40
    static let actionBarHeight: CGFloat = 37

    // MARK: - Header

    static let headerHorizontalPadding: CGFloat = 32
    static let narrowHeaderPadding: CGFloat = 24
    static let headerVerticalPadding: CGFloat = 20
    static let titleSize: CGFloat = 24
    static let titleTracking: CGFloat = -0.6
    static let metadataSize: CGFloat = 12
    static let metadataIconSize: CGFloat = 12
    static let metadataGap: CGFloat = 8
    static let metadataItemGap: CGFloat = 6
    static let headerControlGap: CGFloat = 12
    static let headerAvatarSize: CGFloat = 24
    static let headerAvatarFontSize: CGFloat = 9
    static let headerCountSize: CGFloat = 12
    static let folderChipHeight: CGFloat = 24
    static let folderChipPaddingX: CGFloat = 8
    static let folderChipFontSize: CGFloat = 12
    static let personCardWidth: CGFloat = 306
    static let personCardCorner: CGFloat = 12
    static let personCardPadding: CGFloat = 12
    static let personCardAvatarSize: CGFloat = 36
    static let personCardAvatarFontSize: CGFloat = 12
    static let personCardNameSize: CGFloat = 15

    // MARK: - Player card

    static let playerCardCorner: CGFloat = 8
    static let playerCardPadding: CGFloat = 12
    static let playerCardTopMargin: CGFloat = 20
    static let playerCardBottomMargin: CGFloat = 16
    static let playerTimeSize: CGFloat = 12

    // MARK: - Tabs

    static let tabRowHeight: CGFloat = 36
    static let tabRowGap: CGFloat = 20
    static let tabActionSize: CGFloat = 13

    // MARK: - Notes reading surface

    static let notesContentPadding: CGFloat = 28
    static let notesNarrowPadding: CGFloat = 24
    static let notesColumnInset: CGFloat = 20
    static let notesTopInset: CGFloat = 24
    static let editorFontSize: CGFloat = 13
    static let readingHeading1Size: CGFloat = 18
    static let sectionHeadingSize: CGFloat = 15
    static let readingHeading3Size: CGFloat = 14
    static let readingHeading4Size: CGFloat = 13
    static let readingHeading5Size: CGFloat = 12
    static let readingHeading6Size: CGFloat = 11
    static let bodySize: CGFloat = 16
    static let bodyLineSpacing: CGFloat = 6
    static let bodyLineHeight: CGFloat = 25
    static let readingHeadingTopGap: CGFloat = 24
    static let readingHeadingBottomGap: CGFloat = 10
    static let readingHeadingListGap: CGFloat = 8
    static let readingMinorHeadingTopGap: CGFloat = 18
    static let readingMinorHeadingBottomGap: CGFloat = 6
    static let readingListTopGap: CGFloat = 8
    static let readingBodyTopGap: CGFloat = 10
    static let readingBoxGap: CGFloat = 10
    static let readingParagraphSpacing: CGFloat = 8
    static let readingBlankLineParagraphSpacing: CGFloat = 12
    static let readingBlankLineFontSize: CGFloat = 1
    static let sectionSpacing: CGFloat = 20
    static let sectionHeaderGap: CGFloat = 10
    static let decisionRowMinHeight: CGFloat = 42
    static let decisionIndexSize: CGFloat = 12
    static let decisionTextSize: CGFloat = 14
    static let decisionIndexWidth: CGFloat = 22
    static let actionItemRowMinHeight: CGFloat = 42
    static let actionTextSize: CGFloat = 14
    static let actionOwnerColumnWidth: CGFloat = 110
    static let actionDueColumnWidth: CGFloat = 68
    static let ownerChipHeight: CGFloat = 22
    static let ownerChipPaddingX: CGFloat = 8
    static let ownerAvatarSize: CGFloat = 18
    static let ownerAvatarFontSize: CGFloat = 8
    static let ownerNameSize: CGFloat = 11
    static let dueSize: CGFloat = 12
    static let completionCountSize: CGFloat = 12
    static let completionMeterWidth: CGFloat = 52
    static let completionMeterHeight: CGFloat = 4
    static let completionMeterGap: CGFloat = 8
    static let checkboxSize: CGFloat = 16
    static let checkboxTapSize: CGFloat = 28
    static let timeLinkFontSize: CGFloat = 12
    static let timeLinkGlyphSize: CGFloat = 10
    static let timeLinkPaddingX: CGFloat = 6
    static let timeLinkPaddingY: CGFloat = 3
    static let timeLinkPlainFontSize: CGFloat = 11

    // MARK: - Context rail

    static let railPaddingHorizontal: CGFloat = 16
    static let railPaddingVertical: CGFloat = 12
    static let railSectionSpacing: CGFloat = 16
    static let railHeadingSize: CGFloat = 15
    static let railLabelSize: CGFloat = 12
    static let railHeadingGap: CGFloat = 8
    static let railPersonRowHeight: CGFloat = 44
    static let railPersonAvatarSize: CGFloat = 24
    static let railPersonAvatarFontSize: CGFloat = 9
    static let railPersonNameSize: CGFloat = 14
    static let railTalkMeterWidth: CGFloat = 68
    static let railTalkMeterHeight: CGFloat = 4
    static let railTalkTimeSize: CGFloat = 12
    static let railChapterRowHeight: CGFloat = 36
    static let railChapterPaddingY: CGFloat = 10
    static let railChapterPaddingX: CGFloat = 10
    static let railChapterGlyphSize: CGFloat = 12
    static let railChapterNameSize: CGFloat = 14
    static let railRelatedRowHeight: CGFloat = 44
    static let railRelatedMetaSize: CGFloat = 11

    // MARK: - Transcript

    static let transcriptFindBarHeight: CGFloat = 62
    static let transcriptSearchFieldWidth: CGFloat = 260
    static let transcriptSearchFieldHeight: CGFloat = 28
    static let transcriptFindButtonSize: CGFloat = 28
    static let transcriptFindGap: CGFloat = 16
    static let transcriptFindCounterSize: CGFloat = 12
    static let transcriptRowPadding: CGFloat = 12
    static let transcriptRowTopPadding: CGFloat = 12
    static let transcriptTimeGutterWidth: CGFloat = 86
    static let transcriptSpeakerAvatarSize: CGFloat = 24
    static let transcriptSpeakerAvatarFontSize: CGFloat = 9
    static let transcriptSpeakerNameSize: CGFloat = 12
    static let transcriptMessageSize: CGFloat = 14
    static let transcriptMessageLineSpacing: CGFloat = 6
    static let transcriptMessageLineHeight: CGFloat = 22
    static let transcriptTimeSize: CGFloat = 11
    static let transcriptTimePillHeight: CGFloat = 24

    // MARK: - Recording

    static let recordingBarHorizontalPadding: CGFloat = 24
    static let recordingBarGap: CGFloat = 12
    static let recordingDotSize: CGFloat = 7
    static let recordingLabelSize: CGFloat = 14
    static let recordingTimerSize: CGFloat = 14
    static let recordingDividerHeight: CGFloat = 16
    static let recordingModeSize: CGFloat = 13
    static let recordingButtonHeight: CGFloat = 28
    static let pauseButtonPaddingX: CGFloat = 12
    static let stopButtonPaddingX: CGFloat = 14
    static let recordingButtonCorner: CGFloat = 8
    static let recordingWaveformHeight: CGFloat = 26
    static let recordingWaveformWidth: CGFloat = 84
    static let recordingWaveformBarWidth: CGFloat = 2
    static let recordingWaveformBarGap: CGFloat = 2
    static let paneHeaderHeight: CGFloat = 52
    static let liveAvatarSize: CGFloat = 24
    static let liveAvatarFontSize: CGFloat = 9
    static let liveNameSize: CGFloat = 13
    static let liveTimeSize: CGFloat = 12
    static let liveMessageSize: CGFloat = 14
    static let liveMessageLineSpacing: CGFloat = 6
    static let liveMessageIndent: CGFloat = 32
    static let liveRowGap: CGFloat = 6
    static let liveDotSize: CGFloat = 4

    // MARK: - Processing

    static let processingBannerCorner: CGFloat = 16
    static let processingBannerPaddingX: CGFloat = 24
    static let processingBannerPaddingY: CGFloat = 16
    static let processingBannerTopMargin: CGFloat = 16
    static let processingNotesTopMargin: CGFloat = 28
    static let processingTitleSize: CGFloat = 15
    static let processingDetailSize: CGFloat = 12
    static let processingStatusRowHeight: CGFloat = 32
    static let processingLabelColumnWidth: CGFloat = 140
    static let processingProgressTrackHeight: CGFloat = 4
    static let processingStatusSize: CGFloat = 13
    static let processingStatusLabelSize: CGFloat = 12
    static let processingSpinnerSize: CGFloat = 20
    static let processingActionHeight: CGFloat = 28

    // MARK: - Layout chooser and pane headers

    static let layoutSegmentWidth: CGFloat = 30
    static let layoutSegmentHeight: CGFloat = 20
    static let layoutSegmentCorner: CGFloat = 6
    static let layoutContainerCorner: CGFloat = 8
    static let layoutContainerPadding: CGFloat = 1
    static let paneHeaderHorizontalPadding: CGFloat = 24
    static let paneHeaderGap: CGFloat = 8
    static let liveIndicatorSize: CGFloat = 12
    static let liveDotIndicatorSize: CGFloat = 7
    static let liveDividerHeight: CGFloat = 16

    // MARK: - Motion

    static let followScrollPlaceholder: CGFloat = 0
}
