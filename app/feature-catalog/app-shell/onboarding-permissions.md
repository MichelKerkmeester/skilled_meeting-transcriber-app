---
title: "Onboarding permission gate"
description: "The shared Permissions and Meetings onboarding view shows one card of permission rows with their purpose, status and Allow access action, plus the meeting start prompt or Manual choice, and keeps the real permission gate authoritative. Set up later skips ungranted permissions and advances to the next active step or Finish. The Finish button completes setup and opens Meetings or Dictations according to completionTab."
trigger_phrases:
  - "onboarding permission gate"
  - "permission step"
  - "allow access"
  - "setup permissions"
  - "meeting setup"
version: 1.1.0.0
---

# Onboarding permission gate

## 1. OVERVIEW

The shared Permissions and Meetings onboarding view shows one card of permission rows with their purpose, status and Allow access action, plus the meeting start prompt or Manual choice, and keeps the real permission gate authoritative. Set up later skips ungranted permissions and advances to the next active step or Finish. The Finish button completes setup and opens Meetings or Dictations according to completionTab.

Its heading reads "Set up access on your Mac" with "You can change these permissions later in System Settings.".

A new user meets it after the Shortcut step, or after the Speech model step when the use case has no push to talk. A user who resumes a half finished setup meets it again when the access it needs is missing. The rail shows both Permissions and Meetings as current and counts `4–5 of 8` for the full dictation and meetings flow.

---

## 2. HOW IT WORKS

`OnboardingPermissionGate` reads an `OnboardingPermissionSnapshot` and answers whether the chosen use case has what it needs. Dictation needs microphone, accessibility and input monitoring. Voice notes needs microphone and input monitoring. Meetings needs microphone plus system audio through the Core Audio tap. When the tap is off it needs screen recording instead.

`OnboardingSetupState.permissionRows` builds the rows for the chosen use case in the shared `TranscriberListRow` setup layout: `Microphone` with "Hear your voice for dictation and meetings.", `Accessibility` with "Insert dictated text into other apps.", `Screen Recording` with "Capture other speakers’ audio in calls." or the `System Audio` equivalent, and `Input Monitoring` when push-to-talk needs it. A granted row shows a success check and `Allowed`. A missing row shows `Off` and an `Allow access` button. Pressing it requests the existing native prompt or opens the existing System Settings guide, the row shows a waiting state such as `Waiting` with `Open Settings`, and the one-second poll flips the row to `Allowed` on its own. The `System Audio` row stays `Off` until macOS stored an answer that allows it. `AccessibilityPermissionGuideController`, the System Settings yield behavior and the restart prompt through `confirmPermissionRestart` stay authoritative.

`Meeting setup` shows the people glyph, `When a call starts`, `Choose when to start taking notes.` and the compact `TranscriberSegmentedControl` with `Ask me` selected by default and `Manual`. The choice persists to the existing meeting prompt preference (`showMeetingDetectionNotification`) and neither choice starts a recording automatically.

Continue stays disabled until the required permissions for the chosen use case are granted, and pressing it follows the capability-derived advance action, including the restart for push-to-talk. The quiet `Set up later` link skips ungranted permissions without starting any recording and continues to the next active step or Finish. `OnboardingPermissionGate.resumeStep` still returns the shared permissions step when a resume asks to pass it with access missing.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/onboarding-progress.swift` | Shared | line 18: OnboardingPermissionGate answers the per use case checks and line 72: resumeStep gates resuming past the shared view |
| `native/sources/native-app/onboarding-view.swift` | Handler | line 1522: accessView draws the permission rows, requests access, polls the system state and shows the Meeting setup card |
| `native/sources/native-app/onboarding-setup-state.swift` | Shared | line 693: permissionRows builds the rows, status labels and waiting state for the chosen use case |
| `native/sources/native-app/controller.swift` | Handler | line 6851: completeOnboarding persists the meeting start choice and prepares the window before a native prompt |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/onboarding-progress-tests.swift` | Automated test | Requirement checks per use case, resume gate and schema migration |
| `native/tests/transcriber-tests/onboarding-flow-tests.swift` | Automated test | Advance, restart, Set up later destination and re-entry rules |
| `native/tests/transcriber-tests/onboarding-redesign-tests.swift` | Automated test | Permission row copy, status and action labels, waiting state and meeting choice mapping |

---

## 4. SOURCE METADATA

- Group: App shell
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `app-shell/onboarding-permissions.md`
- Origin: upstream

Related references:
- [onboarding.md](onboarding.md) - The setup window that holds the shared view
- [accessibility-guide.md](accessibility-guide.md) - The drag guide shown over System Settings
