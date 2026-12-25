---
title: "Cursor overlay"
description: "The cursor overlay holds the shared marker for a computer use action and lets the floating indicator decide when to show it."
trigger_phrases:
  - "cursor overlay"
  - "computer use cursor"
  - "where is Skilled Transcriber clicking"
  - "Skilled Transcriber pointer marker"
version: 1.0.0.0
---

# Cursor overlay

## 1. OVERVIEW

The cursor overlay holds the shared marker for a computer use action and lets the floating indicator decide when to show it.

The spoken words appear before the actions. Concrete action statuses such as Typing can then replace them. Cursor feedback cannot replace the indicator or its ✕ while the run is stoppable.

---

## 2. HOW IT WORKS

`ComputerUseCursorOverlay` holds the shared marker. `ComputerUseToolExecutor` calls its `show` method with an element frame or a screenshot coordinate for an element click, a point click, a drag, an element scroll, a pointer move, a text field focus and a secondary action. The marker appears before the action for the element click, the point click and the secondary action. For the text field focus it appears before the click into the field. The element scroll and the pointer move show the marker after their action. A drag shows it at the start and at the end.

When the floating indicator is attached, `show` passes the point and label to `showComputerUseCursor`. The spoken words appear before the actions. Concrete action statuses such as Typing can then replace them. Cursor feedback cannot replace the indicator or its ✕ while the run is stoppable. That method returns without a marker unless the indicator is idle, no cancellation control is active and no Quill answer is open. With a notch indicator and no cancellation control, it shows the label as the notch status, or "Computer use" when no label came.

When no indicator is attached, the overlay uses a fallback borderless panel at the point. The panel ignores mouse events. The view draws a blue ring around a white center. The panel hides itself after a delay. The controller calls `hideComputerUseCursor` on the indicator when a run ends.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/computer-use-cursor-overlay.swift` | Handler | line 8: ComputerUseCursorOverlay places the marker at a point and hides the fallback panel after a delay. |
| `native/sources/native-app/computer-use-executor.swift` | Handler | Calls the overlay for the pointer and element actions. |
| `native/sources/native-app/floating-indicator-controller.swift` | Handler | Shows the marker in the floating pill or the label as the notch status, with "Computer use" as the fallback, and keeps the Stop control in place. |
| `native/sources/native-app/controller.swift` | Handler | Attaches the indicator and hides its marker when a run ends. |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/computer-use-planner-tests.swift` | Automated test | Checks that the cursor marker does not replace the stationary Stop control during a run. |

---

## 4. SOURCE METADATA

- Group: Computer use
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `computer-use/computer-use-cursor.md`
- Origin: upstream

Related references:
- [computer-use-agent.md](computer-use-agent.md) - The run that drives the marker.
- [computer-use-tools.md](computer-use-tools.md) - The actions that show the marker.
