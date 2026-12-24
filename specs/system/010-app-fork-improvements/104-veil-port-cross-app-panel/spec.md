---
title: "Feature Specification: Phase 104: veil-port-cross-app-panel"
description: "Veil's summonable cross-app panel: a full-screen menu over other apps, the double-Option hotkey, the three-finger swipe down and the space-swipe blocker. A droppable phase behind the operator decision that 064 deferred."
trigger_phrases:
  - "veil port cross app panel"
  - "phase 104 veil port cross app panel"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 104: veil-port-cross-app-panel

<!-- SPECKIT_LEVEL: 1 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 1 |
| **Priority** | P1, port phase 8 of the 086 Veil research |
| **Status** | Superseded: dropped per the 086 research recommendation, the meeting overlay stays inside the app window as settled in 064, closed on 2026-12-19 |
| **Created** | 2026-12-18 |
| **Branch** | `veil` in the lane clone, no push |
| **Parent Spec** | ../spec.md |
| **Phase** | 104 |
| **Predecessor** | 103-veil-port-sounds-and-music |
| **Successor** | 105-veil-port-connector-and-cloud |
| **Handoff Criteria** | The phase builds on its own lane, the focused suites and two full gate runs pass at normal priority, `fork.sh build` prints `ok` and `validate.sh --strict` on this packet prints `RESULT: PASSED`. |
| **Closure** | Closed as superseded on 2026-12-19 in the veil lane. The operator decision of 2026-12-18 dropped the cross-app panel per the 086 research recommendation, recorded at `app/design-system/styles/veil-provenance.md:33`. The meeting overlay stays inside the app window as settled in 064 (`064-meeting-now-overlay/spec.md:81`, `:132`). No app code, test, render, build or gate ran. The reason and evidence sit in `implementation-summary.md`. |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

This is **Phase 104** of the app fork improvements specification, port phase 8 of the Veil port planned in `../086-veil-feature-port/research/research.md` section Q5.

**Scope Boundary**: the new `S/cross-app-panel/` files, the hotkey and swipe taps and their synthetic-event tests. The meeting-now overlay placement decided in 064 does not change, and no build starts before the operator decision.

**Dependencies**:
- The operator decision on the cross-app panel, recorded in `R` section 6 decision 1
- The Accessibility grant, asked on first use
- 097-veil-port-foundation tokens

**Deliverables**:
- A summonable full-screen menu panel over other apps
- The double-Option hotkey from any app, listen-only event tap
- The three-finger swipe down with reveal begin and end
- The space-swipe blocker while the panel is up
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
064 decided the meeting overlay stays inside our window. Veil also has a separate summonable full-screen menu that covers other apps, opened by a double-Option hotkey or a three-finger swipe down. Porting it reverses 064 for the menu only, needs the Accessibility grant and cannot be proven by static reading. This phase is droppable and every other phase stands without it.

### Purpose
Give the operator a planned, reversible path to Veil's cross-app menu without silently reversing the 064 placement decision.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
Our placement decision: 064-meeting-now-overlay/spec.md:81 and :132, Inside Skilled Transcriber window.
Our hotkeys today: hotkey-monitor.swift:13 and shortcuts-view.swift:16, in-app shortcuts only.
Veil menu: MenuOverlayView.swift (1016 lines) and MenuPager.swift (723 lines).
Veil hotkey: double-Option from any app at Veil/Sources/Veil/DoubleTapHotkey.swift:8-51.
Veil swipe: three-finger swipe down at Veil/Sources/Veil/SwipeDownHotkey.swift:10.
Veil panel window: NSPanel at Veil/Sources/Veil/OverlayController.swift:8.
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
1. A summonable full-screen menu panel over other apps
2. The double-Option hotkey from any app, listen-only event tap
3. The three-finger swipe down with reveal begin and end
4. The space-swipe blocker while the panel is up

### Out of Scope
- The meeting-now overlay placement. 064 stands for the overlay
- Any build before the operator decision. This phase waits for it
- Mission Control interference. The swipe excludes it, as Veil does

### Files to Change

Path note: `S` is `app/native/sources/native-app/`, `C` is `app/native/sources/transcriber-cli/`, `T` is `app/native/tests/transcriber-tests/` and `D` is `app/design-system/`.

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `S/cross-app-panel/panel-view.swift` | New | The full-screen menu, on `Veil/Sources/Veil/MenuOverlayView.swift` |
| `S/cross-app-panel/panel-controller.swift` | New | The NSPanel controller, on `Veil/Sources/Veil/OverlayController.swift:8` |
| `S/double-option-hotkey.swift` | New | The hotkey tap, on `Veil/Sources/Veil/DoubleTapHotkey.swift:8-51` |
| `S/swipe-down-hotkey.swift` | New | The swipe gesture, on `Veil/Sources/Veil/SwipeDownHotkey.swift:10` |
| `S/space-swipe-blocker.swift` | New | The blocker, on `Veil/Sources/Veil/SpaceSwipeBlocker.swift:17` |
| `S/hotkey-monitor.swift` | Modify | Registration beside the existing monitor at line 13 |
| `T/cross-app-panel-tests.swift` | New | Gesture and focus tests with synthetic events |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| REQ-001 | A summonable full-screen panel exists | The panel shows over other apps and dismisses on Escape |
| REQ-002 | The double-Option hotkey works from any app | Synthetic event tests pass and the tap is listen-only |
| REQ-003 | The three-finger swipe down drives the panel | Reveal begin and end drive the panel with velocity |
| REQ-004 | The space-swipe blocker engages while the panel is up | The blocker test passes and releases on dismiss |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: The panel and gesture tests pass with synthetic events.
- **SC-002**: The operator decision is recorded before any build starts.
- **SC-003**: The full gate runs twice at normal priority, `fork.sh build` prints `ok` and `validate.sh --strict` on this packet prints `RESULT: PASSED`.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | Reverses 064 for the menu only | Two placement decisions conflict | The operator decision precedes the build, per `R` section 6 decision 1 |
| Risk | Needs the Accessibility grant | The hotkey cannot work without it | Ask on first use with our permission guide, as Veil does at `Veil/Sources/Veil/DoubleTapHotkey.swift:46-51` |
| Risk | The swipe needs a runtime check no static reading can prove | A gesture bug ships | Runtime check on real hardware before this phase closes |
| Risk | A global tap can swallow other apps' keys | Other apps misbehave while we listen | Keep the tap listen-only and test with synthetic events |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 7. OPEN QUESTIONS

- Answered: the cross-app panel is dropped per the 086 research recommendation, recorded at `app/design-system/styles/veil-provenance.md:33`. The meeting overlay stays inside the app window as settled in 064 (`064-meeting-now-overlay/spec.md:81`, `:132`). The phase was never built.
- Answered: the Accessibility grant flow is moot because the phase was dropped. No global tap, swipe or blocker is ported.
<!-- /ANCHOR:questions -->

---
