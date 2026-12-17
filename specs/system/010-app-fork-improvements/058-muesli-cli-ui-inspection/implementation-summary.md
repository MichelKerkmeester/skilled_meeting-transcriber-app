---
title: "Implementation Summary"
description: "muesli-cli ui: the running Muesli snapshots, describes and drives its own windows on request, off by default, over the existing notice channel, handed back as a patch on d81a564."
trigger_phrases:
  - "muesli cli ui inspection implementation summary"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/058-muesli-cli-ui-inspection"
    last_updated_at: "2026-12-12T20:30:00Z"
    last_updated_by: "claude-opus"
    recent_action: "ui command group built, rebased to d81a564, gates, build and patch check done"
    next_safe_action: "Coordinator lands the patch, then an operator runs MUE-270 against a dev lane"
    blockers: []
    key_files:
      - "muesli-app/native/muesli-native/sources/muesli-cli/ui-command.swift"
      - "muesli-app/native/muesli-native/sources/muesli-core/ui-inspection.swift"
      - "muesli-app/native/muesli-native/sources/muesli-native-app/ui-inspection-server.swift"
    completion_pct: 95
    open_questions:
      - "Should a Settings > Experimental toggle replace the defaults key?"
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
| **Spec Folder** | 058-muesli-cli-ui-inspection |
| **Completed** | 2026-12-12, for the hand-back; review and landing are the coordinator's |
| **Level** | 2 |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:what-built -->
## What Was Built

### Phase 58: muesli-cli-ui-inspection

`muesli-cli ui` has seven commands: `snapshot --out <file.png>`, `tree`, `focus`, `key <combo>`, `click (--id | --label | --point x,y)`, `navigate <screen>` and `windows`, each with `--json`, `--timeout` and `--app <bundle-id>`. The command posts the distributed notice `com.muesli.uiInspection.request` for immediate delivery, the channel the dictionary and speaker commands use, and waits for `reply.json` in a private `muesli-ui-` folder it deletes afterwards. No port opens.

The app answers in process: a snapshot draws the window's frame view, title bar included, with `cacheDisplay` at the backing scale; the tree is read in process with frames in points from the window's top-left corner; focus reports the responder, a field editor, whether AppKit draws a ring and the deepest focused element; keys and clicks are posted to the app's own queue after it comes to the front, and a press by identifier or label uses the accessibility press action. It is off unless Muesli launched with `MUESLI_UI_INSPECTION=1` or the default `MuesliUIInspection`; while off it answers `ui_inspection_disabled` after half a second and touches no window.

### Shared files touched (additive)
`app-delegate.swift` (one line), `muesli-cli.swift` (subcommand and spec entries on existing lines), `scripts/fork.sh` (one suite), `features.tsv`, `markers.json`, `fork-delta.txt`, five app-delegate anchors moved by one line, both catalogs and playbooks, `references/cli-capabilities.md`, the CLI README, app README, ARCHITECTURE, root README counts, user guide and both changelogs.
### Review round 1
`--window key` falls back to the main window while Muesli is inactive; `key` and a click by point send nothing and fail with `ui_failed` when the window does not become key; a press by id or label replies first and presses right after; snapshots are created 0600 without following a link; examples use `$TMPDIR`. `UIInspectionTests` now has 18 tests.
<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:how-delivered -->
## How It Was Delivered

Built at `40385e5`, rebased by three-way apply to `85782c0` and then `d81a564` as main moved. See Verification below.
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:verification -->
## Verification

| Check | Result |
|-------|--------|
| Baseline (`W/gate-base.log`, `85782c0`, same code as `d81a564`) | `Test run with 2099 tests in 194 suites failed after 118.586 seconds with 3 issues.` All three in MeetingHookRunner, a known load flake |
| Round 1 gates (`W/loop/r1-gate1.log`, `r1-gate2.log`) | `Test run with 2117 tests in 195 suites` twice, failing only in load-flake suites that pass in the paired -flakes logs (142 tests in 4 suites; 72 tests in 3 suites) |
| Gate 1 (`W/loop/gate1.log`) | `Test run with 2115 tests in 195 suites failed after 376.669 seconds with 19 issues.` in 7 load-flake suites, all passing alone in `loop/gate1-flakes.log` (190 tests in 7 suites passed) |
| Gate 2 (`W/loop/gate2.log`) | `Test run with 2115 tests in 195 suites failed after 98.263 seconds with 7 issues.` in 3 load-flake suites, all passing alone in `loop/gate2-flakes.log` (72 tests in 3 suites passed) |
| Delta | +16 tests and +1 suite (`UIInspectionTests`) |
| Build (`W/build.log`) | `ok    .../muesli-fork-recovery-058/stage/Muesli.app: signature, com.muesli.app, no update feed, LocalVQE, fork settings, fork markers, Shortcuts metadata` |
| Mutants | gate ignored: 5 issues; reply overwrite: 2 issues |
| Checkers | anchors 41 (same findings as the base), playbook `scenarios=270 entries=270 violations=0`, convention `violations=0`; sk-doc playbook validator PASS (app 270, skill 28) |
| Patch | `git apply --check` on a clean `d81a564` exits 0; 30 files |
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:decisions -->
## Key Decisions

| Decision | Why |
|----------|-----|
| `cacheDisplay` of the frame view, not `CGWindowListCreateImage` | No capture permission or picker at all, and the brief bars CGWindowList helpers |
| Reply in a private file, not in a notice | Every process of the user reads distributed notices, and a tree can name a meeting |
| Defaults key and environment variable, no Settings toggle | Leaves the Settings screens to their owners |
| Server started from the app delegate | One line there shifts five anchors; the controller would have shifted twenty-two |
<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

1. Not run against the installed app: launching Muesli is barred by the brief. MUE-270 and IMP-005 describe the live run.
2. A SwiftUI focus effect is not an AppKit ring, so `focusRingDrawn` cannot see it; a snapshot settles what is painted.
3. `logic_diff.py` reported `delta=changed` before this work too (149 unlisted files from earlier packets); the four new files are listed.
<!-- /ANCHOR:limitations -->
