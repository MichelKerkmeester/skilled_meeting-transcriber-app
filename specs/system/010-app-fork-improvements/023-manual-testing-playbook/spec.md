---
title: "Feature Specification: Phase 23: manual-testing-playbook"
description: "Write a manual testing playbook for the whole Skilled Transcriber app in transcriber-app/manual-testing-playbook, one scenario per catalog entry, each with preconditions, steps, expected result, fail condition and needs."
trigger_phrases:
  - "manual testing playbook"
  - "phase 23 manual testing playbook"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 23: manual-testing-playbook

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1 |
| **Status** | Done: closed on 2026-12-18 in the recB lane, the 40-scenario sample run in the installed app deferred to the operator |
| **Created** | 2026-12-06 |
| **Branch** | `main` |
| **Parent Spec** | ../spec.md |
| **Phase** | 23 of 26 |
| **Predecessor** | 022-feature-catalog |
| **Successor** | 024-conversation-scenarios |
| **Handoff Criteria** | The phase's commit is on `main`, `transcriber-app/manual-testing-playbook/manual-testing-playbook.md` exists, every catalog entry has a scenario, `check_playbook_scenarios.py` ends with `violations=0`, the sk-doc validator passes and `scratch/sample.txt` names the scenarios for install point E |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

This is **Phase 23** of the Skilled Transcriber app fork improvements specification. The operator asked on 2026-12-06 for manual testing scenarios for the whole app. This phase writes one scenario per entry of the catalog of phase 022. The operator runs a sample of them by hand at install point E, in phase 026.

**Scope Boundary**: New Markdown files under `transcriber-app/manual-testing-playbook/`, one checker with its tests under `transcriber-app/fork/conversion/` and two lines in existing documents. No Swift file changes. No scenario is run in this phase, since the converted app is installed only at point E.

**Dependencies**:
- Phase 022 for the catalog, since every scenario links to one entry
- Phase 015 for the final file names
- Phase 013 for the conventions file

**Deliverables**:
- `transcriber-app/manual-testing-playbook/manual-testing-playbook.md`, the root file
- The same 16 category folders as the catalog, with one scenario file per feature, about 175 files
- `transcriber-app/fork/conversion/check_playbook_scenarios.py` with tests
- `scratch/sample.txt`, the scenarios the operator runs at install point E

**Swarm**: 20 workers at most: 7 on `go`, 7 on `vibe`, 6 on `devin` and 0 on `codex`. Work units: about 26 slices, two waves. One slice of at most eight scenario files per worker, grouped by category, each with the catalog entries of its features inlined. The counts follow the independent slices of this phase, one file in exactly one slice and one slice in one worktree, with a cap of 20. No route documents a rate limit, so the first wave starts half the workers.

**Upstream overlap**: None today. Upstream has no playbook folder on 2026-12-06.

**Upstream update cost**: Low to medium. A scenario names what the operator sees, not a line of code, so most survive an upstream change. After an upstream update each new catalog entry gets a scenario, and a scenario whose feature changed is read again.

**User-visible check after install**: This phase is the user-visible check of the whole conversion. At install point E the operator runs the 40 scenarios of `scratch/sample.txt` in the installed app and records `PASS`, `FAIL` or `SKIP` for each.

**Worth doing**: Yes. The operator asked for it. The conversion changes no logic by proof, and these scenarios are how a person sees that in the running app.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
The app has more than 700 automated tests, and none of them is a person using the app. After the conversion and after every upstream merge the operator has no list to walk through that says: do this, expect that.

### Purpose
The operator can test any feature of the app by hand from a written scenario that says what is needed, what to do, what to expect and what counts as a fail.

### Rules Applied
Quoted from the skill files, with their paths.

- `.skilled/skills/sk-doc/sk-create-manual-testing-playbook/SKILL.md` section 3, the section order of a scenario file: "`## 1. OVERVIEW` / `## 2. SCENARIO CONTRACT` / `## 3. TEST EXECUTION` / `## 4. REFERENCES` or `## 4. SOURCE FILES` / `## 5. SOURCE METADATA`".
- Section 5: "Define stable feature IDs using a consistent `{PREFIX}-{NNN}` pattern." The nine fields are "Feature ID, Feature Name, Scenario Objective, Exact Prompt, Exact Command Sequence, Expected Signals, Evidence, Pass/Fail Criteria and Failure Triage."
- Section 6: "Do not classify scenarios outside the `PASS` / `FAIL` / `SKIP` enum. A `SKIP` must name a specific sandbox or runtime blocker."
- Section 8: "Link scenarios back to the matching feature catalog entry when a catalog exists." and "Explicitly document exceptions when no matching catalog entry exists."
- Section 4: "A manual scenario is incomplete until its `PASS`, `FAIL` or `SKIP` outcome, its reason and its evidence paths are saved in the skill's `benchmark/reports/<dated-run-label>/` folder."
- Templates: `.skilled/skills/sk-doc/sk-create-manual-testing-playbook/assets/manual-testing-playbook-template.md` and `manual-testing-playbook-snippet-template.md`.
- The package validator is `node .skilled/skills/sk-doc/sk-create-manual-testing-playbook/scripts/validate-playbook-package.cjs --package <folder> --repo-root . --coverage`. It was read and not run on a folder outside a skill.

How the operator's five fields sit in the nine sk-doc fields:

| Operator's field | Where it stands |
|------------------|-----------------|
| Preconditions | A `Preconditions` list in `## 2. SCENARIO CONTRACT`, before the nine fields |
| Steps | Exact Command Sequence, as numbered steps in the app or one-line commands |
| Expected result | Expected Signals |
| What counts as a fail | Pass/Fail Criteria, with one `FAIL when` sentence or more |
| Needs | A `Needs:` line in `## 2. SCENARIO CONTRACT` with values from `recording`, `calendar-event`, `network-backend`, `api-key`, `model-download`, `permission` or `none` |
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
group                                         features  fork patches
dictation                                           10  none
transcription models and the Models page            16  0011, 0013
meeting recording and capture                       12  0010, 0011, 0013
meeting detection and calendar                      11  0001, 0007
meetings library and detail                         10  0010, 0013
summaries and templates                             14  0006, 0008
meeting chat                                        10  0012
dictionary and vocabulary                            9  0004, 0013, 0014
transcript cleanup                                   8  none
search, timeline and insights                        9  0005, 0012
screen memory and feedback capture                   9  none
typing suggestions                                   4  none
computer use                                         4  none
export, import and hooks                             8  0003, 0009, 0013
transcriber-cli leaf commands                            21  0005
app shell and settings                              20  0002 (README only)
total                                        about 175  20 fork-touched: 10 added, 10 changed

Needs by group, from the same reading: dictation needs a microphone and a downloaded model. Meeting capture needs a recording. Detection needs a calendar event. Summaries and chat need the network backend. Cloud transcription needs an API key. The CLI and most of the app shell need nothing.
Existing playbooks: root `manual-testing-playbook/` holds 16 files for the skill. `transcriber-app/manual-testing-playbook` does not exist.
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- One scenario file per catalog entry, with a stable id `MUE-NNN`
- The nine sk-doc fields, the `Preconditions` list and the `Needs:` line in each
- A link from each scenario to its catalog entry
- A fixture section in the root file: an invented script the operator reads aloud to make a test recording, and an invented calendar event to create
- The checker and its tests
- The proposed sample for install point E

### Out of Scope
- Running the scenarios. Phase 026 runs the sample
- Conversation scenarios for the skill. Phase 024
- Automated UI tests
- Any scenario that reads or changes the library by any way other than the app or `transcriber-cli` itself
- Real meetings, real names, real addresses or real keys in any scenario

### Files to Change

Source paths are relative to the system folder. `$S` is `transcriber-app/native/sources` and `$T` is `transcriber-app/native/tests/transcriber-tests`. Counts were measured on 2026-12-06 at commit `dce2325`, with patches 0001 to 0014 applied.

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `transcriber-app/manual-testing-playbook/manual-testing-playbook.md` | Create | Root file with the scenario index, the fixtures and the run rules |
| `transcriber-app/manual-testing-playbook/<category>/<feature>.md`, about 175 files in 16 folders | Create | One scenario per catalog entry |
| `transcriber-app/fork/conversion/check_playbook_scenarios.py` | Create | The scenario checker |
| `transcriber-app/fork/conversion/test_check_playbook_scenarios.py` | Create | Its tests |
| `transcriber-app/fork/README.md` | Modify | One line that names the playbook and the checker |
| `USER-GUIDE.md` | Modify | A short procedure: how to run a scenario and where the result goes |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS
REQ ids run in one sequence across the P0 and P1 tables. A new requirement takes the highest REQ id plus one. validate.sh does not link ids between files.

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | Every catalog entry has exactly one scenario file with the same category and name, and the scenario links to the entry. |
| REQ-002 | Every scenario has the five sk-doc sections in order, the nine fields, a `Preconditions` list and a `Needs:` line whose values come from the fixed list. |
| REQ-003 | Every scenario states one `FAIL when` sentence or more that an observer can decide without reading code. |
| REQ-004 | No scenario holds an email address, a key, a real name or real meeting content. Fixtures are invented and say so. |
| REQ-005 | No scenario tells the operator to write the database, to edit `config.json` or to open the support folder. Every step goes through the app or one `transcriber-cli` command. |
| REQ-006 | Scenario ids are unique and run `MUE-001` upward with no gap. |
| REQ-007 | The playbook passes the sk-doc playbook validator with `--coverage`, or the fallback named in `scratch/validator.txt`. |
| REQ-009 | No Swift file changes, and the gate and the build pass. |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-008 | `scratch/sample.txt` names 40 scenarios: every fork-added and every fork-changed feature, and upstream ones from all 16 groups by the table in `plan.md`. |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: `python3 -I transcriber-app/fork/conversion/check_playbook_scenarios.py --playbook transcriber-app/manual-testing-playbook --catalog transcriber-app/feature-catalog | tail -1` ends with `violations=0`
- **SC-002**: the count of scenario files equals the count of catalog entries
- **SC-003**: the validator passes
- **SC-004**: the operator can run a scenario from its file alone
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | A scenario expects something the app does not do | High | The brief inlines the catalog entry and its anchored code. The orchestrator reads two scenarios per slice in full. The sample at E finds the rest, and a wrong scenario found there is a fix to the scenario, recorded as such |
| Risk | A scenario leaks private content through an example | High | The brief forbids real content and gives the invented fixtures. The checker searches for address and key patterns, and the review reads for names |
| Risk | A scenario asks for a step that changes the library in a way the operator did not want | Medium | Scenarios that change something use the test recording of the fixtures and say how to undo. The checker refuses `sqlite3`, `transcriber.db` and `config.json` in a step |
| Risk | The sk-doc validator refuses a folder outside a skill | Medium | The first task tries it. The fallback is `validate_document.py` per file plus the checker |
| Dependency | The catalog of phase 022 | High | The phase starts only on its commit |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:nfr -->
## L2: NON-FUNCTIONAL REQUIREMENTS
<!-- /ANCHOR:nfr -->

### Performance
- **NFR-P01**: A wave of 20 workers finishes its slices in under 45 minutes. One scenario takes the operator 2 to 10 minutes to run.

### Security
- **NFR-S01**: No dispatch brief holds meeting content, a personal name, an email address or a key. A brief names upstream source paths and convention rules only.

### Reliability
- **NFR-R01**: A scenario that fails its check twice is written by the orchestrator in the short form: one precondition, three steps, one expected signal and one fail sentence.

---

<!-- ANCHOR:edge-cases -->
## L2: EDGE CASES

- A feature this setup keeps off: the scenario exists, its preconditions name the setting that must be on, and the run result at E is `SKIP` with that reason.
- A feature that needs a paid key the operator does not hold: `Needs: api-key`, and the result is `SKIP` with that reason.
- A feature with no visible result, such as a background cleanup: the expected signal is a line of `transcriber-cli` output or a visible state in the app.
- A destructive feature, such as deleting a meeting: the scenario uses only the test recording made from the fixture script.
- A CLI command: the step is one line, and the expected signal is its exit status and one line of output.
<!-- /ANCHOR:edge-cases -->

---

<!-- ANCHOR:complexity -->
## L2: COMPLEXITY ASSESSMENT

| Dimension | Score | Notes |
|-----------|-------|-------|
| Scope | 20/25 | About 179 new files |
| Risk | 12/25 | A wrong scenario wastes the operator's time, and an example can leak |
| Research | 12/20 | Each scenario follows from a catalog entry |
| **Total** | **44/70** | **Level 2** |
<!-- /ANCHOR:complexity -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

- Answered on 2026-12-06, N2: 40 app scenarios and 6 conversations at install point E.
- Answered, N4: run records are kept in git with an id, a verdict and one line of reason.
- Answered, N5: one scenario per feature.
- Not known: whether `validate-playbook-package.cjs` accepts a folder outside a skill.
<!-- /ANCHOR:questions -->

---
