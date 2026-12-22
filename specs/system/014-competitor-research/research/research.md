---
title: "Competitor Research: What Skilled Transcriber Can Learn From Seven Open-Source Meeting Apps"
description: "Merged synthesis of a five-lineage research run that compared Biscotti, Meetily, Anarlog, Minutes, Humla, Shiyin and Meeting Transcriber with the Skilled Transcriber app and the Skilled Transcriber Meetings skill. It ranks ideas by value against effort with file and line evidence on both sides."
trigger_phrases:
  - "competitor research"
  - "Skilled Transcriber competitor ideas"
  - "meeting app comparison"
  - "ranked ideas for the Skilled Transcriber fork"
importance_tier: "normal"
contextType: "research"
---
# Competitor Research: What Skilled Transcriber Can Learn From Seven Open-Source Meeting Apps

Merged synthesis of the fan-out run in this folder. Five lineages ran 40 iterations in total. Each lineage keeps its own evidence under `lineages/<label>/iterations/`.

---

## 1. EXECUTIVE SUMMARY

Skilled Transcriber is ahead of all seven competitors on breadth. It ships the widest local transcription catalogue, split microphone and system tracks, a local person directory with merge and undo, a JSON agent CLI and scoped export. [SOURCE: transcriber-app/native/TranscriberNative/Sources/TranscriberApp/Models.swift:247] [SOURCE: transcriber-app/native/TranscriberNative/Sources/TranscriberCLI/TranscriberCLI.swift:331]

The gaps are narrow and they cluster in three places.

1. **Names and terms in meeting transcripts.** The personal dictionary runs on dictation and skips meeting chunks by design. Nothing reaches the Whisper decoder as a hint either. [SOURCE: transcriber-app/native/TranscriberNative/Sources/TranscriberApp/TranscriptionRuntime.swift:1626] [SOURCE: transcriber-app/native/TranscriberNative/Sources/TranscriberApp/WhisperCppBackend.swift:244]
2. **Trust in the summary and the recording.** No summary says how much of the transcript it read. No meeting records that the remote side was silent. Minutes does both. [SOURCE: specs/system/context/repositories/minutes/crates/core/src/summarize.rs:45] [SOURCE: specs/system/context/repositories/minutes/crates/core/src/health.rs:249]
3. **Who said what.** A transcript line stores a rendered label and no identity. The roster reaches the summary prompt as context only. No competitor idea about speaker names can land before a line carries a speaker key. [SOURCE: transcriber-app/native/TranscriberNative/Sources/TranscriberCore/DictationStore.swift:198] [SOURCE: transcriber-app/native/TranscriberNative/Sources/TranscriberApp/MeetingSummaryClient.swift:657]

Three changes give the most value for the least work: apply the dictionary to meeting transcripts after chunk reconciliation, add a coverage line to summaries and recaps and write skill recipes over the CLI and export surfaces Skilled Transcriber already has. Section 6 ranks 15 ideas and a second tier.

Two licences forbid code reuse. Biscotti is PolyForm Perimeter 1.0.1 and Shiyin is AGPL-3.0. Every idea from those two is a design to rebuild. The other five are MIT. [SOURCE: specs/system/context/repositories/Biscotti/LICENSE.md:1] [SOURCE: specs/system/context/repositories/Shiyin/LICENSE:1]

---

## 2. SCOPE AND METHOD

The run read `specs/system/context/repositories/` (seven shallow clones), `transcriber-app/` and the git-tracked skill documents of this repository. It read no meeting content, no local settings and no application data. It ran no Skilled Transcriber command.

| Lineage | Model | Iterations | Seed question | Result |
|---|---|---|---|---|
| `deepseek-1` | DeepSeek V4.1 Flash, max | 10 of 10 | Detection and recording, then privacy, licence and ranking | Complete |
| `deepseek-2` | DeepSeek V4.1 Flash, max | 10 of 10 | Transcription models, vocabulary and post-processing | Complete |
| `deepseek-3` | DeepSeek V4.1 Flash, max | 10 of 10 | Diarization and persistent speaker identity | Complete |
| `luna-1` | GPT-6 Luna, max | 5 of 5 | Summaries, templates, search and retrieval | Complete |
| `luna-2` | GPT-6 Luna, max | 5 of 5 | MCP, CLI, automation APIs, export and storage | Complete. Iterations 1 and 2 are recorded as partial timeouts |

No lineage failed on gateway credit, so no iteration was rerouted. The orchestrator added six focus questions to the two Luna inboxes during the run: four for thin repository coverage and two for a licence correction. `luna-2` spent its third iteration on that correction.

The orchestrator then opened every file and line cited in this document. Section 9 lists what that check changed.

---

## 3. COMPETITORS AT A GLANCE

| Repository | Stack | Licence | What stands out |
|---|---|---|---|
| Biscotti | Swift, WhisperKit, SpeakerKit | PolyForm Perimeter 1.0.1 | Host-clock track alignment, per-app detection state machine, voiceprint evidence block for the summariser |
| Meetily | Rust and Tauri, whisper.cpp, Parakeet | MIT (community edition) | One provider trait for all engines, bounded worker pool. MCP, CLI, API and rich export are paid tier |
| Anarlog | Rust, 157 crates | MIT outside `enterprise/` | Elimination naming against the roster, default ignore list, per-series default template, reviewable CLI edits |
| Minutes | Rust and Tauri, whisper.cpp, Parakeet | MIT | Summary coverage record, capture health, whisper-guard, typed vocabulary, zero-false-corrections harness, 34 MCP tools |
| Humla | Rust and Tauri, FluidAudio sidecar | MIT | Diarization segment cleaning, six read-only MCP tools with no port, record links for launchers |
| Shiyin | Swift, FluidAudio | AGPL-3.0 | Five read-only MCP tools, review items in the notes prompt, voiceprints learned from confirmed names only, full meeting bundle |
| Meeting Transcriber | Swift, WhisperKit, Parakeet TDT v3 | MIT | Decoder vocabulary prompt with a token budget, CTC keyword boosting, loopback automation API, Stream Deck guide, quality baseline gate |

Licence lines were read directly: [SOURCE: specs/system/context/repositories/meetily/LICENSE.md:1] [SOURCE: specs/system/context/repositories/anarlog/LICENSE:1] [SOURCE: specs/system/context/repositories/minutes/LICENSE:1] [SOURCE: specs/system/context/repositories/humla/LICENSE:1] [SOURCE: specs/system/context/repositories/meeting-transcriber/LICENSE:1]

---

## 4. TRANSCRIBER TODAY

- **Detection.** A candidate carries a set of evidence such as microphone, camera, browser URL, calendar event and dedicated app. Prompts are suppressed for a fixed 120 seconds. [SOURCE: transcriber-app/native/TranscriberNative/Sources/TranscriberApp/MeetingCandidateResolver.swift:28] [SOURCE: transcriber-app/native/TranscriberNative/Sources/TranscriberApp/MeetingMonitor.swift:88]
- **Auto-record.** The fork patch starts a recording for a detected candidate on an enabled platform and remembers one attempted suppression id. [SOURCE: transcriber-app/fork/patches/0001-auto-record-detected-meetings.patch:81]
- **Recording.** Microphone and system audio stay separate tracks. Microphone frames carry a host-clock start frame. System samples are stamped at delivery and their chunk timeline counts samples. [SOURCE: transcriber-app/native/TranscriberNative/Sources/TranscriberApp/MeetingSession.swift:1417] [SOURCE: transcriber-app/native/TranscriberNative/Sources/TranscriberApp/MeetingSession.swift:1427]
- **Transcription.** One catalogue composes Apple Speech, Parakeet, Whisper and more than ten further engines. Saved audio is read in five-second windows with overlap. [SOURCE: transcriber-app/native/TranscriberNative/Sources/TranscriberApp/Models.swift:247] [SOURCE: transcriber-app/native/TranscriberNative/Sources/TranscriberApp/MeetingRecordingTranscriber.swift:227]
- **Vocabulary.** `CustomWordMatcher.apply` runs an exact match and then a fuzzy match and returns a plain string. Dictation calls it. Meeting chunks skip it. The skill documents the gap and works around it with a reading copy and a review loop. [SOURCE: transcriber-app/native/TranscriberNative/Sources/TranscriberCore/CustomWordMatcher.swift:79] [SOURCE: transcriber-app/native/TranscriberNative/Sources/TranscriberApp/TranscriptionRuntime.swift:1539] [SOURCE: references/templates-and-vocabulary.md:62]
- **Diarization.** Attribution sums overlap per speaker with a nearest-speaker fallback. Labels are rebuilt in first-appearance order on every render. Speaker identities are never shared across jobs. [SOURCE: transcriber-app/native/TranscriberNative/Sources/TranscriberApp/SpeakerAttribution.swift:41] [SOURCE: transcriber-app/native/TranscriberNative/Sources/TranscriberApp/TranscriptFormatter.swift:75] [SOURCE: transcriber-app/native/TranscriberNative/Sources/TranscriberApp/MeetingRecordingTranscriber.swift:167]
- **Summaries.** The base instructions forbid invented facts. Hand-typed notes are passed as first-class context. The roster is passed with a rule against inferring who spoke. Claude Code input is capped at 10 MB. [SOURCE: transcriber-app/native/TranscriberNative/Sources/TranscriberApp/MeetingSummaryClient.swift:225] [SOURCE: transcriber-app/native/TranscriberNative/Sources/TranscriberApp/MeetingSummaryClient.swift:628] [SOURCE: transcriber-app/native/TranscriberNative/Sources/TranscriberCore/ClaudeCodeSummarizer.swift:72]
- **Templates.** One global default template id exists and each meeting snapshots its template. A calendar occurrence keeps a series id. [SOURCE: transcriber-app/native/TranscriberNative/Sources/TranscriberApp/Models.swift:2295] [SOURCE: transcriber-app/native/TranscriberNative/Sources/TranscriberCore/StorageModels.swift:412]
- **Search.** Chat retrieval is local and lexical with scope filters and stored citations. [SOURCE: transcriber-app/native/TranscriberNative/Sources/TranscriberCore/MeetingChatRetrieval.swift:20]
- **Automation.** The app ships `transcriber-cli` with a versioned JSON spec, Shortcuts, App Intents and post-meeting hooks. It ships no MCP server and no local HTTP server. A search of `transcriber-app/` for either found nothing. [SOURCE: transcriber-app/README.md:110] [SOURCE: transcriber-app/native/TranscriberNative/Sources/TranscriberCLI/TranscriberCLI.swift:331]
- **Export and storage.** Export is scoped by content and by format. An auto-exporter writes Markdown to a chosen folder. Data sits in SQLite with audio on disk. [SOURCE: transcriber-app/native/TranscriberNative/Sources/TranscriberApp/MeetingMarkdownAutoExporter.swift:36] [SOURCE: transcriber-app/database-schema.md:224]
- **Privacy.** Anonymous analytics go to TelemetryDeck with an off switch in About. The privacy page names TelemetryDeck and the switch. [SOURCE: transcriber-app/native/TranscriberNative/Sources/TranscriberApp/AboutView.swift:126] [SOURCE: transcriber-app/docs/privacy.html:168]

---

## 5. FINDINGS BY AREA

### 5.1 Meeting detection

Skilled Transcriber's evidence model is the most complete of the eight. Biscotti debounces a per-app state machine at 3 seconds to start and 8 seconds to stop. Minutes requires a call-app process and a held microphone together and narrows the microphone signal to that app's process family. Anarlog ships a default ignore list with a 10-minute cooldown and a 15-second threshold. Shiyin offers to stop when every app that used the microphone goes quiet. Meetily has no detection. [SOURCE: specs/system/context/repositories/Biscotti/Packages/BiscottiKit/Sources/MeetingDetection/MeetingDetector.swift:13] [SOURCE: specs/system/context/repositories/minutes/tauri/src-tauri/src/call_detect.rs:3] [SOURCE: specs/system/context/repositories/anarlog/apps/desktop-gpui/src/meeting/automation/detect.rs:12] [SOURCE: specs/system/context/repositories/Shiyin/Sources/Shiyin/Services/MeetingDetector.swift:105]

What Skilled Transcriber can take: an ignore list with a visible cooldown and a two-signal gate in front of the fork's auto-record.

### 5.2 Recording

Biscotti computes the silent frames needed to align the system track to the microphone anchor from host time. Minutes records live remote silence as a capture warning on the meeting. Shiyin pauses the microphone alone and stores the hold spans. Shiyin also keeps recording when one source fails to start and warns about it. [SOURCE: specs/system/context/repositories/Biscotti/Packages/AudioCapture/Sources/AudioCapture/AudioFrameCount.swift:34] [SOURCE: specs/system/context/repositories/minutes/crates/core/src/health.rs:249] [SOURCE: specs/system/context/repositories/Shiyin/Sources/Shiyin/Capture/Recorder.swift:358]

What Skilled Transcriber can take: a capture health note per meeting first, then a measured test of track alignment before any alignment patch.

### 5.3 Transcription models

No competitor has a wider catalogue. The useful ideas are guards and gates. Minutes ships a whisper-guard layer for silence loops, phantom music tags, foreign-script drift and glued voice commands. Meeting Transcriber commits a quality baseline with a tolerance. Minutes gates name correction on zero false corrections over a synthetic corpus. Skilled Transcriber tests cleanup and has no transcription quality gate. [SOURCE: specs/system/context/repositories/minutes/crates/whisper-guard/src/lib.rs:3] [SOURCE: specs/system/context/repositories/minutes/crates/core/src/name_eval.rs:40] [SOURCE: transcriber-app/native/TranscriberNative/Sources/TranscriberApp/WhisperCppBackend.swift:218]

### 5.4 Custom vocabulary

This is the largest gap. Three layers exist across the competitors.

- **Decoder hint.** Meeting Transcriber sends a vocabulary prompt to Whisper with a 32-token budget and caps of 256 terms and 512 bytes per term. Biscotti sends an empty list to an engine with no support. [SOURCE: specs/system/context/repositories/meeting-transcriber/app/MeetingTranscriber/Sources/WhisperVocabularyPrompt.swift:12] [SOURCE: specs/system/context/repositories/Biscotti/Packages/BiscottiKit/Sources/TranscriptionService/TranscriptionService.swift:195]
- **Bounded correction rules.** Meeting Transcriber caps its rules file and reports active, ignored and too-large counts. [SOURCE: specs/system/context/repositories/meeting-transcriber/app/MeetingTranscriber/Sources/TerminologyNormalizer.swift:8]
- **Typed registry.** Minutes types each entry by kind and scope and rejects alias conflicts at load. [SOURCE: specs/system/context/repositories/minutes/crates/core/src/vocabulary.rs:42]

Skilled Transcriber has the correction layer for dictation only. Meetings get neither layer.

### 5.5 Diarization and speaker identity

Humla cleans diarization output before attribution: it merges same-speaker turns under a 250 ms gap and drops short contained noise under 600 ms. Anarlog names the last unnamed speaker by elimination when the speaker count equals the roster count. Minutes labels every name with its source, including a value for bleed-degraded audio. Shiyin, Minutes, Biscotti and Meeting Transcriber keep voiceprints across meetings. Meeting Transcriber requires a distance threshold and a winner margin before it assigns a saved name. [SOURCE: specs/system/context/repositories/humla/src-tauri/src/diarize.rs:25] [SOURCE: specs/system/context/repositories/anarlog/crates/voiceprint/src/matching.rs:143] [SOURCE: specs/system/context/repositories/minutes/crates/core/src/diarize.rs:306] [SOURCE: specs/system/context/repositories/meeting-transcriber/app/MeetingTranscriber/Sources/SpeakerMatcher.swift:10]

Skilled Transcriber already owns the names: a person directory, participant snapshots and a suggestion table with quoted evidence. The missing piece is the join from a transcript line to a person. [SOURCE: transcriber-app/database-schema.md:351]

### 5.6 Summaries and templates

Minutes returns a coverage record with every summary: bytes read, chunks planned and chunks completed. Shiyin's notes prompt sends uncertain names, owners and deadlines to at most eight review items with a time anchor. Anarlog lets a recurring series keep its own default template. Anarlog also tests each built-in template with a fixture. [SOURCE: specs/system/context/repositories/minutes/crates/core/src/summarize.rs:45] [SOURCE: specs/system/context/repositories/Shiyin/Sources/Shiyin/Notes/NotesPrompt.swift:71] [SOURCE: specs/system/context/repositories/anarlog/docs/customize-summaries.mdx:14]

Skilled Transcriber has none of the three. Its templates, note handling and prompt rules are otherwise level or ahead.

### 5.7 Search and retrieval

Minutes keeps a vector index with revision checks. Humla combines full-text and semantic search in a chat loop. Shiyin expands a question into three to eight keywords plus date bounds before it searches. Skilled Transcriber is lexical only. [SOURCE: specs/system/context/repositories/minutes/crates/core/src/semantic_search.rs:23] [SOURCE: specs/system/context/repositories/Shiyin/Sources/Shiyin/Notes/AskPrompt.swift:97]

### 5.8 MCP, CLI and automation

Four competitors ship an MCP server in open code: Shiyin (five read-only tools over stdio), Humla (six read-only tools, no port, off until enabled), Minutes (34 tools that include recording control) and Anarlog (a stdio command in its CLI). Meeting Transcriber ships a loopback HTTP API that is off by default and uses one bearer token for reads and writes. Meetily lists MCP, CLI and API as paid tier. [SOURCE: specs/system/context/repositories/Shiyin/Sources/Shiyin/MCP/MCPTools.swift:12] [SOURCE: specs/system/context/repositories/humla/README.md:88] [SOURCE: specs/system/context/repositories/minutes/README.md:101] [SOURCE: specs/system/context/repositories/meeting-transcriber/docs/automation-api.md:3] [SOURCE: specs/system/context/repositories/meetily/README.md:47]

Anarlog's CLI writes agent edits as reviewable proposals. Skilled Transcriber's notes command writes at once.

### 5.9 Export and storage

Minutes stores meetings as Markdown with YAML frontmatter that any tool can read. Shiyin exports seven formats and one full meeting bundle. Anarlog exports Markdown or JSON from its CLI. Skilled Transcriber exports per meeting and has no bulk or bundle export. [SOURCE: specs/system/context/repositories/minutes/README.md:120] [SOURCE: specs/system/context/repositories/Shiyin/README.md:61] [SOURCE: specs/system/context/repositories/anarlog/apps/cli/src/cli.rs:283]

### 5.10 Privacy

Humla's MCP returns no audio and binds no port. Shiyin excludes voiceprints from its bundle. Meeting Transcriber sets speaker embeddings to owner-only file access. Meetily ships analytics off by default. Skilled Transcriber's own rule already keeps people and participant data local and out of sync, telemetry and prompts. [SOURCE: specs/system/context/repositories/humla/README.md:93] [SOURCE: specs/system/context/repositories/meetily/frontend/src-tauri/src/analytics/analytics.rs:45] [SOURCE: transcriber-app/database-schema.md:236]

---

## 6. RANKED IDEAS

Effort: S is under a day, M is one to three days, L is a week or more. Route: P is a fork patch in `transcriber-app/fork/patches/`, S is a change to this skill. Paths under `Sources/` are short for `transcriber-app/native/TranscriberNative/Sources/`.

| # | Idea | Shown in | Skilled Transcriber today | Value | Effort | Route | Licence |
|---|---|---|---|---|---|---|---|
| 1 | Apply the personal dictionary to meeting transcripts after chunk reconciliation, with a record of which entries fired | Meeting Transcriber `app/MeetingTranscriber/Sources/TerminologyNormalizer.swift:8`, Minutes `crates/core/src/name_eval.rs:40` | Dictation applies it at `Sources/TranscriberApp/TranscriptionRuntime.swift:1539`. Meetings skip it at `:1626` | Very high | M | P | MIT |
| 2 | Coverage line on every summary and recap: how much of the transcript was read | Minutes `crates/core/src/summarize.rs:45` | No coverage record. Input cap at `Sources/TranscriberCore/ClaudeCodeSummarizer.swift:72` | Very high | S | P and S | MIT |
| 3 | Skill recipes over the existing CLI, Shortcuts, hooks and exports | Humla `README.md:88`, Minutes `README.md:101` | Surfaces exist at `transcriber-app/README.md:110` | High | S | S | None, no code |
| 4 | Vocabulary hint to the Whisper decoder with a token budget and an engine capability gate | Meeting Transcriber `app/MeetingTranscriber/Sources/WhisperVocabularyPrompt.swift:12`, Biscotti `Packages/BiscottiKit/Sources/TranscriptionService/TranscriptionService.swift:195` | Decode options carry no prompt at `Sources/TranscriberApp/WhisperCppBackend.swift:244` | Very high | M | P | MIT route. Biscotti is design only |
| 5 | Clean diarization segments before attribution: merge short gaps, drop contained noise | Humla `src-tauri/src/diarize.rs:25` | Raw segments go straight to `Sources/TranscriberApp/SpeakerAttribution.swift:41` | High | S | P | MIT |
| 6 | "To verify" block in notes: at most eight uncertain names, owners and dates with a time anchor | Shiyin `Sources/Shiyin/Notes/NotesPrompt.swift:71` | Base instructions at `Sources/TranscriberApp/MeetingSummaryClient.swift:225` have no such list | High | S | S, through the template prompt | AGPL, design only |
| 7 | Whisper failure guards: silence loops, phantom tags, script drift | Minutes `crates/whisper-guard/src/lib.rs:3` | One narrow zero-duration guard at `Sources/TranscriberApp/WhisperCppBackend.swift:218` | High | S to M | P | MIT |
| 8 | Default ignore list and a configurable cooldown for detection prompts | Anarlog `apps/desktop-gpui/src/meeting/automation/detect.rs:12` | Fixed 120 second suppress at `Sources/TranscriberApp/MeetingMonitor.swift:88` | Medium to high | S | P | MIT |
| 9 | Two-signal gate and a re-arm window in front of auto-record | Minutes `tauri/src-tauri/src/call_detect.rs:3` | Fork patch gates on platform and one suppression id at `transcriber-app/fork/patches/0001-auto-record-detected-meetings.patch:81` | High | S to M | P, extends patch 0001 | MIT |
| 10 | Capture health note per meeting: remote side silent, one source lost | Minutes `crates/core/src/health.rs:249` | Live health events exist at `Sources/TranscriberApp/MeetingSystemAudioWatchdog.swift:3`. No per-meeting record was found | High | S to M | P | MIT |
| 11 | Read-only MCP adapter over the CLI: list, search, notes, transcript, action items | Shiyin `Sources/Shiyin/MCP/MCPTools.swift:12`, Humla `README.md:88`, Minutes `crates/mcp/src/capabilities.ts:23` | CLI only at `Sources/TranscriberCLI/TranscriberCLI.swift:331` | High | M | P, or a script in this skill | Humla and Minutes MIT. Shiyin design only |
| 12 | Speaker key per transcript line with a rename path and a source label per name | Minutes `crates/core/src/diarize.rs:306` | `speaker TEXT` at `Sources/TranscriberCore/DictationStore.swift:198` | High, and the gate for 13 | L | P | MIT |
| 13 | Name the last unnamed speaker by elimination against the roster, as a suggestion | Anarlog `crates/voiceprint/src/matching.rs:143` | Roster is prompt context only at `Sources/TranscriberApp/MeetingSummaryClient.swift:657` | Very high | S after 12 | P | MIT |
| 14 | Default template per recurring series | Anarlog `docs/customize-summaries.mdx:14` | One global default at `Sources/TranscriberApp/Models.swift:2295`. Series id exists at `Sources/TranscriberCore/StorageModels.swift:412` | Medium to high | M | P | MIT, community docs |
| 15 | Versioned bulk export or meeting bundle with a manifest | Shiyin `README.md:61`, Minutes `README.md:120` | Per-meeting export at `Sources/TranscriberApp/MeetingMarkdownAutoExporter.swift:36` | Medium to high | M | P, or a script in this skill | Minutes MIT. Shiyin design only |

**Second tier.** These are real but cost more or need a measurement first.

| Idea | Shown in | Why it waits |
|---|---|---|
| Host-clock alignment of the system track | Biscotti `Packages/AudioCapture/Sources/AudioCapture/AudioFrameCount.swift:34` | Skilled Transcriber already stamps host frames. Build a sync test first. PolyForm, design only |
| Local voiceprint library keyed to the person directory | Shiyin, Minutes `crates/core/src/voice.rs:34`, Meeting Transcriber `SpeakerMatcher.swift:10` | Needs idea 12 first. Weeks of work. Biometric data needs consent, deletion and a calibration on confirmed names |
| Optional semantic search beside the lexical index | Minutes `crates/core/src/semantic_search.rs:23` | L. Model lifecycle, reindexing and privacy scope |
| Transcription quality baseline in tests | Meeting Transcriber `Tests/Quality/QualityBaselineGate.swift:14` | M. Needed before a correction gate can be tuned |
| Reviewable proposals for agent note edits | Anarlog `apps/cli/src/cli.rs:95` | M to L. The skill already asks before it writes |
| Mic-only pause with stored hold spans | Shiyin `Sources/Shiyin/Capture/Recorder.swift:358` | M. AGPL, design only |
| Bounded worker pool for post-meeting transcription | Meetily `frontend/src-tauri/src/whisper_engine/parallel_processor.rs:134` | M. No measured problem in Skilled Transcriber yet |
| Live caption file for real-time agents | Meeting Transcriber `docs/live-transcript.md:21` | Plaintext on disk. Needs a concrete use |
| Local HTTP control API | Meeting Transcriber `docs/automation-api.md:3` | High security cost. The CLI and Shortcuts cover the need |
| Offer a retry with the surviving audio source when one fails to start | Shiyin `Sources/Shiyin/Capture/Recorder.swift:521` | M. AGPL, design only. Skilled Transcriber tears down on a start error today |
| Local keyword and date expansion for cross-meeting questions | Shiyin `Sources/Shiyin/Notes/AskPrompt.swift:97` | M. Must not add a hidden model call |

**Skill changes that need no app release:** ideas 3 and 6, the recap half of idea 2 and a script form of ideas 11 and 15.

---

## 7. LICENCE POSTURE

| Repository | Licence | What it permits |
|---|---|---|
| Biscotti | PolyForm Perimeter 1.0.1 | Read and learn. No code reuse and no port, because Skilled Transcriber competes with it |
| Shiyin | AGPL-3.0 | Read and learn. Copied code would pull the combined work under AGPL |
| Meetily | MIT, community edition | Port with the notice. Paid-tier features are not in the repository |
| Anarlog | MIT outside `enterprise/` | Port with the notice. The `enterprise/` tree is commercial |
| Minutes | MIT | Port with the notice |
| Humla | MIT | Port with the notice |
| Meeting Transcriber | MIT | Port with the notice |

Skilled Transcriber is MIT. [SOURCE: transcriber-app/LICENSE:1] [SOURCE: specs/system/context/repositories/anarlog/LICENSING.md:5]

For ideas 4, 6, 11 and 15 an MIT repository shows the same behaviour as the restricted one. Build from the MIT source or from the framework's own API.

---

## 8. COVERAGE PER REPOSITORY

Counts are path mentions in the 40 iteration files that point into each clone or into `transcriber-app/`.

| Repository | `deepseek-1` | `deepseek-2` | `deepseek-3` | `luna-1` | `luna-2` | Total citations | Distinct files | Iterations that cite it |
|---|---|---|---|---|---|---|---|---|
| Biscotti | 43 | 39 | 23 | 16 | 6 | 127 | 38 | 28 of 40 |
| Meetily | 25 | 14 | 3 | 17 | 11 | 70 | 21 | 20 of 40 |
| Anarlog | 38 | 6 | 6 | 31 | 11 | 92 | 27 | 17 of 40 |
| Minutes | 38 | 63 | 17 | 45 | 13 | 176 | 37 | 27 of 40 |
| Humla | 33 | 15 | 14 | 21 | 12 | 95 | 26 | 24 of 40 |
| Shiyin | 26 | 3 | 27 | 25 | 16 | 97 | 22 | 21 of 40 |
| Meeting Transcriber | 20 | 28 | 7 | 25 | 32 | 112 | 34 | 24 of 40 |
| Skilled Transcriber | 154 | 98 | 119 | 73 | 20 | 464 | 68 | 39 of 40 |

Meetily got the least depth. Most of its integration features are paid tier and absent from the clone. It also has no meeting detection, so three of the six seed questions had little to read there.

---

## 9. WHERE THE LINEAGES DISAGREED

| Topic | DeepSeek lineages | Luna lineages | Checked result |
|---|---|---|---|
| Dictionary in meetings | Treated the matcher as a general post-transcription step | `luna-1` found that meeting chunks skip it | Luna is right. See `TranscriptionRuntime.swift:1626`. This moved the idea to rank 1 |
| Shiyin and Humla licences | Shiyin AGPL-3.0, Humla MIT | Both Luna lineages swapped them in iteration 1 | DeepSeek is right. Both Luna lineages corrected it after a steering question |
| Track alignment | `deepseek-1` ranked it first as a missing feature | `luna-1` called it a hypothesis that needs a sync test | Luna is closer. Skilled Transcriber stamps host frames at `MeetingSession.swift:1417`, so it moved to the second tier |
| Skilled Transcriber has no MCP server | Stated as a finding | Declined to claim an absence | A search of `transcriber-app/` found none, so the DeepSeek claim holds |
| Detection changes | `deepseek-1` proposed four detection ideas | `luna-1` advised against detector work | Kept two small ones, because the fork already auto-records |
| Elimination naming effort | `deepseek-1` said under a day | `deepseek-3` said the speaker key comes first and takes weeks | Split into ideas 12 and 13 |
| Best first step for automation | A fork MCP adapter | Skill recipes first | Both kept. Recipes rank higher because they cost less |
| Voiceprint library | `deepseek-3` ranked it fifth of seven in its area | `luna-1` ranked it second in its capture pass and ninth overall | Second tier. Both agree it is weeks of work |
| Read-only MCP adapter | `deepseek-1` ranked it as a high-value patch | `luna-2` ranked it second. `luna-1` ranked it last and only on proven demand | Rank 11. The CLI already serves agents with shell access |
| Skill changes | Read the skill references and proposed skill rules | `luna-1` read no skill document and proposed fork patches only | Skill routes in section 6 rest on DeepSeek evidence and the orchestrator's reading |
| Top idea for summaries | Coverage line | Per-series default template | Both kept, at ranks 2 and 14. Coverage costs less |

The spot-check also refuted two DeepSeek claims. Both ideas were dropped. The privacy page does name TelemetryDeck. The summary prompt already treats hand-typed notes as first-class context. [SOURCE: transcriber-app/docs/privacy.html:168] [SOURCE: transcriber-app/native/TranscriberNative/Sources/TranscriberApp/MeetingSummaryClient.swift:628]

---

## 10. RECOMMENDATIONS

1. Plan ideas 1 and 4 as one vocabulary packet. Idea 1 is the safer first patch. Upstream issue 414 asks for the same thing, so check upstream before patching.
2. Ship ideas 3 and 6 and the recap half of idea 2 in this skill. None needs an app release.
3. Extend fork patch 0001 with ideas 8 and 9.
4. Treat ideas 12 and 13 as one design. Upstream issue 638 covers renaming, so check it first.
5. Measure before building anything in the second tier.

---

## Eliminated Alternatives

| Approach | Reason eliminated | Evidence | Iteration(s) |
|---|---|---|---|
| Add more transcription engines | Skilled Transcriber's catalogue is already the widest of the eight | `transcriber-app/native/TranscriberNative/Sources/TranscriberApp/Models.swift:247` | deepseek-2: 1 |
| Port Biscotti code for alignment, vocabulary or voiceprints | PolyForm Perimeter excludes competing use | `specs/system/context/repositories/Biscotti/LICENSE.md:1` | deepseek-2: 3, deepseek-3: 7 |
| Port Shiyin code for MCP, voiceprints or notes prompts | AGPL-3.0 | `specs/system/context/repositories/Shiyin/LICENSE:1` | deepseek-3: 7, luna-2: 3 |
| Mix microphone and system audio into one stream | The split carries the "You" attribution | `transcriber-app/native/TranscriberNative/Sources/TranscriberApp/TranscriptFormatter.swift:21` | deepseek-1: 3, deepseek-3: 9, luna-1: 2 |
| Copy a competitor's voiceprint threshold | Thresholds differ per embedder and metric | `specs/system/context/repositories/Biscotti/Packages/BiscottiKit/Sources/VoiceprintMatching/VoiceprintConfig.swift:24` | deepseek-3: 3, 6 |
| Gate a Whisper segment on its own no-speech probability | The decoder would certify its own output | `lineages/deepseek-2/iterations/iteration-009.md` | deepseek-2: 9 |
| Apply the fuzzy matcher inside each meeting chunk | It breaks boundary reconciliation and segment text | `transcriber-app/native/TranscriberNative/Sources/TranscriberApp/TranscriptionRuntime.swift:1626` | luna-1: 3 |
| Read a platform's roster through Accessibility or a browser extension | Skilled Transcriber already stores the roster. Vendor controls also change | `specs/system/context/repositories/anarlog/browser-meeting-extension/extension/meeting-speakers.js:69` | deepseek-3: 4 |
| Sync speaker names across devices | People data is local only, so the reference would dangle | `transcriber-app/database-schema.md:236` | deepseek-3: 8 |
| Switch a failed local transcription to a hosted provider | It changes the privacy boundary without consent | `lineages/luna-1/iterations/iteration-002.md` | luna-1: 2 |
| Build a local HTTP control API now | One token for reads and writes plus a listener to secure | `specs/system/context/repositories/meeting-transcriber/docs/automation-api.md:3` | luna-2: 4, 5 |
| Replace Markdown templates with a typed schema | Large migration for little gain | `specs/system/context/repositories/meetily/backend/app/transcript_processor.py:34` | luna-1: 1 |
| Privacy-page correction for TelemetryDeck | The page already names it | `transcriber-app/docs/privacy.html:168` | Orchestrator spot-check |
| Weighted block for hand-typed notes | The prompt already treats them as first-class | `transcriber-app/native/TranscriberNative/Sources/TranscriberApp/MeetingSummaryClient.swift:628` | Orchestrator spot-check |
| Adopt Anarlog's crate granularity | 157 crates against six targets buys nothing here | `lineages/deepseek-1/iterations/iteration-002.md` | deepseek-1: 2 |

## Divergence Map

The run used the default convergence mode, so no divergent pivot ran. Breadth came from the expansive frontier.

- **Saturated directions:** model inventory, licence matrix, MCP tool surfaces, diarization landscape.
- **Frontier growth:** six seeded questions. `deepseek-1` opened three depth-2 nodes. `deepseek-3` opened four. `deepseek-2` stayed on its seed for ten iterations.
- **Pivots taken:** none.
- **Pivot failures and overrides:** none.
- **Remaining frontier:** two open nodes in `luna-2` and one in `luna-1` at their iteration cap. They cover cross-app access policy and the Meetily and Shiyin comparison with the skill scripts.
- **Independence note:** `luna-1` wrote its lineage synthesis after a draft of this file existed and it uses the same section layout. Its iterations and its ranking are its own.

## 12. OPEN QUESTIONS

- Does the system track drift against the microphone track in a long meeting? No audio was processed, so this needs a sync test.
- Is a capture health record persisted per meeting anywhere in Skilled Transcriber? The live watchdog exists. A persisted record was not found. The search was not exhaustive.
- What do upstream issues 414 and 638 plan? The run read no network source.
- How large is a safe decoder prompt for each Whisper model in Skilled Transcriber? Meeting Transcriber's 32 tokens is a starting bracket, not a measured value.
- Every effort figure is an estimate from counting touched files. No schedule data exists.

## 13. REFERENCES

- Lineage syntheses: `lineages/deepseek-1/research.md`, `lineages/deepseek-2/research.md`, `lineages/deepseek-3/research.md`, `lineages/luna-1/research.md`, `lineages/luna-2/research.md`
- Iteration evidence: `lineages/<label>/iterations/iteration-NNN.md`
- Merged registry: `findings-registry.json`
- Competitor clones: `specs/system/context/repositories/` (not committed)
- Skilled Transcriber source: `transcriber-app/`
- Skill documents: `references/templates-and-vocabulary.md`, `references/improving-meetings.md`, `references/recaps-and-actions.md`

No `resource-map.md` existed when the run started, so none is cited.

## Convergence Report

- Stop reason: maxIterationsReached
- Total iterations: 40
- Questions answered: 15 / 25
- Remaining questions: 10
- Last 3 iteration summaries: luna-1 run 3: meeting dictionary and vocabulary hints (0.78). luna-1 run 4: agent access, automation and portability (0.7). luna-1 run 5: summary and retrieval stress test (0.67)
- Convergence threshold: 0.05
- Divergence summary: no divergent pivots recorded
- Segment transitions, wave scores and checkpoint metrics are experimental and omitted from the live report.
