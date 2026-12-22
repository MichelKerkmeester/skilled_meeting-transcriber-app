---
title: "Implementation Plan: Phase 38: mode-restyle"
description: "How the three modes are restyled: a contrast-checked role map from three Style References, a pinning suite written first, the theme values changed after it fails, and the design system, records and screenshots following."
trigger_phrases:
  - "mode restyle plan"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 38: mode-restyle

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift, SwiftUI and AppKit on macOS, Swift Testing, Python for the contrast table |
| **Clone** | `~/transcriber-recovery/038`, a clone of main at `cb13941`, local branch `work-038` |
| **Cache** | `~/Library/Caches/transcriber-fork-recovery-038`, an APFS copy of the main cache with its module caches removed |
| **Work folder** | `~/transcriber-recovery/038-work`: `bin/gate.sh`, `bin/docchecks.sh`, `bin/render.sh`, briefs, worker logs, gate logs |
| **Testing** | The gate (`TEST_FILTERS` of `scripts/fork.sh`), `fork.sh build`, the catalog, playbook and convention checkers, the CI shard guard, the screenshot render |

### Overview
`scratch/contrast.py` ports the app's contrast and accent derivation and computes every pair for a candidate role map. The map takes each style's named tokens, a midpoint of two neighbouring tokens where Skilled Transcriber has a step the style lacks, and a minimal lift where a style value fails 4.5:1. The map lands in `design-system/styles/mapping.md`; a new suite reads it and fails on the old theme; then the theme takes the values.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] sk-design read: applying values to a product belongs to sk-code, not the Style Reference hub
- [x] sk-code read: Swift is an UNKNOWN surface, so the universal floor and the app's own conventions apply
- [x] Baseline gate, checkers and CI shard guard recorded in the clone

### Definition of Done
- [x] The new suite fails before the theme change and passes after it; two mutants caught
- [x] The gate passes twice with no baseline test missing; `fork.sh build` prints `ok`
- [x] Checkers at the baseline; the CI shard guard lists no new suite
- [x] Before and after screenshot sets exist and were compared with the Refero previews
- [x] `scratch/038.patch` applies to main
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

- `TranscriberTheme` keeps its roles. Light and Dark values stay `(dark:, light:)` hex pairs; the text roles move from an alpha ink to the same hex-pair form, because the styles give opaque text colors. Ultra Dark keeps its inline overrides with new values.
- `mapping.md` holds a role map between two marker comments. `TranscriberModeStyleTests` reads it from `#filePath`, resolves each role in each mode and compares, then checks contrast on the resolved surfaces.
- The default accents change through `defaultAccentLightHex` and `defaultAccentDarkHex`, so `TranscriberAccentPalette` derives accent text, labels and shades as before.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

### Phase 1: Baseline and map
Clone, gate, checkers, before render. Compute the role map and its contrast table; write `mapping.md` and copy the references.

### Phase 2: Test first
A worker writes the pinning suite and moves the color roles tests off hard-coded Ultra Dark surfaces. The two suites run on the old theme and fail.

### Phase 3: Theme and records
Apply the theme values; the suites pass; mutate one theme value and one map cell. Workers update the design reference, catalog, playbook and fork records; the README, `AGENTS.md` and history are edited by hand.

### Phase 4: Verify and hand back
Gate twice, build, checkers, after render and visual review, patch with `git apply --check` on main.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

- `TranscriberModeStyleTests`: the map names every role, the reader refuses a broken map, every role resolves to its cell in each mode, text 4.5:1 and field edge 3:1 on every surface, Ultra Dark accent text 6:1 on every surface and tint.
- `TranscriberColorRolesTests` keeps the accent derivation checks for every preset; its Ultra Dark surfaces now come from the theme.
- The full gate, twice, and a name comparison against the baseline.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

- Workers: DeepSeek V4.1 Flash at max thinking through cli-pi. OpenScale streams were cut by the VPN, so the three workers ran on the opencode-go route of the same model, as the operator's fallback rule says.
- The Skilled design library bundles for the three references.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

Nothing is applied to main. If the patch is applied and must be undone, `git apply -R scratch/038.patch` restores the tree; installing an earlier build restores the app.
<!-- /ANCHOR:rollback -->
