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

Skilled Transcriber is a native SwiftUI and AppKit app for on-device dictation and meeting transcription. Its source lives in `app/`, split into the Swift package `native`, the Cotypist input method, the Xcode project spec and the bundled resources. The app records your microphone and system audio, transcribes on-device by default, stores the library in SQLite and exposes the library to agents through `transcriber-cli`.

First run opens the onboarding window at 800 by 560 with the Setup rail. The default Dictation use case has six steps in six views. Meetings alone has six steps in five views because Permissions and Meetings share one access view. A use case that includes both push-to-talk and meetings has eight steps in seven views for the same reason. The design system components it uses are documented in [design-system/DESIGN.md](design-system/DESIGN.md) and [design-system/README.md](design-system/README.md).

The public product page, feature screenshots and user-facing install steps live in the [root README](../README.md). This page covers the app source, local builds and tests.

---

## 2. PACKAGES

| Path | Role |
| --- | --- |
| `native/` | The `TranscriberApp` app target, the `TranscriberCore` store layer, the `TranscriberCLI` binary and their tests. |
| `design-system/` | Design tokens, the component catalog, the Phosphor artwork and icon generator, and the design documents. The Markdown views live in the app target under `native/sources/native-app/design-system/organisms/`. The shared chat views `ChatHeaderBar`, `ChatMessageView` and `ChatComposerBar` live in `native/sources/native-app/chat-popover-chrome.swift` at the app-target root. |
| `native/sources/cotypist-input-method/` | The optional Cotypist input method. |
| `xcode/` | The Xcode project spec used by signed builds. |
| `scripts/` | Build, signing, release and CI helper scripts. |
| `docs/` | Kept cleanup model catalog data and the Dev C recovery testing note. |
| `assets/` | Icons, fonts, brand artwork and the screenshot library. |
| `feature-catalog/` | What the app does, with source anchors and tests. |
| `manual-testing-playbook/` | How each feature is checked by hand. |
| `maintenance/` | The feature list, the build markers and the settings that `scripts/app.sh` checks. |

---

## 3. BUILD FROM SOURCE

Use Xcode 26.6 with Swift 6.3 on macOS 26, matching upstream CI. The app deployment target remains macOS 14.2 and the app runs on Apple Silicon.

```bash
cd app
./scripts/build_localvqe.sh
TRANSCRIBER_SKIP_SIGN=1 ./scripts/dev-test.sh
```

This installs a locally signed development app with a separate bundle ID and app data folder. The signature is ad hoc unless `TRANSCRIBER_SIGN_IDENTITY` names a local identity. Signed packages require a complete LocalVQE runtime in addition to the committed model. `scripts/app.sh build` from the repository root builds and signs the staged app, then verifies its signature, bundle ID, empty update feed, LocalVQE runtime, maintenance settings, maintenance markers and Shortcuts metadata.

See [CONTRIBUTING.md](CONTRIBUTING.md) for build, signing, cache and test instructions, and [ARCHITECTURE.md](ARCHITECTURE.md) for the package topology and the dictation and meeting flows.

---

## 4. TESTS AND CHECKERS

```bash
python3 -I -m unittest discover -s scripts/checks -p "test_*.py"
python3 -I scripts/checks/convention_check.py app
python3 -I scripts/checks/check_catalog_anchors.py --catalog app/feature-catalog --root app
python3 -I scripts/checks/check_playbook_scenarios.py --playbook app/manual-testing-playbook --catalog app/feature-catalog
python3 -I scripts/checks/check_readme_images.py --root .
bash scripts/check_licenses.sh
scripts/checks/check_notes_page.sh
```

The Swift test gate runs the suite list `GATE_TEST_FILTERS` in `scripts/gate-config.sh`. The hand-written gate command and build details live in [the maintenance records README](maintenance/README.md). The database schema guide is [database-schema.md](database-schema.md).

The app design system style reference is [design-system/DESIGN.md](design-system/DESIGN.md), reachable from the app root through [DESIGN.md](DESIGN.md). It records the token tiers, motion values, component tiers, the shared search highlight and the review contract for every lane.

---

## 5. CREDITS AND LICENSE

Based on work by Pranav Hari, MIT. Our own code and documentation are licensed under the [Apache License 2.0](../LICENSE), and the upstream MIT notice is kept in [LICENSE](LICENSE) and [NOTICE](../NOTICE). Third-party components, notices and model terms live in [NOTICE](NOTICE), [THIRD-PARTY-NOTICES](../THIRD-PARTY-NOTICES) and the bundled `licenses` folders.

- FluidAudio by FluidInference: CoreML speech stack for Parakeet, Qwen3 ASR, Silero VAD and speaker diarization. The vendored Qwen3 ASR sources are under Apache-2.0 in `native/sources/transcriber-core/qwen3-asr/`. See [NOTICE](NOTICE).
- LocalVQE by localai-org: on-device acoustic echo cancellation for meeting transcription.
- WhisperKit by Argmax: Swift Whisper inference on CoreML and the Apple Neural Engine.
- Phonon-2.5 by Fermion Research: [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/), with the Core ML conversion credited in the bundled notices. Uses the GPU encoder on macOS 15 or later, and original notices and conversion attribution are included.
- MedASR by Google: English medical dictation under the HAI-DEF terms, with the Core ML conversion credited in the bundled notices. See the [MedASR reference](../sk-cli--skilled-transcriber/references/app/medasr.md).
- Hugging Face Transformers and XGrammar: tokenization and constrained tool generation under Apache-2.0, with the notices and the Gemma audio evaluation port license in the bundled `licenses` folders. The Gemma audio evaluation port is adapted from Hugging Face Transformers and XGrammar under Apache-2.0.
- Inter by the Inter Project Authors: the app typeface under the SIL Open Font License, included with the app.
- MLX Swift and MLX Swift LM by ml-explore: native inference and language-model licenses included with the app.
- SwiftTerm by Miguel de Icaza and contributors: MIT, full notice in [NOTICE](NOTICE).

Contributions require a DCO sign-off and disclosure of material AI assistance, as described in [CONTRIBUTING.md](CONTRIBUTING.md) and [DCO](DCO).

---

## 6. RELATED RESOURCES

- [Root README](../README.md) - product overview, screenshots and install steps.
- [Skill](../sk-cli--skilled-transcriber/SKILL.md) and [User Guide](../sk-cli--skilled-transcriber/references/user-guide.md) - the agent skill that works the library.
- [App Changelog](changelog/README.md) and [Roadmap](../ROADMAP.md) - release notes and direction.
- [App references](../sk-cli--skilled-transcriber/references/app/README.md) - credentials, cleanup model updates, Chat architecture, history skills, [meeting screen recording](../sk-cli--skilled-transcriber/references/app/meeting-screen-recording.md), MedASR, Phonon-2.5 and typography.

The library pages use two additional shared components: the Line-numbered editor for the Templates Output layout shown as text and the Sample notes preview card for reading sample notes.
