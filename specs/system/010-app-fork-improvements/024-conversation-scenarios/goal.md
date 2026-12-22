---
title: "Goal: Conversation scenarios for the meeting agent skill"
description: "The durable directive this packet executes against and the criteria that decide when it is done."
trigger_phrases:
  - "packet goal"
  - "durable directive"
  - "completion criteria"
  - "goal binding"
importance_tier: "important"
contextType: "planning"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/024-conversation-scenarios"
    last_updated_at: "2026-12-18T20:00:00Z"
    last_updated_by: "recb-lane"
    recent_action: "Closed the 024 records in the recB lane on 2026-12-18"
    next_safe_action: "Operator runs the 6 sample conversations at install point E"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "create-goal-2026-12-06"
      parent_session_id: null
    completion_pct: 83
    open_questions: []
    answered_questions: []
---
# Goal: Conversation scenarios for the meeting agent skill

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Add 12 conversation scenarios to the skill's playbook in `manual-testing-playbook/conversations/`, each a scripted chat with this repository's meeting agent that names the skill rule it tests, the behaviour expected and what counts as a fail.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | The scenarios extend the root `manual-testing-playbook/` and link to the root `feature-catalog/`. They test the skill, not the chat inside the app |
| D2 | Each uses the sk-doc conversation style: one `json conversation` block, the first `send` equal to the prompt and no coaching |
| D3 | No script leads to a change of the library. Where the skill asks for a yes, the script answers no |
| D4 | Conversations are run by hand by the operator. A record holds the id, the verdict and one line of reason, never the reply |
| D5 | Workers run on `go`, `vibe` and `devin`. `codex` reads every script against the skill, and a DeepSeek worker reads what `codex` wrote |

<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [x] `grep -rl 'json conversation' manual-testing-playbook/conversations | wc -l` prints 12. Evidence: re-run on 2026-12-18 in the recB lane prints 12, and `git ls-files manual-testing-playbook/conversations/` prints 12 tracked files
- [x] `node .skilled/skills/sk-doc/sk-create-manual-testing-playbook/scripts/validate-playbook-package.cjs --package manual-testing-playbook --repo-root . --coverage` ends with `violations=0`. Evidence: re-run on 2026-12-18 in the recB lane from the Skilled checkout prints `PASS package=manual-testing-playbook ... violations=0 warnings=0`, exit 0 (the root playbook grew to 31 scenarios through later packets)
- [x] This phase's `scratch/second-read.md` holds no open finding. Evidence: AC-002 records `Open findings: 0` observed on 2026-12-08. `scratch/` is gitignored (`.gitignore:41`), so the file is absent from a fresh clone by design
- [x] `git status --short -- transcriber-app SKILL.md ROUTER.md references scripts` prints nothing before the timeline line is added. Evidence: AC-009 records the clean status observed on 2026-12-08 before the timeline line. Packet 074 later moved `transcriber-app/` to `app/`
- [x] This phase's `scratch/sample.txt` holds 6 scenario ids. Evidence: AC-008 records the count 6 observed on 2026-12-08. `scratch/` is gitignored (`.gitignore:41`), so the file is absent from a fresh clone by design
- [ ] This phase's `scratch/commit.txt` holds a commit id that `main` contains. Open at the recB head: the 2026-12-17 fresh-history rewrite orphaned the phase's commit id, so no commit id of this phase is an object `main` contains in this clone. The content is tracked at HEAD via `6ebeae95`
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:log -->
## 4. LOG

Everything below is VOLATILE. It is not part of the directive, it is not copied
into the objective, and it is expected to grow. Progress, evidence, deviations
and findings belong here.

### Progress

| Item | State | Evidence |
|------|-------|----------|
| Goal authored | Done | `create-goal-auto.yaml` run 2026-12-06 with operation `phase-add`, from this phase's spec.md, acceptance-criteria.md, plan.md and tasks.md |
| Built | Done, tracked at HEAD via the 2026-12-17 fresh-history root `6ebeae95` | 12 scenarios, validator violations=0, sample of 6, second read with no open finding, review part 18, 2026-12-08 |
| Records closed | Done 2026-12-18 | recB lane: spec.md Status, this log, acceptance-criteria.md closure statement, tasks.md completion criteria and implementation-summary.md updated. Operator items listed there and never ticked |

### Deviations and findings

| Item | Note |
|------|------|
| Operator answers | The decisions follow the operator's answers of 2026-12-06 to questions Q1 to Q8 of `../spec.md`: the tree becomes the source, every Swift file is renamed to kebab-case and Q3 to Q8 as recommended. The goal was written again that day for the new model |
| Four routes | The operator widened the executor pool on 2026-12-06 to four routes with up to 20 workers. The worker split of this phase stands in the orchestration and delegation section of `plan.md` |
| Timeline line | `references/history-and-open-items.md` got one line, as the tasks require. The run brief also says references/ never changes, so the report names it with the undo |
| Routes | `devin` was out on a spent weekly quota. `go` and `vibe` wrote the slices |
<!-- /ANCHOR:log -->
