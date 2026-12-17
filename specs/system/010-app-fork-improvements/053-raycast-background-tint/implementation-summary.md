---
title: "Implementation Summary"
description: "The whole surface ladder moved from Raycast's blue near-black to a warm off-black a little darker than #141110, handed back as a patch on b659f56: seven surface tokens, hard-coded panel blacks routed to them, the mapping and Style Reference extension, two tests and 113 redrawn pictures."
trigger_phrases:
  - "raycast background tint implementation summary"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/053-raycast-background-tint"
    last_updated_at: "2026-12-12T18:20:00Z"
    last_updated_by: "claude-opus"
    recent_action: "Patch on b659f56; gates, build, node-check seed OK and seed row recorded"
    next_safe_action: "Design review, then the orchestrator lands the patch"
    blockers: []
    key_files:
      - "muesli-app/native/muesli-native/sources/muesli-native-app/muesli-theme.swift"
      - "muesli-app/design-system/styles/mapping.md"
      - "muesli-app/design-system/styles/raycast/DESIGN.md"
      - "muesli-app/native/muesli-native/sources/muesli-native-app/floating-indicator-controller.swift"
    completion_pct: 95
    open_questions: []
    answered_questions:
      - "No text gray needed a lift: tertiary reads 4.62:1 on the new selected row"
---
<!-- SPECKIT_TEMPLATE_SOURCE: impl-summary-core | v2.4 -->
# Implementation Summary

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## Metadata

| Field | Value |
|-------|-------|
| **Spec Folder** | 053-raycast-background-tint |
| **Completed** | 2026-12-12 |
| **Level** | 2 |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:what-built -->
## What Was Built

**The ladder.** Sidebar `#0D0B0A`, page `#110F0D`, raised `#1A1715` (action bar, panels, scope chips, input wells, floating composer), hover `#1E1B18`, chip fill `#221E1B`, selected row `#282421`, list hairline `#262220`. Hover stays halfway between raised and chip fill, as it was. The list hairline used to share the chip fill and now has its own value. `surfaceBorder` stays white at 0.19, which now reads `#3E3D3B` over the page.

**Contrast.** No text color moved. Lowest ratios on the six surfaces: white 15.39, secondary `#B4B4B5` 7.43, Ash `#9C9C9D` 5.61, tertiary `#8C8D8D` 4.62 (on the selected row; it was 4.55). Accent Mist on its tints 6.53, coral on the surfaces and red tints 4.90, the field edge 3.30. Secondary stays 1.61 times tertiary.

**Windows and panels.** The main and history windows already read `backgroundDeepNSColor`, and the floating composer paints `backgroundRaised`. Every sheet now paints the page step at its root: seven that painted none (formatting template, chat scope picker, Time Turner settings and setup, screen source picker, new contact, recap history preview) gained `backgroundBase`, as did the Vidshot captures window and the screen source picker window. The Insights share sheet keeps its material behind the exported card. Hard-coded blacks now read the tokens: the onboarding window (`backgroundRaisedNSColor`, new), the meeting notification and dictionary suggestion cards and the Cotypist and accessibility guides (raised at their old opacities), and the floating indicator tints (chip fill, and raised for the hover handle). The computer-use question card and the Vidshot capture pill stay black under the notch and take the raised step when they float.

**Records.** `mapping.md` role map (now with `listHairline`, Slate and Iron, which `MuesliModeStyleTests` checks), sources, ledger rows, the card and selected-row rows, and a contrast table worded to the surfaces measured; a warm ladder table at the end of the Muesli extension in `DESIGN.md`; the swatch page; the theme playbook says warm off-black; `muesli-app/AGENTS.md` gives the new hairline value. Three catalog anchors moved one line with the source.
<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:how-delivered -->
## How It Was Delivered

Built by hand in the clone at `e04239f`, no worker agents. Values come from the operator's starting ladder. `W/tools/contrast.py` reproduces the old ledger numbers exactly before measuring the new ladder. The before set came from the clean base and the after set from the final tree. Six screens were set side by side and viewed, and surface pixels were sampled from the after set.
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:decisions -->
## Key Decisions

| Decision | Why |
|----------|-----|
| No text gray lifted | Every role already clears 4.5:1 on the new selected row, which is darker in luminance than the old one |
| Slate `#2F3031` and Iron `#454647` stay neutral | They are edges and fills on Mist, not ladder surfaces, and the brief kept the change to the tint |
| The notch, its previews, the Insights share card and the feedback capture renderer keep their blacks | The notch must merge with the black hardware cutout, and the other two draw exported images with their own palette. Floating cards that can also sit under the notch switch on a notch flag |
| System popovers untouched | They draw the macOS popover material, never a theme hex, and their chrome cannot be checked without a real-screen capture |
<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:verification -->
## Verification

| Check | Result |
|-------|--------|
| Gate 1 (final tree) | `~/muesli-recovery/053-work/loop/gate1.log`: 2112 tests in 194 suites, 52 issues in seven timing suites at load about 37; `gate1-flakes.log` reruns each failed suite on its own: `gate exit=0 seconds=122`. Computer use settings needed a second per-suite rerun; it fails the same way on clean `e04239f` under load |
| Gate 2 (final tree) | `~/muesli-recovery/053-work/loop/gate2.log`: 2110 tests in 194 suites, 52 issues in the same seven suites; `gate2-flakes.log`: `gate exit=0 seconds=112`, every failed suite passed |
| Build | `ok    .../muesli-fork-recovery-053/stage/Muesli.app: signature, com.muesli.app, no update feed, LocalVQE, fork settings, fork markers, Shortcuts metadata`, built after the last Swift edit |
| Checkers | anchors 42, playbook 0, convention 21 and 0, as at `e04239f` |
| Screenshot set | 113 changed pictures copied, `23-about-full` left out; index sizes and contact sheet captions fixed; `check_set.py`: 117 pictures, `RESULT: PASS` |
| Patch | Against nested main `b659f56`: every file diffed from the clone at `e04239f` except the changelog, whose hunk is made on main's version; `git apply --cached --check` on a temp index of main: exit 0, 147 files |
| Loop | `node-check.sh seed 053`: `OK: seed design for 053 is built, gated twice and applies to main`; seed row recorded `verified` |
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

1. The list hairline renders as `#252220`, one red step under `#262220`, in the harness pictures; the other surfaces render exactly. Probably rounding in the render's color conversion; not confirmed.
2. System popovers keep the macOS material.
3. `23-about-full` was not copied: it is nondeterministic.
4. Six pictures did not change: the notch instruction pair, the Quill answer and the three feedback pills.
<!-- /ANCHOR:limitations -->
