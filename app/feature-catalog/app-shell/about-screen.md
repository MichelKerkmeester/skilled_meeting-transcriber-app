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

It is the "About" tab of the Settings page. A user opens it from that tab, or from the sidebar's Settings row while it carries the "Update" badge, to read the version, to report a problem, to read the licenses and notices or to open the app data folder in Finder.

---

## 2. HOW IT WORKS

### App info and updates

The page opens under the heading "About Skilled Transcriber", in the role of every Settings section, with the tagline under it, and one version block. The version block names the available and installed versions together ("Version 9.9.9 is available", "Installed on this Mac · 0.2.0") and its Open updater action invokes the existing updater directly. With no update news the block reads "Version 0.2.0" over "Installed on this Mac" beside a check, one version and installation line instead of the installed state twice. App licenses, Third-party notices and Model terms show their supporting line under the name with a chevron, so a long license line wraps under the name instead of squeezing it. `AboutVersionLogic.block` names each updater state in the block: checking, busy with its message, disabled with its message, failed with "Update check failed" and the updater's error, and up to date, each keeping the installed version line. The busy and disabled states keep the Open updater action, and the failed state offers the same action as Try again. The sidebar Settings row stays on one line beside the compact update badge, whose accessible name names the action and destination, one of "View available update", "View ready update", "View available model update" or "View ready model update", and whose action opens About for an app update or Models for a cleanup model update. Each group has a gray heading in sentence case at the 11 point semibold of the Settings group headings, held 8 points above its card, and the row labels read in sentence case. The page holds no install control of its own.

### Support and privacy

The "Support" group holds the "Support development" row with the "Coffee" and "Source code" buttons beside each other, drawn in the same secondary style as the other row buttons, and the "Open report" button on the "Report a problem" row. "Coffee" opens the maintainer's coffee page. "Source code" opens the fork repository. "Open report" calls `openManualDiagnosticReport`, which runs `recordManualReport` and sets `pendingDiagnosticIncident` for a manual incident report. The same group has the row "Automatic issue reporting prompts" with a toggle bound to `enableAutomaticDiagnosticIssuePrompts` and the help text "Suggest opening a GitHub issue after an app error". Switching the toggle calls `setAutomaticDiagnosticIssuePrompts`, which writes the config value. Turning it off dismisses a pending prompt that is not a manual report. The app sends no network analytics and the Privacy group is gone.

The "Spread the word" group appears only when `completedWordMilestone` returns a milestone for the words already dictated, and its "Post on X" and "LinkedIn" buttons call `openContributionSidebarShare`.

### Data, licenses and acknowledgements

One group, "Local data and licenses", holds these rows. Its "App data" row carries the "Open data folder" button, which reveals the folder from `AppIdentity.supportDirectoryURL` in Finder. The page prints no folder path.

The same group holds three link rows, and each row is itself the button, with its name, a supporting line and a chevron: "App licenses" with the line "Apache License 2.0 · Based on work by Pranav Hari, MIT", "Third-party notices" with "Libraries and fonts" and "Model terms" with "Licenses and usage policies". "App licenses" sets `noticesFocus` to `.top`, "Third-party notices" to `.thirdParty` and "Model terms" to `.modelTerms`, and each presents the `AboutNoticesView` sheet. The sheet opens at the top from "App licenses", at the third-party section from "Third-party notices" and at the model terms from "Model terms".

`AboutNoticesView` is titled "All notices" and opens with the `noticeIntro` sentence. It shows the app's Apache License 2.0 notice and the upstream MIT license text, then the "Third-party notices" section with one row for every `AboutAcknowledgements.acknowledgements` entry with its name, license, copyright and summary, read by VoiceOver as one stop. An entry with a notice carries its text in `bundledNotices` and has a "Show license" button, which opens the text in the sheet under its `noticePath`. The sheet reads those texts from `Bundle.module` once when it appears, not while it draws. Escape or "Done" closes it. Its "Model terms" section lists `AboutAcknowledgements.modelTerms` with an "Open" button for each terms URL. The sheet states that downloaded models keep their own terms and names MedASR, Phonon-2.5, Parakeet Redux and LocalVQE.

The same group ends with the "Acknowledgements" row, which shows the count of credited libraries and models beside a caret. The row is a disclosure button and the "Acknowledgements" group is drawn only in the expanded state, so scrolling alone never reveals it: the user clicks the row to expand the group. The expanded group lists `AboutAcknowledgements.aboutPageSections()` under the headings "Vendored and adapted source", "Swift packages", "Models" and "Fonts and assets". The app and upstream entries are filtered out through `ownSectionIDs`, so the list does not repeat them. Swift packages draw as one-line rows with the license on the right, and the other entries show a name, a summary and their license and copyright line. `AboutAcknowledgements` is the single acknowledgements source and keeps one `packageIdentity` per `Package.resolved` pin.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/about-view.swift` | Handler | line 8: AboutView builds the groups, rows and buttons of the "About" page |
| `native/sources/native-app/about-acknowledgements.swift` | Shared | line 131: AboutAcknowledgements holds the app and upstream licenses, acknowledgements, model terms and notice text loader |
| `native/sources/native-app/about-acknowledgements.swift` | Handler | line 1012: AboutNoticesView builds the full notices and model terms sheet |
| `native/sources/native-app/dashboard-root-view.swift` | Handler | Shows the page for the sidebar item and passes the callbacks |
| `native/sources/native-app/controller.swift` | Handler | `openManualDiagnosticReport` and `setAutomaticDiagnosticIssuePrompts` change the report state and the config |
| `native/sources/native-app/diagnostic-incident-reporter.swift` | Shared | `recordManualReport` builds the manual incident and stores it on the app state |
| `native/sources/native-app/contribution-milestone-prompt.swift` | Shared | `completedWordMilestone` decides whether the share group appears |
| `native/sources/native-app/app-identity.swift` | Shared | `supportDirectoryURL` supplies the folder the "Open data folder" button reveals |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/update-failure-guidance-tests.swift` | Automated test | Reads the About view source and expects the menu bar guidance text and no in-app install controls |
| `native/tests/transcriber-tests/branding-tests.swift` | Automated test | Checks the visible Skilled Transcriber copy and the upstream credit |
| `native/tests/transcriber-tests/about-tagline-tests.swift` | Automated test | Pins the About tagline to the picked public tagline and the page header subtitle |
| `native/tests/transcriber-tests/about-acknowledgements-tests.swift` | Automated test | Checks the acknowledgements model against `Package.resolved` and bundled license files, the model terms entry points and the About notices sheet wiring |

---

## 4. SOURCE METADATA

- Group: App shell
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `app-shell/about-screen.md`
- Origin: upstream

Related references:
- [diagnostics.md](diagnostics.md) - Sends a diagnostic incident report
