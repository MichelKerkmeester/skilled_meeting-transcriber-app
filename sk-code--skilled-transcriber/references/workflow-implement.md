---
title: "Workflow Implement: shared sk-code doctrine pointer"
description: "Points at the single shared implement doctrine in the Skilled sk-code hub instead of copying it locally."
trigger_phrases:
  - "skilled transcriber implement workflow"
  - "shared sk-code implement doctrine"
  - "local implement pointer"
importance_tier: important
contextType: general
version: 1.0.0.0
---

# Workflow Implement - Shared Doctrine Pointer

The implement phase uses the single shared doctrine in the Skilled `sk-code` hub. This local file exists so the surface has a stable entry and never forks a stale copy.

---

## 1. OVERVIEW

### Purpose

Point implement work at `sk-code/shared/references/workflow-implement.md` in the Skilled checkout. That file owns reading before writing, pre-write restraint, the smallest correct edit and the handoff to quality and verification.

### When to Use

- Before writing or changing app behavior under `app/`.
- When a task starts an implementation in this repository.

---

## 2. SHARED SOURCE

- Path in the Skilled checkout: `.skilled/skills/sk-code/shared/references/workflow-implement.md`.
- Path in a wired workspace: `.skilled/skills/sk-code/shared/references/workflow-implement.md` through the repository link.
- The doctrine is one file. No local copy is kept.

---

## 3. LOCAL APP EVIDENCE

- Swift specifics: `references/swift/skilled-transcriber-swift.md`.
- SwiftUI and design system: `references/swiftui/design-system.md` and `references/swiftui/components.md`.
- Build and land: `references/build-and-land.md`.
- Testing: `references/testing/swift-testing.md` and `references/testing/gate.md`.
