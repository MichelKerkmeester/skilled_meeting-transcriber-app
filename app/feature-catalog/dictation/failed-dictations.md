---
title: "Failed dictation recovery"
description: "Failed recordings stay on this Mac and the user can retry them locally, discard them or open the audio in Finder."
trigger_phrases:
  - "failed dictation recovery"
  - "retry a failed dictation"
  - "discard a failed recording"
  - "recordings to recover"
version: 1.0.0.0
---

# Failed dictation recovery

## 1. OVERVIEW

Failed recordings stay on this Mac and the user can retry them locally, discard them or open the audio in Finder.

The list sits above the history list on the "Dictations" screen while a failed recording exists. When the app saves a failed take, it shows an alert titled "Dictation failed. Your recording is saved." with "Later", "Retry locally" and "Show Recording".

---

## 2. HOW IT WORKS

### Capture and listing

A take is saved when its transcription fails and when the microphone fails after it recorded something, for example because it was unplugged. `DictationAudioSessionManager` then stops the recorder and hands over the file with `interrupted`, and `keepInterruptedTake` saves it. Takes for Quill and Computer Use are kept the same way. A live dictation with Nemotron has its own recorder: when its microphone or its model fails while the person speaks, or when the model is not ready or fails after Finish, `StreamingDictationController` hands over the file with `onInterruptedTake`, with the text written until then as the available transcript. The alert stays away when a formatting rule held that text back, because the text is pasted at that moment. A take in private mode is never saved.

The section is titled "Recordings to recover". It explains that failed recordings stay on this Mac until recovered or discarded. It also says retry uses the selected local model and saves text to history. Each row shows the start date. Opening a row shows the failure message, the optional "Available transcript (may be incomplete)", an audio player and "Show recording in Finder".

### Retry and discard

"Retry locally" calls `retryFailedDictation`. The button is disabled while another recovery runs, while dictation is not idle, while an audio import or a model file change runs and while a meeting records or starts. Retry needs a downloaded local model. Without one the app shows "Choose a local transcription model" and points to the "Models" screen. While the retry runs the row shows a progress indicator and "Cancel". `cancelDictationRecovery` stops the task but keeps the recording.

"Discard" opens "Discard this failed recording?" and the button "Discard recording" runs `discardFailedDictation`, which removes the recovery folder and refreshes the list. After a successful retry the app saves the text with `insertRecoveredDictation`, removes the folder and shows "Your dictation was recovered." with "Done" and "Copy transcript". If the retry fails the alert "Recovery needs attention" says whether the text reached history. When the cleanup of the recovered text stopped early, both alerts add "Cleanup stopped early. Your original words were used." The notice stays away when history kept the text of an earlier attempt.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/failed-dictations-view.swift` | Handler | line 8: FailedDictationsView lists each recovery with retry, discard and audio controls |
| `native/sources/native-app/controller.swift` | Handler | `retryFailedDictation`, `discardFailedDictation` and `cancelDictationRecovery` run the recovery actions |
| `native/sources/native-app/dictation-recovery-store.swift` | Shared | `DictationRecoveryStore` saves, lists and removes recovery folders, `DictationRecoveryRetry` runs a retry and `RecoveredDictation` words the result |
| `native/sources/native-app/app-state.swift` | Shared | `failedDictations` and `recoveringDictationID` hold the visible recovery state |
| `native/sources/transcriber-core/dictation-store.swift` | Shared | `insertRecoveredDictation` writes recovered text into history |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/dictation-recovery-tests.swift` | Automated test | Covers saving, listing, partial transcripts, the failure policy and the notice after a cut cleanup |
| `native/tests/transcriber-tests/dictation-streaming-recovery-integration-tests.swift` | Automated test | Checks that an incomplete stream creates a recovery and that a retry saves text and removes it |

---

## 4. SOURCE METADATA

- Group: Dictation
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `dictation/failed-dictations.md`
- Origin: upstream

Related references:
- [dictations-history.md](dictations-history.md) - Lists the saved dictations
- [hosted-dictation-fallback.md](hosted-dictation-fallback.md) - Transcribes a failed hosted take on a local model
