---
title: "Skilled Transcriber Build, Install and Land"
description: "The fork.sh status, build and install commands, build cache and LocalVQE, App Intents build path, staged app checks, status.sh and the land sequence."
trigger_phrases:
  - "skilled transcriber build and land"
  - "fork.sh build status install"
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

Hold the post-076 build and land rules: `fork.sh` reduced to `status`, `build` and `install`, the build copy cache, LocalVQE completeness, the xcodebuild App Intents path, the staged app checks, the install refusals and backups, and the land sequence.

### When to Use

- Building or verifying the app.
- Installing the staged build on the operator's yes.
- Running the land checks for a change under `app/`.

### Source

- `scripts/fork.sh` lines 10-15 (usage), 29-55 (config), 485-504 (`verify_app`), 527-571 (`cmd_build`), 586-622 (`cmd_install`), 628-640 (dispatch).
- `app/fork/README.md` lines 108-175.
- `app/AGENTS.md` lines 3-90 before the app contract became a pointer.
- `specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scripts/node-check.sh` lines 122-145 and 291-317.
- `references/history-and-open-items.md` install and build notes of 2026-12-04 to 2026-12-11.

---

## 2. FORK.SH COMMANDS

- `bash scripts/fork.sh status` reports the fork marker count and the installed app, plus any staged build. It writes nothing and exits 0, or 1 when `markers.json` cannot be read.
- `bash scripts/fork.sh build` builds and signs to the cache staging folder, then verifies the staged app. It exits 1 on a failed check, test or build.
- `bash scripts/fork.sh install` replaces `/Applications/Skilled Transcriber.app` with the staged build after dated backups. It exits 2 when refused before any change, including while Skilled Transcriber runs.
- Upstream Muesli is an ideas reference only. No command fetches or applies upstream code and no repin flow exists after `076-retire-upstream-repin`.

---

## 3. BUILD CACHE AND SWIFT PACKAGE CACHE

- `fork.sh build` runs from a copy under `${MUESLI_FORK_CACHE:-$HOME/Library/Caches/muesli-fork/<tree>}/src`. `<tree>` is the tree folder name with other characters collapsed to `-` plus the first 12 hex characters of the SHA-256 of the tree's absolute path.
- `MUESLI_FORK_CACHE` replaces the whole cache path. `MUESLI_FORK_BACKUP_DIR` moves app backups. `MUESLI_SIGN_IDENTITY` picks the signing identity. The default identity is the first `Apple Development` identity.
- The copy excludes `fork/` and protects `muesli-native/local-vqe/lib/`. `app/` sits in a synced folder, so building from the copy keeps the repo clean.
- Local build scripts resolve a shared SwiftPM scratch path through `scripts/muesli_spm_cache.sh`:
  - `MUESLI_SWIFTPM_SCRATCH_PATH` wins.
  - `MUESLI_SWIFTPM_SCRATCH_CHANNEL` picks a channel under the cache root.
  - `MUESLI_EXTERNAL_SPM_CACHE_ROOT` opts into an explicitly provided root when it exists.
  - Otherwise use `$HOME/Library/Caches/muesli-spm`. Do not create or attach the retired external cache.
  - `MUESLI_DISABLE_SWIFTPM_SCRATCH_PATH=1` intentionally uses package-local `.build` and wins over all other path settings.
- Never run concurrent builds from different worktrees into the same scratch path. Use a path per channel, agent or build.

---

## 4. LOCALVQE RUNTIME

- Every signed package, including dev lanes, preproduction and stable builds, needs a complete LocalVQE runtime: `liblocalvqe`, `libggml`, `libggml-base` and every referenced ggml backend library. The committed `.gguf` model is not enough.
- The generated runtime under `muesli-native/local-vqe/lib/` is gitignored and not in the SwiftPM or Xcode cache. A fresh worktree can have a warm cache and still lack LocalVQE.
- Before a signed build, source `scripts/localvqe_runtime.sh` and check `muesli_localvqe_runtime_is_complete muesli-native/local-vqe/lib`. If incomplete, run `./scripts/build_localvqe.sh`.
- `scripts/build_native_app.sh` fails closed when a signed package lacks the complete runtime. Do not use `MUESLI_ALLOW_MISSING_LOCALVQE=1` for normal dev, preproduction or release builds. That override is only for explicitly requested unsigned diagnostic packaging.
- After packaging, verify the installed bundle with `muesli_localvqe_runtime_is_complete` rather than assuming the source folder was copied. For cross-worktree reuse, prefer a pinned-ref and architecture-specific runtime under `$HOME/Library/Caches/muesli-localvqe/` passed through `MUESLI_LOCALVQE_LIB_DIR`. Never copy a partial dylib set between worktrees.

---

## 5. XCODEBUILD AND APP INTENTS

- Shipped builds compile through `xcodebuild` against `app/muesli-xcode/project.yml`, generated by `xcodegen`, because App Intents metadata extraction to `Contents/Resources/Metadata.appintents` only runs for genuine Xcode Application targets.
- Requirements: `brew install xcodegen` and full Xcode. `MUESLI_USE_XCODE_BUILD=1` enables the path. `MUESLI_USE_XCODE_BUILD=0` is the emergency SwiftPM-only escape hatch and ships without Shortcuts metadata.
- `fork.sh build` writes an xcconfig that leaves out the app shell READMEs and `.metal` shaders. It builds with `MUESLI_USE_XCODE_BUILD=1`, local-only entitlements, `MUESLI_REQUIRE_LOCALVQE=1`, an empty Sparkle feed and the cache scratch path.
- After the build it unregisters Xcode's throwaway app from Launch Services.
- A change that adds an App Intent adds its type name to `SHORTCUT_ACTIONS` in `scripts/fork.sh` at lines 456-463.

---

## 6. STAGED APP VERIFICATION

`verify_app` checks seven things and prints its `ok` line ending in `fork settings, fork markers, Shortcuts metadata`:

1. Deep signature with `codesign --verify --deep --strict`.
2. Bundle ID `com.muesli.app`.
3. Empty `SUFeedURL`, so Sparkle cannot start and replace the fork.
4. Complete LocalVQE runtime in the app.
5. Every fork setting in `app/fork/settings.json` known to the binary.
6. Every fork marker in `app/fork/markers.json` present in a binary under `Contents/MacOS/`.
7. Shortcuts metadata with the six actions of `SHORTCUT_ACTIONS` in `Contents/Resources/Metadata.appintents/extract.actionsdata`.

No identity is hardcoded because the repository is public.

---

## 7. INSTALL RULES

- `install` refuses while Skilled Transcriber runs, at `scripts/fork.sh:589`. When to quit is the operator's call.
- It verifies the staged app, then writes dated backups to `~/Library/Application Support/muesli-fork/backups/Muesli-<stamp>.app` and `~/Library/Application Support/Muesli/config-backup-<stamp>.json`. The stamp is to the minute. It refuses if a backup for that stamp exists.
- It replaces the installed app, verifies the signature again, adds only fork settings the config does not set yet, launches the app and prints a one-line undo.
- Install only on the operator's yes and after a check through `muesli-cli` that nothing is recording. Record `INSTALL installed` or `INSTALL deferred <reason>` in the land note.
- The installed binary must equal the staged build. `node-check.sh` checks that with `cmp -s` and checks no Swift file is newer than the staged binary.

---

## 8. LAND SEQUENCE AND STATUS

1. Build with `bash scripts/fork.sh build` and record the log with a `head=<sha>` line at the top.
2. Run the filtered gate twice with `gate.sh`, both passing with zero failures and equal counts.
3. Run the four checkers under `app/fork/conversion/` and keep the baselines.
4. Update docs, catalog, playbook and changelog for the change.
5. Commit with a scoped subject, a body and the `Spec:` trailer.
6. Record `INSTALL installed` or `INSTALL deferred <reason>` in the land note.
7. Run `bash scripts/status.sh` for the live library and record the result where the change touches it.

`scripts/status.sh` and the 059 `node-check.sh` remain the runnable implementations. The loop-specific code stays in the 059 packet.
