---
title: "Clear history"
description: "Clear history deletes every saved dictation or every saved meeting after a destructive confirmation in the General settings pane."
trigger_phrases:
  - "clear history"
  - "clear dictation history"
  - "clear meeting history"
  - "delete saved meetings"
  - "delete all dictations"
version: 1.0.0.0
---

# Clear history

## 1. OVERVIEW

Clear history deletes every saved dictation or every saved meeting after a destructive confirmation in the General settings pane.

A user reaches it from the "Data" group in Settings.

---

## 2. HOW IT WORKS

### The confirmation

The "Data" group in the "General" settings pane holds the rows "Dictation history" and "Meeting history", each with a "Clear…" button. A row found by the Settings search carries the same button. Both places use `SettingsClearHistoryButton`, which asks its question in an alert built from `SettingsHistory`. The alert title is "Clear dictation history?" or "Clear meeting history?", the message names what the button removes and the destructive button reads "Clear Dictations" or "Clear Meetings". "Cancel" closes the alert and touches nothing.

### Clearing dictations

Confirming calls `clearDictationHistory`. The call refuses with the alert "Dictation is in progress" while a dictation, a recovery or an audio import runs. Otherwise it marks an audio import as active, discards the saved failure recordings and clears the dictations in a detached task, then refreshes the failed dictation list and the history window. A failure shows "Couldn't Clear Dictation History".

### Clearing meetings

Confirming calls `clearMeetingHistory`. It refuses with "Couldn't Clear Meeting History" while a meeting records, starts or still processes. It clears the meeting rows first. When the library refuses, the same title shows with the reason, and every meeting keeps its recording. After the rows it deletes the waveform cache, the saved recordings, the undo records of splits and the transcript copies kept before a repair. When a file cannot be removed, the alert "Some meeting files are left" says so, and clearing once more tries again. It then resets the selected meeting and reloads the history window. The clear also deletes the saved speaker rows. That removes the voice samples behind the People page and the speaker names assigned from them. The "Clear…" button of the "Meeting history" row stays disabled while a meeting records.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/settings-section-list.swift` | Handler | line 940: SettingsClearHistoryButton asks the question and starts the clear |
| `native/sources/native-app/settings-view.swift` | Handler | line 836: SettingsClearHistoryButton stands in the rows of the "Data" group |
| `native/sources/native-app/controller.swift` | Handler | `clearDictationHistory` and `clearMeetingHistory` delete the history and refuse while work runs |
| `native/sources/transcriber-core/dictation-store.swift` | Shared | `clearDictations` and `clearMeetings` blank the saved rows and mark them deleted |
| `native/sources/transcriber-core/speaker-identity-store.swift` | Shared | line 1460: clearSpeakerRows deletes every speaker table, so the voice samples and the assigned names go with the history |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/dictation-test-lifecycle-tests.swift` | Automated test | Calls `clearDictationHistory` and expects the dictations and the recovery folder to be gone |
| `native/tests/transcriber-tests/meetings-navigation-tests.swift` | Automated test | Calls `clearMeetingHistory` and expects the saved recordings and waveform cache to be removed |

---

## 4. SOURCE METADATA

- Group: App shell
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `app-shell/clear-history.md`
- Origin: fork-changed (speaker-identification)

Related references:
- [storage-usage.md](storage-usage.md) - Local storage usage
- [settings-window.md](settings-window.md) - Settings page and panes
- [voice-samples.md](../meetings-library/voice-samples.md) - The voice samples that clearing meeting history deletes
