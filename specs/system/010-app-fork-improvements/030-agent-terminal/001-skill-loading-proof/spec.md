---
title: "Feature Specification: Phase 1: skill-loading-proof"
description: "Nobody has shown that claude, opencode and pi each find the Skilled Transcriber skill from one prepared folder. This phase proves it with no Swift, so the terminal screen is not built on a skill route that does not work."
trigger_phrases:
  - "skill loading proof"
  - "phase 1 skill loading proof"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 1: skill-loading-proof

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P0 |
| **Status** | Complete |
| **Created** | 2026-12-09 |
| **Branch** | `main` |
| **Parent Spec** | ../spec.md |
| **Phase** | 1 of 3 |
| **Predecessor** | None |
| **Successor** | 002-terminal-screen |
| **Handoff Criteria** | `scratch/result.txt` holds one `listed` or `not-listed` line for each of claude, opencode and pi, and each `not-listed` line names the fallback tried |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

This is **Phase 1** of the Skilled Transcriber Agent terminal. It writes no Swift and changes no file of the repository. It prepares one folder outside the repository and launches each agent CLI there through Terminal.app.

**Scope Boundary**: One prepared folder, three skill links, three launches and one result file. The folder is not part of the app yet. Phase 002 turns the recipe into a Swift folder preparer.

**Dependencies**:
- `claude`, `opencode` and `pi` installed. all three sit in `~/.local/bin` on this Mac, and the design read observed that the operator's interactive zsh also wraps each in a function that calls `skilled_loop_launch`
- The operator at the Mac, for each folder-trust prompt and any sign-in prompt

**Deliverables**:
- `scratch/prepare-folder.sh`, the recipe the Swift preparer of phase 002 repeats
- `scratch/proof-claude.log`, `scratch/proof-opencode.log` and `scratch/proof-pi.log`, the terminal typescripts
- `scratch/result.txt`, one line per CLI
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
The skill is a folder at the root of this repository. The three CLIs each look for skills in their own project folder: the design read infers `.claude/skills/`, `.opencode/skills/` and `.pi/skills/`, and none of those paths was confirmed by a run. If a CLI does not follow a linked skill folder, the terminal screen of phase 002 would open an agent that cannot see the skill, and the operator would find out only after the Swift work.

### Purpose
Each of claude, opencode and pi, started in one prepared folder through Terminal.app, lists the Skilled Transcriber skill by its name, `sk-cli-skilled-transcriber`.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
$ ls ~/.local/bin | grep -E '^(claude|opencode|pi)$'
claude
opencode
pi
$ sed -n 2p SKILL.md
name: sk-cli-skilled-transcriber
$ ls -d .claude
ls: .claude: No such file or directory
$ ls -l .opencode .pi
.opencode -> ../../.opencode
.pi -> ../../.pi
```
The skill root has no `.claude` folder, and its `.opencode` and `.pi` links lead into the shared agent framework. A CLI started in the skill root would load that whole framework, so the proof uses a separate folder. No CLI was started to write this block.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Create a folder outside the repository that holds `AGENTS.md`, a `CLAUDE.md` that imports it with `@AGENTS.md`, and the skill linked, not copied, into `.claude/skills/`, `.opencode/skills/` and `.pi/skills/`
- Launch each of claude, opencode and pi in that folder through Terminal.app, with a typescript log of each session
- Ask each agent only for the names of its skills, and record whether `sk-cli-skilled-transcriber` is among them
- For a CLI that does not list the skill, try its documented fallback and record the result
- Write the recipe as `scratch/prepare-folder.sh` so phase 002 repeats it

### Out of Scope
- Any Swift or app change - phase 002 owns it
- Running the skill or reading a meeting in any session - the proof must send no meeting content to a provider
- Copying the skill into the folder - its scripts find their files relative to their own path (`scripts/status.sh:28-31`), so a copy would break them
- Launching an agent inside the skill folder itself - it has no `CLAUDE.md`, and its `.opencode` and `.pi` links load the whole framework
- Fixing a CLI that fails to list the skill - the phase records the failure and the fallback only

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `specs/system/010-app-fork-improvements/030-agent-terminal/001-skill-loading-proof/scratch/prepare-folder.sh` | Create | The idempotent recipe for the folder |
| `specs/system/010-app-fork-improvements/030-agent-terminal/001-skill-loading-proof/scratch/launch-claude.command`, `launch-opencode.command`, `launch-pi.command` | Create | One Terminal.app launcher per CLI, each writing a typescript with `script -q` |
| `specs/system/010-app-fork-improvements/030-agent-terminal/001-skill-loading-proof/scratch/proof-claude.log`, `proof-opencode.log`, `proof-pi.log`, `result.txt`, `cli-help.txt` | Create | The evidence |
| a folder outside the repository, path in `scratch/folder-path.txt` | Create | The prepared folder. `$HOME/transcriber-agent-folder` is the proposed path |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS
REQ ids run in one sequence across the P0 and P1 tables. A new requirement takes the highest REQ id plus one. validate.sh does not link ids between files.

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | With `F` as the prepared folder, `for d in .claude .opencode .pi; do test -f "$F/$d/skills/sk-cli-skilled-transcriber/SKILL.md" \|\| echo MISSING $d; done` prints nothing, `rg -c '^@AGENTS.md$' "$F/CLAUDE.md"` prints 1, and each of the three skill entries is a symbolic link (`test -L`). |
| REQ-002 | Each CLI was started in `F` through Terminal.app, and `rg -ac 'sk-cli-skilled-transcriber' scratch/proof-claude.log scratch/proof-opencode.log scratch/proof-pi.log` prints a count above 0 for each file, or `result.txt` names the CLI as `not-listed` with its fallback. |
| REQ-003 | No meeting content was sent. The prompt of each launcher asks for skill names only, `find "$F" \( -name meeting-notes -o -name local-settings.json \)` prints nothing, and no session ran the skill. |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-004 | `scratch/result.txt` holds exactly three lines, `claude listed|not-listed`, `opencode ...` and `pi ...`, and each `not-listed` line names the fallback tried and its outcome. |
| REQ-005 | `bash scratch/prepare-folder.sh "$F"` run a second time exits 0, replaces no file the operator edited and leaves the three links in place. |
| REQ-006 | The repository is unchanged by the phase: `git status --short \| wc -l` prints the same number before and after. The baseline today is 1, the untracked folder `specs/system/014-competitor-research/`. |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: `result.txt` holds three `listed` lines, so phase 002 can start on a route that works.
- **SC-002**: A `not-listed` line is acceptable only with a tried fallback, and the operator decides before phase 002.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Dependency | The three CLIs and the operator's sign-ins | A CLI that asks to sign in or to trust the folder stops the session | The operator answers the prompt, and the launcher keeps the typescript so the prompt is on record |
| Risk | The skill root holds `meeting-notes/` and `local-settings.json`, so a linked skill exposes them to any agent that chooses to read them | High | The folder's `AGENTS.md` forbids reading them in this proof, the prompt asks for names only, and phase 003 puts the same fact in the visible notice. A curated link target does not work, because the scripts resolve the library from their own path |
| Risk | A CLI follows a symlinked skill folder only in one of its search paths | Medium | `cli-help.txt` records each CLI's documented skill options before launch, and the fallback per CLI is in `plan.md` |
| Risk | A zsh function hides the binary from `script(1)` | Low | The launcher runs `zsh -l -i -c`, so the function resolves as it does in the operator's own terminal |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:nfr -->
## L2: NON-FUNCTIONAL REQUIREMENTS

N/A: the phase runs no service and ships no code. Its only limits are the three below.
<!-- /ANCHOR:nfr -->

### Performance
- **NFR-P01**: N/A - no code runs.

### Security
- **NFR-S01**: No session sends meeting text. The three prompts name no meeting and no folder of the library.
- **NFR-S02**: The prepared folder holds links and two small files, and no key, no token and no copy of the library.

### Reliability
- **NFR-R01**: The recipe is idempotent: a second run changes nothing the first run made.
- **NFR-R02**: N/A - no service.

---

<!-- ANCHOR:edge-cases -->
## L2: EDGE CASES

- Empty input: the folder does not exist yet, and the recipe creates it with `mkdir -p` and exits 0.
- Maximum input: the folder already holds an operator-edited `AGENTS.md`, and the recipe leaves it and prints `kept`.
- Failure path: a CLI is not on `PATH`, and the launcher writes `not-launched` to its log and `result.txt` names the CLI `not-listed` with that reason.
<!-- /ANCHOR:edge-cases -->

---

<!-- ANCHOR:complexity -->
## L2: COMPLEXITY ASSESSMENT

| Dimension | Score | Notes |
|-----------|-------|-------|
| Scope | 5/25 | One shell recipe, three launchers, no repository file |
| Risk | 8/25 | Three provider sign-ins and the exposed library folder |
| Research | 10/20 | Three CLI skill paths that nobody has run |
| **Total** | **23/70** | **Level 2** |
<!-- /ANCHOR:complexity -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

- Does each CLI follow a linked skill folder in its project skill path? This phase answers it.
- Where should the prepared folder live? `$HOME/transcriber-agent-folder` is the proposal, and phase 002 makes it a setting. Decision: the proof uses that path unless the operator names another.
<!-- /ANCHOR:questions -->

---
