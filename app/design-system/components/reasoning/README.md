#### Reasoning

A disclosure that displays only provider-visible reasoning summaries supplied by the host. Tier 1, a single organism, because it embeds the Markdown response organism. It never synthesizes reasoning, requests hidden chain of thought or runs a timer.

**Anatomy.** A `trigger` slot with a 16 point brain glyph, a state label and an optional monospaced `duration`, and a `summary` slot that renders the host's summary as Markdown in muted 12 point ink with links stripped, selectable and wrapping.

**Variants and sizes.** One axis, `state`, with three values: `waiting`, `streaming` and `completed`. The label reads Thinking… while waiting or streaming and Reasoning when completed. `elapsedSeconds` is optional and host-supplied, drawn as a duration such as 01:34, mm:ss under an hour and h:mm:ss above it, capped at one year against erroneous values.

**States.** Collapsed and expanded across the three state values. Waiting and streaming draw the label through `TranscriberShimmer`, completed draws it plain, and manual expansion survives text and state updates with a stable view identity.

**Keyboard and accessibility.** The trigger combines its label and duration into one element, and the duration announces Elapsed 01:34. The summary is selectable text and its links are stripped, because reasoning is explanatory content and not a source of executable links.

**Usage.**

- Use `TranscriberReasoning` for a provider-visible reasoning summary in a chat answer.
- Never synthesize a summary, request hidden chain of thought or start a timer of your own.

Swift: `TranscriberReasoning(summary:state:elapsedSeconds:initiallyExpanded:)` in `design-system/organisms/reasoning.swift`.

---

## Gallery

![Reasoning gallery](../../../assets/screenshots/components/dark/reasoning.png)

## Source

- [`reasoning.swift`](../../../native/sources/native-app/design-system/organisms/reasoning.swift)
