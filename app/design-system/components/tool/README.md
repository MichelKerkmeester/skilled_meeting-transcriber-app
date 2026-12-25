#### Tool

A native disclosure card for a real tool invocation. Tier 1, a single molecule. The host owns execution, redaction and truncation of potentially sensitive or large input and output.

**Anatomy.** A `trigger` slot with a 14 point wrench glyph, the title in 12 point medium and a `state` slot pairing the shared state dot with its 11 point label. The expanded card, on the theme surface with an 8 point corner radius and a hairline border, holds `input` and `output` slots drawn as monospaced selectable 12 point sections in `textPrimary` and an `error` slot drawn the same way in `destructiveText`.

**Variants and sizes.** One axis, `state`, with five values: `pending`, `running`, `completed`, `failed` and `cancelled`, labelled Pending, Running, Completed, Failed and Cancelled. Empty sections draw nothing.

**States.** Collapsed and expanded across the five state values. The running dot takes the accent ink and the failed dot red.

**Keyboard and accessibility.** The trigger combines title and state into one element. Each section is selectable text. Keep the view identity stable so manual expansion survives updates.

**Usage.**

- Use `TranscriberTool` for a real tool invocation in a chat answer.
- Redact and truncate input and output before passing them, and take the state from the execution layer, never inferred from text.

Swift: `TranscriberTool(title:state:input:output:error:initiallyExpanded:)` in `design-system/molecules/tool.swift`.

---

## Gallery

![Tool gallery](../../../assets/screenshots/components/dark/tool.png)

## Source

- [`tool.swift`](../../../native/sources/native-app/design-system/molecules/tool.swift)
