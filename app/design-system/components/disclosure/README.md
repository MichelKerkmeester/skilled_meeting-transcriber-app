#### Disclosure

Progressive disclosure for tool activity, provider summaries or sources. Tier 1, a single molecule. It does not invent reasoning or infer execution state.

**Anatomy.** A `trigger` slot with an optional 13 point Phosphor icon and a 12 point medium title in muted ink, a trailing caret that rotates 180 degrees when open, and a `content` slot drawn below with 8 points of top padding.

**Variants and sizes.** One size. `initiallyExpanded` sets the starting state and the icon is optional.

**States.** Collapsed and expanded. The caret rotates, the content appears, and the trigger announces Expanded or Collapsed as its accessibility value.

**Keyboard and accessibility.** The trigger is a plain button with the shared focus ring, operable with Space and Return, and carries the expanded value for VoiceOver.

**Usage.**

- Use `TranscriberDisclosure` for host-supplied progressive disclosure with no execution state of its own.
- Use `TranscriberTool` or `TranscriberReasoning` when the disclosure carries a tool invocation or a provider summary.

Swift: `TranscriberDisclosure(title:icon:initiallyExpanded:content:)` in `design-system/molecules/disclosure.swift`.

---

## Gallery

![Disclosure gallery](../../../assets/screenshots/components/dark/disclosure.png)

## Source

- [`disclosure.swift`](../../../native/sources/native-app/design-system/molecules/disclosure.swift)
