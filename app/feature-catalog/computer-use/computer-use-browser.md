---
title: "Browser automation"
description: "Browser automation lists and drives Google Chrome tabs for a computer use run through AppleScript."
trigger_phrases:
  - "browser automation"
  - "chrome tabs in computer use"
  - "page text from chrome"
  - "navigate browser tab"
version: 1.0.0.0
---

# Browser automation

## 1. OVERVIEW

Browser automation lists and drives Google Chrome tabs for a computer use run through AppleScript.

A computer use run reaches these tools when the planner chooses a browser action. The app sends AppleScript to Google Chrome and reads page text with read-only JavaScript.

---

## 2. HOW IT WORKS

### Core behavior

`ComputerUseBrowserAutomation` supports Google Chrome only. Every function that runs a script calls `supportsBrowser` first and returns an unsupported result with "Browser tools currently support Google Chrome only" for any other browser identifier.

`listTabs` reads the title, the URL and the active flag of every tab and returns one line per tab. With no open tab it returns "No browser tabs". `activateTab` selects a tab and brings its window to the front. `openNewTab` activates Chrome and, when a window exists, opens and activates a tab in the front window. When Chrome has no windows, it executes `make new window`. `navigate` writes the address into the requested tab. `navigateScript` falls back to the active tab when the index is out of range and reports "used active tab fallback".

`pageText` uses `slice(0, 12000)`. `queryDOM` uses `Array(attributes.prefix(12))`, `querySelectorAll(selector).slice(0, 80)` and node text `slice(0, 500)`. `runReadOnlyJavaScript` truncates the script output with `String(output.prefix(12000))` before interpolating `successPrefix`. Long page text and DOM results are truncated rather than returned in full. The JavaScript slices count UTF-16 units, while Swift's 12,000-Character prefix counts Character values. Both run read-only JavaScript through Apple Events. A navigation to an address that is not http or https fails validation before it runs: the executor returns `unsupported` with "navigate_url requires a safe http or https url" ("navigate_active_browser_tab requires a safe http or https url" for the active-tab call) and the run ends failed with that message.

### Process and failures

The script runs as an `/usr/bin/osascript` process. Cancelling the task terminates that process and returns a cancelled result. Both of its pipes are read while it runs, so a long answer cannot stall the run. When Chrome blocks JavaScript from Apple Events, the failure reads "Chrome Apple Events JavaScript permission is required for browser page tools". Any other error keeps its own words. A page script that gives no answer is a failure as well.

A failed tab list, page read or DOM query does not end the run. The planner gets the reason and goes on with the screenshot and the visible elements, so it then sees the visible part of the page only. A failed tab switch or navigation goes on the same way only when Chrome or macOS refused the control.

`ComputerUseToolExecutor` maps `listBrowserTabs`, `activateBrowserTab`, `openNewBrowserTab`, `navigateURL`, `navigateActiveBrowserTab`, `pageGetText` and `pageQueryDOM` to these calls. The tool registry declares each one with its required arguments.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/computer-use-browser-automation.swift` | Handler | line 9: ComputerUseBrowserAutomation runs the Chrome scripts for tabs, navigation and page reads |
| `native/sources/native-app/computer-use-executor.swift` | Handler | `execute` routes the browser tool names to the automation calls |
| `native/sources/native-app/computer-use-tool-registry.swift` | Shared | Declares the browser tool definitions and their required arguments |
| `native/sources/native-app/computer-use-planner-types.swift` | Shared | Declares the browser tool names and the confirmation rule for unsafe addresses |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/computer-use-executor-tests.swift` | Automated test | Drives `listTabs`, `activateTab`, `openNewTab`, `navigate`, `navigateScript`, `pageText` and `queryDOM` through `runAppleScriptForTests` |

---

## 4. SOURCE METADATA

- Group: Computer use
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `computer-use/computer-use-browser.md`
- Origin: upstream

Related references:
- [computer-use-tools.md](computer-use-tools.md) - Computer use actions
- [computer-use-local-planner.md](computer-use-local-planner.md) - On-device planner
