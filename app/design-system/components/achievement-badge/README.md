#### Achievement badge

The round badge of one achievement track. Tier 1, a single component. Follows [Untitled UI's Progress circles](https://www.untitledui.com/react/components/progress-indicators) for the ring and its Featured icons for the glyph on a tinted disc.

**Anatomy.** Slots: the disc, the track glyph and the ring. An unlocked badge draws its glyph and ring in its track's categorical chart colour over a disc of the same colour at `opacityLight`. The ring fills by the share of the way to the next tier over a `listBorder` track. A locked badge draws a padlock and its ring in `textTertiary`.

**Variants and sizes.** One axis, `large`: false draws `badgeSize` in a gallery tile and true draws `badgeSizeLarge` with a larger glyph on a card.

**States.** Locked, unlocked with a tier under way, and complete with a full ring. It never takes hover, focus or selection. The tile or card around it does.

**Keyboard and accessibility.** None, decorative content hidden from VoiceOver. The title, count and date beside it carry the meaning, so nothing rests on the hue.

**Usage.**

- Use it inside `AchievementGallery` tiles and on `AchievementCard`.
- Use `TranscriberIcon` for a plain glyph that carries no progress.

Swift: `AchievementBadge(badge:large:)` in `achievement-card.swift`.

---

## Gallery

![Achievement badge gallery](../../../assets/screenshots/components/dark/achievement-badge.png)

## Source

- [`achievement-card.swift`](../../../native/sources/native-app/design-system/organisms/achievement-card.swift)
