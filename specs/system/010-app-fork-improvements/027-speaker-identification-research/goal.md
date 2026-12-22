---
title: "Goal: Phase 27: speaker-identification-research"
description: "The durable directive this packet executes against and the criteria that decide when it is done."
trigger_phrases:
  - "speaker identification research goal"
importance_tier: "important"
contextType: "planning"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/027-speaker-identification-research"
    last_updated_at: "2026-12-07T09:52:35Z"
    last_updated_by: "scaffold"
    recent_action: "Authored the durable directive"
    next_safe_action: "Execute against the completion criteria"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "[SESSION-ID]"
      parent_session_id: null
    completion_pct: 0
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
# Goal: Phase 27: speaker-identification-research

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE
<!-- FILL: Write one sentence: what the packet is for, not how. GOOD: Keep only the newest n archives on request. WEAK: Improve the script. -->

**Objective:** Find which open-source designs give automatic person detection in live meetings and live transcripts, retroactive assignment of people to old transcripts and a People page like Dictionary, and rank them for this fork.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | Research only. Nothing under `transcriber-app/` changes and nothing installs |
| D2 | Two research runs on two DeepSeek V4.1 Flash max lineages, Devin and Pi on the LLM Gateway, in expansive depth mode: 6 and 5 iterations in the first run, 5 and 4 in the second |
| D3 | No meeting audio, transcript, name or email address goes into a research prompt |

<!-- /ANCHOR:directive -->

---


<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA
<!-- FILL: Write one command-checkable criterion per line. GOOD: `--keep 3` leaves 3 archives in `logs/archive` and exits 0. WEAK: The work is done. -->

- [x] `ls research/research.md` in this phase lists the file
- [x] `research.md` holds one section each for live detection, retroactive assignment and the People page
- [x] `validate.sh` on this phase prints `RESULT: PASSED`
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:log -->
## 4. LOG
<!-- FILL: Record each step with its command output. Keep this table current. GOOD: T001 Done. `ls logs/archive | wc -l` printed 3. WEAK: Progress is good. -->

Everything below is VOLATILE. It is not part of the directive, it is not copied
into the objective, and it is expected to grow. Progress, evidence, deviations
and findings belong here.

### Progress

| Item | State | Evidence |
|------|-------|----------|
| First run | Done | devin 6 iterations, pi-gateway 5, both converged, runner status ok, archived at `research_archive/20261207T102000Z/` |
| Second run | Done | devin 5 iterations, pi-gateway 4, stop policy max-iterations, runner status ok |
| Synthesis | Done | `research/research.md` merges both runs, sections 7 to 9 rank the three topics |
| Validation | Done | `validate.sh --strict` printed `RESULT: PASSED` |

### Deviations and findings

| Item | Note |
|------|------|
| D2 amended on 2026-12-07 | The operator replaced ten iterations per lineage with the two runs named in D2 |
| Second run lineage conduct | Devin listed run variable names with values masked and left five outputs under `/tmp` |
| Research folder resolver | Refused this packet from the linked checkout, so this repository root was passed to it |
| Containment flags | First run: two, both on phase 018 files written by the other session, nothing reverted. Second run: none |
<!-- /ANCHOR:log -->
