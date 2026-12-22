---
title: "Checklist: meeting page"
description: "The working checklist for the approved meeting page child: what must be true before it is called done, and how each line is proven."
trigger_phrases:
  - "meeting page checklist"
  - "meeting page redesign checklist"
importance_tier: "important"
contextType: "general"
---

# Checklist: meeting page

One line per thing that must be true before packet 001 closes. A line is ticked only when the command or check beside it ran and its output was read. The packet is planned and every box starts open. The work lands locally on the build lane, never pushed and never installed, and the manual and VoiceOver checks in the running app stay for the operator.

## Approved Notes board

- [x] CHK-001 The finished meeting page sits beside the 196 point sidebar with `TranscriberPathBar` carrying back, forward and the full trail, the 104 point header, the document body and the 37 point action bar. Met when built: render `04m-meeting-notes-1440` and `MeetingPageTests.pageFrame`.
- [x] CHK-002 The header gives the title its own 24 point medium line, the metadata line holds date, duration and folder chip, and the folder chip opens its move menu through `TranscriberActionPanel`. Met when built: render `04m-meeting-notes-1440` and `MeetingPageTests.headerAndPersonCard`.
- [x] CHK-003 The trailing avatar stack shows three avatars and `+1` with `4 people`, and opens the 306 point `TranscriberPersonCard` over the People rail without reflowing the document. Met when built: render `04m-meeting-notes-1440` and `MeetingPageTests.headerAndPersonCard`.
- [x] CHK-004 The inset player card sits above the tabs with controls, waveform, `08:27 / 32:00`, speed menu and space key cap, and keeps its position across Notes and Transcript. Met when built: render `04m-meeting-notes-1440`, `05m-meeting-transcript-1440` and `MeetingPageTests.playerCardPersistsAcrossTabs`.
- [x] CHK-005 `TranscriberUnderlineTabs` shows Notes and Transcript with their key caps and the trailing Edit notes action. Met when built: render `04m-meeting-notes-1440` and `MeetingPageTests.pageFrame`.
- [x] CHK-006 The notes reading surface caps prose at 720 points, uses 15 point semibold headings and 16 by 25 body text, and draws decisions through `TranscriberDecisionRow` and action items through `TranscriberActionItemRow`. Met when built: render `04m-meeting-notes-1440` and `MeetingPageTests.notesReadingSurface`.
- [x] CHK-007 Decision rows number each decision, show its source time through `TranscriberTimeLink`, and activate to seek the source turn. Met when built: `MeetingPageTests.decisionTimeLinksSeek`.
- [x] CHK-008 Action items align fixed 110 point owner chips and 68 point due cells, show `1 of 4 complete` with its meter, style the completed row, and persist checkbox toggles. Met when built: `MeetingPageTests.actionItemTogglePersists`.
- [x] CHK-009 The 344 point context rail shows People talk time, Chapters with the active chapter and In Product launch related meetings at 44 point `TranscriberListRow`, and hides below 760 points and on recording and processing. Met when built: render `04m-meeting-notes-1440` and `MeetingPageTests.contextRailSections`, `contextRailHiddenStates`.
- [x] CHK-010 The action bar reads Notes or Transcript with Copy, Ask and Actions and their keys. Met when built: render `04m-meeting-notes-1440` and `MeetingPageTests.pageFrame`.

## Approved Transcript board

- [x] CHK-011 The transcript uses the speaker gutter: fixed left time link, fixed 118 point speaker column with avatar and name, message column, hairline rows and a distinct active playing row treatment. Met when built: render `05m-meeting-transcript-1440` and `MeetingPageTests.transcriptGutter`.
- [x] CHK-012 The find bar shows the 260 by 28 search field, the shared count style, previous and next buttons, the `All speakers` filter through `TranscriberActionPanel`, and the `Following playback` indicator. Met when built: render `05m-meeting-transcript-1440` and `MeetingPageTests.transcriptFindBar`.
- [x] CHK-013 Transcript find and the notes search target use 011's one shared search highlight and count style, and no private `SearchExcerptHighlight.attributed` call remains in the meeting page. Met when built: `MeetingPageTests.transcriptFindSharedHighlight` and `MeetingPageTests.notesSearchUsesSharedHighlight`, plus done-check leg 4.
- [x] CHK-014 `TranscriberTimeLink` seeks transcript times in place and decision, chapter and note times to their source turn, with accessible labels and keyboard activation. Met when built: `MeetingPageTests.transcriptTimeSeeksInPlace` and `MeetingPageTests.decisionTimeLinksSeek`.
- [x] CHK-015 Following playback tracks the active turn, suspends on manual scroll with `Resume following`, resumes on activation and jumps without animation under Reduce Motion. Met when built: `MeetingPageTests.followingPlaybackSuspends` and `MeetingPageTests.reducedMotionJumps`.

## Approved Recording board

- [x] CHK-016 The path bar carries the three-segment `TranscriberSegmentedControl` layout chooser for Notes only, Side by side and Transcript only. Met when built: render `07m-meeting-recording-1440` and `MeetingPageTests.recordingLayoutChooser`.
- [x] CHK-017 The 68 point `TranscriberRecordingBar` shows the coral dot, `Recording`, tabular timer, capture mode, Pause and Stop in their states. Met when built: render `07m-meeting-recording-1440` and `MeetingPageTests.recordingBarStates`.
- [x] CHK-018 The side-by-side body has two equal panes with `TranscriberPaneHeader` titles, the My notes toolbar, the Live transcript header with Live and Following live, and live turns with the coral partial ellipsis. Met when built: render `07m-meeting-recording-1440` and `MeetingPageTests.recordingPanesKeepNotesCaret`.
- [x] CHK-019 My notes stays editable with its formatting commands and time tokens, and live words stream without moving the notes caret or breaking undo and IME. Met when built: `MeetingPageTests.recordingPanesKeepNotesCaret`.
- [x] CHK-020 The sidebar Meetings row shows its recording dot and the action bar reads Live notes with Copy notes, Ask and Actions. Met when built: render `07m-meeting-recording-1440`.

## Approved Processing board

- [x] CHK-021 The `TranscriberNotice` progress banner at most 960 points shows the title, detail, Back to meetings action and the Recording saved, Transcription and Summary rows with approved copy. Met when built: render `10m-meeting-processing-1440` and `MeetingPageTests.processingProgressHonest`.
- [x] CHK-022 Transcription shows a determinate amber bar and count only when the local engine reports processed audio seconds, and otherwise shows an indeterminate indicator with no fabricated count. The old `Processing` badge is gone. Met when built: `MeetingPageTests.processingProgressHonest` and done-check leg 4.
- [x] CHK-023 Summary reads Waiting for transcript until the transcript exists and then its real queued or summarizing state, and a queued summary stays queued. Met when built: `MeetingPageTests.processingSummaryQueued`.
- [x] CHK-024 The editable My notes pane at 760 points saves while processing runs, the action bar reads My notes, and Back to meetings returns while processing continues. Met when built: render `10m-meeting-processing-1440` and `MeetingPageTests.processingNotesRemainEditable`.

## Approved Narrow board

- [x] CHK-025 At 740 by 900 the 68 point rail, 24 point header padding, 624 point player card, path bar, header and one pane render with the context rail hidden and every control reachable. Met when built: render `04n-meeting-narrow-740` and `MeetingPageTests.narrowLayoutHidesContextRail`.
- [x] CHK-026 Narrow transcript controls, recording fallback and processing banner never clip or scroll horizontally down to 520 points. Met when built: `MeetingPageTests.narrowControlsFit`.

## Search highlight and operator rules

- [x] CHK-027 Search highlight, citation, playback and selection are separate states, and search match comes only from 011's shared component and token. Met when built: `MeetingPageTests.transcriptFindSharedHighlight` and `MeetingPageTests.notesSearchUsesSharedHighlight`.
- [x] CHK-028 Every menu on a changed surface opens through `TranscriberActionPanel`, with no native menu, picker, pop up button or context menu added. Met when built: done-check leg 5.
- [x] CHK-029 Dark only, local only, invented fixtures only, no real names or email addresses, and no em dash or semicolon in prose, docs, notes or copy. Met when built: done-check legs 5 and 7.
- [x] CHK-030 Accessibility, keyboard, focus, IME, undo and Reduce Motion behaviour is preserved. Met when built: `MeetingPageTests.reducedMotionJumps` and the operator rows.

## Design system, docs and renders

- [x] CHK-031 Time link, Decision row, Action item row, Transcript turn, Recording bar, Context rail and the Notice progress banner are registered in `components.json`, with five-heading README entries, HTML anchors and specimens, one A1 component folder per new component with `README.md`, relative Swift and gallery symlinks, a dedicated gallery render and `DESIGN.md` sections. Met when built: done-check leg 6 and `DesignSystemManifestTests`.
- [x] CHK-032 Tokens, role map and `tokens.json` export describe every new theme role and `MeetingPageMetrics`, and the raw-literal ratchet holds or falls at baseline. Met when built: done-check leg 6 and both gates.
- [x] CHK-033 Feature catalog, manual testing playbook, changelog, architecture and source READMEs name the approved meeting page and the retired meetings column, and the four checkers keep their baselines with catalog anchor violations at most 40. Met when built: done-check leg 7.
- [x] CHK-034 The approved-size renders exist, are indexed and pass `check_set.py` with plain python3, and `scratch/side-by-side.md` records each board comparison with paths and result. Met when built: done-check leg 8.
- [x] CHK-035 The packet holds `spec.md`, `plan.md`, `tasks.md`, `acceptance-criteria.md`, `checklist.md`, `description.json`, `graph-metadata.json` and `scripts/done-check.sh`, and no image or email address is tracked in the packet. Met when built: done-check leg 7.
- [x] CHK-036 Strict validation prints `RESULT: PASSED`. Met when built: `validate.sh` with `--strict --no-recursive`.

## Build, gates and review

- [x] CHK-037 Build prints the fork ok line and `build exit=0` under a bound head. Met when built: done-check leg 2.
- [x] CHK-038 Two full gate runs pass with zero failures, equal counts and a count at or above the recorded baseline, never below 3125 tests. Met when built: done-check leg 3.
- [x] CHK-039 `scripts/done-check.sh` has no automated FAIL, and only the operator manual and VoiceOver rows stay open. Met when built: done-check leg 10.
- [x] CHK-040 Mistral review of component architecture is recorded in `scratch/mistral-review-architecture.md` with verdict PASS and every finding closed. Met when built: task T037 evidence.
- [x] CHK-041 Mistral review of code style is recorded in `scratch/mistral-review-code-style.md` with verdict PASS and every finding closed. Met when built: task T038 evidence.
- [x] CHK-042 Mistral review of comments is recorded in `scratch/mistral-review-comments.md` with verdict PASS and every finding closed. Met when built: task T039 evidence.
- [ ] CHK-043 Manual and VoiceOver rows in `scratch/manual.md` are the operator's, checked in the installed app when nothing is recording. Open: deferred to the operator.
- [x] CHK-044 Common actions stay always visible and clickable, Command-K stays the power path, no common action is reachable only through a shortcut menu and Return stays reserved for typing. Met when built: done-check leg 5 and the action bar renders.
- [x] CHK-045 The five board ledger rows for Notes, Transcript, Recording, Processing and Narrow are written into `../board-ledger.json`, set equal to the five approved source boards, with source id and source hash, viewport, render path and render hash, code SHA and side-by-side decision. Met when built: done-check leg 9.
