---
title: "Implementation Summary"
description: "muesli is Dark-only: Light, Follow System and Ultra Dark are removed with their setting, config keys, branches and references, old configs load as Dark, and Dark follows the Raycast reference beyond its colors, handed back as a patch."
trigger_phrases:
  - "dark only raycast implementation summary"
  - "muesli dark only"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/039-dark-only-raycast"
    last_updated_at: "2026-12-11T13:20:05Z"
    last_updated_by: "claude-opus"
    recent_action: "Wrote scratch/039.patch (359 files), which applies to main"
    next_safe_action: "Operator applies the patch on main, commits, builds and installs"
    blockers: []
    key_files:
      - "muesli-app/native/muesli-native/sources/muesli-native-app/muesli-theme.swift"
      - "muesli-app/design-system/styles/mapping.md"
      - "muesli-app/native/muesli-native/tests/muesli-tests/muesli-dark-only-appearance-tests.swift"
    completion_pct: 100
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: impl-summary-core | v2.4 -->
# Implementation Summary

<!-- SPECKIT_LEVEL: 2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:metadata -->
## Metadata

| Field | Value |
|-------|-------|
| **Spec Folder** | 039-dark-only-raycast |
| **Completed** | 2026-12-11 |
| **Level** | 2 |
| **Built from** | main `c0cfee8`, in the clone `~/muesli-recovery/039` at `a32b405` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:what-built -->
## What Was Built

### Phase 39: dark-only-raycast

muesli draws one appearance, Dark. `AppAppearanceMode`, the `appearance` setting, its Settings row and sidebar switcher, the `dark_mode`, `follow_system_appearance` and `ultra_dark_appearance` config keys, the Ultra Dark flag, every Light and Ultra Dark token and branch, the Granola and Warp references and the Light and Ultra Dark screenshots are gone. A saved config that names a removed mode decodes without error, keeps every other setting and is written back without the keys; an older build reading a new config falls back to its own default, Dark. The app, the dashboard window and panels always take `.darkAqua`.

Dark follows the Raycast reference: text `#FFFFFF`, `#B4B4B5`, `#8C8D8D` (steps 2.07 and 1.61 times apart, from 2.20 and 1.21), the `#363739` hairline as `surfaceBorder`, buttons and fields at 8 points, cards at 16, badges as 6 point tags with white neutral text, a 1 point white top highlight on secondary and raised buttons instead of a black lip, and a semibold page title. `mapping.md` holds the role map and a 35-row rule ledger.

### Files Changed

| File | Action | Purpose |
|------|--------|---------|
| `muesli-theme.swift`, `muesli-accent-palette.swift` | Modified | One fixed palette; one accent derivation |
| `models.swift`, `muesli-settings-definitions.swift`, `muesli-controller.swift`, `recent-history-window-controller.swift` | Modified | Mode, setting and keys removed; always dark |
| `settings-view.swift`, `sidebar-view.swift`, `muesli-setting-control.swift` | Modified | Theme row, sidebar switcher and appearance grid removed |
| `muesli-control-styles.swift` and nine small sites | Modified | Raycast radii, badge, card, button highlight; Ultra Dark branches gone |
| `muesli-dark-only-appearance-tests.swift` | Created | Migration and removed-option suite |
| Eight Swift test files and the tests README | Modified | Dark-only API, one-column map, hierarchy test, new radii and title weight |
| `design-system/` | Modified, deleted | Mapping and ledger, README, HTML reference; Granola and Warp removed |
| Catalog, playbook, fork records, `database-schema.md`, `docs/typography.md`, `muesli-app/AGENTS.md`, history | Modified | Records; 53 line anchors repointed |
| `assets/screenshots/` | Modified, deleted | 91 Dark pictures redrawn, Light and Ultra Dark removed, indexes rewritten |
<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:how-delivered -->
## How It Was Delivered

Values, theme, palette and mapping were written by hand from `scratch/contrast.py`. Four DeepSeek V4.1 Flash max workers on OpenScale wrote the bulk, two at a time through the slot lock, with no VPN on the route: the test-first suite (A1), the source removal and Raycast component changes (B), the existing tests (A2) and the records (C). Hand fixes after review: two test contract errors and one false positive, the checker-invalid two-feature origin, 53 shifted catalog anchors and one comment the convention checker read as an issue id.
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:decisions -->
## Key Decisions

| Decision | Why |
|----------|-----|
| Remove the appearance setting rather than keep a one-choice picker | A single choice is noise; voice and CUA read the definitions, so nothing can offer a removed mode |
| Drop the three config keys and rely on the decoder ignoring unknown keys | Old files load unchanged; no migration code to keep |
| Default accent stays Electric Sky; presets unchanged | The accent marks state as well as actions; a neutral default would need the outlines Ultra Dark needed |
| Primary text Pure White, secondary lifted to `#B4B4B5` | The tertiary floor cannot drop below 4.5:1, so the upper steps moved to keep three distinct levels |
| Nunito Sans kept | Matches the website, is bundled and measured everywhere; colors and shapes carry the Raycast look |
| `dark-only-raycast` named from the dashboard window catalog entry | The checker allows one origin per entry; the dashboard window is the upstream entry this feature changed |
<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:verification -->
## Verification

| Check | Result |
|-------|--------|
| Test first | `4 tests in 1 suite failed ... with 35 issues` on the old source |
| Mutants | config key 10 issues, theme value 2, light choice 12, map cell 1; a one-step map change sits inside the one-step tolerance and was not caught |
| Gate, twice | `1958 tests in 167 suites passed` both runs; baseline `1961 tests in 166 suites`; 13 baseline names missing, all removed or renamed mode tests |
| Build | `ok ... signature, com.muesli.app, no update feed, LocalVQE, fork settings, fork markers, Shortcuts metadata` (staging only) |
| Checkers | anchors 1, playbook 0, convention 21 and 0, as at baseline |
| Screenshots | 91 drawn, 84 changed against the `c0cfee8` Dark set, `check_set.py` `RESULT: PASS` |
| Patch | `scratch/039.patch`, 359 files (1 added, 172 modified, 186 deleted), `git apply --check` on main exits 0 |
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

1. Not installed and not seen in the running app; the pictures come from the test host.
2. The patch deletes 186 tracked files; a mass-deletion push guard may need the operator's one-push override.
3. The Default accent stays blue against Raycast's neutral button rule, a judgment the operator can reverse in `mapping.md` and the theme.
<!-- /ANCHOR:limitations -->
