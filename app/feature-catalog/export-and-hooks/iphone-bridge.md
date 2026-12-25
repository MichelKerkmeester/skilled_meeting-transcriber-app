---
title: "Sync with iPhone or iPad"
description: "The setup sheet shows a QR code and a copyable link for iPhone or iPad, but this local-only build cannot start discovery or pair a device."
trigger_phrases:
  - "sync with iphone or ipad"
  - "connect device"
  - "icloud sync qr code"
  - "set up sync"
version: 1.0.0.0
---

# Sync with iPhone or iPad

## 1. OVERVIEW

The setup sheet shows a QR code and a copyable link for iPhone or iPad, but this local-only build cannot start discovery or pair a device.

The user meets it in Settings, in the "iCloud sync" section, in the row "Sync with iPhone or iPad". The same flow appears on the sync notice in the action bar of the Dictations screen.

---

## 2. HOW IT WORKS

`ICloudSyncFlowPolicy.action` picks the button from the bridge state, the enabled flag, the known companion device and the discovery state. The result is one of "Set up sync", "Continue setup", "Connect device", "Sync now", "Reconnect", "Reset", "Try again", "Working…" or "Checking…". "Reconnect" and "Reset" ask for confirmation in an alert before they repair or clear the local sync state.

"Set up sync" and "Continue setup" present `IPhoneBridgeQRCodeSheet` and call `beginIPhoneBridgeDeviceDiscovery`. In this local-only build that function turns sync off and returns before discovery starts, so the sheet cannot pair a device. The sheet holds the QR code built from `IPhoneBridgeLinks.iOSSyncDeepLinkURL` and lists "Same iCloud account", "Text sync only" and "Audio stays local". It also offers "Copy setup link" with the note that the copied link opens on the iPhone or iPad and shows a visible Copied confirmation on the copy button. In a build with an iCloud container, the sheet counts down a timed waiting status, covers the code with a **Try again** button once setup expires and closes automatically when a companion device appears. Escape closes the sheet. The link to upstream's iPhone app page is gone, because this fork has no iPhone companion of its own.

In a build with an iCloud container, discovery asks for a bridge device refresh every `retryInterval` until `timeout`. Expiry reports "Couldn't find your device. Open Skilled Transcriber there, then try again." in the Settings row and the full card.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/iphone-bridge-card.swift` | Handler | line 102: ICloudSyncFlowPolicy selects the sync button for the bridge state |
| `native/sources/native-app/settings-view.swift` | Handler | line 850: syncSettingsPane repeats the flow in Settings |
| `native/sources/native-app/controller.swift` | Handler | line 2715: beginIPhoneBridgeDeviceDiscovery waits for the device |
| `native/sources/native-app/iphone-bridge-links.swift` | Shared | line 7: IPhoneBridgeLinks builds the deep link the QR code carries |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/icloud-sync-callback-deadline-tests.swift` | Automated test | Checks the flow action chosen for each bridge state and the linked device copy |

---

## 4. SOURCE METADATA

- Group: Export and hooks
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `export-and-hooks/iphone-bridge.md`
- Origin: upstream

Related references:
- [icloud-sync.md](icloud-sync.md) - Moves the text records through the private iCloud database
- [sync-origin.md](sync-origin.md) - Marks a record that arrived from the phone or tablet
