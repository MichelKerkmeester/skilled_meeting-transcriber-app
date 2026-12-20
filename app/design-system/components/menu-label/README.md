#### Menu label

The shared inline label of a menu trigger, with an optional trailing chevron. Tier 1, a modifier. Follows Untitled UI's Dropdown trigger and React Aria's MenuTrigger label treatment.

**Anatomy.** One content slot, the trigger text, followed by an optional caret glyph. The modifier sets the medium 12 point inline label or the 11 point compact label, one line, and the minimum height of 22 or 28 points. The chip variant adds the 10 point horizontal padding.

**Variants and sizes.** One axis, `variant`, with `chip` and `inline`. `size` takes `compact` and `regular`. `showsChevron` hides the caret for a value that opens a picker elsewhere.

**States.** Rest and open through the enclosing trigger. Hover, pressed, focus and disabled ink follow the trigger's button style. The label itself adds no state.

**Keyboard and accessibility.** No widget pattern; the enclosing trigger owns the button role, the accessibility label, the hint that it opens a menu and the Space, Return and Down keys. The chevron is hidden from VoiceOver.

**Usage.**

- Use `.muesliMenuLabel` on every menu trigger label in the main window instead of styling the text and caret per site.
- Use `MuesliMenuButton` when the label is the fixed text title and `MuesliMenuTrigger` when the label shows a current value.
- No native SwiftUI `Menu` is used for a dropdown.

Swift: `MuesliMenuLabel(variant:size:showsChevron:)` and `.muesliMenuLabel(...)` in `design-system/molecules/muesli-menu-label.swift`.

---

## Gallery

![Menu label gallery](../../../assets/screenshots/components/dark/menu-label.png)

## Source

- [`muesli-menu-label.swift`](../../../muesli-native/sources/muesli-native-app/design-system/molecules/muesli-menu-label.swift)
