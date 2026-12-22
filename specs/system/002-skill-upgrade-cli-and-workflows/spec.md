---
title: "Feature Specification: Skilled Transcriber skill upgrade: CLI capabilities and improvement workflows"
description: "The Skilled Transcriber operator skill documents six transcriber-cli commands and has no workflow for improving a meeting after it is recorded. This phased packet adds the full CLI capability reference and dedicated workflows for transcripts, summaries, speaker names, vocabulary and the folder structure."
trigger_phrases:
  - "skill upgrade cli and workflows phase parent spec"
  - "Skilled Transcriber skill upgrade"
  - "Skilled Transcriber improvement workflows"
importance_tier: "important"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/002-skill-upgrade-cli-and-workflows"
    last_updated_at: "2026-12-01T18:45:00Z"
    last_updated_by: "claude-opus-5-5"
    recent_action: "All three phases complete and reviewed twice"
    next_safe_action: "None, packet complete"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "transcriber-skill-upgrade-2026-12-01"
      parent_session_id: null
    completion_pct: 100
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: phase-parent-spec | v2.3 -->

<!-- SPECKIT_LEVEL: 2 -->

# Feature Specification: Skilled Transcriber skill upgrade: CLI capabilities and improvement workflows

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1 |
| **Status** | Complete |
| **Created** | 2026-12-01 |
| **Branch** | none (private folder, local git with no commits) |
| **Parent Spec** | `../spec.md` |
| **Parent Packet** | system/002-skill-upgrade-cli-and-workflows |
| **Predecessor** | system/001-skilled-transcriber-meetings-skill |
| **Successor** | None |
| **Handoff Criteria** | Each child validates under `validate.sh --strict` and the skill package validator passes on the upgraded skill |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
The `sk-cli-skilled-transcriber` skill names nine of the twenty commands the installed `transcriber-cli` offers and none of `transcribe`'s `--model` or `--dictionary` options, so a session does not know it can transcribe a saved recording with another model, apply the custom vocabulary through `--dictionary`, read Skilled Transcriber's own templates or check dictations. The skill also has no workflow for improving a meeting after it is recorded: speaker names, summary corrections, vocabulary misses and the shape of the folder tree are each handled ad hoc. On 2026-12-01 a session found that custom words are not applied to meeting transcripts at all, while the vocabulary reference implies they are.

### Purpose
A session that opens the Skilled Transcriber Meetings folder knows every CLI capability and its limits, and can improve a meeting's transcript reading, summary, speaker names, the vocabulary and the folder structure through one checked procedure each.

> **Phase-parent note:** This spec.md is the ONLY authored document at the parent level. All detailed planning, task breakdowns, checklists, and decisions live in the child phase folders listed in the Phase Documentation Map below. This keeps the parent from drifting stale as phases execute and pivot.
<!-- /ANCHOR:problem -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- A CLI capability reference for agents: every command, flag, model, output envelope and the commands this setup keeps off.
- Improvement workflows for transcripts, speaker names and summaries.
- A vocabulary review workflow with a read-only helper script, and a folder structure review workflow.
- Router, skill, catalog, playbook, changelog and guide updates that make the new workflows reachable and tested.

### Out of Scope
- Changing Skilled Transcriber itself, its settings, templates or vocabulary values. The workflows describe how; this packet changes no library data.
- Rewriting `raw_transcript`. The skill's boundary forbids it and stays.
- Turning on Time Turner, screen capture or Vidshot. Settled decision of 2026-11-28.

### Files to Change

| File Path | Change Type | Phase | Description |
|-----------|-------------|-------|-------------|
| `references/cli-capabilities.md` | Create | 001-cli-capability-reference | Full CLI contract for agents |
| `references/system-map.md` | Modify | 001-cli-capability-reference | CLI section points at the new reference |
| `references/improving-meetings.md` | Create | 002-transcript-summary-improvement | Transcript, speaker and summary workflows |
| `references/templates-and-vocabulary.md` | Modify | 003-vocabulary-folder-improvement | Vocabulary scope corrected, review workflow |
| `references/filing.md` | Modify | 003-vocabulary-folder-improvement | Folder structure review |
| `scripts/vocabulary.py` | Create | 003-vocabulary-folder-improvement | Key-free dictionary export and mishearing scan |
| `SKILL.md`, `ROUTER.md`, catalog, playbook, changelog, `README.md`, `USER-GUIDE.md` | Modify/Create | all | Routing, inventory, tests, release note |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:phase-map -->
## PHASE DOCUMENTATION MAP

> This spec uses phased decomposition. Each phase is an independently executable child spec folder. All implementation details (plan, tasks, checklist, decisions, continuity) live inside the phase children.

| Phase | Folder | Focus | Status |
|-------|--------|-------|--------|
| 1 | 001-cli-capability-reference/ | Every transcriber-cli command, flag, model and limit, as a reference agents load on demand | Pending |
| 2 | 002-transcript-summary-improvement/ | Corrected reading copies, model comparison, evidence-based speaker names, summary review | Pending |
| 3 | 003-vocabulary-folder-improvement/ | Vocabulary review with a helper script, folder structure review, release wiring | Pending |

### Phase Transition Rules

- Each phase MUST pass `validate.sh` independently before the next phase begins
- Parent spec tracks aggregate progress via this map
- Use `/speckit:resume [parent-folder]/[NNN-phase]/` to resume a specific phase
- Run `validate.sh --recursive` on parent to validate all phases as integrated unit

### Phase Handoff Criteria

| From | To | Criteria | Verification |
|------|-----|----------|--------------|
| 001-cli-capability-reference | 002-transcript-summary-improvement | `references/cli-capabilities.md` exists and the router reaches it | `rg -n 'cli-capabilities.md' ROUTER.md` prints a line |
| 002-transcript-summary-improvement | 003-vocabulary-folder-improvement | `references/improving-meetings.md` exists and the router reaches it | `rg -n 'improving-meetings.md' ROUTER.md` prints a line |
<!-- /ANCHOR:phase-map -->

---

<!-- ANCHOR:questions -->
## 4. OPEN QUESTIONS

- None. Skilled Transcriber applying custom words to meeting transcripts is upstream issue #414, outside this packet.
<!-- /ANCHOR:questions -->

---

## RELATED DOCUMENTS

- **Phase children**: See sub-folders `[0-9][0-9][0-9]-*/` for per-phase spec.md, plan.md, tasks.md
- **Parent Spec**: See `../spec.md`
- **Graph Metadata**: See `graph-metadata.json` for `derived.last_active_child_id` pointer
