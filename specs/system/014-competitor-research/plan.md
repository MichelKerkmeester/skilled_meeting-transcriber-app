---
title: "Implementation Plan: Competitor research: what Skilled Transcriber can learn from open-source meeting apps"
description: "Run one deep-research fan-out over seven competitor clones and the Skilled Transcriber source, then merge the lineages into one ranked synthesis."
trigger_phrases:
  - "competitor research plan"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Competitor research: what Skilled Transcriber can learn from open-source meeting apps

<!-- SPECKIT_LEVEL: 1 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY
<!-- FILL: Fill the stack row and write three sentences: what changes, where, and how you will prove it. GOOD: Change one bash script. Add one `--keep <n>` option. Prove it with an archive count. WEAK: This plan describes the implementation. -->

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Markdown and JSON research artifacts |
| **Framework** | `/deep:research:auto` fan-out workflow |
| **Storage** | Files under `research/` |
| **Testing** | `validate.sh --strict` and a spot-check of cited lines |

### Overview
Five lineages read the competitor clones and the Skilled Transcriber source in parallel. Three run DeepSeek for ten iterations each and two run GPT Luna for five each. The merge step joins their findings and the synthesis ranks the ideas.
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
- [x] All acceptance criteria met
- [x] `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/014-competitor-research --strict` prints `RESULT: PASSED`
- [x] Docs updated (spec/plan/tasks)
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE
<!-- FILL: Name the pattern in three words, then list the one component that changes. Name what fails today without each component you add, or drop it. GOOD: Single script branch. The component is `scripts/rotate-logs.sh`. WEAK: Standard architecture. -->

### Pattern
Parallel research fan-out

### Key Components
- **`research/lineages/`**: One folder per lineage with its iterations, deltas and state.
- **`research/research.md`**: The merged synthesis with the ranked ideas.

### Data Flow
Each lineage reads source files and writes iteration files. The merge step joins the lineage registries. The synthesis reads every iteration and writes `research/research.md`.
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

Open every file and line that `research/research.md` cites and confirm it shows the claim. Then run `validate.sh --strict` on the packet.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES
<!-- FILL: List each tool the change needs, or write `None`. GOOD: `bash` and `awk`. No new package. WEAK: Usual dependencies. -->

`pi` with the LLM Gateway and OpenAI providers, `node` and the seven clones in `specs/system/context/repositories/`. No new package.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN
<!-- FILL: Name the trigger and the one command that reverts the change. GOOD: Trigger: `--keep 3` removes an archive newer than the three kept. Revert the one commit. WEAK: Roll back if needed. -->

Trigger: the synthesis proves wrong or unwanted. Delete `specs/system/014-competitor-research/`. Nothing outside the packet changed.
<!-- /ANCHOR:rollback -->

---

