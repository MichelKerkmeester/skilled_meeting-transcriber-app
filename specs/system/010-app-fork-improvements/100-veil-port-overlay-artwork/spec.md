---
title: "Feature Specification: Phase 100: veil-port-overlay-artwork"
description: "Veil's overlay artwork inside our meeting-now window: animated backgrounds, Metal shaders, the fourteen compositions and urgency motion, with a quality fallback and reduced-motion support."
trigger_phrases:
  - "veil port overlay artwork"
  - "phase 100 veil port overlay artwork"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 100: veil-port-overlay-artwork

<!-- SPECKIT_LEVEL: 1 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 1 |
| **Priority** | P1, port phase 4 of the 086 Veil research |
| **Status** | Done: closed on 2026-12-19 in the veil lane, the written licence grant from the Veil owner before any push and manual checks in the running app deferred to the operator |
| **Created** | 2026-12-18 |
| **Branch** | `veil` in the lane clone, no push |
| **Parent Spec** | ../spec.md |
| **Phase** | 100 |
| **Predecessor** | 099-veil-port-theme-engine |
| **Successor** | 101-veil-port-widget-system |
| **Handoff Criteria** | The phase builds on its own lane, the focused suites and two full gate runs pass at normal priority, `fork.sh build` prints `ok` and `validate.sh --strict` on this packet prints `RESULT: PASSED`. |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

This is **Phase 100** of the app fork improvements specification, port phase 4 of the Veil port planned in `../086-veil-feature-port/research/research.md` section Q5.

**Scope Boundary**: the artwork layer inside `S/meeting-now-overlay-view.swift` and the new `S/overlay-artwork/` files. The overlay stays inside our window per 064 and no cross-app panel is built here.

**Dependencies**:
- 097-veil-port-foundation artwork tokens
- 099-veil-port-theme-engine themes
- The 064 placement decision at `064-meeting-now-overlay/spec.md:81` and `:132`

**Deliverables**:
- Animated backgrounds inside our overlay window, behind our content
- Metal shader effects with a compile test and a quality fallback for base machines
- The fourteen compositions as layout options for the overlay card
- Urgency motion that intensifies as the meeting start approaches, with reduced-motion support
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
Our meeting-now overlay is a plain window whose placement 064 decided. Veil's overlay carries animated backgrounds, Metal shader effects, fourteen layout compositions and urgency motion that intensifies as a meeting approaches. Porting the artwork means it renders inside our existing overlay window, keeps our chrome on our tokens and degrades on base machines instead of dropping frames.

### Purpose
Give our overlay Veil's visual depth without moving the window or bypassing the design system.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
Our overlay today: app/native/sources/native-app/meeting-now-overlay-view.swift, placement decided at 064-meeting-now-overlay/spec.md:81 and :132.
Veil shader engine: ShaderKind, pipelines, MetalShaderView at Veil/Sources/Veil/ShaderBackground.swift:8-1059.
Veil compositions: fourteen layouts under Veil/Sources/Veil/Compositions/.
Veil urgency motion: Urgency, MeetingPhase, Motion at Veil/Sources/Veil/Urgency.swift:6-249.
Veil GPU budget: about 2 ms per frame at Veil/Sources/Veil/VeilConnector.swift:36-39.
No Metal code exists under app/native/sources (rg verified 2026-12-18).
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
1. Animated backgrounds inside our overlay window, behind our content
2. Metal shader effects with a compile test and a quality fallback for base machines
3. The fourteen compositions as layout options for the overlay card
4. Urgency motion that intensifies as the meeting start approaches, with reduced-motion support

### Out of Scope
- Any change to the overlay placement decided in 064. The artwork stays inside our window
- The cross-app panel. Phase 104 owns that, droppable
- Widget rendering. Phase 101 owns widgets

### Files to Change

Path note: `S` is `app/native/sources/native-app/`, `C` is `app/native/sources/transcriber-cli/`, `T` is `app/native/tests/transcriber-tests/` and `D` is `app/design-system/`.

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `S/overlay-artwork/animated-backgrounds.swift` | New | The animated backgrounds, on `Veil/Sources/Veil/AnimatedBackgrounds.swift` |
| `S/overlay-artwork/shader-background.swift` | New | The Metal shader layer, on `Veil/Sources/Veil/ShaderBackground.swift:8-1059` |
| `S/overlay-artwork/compositions.swift` | New | The fourteen compositions, on `Veil/Sources/Veil/Compositions/` |
| `S/overlay-artwork/urgency-motion.swift` | New | The urgency motion, on `Veil/Sources/Veil/Urgency.swift:6-249` |
| `S/meeting-now-overlay-view.swift` | Modify | The artwork host inside our window |
| `T/overlay-artwork-tests.swift` | New | Shader compile, layout snapshot and reduced-motion tests |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| REQ-001 | Animated backgrounds render inside our overlay window | Snapshot tests at fixed sizes pass |
| REQ-002 | Metal shaders compile and fall back | The compile test passes and the fallback renders without Metal |
| REQ-003 | The fourteen compositions render | Each composition renders at the fixed snapshot sizes |
| REQ-004 | Urgency motion respects reduced motion | The reduced-motion setting removes the motion and the tests assert it |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: The artwork renders inside our window, proven by snapshot tests at fixed sizes.
- **SC-002**: The quality fallback and reduced-motion tests pass.
- **SC-003**: The full gate runs twice at normal priority, `fork.sh build` prints `ok` and `validate.sh --strict` on this packet prints `RESULT: PASSED`.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | GPU cost on base machines | Frame drops on older Macs | Quality fallback tiers, Veil budgets about 2 ms per frame at `Veil/Sources/Veil/VeilConnector.swift:36-39` |
| Risk | Artwork colours bypass our tokens | Drift from the design system | Artwork tokens from 097 govern, chrome stays on roles |
| Dependency | Themes from 099 | Artwork renders through themes | Land 099 first |
| Dependency | The 064 placement decision | Artwork must stay inside our window | Confirm 064 spec.md:81 and :132 before the first edit |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 7. OPEN QUESTIONS

- Answered: every `ThemeLayout` composition ships with the theme layout choice, with no flag hiding the designed layouts. Veil's `ThemeLayout` enum has thirteen cases (classic plus twelve named layouts) and the fourteen files under `Sources/Veil/Compositions/` are those twelve layout files plus `ThemeGrid.swift` and `CardParts.swift`, which the port carries in `compositions.swift`.
- Answered: the quality tiers are full, reduced and static, stored in the `overlayArtworkQuality` default, with `OverlayArtworkQuality.tier(forFrameTimeMilliseconds:)` and `OverlayShaderScaleController` stepping down on measured GPU frame time and the static tier falling back to the Canvas artwork. A frame-budget check on each base machine is an operator item.
<!-- /ANCHOR:questions -->

---
