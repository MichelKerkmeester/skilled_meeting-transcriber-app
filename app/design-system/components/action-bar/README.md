#### Action bar

The bottom edge of a list screen: a count, toast or notice on the left and the item actions on the right. Tier 1, a single component. Follows Raycast's ActionBar with the app's one action panel.

**Anatomy.** A 38 point bar with a raised fill and a list hairline along the top. The left slot shows a count label, a toast from `MuesliNotice`, a standing notice or a screen invitation. The right side holds a hint action, a secondary action, the primary action with Return, Ask with Command-J, Actions with Command-K, optional Close with Escape and their dividers. Each action is a quiet button with a `MuesliShortcutHint`.

**Variants and sizes.** No variant axis. `toast` and `toastActionLabel` feed the toast through `MuesliNotice`. `notice` takes a standing view such as the formatting invitation. `allowsCompactActions` switches to a `ViewThatFits` layout that drops hints before the last action, and `dropsSecondaryWhenTight` drops the secondary action first while keeping the primary action and Actions, as the Dictionary bar does with Add word. `primaryEscapeHint` draws an Escape cancel hint beside Save in an editing bar. One height from `MuesliActionBar.height`.

**States.** Rest, hover, pressed, focused and disabled through the quiet buttons. The toast announces updates frequently. The bar itself has no interaction state.

**Keyboard and accessibility.** Each action is a native button with the shortcut label appended to its accessibility label. Return runs the primary action, Ask opens Chat, Actions opens the panel, Escape closes it when the screen names Close. The bar names the screen through its count label.

**Usage.**

- Use it for every keyboard list screen: Meetings, Dictations, People, Models, Dictionary and Shortcuts.
- Use `MuesliNotice` for a toast or invitation inside the bar.
- Use `MuesliActionPanel` for the full Command-K commands.

Swift: `MuesliActionBar(title:detail:toast:toastActionLabel:onToastAction:notice:hintLabel:hintShortcut:onHint:secondaryLabel:secondaryShortcut:onSecondary:primaryLabel:onPrimary:onAsk:onActions:onClose:closeLabel:actionsShortcut:allowsCompactActions:)` in `design-system/organisms/muesli-action-bar.swift`.

---

## Gallery

![Action bar gallery](../../../assets/screenshots/components/dark/action-bar.png)

## Source

- [`muesli-action-bar.swift`](../../../muesli-native/sources/muesli-native-app/design-system/organisms/muesli-action-bar.swift)
