---
title: "Implementation Plan: Phase 6: Enforcement and migration"
description: "Outline plan for phase 6 of the Skilled Transcriber component library: A design-system convention suite that fails on new raw values and look-alikes from day one through a ratchet, and a sweep that drives the main-window counts to zero."
trigger_phrases:
  - "Skilled Transcriber design system convention tests plan"
importance_tier: "normal"
contextType: "planning"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 6: Enforcement and migration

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
A design-system convention suite that fails on new raw values and look-alikes from day one through a ratchet, and a sweep that drives the main-window counts to zero. This is an outline plan written with the research; it is refined with `/speckit:plan` when the phase starts and the operator has answered the parent's open questions.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] Problem statement clear and scope documented
- [x] Success criteria measurable
- [x] Dependencies identified, including the operator decisions the phase needs

### Definition of Done
- [x] All P0 acceptance criteria met
- [x] `swift test` exits 0 and the screenshot render diff is empty or operator-approved
- [x] Docs updated (spec, plan, tasks, component pages, changelog bullet)

Evidence: the completed acceptance rows, both gate runs, the empty pixel diff and the strict validators are recorded in `implementation-summary.md`.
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

- 001 baseline captured
- 005 catalog complete
- Operator decision on enforcement mode (open question 3)
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

Trigger: a failing suite or an unapproved render diff after a commit. Revert that commit; each screen moves in its own commit, so a revert touches one screen.
<!-- /ANCHOR:rollback -->

---
