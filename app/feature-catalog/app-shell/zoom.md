---
title: "Main window zoom"
description: "The View menu zooms the main window like a browser, from 67 to 200 percent, and the app remembers the level."
trigger_phrases:
  - "main window zoom"
  - "zoom in"
  - "zoom out"
  - "actual size"
  - "zoom level"
version: 1.0.0.0
---

# Main window zoom

## 1. OVERVIEW

The View menu zooms the main window like a browser, from 67 to 200 percent, and the app remembers the level.

A user meets it in the **View** menu, or through Command-= and Command-Shift-= to zoom in, Command-minus to zoom out and Command-0 for actual size.

---

## 2. HOW IT WORKS

### The View menu

`addZoomItems` adds a separator and four items to the **View** menu, below **Dictations** and **Meetings**. "Zoom In" is shown with Command-+, which a US layout types as Command-Shift-=, and a hidden alternate item with the same action takes Command-= without Shift, as browsers do. "Zoom Out" takes Command-minus and "Actual Size" takes Command-0. A disabled item below them reads "Zoom Level: N%", and `menuNeedsUpdate` sets its title to the current level each time the menu opens. None of the items is titled "Zoom", which stays the resize command of the **Window** menu.

`validateMenuItem` disables "Zoom In" at 200 percent, "Zoom Out" at 67 percent and "Actual Size" at 100 percent. AppKit validates key equivalents too, so the shortcuts stop at the same ends.

### The steps and the stored level

`TranscriberZoomStep` holds the ladder 67, 75, 80, 90, 100, 110, 125, 150, 175 and 200 percent, and a step moves one rung at a time. `TranscriberZoom` writes the new step to UserDefaults under `dashboard.zoom.v1`, never to the settings file, and posts `TranscriberZoomDidChange`. At launch a missing value, a value that is not a number or a value that is not on the ladder opens at 100 percent.

### What scales

`TranscriberTheme` reads every type, spacing and corner token through `TranscriberMetrics.live`, which multiplies its base size by the zoom factor, and `rem` scales the point literals of the views. Text, icons, spacing, corners, and the sheets and popovers the main window opens all follow the level. At 100 percent with the width scale at 1, the factor is exactly 1, so every size is what it was before the zoom existed. System text styles are resized from their own AppKit font. Native controls cannot scale continuously, so `controlSize` steps them up or down through the control sizes: one size up from 125 percent, two from 175 percent and one size down at 75 percent and below.

The Agent terminal resizes its font to the level. Its view and its shell stay, the terminal grid reflows and the shell is told its new size, and a text selection in the terminal is cleared. The notes editor restyles its text for the new level without touching the text, the selection or the undo stack. During an input method composition it waits until the composition ends.

A zoom change rebuilds no view, so drafts, scroll offsets, open sheets, focus and a running recording stay as they were.

The chat message bubble from the design system takes its padding and corner radius through the theme's `metric`, which the main window maps to `rem`.

When the sidebar column is shorter than its header, its footer and a few rows, the whole column scrolls as one, so every row stays reachable at 200 percent on a laptop. A taller column keeps the fixed footer it has at 100 percent.

### The width scale

The main window's content width adds a scale beside the operator's step through `TranscriberFluidScale`. At 1000 points and below the scale is 90 percent. It rises along a straight line to 100 percent at 1440 points, holds at 100 percent through 1920 points, rises along a straight line to 112 percent at 5120 points and holds at 112 percent above that. The curve moves in 2 percent steps with 8 points of hysteresis, so a window resting on a border does not flicker. The text floor is 11 points: `TranscriberTheme.textSize` keeps text at the floor, or at the operator's step size when that is lower.

`TranscriberZoom.factor` is `step.factor * scale`, so every rem length follows both the step and the width. The main window reports its content width when it resizes and before it first shows, and `followsWindowWidth` is enabled at launch in `app-delegate.swift`. A live resize publishes the scale once when the drag ends. The View menu, the stored preference and the zoom commands speak of the operator's step alone.

### What stays at 100 percent

The menu bar menu, the notch pill, the floating indicators, the floating transcript panel and the permission guides stay at 100 percent. Their hosts set `transcriberZoomExempt`, and the shared controls inside them read `TranscriberMetrics.fixed`. The Insights share card always renders at 100 percent, so its exported image is the same at every level.

### The window minimum

The main window's minimum content size is 520 by 600 points at 100 percent. At a larger level `TranscriberZoomWindowSizing.contentSize` multiplies it by the factor and caps each side at 90 percent of the visible screen, and the minimum never drops below the base. When the window is smaller than the new minimum it grows to it, keeps its top edge and stays on the visible screen. The window applies the rule again when it moves to another screen. The onboarding window and the recent history window follow the same level and the same rule.

A sheet or popover the main window opens is capped by `sheetContentSize` at 90 percent of the screen and at the window's own content size, which the dashboard publishes as `zoomPresentingContentSize`, so a zoomed sheet never hangs over the edge of its window. It never drops below its size at 100 percent.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/app-delegate.swift` | Handler | line 527: addZoomItems adds Zoom In with its unshifted alternate, Zoom Out, Actual Size and the level item to the View menu |
| `native/sources/native-app/app-delegate.swift` | Handler | line 211: validateMenuItem disables the zoom commands at the ends of the ladder and Actual Size at 100 percent |
| `native/sources/native-app/zoom.swift` | Shared | line 13: TranscriberZoomStep holds the ladder of steps and the factor of each |
| `native/sources/native-app/zoom.swift` | Shared | line 96: TranscriberZoom keeps the current step, stores it under dashboard.zoom.v1 and posts the change |
| `native/sources/native-app/zoom.swift` | Shared | line 32: TranscriberFluidScale sets the width curve, its 2 percent steps, its 8 point hysteresis and its 11 point text floor |
| `native/sources/native-app/zoom.swift` | Shared | line 143: factor multiplies the step factor by the width scale, and line 159: windowWidthChanged applies the width curve |
| `native/sources/native-app/app-delegate.swift` | Handler | line 38: followsWindowWidth is enabled before the main window opens |
| `native/sources/native-app/zoom.swift` | Shared | line 208: TranscriberZoomWindowSizing scales a window minimum and caps it at 90 percent of the screen |
| `native/sources/native-app/zoom.swift` | Shared | line 225: sheetContentSize caps a zoomed sheet at the screen share and at the presenting window |
| `native/sources/native-app/dashboard-root-view.swift` | Shared | line 117: zoomPresentingContentSize carries the main window's content size to its sheets |
| `native/sources/native-app/design-system/organisms/sidebar-view.swift` | Handler | line 686: pinnedFooterMinimumHeight is the column height below which the sidebar scrolls as one |
| `native/sources/native-app/design-system/tokens/chat-theme.swift` | Shared | line 26: metric maps a design size of the message bubble to the host's zoomed size |
| `native/sources/native-app/design-system/tokens/theme.swift` | Shared | TranscriberMetrics scales the type, spacing, corner, control-height and icon tokens by the zoom factor |
| `native/sources/native-app/design-system/tokens/theme.swift` | Shared | controlSize steps a native control through the control sizes |
| `native/sources/native-app/design-system/tokens/theme.swift` | Shared | rem scales a point literal of a view by the zoom factor |
| `native/sources/native-app/recent-history-window-controller.swift` | Handler | line 276: applyZoom raises the main window minimum after a zoom and on a screen change |
| `native/sources/native-app/recent-history-window-controller.swift` | Handler | line 283: reportContentWidth passes the main window's content width to the zoom model |
| `native/sources/native-app/agent-terminal-view.swift` | Handler | line 85: applyZoom resizes the terminal font and keeps the view and its shell |
| `native/sources/native-app/insights-share-view.swift` | Handler | line 161: InsightsShareCard draws the exported card at fixed sizes |
| `native/sources/native-app/notes-block-editor.swift` | Handler | line 566: scale restyles the notes editor at the live zoom factor while keeping its text, selection and undo stack |
| `native/sources/native-app/floating-meeting-transcript-panel.swift` | Handler | line 417: transcriberZoomExempt keeps the floating transcript panel at 100 percent |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/zoom-tests.swift` | Automated test | Checks the ladder, its ends, the stored level, that a missing or unknown value opens at 100 percent, and the width curve with its steps, hysteresis, factor and text floor |
| `native/tests/transcriber-tests/zoom-menu-tests.swift` | Automated test | Checks the View menu items with their key equivalents, their enabled state at the ends, the level item and that Command-= and Command-Shift-= reach Zoom In |
| `native/tests/transcriber-tests/metrics-tests.swift` | Automated test | Checks rem and the tokens at 100 percent and when zoomed, the control size steps, the window minimum with its 90 percent cap and the exempt surfaces |
| `native/tests/transcriber-tests/zoom-global-tests.swift` | Automated test | Checks that a live zoom sizes a hosted view as a fresh view at that level and that a fixed view keeps its size |
| `native/tests/transcriber-tests/zoom-state-global-tests.swift` | Automated test | Checks that a zoom keeps drafts, scroll positions, an open sheet, the recording state and the Agent terminal shell, and that exempt surfaces draw the same at 100 and 200 percent |
| `native/tests/transcriber-tests/zoom-sheet-fit-tests.swift` | Automated test | Checks that every zoomed sheet fits its presenting window at 175 and 200 percent and keeps its size at 100 percent |
| `native/tests/transcriber-tests/bubble-zoom-tests.swift` | Automated test | Checks that the bubble padding follows the theme metric and that the default metric is the identity |

---

## 4. SOURCE METADATA

- Group: App shell
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `app-shell/zoom.md`
- Origin: fork-added (main-window-zoom)

Related references:
- [app-menus.md](app-menus.md) - The View menu that holds the zoom commands
- [theme.md](theme.md) - The theme tokens that the zoom scales
- [dashboard-window.md](dashboard-window.md) - The main window whose minimum grows with the zoom
