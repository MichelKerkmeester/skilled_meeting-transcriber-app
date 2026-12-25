#### Card

The one card chrome of the main window: a rounded surface with a hairline edge around a block of content. Tier 1, a single component. Follows Untitled UI's Card and shadcn/ui's Card surface, translated into the Raycast warm ladder.

**Anatomy.** One slot, the content, drawn inside an inset. The card paints a fill in a rounded rectangle and strokes a one point edge inside the same shape. The fill is `backgroundRaised` and the edge is `surfaceBorder` unless a stateful card passes its own `fill` and `border` roles.

**Variants and sizes.** One axis, `style`, with `raised` (the `cornerLarge` radius, 16 points) and `inset` (the `cornerMedium` radius, 8 points). `inset` sets the padding, defaulting to `spacing16`. `showsBorder` can turn the edge off for a filled tile that has no border in the design. There are two sizes only, so an off-scale radius snaps to one of them.

**States.** Rest only by default. An interactive card that sits inside a `Button`, such as a stat card, passes `backgroundHover` and `textSecondary` as its fill and border while hovered. The card itself never changes.

A card that can be chosen, such as a use or a model in setup, is a `Button` with `TranscriberSelectableCardStyle(isSelected:)` from `design-system/molecules/selectable-card.swift`. It draws rest, hover, pressed, focused and selected, and the caller adds the selected trait.

**Keyboard and accessibility.** No widget pattern, static content. An interactive card keeps the native `Button` around its content so keyboard and VoiceOver semantics stay with the control. The card adds no traits and no focus ring of its own. A page that makes a card reorderable keeps those semantics and adds its own focus ring and VoiceOver actions around the content, not inside the shared chrome.

**Usage.**

- Use `TranscriberCard(style: .raised)` for an insights panel, a Today card or a grouped block of reading content.
- For an editable Insights card, keep `TranscriberCard` as the content and compose the grip, Hide button and drop mark around it. `InsightsEditableCard` is page-local and adds no editing state to this component. Use `TranscriberGripDots`, the shared button styles, `TranscriberMenuTrigger` for Cards and `.transcriberItemContextMenu` for the card actions. The grip and a static card heading use `.dragHandCursor(isDragging:)` for an open hand on hover and a closed hand throughout their own drag. The Curiosities disclosure keeps the arrow because a click expands it.
- Use `TranscriberCard(style: .inset)` for a Settings group, a People card or a clickable stat tile.
- Never paint a raised fill and a `strokeBorder` in a rounded rectangle in a screen. Add a card style or a parameter instead.

Swift: `TranscriberCard(style:inset:fill:border:showsBorder:accentSheen:content:)` and `TranscriberCardStyle` in `design-system/organisms/card.swift`.

---

## Gallery

![Card gallery](../../../assets/screenshots/components/dark/card.png)

## Source

- [`card.swift`](../../../native/sources/native-app/design-system/organisms/card.swift)
- [`drag-hand-cursor.swift`](../../../native/sources/native-app/design-system/atoms/drag-hand-cursor.swift)
