---
title: "transcriber-core: Shared Storage, Retrieval and Model Support"
description: "Source folder of the TranscriberCore target, which owns the database stores, meeting chat retrieval, global search, model downloads and credentials."
trigger_phrases:
  - "Skilled Transcriber core package"
  - "dictation store schema"
  - "meeting chat retrieval"
  - "model download coordinator"
version: 1.0.0.0
---

# transcriber-core: Shared Storage, Retrieval and Model Support

---

## 1. OVERVIEW

`transcriber-core/` is the source folder of the TranscriberCore SwiftPM target. It owns the SQLite stores behind `transcriber.db`, the records those stores return, the meeting chat index and retrieval path, global search, model download helpers, credentials and the Qwen3-ASR runtime.

The package manifest sets the target path to `sources/transcriber-core`, depends on `ZIPFoundation`, links `sqlite3` and copies `resources/ZIPFoundation-LICENSE.txt`, `resources/med-asr` and `resources/skills` as resources. The app library target and the `transcriber-cli` executable target both depend on this target. `MeetingChatStore` and `MeetingChatRetrieval` open the shared database through `withChatDatabase` on `DictationStore`, so chat tables sit beside dictation and meeting rows.

---

## 2. DIRECTORY TREE

```text
transcriber-core/
+-- storage-models.swift              # Records shared by stores and views
+-- dictation-store.swift             # Schema and reads/writes for transcriber.db
+-- main-thread-reads.swift           # The one connection kept for main thread reads
+-- sqlite-text.swift                 # Binds a whole text to a statement
+-- meeting-chat-sql.swift            # Chat tables and triggers
+-- meeting-chat-store.swift          # Sessions, turns and history context
+-- meeting-chat-retrieval.swift      # Passage search for chat answers
+-- global-search-index.swift         # Index over saved records
+-- global-search-match-text.swift    # Match counts and excerpt sentences
+-- model-download-coordinator.swift  # Resumable model downloads
+-- managed-asr-model-downloads.swift # ASR model plans and downloads
+-- credential-vault.swift            # Keychain credential storage
+-- qwen3-asr/                        # Qwen3-ASR CoreML runtime
`-- resources/                        # Licenses and skill instructions
```

The tree shows the main entries. The folder holds more files than it lists.

---

## 3. KEY FILES

| File | Responsibility |
|---|---|
| `dictation-store.swift` | `DictationStore` creates the database schema and reads and writes dictations, meetings, folders, participants, Quill conversations and sync rows. |
| `main-thread-reads.swift` | `MainThreadReads` keeps one connection open for the reads the main thread repeats on every click. The app names its library with `keep` and calls `stop` at quit, and must call `stop` before anything moves, restores, deletes or replaces that library. |
| `performance-counters.swift` | `PerformanceCounters` counts rare work in a debug build, so a test can prove that it did not happen. |
| `sqlite-text.swift` | `SQLiteText.bind` puts a text in a statement with its length and without null characters. Every store binds its text through it, because SQLite ends a text of unknown length at the first null character. |
| `storage-models.swift` | Records and enums shared by the stores and the app, including `MeetingRecord`, `DictationRecord`, `TimelineEntry`, `SyncTextRecord` and `InsightsSnapshot`. |
| `paths.swift` | `TranscriberPaths` builds the default support directory and database URLs. `TranscriberNotifications` posts `dataDidChange`. |
| `content-privacy.swift` | `ContentPrivacy` holds the private mode flag and admits or refuses content writes through `beginWrite`. `ServiceAnswerError` keeps the text of a service out of the log. |
| `meeting-chat-sql.swift` | `MeetingChatSQL` creates the chat tables and triggers and provides row, transaction and JSON helpers. |
| `meeting-chat-store.swift` | `MeetingChatStore` saves sessions and turns and builds `historyContext` from completed turns. |
| `meeting-chat-retrieval.swift` | `MeetingChatRetrieval` refreshes dirty passages and returns `MeetingChatEvidence` for a question and scope. |
| `meeting-chat-passages.swift` | `MeetingChatPassages` splits a transcript, manual notes and generated notes into `MeetingChatPassage` values. |
| `meeting-chat-history-dependencies.swift` | Adds `meeting_chat_history_dependencies` so a turn records the sources it read and marks dependent turns when a source changes. |
| `global-search-index.swift` | `GlobalSearchIndex` keeps `global_search_documents` and its full-text index `global_search_fts` over saved records. |
| `global-search-service.swift` | `GlobalSearchService` searches the index over saved records and collects `unavailableKinds`. A search page returns before its counts, and `summarized` adds each result's match count and excerpt sentence from one index read in a second pass. |
| `global-search-match-text.swift` | `GlobalSearchMatchText` reads the match marks of FTS5 `highlight` into a `GlobalSearchMatchSummary`: how often a search matches in one item, without its attendee lines, and the notes or transcript sentence that holds the match. `GlobalSearchIndex.matchSummaries` runs that read for one page of results. |
| `model-download-coordinator.swift` | `ModelDownloadCoordinator` installs the files of a `ModelDownloadManifest` and reports `ModelDownloadProgress`. |
| `managed-asr-model-downloads.swift` | `ManagedASRModelPlan` checks local artifacts and `ManagedASRModelDownloader` fetches a plan. |
| `hugging-face-model-manifest-resolver.swift` | `HuggingFaceModelManifestResolver` turns a repository tree into a `ModelDownloadManifest`. |
| `credential-vault.swift` | `CredentialVault` and `KeychainCredentialVault` store provider credentials in Keychain. |
| `qwen3-asr/` | Holds `TranscriberQwen3AsrModels`, `TranscriberQwen3AsrConfig` and `TranscriberQwen3AsrManager` for the CoreML speech path. |

---

## 4. RELATED

- [Parent package README](../../README.md): the native package folder above this one.
- [qwen3-asr README](qwen3-asr/README.md): orientation for the Qwen3-ASR runtime in this folder.
- [ARCHITECTURE.md](../../../ARCHITECTURE.md): the app architecture document.
- [maintenance README](../../../maintenance/README.md): section 3 holds the test gate command.
