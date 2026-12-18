---
title: "Goal: Phase 113: finish all open and planned work"
description: "The durable directive this loop executes against and the criteria that decide when it is done."
trigger_phrases:
  - "finish all open work loop"
  - "fork wave closeout loop"
importance_tier: "important"
contextType: "planning"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/113-loop-finish-all-open-and"
    last_updated_at: "2026-12-18T21:30:00Z"
    last_updated_by: "main-session"
    recent_action: "Drafted the loop that lands every open lane, builds 110, 111 and the Veil port, and runs two review and fix passes"
    next_safe_action: "Run loop.cjs next from the integration checkout root and dispatch the ready items"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "main-2026-12-18"
      parent_session_id: null
    completion_pct: 5
    open_questions: []
    answered_questions: []
---
# Goal: Phase 113: finish all open and planned work

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Land every open and planned packet of the Skilled Transcriber fork into the integration branch fully autonomously: the twelve audit lanes, packets 110 and 111, the Veil port phases, two review and fix passes with no open P0 or P1 finding, and a final head that builds, gates, validates and is installed. No step waits for the operator.

### Decisions

| ID | Decision |
|----|----------|
| D1 | Loop: graph. Round cap: at most 80 rounds. No-progress exit: when an item reaches the failure cap, stop, report its failure and the open items as follow-up phases, and leave the integration branch at its last gated head |
| D2 | Workers are DeepSeek V4.1 Flash max through cli-opencode on opencode-go and Mistral 5 Flash max through cli-mistral-vibe, as the operator directed on 2026-12-18. Reviews of the loop contract use cli-mistral-vibe |
| D3 | Every lane builds in its own clone. Only the orchestrator writes the integration checkout, one landing at a time, and each landing is gated by `integ-check.sh` before the next |
| D4 | Open questions inside packets take the packet's stated default, recorded as default pending operator. The loop never stops to ask |
| D5 | Installing is allowed without asking for the rest of 2026-12-18 (no more meetings). Pushing to the public repo and to Barter stays the operator's |
<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [ ] Every lane and planned packet is landed with its records closed and a strict validator pass
- [ ] Both review passes end with no open P0 or P1 finding
- [ ] The final head builds, gates twice, validates recursively and is installed
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:log -->
## 4. LOG

Everything below is volatile progress, not part of the directive.

| Item | State | Evidence |
|------|-------|----------|
| Loop contract | Drafted | `loop.md` |
<!-- /ANCHOR:log -->
