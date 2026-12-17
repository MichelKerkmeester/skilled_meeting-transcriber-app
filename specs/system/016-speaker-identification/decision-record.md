---
title: "Decision Record: Speaker Identification for the Muesli Fork"
description: "Cross-phase decisions for speaker identification: the fork's own design with upstream as inspiration only, names resolved at read time on every surface, the defaults the operator chose, the checked source anchors and the design choices all three phases share."
trigger_phrases:
  - "speaker identification decision record"
  - "upstream speaker stack comparison"
  - "speaker identification upstream route"
importance_tier: "important"
contextType: "planning"
_memory:
  continuity:
    packet_pointer: "system/016-speaker-identification"
    last_updated_at: "2026-12-08T20:00:00Z"
    last_updated_by: "round-4-docs"
    recent_action: "Round 7 amends ADR-002, ADR-003 and ADR-007"
    next_safe_action: "Round 7 recorded. Nothing committed, staged, pushed or installed"
    blockers: []
    key_files:
      - "spec.md"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "stage-1-plan"
      parent_session_id: null
    completion_pct: 0
    open_questions:
    answered_questions:
      - "ADR-007 rule confirmed, dropped names shown (2026-12-08)"
      - "Forget wording: keep confirmed names (2026-12-08)"
      - "First summary at stop: waits for capture and matching (2026-12-08)"
      - "Meeting chat: Yes, chat uses names (2026-12-08)"
      - "Sample delete and forget: Rerun and remove (2026-12-08)"
      - "Failed live embedding: Skip that chunk only (2026-12-08)"
      - "Re-transcription: Capture prints, re-match (2026-12-08)"
      - "Upstream route: the fork's own design, upstream as inspiration only (2026-12-08)"
      - "Names: everywhere, at read time (2026-12-08)"
      - "Defaults: voice memory, automatic naming and live names on (2026-12-08)"
---
# Decision Record: Speaker Identification for the Muesli Fork

<!-- SPECKIT_LEVEL: 3 -->
<!-- SPECKIT_TEMPLATE_SOURCE: decision-record | v2.2 -->

This record holds the decisions that span the three phases. The operator answered ADR-001, ADR-002 and ADR-004 on 2026-12-08, and those answers are quoted in each. ADR-003, ADR-005 and ADR-006 are the planner's choices for the plan as written. Each one names what would change it. The operator's round 3 answers of 2026-12-08 amend ADR-002, ADR-003 and ADR-005 and add ADR-007. Round 4 builds the answers of 2026-12-08 to Q017 to Q022. It amends ADR-002, ADR-003 and ADR-007 and adds ADR-008, which the operator confirmed on 2026-12-08. Round 5 builds the answers of 2026-12-08 to Q025, Q026, Q029, Q031 and Q033. It amends ADR-002, ADR-003 and ADR-007 and adds ADR-009. Round 6 builds the operator's overnight answers of 2026-12-08. It amends ADR-002, ADR-003 and ADR-007 and confirms ADR-009. Round 7 builds the decisions of 2026-12-09. It amends ADR-002, ADR-003 and ADR-007.

---

<!-- ANCHOR:adr-001 -->
## ADR-001: The Fork's Own Design, Upstream as Inspiration Only

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted |
| **Date** | 2026-12-08 |
| **Deciders** | The operator |

The operator's answer of 2026-12-08: "we have to assume we can do it better, take inspiration but we have unique implementation".

---

### Context

Upstream has two lines of speaker work. The first is a stacked series of eight pull requests that follow the roadmap issue. The second is two stand-alone pull requests that store voiceprints of other people and name them across meetings. All of it was read with `gh`, read only, on 2026-12-08.

| Item | What it adds | Main files | State | Last activity |
|------|--------------|------------|-------|---------------|
| #638 | Roadmap issue. Eight steps: stable per-meeting speaker keys, colours, a speaker panel, meeting-app names through Accessibility, owner recognition, live labels, deferred labeling, action-item owners. Voice profiles and embeddings stay on the device | none | Open, 2 comments | 2026-10-20 |
| #639 (step 1) | Per-meeting speaker keys apart from display labels, names as overrides with their source, remembered rejections, re-render under a generation check. Tables `local_meeting_transcript_versions` and `local_meeting_speaker_state`. Adds a CloudKit field | `DictationStore`, new `MeetingSpeakerState`, `MeetingDetailView`, `MuesliController`, `TranscriptFormatter`, `MeetingSession`, `AudioFileImportController`, sync engine. 23 files, +1455 | Open draft | 2026-10-20 |
| #640 (step 2) | Stable speaker colours | | Closed unmerged | 2026-10-22 |
| #642 (step 3) | Speaker editor in meeting detail: local samples, naming, merge with undo, reassign blocks or words, search | Same core files plus five new speaker editor files. 40 files, +3736 | Open draft, merge conflicts, stacked on the closed #640 | 2026-10-20 |
| #643 (step 4) | Meeting-app speaker evidence through Accessibility | 73 files | Open draft | 2026-10-20 |
| #644 (step 5) | Owner recognition on a shared microphone from an enrolled voice, default off | Adds `OwnerVoiceController`, `VoiceProfileStore`, `SpeakerAttribution`. 97 files, +10101 | Open draft, merge conflicts | 2026-10-20 |
| #646 (step 6) | Experimental live speaker labels by streaming diarization per channel, opt-in | Adds `MeetingLiveSpeakers`. Changes `TranscriptionRuntime`, `LiveTranscriptView`. 104 files, +11473 | Open draft | 2026-10-20 |
| #647 (step 7) | Keeps meetings when labeling needs a later pass | 107 files | Open draft | 2026-10-20 |
| #648 (step 8) | Action-item owners in summaries from resolved speakers. Adds `local_meeting_speaker_jobs` | 105 files, +12950. Its own CI failed on a call from step 7 | Open draft | 2026-10-20 |
| #782 | Named speakers and voiceprint matching across meetings. Tables `speaker_profiles`, `speaker_voiceprints`, `meeting_speakers`. A pure matcher at similarity 0.65 (mean of the two best samples) with a 0.10 margin and one profile per meeting speaker. Speaker centroids kept across diarization windows at O(speakers) memory. Rewrites `Speaker N` line prefixes in the saved transcript | Adds `SpeakerIdentityStore`, `SpeakerVoiceprintMatcher`, `SpeakerCentroidBuilder`, `MeetingSpeakersView`. 50 files, +5260. Bundles an unrelated private-meetings branch | Closed unmerged by its author on 2026-12-01, behind the upstream cap of five open community pull requests. The author's MIT fork still carries it | 2026-12-01 |
| #195 | Named speakers and voice profiles. Names as a render-time overlay over stable `Speaker N` tokens. A Speakers library | Adds `SpeakerRecognizer`, `SpeakerNamingService`, `SpeakersManagerView`. 25 files, +3571 | Open, not a draft. A maintainer wrote in June that it might land in 0.7. It did not | 2026-10-20 |
| upstream `main` | 266 commits past `v0.8.6`, no newer release. FluidAudio moved from 0.17.3 to 0.18.5 (#797, merged 2026-12-01) | `Package.resolved` | | 2026-12-08 |

The stack's author handed it to the maintainer in the issue thread and nothing moved after 2026-10-20. The October dates on every item are one bulk update, not review activity.

**Overlap with the three parts of this build.**

| Part | Upstream items that overlap | How |
|------|-----------------------------|-----|
| Live provisional names | #646, #643 | #646 runs streaming diarization per channel. That is the research's live rank 2. #643 reads names from the meeting app. Neither matches a live voice against stored people |
| Retroactive assignment | #782, #195, and #639 for its key model | #782 and #195 store prints and match them after the meeting. #639 gives the per-meeting key and override model with rejections. No upstream item backfills older meetings with review and undo |
| People page | #782, #195, #642 | #782 and #195 add a speaker list on a separate profile table. #642 adds a per-meeting editor with samples. None links speakers to the app's existing `meeting_people` |

**Files this plan touches that upstream also changes.** From `scratch/upstream/overlap.tsv`: `DictationStore`, `TranscriptFormatter`, `MeetingSession`, `AudioFileImportController`, `MuesliController` and `MeetingDetailView` are in every upstream speaker pull request read. `MeetingRecordingTranscriber` is in all but #195. The table covers the seven pull requests compared file by file. The lists of #643 and #647 are saved but not tabulated. `TranscriptionRuntime`, `Models`, `MuesliSettingsDefinitions`, `SettingsView`, `AppState` and `LiveTranscriptView` are in most. `SidebarOrder`, `DashboardRootView` and the two feature tour files are in none.

### Constraints

- No upstream code is copied. Upstream items are read for ideas only, so no license notice is carried
- The fork's tree is its source. A later upstream release comes in by three-way merge, so every hunk in an upstream file is a possible conflict
- The research recommends linking voices to the existing `meeting_people`. Neither #782 nor #195 does that

---

### Decision

**Summary**: Option C, the fork's own design, upstream as inspiration only. The fork writes its own design and its own code. Items #638 to #648, #782 and #195 are read as inspiration, and none of their code is copied.

**Details**: All new logic goes in new fork files. Upstream files get small, named hunks only. This repin rule holds for every phase. Where the fork's design differs from upstream's, it is chosen because it does better for this app:

| Fork design | Upstream shape | Why the fork's is better |
|-------------|----------------|--------------------------|
| Voices link to the existing `meeting_people` | #782 and #195 add a separate profile table | One identity per person. The existing merge, undo and search carry voices along |
| A read-time name layer on every surface (ADR-002) | #782 rewrites `Speaker N` in the saved transcript. #195 renders names in the view only | A rewrite breaks label detection in the view and makes undo a transcript edit. A view-only overlay leaves exports and recaps on `Speaker N`. The layer reaches every surface and changes nothing in storage |
| Best-sample scoring | #782 scores a person by the mean of the two best samples | A person with one sample can be scored. The calibration readout compares both before a threshold is raised |
| One stored print per meeting speaker, with per-sample delete | Averaged profiles | A wrong sample can be removed without a trace. An average keeps it mixed in |
| Live names on the existing system chunks (ADR-005) | #646 runs streaming diarization per channel, about 11,000 lines | No new model during capture, and a far smaller change on the capture path |
| Backfill as a review pass with one undo per batch | No upstream item has it | Older meetings with a kept recording get suggestions the operator reviews, and a batch goes away in one step |

The storage keeps the general ideas #638 names, in the fork's own form: a per-meeting speaker key apart from the label, names with a source, user choices that win, remembered rejections, nothing in CloudKit.

---

### Alternatives Considered

| Option | Pros | Cons | Repin cost | Score |
|--------|------|------|------------|-------|
| A. Port the upstream stack (#639 then #642, maybe #646) | Upstream shapes from day one | Thirteen thousand lines in about 105 files, all drafts, two with conflicts, one stacked on a closed pull request, one with failing CI. Delivers per-meeting editing, not identity across meetings | Highest. Each later upstream revision of a draft conflicts with the ported copy in the same hunks | 2/10 |
| B. Wait for upstream | No fork code to carry | No activity since 2026-10-20. The items that store other people's voices are closed or stale. No date | None now. The build does not happen | 3/10 |
| C. The fork's own design, upstream as inspiration only | Delivers all three parts. Links to existing people. Small hunks. Better than upstream's shapes on the six points above | The fork carries the feature. A later upstream speaker model needs a mapping | Medium. About 22 upstream files get hunks, most of them a few lines. All new logic is in fork files that upstream never touches | 8/10 |
| D. Take #782 whole | Working code for parts 2 and 3 | Separate profile table that duplicates people. Rewrites saved transcripts. Bundles private meetings. Written against upstream `main`, not the pin | High. Its 50 files sit on upstream `main` and the fork is on `v0.8.6` | 4/10 |

**Why Chosen**: The operator chose option C. It is the only one that delivers the three parts now, keeps the conflict surface to small hunks and lets the fork improve on upstream's shapes.

---

### Consequences

**Positive**:
- The feature lands without waiting on upstream drafts
- A later upstream speaker model meets fork logic that lives in its own files

**Negative**:
- If upstream lands #639, the fork has two speaker models. Mitigation: the fork's assignment table keys on meeting, route and label, which maps onto #639's per-meeting key, and a repin note names that mapping
- FluidAudio 0.18.5 on upstream `main` may change the embedder. Mitigation: a model key on every stored vector, and mixed keys are refused

**Risks**:

| Risk | Impact | Mitigation |
|------|--------|------------|
| A repin brings #639 to #648 | H | Hunks stay small and are listed per file in each phase plan. The repin order of concern gains this build after the speaker labeling patch |
| The fork's matcher thresholds are unmeasured guesses | M | Thresholds are settings with placeholder defaults and a measurement task (ADR-004) |

---

### Five Checks Evaluation

| # | Check | Result | Evidence |
|---|-------|--------|----------|
| 1 | **Necessary?** | PASS | The fork has no person identity across meetings today |
| 2 | **Beyond Local Maxima?** | PASS | Four options compared above |
| 3 | **Sufficient?** | PASS | Covers the three parts the operator asked for |
| 4 | **Fits Goal?** | PASS | Local voices, linked to existing people |
| 5 | **Open Horizons?** | PASS | A model key and a per-meeting key keep a later upstream mapping open |

**Checks Summary**: 5/5 PASS for option C, which the operator chose on 2026-12-08.

---

### Implementation

**What changes**: The phase plans apply as written. Every new file is the fork's own code. No upstream file is copied in.

**How to roll back**: The build runs in its own worktree and merges after the code convention phases, so dropping it is deleting the worktree branch.
<!-- /ANCHOR:adr-001 -->

---

<!-- ANCHOR:adr-002 -->
## ADR-002: Names Resolve at Read Time on Every Surface and the Saved Transcript Keeps Its Labels

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted |
| **Date** | 2026-12-08 |
| **Deciders** | The operator |

The operator's answer of 2026-12-08: "Everywhere, at read time".

---

### Context

The meeting view treats only generic labels as speakers: `You`, `Others`, `Multiple speakers`, `Unknown speaker`, `Speaker N` and `Local speaker N` (`meeting-detail-view.swift:2434`). A real name written into the saved transcript would render as plain text. A rewrite would also be a transcript edit that flows into iCloud, and undo would be another edit. The transcript is read by the meeting view, by Markdown and PDF export (`meeting-exporter.swift`, manual and automatic), by `muesli-cli meetings get` and `meetings update-notes`, and by the summary step.

### Constraints

- Voiceprints, the vectors, stay local only: never in iCloud sync, export, CLI output, telemetry or prompts
- A user choice must survive a later automatic pass
- The summary step uses only the backend the app already calls. No new outbound path

---

### Decision

**Summary**: `raw_transcript` keeps its `Speaker N` labels. A read-time name layer resolves applied names whenever the transcript is read: the meeting view, exports, `muesli-cli` output and the transcript text that goes to the summary step.

**Details**: The layer is a pure core type, `SpeakerNameLayer`. It takes a map from transcript label to display name, which the store builds from `applied` assignments joined to `meeting_people` only. Suggested rows never resolve. It replaces exact speaker-label line prefixes only, never text inside a line, and never a reserved label. Renaming a person or undoing an assignment changes every surface on the next read, because nothing is rewritten in storage. Names may appear on these surfaces. Vectors may not.

**Round 6 (2026-12-08)**: An open chat sources list follows name changes while it stays open. A resumed stop leaves its one summary to the resume join, and sends none without new speech. Taken as recommended under the operator's overnight instruction.

**Round 7 (2026-12-09)**: A contact whose only name is an address shows as "Speaker N" everywhere transcript text is built, live names included. The backfill review sheet and the People page keep the address. Taken as recommended under the operator's overnight instruction.

**Round 8 (2026-12-09)**: The same rule covers a contact whose only name is a phone number (the operator's answer, Q42). One shared test, `SpeakerNameLayer.isIdentifierNotName`, decides "an identifier, not a name" for the name layer and for live naming: a name with an at sign, or a name with no letter, at least one digit in any Unicode decimal set and only spaces and the characters + - ( ) . besides. The review sheet and the People page keep the stored number.

---

### Alternatives Considered

| Option | Pros | Cons | Score |
|--------|------|------|-------|
| **Read-time name layer on every surface** | No transcript edit. Undo is a row delete. A rename reaches every surface at once. Names reach exports, the CLI and summaries | Every reader of the transcript needs a hunk | 9/10 |
| View-only overlay (#195, and this plan before the answer) | Smallest. No hunk outside the view | Exports, recaps and summaries keep `Speaker N` | 6/10 |
| Rewrite line prefixes in the saved transcript (#782) | Every reader sees names with no hunk | Breaks label detection in the view. Undo and rename become transcript edits. Names reach iCloud through the transcript | 4/10 |

**Why Chosen**: The operator chose names everywhere at read time. It gives names on every surface and keeps the saved record unchanged.

---

### Consequences

**Positive**:
- No change to transcript text or to sync
- One rename or undo changes the meeting view, exports, the CLI and the next summary input together

**Negative**:
- A stored summary is generated text. A rename reaches it only when the summary is regenerated
- The first summary at stop now waits for names (`speaker-stop-naming.swift`). Since round 4 the stop step computes the names in memory and writes nothing. The save step stores the rows once, after the meeting is saved (ADR-008). This resolves the known limit of the first plan
- The import summary reads a matcher preview that writes nothing. Voice memory off, automatic naming off or a failing store keep `Speaker N` in the first summary at stop and at import
- Meeting chat reads transcript excerpts through the layer at request time (`speaker-name-chat-input.swift`). Stored passages, stored citations and the chat index keep generic labels, so a rename reaches the next chat prompt without reindexing. The operator answered "Yes, chat uses names" on 2026-12-08
- Since round 4, citation popovers and the history SQL tool also read names at read time. The operator answered "Yes, names there too" on 2026-12-08. A citation shows names only while its excerpt is still in the current transcript, so an older citation keeps its stored text after a re-transcription. Citation lookup still matches the stored excerpt. The history SQL tool names the `meetings` text before any model SQL runs, so a notes line that starts with a speaker label is named too. Other citation surfaces kept generic labels until round 5
- Since round 5 the sources list previews, the Referenced passage banner and chat export Sources resolve names with the popover's rule (Q031), so a source shows names only while its excerpt is still in the current transcript
- `muesli-cli transcribe --summarize` passes its summary input through the same seam. A fresh transcription has no meeting id, so nothing resolves there and the input passes through unchanged
- Review finding P1-6, names stored before a failed save, is fixed in round 4 by ADR-008

**Risks**:

| Risk | Impact | Mitigation |
|------|--------|------------|
| A label in the transcript no longer matches its assignment after a manual edit | M | The layer only applies to an exact label match. A missing match shows the plain label |
| A vector leaks through a surface the layer feeds | H | The layer reads a map of strings only. Phase 1's privacy suite and phase 2's surface suite assert no vector bytes on any surface |
| The layer changes text inside a line | M | It replaces line prefixes only. Its suite has rows with a label inside a sentence |

---

### Five Checks Evaluation

| # | Check | Result | Evidence |
|---|-------|--------|----------|
| 1 | **Necessary?** | PASS | Names must show where the transcript is read |
| 2 | **Beyond Local Maxima?** | PASS | Three options |
| 3 | **Sufficient?** | PASS | The meeting view, exports, the CLI, summary input, the first summary at stop and at import, meeting chat, and since round 4 citation popovers and the history SQL tool |
| 4 | **Fits Goal?** | PASS | Vectors stay local. The record is unchanged |
| 5 | **Open Horizons?** | PASS | A new reader joins through the same seam. Chat joined that way in round 3 |

**Checks Summary**: 5/5 PASS

---

### Implementation

**What changes**: A new core file for the layer, one store call in phase 1, and hunks where the transcript is read: `meeting-detail-view.swift`, `meeting-exporter.swift`, `meeting-markdown-auto-exporter.swift`, `muesli-cli.swift` and the regenerate summary calls in `muesli-controller.swift`. Round 3 adds `speaker-stop-naming.swift` for the first summary at stop and the import preview, `speaker-name-chat-input.swift` with a `speakerNames` field on the chat evidence, and `MuesliAudioTranscriptionPipeline.summaryTranscript` for `transcribe --summarize`. Tests: "Speaker stop naming" (7) and "Speaker name chat input" (4). Round 4 adds `speaker-name-citation-text.swift` with a hunk in `meeting-chat-citation-view.swift`, and `speaker-name-history-sql.swift` with a hunk in `chat-history-sql.swift`. Tests: "Speaker names in citations" and "Speaker names in history SQL". The stop path change is ADR-008.

**How to roll back**: Remove the hunks. The tables stay and nothing resolves names.
<!-- /ANCHOR:adr-002 -->

---

<!-- ANCHOR:adr-003 -->
## ADR-003: Voices Belong to the Existing People, One Stored Print per Meeting Speaker

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted. The operator's route answer in ADR-001 keeps it |
| **Date** | 2026-12-08 |
| **Deciders** | The planner |

---

### Context

The app already has `meeting_people` with identifiers, emails, merge with undo and a search index (`dictation-store.swift:334`, `database-schema.md:351`). Its id is text. #782 and #195 add a separate profile table. The research ranks a separate person store last.

### Constraints

- Merge and undo must carry voices along, as they carry identifiers and emails
- Clearing meetings clears people. It must clear voices too (`database-schema.md:384`)
- A meeting's samples are deleted with the meeting. There is no other retention time limit (ADR-004)

---

### Decision

**Summary**: A voice row points to `meeting_people.id`. Each meeting speaker gets one stored print, never averaged in place. Only a name the user confirmed teaches.

**Details**: Five call sites in `dictation-store.swift` (migration, delete, clear, merge, undo). Six tables, all local only: `meeting_speaker_voiceprints`, `meeting_speaker_assignments`, `meeting_speaker_rejections`, a merge journal `meeting_people_merge_speaker_rows` that mirrors the existing per-kind journals so undo restores voice ownership, since round 4 `meeting_speaker_dropped_names`, and since round 5 `meeting_people_merge_dropped_names`, which holds the dropped-name entries a merge moved. Every vector carries a model key, a dimension, an audio route and its speech seconds.

**Dropped names (round 4)**: `meeting_speaker_dropped_names` holds a meeting id, a person id and a time. It holds no vector and no label. A re-transcription records each confirmed person it dropped (ADR-007). The entry goes when the person is confirmed in that meeting again, when it is dismissed, when a later pass names or suggests the person, with its meeting on delete and with all others on clear. A merge moves it to the merge target and hides it while the target is already named in that meeting. A merge undo moves it back (ADR-007, Q026). Forget voice and forget all keep it.

**Confirmed samples (round 5)**: A capture and a backfill skip a label that already has a confirmed print, so neither stores a print nor proposes a name for it (Q033). Re-transcription keeps its own rule (ADR-007).

**Removing voices**: The operator answered "Rerun and remove" on 2026-12-08. Sample delete, forget voice and forget all rerun the matcher on the meetings with automatic names of that person. An automatic name that came from the deleted evidence is removed or re-matched. A confirmed or locked name stays in all three actions. Forget all keeps the merge journal rows of the confirmed names it keeps, so a later merge undo still finds them. The dialog texts say so.

**Round 6 (2026-12-08)**: Clearing a name stops the label's own print teaching, so a rerun does not put the name back. Last heard is the meeting date. A reject and a capture are one transaction each. Closing the backfill review sheet during a run cancels the run. Taken as recommended under the operator's overnight instruction.

**Round 7 (2026-12-09)**: A name confirmed after a people merge stays on the merged person when that merge is undone. The rest of the undo applies. Sample delete, forget voice, forget all and the matcher rerun run in one transaction (`SpeakerNameTransaction`). A failed rename rolls the removal back and the page says it failed. Tests: `SpeakerMergeConfirmUndoTests` and `SpeakerSampleRemovalAtomicTests`. Taken as recommended under the operator's overnight instruction.

---

### Alternatives Considered

| Option | Pros | Cons | Score |
|--------|------|------|-------|
| **Link to `meeting_people`** | One identity, existing merge, search and directory | Merge and clear need hunks in the store | 8/10 |
| Separate profile table (#782, #195) | No hunk in people code | Two identities for one person | 4/10 |
| One running average per person | Smallest | A wrong label stays mixed in | 3/10 |

**Why Chosen**: One identity per person, and a wrong sample can be deleted without trace.

---

### Consequences

**Positive**:
- The People page reuses names, merge and search

**Negative**:
- Hunks in `mergeMeetingPeople`, `undoMeetingPeopleMerge`, `deleteMeeting` and `clearMeetings`. Mitigation: each calls one function in a fork file
- Forget voice and forget all no longer clear every name of a person. A confirmed or locked name stays. The operator kept this wording on 2026-12-08 (Q016)
- Round 4 adds a fifth table to the delete, clear and merge paths, and round 5 a sixth. They need no new hunk in `dictation-store.swift`, because those paths loop the store's own table lists

**Risks**:

| Risk | Impact | Mitigation |
|------|--------|------------|
| A merge undo leaves a voice with the wrong person | H | The journal table and a merge, undo, merge test |
| An automatic name outlives the sample it came from | M | The matcher reruns on that person's automatic names after a delete or forget. Suites "Speaker sample removal" (7), "Speaker sample removal with voice memory off" (1) and "Speaker forget and merge" (1) |

---

### Five Checks Evaluation

| # | Check | Result | Evidence |
|---|-------|--------|----------|
| 1 | **Necessary?** | PASS | Voices need an owner |
| 2 | **Beyond Local Maxima?** | PASS | Three options |
| 3 | **Sufficient?** | PASS | Covers teach, suggest, merge, delete |
| 4 | **Fits Goal?** | PASS | Uses the people the app already has |
| 5 | **Open Horizons?** | PASS | Per-sample rows allow calibration later |

**Checks Summary**: 5/5 PASS

---

### Implementation

**What changes**: A new store extension file and four call sites in `dictation-store.swift`. Round 3 adds the matcher rerun after sample delete, forget voice and forget all, and keeps the merge journal rows of kept names in forget all. Round 4 adds `meeting_speaker_dropped_names` in the same store file and documents it in `database-schema.md`.

**How to roll back**: The tables are new. Dropping them leaves the people tables as they were.
<!-- /ANCHOR:adr-003 -->

---

<!-- ANCHOR:adr-004 -->
## ADR-004: Thresholds Are Settings, and Voice Memory, Automatic Naming and Live Names Default On

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted |
| **Date** | 2026-12-08 |
| **Deciders** | The operator for the defaults. The planner for the thresholds as settings |

The operator's answer of 2026-12-08: "Auto and live on".

---

### Context

No threshold was measured on this app's audio. Published values range from similarity 0.35 to 0.75 on other embedders. The fork's embedder is FluidAudio's 256-dimension WeSpeaker model. The operator wants voices remembered, names applied and live names shown from the first meeting, with the controls kept close at hand.

### Constraints

- No accuracy is claimed
- A wrong name is worse than `Speaker N`
- Every automatic behaviour has an off switch the operator can find at once

---

### Decision

**Summary**: `speakerVoiceMemoryEnabled`, `speakerAutoNamingEnabled` and `speakerLiveNamesEnabled` default to true. Floors, margin and speech minimums are config fields with placeholder defaults: suggest from similarity 0.50, name automatically from 0.60, margin 0.05, teach from 10 s of speech, suggest from 3 s.

**Details**: These controls stay:

- A score between the suggest floor and the automatic floor is only suggested. It is applied after a click
- A user choice is locked against every automatic pass. A rejection is remembered
- An automatically applied name never teaches. Only a name the user confirmed does
- A single sample can be deleted, a person's voice forgotten and all voices forgotten
- A meeting's samples are deleted with the meeting. There is no other retention time limit

The three switches are settings definitions with manual-only mutation, so voice commands cannot change them. They show in Settings, Meetings section, and the same three show on the People page header. The calibration readout stays on the People page. The thresholds have no Settings control in this build. The operator changes them in config after the measurement task.

---

### Alternatives Considered

| Option | Pros | Cons | Score |
|--------|------|------|-------|
| **Config fields, switches on, off switches in two places** | Works from the first meeting. Easy to tune and easy to turn off | Placeholder thresholds act before they are measured | 8/10 |
| Config fields, switches off until measured (this plan before the answer) | No automatic name before measurement | Nothing happens until switched on | 6/10 |
| Fixed constants (#782) | Simpler | A rebuild to tune | 5/10 |

**Why Chosen**: The operator chose the switches on. The thresholds stay settings because the values are guesses until measured.

---

### Consequences

**Positive**:
- Names appear from the first meeting after a person is named once
- The measurement can change values without code

**Negative**:
- A fresh install stores voices and may apply names before any threshold is measured. Mitigation: the floor plus the margin, locks, rejections, no teaching from automatic names, the calibration readout and the off switches

**Risks**:

| Risk | Impact | Mitigation |
|------|--------|------------|
| Placeholder thresholds name strangers | H | The automatic floor plus the margin, user locks, rejections, no teaching from automatic names, the calibration readout on the People page, the off switch in Settings and on the People page, and the measurement task |
| Voices are stored for people who never agreed | M | The voice memory switch in two places, forget a voice, forget all, and samples deleted with their meeting |

---

### Five Checks Evaluation

| # | Check | Result | Evidence |
|---|-------|--------|----------|
| 1 | **Necessary?** | PASS | Values are unmeasured and the operator set the defaults |
| 2 | **Beyond Local Maxima?** | PASS | Three options |
| 3 | **Sufficient?** | PASS | Every threshold is a field, every switch has two places |
| 4 | **Fits Goal?** | PASS | Suggest before apply below the automatic floor |
| 5 | **Open Horizons?** | PASS | Calibration from the user's own samples can follow |

**Checks Summary**: 5/5 PASS

---

### Implementation

**What changes**: Fields in `models.swift`, three definitions in `muesli-settings-definitions.swift`, three controls in `settings-view.swift`, and the same three on the People page header in phase 2.

**How to roll back**: Set the defaults to false, or remove the fields. Old configs still decode.
<!-- /ANCHOR:adr-004 -->

---

<!-- ANCHOR:adr-005 -->
## ADR-005: Live Names Come From the Existing System Chunks and Are Replaced at Stop

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted for planning |
| **Date** | 2026-12-08 |
| **Deciders** | The planner, within the operator's decision to include live names |

---

### Context

The fork already cuts system audio into chunks at speech boundaries and labels each `Others` (`meeting-session.swift:1326`). A chunk is 3 to 5 s, and a cut inside speech may wait 3 s more, so a chunk can reach 8 s (`streaming-vad-controller.swift:51`). The chunk file is deleted after transcription (`meeting-session.swift:1270`). #646 instead streams diarization per channel.

### Constraints

- No live diarization exists in the fork
- A provisional name must never reach the saved transcript

---

### Decision

**Summary**: Embed each system chunk once before its file is deleted, group chunks into in-meeting voices, match voices against stored people with the same matcher, and show the name as provisional. At stop the post-meeting pass replaces it.

**Details**: Provisional names live in memory, keyed by segment. The saved checkpoints keep `Others`. A diagnostic counts how many chunks span two diarized speakers once the meeting stops, which answers the research's open question on chunk purity.

**Failed embeddings**: The operator answered "Skip that chunk only" on 2026-12-08. One failed embedding skips only its chunk. Three failures in a row stop live names for the meeting. A success resets the count (`LiveEmbeddingFailureGate` in `live-speaker-naming.swift`).

---

### Alternatives Considered

| Option | Pros | Cons | Score |
|--------|------|------|-------|
| **Per-chunk embedding** | Plugs into existing chunks. Shipped elsewhere | A chunk may hold two voices | 7/10 |
| Streaming diarization (#646) | Cleaner speaker turns | Heavier during capture. Eleven thousand lines upstream | 4/10 |

**Why Chosen**: Smallest change on a path that already runs.

---

### Consequences

**Positive**:
- No new model during capture

**Negative**:
- A two-voice chunk gets one name. Mitigation: the name is provisional and the chunk-purity count is logged
- A run of failed embeddings costs up to three tries before live names stop. Mitigation: the count resets on a success, and three in a row stop live names for that meeting

**Risks**:

| Risk | Impact | Mitigation |
|------|--------|------------|
| Embedding during capture costs battery | M | The live names switch in Settings and on the People page, skipped under backlog, and a measurement task. On by default (ADR-004) |

---

### Five Checks Evaluation

| # | Check | Result | Evidence |
|---|-------|--------|----------|
| 1 | **Necessary?** | PASS | The operator asked for live names |
| 2 | **Beyond Local Maxima?** | PASS | Two options |
| 3 | **Sufficient?** | PASS | Names during the meeting, replaced after |
| 4 | **Fits Goal?** | PASS | Local only |
| 5 | **Open Horizons?** | PASS | The purity count can move it to rank 2 |

**Checks Summary**: 5/5 PASS

---

### Implementation

**What changes**: A pure grouper file, hunks in `meeting-session.swift`, `transcription-runtime.swift` and the live transcript view. Round 3 adds `LiveEmbeddingFailureGate` with four new tests in "Live speaker naming". The old test "one failed embedding turns live names off for the meeting" is retired because the operator's answer reverses it.

**How to roll back**: Switch off live names. The hunks do nothing when off.
<!-- /ANCHOR:adr-005 -->

---

<!-- ANCHOR:adr-006 -->
## ADR-006: Source Anchors the Plan Rests On

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted |
| **Date** | 2026-12-08 |
| **Deciders** | The planner |

---

### Context

The research cited fork lines from before the folder rename. Each claim the plan leans on was checked in the build worktree at `e5ec3d2`, and the SDK claims in FluidAudio 0.17.3 from the fork's test cache. `S` below is `muesli-app/native/muesli-native/sources`.

| Claim | Result | Where |
|-------|--------|-------|
| `RecordedAudioDiarizationSession` exists and resets speakers per job | Confirmed | `S/muesli-native-app/meeting-recording-transcriber.swift:177`, reset at `:186` |
| It drops embeddings from every segment | Confirmed | `meeting-recording-transcriber.swift:227`, `embedding: []` |
| Raw diarizer id to `Speaker N` map | Confirmed, private, line moved | `S/muesli-native-app/transcript-formatter.swift:80`, used at `:34` for `Local speaker` and `:50` for `Speaker` |
| System chunks of 3 to 5 s | Partly. Minimum 3 s, maximum 5 s, plus up to 3 s to finish speech, so up to 8 s | `S/muesli-native-app/streaming-vad-controller.swift:51-53`, `:64` |
| Each system chunk is labelled `Others` | Confirmed | `S/muesli-native-app/meeting-session.swift:1326` |
| The chunk file is deleted after transcription | Confirmed, new | `meeting-session.swift:1270` |
| Post-meeting diarization of system audio | Confirmed | `meeting-session.swift:947`, `S/muesli-native-app/transcription-runtime.swift:1661` and `:1667` |
| Microphone diarization into `Local speaker N` | Confirmed | `meeting-session.swift:956` |
| Imported audio is diarized on its own path | Confirmed, new | `S/muesli-native-app/audio-file-import-controller.swift:204` |
| Existing people model | Confirmed. `meeting_people.id` is text | `S/muesli-core/dictation-store.swift:334`, merge `:2096`, undo `:2137`, `deleteMeeting` `:3692`, `clearMeetings` `:3857`, `muesli-app/database-schema.md:351-359` |
| People with no visible meetings are hidden from the directory | Confirmed | `database-schema.md:389` |
| People directory lives inside Meetings | Confirmed | `S/muesli-native-app/meetings-view.swift:345`, type at `:1089` |
| `DashboardTab` | Confirmed, 12 cases, no people case | `S/muesli-native-app/app-state.swift:10`. Switched over in `dashboard-root-view.swift`, `feature-tour.swift`, `feature-tour-view.swift`, `sidebar-order.swift` |
| A new default tab appears in an old saved order | Confirmed | `S/muesli-native-app/sidebar-order.swift:17-21` |
| Kept recordings off by default | Confirmed | `S/muesli-native-app/models.swift:2351` |
| Kept recordings are a mix of both channels | Confirmed | `S/muesli-native-app/meeting-recording-writer.swift:292` |
| Re-transcription from a kept recording exists | Confirmed, new | `S/muesli-native-app/muesli-controller.swift:7101` |
| The view treats only generic labels as speakers | Confirmed, new | `S/muesli-native-app/meeting-detail-view.swift:2434` |
| `extractSpeakerEmbedding` returns a 256-dimension normalized vector | Confirmed in the SDK, never called by the fork | FluidAudio 0.17.3 `DiarizerManager.swift:92` |
| `initializeKnownSpeakers` exists | Confirmed in the SDK, not used | `DiarizerManager.swift:74` |
| Diarizer assigns at distance 0.84 | Not found. The fork builds `DiarizerManager()` with the default config, whose `clusteringThreshold` is 0.7, and `SpeakerManager` defaults to 0.65 | `transcription-runtime.swift:1318`, SDK `DiarizerTypes.swift:9`, `SpeakerManager.swift:46` |
| The SDK fills an embedding on every segment it returns | Confirmed | FluidAudio 0.17.3 `DiarizerManager.swift:521` |
| Segment speaker ids equal the session's speaker keys | Not confirmed | Becomes a test in phase 1, not an assumption |
| FluidAudio pin | 0.17.3. Upstream `main` is on 0.18.5 | `muesli-app/native/muesli-native/Package.swift:29` |
| `fork.sh` tests and builds from one shared cache | Confirmed | `scripts/fork.sh` configuration block, `TEST_FILTERS` at `:101` |

### Constraints

- A claim the source does not confirm is a test or a note, never a task

---

### Decision

**Summary**: The plan uses the confirmed anchors above. The two unconfirmed ones are a test (speaker ids) and a note (the 0.84 figure is not used).

**Details**: Line numbers are from `e5ec3d2`. The code convention phases in the main tree may move them before merge.

---

### Alternatives Considered

| Option | Pros | Cons | Score |
|--------|------|------|-------|
| **Check every anchor** | The plan rests on the current tree | Takes time | 9/10 |
| Trust the research | Fast | Paths and lines predate the rename | 2/10 |

**Why Chosen**: The rename moved every path.

---

### Consequences

**Positive**:
- Every task names a file that exists

**Negative**:
- Lines drift. Mitigation: tasks name functions as well as lines

**Risks**:

| Risk | Impact | Mitigation |
|------|--------|------------|
| A merge after the convention phases moves the hunks | M | Tasks name functions, and the merge reruns the gate |

---

### Five Checks Evaluation

| # | Check | Result | Evidence |
|---|-------|--------|----------|
| 1 | **Necessary?** | PASS | Paths changed |
| 2 | **Beyond Local Maxima?** | PASS | Two options |
| 3 | **Sufficient?** | PASS | Every anchor the plan uses |
| 4 | **Fits Goal?** | PASS | |
| 5 | **Open Horizons?** | PASS | |

**Checks Summary**: 5/5 PASS

---

### Implementation

**What changes**: Nothing in code. The phase plans cite these anchors.

**How to roll back**: Not applicable.
<!-- /ANCHOR:adr-006 -->

---

<!-- ANCHOR:adr-007 -->
## ADR-007: Re-transcription Re-matches by Voice, Never by Label

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted. The operator confirmed the rule on 2026-12-08 (Q017) |
| **Date** | 2026-12-08 |
| **Deciders** | The operator for the direction. The build for the rule |

The operator's answer of 2026-12-08: "Capture prints, re-match".

---

### Context

Re-transcription from a kept recording diarizes the meeting again and can number its speakers anew. Before round 3 it stored no prints, so the saved assignments kept pointing at labels that might now belong to another voice. A name kept by label could land on the wrong person.

### Constraints

- A user choice must survive an automatic pass, but only on the voice it was made for
- A rejection must keep following the voice it rejected
- A deleted teaching sample must never come back
- Voice memory off means no prints are kept

---

### Decision

**Summary**: Re-transcription captures prints with route `mixed` and re-matches every name by voice. No name is kept because its label stayed the same.

**Details**: A pure remap (`speaker-retranscription-remap.swift`) plans the rows and a store step (`speaker-retranscription-naming.swift`) writes them.

- Automatic names are recomputed
- A confirmed or locked name stays only on the new label whose print matches that same person at or above the automatic floor with the margin. Else it becomes a suggestion on the label the matcher suggests. Else it is dropped and counted in the log
- A rejection moves to every new label whose print matches the rejected print at the automatic floor. Else it is dropped
- A deleted teaching sample is never written back
- With voice memory off the meeting keeps no prints
- Rows are planned again from a fresh read after the save and replaced in one transaction
- An empty or failed diarization keeps the rows as they were
- Since round 4, a dropped confirmed name is recorded and shown in the meeting view under "Not matched after re-transcription", with reassign to a label and dismiss (Q017)
- Since round 4, the replace rewrites the meeting's merge journal keys in the same transaction. A key follows its person to the new label only when the old voice matches the new one at or above the suggest floor. Other keys are dropped. Rejection keys are always dropped, so a merge undo keeps the target's copied rejections on their new labels
- Since round 5 a merge undo moves a dropped-name entry back to the source person (Q026). The merge writes `meeting_people_merge_dropped_names` and the undo consumes it in the same transaction. Where the target had no entry of its own, the moved entry returns only while it still exists, so a dismissed or a confirmed one stays gone. Where the target had its own entry, the source gets its entry back whatever happened to the target's. That second case is the round 5 P2 review fix

**Round 6 (2026-12-08)**: A failed plan still clears the names. It lists the confirmed people it dropped as not matched. Taken as recommended under the operator's overnight instruction.

**Round 7 (2026-12-09)**: A re-transcription with no usable new label clears the names, lists the confirmed people it dropped and keeps the stored samples. Voice memory off still removes the prints at that re-transcription. Taken as recommended under the operator's overnight instruction.

---

### Alternatives Considered

| Option | Pros | Cons | Score |
|--------|------|------|-------|
| **Capture prints and re-match by voice** | A name follows its voice. Rejections follow too | A confirmed name whose voice is not found again is dropped | 8/10 |
| Drop all names of a re-transcribed meeting | Simple and never wrong | The operator names every speaker again | 4/10 |
| Keep names by label | No work | A renumbered speaker gets another person's name | 2/10 |

**Why Chosen**: The operator chose to capture prints and re-match. It is the only option that keeps names right when labels move.

---

### Consequences

**Positive**:
- A re-transcribed meeting keeps correct names without the operator's work
- Re-transcription stores prints, which phase 1 left out

**Negative**:
- A confirmed name whose voice is not found again is dropped. The log counts it, and since round 4 the meeting view lists it for reassign or dismiss
- Review finding P1-3, an older merge undo missing a re-transcribed meeting, is fixed in round 4 by rewriting the journal keys. A key whose voice drifts below the suggest floor is dropped, so the undo leaves that meeting's row on the merge target. That is the safe miss
- With voice memory off, a re-transcription removes the meeting's prints. Whether that is wanted is an open question in the parent `spec.md`

**Risks**:

| Risk | Impact | Mitigation |
|------|--------|------------|
| A confirmed name moves to the wrong voice | H | It stays only at or above the automatic floor with the margin, for that same person |
| A save races the re-plan | M | Rows are planned again from a fresh read after the save and replaced in one transaction |
| Diarization fails and wipes the names | M | An empty or failed diarization keeps the rows |

---

### Five Checks Evaluation

| # | Check | Result | Evidence |
|---|-------|--------|----------|
| 1 | **Necessary?** | PASS | Labels can be renumbered by a re-transcription |
| 2 | **Beyond Local Maxima?** | PASS | Three options |
| 3 | **Sufficient?** | PASS | Covers automatic names, confirmed names, rejections, deleted samples and voice memory off |
| 4 | **Fits Goal?** | PASS | A user choice wins only on its own voice |
| 5 | **Open Horizons?** | PASS | The journal rewrite of round 4 fixed P1-3 inside the same replace |

**Checks Summary**: 5/5 PASS

---

### Implementation

**What changes**: Re-transcription captures prints with route `mixed`. New files `speaker-retranscription-remap.swift` and `speaker-retranscription-naming.swift`. Tests: "Speaker retranscription remap" (11) and "Speaker retranscription naming" (8). Round 4 adds the dropped-name list in `meeting-dropped-speaker-names-view.swift` with a hunk in `meeting-detail-view.swift`, and the journal rewrite in the store. Tests: "Speaker dropped name record", "Speaker re-transcription records" and "Speaker merge undo after re-transcription". Round 5 adds the undo rule over `meeting_people_merge_dropped_names`. Tests: "Speaker merge undo of dropped names" (5).

**How to roll back**: Remove the capture call from the re-transcription path. Re-transcription then stores no prints and keeps its rows by label, as before round 3.

Round 4's dropped-name record and journal rewrite reverse with `scratch/checkpoints/round4-commit-2-dropped-names-merge-undo.patch`.
<!-- /ANCHOR:adr-007 -->

---

<!-- ANCHOR:adr-008 -->
## ADR-008: Speaker Rows Are Written Only After the Meeting Is Saved

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted. Confirmed by the operator on 2026-12-08 (Q024) |
| **Date** | 2026-12-08 |
| **Deciders** | The operator for the direction. The build for the design |

The operator's answer of 2026-12-08 to review finding P1-6: "Both next round". The operator item reads: a failed save leaves the speaker rows as they were.

---

### Context

Round 3 stored the prints and names at stop, so the first summary could read names (ADR-002). The stop step called the capture under the live meeting id before the meeting was saved. Review finding P1-6 showed two harms. A failed save of a resumed meeting restored the earlier transcript, but the new session's names stayed on its labels, so the earlier `Speaker 2` read as the new session's person. A failed new meeting that was kept as failed kept rows for a transcript that was never saved. A crash between stop and save left the same stray rows.

### Constraints

- The first summary at stop still waits for matching and carries names (Q010)
- The prints are stored once, never twice
- No vector leaves the store. The route prints already ride in memory on the session result
- The summary and the stored names must agree
- Upstream files get small hunks only (ADR-001)

---

### Decision

**Summary**: The stop step matches in memory and writes nothing. The save step stores the prints once, right after the meeting row is saved.

**Details**:

- The stop step computes the proposals the capture would store and projects them over the meeting's stored names. The first summary reads that projection
- Locked labels are skipped, as the capture skips them. A suggestion that replaces an applied unlocked name leaves the label generic, as the stored rows would
- The save step runs the capture only after `completeLiveMeeting` or `insertMeeting` succeeds. The session always passes the route prints to the save, so nothing is stored twice
- The resumed summary reads the same in-memory projection over the joined transcript
- The save matches before it inserts the prints, the order the projection uses. A new print can then no longer remove a confirmed sample before the match that sample decides (review fix P2-7)
- A resumed save keeps the new prints to the labels the new session's transcript shows, and resolves names on the joined transcript. A blank new session carries no prints (review fix P2-8)
- Voice memory off, no route prints or a store error keep the stored names, which a new meeting does not have

---

### Alternatives Considered

| Option | Pros | Cons |
|--------|------|------|
| **Match in memory at stop, store at the save** | Exact for every column. Safe on a crash or a kill. No restore code and no store change | Names reach the store at the save instead of at stop |
| Snapshot the rows before stop and restore them on failure | Keeps the round 3 write order | The store cannot restore assignment timestamps without a new method. A crash loses the snapshot. The restore can itself fail |
| Undo the stop's writes by batch id | One existing call | Wrong for this bug. The overwritten earlier rows carry the new batch id, so the undo deletes them instead of restoring them |

**Why Chosen**: It is the only option that leaves every row as it was after a failed save, a crash or a kill, without new restore code.

---

### Consequences

**Positive**:
- A failed save, a crash or a kill before the save leaves every speaker row of the meeting as it was
- The first summary still waits for matching and still carries names

**Negative**:
- Names appear in the store at the save, not at stop. If the app dies after the meeting row is saved and before the capture, the meeting has no speaker rows. Names are missing, never wrong. The backfill review can name it later when the audio was kept
- A sample edit made during the summary wait can make the stored names differ from the summary's
- The resumed summary projection has no test, because its function is private and calls the summary client
- On a successful resume, a new session's `Speaker 2` still renames the earlier session's unlocked `Speaker 2`. This predates round 4 and is an open question in the parent `spec.md`
- The save still overwrites a confirmed teaching sample on an unlocked label with an unconfirmed print. This predates round 4 and is an open question in the parent `spec.md`

**Risks**:

| Risk | Impact | Mitigation |
|------|--------|------------|
| The summary names one person and the stored row another | M | The projection and the save use the same transcript, the same prints and the same match order |
| A new-session voice lands on a label only the earlier session shows | M | The save keeps new prints to the labels the new session shows |
| A crash between the meeting save and the capture | L | Names are missing, never wrong |

---

### Five Checks Evaluation

| # | Check | Result | Evidence |
|---|-------|--------|----------|
| 1 | **Necessary?** | PASS | Review finding P1-6. The operator chose to build it |
| 2 | **Beyond Local Maxima?** | PASS | Three options |
| 3 | **Sufficient?** | PASS | Covers a failed new save, a failed resumed save and a crash before the save |
| 4 | **Fits Goal?** | PASS | The first summary keeps its names. No vector leaves the store |
| 5 | **Open Horizons?** | PASS | The resume label overlap can be fixed on its own later |

**Checks Summary**: 5/5 PASS

---

### Implementation

**What changes**: `speaker-identity-capture.swift` splits the store-and-match step into two helpers that write nothing, and matches before it inserts. `speaker-stop-naming.swift` names in memory and stores nothing. `meeting-session.swift` always passes the route prints to the save. `muesli-controller.swift` reads the resumed names from the projection and keeps new prints to the new session's labels. Tests: the new suite "Speaker stop save failure" and changed tests in "Speaker stop naming". The test "the summary input carries a name applied at stop" is retired, because the stop step applies nothing now.

**How to roll back**: Reverse `scratch/checkpoints/round4-commit-1-stop-save.patch`. Its source and test files are in none of the other three round 4 commits. The stop step then stores at stop again, as in round 3.
<!-- /ANCHOR:adr-008 -->

---

<!-- ANCHOR:adr-009 -->
## ADR-009: A Resumed Session Never Shares a Speaker Label Without a Voice Match

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted. Confirmed as recommended on 2026-12-08 under the operator's overnight instruction |
| **Date** | 2026-12-08 |
| **Deciders** | The operator for the direction. The build for the rule |

The operator's answer of 2026-12-08 (Q025): "Own item next round". The item is the resume label overlap that the round 4 report asked about.

---

### Context

A resumed meeting joins a new session's transcript to the earlier transcript. Each session numbers its speakers from one, so a new `Speaker 2` can meet an earlier `Speaker 2`. Before round 5 the save kept the new label, so an unlocked name stored on the earlier label applied to the new session's voice. Q025 made the overlap its own item.

### Constraints

- The saved transcript keeps its labels (ADR-002)
- A name follows its voice, never its label (ADR-007)
- Voice memory off means no voices are compared
- A name the operator confirmed must not move to another voice
- Upstream files get small hunks only (ADR-001)

---

### Decision

**Summary**: A new session's `Speaker N` or `Local speaker N` takes an earlier label only when its print matches that label's stored print. Every other new label takes the next number no earlier session uses.

**Details**:

- A new label takes an earlier label only when its print matches that label's stored print at the automatic floor with the margin, and both prints carry at least the suggest minimum of speech
- One earlier label serves one new label, the closest voice first
- Every other new label takes the next number no earlier session uses. Earlier transcript labels and the stored print, assignment and rejection labels all count as used
- With voice memory off no voices are compared, so every colliding label is renumbered
- A prefix the earlier meeting never numbered is left alone
- The rule lives in a new file, `speaker-resume-labels.swift`. `mergedResumeResult` in `muesli-controller.swift` calls it before the two transcripts are joined
- `SpeakerRoutePrints` in `speaker-identity-capture.swift` carries `relabels`, and `labelMap` applies them, so the stored prints follow the renumbered lines

---

### Alternatives Considered

| Option | Pros | Cons |
|--------|------|------|
| **Match voices before the join and renumber the rest** | No transcript edit. A label is shared only by the same voice. The prints follow the new numbers | An unmatched voice is renumbered, so one person can show as two numbers |
| Keep the labels and lock a name per session | No renumbering, and a resumed meeting keeps its labels | A name would need per-line storage, which the read-time layer does not have (ADR-002) |
| Rewrite the earlier session's labels | One numbering across the joined transcript | Rewrites saved text, which ADR-002 rules out |
| Compare no voices and always renumber | Simple, and no voice data is read | The same person always shows twice, once per session |

**Why Chosen**: It is the only option that shares a label only on a voice match and leaves the saved transcript unchanged.

---

### Consequences

**Positive**:
- The new session's `Speaker 2` no longer takes the earlier session's label and name without a voice match
- A voice that does match keeps its earlier label and its name across the resume

**Negative**:
- A person whose voice is not matched shows under a new number after a resume. With voice memory off that holds for every colliding label
- The one-line call inside the private `mergedResumeResult` has no test

**Risks**:

| Risk | Impact | Mitigation |
|------|--------|------------|
| Two voices end up under one label | H | A label is shared only at the automatic floor with the margin, with one earlier label per new label |
| A renumbered line keeps a print for its old label | M | `SpeakerRoutePrints` carries `relabels` and `labelMap` applies them |

---

### Five Checks Evaluation

| # | Check | Result | Evidence |
|---|-------|--------|----------|
| 1 | **Necessary?** | PASS | The operator made the resume overlap its own item (Q025) |
| 2 | **Beyond Local Maxima?** | PASS | Four options |
| 3 | **Sufficient?** | PASS | Covers a matched voice, an unmatched voice, voice memory off and an unnumbered earlier transcript |
| 4 | **Fits Goal?** | PASS | A label is shared only on a voice match. Nothing is rewritten |
| 5 | **Open Horizons?** | PASS | The rule sits in one file on the resume path |

**Checks Summary**: 5/5 PASS

---

### Implementation

**What changes**: A new file `speaker-resume-labels.swift`, one call in `mergedResumeResult` in `muesli-controller.swift`, and `relabels` on `SpeakerRoutePrints` in `speaker-identity-capture.swift`. Tests: the new suite "Speaker resume labels" (4).

**How to roll back**: Remove the call. The join then keeps the new session's labels, as before round 5.
<!-- /ANCHOR:adr-009 -->

---

<!-- ANCHOR:adr-010 -->
## ADR-010: The Last Older Meetings Review Stays Undoable After Its Sheet Closes

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted. The operator answered on 2026-12-09 (Q44): "Keep Undo reachable" |
| **Date** | 2026-12-09 |
| **Deciders** | The operator for the direction. The build for the design |

---

### Context

A finished older meetings review keeps its suggestions and its names in the store until the user undoes the whole pass. The only Undo button lived in the review sheet, and the sheet's model held the report and the decisions. Closing the sheet dropped both, so the names the review wrote could no longer be undone as one review.

### Constraints

- The existing undo removes one batch and the rejections the pass recorded, in one transaction. It needs the batch id and the list of rejected suggestions
- A rejection row carries no batch id, so the decisions have to be remembered
- No new table or column. No voice data may leave the store

---

### Decision

**Summary**: The report and the decisions of the last finished review are kept in memory, one per database, after the sheet closes. The People page offers "Undo last review" beside "Review older meetings" while one is kept.

**Details**:

- `SpeakerBackfillLastReviews` (in `speaker-backfill-review-view.swift`) holds one entry per database: the report and the decisions. The review model files the entry when a pass finishes and files it again after each decision the store took. A newer finished pass replaces the entry. A cancelled or failed pass leaves an older entry alone
- The sheet's own undo and the page's undo share one write, `undoWrite`, which is the existing batch undo with its rejections. A successful undo clears the entry. A failed undo keeps it and the page says so
- The page row reads the registry, so it appears when a review finishes and goes away when the review is undone
- Closing the sheet never clears a finished review. The entry lives until the app quits, which matches how long the report lived before

---

### Alternatives Considered

| Option | Pros | Cons |
|--------|------|------|
| **Keep the last review in memory and offer Undo on the People page** | No storage change. The existing undo is reused as it is | Quitting the app ends the chance to undo |
| Keep the finished state in the sheet when it reopens | The undo stays where it was | A reopened sheet could not start a new review without first undoing the old one |
| Store the decisions in a new table | The undo survives a quit | A new table and a migration for a rarely used undo |
| Derive the undo from the batch id in the store | No memory needed | The rejections carry no batch id, so they could not be undone |

**Why Chosen**: It is the smallest design that fits the existing undo, and it needs no migration.

---

### Consequences

**Positive**:
- Closing the sheet no longer ends the chance to undo a review

**Negative**:
- Only the newest review is undoable, and a quit ends it. A newer finished review leaves the older review's rows in the store with no undo

**Risks**:

| Risk | Impact | Mitigation |
|------|--------|------------|
| The page offers an undo for a review whose rows were already removed | L | An undo of an absent batch deletes nothing, and the entry is cleared by a successful undo |

---

### Implementation

**What changes**: `speaker-backfill-review-view.swift` gains the registry and the shared write. `people-view.swift` gains the row. Tests: the new suite "The last older-meetings review stays undoable after its sheet closes".

**How to roll back**: Remove the registry and the row. The undo then lives in the sheet only, as before.
<!-- /ANCHOR:adr-010 -->

---

<!-- ANCHOR:operator-decisions -->
## Operator Decisions

| ID | Decided | Why | Supersedes | Carried by |
|----|---------|-----|------------|------------|
| Q001 | The first speaker build covers all three parts, live provisional names included. | Not stated. | None | spec.md |
| Q002 | Re-read upstream's speaker work (#638, #642, #644, #648) before planning. | Not stated. | None | ADR-001 |
| Q003 | The fork builds its own speaker design and code, with upstream as inspiration only. | Not stated. | None | ADR-001 |
| Q004 | The operator deferred the names question until the route question was settled. | Not stated. | None | ADR-002 |
| Q005 | The operator deferred the defaults question until the route question was settled. | Not stated. | None | ADR-004 |
| Q006 | The build runs at most 4 workers on go, with the overflow on vibe. | Not stated. | None | spec.md |
| Q007 | Confirmed speaker names show on every surface, resolved at read time. | Not stated. | None | ADR-002 |
| Q008 | Voice memory, automatic naming and live names default on. | Not stated. | None | ADR-004 |
| Q009 | The four stage 2 commits land on the local worktree branch only, not pushed. | Not stated. | None | spec.md |
| Q010 | The first summary at meeting stop waits for speaker matching. | Not stated. | None | ADR-002 |
| Q011 | Deleting a voice sample reruns the matcher and removes automatic names it backed. | Not stated. | None | ADR-003 |
| Q012 | Re-transcription captures prints and re-matches by voice. | Not stated. | None | ADR-007 |
| Q013 | Meeting chat prompts read the transcript through the name layer, names only. | Not stated. | None | ADR-002 |
| Q014 | One failed live embedding skips that chunk only. | Not stated. | None | ADR-005 |
| Q015 | Fix the headless WindowAppearanceTests crash in a separate change so the suite joins the gate. | Not stated. | None | 002-people-page-and-assignment |
| Q016 | Sample delete, forget voice and forget all keep names a user confirmed. | Not stated. | None | ADR-003 |
| Q017 | Confirm the re-transcription rule, and show dropped confirmed names in the meeting view next round. | Not stated. | None | ADR-007 |
| Q018 | Chat citations and the chat SQL tool resolve speaker names at read time too, next round. | Not stated. | None | ADR-002 |
| Q019 | A re-transcription with voice memory off removes that meeting prints. | Not stated. | None | ADR-007 |
| Q020 | Rejections follow the voice to every matching new label on re-transcription. | Not stated. | None | ADR-007 |
| Q021 | Backfill Start waits for the cancelled run undo next round, and an empty live embedding stays neutral with one log line. | Not stated. | None | ADR-005 |
| Q022 | Build P1-3 (merge undo after re-transcription) and P1-6 (names stored before a failed save) next round. | Not stated. | None | ADR-007 |
| Q023 | Speaker round 4 runs now, alongside phase 023. | Not stated. | None | 002-people-page-and-assignment |
| Q024 | ADR-008 is confirmed: speaker rows are written only after the meeting is saved. | Not stated. | None | ADR-008 |
| Q025 | The resume label overlap becomes its own item next round. | Not stated. | None | 002-people-page-and-assignment |
| Q026 | A merge undo moves a dropped-name entry back to the source person, next round. | Not stated. | None | ADR-007 |
| Q027 | Forgetting voices keeps dropped-name entries. | Not stated. | None | ADR-007 |
| Q028 | A merge undo after a re-transcription keeps the target's copied rejections. | Not stated. | None | ADR-007 |
| Q029 | The dropped-name label picker offers unnamed labels only, next round. | Not stated. | None | 002-people-page-and-assignment |
| Q030 | A dropped-name entry stays hidden when the merged person is already named in the meeting. | Not stated. | None | ADR-007 |
| Q031 | The citation source previews, the Referenced passage banner and chat export Sources show names too, next round. | Not stated. | None | ADR-002 |
| Q032 | The history SQL tool may name notes lines that start with a speaker label. | Not stated. | None | ADR-002 |
| Q033 | Capture skips a label whose print is confirmed, next round. | Not stated. | None | ADR-003 |
| Q034 | Round 4 lands as four local commits, not pushed. | Not stated. | None | spec.md |
| Q035 | The speaker picker render test retries one odd picture and saves the pictures when none repeat. | Not stated. | None | 002-people-page-and-assignment |

**Taken as recommended overnight (round 6)**

- ADR-009 (resume label rule) confirmed, also with voice memory off, taken as recommended under the operator's overnight instruction.
- A confirmed label stays fully skipped by capture, taken as recommended under the operator's overnight instruction.
- The two merge undo cases for dropped names confirmed, taken as recommended under the operator's overnight instruction.
- An open sources list refreshes on a rename, taken as recommended under the operator's overnight instruction.
- A resumed stop with no new speech sends no summary request and keeps the earlier notes, taken as recommended under the operator's overnight instruction.
- A failed re-transcription plan still clears names and lists confirmed people as not matched, taken as recommended under the operator's overnight instruction.
- "Clear name" also stops the label's own print teaching, taken as recommended under the operator's overnight instruction.
- "Last heard" means the meeting date, taken as recommended under the operator's overnight instruction.
- Closing the backfill sheet during a run cancels and undoes it, taken as recommended under the operator's overnight instruction.

**Taken as recommended overnight (round 7)**

- A confirmation after a merge wins over that merge's undo, taken as recommended under the operator's overnight instruction.
- A failed rename rolls a sample delete or a forget back, and the page says it failed, taken as recommended under the operator's overnight instruction.
- A contact whose only name is an address shows as "Speaker N" everywhere transcript text is built, live names included. The review sheet and People page keep the address, taken as recommended under the operator's overnight instruction.
- A re-transcription with no usable new label clears names, lists confirmed people and keeps samples, taken as recommended under the operator's overnight instruction.
- People page sidebar symbol changed to person.text.rectangle, because Meetings already draws person.wave.2, taken as recommended under the operator's overnight instruction.

**Taken as recommended (round 8)**

- The undo of the last older meetings review lives on the People page and keeps only the newest review, in memory, taken as recommended because the operator named the goal and left the design open (Q44).
- The participants handler of the meeting view keeps reloading on every meeting's change, because a person's name is one shared row and a rename in another meeting changes the names shown here.
- The dead `SpeakerNameCitationText.displayedExcerpt` and its five tests stay, because the round 8 gate keeps every earlier test name.
- The `.receive(on: DispatchQueue.main)` hop on the two meeting view handlers stays although a hosted run showed SwiftUI already delivers on the main thread, because it makes that guarantee explicit.
<!-- /ANCHOR:operator-decisions -->

---

<!-- ANCHOR:operator-answers-verbatim -->
## Appendix: Verbatim Operator Answers

Each appendix item uses the same id as its operator decision. The options are included so the record preserves the full offered choice set.

### Q001
<!-- source: claude:886692ef-e825-4b8c-9494-c0f0eaae5510:toolu_019byYFnamDCmYd9KMyuNvzM:2 -->

Question:
```text
What does the first build cover?
```

Options:
```text
Assignment + People page (Recommended)
All three incl. live
People page only
```

Answer:
```text
All three incl. live
```

### Q002
<!-- source: claude:886692ef-e825-4b8c-9494-c0f0eaae5510:toolu_019byYFnamDCmYd9KMyuNvzM:3 -->

Question:
```text
Upstream Muesli is building speaker identity (#638, open PRs #642, #644, #648), and the research didn't cover it. How should the plan treat upstream?
```

Options:
```text
Re-read upstream first (Recommended)
Own model, ignore upstream
```

Answer:
```text
Re-read upstream first (Recommended)
```

### Q003
<!-- source: claude:886692ef-e825-4b8c-9494-c0f0eaae5510:toolu_01ABVyDHP83rJcuRVHczqjBF:0 -->

Question:
```text
Speaker build route. Upstream's speaker stack is 9 draft PRs (#639 to #648, about 13,000 lines, idle since 2026-10-20). Their voiceprint PR #782 closed unmerged on 2026-12-01. The plan recommends option C: build the fork's own model on upstream's shapes (per-meeting speaker keys, names as overrides, nothing in iCloud), taking #782's matcher method under its MIT notice. All logic goes in new fork files, with small hunks in about 15 upstream files. Which route?
```

Options:
```text
C) Own model, upstream shapes (Recommended)
A) Port upstream stack
B) Wait for upstream
D) Port #782 whole
```

Answer:
```text
we have to assume we can do it better, take inspriation butr we have unique implementation
```

### Q004
<!-- source: claude:886692ef-e825-4b8c-9494-c0f0eaae5510:toolu_01ABVyDHP83rJcuRVHczqjBF:1 -->

Question:
```text
Confirmed speaker names: the plan shows them as an overlay in the app only. The saved transcript, exports, CLI and summaries keep 'Speaker N'. Should a confirmed name be written into the transcript, so recaps and the library skill see it?
```

Options:
```text
Overlay now, write-in later (Recommended)
Write into the transcript
Overlay only, never
```

Answer:
```text
check question 1 answer first
```

### Q005
<!-- source: claude:886692ef-e825-4b8c-9494-c0f0eaae5510:toolu_01ABVyDHP83rJcuRVHczqjBF:2 -->

Question:
```text
Voiceprint safety defaults. Planned: voice memory is off until you switch it on, a meeting's voice samples are deleted with the meeting, automatic naming always suggests first and is off, and live names are off until the cost on a long call is measured. Accept these?
```

Options:
```text
Accept planned defaults (Recommended)
Planned + retention limit
Auto and live on
```

Answer:
```text
check question 1 first
```

### Q006
<!-- source: claude:886692ef-e825-4b8c-9494-c0f0eaae5510:toolu_01ABVyDHP83rJcuRVHczqjBF:3 -->

Question:
```text
Parallelism for the build. DeepSeek on go hit 429 rate limits at 20 parallel workers today. About 4 at once is what its quota carries, and the catalog's independent read is using go right now. The plan has 20 slices in 7 waves of 2 to 6 slices each. How wide should stage 2 run?
```

Options:
```text
go ~4 + vibe overflow (Recommended)
DeepSeek only, ~4
Wait for the catalog read
```

Answer:
```text
go ~4 + vibe overflow (Recommended)
```

### Q007
<!-- source: claude:886692ef-e825-4b8c-9494-c0f0eaae5510:toolu_01WW4SMNtf28YSgqvVq71nio:0 -->

Question:
```text
With our own implementation, the names question gets a better option than upstream offers. Where should confirmed speaker names show?
```

Options:
```text
Everywhere, at read time (Recommended)
Write into the transcript
App overlay only
```

Answer:
```text
Everywhere, at read time (Recommended)
```

### Q008
<!-- source: claude:886692ef-e825-4b8c-9494-c0f0eaae5510:toolu_01WW4SMNtf28YSgqvVq71nio:1 -->

Question:
```text
Voiceprint safety defaults, now that it's our own design: voice memory off until you switch it on, a meeting's voice samples deleted with the meeting, automatic naming suggest-first and off, and live names off until the cost on a long call is measured. Which set?
```

Options:
```text
Planned + retention limit (Recommended)
Planned defaults only
Auto and live on
```

Answer:
```text
Auto and live on
```

### Q009
<!-- source: claude:886692ef-e825-4b8c-9494-c0f0eaae5510:toolu_01NZ6fbjM4t8VGs54DbSxFLj:0 -->

Question:
```text
The speaker build is verified: 1117 tests in 65 suites pass (I reran the gate), violations=0, no private data, 64 files. The plan is 4 commits on the worktree branch: phase 1 (store and matcher), phase 2 (name layer and People page), phase 3 (live names), then the review fixes. How should they land?
```

Options:
```text
All 4, local branch only (Recommended)
All 4 and push the branch
Hold until lane checks
```

Answer:
```text
All 4, local branch only (Recommended)
```

### Q010
<!-- source: claude:886692ef-e825-4b8c-9494-c0f0eaae5510:toolu_01NZ6fbjM4t8VGs54DbSxFLj:1 -->

Question:
```text
The first summary at the end of a meeting keeps 'Speaker N', because matching runs after the summary starts. Should the summary wait for matching so it carries names?
```

Options:
```text
Wait for matching (Recommended)
Keep as built
```

Answer:
```text
Wait for matching (Recommended)
```

### Q011
<!-- source: claude:886692ef-e825-4b8c-9494-c0f0eaae5510:toolu_01NZ6fbjM4t8VGs54DbSxFLj:2 -->

Question:
```text
When you delete a voice sample, names that were applied automatically from that sample stay on past meetings. Should deleting a sample rerun the matcher and remove those names?
```

Options:
```text
Rerun and remove (Recommended)
Keep names
```

Answer:
```text
Rerun and remove (Recommended)
```

### Q012
<!-- source: claude:886692ef-e825-4b8c-9494-c0f0eaae5510:toolu_01NZ6fbjM4t8VGs54DbSxFLj:3 -->

Question:
```text
Re-transcribing a meeting can renumber its speakers, so saved names may land on the wrong person. How should re-transcription treat names?
```

Options:
```text
Capture prints, re-match (Recommended)
Clear names
```

Answer:
```text
Capture prints, re-match (Recommended)
```

### Q013
<!-- source: claude:886692ef-e825-4b8c-9494-c0f0eaae5510:toolu_018VrjepyUasT1bjnMz5peae:0 -->

Question:
```text
Meeting chat prompts don't use the speaker name layer yet: they weren't in your list. Should the meeting chat see confirmed names too?
```

Options:
```text
Yes, chat uses names (Recommended)
No
```

Answer:
```text
Yes, chat uses names (Recommended)
```

### Q014
<!-- source: claude:886692ef-e825-4b8c-9494-c0f0eaae5510:toolu_018VrjepyUasT1bjnMz5peae:1 -->

Question:
```text
If one live embedding fails during a meeting, the build turns live names off for the rest of that meeting. The plan said to drop only that chunk's name. Which?
```

Options:
```text
Skip that chunk only (Recommended)
Stop for the meeting
```

Answer:
```text
Skip that chunk only (Recommended)
```

### Q015
<!-- source: claude:886692ef-e825-4b8c-9494-c0f0eaae5510:toolu_018VrjepyUasT1bjnMz5peae:2 -->

Question:
```text
WindowAppearanceTests crashes headless, even on the clean base before this build, so it was never in the gate, and the new People page has no render test. Fix that suite in a separate change so it can join the gate?
```

Options:
```text
Yes, separate change (Recommended)
No
```

Answer:
```text
Yes, separate change (Recommended)
```

### Q016
<!-- source: claude:0207b86a-a9f1-4645-83d1-aad41cf0211e:toolu_01JoVYroeZ7cxMNhsAQ8B2VU:1 -->

Question:
```text
Forget voice and forget all used to delete confirmed names. Round 3 read your "Rerun and remove" answer as keeping confirmed names in all three delete actions, and changed both dialog texts. Keep that?
```

Options:
```text
Keep confirmed names (Recommended)
Forget deletes them again
```

Answer:
```text
Keep confirmed names (Recommended)
```

### Q017
<!-- source: claude:0207b86a-a9f1-4645-83d1-aad41cf0211e:toolu_01JoVYroeZ7cxMNhsAQ8B2VU:2 -->

Question:
```text
Re-transcription rule round 3 built: a confirmed name stays only on the new speaker whose voice matches that person, otherwise it becomes a suggestion, otherwise it is dropped and only logged. Confirm it, and should a dropped confirmed name be shown to you?
```

Options:
```text
Confirm, and show dropped names (Recommended)
Confirm, log only
Clear names instead
```

Answer:
```text
Confirm, and show dropped names (Recommended)
```

### Q018
<!-- source: claude:0207b86a-a9f1-4645-83d1-aad41cf0211e:toolu_01JoVYroeZ7cxMNhsAQ8B2VU:3 -->

Question:
```text
Meeting chat prompts now see names. Citation popovers and the general chat SQL tool still show 'Speaker N'. Should they use names too, in line with your "Everywhere, at read time"?
```

Options:
```text
Yes, names there too (Recommended)
No, prompt only
```

Answer:
```text
Yes, names there too (Recommended)
```

### Q019
<!-- source: claude:0207b86a-a9f1-4645-83d1-aad41cf0211e:toolu_01Skw7CHVR8EvPeomqdWM5cF:0 -->

Question:
```text
When a meeting is re-transcribed with voice memory off, round 3 removes that meeting's voice prints, so a later confirm can't teach one person's voice as another. That also removes the meeting's teaching samples. Keep it?
```

Options:
```text
Keep removing prints (Recommended)
Leave the rows untouched
```

Answer:
```text
Keep removing prints (Recommended)
```

### Q020
<!-- source: claude:0207b86a-a9f1-4645-83d1-aad41cf0211e:toolu_01Skw7CHVR8EvPeomqdWM5cF:1 -->

Question:
```text
On re-transcription, a rejection ("this is not person X") now follows the voice to every new speaker that matches the rejected print. Keep that, or drop all rejections of a re-transcribed meeting?
```

Options:
```text
Rejections follow the voice (Recommended)
Drop them
```

Answer:
```text
Rejections follow the voice (Recommended)
```

### Q021
<!-- source: claude:0207b86a-a9f1-4645-83d1-aad41cf0211e:toolu_01Skw7CHVR8EvPeomqdWM5cF:2 -->

Question:
```text
Two small choices from round 3. Select each one you accept as written. An unselected one gets changed next round.
```

Options:
```text
Backfill Start waits for undo
Empty embedding is neutral
```

Answer:
```text
Backfill Start waits for undo, Empty embedding is neutral
```

### Q022
<!-- source: claude:0207b86a-a9f1-4645-83d1-aad41cf0211e:toolu_01Skw7CHVR8EvPeomqdWM5cF:3 -->

Question:
```text
Two confirmed review issues are still open: P1-3 (undoing a merge made before a re-transcription misses that meeting's new rows) and P1-6 (stop stores names before the save, so if saving a resumed meeting fails, the restored transcript can show the new names). Build them next round?
```

Options:
```text
Both next round (Recommended)
P1-3 only
Later
```

Answer:
```text
Both next round (Recommended)
```

### Q023
<!-- source: claude:0207b86a-a9f1-4645-83d1-aad41cf0211e:toolu_01MyFJXVPT6VpSirqGyiLFG7:0 -->

Question:
```text
Speaker round 3 is committed locally (bd96de4, cd44b05, b974ffe, not pushed). Round 4 from your answers covers: showing dropped confirmed names, names in chat citations and the SQL tool, Backfill Start waiting for the undo, and P1-3 and P1-6. Start round 4 now as a headless run in the worktree, alongside phase 023?
```

Options:
```text
Start round 4 now (Recommended)
After phase 023
After your lane checks
```

Answer:
```text
Start round 4 now (Recommended)
```

### Q024
<!-- source: claude:c2a0d5b8-6ca1-43b3-9270-872970d69744:toolu_016qpLosz69VFQfzpYXskaz9:0 -->

Question:
```text
Speaker round 4, ADR-008: the stop step now names the first summary in memory and writes nothing, and the save stores the voice prints once, right after the meeting row is saved. A failed save or a crash leaves every speaker row as it was. Confirm this design?
```

Options:
```text
Confirm (Recommended)
Revisit
```

Answer:
```text
Confirm (Recommended)
```

### Q025
<!-- source: claude:c2a0d5b8-6ca1-43b3-9270-872970d69744:toolu_016qpLosz69VFQfzpYXskaz9:1 -->

Question:
```text
Speaker round 4, resume label overlap: when a resumed meeting saves, the new session's 'Speaker 2' still renames the earlier session's unlocked 'Speaker 2', which can be a different person. This is older than round 4. Make it its own item?
```

Options:
```text
Own item next round (Recommended)
Leave as is
```

Answer:
```text
Own item next round (Recommended)
```

### Q026
<!-- source: claude:c2a0d5b8-6ca1-43b3-9270-872970d69744:toolu_016qpLosz69VFQfzpYXskaz9:2 -->

Question:
```text
Speaker round 4, dropped names and merge undo: a merge moves a 'Not matched after re-transcription' entry to the merged person. Undoing that merge does not move the entry back today. Should it?
```

Options:
```text
Move it back (Recommended)
Leave it on the merged person
```

Answer:
```text
Move it back (Recommended)
```

### Q027
<!-- source: claude:c2a0d5b8-6ca1-43b3-9270-872970d69744:toolu_016qpLosz69VFQfzpYXskaz9:3 -->

Question:
```text
Speaker round 4, forget voices: forgetting one person's voices, or all voices, keeps their 'Not matched after re-transcription' entries. An entry holds a person id and a time, no voice data. Keep them or clear them?
```

Options:
```text
Keep them (Recommended)
Clear them
```

Answer:
```text
Keep them (Recommended)
```

### Q028
<!-- source: claude:c2a0d5b8-6ca1-43b3-9270-872970d69744:toolu_013uR7kd9tPVRD1SisNGg8qN:0 -->

Question:
```text
Speaker round 4, rejections after a merge undo: after a re-transcription, undoing a merge keeps the target's copied 'not this person' rejections on their new labels. That is the safe side. Should they follow the voice back to the source person instead?
```

Options:
```text
Keep the safe side (Recommended)
Follow the voice back
```

Answer:
```text
Keep the safe side (Recommended)
```

### Q029
<!-- source: claude:c2a0d5b8-6ca1-43b3-9270-872970d69744:toolu_013uR7kd9tPVRD1SisNGg8qN:1 -->

Question:
```text
Speaker round 4, 'Assign to…' menu on a dropped name: it offers every numbered label, including labels that already carry a name, and picking a named one overwrites it the way 'Who is this' does. Offer unnamed labels only?
```

Options:
```text
Unnamed labels only (Recommended)
Keep every label
```

Answer:
```text
Unnamed labels only (Recommended)
```

### Q030
<!-- source: claude:c2a0d5b8-6ca1-43b3-9270-872970d69744:toolu_013uR7kd9tPVRD1SisNGg8qN:2 -->

Question:
```text
Speaker round 4, merge onto a person already named in the meeting: the moved 'Not matched' entry is hidden, because that person already has a label there. Keep it hidden, or delete it?
```

Options:
```text
Keep it hidden (Recommended)
Delete it
```

Answer:
```text
Keep it hidden (Recommended)
```

### Q031
<!-- source: claude:c2a0d5b8-6ca1-43b3-9270-872970d69744:toolu_013uR7kd9tPVRD1SisNGg8qN:3 -->

Question:
```text
Speaker round 4, other citation surfaces: the chat sources list previews, the 'Referenced passage' banner and a chat export's Sources still show 'Speaker N'. Show names there too, with the same rule as the popover (names only while the excerpt is still in the current transcript)?
```

Options:
```text
Names there too (Recommended)
Leave them generic
```

Answer:
```text
Names there too (Recommended)
```

### Q032
<!-- source: claude:c2a0d5b8-6ca1-43b3-9270-872970d69744:toolu_011tDunHBgCuEb2QVpsKPDHf:0 -->

Question:
```text
Speaker round 4, history SQL tool: it names every line of meeting text that starts with a speaker label, so a notes line that starts with 'Speaker 2:' gets the name too. Fine?
```

Options:
```text
Fine (Recommended)
Transcript lines only
```

Answer:
```text
Fine (Recommended)
```

### Q033
<!-- source: claude:c2a0d5b8-6ca1-43b3-9270-872970d69744:toolu_011tDunHBgCuEb2QVpsKPDHf:1 -->

Question:
```text
Speaker round 4, confirmed samples: a later capture can overwrite a confirmed teaching sample on a label that is not locked. Should capture skip a label whose voice print is confirmed?
```

Options:
```text
Skip confirmed (Recommended)
Allow overwrite
```

Answer:
```text
Skip confirmed (Recommended)
```

### Q034
<!-- source: claude:c2a0d5b8-6ca1-43b3-9270-872970d69744:toolu_011tDunHBgCuEb2QVpsKPDHf:2 -->

Question:
```text
Speaker round 4, commits: all checks are green on my rerun (patches rebuild the worktree with 0 differing files, 1234 tests in 83 suites passed, convention check 0 violations, only the retired test name missing). May I make the four local commits from report section 7 now, in order, with their messages, bodies and the Spec trailer? Nothing gets pushed.
```

Options:
```text
All four now (Recommended)
One at a time
Hold
```

Answer:
```text
All four now (Recommended)
```

### Q035
<!-- source: claude:c2a0d5b8-6ca1-43b3-9270-872970d69744:toolu_019Zgh2dVL2ZzZCFc62PbRCj:0 -->

Question:
```text
Speaker picker render flake: the aqua pin and stable capture from round 3 did not hold. Round 4 saw it fail once in 10 gates (second empty picture 14059 bytes vs 13994). I could not reproduce it: 0 failures in 41 full gates. Font loading is ruled out, because the theme registers fonts before first use. Probing app appearance, every accent preset, focus and an Ultra Dark blip during a render all gave the normal 13994 bytes. How should the test change?
```

Options:
```text
Retry plus saved pictures (Recommended)
Saved pictures only
Drop the repeat check
```

Answer:
```text
Retry plus saved pictures (Recommended)
```

<!-- /ANCHOR:operator-answers-verbatim -->
