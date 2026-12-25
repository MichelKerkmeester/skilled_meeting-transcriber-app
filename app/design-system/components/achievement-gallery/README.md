#### Achievement gallery

The Achievements section of Insights: one tile per track with its badge, title and unlock date or progress. Tier 1, a single component. Follows [Untitled UI's metric cards](https://www.untitledui.com/react/components/metric-card) for the icon, title and supporting line in an even grid.

**Anatomy.** Slots: the section title, the unlocked count and the tiles. A tile holds an `AchievementBadge`, the tier title and, below it, the short unlock date, with its year when that is not this year, and the progress to the next tier, such as 9 Nov · 86 of 100, or Every tier, for an unlocked track, and a progress bar with its count for a locked one. Counts from a thousand up are compact and round down. Each measure has the colour of its Insights total. The section draws on a raised `TranscriberCard`. A tile has no fill of its own, so its hover plate shows, and a `surfaceBorder` hairline at `cornerMedium`.

**Variants and sizes.** The columns follow the width: four with whole titles and `achievementTileMinWidth` as the least, else two, else one. Two and one columns wrap the title and the second line to two lines each, and two across ask for `tileTwoUpMinWidth` (144 points) as the least. Two across reorder the tiles where needed, so no two tiles that touch share a colour or the locked grey, as far as the count of locked tiles allows.

**States.** Each tile is a quiet button with rest, hover, pressed and focused drawing. The section itself has no state. A first load shows no gallery until a library exists.

**Keyboard and accessibility.** Tab reaches each tile and Space or Return opens its card. VoiceOver reads the title, the full unlock date and the progress, then says that it opens the details.

**Usage.**

- Use it once, on Insights.
- Use `TranscriberStatStrip` for plain totals that have no tiers.

Swift: `AchievementGallery(badges:narrow:restingTile:onSelect:)` in `achievement-card.swift`.

---

## Gallery

![Achievement gallery gallery](../../../assets/screenshots/components/dark/achievement-gallery.png)

## Source

- [`achievement-card.swift`](../../../native/sources/native-app/design-system/organisms/achievement-card.swift)
