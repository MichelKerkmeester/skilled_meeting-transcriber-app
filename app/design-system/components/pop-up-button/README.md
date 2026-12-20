#### Pop-up button

The closed value control that opens the Menu panel List variant with the chosen row highlighted. Tier 1, a single component. Follows Untitled UI's Select and replaces every native pop-up button and menu-style picker.

**Anatomy.** Slots: label, up-down indicator, mark column, row and scroll indicator. The closed state shows the current value and indicator. The open panel lists choices with a check mark on the current row. A long language list draws its scroll indicator line under the rows when it shows fewer than all choices.

**Variants and sizes.** No variant axis. `choices` supplies the rows, `selectedIndex` picks the current one, `label` names the control, `width` sets a fixed unzoomed width and `isEnabled` disables it. `menuContract` chooses `.standard` for the floating Menu panel or `.language` for the shared language menu contract. The language contract opens focused on the checked value, shows eight whole rows, reports when more rows scroll and keeps focus inside until a choice or Escape. `MuesliMenuTriggerLayout` and `MuesliMenuTriggerLogic` hold the trigger and section rules, and `MuesliLanguageMenuLogic` holds the language viewport and focus rules.

**States.** Rest, hover, pressed, focused, open and disabled. Hover and open take the raised fill, focus draws the ring and the panel shares every Menu panel state. An unavailable choice keeps its row disabled and a chosen value that cannot be picked again keeps its tertiary title.

**Keyboard and accessibility.** The trigger carries the label and the button role with the hint that it opens choices. Space, Return or Down opens the panel, arrows move, Return chooses, Escape closes. A language menu also traps Tab inside its open panel and returns focus to the trigger on Escape. VoiceOver reads the current value and the menu role tree.

**Usage.**

- Use it for every value picker in Settings and forms, including the floating host when near a window edge.
- Use the `.language` contract for a long language list so Settings and Models share the same focus, whole-row and scroll indicator behaviour.
- Use `MuesliMenuButton` for a command menu and `MuesliMenuTrigger` for a custom label.
- Never use a native `Picker` pop-up or `NSPopUpButton`.

Swift: `MuesliPopUpButton(itemID:label:choices:selectedIndex:width:isEnabled:dividerBeforeIndex:menuContract:onSelect:)` in `muesli-menu-panel.swift`.

---

## Gallery

![Pop-up button gallery](../../../assets/screenshots/components/dark/pop-up-button.png)

## Source

- [`muesli-menu-panel.swift`](../../../muesli-native/sources/muesli-native-app/design-system/organisms/muesli-menu-panel.swift)
