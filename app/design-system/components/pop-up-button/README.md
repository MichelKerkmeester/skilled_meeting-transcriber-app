#### Pop-up button

The closed value control that opens the Menu panel List variant with the chosen row highlighted. Tier 1, a single component. Follows Untitled UI's Select and replaces every native pop-up button and menu-style picker.

**Anatomy.** Slots: label, up-down indicator, mark column, row and scroll indicator. The closed state shows the current value and indicator. The open panel lists choices with a check mark on the current row. A long language list draws its scroll indicator line under the rows when it shows fewer than all choices.

**Variants and sizes.** No variant axis. `choices` supplies the rows, `selectedIndex` picks the current one, `label` names the control, `width` sets a fixed unzoomed width and `isEnabled` disables it. A nil `width` fills the width offered by the row. `closedTitle` sets what the closed control reads instead of the chosen row's title, while the menu rows and VoiceOver keep the title. `isFormField` gives it the stronger edge of a field, for a form where it stands in one column with fields. `menuContract` chooses `.standard` for the floating Menu panel or `.language` for the shared language menu contract. In the standard contract, `dividerBeforeIndex` starts a second radio section before that row when `0 < index < choices.count`. Standard presentation opens on the chosen row over the trigger and keeps its title and mark column aligned, including the long-list `shownRowOffset` adjustment. `opensBelow: true` uses the list anchor below the trigger instead. `dividerBeforeIndex` and `opensBelow` have no effect on the language contract. The language contract opens focused on the checked value, shows eight whole rows, reports when more rows scroll and keeps focus inside until a choice or Escape. `TranscriberMenuTriggerLayout` and `TranscriberMenuTriggerLogic` hold the trigger and section rules, and `TranscriberLanguageMenuLogic` holds the language viewport and focus rules.

**States.** Rest, hover, pressed, focused, open and disabled, at the shared control height and radius. Hover and open take the raised fill, open also draws a hairline edge in `borderStrong` so it reads apart from pressed. A closed pop-up wears a hairline edge in `surfaceBorder`, `borderStrong` as a form field and the faint `listBorder` of every disabled control while disabled. `TranscriberTriggerButtonStyle` draws these edges, so a picture built from the style shows the real face. Keyboard focus draws the shared `transcriberFocusRing` and a mouse click leaves none, and the panel shares every Menu panel state. An unavailable choice keeps its row disabled and a chosen value that cannot be picked again keeps its tertiary title.

**Keyboard and accessibility.** The trigger carries the label and the button role with the hint that it opens choices. Space, Return, Up or Down opens the panel, arrows move, Return chooses, Escape closes. Up and Down open the closed control without changing its value. A language menu also traps Tab inside its open panel and returns focus to the trigger on Escape. VoiceOver reads the current value and the menu role tree.

**Usage.**

- Use it for every value picker in Settings and forms, including the floating host when near a window edge.
- Use the `.language` contract for a long language list so Settings and Models share the same focus, whole-row and scroll indicator behaviour.
- Use `TranscriberMenuButton` for a command menu and `TranscriberMenuTrigger` for a custom label.
- Never use a native `Picker` pop-up or `NSPopUpButton`.

Swift: `TranscriberPopUpButton(itemID:label:choices:selectedIndex:closedTitle:width:isEnabled:dividerBeforeIndex:menuContract:opensBelow:isFormField:onSelect:)` in `menu-panel.swift`.

---

## Gallery

![Pop-up button gallery](../../../assets/screenshots/components/dark/pop-up-button.png)

## Source

- [`menu-panel.swift`](../../../native/sources/native-app/design-system/organisms/menu-panel.swift)
