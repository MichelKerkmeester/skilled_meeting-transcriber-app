#### Divider

The one hairline rule between sections, rows and columns. Tier 1, a single component. Follows the Raycast hairline rule, one point of a semantic border role rather than a shadow.

**Anatomy.** One slot, the rule itself. A horizontal divider fills its container at one point in `MuesliTheme.hairline`. A vertical divider fills its height at one point. The rule is hidden from VoiceOver.

**Variants and sizes.** One axis, `orientation`, with `horizontal` and `vertical`. `tone` chooses `surface` (`surfaceBorder`) for a rule inside a raised surface or between cards, or `list` (`listHairline`) for a list search bar or between list columns. There is one thickness, the hairline role, which does not scale with zoom.

**States.** Rest only. It is not a control and has no interaction state.

**Keyboard and accessibility.** No widget pattern, static decorative content. It is hidden from assistive technology. A separation that carries meaning, such as a required boundary, is named by the surrounding text instead.

**Usage.**

- Use it for a hairline rule between Settings rows, card sections or columns.
- Use `SettingsDivider` inside settings rows so the form style keeps its list hairline.
- Use a `Rectangle` only for a decorative rule that is not a section divider, with a named local token.

Swift: `MuesliDivider(orientation:tone:)` in `design-system/atoms/muesli-divider.swift`.

---

## Gallery

![Divider gallery](../../../assets/screenshots/components/dark/divider.png)

## Source

- [`muesli-divider.swift`](../../../muesli-native/sources/muesli-native-app/design-system/atoms/muesli-divider.swift)
