---
title: "Implementation Plan: Phase 104: veil-port-cross-app-panel"
description: "Port the summonable cross-app panel on Veil's shape: a full-screen NSPanel menu, a listen-only double-Option tap, the three-finger swipe down and the space-swipe blocker, only after the operator decision that 064 deferred."
trigger_phrases:
  - "veil port cross app panel plan"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 104: veil-port-cross-app-panel

<!-- SPECKIT_LEVEL: 1 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift 5.9, SwiftUI, AppKit |
| **Storage** | The panel page state in UserDefaults, no meeting content |
| **Testing** | Swift Testing via `swift test` and the fork gate |

### Overview
This phase plans Veil's cross-app panel and waits for the operator decision before any build. The panel follows `Veil/Sources/Veil/MenuOverlayView.swift` on an NSPanel controller like `Veil/Sources/Veil/OverlayController.swift:8`. The double-Option tap follows `Veil/Sources/Veil/DoubleTapHotkey.swift:8-51`, listen-only. The swipe follows `Veil/Sources/Veil/SwipeDownHotkey.swift:10` and the blocker follows `SpaceSwipeBlocker.swift:17`. The 064 overlay placement stands. Every other port phase stands without this one. Closed as superseded on 2026-12-19: the operator decision of 2026-12-18 dropped the phase per the 086 research recommendation, recorded at `app/design-system/styles/veil-provenance.md:33`, and no build ran. The Definition of Done boxes stay unticked because the phase was dropped, not built.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] Problem statement clear and scope documented
- [x] Success criteria measurable
- [x] Dependencies identified

### Definition of Done
- [ ] All acceptance criteria met
- [ ] The focused suites pass and the full gate runs twice at normal priority, ending `gate exit=0`
- [ ] `fork.sh build` ends with `ok`
- [ ] Docs updated (spec/plan/tasks and `implementation-summary.md`) and `validate.sh --strict` prints `RESULT: PASSED`
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
A droppable phase gated on an operator decision, with global input kept listen-only and synthetic-event tests

### Key Components
- **Panel**: `S/cross-app-panel/panel-view.swift` and `panel-controller.swift`, new, on `Veil/Sources/Veil/MenuOverlayView.swift` and `OverlayController.swift:8`.
- **Hotkey**: `S/double-option-hotkey.swift`, new, on `Veil/Sources/Veil/DoubleTapHotkey.swift:8-51`.
- **Swipe**: `S/swipe-down-hotkey.swift`, new, on `Veil/Sources/Veil/SwipeDownHotkey.swift:10`.
- **Blocker**: `S/space-swipe-blocker.swift`, new, on `Veil/Sources/Veil/SpaceSwipeBlocker.swift:17`.
- **Panel tests**: `T/cross-app-panel-tests.swift`, new, with synthetic events.

### Data Flow
The hotkey tap or the swipe reveal asks the panel controller to show the panel. The panel covers every display and takes key focus. Escape or a second trigger dismisses it. The space-swipe blocker engages while the panel is up and releases on dismiss.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`. It owns the Setup, Implementation and Verification phase checkboxes and task state.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

Hotkey gesture tests with synthetic events, panel focus tests, then the full gate twice at normal priority. Panel renders re-taken. The swipe itself is a runtime check on real hardware that only the operator can run. No tests were run for this planning packet. The phase closed as superseded on 2026-12-19, dropped per the 086 research recommendation, so no test, render, build or gate ran.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

- The operator decision on the cross-app panel, recorded in `R` section 6 decision 1
- The Accessibility grant, asked on first use
- 097-veil-port-foundation tokens
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

Trigger: a panel that cannot dismiss or a tap that swallows other apps' keys. Revert the packet commit. The phase is droppable, so removal is the default state.
<!-- /ANCHOR:rollback -->

---
