---
title: "iCloud sync"
description: "The Settings iCloud sync section shows private-text-sync state. This local-only build has no iCloud container, so sync stays off and no text leaves the Mac through iCloud sync."
trigger_phrases:
  - "icloud sync"
  - "sync with icloud"
  - "sync now"
  - "private icloud text sync"
version: 1.0.0.0
---

# iCloud sync

## 1. OVERVIEW

The Settings iCloud sync section shows private-text-sync state. This local-only build has no iCloud container, so sync stays off and no text leaves the Mac through iCloud sync.

The user meets it in Settings, in the "iCloud sync" section, where the app shows the sync state, the last sync time and the action for the current state.

---

## 2. HOW IT WORKS

`TranscriberICloudSyncEngine` ships without an iCloud container, so sync stays off and nothing leaves this Mac. `hasRequiredEntitlement` answers no while no container is set, and `verify_local_only_entitlements.sh` refuses a signed app that carries an iCloud entitlement. The `TextRecords` zone and the `TextRecord` and `BridgeDevice` record types only label the local sync bookkeeping.

With a container the app would sync after a local change and when the user presses "Sync now". `TranscriberCKSyncEngine` holds the code that sends local text records and applies remote ones, and it reports sync as unavailable without a container. `ICloudSyncResult` counts the uploaded and downloaded dictations and meetings, and the settings pane shows the last sync time as "Last synced:".

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/icloud-sync-engine.swift` | Shared | line 435: TranscriberICloudSyncEngine defines the sync zone, the record types and the entitlement check |
| `native/sources/native-app/ck-sync-engine.swift` | Shared | Runs the CloudKit sync engine for the private zone |
| `native/sources/native-app/controller.swift` | Handler | line 2711: performICloudSync starts a sync the user asked for |
| `native/sources/native-app/settings-view.swift` | Handler | line 850: syncSettingsPane shows the sync state and its actions |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/ck-sync-engine-tests.swift` | Automated test | Checks the sync record encoding and the account and conflict error checks |
| `native/tests/transcriber-tests/dictation-store-tests.swift` | Automated test | Checks the sync zone record encoding, the upload ordering of a fetched remote record and the expired change token check |

---

## 4. SOURCE METADATA

- Group: Export and hooks
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `export-and-hooks/icloud-sync.md`
- Origin: fork-changed (local-build-settings)

Related references:
- [iphone-bridge.md](iphone-bridge.md) - Pairs a phone or tablet with the same sync
- [sync-origin.md](sync-origin.md) - Marks a record that arrived from another device
