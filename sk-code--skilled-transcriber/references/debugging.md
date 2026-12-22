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

- `specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scripts/gate.sh` lines 40-48, 109-136.
- `specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scripts/node-check.sh` lines 105-145.
- `scripts/app.sh` lines 10-58, 210-254, 269-309.
- `app/AGENTS.md` lines 3-90 before the app contract became a pointer.
- `references/cli-capabilities.md` lines 92-100.

---

## 2. GATE LOGS AND FLAKE RERUNS

- Read the top and bottom of a gate log first. The top holds `root:` and `head:`. The last line holds `gate exit=<n> seconds=<n>`.
- A passing log ends `gate exit=0 seconds=<n>`. A failing log names each failed suite as `Suite "<display name>" failed`.
- Rerun only the failed suites with `gate.sh --rerun <root> <failed log> <rerun log> [<cache>]`. The rerun maps display names back to suite types and runs each suite alone and serially.
- `node-check.sh` accepts a failed log when every failed suite passed in the matching `-flakes.log` and that rerun ends `gate exit=0`.
- A gate run without the filter fails on an MLX error that is no regression. Always pass the filter or run `gate.sh`.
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

- Run `transcriber-cli ui --help` first. A build without the `cli-ui-inspection` feature has no `ui` command.
- The app answers only when launched with `TRANSCRIBER_UI_INSPECTION=1` or after `defaults write com.skilled.transcriber TranscriberUIInspection -bool true` and a relaunch. Switching it on or off is a settings change and waits for the operator's yes. `defaults delete com.skilled.transcriber TranscriberUIInspection` with a relaunch switches it off.
- With it off every `ui` command exits 10 `ui_inspection_disabled`. With the app closed or slow it exits 9 `app_unavailable` after `--timeout` seconds, 5 by default. A window that refuses key exit 11 `ui_failed`.
- `ui windows`, `ui tree [--window W]` and `ui focus [--window W]` read the windows, one window's accessibility tree and the keyboard focus. `--window` takes `main`, `search`, `key`, `front` or `#NUMBER`. `--app BUNDLE-ID` picks a dev lane. `--json` prints the envelope.
- `ui snapshot --out FILE.png` makes the running app draw its own window into a PNG. It is not a screen capture. Write only to a new file under `$TMPDIR`. The picture can show meetings and never goes into this repository.
- `ui key`, `ui click` and `ui navigate` act on the real app and bring it to the front. Ask first. Never press a delete, send, record or setting control.
- Examples: `transcriber-cli ui navigate chat`, then `transcriber-cli ui tree --json` to read a row frame. `transcriber-cli ui key cmd+k`, then `transcriber-cli ui focus`.

---

## 5. ESCALATION

- Stop after three failed fixes for the same symptom and report what was tried with the evidence.
- Never repair user data through ad hoc SQL. Use the store APIs after a backup.
- Escalate when a database check fails, recordings are missing or a rule requires a machine-global write.
