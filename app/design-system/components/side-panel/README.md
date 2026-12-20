#### Side panel

The side panel of the chat window: a titled panel at the trailing edge with a close button, a scrolling form body and a footer action bar, docked beside a wide conversation or overlaid on a narrow one. Tier 1, a single container component with content and footer slots.

**Anatomy.** Slots in drawing order: the `title` in the header with the heading trait, an optional `badge` beside it such as the chat inspector's This chat scope badge, an optional `key cap` such as Esc before the close control, the `close` button with its own accessibility label and Escape hint, the scrolling `content` body padded by the spacing steps, and the fixed `footer` bar. The panel is 300 points wide with 44 point header and footer bars at 100 percent zoom, measured in unzoomed points. Docked it paints `backgroundBase` with a hairline leading edge. Overlaid it paints `backgroundRaised` with a leading shadow, and the host draws the light `chatScrim` over the reading area behind it.

**Variants and sizes.** One size, 300 points wide and full height. The `docks` flag selects the docked base surface or the overlaid raised surface with shadow. There is no variant axis. The chat window docks the inspector only when the 268 point history column, a 420 point minimum reading column and the 300 point panel fit side by side, at 988 points and wider (the approved Docked board at 1040 points is the reference). Below that width and in the floating panel the inspector overlays and history hides temporarily so the conversation keeps 420 points. The header scope badge This chat names the live scope and the footer action names the future audience, Use for new chats.

**States.** Rest, open in its docked or overlaid placement, and closed by the host. The header and footer remain fixed while the body scrolls. It never takes a disabled state. Focus returns to the control that opened it, the Settings trigger, on close.

**Keyboard and accessibility.** The panel is one contained accessibility region labelled by its title, the title is a heading and the close button is named. Escape ordering belongs to the host so a nested search or menu dismisses before the panel closes. Tab walks the body controls and footer actions in order inside the overlay while docked panes keep independent keyboard navigation. The chat scrim takes an outside click to dismiss the overlay, and dismissal restores the sidebar, reading position and Settings trigger focus.

**Usage.**

- Use it for the chat settings inspector and any later trailing settings panel.
- Use `MuesliDialog` or a sheet for a scoped modal task.
- Use `MuesliFormSectionHeader` inside the body for each setting block.

Swift: `MuesliSidePanel(title:closeLabel:docks:onClose:content:footer:)` in `muesli-side-panel.swift`.

---

## Gallery

![Side panel gallery](../../../assets/screenshots/components/dark/settings-rows.png)

## Source

- [`muesli-side-panel.swift`](../../../muesli-native/sources/muesli-native-app/design-system/organisms/muesli-side-panel.swift)
