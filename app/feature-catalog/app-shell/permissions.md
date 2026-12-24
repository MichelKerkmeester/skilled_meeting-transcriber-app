---
title: "Permissions settings"
description: "The Permissions section of Settings lists each system permission with its grant state, a grant button and a button, shown while the pointer is on the row, that opens the matching System Settings pane."
trigger_phrases:
  - "permissions settings"
  - "grant microphone access"
  - "accessibility permission"
  - "input monitoring permission"
version: 1.0.0.0
---

# Permissions settings

## 1. OVERVIEW

The Permissions section of Settings lists each system permission with its grant state, a grant button and a button, shown while the pointer is on the row, that opens the matching System Settings pane.

A user meets it in the "General" pane of the "Settings" screen. A shortcut toggle that needs access calls `requestSettingsPermissions`, which opens the "General" pane and scrolls it to the section.

---

## 2. HOW IT WORKS

The section shows a row for "Microphone", "Accessibility", "Input Monitoring", "Screen Recording" and "Calendars", plus "System Audio" when the Core Audio tap is on. A row reads "Granted" beside a small green dot once access exists. Otherwise it offers a "Grant" button that asks macOS for access and a second button with the help text "Open in System Settings". The "System Audio" row reads "Granted" only when macOS stored that answer, and its "Grant" button opens System Settings after a refusal, because macOS asks only once. The "Calendars" row labels the first button "Open System Settings" when access cannot be requested.

The rows read their state from `interactionPermissionSnapshot`, except "Calendars" and "System Audio", which keep their own state. The screen starts `InteractionPermissionMonitor` while it is open. The monitor reports a new snapshot when a permission changes. `SettingsPermissionRefreshReason` names the moments that reload the section: `.initialDisplay`, `.permissionRequested`, `.settingsSelected` and `.appActivated`. Only `.appActivated` also refreshes the launch at login state. Every reason except `.permissionRequested` rechecks system audio while the Core Audio tap is on.

The last row states "Already enabled access in System Settings? Restart Skilled Transcriber to apply permission changes." and offers "Restart Skilled Transcriber…", which calls `confirmPermissionRestart`.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/settings-view.swift` | Handler | line 18: SettingsPermissionRefreshReason names why the section reloads and which reads each reason performs |
| `native/sources/native-app/interaction-permission-monitor.swift` | Shared | `FeaturePermission` holds the request and the privacy pane of each permission. `InteractionPermissionMonitor` polls the grant state |
| `native/sources/native-app/controller.swift` | Handler | `showPermissionsSettings` opens the section and `confirmPermissionRestart` runs the restart alert |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/settings-permission-refresh-reason-tests.swift` | Automated test | Checks which reasons refresh system audio and the launch at login state |
| `native/tests/transcriber-tests/interaction-permission-monitor-tests.swift` | Automated test | Checks that the monitor captures off the main actor, delivers changes there and drops an older capture |

---

## 4. SOURCE METADATA

- Group: App shell
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `app-shell/permissions.md`
- Origin: upstream

Related references:
- [onboarding-permissions.md](onboarding-permissions.md) - The same permissions during setup
- [accessibility-guide.md](accessibility-guide.md) - The drag guide that helps add the app to the list
