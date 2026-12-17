---
title: "Feature Specification: Phase 2: people-page-and-assignment"
description: "Stored prints mean nothing until names show and the operator can name a speaker, accept or reject a suggestion and manage voices. This phase adds a read-time name layer for the meeting view, exports, the CLI and summary input, who-is-this on a speaker label, suggestion chips, a People page with samples, playback and the three switches, a backfill review pass with undo, and a calibration readout."
trigger_phrases:
  - "people page and assignment"
  - "phase 2 people page and assignment"
  - "speaker who is this"
importance_tier: "normal"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/016-speaker-identification/002-people-page-and-assignment"
    last_updated_at: "2026-12-08T16:00:00Z"
    last_updated_by: "round-4-docs"
    recent_action: "Round 7 built in the worktree, whole gate and fork build pass, nothing committed"
    next_safe_action: "The operator decides on the commits and the remaining open questions"
    blockers: []
    key_files:
      - "scratch/evidence.md"
      - "implementation-summary.md"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "scaffold-002-people-page-and-assignment"
      parent_session_id: null
    completion_pct: 90
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core + level2-verify + level3-arch | v2.4 -->
# Feature Specification: Phase 2: people-page-and-assignment

<!-- SPECKIT_LEVEL: 3 -->


---

## EXECUTIVE SUMMARY

After phase 1 the app stores prints and assignments but shows none of them. This phase resolves applied names at read time wherever the transcript is read: the meeting view, Markdown and PDF export, `muesli-cli` output and the transcript sent to the summary step when a saved meeting's summary is regenerated. It lets the operator name a speaker once, accept or reject suggestions, review older meetings in one undoable batch, and manage people, voice samples and the three speaker switches on a People page in the sidebar. Unit suites prove the layer, each surface, locks, rejections, sample delete, backfill undo and the sidebar order. A cross-surface suite proves a rename and an undo reach every surface and no vector reaches any. A manual check proves the page and the meeting view in light and dark.

**Key Decisions**: names resolve at read time on every surface and the saved transcript keeps its labels (parent ADR-002), a user choice is locked against every automatic pass, the three switches default on with an off switch on the People page header (parent ADR-004)

**Critical Dependencies**: phase 1 landed in the build worktree, including `speakerDisplayNames(meetingID:)`

---
<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 3 |
| **Priority** | P1 |
| **Status** | In Progress |
| **Created** | 2026-12-08 |
| **Branch** | `worktrees/001-speaker-identification` |
| **Parent Spec** | ../spec.md |
| **Phase** | 2 of 3 |
| **Predecessor** | 001-voiceprint-store-and-matcher |
| **Successor** | 003-live-provisional-names |
| **Handoff Criteria** | Name layer on every surface, assignment, People page and backfill landed. Whole gate and build pass in the worktree. The manual page check is recorded |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

This is **Phase 2** of the speaker identification build for the forked Muesli app.

**Scope Boundary**: UI, services and the read-time name layer over phase 1's store and matcher. No change to diarization or capture, and no change to the stored transcript.

**Dependencies**:
- Phase 1's store APIs, `speakerDisplayNames(meetingID:)`, matcher and config fields

**Deliverables**:
- A pure read-time name layer, used by the meeting view, Markdown and PDF export, `muesli-cli` output and the summary input of regenerated summaries
- "Who is this" in the meeting view, with suggestion chips
- A People page in the sidebar: people with voices, samples, playback, delete, forget, unnamed voices, and the three speaker switches in its header
- A backfill review pass with one undo per batch
- A calibration readout from the operator's own confirmed samples
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
The People directory lives inside Meetings and hides anyone with no visible meeting (`database-schema.md:389`). A speaker label cannot be linked to a person, a suggestion cannot be seen, and older meetings with a kept recording cannot be reviewed. Exports, `muesli-cli` output and summaries read `raw_transcript` and so show `Speaker N` only.

### Purpose
The operator names a speaker once, sees that name on every surface that reads the transcript, and keeps every voice sample and every speaker switch under control on one page.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
Run in the build worktree at `e5ec3d2`, with `S=muesli-app/native/muesli-native/sources`.
```text
$ sed -n 13,15p $S/muesli-native-app/sidebar-order.swift
    static let defaults: [DashboardTab] = [
        .timeline, .timeTurner, .dictations, .vidshots, .meetings, .meetingChat, .dictionary
    ]
$ grep -n "private struct MeetingPeopleDirectory" $S/muesli-native-app/meetings-view.swift
1089:private struct MeetingPeopleDirectory: View {
$ grep -n "parts.append(meeting.rawTranscript)" $S/muesli-native-app/meeting-exporter.swift
125:                parts.append(meeting.rawTranscript)
130:            parts.append(meeting.rawTranscript)
147:            parts.append(meeting.rawTranscript)
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- A pure name layer that resolves exact speaker-label line prefixes from a label to name map, and leaves reserved labels and text inside a line alone
- Names through the layer in the meeting view, in Markdown and PDF export, manual and automatic, in `muesli-cli meetings get` and `meetings update-notes`, and in the transcript sent to the summary step from the regenerate paths of a saved meeting
- Mark voice-sourced names in the meeting view
- Offer "who is this" on a speaker label and accept or reject chips for suggestions
- Add People as a sidebar destination with samples, playback, per-sample delete, forget a voice, forget all voices, an unnamed-voices list, and the three speaker switches in its header
- Run backfill over meetings with a kept recording as a review pass, suggestions only, with one undo per batch
- Show calibration counts and rates from confirmed samples, without names
- Round 3, by the operator's answers of 2026-12-08: names in the first summary at stop and at import, names in meeting chat excerpts, and a matcher rerun after sample delete and forget that keeps confirmed names
- Round 4, by the operator's answers of 2026-12-08: dropped confirmed names shown with reassign and dismiss, names in citation popovers and the history SQL tool, backfill Start that waits for a cancelled run's undo, a merge undo that covers a re-transcribed meeting, and speaker rows written only after the save (parent ADR-008)
- Round 5, by the operator's answers of 2026-12-08: resume labels renumbered except for the same voice (ADR-009), a merge undo that moves a dropped name back, unnamed labels only in the dropped-name menu, names on the source list previews, the Referenced passage banner and the export Sources, and a capture that skips confirmed samples
- Round 6, by the operator's overnight instruction and the whole branch review: an open sources list that follows name changes, a resumed stop that sends at most one summary request after the labels are set apart, a history SQL tool that reads names in one query, a chat export that reads off the main thread with the same text, reject and capture that write all or nothing, and a clear name that stops its print teaching
- Round 7, by the operator's overnight instruction and the diff review: a confirmation made after a people merge that stays when the merge is undone, sample removal and the matcher rerun in one transaction that a failed rename rolls back, a resume with no new speech that keeps the stored notes, sample playback off the main actor, an address-only contact name kept out of transcript text, live names included, a backfill undo that takes its rows and its rejections together, and a small seam at each of the five view wiring points

### Out of Scope
- Writing names into the saved transcript - names resolve at read time (parent ADR-002)
- Changing the directory inside Meetings - it stays, to keep the hunk count down
- Feature catalog and playbook entries - after the merge, when the other session is done

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `S/muesli-core/speaker-name-layer.swift` | Create | Pure label to display name and transcript resolve |
| `S/muesli-native-app/speaker-name-summary-input.swift` | Create | Resolves a saved meeting's transcript before it goes to the summary step |
| `S/muesli-native-app/speaker-assignment-service.swift` | Create | Assign, confirm, reject, lock, matcher pass for one meeting |
| `S/muesli-core/speaker-backfill-alignment.swift` | Create | Pure: map re-diarized speakers to transcript labels by time overlap |
| `S/muesli-native-app/speaker-backfill-service.swift` | Create | Find meetings, diarize, align, suggest, batch, undo |
| `S/muesli-native-app/speaker-backfill-review-view.swift` | Create | Review list with apply and undo |
| `S/muesli-native-app/speaker-sample-player.swift` | Create | Play a clamped range of a kept recording |
| `S/muesli-core/speaker-threshold-calibration.swift` | Create | Pure leave-one-out counts |
| `S/muesli-native-app/people-view.swift`, `person-voice-detail-view.swift`, `people-view-model.swift` | Create | The People page with its header switches |
| `S/muesli-native-app/meeting-speaker-assignment-view.swift` | Create | Person picker for "who is this" |
| `S/muesli-native-app/meeting-detail-view.swift` | Modify | Names through the layer, menu on the label, chips, names passed to export and copy |
| `S/muesli-native-app/meeting-exporter.swift` | Modify | `buildMarkdown` and `export` take `speakerNames` and resolve the transcript |
| `S/muesli-native-app/meeting-markdown-auto-exporter.swift` | Modify | Automatic export takes `speakerNames` and passes them on |
| `S/muesli-cli/muesli-cli.swift` | Modify | `MeetingDetailPayload` resolves `rawTranscript` with the store's names |
| `S/muesli-native-app/app-state.swift`, `sidebar-order.swift`, `sidebar-view.swift`, `dashboard-root-view.swift`, `feature-tour.swift`, `feature-tour-view.swift` | Modify | The `people` tab and every switch over it |
| `S/muesli-native-app/muesli-controller.swift` | Modify | Accessors the services need, names for regenerated summaries and for automatic export |
| `T/` twelve new test files | Create | Synthetic fixtures only |
| `S/muesli-native-app/meeting-dropped-speaker-names-view.swift` | Create | Round 4. The dropped-name list with its model, reassign to a label and dismiss |
| `S/muesli-native-app/speaker-name-citation-text.swift` | Create | Round 4. Names for a citation popover while its excerpt is still in the current transcript |
| `S/muesli-native-app/speaker-name-history-sql.swift` | Create | Round 4. Names for the `meetings` text of the history SQL tool |
| `S/muesli-core/speaker-identity-store.swift` | Modify | Round 4. The `meeting_speaker_dropped_names` table and its reads, the journal rewrite in the replace, the merge move |
| `S/muesli-native-app/speaker-retranscription-remap.swift`, `speaker-retranscription-naming.swift` | Modify | Round 4. The plan lists dropped people and the label each old label follows to |
| `S/muesli-native-app/meeting-detail-view.swift` | Modify | Round 4. Shows the dropped-name list |
| `S/muesli-native-app/meeting-chat-citation-view.swift`, `chat-history-sql.swift` | Modify | Round 4. Hunks that call the two new name files |
| `S/muesli-native-app/speaker-backfill-review-view.swift` | Modify | Round 4. Start waits for a cancelled run's undo, also across a reopened sheet |
| `S/muesli-native-app/speaker-identity-capture.swift`, `speaker-stop-naming.swift`, `meeting-session.swift`, `muesli-controller.swift` | Modify | Round 4. The stop step names in memory, the save stores once (parent ADR-008) |
| `muesli-app/database-schema.md` | Modify | Round 4. The fifth speaker table |
| `T/` eight new test files and one changed | Create, Modify | Round 4. Synthetic fixtures only |
| `S/muesli-native-app/speaker-resume-labels.swift` | Create | Round 5. The resume label rule, run before the two resumed transcripts are joined |
| `S/muesli-native-app/muesli-controller.swift` | Modify | Round 5. The one-line call to the resume rule inside `mergedResumeResult` |
| `S/muesli-native-app/speaker-identity-capture.swift` | Modify | Round 5. `SpeakerRoutePrints` carries `relabels` so the prints follow the renumbered lines, and `confirmedLabels` marks the confirmed prints |
| `S/muesli-core/speaker-identity-store.swift` | Modify | Round 5. The `meeting_people_merge_dropped_names` table, written by the merge and consumed by the undo in the same transaction, deleted with its meeting and by clear meetings. Six speaker tables now |
| `muesli-app/database-schema.md` | Modify | Round 5. The sixth speaker table |
| `S/muesli-native-app/meeting-dropped-speaker-names-view.swift` | Modify | Round 5. Unnamed labels only, the menu drops names applied while it is open, reassign reads again before it writes |
| `S/muesli-native-app/speaker-name-citation-text.swift` | Modify | Round 5. `shownExcerpts` and one read per meeting for the other citation surfaces |
| `S/muesli-native-app/meeting-chat-citation-view.swift`, `meeting-detail-view.swift`, `meeting-chat-exporter.swift`, `meeting-chat-view.swift` | Modify | Round 5. Names in the source list previews, the Referenced passage banner and the export Sources |
| `S/muesli-native-app/speaker-backfill-service.swift` | Modify | Round 5. Skips the labels capture skips |
| `T/` new tests for five suites and one changed file | Create, Modify | Round 5. Synthetic fixtures only |
| `S/muesli-core/speaker-identity-store.swift`, `dictation-store.swift` | Modify | Round 6. A store write, a merge and an undo post `SpeakerNameChanges` |
| `S/muesli-native-app/speaker-name-citation-text.swift`, `meeting-chat-citation-view.swift` | Modify | Round 6. `followShownExcerpts` reads again on a name change and on a participants change |
| `S/muesli-native-app/meeting-session.swift` | Modify | Round 6. `summaryLeftToCaller` holds the one summary request of a resumed stop |
| `S/muesli-native-app/muesli-controller.swift` | Modify | Round 6. `attachStopSummaryHooks` sets the flag. The covered test reads `mergedResumeResult` and `pendingResumePriorTranscript` |
| `S/muesli-native-app/speaker-name-history-sql.swift`, `chat-history-sql.swift` | Modify | Round 6. Read all applied names in one query from the attached source |
| `S/muesli-native-app/meeting-chat-exporter.swift` | Modify | Round 6. Reads names off the main thread and keeps the same text |
| `muesli-app/database-schema.md` | Modify | Round 6. The wrong sentence about forgetting voices, fixed |
| `T/` new tests for the round 6 suites and 21 strengthened files | Create, Modify | Round 6. Synthetic fixtures only |
| `scripts/fork.sh`, `muesli-app/fork/README.md` | Modify | Orchestrator only |
| `S/muesli-core/speaker-identity-store.swift` | Modify | Round 7. A confirmation made after a merge stays when that merge is undone |
| `S/muesli-native-app/speaker-assignment-service.swift` | Modify | Round 7. `SpeakerNameTransaction` holds a sample removal and its matcher rerun |
| `S/muesli-native-app/speaker-sample-player.swift` | Modify | Round 7. The file open, the player build and the play call run off the main actor |
| `S/muesli-native-app/speaker-backfill-review-view.swift` | Modify | Round 7. A failed undo takes the batch rows and its rejections together, and the sheet close reads through a seam |
| `S/muesli-native-app/meeting-detail-view.swift` | Modify | Round 7. The notes pane fallback and the late names load read through a seam, and a rename during the first names read reaches the view |
| `T/` new tests for the round 7 suites | Create, Modify | Round 7. `SpeakerMergeConfirmUndoTests`, `SpeakerSampleRemovalAtomicTests`, `SpeakerResumeEmptyNotesTests`, `SpeakerViewWiringTests`, `SpeakerDetailWiringTests`, `SpeakerPlaybackExportTests`, and strengthened files. Synthetic fixtures only |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS
REQ ids run in one sequence across the P0 and P1 tables. A new requirement takes the highest REQ id plus one. validate.sh does not link ids between files.

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | An applied assignment's name shows wherever the transcript is read: the meeting view, Markdown and PDF export, `muesli-cli meetings get` and `meetings update-notes`, and the summary input of a regenerated summary. Each resolves the exact label at read time. The saved transcript is never changed |
| REQ-002 | "Who is this" applies and locks the choice, and the print with enough speech teaches |
| REQ-003 | No automatic pass, backfill included, changes a locked assignment |
| REQ-004 | A rejected person is never suggested again for that label |
| REQ-005 | People is a sidebar destination, present once for any saved order |
| REQ-011 | Renaming a person or undoing an assignment changes every surface of REQ-001 on its next read. Nothing is rewritten in storage |
| REQ-012 | No surface of REQ-001 carries vector bytes, a base64 form of a vector, or an `embedding` or `voiceprint` field |
| REQ-013 | The name layer replaces exact speaker-label line prefixes only. It never changes text inside a line, never replaces a reserved label (`You`, `Others`, `Multiple speakers`, `Unknown speaker`), and returns the input unchanged for an empty map |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-006 | A single sample can be deleted, a person's voices forgotten and all voices forgotten. The matcher reads samples live, so a deleted sample stops counting at once |
| REQ-007 | Backfill runs only when the operator starts it, writes suggestions only, tags rows with a batch id and undoes a batch completely |
| REQ-008 | A sample plays its stored range from the kept recording, clamped to the file, and says so when no recording exists |
| REQ-009 | Calibration shows counts and rates over confirmed samples by leaving one meeting out, never a name |
| REQ-010 | The whole gate and the build pass in the worktree |
| REQ-014 | The People page header shows the voice memory, automatic naming and live names switches. Each writes the same config field as its Settings control |
| REQ-015 | The first summary at stop waits for matching under the live meeting id and summarizes the named transcript. Since round 4 the matching runs in memory and the save stores the rows (REQ-022). The import summary reads a matcher preview that writes nothing. Voice memory off, automatic naming off or a failing store keep `Speaker N`. The operator's answer of 2026-12-08 |
| REQ-016 | Meeting chat reads transcript excerpts through the name layer at request time. Stored passages, stored citations and the chat index keep generic labels, and no voice data reaches the chat input. A citation popover shows names since round 4 (REQ-019). The operator's answer "Yes, chat uses names" of 2026-12-08 |
| REQ-017 | Sample delete, forget voice and forget all rerun the matcher on meetings with automatic names of that person. Automatic names from the deleted evidence are removed or re-matched. Confirmed or locked names stay in all three actions. Forget all keeps the merge journal rows of the names it keeps. The operator's answer "Rerun and remove" of 2026-12-08 |
| REQ-018 | A re-transcription records each confirmed person it dropped. The meeting view lists them with reassign to a label and dismiss. An entry goes when the person is named in that meeting again, when it is dismissed, and with its meeting. A merge moves it to the target. No voice data reaches the list. The operator's answer "Confirm, and show dropped names" of 2026-12-08 |
| REQ-019 | Citation popovers and the history SQL tool resolve names at read time. A citation shows names only while its excerpt is still in the current transcript, and its lookup still matches the stored excerpt. No voice data reaches a citation or a SQL result. The operator's answer "Yes, names there too" of 2026-12-08 |
| REQ-020 | Backfill Start stays off after Cancel until the cancelled run's undo ends, also in a review sheet opened again. Start comes back after an undo that fails. The operator's answer "Backfill Start waits for undo" of 2026-12-08 |
| REQ-021 | A merge undo returns the person's rows in a meeting that was re-transcribed after the merge. A journal key follows the person to the new label only at or above the suggest floor, so a label reused by another voice keeps its person. The operator's answer "Both next round" of 2026-12-08, review finding P1-3 |
| REQ-022 | A failed save leaves the meeting's speaker rows as they were. The stop step names in memory and writes nothing, the save stores the prints once, and a resumed save keeps new prints to the new session's labels. The operator's answer "Both next round" of 2026-12-08, review finding P1-6 |
| REQ-023 | A new session renumbers its labels. A new `Speaker N` or `Local speaker N` takes an earlier label only when its print matches that label's stored print at the automatic floor with the margin and both prints hold at least the suggest minimum of speech. One earlier label per new label, closest voice first. Every other new label takes the next number no earlier session uses, over the earlier transcript labels plus the stored print, assignment and rejection labels. With voice memory off no voices are compared, so every colliding label is renumbered. A prefix the earlier meeting never numbered is left alone, and the stored prints follow the renumbered lines. The operator's answer "Own item next round" of 2026-12-08 |
| REQ-024 | A merge undo moves a dropped name back. Where the target had no entry of its own, the moved entry returns only while it still exists, so a dismissed or a confirmed entry stays gone. Where the target had its own entry, the source gets its entry back whatever happened to the target's entry. The merge writes what it moved to a local table and the undo consumes it inside the same transaction. No vectors. The operator's answer "Move it back" of 2026-12-08 |
| REQ-025 | The dropped-name list offers unnamed labels only. A label that carries an applied name is not offered, and a suggestion is not a name. The menu also drops names applied while the list is open, and reassign reads the labels again before it writes. A menu with no label is disabled. The operator's answer "Unnamed labels only" of 2026-12-08 |
| REQ-026 | The other citation surfaces carry names too. The source list previews, the Referenced passage banner and a chat export's Sources follow the same rule as the popover, so a name shows only while the excerpt is still in the current transcript, and the lookup still matches the stored excerpt. The excerpts are read once per meeting. No voice data reaches a surface. The operator's answer "Names there too" of 2026-12-08 |
| REQ-027 | Capture skips any label whose print is confirmed, so capture stores no print for it and stop naming proposes no name on it. Backfill skips the same labels. Re-transcription keeps its own rule (ADR-007). The operator's answer "Skip confirmed" of 2026-12-08 |
| REQ-028 | An open chat sources list follows name changes. A speaker store write, a people merge and a merge undo post `SpeakerNameChanges`, and `followShownExcerpts` reads the cited excerpts again on it and on a participants change. The operator's overnight instruction, round 6 |
| REQ-029 | A resumed stop sends at most one summary request, from the resume join, after the labels are set apart. A resume with no new speech sends none. The operator's overnight instruction, round 6 |
| REQ-030 | The history SQL tool reads all applied names in one query from the attached source. Over 200 synthetic meetings the median of 7 runs was 90.959 ms before and 25.105 ms after. Round 6 |
| REQ-031 | The chat export reads names off the main thread and writes the same text. Round 6 |
| REQ-032 | Chip reject and capture write all or nothing, each in one transaction. Clearing a name also stops the label's own print teaching, so a rerun does not put the name back. Round 6 review fixes |
| REQ-033 | A name confirmed after a people merge stays on the merged person when that merge is undone. The later confirmation wins over the undo, and the rest of the undo applies. Tests: `SpeakerMergeConfirmUndoTests`. Taken as recommended on 2026-12-09 |
| REQ-034 | A voice sample removal and the matcher rerun land together or not at all. Sample removal, forget voice, forget all and the rerun run in one transaction (`SpeakerNameTransaction`). A failed rename rolls the removal back and the page says it failed. Tests: `SpeakerSampleRemovalAtomicTests` |
| REQ-035 | A resume with no new speech never saves empty notes. The stored notes are kept, also when the meeting read fails before the write. Tests: `SpeakerResumeEmptyNotesTests` |
| REQ-036 | A voice sample opens and starts off the main thread. The file open, the player build and the play call run off the main actor. On the synthetic library the worst playback case was 215 ms before and 10.6 ms after. Tests: `SpeakerPlaybackExportTests` |
| REQ-037 | A contact whose only name is an address never appears in transcript text, live names included. Such a label shows as its speaker label. The backfill review sheet and the People page keep the address, because it is the only identifier the operator has there. Taken as recommended on 2026-12-09 |
| REQ-038 | A backfill undo removes its rows and its rejections together or keeps both. The undo runs as one transaction, so a failure keeps both. Round 7 diff review fix |
| REQ-039 | A contact whose only name is a phone number is treated as an address-only contact: it never appears in transcript text, live names included, and the label shows. One shared test, `SpeakerNameLayer.isIdentifierNotName`, decides for the name layer and for live naming. The review sheet and the People page keep the number. Round 8, the operator's answer |
| REQ-040 | The last finished older meetings review stays undoable from the People page after its sheet closes. It is kept in memory, one per database, and a newer finished review replaces it. Round 8, the operator's answer |
| REQ-041 | A merge-journal key leaves with the name it addresses, in clear, reject, retract, batch delete, confirm on another route, clear of a meeting's names and delete of a meeting, so a later merge undo cannot give a removed name back. Round 8 review fix |
| REQ-042 | A failed forget all, a failed calibration read and an unloaded sample list leave the People page showing true states, and a stop after a sample started silences it at once. Round 8 review fix |
| REQ-043 | The two name notification handlers of the meeting view run on the main thread, proven by a hosted test that posts from a detached task. Round 8 review item |
| REQ-044 | The meeting view hands the transcript, the suggestion chips and the dropped-names list only the names of the meeting it shows, and a chip's accept applies only the person the chip showed and reports no failure for a name an earlier press saved. Round 9 review fix |
| REQ-045 | The People page, the picker and the review sheet show true states: a calibration card that waits, fails or asks for samples for the right reason, a list that follows name changes made elsewhere while the page is shown, Forget all usable after a failed read, the failed-read note kept on selection, a refused sample start reported, a review with no usable meeting and a failed candidate reload said plainly, an undo failure shown only under its review, and a picker that waits for its first search. Round 9 review fix |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: `gate "SpeakerNameLayerTests|SpeakerNameSummaryInputTests|SpeakerNameExportTests|SpeakerNameCLITests|SpeakerNameSurfaceTests|SpeakerAssignmentServiceTests|SpeakerBackfillAlignmentTests|SpeakerBackfillServiceTests|SpeakerSamplePlayerTests|SpeakerThresholdCalibrationTests|PeopleViewModelTests|PeopleSidebarOrderTests"` prints `gate exit=0`
- **SC-002**: `gate "$(gate_list)"` prints `gate exit=0` with no baseline test missing, and the build ends with `ok`
- **SC-003**: The manual check shows People in the sidebar with its switches, a name over a label, a chip, and the name in an exported file, in Light, Dark and Ultra Dark and at a narrow width
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Dependency | Phase 1 store, display-name call and matcher | Nothing to show without them | Phase 2 starts only after phase 1's gate and build pass |
| Risk | Backfill aligns a re-diarized speaker to the wrong label | High | Alignment needs a clear overlap majority, else skips. Suggestions only. Batch undo |
| Risk | A new `DashboardTab` case breaks an exhaustive switch | Medium | Slice 2G owns every file that switches over the enum, found with `rg -l "case \.dictionary"` |
| Risk | UI misses the design system | Medium | `MuesliTheme`, `SettingsRow` and the type scale from `muesli-app/AGENTS.md`, checked by hand |
| Risk | A surface reads `raw_transcript` without the layer | Medium | The inventory in `plan.md` lists every reader. The surface suite checks the four in scope |
| Risk | A re-transcription renumbers the speakers of a meeting, so assignments kept on the old labels resolve on the wrong speakers on every surface | High | Answered 2026-12-08, "Capture prints, re-match". Re-transcription re-matches by voice, never by label (parent ADR-007, built in phase 1 round 3). The operator confirmed the rule on 2026-12-08, and round 4 shows the dropped names |
| Dependency | A stored summary is generated text | Low | A rename reaches it only when the summary is regenerated. Stated in the parent ADR-002 |
<!-- /ANCHOR:risks -->

---


## 7. NON-FUNCTIONAL REQUIREMENTS

### Performance
- **NFR-P01**: The meeting view reads names once per transcript load, not per row render. Export, the CLI and summary input read names once per call

### Security
- **NFR-S01**: The People page shows only local data. Calibration output holds counts and rates only. The name layer takes strings only and never sees a vector

### Reliability
- **NFR-R01**: Backfill runs off the main actor, can be cancelled, and a cancelled batch is undone
- **NFR-R02**: A failure to read names falls back to the plain transcript. It never fails an export, a CLI call or a summary

---

## 8. EDGE CASES

- Empty input: no confirmed samples shows an empty state that explains voice memory, backfill finds nothing to suggest, and an empty name map leaves every surface on `Speaker N`
- Maximum input: backfill over every meeting with a kept recording runs one meeting at a time with progress
- Failure path: a missing recording file skips that meeting and lists it as skipped, the batch goes on
- A label inside a sentence, such as "as Speaker 2 said", stays as written

---

## 9. COMPLEXITY ASSESSMENT

| Dimension | Score | Triggers |
|-----------|-------|----------|
| Scope | 24/25 | Files: about 35, LOC: about 2000 with tests, Systems: UI, services, sidebar, export, CLI, summary input |
| Risk | 15/25 | Auth: N, API: N, Breaking: N. User-visible names on every surface |
| Research | 6/20 | Alignment of re-diarized speakers is unmeasured |
| Multi-Agent | 15/15 | Workstreams: 12 slices in 3 waves |
| Coordination | 13/15 | Dependencies: the layer before its surfaces, services before views, controller first |
| **Total** | **73/100** | **Level 3** |

---

## 10. RISK MATRIX

| Risk ID | Description | Impact | Likelihood | Mitigation |
|---------|-------------|--------|------------|------------|
| R-001 | A wrong name shows in a meeting | H | M | The automatic floor plus the margin, voice-sourced names marked, one click to reject, the off switch on the People page |
| R-002 | Backfill undo misses rows | H | L | Every row carries the batch id. A test undoes a batch and counts zero |
| R-003 | Sample playback reads a file the user deleted | L | M | Existence check, a plain message |
| R-004 | The manual check is skipped | M | M | It is a task with a screenshot path |
| R-005 | A vector reaches a surface the layer feeds | H | L | The layer takes strings only. `SpeakerNameSurfaceTests` and phase 1's privacy suite assert absence |
| R-006 | A surface keeps a stale name after a rename or undo | M | L | Names are read on each call, never cached across reads. The surface suite renames and undoes |

---

## 11. USER STORIES

### US-001: Name a speaker once (Priority: P0)

**As a** meeting organiser, **I want** to tell the app who `Speaker 2` is, **so that** that voice gets that name in later meetings.

**Acceptance criteria:** see `acceptance-criteria.md` (rows referencing this story).

---

### US-002: Keep control of voices (Priority: P1)

**As a** meeting organiser, **I want** to see, play and delete every stored voice sample of a person, and switch voice memory off on the same page, **so that** a wrong sample never keeps naming the wrong person.

**Acceptance criteria:** see `acceptance-criteria.md` (rows referencing this story).

---

### US-003: See names wherever I read a meeting (Priority: P0)

**As a** meeting organiser, **I want** a name I applied to show in exports, in `muesli-cli` output and in a regenerated summary, **so that** recaps and notes say who spoke.

**Acceptance criteria:** see `acceptance-criteria.md` (rows referencing this story).

---

<!-- ANCHOR:questions -->
## 12. OPEN QUESTIONS

- Q2 in the parent `spec.md` was answered on 2026-12-08: "Everywhere, at read time". This phase builds the read-time layer
- The first summary at stop and meeting chat prompts were answered on 2026-12-08 and built in round 3 (REQ-015, REQ-016)
- What happens to assignments when a meeting is re-transcribed and its speakers are numbered anew? Answered 2026-12-08: "Capture prints, re-match" (parent ADR-007). The operator confirmed the rule on 2026-12-08 and asked to see dropped names (REQ-018)
- Does the operator accept that forget voice and forget all keep confirmed names (REQ-017)? Answered 2026-12-08: "Keep confirmed names"
- Round 4 questions, open. Each is a parent question (Q17 to Q27 in the parent `spec.md`):
  - Confirm parent ADR-008: speaker rows are written only after the save, and the stop step names in memory
  - On a successful resume, a new session's `Speaker 2` renames the earlier session's unlocked `Speaker 2`. Should that become its own item?
  - Should a merge undo move a dropped-name entry back? Default: no
  - Should forget voice or forget all also clear dropped-name entries? Default: keep
  - Should a merge undo after a re-transcription move copied rejections back with the voice? Default: keep, the safe side
  - Should the dropped-name label picker offer unnamed labels only?
  - Should a merge delete a dropped-name entry when the target is already named in that meeting, instead of hiding it?
  - Should the source list previews, the "Referenced passage" banner and a chat export's Sources also show names?
  - The history SQL tool also names notes lines that start with a speaker label. Acceptable?
  - Should a capture skip a label whose print is confirmed?
  - The speaker picker render test still fails about once in ten whole gates. Fix it next round?
- Round 6 question, answered as recommended on 2026-12-09: a merge undo keeps a label the operator confirmed on the merged person after the merge. The later confirmation wins (REQ-033) and the rest of the undo applies
- Should the directory inside Meetings link to the new page later? Not in this build
<!-- /ANCHOR:questions -->

---

## RELATED DOCUMENTS

- **Implementation Plan**: See `plan.md`
- **Task Breakdown**: See `tasks.md`
- **Verification Checklist**: See `tasks.md`
- **Cross-phase decisions**: See `../decision-record.md`
