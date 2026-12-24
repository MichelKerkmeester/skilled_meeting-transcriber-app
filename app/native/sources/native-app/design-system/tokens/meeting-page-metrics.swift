// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Meeting Page Metrics
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The shared sizes of the meeting page and the components it places. Values are unzoomed points
// and callers pass them through `rem()` so every length follows the window zoom.
import SwiftUI

struct MeetingPageMetrics {
    // MARK: - Page frame

    static let headerHeight: CGFloat = 80
    static let readingMaxWidth: CGFloat = 720
    static let contentColumnWidth: CGFloat = 760
    /// The widest the right column gets. A smaller page gives it the width of a smaller side panel.
    static let contextRailWidth: CGFloat = 344
    static let recordingBarHeight: CGFloat = 44
    static let recordingBarShortHeight: CGFloat = 36
    static let shortPageHeight: CGFloat = 600
    static let processingBannerMaxWidth: CGFloat = 960
    static let narrowBreakpoint: CGFloat = 760
    static let transcriptSpeakerColumnWidth: CGFloat = 118
    static let playerCardHeight: CGFloat = 58
    static let playerCardShortHeight: CGFloat = 48
    static let pathBarHeight: CGFloat = 40
    static let actionBarHeight: CGFloat = 37

    // MARK: - Header

    static let headerTopPadding: CGFloat = 8
    static let headerBottomPadding: CGFloat = 16
    static let headerTightBottomPadding: CGFloat = 4
    static let titleVerticalPadding: CGFloat = 2
    static let linksLineHeight: CGFloat = 24
    /// The room a linked title asks for before the count of the thread steps aside.
    static let linkTitleWidth: CGFloat = 80
    static let titleSize: CGFloat = 24
    static let titleTracking: CGFloat = -0.6
    static let metadataSize: CGFloat = 12
    static let metadataIconSize: CGFloat = 12
    static let metadataGap: CGFloat = 8
    static let metadataItemGap: CGFloat = 6
    /// The thin rule between two items of the date line.
    static let metadataRuleHeight: CGFloat = 16
    static let headerControlGap: CGFloat = 12
    static let headerAvatarSize: CGFloat = 24
    static let headerAvatarFontSize: CGFloat = 9
    static let headerCountSize: CGFloat = 12
    static let folderChipHeight = TranscriberControlSize.regular.height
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
    static let playerCardShortTopMargin: CGFloat = 12
    static let playerCardShortBottomMargin: CGFloat = 8
    static let playerCardTightHeight: CGFloat = 40
    static let playerCardTightTopMargin: CGFloat = 8
    static let playerCardTightBottomMargin: CGFloat = 4
    static let playerWaveHeight: CGFloat = 44
    static let playerTightWaveHeight: CGFloat = 36
    static let recordingPartWidth: CGFloat = 260
    static let playerTimeSize: CGFloat = 12
    static let videoRowHeight: CGFloat = 44
    static let videoHeight: CGFloat = 260
    static let videoPartWidth: CGFloat = 200

    /// A title that overflows by less than this stays still under the pointer.
    static let marqueeThreshold: CGFloat = 24
    /// Past the end of the title, before the scroll starts again.
    static let marqueeRunOut: CGFloat = 28

    // MARK: - Document floor

    /// The least a finished page's document gets before the page scrolls as a whole: the find bar
    /// of the transcript or the first heading of the notes, and three lines under it.
    static let documentFloorHeight: CGFloat = 180

    // MARK: - Tabs

    static let tabRowHeight: CGFloat = 36
    static let tabRowGap: CGFloat = 20
    static let tabActionSize: CGFloat = 13

    // MARK: - Notes reading surface

    static let notesContentPadding: CGFloat = 28
    static let notesNarrowPadding: CGFloat = 24
    static let notesColumnInset: CGFloat = 20
    static let notesTopInset: CGFloat = 24
    /// From the tabs or the recording bar to the first line of notes on a short page.
    static let notesShortTopGap: CGFloat = 12
    static let notesTightTopGap: CGFloat = 4
    /// Around the chapters or switch row over the notes, which the first heading pays for.
    static let notesHeaderRowGap: CGFloat = 4
    /// The folded manual notes of a Granola import.
    static let importedNotesHeight: CGFloat = 200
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
    static let decisionRowMinHeight: CGFloat = 40
    static let decisionIndexSize: CGFloat = 12
    static let decisionTextSize: CGFloat = 14
    static let decisionIndexWidth: CGFloat = 22
    static let actionItemRowMinHeight: CGFloat = 40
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
    static let railHeadingHeight: CGFloat = 24
    /// How far the plate of a row hangs outside the column, so its glyph stands under the headings.
    static let railPlateOutset: CGFloat = 8
    /// The box of a chapter glyph, as wide as the one of a list row, so both titles start on one x.
    static let railGlyphBox: CGFloat = 15
    static let railPersonRowHeight: CGFloat = 44
    static let railPersonAvatarSize: CGFloat = 24
    static let railPersonAvatarFontSize: CGFloat = 9
    static let railPersonNameSize: CGFloat = 14
    static let railTalkMeterWidth: CGFloat = 68
    static let railTalkMeterHeight: CGFloat = 4
    static let railTalkTimeSize: CGFloat = 12
    static let railChapterRowHeight: CGFloat = 36
    static let railChapterPaddingY: CGFloat = 10
    static let railChapterGlyphSize: CGFloat = 12
    static let railChapterNameSize: CGFloat = 14
    static let railRelatedRowHeight: CGFloat = 44
    static let railRelatedMetaSize: CGFloat = 11
    /// How many meetings with a shared person the page reads at once.
    static let relatedReadLimit = 60

    // MARK: - Transcript

    static let transcriptFindBarHeight: CGFloat = 62
    /// Room for one row of names above the transcript on the shortest page.
    static let namesMinimumHeight: CGFloat = 96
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

    static let recordingBarGap: CGFloat = 12
    static let recordingDotSize: CGFloat = 7
    static let recordingLabelSize: CGFloat = 14
    static let recordingTimerSize: CGFloat = 14
    static let recordingDividerHeight: CGFloat = 16
    static let recordingModeSize: CGFloat = 13
    /// The step of every control of the bar. Their hit areas stay as high as a regular control.
    static let recordingControlSize: TranscriberControlSize = .compact
    /// Between and around the two lines of a narrow window's bar.
    static let recordingLineGap: CGFloat = 6
    /// From here a refused mode is written out in the bar, and below it on a line of its own.
    static let recordingBarRoomyWidth: CGFloat = 1_040
    static let recordingButtonCorner: CGFloat = 8
    static let recordingWaveformHeight: CGFloat = 22
    static let recordingWaveformWidth: CGFloat = 84
    static let recordingWaveformBarWidth: CGFloat = 2
    static let recordingWaveformBarGap: CGFloat = 2
    static let paneHeaderHeight: CGFloat = 52
    /// The header of a pane on a narrow page.
    static let paneHeaderNarrowHeight: CGFloat = 40
    static let liveAvatarSize: CGFloat = 24
    /// The narrowest live pane whose header has room for the word Copy.
    static let liveCopyWordsWidth: CGFloat = 460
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

    // MARK: - Motion

    static let followScrollPlaceholder: CGFloat = 0
}
