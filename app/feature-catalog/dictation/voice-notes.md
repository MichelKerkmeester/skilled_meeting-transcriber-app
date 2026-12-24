---
title: "Voice notes"
description: "The Record voice note button records a note and saves its transcript in the history instead of pasting it into another app."
trigger_phrases:
  - "voice notes"
  - "record voice note"
  - "stop voice note"
  - "voice note transcript"
version: 1.0.0.0
---

# Voice notes

## 1. OVERVIEW

The "Record voice note" button records a note and saves its transcript in the history instead of pasting it into another app.

The button appears on the "Dictations" screen when the onboarding choice includes voice notes.

---

## 2. HOW IT WORKS

The button sits at the right end of the gray line under the search field of the Dictations screen, and the action panel offers "Record voice note" too. It reads "Record voice note" and changes to "Stop voice note" while `isVoiceNoteRecording` is true. It is disabled while a transcription runs. A click calls `toggleVoiceNoteRecording`.

`toggleVoiceNoteRecording` stops an active recording or starts `handleToggleStart` with the voice note output when dictation is idle. The app captures the microphone like ordinary dictation but does not type or paste into the frontmost app. On stop the app trims the transcript and `finishStandardDictationBookkeeping` inserts it into the history.

Hands-free dictation also records a voice note when the onboarding use case includes voice notes and not dictation, through `defaultDictationOutputMode`. In "Privacy mode" the app does not save the text. It shows "Temporary voice note" with "Done" and "Copy transcript" instead. An empty history shows the shared empty state for every use case: "Dictate into any text field", "Place your cursor where you want the text.", the gesture row with the configured binding and the "Change shortcut" button.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/dictations-view.swift` | Handler | line 451: voiceNoteButton switches between "Record voice note" and "Stop voice note" |
| `native/sources/native-app/controller.swift` | Handler | `toggleVoiceNoteRecording` starts or stops the note and `finishStandardDictationBookkeeping` saves the text |
| `native/sources/native-app/app-state.swift` | Shared | `isVoiceNoteRecording` drives the button label and state |
| `native/sources/native-app/models.swift` | Shared | `includesVoiceNotes` and `resolvedOnboardingUseCase` decide when the button and the empty prompt appear |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/dictation-app-formatting-tests.swift` | Automated test | Checks that a streaming voice note saves to history or shows a temporary preview in Privacy mode without pasting |

---

## 4. SOURCE METADATA

- Group: Dictation
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `dictation/voice-notes.md`
- Origin: upstream

Related references:
- [dictations-history.md](dictations-history.md) - Lists the saved dictations
- [dictation-paste.md](dictation-paste.md) - Inserts dictated text into the frontmost app
