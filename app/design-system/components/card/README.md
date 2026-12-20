#### Card

The one card chrome of the main window: a rounded surface with a hairline edge around a block of content. Tier 1, a single component. Follows Untitled UI's Card and shadcn/ui's Card surface, translated into the Raycast warm ladder.

**Anatomy.** One slot, the content, drawn inside an inset. The card paints a fill in a rounded rectangle and strokes a one point edge inside the same shape. The fill is `backgroundRaised` and the edge is `surfaceBorder` unless a stateful card passes its own `fill` and `border` roles.

**Variants and sizes.** One axis, `style`, with `raised` (the `cornerLarge` radius, 16 points) and `inset` (the `cornerMedium` radius, 8 points). `inset` sets the padding, defaulting to `spacing16`. `showsBorder` can turn the edge off for a filled tile that has no border in the design. There are two sizes only, so an off-scale radius snaps to one of them.

**States.** Rest only by default. An interactive card that sits inside a `Button`, such as a stat card, passes `backgroundHover` and `textSecondary` as its fill and border while hovered. The card itself never changes.

**Keyboard and accessibility.** No widget pattern, static content. An interactive card keeps the native `Button` around its content so keyboard and VoiceOver semantics stay with the control. The card adds no traits and no focus ring of its own.

**Usage.**

- Use `MuesliCard(style: .raised)` for an insights panel, a Today card or a grouped block of reading content.
- Use `MuesliCard(style: .inset)` for a Settings group, a People card or a clickable stat tile.
- Never paint a raised fill and a `strokeBorder` in a rounded rectangle in a screen. Add a card style or a parameter instead.

Swift: `MuesliCard(style:inset:fill:border:showsBorder:content:)` and `MuesliCardStyle` in `design-system/organisms/muesli-card.swift`.

---

## Gallery

![Card gallery](../../../assets/screenshots/components/dark/card.png)

## Source

- [`muesli-card.swift`](../../../muesli-native/sources/muesli-native-app/design-system/organisms/muesli-card.swift)
