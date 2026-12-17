---
title: "Implementation Summary: Phase 27: speaker-identification-research"
description: "Two research runs on two DeepSeek lineages rank approaches for live naming, retroactive assignment and a People page. The synthesis corrects several lineage claims against the sources."
trigger_phrases:
  - "speaker identification research summary"
  - "phase 27 research results"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/027-speaker-identification-research"
    last_updated_at: "2026-12-07T10:41:03Z"
    last_updated_by: "generate-context"
    recent_action: "Second research run merged after 9 iterations"
    next_safe_action: "Plan the build from research/research.md"
    packet_purpose: "Purpose: Know which open-source designs give automatic person detection in live meetings and live transcripts, retroactive assignment of people to old transcripts and a People page like Dictionary, and which of them fit this fork."
    blockers: []
    key_files:
      - "research/research.md"
    session_dedup:
      fingerprint: "sha256:2ee61fd30b4b1559864d1fdee2640e7f947bb1001c011a4311cf21a1f5ff6110"
      session_id: "phase-027-research"
      parent_session_id: null
    completion_pct: 100
    open_questions: []
    answered_questions: []
---
# Implementation Summary

<!-- SPECKIT_LEVEL: 1 -->
<!-- SPECKIT_TEMPLATE_SOURCE: impl-summary-core | v2.4 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:metadata -->
## Metadata

| Field | Value |
|-------|-------|
| **Spec Folder** | 027-speaker-identification-research |
| **Completed** | 2026-12-07, after a second research run |
| **Level** | 1 |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:what-built -->
## What Was Built

`research/research.md` ranks approaches for live speaker naming, retroactive assignment over old meetings and a People page, with their fit to the fork and the licence of each surveyed project. No product code changed.

### Research synthesis

The fork already computes speaker embeddings and discards them, and already has a local people model. The recommended path is to store one voiceprint per meeting speaker, link speakers to existing people, promote the People directory to its own page and add live names last. The second run swapped the two top live approaches: matching the existing system-audio chunks now ranks above windowed diarization.

### Files Changed

| File | Action | Purpose |
|------|--------|---------|
| `research_archive/20261207T102000Z/` | Moved | The whole first-run research folder |
| `research/` | Created | Second-run state, two lineage reports, merged synthesis and resource map |
| `spec.md` | Modified | Generated findings block and status |
| `tasks.md`, `plan.md`, `goal.md` | Modified | Two-run wording, progress and evidence |
| `implementation-summary.md` | Modified | This record |
<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:how-delivered -->
## How It Was Delivered

The `/deep:research:auto` command was not registered in the session, so its command document and workflow YAML were followed by hand: one preview, one trivial probe per executor model, a restart archive, then both lineages in parallel in expansive depth with the max-iterations stop policy. The runner exited with status ok. All 9 iteration records passed `verify-iteration.cjs`. After the merge, load-bearing claims were checked against the public sources, two apps the lineages had missed were read, and the executors' session records were scanned.
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:decisions -->
## Key Decisions

| Decision | Why |
|----------|-----|
| Appended the archive path, binding rules and evidence rules to the research topic | The lineages run inside the library folder and would otherwise load its operator persona |
| Passed this repository's root to the research folder resolver, and ran the resource map step with preserved symlinks | The shared resolver anchors to the linked Skilled checkout and refuses this packet |
| Skipped the workflow's `git add` step | The operator ruled out staging while another session uses the tree |
| Read Speakr and OpenWhispr in the orchestrator | Neither lineage opened them, and OpenWhispr changed the live ranking |
| Kept the lineage copies of public source files | Deleting untracked files needs the operator's yes |
<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:verification -->
## Verification

| Check | Result |
|-------|--------|
| Iteration records | Second run: 5 devin and 4 pi-gateway, each `OK` from `verify-iteration.cjs` |
| Topic sections in `research.md` | `## 7. Live Detection`, `## 8. Retroactive Assignment`, `## 9. People Page and Data Model`, each with sources |
| Restricted reads, git mutation, writes outside the lineage | No restricted read or git mutation found. Devin left five outputs under `/tmp` and once listed run variable names with values masked |
| Containment flags | None in the second run |
| `validate.sh --strict` | See the log table in `goal.md` |
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

1. **Nothing measured or run.** No threshold or accuracy figure comes from this app's audio, and no surveyed app was installed.
2. **Two apps rest on one reader.** Speakr and OpenWhispr were read only by the orchestrator.
3. **Some small apps are documentation level only.** They are listed in the devin lineage report.
4. **Moving branches.** External code was read on live branches on 2026-12-07. The heads are in `research/research.md` section 16.
<!-- /ANCHOR:limitations -->

---
