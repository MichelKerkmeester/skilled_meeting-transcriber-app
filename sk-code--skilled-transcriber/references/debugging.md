---
title: "Skilled Transcriber Debugging"
description: "Reading gate logs, flake reruns, build cache traps, Xcode build failures and the TRANSCRIBER-CLI UI INSPECTION path for diagnosing the app."
trigger_phrases:
  - "skilled transcriber debugging"
  - "gate log and flake rerun"
  - "build cache and LocalVQE traps"
  - "TRANSCRIBER-CLI UI INSPECTION"
importance_tier: normal
contextType: implementation
version: 1.0.0.0
---

# Skilled Transcriber Debugging

Open this when a gate, build or app check fails and the symptom needs a cause before a fix. The shared debug doctrine is `references/workflow-debug.md`, and the app checklist is `assets/checklists/skilled-transcriber-debugging-checklist.md`.

---

## 1. OVERVIEW

### Purpose

Collect the app-specific debugging facts: how to read a gate log and flake rerun, which build cache trap applies, and how to inspect the running app through `transcriber-cli ui`.

### When to Use

- A gate fails, flakes or reports unequal counts between two runs.
- A build fails before compiling, or the staged app misses a feature or metadata file.
- A layout, focus or accessibility check needs the running app's windows and tree.

### Source

- `app/maintenance/README.md` section 3 (the by-hand gate) and the packet `done-check.sh` scripts that read the gate log.
- `scripts/app.sh` (usage, config, `cmd_build`, `cmd_install`).
- `app/AGENTS.md` before the app contract became a pointer.
- `sk-cli--skilled-transcriber/references/cli-capabilities.md` (the ui command table and the UI inspection paragraph).
- `specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scripts/`, the records of the superseded 059 loop.

---

## 2. GATE LOGS AND RERUNS

- Read the top and bottom of a gate log first. A `head=<full 40-hex sha>` line binds the log to the commit. The last line holds `gate exit=<n> seconds=<n>`.
- A passing log ends `gate exit=0 seconds=<n>`. A failing log names each failed suite as `Suite "<display name>" failed`.
- Run the gate with the by-hand sequence in `app/maintenance/README.md` section 3 (also in `references/testing/gate.md` section 5). Rerun one failed suite with the same command and a filter of that suite's type name.
- The 059 `gate.sh --rerun` cannot run against the current tree: it reads its filter from `scripts/fork.sh`, which no longer exists, and the 059 packet closed as superseded on 2026-12-18. `node-check.sh` carries a RETIRED header, and the packet `done-check.sh` scripts hold the current land checks.
- A gate run without the filter fails on an MLX error that is no regression. Always pass the filter.
- Run gates one at a time. Timing suites fail when two runs share the cores. Never run a gate beside a render.
- Counts must match between gate 1 and gate 2 and never fall below the recorded baseline. A count that moves without a code change is a lead to trace.

---

## 3. BUILD CACHE TRAPS

- `app.sh build` runs from `$TRANSCRIBER_CACHE/src`, not from the working tree. A stale or wrong cache path builds the wrong copy.
- SwiftPM scratch paths are shared per channel. Two concurrent builds into one scratch path corrupt each other. Check `TRANSCRIBER_SWIFTPM_SCRATCH_PATH`, `TRANSCRIBER_SWIFTPM_SCRATCH_CHANNEL`, `TRANSCRIBER_EXTERNAL_SPM_CACHE_ROOT` and `TRANSCRIBER_DISABLE_SWIFTPM_SCRATCH_PATH`.
- A warm cache can still lack the gitignored LocalVQE runtime under `native/local-vqe/lib/`. Check `transcriber_localvqe_runtime_is_complete` before a signed build. Never copy a partial dylib set between worktrees.
- `sync_build_src` protects `native/local-vqe/lib/` and excludes `maintenance/`. A build failure naming LocalVQE usually means the staged app or cache lacks a complete runtime.
- The xcodebuild path needs `xcodegen` and full Xcode. `XCODE_XCCONFIG_FILE` leaves out the two READMEs and `.metal` shaders. An incremental build registering nothing in Launch Services is not an error.
- A build failure naming `Metadata.appintents` or a missing Shortcuts action means the build did not use the Xcode path or a new intent is missing from `SHORTCUT_ACTIONS`.
- Check the staged app checks in `references/build-and-land.md` before blaming app code. The `ok` line ends with `maintenance settings, maintenance markers, Shortcuts metadata`.
- A saved build log should start with a `head=<sha>` line naming the commit that was built.

---

## 4. TRANSCRIBER-CLI UI INSPECTION

`transcriber-cli` is `/Applications/Skilled Transcriber.app/Contents/MacOS/transcriber-cli` and is not on `PATH`.

- Run `transcriber-cli ui --help` first. Every build of this tree carries the `ui` command. The CLI target compiles all of `sources/transcriber-cli` and `cli.swift` registers `UICommand` unconditionally. The staged-app check in `scripts/app.sh` fails when the `cli-ui-inspection` marker of `app/maintenance/markers.json` is in no file of `Contents/MacOS/`.
- The app answers only when launched with `TRANSCRIBER_UI_INSPECTION=1` or after `defaults write com.skilled.transcriber TranscriberUIInspection -bool true` and a relaunch. Switching it on or off is a settings change and waits for the operator's yes. `defaults delete com.skilled.transcriber TranscriberUIInspection` with a relaunch switches it off.
- With it off every `ui` command exits 10 `ui_inspection_disabled` (`UIInspectionReply.disabledCode`, mapped in `UICLIFailure.exitCode`). With the app closed or slow it exits 9 `app_unavailable` after `--timeout` seconds, 5 by default. A window that refuses key exit 11 `ui_failed`.
- `ui windows`, `ui tree [--window W]` and `ui focus [--window W]` read the windows, one window's accessibility tree and the keyboard focus. `--window` takes `main`, `search`, `sheet`, `settings`, `key`, `front` or `#<number>`, the order of `UIWindowSelector.names` in `app/native/sources/transcriber-core/ui-inspection.swift`. `sheet` is an alias that selects the search window. `--app BUNDLE-ID` picks a dev lane. `--json` prints the envelope.
- `ui snapshot --out FILE.png` makes the running app draw its own window into a PNG. It is not a screen capture. Write only to a new file under `$TMPDIR`. The picture can show meetings and never goes into this repository.
- `ui key` and `ui click` act on the real app and bring it to the front. `ui navigate` opens a destination through the sidebar route. The main-window sidebar and Settings destinations bring the app forward. `chat` opens the separate Chat window, which orders front without activating an inactive app, and then also presents the main window, which activates the app. `ui navigate` takes `dictations`, `insights`, `meetings`, `templates`, `widgets`, `chat`, `people`, `dictionary`, `models`, `shortcuts`, `settings` or `about`, the order of `UIInspectionScreen.allCases` in `app/native/sources/transcriber-core/ui-inspection.swift`. The aliases `timeline` (opens meetings) and `meeting-chat` (opens chat) also parse. Ask first. Never press a delete, send, record or setting control.
- Examples: `transcriber-cli ui navigate chat`, then `transcriber-cli ui tree --json` to read a row frame. `transcriber-cli ui key cmd+k`, then `transcriber-cli ui focus`.

---

## 5. ESCALATION

- Stop after three failed fixes for the same symptom and report what was tried with the evidence.
- Never repair user data through ad hoc SQL. Use the store APIs after a backup.
- Escalate when a database check fails, recordings are missing or a rule requires a machine-global write.
