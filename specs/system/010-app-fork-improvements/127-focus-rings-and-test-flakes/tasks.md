---
title: "Tasks: Focus rings and test flakes"
description: "Task list for the shared keyboard focus modality, responder roles, per-button underline and toolbar tab chrome, rendered behavior tests for every custom ring and the Privacy chrome, docs, playbook scenario and renders, plus verification of the two already-landed test hardening fixes."
trigger_phrases:
  - "focus rings and test flakes tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Focus rings and test flakes

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:notation -->
## Task Notation

| Prefix | Meaning |
|--------|---------|
| `[x]` | Done, with the evidence named on the line |
| `[ ]` | Open |
| `[O]` | The operator's, in the installed app |

**Task Format**: `T### [P?] Description (file path). Verify: <command> prints <expected output>`.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Read AGENTS.md, the code skill, design system README and DESIGN.md, and inventory every `.focusEffectDisabled()`, `@Environment(\.isFocused)` and custom focus ring site. Evidence: inventory in `plan.md` affected surfaces and the tool output saved in `scratch/`.
- [x] T002 Confirm the two 2026-12-20 findings are already fixed at the branch head. Evidence: `metrics-tests.swift:194-195` gates the zoom walk behind `TRANSCRIBER_ZOOM_GLOBAL_TESTS`, and `agent-terminal-guardrail-tests.swift:298-379` carries the hardened foreground fixture from commits `947b404e` and `98c2af91`.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T003 Add the shared focus modality and pure ring rule in `design-system/tokens/focus-modality.swift`, and install the event monitor in `app-delegate.swift`. Evidence: `TranscriberFocusModalityLogic` and `TranscriberFocusModality.shared.start()` at `app-delegate.swift:35`.
- [x] T004 Gate the shared button chrome, player button, floating glass button, switch, sidebar styles, underline tab style, Insights tile and trigger style on the shared modality. Evidence: `button-style.swift`, `icon-button.swift`, `floating-glass-button-style.swift`, `switch-style.swift`, `screen-control-styles.swift`.
- [x] T005 Gate the underline and toolbar tabs to the selected tab only after keyboard navigation. Evidence: `underline-tabs.swift:51`, `toolbar-tabs.swift:98`.
- [x] T006 Gate the custom controls: time link, removable tag, sliders, privacy explanation, popup trigger, notch buttons, recording indicator rows, sidebar shortcut hint and dictionary match cell. Evidence: `time-link.swift`, `form-parts.swift`, `slider.swift`, `stepped-slider.swift`, `stats-line.swift`, `menu-panel.swift`, `notch-instruction.swift`, `recording-indicator-picker.swift`, `sidebar-view.swift`, `dictionary-view.swift`.
- [x] T007 Add Swift Testing cases for the rule, event transitions and shared control source checks in `design-system-atom-tests.swift`. Evidence: `focusRingFollowsKeyboardNavigation`, `sharedControlsUseFocusModality`.
- [x] T008 Update design system docs, component pages, feature catalog entry and root, MUE-265 playbook scenario and root, changelog and catalog anchors. Evidence: `app/design-system/`, `app/feature-catalog/app-shell/keyboard-focus.md`, `app/manual-testing-playbook/app-shell/keyboard-focus.md`, checkers at zero.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T009 Build with `bash scripts/app.sh build` under the shared slot and cache `~/Library/Caches/transcriber-fork-w127`. Evidence: `scratch/build.log` carries `head=5d6efcae39eeb39a371a9694f1ed73e1d05f61b4`, the ok line ending in `Shortcuts metadata` and `build exit=0`.
- [x] T010 Run the filtered gate twice with `gate.sh`. Evidence: `scratch/gate1.log` and `scratch/gate2.log` both carry `head: 5d6efcae`, `Test run with 3889 tests in 334 suites passed` and `gate exit=0`.
- [x] T011 Check the affected component renders and run `python3 app/scripts/check_set.py app/assets/screenshots` and `python3 -I scripts/checks/check_readme_images.py --root .`. Evidence: the 24-gallery comparison at `f5866a9d` in `scratch/render.log` and `scratch/render-compare.log` showed only display profile drift and no visual change, the review fixes change pointer and keyboard behavior and no drawn state, no PNG was replaced, `scratch/checkers.log` has `check_set` `pngs=348 linked=348 PASS` and `check_readme_images` `stale=0 PASS`, and both index Head lines name `8d80de6a5e764745ebd050398c36cef1befe6ea6`.
- [x] T012 Run the four checkers and `python3 -I -m unittest discover -s scripts/checks -p "test_*.py"`. Evidence: `scratch/checkers.log` holds convention `violations=0`, catalog `entries=265 anchors=1145 violations=0`, playbook `scenarios=265 entries=265 violations=0`, README images PASS and unit tests `Ran 119 tests ... OK`.
- [x] T013 Run strict validation of this packet. Verify: `RESULT: PASSED`. Evidence: `scratch/validate.log` reports `Errors: 0  Warnings: 0` and `RESULT: PASSED`.
- [O] T014 Run MUE-265 mouse click, typing and Tab focus ring scenario in the installed app. The lane never drives the installed app.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:phase-4 -->
## Phase 4: Independent Review Fixes

- [x] T015 Classify the key event responder in the shared focus rule so a field editor keeps only Tab, a text editor leaves the modality alone and a launch starts in pointer modality. Evidence: `focus-modality.swift:20` `Responder`, `:41` `input`, `:75` `TranscriberFocusModality`, `:109` `responder`, and `design-system-atom-tests.swift:133` `typingInFieldEditorKeepsPointerModality`.
- [x] T016 Move the underline tab ring into a per-button chrome with its own button focus state and selected-tab container ring. Evidence: `screen-control-styles.swift:159` `TranscriberUnderlineTabButtonStyle`, `:167` `TranscriberUnderlineTabChrome`, `underline-tabs.swift:134` `TranscriberUnderlineTabButtonStyle`, and `design-system-atom-tests.swift:337` `renderedUnderlineTabRowFollowsFocus`.
- [x] T017 Replace the source-string control and Privacy condition checks with behavior tests. Evidence: `design-system-atom-tests.swift:220` `renderedCoreChromeFollowsModality`, `:236` `renderedChromeFamilyFollowsModality`, `meetings-area-design-tests.swift:635` `privacyExplainsBeforeToggle`, and `stats-line.swift:28` `showsExplanation`.
- [x] T018 Fix the stale Privacy comments to say keyboard focus. Evidence: `stats-line.swift:17` explanation summary and `:80` `TranscriberPrivacyControl` doc comment.
- [x] T019 Mark AC-003 Deferred to the operator and make the new behavior tests the AC-002 evidence. Evidence: `acceptance-criteria.md:32` and `:31`.
- [x] T020 Re-run build, two gates, checkers and strict validation after the review fixes. Evidence: `scratch/build.log`, `scratch/gate1.log`, `scratch/gate2.log`, `scratch/checkers.log`, `scratch/validate.log`.
<!-- /ANCHOR:phase-4 -->

---

<!-- ANCHOR:phase-5 -->
## Phase 5: Second Review Fixes

- [x] T021 Treat Tab in a field editor or multi-line text editor as keyboard focus navigation while typing keys stay out of the modality. Evidence: `focus-modality.swift:42` `input`, `:56` responder switch, and `design-system-atom-tests.swift:182` `typingInTextEditorKeepsPointerModality`.
- [x] T022 Move the toolbar tab ring into a per-button chrome with its own focus state and container selected condition. Evidence: `toolbar-tabs.swift:227` `TranscriberToolbarTabButtonStyle`, `:179` `TranscriberToolbarTabButtonStyle`, and `design-system-atom-tests.swift:299` `renderedToolbarTabRowFollowsFocus`.
- [x] T023 Restore rendered revert coverage for the floating glass button, notch quiet button, range and stepped slider tracks, time link ring, recording indicator row ring and Privacy control chrome. Evidence: `design-system-atom-tests.swift:265`, `:275`, `:287`, `:308`, `time-link.swift:107`, `slider.swift:224`, `stepped-slider.swift:130`, `recording-indicator-picker.swift:204`, `notch-instruction.swift:277`, `stats-line.swift:103`.
- [x] T024 Make the field editor typing test independent of global key-window state with explicit responder classification and an explicit responder overload. Evidence: `focus-modality.swift:105` `apply(_:responder:)`, `:114` `responder(for firstResponder:)`, and `design-system-atom-tests.swift:133` `typingInFieldEditorKeepsPointerModality`.
- [x] T025 Update design-system docs, manifest internals, feature catalog, playbook step 10, changelog, architecture note and catalog anchors. Evidence: `app/design-system/README.md`, `DESIGN.md`, `components/toolbar-tabs/README.md`, `components.json`, `app/feature-catalog/app-shell/keyboard-focus.md`, `app/feature-catalog/app-shell/privacy-mode.md`, `app/manual-testing-playbook/app-shell/keyboard-focus.md`, `app/changelog/v0.1.1.0.md`, `app/ARCHITECTURE.md`.
- [x] T026 Re-run build, two gates, affected renders or comparison, checkers and strict validation at the final tree. Evidence: build, gate logs and checkers at `70dd5dfe`, render comparison `compared=24 same=24 changed=0`, `scratch/validate.log`.
<!-- /ANCHOR:phase-5 -->

---

<!-- ANCHOR:phase-6 -->
## Phase 6: Third Review Fixes

- [x] T027 Move the tab ring rule into one pure helper per tab list and test button focus, row focus with selection and neither. Evidence: `toolbar-tabs.swift:89` `showsFocus`, `underline-tabs.swift:33` `showsFocus`, and `design-system-atom-tests.swift:113` `tabFocusRule`.
- [x] T028 Render the real toolbar and underline tab buttons and prove the tests fail with the old rule. Evidence: `design-system-atom-tests.swift:299` and `:337`, which now walk whole rows, `scratch/r3-mut-helper.log` with 8 issues, `scratch/r3-mut-callsite.log` with 4 issues, and `scratch/r3-green.log` with 67 tests passed.
- [x] T029 Rename the range slider track to `TranscriberRangeSliderTrack`, register it and correct the records that said every helper was registered. Evidence: `slider.swift:224`, `components.json:3071`, `implementation-summary.md` and ADR-004.
- [x] T030 Re-run build, two gates, the render comparison, checkers and strict validation. Evidence: build and render comparison `compared=24 same=24 changed=0` at `443de93f`, both gates with 3896 tests and checkers at `84c949cc`, `scratch/validate.log`.
- [x] T031 Keep the two stubborn process tests valid when a gate starves. Evidence: `agent-terminal-guardrail-tests.swift:266`, `:323` and `:354`, the failed run in `scratch/gate2-final-failed.log`, and `scratch/r3-guardrail.log` with 21 tests passed.
<!-- /ANCHOR:phase-6 -->

---

<!-- ANCHOR:phase-7 -->
## Phase 7: Fourth Review Fixes

- [x] T032 Check whether a row reports focus while one of its buttons holds it, then ring one tab per row. Evidence: `toolbar-tabs.swift:89` and `underline-tabs.swift:33` `showsFocus`, `focus-modality.swift:166` `transcriberTabButtonFocus`, and `scratch/r4-double.log`, where the former rule draws two rings on a focused unselected tab.
- [x] T033 Test the focus binding of the real tab buttons with real window focus. Evidence: `design-system-atom-tests.swift:113` `tabFocusRule`, `:299` `renderedToolbarTabRowFollowsFocus`, `:337` `renderedUnderlineTabRowFollowsFocus`, green in `scratch/r4-green.log`, failing in `scratch/r4-unbound.log` without the binding and in `scratch/r4-left-behind.log` when an arrow key leaves the focused button behind.
- [x] T034 Give MUE-265 steps that reach an unselected meeting tab and an unselected Settings tab with macOS Keyboard navigation on. Evidence: `app/manual-testing-playbook/app-shell/keyboard-focus.md` steps 7 to 10.
- [x] T035 Re-run build, two gates, the render comparison, checkers and strict validation. Evidence: build and both gates with 3896 tests at `45551564`, render comparison `compared=24 same=24 changed=0` at `8a50eb11`, `scratch/checkers.log`, `scratch/validate.log`.
<!-- /ANCHOR:phase-7 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- Every `[x]` line names its evidence.
- T009 to T013 and T015 to T035 pass before this packet is closed.
- T014 is the operator's after an install, so AC-003 stays Deferred until that run is recorded.
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: `spec.md`
- **Plan**: `plan.md`
- **Decisions**: `decision-record.md`
- **Closure gate**: `acceptance-criteria.md`
<!-- /ANCHOR:cross-refs -->

---

<!-- ANCHOR:protocol -->
## Verification Protocol

| Priority | Handling | Completion Impact |
|----------|----------|-------------------|
| **[P0]** | Hard blocker | Cannot claim done until complete |
| **[P1]** | Required | Complete or get operator approval |
| **[P2]** | Optional | Can defer with a documented reason |
<!-- /ANCHOR:protocol -->

---

<!-- ANCHOR:pre-impl -->
## Pre-Implementation

- [x] CHK-101 [P0] Requirements documented in `spec.md`
- [x] CHK-102 [P0] Approach defined in `plan.md`
- [x] CHK-103 [P1] Focus ring call sites and `.focusEffectDisabled()` sites inventoried
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-110 [P0] `convention_check.py app` reports `violations=0` (scratch/checkers.log)
- [x] CHK-111 [P0] `check_catalog_anchors.py` reports `violations=0` (entries=265 anchors=1145)
- [x] CHK-112 [P0] `check_playbook_scenarios.py` reports `violations=0` (scenarios=265 entries=265)
- [x] CHK-113 [P1] Comments explain the durable why and name no packet, task or finding id
- [x] CHK-114 [P0] No new native dropdown, menu, picker or context menu
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-120 [P0] `DesignSystemAtomTests` passes in the gate (3889 tests in 334 suites)
- [x] CHK-121 [P0] Both gate runs pass with zero failures and equal counts at or above 3800 tests (3889 tests each)
- [x] CHK-122 [P1] `check_set.py` and `check_readme_images.py` pass (pngs=348, stale=0)
- [x] CHK-123 [P1] Strict packet validation prints `RESULT: PASSED` (scratch/validate.log)
- [x] CHK-124 [P0] Rendered behavior tests fail if a ring overlay stops reading the shared modality across shared buttons, glass, notch, sliders, time link, recording indicator, Privacy chrome and underline and toolbar tabs (design-system-atom-tests.swift:220, :236, :265, :275, :287, :299, :308, :337)
- [x] CHK-125 [P1] Typing in a field editor or text editor leaves the modality in pointer and Tab arms keyboard focus (design-system-atom-tests.swift:133, :182)
- [x] CHK-127 [P0] The tab tests fail when the rule or the button that calls it goes back to the row-level rule (scratch/r3-mut-helper.log, scratch/r3-mut-callsite.log)
- [x] CHK-128 [P0] A tab row draws one ring, and the tests fail when a tab button loses its focus binding (scratch/r4-double.log, scratch/r4-unbound.log)
- [x] CHK-126 [P1] The typing tests pass explicit responders and never read global key-window state (focus-modality.swift:105, :114)
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-130 [P0] Catalog anchors and playbook scenarios at `violations=0`
- [x] CHK-131 [P0] README images check passes (readme_images=15 stale=0)
- [x] CHK-133 [P1] AC-003 is Deferred to the operator, AC-002 evidence is the rendered behavior test and the Privacy comment says keyboard focus
- [x] CHK-132 [P1] No real names, titles or addresses in tracked files
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-140 [P0] No secret, key or config value added or printed
- [x] CHK-141 [P0] Focus monitor returns every event unchanged and adds no network or storage surface
- [x] CHK-142 [P1] Renders use fixtures and a synthetic home outside the real home folder (scratch/render.log)
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-150 [P1] Lane logs and temporary render output live outside the tracked tree (gitignored scratch)
- [x] CHK-151 [P1] The render output folder is removed after the comparison into `app/assets/screenshots`
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 15 | 15/15 |
| P1 Items | 11 | 11/11 |
| P2 Items | 0 | 0/0 |

**Verification Date**: 2026-12-22
<!-- /ANCHOR:summary -->
