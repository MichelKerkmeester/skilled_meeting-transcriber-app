#### Activity row

A row that displays an explicit execution state supplied by the host. Tier 1, a single molecule.

**Anatomy.** An `indicator` slot holding the shared 16 point state dot, a `title` slot in 12 point medium, and an optional `detail` slot in muted 12 point ink that wraps.

**Variants and sizes.** One axis, `state`, with four values: `pending`, `running`, `completed` and `failed`. One size.

**States.** The four state values draw through the shared `TranscriberExecutionIndicator`: a muted circle for pending, an accent clock for running, a muted check circle for completed and a red x circle for failed.

**Keyboard and accessibility.** One combined accessibility element reads the title and detail with the state as its value, such as Running. The indicator is hidden.

**Usage.**

- Use `TranscriberActivityRow` for one explicit activity state in a list.
- Never infer the state from output text. The execution layer supplies it.

Swift: `TranscriberActivityRow(title:detail:state:)` in `design-system/molecules/activity-row.swift`.

---

## Gallery

![Activity row gallery](../../../assets/screenshots/components/dark/activity-row.png)

## Source

- [`activity-row.swift`](../../../native/sources/native-app/design-system/molecules/activity-row.swift)
