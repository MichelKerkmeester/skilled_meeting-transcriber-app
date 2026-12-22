---
title: "Feature Specification: Phase 27: speaker-identification-research"
description: "Research how open-source meeting apps such as Biscotti detect speakers live, label live transcripts, assign people to old transcripts and manage people on a page like Dictionary, so the fork can plan the feature."
trigger_phrases:
  - "speaker identification research"
  - "phase 27 speaker identification research"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 27: speaker-identification-research

<!-- SPECKIT_LEVEL: 1 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA
<!-- FILL: Fill every row: level, priority, status, date and branch. Use the real branch name. GOOD: Priority P1. Status Draft. Branch `feat/rotate-logs-keep`. WEAK: Priority TBD. Status maybe. -->

| Field | Value |
|-------|-------|
| **Level** | 1 |
| **Priority** | P2 |
| **Status** | Complete |
| **Created** | 2026-12-07 |
| **Branch** | `main` |
| **Parent Spec** | ../spec.md |
| **Phase** | 27 of 27 |
| **Predecessor** | 026-conversion-install |
| **Successor** | None |
| **Handoff Criteria** | `research/research.md` holds ranked approaches with cited sources, ready for a planning phase |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

This is **Phase 27** of the app fork improvements packet. It is research only and runs beside the code convention conversion.

**Scope Boundary**: reading public repositories, papers and docs, and the fork source read-only. No change to `transcriber-app/` and no install.

**Dependencies**:
- The fork source under `transcriber-app/native` as it stands on `main`, read-only

**Deliverables**:
- `research/research.md` with ranked approaches, their sources and a fit against the fork
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE
<!-- FILL: State the problem in two sentences: what breaks, and for whom. GOOD: The rotate-logs script never deletes old archives, so a host that copies `logs/archive` fills its disk. WEAK: The script has issues with output. -->

### Problem Statement
Skilled Transcriber separates speakers in a meeting but does not know who they are. The operator renames speakers by hand per meeting, and older meetings keep anonymous labels. Nothing in the app remembers a person's voice across meetings.

### Purpose
Know which open-source designs give automatic person detection in live meetings and live transcripts, retroactive assignment of people to old transcripts and a People page like Dictionary, and which of them fit this fork.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
<!-- FILL: Run the command this change affects and paste the command and its verbatim output. Quote every number the spec states about current behavior from this block. Write `N/A:` and a reason when no command applies. GOOD: `bash scripts/rotate-logs.sh` with 10 archives, then `ls logs/archive | wc -l` prints 10. WEAK: The script deletes old logs. -->
```text
$ grep -rli 'speaker' --include=*.swift transcriber-app/native/TranscriberNative/Sources | wc -l
30
$ ls transcriber-app/native/TranscriberNative/Sources/TranscriberApp | grep -iE 'speaker|diariz|participant'
diarizer-runtime-policy.swift
meeting-participants-view.swift
speaker-attribution.swift
system-diarization-failure-log.swift
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE
<!-- FILL: List three to five things this change does, each starting with a verb. Before you list a new file, module, option, layer or dependency, name what fails today without it, or drop it. GOOD: Add a `--keep <n>` option that deletes all but the newest n archives in `logs/archive/`. WEAK: Update the script and docs. -->

### In Scope
- Survey Biscotti and similar open-source meeting and transcription apps for speaker identification, voice enrollment and speaker embeddings
- Compare live identification during a meeting with identification after it, including retroactive assignment over old transcripts
- Map how the fork's diarization, speaker attribution and participants view could host the result
- Sketch the People page against the existing Dictionary page and its data model

### Out of Scope
- Building the feature - a later phase plans it from this research
- Sending meeting audio or names to an outside service - the operator's privacy boundary forbids it

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `027-speaker-identification-research/research/` | Create | The research loop state and `research.md` |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS
<!-- FILL: Write one testable requirement per row. Name the exact command or output. GOOD: With 10 archives, `bash scripts/rotate-logs.sh --keep 3` exits 0 and `ls logs/archive | wc -l` prints 3. WEAK: The option should work well. -->
REQ ids run in one sequence across the P0 and P1 tables. A new requirement takes the highest REQ id plus one. validate.sh does not link ids between files.

### P0 - Blockers (MUST complete)

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| REQ-001 | Each approach in `research.md` cites a source path or URL a reader can open | `rg -c "SOURCE|https?://" research/research.md` prints a count above zero for every approach section |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| REQ-002 | `research.md` ranks the approaches for live, retroactive and page management, each with its fit to the fork | `rg -n "^## " research/research.md` lists the three topics |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA
<!-- FILL: Write one measurable outcome per line. A command can prove it. GOOD: With 10 archives in `logs/archive`, `bash scripts/rotate-logs.sh --keep 3` leaves 3. WEAK: The feature is successful. -->

- **SC-001**: The loop finishes with `research/research.md` and its iteration records on disk
- **SC-002**: `research.md` names one recommended approach per topic with its local-only constraint checked
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES
<!-- FILL: Name one dependency and one risk. Give each a concrete mitigation. GOOD: A script that reads `--keep` with no value could delete every archive. Mitigation: reject a missing value with exit 2 and test it. WEAK: There may be some risk. -->

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Dependency | Devin quota and the LLM Gateway daily cap | A lineage stops | The run reports the stopped lineage and keeps the other |
| Risk | A finding cites a repository it did not read | Med | Each claim carries a source tag, and the synthesis is read against them |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 7. OPEN QUESTIONS
<!-- FILL: Write each open question as one line. Write `None` when nothing blocks. GOOD: Does a missing `--keep` value delete every archive? Decision: no, a missing value exits 2. WEAK: Edge cases are unclear. -->

- None

<!-- BEGIN GENERATED: deep-research/spec-findings -->
Abridged from `research/research.md`, which is the source of truth. It merges two research passes.

- The fork computes speaker embeddings and discards them, and already has a local people model with merge and undo. The missing parts are a stored voiceprint and a speaker to person link.
- Retroactive assignment: one stored voiceprint per meeting speaker, never averaged in place, matched with a floor and a margin, where only confirmed names teach a voice. Old meetings need a kept recording, which is a mono mix and is off by default.
- People page: promote the existing People directory to a sidebar page with voice samples, per-sample delete, forget and an unnamed-voices queue.
- Live detection: a voiceprint of each existing system-audio chunk with a strict match and a provisional name, built last. Windowed diarization is the second choice.
- Identity matching needs its own threshold. The diarizer's 0.84 cosine distance is too loose to name a person.
- Licences: screenpipe, Speakr, noScribe and Biscotti code cannot be copied into the fork. Anarlog's voiceprint matcher is not wired into its app.
- Unproven: thresholds, cross-route accuracy, how often a chunk holds two voices, live cost and how old transcript lines re-link to audio.
<!-- END GENERATED: deep-research/spec-findings -->
<!-- /ANCHOR:questions -->

---


