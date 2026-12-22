---
title: "Feature Specification: Skilled Transcriber Meetings system and operator skill"
description: "How the Skilled Transcriber meeting library was set up, and how to keep it organised, lives only in one long session. This packet builds a private Skilled Transcriber Meetings system with an operator skill, so a new session can file meetings, write recaps and change Skilled Transcriber safely, and records the setup done before it."
trigger_phrases:
  - "Skilled Transcriber meetings skill"
  - "Skilled Transcriber meetings system and operator skill"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Skilled Transcriber Meetings system and operator skill

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1 |
| **Status** | Complete |
| **Created** | 2026-11-28 |
| **Branch** | none (private folder, local git with no commits) |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
On 2026-11-28 the operator moved from Biscotti to Skilled Transcriber: 127 meetings were imported, reshaped into Skilled Transcriber's native format, filed into folders, given their original audio, and the operator's templates and a custom vocabulary were added. All of that knowledge, including where Skilled Transcriber keeps its data, what its CLI cannot do and which writes need the app closed, sits in one session's context. Skilled Transcriber's own `transcriber-agent` skill covers reading meetings and rewriting notes, but not folders, filing rules, recaps or the operator's settings.

### Purpose
A session that opens the Skilled Transcriber Meetings folder can file meetings, write daily and weekly recaps, roll up action items and change Skilled Transcriber settings safely, without rediscovering how Skilled Transcriber stores anything.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
$ ls sk-cli-skilled-transcriber
ls: sk-cli-skilled-transcriber: No such file or directory
$ transcriber-cli meetings list --limit 500 | grep -c "\"title\""
127
$ transcriber-cli help meetings
SUBCOMMANDS:
  list                    List recent meetings.
  get                     Return a full meeting record.
  update-notes            Replace stored meeting notes only.
```
Before this packet: no skill, 127 meetings in Skilled Transcriber, and a CLI that can read meetings and replace notes but cannot move a meeting between folders.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Create the private system folder `AI Systems/Skilled Transcriber Meetings` with `AGENTS.md` (and `CLAUDE.md` linking to it), `README.md`, `USER-GUIDE.md` and `context/`, git-ignored in the AI Systems repository.
- Build the operator skill `sk-cli-skilled-transcriber`: references for the data model, filing, recaps, templates and vocabulary, and history; a read-only status script; a meeting collector for recaps; and a safe folder-move script.
- Keep snapshots of the operator's templates and custom vocabulary in `assets/`, so they can be restored if Skilled Transcriber's config is reset.
- Record the 2026-11-28 setup (Minutes and Biscotti removal, import, reshape, folders, audio, templates, vocabulary) in this packet and in the skill's history file.
- Amendment (operator request, 2026-11-28): add a feature catalog and align the manual testing playbook, the README and SKILL.md with it, to the sk-doc feature-catalog, playbook, README and skill modes.
- Amendment (operator request, 2026-11-28): move the skill out of `sk-cli-skilled-transcriber/` to the folder root, because no Claude Project is built from it. Merge the two READMEs and fix every path.
- Amendment (operator request, 2026-11-29, after an independent review of the move): give the router a status intent and the keywords the playbook prompts were missing, restore the three packet lines the path rewrite emptied, record the move in the changelog and history, and fix the wording that still described a separate skill folder. The shared `Commands/agent-router.md` gains the rule for a skill at the system root, recorded in HolyArrs packet `004-skill-at-folder-root`.

### Out of Scope
- Turning on Time Turner or Skilled Transcriber's scheduled recap - the operator chose a skill recap that needs no screen capture.
- A post-meeting hook or auto-export - offered, not requested in this round.
- Re-transcribing the imported meetings - it would replace the Biscotti transcripts the summaries were written from.

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `AGENTS.md`, `CLAUDE.md`, `README.md`, `USER-GUIDE.md`, `context/README.md`, `.gitignore` | Create | System entry point, overview, operator guide, private context folder |
| `SKILL.md`, `ROUTER.md`, `references/`, `scripts/`, `assets/`, `changelog/`, `manual-testing-playbook/`, `benchmark/` | Create | The operator skill, at the folder root since the second amendment |
| `feature-catalog/` | Create | Root catalog and one file per feature (amendment) |
| `manual-testing-playbook/`, `README.md`, `SKILL.md`, `changelog/v1.1.0.0.md`, leaf manifests, `benchmark/README.md` | Modify | Aligned with the catalog (amendment) |
| `sk-cli-skilled-transcriber/` to the folder root, `README.md`, `AGENTS.md`, `USER-GUIDE.md` | Move, Modify | Skill files moved up, the two READMEs merged, every path fixed (second amendment) |
| `ROUTER.md`, `changelog/v1.1.1.0.md`, `SKILL.md`, `README.md`, `USER-GUIDE.md`, `benchmark/README.md`, `references/history-and-open-items.md` | Modify, Create | Status intent and keywords, v1.1.1.0, layout wording (third amendment) |
| `../../.gitignore` (AI Systems repository root) | Modify | Ignore `AI Systems/Skilled Transcriber Meetings` |
| `specs/personal/` | Create | Track metadata and this packet |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS
REQ ids run in one sequence across the P0 and P1 tables. A new requirement takes the highest REQ id plus one. validate.sh does not link ids between files.

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | `validate_skill_package.py sk-cli-skilled-transcriber --strict` prints `PASS (exit 0)`. Since the skill sits at the folder root, the check runs on a copy named `sk-cli-skilled-transcriber` without `.git`, `specs/` and `context/`. |
| REQ-002 | `scripts/status.sh` runs read-only, prints an `ok` line for the app, the CLI, the database, the recordings, the folder tree, the templates and the privacy settings, and changes no file. |
| REQ-003 | `scripts/move_meetings.py` refuses to write while Skilled Transcriber runs, backs up the database first, and moves only the meeting ids it is given. |
| REQ-004 | Nothing in the system folder is tracked by the AI Systems repository: `git check-ignore` matches the folder. |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-005 | `scripts/collect_meetings.py --from <date> --to <date>` prints the meetings in that range with their folder, people, decisions and action items, as input for a daily or weekly recap. |
| REQ-006 | The skill's history file records every change made on 2026-11-28 and the open items that are the operator's. |
| REQ-007 | An independent review by a second model finds no claim in the skill that contradicts Skilled Transcriber's source or the live data, or each finding is fixed. |
| REQ-008 | A feature catalog lists every skill feature. Every catalog feature has at least one playbook scenario, every scenario links its catalog entry, the README capability table matches the catalog, and the catalog, playbook, README and skill validators all pass. |
| REQ-009 | The skill sits at the root of the system folder. No document or script names the old `sk-cli-skilled-transcriber/` path, every relative link resolves, the scripts run from the root and the catalog, playbook, README and skill validators pass. |
| REQ-010 | Every request the README, `AGENTS.md` and the playbook advertise, "status" included, routes through `ROUTER.md` to the reference its scenario names, and a request that matches nothing still returns `UNKNOWN_FALLBACK`. |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: `bash scripts/status.sh` exits 0 with no `FAIL` line.
- **SC-002**: `python3 scripts/collect_meetings.py --from 2026-11-24 --to 2026-11-28` lists the meetings of that week and exits 0.
- **SC-003**: The skill package and this packet both pass their strict validators.
- **SC-004**: `validate_catalog_package.py` prints `PASS: 0 violations` and `validate-playbook-package.cjs` prints `PASS` with `violations=0` for the skill.
- **SC-005**: No file outside `specs/` names the `sk-cli-skilled-transcriber/` path, and every relative link resolves.
- **SC-006**: The router's own code, run on the nine playbook prompts and "status", loads each scenario's reference with 0 failures, and `ci-skill-root-metadata.cjs` passes.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Dependency | Skilled Transcriber's private SQLite schema (`transcriber.db`, schema version 1) | A Skilled Transcriber update could rename columns the move script writes | The script checks the columns it needs before writing and stops with a message when one is missing |
| Risk | Writing the database while Skilled Transcriber runs | The app's cached state could overwrite the change | The move script refuses to run while the app is open, and backs up the database first |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:nfr -->
## L2: NON-FUNCTIONAL REQUIREMENTS
<!-- /ANCHOR:nfr -->

### Performance
- **NFR-P01**: `status.sh` finishes in under 10 seconds.
- **NFR-P02**: `collect_meetings.py` for one week finishes in under 10 seconds.

### Security
- **NFR-S01**: No script reads or prints an API key from `config.json`.
- **NFR-S02**: Meeting content, names and emails stay inside the private folder and Skilled Transcriber's own data.

### Reliability
- **NFR-R01**: Every write path keeps a dated backup of the database before it changes it.
- **NFR-R02**: Read-only scripts open the database read-only.

---

<!-- ANCHOR:edge-cases -->
## L2: EDGE CASES

- Empty input: a date range with no meetings prints "No meetings" and exits 0.
- Maximum input: the collector reads straight from the database, so a range wider than the CLI's 200-meeting browser limit still returns every meeting.
- Failure path: the move script exits 1 with a message when Skilled Transcriber is running, a folder name does not exist, or a meeting id is unknown, and changes nothing.
<!-- /ANCHOR:edge-cases -->

---

<!-- ANCHOR:complexity -->
## L2: COMPLEXITY ASSESSMENT

| Dimension | Score | Notes |
|-----------|-------|-------|
| Scope | 14/25 | About 30 files: the system folder, the skill and three scripts |
| Risk | 9/25 | One script writes Skilled Transcriber's database; guarded by app-closed check and backup |
| Research | 10/20 | Skilled Transcriber's storage model was read from its open source and the live database |
| **Total** | **33/70** | **Level 2** |
<!-- /ANCHOR:complexity -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

- None block this packet. Whether to add a post-meeting hook for automatic filing is an open item for the operator, recorded in the skill's history file.
<!-- /ANCHOR:questions -->

---
