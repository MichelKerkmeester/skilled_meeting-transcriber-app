---
title: "Hold to talk"
description: "Holding the dictation shortcut records while the key is down, and releasing it stops the take."
trigger_phrases:
  - "hold to talk"
  - "push to talk"
  - "hold the shortcut to record"
  - "push to talk dictation"
version: 1.0.0.0
---

# Hold to talk

## 1. OVERVIEW

Holding the dictation shortcut records while the key is down, and releasing it stops the take.

The user meets the mode in the "Shortcuts" screen as the switch on the "Hold to dictate" row of the "Dictation" section. The row shows no detail line while it is idle with the switch on. With the switch off the line reads "Push to Talk is turned off." when the setup use case includes push to talk, and "Dictation wasn’t enabled during setup." otherwise. While a new shortcut is being recorded the line reads "Press a modifier for Hold to talk, or a modifier and a key for Toggle. Escape cancels, Delete clears."

---

## 2. HOW IT WORKS

While the user holds the shortcut, `HotkeyMonitor` arms the session on key down and starts recording after the activation delay. Releasing the key calls `handleStop`, which ends the audio session and sends the take to transcription. If the key comes up before recording starts, the monitor calls `onCancel` and keeps no take. With double tap on, a short tap delays that call through `scheduleArmCancel` for the double tap window.

For a key combination, the `pushToTalk` activation ends the session when the chord key or one of its modifiers is released. `finishCombinationPushToTalk` calls `onStop` after recording started and `onCancel` when the take was only prepared.

The `PermissionProfile` of `PushToTalkEnablementPolicy` chooses the `.paste` or `.voiceNote` permission set. The `.paste` set also requires Accessibility. When permissions are missing, `missingPermissionsMessage` states them, for example "Grant Microphone, Accessibility and Input Monitoring to use Push to Talk." A pending enable is stored by `PushToTalkEnablementIntentStore` under `pushToTalk.pendingEnable`, and the app asks for the missing permissions. `reconcilePendingPushToTalkEnableIfReady` retries the enable after onboarding, and the monitor starts when the permission profile is satisfied.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/push-to-talk-enablement-policy.swift` | Shared | line 32: PushToTalkEnablementPolicy decides when the dictation monitor may start and which permissions the chosen use case needs |
| `native/sources/native-app/hotkey-monitor.swift` | Handler | Runs the held-key gesture and reports the start and stop callbacks |
| `native/sources/native-app/controller.swift` | Handler | updatePushToTalkEnabled applies the switch, stores a pending request and starts or stops the monitor |
| `native/sources/native-app/shortcuts-view.swift` | Handler | Shows the "Dictation" section with the switch and the permission message |
| `native/sources/native-app/settings-definitions.swift` | Handler | Defines the `push_to_talk` setting with the label "Push to talk dictation" |
| `native/sources/native-app/models.swift` | Shared | Stores `enablePushToTalk` |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/push-to-talk-enablement-policy-tests.swift` | Automated test | Covers the start gate, the permission outcomes and the pending enable policy |

---

## 4. SOURCE METADATA

- Group: Dictation
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `dictation/push-to-talk.md`
- Origin: upstream

Related references:
- [dictation-hotkey.md](dictation-hotkey.md) - The shortcut that runs dictation
- [press-to-toggle.md](press-to-toggle.md) - Press the shortcut to start and stop
