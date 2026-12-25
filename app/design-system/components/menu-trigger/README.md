#### Menu trigger

The anchored Menu panel trigger around any custom label, such as a scope chip, an icon or a settings row. Tier 2, a behaviour model and a Root with named slots. Follows Untitled UI's Dropdown trigger and React Aria's MenuTrigger.

**Anatomy.** Slots: the `label`, any view the caller supplies such as a value chip, an icon button, a field label or a scope chip, an optional `header` above the panel list such as the model picker's pinned current model, the optional `selected row` highlighted when the panel opens, and optional `footer actions` of clickable buttons fixed in the panel footer. The trigger registers a unique item id and opens the panel in its variant below itself or at the pointer.

**Variants and sizes.** No visual axis. `variant` picks the panel variant, `width` widens it, `notice` adds a first-run tip, `footer` adds a key hint, `footerActions` adds the fixed clickable footer, `selectedID` names the row highlighted on open, `header` draws the content above the list and `kind` wraps the label in a button style. `face` draws the shared trigger chrome (`field`, `chip` or `bare`) behind a label that has none, and nil keeps a label's own. `alignsTrailing` ends the panel on the trigger's right edge, for a trigger at the end of its row. `placeholder`, `queryLabel` and `emptyMessage` configure the filter.

**States.** Rest, hover, pressed, focused, open and disabled through the label chrome and the panel. The trigger tells its label while the panel is open. An open trigger reads as pressed. Trigger chrome keeps the `borderStrong` edge, while a button-kind trigger draws that edge only when it is not keyboard-focused, because the focus ring replaces it. A pressed bare face keeps the edge that hover shows. The trigger adds no dimming of its own: a label that is off draws its inks in `textTertiary`, once, so a page behind a panel keeps its look. `onOpen` and `onClose` let the host keep its surface drawn while open.

**Keyboard and accessibility.** The trigger carries the title, the button role and the hint that it opens choices. Click, Return or Space opens, Down opens a pull-down. The panel exposes the full menu keyboard and VoiceOver tree.

**Usage.**

- Use it for a scope chip, a toolbar icon menu or a settings value trigger.
- Use it for the Insights Cards button in the Overview row. A checkbox section marks every shown and hidden card and stays open for several changes, History offers Undo and Redo, and Reset layout stands last. `onOpen` and `onClose` let the page leave Command Z to the open panel.
- Use `TranscriberMenuButton` when the fixed button label is enough.
- Apply `.transcriberMenuLabel` to its label where the shared label treatment fits.

Swift: `TranscriberMenuTrigger(itemID:title:sections:keepsSectionTitles:placeholder:footer:footerActions:width:notice:selectedID:header:queryLabel:emptyMessage:help:variant:onOpen:onClose:onPresent:kind:face:alignsTrailing:label:)` in `item-context-menu.swift`.

---

## Gallery

![Menu trigger gallery](../../../assets/screenshots/components/dark/menu-trigger.png)

## Source

- [`item-context-menu.swift`](../../../native/sources/native-app/design-system/organisms/item-context-menu.swift)
