---
title: "Computer use actions"
description: "The computer use actions are the screen reads, clicks, typing, key presses, scrolling, dragging and browser calls that Skilled Transcriber can run on the Mac."
trigger_phrases:
  - "computer use actions"
  - "computer use tools"
  - "click and type on my mac"
  - "browser actions for computer use"
version: 1.0.0.0
---

# Computer use actions

## 1. OVERVIEW

The computer use actions are the screen reads, clicks, typing, key presses, scrolling, dragging and browser calls that Skilled Transcriber can run on the Mac.

The planner chooses one action per step from this catalog. A person sees the action happen in the target app.

---

## 2. HOW IT WORKS

### The catalog and the executor

`ComputerUseToolRegistry` holds the `definitions` array. Each entry names a tool, describes it, gives its argument schema and records a risk policy and a flag that marks a change. `nativeToolDefinitions` turns the entries into the function definitions that the planner model receives. The catalog covers app and window reads, `launch_app`, `move_cursor`, `click_element`, `click_point`, `perform_secondary_action`, `edit_text`, `set_value`, `type_text`, `paste_text`, `press_key`, `hotkey`, `scroll` and `drag`. It also carries the browser tab, navigation and page calls. The catalog ends with `finish` and `fail`.

`ComputerUseToolExecutor` runs each call. The `execute` method checks `validationFailure` and `requiresConfirmation` before it dispatches. Element calls resolve an `element_id` or `element_index` from the latest observation. A single left click presses the element through Accessibility. Two clicks or the right button use the mouse in the middle of the element. Coordinate calls use the `screenshot_id` of the current screenshot. Text entry activates the named app and can focus the observed element first. Paste writes the text to the clipboard and restores the earlier contents.

### Confirmation

`edit_text` is prepared by `ComputerUseTextEditing` before the runtime applies the edit. A coordinate click with no label, a risky target label, Command with Q, W, Return, Enter, Delete or Backspace, the actions `AXConfirm` and `AXDelete` and an unsafe URL each need confirmation. The executor returns `needsConfirmation` for those calls before it acts, except that an unsafe URL fails `validationFailure` first and comes back as `unsupported`. The executor does not run `edit_text` itself.

`ComputerUseActionRisk` holds the words, in English and Dutch. The label comes from the model, so the executor also reads the control on the screen before a click, a secondary action or a text entry that clicks its field first. It tests the title, the description and the help of the nearest button, link or menu item at that place. For a text entry it reads the field itself first and what lies over the middle of the field after the named app is in front, so a window of another app does not decide. The value is not read, so a click in a text that holds the word "send" goes on. Confirmation ends the run with **Confirm**. There is no button to go on, so the person does that last step by hand.

### What the stop does not catch

The stop has limits. A plain Return is never stopped, also not one that comes from a line break in `type_text`, and in some apps that sends a message. A button without any text of its own, a control the app does not describe to Accessibility, a drag without a risky label and a send shortcut of one app, such as Command-Shift-D in Mail, are not recognized either.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/computer-use-tool-registry.swift` | Shared | line 82: ComputerUseToolRegistry declares each tool, its schema and its risk policy. |
| `native/sources/native-app/computer-use-executor.swift` | Handler | Performs each tool call against the screen or an accessibility element. |
| `native/sources/native-app/computer-use-action-risk.swift` | Shared | Holds the risky words and keys and judges the control on the screen. |
| `native/sources/native-app/computer-use-planner-types.swift` | Shared | Defines the tool names, arguments, validation and confirmation rules. |
| `native/sources/native-app/computer-use-browser-automation.swift` | Shared | Runs the browser tab, navigation and page read calls. |
| `native/sources/native-app/writing-service.swift` | Shared | Prepares an `edit_text` call from an observed editable field. |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/computer-use-planner-tests.swift` | Automated test | Checks the tool schemas, the native definitions and the decoded tool calls. |
| `native/tests/transcriber-tests/computer-use-action-risk-tests.swift` | Automated test | Checks which controls, keys and actions stop a run, with and without a label. |
| `native/tests/transcriber-tests/computer-use-executor-tests.swift` | Automated test | Checks paste, scroll, stale element and browser URL behavior. |

---

## 4. SOURCE METADATA

- Group: Computer use
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `computer-use/computer-use-tools.md`
- Origin: upstream

Related references:
- [computer-use-agent.md](computer-use-agent.md) - The loop that chooses one action per step.
- [computer-use-browser.md](computer-use-browser.md) - The browser tab, navigation and page calls.
