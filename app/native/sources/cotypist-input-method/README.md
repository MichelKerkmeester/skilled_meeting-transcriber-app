---
title: "Cotypist Input Method: Inline Suggestions Over a Unix Socket"
description: "Holds the sources of the Cotypist input method helper that shows Skilled Transcriber suggestions as marked text and reports outcomes over a Unix socket."
trigger_phrases:
  - "cotypist input method"
  - "input method kit controller"
  - "Skilled Transcriber cotypist socket"
version: 1.0.0.0
---

# Cotypist Input Method: Inline Suggestions Over a Unix Socket

---

## 1. OVERVIEW

`native/sources/cotypist-input-method/` holds the source of the Cotypist input method helper. `main.m` opens an `IMKServer` with the `InputMethodConnectionName` read from the bundle Info.plist and runs `NSApplication`. `CotypistController.m` defines the `IMKInputController` subclass that receives key events and draws a suggestion as marked text after the caret.

Keys pass through unless a suggestion is on screen. After a word boundary or a pause inside a word, the controller sends a `suggest` request to Skilled Transcriber over a Unix socket and shows the reply as a grey ghost. Tab accepts the whole suggestion and Option-Right accepts its next word. Any other typed key clears the ghost. `finishShown:` sends an `outcome` record for each suggestion that Skilled Transcriber showed.

---

## 2. KEY FILES

The sources import only system headers. No app module is imported here, so the helper reaches Skilled Transcriber through the socket alone.

| File | Responsibility |
|---|---|
| `CotypistController.m` | Defines `CotypistController` and the socket helpers `SocketPath`, `TranscriberRequirement`, `IsTranscriber`, `SendToTranscriber`, `AskTranscriber` and `TellTranscriber`. Handles key events, shows or clears the ghost and keeps the keystroke record in `_typed` through `trackKey:` and `KeepContextTail`. |
| `main.m` | Defines `main`. Opens the `IMKServer` for the bundle connection name and bundle identifier, then enters the `NSApplication` run loop. |

`SocketPath` builds the socket path inside the support directory named by `TranscriberSupportDirectoryName`, which falls back to `Skilled Transcriber`. `SendToTranscriber` writes one JSON line and reads one JSON line back. `IsTranscriber` checks the peer against `TranscriberRequirement` before the first byte is written, and a helper without a team identifier sends nothing. `AskTranscriber` runs the call on a global queue and returns the reply on the main queue. `TellTranscriber` sends on a utility queue and drops the reply.

`requestSuggestion` sends one request with `firstWordOnly` set, then a second for the full text. The second request is skipped when the first reply reports `complete` or when the first text is empty and the reply does not set `retryFull`. Each request carries `app`, `field`, `typed`, `midWord`, `afterSpace`, `client`, `generation` and `caretAtStart`. A reply can set `midWordDelay`, which `applySettings:` stores for the next pause. A value of `0` turns the mid word request off.

---

## 3. RELATED

The test gate command is in section 3 of the [maintenance README](../../../maintenance/README.md).

- [app README](../../../README.md): the README of the app.
- [ARCHITECTURE.md](../../../ARCHITECTURE.md): the architecture document of the app.
- [maintenance README](../../../maintenance/README.md): the build command and the test gate command.
