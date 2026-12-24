---
title: "Acceptance Criteria: Focus rings and test flakes"
description: "The criteria this packet must satisfy before it may be closed, each one met, deferred to the operator, waived with a reason, or superseded by one."
trigger_phrases:
  - "focus rings and test flakes acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Focus rings and test flakes

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** `system/010-app-fork-improvements/127-focus-rings-and-test-flakes`
**Level:** 2
**Status:** Review round 4 fixes built and verified, operator MUE-265 run deferred
**Date:** 2026-12-22
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver | Verified-At |
|-------|-----|---------------------|--------------|--------|--------|-------------|
| AC-001 | REQ-001 | Given the shared focus modality, When focus is true after a pointer press or typing in a field editor or text editor, Then no custom focus ring shows, and when keyboard navigation moves focus or Tab leaves either editor, Then the ring shows | `app/native/tests/transcriber-tests/design-system-atom-tests.swift:66` `focusRingFollowsKeyboardNavigation`, `:133` `typingInFieldEditorKeepsPointerModality` and `:182` `typingInTextEditorKeepsPointerModality` | Met | - | 455515644066769a1aa1c99734825176314ae157 |
| AC-002 | REQ-002 | Given shared buttons, switches, sliders, tabs, floating glass, notch, time link, recording indicator, Privacy chrome and custom controls, When a mouse click or typed text focuses one, Then no ring or keyboard-focused fill remains, and focus leaving clears keyboard rings | `app/native/tests/transcriber-tests/design-system-atom-tests.swift:220` `renderedCoreChromeFollowsModality`, `:236` `renderedChromeFamilyFollowsModality`, `:265` `renderedGlassAndNotchChromeFollowsModality`, `:275` `renderedSliderTracksFollowModality`, `:287` `renderedInlineFocusRingsFollowModality`, `:299` `renderedToolbarTabRowFollowsFocus`, `:308` `renderedPrivacyExplanationFollowsModality`, `:337` `renderedUnderlineTabRowFollowsFocus`, `:113` `tabFocusRule` and `app/native/sources/native-app/design-system/tokens/focus-modality.swift:65` | Met | - | 455515644066769a1aa1c99734825176314ae157 |
| AC-003 | REQ-003 | Given the installed app, When the operator clicks header, tab and toolbar buttons with the mouse, types a query, Tabs through them to an unselected tab and presses Tab out of the notes editor, Then no ring appears after clicks or typing and one ring appears on Tab stops including the control after the editor | `app/manual-testing-playbook/app-shell/keyboard-focus.md:1` MUE-265 scenario including the unselected tab steps 8 and 10 and the notes editor step 12, operator run pending after an install | Deferred to the operator | - | - |
| AC-004 | REQ-004 | Given the branch head, When the zoom-global metrics test and the agent terminal foreground job guardrail test are inspected, Then the zoom test is behind `TRANSCRIBER_ZOOM_GLOBAL_TESTS` and the terminal fixture is hardened | `app/native/tests/transcriber-tests/metrics-tests.swift:195`, `app/native/tests/transcriber-tests/agent-terminal-guardrail-tests.swift:299`, commits `947b404e`, `98c2af91` and `84c949cc` | Met | - | 455515644066769a1aa1c99734825176314ae157 |
| AC-005 | REQ-005 | Given the final tree, When the build and two gate runs execute, Then the build prints its ok line and both gates pass with zero failures and equal counts at or above 3800 tests | `scratch/build.log` head `45551564` ok line `build exit=0`, `scratch/gateC-1.log` and `scratch/gateC-2.log` at `45551564` both `Test run with 3896 tests in 334 suites passed` and `gate exit=0` | Met | - | 455515644066769a1aa1c99734825176314ae157 |
| AC-006 | REQ-006 | Given the final docs, When the checkers run, Then convention, catalog anchors and playbook print `violations=0` and unit tests pass | `scratch/checkers.log`: convention violations=0, catalog entries=265 anchors=1147 violations=0, playbook scenarios=265 entries=265 violations=0, checker unittest Ran 119 tests OK | Met | - | 455515644066769a1aa1c99734825176314ae157 |
| AC-007 | REQ-007 | Given the final renders, When `check_set.py` and `check_readme_images.py` run, Then both pass and the indexes name the UI head, with any changed gallery replaced | `scratch/checkers.log` check_set pngs=348 linked=348 PASS and readme_images stale=0 PASS, `scratch/render.log` wrote 24 pictures and `scratch/render-compare.log` compared=24 same=24 changed=0, index heads `app/assets/screenshots/components/index.md:14` and `app/assets/screenshots/screens/index.md:15` name `8a50eb1171d9c8c49bf2534d0144fe8566a1bf94`, no PNG replaced | Met | - | 8a50eb1171d9c8c49bf2534d0144fe8566a1bf94 |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** No until the operator runs MUE-265 after an install. All automated criteria are Met with the build, two gates, render and checker evidence and strict validation recorded in `implementation-summary.md`. AC-003 is Deferred to the operator, including the unselected tab steps, and the lane never drives the installed app.
<!-- /ANCHOR:closure -->
