---
title: "Headless Presentation Test Support"
description: "Objective-C test target that keeps every window and panel a test orders in off the real screen, while visibility state still reads as shown."
trigger_phrases:
  - "headless presentation"
  - "test windows on screen"
  - "notification panel during tests"
  - "keep test windows off screen"
version: 1.0.0.0
---

# Headless Presentation Test Support

---

## 1. OVERVIEW

`headless-presentation-test-support/` holds the Objective-C sources of the `HeadlessPresentationTestSupport` target. Tests build real controllers, and those controllers order real panels and windows in: the meeting notification, the floating and notch indicators, permission guides, the dictionary suggestion prompt and the app windows. The test gate runs many times a day on a machine in use, so each of those panels used to appear on the real screen.

The target is linked into the TranscriberTests bundle only. A load-time constructor replaces the ordering methods of `NSWindow` (and of `NSPanel` where it carries its own copy) before any test runs:

- `orderFront:`, `orderFrontRegardless`, `makeKeyAndOrderFront:`, `orderBack:`, `orderWindow:relativeTo:` and `setIsVisible:YES` record the window as visible and send nothing to the WindowServer.
- `orderOut:`, `orderWindow:relativeTo:` with `NSWindowOut`, `setIsVisible:NO` and `close` clear that record. `close` still runs its own work, such as delegate callbacks.
- `isVisible` answers from the record, so controller state and tests that assert on visibility keep working.

No test has to opt in, so a new test cannot forget the guard, and the running app never links this target. `TranscriberHeadlessPresentationIsActive()` reports that the guard is installed and `TranscriberHeadlessPresentationAbsorbedOrderCount()` counts the orders it absorbed. The MeetingNotificationController suite uses both, and asks the WindowServer that no visible window of the test process is on screen after the completion notification shows.

A window that is never ordered in still lays out and renders through `cacheDisplay(in:to:)`, which is what the render tests use. It is never on screen and never the key window, so a test must not depend on either.

A few SwiftUI views only answer synthetic clicks in a window the WindowServer holds. For those, `TranscriberHeadlessPresentationOrderInTransparent(window)` orders the window in for real with an alpha of 0 and pointer events passing through, and records it as visible. It hops to the main thread when called from an async test. The speaker picker click test uses it. The window exists on screen but cannot be seen or clicked, and the proof test counts only windows with an alpha above 0.

---

## 2. DIRECTORY TREE

```text
headless-presentation-test-support/
+-- HeadlessPresentation.m       # Load-time ordering guard
+-- include/
|   `-- HeadlessPresentation.h   # Guard status functions
`-- README.md
```

---

## 3. KEY FILES

| File | Responsibility |
|---|---|
| `HeadlessPresentation.m` | Installs the guard from a constructor when the test bundle loads, records visibility per window, counts the absorbed orders and orders a window in transparently on request. |
| `include/HeadlessPresentation.h` | Declares `TranscriberHeadlessPresentationIsActive()`, `TranscriberHeadlessPresentationAbsorbedOrderCount()` and `TranscriberHeadlessPresentationOrderInTransparent(_:)`. |

---

## 4. VALIDATION

Section 3 of the [maintenance README](../../../maintenance/README.md) holds the test gate command. The proof test is "The completion notification under the headless guard puts no window on the screen" in `tests/transcriber-tests/meeting-notification-controller-tests.swift`.

---

## 5. RELATED

- [README of the folder above](../../README.md)
- [App test suites](../transcriber-tests/README.md)
- [Architecture document](../../../ARCHITECTURE.md)
- [maintenance README](../../../maintenance/README.md)
