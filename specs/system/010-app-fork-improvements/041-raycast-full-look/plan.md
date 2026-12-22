---
title: "Implementation Plan: Phase 41: raycast-full-look"
description: "How Skilled Transcriber's Dark appearance moves the rest of the way to Raycast: tests for the preset migration and the sidebar edge written first, the accent and semantic roles moved to the Raycast palette, Inter bundled, the sidebar pinned, then records, screenshots, a layout proposal and the patch."
trigger_phrases:
  - "raycast full look plan"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 41: raycast-full-look

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift, SwiftUI and AppKit on macOS, Swift Testing, Python for contrast and anchor checks |
| **Clone** | `~/transcriber-recovery/041`, a clone of main at `250fa18`, local branch `work-041`; `~/transcriber-recovery/041-red` holds the tests-first copy |
| **Cache** | `~/Library/Caches/transcriber-fork-recovery-041`, an APFS copy of the 039 cache with its module caches removed |
| **Work folder** | `~/transcriber-recovery/041-work`: `bin/gate.sh`, `bin/render.sh`, `bin/dispatch.sh`, `bin/docchecks.sh`, `bin/repoint.py`, `contrast.py`, briefs, worker logs, gate logs, renders |
| **Testing** | The gate (`TEST_FILTERS` of `scripts/fork.sh`), `fork.sh build`, the catalog, playbook and convention checkers, the screenshot render |

### Overview
The accent role keeps its machinery but has one value, Mist, so every place that drew blue now draws gray or white without touching each call site. The semantic roles take Raycast's coral and supporting washes plus one extension amber. The config drops its accent key, and the decoder ignores it in old files. Inter replaces Nunito Sans behind `AppFonts`, and SwiftUI builds its fonts from the same AppKit faces. The sidebar leaves the split view for a pinned column.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] Baseline gate recorded in the clone: 1958 tests in 167 suites
- [x] Raycast `DESIGN.md` read in full; every new pair computed in `041-work/contrast.py`
- [x] Inter 4.1 release downloaded and its PostScript names read

### Definition of Done
- [x] The new suite and the sidebar test fail on the old source and pass after
- [x] The gate passes twice; `fork.sh build` prints `ok`
- [x] Checkers at the baseline
- [x] Dark screenshot set redrawn and reviewed
- [x] `scratch/041.patch` applies to `250fa18`
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

- `TranscriberTheme`: `defaultAccentHex` is Mist; `accentPalette` is one fixed palette; `onAccentHex` is Iron; `toggleAccentHex` is Ash; the override and its parsing are gone. Semantic roles: `recording`, `destructiveText` coral; `transcribing`, `warningText` amber; `success`, `successText` green; `info` blue; `joinAction` Mist. `unscaledFont` builds from `AppFonts` and caps weight at semibold.
- `AppFonts`: registers six Inter faces and adds tabular figures to every face it returns.
- `AppConfig`: `recordingColorHex` and its key are removed; old files decode because unknown keys are ignored.
- `DashboardContentLayout`: an `HStack` with the sidebar column framed at its width, leading-aligned and clipped, then a one point hairline, instead of an `HSplitView`.
- `mapping.md`: the role map grows to 22 roles; section 4 is the color ledger; section 5 the type scale; the rule ledger is updated.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

### Phase 1: Baseline and tests first
Clone, cache, baseline gate. Write `TranscriberNeutralAccentTests` and the sidebar edge test; run them on the old source and record the failures.

### Phase 2: Implementation
Theme and palette, preset removal, hues on controls, Inter, the sidebar column, the role map and ledger, then docs. One worker updates the design reference page.

### Phase 3: Verify and hand back
Gate, render and review, fixes from the review, gate twice, build, checkers, layout proposal, packet docs, patch with `git apply --check`.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

- `TranscriberNeutralAccentTests`: seven old accent values decode, keep other settings and write back without the key; an old file loads and saves through `ConfigStore`; no accent setting exists and applying one writes nothing; the accent roles are gray with readable labels; a switch that is on reads against its track and knob.
- `TranscriberModeStyleTests` pins 22 roles to the map; `TranscriberColorRolesTests` checks every new pair; typography and metrics tests pin Inter and the scale.
- `WindowAppearanceTests` checks the sidebar column's leading edge and the detail edge across window widths, zoom widths, collapse and content wider than the column.
- The full gate, twice, with a name comparison against the baseline.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

- One worker: DeepSeek V4.1 Flash at max thinking through cli-pi on OpenScale, through the slot lock, with the default route on `en0` (no VPN).
- Inter 4.1 (`Inter-4.1.zip`, SHA-256 `9883fdd4...b11e`).
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

Nothing is applied to main. If the patch is applied and must be undone, `git apply -R scratch/041.patch` restores the tree, including the Nunito Sans faces; installing an earlier build restores the app. An older build reading a newer config falls back to its default accent, since the key is absent.
<!-- /ANCHOR:rollback -->
