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
- An attached sheet is the exception to that. Ordering it out also reaches AppKit, because AppKit detaches a sheet from its window only then.
- `isVisible` answers from the record, so controller state and tests that assert on visibility keep working.

No test has to opt in, so a new test cannot forget the guard, and the running app never links this target. `TranscriberHeadlessPresentationIsActive()` reports that the guard is installed and `TranscriberHeadlessPresentationAbsorbedOrderCount()` counts the orders it absorbed. The MeetingNotificationController suite uses both, and asks the WindowServer that no visible window of the test process is on screen after the completion notification shows.

A window that is never ordered in still lays out and renders through `cacheDisplay(in:to:)`, which is what the render tests use. It is never on screen and never the key window, so a test must not depend on either.

A few SwiftUI views only answer synthetic clicks in a window the WindowServer holds. For those, `TranscriberHeadlessPresentationOrderInTransparent(window)` orders the window in for real with an alpha of 0 and pointer events passing through, and records it as visible. It hops to the main thread when called from an async test. The speaker picker click test uses it. The window exists on screen but cannot be seen or clicked, and the proof test counts only windows with an alpha above 0.

`TestHostIsolation.m` works the same way for the person's data and speakers:

- `FileManager.default.temporaryDirectory` answers with a folder of this host, `transcriber-test-host-<pid>/Files`. The host removes it with everything else of its own when it ends. A host that crashed leaves its folder, and the next one removes it. A test may therefore leave its files there. `NSTemporaryDirectory()` of Foundation goes around this, so `support-folder-guard-tests.swift` declares a function of that name which answers for every file of the test target, and a guard test keeps the original out of the app sources.
- A file a person looks at after the run, such as the picture of a failed render, goes to `TranscriberTestHostKeptFolder()`. That folder, `transcriber-test-kept`, stays, so its files have fixed names and the next run writes over them.
- The home folder of the host and its children is a temporary one, so every path built from it starts empty, model stores of linked packages included. Only the compiled text recognition models of macOS are kept between runs, in the caches of the test runner, because building them takes minutes.
- The kernel ends any process of the host that still opens a sealed path of the real home: the library, the earlier library, their backups, the model stores, both preference files or the login Keychain. A run that ends with signal 9 names that cause in its first lines. A question whether such a file exists is answered with no.
- A host that cannot be sealed, for example inside another sandbox, stops with a message before its first test.
- Preference domains, the standard one included, live in a temporary folder that goes away with the host, so two hosts that run at once no longer see each other's zoom step.
- `NSPasteboard.general` is a clipboard of this host, for the app code and for the copy and paste of AppKit, so what the person copied stays. It is handed back when the host ends.
- Key and mouse events are not held back. A test that types hands `PasteController.typeText` its own `post`, and one that pastes its own `simulatePasteAction`, because a posted event reaches the app in front.
- No alert beep is heard, also not the one AppKit plays for a key press nobody handles. A sound or player started past `SoundOutput` ends the host with a message.

A hand-run check that needs downloaded models brings its own home. Clone the store it reads, which costs no disk space, name the folder in `CFFIXED_USER_HOME` and remove it afterwards:

```bash
home="$(mktemp -d)" && mkdir -p "$home/.cache/transcriber"
cp -cR ~/.cache/transcriber/models "$home/.cache/transcriber/"
CFFIXED_USER_HOME="$home" swift test --package-path native --filter CleanupMLXEvaluationTests
rm -rf "$home"
```

The Parakeet models lie in `Library/Application Support/FluidAudio` and the Whisper models in `Documents/huggingface`. Clone those to the same place below the new home. Without that variable a check that needs an installed model stops with `TranscriberTestHostModelsHint` and downloads nothing. A new check calls `requireLastingModelHome()` of `support-folder-guard-tests.swift` before it loads or downloads a model. In a home you named, a check that downloads puts the model there, and the others report the missing file.

In the app sources one check, `TranscriberPaths.isPackagedProcess`, decides the support folder, the sounds, the Keychain and the login items. It is true only for an executable inside the packaged app.

---

## 2. DIRECTORY TREE

```text
headless-presentation-test-support/
+-- HeadlessPresentation.m       # Load-time ordering guard
+-- TestHostIsolation.m          # Load-time seal over real folders, settings, clipboard and sound
+-- include/
|   `-- HeadlessPresentation.h   # Status functions of both guards
`-- README.md
```

---

## 3. KEY FILES

| File | Responsibility |
|---|---|
| `HeadlessPresentation.m` | Installs the guard from a constructor when the test bundle loads, records visibility per window, counts the absorbed orders and orders a window in transparently on request. |
| `TestHostIsolation.m` | Gives the test process one temporary folder that goes away with it, gives it and its children a temporary home, seals the person's library folders, model stores, preferences and login Keychain against them, moves preference domains to a temporary folder, gives the process a clipboard of its own, blocks the system sound service and ends the host when a test starts a sound or player past `SoundOutput`. |
| `include/HeadlessPresentation.h` | Declares `TranscriberHeadlessPresentationIsActive()`, `TranscriberHeadlessPresentationAbsorbedOrderCount()`, `TranscriberHeadlessPresentationOrderInTransparent(_:)`, `TranscriberTestHostSealedPaths()`, `TranscriberTestHostDecoyDomain`, `TranscriberTestHostModelsHint`, `TranscriberTestHostRemoveDeadFolders(_:)`, `TranscriberTestHostKeptFolder()` and `TranscriberTestHostSoundsPlayed(_:)`. |

---

## 4. VALIDATION

Section 3 of the [maintenance README](../../../maintenance/README.md) holds the test gate command. The proof test is "The completion notification under the headless guard puts no window on the screen" in `tests/transcriber-tests/meeting-notification-controller-tests.swift`. The isolation is proven by the planted cases in `tests/transcriber-tests/support-folder-guard-tests.swift`.

---

## 5. RELATED

- [Parent package README](../../README.md)
- [App test suites](../transcriber-tests/README.md)
- [Architecture document](../../../ARCHITECTURE.md)
- [maintenance README](../../../maintenance/README.md)
