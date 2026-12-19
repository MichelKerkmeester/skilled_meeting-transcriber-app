#### Setup steps

The left Setup rail of the onboarding window: the coral diamond waveform mark and Transcriber wordmark, the Setup header with the active step count, the ordered step rows and the persistent On this Mac privacy block. Tier 2, a behaviour model and a Root with named slots. Follows Untitled UI React's vertical progress steps for the rail anatomy and Raycast's sidebar rhythm for the brand and footer.

**Anatomy.** Slots in drawing order: `brand mark` is the 28 point coral diamond with the dark waveform bars, `brand title` is the 15 point semibold Transcriber wordmark, `section label` is Setup in 12 point semibold `textSecondary`, `count label` is the active position such as `1 of 7` or `4–5 of 7` in 12 point medium `listAsh`, `step row` is one 40 point row with 2 point vertical margin and 8 point side margin, `step indicator` is the 20 point numbered or checked circle, `step label` is the 13 point step name, and `privacy block` is the pinned lock glyph, On this Mac title and one-line promise. A 1 point `listHairline` separates the 195 point rail from the content column.

**Variants and sizes.** One size with no axis. The rail is 195 points wide plus the 1 point hairline, 196 points in total. Rows have one current plate, completed rows carry a light accent check disk with no plate, upcoming rows carry a `listBorder` ring, and the shared Permissions and Meetings view draws both rows as current while the count reads `4–5 of 7`. Active steps come from the chosen use case, so a meetings-only flow shows five rows with a matching count.

**States.** Completed, current and upcoming. Completed rows use an `accent` disk with `onAccent` check and `textSecondary` medium label. The current row uses the `surfaceSelected` plate, an `accent` numbered disk with `onAccent` ink and a `textPrimary` semibold label. Upcoming rows use a clear plate, a `listBorder` ring, `listAsh` number and medium label. The privacy block never changes.

**Keyboard and accessibility.** No widget pattern, static navigation text. Each row is one combined element read in order with its state in words: Completed, Current or Upcoming. The brand mark, indicators, hairline and lock glyph are hidden from VoiceOver. The header reads Step followed by the count, and the privacy block reads as one statement.

**Usage.**

- Use it as the left rail of the onboarding window only.
- Use `MuesliListRow` for selectable rows inside content cards.
- Use `MuesliPaneHeader` with the setup style for the heading above the content column.

Swift: `MuesliSetupSteps(model:)` with `MuesliSetupStepsModel` and `MuesliSetupStepsLogic` in `design-system/molecules/muesli-setup-steps.swift`.

---

## Gallery

![Setup steps gallery](../../../assets/screenshots/components/dark/setup-steps.png)

## Source

- [`muesli-setup-steps.swift`](../../../muesli-native/sources/muesli-native-app/design-system/molecules/muesli-setup-steps.swift)
