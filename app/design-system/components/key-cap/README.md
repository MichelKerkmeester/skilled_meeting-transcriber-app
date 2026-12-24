#### Key cap

A drawn key that names a keyboard shortcut. Tier 1, a single component with three styles. Follows Raycast's key cap and Untitled UI's keyboard shortcut convention.

**Anatomy.** Slots are the `glyph` string, an optional `name` line under the glyph and an optional preview `width`. The inline cap sets the glyph in Inter 11 medium in `textPrimary` on `surfacePrimary` with the inset top highlight, a 4 point radius and an edge of `surfaceBorder` while enabled and `listBorder` when disabled. The chip cap sets the glyph in Inter 12 in `textPrimary` on `surfacePrimary` with a `surfaceBorder` hairline, 3 by 6 point padding and a 6 point radius. The preview cap is 56 points high with an 8 point radius, a 3 point bottom lip, an Inter 18 medium glyph over an Inter 11 medium name aligned top trailing, and takes a per-key width in unzoomed points that the view scales through `rem` alongside its height.

**Variants and sizes.** Axes `style` has `inline`, `preview` and `chip`, and `size` has `inline` and `prompt`. The inline cap is the compact metadata size used in bars and menus. The chip cap is the onboarding shortcut chip. The preview cap is the enlarged keyboard teaching cap, widths such as 76, 188, 76, 64 and 60 unzoomed points are passed per key. The prompt size is the taller raised cap with a two point lip, a `cornerSmall` radius and `callout` text, which sets a configured binding such as Right Option inside the hold-and-speak gesture sentence. `TranscriberShortcutHint` wraps the inline cap for a `TranscriberShortcut` model, reads the shortcut text once to VoiceOver and can space the glyphs for onboarding quick-reference caps.

**States.** Rest, chosen and pressed for the preview style. A chosen cap (`isChosen`) keeps its resting fill and takes a one point `accent` edge. A resting cap uses `surfacePrimary` fill, `surfaceBorder` edge and `textSecondary` glyph and name, with a lip of `surfaceBorder` while enabled and `listBorder` when disabled. A pressed cap uses `accent` fill and edge, `listAsh` lip and `onAccent` glyph and name. Inline and chip caps are static, not controls.

**Keyboard and accessibility.** No widget pattern, static content. `TranscriberKeyCap` lets its glyph be read as text, while `TranscriberShortcutHint` hides the glyph children and reads the full shortcut label once. The cap never handles the key it names, the panel or monitor does.

**Usage.**

- Use `TranscriberShortcutHint` when the shortcut is a `TranscriberShortcut`.
- Use `TranscriberKeyCap` with `style: .chip` for a chip cap such as a held dictation shortcut.
- Use `TranscriberKeyCap` with `style: .preview` for the onboarding keyboard preview and pass `isPressed` from the live key state.
- Use `TranscriberKeyCap` with `size: .prompt` for the raised binding cap inside a hold-and-speak sentence.
- Use a text hint without a cap for an inline sentence, not a fake cap.

Swift: `TranscriberKeyCap(glyph:name:width:style:isPressed:size:isChosen:)` and `TranscriberShortcutHint(shortcut:style:spaced:)` in `design-system/atoms/key-cap.swift`.

---

## Gallery

![Key cap gallery](../../../assets/screenshots/components/dark/key-cap.png)

## Source

- [`key-cap.swift`](../../../native/sources/native-app/design-system/atoms/key-cap.swift)
