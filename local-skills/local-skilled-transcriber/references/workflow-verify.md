---
title: "Workflow Verify: shared sk-code doctrine pointer"
description: "Points at the single shared verify doctrine in the Skilled sk-code hub instead of copying it locally."
trigger_phrases:
  - "skilled transcriber verify workflow"
  - "shared sk-code verify doctrine"
  - "local verify pointer"
importance_tier: important
contextType: general
version: 1.0.0.0
---

# Workflow Verify - Shared Doctrine Pointer

The verify phase uses the single shared doctrine in the Skilled `sk-code` hub. This local file exists so the surface has a stable entry and never forks a stale copy.

---

## 1. OVERVIEW

### Purpose

Point verification at `sk-code/shared/references/workflow-verify.md` in the Skilled checkout. That file owns evidence, baseline and delta, falsifiers, blind spots and the completion claim gate.

### When to Use

- Before any done, complete, fixed or passing claim about app work.
- When collecting final proof and the residual risks.

---

## 2. SHARED SOURCE

- Path in the Skilled checkout: `.skilled/skills/sk-code/shared/references/workflow-verify.md`.
- Path in a wired workspace: `.skilled/skills/sk-code/shared/references/workflow-verify.md` through the repository link.
- The doctrine is one file. No local copy is kept.

---

## 3. LOCAL APP EVIDENCE

- The two-gate rule, build line, checkers and screenshots: `references/verification.md`.
- Verification checklist: `assets/checklists/skilled-transcriber-verification-checklist.md`.
- Gate and screenshot details: `references/testing/gate.md` and `references/testing/screenshots.md`.
