#### Stats line

The shared Stats line family of the meetings area: the quiet figures line and the Privacy switch with its explanation and persistent note. Tier 1. Follows the app's existing Notice and Switch references, keeping the gray line under the search row. It lands `TranscriberStatsLine`, `TranscriberPrivacyControl`, `TranscriberPrivacyNote` and the pure `TranscriberPrivacyLogic` wording in `design-system/molecules/stats-line.swift`.

**Anatomy.** `TranscriberStatsLine` draws the figures as one row of quiet buttons, each a value in `textPrimary` at medium weight followed by its label in `textTertiary`. `TranscriberPrivacyControl` draws the `Privacy` label with its eye-slash glyph beside the Privacy switch. `TranscriberPrivacyNote` draws the persistent explanation under the figures line while Privacy is on. `TranscriberPrivacyLogic` holds the explanation sentence and the change announcement VoiceOver hears.

**Variants and sizes.** No variant axis. The line uses the 12 point caption face with tabular digits and the compact switch size. The explanation overlay is 300 points wide, anchored to the leading edge of the Privacy label.

**States.** The figures links rest, hover and press through the shared quiet button style. The Privacy switch has off and on states, the switch fill follows the shared switch style, and the explanation appears on hover and focus before toggling, even while Privacy is off. While Privacy is on the persistent note stays under the line. Motion is none.

**Keyboard and accessibility.** Each figure is a button with its value and label as its accessibility label and its Insights section as its hint. The Privacy switch keeps its native toggle role, reads `Privacy mode`, and announces the change through `AccessibilityNotification.Announcement` when toggled. The explanation overlay is hidden from assistive technology because the switch carries the same sentence as its help and the persistent note reads in order.

**Usage.**

- Use `TranscriberStatsLine` for the figures line on Meetings and the activity feed, passing the same `ActivityStatsLogic.stats` values so both surfaces count alike.
- Use `TranscriberPrivacyControl` with `TranscriberPrivacyNote` on the figures line, never a private copy of the switch or the explanation.
- Keep `TranscriberPrivacyLogic.explanation` as the one warning that names Cotypist before toggling.
- Never hide the Privacy explanation behind a native tooltip.

Swift: `TranscriberStatsLine`, `TranscriberPrivacyControl`, `TranscriberPrivacyNote` and `TranscriberPrivacyLogic` in `design-system/molecules/stats-line.swift`.

---

## Gallery

![Stats line gallery](../../../assets/screenshots/components/dark/stats-line.png)

## Source

- [`stats-line.swift`](../../../native/sources/native-app/design-system/molecules/stats-line.swift)
