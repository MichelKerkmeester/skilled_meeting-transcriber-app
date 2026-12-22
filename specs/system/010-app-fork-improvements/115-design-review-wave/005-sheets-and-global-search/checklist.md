---
title: "Checklist: sheets and global search"
description: "The working checklist for the sheets and global search child: what must be true before it is called done, and how each line is proven."
trigger_phrases:
  - "sheets and global search checklist"
  - "global search panel checklist"
importance_tier: "important"
contextType: "general"
---

# Checklist: sheets and global search

One line per thing that had to be true. A line is ticked only when the command or check beside it ran and its output was read. The code, docs and renders land locally on the design lane with the packet `Spec:` trailer, never pushed and never installed. The manual and VoiceOver checks in the installed app are deferred to the operator. Every build line stays open in this planned packet until its build lane runs and reads its own evidence.

## Planning

- [x] CHK-001 Packet docs authored: `spec.md`, `plan.md`, `tasks.md`, `acceptance-criteria.md`, `checklist.md`, `description.json`, `graph-metadata.json` and `scripts/done-check.sh`. Met: files in this packet.
- [x] CHK-002 Parent phase map registers `005-sheets-and-global-search` as phase 5 of 11, and this child does not edit the parent map or another child folder. Met: `../spec.md` phase documentation map row and write-authority check.
- [x] CHK-003 Strict partial validation prints `RESULT: PASSED` for this packet. Met: validator output recorded by the planning lane.

## Source coverage

- [x] CHK-004 All 6 approved boards (`Import.png`, `Actions.png`, `Speaker.png`, `Results.png`, `Review.png`, `Templates.png`) are requirements REQ-001 to REQ-006 and each has a re-rendered match result. Met: `implementation-summary.md` side-by-side table, renders `44`, `46c`, `43`, `46d`, `47`, `40`.
- [x] CHK-005 All 3 High findings (`S1`, `G1`, `Q3`) are met requirements REQ-007 to REQ-009 with named tests and renders. Met: `acceptance-criteria.md` rows AC-007 to AC-009.
- [x] CHK-006 All 12 Medium findings (`T1`, `T2`, `P1`, `C1`, `S2`, `G2`, `I1`, `Q2`, `Q4`, `Q5`, `B1`, `B2`) are met requirements. Met: `spec.md` section 4.1 and `acceptance-criteria.md`.
- [x] CHK-007 All 7 Low findings (`P2`, `P3`, `C2`, `I2`, `Q1`, `Q6`, `Q7`) are met requirements. Met: `spec.md` section 4.1 and `acceptance-criteria.md`.

## Shared search highlight and global search

- [x] CHK-008 The 011 shared search highlight component and theme token are used in global search title and excerpt text and in legacy search result rows, and the private `SearchExcerptHighlight` enum and `snippetText` helper are deleted. Met: source scan and `GlobalSearchLayoutTests` and `TranscriberSearchBarTests` in both gates.
- [x] CHK-009 Global search match counts use the one `TranscriberMatchCount` style, distinguish occurrences from records and keep the fixed trailing column, with the FTS5 marker boundary and title counting rule preserved. Met: `GlobalSearchMatchTextTests`, `GlobalSearchTests`, `GlobalSearchWorkerTests`.
- [x] CHK-010 Global search trigger shows `All kinds · By date` and `All kinds · By matches`, kinds and sort are grouped in `TranscriberActionPanel`, and selection follows record ID on reorder. Met: `GlobalSearchScopeTests`, `GlobalSearchPresentationTests`, renders `46d`, `46e`.
- [x] CHK-011 Global search excerpt windows centre on the first hit, trim the beginning first, keep the hit visible, keep one line and the 36 point row height and preserve singular and plural counts and the total for records. Met: `GlobalSearchMatchTextTests`, `GlobalSearchRowTests`, render `46d`.
- [x] CHK-012 Global search actions stay bounded between query and footer at the short 283 point height, scroll the command list, keep the highlighted action in view and back out one level per Escape, with the filter child page holding Search in, Date range and Filter by app. Met: `GlobalSearchActionTests`, render `46c-panel-global-search-actions`.
- [x] CHK-013 Global search before typing reads `All history` until the first search completes, teaches People browsing, focuses the query, suggests a shorter term or offers Clear filters on no matches and keeps the partial unavailable-source notice and Retry. Met: `GlobalSearchRowTests`, `GlobalSearchPresentationTests`, renders `46`, `46f`.
- [x] CHK-014 The global search overlay keeps its scrim, panel, corners and footer and proves foreground-only Command-K, arrow selection without stealing typing focus and restored responder and meeting selection. Met: `GlobalSearchPresentationTests` overlay cases, render `46g-panel-global-search-overlay`.

## Sheets

- [x] CHK-015 Granola import shows the approved 620 by 360 board with three numbered scalable-text steps naming Granola, Settings → Profile, Export historical data, Generate CSV, workspaces, the second Generate CSV confirmation and waiting, with the bitmap composite removed. Met: `GranolaImportTests`, render `44-sheet-granola-import`.
- [x] CHK-016 Granola import groups Cancel secondary and Choose ZIP or CSV primary in the footer beside the local-storage assurance, states that choosing files opens a preview, returns files on Return, cancels the topmost dialog on Escape and keeps the existing file picker and preview. Met: `GranolaImportTests`, render `44-sheet-granola-import`.
- [x] CHK-017 Meeting templates shows the approved 760 by 520 board with Meeting templates heading, separate Done, centered unbordered `TranscriberEmptyState`, approved copy and Import… and New template actions, Export deferred until a custom template exists, Tab reaching creation first and Escape dismissing. Met: `MeetingTemplatesPageTests`, render `40-sheet-meeting-templates`.
- [x] CHK-018 Speaker assignment shows the approved 300 by 300 board with the header, focused Search or add a name field, 44 point rows with initials avatar and meeting cue, explicit checkmark, Choose a person hint and fixed Cancel and Assign footer, and deletes the private picker field. Met: `SpeakerPickerKeyboardTests`, render `43-sheet-speaker-assignment`.
- [x] CHK-019 Speaker assignment namesakes carry a meeting cue, expose fuller context on focus and VoiceOver, separate highlight from confirmed selection and require an explicit selection before Return or Assign commits an ambiguous display name, with marked text preserved and the Add row kept. Met: `SpeakerPickerKeyboardTests`, `SpeakerPickerAddPersonTests`, operator input method row.
- [x] CHK-020 Older meeting review shows the approved 748 by 156 board, names each eligible recording by title, date and duration before processing, uses plain language and removes the host duplicate Done in the idle state while keeping running cancellation distinct. Met: `SpeakerBackfillReviewStartTests`, `SpeakerBackfillReviewBusyTests`, render `47-sheet-speaker-backfill`.
- [x] CHK-021 Cleanup presets keep Active with Use only on inactive presets, Duplicate first enabled on the built-in row, wrap long prompts at the 720 point reading limit with a growing card, use plain guidance in the empty custom section, sentence-case copy and New preset as the sole primary button. Met: cleanup preset tests, render `41-sheet-cleanup-prompts`.
- [x] CHK-022 The new contact sheet uses `New contact` and `Save contact`, shows `Enter a first or last name`, labels email optional and keeps the aligned labels, focus ring, Contacts alert, Cancel, disabled Save and top-to-bottom Tab order. Met: `MeetingContactIdentityTests`, new copy tests, render `42-sheet-new-contact`.
- [x] CHK-023 Device pairing names the iPhone or iPad camera, explains where to open the copied setup link, shows waiting-area Copied feedback, adds the timed waiting status with retry, keeps the close button labelled and reachable by Escape and keeps the QR contrast, same-account prerequisite, text versus audio explanation and automatic close promise. Met: `TranscriberBridgeDeviceIdentityTests`, timed status tests, render `45-sheet-iphone-pairing`.

## Design system and docs

- [x] CHK-024 Action panel and Search field entries, component pages, five-heading README entries, HTML specimens and `DESIGN.md` sections are updated, and any new token is exported to `tokens.json`. Met: `DesignSystemManifestTests`, `DesignTokenExportTests`, done-check design-system leg.
- [x] CHK-025 `DesignSystemManifestTests` runs enforced with zero parity and unlisted findings, `DesignSystemConventionTests` reports `violations=0` and the ratchet baseline has no increased count. Met: both gate logs, done-check leg 5.
- [x] CHK-026 Feature catalog, manual testing playbook, changelog, ARCHITECTURE and touched READMEs are aligned and the catalog anchor, playbook scenario, convention and README image checkers keep their recorded baselines. Met: four checker outputs, done-check docs leg.
- [x] CHK-027 No real name, email address, private meeting content or third-party image is tracked in the packet, no new native menu is added, no new raw value is added, comments keep the durable why and name no id, and no em dash or semicolon appears in prose, docs, notes or copy. Met: done-check legs 5 and 7 and prose scan.

## Renders, build, gates and records

- [x] CHK-028 The 14 changed captures are re-rendered at the approved sizes with invented fixtures, the indexes and contact sheet are updated and `check_set.py` passes with plain `python3`. Met: render log, `scratch/check-set.log`, done-check render leg.
- [x] CHK-029 A side-by-side result against all six approved boards is recorded with render paths. Met: `implementation-summary.md` side-by-side table.
- [x] CHK-030 The fork build prints its `ok` line and `build exit=0` at a bound head. Met: `scratch/build.log`, done-check leg 2.
- [x] CHK-031 Two full gate runs pass with zero failures and equal counts at or above 3234 tests. Met: `scratch/gate1.log`, `scratch/gate2.log`, done-check leg 3.
- [x] CHK-032 Strict validation prints `RESULT: PASSED` and `scripts/done-check.sh` has only Manual or VoiceOver FAILs. Met: validator output, `scratch/done-check.log`.
- [x] CHK-033 The Mistral review of the component architecture is recorded and every P0 or P1 finding is fixed or cited. Met: `scratch/review-architecture.md`, `implementation-summary.md`.
- [x] CHK-034 The Mistral review of the code style is recorded and every P0 or P1 finding is fixed or cited. Met: `scratch/review-style.md`, `implementation-summary.md`.
- [x] CHK-035 The Mistral review of the comments is recorded and every P0 or P1 finding is fixed or cited. Met: `scratch/review-comments.md`, `implementation-summary.md`.
- [ ] CHK-036 Manual and VoiceOver rows in `scratch/manual.md`. Open: the operator's, after an install when nothing is recording.
- [x] CHK-037 Common actions stay always visible and clickable in every surface this child changes, Command-K stays the power path, no common action is reachable only through a shortcut menu and Return stays reserved for typing. Met: done-check leg 11 and the changed renders.
- [x] CHK-038 The six board rows for Import, Actions, Speaker, Results, Review and Templates and the 22 finding rows are complete in `../board-ledger.json`, set equal to the approved source set, with source and render hashes, viewports, code SHA and Pass side-by-side decisions. Met: done-check leg 9.
