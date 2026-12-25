#### Notice

One notice model for the four in-window notices and the action-bar toast. Tier 1, a single component. Follows Untitled UI's Alert and Toast primitives, translated into the Raycast surface roles.

**Anatomy.** A style, an optional title, a message, an optional detail line and optional actions. The blocker style draws a raised 472 point card with a leading status glyph, a semibold title, a secondary message and an optional primary action. Every panel takes one layout: a 14 point glyph on the first text line, an inset of 12, the panel corner of 12, a `captionSemibold` title over a `caption` message and one action at the right end of the first line, on its first baseline, before any close button. The close mark stands on the middle of the first line, where the glyph stands, and does not add to the card's height. The words wrap before the button moves. It goes under them only where the words would have less than 200 points. A detail line stands under the message, with or without an action. The banner stands its spinner and Cancel on the first line too, and so do the glyph and button of the blocker and the glyph, button and close mark of the outcome and the spinner and button of the progress banner. Only ink, tint and border differ by style, through `TranscriberStatusTone`: info with the info glyph, success with the check circle, warning and failure with the warning glyph. The progress panel is neutral and draws the small spinner. The `neutral` style takes no tone: its raised fill, `surfaceBorder` edge, primary title and secondary message ask a question without a hue. `symbol` replaces the glyph, and `glyph` swaps a panel's or an outcome card's mark for another one while the style keeps its inks, such as the warning triangle of a read that failed without losing anything. The progress banner draws a small progress indicator, a semibold title, a detail line, an optional trailing action, a hairline divider and `ProgressStatusRow` status rows, all inside the raised card chrome at the panel corner of 12. The bar style draws one line with an optional leading glyph, an inline title in primary ink, an optional secondary action and an optional close button. The outcome style draws the raised result card a page shows over its list after a move or a reorder, at the panel corner of 12: a leading glyph, a semibold title in primary ink, a message, one trailing secondary button and a close button. Its glyph and message take the ink of the style's `TranscriberStatusTone`: failure the warning glyph in `destructiveText`, warning the warning glyph in `warningText` and success the check circle in `successText`. Info, neutral and progress draw the info glyph in `textPrimary` over a secondary message.

**Variants and sizes.** One axis, `style`, with `info`, `success`, `failure`, `warning`, `progress` and `neutral`. `presentation` picks `panel`, `bar`, `banner`, `outcome`, `toast`, `progressBanner`, `blocker` or `compact`. `detail` adds the secondary detail line. `statusRows` adds the `ProgressStatusRow` rows of the progress banner. `actionTitle` and `action` add one action, including a trailing Retry on failure, warning and progress panels, the outlined Remove line repair on a layout error, Back to meetings on the progress banner and the blocker's one primary recovery action, `secondaryActionTitle` and `secondaryAction` add a second way on to a failure or warning panel, and both buttons then stand in a row under the text. `onDismiss` adds the close button and `dismissHelp` names it. `symbol` overrides the leading glyph. `info`, `success`, `failure` and `warning` take the fill and the edge of their `TranscriberStatusTone`, so no hue looks heavier than another. There is one text size per presentation from the type ramp.

**States.** Rest only. An enabled or disabled action follows the shared secondary button style. A progress notice is moving by nature and is announced as a status. A blocker or failure card keeps its recovery action visible until the person leaves the surface. The whole family draws its action at one size, 28 high with 12 medium: the panel, bar, banner, outcome, blocker and progress banner alike. The toast's action is a text link. The compact notice takes its tint and edge from the shared tones, and the progress banner draws the shared 6 point progress bar. On a zoom exempt surface the whole panel, its action and its Dismiss keep actual size. `titleTakesInk` gives the title the tone ink and the message `textPrimary`, for an error that names a fault and then the way out.

**Keyboard and accessibility.** No widget pattern. The message is read as text, the action is a native button, and the close button carries the dismiss label. A progress notice labels its spinner with its own title. A notice never carries meaning in its hue alone, the message says the state in words.

**Usage.**

- Use `TranscriberNotice` for an inline update, error, success or progress notice, for an action-bar toast or invitation, for the meeting page processing banner and for a blocker card that states why a surface cannot act beside its one remedy.
- Use `TranscriberCallNotice` for floating call notices, the call-end countdown, Undo and the advisory signal-lost notice.
- Use `TranscriberBadge` for a small static state label and `TranscriberCallout` for a guided-form callout with rich content.
- Use the `outcome` presentation with Undo after a finished move and Try again after a failed one.
- Use the `compact` presentation in a column too narrow for the panel, such as under the sidebar's recording row. It wraps the glyph and the whole message in the style's tint and edge, with no title, action or close button.
- Do not build a new notice view per screen.

Swift: `TranscriberNotice(style:title:message:...)` in `design-system/molecules/notice.swift`.

---

## Gallery

![Notice gallery](../../../assets/screenshots/components/dark/notice.png)

## Source

- [`notice.swift`](../../../native/sources/native-app/design-system/molecules/notice.swift)
