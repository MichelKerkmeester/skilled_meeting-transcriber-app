---
title: "Computer use agent"
description: "The computer use agent observes the active screen and runs one tool action at a time until a spoken task is done or stopped."
trigger_phrases:
  - "computer use agent"
  - "computer use command"
  - "let Skilled Transcriber use my mac"
  - "Skilled Transcriber controls another app"
version: 1.0.0.0
---

# Computer use agent

## 1. OVERVIEW

The computer use agent observes the active screen and runs one tool action at a time until a spoken task is done or stopped.

A person holds the "Hold for a computer use command" shortcut and speaks a command. Skilled Transcriber records the command, transcribes it and plans the steps in the current app.

---

## 2. HOW IT WORKS

Skilled Transcriber records the command from the "Hold for a computer use command" shortcut and transcribes the audio. It first checks whether the command is a Skilled Transcriber settings request. If not, it checks Screen Recording access and calls `run` on a `ComputerUsePlannerRuntime` when access is granted.

The runtime observes the active window, sends the command, the step number, the window state and the earlier tool results to the planner and receives one tool call. `ComputerUsePlannerClient` builds that request in `planNextTool` and sends it to the planner model. `ComputerUseToolExecutor` performs the call. After a change the runtime observes again and compares the window state. A repeated action with no visible change stops the run.

The loop ends when the planner returns `finish` or `fail`, when it reaches the step limit, when the execution timeout expires, when the runtime reports a failure or when the user stops the run. The result is one of `done`, `timedOut`, `needsConfirmation`, `failed` or `cancelled`. A tool call that needs confirmation returns `needsConfirmation` before the action runs. The floating indicator shows short states such as "Reading screen", "Clicking" and "Typing", then a final state such as "Done", "Failed" or "Cancelled".

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/computer-use-planner-runtime.swift` | Handler | line 32: ComputerUsePlannerRuntime runs the observe, plan and act loop. |
| `native/sources/native-app/computer-use-planner-client.swift` | Shared | Sends each plan request to the selected model and decodes one native tool call. |
| `native/sources/native-app/computer-use-executor.swift` | Shared | Performs the selected tool call against the screen or an accessibility element. |
| `native/sources/native-app/computer-use-observation.swift` | Shared | Captures the window, screenshot, accessibility elements, selection and cursor. |
| `native/sources/native-app/controller.swift` | Handler | Starts the command recording, runs the runtime and presents the result. |
| `native/sources/native-app/shortcuts-view.swift` | Handler | Shows the "Hold for a computer use command" row with its key cap and switch. |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/computer-use-planner-tests.swift` | Automated test | Exercises `ComputerUsePlannerRuntime` result statuses and tool call handling. |

---

## 4. SOURCE METADATA

- Group: Computer use
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `computer-use/computer-use-agent.md`
- Origin: upstream

Related references:
- [computer-use-tools.md](computer-use-tools.md) - The actions the agent can choose.
- [computer-use-settings.md](computer-use-settings.md) - The planner, model and timeout controls.
