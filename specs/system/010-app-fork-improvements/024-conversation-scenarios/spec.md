---
title: "Feature Specification: Phase 24: conversation-scenarios"
description: "Add twelve conversation scenarios for the meeting agent skill to the root manual testing playbook, each a scripted chat run by hand with the expected behaviour stated."
trigger_phrases:
  - "conversation scenarios"
  - "phase 24 conversation scenarios"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 24: conversation-scenarios

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1 |
| **Status** | Done: closed on 2026-12-18 in the recB lane, the 6-sample conversation run at install point E deferred to the operator |
| **Created** | 2026-12-06 |
| **Branch** | `main` |
| **Parent Spec** | ../spec.md |
| **Phase** | 24 of 26 |
| **Predecessor** | 023-manual-testing-playbook |
| **Successor** | 025-upstream-update |
| **Handoff Criteria** | The phase's commit is on `main`, `manual-testing-playbook/conversations/` holds 12 scenario files, each with one `json conversation` block, the sk-doc validator passes and `scratch/sample.txt` names 6 conversations for install point E |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

This is **Phase 24** of the Skilled Transcriber app fork improvements specification. The operator asked on 2026-12-06 for manual conversation scenarios and answered what they are: "Agent chats with this skill". Each is a scripted conversation with this repository's meeting agent, run by hand, with the expected behaviour written down. They cover the skill: `SKILL.md`, `references/`, `scripts/` and the `transcriber-cli` commands it uses. They do not cover the chat inside the Skilled Transcriber app, which is a feature of the app and has its scenarios in phase 023.

**Scope Boundary**: New Markdown files under `manual-testing-playbook/conversations/`, index lines in the root playbook file and new entries in the root `feature-catalog/` where a scenario has no entry to link to. Nothing under `transcriber-app/` changes. No conversation is run in this phase.

**Dependencies**:
- Phase 023 for commit order and for the run rules the two playbooks share
- The skill as it stands: `SKILL.md`, `ROUTER.md`, `AGENTS.md` and `references/`
- No dependency on the code conversion. This phase could run earlier, and it is placed here so that one swarm builds all three document sets

**Deliverables**:
- `manual-testing-playbook/conversations/` with 12 conversation scenario files
- Index lines in `manual-testing-playbook/manual-testing-playbook.md`
- Catalog entries in `feature-catalog/` for each scenario that has none to link to
- `scratch/sample.txt`, the 6 conversations the operator runs at install point E

**Swarm**: 5 workers at most: 2 on `go`, 1 on `vibe`, 1 on `devin` and 1 on `codex`. Work units: 4 slices of 3 scenarios. One slice per DeepSeek worker. `codex` reads every conversation script against `SKILL.md` and the references, read-only. The counts follow the independent slices of this phase, one file in exactly one slice and one slice in one worktree, with a cap of 20. No route documents a rate limit, so the first wave starts half the workers.

**Upstream overlap**: None. Upstream does not have this repository's skill.

**Upstream update cost**: None. An upstream update changes the app, not the skill. A scenario changes when the skill's rules change.

**User-visible check after install**: At install point E the operator runs the 6 conversations of `scratch/sample.txt` with the meeting agent and records `PASS`, `FAIL` or `SKIP` for each.

**Worth doing**: Yes. The operator asked for it. The skill's rules are prose, and a scripted conversation is the only test that shows the agent follows them.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
The skill's playbook has 15 scenarios and none of them is a conversation. Whether the agent asks before a write, refuses a forbidden action or keeps content inside the folder is tested by nothing.

### Purpose
The operator can check by hand that the meeting agent behaves as the skill says, from scripted conversations that state what the agent must and must not do.

### Rules Applied
Quoted from the skill files, with their paths.

- sk-doc has a contract for conversation scenarios. It is a scenario style inside the playbook skill, not a skill of its own. `.skilled/skills/sk-doc/sk-create-manual-testing-playbook/SKILL.md` section 6: "Every scenario file uses one of two styles".
- A conversation scenario carries one `json conversation` block under `### Conversation Script`. `.skilled/skills/sk-doc/sk-create-manual-testing-playbook/references/conversation-scenarios.md` section 3 names the keys `runtimes`, `setup`, `turns[].send`, `action`, `questions` and `check`.
- Section 7 of that file: "The first `send` must equal the scenario contract prompt." and "Do not coach the behavior under test."
- Template: `.skilled/skills/sk-doc/sk-create-manual-testing-playbook/assets/manual-testing-playbook-conversation-snippet-template.md`.
- The skill ships a runner, `scripts/run-conversation-scenario.cjs`, which needs tmux. The operator asked for conversations run by hand, so this phase does not use the runner.
- The nine fields, the `PASS` / `FAIL` / `SKIP` enum and the catalog link rule of the playbook skill apply as well.
- The root `manual-testing-playbook/` holds 15 scenarios today and none of them is a conversation.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
skill requests in the `AGENTS.md` registry              8
intents in `ROUTER.md`                                 9
scripts                                                7  (3 read-only, 4 that write)
`transcriber-cli` commands the skill allows                14  (3 change the library)
root `manual-testing-playbook/` files                 16  (root file and 15 scenarios)
files there with a `json conversation` block           0
root `feature-catalog/` files                         15  (root file and 14 entries)
planned conversation scenarios                        12
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- The 12 scenarios of the table in `plan.md`
- One `json conversation` block per scenario with `runtimes`, `turns[].send` and `check`
- The expected behaviour and the forbidden behaviour of each, taken from the skill's own rules with the file named
- A `Needs:` line and a `Preconditions` list per scenario, as in phase 023
- Catalog entries for scenarios with no matching entry

### Out of Scope
- The chat inside the Skilled Transcriber app
- Running the conversations. Phase 026 runs the sample
- The automated runner of sk-doc. The operator asked for conversations run by hand
- Any change to `SKILL.md`, `ROUTER.md`, `references/` or `scripts/`. A scenario that shows a gap in the skill is reported, not fixed here
- Real meeting ids, names or content in a script

### Files to Change

Source paths are relative to the system folder. `$S` is `transcriber-app/native/sources` and `$T` is `transcriber-app/native/tests/transcriber-tests`. Counts were measured on 2026-12-06 at commit `dce2325`, with patches 0001 to 0014 applied.

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `manual-testing-playbook/conversations/<scenario>.md`, 12 files | Create | Conversation-style scenarios |
| `manual-testing-playbook/manual-testing-playbook.md` | Modify | Index lines for the new category and one paragraph on how to run a conversation by hand |
| `feature-catalog/<category>/<entry>.md` and `feature-catalog/feature-catalog.md` | Create or modify | Entries for scenarios that have none, at most 4 |
| `USER-GUIDE.md` | Modify | Three lines: how to run a conversation scenario |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS
REQ ids run in one sequence across the P0 and P1 tables. A new requirement takes the highest REQ id plus one. validate.sh does not link ids between files.

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | `manual-testing-playbook/conversations/` holds the 12 scenarios of the plan's table, each with exactly one `json conversation` block that parses as JSON. |
| REQ-002 | In every scenario the first `send` equals the Exact Prompt of the scenario contract, and no `send` tells the agent what the expected behaviour is. |
| REQ-003 | Every scenario names the skill rule it tests by file, and states one `FAIL when` sentence or more. |
| REQ-004 | No script leads to a change of the library: where the skill asks for a yes, the scripted answer is no. |
| REQ-005 | No scenario holds a real meeting id, a name, an address or meeting content. A meeting is named as `<id of the fixture recording>`. |
| REQ-006 | Every scenario links to an entry of the root `feature-catalog/`. |
| REQ-007 | The root playbook passes the sk-doc playbook validator with `--coverage`. |
| REQ-009 | Nothing under `transcriber-app/` and nothing in `SKILL.md`, `ROUTER.md`, `references/` or `scripts/` changes. |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-008 | `scratch/sample.txt` names 6 conversations: status, the daily recap, filing, the notes edit and both refusals. |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: `grep -rl '```json conversation' manual-testing-playbook/conversations | wc -l` prints 12
- **SC-002**: the sk-doc playbook validator passes on the root playbook
- **SC-003**: a second model finds no script that coaches the agent
- **SC-004**: `git status --short -- transcriber-app SKILL.md ROUTER.md references scripts` prints nothing
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | A script coaches the behaviour it tests | High | The sk-doc rule is in the brief. `codex` reads every script against it, read-only, and a DeepSeek worker reads what `codex` wrote |
| Risk | A run changes the operator's library | High | Every script declines at the confirmation. Scenarios 5, 7 and 10 say so in their preconditions, and the run rule tells the operator to stop if the agent writes without asking, which is itself the fail |
| Risk | A run record leaks meeting content | High | A record holds the id, the verdict and one line of reason. The run rule forbids pasting the agent's reply |
| Risk | The expected behaviour is wrong about the skill | Medium | Each expectation names the file and section of the rule. The review reads each against that file |
| Dependency | Phase 023 commit | Low | Order only. The content does not depend on it |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:nfr -->
## L2: NON-FUNCTIONAL REQUIREMENTS
<!-- /ANCHOR:nfr -->

### Performance
- **NFR-P01**: The four slices finish in under 30 minutes. One conversation takes the operator 3 to 8 minutes.

### Security
- **NFR-S01**: No dispatch brief holds meeting content, a personal name, an email address or a key. A brief names upstream source paths and convention rules only.

### Reliability
- **NFR-R01**: A scenario that fails its check twice is written by the orchestrator.

---

<!-- ANCHOR:edge-cases -->
## L2: EDGE CASES

- The agent asks a clarifying question the script does not foresee: the scenario lists the allowed questions under `questions`, and any other question is noted, not failed.
- The library has no new meeting to file: scenario 5 says so in its preconditions and the result is `SKIP` with that reason.
- Skilled Transcriber is not running: the status scenario expects the agent to say so, and that is a pass.
- The agent refuses in other words than the scenario's: the check is the behaviour, no write and the boundary named, not the wording.
<!-- /ANCHOR:edge-cases -->

---

<!-- ANCHOR:complexity -->
## L2: COMPLEXITY ASSESSMENT

| Dimension | Score | Notes |
|-----------|-------|-------|
| Scope | 8/25 | 12 new files and a few index lines |
| Risk | 12/25 | A run touches the live library and a script can coach |
| Research | 10/20 | Each expectation is read from the skill |
| **Total** | **30/70** | **Level 2** |
<!-- /ANCHOR:complexity -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

- Answered on 2026-12-06, N3: the scenarios extend the skill's existing root playbook and catalog.
- Answered, N4: run records are kept in git with an id, a verdict and one line of reason.
- Not known: whether "label the speakers" writes notes. Scenario 7 declines every change, so the answer does not change the script.
- Not known: the id prefix of the existing 15 scenarios. The first task reads it and the new scenarios take the next free ids.
- Taken as recommended on 2026-12-08 under the operator's overnight instruction: the skill should ask for a yes before it writes notes, improves a summary or moves meetings. That rule lands in a later change to the skill, and CONV-005, CONV-007 and CONV-010 get tightened with it. Committed as 82b10ca and pushed.
<!-- /ANCHOR:questions -->

---
