---
title: "scripts: Build, Packaging and Release Automation"
description: "Shell, Swift and Python tooling that builds, signs, packages, publishes and verifies the macOS app and its release metadata."
trigger_phrases:
  - "build native app script"
  - "release pipeline scripts"
  - "dev lane build script"
  - "ci test shard runner"
version: 1.0.0.0
---

# scripts: Build, Packaging and Release Automation

---

## 1. OVERVIEW

`scripts/` holds the commands that build the app from `native`, sign it, package it as a DMG and publish a release. It also holds the checks that run against a built bundle, the entitlements plists used for signing and small helper libraries that other scripts source.

Some files here are sourced by the others instead of being run on their own. `spm_cache.sh` resolves the SwiftPM scratch path, `localvqe_runtime.sh` inspects the LocalVQE libraries and `release_publication_gate.sh` blocks publication when release metadata is not ready.

---

## 2. DIRECTORY TREE

```text
scripts/
+-- build_native_app.sh       # app and CLI packaging
+-- dev-test.sh               # dev app build and launch
+-- canary-test.sh            # canary app build and launch
+-- release.sh                # stable release pipeline
+-- release-preprod.sh        # preproduction Sparkle channel
+-- release-alpha.sh          # alpha prerelease pipeline
+-- create_dmg.sh             # signed DMG creation
+-- verify_update_flow.sh     # appcast and DMG checks
+-- run_ci_test_shard.sh      # CI test shard runner
+-- spm_cache.sh       # SwiftPM scratch path helpers
+-- localvqe_runtime.sh       # LocalVQE runtime checks
+-- assets/                   # DMG background images
+-- fixtures/                 # termination probe source
`-- indic_mel_parity/         # mel spectrogram comparison
```

The tree shows the main entries. The folder holds more files than it lists.

The code subfolders hold inputs that scripts in this folder compile or compare. `fixtures/application-termination-probe.swift` is compiled by `test_application_termination.sh`. `indic_mel_parity/` holds a Swift mel dumper, a torch mel dumper and a comparison script. `assets/` holds the DMG background images that `create_dmg.sh` reads.

---

## 3. KEY FILES

| File | Responsibility |
|---|---|
| `build_native_app.sh` | Builds the app and `transcriber-cli`, stages the bundle, copies frameworks, resource bundles and the LocalVQE runtime, signs, verifies and installs it. |
| `dev-test.sh` | Builds and launches a dev app with its own bundle ID and support directory. Lanes A, B and C install as separate apps. |
| `canary-test.sh` | Builds and launches the isolated Canary app with its own support directory. |
| `release.sh` | Stable pipeline. Sets the version, runs tests, builds and signs, notarizes and staples the app, builds the DMG, notarizes and staples the DMG and publishes the GitHub release. |
| `release-preprod.sh` | The same shape for the preproduction app and bundle ID, with its own appcast feed. Leaves the production appcast and the Homebrew tap alone. |
| `release-alpha.sh` | Signed and notarized GitHub prerelease. Leaves the appcast, the landing page and the Homebrew tap alone. |
| `create_dmg.sh` | Builds the signed DMG with a Finder window layout. Reads `assets/dmg-background.png`. |
| `notarize_app.sh` | Troubleshooting helper that zips, submits, staples and validates one app bundle. |
| `store_notary_profile.sh` | Stores the `notarytool` keychain profile that the release scripts read. |
| `App.entitlements` | Default signing entitlements. Carries no iCloud container or service. |
| `LocalOnly.entitlements` | Signing entitlements of the local build and the dev lanes. |
| `verify_local_only_entitlements.sh` | Checks the signature of an app and fails when it carries an iCloud entitlement. |
| `verify_no_litert.sh` | Scans every Mach-O file in a bundle and fails on a LiteRT load command. |
| `verify_update_flow.sh` | Validates the appcast and, when given a DMG, the artifact Sparkle installs. Options include `--skip-dmg` and `--require-notarized`. |
| `merge_appcast_item.py` | Merges one generated item into the existing appcast. Rejects duplicate versions, rewrites the enclosure URL to the GitHub release and drops unhosted delta enclosures. |
| `update_appcast_release_notes.py` | Converts markdown release notes to the HTML and CDATA body of an appcast item. |
| `release_publication_gate.sh` | Sourceable functions. One fails when metadata validation or the metadata pull request is missing. The others put the update feed on its GitHub release and read it back. |
| `cleanup_model_catalog.py` | Adds a pinned Hugging Face revision to the cleanup model catalog or checks the catalog the way the app does. |
| `sign_cleanup_model_catalog.sh` | Signs the catalog with Sparkle `sign_update` and verifies the signature against the public key. |
| `spm_cache.sh` | Resolves the SwiftPM scratch path and the artifacts directory from the environment. |
| `localvqe_runtime.sh` | Collects the LocalVQE and ggml libraries and checks the set with `otool -L`. |
| `build_localvqe.sh` | Clones the pinned LocalVQE ref, builds it with cmake and copies the dylibs into `native/local-vqe/lib`. |
| `build_mlx_test_metallib.sh` | Compiles the pinned MLX metal sources into a `metallib` for tests. |
| `run_ci_test_shard.sh` | Runs one shard of Swift tests by filter. Shard names are `core`, `dictation-transcription` and `meetings`. Exports `TRANSCRIBER_MLX_EVAL_METALLIB`. |
| `diagnose_core_crash.py` | Splits the core shard into groups and runs them one at a time to find a crash. |
| `ci_unsharded_test_suites.txt` | Lists suites that no shard runs. |
| `test_ci_test_shards.sh` | Compares the suites it discovers with the shard filters, `ci_unsharded_test_suites.txt` and the crash diagnostic groups. |
| `sample_core_test_hang.sh` | Waits for a test process and emits a `sample` of it before a CI timeout. |
| `dev-seed-from-prod.sh` | Stages the dev support directory, overlays the production database and config without the dev journal, turns off a post-meeting hook and a Markdown auto export that point at production, then swaps it in. Refuses while Skilled Transcriber or a dev app runs. |
| `dev-reset-permissions.sh` | Resets TCC permissions for the dev bundle with `tccutil`. |
| `canary-reset-permissions.sh` | Resets TCC permissions for the Canary bundle with `tccutil`. |
| `dev-dictation-fault.sh` | Launches Dev C with one dictation fault. Each fault fires once per launch. |
| `monitor-memory.sh` | Samples footprint, float array totals, AttributeGraph nodes and tracking dictionaries. Writes a TSV log. |
| `test-meeting-hook.sh` | Reads a meeting hook payload on standard input and fetches the meeting with `transcriber-cli meetings get`. |
| `generate_dmg_background.py` | Renders the DMG background images. Requires Pillow. |
| `generate_gemma_audio_references.py` | Builds offline Gemma audio reference tensors for parity checks. |
| `medasr_frontend_reference.py` | Generates float64 MedASR mel references from a PCM fixture. |
| `install_blacksmith_cli.sh` | Installs a pinned Blacksmith CLI on Linux x86_64 CI runners. |
| `RELEASE_CHECKLIST.md` | Verification steps after `release.sh` runs and manual recovery when a step fails. |
| `benchmark_dictation_pipeline.sh` | Compiles baseline and current dictation sources with `benchmark-dictation-pipeline-support.swift` and prints medians per round. |
| `benchmark-dictation-recovery.swift` | Standalone `@main` benchmark that compares WAV deletion against `DictationRecordingCleanup`. |
| `benchmark-dictation-startup.swift` | Standalone `@main` benchmark of `DictationStartupWatchdog` bookkeeping. |
| `benchmark-product-analytics.swift` | Standalone `@main` benchmark of the analytics emitter with an injected sink. |

The test scripts below each drive one script, build artifact or runtime path.

- `test_application_termination.sh` compiles the termination sources with `fixtures/application-termination-probe.swift` and runs the probe.
- `test_packaged_cli.sh` builds an unsigned bundle in a temporary install root and runs the packaged `transcriber-cli`.
- `test_ci_metallib_scratch_path.sh` stubs `swift` and checks the unset, relative and absolute scratch path modes.
- `test_localvqe_runtime_validation.sh` stubs `otool` and checks complete and incomplete runtime sets.
- `test_sample_core_test_hang.sh` stubs `pgrep` and `sample` and checks the sampler output.
- `test_meeting_video_encoding.py` compiles the production recorder sources and checks the AAC settings with synthetic audio.
- `test_update_feed_publication.sh` stubs `gh` and checks that a feed is uploaded, read back and refused when it differs, that the feed step works on an empty app folder and on the next release, that both release scripts publish it and that the feed address of the preproduction build is the one the script writes to.
- `test_dev_seed_from_prod.sh` stubs `ps`, seeds an invented library in a home folder of its own and checks the refusal, the dry run and the seeded rows.
- `test_merge_appcast_item.py` tests `merge_appcast_item.py` and the release notes of `update_appcast_release_notes.py`, and `test_diagnose_core_crash.py` tests `diagnose_core_crash.py`.

---

## 4. BOUNDARIES AND FLOW

| Boundary | Rule |
|---|---|
| Shared helpers | Scripts `source` `spm_cache.sh`, `localvqe_runtime.sh` and `release_publication_gate.sh` from this folder. |
| Build inputs | `build_native_app.sh` reads `native` and, on the xcodebuild path, `xcode`. |
| Build outputs | `build_native_app.sh` stages into `dist-native`. Releases write to `dist-release`. Preproduction writes to `dist-preprod`. |
| Signing | Signing reads `App.entitlements` by default. `dev-test.sh` always selects `LocalOnly.entitlements`. |

`release.sh` calls the build, DMG and entitlement scripts in order. `RELEASE_CHECKLIST.md` lists the appcast and update-flow checks that follow the DMG step.

```text
┌──────────────────────────────────────────────┐
│ release.sh                                   │
│   version, tests, publication checks         │
└───────────────────┬──────────────────────────┘
                    │
                    ▼
┌──────────────────────────────────────────────┐
│ build_native_app.sh                          │
│   builds, stages, signs and installs         │
└───────────────────┬──────────────────────────┘
                    │
                    ▼
┌──────────────────────────────────────────────┐
│ create_dmg.sh                                │
│   DMG from the stapled app                   │
└───────────────────┬──────────────────────────┘
                    │
                    ▼
┌──────────────────────────────────────────────┐
│ verify_local_only_entitlements.sh            │
│   entitlements of the app inside the DMG     │
└──────────────────────────────────────────────┘
```

---

## 5. ENTRYPOINTS

The usage text of each script runs it from the app root, with the folder name in front of the file name.

| Entrypoint | Stated in | Purpose |
|---|---|---|
| `dev-test.sh --lane A` | `dev-test.sh` | Builds, installs and launches the A dev lane. |
| `canary-test.sh --clean` | `canary-test.sh` | Wipes Canary data, then builds and launches the Canary app. |
| `release.sh [version]` | `release.sh` | Runs the stable release pipeline. |
| `release-preprod.sh [version]` | `release-preprod.sh` | Runs the preproduction release pipeline. |
| `release-alpha.sh [version]` | `release-alpha.sh` | Runs the alpha prerelease pipeline. |
| `create_dmg.sh [app_path] [output_dir]` | `create_dmg.sh` | Builds a signed DMG from an app bundle. |
| `verify_update_flow.sh [options]` | `verify_update_flow.sh` | Validates the appcast and the update artifact. |
| `dev-seed-from-prod.sh --dry-run` | `dev-seed-from-prod.sh` | Prints the planned seed actions without writing files. |
| `dev-dictation-fault.sh mic-startup` | `dev-dictation-fault.sh` | Launches Dev C with the microphone startup fault. |
| `dev-reset-permissions.sh --dry-run` | `dev-reset-permissions.sh` | Prints the TCC reset command for the dev bundle. |
| `monitor-memory.sh [duration_sec] [interval_sec]` | `monitor-memory.sh` | Samples memory counters for a running app. |
| `build_localvqe.sh` | `build_native_app.sh` | Builds the LocalVQE runtime libraries. |
| `sign_cleanup_model_catalog.sh` | `sign_cleanup_model_catalog.sh` | Signs the cleanup model catalog and verifies the signature. |

---

## 6. VALIDATION

The scripts in this folder run from the app root, the folder that holds `scripts/`. `build_native_app.sh` verifies the deep signature before it installs. `verify_local_only_entitlements.sh` proves a built bundle carries no iCloud entitlement.

These scripts compile production sources from `native` or stub a command on `PATH`. The test gate command is not repeated here. Section 3 of the [maintenance README](../maintenance/README.md) holds it.

---

## 7. RELATED

- [App README](../README.md)
- [Architecture](../ARCHITECTURE.md)
- [maintenance README](../maintenance/README.md)
