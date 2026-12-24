#### Attachment

A compact removable context attachment. Tier 1, a single molecule. Removal semantics belong to the host.

**Anatomy.** An `icon` slot with a 14 point Phosphor glyph in muted ink, a one-line `title` slot in 12 point ink that ends in an ellipsis, and a `remove` slot with a 12 point x in a 24 point target, on the theme surface with a 6 point corner radius and a hairline border.

**Variants and sizes.** One size, 28 points high. `maximumTitleWidth` limits the title in a row that scrolls. The icon defaults to `fileText` and takes any Phosphor name.

**States.** Rest, hover and pressed on the remove button, and focused with the shared focus ring. Disabled takes the tertiary ink once.

**Keyboard and accessibility.** The remove button announces Remove <title> and shows the same words as its tooltip. The leading glyph is hidden.

**Usage.**

- Use `TranscriberAttachment` for a file or context chip beside the composer.
- Pass `onRemove`. The component never deletes anything itself.

Swift: `TranscriberAttachment(title:icon:maximumTitleWidth:onRemove:)` in `design-system/molecules/attachment.swift`.

---

## Gallery

![Attachment gallery](../../../assets/screenshots/components/dark/attachment.png)

## Source

- [`attachment.swift`](../../../native/sources/native-app/design-system/molecules/attachment.swift)
