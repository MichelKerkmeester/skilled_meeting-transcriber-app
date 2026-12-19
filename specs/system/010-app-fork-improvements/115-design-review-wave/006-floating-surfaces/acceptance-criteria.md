---
title: "Acceptance Criteria: Floating surfaces"
description: "The criteria this packet must satisfy before it may be closed, each one met, deferred to the operator with a reason, or waived."
trigger_phrases:
  - "floating surfaces acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Floating surfaces

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when every row below is `Met`, `Deferred to the operator`, `Waived` or `Superseded`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Packet** | `system/010-app-fork-improvements/115-design-review-wave/006-floating-surfaces` |
| **Scope** | Six approved boards, 30 findings, seven shared design-system components, docs, renders, build, gates, Mistral review and done-check |
| **Evidence** | `scripts/done-check.sh`, `scratch/` logs, the tests named in `tasks.md` and `scratch/board-comparison.md` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | R1, R2, R3, R4, R5, R6, R7 | Given the countdown, post-stop Undo and signal-lost notices, When each draws, Then the approved Signal board anatomy and copy hold, only the countdown carries a timed strip and close is advisory only, the action reads Stop recording and wraps before truncation, and Undo shows its remaining time and returns focus | `FloatingSurfacesTests`, `MeetingNotificationControllerTests`, `T005` to `T008`, renders `58`, `58b`, `58c`, `58d` | Unmet | - |
| AC-002 | R8, R9, R10, R12, R14, R15, R16 | Given the Meeting now overlay before start, started and narrow, When it draws, Then the 472 point board card shows one stable status line, the named Live meeting and In person modes with their source explanation above the actions, the approved action group wraps by measured width, action positions stay stable across the start boundary, announcements do not repeat every tick, and Escape closes an open panel first | `FloatingSurfacesTests`, `MeetingNowOverlayLogicTests`, `MeetingNowOverlayLifecycleTests`, `MeetingNowOverlayTimerTests`, `MeetingCaptureModeControlTests`, `T009` to `T014`, renders `56`, `56b`, `56d` | Unmet | - |
| AC-003 | R11, R13 | Given an event without a link, When the overlay draws, Then it says No meeting link, shows In person and Microphone only. explicitly, keeps Transcribe only as the sole action and omits the platform row and chevron menu | `FloatingSurfacesTests.meetingNowNoLinkVariant`, `T011`, render `56c` | Unmet | - |
| AC-004 | R17, R18, R19 | Given the live instruction review state, When it draws and transitions from Working, Then it matches the Review board at 420x184 with the 388x152 panel, leads with Review needed, gives Review in app the sole primary treatment, groups Dismiss and Review in app on one baseline and a held Space cannot dismiss the result | `FloatingSurfacesTests.reviewStateLeadsWithReviewNeeded`, `reviewStateGroupsActionsAndGuardsFocus`, `NotchIndicatorTests`, `T015`, `T016`, render `50` | Unmet | - |
| AC-005 | R20, R21, R22, R23 | Given the Working state and the notch preview, When they draw, Then the spinner is textSecondary with the latest safe operation summary, Cancel stays pinned, the trigger reads Preview state in `MuesliActionPanel`, the sample caption stays visible, the quiet collapse keeps the instruction, focus returns to its trigger and the preview stage shrinks before losing the caption or Done | `FloatingSurfacesTests`, `NotchIndicatorTests`, `fork-branding-tests.swift`, `T015` to `T018`, renders `48`, `49` | Unmet | - |
| AC-006 | R24, R25, R26 | Given the recording indicator style picker, When it draws and is used by keyboard or pointer, Then it matches the Indicator board at 560x638 with shared Style, At rest and Recording headers, three aligned selectable rows, dark preview fields, crisp controls, a focus ring distinct from the selected border and both previews kept where Classic and Minimal match | `FloatingSurfacesTests.recordingIndicatorRows`, `RecordingIndicatorStyleTests`, `T019`, `T020`, render `51` | Unmet | - |
| AC-007 | R27, R28, R29 | Given the Quill answer panel, When a short or long answer draws, Then it matches the Answer board at 460x242, shows the visible New conversation label grouped apart from Follow up, keeps the 16 inset, 10 question gap, 12 footer gap and 96 to 420 content bounds, scrolls long answers with the footer reachable and fits a two-line answer without empty height | `FloatingSurfacesTests.quillAnswerFooterAndSizing`, `QuillAssistantTests`, `T021`, `T022`, render `52` | Unmet | - |
| AC-008 | R30, R31, R32, R35 | Given the Vidshot failure pill, When media is retained or lost and the microphone is quiet or dead, Then the approved Vidshot board capsule shows what survived and names Open Vidshot only for retained media, keeps a short stage reason and reports loss without recovery when media was lost, and a confirmed dead microphone shows its text cue | `FloatingSurfacesTests.vidshotFailureCopyAndActions`, `vidshotMicDeadCue`, `FeedbackCapturePillTests`, `T023`, `T024`, `T026`, renders `53`, `55` | Unmet | - |
| AC-009 | R33, R34, R36 | Given the recording and ready pill states, When discard, dismiss, copy and focus are exercised, Then the discard control carries its explicit label, hiding the transient panel preserves media, enabled Copy is the main action with Open next, status and actions are spaced apart and focus draws the shared ring with inline Copied kept | `FloatingSurfacesTests.vidshotDiscardLabelAndPreserveMedia`, `vidshotReadyCopyEnabled`, `FeedbackCapturePillTests.readyCopyCallback`, `T025`, `T026`, render `54` | Unmet | - |
| AC-010 | CC-1, CC-5, CC-6, CC-7, CC-8, CC-9, CC-10, CC-11, CC-13, CC-14 | Given the completed change, When it is reviewed, Then floating sources hold no private search highlight, every menu uses `MuesliActionPanel`, no raw value or native dropdown is added, docs use no em dash or semicolon, comments name the durable why only, two gates pass and the four checkers keep their baselines | `FloatingSurfacesTests.noSearchHighlightInFloatingSources`, `DesignSystemConventionTests`, `DesignSystemManifestTests`, `NativeDropdownGuardTests`, done-check legs 5, 6 and 7 | Unmet | - |
| AC-011 | CC-12, CC-13, CC-16 | Given the final tree, When the design system, docs and renders are checked, Then the seven component pages, README entries, HTML anchors, `DESIGN.md` sections, catalog, playbook, changelog and architecture are aligned, the 16 renders are re-taken, `check_set.py` passes and the six-board side-by-side comparison is recorded | `DesignSystemManifestTests`, `DesignSystemCatalogTests`, `DesignTokenExportTests`, done-check legs 6, 7 and 8, `T027` to `T033` | Unmet | - |
| AC-012 | R1 to R36, CC-15, CC-16 | Given the built child, When the build, two gates, strict validator, done-check and Mistral review run, Then the build prints ok, both gates pass with zero failures and equal counts at or above baseline, the validator prints `RESULT: PASSED`, done-check automated legs are OK and the three Mistral review axes are resolved | `scratch/build.log`, `scratch/gate1.log`, `scratch/gate2.log`, `scratch/review.md`, `scripts/done-check.sh`, `T034` to `T039` | Unmet | - |
| AC-013 | CC-11 | Given the installed app when nothing is recording, When the operator runs the Manual and VoiceOver rows, Then review focus handoff, overlay Escape and action order, undo focus return, discard and copy states, picker focus ring, preview panel and VoiceOver labels behave as specified | `scratch/manual.md` rows | Deferred to the operator | Needs the installed app when nothing is recording |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

Planned packet. AC-001 to AC-012 are open for the build lane. AC-013 is the operator's after an install, when nothing is recording.
<!-- /ANCHOR:closure -->
