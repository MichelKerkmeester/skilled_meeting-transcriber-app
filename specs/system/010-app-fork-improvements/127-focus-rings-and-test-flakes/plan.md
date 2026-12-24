---
title: "Implementation Plan: Focus rings and test flakes"
description: "Add one shared focus modality for custom focus rings, gate the shared button styles and tab controls on it, add tests and docs, re-take affected component renders and verify the two already-landed test fixes."
trigger_phrases:
  - "focus rings and test flakes plan"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Focus rings and test flakes

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language** | Swift 5 with SwiftUI and Observation on macOS 14.2 |
| **Framework** | SwiftUI design system atoms, molecules and organisms |
| **Storage** | None, focus modality is process state only |
| **Testing** | Swift Testing suites in `app/native/tests/transcriber-tests` run by the filtered gate |

### Overview

Add a process-wide `TranscriberFocusModality` monitor and a pure `TranscriberFocusModalityLogic` rule that shows a custom focus ring only after keyboard navigation moved focus or a render gallery forces focus. Every shared button style and custom control that drew a ring from `isFocused` or a local `FocusState` reads the shared rule, while text fields and text inputs keep their editing focus behavior. Responder roles keep typing in field editors and text editors out of the modality, Tab leaving either editor arms keyboard focus for the next control, a launch starts in pointer modality, and the underline and toolbar tab rings live in per-button chrome with per-button focus state. Rendered behavior tests cover every shared and custom chrome including the previously uncovered glass, sliders, time link, recording indicator, notch and Privacy view wiring. Add docs, a playbook scenario and review the affected gallery states. Verify the zoom-global metrics test gate and the agent terminal guardrail hardening at their current paths without changing already-correct code.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] Brief, design system README, `DESIGN.md` and component docs read.
- [x] Current focus ring call sites and `.focusEffectDisabled()` sites inventoried.
- [x] Shared heavy slot protocol and cache path read.

### Definition of Done
- [x] Focus modality, responder roles, shared control updates and rendered behavior tests pass.
- [x] Build passes and two gate runs pass with zero failures at equal counts at or above 3800 tests.
- [x] Checkers, catalog, playbook, README image and screenshot set pass.
- [x] Affected gallery look reviewed, no pixel change, index heads point at the UI head.
- [x] This packet passes strict validation, with AC-003 Deferred to the operator.
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
Single shared modality state with pure rules consumed by existing design-system chrome.

### Key Components
- **TranscriberFocusModality**: an observable process-wide input modality fed by one local `NSEvent` monitor for pointer downs and keyboard focus navigation keys.
- **TranscriberFocusModalityLogic**: pure event classification, responder roles and `showsFocusRing` rule, testable without a window.
- **Shared design-system chrome**: `TranscriberButtonChrome`, player, glass, switch, sidebar, underline and toolbar tab, slider, trigger and custom control views read the modality and skip rings on pointer focus while keeping forced gallery focus.

### Data Flow
An app launch installs the monitor and starts in pointer modality. A pointer down sets pointer modality and every control observing the state hides its ring. A keyboard navigation key sets keyboard modality while typing in a field editor or text editor leaves the modality alone, and Tab leaving either editor arms keyboard focus so the next control rings. Focus changes update `isFocused` or `FocusState` and the control draws the shared ring only while focus remains and the modality is keyboard. The responder classification takes an explicit first responder, and `apply` takes an explicit responder for tests, so no unit test reads global key-window state.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:affected-surfaces -->
## FIX ADDENDUM: AFFECTED SURFACES

| Surface | Current Role | Action | Verification |
|---------|--------------|--------|--------------|
| `TranscriberFocusModality` | Owns the last focus input, responder roles and the ring rule | update | `DesignSystemAtomTests.focusRingFollowsKeyboardNavigation`, `typingInFieldEditorKeepsPointerModality` and `typingInTextEditorKeepsPointerModality` |
| Shared button styles (`button-style`, `icon-button`, `floating-glass-button-style`, `switch-style`, `screen-control-styles`) | Draw their own focus rings from `isFocused` | update | rendered pixel tests `renderedCoreChromeFollowsModality`, `renderedChromeFamilyFollowsModality` and `renderedGlassAndNotchChromeFollowsModality` plus forced gallery focus |
| Tab controls (`underline-tabs`, `toolbar-tabs`) | Draw ring from tab focus state | update | per-button chrome and focus state in `screen-control-styles.swift` and `toolbar-tabs.swift`, unit test `tabFocusRule`, rendered pixel tests `renderedUnderlineTabRowFollowsFocus` and `renderedToolbarTabRowFollowsFocus` with real window focus on whole rows |
| Custom controls (`time-link`, `form-parts`, `slider`, `stepped-slider`, `stats-line`, `menu-panel`, `notch-instruction`, `recording-indicator-picker`, `sidebar-view`, `dictionary-view`) | Draw custom focus rings, wells or hints | update | rendered pixel tests for sidebar, Insights, tag, range and stepped slider tracks, time link ring, recording indicator row ring, notch button and Privacy chrome, plus pure `showsExplanation` rule test |
| Text fields, search bars, inline text cells and focusable tab containers | Own custom text editing focus or suppress system rings where custom chrome draws | unchanged | `.focusEffectDisabled()` inventory remains for fields and custom chrome |
| `metrics-tests.swift` zoom walk | Gate behind the zoom global switch | unchanged, verify | `TRANSCRIBER_ZOOM_GLOBAL_TESTS` at line 195 |
| `agent-terminal-guardrail-tests.swift` foreground job fixture | Hardened against termination posts | update | `TerminationDeliveryCounter` retry loop, hour-long fixture sleeps and a minimum number of looks in the job wait |

Required inventories:
- Same-class producers: all `@Environment(\.isFocused)` and `@FocusState`-driven custom rings.
- Consumers: all shared button style uses, tab controls, switches, sliders, menu trigger, sidebar rows, tags and custom row controls.
- Matrix axes: input source (pointer, keyboard navigation, non-navigation key, forced render focus) by focus state (focused, unfocused, disabled).
<!-- /ANCHOR:affected-surfaces -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`. It owns setup, implementation, verification and closure evidence.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

| Test Type | Scope | Tools |
|-----------|-------|-------|
| Unit | Focus modality event classification, responder roles, modality transitions and ring visibility rule | Swift Testing `DesignSystemAtomTests` |
| Behavior render | Shared button, icon, player, switch, sidebar, Insights, tag, glass, notch, range and stepped slider tracks, time link ring, recording indicator row ring, Privacy chrome, underline and toolbar tab rows captured under pointer and keyboard modality, no ring then accent ring | Swift Testing `DesignSystemAtomTests` |
| Pure rule | Privacy explanation shows only on hover or keyboard focus | Swift Testing `MeetingsAreaDesignTests` |
| Existing regression | Full filtered gate twice, including design system, manifest, catalog, convention and terminal guardrail suites | `gate.sh` |
| Visual | Affected component galleries checked for unchanged look, index heads point at the UI commit | `ScreenshotReferenceRenderTests`, `check_set.py`, `check_readme_images.py` |
| Manual | Operator walks MUE-265 mouse click, typing and Tab focus ring scenario in the installed app | Manual testing playbook, operator only |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|------------|------|--------|-------------------|
| AppKit `NSEvent` local monitor | Internal | Green | Shared modality needs event stream |
| Shared heavy build slot | External | Queued when busy | Build, gates and renders wait |
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: A focus ring fails to clear on click, keyboard focus loses its ring, or a gate fails after three fix attempts on the same symptom.
- **Procedure**: Revert the focus modality commit and its docs and render commits on branch `w127`.
<!-- /ANCHOR:rollback -->

---

<!-- ANCHOR:phase-deps -->
## L2: PHASE DEPENDENCIES

```
Setup ──► Implementation ──► Verification ──► Closure
```

| Phase | Depends On | Blocks |
|-------|------------|--------|
| Setup | None | Implementation |
| Implementation | Setup | Verification |
| Verification | Implementation | Closure |
| Closure | Verification | None |
<!-- /ANCHOR:phase-deps -->
