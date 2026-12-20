---
title: "App updates"
description: "The app checks for application updates through Sparkle and installs a chosen update."
trigger_phrases:
  - "app updates"
  - "check for updates"
  - "sparkle updater"
  - "update muesli"
version: 1.0.0.0
---

# App updates

## 1. OVERVIEW

The app checks for application updates through Sparkle and installs a chosen update.

The user meets the updater in the application menu, in the menu bar icon menu and on the "About" screen. The sidebar's Settings row carries the shared `MuesliUpdateBadge` when an update is available or ready and opens the Settings window on "About" for an app update or "Models" for a cleanup model update, whose tab shows a dot. One shared `MuesliUpdateBadge.Status` rule feeds the badge state, destination, tooltip, collapsed dot and Settings route.

---

## 2. HOW IT WORKS

At launch `AppDelegate` reads `SUFeedURL` from its Info.plist. When the key is present and not empty, the app creates `SPUStandardUpdaterController` with `SparkleUpdateDelegate` as the updater and user-driver delegate. When no feed is configured, the app leaves the updater unset. In this fork the build writes an empty `SUFeedURL`, so the app creates no updater and "Check for Updates…" stays disabled.

The application menu and the menu bar icon menu offer "Check for Updates…". The item is enabled only when `updaterController` exists. Choosing it calls `checkForUpdates`, which waits for menu tracking to end through `afterMenuTracking` and then calls `updaterController.checkForUpdates(nil)`.

`SparkleUpdateDelegate` writes `SparkleUpdateStatus` changes into `sparkleUpdateStatus`. The "About" screen shows a banner for checking, busy, available, downloaded, installing, up to date, failed and disabled states. After an install-stage failure the delegate can show the "Update did not finish" alert with "Open Download Page" and "OK".

---

The sidebar Settings row now carries `MuesliUpdateBadge` at its label size while the whole label fits and drops to the indicator size before the label could wrap. The row announces update availability through its accessibility value and tooltip while keeping the Settings destination.

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `muesli-native/sources/muesli-native-app/app-delegate.swift` | Handler | line 552: SparkleUpdateDelegate reports update states and recovery guidance |
| `muesli-native/sources/muesli-native-app/muesli-controller.swift` | Handler | line 7134: checkForUpdates starts the standard Sparkle check after menu tracking |
| `muesli-native/sources/muesli-native-app/status-bar-controller.swift` | Handler | line 252: checkForUpdates adds the status panel update command when an updater exists |
| `muesli-native/sources/muesli-native-app/about-view.swift` | Handler | line 207: versionCard renders the version block with the Open updater action |
| `muesli-native/sources/muesli-native-app/sparkle-update-presentation.swift` | Shared | line 9: SparkleUpdatePresentation defers checks and finds updater windows |
| `muesli-native/sources/muesli-native-app/app-state.swift` | Shared | line 141: SparkleUpdateStatus declares the update states |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `muesli-native/tests/muesli-tests/update-failure-guidance-tests.swift` | Automated test | Covers failure classification, action routing and delegate status recovery |

---

## 4. SOURCE METADATA

- Group: App shell
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `app-shell/updates.md`
- Origin: fork-changed (local-build-settings)

Related references:
- [about-screen.md](about-screen.md) - Shows the update status banner
- [app-menus.md](app-menus.md) - Lists the Check for Updates command
