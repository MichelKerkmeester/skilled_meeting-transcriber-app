#### Menu trigger

The anchored Menu panel trigger around any custom label, such as a scope chip, an icon or a settings row. Tier 1, a single component. Follows Untitled UI's Dropdown trigger and React Aria's MenuTrigger.

**Anatomy.** Slots: the `label`, any view the caller supplies such as a value chip, an icon button, a field label or a scope chip, an optional `indicator` (`caretDown` in `textTertiary`) when the label has no glyph of its own, an optional `header` above the panel list such as the model picker's pinned current model, the optional `selected row` highlighted when the panel opens, and optional `footer actions` of clickable buttons fixed in the panel footer. The trigger registers a unique item id and opens the panel in its variant below itself or at the pointer.

**Variants and sizes.** No visual axis. `variant` picks the panel variant, `width` widens it, `notice` adds a first-run tip, `footer` adds a key hint, `footerActions` adds the fixed clickable footer, `selectedID` names the row highlighted on open, `header` draws the content above the list and `kind` wraps the label in a button style. `placeholder`, `queryLabel` and `emptyMessage` configure the filter.

**States.** Rest, hover, pressed, focused, open and disabled through the label chrome and the panel. `onOpen` and `onClose` let the host keep its surface drawn while open.

**Keyboard and accessibility.** The trigger carries the title, the button role and the hint that it opens choices. Click, Return or Space opens, Down opens a pull-down. The panel exposes the full menu keyboard and VoiceOver tree.

**Usage.**

- Use it for a scope chip, a toolbar icon menu or a settings value trigger.
- Use `MuesliMenuButton` when the fixed button label is enough.
- Apply `.muesliMenuLabel` to its label where the shared label treatment fits.

Swift: `MuesliMenuTrigger(itemID:title:sections:keepsSectionTitles:placeholder:footer:footerActions:width:notice:selectedID:header:queryLabel:emptyMessage:help:variant:onOpen:onClose:kind:label:)` in `muesli-item-context-menu.swift`.

---

## Gallery

![Menu trigger gallery](../../../assets/screenshots/components/dark/menu-trigger.png)

## Source

- [`muesli-item-context-menu.swift`](../../../muesli-native/sources/muesli-native-app/design-system/organisms/muesli-item-context-menu.swift)
