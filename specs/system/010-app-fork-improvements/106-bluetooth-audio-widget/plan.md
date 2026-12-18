---
title: "Implementation Plan: Phase 106: bluetooth-audio-widget"
description: "Port the Bluetooth audio widget on Veil's shape, with a fake source for tests and permission asked only on Allow, then run the final integration pass over phases 097 to 105."
trigger_phrases:
  - "bluetooth audio widget plan"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 106: bluetooth-audio-widget

<!-- SPECKIT_LEVEL: 1 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift 5.9, SwiftUI, AppKit |
| **Storage** | The widget placement from 101, no device data persisted |
| **Testing** | Swift Testing via `swift test` and the fork gate |

### Overview
This phase ports Veil's Bluetooth audio widget and closes the plan. The device source follows `Veil/Sources/Veil/BluetoothAudio.swift:16-474` behind a fake source so tests need no hardware. Permission follows the Allow-press pattern at `BluetoothAudio.swift:10-14` and reads run only while a live widget is on screen. The widget hosts in the widget system from 101. The phase ends with the final integration pass over phases 097 to 105.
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
Hardware behind a fake source, permission on explicit request, and an integration pass that reads every earlier phase

### Key Components
- **Device source**: `S/bluetooth-audio.swift`, new, on `Veil/Sources/Veil/BluetoothAudio.swift:16-474`, behind a fake source seam.
- **Widget**: `S/widgets/bluetooth-audio-widget.swift`, new, hosted by the widget system from 101.
- **Permission**: asked on Allow only, on `Veil/Sources/Veil/BluetoothAudio.swift:10-14` and `:474`.
- **Bluetooth tests**: `T/bluetooth-audio-tests.swift`, new, with the fake source.

### Data Flow
While a live Bluetooth widget is on screen, the source reads paired devices on its own queue. The widget renders state and sends a switch on click. Permission is asked only on an Allow press. With no live widget, nothing scans.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`. It owns the Setup, Implementation and Verification phase checkboxes and task state.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

Device list tests with a fake Bluetooth source, output-switch tests, permission-denied tests, then the full gate twice at normal priority over the integrated tree. Bluetooth widget renders re-taken. The real-hardware check is the operator's. No tests were run for this planning packet.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

- 101-veil-port-widget-system widget host
- All earlier port phases 097 to 105, read by the integration pass
- D3 of `goal.md`: any new suite gets its filter in `scripts/fork.sh`
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

Trigger: a scan that runs without a live widget or a switch that drops audio. Revert the packet commit. The widget is additive.
<!-- /ANCHOR:rollback -->

---
