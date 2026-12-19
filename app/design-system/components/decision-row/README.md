#### Decision row

A numbered decision in the meeting notes reading surface, with the decision text and an optional source-time link. Tier 1, a single molecule built from the time link atom. Follows Untitled UI's list item patterns and the React Aria list keyboard rules.

**Anatomy.** A tertiary ordinal index in a fixed 22 point column, the decision text in primary ink and an optional trailing `MuesliTimeLink` in the seek state. A one point list hairline closes the row. The row keeps a 42 point minimum height and aligns on the center line.

**Variants and sizes.** One size. The index is passed formatted as `01`, `02` and so on. `time` is optional, so a decision stored without a source time keeps its text and drops the pill. `highlightTerms` draws shared search highlight runs in the decision text.

**States.** Rest, hover over the time link, focused on the time link and cited through its block. The row itself is static. The time link carries its own rest, hover, focused and active states, and activation seeks the source turn.

**Keyboard and accessibility.** The text is plain selectable text. The time link is the only focus stop and announces `Seek from 03:45` with its button trait. The ordinal is read as part of the row order by VoiceOver.

**Usage.**

- Use `MuesliDecisionRow` for every item under the Decisions heading of the meeting notes reading surface.
- Pass `onSeek` so activation switches to the Transcript tab and seeks the turn.
- Do not number decisions with a private row or a plain list item.

Swift: `MuesliDecisionRow` in `design-system/molecules/muesli-decision-row.swift`.

---

## Gallery

![Decision row gallery](../../../assets/screenshots/components/dark/decision-row.png)

## Source

- [`muesli-decision-row.swift`](../../../muesli-native/sources/muesli-native-app/design-system/molecules/muesli-decision-row.swift)
