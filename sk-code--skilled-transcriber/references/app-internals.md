---
title: "Skilled Transcriber App Internals"
description: "Persistence and SQLite rules, Ask Meetings contract, recording lifecycle invariants and the native Gemma evaluation build rules."
trigger_phrases:
  - "skilled transcriber app internals"
  - "sqlite and local data rules"
  - "ask meetings architecture rules"
  - "gemma evaluation build"
importance_tier: important
contextType: implementation
version: 1.0.0.0
---

# Skilled Transcriber App Internals

Open this when changing persistence, meeting chat, recording lifecycle or the evaluation build path.

---

## 1. OVERVIEW

### Purpose

Hold the app-internal rules that are too specific for the shared hub: database ownership and migrations, the Ask Meetings contract, the recording and floating indicator lifecycle, and the Gemma evaluation build flags.

### When to Use

- Changing `DictationStore`, `MeetingChatSQL`, `MeetingVideoStore` or schema serialization.
- Changing meeting chat tools, retrieval, memory or citations.
- Changing recording notices, indicators or Quill previews.
- Running or changing the native Gemma evaluation build.

### Source

Distilled from `app/AGENTS.md` before the app contract became a pointer, plus `sk-cli--skilled-transcriber/references/app/meeting-chat-architecture.md`.

---

## 2. SQLITE AND LOCAL DATA

- Read `app/database-schema.md` before changing persistence. Schema ownership spans `DictationStore`, `MeetingChatSQL` and `MeetingVideoStore`, with lazy retrieval-index and import initialization.
- Update the schema guide alongside schema or serialization changes. JSON bodies require backward-compatible decoding just as SQL columns require migrations.
- Keep projected columns and relationship rows consistent with their serialized records through the store APIs.
- Inspect user databases read-only with schema metadata and integrity checks. Use synthetic fixtures for tests and provider requests.
- Never commit database files, private transcripts or query results containing user content.
- Use SQLite's backup API for live snapshots rather than copying a database and its WAL separately.
- Do not repair user data through ad hoc SQL writes. Store APIs maintain tombstones, sync bookkeeping, source invalidation, derived indexes and media cleanup.
- Chat history, memory and retrieval indexes are local-only. A new field does not implicitly belong in CloudKit, telemetry, exports or CLI output.

---

## 3. ASK MEETINGS

The full contract is in `sk-cli--skilled-transcriber/references/app/meeting-chat-architecture.md` and the rules in `app/AGENTS.md` at commit `2a15bfa9`.

- Let the model interpret prompts, choose applicable skills and tools, and supply structured arguments. Never match words or phrases in a user question to route intent, infer dates or silently change retrieval scope.
- The harness validates arguments and permissions, executes registered operations and verifies evidence. Explicit UI selections and skill tags are structured user input.
- For new analytical questions over existing history, expose a documented relation or reusable data primitive when needed and let the model compose its SQL. A new question alone does not warrant a new tool, mode or keyword rule.
- Exercise the same query contract on both provider paths.
- Keep thread identity, selected or anchor meetings and evidence dependencies separate. Follow-ups may use valid conversation context without new attachments. New meeting-based claims require retrieval and current citations.
- An empty explicit selection must never widen silently to all meetings.
- Preserve context across provider or model switches using portable history and rolling memory. Revalidate source revisions and inherited dependencies before publishing answers, summaries or generated titles.
- Removing an attachment and deleting its source are different operations. Deleted or stale evidence must not re-enter prompts through history or memory.
- Route tool calling by supported provider capability. Preserve native call IDs and tool-result replay. Do not silently downgrade native providers to prose or JSON tool requests after errors.
- Keep retrieval bounded and scoped to the captured turn. Do not add general shell, file or web access to the meeting harness.
- Guard asynchronous writes and UI callbacks with request and attempt ownership. Cancellation, retries, source mutations and navigation must not let late results overwrite a newer conversation.
- Keep database and retrieval work off the main actor in navigation and rendering paths.
- Distinguish transient composer drafts from persisted turns. Preserve draft text, scope and undo identity across navigation and panel collapse. Only explicit new-chat actions, accepted sends or required source invalidation reset the draft.
- Busy-state recovery must not retarget a selected chat or a non-empty draft. General new drafts start with no meetings selected. Only an unused implicit draft follows the currently displayed meeting or folder. Explicit selections including empty, typed questions, files and existing chats retain their scope. All saved meetings is opt-in.
- Date pickers and scope mutations reject future ranges. Empty individual selections never widen to the archive.

---

## 4. RECORDING AND NATIVE UI LIFECYCLE

- Keep notch and floating indicators consistent with the same recording or request state.
- Dismissing UI or pressing Escape must not stop an established meeting. Meeting stop actions remain explicit.
- Quill's instruction transcription preview is best-effort display. It must not block edit generation or paste, and it must not delete audio still used by another task.
- Suppress late preview updates after cancellation.
- Use manual native checks for focus, hit testing, dictation and undo. Unit tests alone do not establish those interactions.
- For affected behaviour, run the relevant navigation, presentation, storage, transport or recording lifecycle regressions and maintain CI shard registration.
- Report validation against the actual tested commit and app lane. Distinguish pending or skipped review checks from approvals.

---

## 5. NATIVE GEMMA EVALUATION BUILDS

- `TRANSCRIBER_CLEANUP_EVALUATION_ONLY=1` narrows the application test target to the optimized runtime evaluation suites. It does not change runtime dependencies or package pins.
- Use it only for explicit local release-mode benchmarks with a worktree-specific cache.
- `run_ci_test_shard.sh` clears `TRANSCRIBER_CLEANUP_EVALUATION_ONLY` so CI always builds the full test target.
- `GemmaAudioEvaluation` contains the shipping native encoder. Its historical name and the `mlx-evaluation` cache directory are retained to avoid invalidating existing verified multi-GB artifacts.
- Reference and model tests need explicit fixture flags. Ordinary CI exercises synthetic, frontend and guard tests.
- Packaged apps disable MLX TF32 process-wide to preserve the encoder's evaluated FP32 behaviour. Bodhan uses FP16 activations and has regression coverage, but that is not evidence of unchanged throughput on every GPU.
- Retain cross-backend performance validation as a release gate.
