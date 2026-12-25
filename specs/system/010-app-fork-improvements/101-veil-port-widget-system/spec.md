---
title: "Feature Specification: Phase 101: veil-port-widget-system"
description: "Veil's widget system as in-app widgets: a data feed, the widget kinds, an editor and user-owned placement, with WidgetKit left for a later operator decision."
trigger_phrases:
  - "veil port widget system"
  - "phase 101 veil port widget system"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 101: veil-port-widget-system

<!-- SPECKIT_LEVEL: 1 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 1 |
| **Priority** | P1, port phase 5 of the 086 Veil research |
| **Status** | Withdrawn by the operator on 2026-12-25: the whole Widgets feature was removed in `136-remove-widgets`. Built and closed on 2026-12-20 in the veil lane, the written licence grant from the Veil owner before any push and manual checks in the running app deferred to the operator |
| **Created** | 2026-12-18 |
| **Branch** | `veil` in the lane clone, no push |
| **Parent Spec** | ../spec.md |
| **Phase** | 101 |
| **Predecessor** | 100-veil-port-overlay-artwork |
| **Successor** | 102-veil-port-notes-board |
| **Handoff Criteria** | The phase builds on its own lane, the focused suites and two full gate runs pass at normal priority, `fork.sh build` prints `ok` and `validate.sh --strict` on this packet prints `RESULT: PASSED`. |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

This is **Phase 101** of the app fork improvements specification, port phase 5 of the Veil port planned in `../086-veil-feature-port/research/research.md` section Q5.

**Scope Boundary**: the new `S/widgets/` files, their tests and the settings views that host the editor. No WidgetKit extension and no notes board are built here.

**Dependencies**:
- 097-veil-port-foundation tokens
- 099-veil-port-theme-engine themes
- The operator decision on WidgetKit, recorded in `R` section 6

**Deliverables**:
- A widget data feed beside the scheduler, with sample data for previews
- The widget kinds: calendar, clock, up next, reminders, system stats, weather, music
- A widget editor with gallery, inspector and resize
- User-owned placement stored per screen, adapted to window size
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
Our app has no widgets. Veil has a widget data feed, many widget kinds (calendar, clock, up next, reminders, system stats, weather, music), a full editor and user-owned placement per screen. Porting them in-app first keeps our window app shape, and WidgetKit stays a separate operator decision rather than a hidden rewrite.

### Purpose
Give our app Veil's widget surface inside our own windows, with placement the user owns and system widgets deferred.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
Our app today: no WidgetKit code and no widget system under app/native/sources (rg verified 2026-12-18).
Veil widget data: WidgetData with today, track, weather, battery at Veil/Sources/Veil/Widgets.swift:8.
Veil widget kinds: WidgetView and WidgetImages at Veil/Sources/Veil/WidgetKinds.swift:7-686.
Veil editor: HomeWidgetEditor at Veil/Sources/Veil/HomeWidgetEditor.swift:15-1593.
Veil placement: MyWidgets stored per screen at Veil/Sources/Veil/MyWidgets.swift:5-21.
Veil system stats: sampled only while a system widget watches at Veil/Sources/Veil/SystemStats.swift:6.
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
1. A widget data feed beside the scheduler, with sample data for previews
2. The widget kinds: calendar, clock, up next, reminders, system stats, weather, music
3. A widget editor with gallery, inspector and resize
4. User-owned placement stored per screen, adapted to window size

### Out of Scope
- WidgetKit system widgets. Operator decision 4 in `R` section 6, recommended later; the operator direction for this run keeps widgets in-app only with no WidgetKit target
- The notes board. Phase 102 owns its board and widget kind
- Bluetooth audio. Phase 106 owns it
- Veil's other widget kinds outside the packet's list: the notes board, Bluetooth audio, day progress, free text, pictures and the breathing guide
- Spotify and Music now-playing control and the overlay sound features. Phase 103 owns them

### Files to Change

Path note: `S` is `app/native/sources/native-app/`, `C` is `app/native/sources/transcriber-cli/`, `T` is `app/native/tests/transcriber-tests/` and `D` is `app/design-system/`.

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `S/widgets/widget-data.swift` | New | The data feed with samples, on `Veil/Sources/Veil/Widgets.swift:8` |
| `S/widgets/widget-kinds.swift` | New | The widget kinds, on `Veil/Sources/Veil/WidgetKinds.swift:7-686` |
| `S/widgets/widget-editor.swift` | New | The editor, on `Veil/Sources/Veil/HomeWidgetEditor.swift:15-1593` |
| `S/widgets/my-widgets.swift` | New | Placement storage, on `Veil/Sources/Veil/MyWidgets.swift:5-21` |
| `T/widget-data-tests.swift` | New | Feed tests with sample data |
| `T/widget-layout-tests.swift` | New | Adaptation tests across window sizes |

The port also hosts the editor as a **Widgets** section in the Appearance pane of Settings, so `S/settings-view.swift` gains the section and `S/settings-section-list.swift` gains its search heading. Both suites are registered in `scripts/fork.sh` `TEST_FILTERS`: `WidgetDataTests` for `T/widget-data-tests.swift` and `WidgetLayoutTests` for `T/widget-layout-tests.swift`.
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| REQ-001 | A widget data feed exists with samples | Feed tests pass against sample data |
| REQ-002 | The widget kinds render | Each kind renders with live and sample data |
| REQ-003 | The widget editor works | Gallery, inspector and resize work and persist |
| REQ-004 | Placement is user-owned per screen | Placement survives relaunch and adapts across window sizes |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: The feed and kind tests pass against sample data.
- **SC-002**: Placement persists across relaunch and adapts across window sizes.
- **SC-003**: The full gate runs twice at normal priority, `fork.sh build` prints `ok` and `validate.sh --strict` on this packet prints `RESULT: PASSED`.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | WidgetKit vs in-app is an operator decision | System widgets expected but not built | In-app first per `R` section 6 decision 4, WidgetKit later |
| Risk | System stats sampling costs battery | Always-on sampling drains | Sample only while a system widget watches, as Veil does at `Veil/Sources/Veil/SystemStats.swift:6` |
| Dependency | Themes from 099 | Widgets draw in theme colours | Land 099 first |
| Dependency | The foundation tokens from 097 | Widget chrome stays on our roles | Land 097 first |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 7. OPEN QUESTIONS

- Answered: WidgetKit stays a later or never operator decision. The operator direction for this run keeps the widgets in-app only, with no WidgetKit target and no System Extension.
- Answered: every kind the packet lists ships together, so calendar, clock, up next, reminders, system stats, weather and music are all in the gallery with no hidden flags. Veil's extra kinds stay with phase 102 (notes board), phase 106 (Bluetooth audio) or out of the packet.
<!-- /ANCHOR:questions -->

---
