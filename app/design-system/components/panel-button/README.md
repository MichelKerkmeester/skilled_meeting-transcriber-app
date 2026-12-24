#### Panel button

The trigger button that opens a Menu panel from a chip, a filter or a bar action, without the visual chrome of a plain label. Tier 1, a single configurable component with a label slot.

**Anatomy.** One slot, the `label`. The label keeps its own look, such as a scope chip, a sort chip or a quiet bar action, and the button adds the hit region, the accessibility label and the Opens a menu hint. The panel opens anchored below the button with the shared Menu panel presentation.

**Variants and sizes.** One axis, `kind`, with the eight `TranscriberButtonStyle.Kind` values. Nil keeps the label's own chrome, such as a chip, and a bar action passes `.quiet` so it hovers and presses like the plain buttons beside it. `face` draws the face behind a label that has none and wins over `kind`. The size follows the label and the shared control height.

**States.** Rest, hover, pressed, focused, open and disabled come from the wrapped label and button style. While the panel is open the panel draws over the anchor. Disabled follows the label's own disabled drawing.

**Keyboard and accessibility.** Maps to the WAI-ARIA menu button through React Aria's MenuTrigger contract. A click, Return or Space opens the Menu panel, and the panel owns its arrows, type-to-select, Return and Escape. VoiceOver reads the title as a button with the hint Opens a menu. The chip or bar label keeps its own text and is not hidden.

**Usage.**

- Use it for a filter chip, sort chip or bar action that opens the Menu panel.
- Use `TranscriberMenuButton` for a plain text pull-down with a chevron and `TranscriberPopUpButton` for a closed choice control.
- Render a scope chip inside it rather than using a bare chip label as a click target.

Swift: `TranscriberPanelButton(title:sections:kind:face:label:)` in `item-context-menu.swift`.

---

## Gallery

![Panel button gallery](../../../assets/screenshots/components/dark/panel-button.png)

## Source

- [`item-context-menu.swift`](../../../native/sources/native-app/design-system/organisms/item-context-menu.swift)
