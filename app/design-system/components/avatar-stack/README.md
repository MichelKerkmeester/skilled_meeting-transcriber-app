#### Avatar stack

The faces of a meeting's people on its row: up to three overlapping initials avatars and a +N count that collapses to the count alone under width pressure. Tier 1, a single component.

**Anatomy.** Two slots: up to three `avatar`s, each a Person card trigger in its `avatar` style (a 24 point `listIron` circle with the initials in 9 point `textPrimary`, ringed by a 1 point `backgroundBase` edge), drawn 4 points over the one before, and the optional `overflow` count, a 24 point `backgroundRaised` circle with "+2" in `metadata` `textSecondary`. The stack sits between a row's folder chip and its time.

**Variants and sizes.** One size, 24 points, through `MuesliBrowserMetrics.avatar`. The limit is three faces (`MuesliBrowserMetrics.avatarLimit`). The overflow shows only when a meeting has more than three people, from `MuesliAvatarStack.overflow(_:)`. Under width pressure `ViewThatFits` collapses the stack to one 24 point count carrying the meeting's total people, so the faces yield before the row title truncates. The decorative reading variant is the shared part `MuesliDecorativeAvatarStack` in `muesli-avatar-stack-reading.swift`: it takes names alone, draws the same overlapping initials on the shared metrics with a `backgroundRaised` ring and no triggers or count, and hides itself from accessibility, for a static card that names the people beside it.

**States.** An avatar's ring turns `borderStrong` under the pointer and takes the 2 point `accentText` focus ring (`MuesliTheme.focusRingWidth`) while its card is open. The count has no hover state of its own and shows the hidden names as a tooltip. The stack never takes a selected or disabled state.

**Keyboard and accessibility.** No widget pattern of its own: each avatar is a button that VoiceOver names "Open Avatar Quinn in People", with a "Show person card" action. The count reads "2 more people" while faces show and the count-only chip reads "3 people", each naming the hidden people in its tooltip. Control-Command-P on a focused row opens the first avatar's card. A person is never told apart by the avatar colour, which is the same neutral for everyone.

**Usage.**

- Use it on a meeting row with room for faces, in the last column, List and Icons views.
- Leave it off a compact row in an earlier column.
- Use the Person card chip style where the names should read, such as the preview pane.
- Use the decorative reading variant inside a static card that already names its people, such as the Sample notes preview.

Swift: `MuesliAvatarStack(links:meetingID:)` in `muesli-person-card.swift` and `MuesliDecorativeAvatarStack(names:)` in `muesli-avatar-stack-reading.swift`. Shared metrics live in `muesli-browser-metrics.swift`.

---

## Gallery

![Avatar stack gallery](../../../assets/screenshots/components/dark/avatar-stack.png)

## Source

- [`muesli-person-card.swift`](../../../muesli-native/sources/muesli-native-app/design-system/organisms/muesli-person-card.swift)
- [`muesli-avatar-stack-reading.swift`](../../../muesli-native/sources/muesli-native-app/design-system/molecules/muesli-avatar-stack-reading.swift)
- [`muesli-browser-metrics.swift`](../../../muesli-native/sources/muesli-native-app/design-system/molecules/muesli-browser-metrics.swift)
