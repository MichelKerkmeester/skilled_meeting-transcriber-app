#### Context menu

The right-click context menu of a row or region, drawn by the app's own Menu panel at the pointer. Tier 2, a coordinator plus a region presenter with named parts. Follows React Aria's context menu trigger.

**Anatomy.** Parts: the secondary-click region, the floating panel host and the dismiss observer. The region captures a right click and its pointer position, the coordinator opens the panel anchored there and the observer dismisses it on an outside click or Escape.

**Variants and sizes.** No variant axis. A request carries the item id, title, sections, pointer x and anchor, placeholder, footer, width, notice, query label, empty message, `staysActualSize` for an item of a floating surface, and the close callback.

**States.** Closed, open, hover, selected and dismissed. The panel shares every Menu panel state. The first highlighted row comes from `TranscriberActionPanelLogic.startID(in:isPage:query:)`, so a menu of choices opened on a checked value starts on that row and a menu that opens with commands starts on the first command. The region has no resting chrome. The trigger labels, `TranscriberMenuChipLabel` for a chip and `TranscriberMenuIconLabel` for a bare glyph, draw the shared focus ring around their own shape, so a button that wears one shows where the keyboard stands.

**Room to the edge.** The open panel is placed at the pointer by `TranscriberMenuPanelLayout`, which keeps 12 points clear of the window edge, the room a page menu keeps. Over a window too small to hold a menu it keeps the same 12 to the screen edge. A menu opened from a button, a pop-up or the status item keeps 8. The anchored rule, `TranscriberContextMenuLayout`, keeps the same 12 to every edge of its container.

**Keyboard and accessibility.** The region adds the `.showMenu` accessibility action so VoiceOver and the keyboard context menu key can open the same panel. The panel exposes the menu role tree. Escape and outside clicks close it. The key a row shows runs that row, Delete too, until a filter is typed.

**Usage.**

- Use `.transcriberItemContextMenu(itemID:title:sections:...)` on a row or list item.
- Pass `cornerRadius` on a card, so the ring of its open menu follows the card's own corner. An editable Insights card uses the same panel for Move earlier, Move later and Hide, beside its grip and keyboard actions.
- Use `TranscriberMenuButton` or `TranscriberMenuTrigger` for a visible trigger.
- Never add a native `.contextMenu` or `NSMenu`.

Swift: `TranscriberItemContextMenuPresenter` and `.transcriberItemContextMenu(...)` in `item-context-menu.swift`.

---

## Gallery

![Context menu gallery](../../../assets/screenshots/components/dark/context-menu.png)

## Source

- [`item-context-menu.swift`](../../../native/sources/native-app/design-system/organisms/item-context-menu.swift)
