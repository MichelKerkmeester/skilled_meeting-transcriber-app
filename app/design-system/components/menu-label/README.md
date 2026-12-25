#### Menu label

The shared inline label of a menu trigger, with an optional trailing chevron. Tier 1, a modifier. Follows Untitled UI's Dropdown trigger and React Aria's MenuTrigger label treatment.

**Anatomy.** One content slot, the trigger text, followed by an optional caret glyph. The modifier sets a one-line medium label of 12 points, 13 at large. The inline variant keeps a minimum height of 22 points at `compact`, 28 at `regular` and 36 at `large`. With no size passed the inline variant takes the regular 28. The chip variant adds 10 points of side padding, a white value, a 12 point caret 6 points after it and the `chip` face of `transcriberTriggerChrome`, which keeps the same height per size and takes 28 from the chip face minimum height when no size is passed.

**Variants and sizes.** Two axes: `variant` (`chip`, `inline`) and `size` (`compact`, `regular`, `large`). `size` takes a `TranscriberControlSize` with 12, 12 and 13 point text. `showsChevron` hides the caret for a value that opens a picker elsewhere.

**States.** The inline variant adds no state of its own, the trigger's button style carries them. The chip variant takes hover, open, focus and disabled ink from the chip face.

**Keyboard and accessibility.** No widget pattern. The enclosing trigger owns the button role, the accessibility label, the hint that it opens a menu and the Space, Return and Down keys. The chevron is hidden from VoiceOver.

**Usage.**

- Use `.transcriberMenuLabel` on every menu trigger label in the main window instead of styling the text and caret per site.
- Use `TranscriberMenuButton` when the label is the fixed text title and `TranscriberMenuTrigger` when the label shows a current value.
- No native SwiftUI `Menu` is used for a dropdown.

Swift: `TranscriberMenuLabel(variant:size:showsChevron:)` and `.transcriberMenuLabel(...)` in `design-system/molecules/menu-label.swift`.

---

## Gallery

![Menu label gallery](../../../assets/screenshots/components/dark/menu-label.png)

## Source

- [`menu-label.swift`](../../../native/sources/native-app/design-system/molecules/menu-label.swift)
