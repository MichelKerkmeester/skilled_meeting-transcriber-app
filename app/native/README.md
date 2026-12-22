---
title: "native: Swift Package for the App and the CLI"
description: "Swift package root that declares the native macOS app, the command line tool, the C bridges and the test targets."
trigger_phrases:
  - "transcriber-native package layout"
  - "swift package targets"
  - "native app and cli build"
  - "package manifest targets"
version: 1.0.0.0
---

# native: Swift Package for the App and the CLI

---

## 1. OVERVIEW

`native/` is the Swift package named `TranscriberNative`. `Package.swift` sets `.macOS("14.2")` and `cxxLanguageStandard: .cxx17`. It declares the library products `TranscriberCore` and `TranscriberAppCore` and the executable products `TranscriberApp` and `transcriber-cli`.

`sources/` holds the target sources. `tests/` holds the test targets. `local-vqe/` holds the LocalVQE model folder. Each Swift target names its source folder with `path:`, so a file outside a target folder is not compiled by that target.

---

## 2. PACKAGE TOPOLOGY

| Target | Folder | Role |
|---|---|---|
| `TranscriberCore` | `sources/transcriber-core` | Library target with the stores, the paths and the model manifests. |
| `TranscriberApp` | `sources/native-app` | Library target with the app views, controllers and engines. |
| `TranscriberAppShell` | `sources/native-app-shell` | Executable target with the `@main` entry. |
| `TranscriberCLI` | `sources/transcriber-cli` | Executable target for `transcriber-cli`. |
| `TranscriberLLM` | `sources/transcriber-llm` | Target over the `LLM` product of a pinned package. |
| `GemmaAudioEvaluation` | `sources/gemma-audio-evaluation` | Audio encoder target that depends on `MLX`. |
| `AudioGraphExceptionBridge` | `sources/audio-graph-exception-bridge` | Objective-C target that links `AudioToolbox` and `AVFAudio`. |
| `LocalVQEBridge` | `sources/local-vqe-bridge` | C target with `publicHeadersPath` set to `include`. |
| `AudioGraphTestSupport` | `tests/audio-graph-test-support` | Objective-C support target under `tests/`. |
| `HeadlessPresentationTestSupport` | `tests/headless-presentation-test-support` | Objective-C support target that keeps test windows off the real screen. |
| `GemmaAudioEvaluationTests` | `tests/gemma-audio-evaluation-tests` | Test target for `GemmaAudioEvaluation`. |
| `TranscriberTests` | `tests/transcriber-tests` | Test target that depends on `TranscriberApp`, `TranscriberCore`, `TranscriberCLI`, `TranscriberLLM`, `GemmaAudioEvaluation`, `AudioGraphExceptionBridge`, `AudioGraphTestSupport`, `HeadlessPresentationTestSupport` and `LocalVQEBridge`. |

Arrows below come from the `dependencies:` arrays in `Package.swift`:

```text
TranscriberAppShell ──▶ TranscriberApp
TranscriberApp      ──▶ TranscriberCore
TranscriberApp      ──▶ TranscriberLLM
TranscriberApp      ──▶ GemmaAudioEvaluation
TranscriberApp      ──▶ AudioGraphExceptionBridge
TranscriberApp      ──▶ LocalVQEBridge
TranscriberCLI            ──▶ TranscriberCore
TranscriberCLI            ──▶ TranscriberApp
TranscriberTests          ──▶ TranscriberApp
TranscriberTests          ──▶ TranscriberCore
TranscriberTests          ──▶ TranscriberCLI
TranscriberTests          ──▶ AudioGraphTestSupport
TranscriberTests          ──▶ HeadlessPresentationTestSupport
TranscriberTests          ──▶ TranscriberLLM
TranscriberTests          ──▶ GemmaAudioEvaluation
TranscriberTests          ──▶ AudioGraphExceptionBridge
TranscriberTests          ──▶ LocalVQEBridge
GemmaAudioEvaluationTests ──▶ GemmaAudioEvaluation
```

`TranscriberCore`, `TranscriberApp` and `TranscriberTests` link `sqlite3`. `TranscriberApp` also links `Contacts` and `ContactsUI`.

`Package.swift` reads `TRANSCRIBER_CLEANUP_EVALUATION_ONLY` at load time. When the value is `1`, `TranscriberTests` builds the explicit `sources:` list written in the manifest.

---

## 3. DIRECTORY TREE

```text
native/
+-- Package.swift                  # Products, targets, paths and dependencies
+-- Package.resolved               # Resolved pins for remote packages
+-- local-vqe/                     # LocalVQE model folder
|   `-- models/
+-- sources/
|   +-- audio-graph-exception-bridge/  # Objective-C audio graph bridge
|   +-- gemma-audio-evaluation/        # Gemma audio encoder target
|   +-- local-vqe-bridge/              # C bridge over the LocalVQE library
|   +-- transcriber-cli/                    # TranscriberCLI executable target
|   +-- transcriber-core/                   # TranscriberCore library target
|   |   `-- qwen3-asr/                 # Qwen3 ASR sources inside TranscriberCore
|   +-- transcriber-llm/                    # TranscriberLLM target over the LLM product
|   +-- native-app/             # TranscriberApp library target
|   `-- native-app-shell/       # TranscriberAppShell executable target
|       `-- app-intents/               # App Intents sources
`-- tests/
    +-- audio-graph-test-support/      # AudioGraphTestSupport target
    +-- gemma-audio-evaluation-tests/  # GemmaAudioEvaluationTests target
    +-- headless-presentation-test-support/  # HeadlessPresentationTestSupport target
    `-- transcriber-tests/                  # TranscriberTests target
```

---

## 4. KEY FILES

| File | Responsibility |
|---|---|
| `Package.swift` | Declares the products, targets, folders, dependencies, resources and linker settings. |
| `Package.resolved` | Holds the resolved revision and version of each remote package pin. |
| `sources/native-app-shell/main.swift` | `@main` enum `TranscriberMain` that calls `TranscriberAppEntry.run()`. |
| `sources/native-app/app-entry.swift` | `TranscriberAppEntry` with the `run()` startup call. |
| `sources/transcriber-core/paths.swift` | `TranscriberPaths` support and database URLs, plus the `TranscriberNotifications` change posting. |
| `sources/transcriber-cli/cli.swift` | `@main` `TranscriberCLI` command, its subcommand list and the JSON success and failure envelopes. |
| `sources/gemma-audio-evaluation/gemma-audio-encoder.swift` | `GemmaAudioEncoder` with its `Configuration` validation and weight checks. |
| `sources/audio-graph-exception-bridge/AudioGraphExceptionBridge.m` | Wraps `AVAudioEngine` input taps, prepare, start and stop calls in `@try` blocks and returns `NSError`. |
| `sources/local-vqe-bridge/LocalVQEBridge.c` | Opens the LocalVQE library with `dlopen` and resolves each entry point with `dlsym`. |

---

## 5. BOUNDARIES

| Boundary | Rule |
|---|---|
| Shell imports | `sources/native-app-shell/main.swift` imports `TranscriberApp` only. |
| CLI imports | `sources/transcriber-cli/cli.swift` imports `ArgumentParser`, `Foundation` and `TranscriberCore`. |
| C headers | `AudioGraphExceptionBridge` and `LocalVQEBridge` publish their headers through `include`. |
| Exceptions | `sources/audio-graph-exception-bridge/AudioGraphExceptionBridge.m` catches `NSException` per call and reports an `NSError` in the `TranscriberAudioGraph` domain. |
| Runtime loading | `sources/local-vqe-bridge/LocalVQEBridge.c` resolves the LocalVQE symbols at runtime and stops context creation when a symbol is missing. |
| Executable settings | `TranscriberAppShell` sets `-parse-as-library`. `TranscriberCLI` adds an rpath to `@executable_path/../Frameworks`. |
| Resources | `TranscriberCore` copies `resources/med-asr` and `resources/skills`. `TranscriberApp` copies `resources/fonts` and `resources/licenses`. |

---

## 6. ENTRYPOINTS

```text
╭────────────────────────────────────────╮
│ sources/native-app-shell/       │
│ main.swift                             │
│ TranscriberMain.main()                      │
╰───────────────────┬────────────────────╯
                    ▼
╭────────────────────────────────────────╮
│ sources/native-app/             │
│ app-entry.swift                        │
│ TranscriberAppEntry.run()                   │
╰────────────────────────────────────────╯
```

| Entrypoint | Kind | Where |
|---|---|---|
| `TranscriberMain` | `@main` enum | `sources/native-app-shell/main.swift`, calls `TranscriberAppEntry.run()`. |
| `TranscriberAppEntry` | public enum | `sources/native-app/app-entry.swift`, holds `run()`. |
| `TranscriberCLI` | `AsyncParsableCommand` | `sources/transcriber-cli/cli.swift`, `commandName` is `transcriber-cli`. |
| `SpecCommand`, `InfoCommand`, `ModelTermsCommand`, `TranscribeCommand`, `MeetingsCommand`, `SpeakersCommand`, `DictionaryCommand`, `DictationsCommand`, `HistoryCommand`, `SkillsCommand` and `UICommand` | subcommands | Listed in the `configuration` of `TranscriberCLI`. |
| `GemmaAudioEncoder` | public struct | `sources/gemma-audio-evaluation/gemma-audio-encoder.swift`. |
| `transcriber_localvqe_create` | C function | `sources/local-vqe-bridge/LocalVQEBridge.c`. |

---

## 7. VALIDATION

```bash
bash scripts/app.sh build
```

Run it from the root of the repository that holds the app folder. Its last output line starts with `ok`.

This file states no test command. Section 3 of the [maintenance README](../maintenance/README.md) holds the test gate command.

---

## 8. RELATED

- [App root README](../README.md)
- [Architecture document](../ARCHITECTURE.md)
- [maintenance README](../maintenance/README.md)
- [TranscriberCore sources](sources/transcriber-core/README.md)
- [TranscriberApp sources](sources/native-app/README.md)
- [TranscriberAppShell sources](sources/native-app-shell/README.md)
- [TranscriberCLI sources](sources/transcriber-cli/README.md)
- [Gemma audio evaluation](sources/gemma-audio-evaluation/README.md)
- [TranscriberLLM](sources/transcriber-llm/README.md)
- [TranscriberTests](tests/transcriber-tests/README.md)
