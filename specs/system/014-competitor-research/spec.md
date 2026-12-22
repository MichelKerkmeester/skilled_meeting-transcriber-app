---
title: "Feature Specification: Competitor research: what Skilled Transcriber can learn from open-source meeting apps"
description: "Source-level comparison of seven open-source meeting apps with the Skilled Transcriber app and the Skilled Transcriber Meetings skill. The result is a ranked list of ideas with evidence, effort and licence notes."
trigger_phrases:
  - "competitor research"
  - "competitor research what Skilled Transcriber can learn from open"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Competitor research: what Skilled Transcriber can learn from open-source meeting apps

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
| **Created** | 2026-12-05 |
| **Branch** | `main` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE
<!-- FILL: State the problem in two sentences: what breaks, and for whom. GOOD: The rotate-logs script never deletes old archives, so a host that copies `logs/archive` fills its disk. WEAK: The script has issues with output. -->

### Problem Statement
Skilled Transcriber records and transcribes meetings on the Mac, and the Skilled Transcriber Meetings skill files the notes. Seven open-source meeting apps solve the same job with different choices for detection, speaker identity, summaries and automation. Nobody has compared them with Skilled Transcriber at source level, so good ideas stay unseen.

### Purpose
A ranked list of ideas in `research/research.md`, each with a competitor file and line, the matching Skilled Transcriber file and line, user value, effort and licence note.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
<!-- FILL: Run the command this change affects and paste the command and its verbatim output. Quote every number the spec states about current behavior from this block. Write `N/A:` and a reason when no command applies. GOOD: `bash scripts/rotate-logs.sh` with 10 archives, then `ls logs/archive | wc -l` prints 10. WEAK: The script deletes old logs. -->
```text
N/A: this packet is research. It changes no command and no code.
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE
<!-- FILL: List three to five things this change does, each starting with a verb. Before you list a new file, module, option, layer or dependency, name what fails today without it, or drop it. GOOD: Add a `--keep <n>` option that deletes all but the newest n archives in `logs/archive/`. WEAK: Update the script and docs. -->

### In Scope
- Read the seven competitor clones in `specs/system/context/repositories/`: Biscotti, Meetily, Anarlog, Minutes, Humla, Shiyin and Meeting Transcriber.
- Compare each feature area with the Skilled Transcriber source in `transcriber-app/` and with the skill docs in this repository.
- Write `research/research.md` with ideas ranked by value against effort.
- Record the licence of each competitor and what it allows.

### Out of Scope
- Changing Skilled Transcriber code or the skill - this packet only researches. A later packet plans and builds.
- Reading meeting content or machine settings - `meeting-notes/`, `local-settings.json`, `specs/personal/` and the Skilled Transcriber application data folder are off limits.
- Copying competitor code - Biscotti uses PolyForm Perimeter, so the research learns from it and copies nothing.

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `specs/system/014-competitor-research/research/research.md` | Create | Synthesis of the research run |
| `specs/system/014-competitor-research/research/` | Create | Iteration files and state of the research loop |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS
<!-- FILL: Write one testable requirement per row. Name the exact command or output. GOOD: With 10 archives, `bash scripts/rotate-logs.sh --keep 3` exits 0 and `ls logs/archive | wc -l` prints 3. WEAK: The option should work well. -->
REQ ids run in one sequence across the P0 and P1 tables. A new requirement takes the highest REQ id plus one. validate.sh does not link ids between files.

### P0 - Blockers (MUST complete)

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| REQ-001 | The synthesis covers all seven competitor repositories. | `rg -c -i "biscotti\|meetily\|anarlog\|minutes\|humla\|shiyin\|meeting transcriber" research/research.md` prints a count above 7. |
| REQ-002 | Each ranked idea names a competitor file and line and a Skilled Transcriber file and line. | Each row of the ranked table in `research/research.md` carries both references. |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| REQ-003 | Each idea states user value, effort, fork patch or skill change, and a licence note. | The ranked table in `research/research.md` has those columns filled. |
| REQ-004 | The packet holds nothing private. | `rg -n "meeting-notes/.*\.md" research/research.md` prints no meeting file. |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA
<!-- FILL: Write one measurable outcome per line. A command can prove it. GOOD: With 10 archives in `logs/archive`, `bash scripts/rotate-logs.sh --keep 3` leaves 3. WEAK: The feature is successful. -->

- **SC-001**: `research/research.md` exists and ranks at least 15 ideas by value against effort.
- **SC-002**: `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/014-competitor-research --strict` prints `RESULT: PASSED`.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES
<!-- FILL: Name one dependency and one risk. Give each a concrete mitigation. GOOD: A script that reads `--keep` with no value could delete every archive. Mitigation: reject a missing value with exit 2 and test it. WEAK: There may be some risk. -->

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Dependency | LLM Gateway credit for the DeepSeek lineages | Lineages fail part way | Rerun the unfinished iterations as GPT Luna lineages |
| Risk | A model cites a file or line that does not exist | Med | Spot-check the cited lines of the top ideas before the synthesis ships |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 7. OPEN QUESTIONS
<!-- FILL: Write each open question as one line. Write `None` when nothing blocks. GOOD: Does a missing `--keep` value delete every archive? Decision: no, a missing value exits 2. WEAK: Edge cases are unclear. -->

None

<!-- BEGIN GENERATED: deep-research/spec-findings -->
**Research findings (abridged from `research/research.md`, 40 iterations, stop reason maxIterationsReached):**

- Skilled Transcriber leads the seven competitors on breadth. The gaps are names and terms in meeting transcripts, trust in summaries and recordings, and the link from a transcript line to a person.
- Top ideas by value against effort: apply the personal dictionary to meeting transcripts, add a coverage line to summaries and recaps, write skill recipes over the existing CLI and exports, send a vocabulary hint to the Whisper decoder, clean diarization segments before attribution.
- Biscotti (PolyForm Perimeter) and Shiyin (AGPL-3.0) are learn-only. Meetily, Anarlog, Minutes, Humla and Meeting Transcriber are MIT.
- Open: track alignment needs a sync test, and upstream issues 414 and 638 should be checked before patching.
<!-- END GENERATED: deep-research/spec-findings -->
<!-- /ANCHOR:questions -->

---


