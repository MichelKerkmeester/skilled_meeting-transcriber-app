#### Attachment

A compact removable context attachment. Tier 1, a single molecule. Removal semantics belong to the host.

**Anatomy.** An `icon` slot with a 12 point Phosphor glyph in muted ink, a one-line `title` slot in 12 point ink, and a `remove` slot with an 18 point x button, on the theme surface with a 7 point corner radius and a hairline border.

**Variants and sizes.** One size. The icon defaults to `fileText` and takes any Phosphor name.

**States.** Rest, hover and pressed on the remove button, and focused with the shared focus ring.

**Keyboard and accessibility.** The remove button announces Remove <title>. The leading glyph is hidden.

**Usage.**

- Use `TranscriberAttachment` for a file or context chip beside the composer.
- Pass `onRemove`. The component never deletes anything itself.

Swift: `TranscriberAttachment(title:icon:onRemove:)` in `design-system/molecules/attachment.swift`.

---

## Gallery

![Attachment gallery](../../../assets/screenshots/components/dark/attachment.png)

## Source

- [`attachment.swift`](../../../native/sources/native-app/design-system/molecules/attachment.swift)
