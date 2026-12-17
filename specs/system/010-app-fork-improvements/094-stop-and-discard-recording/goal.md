---
title: "Goal: Phase 94: stop-and-discard-recording"
description: "The durable directive this packet executes against and the criteria that decide when it is done."
trigger_phrases:
  - "packet goal"
  - "durable directive"
  - "completion criteria"
importance_tier: "important"
contextType: "planning"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/094-stop-and-discard-recording"
    last_updated_at: "2026-12-17T22:00:00Z"
    last_updated_by: "q094a-session"
    recent_action: "Authored the durable directive"
    next_safe_action: "Operator reviews q094a, installs when idle, ticks scratch/manual.md"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "q094a-2026-12-17"
      parent_session_id: null
    completion_pct: 90
    open_questions: []
    answered_questions: []
---
# Goal: Phase 94: stop-and-discard-recording

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Build Step A of `decision.md`: Stop and discard with Option-Command-period on every recording surface, one sheet where Cancel takes Return and the destructive button comes last, a discard for a plain Stop still processing before its notes are saved, one order with discard first in the Delete group and apart from Stop, one name for discard everywhere, and the dead participants menu removed.

### Decisions

| ID | Decision |
|----|----------|
| D1 | Option A, approved by the operator, Step A landing alone before Step B |
| D2 | Round two's order and copy win over section 4.3 where they differ |
| D3 | Cancel keeps Return although AppKit fills it with the system accent. Default, pending operator |
| D4 | The keep notes box starts unticked, as the decision specifies. Default, pending operator |
| D5 | The status bar menu shows Discard and Stop Processing after a plain Stop. Default, pending operator |
| D6 | The Meeting menu and the status bar menu stay native in Step A, per the operator's dropdown rule and the decision |
| D7 | The sheet follows Untitled UI's destructive modal and Radix's AlertDialog, named in the design-system docs |
| D8 | Work stays local on branch `q094a`. No push and no install, because the operator may be recording |
<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [x] Stop and discard is on every recording surface with one name and one sheet, proven by `MeetingDiscardOrderTests`, `MeetingDiscardSheetTests` and render `meeting-discard-sheet`
- [x] A stop still processing can be discarded before the save and the summary, proven by `MeetingStopPhaseTests` and `MeetingStopAbandonGateTests`
- [x] Build prints `ok`, two gate runs pass at or above 2928 tests, checkers keep their baselines and `check_set.py` passes
- [x] `scripts/done-check.sh` fails only on the manual and VoiceOver rows
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:log -->
## 4. LOG

Everything below is volatile progress, not part of the directive.

| Item | State | Evidence |
|------|-------|----------|
| Code | Done | `feat(app)` commit on branch `q094a` |
| Screenshots | Done | See `implementation-summary.md` |
| Build and gates | Done | See `implementation-summary.md` |
<!-- /ANCHOR:log -->
