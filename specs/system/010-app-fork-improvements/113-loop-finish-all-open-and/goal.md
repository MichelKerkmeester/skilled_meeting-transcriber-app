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
    last_updated_at: "2026-12-22T06:30:00Z"
    last_updated_by: "main-session"
    recent_action: "Added the design re-review as packet 129 and repaired the public history checks"
    next_safe_action: "Close packet 116 in the identity lane, land it, then land the wave one lane at a time"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "main-2026-12-18"
      parent_session_id: null
    completion_pct: 78
    open_questions: []
    answered_questions: []
---
# Goal: Phase 113: finish all open and planned work

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Autonomously land every open and planned Transcriber packet into integration: the audit lanes, 110 to 119, the Veil port, identity cleanup (116), wave (120 to 127) and design re-review (129). Then finish the second review and fix pass, reach a clean final head, rewrite public history and install.

### Decisions

| ID | Decision |
|----|----------|
| D1 | Loop: graph. Round cap: at most 80 rounds. No-progress exit: at the failure cap, stop, report the failure and open items as follow-up phases, leave integration at its last gated head |
| D2 | Claude agents only: Sonnet 5.6 medium by default, Opus 5.6 medium for complex work, reviews and planning (Q031 to Q033) |
| D3 | Lanes build in parallel in own clones (Q027). Only the main session lands, one by one, `integ-check.sh` gating each before the next |
| D4 | A lane closes when a fresh reviewer, never its author, finds nothing left. After three failed fix rounds, narrow scope or record it open under D1, never over a P0 or P1 |
| D5 | Open questions take the recommended option, recorded as default pending operator. The loop never asks, an item needing a yes waits alone |
| D6 | Verified landings go to public main and the private mirror (Q030). Veil code (121, 122, 129, the port) goes to no remote without the owner's written grant. Installs need no yes, never while recording (Q028). Purchases, model uploads, gate overrides and the history force-push each need a fresh yes |
| D7 | Every change uses and updates the design system, DESIGN.md and renders, matches its approved board or 129's plan. Charts follow bklit. One component per pattern, one folder each (page, Swift link, render), code in sk-code style. Common actions stay visible, beyond Command-K |
| D8 | 116 removes the inherited name everywhere, licences and specs included, except the seven blocked model groups' IDs in one source table and this live record. Notices keep the MIT copyright and permission text. Prefix com.skilled.transcriber, signing team PYJLSWYJ2N. A tested migration copies production data, source untouched. Removed features' data is deleted on first launch, no backup (Q002). Skill folders: sk-cli-- and sk-code--skilled-transcriber (Q008) |
| D9 | Landing order: 116's 001 to 011, the wave, 129, the second review. In 129 Opus re-reviews and plans every screen, component, layout balance and the design system, Sonnet builds (Q033 to Q035) |
| D10 | After 011, install the renamed build. Once 129 lands and the operator confirms the library, child 012 removes the migration code |

The decision record's appendix binds unless a row here or later Q changes it.
<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [ ] Every packet but this loop's is landed, closed and strictly validated
- [ ] 115's twelve children are gated, match their mockups or 129's plan and passed an architecture and code style review
- [ ] The design system and DESIGN.md are current, zero raw literals, clean convention and render checks, indexes and sheets included
- [ ] 116's twelve children: no fork layer, zero hits for the inherited name except D8's, user data migrated and confirmed, migration code removed
- [ ] 120 to 127 are each gated with a clean fresh review
- [ ] 129 covers all that D9 names, gated with its plan built and a clean fresh review
- [ ] Both review passes end with no open P0 or P1
- [ ] The final head builds, gates twice and validates recursively
- [ ] Public main is rewritten after a backup bundle and rollback tag, matches the remote, holds all landed non-Veil work and no hits except the blocked IDs
- [ ] The final head is installed and cleared model downloads resolve from our mirror
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:log -->
## 4. LOG

Everything below is volatile progress, not part of the directive.

| Item | State | Evidence |
|------|-------|----------|
| Loop contract | Item land-129 added and advisories repaired 2026-12-22, rebind waits for a clean fresh review (Q029) | `loop.md`, `loop-state.jsonl` |
| operator decisions | recorded | decision-record.md Q001 to Q035 |
| Engine switch | Done 2026-12-21 22:03 | All Mistral and DeepSeek sessions stopped, nine lanes moved to Opus 5.6 medium |
<!-- /ANCHOR:log -->
