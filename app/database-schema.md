---
title: "Skilled Transcriber SQLite Database Guide"
description: "The contributor and coding-agent map of Skilled Transcriber's local SQLite database: ownership, relationships, sync boundaries, schema evolution and safe inspection."
trigger_phrases:
  - "database schema"
  - "Skilled Transcriber database"
  - "transcriber.db schema"
  - "sqlite tables and triggers"
  - "safe schema evolution"
importance_tier: important
contextType: implementation
version: 1.0.0.0
---

# Skilled Transcriber SQLite Database Guide

Open this before changing persistence, answering a schema question, or writing a migration in Skilled Transcriber.

---

## 1. OVERVIEW

### Purpose

This document is the contributor and coding-agent map of Skilled Transcriber's local SQLite database. It explains ownership, relationships, sync boundaries, and the safe way to evolve the schema.

### When to Use

- Changing persistence, tables, triggers, migrations or serialization.
- Answering what lives in `transcriber.db` and what lives outside it.
- Inspecting or evolving a user database safely.

### Key Sources

- [`DictationStore.migrateIfNeeded()`](native/sources/transcriber-core/dictation-store.swift): creates the schema and runs migrations.
- [`MeetingChatSQL`](native/sources/transcriber-core/meeting-chat-sql.swift): chat tables, triggers and deletion invariants.
- [`MeetingVideoStore`](native/sources/transcriber-core/meeting-video-store.swift): local meeting video rows and cleanup.

Retrieval initializes its FTS index lazily, and `importGranola` creates import provenance on demand. Update this guide whenever these schemas change.

---

## 2. WHERE THE DATABASE LIVES

The database filename is `transcriber.db` inside the active app's Application
Support directory. Common locations are:

- Stable: `~/Library/Application Support/Skilled Transcriber/transcriber.db`
- Default development app: `~/Library/Application Support/TranscriberDev/transcriber.db`
- Fixed development lanes: `TranscriberDevA`, `TranscriberDevB`, or `TranscriberDevC` in the
  corresponding Application Support directory

Use `transcriber-cli info` to resolve the active database instead of assuming a path.
Do not edit a user's database directly while Skilled Transcriber is running.

### Feature-discovery preferences outside SQLite

Feature-discovery badges use bundle-local UserDefaults key
`featureDiscovery.0.8.6.seen`, an array of stable feature IDs. Missing means no
features discovered; unknown IDs are preserved. Each feature is marked on explicit
navigation or interaction, independently of the What's New tour. This preference
is not user activity and is not stored in SQLite, synced, exported or sent to telemetry.

### Permission restart navigation outside SQLite

`PermissionRestartResumeStore` owns the bundle-local UserDefaults string
`permissionRestart.destination` and Date `permissionRestart.requestedAt`.
Older builds saved the destination and the request time when requesting
access or opening Manage permissions from setup. The next launch consumes the
marker and opens the permission step, including launches initiated by macOS
Quit & Reopen without app-specific arguments. Current builds keep that intent
in memory only, through `PermissionRestartRecovery`, and never persist it.
Intent expires
after 15 minutes; missing, malformed or future timestamps (including legacy
destination-only values) cannot restore navigation. Explicitly
leaving or advancing past that step clears both keys. Missing or unknown values fall
back to ordinary launch behavior (or General → Permissions for the explicit
permission-recovery launch argument); unknown values are discarded. This is
navigation intent only, never a cached grant or feature-enable flag. It is not
synced, exported, included in history/CLI output, or sent to telemetry.

### Formatting suggestion preferences outside SQLite

App Formatting suggestion dismissal uses the bundle-local UserDefaults array
`dictationFormatting.dismissedSuggestions`, containing application bundle IDs.
Missing means none dismissed. This presentation preference does not alter usage
records or formatting rules and is not synced, exported or sent to telemetry.
Dismissed apps remain available through Add app.

### Analytics preference outside SQLite

The fork sends no network analytics. Earlier builds stored the opt-out in
bundle-local UserDefaults keys `transcriber.disableAnonymousAnalytics` and
`transcriber.analyticsConsentGeneration`; the current build no longer reads or writes
them. They are not AppConfig, SQLite, CloudKit, history, export or CLI fields.

### Privacy mode and ephemeral activity

The bundle-local UserDefaults flag `transcriber.privateMode` defaults to false and is
owned by `ContentPrivacy`. Enabling
immediately revokes earlier session tokens. Writes admitted before the switch
can finish in the background. Turning the flag off never makes a private
or revoked session saveable. No token enters exports or CloudKit.

Normal dictations, recovery retries, Quill turns/late previews, CUA commands and
traces, and Cotypist suggestions refuse local content writes under this policy.
Already-saved records from other devices sync normally, including iPhone dictations.
Meeting records, notes and audio/video retain their existing
storage behavior. Existing history is not deleted. Settings/preferences remain
persistent; this is an activity-retention policy, not a read-only application.

Private meeting chat opens the main database read-only and shadows chat/history
and retrieval-index tables in SQLite TEMP tables with `temp_store=MEMORY`.
These tables never spill to disk. Saved meeting sources remain live/read-only;
source-version changes invalidate affected answers and rolling memory. The
in-memory workspace is isolated by privacy epoch and discarded on mode changes
or process exit. Existing durable chat sessions are not copied into it. Chat
source validation still applies; private answers must not reuse deleted evidence.

Cotypist pauses without changing its enablement preference.
Dictation and Quill recovery backups
are suppressed; temporary working audio follows normal completion/cancellation
cleanup. Content-bearing debug logs stay suppressed for the rest of a process
that has entered Privacy mode. No lifecycle events leave the Mac; unsaved
private dictations do not contribute to the saved-word baseline or daily word
counts.

### Local word analytics checkpoint outside SQLite

`DictationWordAnalytics` owns `analytics-word-count.json` beside the active
`transcriber.db`. Version 1 stores only a baseline-attempted flag, local consent
generation, UTC day number and pending word count. It is not synced, exported,
or exposed through the CLI. Atomic writes run on a utility queue. Corrupt,
unknown-version or unwritable checkpoints fail closed. Retain this file when
reinstalling the app; deleting/restoring application support can invalidate the
one-time baseline guarantee.

`DictationStore.localDictationWordBaseline()` reads numeric columns only in one
snapshot. It includes undeleted `source = dictation` rows with no cloud record
name, or with local-only transcription backend provenance. Ambiguous old synced
rows are excluded, including locally created old rows whose origin cannot be
established. Other activity types and deleted history are excluded. This is a
conservative recoverable baseline, not an exact all-time user total.

The store's optional `onLocalDictationWords` observer receives only the saved row
ID and the already computed word count after a successful normal local insert.
It never runs for sync upserts or recovery retries. The app observer only queues
work; it does no disk or network work on the insertion thread. The startup
snapshot's maximum ID prevents a racing save from entering both baseline and
delta. Row IDs stay in memory; the pending total survives history deletion.

### Credentials outside SQLite

`ConfigStore` keeps hydrated provider credentials in memory and writes `config.json`
without credential keys. The sanitizer removes `openai_api_key`, `anthropic_api_key`,
`custom_llm_api_key`, `custom_llm_api_key_command` and `custom_llm_headers`.
`mistralAPIKey` has no `CodingKey`, so it is absent as well. OpenAI, Anthropic,
Mistral, custom API keys, custom credential commands and request headers share a
typed Keychain item. ChatGPT OAuth and Google Calendar OAuth use separate items.
Microsoft Calendar OAuth uses a separate `microsoft-calendar-auth.<accountID>` item
for each connected account, written and read by
`MicrosoftCalendarAuth.saveTokens/loadTokens` through the same
support-directory-scoped vault. A stored OpenRouter
credential from an earlier version is removed on load. The service namespace
is derived from the standardized application-support directory, separating stable
and development lanes while allowing the app and its bundled CLI to share access.
Environment-provided keys remain external to this migration.

Migration reads existing config/auth JSON, writes Keychain, verifies the stored
bytes, then removes the old plaintext fields/file. A failed or locked Keychain
leaves the legacy copy intact for retry; new secret saves never fall back to
plaintext. Existing valid Keychain data takes precedence over stale files.
Credential writes fail visibly rather than silently losing a new key. These
credentials are local-only, not SQLite rows, CloudKit fields, chat exports or
telemetry. See [credential storage](../sk-cli--skilled-transcriber/references/app/credential-storage.md).
Failed config credential reads leave the stored item unmodified: an existing
item must be successfully hydrated before a later save may replace or clear it.
Observer reads cannot hydrate the owner's save baseline. The standalone CLI reads stored
provider credentials without modifying files; migration requires the app or its
bundled CLI. Rotated ChatGPT tokens remain only in memory
if Keychain persistence fails, with a retry on their next use.

### App formatting preferences outside SQLite

`ConfigStore` saves dictation formatting preferences in the local `AppConfig`
JSON, not in the history database. `dictation_app_formatting_rules` contains
bundle IDs, display names and complete formatting snapshots. An optional
`templateID` identifies the template from which a rule was copied; older rules
without it still decode without changing their formatting. Combinations that
do not match a built-in or saved template appear as Custom, including rules
that previously used the retired Lowercase template.
`dictation_formatting_templates` stores named user templates with stable IDs and
formatting snapshots, defaulting to an empty list for older configurations.
Entries decode independently: malformed entries or unsupported enum values are
skipped without dropping valid neighboring rules/templates. Missing formatting
objects or fields default to keeping capitalization and the final period.
Applying a template copies its formatting into an app rule. Customizing that
rule detaches its template identity; deleting a template preserves already
applied app formatting. These preferences are local-only and add no SQLite,
CloudKit or CLI fields.

Streaming dictation buffers only when the app active at recording start has an
active formatting rule. That delivery mode and the rule snapshots remain fixed
for the session: buffered text uses the final recipient's rule, while live text
is never rewritten after an app switch. On a buffered runtime failure, the
available partial transcript goes through the same paste completion path.
Successful dispatches store formatted text; failed dispatches save the original
transcript without target-app attribution. The recovery message directs users to
History only after the insert succeeds. If persistence fails, it reports that
History could not be saved and distinguishes whether the paste succeeded.
Dictionary correction monitoring starts only after a successful paste.

### Failed dictation recordings outside SQLite

Failure-only recovery uses private `Dictation Recovery/<UUID>/` folders inside
Application Support. Each contains `audio.wav` and `failure.json` with the ID,
start time, duration, model label, and failure message. Streaming failures also
save the available text in `transcript.txt` and the optional `partialTranscript`
metadata field; records written without that field continue to decode. A recovery
folder is published only after all its files are written, and a failed copy keeps
the original WAV. Successful dictation and explicit cancellation create no backup.
Older buffered-streaming recovery folders without `failure.json` are left intact.

Recovery metadata and audio stay local and add no CloudKit, telemetry, export,
or CLI fields. Explicit local retry lazily creates the local-only
`dictation_recovery_history` table, mapping a recovery UUID primary key to a
unique `dictation_id` foreign key with `ON DELETE CASCADE`. The history insert
and retry key commit in one transaction before deleting recovery files. If
archive deletion fails, another retry (including after relaunch) returns the
already saved text instead of creating duplicate history. If the saved row was
deleted or its text cleared, an explicit retry atomically saves a replacement and remaps the key;
the old tombstone remains available to sync. Database writes run on a worker
with an independent connection. Cancellation during a pending write keeps the
archive even if that write commits; a later retry reuses its key. Ordinary
successful dictations do not access this table. Recovered text follows the existing history
sync policy; the retry key is never synced. Discard removes one recovery, and
confirmed history clearing removes the recovery directory and clears history on a worker,
reserving operation ownership until completion. Audio is retained until recovery,
discard, or history clearing; no automatic expiry is implied.

### Appearance preferences outside SQLite

Skilled Transcriber is always dark. An older configuration may still carry `dark_mode`,
`follow_system_appearance` or `ultra_dark_appearance`; the decoder ignores
them and the next save drops them. An older build that reads a newer config
finds no `dark_mode` and falls back to its default, Dark. Nothing about
appearance is synced.

### Model license acknowledgements outside SQLite

`MedASRLicense` owns `~/Library/Application Support/Skilled Transcriber/ModelLicenses/medasr.json`,
a per-Mac-user record shared by the app and CLI, including dev lanes. It contains
only a terms `version` and an ISO-8601 `acceptedAt` date. Missing, malformed or
unrecognized versions require explicit acceptance again. Removing model weights
preserves this acknowledgement. It is local-only and does not enter SQLite,
CloudKit, telemetry, transcripts or exports. Complete terms ship as resources;
see [MedASR setup](../sk-cli--skilled-transcriber/references/app/medasr.md).

---

## 3. STORAGE RULES AT A GLANCE

- SQLite foreign keys are enabled, the journal mode is WAL, and connections use
  a five-second busy timeout.
- `dictations` and `meetings` are the timeline history roots, joined by
  `cotypist_sessions` (experimental typeahead, bundled in all builds and
  enabled in Settings) and local-only `quill_conversations`. Chat threads are
  separate durable records in `meeting_chat_sessions`; Timeline remains a query,
  not a separate table.
- History deletion is soft at first through `deleted_at`. Old tombstones are
  purged after the retention window so CloudKit can observe deletions. A meeting
  tombstone takes no more content: text, status, voice-print, speaker-name and
  participant writes that finish after the deletion change nothing.
- `migrateIfNeeded()` runs at every launch and before every database command, while
  another process may write. A migration that replaces a trigger or an index does
  so once, inside one transaction, and never drops a current one.
- A second pass sets a finished meeting to `processing` until its new text is saved. At
  launch a `recording`, `processing` or `failed` row with a transcript and neither a row
  in `meeting_resume_snapshots` nor one in `meeting_transcript_checkpoints` goes back to
  `completed`.
- A split writes `meeting-split-undo-<id>.json` beside the database with the whole
  original transcript and the speaker names and rejections of that moment, by person id
  and without voice prints. Undo removes it and the `<name>.split-backup.<ext>` audio
  copy it names. Once every part is deleted or meetings are cleared, the app removes both
  and the original recording. While one part is left, all three stay. The
  record is written before the commit, so it counts only when a row still matches it
  by audio path or start time. While a split or its undo runs,
  `meeting-split-<id>.lock` beside it is held with `flock`.
- Only the text-record subset of dictations and meetings participates in iCloud
  sync. A column living on one of those tables is not automatically a synced
  field.
- People, folders, computer-use traces, live checkpoints, resume snapshots,
  media paths and video records, chat history and memory, import provenance,
  destination-app attribution, Cotypist typeahead history, and Insights data are
  local-only.
- Global search uses the local FTS5 projections described below; legacy scoped
  searches may still use parameterized `LIKE` queries. Ask Meetings has a separate
  FTS5 index, `meeting_chat_fts`, over revisioned meeting passages. Its FTS shadow
  tables are SQLite-managed implementation details, not application records.
- ISO-8601 strings are used for user-visible event times such as `timestamp` and
  `start_time`. Sync bookkeeping such as `updated_at` and `deleted_at` uses Unix
  time stored as `REAL`.

---

## 4. RELATIONSHIP MAP

```mermaid
erDiagram
    dictations ||--o| computer_use_traces : "has optional trace"

    meeting_folders ||--o{ meeting_folders : "contains child folders"
    meeting_folders ||--o{ meetings : "organizes"
    meetings ||--o{ meetings : "has follow-ups"
    meetings ||--o{ meeting_participants : "has local people"
    meeting_people ||--o{ meeting_participants : "participates"
    meeting_people ||--o{ meeting_person_identifiers : "has source identifiers"
    meeting_people ||--o{ meeting_person_emails : "has sourced email addresses"
    meetings ||--o{ meeting_transcript_checkpoints : "has live checkpoints"
    meetings ||--o| meeting_resume_snapshots : "has resume safety snapshot"
    meetings ||--o{ meeting_session_recordings : "keeps other session audio"
    meetings ||--o{ meeting_recording_text : "places recordings in transcript"
    meetings ||--o{ meeting_video_clips : "owns local video"
    meetings ||--o{ meeting_imports : "has import provenance"
    dictations ||--o| bodhan_wbcs_measurements : "has speech measurement"
    cotypist_sessions ||--o{ cotypist_suggestions : "groups suggestions in one app"
    quill_conversations ||--o{ quill_conversation_turns : "orders local exchanges"

    meeting_chat_sessions ||--o{ meeting_chat_turns : "orders exchanges"
    meeting_chat_sessions ||--o{ meeting_chat_session_meetings : "anchors or selects"
    meetings ||--o{ meeting_chat_session_meetings : "participates in chats"
    meeting_chat_turns ||--o{ meeting_chat_dependencies : "depends on revisions"
    meetings ||--o{ meeting_chat_dependencies : "supplies evidence"
    meetings ||--o{ meeting_chat_passages : "indexes passages"

    insights_tokens ||--o| insights_token_totals : "has all-time totals"
    insights_tokens ||--o{ insights_daily_tokens : "has daily totals"
```

Insights record rows point to dictation or meeting IDs through a logical
`(kind, record_id)` pair rather than a foreign key. This lets the cache rebuild
independently from soft-deleted source history.

---

## 5. TABLE CATALOG

### Primary history

#### `dictations`

One row per completed dictation, voice note, iPhone import, Quill text edit
or computer-use command that becomes history.

- Primary key: `id`
- Content: `raw_text`, `app_context`, `word_count`, `duration_seconds`
- Timing: `timestamp`, `started_at`, `ended_at`, `created_at`
- Origin/type: `source` (`dictation`, `cua`, `quil` or `ios` in current flows)
- Local destination attribution: `target_app_name`, `target_app_bundle_id`
- Transcription provenance: `transcription_backend`, `transcription_model`,
  `transcription_model_name`, `transcription_endpoint` (nullable, added by the
  `ALTER TABLE dictations ADD COLUMN` migration), the backend, model id, display
  name and endpoint of the engine that wrote the text, which the by-model
  statistics read
- Sync/tombstone bookkeeping: `updated_at`, `deleted_at`, `cloud_*`,
  `last_synced_at`, `sync_dirty`

`app_context` remains cleanup/correction context. Destination-app fields are
separate local presentation metadata and are deliberately absent from the sync
record and CLI JSON contract.

#### `dictation_recovery_history`

Local-only retry keys, created lazily by `insertRecoveredDictation` rather than
the normal migration or successful-dictation path. `recovery_id` is the primary
key; unique `dictation_id` references `dictations(id)` with cascading hard
deletion. Its transaction commits the retry key and history text together.

#### `meetings`

One row per meeting recording, imported recording, note-only meeting, failed
meeting, or iPhone meeting record.

- Primary key: `id`
- Content: `title`, `raw_transcript`, `formatted_notes`, `manual_notes`,
  `word_count`
- Timing: `start_time`, `end_time`, `duration_seconds`, `created_at`
- Lifecycle: `meeting_status` (`recording`, `processing`, `completed`,
  `note_only`, or `failed`)
- Origin/type: `source` (`meeting`, `audio_import`, `granola_import` or `ios`)
- Local files: `mic_audio_path`, `system_audio_path`, `saved_recording_path`
- Local visual context: `visual_context` (serialized metadata; video files remain
  outside SQLite)
- Capture mode: `capture_mode`, `capture_mode_segments` (nullable, added by the
  `ALTER TABLE meetings ADD COLUMN` migration). `capture_mode` holds how the
  meeting listens, `call` for a Live meeting or `in_person` for In person, and
  `capture_mode_segments` holds the JSON segments of a recording that switched
  mode, each with its mode and its `start` and `end` on the meeting clock
- Calendar snapshot: `calendar_event_id`, `calendar_occurrence_key`,
  `calendar_source`, `calendar_id`, `calendar_series_id`,
  `calendar_occurrence_start`
- Organization: `folder_id`
- Applied notes template snapshot: `selected_template_id`, `selected_template_name`,
  `selected_template_kind`, `selected_template_prompt`, `selected_template_skeleton`
  (nullable, added by the `ALTER TABLE meetings ADD COLUMN` migration; older rows
  read nil and behave as prompt-only templates)
- Transcript model: `transcription_model` (nullable, added by the same kind of
  migration), the `backend:model` ids that wrote the transcript, joined with
  commas when the model changed during the meeting. It stays on this Mac and
  neither marks the row for sync nor moves `updated_at`
- Pauses: `meeting_pauses` (nullable, added by the same kind of migration), JSON
  with one entry per recording session that had a pause: its `start` and `end` in
  Unix seconds and its `pauses`, each with the recorded seconds before it (`at`)
  and its length (`seconds`). Transcript lines carry clock times, and this column
  places them in the recording. Null means that nothing has to be taken off
- Follow-up thread: `follow_up_to_id` locally and
  `follow_up_to_record_name` across devices
- Sync/tombstone bookkeeping: `updated_at`, `deleted_at`, `cloud_*`,
  `last_synced_at`, `sync_dirty`

Calendar IDs are lookup metadata, not unique meeting identities. A calendar
occurrence can be recorded more than once.

Partial indexes on live iOS-origin meeting and dictation rows support an
asynchronous legacy-device-history check. This check preserves the source filter
for existing users whose imported iOS history predates companion-device discovery;
it does not alter sync state or infer a device from unrelated imported meetings.

### History-owned local detail

| Table | Purpose | Key and deletion behavior | Sync scope |
|---|---|---|---|
| `computer_use_traces` | Final status, message, and JSON event trace for a CUA dictation | Unique `dictation_id`; cascades with its dictation | Local-only |
| `meeting_participants` | Calendar-attendee or Apple Contact snapshots, source, suppression state and canonical `person_id` | `(meeting_id, participant_identifier)`; cascades with its meeting | Local-only |
| `meeting_people` | Stable local person identity and display name | `id` | Local-only |
| `meeting_person_identifiers` | Source identifiers associated with a person | `identifier`; references `meeting_people` | Local-only |
| `meeting_person_emails` | Email addresses and the source identifier that supplied each | `(person_id, email, source_identifier)`; references `meeting_people` | Local-only |
| `meeting_people_fts` | Derived FTS5 index of person names and sourced email addresses | Rowid matches `meeting_people.rowid`; maintained by triggers | Local-only |
| `meeting_people_merges` | Confirmed person merges and undo state | `id`; ordered for reversal | Local-only |
| `meeting_people_merge_identifiers`, `meeting_people_merge_emails`, `meeting_people_merge_participants` | Original ownership needed to reverse a confirmed merge | Merge ID and respective source keys | Local-only |
| `meeting_speaker_voiceprints` | One voice print per meeting speaker: route (`system`, `microphone`, `mixed`), transcript label, speaker key, person once confirmed, confirmed flag, Float32 vector BLOB with its dimension and model key, speech seconds, sample range, batch id | `id`; unique `(meeting_id, route, speaker_label)`; deleted with its meeting and by clear meetings | Local-only |
| `meeting_speaker_assignments` | The person named for a meeting speaker, with score, source (`user`, `voice`), state (`suggested`, `applied`), lock and batch id | `(meeting_id, route, speaker_label)`; deleted with its meeting and by clear meetings | Local-only |
| `meeting_speaker_rejections` | A person the user said a meeting speaker is not | `(meeting_id, route, speaker_label, person_id)`; deleted with its meeting and by clear meetings | Local-only |
| `meeting_people_merge_speaker_rows` | Original person of each voice print, assignment or rejection a confirmed people merge moved, so undo can restore it | `(merge_id, kind, row_key)`, deleted with its meeting and by clear meetings | Local-only |
| `meeting_speaker_dropped_names` | A confirmed person a re-transcription could not place on any new label, kept until a confirm or a dismiss | `(meeting_id, person_id)`; deleted with its meeting and by clear meetings; a people merge moves it to the target and a merge undo moves it back | Local-only |
| `meeting_people_merge_dropped_names` | Which dropped names a confirmed people merge moved and whether the target already had one, so undo can move them back | `(merge_id, meeting_id)`; deleted with its meeting and by clear meetings | Local-only |
| `meeting_participant_suggestions` | Reviewable AI candidate name and quoted transcript or manual-note evidence, source fingerprint, and review state | Meeting, fingerprint and candidate name; cascades with its meeting | Local-only |
| `meeting_transcript_checkpoints` | Incremental live transcript recovery segments | `id`; cascades with its meeting | Local-only |
| `meeting_resume_snapshots` | Safety copy used while resuming a finished meeting, the path of its recording and its pauses included | One row per `meeting_id`; cascades with its meeting | Local-only |
| `meeting_session_recordings` | Paths of the recordings of a resumed meeting beside the one its row names | Unique `(meeting_id, path)`; emptied when the meeting is deleted | Local-only |
| `meeting_recording_text` | The session of the transcript each recording holds, empty when the transcript has no text of it, and the session count it was written for | `(meeting_id, path)`; emptied when the meeting is deleted | Local-only |

`meeting_people.id` is the canonical local identity. A person may have multiple
email addresses and source identifiers; neither an email nor a display name is
the person key. `meeting_person_identifiers` maps the source identifier to that
identity, while `meeting_person_emails` records each normalized address together
with the identifier that supplied it. `meeting_participants` preserves the source
snapshot for each meeting and points to its canonical person. The migration
backfills exact preexisting source identifiers without merging namesakes. Exact
email addresses and Contact source identifiers can identify possible duplicates;
no records are merged without an explicit user confirmation. Confirmed merges
move source associations to the chosen identity in one transaction and journal
their original ownership. Undo restores associations that still exist, honors
subsequent deletions, and requires overlapping merges to be undone newest first.
New associations under a moved source identifier follow that identifier if the
merge is undone. Do not modify the merge journal outside the store APIs. Meeting
search and related meetings join by `person_id`, not by name or address. The People search index
contains the canonical name and all sourced addresses; its FTS5 rows are derived
and maintained by database triggers. Keep that index consistent when adding new
mutation paths.

Voice prints extend this identity. `person_id` holds a `meeting_people.id` and
stays empty until the user confirms the speaker. Only confirmed prints with enough
speech teach the matcher; an automatically applied name never confirms one. Each
vector row carries its model key and dimension, and prints from another model key
or dimension are never compared. A locked assignment is a user choice no automatic
pass changes; a suggested one never resolves to a name, only an applied one does,
through `speakerDisplayNames(meetingID:)`, which reads applied assignments joined to
`meeting_people` at read time while the saved transcript keeps its `Speaker N`
labels. Deleting a meeting deletes its prints, assignments, rejections and
unplaced names; clearing meetings deletes all six tables. A confirmed people
merge moves the source person's prints and assignments to the target, copies its
rejections, and journals each change in `meeting_people_merge_speaker_rows`,
which undo restores. A re-transcription moves the meeting's merge journal keys
to the rows that carry the same person, and drops the keys with no such row and
its rejection keys. Forgetting a person's voice deletes that person's prints,
rejections and each unlocked assignment voice matching chose, while a name the
user confirmed or locked stays. A batch id lets one pass be removed in one step.
These tables and their vectors are local-only. They never go to CloudKit,
telemetry, exports or a provider prompt. The read-only commands
`transcriber-cli speakers people` and `transcriber-cli speakers show`
print data held in these tables (applied name, source, lock, suggestions
with score, confidence and batch id, rejected people, voiceprint flags
and voice-sample counts). All writes, whether from the app or the CLI,
go through the `DictationStore` speaker APIs.

The `source` column distinguishes `calendar` from `manual` meeting rows. Removing
a calendar attendee sets `is_suppressed` so a later EventKit refresh does not make
that row visible again; removing a manually added Contact deletes its row. Only
unsuppressed associations on undeleted meetings are shown in People or related
meetings. Clearing meetings also clears local people, identifiers and emails.
Deleting an individual meeting removes its participant snapshots and suggestions.
Canonical people, source identifiers, email provenance and the remaining people-merge
and association journals stay, including for people with no remaining visible
meetings. The meeting's speaker rows and its entries in
`meeting_people_merge_speaker_rows` and `meeting_people_merge_dropped_names` are
deleted, so undo cannot restore that deleted speaker evidence. This preserves
identity and the remaining undo history if the person appears again. Clearing
meetings removes all of these local records. People with no visible meetings are
omitted from the directory.
Use the store APIs to update these records so identities, provenance, search indexes,
and meeting-level invalidation stay consistent. People data, Contacts identifiers,
and suggestion evidence are local-only; do not add them to CloudKit, telemetry,
exports, or provider prompts without a separately designed and authorized flow.
Suggestion generation is explicit and uses the configured meeting AI provider.
Candidates remain separate from participants until confirmed. Source text changes
and meeting deletion remove suggestions; a transaction checks the source fingerprint
again when the user acts. Dismissed candidates remain dismissed for unchanged source.

Recording recovery sidecars may also carry an optional pending retention decision.
System-suspension stops preserve the audio and finalize the meeting before asking;
the sidecar survives until the user decides and reopens that decision after restart.
Older sidecars without the field retain their existing recovery behavior.
An invalid pending-decision value is treated as unresolved so recovery can
reattach the audio and ask again; required identity fields still fail closed.

Before an EventKit meeting begins, an initial launch refresh and subsequent
`EKEventStoreChanged` notifications reconcile the calendar-owned participant
rows. Manual Contacts remain untouched, and suppressed calendar rows preserve
explicit local removals. This reconciliation is lifecycle/event-driven. The
unreleased direct Google OAuth integration does not import or persist meeting
participants; Google calendars exposed through macOS Calendar use this EventKit
path.

### On-device chat model preference

`AppConfig` adds optional `gemma_chat_model` in local `config.json`, with E2B as
its backward-compatible default. The `gemma_mlx` chat/summary provider shares the
existing managed Gemma checkpoint files; selecting it does not copy model weights
or create a server. Native tool calls, results and KV caches are attempt-local,
with existing chat answers and original-file dependencies persisted as before.
There are no new SQLite columns, sync fields, telemetry or exported tool payloads.

### Chat threads, memory, and retrieval

A thread is independent of a meeting: one meeting can have multiple chats, and a
chat can use multiple meetings. All chat tables are local-only. The full harness
and context-budget policy is documented in [meeting chat architecture](../sk-cli--skilled-transcriber/references/app/meeting-chat-architecture.md).

| Table | Purpose and constraints |
|---|---|
| `meeting_chat_sessions` | UUID text `id`, JSON `body`, and `updated_at`. The body stores title, scope, anchor, history boundary, and optional rolling summary. |
| `meeting_chat_session_meetings` | Many-to-many associations with role `anchor` or `selected`; composite key `(session_id, meeting_id, role)`, cascading foreign keys, and at most one anchor per session. |
| `meeting_chat_turns` | UUID text `id`, session FK with cascade, ordinal, state, and JSON `body`; `(session_id, ordinal)` is unique. Body includes question, answer, captured scope, provider/model, attempt, citations, and optional editable draft. |
| `meeting_chat_dependencies` | `(turn_id, meeting_id)` key, cascading foreign keys, and source revision. Tracks all disclosed or inherited evidence, not just citations shown in the answer. |
| `meeting_chat_passages` | Rebuildable passage records: integer `seq`, unique passage `id`, meeting FK, revision, text, and serialized passage metadata. |
| `meeting_chat_dirty_sources` | Meeting IDs awaiting index refresh, with cascading meeting FK. |
| `meeting_chat_index_state` | Indexed revision, start time, and folder per meeting; cascading meeting FK. |
| `meeting_chat_source_version` | Singleton row (`id = 1`) holding the source-mutation counter used to invalidate cached validation. |
| `meeting_chat_fts` | Lazily created FTS5 retrieval index. Rebuilt from eligible meeting source passages; absent before first use is valid; retrieval has a lexical fallback when FTS is unavailable. |

The JSON bodies are typed serialized records, not arbitrary extension fields.
Keep SQL projections (`state`, `ordinal`, `updated_at`), relationship rows, and
body encodings consistent through the store APIs. Adding model properties may
require backward-compatible decoding even when no SQL column changes.

Optional `fileAttachments` in session/turn bodies and `fileDependencies` in turn
bodies decode as nil in older records. Each `ChatFileReference` stores a SHA-256
content ID, basename, kind (`image`, `pdf`, `markdown` or `text`), original-file
bookmark and original byte count. Sandboxed hosts create security-scoped bookmarks;
the unsandboxed app uses ordinary bookmarks without needing an app-scope key.
Both forms decode without a record migration. Existing image/PDF records decode unchanged.
The bookmark contains original-location metadata; it is private local state.
SQLite stores no attachment-content payloads, copied originals, thumbnails or
extracted-text payloads. Its JSON session and turn bodies contain attachment
metadata and base64-encoded original-location bookmark `Data` because
`ChatFileReference.bookmark` is `Data` encoded by `JSONEncoder`.
Session references describe
unsent composer selection; immutable turn references describe that request. An
accepted send consumes only the matching session selection through the store API;
a later selection cannot be erased by a delayed earlier send. The composer hides
submitted references during preparation and restores them if preparation is stopped
or fails. Successfully sent files remain on their original turn when reopening
a chat, without repopulating the composer. Inherited
file dependencies survive removing a composer attachment. The worker validates
originals before context reuse and completion; missing/changed originals invalidate
dependent answers, drafts, rolling memory and generated titles through store APIs.
Deleting a chat removes references, never the user's original files.

Optional `documentCoverage` in turn bodies decodes as nil in older records. Each
legacy entry stores the attached PDF's `fileID`, `totalPages`, `pagesWithoutText`, and
`wasCondensed`. New on-demand document turns leave this legacy whole-document
coverage empty; page ranges and extracted content are transient tool results,
not additional serialized fields. Completion validates legacy attachment identity and page counts; retries
and file invalidation clear it. The UI shows coverage only alongside a surviving
answer. This adds no SQL columns, CloudKit fields, telemetry or export/CLI data.
Extracted document text and OCR/page images remain transient. Document tools can
revisit valid original-file dependencies from earlier turns without copying files
or persisting their contents; conversation-memory compaction is separate.

Selection, anchoring, and evidence dependency are distinct. The anchor records
where a chat started, selected rows describe explicit retrieval scope, and
dependency rows record sources actually supplied to a turn. Folder/archive/date
scope is stored in the session and captured separately for each turn. Removing
a selection does not broaden an empty selection to the whole archive.

Raw exchanges remain stored while older usable exchanges can be compacted into
a rolling summary in the session body. That summary records covered-turn
fingerprints and source revisions; it is portable across model switches.
Provider tool transcripts and reasoning-summary UI state are transient, not
additional durable chat tables. Unsent composer drafts are in-memory coordinator
state; the persisted editable draft on a turn is a separate concept.

Source mutation triggers and store validation work together. Meeting edits mark
retrieval data dirty and bump the source version. Soft/hard deletion invalidates
dependent answers, citation excerpts, and editable drafts and detaches meeting
associations; it does not delete the entire chat. Inherited dependencies ensure
follow-ups are invalidated too. Source and participant changes and changes to
covered turns invalidate rolling memory; generated titles are also scrubbed
when their evidence becomes invalid. Physical FK cascades alone are insufficient
because citations and memory also live inside JSON bodies. Never bypass these
paths with direct SQL writes to a user's database.

### Quill conversations

Quill assistant history is local-only and separate from meeting chat and synced
text records. One expandable Timeline entry represents a conversation, including
ordinary question/answer turns and follow-ups that never edit another app.

- `quill_conversations`: integer primary key `id`, unique UUID `session_id`,
  ISO-8601 first-turn `timestamp`, `source = 'quill'`, and nullable `deleted_at`.
- `quill_conversation_turns`: integer `seq` for exchange order, unique UUID
  `turn_id` (request identity), cascading `conversation_id` FK, and typed JSON
  `body` (`QuillHistoryTurn`: id, optional question, answer, timestamp, backend,
  model). Missing question text stays null until a matching late preview arrives.
- `appendQuillTurn` atomically creates the session and inserts an idempotent turn.
  `updateQuillQuestion` updates only a matching live turn. Neither operation can
  restore a deleted conversation. Projected turn identity matches the JSON id.
- `deleteQuillConversation` removes all turn bodies and keeps only the session
  identity/timestamp tombstone to reject delayed callbacks. There is no sync or
  tombstone-retention purge requirement for these small local identities.
- Timeline date/origin filters and pagination include these entries. Questions
  have no destination app, so app-filtered views exclude them. Existing text-edit
  dictation records remain unchanged. Conversation deletion does not delete those
  separate editing records.
- Full exchanges survive restart; the six-turn model-context limit is unrelated
  to durable history. Dismiss/New conversation rotates the in-memory session UUID
  without deleting history. Writes and their Timeline refresh run off the main
  actor, in order; shutdown drains queued writes. UI reports persistence errors.
- No Quill history or provider metadata is added to CloudKit, Insights or
  exports. Question and answer text does appear in general search (the
  `global_search_quill_v2` projection over `quill_conversations` and
  `quill_conversation_turns`) and in `transcriber-cli history sample/read`
  output, without provider metadata. No recordings, selections, app context,
  or raw provider tool payloads are stored in these tables.

### Local media and import provenance

| Table | Purpose and deletion behavior |
|---|---|
| `meeting_video_clips` | Local video metadata: text `id`, kind, meeting FK with cascade, capture time, and JSON body containing media metadata/path. The video itself is a file. |
| `meeting_video_cleanup` | Durable cleanup outbox (`id`, JSON body), intentionally independent of the meeting FK. Deletion triggers enqueue media metadata before the owning rows disappear, allowing deferred file cleanup. |
| `meeting_imports` | Created lazily by `DictationStore.importGranola`. Key `(provider, document_id)` deduplicates imports; meeting FK cascades. Stores workspace, owner email, and import time locally. It need not exist in a database that has never imported Granola records. |

Meeting videos are stored only in `meeting-recordings/videos/`, owned by
`meeting_video_clips`.

Soft deletion queues video cleanup and removes clip rows; hard deletion queues
cleanup before the meeting FK cascade. Import metadata is committed with its
meeting and folder in one transaction. Re-imports preserve existing records,
including tombstones, rather than overwriting user edits.

### Speech-derived measurements

`bodhan_wbcs_measurements` stores words-before-code-switch measurements from
Bodhan speech windows: a dictation primary/FK, version, language-sample BLOB, and
optional run-length BLOB. It survives later text edits because it describes the
original speech. Deletion removes it. Unlike the Insights token caches, it cannot
be reconstructed from edited transcript text; older dictations are not backfilled.

### Cotypist typeahead history

Experimental. The helper ships in all builds by default
(`TRANSCRIBER_INCLUDE_COTYPIST=0` omits it). The tables are written when the
user enables Cotypist typeahead suggestions in Settings. Written by
`DictationStore.recordCotypistSuggestion` when the Cotypist input method
reports what happened to a suggestion it showed.
Local-only: neither table has sync identity or participates in iCloud sync.

#### `cotypist_suggestions`

- One row per suggestion shown: `suggestion_text` (model output), `accepted_text`
  (what Tab or ⌥→ inserted, empty when not taken), `outcome`
  (`accepted`/`partial`/`ignored`/`dismissed`), `trigger` (`boundary`/`mid-word`),
  word counts, first-word log-probability, stage latencies, `context_source` and `model`
- `context_before` is the user's own text: the sentence the suggestion continued,
  at most about 120 characters. It is stored only for accepted and partial
  suggestions, the ones the timeline shows; it is blank otherwise.
- `target_app_name` and `target_app_bundle_id` are likewise stored only for accepted
  and partial suggestions. A suggestion that wasn't taken keeps no app; one shown
  while an app's session is open (started by an accepted suggestion) counts toward
  that session's "shown" total through `session_id`.
- `session_id` is set when an app's session is open (see below); `NULL` otherwise
- Retention: rows with nothing accepted are pruned after 90 days and capped at the
  newest 5,000. Accepted rows live as long as their session.

#### `cotypist_sessions`

- A run of Cotypist use in one app, the timeline record. An accepted suggestion
  joins the app's open session or starts one; a suggestion that wasn't taken only
  counts toward an open session. Ten minutes without a suggestion in that app
  (`last_activity_at`, Unix time) closes it.
- `timestamp` (ISO-8601 start), `target_app_name`, `target_app_bundle_id`, `source`
  (`cotypist`) and `deleted_at` mirror the dictation columns so the timeline's date,
  origin and app filters apply unchanged; `deleted_at` stays `NULL`.
- Removing a session from the timeline hard-deletes it and its suggestions in one
  transaction, text included. There are no tombstones to keep for sync.

### Organization and state

#### `meeting_folders`

Stores the local nested Meetings sidebar hierarchy.

- Primary key: `id`
- Parent relationship: `parent_id -> meeting_folders.id`
- Ordering: local AppConfig JSON `folder_order`, a list of folder IDs. `FolderTree.ordered` and `TranscriberController.treeOrderedFolders` apply that order depth-first, using ascending ID order for missing IDs. The legacy `sort_order` SQL column remains and is copied into folder backups, but does not drive current app or CLI ordering.
- Meetings reference folders through `meetings.folder_id`
- Local-only; folder membership is not part of `SyncTextRecord`

#### `cloud_sync_state`

Opaque key/value state used by the CloudKit sync engine. Values are binary and
must be treated as implementation-owned serialization, not application data for
manual editing.

#### `local_migrations`

Records one-time local data migrations that cannot be represented by idempotent
DDL alone. `identifier` is the stable migration key and `completed_at` is Unix
time. This is not a numbered schema-version table.

### Derived Insights cache

All Insights tables are rebuildable, local-only derivatives. They must never be
treated as the authoritative source for dictation or meeting history.

| Table | Purpose |
|---|---|
| `insights_cache_meta` | Cache generation/version metadata |
| `insights_tokens` | Deduplicated normalized token dictionary |
| `insights_record_cache` | Per-dictation or per-meeting contribution snapshot |
| `insights_daily_cache` | Daily word, session, meeting, and duration totals |
| `insights_token_totals` | All-time dictation/meeting counts per token |
| `insights_daily_tokens` | Per-day dictation/meeting counts per token |

---

## 6. WHAT IS NOT STORED IN `transcriber.db`

- Downloaded ASR and language-model weights
- Audio recordings and waveform cache files
- Configuration and custom-dictionary preferences stored in app configuration
- OAuth credentials and tokens
- Logs and diagnostic bundles

Database rows may hold local paths or references to some of these resources,
but the resources themselves remain files or platform-managed secrets.

---

## 7. HOW TO EVOLVE THE SCHEMA SAFELY

1. Update the owning migration's fresh-database definition (`DictationStore`,
   `MeetingChatSQL`, or `MeetingVideoStore`; imports and retrieval have lazy
   initialization paths).
2. Add an idempotent upgrade path for existing databases. Existing Skilled Transcriber code
   commonly attempts `ALTER TABLE ... ADD COLUMN` and tolerates only the known
   duplicate-column case.
3. Use `local_migrations` for a one-time data rewrite or backfill. Guard and
   record it in the same transaction so it cannot run repeatedly.
4. Add or replace indexes explicitly. Do not turn calendar metadata into a
   uniqueness constraint without considering repeated recordings.
5. Update every explicit column list and row decoder (`dictationColumns`,
   `meetingColumns`, sync queries, and `make*Record` helpers). Positional SQLite
   decoders make column order significant.
6. Decide the sync boundary deliberately. Adding a SQLite column does not grant
   permission to add it to `SyncTextRecord`, CloudKit, telemetry, exports, or CLI
   JSON.
7. Add tests for a fresh schema, a representative legacy schema, migration
   idempotence, nullable historical rows, decoding, default values, round-trip
   behavior, and read/write behavior.
8. Update this document and any user-facing model/provider lists affected by
   the change.

For multi-row writes, prefer one connection and transaction. Run potentially
blocking database and file work outside the SwiftUI main actor, especially in
audio startup and meeting lifecycle paths.

One removal is already recorded here. The first launch after Time Turner and
Vidshots were removed runs a one-time cleanup: it permanently deletes their two
data folders `visual-memory/` and `feedback-captures/` under the support
directory and drops their feature-only tables `vidshots`, `feedback_captures`
and `time_turner_*` with their indexes from `transcriber.db`.
`changelog/v0.1.1.0.md` names both folders. The cleanup never moves anything to
the Trash and keeps no backup. It records `retiredFeatureCleanup.v1` only after
a pass with no failures. Folder, database and table failures are logged and never
fail launch. Because the completion key remains unset, the next launch retries
the pass. A database that has not launched since still holds the old tables on
disk. Nothing reads them.

`TranscriberController.start` calls `RetiredFeatureCleanup.removeWidgets` on every
launch. Unless `retiredWidgetsCleanup.v1` is already set, the call deletes the
bundle-local `myWidgets`, `myWidgets.unreadable`, `weatherCity` and
`weatherLookupAllowed` preferences and then records `retiredWidgetsCleanup.v1`.
It touches no files and does not fail launch.

---

## 8. SAFE INSPECTION

For schema-only inspection of a running app, open SQLite read-only and limit
queries to schema metadata and integrity checks. Do not dump personal rows. For
an offline snapshot, use SQLite's backup API to capture a consistent database
(including WAL state); do not copy a live database and its sidecars separately.
Alternatively quit the relevant app before copying it. Inspect the snapshot:

```bash
sqlite3 -readonly "/path/to/copied-transcriber.db" '.tables'
sqlite3 -readonly "/path/to/copied-transcriber.db" '.schema meetings'
sqlite3 -readonly "/path/to/copied-transcriber.db" 'PRAGMA quick_check; PRAGMA foreign_key_check;'
```

Use normal store APIs for mutations. Direct SQL writes bypass sync bookkeeping,
tombstones, cache invalidation, and application-level invariants.

### Sidebar order outside SQLite

Navigation order is a local UserDefaults string (`dashboard.sidebar.order.v1`).
`SidebarOrder.encode` writes `section:<id>` tokens before the tab IDs.
`SidebarOrder.sectionOrder(from:)` deduplicates known sections, discards unknown
tokens and appends missing sections in the default Library, Capture and App order.
All three sections are movable. `tabs(from:)` independently reconciles tab IDs and
ignores section tokens. Missing or malformed preferences fall back to the default
order. Duplicate and unknown tab IDs are ignored and missing known destinations are
appended. The Settings footer and pinned header controls remain fixed. This
presentation preference does not change AppConfig, SQLite, CloudKit, exports or CLI
output.

### Insights card layout outside SQLite

`InsightsLayoutStore` owns the bundle-local UserDefaults string
`insightsCardLayout.v1`. Its JSON contains `order` and `hidden` arrays of stable
`InsightsCard` names. Older comma-separated orders still decode. Reads
deduplicate known cards, restore missing cards to their standard positions and
discard unknown order and hidden names without rewriting the stored value until the
user makes a choice. The preference contains no figures or meeting content and is
not AppConfig, SQLite, CloudKit, export or CLI data.

### Global search

`GlobalSearchIndex` lazily installs a local, rebuildable index in `transcriber.db`
on the first query that requests main-database content. It does not change source ownership,
CloudKit serialization, exports, or meeting-agent retrieval scope.

- `global_search_documents`: integer `rowid`, unique namespaced `identity`, typed
  `kind`, original `source_id`, Unix `timestamp`, `title`, searchable `text`,
  `app_name`, and `bundle_id`. These are derived projections, never writable
  history APIs. Source IDs are used to navigate back to the authoritative store.
- `global_search_fts`: external-content FTS5 over title/text, maintained by
  insert/update/delete triggers on `global_search_documents`.
- `global_search_<source>_v1` (or `_v2` for meetings, Quill and Chat): versioned
  projection views and source-table triggers. Each available source is backfilled transactionally once. Subsequent
  writes refresh only the affected parent document. Schema-version checks discover
  Chat tables created after first search without reindexing all history.
  Installation checks every source trigger as well as its view. Missing triggers
  (including after a source or child table is recreated) rebuild that source's
  missing schema objects and documents atomically, removing obsolete indexed text.
  The v2 projections guard JSON reads so malformed bodies cannot block index
  backfill or source writes. Installation removes v1 JSON-source views/triggers
  and rebuilds those projections in the same transaction; source records are
  unchanged.

Prepared source writes in `DictationStore` and `MeetingChatSQL` share `GlobalSearchIndex.stepSourceWrite`. A failed write
is retried only for `SQLITE_CORRUPT_VTAB` after a separate FTS integrity check
confirms corruption of **global_search_fts**. A savepoint rebuilds its tokens from
`global_search_documents` (recreating the virtual table only if the rebuild itself
reports virtual-table corruption) and retries the aborted statement once.
The repair and retry remain within the caller's transaction; caller rollback
still rolls back both. It never replays a whole operation, changes source rows
as part of repair, or treats busy, constraint, I/O, or another index's errors as
permission to rebuild. Unrecoverable corruption remains an explicit save error.

Sources are dictations, CUA **input commands only**, meetings (title, transcript,
manual/generated notes and active participant names and emails as one result),
Quill conversations, accepted Cotypist text and Chat conversations. CUA traces/results, unaccepted
Cotypist suggestions, chat drafts/provider fields and rolling model memory are
deliberately excluded.

Source deletion/soft deletion updates the index in the same SQLite transaction.
Chat `sourceDeleted` turns are excluded and invalidated answers disappear through
existing source-owner updates. Validation and destination resolution inspect only
surviving searchable turns, so deleting one source does not hide unrelated answers
or later turns in the same conversation. Because edited evidence can invalidate otherwise
persisted derived text, Chat hits additionally require a current-source
validator; the core API excludes these kinds before the SQL limit without one.
With a validator, ranked candidates are read in batches of at most 200. Rejected
stale Chat candidates do not consume result slots: the index continues until
the requested valid-result limit is filled or all matching candidates are exhausted.
Each read statement is finalized before validation; data-version checks between
batches restart the whole query after concurrent main-database changes.
`GlobalSearchWorker` supplies
existing meeting dependency validation. Main-database mutation
during validation retries the complete query and source validation once, so an
unrelated concurrent save does not immediately fail search. If the second attempt
also overlaps a write, it throws `GlobalSearchError.changedSources`; callers must
retry or discard that request rather than publish stale excerpts. This does not replace
source retention/cleanup.

Search and destination retrieval share the
`GlobalSearchRead` contract: verified data, confirmed absence, or temporary
unavailability. Read errors never count as proof of deletion. Cancellation and
`changedSources` escape this boundary rather than publishing superseded/stale data.

`GlobalSearchResponse` returns verified matches plus `unavailableKinds`, including
when there are zero verified matches. Each failed Chat evidence check excludes
only that candidate; other verified candidates of the same kind remain eligible.
The refill loop still fills result slots after excluded candidates. The legacy array-returning `search`
API returns available matches, but throws `unavailableSources` when there are no
matches and completeness cannot be established. New UI callers use the response
API so a partial result is never presented as an exhaustive absence of matches.

Destination resolution uses the same read boundary and revalidates source content:
missing/stale evidence returns `missing`, failed verification returns `unavailable`,
and only verified destinations may open. Neither outcome wipes unrelated search
results. Destination and evidence lookups use read-only source-store connections,
which cannot recreate a missing database or run store migrations. These policies
do not repair or mutate source records; the rebuildable search index retains its
existing separate initialization/repair lifecycle.

The worker keeps one main search service across filter changes.
Its
persistent monitor uses SQLite data versions to detect writes.
Results use a shared `GlobalSearchResult` envelope
with kind, source ID, date, title, excerpt, app identity, and media availability.
Queries apply type, exact app/bundle, and half-open date filters before limits;
an empty type selection returns nothing. Text is escaped as a literal FTS phrase.

This first implementation returns a bounded first page (at most 200 validated hits
per store, at most 200 results; invalid derived candidates may require additional
SQL batches), not a complete export. Independent BM25 corpus
scores are not directly compared: title-match tiers, recency and stable IDs order
the merged candidates. The dashboard sidebar and ⌘F, except on Settings, now open a shared search panel
with typed filters, calendar-based date ranges and exact app-name/bundle filters.
The panel displays up to 100 matches and labels that cap; a shared pagination
cursor remains follow-up work. Existing destination-specific search tools remain
available in their own views.

`GlobalSearchPresentation` discards superseded requests and preserves the selected
source identity during live refresh. While visible, the panel calls the worker's
`changeToken` every five seconds. The worker's single persistent main-database
monitor derives that revision from SQLite `data_version` and file identity. The panel
reruns the bounded current query when the revision changes and retries partial
responses every 30 seconds. Partial responses show a compact availability notice and
Retry action alongside usable results. Changing the query cancels that polling task.
Empty partial responses are distinguished from complete zero-match responses. Navigation resolves
fresh records through source-owned APIs on `GlobalSearchWorker`; deleted sources
cannot open from old snippets. Short writing records open as selectable text,
while meetings and chats open their existing destinations.
Source validation still runs when opening a result.
An open text preview distinguishes confirmed source absence from transient read
failure. Read failures retain the displayed text, show a retry status, disable the
Copy action until verification succeeds, and retry on the next poll. Closing or
replacing the preview invalidates in-flight reads.
The search panel does not mutate source content. “Copy text” copies the displayed
text preview to the system clipboard at the user's request.

### Shared history task access (no additional history tables)

`transcriber-cli history sample` calls `TranscriberHistoryAccess.sample`.
`transcriber-cli history read` calls `TranscriberHistoryReader.read`. App Chat
discovery and pagination use `ChatLibraryTools` with `GlobalSearchIndex.historyIDs`.
Its document loader uses `TranscriberHistoryReader.read` with `fullText: true` for
dictations, commands and chat, but direct `DictationStore` reads for Quill and
Cotypist. These paths have different bounds and validation and are not one shared
app/CLI sampler. They reuse existing source tables, not a copied history database.
`TranscriberHistorySource` preserves the existing
history object's JSON keys and kind values; its revision includes the entire
source text even when the returned text is truncated at 16 KB. CLI consumers must
honor `textIsTruncated` and the packet's explicit partial-coverage notice.

Versioned task definitions live in code (`TranscriberHistoryTask`/`TranscriberHistorySkill`),
not in SQLite. Resume work, Project brief and Follow-ups invoked in Chat use ordinary
persisted chat turns, history and evidence dependencies; they add no separate
task-results table or CloudKit field.

CLI exports are explicit commands. Separately, when `autoExportMarkdownEnabled` is
true, `MeetingMarkdownAutoExporter.exportIfConfigured` schedules detached utility
work after meeting persistence. With a nonempty absolute
`autoExportMarkdownFolderPath`, it writes the completed meeting in the format
selected by `autoExportFileFormat` to that folder. Its `meeting-markdown-export.log`
and `meeting-markdown-export-index.json` files live in Application Support.

Tagged skill requests are ordinary local meeting chat turns.
Session JSON records `allowsRequestedMeetingDiscovery` for new implicit drafts. A manual scope choice clears it; older sessions without the field keep their existing scope. The per-turn discovery permission is stored in `skillRecentMeetingScope` for ordinary and tagged turns. Discovered title citations use the `title` source kind and the meeting revision. Model-supplied date filters are tool arguments scoped to a single call. Older turns may also carry their original selection in `composerScopeAtSend`.

`skillTitle` and `skillRecentMeetingScope` capture the displayed skill and the
allowed recent-meeting lookup scope. Older turns decode with both fields absent.
Meeting citations use the existing dependency table. For day-history reads,
`meeting_chat_history_dependencies(turn_id, kind, source_id, parent_id)` stores
identities and propagates them to subsequent turns using that conversation.
Source changes invalidate derived turns.


General Chat history discovery uses `global_search_documents` and its FTS index. The temporary result handles and cursors live only for a provider attempt. The existing `meeting_chat_history_dependencies` table also accepts `quillSession` and `cotypistSession` for whole-source reads. Source invalidation applies to the saved answer and dependent conversation history. The dependency-removal trigger computes the transitive chat dependency closure before clearing answers; it does not rely on SQLite recursive triggers being enabled. The transaction-local worklist `meeting_chat_history_invalidations` snapshots affected turn/session IDs before any mutation, restricts rolling-summary and generated-title cleanup to those sessions, and is emptied before the trigger returns; it stores no content and is not a retrieval source. Trigger replacement runs in a write transaction so concurrent source mutations cannot bypass invalidation during migration.

General Chat SQL materializes permitted columns into an ephemeral SQLite database. SQL meeting dependencies use kind `sqlMeeting`; edits or deletion invalidate dependent chat answers. No model-authored statement executes on a user database. Materialization, query execution and dependency publication share a ten-second work deadline and a 100,000-row projection ceiling (at most one extra row detects overflow); failed/cancelled dependency publication rolls back. The writer transaction has a two-second sub-budget and reuses its insert statement. These limits return an explicit query error, never partial aggregate results.

