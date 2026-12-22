---
title: "Checklist: floating surfaces"
description: "The working checklist for the floating surfaces child: what must be true before it is called done, and how each line is proven."
trigger_phrases:
  - "floating surfaces checklist"
  - "call notice checklist"
  - "vidshot pill checklist"
importance_tier: "normal"
contextType: "general"
---

# Checklist: floating surfaces

One line per thing that must be true. A line is ticked only when the command or check beside it ran and its output was read. Planned packet: every line is open until the build lane records its evidence. The code and screenshots land locally on branch `design-006` with the Spec trailer, never pushed and never installed.

## Call notices

- [x] CHK-001 The countdown, post-stop Undo and signal-lost notices draw through shared `TranscriberCallNotice` with the approved Signal board anatomy, copy and role colours. Open: `T005` to `T007`, renders `58`, `58b`, `58c`, `58d`.
- [x] CHK-002 Only the countdown notice carries the timed strip and says recording stops at expiry. The signal-lost advisory states recording continues if dismissed, moves "Stop recording" off the message line and allows wrapping before truncation. Open: `R2`, `R3`, `FloatingSurfacesTests`, `T006`.
- [x] CHK-003 The final second reads "1 second" singular when it fits, the final title and strip take warning amber, and the Undo notice shows its remaining time and returns focus predictably. Open: `R4`, `R6`, `FloatingSurfacesTests`, `T006`.
- [x] CHK-004 The Undo notice keeps its source glyph and hit space outside the card when clamped to a screen edge. Open: `R7`, `T007`.

## Meeting now overlay

- [x] CHK-005 The overlay matches the approved Meeting board at 472 points with 28 point inset, 24 point clearance, one stable status line, platform row, avatar stack with names and the named Capture block with source explanation above the actions. Open: `T010`, render `56`.
- [x] CHK-006 Live meeting and In person are named with explicit source copy, no icon-only wave selector appears, and the source explanation and join target stay in place across the start boundary. Open: `R9`, `R10`, `FloatingSurfacesTests`, render `56b`.
- [x] CHK-007 The no-link variant says No meeting link, shows In person and Microphone only. explicitly, keeps Transcribe only as the sole action and omits the platform row and chevron menu. Open: `R11`, `R13`, render `56c`.
- [x] CHK-008 The narrow layout puts named modes and their consequence before the join decision, actions wrap by measured width, Escape closes an open panel first and the 520 point minimum keeps the full title and attendee names. Open: `R12`, `R14`, `FloatingSurfacesTests`, render `56d`.
- [x] CHK-009 The started state keeps the elapsed value without a second heading and suppresses repeated accessibility announcements every tick. Open: `R16`, `T013`, `T014`.

## Notch instruction and preview

- [x] CHK-010 The review state matches the approved Review board at 420x184 with the 388x152 panel, leads with Review needed, gives Review in app the sole primary action and groups Dismiss and Review in app on one baseline. Open: `R17`, `R18`, `T015`, render `50`.
- [x] CHK-011 A pending Space press at the former Cancel position cannot dismiss the result and focus moves to Review in app. Open: `R19`, `T016`.
- [x] CHK-012 The Working spinner uses textSecondary, the latest safe operation summary shows when available and Cancel stays pinned through updates. Open: `R20`, `T015`, render `49`.
- [x] CHK-013 The preview trigger reads Preview state and opens its choices in `TranscriberActionPanel` with the sample-only caption visible, the stage keeps its top anchor and Selected text room and shrinks before losing the caption or Done. Open: `R21`, `R23`, `T017`, render `48`.
- [x] CHK-014 The collapse button is quiet with a visible focus ring, collapse keeps the instruction and focus returns to its trigger. Open: `R22`, `T016`.

## Recording indicator style picker

- [x] CHK-015 The picker matches the approved Indicator board at 560x638 with shared Style, At rest and Recording headers, three aligned selectable rows and both previews kept where Classic and Minimal match. Open: `R24`, `R26`, `T019`, render `51`.
- [x] CHK-016 Preview fields use dark token roles with crisp white and recording controls and the state labels appear once in the header row. Open: `R25`, `T019`.
- [x] CHK-017 Keyboard focus draws a ring distinct from the selected border and the previews are inert. Open: `R26`, `RecordingIndicatorStyleTests`.

## Quill answer panel

- [x] CHK-018 The panel matches the approved Answer board at 460x242 with Copy left and inline Copied feedback, a visible New conversation label with pencil glyph grouped apart from Follow up, and the 16 point inset, 10 point question gap and 12 point footer gap. Open: `R27`, `R28`, `T021`, render `52`.
- [x] CHK-019 Content sizing stays within 96 to 420 points, a two-line answer fits its content, long answers scroll and the footer stays reachable. Open: `R29`, `T021`, `T022`.

## Vidshot pill

- [x] CHK-020 The failure pill matches the approved Vidshot board at 420x67 with the 26 point capsule, amber glyph, approved title and detail copy and the trailing Open Vidshot pill. Open: `R30`, `T024`, render `55`.
- [x] CHK-021 Failure states say what survived and open the retained Vidshot only when media was retained, keep a short stage reason and report loss without a recovery promise. Open: `R31`, `R32`, `T023`, `T024`.
- [x] CHK-022 The discard control carries its explicit label and help, hiding the transient panel preserves media and only Discard marks it for discard. Open: `R33`, `T025`.
- [x] CHK-023 Enabled Copy is the main ready action with Open next, Copy is dim only without a callback, status and actions are spaced apart, the focus ring shows and inline Copied stays. Open: `R34`, `R35`, `R36`, `T024` to `T026`, renders `53`, `54`.

## Design system, code and docs

- [x] CHK-024 The seven components are registered in `components.json` with A1 component folders holding five-heading README pages, relative symlinks with Git mode 120000 to their implementing Swift files and dedicated gallery PNGs, dedicated gallery renders, README entries, HTML anchors and references, and `DESIGN.md` carries the floating surface sections and six-board role map. Open: `T027` to `T030`, `DesignSystemManifestTests`, `DesignSystemCatalogTests`, `DesignTokenExportTests`.
- [x] CHK-025 No raw colour, radius, spacing, type or motion literal is added, the convention ratchet stays at or below baseline and every menu goes through `TranscriberActionPanel`. Open: `T031`, `DesignSystemConventionTests`, `NativeDropdownGuardTests`.
- [x] CHK-026 Floating sources hold no private search highlight implementation and the parent ledger assigns no call site to 006. Open: `FloatingSurfacesTests.noSearchHighlightInFloatingSources`.
- [x] CHK-027 Catalog, playbook, changelog and ARCHITECTURE are aligned and the four checkers keep their baselines. Open: `T032`.
- [x] CHK-028 No colleague name, private meeting title, email address or board PNG is tracked in the packet, and everything remains local and Dark only. Open: done-check leg 7.

## Mistral review

- [x] CHK-029 Mistral review of component architecture recorded with every finding resolved. Open: `T035`, `scratch/review.md`.
- [x] CHK-030 Mistral review of code style recorded with every finding resolved. Open: `T035`, `scratch/review.md`.
- [x] CHK-031 Mistral review of inline comments recorded with every finding resolved. Open: `T035`, `scratch/review.md`.

## Verification

- [x] CHK-032 The 16 affected renders and the seven dedicated component gallery renders are re-taken, `check_set.py` passes with plain `python3` and the six-board side-by-side comparison is recorded. Open: `T029`, `T033`, `T034`, `scratch/board-comparison.md`.
- [x] CHK-033 Build prints its `ok` line, two gates pass at or above the recorded baseline with zero failures and equal counts. Open: `T036`, `T037`, done-check legs 2 and 3.
- [x] CHK-034 The spec validator prints `RESULT: PASSED` and `scripts/done-check.sh` fails only on Manual and VoiceOver rows. Open: `T038`, `T039`.
- [x] CHK-035 `implementation-summary.md` names the changed files and verification evidence and completion metadata is reconciled. Open: `T040`.
- [ ] CHK-036 Manual and VoiceOver rows in `scratch/manual.md`. Open: the operator's, after an install when nothing is recording.
- [x] CHK-037 Common actions stay always visible and clickable on every floating surface, Command-K stays the power path, no common action is reachable only through a shortcut menu and Return stays reserved for typing. Open: `R37`, `T042`, done-check leg 11.
- [x] CHK-038 The six board rows Signal, Meeting, Review, Vidshot, Answer and Indicator are complete in `../board-ledger.json`, set equal to the approved boards, with source and render hashes, exact viewports, bound code SHA, Pass side-by-side decisions and fixes covering R1 to R36. Open: `R38`, `T043`, done-check leg 10.
