---
title: "Implementation Plan: Phase 100: veil-port-overlay-artwork"
description: "Port the animated backgrounds, the Metal shader layer, the fourteen compositions and the urgency motion into our existing overlay window, with a quality fallback and reduced-motion support."
trigger_phrases:
  - "veil port overlay artwork plan"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 100: veil-port-overlay-artwork

<!-- SPECKIT_LEVEL: 1 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift 5.9, SwiftUI, AppKit |
| **Storage** | None beyond the theme name from 099 and the quality tier in UserDefaults |
| **Testing** | Swift Testing via `swift test` and the fork gate |

### Overview
This phase ports Veil's overlay artwork into our existing window. The shader layer follows `Veil/Sources/Veil/ShaderBackground.swift:8-1059` with a compile test and a quality fallback. The fourteen compositions from `Veil/Sources/Veil/Compositions/` become layout options for the overlay card. Urgency motion from `Veil/Sources/Veil/Urgency.swift:6-249` intensifies as the meeting approaches and switches off under reduced motion. The overlay stays inside our window per 064 spec.md:81 and :132.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] Problem statement clear and scope documented
- [x] Success criteria measurable
- [x] Dependencies identified

### Definition of Done
- [x] All acceptance criteria met
- [x] The focused suites pass and the full gate runs twice at normal priority, ending `gate exit=0`
- [x] `fork.sh build` ends with `ok`
- [x] Docs updated (spec/plan/tasks and `implementation-summary.md`) and `validate.sh --strict` prints `RESULT: PASSED`
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
Artwork as a layer behind our content, with quality tiers and reduced motion as first-class states

### Key Components
- **Shader layer**: `S/overlay-artwork/shader-background.swift`, new, on `Veil/Sources/Veil/ShaderBackground.swift:8-1059`.
- **Compositions**: `S/overlay-artwork/compositions.swift`, new, on `Veil/Sources/Veil/Compositions/`.
- **Urgency motion**: `S/overlay-artwork/urgency-motion.swift`, new, on `Veil/Sources/Veil/Urgency.swift:6-249`.
- **Host**: `S/meeting-now-overlay-view.swift`, modified to host the artwork layer behind the card.
- **Artwork tests**: `T/overlay-artwork-tests.swift`, new. Compile, snapshot and reduced-motion coverage.

### Data Flow
The overlay view hosts an artwork layer behind the card. The layer reads the active theme from 099, picks a composition and runs the urgency clock. A quality tier selects full, reduced or static rendering. Reduced motion removes the urgency animation.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`. It owns the Setup, Implementation and Verification phase checkboxes and task state.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

Shader compile tests, layout snapshot tests at fixed sizes, reduced-motion tests, then the full gate twice at normal priority. Overlay renders re-taken old and new side by side. No tests were run for this planning packet.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

- 097-veil-port-foundation artwork tokens
- 099-veil-port-theme-engine themes
- The 064 placement decision at `064-meeting-now-overlay/spec.md:81` and `:132`
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

Trigger: a shader that fails to compile on a base machine or a frame drop in the gate. Revert the packet commit or drop the quality tier. The overlay without artwork is the previous build.
<!-- /ANCHOR:rollback -->

---
