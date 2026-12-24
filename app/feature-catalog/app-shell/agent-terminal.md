---
title: "Agent terminal"
description: "An embedded terminal in the separate chat window that starts a login shell in the operator's agent folder only when the operator clicks Start, shows a permanent notice about where content goes and is off in private mode."
trigger_phrases:
  - "agent terminal"
  - "terminal guardrails"
  - "terminal privacy"
version: 1.0.0.0
---

# Agent terminal

## 1. OVERVIEW

The Agent terminal is the Terminal face of the separate chat window. It opens a login shell in an agent folder the operator chooses, so `claude`, `opencode` or `pi` runs beside the library with the Skilled Transcriber skill linked in. Three guardrails surround it: the shell starts only when the operator clicks Start, a permanent notice says where the content an agent reads goes, and the terminal is off while private mode is on.

A user meets it in the sidebar as the **Terminal** row under **Chat**, which opens the chat window in Terminal mode.

---

## 2. HOW IT WORKS

### The start policy

`AgentTerminalStartPolicy` is a pure type over two inputs, the trigger and the private-mode flag. It allows a start only for the trigger `operatorAction` and only while private mode is off. App launch, opening the tab, preparing the folder, changing the setting and a restored state each refuse, and an unknown trigger value refuses, because refusal is the default. The screen routes its Start and Restart buttons through the policy, so the rule lives in a type a test reaches and not only in button wiring.

### The launch plan and the folder

The allowed start builds an `AgentTerminalLaunchPlan`: a login shell (`-l -i`) in the configured folder, with the app folder on `PATH` and no meeting text in the arguments or the environment. The login shell reads the profile of the person, and macOS and that profile decide the final order of `PATH`, so another `transcriber-cli` on this Mac can come first there. The plan therefore sets `TRANSCRIBER_CLI` to the full path of the app's own copy, and the prepared `AGENTS.md` tells an agent to use it. A missing folder refuses with the folder named. `AgentTerminalFolderPreparer` writes `AGENTS.md` and links the skill into the prepared folder, idempotently and without overwriting operator files. Preparing never starts a shell.

The guide bars reading the current library folder and the folder an earlier version left in place, and `meeting-notes/`, `local-settings.json` and `config.json` in the skill and in the folder that holds it. An `AGENTS.md` that is still word for word one an earlier version wrote is replaced, so an edited file does not learn of `TRANSCRIBER_CLI`. Any other file keeps every line, and a rule for a library folder it does not name is added at the end. The same check runs before an agent starts, but only for a file that already names a library folder. A stored skill folder whose skill moved into `sk-cli--skilled-transcriber/` is followed there.

### The permanent notice

`AgentTerminalContentNotice` is one constant the screen draws at the top of every face, idle, running, exited and disabled alike, with no dismiss control. It leads with the bold sentence **Agents send files and transcriber-cli output to their own model provider.** and follows with a second sentence that the summary model setting does not apply, a shell may inherit the app's microphone, contacts, calendar and automation permissions, and the notice cannot restrict shell commands. The notice claims no enforcement.

### Library link and Start shell

`AgentTerminalSetupView` shows Agent folder and Skill folder with their paths, Change buttons and distinct accessible names. A separate card row reads **Link your entire meeting library** and states that this adds AGENTS.md and links the skill and all saved meetings, and that agents in this folder can read every meeting. Its own **Prepare folder** button repeats that consequence beside the action. Below it the **Start shell** button carries the caption **Opens a shell in the agent folder. You choose which agent to run.** Folder changes and starting a shell stay separate actions, and long paths middle-truncate with the full path available on focus, hover and VoiceOver.

### Private mode

`AgentTerminalScreenPolicy` decides what the screen and the sidebar draw. While private mode is on, the face is `disabledPrivateMode` whatever the session holds. The face leads with **Private mode is on** and a second line that says Terminal is unavailable and where to review the setting, without turning private mode off. The sidebar hides the Terminal row in the full sidebar and in the collapsed rail, the start policy refuses a start and setup controls leave the keyboard order. `ContentPrivacy` posts `didChangeNotification` on every real change of the mode, and `AgentTerminalSession` observes it, so a running shell ends in the same turn private mode turns on, wherever its window is. The end hangs up the shell, then force-ends both the shell group and the terminal foreground job group after the grace wait, so an interactive shell's foreground job cannot survive. The still-running note appears only after a kill succeeds and clears when private mode turns off or the shell ends normally. The end does not depend on the terminal screen being visible, and the change is announced to VoiceOver.

### The session

`AgentTerminalSession` owns the one SwiftTerm view and its process. It holds no terminal and no process until `start` runs, quitting the app hangs the shell up, and the terminal font follows the main window zoom while the view and its shell stay.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/agent-terminal-start-policy.swift` | Shared | line 43: decide allows a start only for the operator's action and only while private mode is off |
| `native/sources/native-app/agent-terminal-start-policy.swift` | Shared | line 72: text holds the one permanent notice about where content goes |
| `native/sources/native-app/agent-terminal-start-policy.swift` | Shared | line 76: face turns the screen off in private mode whatever the session holds |
| `native/sources/native-app/agent-terminal-start-policy.swift` | Shared | line 121: sidebarItemVisible hides the Terminal row while private mode is on |
| `native/sources/native-app/agent-terminal-screen.swift` | Handler | line 10: face chooses what the screen draws from private mode and the session state |
| `native/sources/native-app/agent-terminal-screen.swift` | Handler | line 83: decide routes the Start button through the policy before any shell starts |
| `native/sources/native-app/agent-terminal-screen.swift` | Handler | line 47: AgentTerminalContentNoticeView draws the permanent notice at the top of every face |
| `native/sources/native-app/agent-terminal-screen.swift` | Handler | line 68: AgentTerminalDisabledView shows the disabled message while private mode is on |
| `native/sources/native-app/agent-terminal-view.swift` | Handler | line 58: endForPrivateMode ends a running shell when private mode turns on |
| `native/sources/native-app/agent-terminal-launch-plan.swift` | Shared | line 56: make builds the login shell plan and refuses a missing folder |
| `native/sources/transcriber-core/content-privacy.swift` | Shared | line 12: didChangeNotification posts every real change of the private mode |
| `native/sources/native-app/agent-terminal-start-policy.swift` | Shared | line 121: sidebarItemVisible hides the Terminal row in the full sidebar while private mode is on |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/agent-terminal-guardrail-tests.swift` | Automated test | Checks the start policy per trigger, the unknown trigger, the notice in every face, the private-mode face, the sidebar rule, the end of a running shell and the wiring of every guardrail |
| `native/tests/transcriber-tests/agent-terminal-launch-plan-tests.swift` | Automated test | Checks the launch plan an allowed start builds and that it carries no meeting text |
| `native/tests/transcriber-tests/agent-terminal-folder-preparer-tests.swift` | Automated test | Checks that preparing the folder is idempotent and never starts a shell |
| `native/tests/transcriber-tests/chat-page-mode-tests.swift` | Automated test | Checks the window modes the Terminal face lives in |
| `native/tests/transcriber-tests/screenshot-reference-render-tests.swift` | Automated test | Draws the Terminal faces from fixture data, idle with the notice and disabled in private mode |

---

## 4. SOURCE METADATA

- Group: App shell
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `app-shell/agent-terminal.md`
- Origin: fork-added (agent-terminal)

Related references:
- [privacy-mode.md](privacy-mode.md) - The private mode the terminal is off in
- [sidebar.md](sidebar.md) - The sidebar that hides the Terminal row in private mode
- [zoom.md](zoom.md) - The zoom that scales the terminal font and keeps its shell
