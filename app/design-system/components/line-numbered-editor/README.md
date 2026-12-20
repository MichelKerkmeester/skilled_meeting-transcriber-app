#### Line-numbered editor

The one line-numbered text editor of the app: a trailing-aligned gutter of line numbers beside a native monospaced text editor, with an optional error line band so an invalid line is named and jumped to without losing the draft. Tier 1, a single component. Follows the Untitled UI code input and React Aria TextField patterns on the app's own tokens.

**Anatomy.** Slots in drawing order: the `gutter` of right-aligned line numbers in `textTertiary`, the native `text` editor in the monospaced face on `textPrimary`, and the optional `error marker` band in `destructiveText` at `destructiveTintRest` behind the marked line with its gutter number in `destructiveText`. The editor sits in a `backgroundBase` well with `surfaceBorder`, switching to a `destructiveText` edge while an error remains.

**Variants and sizes.** No variant axis. `highlightedLine` marks one one-based line, `minHeight` sizes the well to the content or a floor, and `placeholder` shows the empty layout hint while the field is empty. One text size in the monospaced face on the 12 point type step.

**States.** Rest, focused, typing and invalid. Focus is the shared accent ring outside the well, typing keeps native selection, undo, dictation and input methods, and invalid marks the one offending line and edge. Disabled is not a state of this component.

**Keyboard and accessibility.** The native text editor keeps the text-area WAI-ARIA pattern: typing edits, arrows move the caret, Tab moves onward, and Escape stays with the owner. The gutter is hidden from VoiceOver, which reads the editor's accessibility label, the text and the invalid state from the notice that names the line and token. `MuesliLineNumberedEditorLogic` maps character offsets to one-based line numbers and line text.

**Usage.**

- Use `MuesliLineNumberedEditor` for the Templates Output layout editor and any multi-line source that needs line references.
- Use `MuesliTextAreaChrome` for a plain multi-line field without line numbers.
- Use `MuesliNotice` above it for the error message and its repair action.

Swift: `MuesliLineNumberedEditor(text:highlightedLine:minHeight:placeholder:accessibilityLabel:focusRequest:)` and `MuesliLineNumberedEditorLogic` in `design-system/molecules/muesli-line-numbered-editor.swift`.

---

## Gallery

![Line-numbered editor gallery](../../../assets/screenshots/components/dark/line-numbered-editor.png)

## Source

- [`muesli-line-numbered-editor.swift`](../../../muesli-native/sources/muesli-native-app/design-system/molecules/muesli-line-numbered-editor.swift)
