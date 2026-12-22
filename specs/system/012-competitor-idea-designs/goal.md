---
title: "Goal: Competitor idea designs for the Skilled Transcriber fork"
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
    packet_pointer: "system/012-competitor-idea-designs"
    last_updated_at: "2026-12-05T18:43:14Z"
    last_updated_by: "scaffold"
    recent_action: "Authored the durable directive"
    next_safe_action: "Execute against the completion criteria"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "none"
      parent_session_id: null
    completion_pct: 0
    open_questions: []
    answered_questions: []
---
# Goal: Competitor idea designs for the Skilled Transcriber fork

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Choose the next Skilled Transcriber fork packet from evidence by designing thirteen unplanned competitor ideas as concrete, ranked fork patches or skill changes.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | Design only. This packet writes no patch and no skill change. |
| D2 | Custom words in meetings, the Whisper vocabulary hint and the dictionary UI are out of scope. Packet 010 plans them. |
| D3 | Shiyin (AGPL) and Biscotti (PolyForm) are design reference only. No code from either is copied. |
| D4 | No meeting content or app data is read. Those stay private to the operator. |

<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [ ] `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/012-competitor-idea-designs --strict` prints `RESULT: PASSED`.
- [ ] `rg -o 'SOURCE: ' specs/system/012-competitor-idea-designs/research/research.md | wc -l` prints a count above 60.
- [ ] `specs/system/012-competitor-idea-designs/research/research.md` has one ranking table with thirteen data rows, and a section that names the next packets to plan.
- [ ] Every competitor citation in `specs/system/012-competitor-idea-designs/research/research.md` names its clone path, line and licence route.
- [ ] `rg -n 'AGPL|PolyForm' specs/system/012-competitor-idea-designs/research/research.md` shows Shiyin and Biscotti only as design reference, with no code copied from either.
- [ ] `specs/system/012-competitor-idea-designs/research/research.md` has a disagreement section that names the lineage labels where the executors differed.
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:log -->
## 4. LOG

Everything below is VOLATILE. It is not part of the directive, it is not copied
into the objective, and it is expected to grow. Progress, evidence, deviations
and findings belong here.

### Progress

| Item | State | Evidence |
|------|-------|----------|
| Four-lineage deep-research fan-out | Pending | |
| Ranked synthesis in research/research.md | Pending | |
| Strict validation | Pending | |

### Deviations and findings

| Item | Note |
|------|------|
| None recorded | Goal authored from spec.md, plan.md and tasks.md with no deviation |
<!-- /ANCHOR:log -->
