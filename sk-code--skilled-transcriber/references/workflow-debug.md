---
title: "Workflow Debug: shared sk-code doctrine pointer"
description: "Points at the single shared debug doctrine in the Skilled sk-code hub instead of copying it locally."
trigger_phrases:
  - "skilled transcriber debug workflow"
  - "shared sk-code debug doctrine"
  - "local debug pointer"
importance_tier: important
contextType: general
version: 1.0.0.0
---

# Workflow Debug - Shared Doctrine Pointer

The debug phase uses the single shared doctrine in the Skilled `sk-code` hub. This local file exists so the surface has a stable entry and never forks a stale copy.

---

## 1. OVERVIEW

### Purpose

Point debug work at `sk-code/shared/references/workflow-debug.md` in the Skilled checkout. That file owns root-cause diagnosis, controlled experiments, scoped repair and the stop rule after repeated failures.

### When to Use

- When a gate, build, checker or test fails in this repository.
- When a symptom needs a reproducible cause before a fix.

---

## 2. SHARED SOURCE

- Path in the Skilled checkout: `.skilled/skills/sk-code/shared/references/workflow-debug.md`.
- Path in a wired workspace: `.skilled/skills/sk-code/shared/references/workflow-debug.md` through the repository link.
- The doctrine is one file. No local copy is kept.

---

## 3. LOCAL APP EVIDENCE

- Gate logs, flakes and build caches: `references/debugging.md`.
- Debugging checklist: `assets/checklists/skilled-transcriber-debugging-checklist.md`.
- Gate mechanics: `references/testing/gate.md`.
