---
title: "Goal: Phase 96: xcode-swiftui-previews"
description: "The durable directive this packet executes against and the criteria that decide when it is done."
trigger_phrases:
  - "packet goal"
  - "durable directive"
  - "completion criteria"
  - "goal binding"
importance_tier: "important"
contextType: "planning"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/096-xcode-swiftui-previews"
    last_updated_at: "2026-12-18T22:00:00Z"
    last_updated_by: "p096-worker"
    recent_action: "Closed the packet on branch p096"
    next_safe_action: "Operator runs the Xcode canvas check"
    blockers: []
    key_files:
      - "app/muesli-native/sources/muesli-native-app/sample-library.swift"
      - "scripts/fork.sh"
      - "references/user-guide.md"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "p096-2026-12-18"
      parent_session_id: null
    completion_pct: 100
    open_questions: []
    answered_questions: []
---
# Goal: Phase 96: xcode-swiftui-previews

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Let the operator preview the redesigned pages in Xcode's SwiftUI canvas, drawn from one debug-only invented library that the screenshot render tests also use, with a gate leg that keeps the previews compiling, `.swiftpm/` ignored and the one-time Xcode setup documented.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | Parked until 087 to 095 have landed. No task starts before that |
| D2 | One shared library in the app target behind `#if DEBUG`, moved from the test `Fixture`. No second fixture copy. The move lands alone and must render the screenshot reference pixel-identical |
| D3 | Previews for the sidebar, Meetings with folders, Dictionary, People, Templates, Chat and the Settings window, each at the end of its view file, each with its own controller. No page that reads the home folder is previewed unless the shared library injects that folder |
| D4 | The design-system anchor ids from the Onlook session are not part of this phase. They are their own tiny `docs(app)` change |
| D5 | The Onlook worktree is read only. Nothing is cherry-picked from it. Its `086` packet, `.swiftpm/` and `ws.json` are dropped |
| D6 | Done: `fork.sh build` prints `ok`, two gate runs pass with the preview leg, `convention_check.py` at baseline, `validate.sh --strict` prints `RESULT: PASSED`, commits carry `--signoff` and the Spec trailer. The canvas check is the operator's and may close as Deferred to the operator |
| D7 | No agent drives Xcode, CuaDriver or any visible screen |

<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [x] `sample-library.swift` holds the invented library, `Fixture` builds on it, and the reference renders show zero differing pixels across the move
- [x] Seven previews exist, each building its own controller, none reaching the Keychain, calendars, the real library or a home folder reader
- [x] `fork.sh previews` builds, `gate.sh` runs it and fails on a broken preview, and the warm time is stated
- [x] `.swiftpm/` is ignored and `references/user-guide.md` carries the six setup steps
- [x] `fork.sh build` prints `ok`, two gate runs pass and `validate.sh --strict` prints `RESULT: PASSED`
- [x] The operator canvas check is recorded in `acceptance-criteria.md` AC-009, or the row reads Deferred to the operator

<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:log -->
## 4. LOG

Everything below is VOLATILE. It is not part of the directive.

### Progress

| Item | State | Evidence |
|------|-------|----------|
| Planning | Done | `research/analysis.md`, 2026-12-17 |
| Build | Done | Closed on 2026-12-18 in the p096 lane. See `implementation-summary.md` |
<!-- /ANCHOR:log -->
