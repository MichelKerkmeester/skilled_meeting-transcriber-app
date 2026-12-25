---
title: "Skilled Transcriber Build, Install and Land"
description: "The app.sh status, build, previews and install commands, build cache and LocalVQE, App Intents build path, staged app checks, status.sh and the land sequence."
trigger_phrases:
  - "skilled transcriber build and land"
  - "app.sh build status install"
  - "LocalVQE runtime and App Intents build"
  - "install backups and land sequence"
importance_tier: important
contextType: implementation
version: 1.0.0.0
---

# Skilled Transcriber Build, Install and Land

Open this before building, staging, installing or landing a change to the Skilled Transcriber app.

---

## 1. OVERVIEW

### Purpose

Hold the post-076 build and land rules: the `app.sh` commands `status`, `build`, `previews` and `install [--dry-run]`, the build copy cache, LocalVQE completeness, the xcodebuild App Intents path, the staged app checks, the install refusals and backups, and the land sequence.

### When to Use

- Building or verifying the app.
- Installing the staged build on the operator's yes.
- Running the land checks for a change under `app/`.

### Source

- `scripts/app.sh` (usage, config, `verify_app`, `cmd_build`, `cmd_previews`, `cmd_install`, dispatch).
- `app/maintenance/README.md` section 3.
- `app/AGENTS.md` before the app contract became a pointer.
- `specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scripts/node-check.sh`, a retired record with a RETIRED header dated 2026-12-18.
- `sk-cli--skilled-transcriber/references/history-and-open-items.md` install and build notes of 2026-12-04 to 2026-12-11.

---

## 2. APP.SH COMMANDS

- `bash scripts/app.sh status` reports the maintenance marker count, the shared filter suite count and package path, the installed app and any staged build. It writes no files and returns 0 after the required inspections. Marker-map, gate-config, installed-version PlistBuddy or codesign failures can terminate it nonzero, potentially after earlier status lines were printed.
- `bash scripts/app.sh build` runs the README image check, syncs the build copy, builds and signs to the cache staging folder, then verifies the staged app. It runs no tests.
- `bash scripts/app.sh previews` builds the Debug SwiftUI previews with xcodebuild.
- `bash scripts/app.sh install` replaces the app in `TRANSCRIBER_APPLICATIONS_DIR` (default `/Applications`) with the staged build after dated backups and launches it unless `TRANSCRIBER_NO_OPEN=1`. Initial refusals happen before changes. A second running-app check after the install record and backups can also exit 2. In that case the app is not replaced and the record and backups already written remain. `--dry-run` checks and changes nothing.
- The upstream project is an ideas reference only. No command fetches or applies upstream code and no repin flow exists after `076-retire-upstream-repin`.

---

## 3. BUILD CACHE AND SWIFT PACKAGE CACHE

- `app.sh build` runs from a copy under `${TRANSCRIBER_CACHE:-$HOME/Library/Caches/transcriber/<tree>}/src`. `<tree>` is the tree folder name with other characters collapsed to `-` plus the first 12 hex characters of the SHA-256 of the tree's absolute path.
- `TRANSCRIBER_CACHE` replaces the whole cache path. `TRANSCRIBER_BACKUP_DIR` moves app backups. `TRANSCRIBER_SIGN_IDENTITY` picks the signing identity. The default identity is the first `Apple Development` identity.
- The copy excludes `maintenance/` and protects `native/local-vqe/lib/`. `app/` sits in a synced folder, so building from the copy keeps the repo clean.
- Local build scripts resolve a shared SwiftPM scratch path through `app/scripts/spm_cache.sh` (inside the build copy under the cache it sits at `scripts/spm_cache.sh`):
  - `TRANSCRIBER_SWIFTPM_SCRATCH_PATH` wins.
  - `TRANSCRIBER_SWIFTPM_SCRATCH_CHANNEL` picks a channel under the cache root.
  - `TRANSCRIBER_EXTERNAL_SPM_CACHE_ROOT` opts into an explicitly provided root when it exists.
  - Otherwise use `$HOME/Library/Caches/transcriber-spm`. Do not create or attach the retired external cache.
  - `TRANSCRIBER_DISABLE_SWIFTPM_SCRATCH_PATH=1` intentionally uses package-local `.build` and wins over all other path settings.
- Never run concurrent builds from different worktrees into the same scratch path. Use a path per channel, agent or build.

---

## 4. LOCALVQE RUNTIME

- Every signed package, including dev lanes, preproduction and stable builds, needs a complete LocalVQE runtime: `liblocalvqe`, `libggml`, `libggml-base` and every referenced ggml backend library. The committed `.gguf` model is not enough.
- The generated runtime under `app/native/local-vqe/lib/` is gitignored and not in the SwiftPM or Xcode cache. A fresh worktree can have a warm cache and still lack LocalVQE.
- Before a signed build, source `app/scripts/localvqe_runtime.sh` and check `transcriber_localvqe_runtime_is_complete app/native/local-vqe/lib`. If incomplete, run `./app/scripts/build_localvqe.sh`. Inside the build copy under the cache these paths sit at `scripts/localvqe_runtime.sh`, `native/local-vqe/lib` and `scripts/build_localvqe.sh`.
- `scripts/build_native_app.sh` fails closed when a signed package lacks the complete runtime. Do not use `TRANSCRIBER_ALLOW_MISSING_LOCALVQE=1` for normal dev, preproduction or release builds. That override is only for explicitly requested unsigned diagnostic packaging.
- After packaging, verify the installed bundle with `transcriber_localvqe_runtime_is_complete` rather than assuming the source folder was copied. For cross-worktree reuse, prefer a pinned-ref and architecture-specific runtime passed through `TRANSCRIBER_LOCALVQE_LIB_DIR`. The folder is a free choice. `build_localvqe.sh` defaults `OUT_DIR` to `native/local-vqe/lib` and pins `LOCALVQE_REF`. Never copy a partial dylib set between worktrees.

---

## 5. XCODEBUILD AND APP INTENTS

- Shipped builds compile through `xcodebuild` against `app/xcode/project.yml`, generated by `xcodegen`, because App Intents metadata extraction to `Contents/Resources/Metadata.appintents` only runs for genuine Xcode Application targets.
- Requirements: `brew install xcodegen` and full Xcode. `TRANSCRIBER_USE_XCODE_BUILD=1` enables the xcodebuild path. `=0` is the script-level default for a bare `build_native_app.sh` run (SwiftPM only, ships without Shortcuts metadata), while `app.sh build` and the release scripts pin 1.
- `app.sh build` writes an xcconfig that leaves out the app shell READMEs and `.metal` shaders. It builds with `TRANSCRIBER_USE_XCODE_BUILD=1`, local-only entitlements, `TRANSCRIBER_REQUIRE_LOCALVQE=1`, an empty Sparkle feed and the cache scratch path.
- After the build it unregisters Xcode's throwaway app from Launch Services.
- A change that adds an App Intent adds its type name to `SHORTCUT_ACTIONS` in `scripts/app.sh`.

---

## 6. STAGED APP VERIFICATION

`verify_app` checks seven things and prints its `ok` line ending in `maintenance settings, maintenance markers, Shortcuts metadata`:

1. Deep signature with `codesign --verify --deep --strict`.
2. Bundle ID `com.skilled.transcriber`.
3. Empty `SUFeedURL`, so Sparkle cannot start and replace the fork.
4. Complete LocalVQE runtime in the app.
5. Every maintenance setting in `app/maintenance/settings.json` known to the binary.
6. Every maintenance marker in `app/maintenance/markers.json` present in a binary under `Contents/MacOS/`.
7. Shortcuts metadata with the six actions of `SHORTCUT_ACTIONS` in `Contents/Resources/Metadata.appintents/extract.actionsdata`.

No identity is hardcoded because the repository is public.

---

## 7. INSTALL RULES

- `install` refuses while Skilled Transcriber runs. When to quit is the operator's call. Initial refusals happen before changes.
- After the pre-install checks pass, a non-dry-run install writes `install-<stamp>.txt` under `~/Library/Application Support/Skilled Transcriber Backups`. It writes `Skilled Transcriber-<stamp>.app` only when an installed app exists, `config-<stamp>.json` only when the current config exists and `earlier-config-<stamp>.json` only when the earlier library config exists. The stamp is to the minute. It refuses if a backup for that stamp exists.
- A second running-app check after the install record and backups can also exit 2. In that case the app is not replaced and the record and backups already written remain.
- It replaces the installed app in `TRANSCRIBER_APPLICATIONS_DIR` (default `/Applications`) and verifies the signature again. It adds only maintenance settings missing from `config.json` when that file exists. Otherwise it adds no settings and tells the reader that the app creates the config at first launch. It launches the app unless `TRANSCRIBER_NO_OPEN=1`.
- It prints rollback instructions, which can span several lines and include config restoration and earlier-app guidance when applicable. It can print no undo command when there is no app or earlier app to restore.
- Install only on the operator's yes and after a check through `transcriber-cli` that nothing is recording. Record `INSTALL installed` or `INSTALL deferred <reason>` in the land note.
- The installed binary must equal the staged build. The retired `node-check.sh` checked that with `cmp -s` and that no Swift file is newer than the staged binary. Treat it as a record, not a runnable check.

---

## 8. LAND SEQUENCE AND STATUS

1. Build with `bash scripts/app.sh build` and record the log with a `head=<sha>` line at the top.
2. Run the filtered gate twice with the by-hand sequence in `app/maintenance/README.md` section 3, both passing with zero failures and equal counts. Save each log with a `head=<full sha>` line and a last line `gate exit=0 seconds=<n>`.
3. Run the four checkers under `scripts/checks/` and keep the baselines.
4. Update docs, catalog, playbook and changelog for the change.
5. Commit with a scoped subject, a body and the `Spec:` trailer.
6. Record `INSTALL installed` or `INSTALL deferred <reason>` in the land note.
7. Run `bash sk-cli--skilled-transcriber/scripts/status.sh` for the live library and record the result where the change touches it.

`sk-cli--skilled-transcriber/scripts/status.sh` remains a runnable implementation for the live library. The 059 `gate.sh` cannot run against the current tree and `node-check.sh` carries a RETIRED header. The runnable land checks are the packet `done-check.sh` scripts (115-design-review-wave, 116-identity-cleanup) plus `scripts/app.sh` and `scripts/gate-config.sh`.
