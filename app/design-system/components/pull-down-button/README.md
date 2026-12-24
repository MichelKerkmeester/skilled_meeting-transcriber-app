#### Pull-down button

A button that opens the Menu panel List variant below itself on click, Return or Space, with a trailing chevron. Tier 1, a single component. Follows Untitled UI's Dropdown and React Aria's MenuTrigger.

**Anatomy.** Slots: label and indicator. The label uses the shared menu label. The indicator is the down chevron. The button opens the anchored Menu panel under its frame.

**Variants and sizes.** One axis, `kind`, with the eight button kinds, default quiet. `title` names the panel and VoiceOver, `sections` holds the commands, `keepsSectionTitles` keeps group headings.

**States.** Rest, hover, pressed, focused, open and disabled. The quiet kind draws only its chip face, which stays filled while the panel is open, and the other kinds draw their button style. Down opens the panel while focused.

**Keyboard and accessibility.** Native button with the hint that it opens a menu. Space, Return or Down opens the panel, Escape closes it. VoiceOver reads the title and the menu panel exposes the menu role tree.

**Usage.**

- Use it for a pull-down with a fixed text title such as Start from a starter.
- Use `TranscriberMenuTrigger` for a label that shows a current value and `TranscriberPopUpButton` for a settings value picker.
- Never use a native SwiftUI `Menu`.

Swift: `TranscriberMenuButton(itemID:title:sections:kind:keepsSectionTitles:)` in `item-context-menu.swift`.

---

## Gallery

![Pull-down button gallery](../../../assets/screenshots/components/dark/pull-down-button.png)

## Source

- [`item-context-menu.swift`](../../../native/sources/native-app/design-system/organisms/item-context-menu.swift)
