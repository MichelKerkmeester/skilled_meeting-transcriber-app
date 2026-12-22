---
title: "Decision: moving Skilled Transcriber's icons to Phosphor"
description: "The approved design for the Phosphor icon migration: generated SwiftUI vectors from a pinned @phosphor-icons/core 2.1.1 subset, Bold by default, Fill for state glyphs, Regular at 24 points and up, a 1.2 times frame, the glyph tokens, read-time translation, eight slices and the operator decisions."
trigger_phrases:
  - "phosphor icons decision"
  - "phosphor icon migration"
  - "phosphor icons plan"
  - "glyph tokens decision"
importance_tier: "important"
contextType: "planning"
---
# Decision: moving Skilled Transcriber's icons to Phosphor

The operator asked, on 2026-12-17: "I want to change all icons we use and replace them from icons from Phosphor Open Source Library". This packet is research and planning only. No app source changed.

## 1. Recommendation in one paragraph

Ship Phosphor as **generated SwiftUI vectors** from a pinned subset of `@phosphor-icons/core` 2.1.1. They are produced by the generator `ai-elements-swift` already uses for Lucide, and live in `ai-elements-swift` so chat and the rest of the app draw from one icon source. Use **Bold** as the default line weight, **Fill** for state glyphs and **Regular** only at display sizes of 24 pt and up. Draw each icon in a frame **1.2 times** the SF point size it replaces. Build it in eight slices, and **start only after the 088 to 093 chain has landed** on `main`.

## 2. Packaging

| Option | Verdict | Why |
| --- | --- | --- |
| Official `phosphor-icons/swift` package | Rejected | It ships all 9,108 image sets. The Regular weight alone compiles to 15.0 MB (measured), so all six come to about 90 MB, with no tree-shaking. It has no `NSImage` API, and a misspelled name fails at run time. |
| Curated SVG subset in an asset catalog | Fallback | About 2 MB (150 icons measured at 1.2 MB). `swift build` compiles it (measured), and it gives `NSImage(named:)` for free. Names are still strings that fail at run time. |
| **Generated vectors from a pinned subset** | **Chosen** | One pipeline already exists, is reviewed and is tested (`app/ai-elements-swift/scripts/generate_icons.py`, `ai-icon.swift`). Names are enum cases, so a typo fails the build. No resource bundle and no file lookup. The icons scale as vectors at every zoom step. The cost is a few hundred KB of path code (inferred, not measured). `app/AGENTS.md` already says to reuse `ai-elements-swift` for icons. |

How it is built:

1. Check the needed SVGs from the pinned `@phosphor-icons/core` 2.1.1 into `app/ai-elements-swift/upstream/phosphor/<weight>/`. That is the Bold and Fill files for the about 190 names in `mapping.tsv`, plus Regular for the display glyphs. These are MIT files, so they may sit in the public repository. Add a manifest with each file's SHA-256, as Lucide has.
2. Extend the generator so it fills Phosphor outlines instead of stroking them. It keeps failing on any SVG command it cannot convert.
3. `AIIconName` gains the Phosphor cases. `AIIcon` keeps its signature and picks the weight from a parameter that defaults to Bold.
4. AppKit sites use one cached helper that draws the `Path` into a template `NSImage` at a given size.

## 3. Weight: Bold

The app sets glyphs heavy today and its text in Inter. Measured (see `research/phosphor.md` section 5):

- In a frame that matches the SF glyph's visual size, Phosphor **Regular** strokes at 1.0 to 1.2 pt. That is lighter than Inter Regular's stem (1.14 pt at 13, 1.23 pt at 14) and clearly lighter than the SF medium glyphs the app draws now (1.38 to 1.75 pt).
- **Bold** strokes at 1.25 to 1.5 pt at the same sizes. That sits on Inter Medium's stem (1.40 pt at 13, 1.50 pt at 14), the weight of the selected sidebar row and the list titles, and on today's SF medium glyphs. 149 of the 160 weighted modifiers in the app are medium or heavier.
- At 12 pt in menus and the actions panel, Regular falls to 0.75 pt, a hairline on a dark surface. Bold keeps 1.25 pt.
- `mockups/weight-comparison.png` shows the sidebar in SF, Regular and Bold side by side. Bold keeps the sidebar's current density. Regular reads a step lighter than the labels beside it.

Two exceptions:

- **Fill** for every glyph whose SF form is `.fill` and means a state (play, pause, stop, record, checked, selected). `mapping.tsv` marks those rows.
- **Regular** for the 28 pt empty-state glyph (`TranscriberEmptyState`) and anything 24 pt or larger, where Bold would draw a 2.6 pt line heavier than the 20 pt title above it.

## 4. How the design system documents icons

These are new semantic roles in `TranscriberTheme`, recorded in `design-system/styles/mapping.md` section 8 and in `design-system/README.md`:

| Role | Value | Replaces | Use |
| --- | --- | --- | --- |
| `glyphSmall` | 14 | SF 11 to 12 pt, `iconSmall` | Menus, actions panel, list rows, badges |
| `glyphMedium` | 16 | SF 13 to 14 pt, `iconMedium` | Sidebar, toolbar buttons, fields |
| `glyphLarge` | 20 | SF 16 pt, `iconLarge` | Headers, chat header, sheet titles |
| `glyphDisplay` | 32 | SF 28 pt | Empty states |
| `glyphWeightLine` | Bold | `.medium` and `.semibold` symbol fonts | Default |
| `glyphWeightState` | Fill | `.fill` symbol variants | Active or selected state |
| `glyphWeightDisplay` | Regular | n/a | `glyphDisplay` only |

All four sizes go through `rem` like every other length. The old `iconSmall`, `iconMedium` and `iconLarge` stay until the last slice, then go. A glyph takes its colour from the text role of its row, as the ledger already says (`mapping.md`, "Icons follow the text step of the row they sit in"). It is decorative by default, so an icon-only button carries its own `accessibilityLabel`. The design reference page `design-system.html` gets an Icons section generated from `mapping.tsv`.

## 5. Migration plan in safe slices

Each slice is its own packet child, its own commit set and its own render diff. It re-takes the affected reference screenshots and updates the catalogs, playbooks, skill docs and the pending app changelog, per the fork's packet rule.

1. **Wait for the chain.** Start only after q093 has merged to `main`. Then rebase this plan's line numbers by rerunning `scripts/extract_symbols.py` and its classifier, and regenerate `mapping.tsv` and `research/inventory.md`.
2. **Foundation, no visible change.** The pinned SVG subset, the generator change, the new `AIIconName` cases, the `NSImage` helper, the `glyph*` tokens and the design-system docs. It also carries **the licence-notice change**:
   - add `resources/licenses/Phosphor-Icons-MIT.txt`, the verbatim pinned `LICENSE`, `Copyright (c) 2023 Phosphor Icons`
   - add a Phosphor entry in `about-acknowledgements.swift` next to the Lucide entry
   - add a Phosphor entry in `THIRD-PARTY-NOTICES` in the vendored-and-adapted section, naming the package, the version, the converter and the bundled licence
   - add a line in `app/NOTICE` and in `app/ai-elements-swift/NOTICE`

   Tests: geometry and coverage tests like the Lucide ones, plus one test that every Phosphor name in `mapping.tsv` resolves.
3. **Name translation.** One `SF → AIIconName` table built from `mapping.tsv`, used when rendering a stored name: template icons, chat skill icons and `menu_bar_icon`. Unknown names fall back to `Image(systemName:)`. Stored data is never rewritten. The menu bar choices stay template images at 18 pt.
4. **Shared renderers.** Route `TranscriberAction.symbol`, `TranscriberEmptyState(symbol:)`, `TranscriberTheme.menuLabelSymbol` and the sidebar item helpers through the translator. That one change moves every actions panel, context menu and the sidebar, which is most of the visible surface, with few files touched.
5. **Chat and AI elements.** Point the 25 drawn Lucide cases at Phosphor. Remove `upstream/lucide/`, the Lucide licence file and its notices in the same change if no Lucide path remains. Touches the chat views, so it waits for 091 and 092.
6. **Main window screens.** The meetings list, Today, the meeting page and player, Search, Insights, Time Turner, Terminal and Models, one screen per commit.
7. **Floating and AppKit surfaces.** The notch, floating indicators, the recording panel, notifications and the dictionary suggestion prompt, through the `NSImage` helper.
8. **The 088 to 093 surfaces and the guard.** Dictionary, People, Templates, Settings and onboarding come last. Then a `UIPolishConventionTests` rule bans `Image(systemName:)` outside an allowlist: App Shortcuts, `apple.logo` and the translator's fallback. Retire `iconSmall`, `iconMedium` and `iconLarge`.

Rollback: every slice reverts on its own. Slices 3 and 4 hold behind one switch until slice 8, so a bad render can return to SF Symbols in one line.

## 6. Avoiding conflicts with packets 088 to 093

- The chain runs one at a time in clones under `~/transcriber-recovery/land/q088` to `q093`. It touches the Dictionary, People, Templates, Chat and Settings views, which are exactly the files slices 5 and 8 change. On 2026-12-17 only `q088` exists, and it is not yet a git checkout. So the chain has not started landing.
- Nothing in this packet edits app source, so nothing conflicts today.
- Building starts after q093 is on `main`, from a fresh worktree of that commit, with the inventory regenerated first. A slice that would touch a file still open in a later packet waits for it.

## 7. Open choices for the operator

- **Weight:** Bold as above, or Regular for a lighter Raycast look. The mockups show both.
- **Custom marks:** keep `VidshotIcon`, `TimeTurnerIcon` and the Quill mark, or move them to Phosphor `scan`, `clock-counter-clockwise` and `pen-nib`.
- **Weak matches:** 17 rows in `mapping.tsv` say "weak", mostly SF badge variants such as `mic.badge.plus` and `waveform.badge.exclamationmark` that Phosphor lacks. Accept the nearest glyph, or compose a glyph with a small badge.

## Operator decision

Approved on 2026-12-17 through the review artifact: "Approve Bold (Recommended)". Bold is the default weight, Fill for state glyphs, Regular only at 24 pt and up. The build starts after the 088 to 093 chain lands.
Still open from section 7: custom marks (keep or move to Phosphor) and the 17 weak matches (nearest glyph or composed badge). Ask before the build starts.

Section 7 choices settled on 2026-12-17: custom marks "Keep custom marks (Recommended)", so VidshotIcon, TimeTurnerIcon and the Quill mark stay. Weak matches "Compose with a badge (Recommended)", so the 17 weak rows get the nearest Phosphor glyph plus a small composed badge that keeps today's meaning.
