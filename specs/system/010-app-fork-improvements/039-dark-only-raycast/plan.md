---
title: "Implementation Plan: Phase 39: dark-only-raycast"
description: "How Skilled Transcriber becomes Dark-only and Raycast-faithful: tests for the config migration and the removed options written first, the theme rewritten as one fixed palette, the mode removed across sources and tests by workers, then records, screenshots and the patch."
trigger_phrases:
  - "dark only raycast plan"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 39: dark-only-raycast

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift, SwiftUI and AppKit on macOS, Swift Testing, Python for the contrast table and screenshot indexes |
| **Clone** | `~/transcriber-recovery/039`, a clone of main at `c0cfee8`, local branch `work-039` |
| **Cache** | `~/Library/Caches/transcriber-fork-recovery-039`, an APFS copy of the 038 cache with its module caches removed |
| **Work folder** | `~/transcriber-recovery/039-work`: `bin/gate.sh`, `bin/docchecks.sh`, `bin/render.sh`, `bin/dispatch.sh`, briefs, worker logs, gate logs, `theme/` |
| **Testing** | The gate (`TEST_FILTERS` of `scripts/fork.sh`), `fork.sh build`, the catalog, playbook and convention checkers, the screenshot render |

### Overview
The theme becomes one fixed palette: every role is a single hex or a white ink at an alpha, so no color follows the system appearance. The config drops its three appearance keys and the decoder ignores them in old files. The Raycast reference is read rule by rule; each rule that maps onto a shared token or component is applied there once, so every screen follows.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] Baseline gate and checkers recorded in the clone
- [x] Raycast `DESIGN.md` read in full; text hierarchy and contrast computed in `scratch/contrast.py`
- [x] OpenScale canary answered

### Definition of Done
- [x] The new suite fails on `c0cfee8` and passes after; mutants caught
- [x] The gate passes twice; `fork.sh build` prints `ok`
- [x] Checkers at the baseline or better
- [x] Dark screenshot set redrawn and reviewed against the Raycast preview
- [x] `scratch/039.patch` applies to main
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

- `TranscriberTheme`: `TranscriberThemeAppearance` and the adaptive color helpers are removed; each role is a fixed `Color`; `appKitAppearanceName` is `.darkAqua` and the app, the dashboard window and panels take it.
- `TranscriberAccentPalette`: one set of values per accent, derived over the six Dark surfaces.
- `AppConfig`: the three appearance keys are removed; `init(from:)` reads known keys only, so old files load; the synthesized encoder writes none of them.
- `TranscriberControlDepth`: `edge` swaps its black lip for a 1 point white top highlight; radii come from `cornerMedium` (8) and `cornerLarge` (16).
- `mapping.md`: a one-column role map between markers, read by `TranscriberModeStyleTests`, and the Raycast rule ledger.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

### Phase 1: Baseline, values, test first
Clone, gate, checkers. Compute the text hierarchy and border; write `mapping.md`. A worker writes `TranscriberDarkOnlyAppearanceTests` against the current API; it must fail on the old source.

### Phase 2: Theme and removal
Apply the prepared theme and palette by hand. One worker removes the mode from the sources and applies the Raycast component changes; another moves the existing tests to the Dark-only API. Then a docs worker updates the catalog, playbook, fork records, schema note and the HTML reference.

### Phase 3: Verify and hand back
Gate, mutants, gate twice, build, checkers, Dark-only render and review against the Raycast preview, screenshot indexes, history, packet docs, patch with `git apply --check` on main.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

- `TranscriberDarkOnlyAppearanceTests`: Light, System and Ultra Dark fixtures decode, keep other settings and write back without the keys; an old file loads through `ConfigStore`; no definition offers another appearance in manual or voice snapshots; applying a removed value leaves no key.
- `TranscriberModeStyleTests`: one-column map, every role resolves, 4.5:1 text, 3:1 edge, 6:1 accent text, adjacent text steps at least 1.6 times apart.
- Metrics and zoom tests pin the new radii and title weight. The full gate, twice, with a name comparison against the baseline.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

- Workers: DeepSeek V4.1 Flash at max thinking through cli-pi on OpenScale, two at a time through the slot lock; the canary answered in 7 s with the default route on `en0` (no VPN).
- The Raycast bundle in the Skilled design library.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

Nothing is applied to main. If the patch is applied and must be undone, `git apply -R scratch/039.patch` restores the tree, including the deleted folders; installing an earlier build restores the app, and an older build reads a newer config as Dark.
<!-- /ANCHOR:rollback -->
