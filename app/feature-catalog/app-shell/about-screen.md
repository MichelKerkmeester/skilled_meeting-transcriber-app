---
title: "About screen"
description: "The About screen shows the app name, tagline, version, update guidance, support links, app data folder, the app and upstream licenses, a full notices sheet and the libraries the app credits."
trigger_phrases:
  - "about screen"
  - "about page"
  - "app version"
  - "app data directory"
  - "credits and acknowledgements"
version: 1.0.0.0
---

# About screen

## 1. OVERVIEW

The About screen shows the app name, tagline, version, update guidance, support links, app data folder, the app and upstream licenses, a full notices sheet and the libraries the app credits.

It is the "About" tab of the Settings window. A user opens it from that tab, or from the sidebar's Settings row while it carries the "Update" badge, to read the version, to report a problem, to read the licenses and notices or to open the app data folder in Finder.

---

## 2. HOW IT WORKS

### App info and updates

The page uses a pane header reading "About Skilled Transcriber" and one version block. The version block names the available and installed versions together ("Version 9.9.9 is available", "Installed on this Mac · v0.2.0") and its Open updater action invokes the existing updater directly. The sidebar Settings row stays on one line beside the compact update badge, whose accessible name is View available update and whose action opens About. Each group has a gray heading in sentence case at the 11 point semibold of the Settings group headings, held 8 points above its card, and the row labels read in sentence case. The "App info" group holds a "Version" row with the value of `CFBundleShortVersionString` read from the app bundle and an "Updates" row with the text from `updateRowGuidance`. That text follows `appState.sparkleUpdateStatus`. It shows "Checking..." while the updater works and otherwise sends the user to the menu bar. Above the groups, `updateBanner` adds a coloured banner with a title and a message for the current updater state, such as "Skilled Transcriber is up to date" or "Updates are disabled". The page holds no install control of its own.

### Support and privacy

The "Support" group holds the "Coffee" button on the "Support development" row, drawn in the same secondary style as the other row buttons, the "GitHub" button on the "Source code" row and the "Open report" button on the "Report a problem" row. "Coffee" opens the maintainer's coffee page. "GitHub" opens the fork repository. "Open report" calls `openManualDiagnosticReport`, which runs `recordManualReport` and sets `pendingDiagnosticIncident` for a manual incident report. The same group has the row "Automatic issue reporting prompts" with a toggle bound to `enableAutomaticDiagnosticIssuePrompts` and the help text "Suggest opening a GitHub issue after an app error". Switching the toggle calls `setAutomaticDiagnosticIssuePrompts`, which writes the config value. Turning it off dismisses a pending prompt that is not a manual report. The app sends no network analytics and the Privacy group is gone.

The "Spread the word" group appears only when `completedWordMilestone` returns a milestone for the words already dictated, and its "Post on X" and "LinkedIn" buttons call `openContributionSidebarShare`.

### Data, licenses and acknowledgements

The "Data" group prints the folder from `AppIdentity.supportDirectoryURL` under "App data directory". The "Open" button reveals that folder in Finder.

The "Licenses" group shows the app's Apache License 2.0 with Copyright (c) 2026 Michel Kerkmeester, the upstream credit "Based on Muesli by Pranav Hari, MIT" with Copyright (c) 2026 Pranav Hari, a "View notices" button on the "Third-party notices" row and a "View terms" button on the "Model terms" row. Each button sets `noticesFocus`, which presents the `AboutNoticesView` sheet: "View notices" opens it at the top and "View terms" opens it scrolled to the model terms.

`AboutNoticesView` is titled "All notices" and opens with the `noticeIntro` sentence. It shows the app's Apache License 2.0 notice and the upstream Muesli MIT license text, then the "Third-party notices" section with one row for every `AboutAcknowledgements.acknowledgements` entry with its name, license, copyright and summary, read by VoiceOver as one stop. An entry with a `noticePath` prints that path and an entry with `bundledNotices` offers a disclosure group with the bundled license text. The sheet reads those texts from `Bundle.module` once when it appears, not while it draws. Escape or "Done" closes it. Its "Model terms" section lists `AboutAcknowledgements.modelTerms` with an "Open" button for each terms URL. The sheet states that downloaded models keep their own terms and names MedASR, Phonon-2.5, Parakeet Redux and LocalVQE.

The "Acknowledgements" group lists `AboutAcknowledgements.aboutPageSections()` under the headings "Vendored and adapted source", "Swift packages", "Models" and "Fonts and assets". It skips the app and upstream Muesli entries the "Licenses" group already shows. Swift packages draw as one-line rows with the license on the right; the other entries show a name, a summary and their license and copyright line. `AboutAcknowledgements` is the single acknowledgements source and keeps one `packageIdentity` per `Package.resolved` pin.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `muesli-native/sources/muesli-native-app/about-view.swift` | Handler | line 8: AboutView builds the groups, rows and buttons of the "About" page |
| `muesli-native/sources/muesli-native-app/about-acknowledgements.swift` | Shared | line 113: AboutAcknowledgements holds the app and upstream licenses, acknowledgements, model terms and notice text loader |
| `muesli-native/sources/muesli-native-app/about-acknowledgements.swift` | Handler | line 846: AboutNoticesView builds the full notices and model terms sheet |
| `muesli-native/sources/muesli-native-app/dashboard-root-view.swift` | Handler | Shows the page for the sidebar item and passes the callbacks |
| `muesli-native/sources/muesli-native-app/muesli-controller.swift` | Handler | `openManualDiagnosticReport` and `setAutomaticDiagnosticIssuePrompts` change the report state and the config |
| `muesli-native/sources/muesli-native-app/diagnostic-incident-reporter.swift` | Shared | `recordManualReport` builds the manual incident and stores it on the app state |
| `muesli-native/sources/muesli-native-app/contribution-milestone-prompt.swift` | Shared | `completedWordMilestone` decides whether the share group appears |
| `muesli-native/sources/muesli-native-app/app-identity.swift` | Shared | `supportDirectoryURL` supplies the folder shown in the "Data" group |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `muesli-native/tests/muesli-tests/update-failure-guidance-tests.swift` | Automated test | Reads the About view source and expects the menu bar guidance text and no in-app install controls |
| `muesli-native/tests/muesli-tests/fork-branding-tests.swift` | Automated test | Checks the visible Skilled Transcriber copy and the upstream credit |
| `muesli-native/tests/muesli-tests/about-tagline-tests.swift` | Automated test | Pins the About tagline to the picked public tagline and the page header subtitle |
| `muesli-native/tests/muesli-tests/about-acknowledgements-tests.swift` | Automated test | Checks the acknowledgements model against `Package.resolved` and bundled license files, the model terms entry points and the About notices sheet wiring |

---

## 4. SOURCE METADATA

- Group: App shell
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `app-shell/about-screen.md`
- Origin: upstream

Related references:
- [diagnostics.md](diagnostics.md) - Sends a diagnostic incident report
