---
title: "Checklist: onboarding"
description: "The working checklist for the approved onboarding redesign: what must be true before it is called done, and how each line is proven."
trigger_phrases:
  - "onboarding redesign checklist"
  - "setup steps checklist"
  - "onboarding renders checklist"
importance_tier: "important"
contextType: "general"
---

# Checklist: onboarding

One line per thing that had to be true. A line is ticked only when the command or check beside it ran and its output was read. The code, docs and screenshots landed locally on branch `bd-003`, with the Spec trailer, never pushed and never installed. Every line except the operator manual pass is ticked with its proof.

## Window, rail and flow

- [x] CHK-001 The onboarding window opens at 800 by 560 with the 196 point Setup rail and 604 point content column, still follows zoom and clamps to the screen with scrolling. Proof: window metric tests, `rg -n 'width: 800, height: 560' app/native/sources/native-app/onboarding-window-controller.swift`.
- [x] CHK-002 The rail is the shared `TranscriberSetupSteps` component with the coral diamond waveform mark, `Transcriber` wordmark, `Setup` header and count, seven named step rows with completion marks and current states and the persistent `On this Mac` privacy block. Proof: `DesignSystemComponentsTests`, `OnboardingRedesignTests`.
- [x] CHK-003 The seven steps run in six views, the shared Permissions and Meetings view counts `4–5 of 7`, active steps follow the chosen use case, and Back preserves choices. Proof: `OnboardingFlowTests`, `OnboardingRedesignTests`.
- [x] CHK-004 `Set up later` on the Access view skips ungranted permissions without starting a recording and continues to the next active step or Finish. Proof: `OnboardingFlowTests`, `OnboardingRedesignTests`.
- [x] CHK-005 Resuming old saved progress lands on the equivalent new step with known grants and model fields intact, and Finish opens Meetings or Dictations through `completionTab`. Proof: `OnboardingProgressTests`, `OnboardingFlowTests`.
- [x] CHK-006 The bottom pagination dot row, the per-permission counter and the retired one-at-a-time permission view are gone. Proof: `rg` scan in T018 prints no matches.

## The six approved boards

- [x] CHK-007 Board 1 Welcome shows the approved title, subtitle, full-width `TranscriberFieldStyle` name field with a leading person glyph, and the four equal use-case cards `Voice notes`, `Dictation`, `Meetings` and `Everything` with approved copy, glyphs, selected surface and check boxes. Proof: `OnboardingRedesignTests` welcome cases and render `36-onboarding-welcome`.
- [x] CHK-008 The use-case selection keeps the existing multi-select and Everything restore semantics and Continue stays disabled until the trimmed name is non-empty. Proof: `OnboardingRedesignTests`, `OnboardingFlowTests`.
- [x] CHK-009 Board 2 Speech model shows the two compare cards `Parakeet Unified` and `Parakeet v3` with approved sizes, language, speed, recommended badge, multilingual note and selected radio style. Proof: `OnboardingRedesignTests` model card cases and render `37-onboarding-model`.
- [x] CHK-010 The download block shows the real download snapshot in `Downloading <model>`, percentage, pause, 6 point track, byte progress, time left and `The download will continue while you finish setup.` with ready, pause, retry and background continuation states. Proof: `OnboardingRedesignTests` download cases, `OnboardingFlowTests`.
- [x] CHK-011 Board 3 Shortcut shows the recorder panel, the enlarged key caps `⌘ command`, space, `⌘ command`, `⌥ option` selected and `⌃ control`, the selected key name `Right Option`, the release line and the `Supported keys` chips. Proof: `OnboardingRedesignTests` key mapping cases and render `38-onboarding-shortcut`.
- [x] CHK-012 The caps fill as keys are pressed, left and right modifiers are distinct, release sets the shortcut, Escape restores the previous shortcut, and existing shortcut validation and combination behavior stay intact. Proof: `OnboardingRedesignTests`, `OnboardingProgressTests`.
- [x] CHK-013 Board 4 Permissions and Meetings shows the approved heading, subtitle, `TranscriberListRow` permission rows with purpose, status and action, and the `Meeting setup` card with the compact `TranscriberSegmentedControl` `Ask me` and `Manual`. Proof: `OnboardingRedesignTests` access cases and render `39-onboarding-access`.
- [x] CHK-014 Permission rows cover the real `OnboardingPermissionGate` requirements for the chosen use case, native prompts, System Settings guides and polling flip a row to `Allowed` on its own, and resume or restart keeps the gate authoritative. Proof: `OnboardingProgressTests`, `OnboardingFlowTests`, `OnboardingRedesignTests`.
- [x] CHK-015 The `Ask me` or `Manual` choice persists to the meeting prompt preference, defaults to `Ask me` and never starts a recording automatically. Proof: `OnboardingRedesignTests`, `OnboardingFlowTests`.
- [x] CHK-016 Board 5 Try it shows the approved title with the chosen shortcut, the practice card with `Listening`, timer, device name, live coral waveform driven by microphone level, provisional or final transcript, held shortcut cap with `Held` and `Esc to cancel`, and the discard `TranscriberNotice` line. Proof: `OnboardingRedesignTests` practice cases and render `39b-onboarding-try`.
- [x] CHK-017 Practice states cover idle, listening, processing, success, unavailable and error with Retry or Skip, the practice recording and transcript are never saved, and Finish test advances to Finish. Proof: `OnboardingRedesignTests`, the existing dictation lifecycle tests.
- [x] CHK-018 Board 6 Finish shows `You’re ready, <name>`, the quick reference rows for the selected workflows with `TranscriberShortcutHint` caps, the model-ready line and `Back` and `Open Meetings`. Proof: `OnboardingRedesignTests` finish cases and render `39c-onboarding-done`.
- [x] CHK-019 The finish quick reference shows `Dictate into any app` with the chosen shortcut, `Join and transcribe` with `⌘ T`, `Ask about a meeting` with `⌘ J` and `Open actions` with `⌘ K` for dictation and meetings, and follows other workflow choices. Proof: `OnboardingRedesignTests`.

## Mobbin patterns and original design gaps

- [x] CHK-020 The adopted Mobbin patterns are named per step in the docs and visible in the boards, including the real selectable cards, the calm waiting/download copy, the key caps teaching screen, permission priming with persistent privacy and inline sentence control, the live practice field and the ready finish screen. Proof: `spec.md` section 7.8, feature catalog and implementation summary.
- [x] CHK-021 The three avoided patterns are absent: no account, upsell, trial, invite or pairing step, no pre-ticked data-sharing toggle, and no equal-weight anonymous dot row or per-permission counter. Proof: source scan and `OnboardingRedesignTests`.
- [x] CHK-022 The three original design gaps are built and tested: the model download screen, the shortcut recording field with filling key caps, and the macOS Accessibility and Screen Recording permission screens with waiting states. Proof: `OnboardingRedesignTests`, renders and board check.

## Design system, code quality and accessibility

- [x] CHK-023 `Setup steps` is a manifest component in its A1 component folder `app/design-system/components/setup-steps/` with `README.md` and the five headings, relative symlinks with Git mode 120000 to its Swift file and dedicated gallery PNG, a dedicated gallery render, README five-heading entry, HTML catalogue section, model and slots, and `TranscriberKeyCap`, `TranscriberShortcutHint`, `TranscriberListRow`, `TranscriberPaneHeader` and `TranscriberActionBar` changes are registered and documented in their A1 component folders and dedicated galleries. Proof: `DesignSystemManifestTests`, `DesignSystemCatalogTests`, done-check leg 6.
- [x] CHK-024 `app/design-system/DESIGN.md` sections this surface touches are updated and the token export golden stays passing without regenerating `tokens.json` unless a new theme role is added. Proof: `DesignTokenExportTests`.
- [x] CHK-025 No raw colour, radius, spacing, type or motion literal is added above the ratchet, tokens only, and no native dropdown or menu is added. Proof: `DesignSystemConventionTests`, `TranscriberModeStyleTests`, T018 scan.
- [x] CHK-026 Accessibility, keyboard, focus, IME, undo and Reduce Motion are preserved on every new control, states read in words and not by hue alone, and the live waveform and transitions honour `accessibilityReduceMotion`. Proof: `OnboardingRedesignTests` and component tests, operator VoiceOver row.
- [x] CHK-027 Comments explain the durable why only and name no packet, task, requirement or acceptance id. Proof: T025 comment review and done-check comment scan.
- [x] CHK-028 Onboarding adds no search highlight call site and no private search tinting, and the parent 115 ledger's call sites stay untouched. Proof: `rg -n -i 'highlight|searchMatch|tint' app/native/sources/native-app/onboarding*.swift` returns only the existing `.tinted` button style calls, which are not search highlights.

## Tests, renders and verification

- [x] CHK-029 `OnboardingFlowTests`, `OnboardingProgressTests` and `OnboardingRedesignTests` are in `scripts/fork.sh` `TEST_FILTERS` and pass in both gates. Proof: `rg -n '  Onboarding(Flow|Progress|Redesign)Tests' scripts/fork.sh` and the gate logs.
- [x] CHK-030 Six onboarding renders at 800 by 560 are committed, the old 640 by 520 shots and rows are retired, indexes and contact sheet are updated, and `check_set.py` passes with plain `python3`. Proof: `scratch/render.log`, `scratch/check-set.log`.
- [x] CHK-031 A side-by-side check of each of the six renders against its approved board is recorded with render paths and result. Proof: `scratch/board-check.md`.
- [x] CHK-032 The fork build prints its `ok` line and `build exit=0`, and two full gate runs pass with zero failures and equal counts at or above 3234 tests. Proof: `scratch/build.log`, `scratch/gate1.log`, `scratch/gate2.log`.
- [x] CHK-033 `validate.sh <folder> --strict --no-recursive` prints exactly one `RESULT: PASSED` and `scripts/done-check.sh` prints no automated `FAIL`. Proof: `scratch/done-check.log`, validator output.

## Docs, privacy and review

- [x] CHK-034 The feature catalog onboarding and onboarding-permissions entries, MUE-210 playbook scenario, pending changelog, changelog index, ARCHITECTURE and app READMEs name the new flow and copy, with moved anchors re-pointed. Proof: T020 docs diff and checker output.
- [x] CHK-035 The catalog, playbook, convention and README image checkers keep their baselines. Proof: `scratch/checkers.log`.
- [x] CHK-036 No real name, email address, meeting title, private content or third-party image is tracked in the packet, fixtures or renders, and no cloud, account, sharing, sync, install or push is added. Proof: done-check privacy leg.
- [x] CHK-037 Open questions and defaults from `spec.md` section 8 are restated in `implementation-summary.md`. Proof: `implementation-summary.md` defaults section.
- [x] CHK-038 The Mistral review of component architecture is recorded and its P0 and P1 findings are resolved. Proof: `scratch/mistral-review.md`.
- [x] CHK-039 The Mistral review of code style is recorded and its P0 and P1 findings are resolved. Proof: `scratch/mistral-review.md`.
- [x] CHK-040 The Mistral review of comments is recorded and its P0 and P1 findings are resolved. Proof: `scratch/mistral-review.md`.
- [ ] CHK-041 Manual and VoiceOver checks in the installed app stay open for the operator after an install when nothing is recording. Proof: operator rows in `implementation-summary.md`.
- [x] CHK-042 Common actions stay always visible and clickable, Command-K remains the power path, no onboarding action is reachable only through a shortcut menu, Return stays reserved for typing and no native dropdown or shortcut menu is added. Proof: `OnboardingRedesignTests` footer action cases, done-check leg 5 menu scan and renders 36 to 39c.
- [x] CHK-043 The six board ledger rows for Welcome, Model, Shortcut, Access, Try and Done are written into `../board-ledger.json`, set equal to the six approved source boards, with source id and source hash, 800 by 560 viewport, render path and render hash, code SHA and side-by-side decision. Proof: done-check leg 9.
