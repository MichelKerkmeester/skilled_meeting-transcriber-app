---
title: "Local storage usage"
description: "The Local storage section of Settings shows how much disk space the app data and downloaded models use."
trigger_phrases:
  - "local storage usage"
  - "storage usage"
  - "disk usage"
  - "app data size"
version: 1.0.0.0
---

# Local storage usage

## 1. OVERVIEW

The Local storage section of Settings shows how much disk space the app data and downloaded models use.

The user meets the section on the General pane of Settings, between the "Permissions" section and the "Data" section.

---

## 2. HOW IT WORKS

`LocalStorageUsageView` scans the support directory and known model roots on a detached utility task and shows the total.

The total row starts collapsed. Clicking App data and downloaded models reveals the bar and the six category rows. Downloaded models then has its own nested expansion for individual models.

The bar takes the three rationed status hues for the first three categories and three grays for the rest, as the color ledger in `design-system/styles/mapping.md` sets. The rows are "Downloaded models", "Meeting audio", "Meeting video", "Notes, transcripts & app database", "Audio waveform cache" and "Other app data".

The user can rescan with the "Refresh storage usage" button. When models are present, the "Downloaded models" row expands to list each model and its size.

`LocalStorageUsage.scan` counts allocated file sizes, skips symlinks and counts overlapping roots and hard links once. It reports available space and keeps a count of locations it could not read. If some files cannot be measured, the view says the totals may be incomplete.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/local-storage-usage-view.swift` | Handler | line 8: LocalStorageUsageView renders the totals, bar and category rows |
| `native/sources/transcriber-core/local-storage-usage.swift` | Shared | line 22: scan walks the support directory and model roots and classifies sizes |
| `native/sources/native-app/settings-view.swift` | Handler | line 797: generalSettingsPane hosts the Local storage section |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/local-storage-usage-tests.swift` | Automated test | Covers category mapping, link deduplication and missing folders |

---

## 4. SOURCE METADATA

- Group: App shell
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `app-shell/storage-usage.md`
- Origin: fork-changed (raycast-full-look)

Related references:
- [clear-history.md](clear-history.md) - Deletes dictation and meeting history
- [settings-window.md](settings-window.md) - Hosts the General pane
