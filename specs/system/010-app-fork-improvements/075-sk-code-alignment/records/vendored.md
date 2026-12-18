# Vendored and ported trees in this repository

Checked on 2026-12-18 from the repository root at head `2a15bfa9`. Each entry names the folder, its origin and the licence or notice files it carries. None of these exclusions exists for an upstream merge conflict. Upstream is an ideas reference only since the operator decision of 2026-12-14, and packet 076 settled the exclusion list as "Mixed" on 2026-12-16.

## Excluded by app/fork/conversion/exclusions.txt

| Folder or file | Origin | Licence and notice files | Exclusion reason |
|---|---|---|---|
| `app/muesli-native/sources/muesli-core/qwen3-asr/` | Vendored FluidAudio v0.15.1 `ASR/Qwen3/` (`github.com/FluidInference/FluidAudio`), types renamed with the `MuesliQwen3` prefix | `LICENSE-Apache-2.0`, `README.md`, licence and provenance header lines in every Swift file, and the FluidAudio entry in `app/NOTICE` | Vendored third-party source, Apache-2.0 |
| `app/muesli-native/sources/muesli-llm/` | Pinned LLM.swift at `f1e1e11982dbc59662be191b8bed408dfb48e9df`, `Sources/LLM/LLM.swift` (`github.com/obra/LLM.swift`), with the local `generation-limit.patch` | `LICENSE` (MIT), `README.md`, `generation-limit.patch`, SPDX and licence headers in `llm.swift` | Ported third-party wrapper, MIT |
| `app/muesli-native/sources/gemma-audio-evaluation/` | Ported from the Apache-2.0 Hugging Face Transformers Gemma4 `modeling_gemma4.py` and `feature_extraction_gemma4.py`, commit `50e35cc0ca18ec19b80653690de553e6decf74f5` | `LICENSE` (Apache-2.0), `README.md`, SPDX header line in each Swift file | Ported third-party algorithm, Apache-2.0 |
| `app/ai-elements-swift/sources/ai-elements-swift/ai-icon.swift` | Generated from Phosphor Icons `@phosphor-icons/core` 2.1.1 by `app/ai-elements-swift/scripts/generate_icons.py` | `licenses/Phosphor-Icons-MIT.txt`, `licenses/AI-Elements-LICENSE`, `NOTICE`, `sources/ai-elements-swift/resources/licenses/Phosphor-Icons-MIT.txt`, and the header line in `ai-icon.swift` | Generated third-party icon artwork, MIT. Only the generated file is excluded, the rest of `app/ai-elements-swift/` follows the rules |
| `app/muesli-native/sources/muesli-native-app/whisper-preview-segment-seeker.swift` | Adapted from WhisperKit `SegmentSeeker.swift` at commit `80d96762fa727f816ffceab76a6529cd12c2726f` | Full MIT notice and copyright text in the file header, SPDX line | Adapted third-party source, MIT |

## Third-party projects carried in the tree but not excluded

| Folder | Origin | Licence and notice files |
|---|---|---|
| `app/ai-elements-swift/` | Independent SwiftUI adaptation of Vercel AI Elements, reference revision `6a9d5b1822ffb10bba4bd97175f01edd7d8651cd`, and Phosphor Icons 2.1.1. Only the generated `ai-icon.swift` file is excluded, every other Swift file follows the rules | `LICENSE`, `NOTICE`, `licenses/AI-Elements-LICENSE`, `licenses/Apache-2.0.txt`, `licenses/Phosphor-Icons-MIT.txt`, `sources/ai-elements-swift/resources/NOTICE`, and `sources/ai-elements-swift/resources/licenses/` |
| `app/muesli-native/sources/muesli-core/resources/` | Bundled third-party licence notices for ZIPFoundation and the MedASR model terms | `ZIPFoundation-LICENSE.txt`, `med-asr/LICENSE.txt`, `med-asr/PROHIBITED_USE_POLICY.txt` |
| `app/muesli-native/sources/muesli-native-app/resources/licenses/` | Third-party notices for bundled libraries and model tooling: MLX Swift, MLX Swift LM, Swift Transformers, XGrammar, Phonon, Phosphor Icons | `MLX-Swift-MIT.txt`, `MLX-Swift-LM-MIT.txt`, `Swift-Transformers-Apache-2.0.txt`, `XGrammar-Apache-2.0.txt`, `XGrammar-NOTICE.txt`, `Phonon-2.5-CC-BY-4.0.txt`, `Phonon-2.5-NOTICE.txt`, `Phosphor-Icons-MIT.txt` |
| `app/muesli-native/sources/muesli-native-app/resources/fonts/` | Inter font files | `OFL.txt`, `README.md` |
| `app/NOTICE` and `app/LICENSE` | Project notice for the app distribution, including FluidAudio, AI Elements Swift, SwiftTerm and the Parakeet Redux model attribution | `app/NOTICE`, `app/LICENSE` |

## What the checker reports over the excluded trees

Running `python3 -I app/fork/conversion/convention_check.py app --verbose` from the repository root skipped 12 files inside five excluded paths. Over the 1079 scanned files the five violation rules read `header-missing=0`, `spdx-missing=55`, `comment-lowercase=0`, `comment-trailing=0`, `comment-issue-id=0` and `comment-history=112 (advice)`. The 55 `spdx-missing` findings sit in included files and belong to the licence pass of packet 079. The excluded trees keep their original attribution lines byte-identical.
