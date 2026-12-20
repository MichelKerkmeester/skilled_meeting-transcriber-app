#### Pop-up button

The closed value control that opens the Menu panel List variant with the chosen row highlighted. Tier 1, a single component. Follows Untitled UI's Select and replaces every native pop-up button and menu-style picker.

**Anatomy.** Slots: label, up-down indicator, mark column and row. The closed state shows the current value and indicator. The open panel lists choices with a check mark on the current row.

**Variants and sizes.** No variant axis. `choices` supplies the rows, `selectedIndex` picks the current one, `label` names the control, `width` sets a fixed unzoomed width and `isEnabled` disables it. `MuesliMenuTriggerLayout` and `MuesliMenuTriggerLogic` hold the trigger and section rules.

**States.** Rest, hover, pressed, focused, open and disabled. Hover and open take the raised fill, focus draws the ring and the panel shares every Menu panel state.

**Keyboard and accessibility.** The trigger carries the label and the button role with the hint that it opens choices. Space, Return or Down opens the panel, arrows move, Return chooses, Escape closes. VoiceOver reads the current value and the menu role tree.

**Usage.**

- Use it for every value picker in Settings and forms, including the floating host when near a window edge.
- Use `MuesliMenuButton` for a command menu and `MuesliMenuTrigger` for a custom label.
- Never use a native `Picker` pop-up or `NSPopUpButton`.

Swift: `MuesliPopUpButton(itemID:label:choices:selectedIndex:width:isEnabled:...)` in `muesli-menu-panel.swift`.

---

## Gallery

![Pop-up button gallery](../../../assets/screenshots/components/dark/pop-up-button.png)

## Source

- [`muesli-menu-panel.swift`](../../../muesli-native/sources/muesli-native-app/design-system/organisms/muesli-menu-panel.swift)
