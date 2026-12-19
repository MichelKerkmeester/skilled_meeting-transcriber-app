#### Pull-down button

A button that opens the Menu panel List variant below itself on click, Return or Space, with a trailing chevron. Tier 1, a single component. Follows Untitled UI's Dropdown and React Aria's MenuTrigger.

**Anatomy.** Slots: label and indicator. The label uses the shared menu label. The indicator is the down chevron. The button opens the anchored Menu panel under its frame.

**Variants and sizes.** One axis, `kind`, with the eight button kinds, default quiet. `title` names the panel and VoiceOver, `sections` holds the commands, `keepsSectionTitles` keeps group headings.

**States.** Rest, hover, pressed, focused, open and disabled through the shared button style and the panel. Down opens the panel while focused.

**Keyboard and accessibility.** Native button with the hint that it opens a menu. Space, Return or Down opens the panel, Escape closes it. VoiceOver reads the title and the menu panel exposes the menu role tree.

**Usage.**

- Use it for a pull-down with a fixed text title such as Start from a starter.
- Use `MuesliMenuTrigger` for a label that shows a current value and `MuesliPopUpButton` for a settings value picker.
- Never use a native SwiftUI `Menu`.

Swift: `MuesliMenuButton(itemID:title:sections:kind:keepsSectionTitles:)` in `muesli-item-context-menu.swift`.

---

## Gallery

![Pull-down button gallery](../../../assets/screenshots/components/dark/pull-down-button.png)

## Source

- [`muesli-item-context-menu.swift`](../../../muesli-native/sources/muesli-native-app/design-system/organisms/muesli-item-context-menu.swift)
