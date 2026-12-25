#### Search highlight

The one search highlight of the app: a shared component and matching logic that marks every query match in a title, subtitle, excerpt, note, answer or block with the same foreground, weight and background. Tier 1, a single component. Follows Untitled UI's text highlight treatment and Raycast's search result tint, keeping the app's own neutral palette.

**Anatomy.** One `text` slot holding plain text or existing attributed content. `TranscriberSearchHighlightLogic` extracts terms, computes merged ranges, builds an attributed string and highlights attributed content. The view `TranscriberSearchHighlight` draws the styled text. A match draws `textPrimary` at medium weight on the `searchHighlight` background role.

**Variants and sizes.** No variant axis. Inputs are a plain query string, a list of terms, explicit match ranges or existing attributed content. The component inherits the caller's text size and role, unless the caller passes `font`, which then draws the whole line with its matches at medium weight. A term marks every place it stands, also inside a longer word, so a half typed word shows why its row is listed. Query extraction ignores words shorter than two characters. Explicit term lists and explicit ranges can still mark a one-character match. `wholeWords` in `ranges` and `attributed` keeps only words of their own, for a row whose match count was made word by word, so the marks and the count agree.

**States.** No interactive state. The highlight is applied to a search result while a query is active and is absent when the query is cleared or nothing matches. Selection plates, citation highlights and playback line tints are separate states and never use this component. Motion is none.

**Keyboard and accessibility.** Static text. It takes no focus and no key. VoiceOver reads the text as it would without the highlight, and the match count is announced separately by `TranscriberMatchCount` through the search bar's settled count. Meaning never rests on the tint alone because the query itself stays in the field.

**Usage.**

- Use `TranscriberSearchHighlight` or `TranscriberSearchHighlightLogic` for every search result, transcript find, notes search, chat find, settings and shortcuts search and activity match.
- Use `TranscriberMatchCount` for the one count wording: `1 match` and `N matches`.
- Never add a private tint helper, a private highlight function or a second background colour.
- Keep selection, citation and playback tints separate from search matches.

Swift: `TranscriberSearchHighlight` and `TranscriberSearchHighlightLogic` in `design-system/molecules/search-highlight.swift`.

---

## Gallery

![Search highlight gallery](../../../assets/screenshots/components/dark/search-highlight.png)

## Source

- [`search-highlight.swift`](../../../native/sources/native-app/design-system/molecules/search-highlight.swift)
