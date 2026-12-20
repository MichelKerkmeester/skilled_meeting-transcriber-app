#### Avatar

A person's initials in a neutral Iron circle. Tier 1, a single component. Follows Untitled UI's Avatar fallback slot, initials when no image is present, and keeps the app's single Iron fill.

**Anatomy.** One slot, the initials text. The circle is `listIron` and the ink is `textPrimary`. The default is 22 points with 9 point type in a list row. A detail header can pass a larger size and type size. The view is hidden from VoiceOver because the name is always read beside it.

**Variants and sizes.** No enum axis. The caller passes `size` and `fontSize` in unzoomed points, which the view scales through `rem`. The defaults are 22 and 9.

**States.** Rest only. An avatar is not a control and has no hover, pressed, focused or disabled state.

**Keyboard and accessibility.** No widget pattern, decorative content. It is hidden from VoiceOver. The row or header that shows the avatar exposes the person's name as its label.

**Usage.**

- Use it for a person's initials in a list row or a detail header.
- Use `PeopleMonogram` for a larger People page monogram with its own size tokens.
- Never use it as the only label for a person.

Swift: `MuesliAvatar(name:size:fontSize:)` in `design-system/atoms/muesli-avatar.swift`.

---

## Gallery

![Avatar gallery](../../../assets/screenshots/components/dark/avatar.png)

## Source

- [`muesli-avatar.swift`](../../../muesli-native/sources/muesli-native-app/design-system/atoms/muesli-avatar.swift)
