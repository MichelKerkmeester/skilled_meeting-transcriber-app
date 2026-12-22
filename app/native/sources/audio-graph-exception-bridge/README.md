---
title: "Audio Graph Exception Bridge: AVAudioEngine Input Wrappers"
description: "Objective-C wrappers that call AVAudioEngine input node APIs and turn raised NSExceptions into NSError values for Swift callers."
trigger_phrases:
  - "audio graph exception bridge"
  - "AVAudioEngine input exceptions"
  - "microphone tap error handling"
version: 1.0.0.0
---

# Audio Graph Exception Bridge: AVAudioEngine Input Wrappers

---

## 1. OVERVIEW

`audio-graph-exception-bridge/` is an Objective-C target that wraps the `AVAudioEngine` input node calls the app needs. Swift cannot catch the `NSException` values that AVFAudio may raise while a hardware route is settling, so the exported functions run their engine work inside `@try` and report failure as an `NSError`.

The package manifest defines the `AudioGraphExceptionBridge` target at path `sources/audio-graph-exception-bridge`, with `include` as the public headers path. The manifest adds linker settings for AudioToolbox and AVFAudio. It also lists this target as a dependency of the native app target.

---

## 2. DIRECTORY TREE

```text
audio-graph-exception-bridge/
+-- AudioGraphExceptionBridge.m      # Function bodies and exception guards
+-- include/
|   `-- AudioGraphExceptionBridge.h  # Public declarations
`-- README.md
```

---

## 3. KEY FILES

| File | Responsibility |
|---|---|
| `AudioGraphExceptionBridge.m` | Implements the exported functions and builds `NSError` values from caught exceptions with `TranscriberAudioGraphExceptionError`. |
| `include/AudioGraphExceptionBridge.h` | Declares `TranscriberAudioInputState` and the exported functions that Swift callers import. |

---

## 4. BOUNDARIES AND FLOW

| Boundary | Rule |
|---|---|
| Imports | `AudioGraphExceptionBridge.m` imports `include/AudioGraphExceptionBridge.h`. The header imports `Foundation`, `AVFAudio` and `CoreAudio`. |
| Exports | `include` is the public headers path. The declarations in `include/AudioGraphExceptionBridge.h` form the module interface. |
| Errors | A caught `NSException` becomes an `NSError` in the `TranscriberAudioGraphErrorDomain` error domain. A failed `AudioUnitSetProperty` returns an `NSError` in `NSOSStatusErrorDomain`. |
| State object | `TranscriberAudioInputState` exposes readonly `outputFormat` and `error` properties in the header. The implementation redeclares them readwrite in a class extension. |

Every function takes an `AVAudioEngine` and runs the engine call inside `@try`. Every function except `TranscriberAudioGraphReadInputState` returns nil on success. When an `NSException` is caught, `TranscriberAudioGraphExceptionError` builds an `NSError` with the operation name and the exception reason or name. `TranscriberAudioGraphReadInputState` returns a `TranscriberAudioInputState` instead, with either `outputFormat` or `error` set. `TranscriberAudioGraphSetInputDevice` returns an `NSError` when the input node has no audio unit or when the property call fails.

---

## 5. ENTRYPOINTS

| Entrypoint | Type | Purpose |
|---|---|---|
| `TranscriberAudioGraphReadInputState` | Function | Reads `outputFormatForBus:0` from the input node and returns a `TranscriberAudioInputState`. |
| `TranscriberAudioGraphSetInputDevice` | Function | Sets `kAudioOutputUnitProperty_CurrentDevice` on the input node audio unit. |
| `TranscriberAudioGraphInstallInputTap` | Function | Calls `installTapOnBus:bufferSize:format:block:` on the input node. |
| `TranscriberAudioGraphPrepareEngine` | Function | Calls `prepare` on the engine. |
| `TranscriberAudioGraphStartEngine` | Function | Calls `startAndReturnError:` and returns the engine error when start fails. |
| `TranscriberAudioGraphRemoveInputTap` | Function | Calls `removeTapOnBus:` on the input node. |
| `TranscriberAudioGraphStopEngine` | Function | Calls `stop` on the engine. |

---

## 6. VALIDATION

```bash
bash scripts/app.sh build
```

Run from the root of the repository. The last output line starts with `ok`. Section 3 of the [maintenance README](../../../maintenance/README.md) holds the test gate command.

---

## 7. RELATED

- [native README](../../README.md)
- [`ARCHITECTURE.md`](../../../ARCHITECTURE.md)
- [maintenance README](../../../maintenance/README.md)
