---
title: "Computer use settings"
description: "The Computer Use settings choose the planner, the Planner provider row and model, the thinking effort and the execution timeout."
trigger_phrases:
  - "computer use settings"
  - "planner model settings"
  - "computer use timeout"
  - "on-device planner setting"
version: 1.0.0.0
---

# Computer use settings

## 1. OVERVIEW

The Computer Use settings choose the planner, the Planner provider row and model, the thinking effort and the execution timeout.

A person meets them in the "Computer Use" section of the "Experimental" settings pane. A spoken command can change a Skilled Transcriber setting through `ComputerUseSettings`.

---

## 2. HOW IT WORKS

The section shows "Enable planner" with the `cua_planner` setting, "Planner provider" with `cua_backend` and "Planner model" with `cua_model`. A ChatGPT planner model that lists selectable efforts also shows "Thinking" with `cua_thinking`. It also shows "Execution timeout" with `computerUseTimeoutSeconds`. The Planner provider menu offers "ChatGPT" and "On-device".

New choices are limited to `SummaryModelPreset.computerUsePlannerModels` for ChatGPT and available local planner models for On-device. The stored model is always kept in the menu, including an unavailable local or custom model. An unavailable stored local model shows "Download this on-device planner in Models first." The Planner provider choice stores a model ID on `computerUsePlannerModel`. "ChatGPT" clears the value, so the `plannerModel` method on `ComputerUsePlannerClient` returns `defaultModel`. "On-device" stores the first available model from `ComputerUseLocalPlanner`. The choice reports "Download Gemma in Models to use an on-device planner." when no local model is available.

The planner settings live in the Skilled Transcriber settings catalog. A spoken command can change a catalog setting through `ComputerUseSettings`. Its `run` method gives the planner a public index, lets it inspect a setting, ask a question and apply a setting. A command about another app returns no settings result, so the desktop planner handles it. The default `planningTimeout` is 180 seconds. Time spent answering questions does not consume that budget.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/computer-use-settings.swift` | Handler | line 14: ComputerUseSettings interprets a spoken command as a settings request or hands it to the desktop planner. |
| `native/sources/native-app/settings-view.swift` | Handler | Builds the "Computer Use" section with the planner, Planner provider, model, thinking and timeout controls. |
| `native/sources/native-app/settings-definitions.swift` | Shared | Defines the `cua_planner`, `cua_backend`, `cua_model` and `cua_thinking` settings. |
| `native/sources/native-app/models.swift` | Shared | Declares `computerUsePlannerModel` and `computerUseTimeoutSeconds`. |
| `native/sources/native-app/computer-use-planner-client.swift` | Shared | Selects the planner model and the default model. |
| `native/sources/native-app/computer-use-local-planner.swift` | Shared | Supplies the on-device planner models and the `isLocal` check. |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/computer-use-settings-tests.swift` | Automated test | Checks setting changes, questions and prompt refusals in `ComputerUseSettings`. |

---

## 4. SOURCE METADATA

- Group: Computer use
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `computer-use/computer-use-settings.md`
- Origin: upstream

Related references:
- [computer-use-agent.md](computer-use-agent.md) - The desktop run that starts when the command is not a settings request.
- [computer-use-local-planner.md](computer-use-local-planner.md) - The on-device planner behind the "On-device" choice.
