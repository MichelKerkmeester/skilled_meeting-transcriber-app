#### Message

A message layout: a restrained surface for the user and flat assistant content. Tier 1, a single molecule. Content, Markdown parsing, identity labels and message actions belong to the host.

**Anatomy.** One `content` slot. The user role draws the content on the theme surface with 14 point horizontal and 10 point vertical padding and a 14 point corner radius, trailing-aligned behind a 24 point minimum leading spacer. The assistant role draws the content flat, leading-aligned and full width.

**Variants and sizes.** One axis, `role`, with two values: `user` and `assistant`. Padding and corners follow the chat theme's metric, so they zoom with the host.

**States.** One rest state. The host supplies any streaming or error look inside the content slot.

**Keyboard and accessibility.** One accessibility container that holds the content's own elements.

**Usage.**

- No production screen uses `TranscriberMessage` today. Meeting chat draws `ChatMessageView` for user and assistant turns.
- Put Markdown through `TranscriberMarkdownResponse` inside the content slot, not beside it.

Swift: `TranscriberMessage(role:content:)` in `design-system/molecules/message.swift`.

---

## Gallery

![Message gallery](../../../assets/screenshots/components/dark/message.png)

## Source

- [`message.swift`](../../../native/sources/native-app/design-system/molecules/message.swift)
