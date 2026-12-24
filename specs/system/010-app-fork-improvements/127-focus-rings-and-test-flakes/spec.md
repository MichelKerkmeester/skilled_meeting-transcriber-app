---
title: "Feature Specification: Focus rings and test flakes"
description: "Buttons, tabs and shared chrome show a focus ring only for keyboard navigation, typing in a field or text editor keeps pointer modality while Tab leaving either editor arms keyboard focus, and rendered behavior tests cover every custom ring and the Privacy explanation chrome. The zoom-global metrics test and the agent terminal guardrail test are verified as already hardened at head."
trigger_phrases:
  - "focus rings and test flakes"
  - "keyboard focus ring"
  - "focus ring after mouse click"
  - "zoom global metrics test"
  - "agent terminal guardrail test"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Focus rings and test flakes

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1, operator report and two open gate findings |
| **Status** | Review round 4 fixes built and verified on 2026-12-22 after build, two gates, checkers and strict validation on branch `w127`, operator MUE-265 run deferred |
| **Created** | 2026-12-21 |
| **Branch** | `w127`, from the identity head `1cdab970` |
| **Parent** | `specs/system/010-app-fork-improvements` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### User Request

The operator reported that buttons and tabs keep a keyboard focus ring after mouse clicks, visible on the Notes and Transcript tabs in the transcript speakers screenshot. The lane also carries two open gate findings: the zoom-global metrics test must stay behind the zoom global switch, and the load-sensitive agent terminal guardrail test must stay hardened like its sibling.

### Problem Statement

Shared button styles and tab controls draw their focus ring from `@Environment(\.isFocused)` or a local `@FocusState`. SwiftUI focuses a clicked button on macOS and an ancestor `.focusable()` tab list propagates `isFocused` to its tab buttons, so a mouse click leaves one or more white rings stuck on screen. The first review pass added responder roles and a per-button underline tab chrome, while the second review found that Tab leaving a multi-line text editor still returned pointer modality, the toolbar tab ring was computed at container level, six custom ring sites and the Privacy view wiring lost revert coverage, and the typing test read global key-window state. The third review found that no test failed when a tab button went back to the row-level rule, and that the range slider track was missing from the manifest. The fourth review found that nothing checked the focus binding of a tab button, and following it up showed that a focused unselected tab and the selected tab would both ring. The zoom walk in `TranscriberMetricsTests.shareImageFixedPointsAtEveryZoom` and the foreground job in `AgentTerminalGuardrailTests` were reported as gate flakes, and both are already gated or hardened at the branch head.

### Purpose

The shared focus modality shows a focus ring only after keyboard navigation moved focus, a mouse click clears every stuck ring, typing in a text field or editor leaves the modality alone while Tab leaving either editor arms keyboard focus for the next control, and underline and toolbar tabs draw their rings from per-button focus chrome. Rendered behavior tests cover every shared and custom ring site including the floating glass button, slider and stepped slider tracks, time link ring, recording indicator row ring, notch buttons and the Privacy explanation chrome. The two test fixes are recorded with their current paths and evidence. Review defects are closed at the source and the installed-app MUE-265 run is deferred to the operator.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

```text
# At the base 1cdab970 before the change
$ git show 1cdab970:app/native/sources/native-app/design-system/atoms/button-style.swift | sed -n '124,127p'
    private var showsFocus: Bool { isFocused || forcedInteraction == .focused }

$ git show 1cdab970:app/native/sources/native-app/design-system/molecules/underline-tabs.swift | sed -n '58,63p'
        .focused($isFocused)
        .focusEffectDisabled()
        .onKeyPress(.leftArrow) { move(.previous) }
        (every tab button draws its ring from the inherited focused state)

# At the base 1cdab970 for the two findings already carried
$ git show 1cdab970:app/native/tests/transcriber-tests/metrics-tests.swift | sed -n '194,196p'
    @Test("the save image card keeps its fixed points at every zoom step",
          .enabled(if: ProcessInfo.processInfo.environment["TRANSCRIBER_ZOOM_GLOBAL_TESTS"] == "1"))

$ git show 1cdab970:app/native/tests/transcriber-tests/agent-terminal-guardrail-tests.swift | sed -n '296,301p'
    @Test("Private mode kills a foreground job that ignores SIGHUP in its own process group")
    func privateModeKillsStubbornForegroundJob() async throws {

# At abfa652b before the second review fixes
$ git show abfa652b:app/native/sources/native-app/design-system/tokens/focus-modality.swift | sed -n '56,57p'
            case .textEditor:
                return nil

$ git show abfa652b:app/native/sources/native-app/design-system/molecules/toolbar-tabs.swift | sed -n '98p'
                                       showsFocus: isFocused && focusModality.lastInput == .keyboard && tab.id == selection,
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope

- Add one shared `TranscriberFocusModality` monitor and `TranscriberFocusModalityLogic` rule in the design system, with responder roles that keep typing in field editors and text editors out of the modality while Tab leaving either editor arms keyboard focus, and a pointer launch value.
- Gate every shared button style, icon and player button, floating glass button, switch, slider, menu trigger, sidebar row, underline and toolbar tab, recording indicator row, notch button, removable tag, time link and dictionary match cell on the shared modality.
- Keep keyboard focus visible with Tab, the arrow keys, Home, End, Space, Return and keypad Enter, and keep forced render focus drawing its ring.
- Draw the underline and toolbar tab rings in per-button chrome from one focus state per row, so the tab button that holds focus rings alone, and the selected or open tab rings only while the row alone holds focus.
- Add tests for the rule, responder classification with an explicit first responder, typing in a field editor and text editor without reading global key-window state, and rendered behavior for shared and custom controls including floating glass, slider and stepped slider tracks, time link, recording indicator row, notch buttons, underline and toolbar tabs and the Privacy explanation chrome.
- Share one pure Privacy explanation rule with the rendered Privacy control chrome.
- Update the design system package and manifest, feature catalog, manual testing playbook, changelog, catalog anchors, packet records and affected renders.
- Verify the two already-landed test fixes at their current `transcriber-tests` paths and record the evidence. Make no code change for them unless verification finds a gap.

### Out of Scope

- Renaming identifiers, bundle ids, folders or app name strings, because the identity cleanup lane owns those.
- The meeting detection, Meeting now overlay, recording island, processing page, notes divider, breadcrumb and composer lanes in the same wave.
- Touching `specs/system/010-app-fork-improvements/116-identity-cleanup/`.
- Editing any shared test infrastructure beyond the focus tests this change needs.

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `app/native/sources/native-app/design-system/tokens/focus-modality.swift` | Create | Shared focus modality monitor, responder classification, ring visibility rule and the tab button focus binding |
| `app/native/sources/native-app/app-delegate.swift` | Modify | Install the focus modality monitor at launch |
| `app/native/sources/native-app/design-system/atoms/button-style.swift` | Modify | Shared button chrome gates its ring on the focus modality |
| `app/native/sources/native-app/design-system/atoms/icon-button.swift` | Modify | Player button gates its ring on the focus modality |
| `app/native/sources/native-app/design-system/atoms/floating-glass-button-style.swift` | Modify | Glass button gates its ring and honors forced focus |
| `app/native/sources/native-app/design-system/atoms/screen-control-styles.swift` | Modify | Sidebar and underline tab styles and Insights tile gate their rings |
| `app/native/sources/native-app/design-system/atoms/switch-style.swift` | Modify | Switch ring gates on the focus modality |
| `app/native/sources/native-app/design-system/atoms/time-link.swift` | Modify | Time link focus ring view gates on the focus modality |
| `app/native/sources/native-app/design-system/molecules/underline-tabs.swift` | Modify | One tab rings after keyboard navigation, the focused one or the selected one while the row alone holds focus |
| `app/native/sources/native-app/design-system/molecules/toolbar-tabs.swift` | Modify | One toolbar tab rings after keyboard navigation, the focused one or the open one while the row alone holds focus |
| `app/native/sources/native-app/design-system/molecules/form-parts.swift` | Modify | Removable tag focus edge gates on keyboard navigation |
| `app/native/sources/native-app/design-system/molecules/slider.swift` | Modify | Continuous slider thumb ring gates on keyboard navigation |
| `app/native/sources/native-app/design-system/molecules/stepped-slider.swift` | Modify | Stepped slider thumb ring gates on keyboard navigation |
| `app/native/sources/native-app/design-system/molecules/stats-line.swift` | Modify | Privacy control chrome renders the explanation by keyboard focus and hover only |
| `app/native/sources/native-app/design-system/organisms/menu-panel.swift` | Modify | Popup trigger keyboard fill follows keyboard focus only |
| `app/native/sources/native-app/design-system/organisms/notch-instruction.swift` | Modify | Notch quiet button ring gates on keyboard navigation |
| `app/native/sources/native-app/design-system/organisms/recording-indicator-picker.swift` | Modify | Recording style row focus ring view gates on keyboard navigation |
| `app/native/sources/native-app/design-system/organisms/sidebar-view.swift` | Modify | Shortcut hint follows keyboard focus only |
| `app/native/sources/native-app/dictionary-view.swift` | Modify | Match cell field well follows keyboard focus only |
| `app/native/tests/transcriber-tests/design-system-atom-tests.swift` | Modify | Rule, responder and typing tests plus rendered behavior tests for every shared and custom focus ring |
| `app/native/tests/transcriber-tests/meetings-area-design-tests.swift` | Modify | Privacy explanation pure rule checks beside the rendered Privacy chrome test |
| `app/design-system/components.json` | Modify | Register the internal focus chrome helpers |
| `app/feature-catalog/app-shell/keyboard-focus.md` | Create | Feature catalog entry for the shared focus modality |
| `app/feature-catalog/feature-catalog.md` | Modify | Catalog root section and feature table row |
| `app/manual-testing-playbook/app-shell/keyboard-focus.md` | Create | MUE-265 mouse click and Tab focus ring scenario |
| `app/manual-testing-playbook/manual-testing-playbook.md` | Modify | Playbook root section and index row |
| `app/design-system/README.md`, `DESIGN.md`, `styles/mapping.md`, `design-system.html`, component pages | Modify | Document the keyboard-only focus ring behavior |
| `app/changelog/v0.1.1.0.md` | Modify | Changelog bullet for the focus ring fix |
| `app/assets/screenshots/` | Modify | Re-taken affected component galleries and refreshed index heads |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | A shared focus modality installed at launch records pointer and keyboard focus navigation and shows a custom focus ring only when keyboard navigation moved focus or the render gallery forces focus. A launch starts in pointer modality, typing in a field editor or text editor never moves it, and Tab leaving either editor arms keyboard focus for the next control. |
| REQ-002 | Every shared button style and custom control that draws a focus ring or keyboard-focused fill reads the shared modality, so a mouse click leaves no stuck ring and focus leaving still clears it. An underline or toolbar tab row draws one ring in per-button chrome, on the focused tab button or on the selected or open tab while the row alone holds focus. |
| REQ-003 | Tests prove the focus ring rule, responder classification with an explicit first responder, typing in field and text editors without reading global key-window state, rendered behavior for every shared and custom ring site including floating glass, sliders, time link, recording indicator, notch and Privacy explanation chrome, and the playbook scenario checks mouse clicks, typing, Tab navigation including unselected tabs and leaving the notes editor in the installed app. |
| REQ-004 | The zoom-global metrics test remains behind the zoom global switch at its current path, and the load-sensitive agent terminal guardrail test remains hardened at its current path, with both recorded as verified at head. |
| REQ-005 | The build passes and two gate runs pass with zero failures and equal counts at or above 3800 tests. |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-006 | Design system documentation, feature catalog, playbook, changelog, manifest and catalog anchors stay true and the checkers print zero violations. |
| REQ-007 | Affected component renders are re-taken when their look changed, checked with `check_set.py` and `check_readme_images.py`, and the screenshot indexes name the new UI head. |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: `DesignSystemAtomTests` passes with the focus modality tests included in the gate.
- **SC-002**: The gate runs twice with zero failures and equal counts at or above 3800 tests.
- **SC-003**: `convention_check.py app` prints `violations=0`, catalog anchors print `violations=0`, playbook scenarios print `violations=0`, `check_readme_images.py` prints `RESULT: PASS` and `check_set.py` prints `RESULT: PASS`.
- **SC-004**: The re-taken component renders show no stuck focus ring and `app/design-system/` docs describe the keyboard-only ring rule.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS AND DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | SwiftUI focus state may stay true on multiple tab buttons after one click | Stuck white rings persist | Gate every ring on the shared modality, gate tab rings by selection, clear on any mouse down and ring per focused tab or toolbar button |
| Risk | Typing in a field flips the modality to keyboard and restores a ring after a pointer flow | A ring returns on Escape focus return | Classify the field editor and text editor responders so typing leaves the modality alone, start in pointer modality and test hosted field and text editors with explicit responders |
| Risk | Tab leaving a multi-line editor keeps pointer modality | The next control shows no ring during keyboard navigation | Treat Tab as keyboard focus in both field and text editor responders and test the transition |
| Risk | Toolbar tab focus computed at container level misses a focused tab button | Missing ring under Full Keyboard Access or VoiceOver | Bind each tab button to its row and draw the ring in per-button chrome reading the shared modality |
| Risk | SwiftUI reports a row as focused while one of its buttons holds focus | A focused unselected tab and the selected tab both ring | Ring the selected tab only when no tab button holds focus, and walk real focus over whole rows in the tests |
| Risk | Source-string tests pass while an overlay reverts to plain `isFocused` | The stuck-ring regression ships green | Render the controls and chrome in a dark host, set pointer then keyboard modality and compare pixels and accent ring pixels, including the six previously uncovered files and the Privacy explanation chrome |
| Risk | The typing test reads the shared key window while suites run in parallel | Cross-suite flake | Classify the real first responder with an explicit responder overload and pass that responder to the modality without reading global key-window state |
| Risk | Removing focus visibility would hurt keyboard users | Accessibility regression | Keyboard navigation keys set keyboard modality and tests pin the rule |
| Risk | Parallel identity cleanup renames files and shifts anchors | Merge conflicts or stale anchors | Keep commits focused, do not rename identifiers, re-point anchors after source edits |
| Dependency | Existing tests and build caches in shared heavy slots | Build and gate wait for a slot | Use the shared slot protocol and release it after every heavy step |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:nfr -->
## L2: NON-FUNCTIONAL REQUIREMENTS

### Performance

- **NFR-P01**: The focus event monitor handles one pointer down or keyboard navigation key event with constant work and no layout work outside SwiftUI observation.
- **NFR-P02**: N/A, no throughput target for a desktop focus ring.

### Security

- **NFR-S01**: N/A, no authentication or network surface.
- **NFR-S02**: N/A, no stored data or credentials.

### Reliability

- **NFR-R01**: N/A, no service uptime.
- **NFR-R02**: The monitor returns every event unchanged so no input is swallowed.
<!-- /ANCHOR:nfr -->

---

<!-- ANCHOR:dependencies -->
## 7. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|------------|------|--------|-------------------|
| macOS 14.2 or later with SwiftUI and Observation | Internal | Green | Target platform of the app package |
| Shared heavy build slot | External | Waiting when busy | Build, gate and renders queue until a slot is free |
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:questions -->
## 8. OPEN QUESTIONS AND DEFAULTS

None block the lane. The two test findings are already fixed in history, and the lane records their current paths and evidence without duplicating commits. A starved gate later showed a gap in the terminal fixtures, which now sleep longer and look a minimum number of times before they give up. The installed-app MUE-265 scenario is deferred to the operator, so AC-003 stays Deferred until that run is recorded.
<!-- /ANCHOR:questions -->
