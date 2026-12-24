---
title: "Privacy mode"
description: "Privacy mode keeps new activity temporary and saves only meetings and their recordings."
trigger_phrases:
  - "privacy mode"
  - "private mode"
  - "stop saving activity"
  - "local content retention"
version: 1.0.0.0
---

# Privacy mode

## 1. OVERVIEW

Privacy mode keeps new activity temporary and saves only meetings and their recordings.

The user meets the control at the end of the search row of the meetings list and in the gray line of its activity feed, under the "Privacy" label. The control offers "On" and "Off" for `private_mode`.

---

## 2. HOW IT WORKS

Turning the control on calls `setPrivateMode`. That updates `ContentPrivacy`, stores `transcriber.privateMode` in UserDefaults, clears temporary chat state and tells the Cotypist service that the privacy state changed.

While `ContentPrivacy` is enabled, `beginWrite` rejects new writes from captured sessions with `Failure.ephemeralContent`. `mayLogContent` turns false, so log descriptions drop content. The notice under it says only meetings and their recordings are saved. It adds that Cotypist is paused. No audio goes to Mistral while Privacy mode is on, from the app or from the command line tool. A meeting that was using it continues with a model on this Mac.

The text on hover and keyboard focus says the same and adds what the control does not stop. Switching clears temporary chats, history from other devices still syncs, and cloud providers still receive the audio and text they are used for. Dictation through OpenAI is one of those, so it keeps sending audio in Privacy mode. Skilled Transcriber sends no usage analytics, so there is no separate analytics preference.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/transcriber-core/content-privacy.swift` | Shared | line 8: ContentPrivacy enforces local content retention |
| `native/sources/native-app/settings-definitions.swift` | Shared | line 24: privateModeDefinition defines the Privacy mode control |
| `native/sources/native-app/design-system/molecules/stats-line.swift` | Handler | line 85: TranscriberPrivacyControl renders the Privacy control of the Meetings search row and the gray line of the activity feed |
| `native/sources/native-app/design-system/molecules/stats-line.swift` | Handler | line 193: TranscriberPrivacyNote renders the notice under the switch |
| `native/sources/native-app/cotypist-service.swift` | Shared | line 48: privacyChanged clears captured text and cancels suggestion work |
| `native/sources/transcriber-core/content-privacy.swift` | Shared | line 69: ServiceAnswerError keeps what a service wrote back out of the log, also with the mode off |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/content-privacy-tests.swift` | Automated test | Covers session revocation, refused writes, private chat storage and the privacy mode retention rules |

---

## 4. SOURCE METADATA

- Group: App shell
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `app-shell/privacy-mode.md`
- Origin: upstream

Related references:
- [clear-history.md](clear-history.md) - Deletes saved history
