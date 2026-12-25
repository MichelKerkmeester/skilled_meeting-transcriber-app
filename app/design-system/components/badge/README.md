#### Badge

A small label that names a status, a source or a tag beside the content it describes. Tier 1, a single component. Follows Untitled UI's Badge (`base/badges`) for its anatomy and its rule that status reads in words, and keeps the app's one size and rationed hues rather than Untitled UI's sizes and twelve colours.

**Anatomy.** Three slots in drawing order. The container is a tag with the `cornerSmall` radius, 6pt of padding at the sides and 2pt above and below. The optional leading status dot is a 6 point circle that carries the live state. The optional leading icon is a Phosphor glyph at `glyphSmall` (14 points) through `TranscriberStoredIcon`. The label is one line of Inter 11 medium, with tabular digits only when `tabularDigits: true` is passed, or the monospaced face for a short identifier read as a token, such as a device name. A neutral label truncates at its tail once its column runs out. A status tone keeps its whole label so a row never collapses it to an ellipsis. Every badge in the app, including `TranscriberUpdateBadge` and `NewFeatureBadge`, uses this 6 point rounded tag and never a capsule.

**Variants and sizes.** One axis, `tone`, with the six values of `TranscriberStatusTone`, which a notice reads too. Each tone draws its text role on `statusFill`, a 12 percent tint of the same hue, so a badge keeps its contrast on its own fill:

- `accent`: `accentText` on `accent`.
- `success`: `successText` on `success`.
- `info`: `info` on its own blue.
- `warning`: `warningText` on `transcribing`, the amber.
- `destructive`: `destructiveText` on `recording`, the coral.
- `neutral`: `textPrimary` on `surfacePrimary`. A list row's tags take `textSecondary` instead, as Raycast's do.

`drawsFill` turns the pill off for an inline label that keeps the same padding and text slot. There is one size on purpose, so two badges side by side always weigh the same.

**States.** Rest only. A badge is not a control: it has no hover, pressed, focused, selected or disabled state. A clickable chip is a button instead (see Usage).

**Keyboard and accessibility.** No WAI-ARIA widget pattern: a badge is static content. It takes no focus and no key. VoiceOver reads the label as text in the element around it, and never reads the dot or the leading icon, which are hidden. So the label must say the state in words, and a tone is never the only carrier of meaning. A row that collects badges, such as a Menu panel row's capability tags, reads them as its hint.

**Usage.**

- Use it for a status (take the state's tone), a source or a tag (take `neutral`, because a hue there would read as a state).
- Use a filter chip, `.transcriber(.tinted, shape: .capsule)` when on and `.quiet` when off, for anything the reader clicks.
- Use the list row's dot accessory where a row has no room for a word, with its label for VoiceOver.
- Use the toolbar tab's badge for a count on a tab.

Swift: `TranscriberBadge(text:tone:monospaced:symbol:dot:drawsFill:tabularDigits:minimumHeight:neutralInk:)` in `design-system/atoms/badge.swift`.

---

## Gallery

![Badge gallery](../../../assets/screenshots/components/dark/badge.png)

## Source

- [`badge.swift`](../../../native/sources/native-app/design-system/atoms/badge.swift)
