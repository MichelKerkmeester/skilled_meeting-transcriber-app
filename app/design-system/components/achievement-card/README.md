#### Achievement card

The card that celebrates a newly reached tier and shows one achievement in detail. Tier 1, a single component. Follows [Untitled UI's Modals](https://www.untitledui.com/react/components/modals) for the featured icon, centred title and two-button footer.

**Anatomy.** Slots in drawing order: the large badge, the eyebrow, the title, the line with the unlock date and next goal, such as Next: 200 meetings, the progress bar, the tier steps with the first and last on the edges of the bar, the support asks and the two buttons. The card draws on the raised surface with the badge's own colour in the bar and the reached steps.

**Variants and sizes.** One axis, `celebration`. True says Achievement unlocked, shows the thank-you line alone in a narrower column of two lines and pairs Later with View in Insights. False shows the tier label and unlock date for an unlocked badge, the word Locked and only the next-goal line for a locked one. It pairs Close with Share image. One size, `achievementCardWidth` in `TranscriberChartMetrics`.

**States.** Rest, and Share image disabled with its reason when the period has nothing to draw. A support ask the user already answered is left out. The card never takes hover or selection.

**Keyboard and accessibility.** Return runs the primary button and Escape the other one. VoiceOver reads the title, the date, the next tier and the count, then each button. The badge is hidden from VoiceOver and the tier steps read as one element carrying the tier label.

**Usage.**

- Use it as a sheet for one celebration per launch and for a tile's detail on Insights.
- Pass `primaryUnavailable` with a sentence rather than hiding Share image.
- Use `TranscriberNotice` for news that needs no answer.

Swift: `AchievementCard(badge:supportActions:onSupport:onDismiss:onPrimary:celebration:primaryUnavailable:)` in `achievement-card.swift`.

---

## Gallery

![Achievement card gallery](../../../assets/screenshots/components/dark/achievement-card.png)

## Source

- [`achievement-card.swift`](../../../native/sources/native-app/design-system/organisms/achievement-card.swift)
