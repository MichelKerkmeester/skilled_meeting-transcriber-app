---
title: "Feature Specification: Phase 106: bluetooth-audio-widget"
description: "Veil's Bluetooth audio widget: paired devices with connected and output state, click to switch output, permission asked on Allow, and the final integration pass over the port phases."
trigger_phrases:
  - "bluetooth audio widget"
  - "phase 106 bluetooth audio widget"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 106: bluetooth-audio-widget

<!-- SPECKIT_LEVEL: 1 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 1 |
| **Priority** | P1, port phase 10 of the 086 Veil research |
| **Status** | Withdrawn by the operator on 2026-12-25: the Bluetooth audio widget was removed in `136-remove-widgets`. Built and closed on 2026-12-20 in the veil lane, the written licence grant from the Veil owner before any push, the real-hardware Bluetooth runtime check and manual checks in the running app deferred to the operator |
| **Created** | 2026-12-18 |
| **Branch** | `veil` in the lane clone, no push |
| **Parent Spec** | ../spec.md |
| **Phase** | 106 |
| **Predecessor** | 105-veil-port-connector-and-cloud |
| **Successor** | None |
| **Handoff Criteria** | The phase builds on its own lane, the focused suites and two full gate runs pass at normal priority, `fork.sh build` prints `ok` and `validate.sh --strict` on this packet prints `RESULT: PASSED`. |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

This is **Phase 106** of the app fork improvements specification, port phase 10 of the Veil port planned in `../086-veil-feature-port/research/research.md` section Q5.

**Scope Boundary**: the new Bluetooth source and widget files under `S/`, their tests and the integration pass records. No always-on scanning and no recording path change.

**Dependencies**:
- 101-veil-port-widget-system widget host
- All earlier port phases 097 to 105, read by the integration pass
- D3 of `goal.md`: any new suite gets its filter in `scripts/fork.sh`

**Deliverables**:
- A Bluetooth audio source listing paired devices with connected and output state
- A widget that switches output on click
- Permission asked on an Allow press, never at launch
- The final integration pass over phases 097 to 105
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
Our app has no Bluetooth audio surface. Veil lists paired audio devices, shows connected and output state and switches output on click, asking Bluetooth permission only on an Allow press and reading only while a live widget is on screen. This phase ports that widget and then runs the final integration pass over all port phases, because it is the last one.

### Purpose
Close the port plan with Veil's smallest independent feature and prove the integrated tree builds and gates green.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
Our app today: no CoreBluetooth code under app/native/sources (rg verified 2026-12-18).
Veil Bluetooth: BluetoothAudio at Veil/Sources/Veil/BluetoothAudio.swift:16-474.
Veil permission: asked on Allow press at Veil/Sources/Veil/BluetoothAudio.swift:10-14 and :474.
Veil widget condition: reads only while a live Bluetooth widget is on screen at Veil/Sources/Veil/BluetoothAudio.swift:16.
Veil device order: AirPods first at Veil/Sources/Veil/BluetoothAudio.swift:16.
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
1. A Bluetooth audio source listing paired devices with connected and output state
2. A widget that switches output on click
3. Permission asked on an Allow press, never at launch
4. The final integration pass over phases 097 to 105

### Out of Scope
- Any always-on Bluetooth scanning. Reads run only while the widget is live
- Audio routing beyond output switch. No recording path changes
- WidgetKit. Decision 4 in `R` section 6 stands

### Files to Change

Path note: `S` is `app/native/sources/native-app/`, `C` is `app/native/sources/transcriber-cli/`, `T` is `app/native/tests/transcriber-tests/` and `D` is `app/design-system/`.

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `S/bluetooth-audio.swift` | New | The device source, on `Veil/Sources/Veil/BluetoothAudio.swift:16-474` |
| `S/widgets/bluetooth-audio-widget.swift` | New | The widget, hosted by the widget system from 101 |
| `T/bluetooth-audio-tests.swift` | New | Device list, switch and permission tests with a fake source |
| `S/widgets/my-widgets.swift` | Modify | The Bluetooth audio kind in `WidgetSpot.Kind` with its label, symbol, blurb, group and size limits |
| `S/widgets/widget-kinds.swift` | Modify | `WidgetView` hosts the Bluetooth audio widget, its natural size, top alignment and live start and stop |
| `S/widgets/widget-editor.swift` | Modify | The inspector handles the Bluetooth kind and the gallery enables every kind, including kinds without looks |
| `app/scripts/build_native_app.sh` | Modify | Adds `NSBluetoothAlwaysUsageDescription` to the staged app Info.plist |
| `app/design-system/styles/veil-provenance.md` | Modify | Registers both new ported files and the `BluetoothAudioTests` suite |
| `app/feature-catalog/app-shell/widgets.md` | Modify | Describes the eight kinds, the Bluetooth audio widget and its tests and size rules |
| `app/feature-catalog/app-shell/sound-effects.md` | Modify | Refreshes the moved `WidgetEditorModel` line hint |
| `app/feature-catalog/feature-catalog.md` | Modify | The Widgets entry lists the eight kinds including Bluetooth audio |
| `app/manual-testing-playbook/app-shell/widgets.md` | Modify | MUE-281 gains the Bluetooth audio widget, its Allow and denied states and the switch steps |
| `app/manual-testing-playbook/manual-testing-playbook.md` | Modify | The MUE-281 summary lines name Bluetooth audio |
| `app/changelog/v0.1.1.0.md` | Modify | The glance bullet, Widgets section and new Bluetooth Audio Widget section |
| `T/widget-layout-tests.swift` | Modify | Injects the fake Bluetooth source so the kind renders without real hardware |
| `T/screenshot-reference-render-tests.swift` | Modify | Names the Bluetooth audio kind in the widget editor states and adds the `57d-widgets-bluetooth` shot |

The port implements `S/bluetooth-audio.swift` with `BluetoothAudio`, its `Device`, `Access`, `samples` and `sorted` members, the `BluetoothAudioSourceing` hardware seam, `SystemBluetoothAudioSource` over IOBluetooth, CoreBluetooth and CoreAudio, the `BluetoothPermissionAsking` seam with `BluetoothAsker`, and `BluetoothAudioTiming`. `S/widgets/bluetooth-audio-widget.swift` carries `BluetoothAudioWidgetView`, which draws the paired devices with connected and output state, click to connect and switch output, and the Allow Bluetooth and denied Open Settings states on the design tokens. The provenance lines are `Sources/Veil/BluetoothAudio.swift lines 16-492` for the source and `lines 494-602` for the widget, broader than the packet hint `:16-474` because the ported source includes the permission asker body through line 492. Nearby pairing search and its popover at `Veil/Sources/Veil/BluetoothAudio.swift:319-470` and `:604-676` are not ported, because the packet scopes paired devices and forbids always-on scanning, so devices pair in System Settings. The widget kind is registered in `my-widgets.swift`, `widget-kinds.swift` and `widget-editor.swift`, `WidgetView` starts the read while a live widget is on screen and stops it on disappear, and the gallery no longer disables kinds that have no looks. `BluetoothAudioTests` sits in `scripts/fork.sh` `TEST_FILTERS`. Four widget editor renders were re-taken (`57-widgets-editor`, `57b-widgets-editor-inspector`, `57c-widgets-editor-home` and the new `57d-widgets-bluetooth`), the two screenshot index Head lines and contact sheet follow, and the catalog, playbook, changelog and provenance records are updated.
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| REQ-001 | A device list with connected and output state exists | Fake-source tests pass for paired, connected and output state |
| REQ-002 | A click switches output | Switch tests pass through the fake source |
| REQ-003 | Permission is asked on Allow only | No prompt at launch and a denied state renders |
| REQ-004 | The final integration pass runs | Every port packet validates and the gate runs green over the integrated tree |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: The device, switch and permission tests pass with a fake source.
- **SC-002**: No scanning happens without a live widget on screen.
- **SC-003**: The integration pass validates every port packet 097 to 105 and the gate runs green over the integrated tree.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | CoreBluetooth permission prompt timing | A prompt at launch surprises | Ask on Allow only, as Veil does at `Veil/Sources/Veil/BluetoothAudio.swift:10-14` |
| Risk | Needs a runtime check on real hardware | A pairing bug ships | Runtime check before this phase closes, the operator's row |
| Dependency | The widget system from 101 | The widget needs a host | Land 101 first |
| Dependency | All earlier port phases | The integration pass reads them all | Run last, as the order rationale in `R` states |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 7. OPEN QUESTIONS

- Answered: the runtime check on real devices is the operator's row. Recommended: one paired set, one switch, one deny.
- Answered: the widget is user-added only and does not join a default board. Previews and tests use sample devices and the fake source, and the gallery adds the kind on the Widgets and Up next screens.
<!-- /ANCHOR:questions -->

---
