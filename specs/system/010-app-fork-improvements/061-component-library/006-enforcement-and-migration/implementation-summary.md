---
title: "Implementation Summary"
description: "DesignSystemConventionTests with raw-value and look-alike rules, the ratchet baseline swept to zero across every main-window file in the z061 lane, and the SwiftPM target decision record."
trigger_phrases:
  - "006-enforcement-and-migration implementation summary"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/061-component-library/006-enforcement-and-migration"
    last_updated_at: "2026-12-19T08:00:00Z"
    last_updated_by: "worker"
    recent_action: "Closed phase 006 in the z061 lane after the raw-literal sweep and pixel comparison"
    next_safe_action: "Operator runs the manual and VoiceOver checks in the running app"
    blockers: []
    key_files:
      - "decision-record.md"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "z061-close"
      parent_session_id: null
    completion_pct: 100
    open_questions: []
    answered_questions:
      - "Keep the ratchet for all rules, because a zero row already fails on any new literal"
---
<!-- SPECKIT_TEMPLATE_SOURCE: impl-summary-core | v2.4 -->
# Implementation Summary

<!-- SPECKIT_LEVEL: 1 -->

---

<!-- ANCHOR:metadata -->
## Metadata

| Field | Value |
|-------|-------|
| **Spec Folder** | 006-enforcement-and-migration |
| **Completed** | 2026-12-19 |
| **Level** | 1 |
| **Status** | Done: closed on 2026-12-19 in the z061 lane, manual checks in the running app deferred to the operator |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:what-built -->
## What Was Built

Commit `d610f146` adds `DesignSystemConventionTests` with raw font, radius, padding, spacing and color rules over the main-window sources, a fresh `design-system-baseline.tsv`, look-alike badge and card recipe rules, private style detection, a plain-button allowlist with a reason per file, and a printed rule and allowlist report. The rebased baseline started at 1151 raw font, radius, padding, spacing and color literals (font 276, radius 56, padding 346, spacing 380, color 93) plus 75 plain buttons across 42 allowlisted files and 24 dividers, below the 1308 capture after the atom, molecule, organism and card migrations and the rebased integration files. `006-enforcement-and-migration/decision-record.md` records the default pending operator: keep the layer inside the app target, with the research reasons and revisit trigger, and records the ratchet decision in Q002.

The five z061 batches moved every counted main-window literal onto design-system token roles that resolve to the same value and zoom behavior. The baseline Totals line now reads `font 0, radius 0, padding 0, spacing 0, color 0 = 0 raw literals, plain 75, divider 24`. The plain-button allowlist and raw dividers stay at their recorded baseline rows.

The close pass added `TranscriberTheme.appKitWhite` (`NSColor.white`), `TranscriberTheme.appKitBlack` (`NSColor.black`) and `TranscriberTheme.suggestionProgressBar` (`NSColor(red: 0.24, green: 0.56, blue: 1.0, alpha: 1.0)`) so AppKit's generic gray and float colors used before the sweep resolve to the same rendered bytes. The notice, dismiss button, dictionary suggestion prompt, feedback capture, meeting exporter and status bar call sites use those roles.
<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:how-delivered -->
## How It Was Delivered

Committed locally as `d610f146`. `DesignSystemConventionTests` passed 7 tests in 1 suite and the planted cornerRadius 9, badge recipe and card recipe checks failed as expected before removal. The full build, gate runs, render comparison and validator results are recorded in `c061-summary.md`.

Rebased onto the integration head `c65d86fb` in the `rc061` lane as `6bee88a1` (original `d610f146`). The rebased head `fdbea13d6392813de8d958807e58a3b4b32e6a7d` is the evidence head for the build, the preview build gate, both gate runs (3234 tests in 298 suites, zero failures), the 252-picture render set and strict validation.

The z061 lane closed the sweep at evidence head `a40d22ebdb37eea69f9a9de6826b3a1d2c5ac44e`. The build printed its `ok` line, both saved gate runs passed 3225 tests in 299 suites with zero failures, and `DesignSystemConventionTests` reported `font: current=0 baseline=0`, `radius: current=0 baseline=0`, `padding: current=0 baseline=0`, `spacing: current=0 baseline=0` and `color: current=0 baseline=0`. The AFTER render set compared with the before set by decoded pixels has 143 identical pictures and 109 differing pictures. The four notice card pictures differed by one level on their layer border because `NSColor.white` and the sRGB hex role use different color spaces, a code mismatch fixed with `TranscriberTheme.appKitWhite` and re-rendered back to the before pixels (`probe-11`). The remaining 109 differences are not token mismatches: 7 move between renders of the same head (the six chat window pictures show the capture clock and `23-about-full` shows the temporary home path) and 102 are display-profile drift on icon antialias edges and the onboarding folder icon, proven by rendering the pre-sweep source under the same environment (`probe-9`, `probe-10`), which reproduces the render-after pixels. Excluding those proven movers and drift, the token pixel diff is empty. The convention checker ends `violations=0`, and `validate.sh --strict --no-recursive` prints `RESULT: PASSED` for this packet and its parent. Later records commits touch only spec documents.
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:decisions -->
## Key Decisions

| Decision | Why |
|----------|-----|
| Ratchet baseline refreshed from the current tree | Counts may fall but never rise, and adding one raw literal fails the suite |
| Look-alike badge and card recipes are hard failures | The migrations removed the old look-alikes and a planted recipe must fail |
| Keep the layer in the app target as the default pending operator | `research.md` section 6 gives the reasons, and a separate SwiftPM target is a revisit trigger, not a blocker |
| Keep the ratchet form for all rules | A zero baseline row already fails on any new literal, so no separate hard-fail switch is added (`decision-record.md` Q002) |
| Keep AppKit's generic gray white and black as their own roles | `NSColor.white` and `NSColor.black` convert in generic gray while `nsHex` is sRGB, so sharing one role shifted layer borders and tints by one level |
<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:verification -->
## Verification

| Check | Result |
|-------|--------|
| `DesignSystemConventionTests` raw-value rules | Both gate runs report `font: current=0 baseline=0`, `radius: current=0 baseline=0`, `padding: current=0 baseline=0`, `spacing: current=0 baseline=0` and `color: current=0 baseline=0` with `raw_totals=divider=24 plain=75` |
| Planted raw radius, badge recipe and card recipe | All three planted tests pass in both gate runs |
| Allowlist report | `allowlist_entries=42 allowlist_plain_files=42 plain_sites=75 stale=0`, every entry carries a reason |
| Baseline totals | `font 0, radius 0, padding 0, spacing 0, color 0 = 0 raw literals, plain 75, divider 24` |
| Build | `build-close.log` records the close head at the top, `RESULT: PASS`, `** BUILD SUCCEEDED **`, the fork `ok` line and `build exit=0` |
| Gate 1 | `gate-close-1.log`: `Test run with 3225 tests in 299 suites passed`, `gate exit=0` |
| Gate 2 | `gate-close-2.log`: `Test run with 3225 tests in 299 suites passed`, `gate exit=0` |
| Render pixel comparison | `compare_renders.py render-before render-after`: 252 common pictures, 143 pixel-identical, 109 differing after the notice fix, 0 missing, 0 extra. The 4 notice pictures were restored by `TranscriberTheme.appKitWhite` and verified in `probe-11`. The 7 moving pictures and 102 display-profile drift pictures reproduce from the pre-sweep source under the current environment (`probe-9`, `probe-10`) |
| Convention checker | `python3 -I app/fork/convention_check.py app` ends `files=1119 skipped=12` and `violations=0` |
| Strict validators | `validate.sh --strict --no-recursive` prints `RESULT: PASSED` for 061 and each of 001 to 006 with `Errors: 0 Warnings: 0` |
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:limitations -->
## Known Limitations and Operator Items

The raw-literal sweep to zero outside the plain-button allowlist and the divider baseline is complete. Manual and VoiceOver checks in the running app stay operator items and are not ticked: review the sweep renders in the running app, check keyboard focus, hit targets and VoiceOver labels on the migrated screens, open the debug Components screen in a debug build, and confirm the SwiftPM app-target default recorded in `decision-record.md` Q001. The plain-button allowlist holds 75 sites across 42 files and 24 raw dividers stay in the baseline.
<!-- /ANCHOR:limitations -->
