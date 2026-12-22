---
title: "Implementation Plan: Phase 35: ui-build"
description: "How the two approved phase 033 plans are built: four gated phases in a scratch clone, DeepSeek workers in two lanes, test first for behavior, render checks for visual changes."
trigger_phrases:
  - "ui build plan"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 35: ui-build

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift, SwiftUI on macOS, Swift Testing |
| **Clone** | `~/transcriber-recovery/035` (integration), worker clones `035-wa` and `035-wb` |
| **Cache** | `~/Library/Caches/transcriber-fork-recovery-035` and one per worker clone |
| **Testing** | `035-work/bin/gate.sh` (the `TEST_FILTERS` of `scripts/fork.sh`), `fork.sh build`, the zoom page render harness |

### Overview
The integration clone takes worker commits lane by lane. Each phase is gated in the integration clone before the next phase's commits merge: the full gate twice, `fork.sh build` with its `ok` line, the doc checkers, and a checkpoint patch against the main repo HEAD in `scratch/`.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] Both plans approved with the operator's answers (`../033-ui-references/`)
- [x] Clone at `a46e415` with its own cache, baseline gate and checkers recorded
- [x] Dependencies identified, including the parallel 034 clone

### Definition of Done
- [x] The full gate passes twice and `names.sh` prints `missing: 0`
- [x] `fork.sh build` prints its `ok` line in the recovery cache
- [x] The checkers match the baseline and the patch applies to the main tree HEAD
- [x] Docs updated (spec, plan, tasks, implementation summary, acceptance criteria)
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

- Shared parts land where the theme and control styles live: `TranscriberEmptyState` (new file), `PageHeader`, `transcriberPage()`, `transcriberField(...)`, `TranscriberBadge`, `transcriberCard(...)`, the `borderStrong` role and the named opacity set.
- Notes bundle: `showsMyNotes` threads through the static notes helpers of `MeetingDetailView`, so display, copy, edit, save and export agree; `MeetingRegenerateUndo` is a pure value type held in view state.
- Review tools: `TranscriptFind`, `TranscriptPlayback` and `MeetingSearchTarget` are pure helpers with tests; `MeetingPlaybackModel` (new file) owns the audio player so a transcript line can seek it.
- `UIPolishConventionTests` reads the main window sources and fails on a system button style, a raw accent glyph, an accent glow, a platform empty state, a selection weight change, raw state colors, a raw state hue or raw accent anywhere in a foreground call, text under 11 pt in any metrics form, a native rounded field, or a titled native field under the field style.
- `transcriberField(_:value:isFocused:...)` draws the placeholder in `textPlaceholder` and the resting value in SwiftUI, and shows the native text only while the field edits; `TranscriberFieldStyle` names both inks so a test can hold them apart.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

### Phase 1: Polish small fixes
C1, C3, C4, C6, C9, C10, C11, C12, C13, C14, C15, L2, L3, L6, K1, K2, K4, K6 (Insights), K7, K8.

### Phase 2: Notes bundle
N2 template menu with Regenerate, N1 My notes / AI notes switch, N5 undo for Regenerate.

### Phase 3: Capability top 10 and next in line
M1, M2, P1, T1, T2, S1, L1, T3, then M4 and C1 (Coming Up time until start) and the other score 2 items as time allows.

### Phase 4: Polish M items, then sweeps
L1 with L4, C5 with K9, C8 with C7, L7 with K6, C2, then L5 and K5.

### Phase 5: Verify and refine
Review the diff item by item against both plans, the operator answers and the design rules: color roles and contrast for the seven accents in Light, Dark and Ultra Dark, shared control styles and their states, the 28 pt target, the page frame, one weight per label and the 11 pt floor. Fix what fails test first, check visual fixes in renders, and build the field style again with a placeholder role.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

| Test Type | Scope | Tools |
|-----------|-------|-------|
| Unit, test first | Pure helpers behind each behavior change | Swift Testing suites added to `TEST_FILTERS` |
| Convention | Main window sources | `UIPolishConventionTests` |
| Mutant | One named mutant per new suite, run against the integration clone | `gate.sh` with a filter |
| Render | Main pages at 100 percent, Light and Dark, and Ultra Dark in phase 5 | The zoom page render harness, outside the source tree |
| Contrast | Every role pair the build relies on, for the seven accents and three themes | A scratch script that reproduces the palette derivation, cross-checked against rendered glyph pixels |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|------------|------|--------|-------------------|
| Recovery cache `~/Library/Caches/transcriber-fork-recovery-035` | Internal | Green | No gate or build outside the main cache |
| Render harness `035-work/bin/render-harness.swift` | Internal | Green | Visual changes go unchecked |
| DeepSeek workers on OpenScale, shared two-slot lock | External | Green for phases 1 and 2, opencode-go route from phase 3 | Bulk edits fall back to a second route |
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN
Nothing lands in the main tree. Rollback is not applying `scratch/035.patch`; a phase checkpoint patch rolls the clone back to that phase.
<!-- /ANCHOR:rollback -->
