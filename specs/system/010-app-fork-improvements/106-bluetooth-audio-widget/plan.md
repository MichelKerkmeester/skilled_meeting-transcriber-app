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
This phase ports Veil's Bluetooth audio widget and closes the plan. The device source follows `Veil/Sources/Veil/BluetoothAudio.swift:16-492` behind the `BluetoothAudioSourceing` fake source and `BluetoothPermissionAsking` factory seams so tests need no hardware and no prompt. Permission follows the Allow-press pattern at `BluetoothAudio.swift:472-492` and reads run only while a live widget is on screen, with `WidgetView` starting and stopping the watcher. The widget hosts as the eighth widget kind in the widget system from 101 and draws on our design tokens. The phase ends with the final integration pass over phases 097 to 105. Four widget editor renders were re-taken, including the new `57d-widgets-bluetooth` shot.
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
Hardware behind a fake source, permission on explicit request, and an integration pass that reads every earlier phase

### Key Components
- **Device source**: `S/bluetooth-audio.swift`, new, on `Veil/Sources/Veil/BluetoothAudio.swift:16-492`, with `BluetoothAudio`, the `BluetoothAudioSourceing` seam, `SystemBluetoothAudioSource` over IOBluetooth, CoreBluetooth and CoreAudio, and `BluetoothAsker` behind the `BluetoothPermissionAsking` factory.
- **Widget**: `S/widgets/bluetooth-audio-widget.swift`, new, on `Veil/Sources/Veil/BluetoothAudio.swift:494-602`, with `BluetoothAudioWidgetView` hosted as the eighth kind in the widget system from 101.
- **Kind registration**: `S/widgets/my-widgets.swift`, `S/widgets/widget-kinds.swift` and `S/widgets/widget-editor.swift` add the Bluetooth kind, its editor case and the gallery enable fix.
- **Permission**: asked on Allow only, on `Veil/Sources/Veil/BluetoothAudio.swift:472-492`, never at launch.
- **Bluetooth tests**: `T/bluetooth-audio-tests.swift`, new, with the fake source, fake asker and render lines.
- **Plist and docs**: `app/scripts/build_native_app.sh` adds `NSBluetoothAlwaysUsageDescription`, with the provenance, catalog, playbook, changelog and screenshot records updated.

### Data Flow
While a live Bluetooth widget is on screen, `WidgetView` calls `BluetoothAudio.start()`, which reads paired devices through the source on a utility queue every four seconds. The widget renders state and sends a switch on click, connecting a device when needed and then making it the sound output. Permission is asked only on an Allow press. With no live widget, the watcher count reaches zero, the timer stops and nothing scans.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`. It owns the Setup, Implementation and Verification phase checkboxes and task state.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

Device list tests with a fake Bluetooth source, output-switch tests, permission-denied tests, then the full gate twice at normal priority over the integrated tree. The focused run `scratch/focused.log` passes 57 tests in 9 suites with `gate exit=0`: `BluetoothAudioTests` (6 tests), `WidgetLayoutTests`, `WidgetDataTests`, `VeilProvenanceTests`, `DesignSystemConventionTests`, `UIPolishConventionTests`, `NativeDropdownGuardTests`, `ItemContextMenuConventionTests` and `DesignSystemManifestTests`. Four Bluetooth widget renders were re-taken and the new `57d-widgets-bluetooth` shot was added. The real-hardware check is the operator's.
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
