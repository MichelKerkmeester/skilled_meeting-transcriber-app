---
title: "Skilled Transcriber App"
description: "The developer and build front page for the Skilled Transcriber macOS app in app/: source packages, local builds, tests, architecture and third-party credits."
trigger_phrases:
  - "Skilled Transcriber app"
  - "Skilled Transcriber developer guide"
  - "Skilled Transcriber build"
importance_tier: "normal"
contextType: "general"
version: 1.0.0.0
---

# Skilled Transcriber App

> The macOS app behind Skilled Transcriber. For the product story, screenshots and install steps, start at the [root README](../README.md).

---

## 1. OVERVIEW

Skilled Transcriber is a native SwiftUI and AppKit app for on-device dictation and meeting transcription. Its source lives in `app/`, split into the Swift packages `muesli-native` and `ai-elements-swift`, the Cotypist input method, the Xcode project spec and the bundled resources. The app records your microphone and system audio, transcribes on-device by default, stores the library in SQLite and exposes the library to agents through `muesli-cli`.

First run opens the onboarding window at 800 by 560 with the Setup rail and seven steps in six views: Welcome, Speech model, Shortcut, the shared Permissions and Meetings view, Try it and Finish. The design system components it uses are documented in [design-system/DESIGN.md](design-system/DESIGN.md) and [design-system/README.md](design-system/README.md).

The public product page, feature screenshots and user-facing install steps live in the [root README](../README.md). This page covers the app source, local builds and tests.

---

## 2. PACKAGES

| Path | Role |
| --- | --- |
| `muesli-native/` | The `MuesliNativeApp` app target, the `MuesliCore` store layer, the `MuesliCLI` binary and their tests. |
| `ai-elements-swift/` | SwiftUI chat and Markdown components shared with the app. |
| `cotypist-input-method/` | The optional Cotypist input method. |
| `muesli-xcode/` | The Xcode project spec used by signed builds. |
| `scripts/` | Build, signing, release and CI helper scripts. |
| `docs/` | Kept cleanup model catalog data and the Dev C recovery testing note. |
| `assets/` | Icons, fonts, brand artwork and the screenshot library. |
| `feature-catalog/` | What the app does, with source anchors and tests. |
| `manual-testing-playbook/` | How each feature is checked by hand. |
| `fork/` | Fork features, markers, settings and the conversion checkers. |

---

## 3. BUILD FROM SOURCE

Use Xcode 26.6 with Swift 6.3 on macOS 26, matching CI. The app deployment target remains macOS 14.2 and the app runs on Apple Silicon.

```bash
cd app
./scripts/build_localvqe.sh
MUESLI_SKIP_SIGN=1 ./scripts/dev-test.sh
```

This installs an unsigned development app with a separate bundle ID and app data folder. Signed packages require a complete LocalVQE runtime in addition to the committed model. `scripts/fork.sh build` from the repository root builds and signs the staged app, then verifies its signature, bundle ID, empty update feed, LocalVQE runtime, fork settings, fork markers and Shortcuts metadata.

See [CONTRIBUTING.md](CONTRIBUTING.md) for build, signing, cache and test instructions, and [ARCHITECTURE.md](ARCHITECTURE.md) for the package topology and the dictation and meeting flows.

---

## 4. TESTS AND CHECKERS

```bash
python3 -I -m unittest discover -s app/fork/conversion -p "test_*.py"
python3 -I app/fork/conversion/convention_check.py app
python3 -I app/fork/conversion/check_catalog_anchors.py --catalog app/feature-catalog --root app
python3 -I app/fork/conversion/check_playbook_scenarios.py --playbook app/manual-testing-playbook --catalog app/feature-catalog
python3 -I app/fork/conversion/check_readme_images.py --root .
```

The Swift test gate runs the suite list `TEST_FILTERS` in `scripts/fork.sh`. The hand-written gate command and build details live in [the fork guide](fork/README.md). The database schema guide is [database-schema.md](database-schema.md).

The app design system style reference is [design-system/DESIGN.md](design-system/DESIGN.md), reachable from the app root through [DESIGN.md](DESIGN.md). It records the token tiers, motion values, component tiers, the shared search highlight and the review contract for every lane.

---

## 5. CREDITS AND LICENSE

Based on Muesli by Pranav Hari, MIT. Our own code and documentation are licensed under the [Apache License 2.0](../LICENSE), and the upstream MIT notice is kept in [LICENSE](LICENSE) and [NOTICE](../NOTICE). Third-party components, notices and model terms live in [NOTICE](NOTICE), [THIRD-PARTY-NOTICES](../THIRD-PARTY-NOTICES) and the bundled `licenses` folders.

- FluidAudio by FluidInference: CoreML speech stack for Parakeet, Qwen3 ASR, Silero VAD and speaker diarization. The vendored Qwen3 ASR sources are under Apache-2.0 in `muesli-native/sources/muesli-core/qwen3-asr/`. See [NOTICE](NOTICE).
- LocalVQE by localai-org: on-device acoustic echo cancellation for meeting transcription.
- WhisperKit by Argmax: Swift Whisper inference on CoreML and the Apple Neural Engine.
- Phonon-2.5 by Fermion Research: [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/), with the Core ML conversion credited in the bundled notices. Uses the GPU encoder on macOS 15 or later, and original notices and conversion attribution are included.
- MedASR by Google: English medical dictation under the HAI-DEF terms, with the Core ML conversion credited in the bundled notices. See the [MedASR reference](../references/app/medasr.md).
- Hugging Face Transformers and XGrammar: tokenization and constrained tool generation under Apache-2.0, with the notices and the Gemma audio evaluation port license in the bundled `licenses` folders. The Gemma audio evaluation port is adapted from Hugging Face Transformers and XGrammar under Apache-2.0.
- Inter by the Inter Project Authors: the app typeface under the SIL Open Font License, included with the app.
- MLX Swift and MLX Swift LM by ml-explore: native inference and language-model licenses included with the app.
- SwiftTerm by Miguel de Icaza and contributors: MIT, full notice in [NOTICE](NOTICE).

Contributions require a DCO sign-off and disclosure of material AI assistance, as described in [CONTRIBUTING.md](CONTRIBUTING.md) and [DCO](DCO).

---

## 6. RELATED RESOURCES

- [Root README](../README.md) - product overview, screenshots and install steps.
- [Skill](../SKILL.md) and [User Guide](../references/user-guide.md) - the agent skill that works the library.
- [App Changelog](changelog/README.md) and [Roadmap](../ROADMAP.md) - release notes and direction.
- [App references](../references/app/README.md) - credentials, cleanup model updates, Chat architecture, history skills, [meeting screen recording](../references/app/meeting-screen-recording.md), MedASR, Phonon-2.5 and typography.

The library pages use two additional shared components: the Line-numbered editor for the Templates Output layout and the Sample notes preview card for reading sample notes.
