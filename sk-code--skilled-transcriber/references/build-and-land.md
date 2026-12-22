---
title: "Skilled Transcriber Build, Install and Land"
description: "The app.sh status, build and install commands, build cache and LocalVQE, App Intents build path, staged app checks, status.sh and the land sequence."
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

Hold the post-076 build and land rules: `app.sh` reduced to `status`, `build` and `install`, the build copy cache, LocalVQE completeness, the xcodebuild App Intents path, the staged app checks, the install refusals and backups, and the land sequence.

### When to Use

- Building or verifying the app.
- Installing the staged build on the operator's yes.
- Running the land checks for a change under `app/`.

### Source

- `scripts/app.sh` lines 10-16 (usage), 29-58 (config), 167-190 (`verify_app`), 210-254 (`cmd_build`), 269-309 (`cmd_install`), 311-323 (dispatch).
- `app/maintenance/README.md` section 3.
- `app/AGENTS.md` lines 3-90 before the app contract became a pointer.
- `specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scripts/node-check.sh` lines 122-145 and 291-317.
- `references/history-and-open-items.md` install and build notes of 2026-12-04 to 2026-12-11.

---

## 2. FORK.SH COMMANDS

- `bash scripts/app.sh status` reports the maintenance marker count and the installed app, plus any staged build. It writes nothing and exits 0, or 1 when `markers.json` cannot be read.
- `bash scripts/app.sh build` builds and signs to the cache staging folder, then verifies the staged app. It exits 1 on a failed check, test or build.
- `bash scripts/app.sh install` replaces `/Applications/Skilled Transcriber.app` with the staged build after dated backups. It exits 2 when refused before any change, including while Skilled Transcriber runs.
- The upstream project is an ideas reference only. No command fetches or applies upstream code and no repin flow exists after `076-retire-upstream-repin`.

---

## 3. BUILD CACHE AND SWIFT PACKAGE CACHE

- `app.sh build` runs from a copy under `${TRANSCRIBER_CACHE:-$HOME/Library/Caches/transcriber/<tree>}/src`. `<tree>` is the tree folder name with other characters collapsed to `-` plus the first 12 hex characters of the SHA-256 of the tree's absolute path.
- `TRANSCRIBER_CACHE` replaces the whole cache path. `TRANSCRIBER_BACKUP_DIR` moves app backups. `TRANSCRIBER_SIGN_IDENTITY` picks the signing identity. The default identity is the first `Apple Development` identity.
- The copy excludes `maintenance/` and protects `native/local-vqe/lib/`. `app/` sits in a synced folder, so building from the copy keeps the repo clean.
- Local build scripts resolve a shared SwiftPM scratch path through `scripts/spm_cache.sh`:
  - `TRANSCRIBER_SWIFTPM_SCRATCH_PATH` wins.
  - `TRANSCRIBER_SWIFTPM_SCRATCH_CHANNEL` picks a channel under the cache root.
  - `TRANSCRIBER_EXTERNAL_SPM_CACHE_ROOT` opts into an explicitly provided root when it exists.
  - Otherwise use `$HOME/Library/Caches/transcriber-spm`. Do not create or attach the retired external cache.
  - `TRANSCRIBER_DISABLE_SWIFTPM_SCRATCH_PATH=1` intentionally uses package-local `.build` and wins over all other path settings.
- Never run concurrent builds from different worktrees into the same scratch path. Use a path per channel, agent or build.

---

## 4. LOCALVQE RUNTIME

- Every signed package, including dev lanes, preproduction and stable builds, needs a complete LocalVQE runtime: `liblocalvqe`, `libggml`, `libggml-base` and every referenced ggml backend library. The committed `.gguf` model is not enough.
- The generated runtime under `native/local-vqe/lib/` is gitignored and not in the SwiftPM or Xcode cache. A fresh worktree can have a warm cache and still lack LocalVQE.
- Before a signed build, source `scripts/localvqe_runtime.sh` and check `transcriber_localvqe_runtime_is_complete native/local-vqe/lib`. If incomplete, run `./scripts/build_localvqe.sh`.
- `scripts/build_native_app.sh` fails closed when a signed package lacks the complete runtime. Do not use `TRANSCRIBER_ALLOW_MISSING_LOCALVQE=1` for normal dev, preproduction or release builds. That override is only for explicitly requested unsigned diagnostic packaging.
- After packaging, verify the installed bundle with `transcriber_localvqe_runtime_is_complete` rather than assuming the source folder was copied. For cross-worktree reuse, prefer a pinned-ref and architecture-specific runtime under `$HOME/Library/Caches/transcriber-localvqe/` passed through `TRANSCRIBER_LOCALVQE_LIB_DIR`. Never copy a partial dylib set between worktrees.

---

## 5. XCODEBUILD AND APP INTENTS

- Shipped builds compile through `xcodebuild` against `app/xcode/project.yml`, generated by `xcodegen`, because App Intents metadata extraction to `Contents/Resources/Metadata.appintents` only runs for genuine Xcode Application targets.
- Requirements: `brew install xcodegen` and full Xcode. `TRANSCRIBER_USE_XCODE_BUILD=1` enables the path. `TRANSCRIBER_USE_XCODE_BUILD=0` is the emergency SwiftPM-only escape hatch and ships without Shortcuts metadata.
- `app.sh build` writes an xcconfig that leaves out the app shell READMEs and `.metal` shaders. It builds with `TRANSCRIBER_USE_XCODE_BUILD=1`, local-only entitlements, `TRANSCRIBER_REQUIRE_LOCALVQE=1`, an empty Sparkle feed and the cache scratch path.
- After the build it unregisters Xcode's throwaway app from Launch Services.
- A change that adds an App Intent adds its type name to `SHORTCUT_ACTIONS` in `scripts/app.sh` at lines 138-145.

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

- `install` refuses while Skilled Transcriber runs, at `scripts/app.sh:287`. When to quit is the operator's call.
- It verifies the staged app, then writes dated backups to `~/Library/Application Support/Skilled Transcriber Backups/Skilled Transcriber-<stamp>.app` and `~/Library/Application Support/Skilled Transcriber/config-backup-<stamp>.json`. The stamp is to the minute. It refuses if a backup for that stamp exists.
- It replaces the installed app, verifies the signature again, adds only maintenance settings the config does not set yet, launches the app and prints a one-line undo.
- Install only on the operator's yes and after a check through `transcriber-cli` that nothing is recording. Record `INSTALL installed` or `INSTALL deferred <reason>` in the land note.
- The installed binary must equal the staged build. `node-check.sh` checks that with `cmp -s` and checks no Swift file is newer than the staged binary.

---

## 8. LAND SEQUENCE AND STATUS

1. Build with `bash scripts/app.sh build` and record the log with a `head=<sha>` line at the top.
2. Run the filtered gate twice with `gate.sh`, both passing with zero failures and equal counts.
3. Run the four checkers under `scripts/checks/` and keep the baselines.
4. Update docs, catalog, playbook and changelog for the change.
5. Commit with a scoped subject, a body and the `Spec:` trailer.
6. Record `INSTALL installed` or `INSTALL deferred <reason>` in the land note.
7. Run `bash sk-cli--skilled-transcriber/scripts/status.sh` for the live library and record the result where the change touches it.

`sk-cli--skilled-transcriber/scripts/status.sh` and the 059 `node-check.sh` remain the runnable implementations. The loop-specific code stays in the 059 packet.
