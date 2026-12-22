---
title: "Goal: Phase 94 Step B: custom menus everywhere"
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
    last_updated_at: "2026-12-18T05:45:00Z"
    last_updated_by: "q094b-session"
    recent_action: "Authored the durable directive for Step B"
    next_safe_action: "Operator reviews q094b, installs when idle, ticks scratch/manual.md"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "q094b-2026-12-18"
      parent_session_id: null
    completion_pct: 90
    open_questions: []
    answered_questions: []
---
# Goal: Phase 94 Step B: custom menus everywhere

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Replace every native dropdown, pop-up button, pull-down, chip, context menu, picker list, the status item panel and every DatePicker with custom design-system controls from the Menu panel v2 family and the custom date field and calendar, in commits B1 to B15, with a native dropdown guard test, updated design-system docs, catalog, playbook, changelog, architecture and re-taken reference renders.

### Decisions

| ID | Decision |
|----|----------|
| D1 | Every menu, pop-up button, pull-down, chip, context menu, picker list and the status item panel is the custom Menu panel family, drawn by the floating `TranscriberMenuPanelWindow` host |
| D2 | Date fields and the graphical calendar are custom `TranscriberDateField` and `TranscriberCalendarPanelView` with the person's locale calendar and first weekday, keyboard entry, range and VoiceOver |
| D3 | Remaining native exceptions only: the macOS menu bar menus, the system text editing menu, save and open panels, `NSAlert`, and the share and contact pickers. `NativeDropdownGuardTests` allowlists exactly those, with the content popovers recorded as non-choice content |
| D4 | Follow the tiered hybrid in the 107 architecture analysis, register every new or changed component in `components.json` with tier and enum axes, and write README entries under the five headings naming Untitled UI first |
| D5 | Work stays local on branch `q094b` from the q095 head `5a5d227e`. No push and no install, because the operator may be recording |
<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [x] B1 to B15 land in order with bodies and the Spec trailer
- [x] Every row of conversion-map.md lands as mapped, with new offenders found by the round-three search converted the same way
- [x] The design system registers and documents Menu panel, Pop-up button, Pull-down button, Date field and Calendar
- [x] Docs and checkers stay aligned and keep their baselines
- [x] Build prints `ok`, two gate runs pass at or above 2928 tests, renders are re-taken and `check_set.py` passes
- [x] `scripts/done-check.sh` fails only on the manual and VoiceOver rows
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:log -->
## 4. LOG

Everything below is volatile progress, not part of the directive.

| Item | State | Evidence |
|------|-------|----------|
| Code | Done | Commits B1 to B15 on branch `q094b` |
| Screenshots | Done | See `implementation-summary.md` |
| Build and gates | Done | See `implementation-summary.md` |
<!-- /ANCHOR:log -->
