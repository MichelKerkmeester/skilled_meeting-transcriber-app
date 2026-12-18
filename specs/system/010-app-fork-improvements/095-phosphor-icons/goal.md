---
title: "Goal: Phase 95: phosphor-icons"
description: "The durable directive this packet executes against and the criteria that decide when it is done."
trigger_phrases:
  - "packet goal"
  - "durable directive"
  - "completion criteria"
importance_tier: "important"
contextType: "planning"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/095-phosphor-icons"
    last_updated_at: "2026-12-18T02:45:00Z"
    last_updated_by: "q095-session"
    recent_action: "Authored the durable directive"
    next_safe_action: "Operator reviews q095, installs when idle, ticks scratch/manual.md"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "q095-2026-12-18"
      parent_session_id: null
    completion_pct: 90
    open_questions: []
    answered_questions: []
---
# Goal: Phase 95: phosphor-icons

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Move every changeable glyph in Skilled Transcriber to Phosphor SwiftUI vectors generated from a pinned `@phosphor-icons/core` 2.1.1 subset in the eight slices of `decision.md`: regenerate the inventory on the q095 clone, build the pinned subset, the generator, the licence notices and the glyph tokens, translate stored SF names at read time, route the shared renderers, move chat and the main window and the AppKit surfaces, remove Lucide, register the Icon and Stored icon components in the design system, and add the convention guard.

### Decisions

| ID | Decision |
|----|----------|
| D1 | Generated SwiftUI vectors from a pinned subset of `@phosphor-icons/core` 2.1.1, built by the existing generator in `ai-elements-swift` |
| D2 | Bold by default, Fill for state glyphs, Regular only at 24 points and up, and a frame 1.2 times the old SF size |
| D3 | The glyph tokens are `glyphSmall` 14, `glyphMedium` 16, `glyphLarge` 20 and `glyphDisplay` 32 with the fixed weights `glyphWeightLine`, `glyphWeightState` and `glyphWeightDisplay` |
| D4 | Keep the custom marks: Vidshot, Time Turner and Quill |
| D5 | The 17 weak matches get the nearest Phosphor glyph plus a small composed badge that keeps the meaning |
| D6 | System-owned art stays: the app icon, status bar mark, Cotypist template, App Shortcuts symbols, `apple.logo`, other apps' icons, brand logos and native controls |
| D7 | Stored SF names in templates, chat skills and `menu_bar_icon` translate on read with an SF fallback and stored data is never rewritten |
| D8 | Remove Lucide artwork, its licence and its notices when no Lucide path remains |
| D9 | Follow the tiered hybrid in the 107 architecture analysis and register every new or changed component in `app/design-system/components.json` with its tier and enum axes, with a README entry under the five headings |
| D10 | Work stays local on branch `q095` from the q087 head `7cdc8ff2`. No push and no install, because the operator may be recording |
<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [x] The pinned Phosphor subset, the generator, the 200 `AIIconName` cases, the AppKit image helper, the glyph tokens and the licence notices exist, proven by `IconGeometryTests`, `PhosphorIconTests`, `DesignTokenExportTests` and `AboutAcknowledgementsTests`
- [x] Stored SF names translate on read with an SF fallback, the shared renderers route through the translation, and the 17 weak matches compose their badges
- [x] Every changeable glyph on the chat, main window, AppKit and 088 to 093 surfaces is a Phosphor glyph and Lucide is removed
- [x] The design system registers Icon and Stored icon with README and HTML entries and the Icons section generated from the mapping
- [x] Build prints `ok`, two gate runs pass at or above 2928 tests, the checkers keep their baselines and `check_set.py` passes
- [x] `scripts/done-check.sh` fails only on the manual and VoiceOver rows
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:log -->
## 4. LOG

Everything below is volatile progress, not part of the directive.

| Item | State | Evidence |
|------|-------|----------|
| Code | Done | `feat(app)` commit on branch `q095` |
| Screenshots | Done | See `implementation-summary.md` |
| Build and gates | Done | See `implementation-summary.md` |
<!-- /ANCHOR:log -->
