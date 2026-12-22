---
title: "Implementation Plan: Phase 1: Token tiers"
description: "Outline plan for phase 1 of the Skilled Transcriber component library: Three explicit token tiers over `TranscriberTheme`, recursive convention readers and a recorded ratchet baseline, with an empty screenshot diff."
trigger_phrases:
  - "Skilled Transcriber token tiers plan"
importance_tier: "normal"
contextType: "planning"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 1: Token tiers

<!-- SPECKIT_LEVEL: 1 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift (package tools version 5.9), SwiftUI and AppKit on macOS |
| **Framework** | SwiftUI style protocols, Swift Package Manager target `TranscriberApp` |
| **Storage** | None |
| **Testing** | Swift Testing (`swift test`), the opt-in screenshot reference render suite |

### Overview
Three explicit token tiers over `TranscriberTheme`, recursive convention readers and a recorded ratchet baseline, with an empty screenshot diff. This is an outline plan written with the research; it is refined with `/speckit:plan` when the phase starts and the operator has answered the parent's open questions.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [ ] Problem statement clear and scope documented
- [ ] Success criteria measurable
- [ ] Dependencies identified, including the operator decisions the phase needs

### Definition of Done
- [ ] All P0 acceptance criteria met
- [ ] `swift test` exits 0 and the screenshot render diff is empty or operator-approved
- [ ] Docs updated (spec, plan, tasks, component pages, changelog bullet)
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
Style-protocol component layer over three token tiers.

### Key Components
- **Token tiers**: `TranscriberPalette` (primitive), `TranscriberTheme` (semantic), per-component `Tokens` enums (component).
- **Components**: SwiftUI styles where a protocol exists, small enum-driven views where none does, in the `design-system/` folder.

### Data Flow
Primitive values feed semantic roles through `TranscriberMetrics` and the zoom; components read only semantic roles and their own tokens; screens read only components and semantic roles.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`: setup captures the before state, implementation builds the shared parts and moves their look-alikes, and verification proves the result with tests and the render diff.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

`swift test` from `transcriber-app/native` must exit 0. A screenshot reference render (`TRANSCRIBER_SCREENSHOT_RENDER=1`, a synthetic `CFFIXED_USER_HOME`) before and after the phase must show no unapproved changed picture.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

- Operator decision on folder layout (parent spec open question 1)
- Operator decision on off-scale values (open question 4)
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

Trigger: a failing suite or an unapproved render diff after a commit. Revert that commit; each screen moves in its own commit, so a revert touches one screen.
<!-- /ANCHOR:rollback -->

---
