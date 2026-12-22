---
title: "Implementation Plan: Competitor idea designs for the Skilled Transcriber fork"
description: "Run a four-lineage deep-research fan-out in expansive mode over thirteen competitor ideas, merge the lineages and synthesize one ranked design set."
trigger_phrases:
  - "competitor idea designs plan"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Competitor idea designs for the Skilled Transcriber fork

<!-- SPECKIT_LEVEL: 1 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY
<!-- FILL: Fill the stack row and write three sentences: what changes, where, and how you will prove it. GOOD: Change one bash script. Add one `--keep <n>` option. Prove it with an archive count. WEAK: This plan describes the implementation. -->

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Markdown and JSONL state written by the deep-research fan-out runner |
| **Framework** | `/deep:research:auto` with `fanout-run.cjs`, `cli-pi` and `cli-mistral-vibe` |
| **Storage** | Files under `research/` in this packet |
| **Testing** | `validate.sh --strict` and a source-tag check on `research/research.md` |

### Overview
Four lineages run five iterations each in expansive depth mode. Two use DeepSeek V4.1 Flash through LLM Gateway on `cli-pi` and two use `deepseek-flash` on `cli-mistral-vibe`. The runner merges their registries and one synthesis ranks the designs.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES
<!-- FILL: Turn each gate into a check a command can answer. Keep the boxes unticked until they pass. GOOD: `ls scripts/rotate-logs.sh` prints the path and `ls logs/archive | wc -l` prints 10 before the task starts. WEAK: The team agrees the plan is ready. -->

### Definition of Ready
- [x] Problem statement clear and scope documented
- [x] Success criteria measurable
- [x] Dependencies identified

### Definition of Done
- [ ] All acceptance criteria met
- [ ] `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/012-competitor-idea-designs --strict` prints `RESULT: PASSED`
- [ ] Docs updated (spec/plan/tasks)
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE
<!-- FILL: Name the pattern in three words, then list the one component that changes. Name what fails today without each component you add, or drop it. GOOD: Single script branch. The component is `scripts/rotate-logs.sh`. WEAK: Standard architecture. -->

### Pattern
Fan-out research loop

### Key Components
- **Frontier seed**: six depth-1 questions that group the thirteen ideas by theme.
- **Lineages**: `gateway-1`, `gateway-2`, `vibe-1` and `vibe-2`, each dealt a share of the seed.
- **Merge and synthesis**: `fanout-merge.cjs` consolidates the registries and one synthesis writes `research/research.md`.

### Data Flow
The seed deals frontier nodes round-robin to the lineages. Each lineage writes iterations, deltas and a registry under its own folder. The merge reads those folders and the synthesis reads the iteration files.
<!-- /ANCHOR:architecture -->


---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES
<!-- FILL: Point to `tasks.md` and name the three phases in one line. GOOD: Setup reads `scripts/rotate-logs.sh` and counts the archives. Implementation adds `--keep` to `scripts/rotate-logs.sh`. Verification runs `scripts/rotate-logs.sh --keep 3` and counts 3. WEAK: See tasks. -->

Follow the ordered tasks in `tasks.md`. It owns the Setup, Implementation and Verification phase checkboxes and task state.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY
<!-- FILL: Name the one command you will run and the output it must print. GOOD: `ls logs/archive | wc -l` prints 3 after `--keep 3` and 10 after a plain run. WEAK: Test it manually. -->

`bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/012-competitor-idea-designs --strict` prints `RESULT: PASSED`. A spot check opens five cited `[SOURCE: path:line]` tags and confirms each line.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES
<!-- FILL: List each tool the change needs, or write `None`. GOOD: `bash` and `awk`. No new package. WEAK: Usual dependencies. -->

`node` 24 or later, `pi`, `vibe` 3.2.1 and the repository `.skilled`, `.pi` and `.vibe` links. No new package.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN
<!-- FILL: Name the trigger and the one command that reverts the change. GOOD: Trigger: `--keep 3` removes an archive newer than the three kept. Revert the one commit. WEAK: Roll back if needed. -->

The packet is git-ignored and holds only research output. Trigger: a corrupted run. Move `research/` to a dated folder and rerun with `--restart`.
<!-- /ANCHOR:rollback -->

---
