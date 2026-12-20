#### Context menu

The right-click context menu of a row or region, drawn by the app's own Menu panel at the pointer. Tier 2, a coordinator plus a region presenter with named parts. Follows React Aria's context menu trigger.

**Anatomy.** Parts: the secondary-click region, the floating panel host and the dismiss observer. The region captures a right click and its pointer position, the coordinator opens the panel anchored there and the observer dismisses it on an outside click or Escape.

**Variants and sizes.** No variant axis. A request carries the item id, title, sections, pointer x and anchor, placeholder, footer, width, notice, query label, empty message and the close callback.

**States.** Closed, open, hover, selected and dismissed. The panel shares every Menu panel state. An anchored choice menu seeds its highlighted row from `MuesliActionPanelLogic.checkedID(in:)` before the first enabled row, so a menu opened on a checked value starts on that row. The region has no resting chrome.

**Keyboard and accessibility.** The region adds the `.showMenu` accessibility action so VoiceOver and the keyboard context menu key can open the same panel. The panel exposes the menu role tree. Escape and outside clicks close it.

**Usage.**

- Use `.muesliItemContextMenu(itemID:title:sections:...)` on a row or list item.
- Use `MuesliMenuButton` or `MuesliMenuTrigger` for a visible trigger.
- Never add a native `.contextMenu` or `NSMenu`.

Swift: `MuesliItemContextMenuPresenter` and `.muesliItemContextMenu(...)` in `muesli-item-context-menu.swift`.

---

## Gallery

![Context menu gallery](../../../assets/screenshots/components/dark/context-menu.png)

## Source

- [`muesli-item-context-menu.swift`](../../../muesli-native/sources/muesli-native-app/design-system/organisms/muesli-item-context-menu.swift)
