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
    last_updated_at: "2026-12-22T23:23:00Z"
    last_updated_by: "main-session"
    recent_action: "Aligned the contract with the operator's night rules, the design loop and packets 128, 130 and 131"
    next_safe_action: "Land, test once and install the repair release, then land the rest as one wave with one full test"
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

**Objective:** Land every open and planned packet: audit lanes, 110 to 119, Veil port, identity cleanup (116), wave (120 to 127), Mistral (128), design re-review (129), speed (130) and Board removal (131). Then review 2, a clean final head, the public history rewrite and install.

### Decisions

| ID | Decision |
|---|---|
| D1 | Loop: graph, at most 80 rounds. No-progress exit: an item at the failure cap becomes follow-up, others go on. Integration keeps its last gated head |
| D2 | Workers: Mistral 5 Flash max by cli-vibe, Muse Ember 1.1 max through opencode-go when Vibe is at its limit, no DeepSeek (Q115). 4 to 12 agents at once over all rounds, each with its own files, fewer when more would slow the work (Q099). Design work, design reviews and UI and UX building: Muse Ember 1.1 max through opencode-go, no Sonnet (Q109). No native Claude agents, except one Opus medium that leads the speed loop, at most 10 rounds (Q101, Q113), and one that judges the two models (Q112) |
| D3 | Lanes build in parallel clones, design and code first. Only the main session lands, in the two landings of D9. Each gets one full test by `integ-check.sh` with every packet's own suites passing (Q062). Child 012 and the final head keep their own |
| D4 | A lane closes when a fresh reviewer, never its author, finds nothing left. After three failed fix rounds (129: six design rounds) narrow scope or record it open, never over a P0 or P1 |
| D5 | It never waits or asks (Q053). A refused approval stops no item (Q055). Each fork takes the recommended option, listed for the morning. No default takes away what the operator uses. An item needing a yes waits alone |
| D6 | Verified commits and pushes to public main and private mirror need no yes (Q054). Installs never run while recording (Q028). Veil code is pushed like other code (Q069). Purchases, uploads, gate overrides and the history force-push each need a fresh yes |
| D7 | Both skills, `transcriber-cli` (Q087), README, app texts, catalog, playbook, changelog and screenshots (Q097) match the app in every round, the five README pictures at each round's close (Q111). Every change updates the design system, DESIGN.md and renders, matches its approved board or 129's plan. Charts follow bklit. One component and folder per pattern. Common actions stay visible, the notes bar on a selection only (Q071) |
| D8 | 116 removes the inherited name everywhere except the blocked model groups' IDs in one source table and this live record. Notices keep the MIT text. User data migrates by copy, removed features' data goes without backup (Q002) |
| D9 | Order after 116: repair release (parts of 120 and 125, all of 131), then one wave with 129 and the rest, then review 2. 129 covers every screen, component, layout balance and the design system |
| D10 | Repair release installed 23 December. Library confirmed (Q050): child 012 removes the migration code after 129 and 130. Once the design version is landed and installed, builds move to the SSD, the change shown first (Q076) |

The decision record's appendix binds unless a row here or later Q changes it. `land/requests-1222.md` is part of the work.
<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [ ] Every packet but this loop's is landed, closed and strictly validated
- [ ] 115's twelve children are gated, match their mockups or 129's plan and passed architecture and code style review
- [ ] The design system and DESIGN.md are current, zero raw literals, clean convention and render checks, indexes and sheets included
- [ ] 116's twelve children: no fork layer, zero hits for the inherited name except D8's, user data migrated and confirmed, migration code removed
- [ ] 120 to 128, 130 and 131 each pass their landing's full test with their own suites and a clean fresh review
- [ ] 129 covers all D9 names, gated, its plan built, design loop ended and a clean fresh review
- [ ] The requests of 23 December work in the installed app (Q071 to Q075, Q077, Q079)
- [ ] The Mistral API models switch on in the installed app, by its Models page and its settings (Q093)
- [ ] The window resizes smoothly by a measured budget, and the deep research has its heavy findings repaired (Q089, Q090)
- [ ] The parallel speed loop, led by a fresh Opus medium, converged by its own measured rule and its work landed (Q101)
- [ ] If proven possible, a parallel loop that outlives its chat is a documented feature of Skilled that its commands ask for (Q102)
- [ ] Mouse back and forward work, no row looks chosen at rest and every model names its company (Q091, Q092, Q094)
- [ ] App builds run on the SSD (Q076)
- [ ] Both skills and `transcriber-cli` match the final head by a fresh round (Q087)
- [ ] README, app texts, catalog, playbook, changelog and screenshots match it by a fresh round, all pictures drawn from it (Q097)
- [ ] Both reviews end with no open P0 or P1
- [ ] The final head builds, gates twice and validates recursively
- [ ] Public main is rewritten after a backup bundle and rollback tag, matches the remote, holds all landed work and no hits except the blocked IDs
- [ ] The final head is installed and cleared model downloads resolve from our mirror
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:log -->
## 4. LOG

Everything below is volatile progress, not part of the directive.

| Item | State | Evidence |
|------|-------|----------|
| Loop contract | Night rules, design loop, land-128, land-130 and land-131 added 2026-12-22, rebind waits for a clean fresh review (Q029) | `loop.md`, `loop-state.jsonl` |
| operator decisions | recorded | decision-record.md Q001 to Q115. Night of 24 to 25 December: no question, no waiting until about 07:00 (Q107) |
| Engine switch | Done 2026-12-21 22:03 | All Mistral and DeepSeek sessions stopped, Claude agents only since then |
| Second engine switch | Done 2026-12-23 06:33 | Vibe and opencode-go again, Sonnet 5.6 for critical design (Q068) |
| Third engine switch | Done 2026-12-23 15:00 | Vibe only, opencode-go ended, Sonnet 5.6 also builds UI and UX (Q078) |
| Fourth engine switch | Done 2026-12-25 07:00 | Muse Ember 1.1 builds and reviews UI, no Sonnet (Q109) |
<!-- /ANCHOR:log -->
