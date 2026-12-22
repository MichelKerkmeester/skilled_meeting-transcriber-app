---
title: "Goal: Phase 110: design-system-conformance"
description: "The durable directive this packet executes against and the criteria that decide when it is done."
trigger_phrases:
  - "packet goal"
  - "durable directive"
  - "design system conformance goal"
importance_tier: "important"
contextType: "planning"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/110-design-system-conformance"
    last_updated_at: "2026-12-18T23:00:00Z"
    last_updated_by: "b110-session"
    recent_action: "Authored the durable directive for the design-system conformance pass"
    next_safe_action: "Operator reviews b110 and ticks the manual rows in the running app"
    blockers:
      - "Manual and VoiceOver rows need the installed app when nothing is recording"
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "b110-2026-12-18"
      parent_session_id: null
    completion_pct: 90
    open_questions: []
    answered_questions: []
---
# Goal: Phase 110: design-system-conformance

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Close the held 107 follow-ups, merge the two segmented controls into one radio-group control with switch and keyed styles, complete and enforce the component manifest with a five-heading README entry and an HTML anchor for every listed component, and replace the fixed table column fractions with a content-aware layout measured from the header and every row at the current zoom, with tests, re-taken renders, two gates and packet records.

### Decisions

| ID | Decision |
|----|----------|
| D1 | The 107 tiered hybrid stays the design-system rule. The manifest is the enforced list of shared components |
| D2 | Held items are checked against the landed code and recorded as done, built here or dropped with a reason. The 088 threshold slider and tags tag group are built here, the 089 contact-photo avatar step is dropped because the app stores no contact photo, and the 093 Escape rule is deduplicated into the shared search field |
| D3 | `TranscriberSegmentedSwitch` and `TranscriberKeyedSegments` merge into `TranscriberSegmentedControl` with `switch` and `keyed` styles, `size` and `selectedKind` axes, the radio group keys and every call site converted |
| D4 | Every manifest component has a five-heading README entry and an HTML anchor with a linked open-source reference. Tag group and Underline tabs carry models and Editable table carries a Root view. Parity and unlisted checks are enforced |
| D5 | Table columns are content-aware. `TranscriberInlineTableLayout.layout` takes measured widths and is a pure value, `fraction` is removed everywhere, number and date columns keep measured widths, text columns share slack in proportion to need, and truncation takes from the column most over its equal fair share first |
| D6 | Theme values and `tokens.json` do not change. The token export golden stays passing without regenerating it |
| D7 | Work stays local on branch `b110`. No push, no install, no live library read and no drive of the installed app. Manual and VoiceOver checks are operator rows |
<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [x] Held 088 to 093 items recorded with evidence, the two 088 items built in shared components and the contact-photo step dropped with its reason
- [x] `TranscriberSegmentedControl` replaces both old segmented files and every call site, with radio group logic tests
- [x] Manifest parity and unlisted view checks are enforced and print zero findings, every component has a five-heading README entry and HTML anchor with a linked reference, and the new models and Root exist
- [x] Content-aware layout removes `fraction`, takes measured widths, keeps floors and drop order, and passes the required scenario tests
- [x] Build prints its ok line, both gates pass with zero failures and equal counts at or above 3125 tests, re-taken renders pass `check_set.py`, and the four checkers keep their baselines
- [x] `validate.sh --strict` prints `RESULT: PASSED` and manual and VoiceOver rows stay listed for the operator
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:log -->
## 4. LOG

| Item | State | Evidence |
|------|-------|----------|
| Goal authored | Done | This packet's `spec.md`, `plan.md`, `tasks.md`, `acceptance-criteria.md` |
| Work | Done | The b110 lane code, tests, docs, renders and verification records in `implementation-summary.md` |
| Operator rows | Open | Manual and VoiceOver checks in the running app stay with the operator after an install |
<!-- /ANCHOR:log -->
