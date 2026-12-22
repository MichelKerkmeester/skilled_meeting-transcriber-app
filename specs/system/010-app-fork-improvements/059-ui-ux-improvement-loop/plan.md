---
title: "Implementation Plan: Graph loop for iterative Skilled Transcriber UI and UX improvement"
description: "Drafts a /deep:loop graph with one rotation child loop per UI node and a bash verify helper, checked by loop.cjs check and strict spec validation."
trigger_phrases:
  - "ui ux improvement loop plan"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Graph loop for iterative Skilled Transcriber UI and UX improvement

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Markdown loop contract, bash verify helper |
| **Framework** | system-deep-loop deep-loop mode (`/deep:loop`, `loop.cjs`) |
| **Storage** | `loop-state.jsonl` per loop, written only by `loop.cjs` |
| **Testing** | `loop.cjs check`, `shellcheck`, smoke runs of `node-check.sh` |

### Overview
The parent graph holds a design item and a land item per node, then the real-window checks and the final audit. Each design item's verify reads its child rotation loop (seed, then review and design) and passes when that loop stops done, or when the node already landed. Land items and the audit fix check the commit on nested origin/main, its Spec trailer, the AI Systems mirror, two gate logs and the install.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] `/deep:loop` command, workflow, presentation, packet router and loop contract read in full
- [x] Node states read from the handover note, the packet folders and the clones

### Definition of Done
- [x] `loop.cjs check` prints ok true for the packet and all ten child folders
- [x] `shellcheck scripts/node-check.sh` exits 0
- [x] `validate.sh <packet> --strict` prints `RESULT: PASSED`

Closure note, 2026-12-18 (recD lane): the packet closes as superseded (decision-record.md ADR-001). The checks above were observed on 2026-12-12 in the old checkout. At HEAD the runner under `.skilled/` and the `nodes/` folders are absent, so they are not reproducible from this clone and stay recorded as historical, not re-run (ADR-004). The rollback plan below speaks of a git-ignored packet folder, which was true when written; the packet is tracked in the fresh public history since `6ebeae95`.
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
Parent graph over child rotation loops.

### Key Components
- **Parent `loop.md`**: node order and the single-writer rule for landing.
- **`nodes/<node>/loop.md`**: the design and review iteration with its cap; the loop contract asks for a child loop when one item hides its own repeated cycle.
- **`scripts/node-check.sh`**: one verify per evidence bar, reading notes, logs and git state only.

### Data Flow
Designer and reviewer write round notes under `nodes/<node>/rounds/`; the runner runs the verify, which reads those notes, the clone, the build cache and git, and appends the row.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`. It owns the Setup, Implementation and Verification phase checkboxes and task state.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

| Test Type | Scope | Tools |
|-----------|-------|-------|
| Unit | Contract shape and edges | `loop.cjs check` |
| Integration | Verify subcommands against live git and notes | `bash scripts/node-check.sh <sub> <node>` |
| Manual | Verdict and count consistency with throwaway notes | Temporary round notes, removed after |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|------------|------|--------|-------------------|
| `loop.cjs` | Internal | Green | No loop runs |
| `transcriber-cli ui` (node 058) | Internal | Yellow, not landed | Real-window checks wait |
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: The operator rejects the drafted loop.
- **Procedure**: Delete this git-ignored packet folder; nothing tracked changed.
<!-- /ANCHOR:rollback -->

---

<!-- ANCHOR:phase-deps -->
## L2: PHASE DEPENDENCIES

```
Setup ──► Implementation ──► Verification
```

| Phase | Depends On | Blocks |
|-------|------------|--------|
| Setup | Reading the contract | Implementation |
| Implementation | Setup | Verification |
| Verification | Implementation | Loop start |
<!-- /ANCHOR:phase-deps -->

---
