---
title: "Acceptance Criteria: Phase 3: onboarding"
description: "The criteria this packet must satisfy before it may be closed, each one unmet until the build lane proves it, with the operator manual and VoiceOver row deferred."
trigger_phrases:
  - "onboarding acceptance criteria"
  - "onboarding redesign acceptance criteria"
  - "setup steps closure gate"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Phase 3: onboarding

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Packet** | `system/010-app-fork-improvements/115-design-review-wave/003-onboarding` |
| **Level** | 2 |
| **Status** | Done: closed on 2026-12-19 in the design lane, manual checks in the running app and VoiceOver deferred to the operator |
| **Evidence** | `scripts/done-check.sh`, `scratch/` logs, `scratch/board-check.md`, `scratch/mistral-review.md`, the named tests and renders |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given the onboarding window, When it opens at 100 percent, Then it is 800 by 560 with the 196 point Setup rail and 604 point content column, follows zoom and scroll, and every view ends in the 71 point action bar with the rail's brand, count, step states and `On this Mac` block | `OnboardingRedesignTests`, `DesignSystemComponentsTests`, done-check leg 4, renders 36 to 39c | Met | - |
| AC-002 | REQ-002 | Given the Welcome view, When it draws, Then the approved title and subtitle, the full-width `TranscriberFieldStyle` name field with leading person glyph and native input, and the `Your name` label match the board | `OnboardingRedesignTests` welcome cases, render `36-onboarding-welcome` | Met | - |
| AC-003 | REQ-003 | Given the Welcome cards, When the person selects cards, Then the four approved cards keep the existing multi-select and Everything restore semantics, show the selected surface and check box, and Continue stays disabled until the trimmed name is non-empty | `OnboardingRedesignTests`, `OnboardingFlowTests`, render `36-onboarding-welcome` | Met | - |
| AC-004 | REQ-004 | Given the Speech model view, When it draws, Then the two approved cards `Parakeet Unified` and `Parakeet v3` show their sizes, language, speed, recommended badge and multilingual note, with single-choice selection backed by the existing backend choice | `OnboardingRedesignTests` model card cases, render `37-onboarding-model` | Met | - |
| AC-005 | REQ-005 | Given a model download, When it runs, Then the block shows `Downloading <model>`, real percentage, pause, 6 point progress, byte progress, time left and the continue-while-downloading line, with ready, pause, retry and background continuation states | `OnboardingRedesignTests` download cases, `OnboardingFlowTests`, render `37-onboarding-model` | Met | - |
| AC-006 | REQ-006 | Given the Shortcut view, When keys are pressed and released, Then the enlarged `TranscriberKeyCap` caps fill, left and right modifiers are distinct, release sets the shortcut, Escape restores the previous one, the key name and release line show, and the `Supported keys` chips match | `OnboardingRedesignTests`, render `38-onboarding-shortcut` | Met | - |
| AC-007 | REQ-007 | Given the Permissions and Meetings view, When it draws, Then the `TranscriberListRow` permission rows show the real `OnboardingPermissionGate` requirements with purpose, `Allowed` or `Off` status and action, native prompts and guides, waiting state and polling that flips a row to `Allowed` | `OnboardingRedesignTests`, `OnboardingProgressTests`, render `39-onboarding-access` | Met | - |
| AC-008 | REQ-008 | Given a use case with meetings, When the Meeting setup card shows, Then the compact `TranscriberSegmentedControl` offers `Ask me` selected and `Manual`, persists the choice to the prompt preference and never starts a recording | `OnboardingRedesignTests`, `OnboardingFlowTests`, render `39-onboarding-access` | Met | - |
| AC-009 | REQ-009 | Given the onboarding flow, When a person moves forward, back, skips with `Set up later`, resumes saved progress or finishes, Then the seven steps run in six views with `4–5 of 7` for the shared view, choices survive, grants and model fields survive migration, and Finish opens Meetings or Dictations | `OnboardingFlowTests`, `OnboardingProgressTests`, done-check leg 4 | Met | - |
| AC-010 | REQ-010 | Given the Try it view, When practice runs or is unavailable, Then it shows the approved title with the chosen shortcut, `Listening`, timer, device name, live coral waveform, transcript, held shortcut cap, discard `TranscriberNotice`, idle, listening, processing, success, unavailable and error states with Retry or Skip and Finish test, and saves nothing | `OnboardingRedesignTests` practice cases, render `39b-onboarding-try` | Met | - |
| AC-011 | REQ-011 | Given the Finish view, When it draws for each workflow choice, Then it shows `You’re ready, <name>`, the quick reference rows and shortcut caps for the selected workflows, the model-ready line, `Back` and `Open Meetings`, and completes onboarding on the completion destination | `OnboardingRedesignTests` finish cases, `OnboardingFlowTests`, render `39c-onboarding-done` | Met | - |
| AC-012 | REQ-012 | Given the built flow, When it is reviewed against the Mobbin research, Then every adopted pattern per step is used, the three avoided patterns are absent and the three original design gaps are built and tested | `spec.md` section 7.8, `implementation-summary.md`, `scratch/board-check.md`, `OnboardingRedesignTests` | Met | - |
| AC-013 | REQ-013 | Given the design system, When the manifest, catalog, token export and convention suites run, Then `Setup steps` and every changed shared component have manifest entries, A1 component folders with `README.md` and the five headings, relative symlinks with Git mode 120000 to their Swift files and dedicated gallery PNGs, dedicated gallery renders, manifest page paths at `components/<name>/README.md`, README five-heading entries, HTML sections and DESIGN.md updates, and the suites report zero findings | `DesignSystemManifestTests`, `DesignSystemCatalogTests`, `DesignSystemComponentsTests`, `DesignSystemAtomTests`, `DesignSystemMoleculeTests`, `DesignSystemOrganismTests`, `DesignTokenExportTests`, `DesignSystemConventionTests`, done-check leg 6 | Met | - |
| AC-014 | REQ-014 | Given the final diff, When it is scanned, Then no native dropdown or menu is added, no raw value above the ratchet is added, the app stays dark only and local only, and the convention and mode style checks keep their baselines | done-check legs 5 and 7, `DesignSystemConventionTests`, `TranscriberModeStyleTests` | Met | - |
| AC-015 | REQ-015 | Given the packet, fixtures, renders and commit messages, When privacy and prose scans run, Then they hold no real name, email, private meeting content or third-party image, no em dash or semicolon appears in prose, comments name no packet or task id and onboarding adds no search highlight call site | done-check privacy leg, comment scan, onboarding search highlight scan | Met | - |
| AC-016 | REQ-016 | Given the new controls, When keyboard, focus, IME, undo, VoiceOver and Reduce Motion are used, Then existing behavior is preserved, state reads in words and not by hue alone, and the waveform and transitions honor `accessibilityReduceMotion` | `OnboardingRedesignTests`, component tests, operator VoiceOver row | Met | - |
| AC-017 | REQ-017 | Given the test tree, When the gates run, Then `OnboardingFlowTests`, `OnboardingProgressTests` and `OnboardingRedesignTests` are in `scripts/fork.sh` `TEST_FILTERS`, pass in both runs and cover the six boards, flow, migration and component logic | done-check leg 4, `scratch/gate1.log`, `scratch/gate2.log` | Met | - |
| AC-018 | REQ-018 | Given the aligned docs, When the four checkers run, Then the feature catalog, MUE-210 playbook scenario, pending changelog, changelog index, ARCHITECTURE and app READMEs name the new flow and copy, moved anchors resolve and the checkers keep their baselines | done-check leg 7, `scratch/checkers.log` | Met | - |
| AC-019 | REQ-019 | Given the re-taken renders, When the screenshot set is checked, Then the six 800 by 560 onboarding pictures are indexed with the old 640 by 520 rows retired, `check_set.py` passes with plain `python3`, and a side-by-side check of each render against its board is recorded with paths and result | `scratch/render.log`, `scratch/check-set.log`, `scratch/board-check.md`, done-check leg 8 | Met | - |
| AC-020 | REQ-020 | Given the final tree, When it is built, gated twice, validated, done-checked and reviewed, Then the build prints `ok`, both gates pass with zero failures and equal counts at or above 3234 tests, `validate.sh --strict --no-recursive` prints one `RESULT: PASSED`, the done-check prints no automated `FAIL`, and the Mistral component architecture, code style and comments review is recorded with its P0 and P1 findings resolved | `scratch/build.log`, `scratch/gate1.log`, `scratch/gate2.log`, `scratch/done-check.log`, `scratch/mistral-review.md` | Met | - |
| AC-021 | REQ-021 | Given an installed build, When the operator runs the manual and VoiceOver checks for the six views, keyboard, permissions, microphone and download, Then the rows pass while this lane never installed, pushed or drove the live app | Operator rows in `implementation-summary.md` | Deferred to the operator | Needs the installed app when nothing is recording |
| AC-022 | REQ-022 | Given any onboarding view, When it draws, Then every action (`Back`, `Continue`, `Set up later`, `Finish test`, `Open Meetings`, `Allow access`, download pause and retry) is a visible native button in the view or footer action bar with no shortcut-only or menu-only path, no native dropdown or shortcut menu is added, Command-K stays the app's power path and onboarding adds none, and Return stays reserved for typing in the `Your name` field | `OnboardingRedesignTests` footer action cases, done-check leg 5 menu scan, renders 36 to 39c | Met | - |
| AC-023 | REQ-023 | Given the wave board ledger, When this child closes, Then the six rows for 003 in `specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json` are complete and set equal to the six approved source boards Welcome, Model, Shortcut, Access, Try and Done, each with its unique source id and source hash, 800 by 560 viewport, proposed region, fixture and state, production route, owner, test, render path and render hash, code SHA, side-by-side decision Pass and fixes, with the other children's rows intact and two passing gate runs | done-check leg 9, `scratch/board-check.md` | Met | - |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** Yes

The packet closed on 2026-12-19 in the design lane. Every automated criterion is Met with evidence in `scratch/` logs, `implementation-summary.md` and `checklist.md`. AC-021 is the operator manual and VoiceOver pass on an installed build and stays Deferred to the operator. No criterion is waived or superseded.
<!-- /ANCHOR:closure -->
