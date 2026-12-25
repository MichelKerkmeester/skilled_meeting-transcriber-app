---
title: "MUE-198 -- App updates"
description: "This scenario checks App updates for MUE-198: the update command stays disabled and the About tab version card shows the installed version with no update action."
version: 1.0.0.0
---

# MUE-198 -- App updates

---

## 1. OVERVIEW

This scenario checks that a local build without an update feed offers no working update check. It covers the application menu, the menu bar icon menu and the version card on the **About** tab of Settings.

Design wave check: the sidebar Settings row carries the compact Update capsule at its label size while the whole label fits and shows only the arrow indicator before the label could wrap, with update availability announced on the same row.

---

## 2. SCENARIO CONTRACT

Needs: none

Preconditions:
- Skilled Transcriber is installed and open.
- The installed app is a local development build, which leaves the update feed unset and creates no updater.
- Preproduction and release builds carry a feed, so this scenario does not apply to them.

- Feature ID: MUE-198
- Feature Name: App updates
- Scenario Objective: Confirm that **Check for Updates…** is disabled in both menus and that the **About** tab version card shows the installed version with no update action.
- Exact Prompt: `I want to check for an app update and see what this build offers.`

### Exact Command Sequence

1. Open the application menu in the menu bar.
2. Look at **Check for Updates…**.
3. Try to choose **Check for Updates…**.
4. Click the app icon in the menu bar to open its menu.
5. Look at **Check for Updates…** in that menu.
6. Try to choose **Check for Updates…** in that menu.
7. Click **Settings** in the sidebar and choose the **About** tab. Read the version card.

### Expected Signals

- Step 2: **Check for Updates…** is shown in grey and cannot be chosen.
- Step 3: nothing happens and no update window or alert appears.
- Step 5: the same item is grey in the menu bar menu.
- Step 6: nothing happens and no update window appears.
- Step 7: the version card shows **Version <installed version from CFBundleShortVersionString>** (0.2.0 when the bundle has no version) over **Installed on this Mac** with a check and no update action. No menu bar guidance shows in this idle state, since that guidance joins only a failed card that has no updater button of its own.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the item is greyed in both menus and the **About** tab version card shows the installed version over **Installed on this Mac** with no update action.
- FAIL when **Check for Updates…** can be chosen in either menu or an update window or update banner appears.

### Failure Triage

1. Check the menu bar icon menu as well, because the two menus build the item separately.
2. Open the **About** tab and check the version card for a banner or an update action.
3. Quit and reopen Skilled Transcriber and look at both menus again, because the updater is created only at launch.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example the installed build has an update feed.
- Undo: Nothing to undo.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`app-shell/updates.md`](../../feature-catalog/app-shell/updates.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: App shell
- Playbook ID: MUE-198
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `app-shell/updates.md`
