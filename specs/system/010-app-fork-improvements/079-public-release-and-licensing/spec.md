---
title: "Feature Specification: Phase 79: public-release-and-licensing"
description: "Plan the public release and licensing layout of the fork: correct the upstream MIT premise, inventory every third-party license and obligation, estimate which code is ours and which is upstream-derived, rank rewrite candidates, and set out the privacy, trademark, release and CI checklist. Engineering planning, not legal advice."
trigger_phrases:
  - "public release and licensing"
  - "phase 79 public release"
  - "license inventory"
  - "third party notices"
  - "spdx headers"
  - "originality analysis"
  - "rewrite candidates"
  - "public release checklist"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 79: public-release-and-licensing

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1, operator request of 2026-12-14 |
| **Status** | Implemented within the overnight directive; licence layout and SPDX pass applied 2026-12-17 at the operator's request; lawyer review L1-L12 and T062 parked (section 15) |
| **Created** | 2026-12-14 |
| **Branch** | none; the overnight commits change app sources, tests, catalog, playbook, changelog, scripts and CI; the operator approved on 2026-12-17 and the worker applied the root `LICENSE` upstream block, complete root `THIRD-PARTY-NOTICES`, `app/NOTICE` path and product-label edits, SPDX headers and the `spdx-missing` rule (section 15) |
| **Parent Spec** | ../spec.md |
| **Phase** | 79 of 79 |
| **Predecessor** | 078-fork-rebrand-and-sponsor-removal |
| **Successor** | None |
| **Owner** | DeepSeek (logic owner for every phase; visual review for About only when phase 3 builds) |
| **Handoff Criteria** | This packet validates with `RESULT: PASSED`, the operator answers Q1 to Q8, a lawyer reviews the confirmation list L1-L12, and T062 stays parked until the operator's go-ahead. |

This packet is engineering planning, not legal advice. A qualified open-source or intellectual-property lawyer should confirm the points listed in section 13 before any public distribution.
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

**Scope Boundary**: the public release and licensing posture of this repository and its forked app. It records the premise correction, the license inventory, the ownership analysis from git history, the rewrite candidates, the public release checklist and a phased plan with owner DeepSeek. The overnight implementation pass commits changes to app sources, tests, catalog, playbook, changelog, scripts and CI; this review-fix commit updates the packet documents, check script, parity test, convention checker and READMEs.

At the 2026-12-14 planning pass this packet did **not** edit root `LICENSE`, `app/LICENSE`, `app/NOTICE`, any third-party license file or `DCO`, did not place `THIRD-PARTY-NOTICES` at the root and did not add SPDX headers; those items were parked for the operator in section 15. On 2026-12-17 the operator approved and the worker applied the root `LICENSE` upstream MIT block, a complete root `THIRD-PARTY-NOTICES`, the `app/NOTICE` path and product-label edits, per-file SPDX identifiers and the `spdx-missing` convention rule. The packet still does not edit `app/LICENSE`, any third-party license file or `DCO`. It does not push, rewrite history, change repository visibility, create a release or contact anyone. It does not repeat the rebrand (`078`), the flatten (`074`) or the repin retirement (`076`); those packets own their changes and this plan coordinates with them.

**Dependencies**:

- `078-fork-rebrand-and-sponsor-removal`, which names the app Skilled Transcriber and removes upstream branding, sponsor material and the upstream name before release.
- `074-flatten-app-layout`, which moves `transcriber-app/native/*` to the `app/` root and renames the app folder to `app/`, and therefore changes every path named in NOTICE files and this plan.
- `080-public-history-privacy-scan`, which now owns the detailed read-only scan over the whole git history, the blocklist handling and the decision options this packet's phase 4 summarizes.
- `076-retire-upstream-repin`, which retires the upstream merge tools; the operator decided on 2026-12-14 never to repin from upstream.
- `061-component-library`, `064` to `071`, and the Raycast redesign phases (`040` to `059`), which the rewrite candidates tie to.
- `071-models-list-row-fields`, whose seven-document packet shape this packet copies.
- The live package pins in `app/native/Package.resolved` after 074 and 078, and the build cache that holds their checkouts.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### User Request (verbatim, 2026-12-14)

> "prepare for how we can make this thing public while adhering to Skilled Transcriber's original apache license for things not reworked enough to call original ours but also check if we can tweak logic of things to make as much as possible uniquely ours for our own MIT license"

### Premise Correction

The request rests on a partly wrong premise. It assumes the upstream project is under an Apache license and that a tweak of its logic can make code uniquely ours. The live files show otherwise:

- The upstream project itself is **MIT**, not Apache: `transcriber-app/LICENSE` reads "MIT License" and "Copyright (c) 2026 Pranav Hari" at lines 1 to 3. The pinned base is `https://github.com/the upstream project.git`, tag `v0.8.6`, commit `ecc2af265409168ea52c1eb10cc46403cd7212f6` at `transcriber-app/fork/UPSTREAM.json:2-4`.
- The repository root is already **MIT**, Copyright (c) 2026 Michel Kerkmeester (`LICENSE:1-3`).
- The **Apache-2.0** code in the tree is **vendored third-party code**, not the upstream project's own license: FluidAudio Qwen3 ASR under `transcriber-app/native/sources/transcriber-core/qwen3-asr/` (`transcriber-app/NOTICE:1-11`; each Swift file header lines 1 to 3; `LICENSE-Apache-2.0`), the AI Elements Swift package (`transcriber-app/native/ai-elements-swift/LICENSE`, `NOTICE:1-15`, `transcriber-app/NOTICE:13-17`), and the Hugging Face Gemma audio port (`transcriber-app/native/sources/gemma-audio-evaluation/LICENSE:1-5`, `gemma-audio-features.swift:1`, `gemma-audio-encoder.swift:2`, `README.md:21`). The remaining license files cover Hugging Face Transformers, XGrammar and the Inter font (Apache-2.0, Apache-2.0 with NOTICE, and SIL OFL 1.1).
- The **repository is already public**. On 2026-12-14 `gh repo view MichelKerkmeester/meeting-transcription-agent-cli-skill --json visibility` returned `{"visibility":"PUBLIC"}`. The full metadata call returned name `meeting-transcription_agent-skill`, visibility `PUBLIC`, createdAt `2026-12-02T09:15:25Z`, license MIT. `git remote -v` still names `https://github.com/MichelKerkmeester/meeting-transcription-agent-cli-skill.git`. The operator's task is therefore to **keep the public repository clean and release-ready**, not to flip visibility later. The history scan and history-rewrite decision in phase 4 are urgent rather than pre-public optional.
- The operator decided on 2026-12-14 never to repin from upstream (`076-retire-upstream-repin`). The code is now a source-tree fork, so ownership and notice questions are settled from the tree and git history, not from future merges.

### Problem Statement

License obligations are spread across the root `LICENSE`, `transcriber-app/LICENSE`, `transcriber-app/NOTICE`, package-local license trees and `resources/licenses`, while no top-level `THIRD-PARTY-NOTICES` exists and no source file carries an SPDX identifier (0 matches outside two examples in `transcriber-app/fork/code-conventions.md:318,347`). The tree mixes MIT upstream code, vendored Apache-2.0 code, a material amount of fork work and downloaded models with their own terms. Nobody has measured which areas are ours and which are upstream-derived, and the release scripts still point at upstream's signing identity, repository, download URL and Sparkle feed (`transcriber-app/scripts/release.sh:69,178,251`, `build_native_app.sh:30-31`, `verify_update_flow.sh:15`).

### Purpose

Make the public positioning honest and executable: correct the premise, list every component and its obligations, keep the MIT notice that covers upstream while allowing our MIT to cover the fork, show plainly what reworking can and cannot make uniquely ours, rank the rewrites worth doing, and give a release checklist plus a phased plan that starts with a check of visibility and inventory and ends with the public release after `078`.

### Operator Decisions (2026-12-14)

| Decision | Consequence |
|----------|-------------|
| Never repin from upstream | The fork stops tracking upstream releases; license and ownership analysis uses the current tree and history |
| Rebrand in 078, flatten in 074, retire repin in 076 | Trademark, path and tooling changes are coordinated with this plan; license terms and attributions survive each move |
| Ask for a public release that adheres to upstream and third-party licenses and maximizes what is uniquely ours under MIT | This packet plans the license layout, notices, originality estimate and rewrite candidates |

### New Operator Decisions (verbatim, 2026-12-14)

> "Skilled Transcriber will be the name of our app."

> "when we renamed we should also rename transcriber-app folder to /app"

> "And ofcourse update all path references"

The product is Skilled Transcriber, its short label is Transcriber and its CLI is `skilled-transcriber`; the bundle ID, the `transcriber-cli` binary, the skill name and the repository names stay open (078 Q2 to Q5). The app folder becomes `app/` with every path reference updated (074 and 078), and the packages are flattened under it. The measured commands and inventory paths below keep today's `transcriber-app/` paths as read on 2026-12-14; every planned future path in this packet uses `app/` and the product name Skilled Transcriber.
<!-- /ANCHOR:problem -->

---

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

Read on 2026-12-14 from the working tree, planning only:

```text
$ gh repo view MichelKerkmeester/meeting-transcription-agent-cli-skill --json visibility
{"visibility":"PUBLIC"}

$ gh repo view MichelKerkmeester/meeting-transcription-agent-cli-skill --json name,visibility,createdAt,licenseInfo
{"createdAt":"2026-12-02T09:15:25Z","licenseInfo":{"key":"mit","name":"MIT License","nickname":""},"name":"meeting-transcription_agent-skill","visibility":"PUBLIC"}

$ sed -n '1,3p' LICENSE
MIT License

Copyright (c) 2026 Michel Kerkmeester

$ sed -n '1,3p' transcriber-app/LICENSE
MIT License

Copyright (c) 2026 Pranav Hari

$ sed -n '2,4p' transcriber-app/fork/UPSTREAM.json
  "repository": "https://github.com/the upstream project.git",
  "tag": "v0.8.6",
  "commit": "ecc2af265409168ea52c1eb10cc46403cd7212f6",

$ git grep -n 'SPDX-License-Identifier' -- ':!specs' ':!meeting-notes'
transcriber-app/fork/code-conventions.md:318:// SPDX-License-Identifier: MIT
transcriber-app/fork/code-conventions.md:347:// SPDX-License-Identifier: MIT

$ git rev-list --count HEAD; git rev-list --count fad49d6..HEAD; git log -1 --format='%h %ad' fad49d6
153
145
fad49d6 Fri Dec 4 14:44:15 2026 +0100

$ git ls-files | wc -l; git ls-files transcriber-app | wc -l
2880
1972
```

The tracked tree on 2026-12-14 held 2,880 files (1,972 under `transcriber-app/`), 153 commits in total and 145 commits after the fork import `fad49d6` (2026-12-04), of which 132 touch `transcriber-app/`. On 2026-12-17 the flattened tree holds 3,007 tracked files (1,952 under `app/`), 189 commits in total and 181 after `fad49d6`, with 24 `Package.resolved` pins. `transcriber-app/fork/UPSTREAM.json` was recorded on 2026-12-04 and marks `source_since` 2026-12-06; packet `076` later deleted it. The history scan already recorded in `specs/system/privacy-scan.md` covered only the 755 files under `specs/system/`, not the whole tree or its git history.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope

- The premise correction with file:line evidence for upstream MIT, vendored Apache-2.0 and repo visibility.
- A license inventory covering in-tree/vendored components, bundled dependencies, fonts and models, with obligations and modification status.
- The MIT-from-upstream layout: root `LICENSE`, retained upstream notice, package-local Apache LICENSE/NOTICE files, one top-level `THIRD-PARTY-NOTICES`, and per-file SPDX headers under the comment-hygiene rule.
- An honest derivative-work explanation and a measured originality estimate per source area from git history, classified MOSTLY OURS, MIXED or MOSTLY UPSTREAM.
- Ranked rewrite candidates tied to planned work, plus the areas where a rewrite is not worth it because MIT attribution is cheap.
- The public release checklist: privacy and history scan, trademarks, README credit, community files, signing/notarization/update feed, About screen license display and CI.
- A phased plan 0 to 6 with owner DeepSeek and concrete first tasks, open questions, and the lawyer confirmation list.

### Out of Scope

- Any edit to `app/LICENSE`, package license files or `DCO`. The root `LICENSE` upstream block, complete root `THIRD-PARTY-NOTICES`, `app/NOTICE` path and product-label edits, SPDX headers and the `spdx-missing` convention rule were applied on 2026-12-17 at the operator's request; the lawyer confirmation list L1-L12 and the tagged release T062 stay parked (section 15).
- Pushing, tagging, rewriting history, changing visibility, signing, notarizing or releasing.
- Legal advice or a legal opinion; section 13 lists what a lawyer should confirm.
- Executing the rebrand (`078`), flatten (`074`), repin retirement (`076`) or any rewrite candidate.
- Reading `meeting-notes/`, `local-settings.json`, `config.json` under the skill, or anything under `~/Library/Application Support/Skilled Transcriber`.

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `specs/system/010-app-fork-improvements/079-public-release-and-licensing/spec.md` | Create | This specification: correction, inventory, analysis, checklist, plan, questions |
| `specs/system/010-app-fork-improvements/079-public-release-and-licensing/plan.md` | Create | The phased execution plan and verification strategy |
| `specs/system/010-app-fork-improvements/079-public-release-and-licensing/tasks.md` | Create | Concrete tasks T001 and later, owned by DeepSeek, with verification lines |
| `specs/system/010-app-fork-improvements/079-public-release-and-licensing/checklist.md` | Create | The working checklist, all lines open |
| `specs/system/010-app-fork-improvements/079-public-release-and-licensing/acceptance-criteria.md` | Create | Closure criteria mapped to requirements |
| `specs/system/010-app-fork-improvements/079-public-release-and-licensing/description.json` | Create | Packet description metadata |
| `specs/system/010-app-fork-improvements/079-public-release-and-licensing/graph-metadata.json` | Create | Graph metadata, regenerated by `repair-derived.cjs` |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:license-inventory -->
## 4. LICENSE INVENTORY

Observed on 2026-12-14 from the tracked tree and package manifests. "Modified" means changed by the fork or by the upstream adaptation relative to the library's own release; the change statement required by Apache-2.0 section 4(b) follows from it. License texts must be read from the pinned checkout during phase 0 before `THIRD-PARTY-NOTICES` is written; an UNKNOWN row is a phase 0 task, not an assumption.

Resolved on 2026-12-17 against the live flattened tree: every `Package.resolved` pin was read from its pinned checkout (24 pins; `TelemetryDeck` was removed by `078`, so the earlier 27 count no longer holds), the LocalVQE runtime and model cards were read, and every UNKNOWN row below is filled. `app/fork/UPSTREAM.json` was deleted by `076`, so the upstream base `v0.8.6` is recorded in `app/fork/README.md` and `references/upstream-ideas.md`. Live paths use `app/`; the older rows that retain `transcriber-app/` prefixes are the 2026-12-14 measurements. On 2026-12-17 the operator approved and the worker applied the root `THIRD-PARTY-NOTICES`, the root `LICENSE` upstream block, the `app/NOTICE` path and product labels and the per-file SPDX headers (T010, T011, T013, T020 to T022); the Cohere, Gemma and MedASR terms are stated factually with pointers and remain for the lawyer confirmation points L6, and T062 stays parked. The overnight implementation commit changes app sources, tests, catalog, playbook, changelog, scripts and CI.

### Vendored and In-Tree Components

| Component | Path | License and copyright | Obligations | Modified | Evidence |
|-----------|------|-----------------------|-------------|----------|----------|
| The upstream project app base | `transcriber-app/` tree from `the upstream project` v0.8.6, commit `ecc2af26` | MIT, Copyright (c) 2026 Pranav Hari | Keep copyright and permission notice in all copies or substantial portions; no trademark grant | Yes, 132 commits after import plus 16 early fork patches baked into the import | `transcriber-app/LICENSE:1-3`; `transcriber-app/fork/UPSTREAM.json:2-4` |
| FluidAudio Qwen3 ASR, vendored | `transcriber-app/native/sources/transcriber-core/qwen3-asr/` (6 Swift files, `LICENSE-Apache-2.0`, `README.md`) | Apache-2.0, FluidAudio v0.15.1 `ASR/Qwen3/` | Keep copyright/licenses, ship `LICENSE-Apache-2.0`, state changes under 4(b), carry NOTICE content under 4(d), no trademark use under section 6 | Yes: copied and renamed with the `TranscriberQwen3` prefix; treat any later edit as a further change | `transcriber-app/NOTICE:1-11`; Swift file headers lines 1-3; `LICENSE-Apache-2.0` |
| AI Elements Swift, local package | `transcriber-app/native/ai-elements-swift/` | Apache-2.0, Copyright 2026 Skilled Transcriber contributors; adaptation of Vercel AI Elements, Copyright 2023 Vercel, Inc. (Apache-2.0) | Apache license and NOTICE retained, state changes, no endorsement or trademark use, keep Lucide notices | Yes: 1,589 of 4,545 blamed text lines after import (35%) plus package edits | `native/ai-elements-swift/LICENSE`; `NOTICE:1-15`; `licenses/AI-Elements-LICENSE`; `transcriber-app/NOTICE:13-17` |
| Lucide icons inside AI Elements Swift | `transcriber-app/native/ai-elements-swift/` sources and `upstream/lucide/` | ISC, Copyright (c) 2026 Lucide Icons and Contributors; Feather-derived artwork MIT, Copyright (c) 2013-present Cole Bemis | Keep copyright and permission notice, ship both license texts | Yes: SVG-to-SwiftUI converted artwork | `native/ai-elements-swift/NOTICE:11-15`; `licenses/Lucide-LICENSE:1-25` |
| Gemma audio evaluation port | `transcriber-app/native/sources/gemma-audio-evaluation/` (3 Swift files, `LICENSE`, `README.md`) | Apache-2.0, Copyright 2018- The Hugging Face team; port of Transformers Gemma4 reference commit `50e35cc0`; README names HuggingFace/Google 2026 | Keep license, state changes (Swift port), carry NOTICE if one exists, no trademark use; README asks to retain attribution when promoting the code | Yes: Swift port of Apache-2.0 reference; shipping native encoder | `LICENSE:1-5`; `gemma-audio-features.swift:1`; `gemma-audio-encoder.swift:2`; `README.md:21` |
| transcriber-llm vendored wrapper | `transcriber-app/native/sources/transcriber-llm/` (`llm.swift`, `generation-limit.patch`, `LICENSE`, `README.md`) | MIT, Copyright (c) 2023 eastriver; source `obra/LLM.swift` at `f1e1e11` | Keep MIT copyright and permission notice; license bundled as target resource | Yes: local wrapper with generation budget patch | `LICENSE:1-3`; `README.md`; `Package.swift:50-54` |
| WhisperKit SegmentSeeker adaptation | `transcriber-app/native/sources/native-app/whisper-preview-segment-seeker.swift` | MIT, Copyright (c) 2024 argmax, inc.; WhisperKit commit `80d96762` | Keep notice and MIT text; already in the file header | Yes: adapted alignment and token-span handling | file lines 1-19 |
| Meeting Transcriber vocabulary prompt | `transcriber-app/native/sources/native-app/meeting-vocabulary.swift` | MIT, Copyright (c) 2025 pasrom; `github.com/pasrom/meeting-transcriber` | Keep attribution and add full MIT text to `THIRD-PARTY-NOTICES`; current comment cites the license only | Yes: adapted `promptTokens` budget rule from `WhisperVocabularyPrompt.swift`; fork feature `0013` | `meeting-vocabulary.swift:50-51`; `fork/README.md:62` |
| SwiftTerm v1.99.6 (package dependency) | `Package.swift:45`; MIT text in `transcriber-app/NOTICE:19-46` | MIT, Copyright (c) 2019-2026 Miguel de Icaza and the listed xterm.js and SourceLair copyrights | Keep copyrights and permission notice; repeat in `THIRD-PARTY-NOTICES` | No local source copy; package unmodified | `transcriber-app/NOTICE:19-46`; `Package.swift:45` |
| Bundled package licenses | `resources/ZIPFoundation-LICENSE.txt`, `resources/licenses/MLX-Swift-MIT.txt`, `MLX-Swift-LM-MIT.txt`, `Swift-Transformers-Apache-2.0.txt`, `XGrammar-Apache-2.0.txt`, `XGrammar-NOTICE.txt`, `resources/fonts/OFL.txt` | ZIPFoundation MIT (Thomas Zoechling); mlx-swift MIT (ml-explore 2023); mlx-swift-lm MIT (ml-explore 2024); swift-transformers Apache-2.0; XGrammar Apache-2.0 with NOTICE (XGrammar Contributors 2024); Inter 4.1 SIL OFL 1.1 (The Inter Project Authors 2016) | Ship each license text; Apache items also ship NOTICE and any change statement; OFL keeps copyright and license with the font files | No for the packages and fonts; fonts copied unchanged | `Package.swift:62,97`; the files above; `resources/fonts/README.md` |

### Dependencies Bundled Into the App

`app/native/Package.resolved` pins 24 packages. Every pinned checkout was read on 2026-12-17; the phase 1 draft lists them all. Pins not already named in the component table:

| Dependency (identity) | Pin | License and copyright | Obligation |
|-----------------------|-----|-----------------------|------------|
| `dtln-aec-coreml` | 0.6.0-beta (`2f8fae06c12d976f1901630fd0de681783503c31`) | MIT, Copyright (c) 2026 Anthropic | Keep copyright and permission notice; checkout `LICENSE` |
| `eventsource` | 1.5.1 (`86b5096ac59ab46e66bd1f6377c604bc1dab0bc2`) | MIT, Copyright 2025 Mattt | Keep notice; checkout `LICENSE.md` |
| `fluidaudio` | 0.17.3 (`a6b826ce9a09028fc685a4b32a8927ec920c3188`) | Apache-2.0, FluidInference | Ship license and NOTICE, state changes; checkout `LICENSE`; overlaps vendored `qwen3-asr/` |
| `h` | 1.0.1 (`aa3626829160917d4378330617971977cbd78f5b`) | Apache-2.0; NOTICE credits diana ma (@tayloraswift) | Ship license and NOTICE; checkout `LICENSE`, `NOTICE` |
| `llm.swift` | revision `f1e1e11982dbc59662be191b8bed408dfb48e9df` | MIT, Copyright (c) 2023 eastriver; obra fork | Keep notice; checkout `LICENSE`; overlaps `transcriber-llm/` |
| `mlx-audio-swift` | revision `6fd938669e45412f5c35e011e7086ecd20397dbd` | MIT, Copyright (c) 2025 Prince Canuma | Keep notice; checkout `LICENSE` |
| `mlx-swift` | 0.32.3 (`19601207e9a0de51e03ee6ec0c3c5f3784275075`) | MIT, Copyright (c) 2023 ml-explore | Keep notice; checkout `LICENSE`; bundled `MLX-Swift-MIT.txt` |
| `mlx-swift-lm` | 3.32.3 (`3b339ad6e3b3f44c8121ecff5131c7fd55e075e6`) | MIT, Copyright (c) 2024 ml-explore | Keep notice; checkout `LICENSE`; bundled `MLX-Swift-LM-MIT.txt` |
| `sparkle` | 2.9.3 (`d46d456107feacc80711b21847b82b07bd9fb46e`) | MIT plus external licenses in checkout `LICENSE` (bsdiff and others) | Keep notice and external license texts; checkout `LICENSE` |
| `swift-argument-parser` | 1.7.0 (`c5d11a805e765f52ba34ec7284bd4fcd6ba68615`) | Apache-2.0, swift-argument-parser contributors | Ship license; checkout `LICENSE.txt` |
| `swift-asn1` | 1.7.3 (`3b6410f7dee09eb33cdd26260c5fd47fda19b0e2`) | Apache-2.0, Copyright 2022 The SwiftASN1 Project | Ship license and NOTICE; checkout `LICENSE.txt`, `NOTICE.txt` |
| `swift-atomics` | 1.3.0 (`b601256eab081c0f92f059e12818ac1d4f178ff7`) | Apache-2.0 with Swift Runtime Library Exception | Ship license and exception text; checkout `LICENSE.txt` |
| `swift-collections` | 1.7.4 (`844289ac455816e193f1dbbe014f3c4dbe429410`) | Apache-2.0, Swift Collections contributors | Ship license; checkout `LICENSE.txt` |
| `swift-crypto` | 4.5.2 (`da9d28d69ebe3894b18376c8f2395c2f37b8448f`) | Apache-2.0, Copyright 2019 The SwiftCrypto Project | Ship license and NOTICE; checkout `LICENSE.txt`, `NOTICE.txt` |
| `swift-huggingface` | 0.13.0 (`f0a0cb43cb1b402d2bbf6fb10d8981328c449c48`) | Apache-2.0, Hugging Face | Ship license; checkout `LICENSE` |
| `swift-jinja` | 2.5.2 (`1e4d0dc69f7ec1277131fb3853808229c5991825`) | Apache-2.0, Hugging Face | Ship license; checkout `LICENSE` |
| `swift-numerics` | 1.1.1 (`0c0290ff6b24942dadb83a929ffaaa1481df04a2`) | Apache-2.0, Swift Numerics contributors | Ship license; checkout `LICENSE.txt` |
| `swift-png` | 4.5.2 (`2d17c6c51c098628574c0383f1119892655a73a2`) | Apache-2.0 for the library; examples public domain; NOTICE credits diana ma (@tayloraswift) | Ship license and NOTICE; checkout `LICENSE`, `NOTICE` |
| `swift-syntax` | 602.0.0 (`4799286537280063c85a32f09884cfbca301b1a1`) | Apache-2.0, Swift Syntax contributors | Ship license; checkout `LICENSE.txt` |
| `swift-transformers` | 1.3.2 (`349a7ce54ccb8ebe4bc10c2022e9806f01adb7c6`) | Apache-2.0, Copyright 2022 Hugging Face SAS | Ship license; checkout `LICENSE`; bundled `Swift-Transformers-Apache-2.0.txt` |
| `swiftterm` | 1.99.6 (`2ac12e98beadedc67cd56e622285a38f369075b8`) | MIT, Copyright (c) 2019-2026 Miguel de Icaza and listed contributors | Keep notice; checkout `LICENSE`; `app/NOTICE` |
| `whisperkit` | revision `b0495d85f2e2cdc5b86ce58b0d1b814f01f2c0ca` | MIT, Copyright (c) 2024 argmax, inc.; NOTICES includes swift-transformers Apache-2.0 | Keep license and NOTICES; checkout `LICENSE`, `NOTICES` |
| `yyjson` | 0.12.0 (`8b4a38dc994a110abaec8a400615567bd996105f`) | MIT, Copyright (c) 2020 YaoYuan | Keep notice; checkout `LICENSE` |
| `zipfoundation` | 0.9.20 (`22787ffb59de99e5dc1fbfe80b19c97a904ad48d`) | MIT, Copyright (c) 2017-2025 Thomas Zoechling | Keep notice; checkout `LICENSE`; bundled `ZIPFoundation-LICENSE.txt` |

Runtime and model terms resolved on 2026-12-17:

| Component | Source and license | Obligation |
|-----------|--------------------|------------|
| LocalVQE runtime and ggml libraries | `localai-org/LocalVQE` ref `134aa7fd73d6a61dcab24c4f0c70bc49a38c0494`, Apache-2.0, Copyright 2024-2026 Richard Sherwood Palethorpe (license and Hugging Face model card both declare Apache-2.0); ggml submodule MIT | Ship Apache-2.0 license and NOTICE content; state changes if patched; verify the exact ggml checkout text in phase 6 |
| Committed LocalVQE GGUF model | `app/native/local-vqe/models/localvqe-v1.2-1.3M-f32.gguf`; LocalAI-io/LocalVQE model card declares Apache-2.0 | Keep license and attribution |
| Catalog model cards | Apple Speech is system-managed by macOS; Parakeet Unified/v2/v3/Redux CC-BY-4.0; Qwen3 ASR Apache-2.0; Whisper MIT (OpenAI Whisper); Nemotron 3.5 OpenMDW 1.1; SenseVoice Small SenseVoice model license; Cohere Transcribe Apache-2.0 per its CohereLabs card (the Core ML conversion card is absent from the local cache); Bodhan Core/Flex Indic Open Model License v1; Gemma 4 E2B/E4B Gemma 4 license (card metadata lists apache-2.0 with a Gemma 4 licence link); Granite Speech 4.1 Apache-2.0; Voxtral Mini Apache-2.0; Cotypist and cleanup Qwen 3.5 Apache-2.0, LFM 2.5 LFM 1.0 license, Gemma cleanup google/gemma-4-E2B-it Gemma 4 license; s1-mini s1-mini license | Show attribution and terms in Models and `THIRD-PARTY-NOTICES`; do not present them as MIT; the Gemma terms and Cohere conversion card stay lawyer confirmation points L6 |

### Models, Fonts and Third-Party Assets

| Component | Where it lives | License and terms | Obligations | Modified | Evidence |
|-----------|----------------|-------------------|-------------|----------|----------|
| Parakeet Redux weights (downloaded on demand) | Not in repo; attribution in `transcriber-app/NOTICE` | CC-BY-4.0: Moondream, based on NVIDIA Parakeet TDT 0.6B v3, Core ML conversion by FluidInference | Attribution, license link, state no modification | No; converted weights used without further modification | `transcriber-app/NOTICE:48-58`; `transcriber-app/README.md:249` |
| Phonon-2.5 weights (downloaded on demand) | Not in repo; `resources/licenses/Phonon-2.5-NOTICE.txt` and `Phonon-2.5-CC-BY-4.0.txt` | CC-BY-4.0 weights (Fermion Research and NVIDIA Parakeet base); conversion by Skilled Transcriber-HQ; runtime notes list MIT, BSD-3-Clause, Apache-2.0 and dynamically linked LGPL-2.1 libsndfile | Attribution, license link, conversion record; keep runtime dependency notes | No; conversion distributed as published | `resources/licenses/Phonon-2.5-NOTICE.txt:1-60`; `transcriber-app/README.md:250` |
| Google MedASR (downloaded on demand) | Terms shipped in `resources/med-asr/LICENSE.txt` and prohibited-use policy; acceptance in `med-asr-license.swift` | Google HAI-DEF Terms of Use and Prohibited Use Policy, not an open-source license | Terms acceptance before use, use restrictions, conversion record, no Google endorsement; our MIT does not replace them | No; conversion referenced as `Skilled Transcriber-HQ/medasr-coreml` | `med-asr-license.swift:1-70`; `resources/med-asr/LICENSE.txt:1-5`; `transcriber-app/docs/medasr.md:8,15-20` |
| Other catalog models (Bodhan Core/Flex, Gemma, Cohere, Qwen, Whisper, Apple Speech) | Downloaded on demand; catalog in app docs | Each model card has its own license or terms; resolved in the runtime and model terms table above | Show attribution and terms in Models and `THIRD-PARTY-NOTICES`; do not present them as MIT | Not modified; public conversions named in README | `app/README.md:203-220`; runtime and model terms table above |
| Inter font files | `resources/fonts/*.ttf` and `transcriber-app/assets/fonts/` | SIL OFL 1.1, Copyright (c) 2016 The Inter Project Authors | Ship OFL.txt and copyright with the fonts; keep files unmodified (the bundled README records hashes) | No | `resources/fonts/OFL.txt:1-12`; `resources/fonts/README.md` |
| The upstream project brand assets, website pages and screenshots | `transcriber-app/assets/` (152 screenshots plus logos and audio samples), `transcriber-app/docs/index.html`, `privacy.html`, `terms.html`, `og.png`, `favicon.png`, `icon.png`, `download/index.html`, `design-system/assets/brand/` (11 files copied from `transcriber.works/brand`) | Upstream's own materials; repo MIT code license does not grant brand or endorsement rights | Remove or replace with our own before release (`078`); do not ship upstream privacy or terms pages as ours | Yes, inherited from upstream | `transcriber-app/docs/index.html:6-22`; `transcriber-app/docs/privacy.html:6`; `transcriber-app/docs/terms.html:6,132`; `transcriber-app/design-system/README.md:443`; `transcriber-app/README.md:2,18,24,292-296` |
| Root skill assets and README upstream block | `README.md:384-410`, `assets/export-footer.txt:3` | Upstream README copied with links; our skill is MIT (`LICENSE:1-3`) | Keep factual upstream credit; remove upstream sponsor and brand badges (`README.md:403`) and old product links as `078` requires | Mixed | files above |
| Our own skill, scripts, references and fork tooling | root `SKILL.md`, `ROUTER.md`, `USER-GUIDE.md`, `references/`, `scripts/`, `assets/`, `feature-catalog/`, `manual-testing-playbook/`, `changelog/`; `transcriber-app/fork/` | MIT, Copyright (c) 2026 Michel Kerkmeester | Include our MIT notice in copies; no third-party attribution | Yes, written in this repository | `LICENSE:1-3`; originality table in section 6 |
<!-- /ANCHOR:license-inventory -->

---

<!-- ANCHOR:mit-upstream -->
## 5. WHAT MIT-FROM-UPSTREAM MEANS FOR US

The MIT license grants permission to use, copy, modify, merge, publish, distribute, sublicense and sell copies of the upstream app (`transcriber-app/LICENSE:5-13`). Its one condition is that "The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software" (`transcriber-app/LICENSE:12-13`). Because MIT allows sublicensing, we may distribute our fork under our own MIT copyright (`LICENSE:1-3`) while keeping the upstream MIT notice for the substantial portions derived from Skilled Transcriber. No copyleft obligation forces release of our source, and MIT attribution is cheap: one notice block satisfies it for all upstream-derived files.

Apache-2.0 components are different. Their own terms apply to each Apache file: keep its copyright and license, ship the Apache license text, state changes under section 4(b), carry any NOTICE content under section 4(d), and do not use upstream trademarks (section 6). An MIT-licensed project can include Apache-2.0 files when those conditions hold; the combined work carries the MIT notice plus the Apache files with their own notices.

### Planned License Layout

| Layer | Planned file | Content and rule |
|-------|--------------|------------------|
| Root license | `LICENSE` | Keep MIT with Copyright (c) 2026 Michel Kerkmeester; add an upstream notice block preserving the MIT text and Copyright (c) 2026 Pranav Hari verbatim (second block or a separate `LICENSE-UPSTREAM-MIT` referenced from it; Q4 settles which) |
| Upstream license copy | `app/LICENSE` (after `074`/`078`, the app root; today `transcriber-app/LICENSE`) | Keep the upstream MIT file byte-identical; it is the notice for substantial portions of the fork |
| Apache components in place | `app/qwen3-asr/LICENSE-Apache-2.0`; `app/ai-elements-swift/LICENSE`, `NOTICE`, `licenses/`; `resources/licenses/`; `resources/med-asr/`; `gemma-audio-evaluation/LICENSE`; `transcriber-llm/LICENSE`; `resources/fonts/OFL.txt`; `app/NOTICE` | Keep each LICENSE and NOTICE where it lives; `074` and `078` may change only the folder path lines and product-name labels in a NOTICE, never terms, copyrights or attributions; coordinate those path updates with the moving packet |
| Top-level notices | `THIRD-PARTY-NOTICES` at repository root | One file listing every component from section 4: name, version or revision, license, path or dependency, modified status, Apache 4(b) change statement, model attribution, and the full license and NOTICE text or a pointer to the bundled copy; a check script keeps it in sync with the inventory and `Package.resolved` |
| SPDX headers | Per source file | `SPDX-License-Identifier` line per file: `MIT` for our code and upstream-derived MIT files; `Apache-2.0` for vendored Apache files (`qwen3-asr/*.swift`, `ai-elements-swift` sources, `gemma-audio-evaluation/*.swift`); `ISC` or `MIT` for icon artwork files as their origin dictates; `MIT` for `transcriber-llm` wrapper with its eastriver notice kept. Place after the `MODULE:` header as the existing example shows (`fork/code-conventions.md:343-348`) or directly below the header when no provenance line exists. Keep existing license and provenance comments byte-identical. Never put a packet id, task id or spec path in a code comment; SPDX is a standard identifier, not a tracking pointer. Update `convention_check.py` and its fixtures when the header gains an SPDX line, and rerun `logic_diff.py` to prove no logic changed |

SPDX identifiers describe the license of each file, not a claim that the expression is new. Upstream-derived MIT files stay MIT with the upstream notice reachable from the root `LICENSE`; Apache files stay Apache-2.0. The About screen (phase 3) and `THIRD-PARTY-NOTICES` are the user-facing and distribution surfaces of this same layout. The layout items above were applied on 2026-12-17 at the operator's request (section 15); the lawyer confirmation list L1-L12 and T062 stay parked.
<!-- /ANCHOR:mit-upstream -->

---

<!-- ANCHOR:originality -->
## 6. UNIQUELY OURS: DERIVATIVE WORKS AND ORIGINALITY

### Plain Terms, Not Legal Advice

- Copyright protects the expression of code, not the idea, behavior or function. Copying or adapting a file and then renaming, reformatting, rewording or tweaking its logic creates a derivative work. The original author's copyright remains in the original expression, so small tweaks do not remove their claim.
- Only code written fresh, without copying protected expression, is solely ours. Reimplementing a function from its specification or behavior can be fresh if the expression is independent; copying structure, comments, names or line-by-line logic from the original is not fresh.
- For MIT upstream code this distinction matters little in practice. Keeping one attribution notice satisfies MIT, and the whole tree can ship under MIT whether a file is mostly upstream or mostly ours.
- For Apache-2.0 vendored code the practical choices are: (a) keep it under Apache-2.0, which is compatible with an MIT project when license, NOTICE and change statements are kept; (b) replace it with our own fresh implementation; or (c) replace the vendored copy with a dependency, for example FluidAudio as a Swift package at `0.17.3` already pinned in `Package.swift:31`, so the dependency relationship and license travel with the package rather than our source tree.
- Apache-2.0 includes an express patent grant and a patent retaliation clause; MIT does not. That is a reason to keep Apache files under Apache terms unless replacing them completely.

### Measured Method and Caveats

Line counts come from `git blame --line-porcelain` on 1,771 tracked text files (`.swift`, `.sh`, `.py`, `.m`, `.h`, `.c`, `.md`, `.txt`, `.json`, `.html`, `.tsv`, `.yml`, excluding `specs/` and binary assets) on 2026-12-14. Lines attributed to commits reachable from `fad49d6` are counted as import (upstream `v0.8.6` plus the fork's 16 early patches baked into that import); lines from later commits are counted as post-import fork work. The import baseline includes 16 fork patches with about 6,827 added and 227 deleted lines, so the fork share of imported files is understated. `transcriber-app/fork/conversion/fork-delta.txt` lists 96 `only-new` files and 129 changed upstream paths: 11 new in `transcriber-core`, 4 in `transcriber-cli`, 32 in `transcriber-native-app`, 49 in `transcriber-native-app` tests, and none in the other targets.

### Originality Estimate by Area

| Area | Files | Blamed lines | Pre-import or import | Post-import | Post-import share | Class |
|------|-------|--------------|----------------------|-------------|-------------------|-------|
| Root skill, scripts, references and root docs | 89 | 10,152 | 7,018 | 3,134 | 31% | MOSTLY OURS (all pre-import commits are our own earlier skill work, so 100% ours) |
| `transcriber-app/fork/` tooling and docs | 30 | 16,637 | 117 | 16,520 | 99% | MOSTLY OURS |
| App feature catalog, manual-testing playbook, changelog | 546 | 52,359 | 0 | 52,359 | 100% | MOSTLY OURS |
| `transcriber-native-app` sources | 431 | 169,059 | 133,264 | 35,795 | 21% | MOSTLY UPSTREAM (79% import; 32 new files and early patches raise fork share) |
| `transcriber-core` sources | 89 | 27,945 | 20,478 | 7,467 | 27% | MOSTLY UPSTREAM (73% import; 11 new files and early patches raise fork share) |
| `transcriber-cli` sources | 11 | 7,128 | 2,953 | 4,175 | 59% | MIXED |
| `transcriber-native-app-shell` | 13 | 430 | 224 | 206 | 48% | MIXED |
| `audio-graph-exception-bridge` and `local-vqe-bridge` | 6 | 613 | 412 | 201 | 33% | MIXED |
| `gemma-audio-evaluation` | 4 | 546 | 546 | 0 | 0% | MOSTLY UPSTREAM (Apache-2.0 HF port) |
| `transcriber-llm` | 2 | 2,266 | 2,266 | 0 | 0% | MOSTLY UPSTREAM (MIT eastriver and obra LLM.swift wrapper) |
| App tests | 389 | 148,726 | 96,674 | 52,052 | 35% | MIXED (49 new files) |
| `ai-elements-swift` package | 33 | 4,545 | 2,956 | 1,589 | 35% | MIXED (the upstream project package under Apache-2.0) |
| App `scripts/` | 62 | 9,594 | 8,930 | 664 | 7% | MOSTLY UPSTREAM |
| `design-system` | 16 | 2,892 | 1,679 | 1,213 | 42% | MIXED |
| App `docs/` | 58 | 9,111 | 9,016 | 95 | 1% | MOSTLY UPSTREAM (`072` moves or deletes much of it) |
| App root docs (`README`, `AGENTS`, `ARCHITECTURE`, etc.) | 7 | 2,756 | 2,432 | 324 | 12% | MOSTLY UPSTREAM |
| `cotypist-input-method` | 3 | 510 | 434 | 76 | 15% | MOSTLY UPSTREAM |
| `xcode` and native manifests | 3 | 420 | 195 | 225 | 54% | MIXED |
| Binary assets (screenshots, logos, fonts, audio, app icon) | 191 under `transcriber-app/assets/` plus docs images and 11 brand files | not line-blamed | inherited from upstream unless replaced | not measured | not measured | MOSTLY UPSTREAM; remove or replace upstream branding in `078`, keep only licensed fonts and own artwork |

**Class counts (nineteen measured areas)**: 3 MOSTLY OURS, 8 MIXED (including the combined bridges and combined xcode/manifest rows), 8 MOSTLY UPSTREAM. In file terms the three MOSTLY OURS areas hold 665 of 1,771 blamed text files; MIXED holds 542; MOSTLY UPSTREAM holds 564. The largest code mass, `transcriber-native-app` and `transcriber-core`, remains MOSTLY UPSTREAM even before the early-patch caveat; most visibly original fork work sits in new files, the root skill, fork tooling, catalogs and the post-import UI and CLI changes.
<!-- /ANCHOR:originality -->

---

<!-- ANCHOR:rewrites -->
## 7. REWRITE CANDIDATES

Ranked by value over effort. Value combines license clarity with product improvement; effort is engineering effort plus regression risk. Ties to planned work decide the order, because a rewrite inside work already scheduled is nearly free.

| Rank | Candidate | Area and paths | Why it improves the product and ownership | Effort | Tied to | Verdict |
|------|-----------|----------------|------------------------------------------|--------|---------|---------|
| 1 | Fresh independent release pipeline | `transcriber-app/scripts/release.sh`, `release-preprod.sh`, `release-alpha.sh`, `build_native_app.sh`, `verify_update_flow.sh`, appcast helpers (93% upstream lines) | Replaces hardcoded upstream sign identity, repo `the upstream project`, download URL and `transcriber-hq.github.io` feed with our identity and feed; makes the release code fresh ours; required for any public release | Medium | `078`, phase 6 | Do first in phase 5; it is needed regardless of licensing |
| 2 | Replace vendored FluidAudio Qwen3 ASR with the Swift package plus a thin own adapter | `sources/transcriber-core/qwen3-asr/` (6 Swift files) to `Package.swift:31` FluidAudio `0.17.3` | Removes 6 vendored Apache-2.0 files and duplicate origin; upstream package fixes flow in; our adapter stays small and fresh | Medium, parity tests on streaming and models | Q1, phase 5 | Do if parity tests pass; otherwise keep vendored with license, NOTICE and change statement |
| 3 | Continue the Raycast redesign as fresh first-party UI components | `sources/native-app` views and the shared list, row, chip and control components | Replaces most-upstream UI screens with our own design language while raising originality; product benefit already requested | Medium to high, screen by screen | `040`-`059`, `061`, `062`-`071` | Rewrite only screens already scheduled for restyle; do not bulk-rewrite untouched screens |
| 4 | First-party chat and Markdown presentation layer | `native/ai-elements-swift` and its use in meeting chat, notes and transcript bubbles | Replaces the Apache-2.0 adapted package with fresh SwiftUI primitives shaped for our chat popover (`070`) and transcript (`063`); or keep the package as an external dependency if time is short | Medium to high | `061`, `063`, `070` | Conditional on `061`/`070` scope; keeping the package with notices is acceptable |
| 5 | Fresh About and acknowledgements screen with license viewer | `sources/native-app/about-view.swift` lines 14-15 and 148-172; new acknowledgements model | Small fresh file, removes upstream GitHub and donate links, shows our MIT plus upstream MIT plus every third-party notice from `THIRD-PARTY-NOTICES`, improves user trust and compliance | Small | `078`, phase 3 | Do in phase 3; highest value per hour |

### Where a Rewrite Is Not Worth It

- `transcriber-core` wholesale (recording, transcription, database, chat retrieval): mostly upstream and MIT, huge regression surface, and one attribution notice satisfies MIT.
- App tests and scripts other than the release pipeline: MIT attribution is cheap; rewriting tests adds risk without product value.
- Untouched upstream screens (Onboarding, Feedback capture, Time Turner, Quill, auxiliary windows) unless a later feature or `078` touches them anyway.
- `transcriber-llm`: MIT, a small wrapper with a documented patch; contributing the patch to the upstream dependency or keeping the notice is cheaper than a rewrite.
- `gemma-audio-evaluation`: an Apache-2.0 port of a published reference algorithm; a fresh port from the same spec still risks derivative status and regression, so keep the license and attribution.
- App `docs/` and upstream website pages: replace or delete for trademark and accuracy reasons in `072`/`078`, not for originality.
- Root skill, references and fork tooling are already ours; no rewrite needed.
<!-- /ANCHOR:rewrites -->

---

<!-- ANCHOR:release-checklist -->
## 8. PUBLIC RELEASE CHECKLIST

The repository is already public (section 2); this checklist keeps it release-ready and governs any tagged DMG or public announcement after `078`.

### Privacy and History Scan

- No meeting content, real names, email addresses, API keys, tokens or local paths in the tree or its history. The earlier scan covered only 755 files under `specs/system/` (`specs/system/privacy-scan.md`), not the rest of the tree or git history.
- Packet `080-public-history-privacy-scan` owns the detailed read-only full-history scan, the run-time `transcriber-cli` blocklist and the decision options. This checklist and phase 4 consume its report and decision.
- Known history items to inspect: commit `aa87809` replaced colleague names in tracked files, so earlier commits may still hold them; commit `fad49d6` imported upstream `.github/` files and 152 screenshots plus sample audio files that were later removed from the tree; screenshots under `app/assets/screenshots` and `app/docs/screenshots` must show invented fixtures only.
- Decide whether history needs rewriting before release (Q2 and 080 Q6). Because the repo has been public since 2026-12-02, rewriting does not unpublish clones. If the scan finds a live secret, rotate it first; if it finds personal data, rewrite with `git filter-repo` or start a clean public repository under the new name. Record the scan report and decision in packet 080, like `specs/system/privacy-scan.md`.

### Trademarks and Branding

- No "Skilled Transcriber" name, icon, wordmark, screenshot, domain or upstream branding in our app, docs or releases after `078`: remove or replace `app/assets/Skilled Transcriber*`, `design-system/assets/brand/` (11 files from `transcriber.works/brand`), the 152 screenshots where they show upstream brand, `app/docs/index.html`, `privacy.html`, `terms.html`, `og.png`, `favicon.png`, `icon.png`, `download/index.html`, and the sponsor links in `README.md` lines 384-410 and `app/README.md`.
- Keep only factual attribution to the upstream project ("Based on Skilled Transcriber, MIT, Copyright (c) 2026 Pranav Hari") and third-party licenses; do not imply endorsement by upstream, Vercel, FluidInference, Google, Hugging Face or model authors. The licenses grant no trademark rights (Apache section 6; MIT has no trademark grant).
- Do not ship upstream's privacy policy or terms of service as ours; write our own or link them as upstream reference only.

### README Credits Upstream

- After `078`, the root and app README credit the upstream project with its repository URL, MIT license and copyright, and explain that this is a modified fork with our changes.
- Point readers to `LICENSE` and `THIRD-PARTY-NOTICES`, list the Skilled Transcriber features, and remove upstream sponsor badges and "Buy Me A Coffee" links. Keep upstream credits in `app/README.md` history only where factual, not as the product's front page.

### Community Files

- Add root `CONTRIBUTING.md` (adapted from `app/CONTRIBUTING.md`, without upstream maintainer paths or identities), keep the DCO sign-off requirement and AI-assistance disclosure (`app/CONTRIBUTING.md:191-244`, `app/DCO`), and state that contributions are under our MIT license.
- Add `CODE_OF_CONDUCT.md` (Contributor Covenant or similar) and `SECURITY.md` with a private vulnerability reporting route (GitHub security advisories or an address the operator chooses; no personal email in the repo without consent). Neither file exists today.
- Keep issue and PR templates current; `transcriber-app/.github` was removed with the upstream import (`UPSTREAM.json:10-33`).

### Releases, Signing, Notarization and Update Feed

- Before any tagged release, replace upstream identity in the pipeline: sign identity `Developer ID Application: Pranav Hari Guruvayurappan (58W55QJ567)` in `release.sh:69` and `release-preprod.sh:58`, notary profile name, `DOWNLOAD_URL` `github.com/the upstream project/releases` in `release.sh:178`, `gh --repo the upstream project` in `release.sh:251,263,326`, feed `https://transcriber-hq.github.io/Skilled Transcriber/appcast.xml` in `build_native_app.sh:30` and `verify_update_flow.sh:15`, the hardcoded upstream Sparkle public key `SPARKLE_EDKEY` in `build_native_app.sh:31` (generate our own key pair), bundle ID `com.skilled.transcriber.*`, CloudKit container `iCloud.com.transcriberhq.transcriber`, homebrew cask and `docs/appcast*.xml`.
- Choose our own Apple Developer team and certificate, notarization credentials (`xcrun notarytool store-credentials`), GitHub repository and release asset URLs, and Sparkle feed host (GitHub Pages or own domain). Sign, notarize and staple the app before the DMG as `RELEASE_CHECKLIST.md` requires, and rerun `verify_update_flow.sh` against the new feed.
- Decide what the first public release includes after `074`/`078` and whether it is a fresh repository or a release from this one; keep the rollback path for any release metadata change.

### About Screen License Display

- The About screen now shows the app MIT license, the upstream MIT credit, a grouped Acknowledgements list and the notices sheet with sentence-case titles "All notices", "Third-party notices", "Skilled Transcriber license" and "The upstream project license". "View notices" opens the sheet at the top and "View terms" opens it at the model terms. The About list uses the group headings "Vendored and adapted source", "Swift packages", "Models" and "Fonts and assets", leaves out the two entries the Licenses card shows, draws Swift packages on one line and keeps the full detail in the sheet, with every other entry listed on About. It should keep the app license (MIT plus upstream MIT notice), the complete Acknowledgements list sourced from `THIRD-PARTY-NOTICES`, the notices sheet, the model terms entry points (MedASR acceptance, Phonon and Parakeet attribution) and our repository link. This answer is revised by the UI review fixes, 2026-12-17.

### CI

- Today CI only runs Python conversion-tool tests (`.github/workflows/conversion-tools.yml`; `.github/workflows/README.md:16-18`); no app build or test CI exists, and `076` retires the conversion tooling and its workflow.
- Plan CI after `076`: macOS workflow that runs the app test shards (`scripts/run_ci_test_shard.sh` and the gate), shell and Python checks, a license check (every tracked source has SPDX, `THIRD-PARTY-NOTICES` matches the inventory and `Package.resolved`, all bundled license files exist), `gitleaks` secret scan, and doc link and catalog checkers. Decide hosted runner cost or self-hosted runner in Q7.
<!-- /ANCHOR:release-checklist -->

---

<!-- ANCHOR:phases -->
## 9. PHASED PLAN

Owner for every phase is DeepSeek. Phases 0 to 4 are planning and preparation and can land before the identity work; phase 5 is optional and ordered; phase 6 waits for `074` and `078`.

| Phase | Name | Concrete output | First task |
|-------|------|-----------------|------------|
| 0 | Inventory and visibility check | Recorded visibility, tracked-file count, package pin list, verified license text for each dependency and model | T001 verify `gh repo view ... --json visibility` and remote; T002 read every `Package.resolved` checkout license and complete UNKNOWN rows |
| 1 | License layout and `THIRD-PARTY-NOTICES` | Root LICENSE with upstream notice, retained package licenses and NOTICEs, one top-level `THIRD-PARTY-NOTICES`, README credit | T010 draft notice file from the section 4 inventory; T011 add upstream MIT notice block to root LICENSE and a check script |
| 2 | SPDX headers | Per-file SPDX identifiers with comment-hygiene compliance and updated convention checker | T020 script the header pass in a scratch copy; T021 update `convention_check.py` and prove logic unchanged |
| 3 | About-screen acknowledgements | Fresh About view showing app MIT, upstream MIT and all third-party acknowledgements with full notices | T030 build acknowledgements model from `THIRD-PARTY-NOTICES`; T031 replace upstream links and render check |
| 4 | Privacy history scan | 080 owns the detailed read-only gitleaks and blocklist report over tree and full history and the decision on history rewrite; this packet consumes its report | T040 follow 080's secret scan; T041 follow 080's blocklist scan; T042 record 080's decision |
| 5 | Optional rewrites, ordered | Release pipeline first, then FluidAudio replacement, then UI/components/About as scoped | T050 rewrite release pipeline; T051 FluidAudio package pilot with parity tests |
| 6 | Public release after `078` and 080's decision | Updated identity, signing, notarization, feed, CI, tagged release and verification | T060 replace upstream identity constants and Sparkle key; T061 run release verification and record evidence |

### Phase 0: Inventory and visibility check

Confirm visibility, remote and current name; re-measure the tree baseline (3,007 tracked files, 189 commits and 24 package pins on 2026-12-17; the 2026-12-14 baseline was 2,880 files and 153 commits with 27 pins); enumerate every in-tree license/NOTICE file; read license texts from pinned checkouts and fill every UNKNOWN inventory row; record source licenses for every downloaded model. Do not edit any license file.

### Phase 1: License layout and `THIRD-PARTY-NOTICES`

After operator approval and coordinated with `074` (paths, `transcriber-app/` to `app/`) and `078` (Skilled Transcriber name, sponsor and brand removal): keep our MIT root LICENSE and add the upstream MIT notice block; keep all package-local Apache licenses, NOTICE files and the upstream MIT copy under `app/`; create the single top-level `THIRD-PARTY-NOTICES` with full texts or pointers and change statements for Apache files; add a check script; update README credits. No license term may be removed or weakened.

### Phase 2: SPDX headers

Add SPDX lines to tracked source files per the mapping in section 5; preserve existing provenance comments byte-identical; place the line after the MODULE header as `fork/code-conventions.md:343-348` shows; update `convention_check.py` and its tests; run `logic_diff.py` to prove zero logic changes; never put packet or task ids in comments. Exclude vendored files whose license comment already states terms if adding SPDX would alter a required notice? No: SPDX is additive and safe, but verify with the convention checker and keep required notices untouched.

### Phase 3: About-screen acknowledgements

Build one acknowledgements source from `THIRD-PARTY-NOTICES`; draw app MIT plus upstream MIT credit plus every third-party component, with app license and notices viewable; remove upstream GitHub and donate links as part of `078`; add or update the about-screen test and screenshot render; show MedASR acceptance and model attributions where they already live.

### Phase 4: Privacy history scan

Packet `080-public-history-privacy-scan` owns the detailed read-only scan: gitleaks or trufflehog over all refs and the tree; the run-time `transcriber-cli` blocklist in temp files outside the repo; tracked files, full history, commit messages, binary screenshots and audio; every hit triaged; and the operator decision among accept, rewrite or fresh repository (080 Q6). Rotate any live credential first; record the sanitized report with counts and commit ids in 080. This packet's phase 4 consumes that report and decision.

### Phase 5: Optional rewrites, ordered

Execute the ranked candidates as separate small changes inside their tied packets: release pipeline fresh, FluidAudio dependency pilot behind parity tests, fresh components only for screens already scheduled, chat primitives if `061`/`070` scope allows, About view in phase 3. Stop any rewrite whose value is only license comfort for MIT code; record that decision.

### Phase 6: Public release after `078`

Confirm `074`, `076`, `078`, phases 1 to 4 and the release pipeline are done; replace upstream identity constants, Sparkle key/feed, bundle ID and release URLs; run CI including license and secret checks; build, sign, notarize, staple, verify update flow; tag the release and publish notes with upstream credit and license links; keep rollback evidence.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:requirements -->
## 10. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | The packet states the premise correction with file:line evidence that the upstream project is MIT, the Apache-2.0 parts are vendored third-party code, the root license is our MIT, and the repository is already PUBLIC |
| REQ-002 | The license inventory lists every in-tree, vendored, bundled, font, asset and model component with path, license, obligations (notice, license text, Apache 4(b) change statement, Apache 4(d) NOTICE, no trademark), modification status and evidence; remaining unknowns are named as phase 0 tasks |
| REQ-003 | The MIT-from-upstream plan covers root LICENSE with our MIT and upstream notice, retained Apache LICENSE and NOTICE files, one top-level `THIRD-PARTY-NOTICES`, and per-file SPDX headers under the no-packet-id comment rule |
| REQ-004 | The originality analysis explains derivative works in plain terms, states that tweaks do not remove upstream copyright, and estimates each major source area from git history (import commit `fad49d6` and later fork commits) classified MOSTLY OURS, MIXED or MOSTLY UPSTREAM |
| REQ-005 | Rewrite candidates are ranked by value over effort and tied to the Raycast redesign, `061`, `064` to `071` and `078`, with areas where a rewrite is not worth it named |
| REQ-006 | The public release checklist covers privacy/history scan, trademarks, README upstream credit, CONTRIBUTING/code of conduct/SECURITY.md, releases/signing/notarization/update feed, About-screen license display and CI |
| REQ-007 | The phased plan 0 to 6 has owner DeepSeek and concrete first tasks; open questions include vendored FluidAudio versus dependency and the lawyer confirmation list; the packet states it is engineering planning, not legal advice |
| REQ-008 | This packet does not edit `app/LICENSE`, any third-party license file or `DCO`, and no meeting-notes, local-settings.json, config.json or Skilled Transcriber app data is read; the root `LICENSE` upstream block, root `THIRD-PARTY-NOTICES`, `app/NOTICE` path labels, SPDX headers and `spdx-missing` rule were applied on 2026-12-17 at the operator's request while the lawyer review L1-L12 and T062 stay parked in section 15 |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-009 | Validation with `validate.sh <folder> --strict` prints `RESULT: PASSED` after metadata repair, and every document agrees on counts, classes and paths |
| REQ-010 | The inventory, blame table, class counts and rewrite ranking can be re-run from the recorded commands on the live tree |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 11. SUCCESS CRITERIA

- **SC-001**: A reader sees the corrected premise with four evidence points: upstream MIT, vendored Apache-2.0, our root MIT, repository already PUBLIC.
- **SC-002**: Every license, notice, font, model and package pin is either in the inventory with obligations and modification status or explicitly carried by a phase 0 task.
- **SC-003**: The layout names each LICENSE, NOTICE, `THIRD-PARTY-NOTICES` and SPDX rule, and the approved 2026-12-17 pass applied them without removing any license term.
- **SC-004**: The originality table classifies nineteen areas with line counts and states the class counts: 3 MOSTLY OURS, 8 MIXED, 8 MOSTLY UPSTREAM.
- **SC-005**: Five ranked rewrite candidates and a not-worth-it list are tied to planned packets.
- **SC-006**: The release checklist names the observed upstream identity constants, the missing community files, the About gaps, the already-public history risk and the current CI gap.
- **SC-007**: Phases 0 to 6 name owner DeepSeek, concrete first tasks, open questions Q1 to Q8 and a lawyer confirmation list, with the not-legal-advice disclaimer.
- **SC-008**: `validate.sh <folder> --strict` prints `RESULT: PASSED` and only the seven packet files were added.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 12. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | Repository is already public since 2026-12-02 while the full-tree and history privacy scan has not run | Names, emails, keys or upstream files may already be visible | Packet 080 runs the scan early; rotate live secrets immediately; decide history rewrite or fresh repository (Q2 and 080 Q6); document hits |
| Risk | Treating tweaked upstream code as uniquely ours | Inaccurate ownership claim and license risk | State derivative-work rule plainly; keep MIT notices; classify areas honestly; only fresh code is solely ours |
| Risk | Removing or narrowing a NOTICE or LICENSE line during `074` or `078` | Apache-2.0 and MIT violation | Keep license terms and attributions byte-identical; only path lines or product labels change; license file diff check in phase 1 |
| Risk | Upstream sign identity, repo, download URL, Sparkle key and feed still hardcoded in scripts | Public release signed or published under upstream identity, or update fails | Rewrite release pipeline in phase 5 and replace identity constants before phase 6; verify update flow and signatures |
| Risk | Upstream brand assets, website pages, screenshots, donate links and brand SVGs remain | Trademark and false-attribution risk; upstream privacy/terms pages presented as ours | Remove or replace in `078`; list of paths in section 8; factual credit only |
| Risk | Downloaded models and LocalVQE/ggml runtime lack license evidence | Ship unlicensed binaries or missing model terms | Phase 0 reads every pin and model card; keep MedASR acceptance, CC-BY-4.0 notices and runtime notes; THIRD-PARTY-NOTICES covers them |
| Risk | Vendored FluidAudio Qwen3 ASR and the FluidAudio package both exist | Duplicate and divergent Apache code with unclear change history | Q1 decides keep-vendored with 4(b) statement or replace with package plus thin adapter |
| Risk | History rewrite after public exposure | Breaks clones and does not retract copies | Prefer rotation for secrets; decide with operator in Q2; record rationale |
| Dependency | `078-fork-rebrand-and-sponsor-removal` | Owns the Skilled Transcriber name, sponsor and brand removal and the `app/` folder rename with 074; phase 6 waits for it | Keep license attribution intact inside `078`; audit outputs in phase 1 |
| Dependency | `074-flatten-app-layout` | Moves paths named in LICENSE/NOTICE files and `THIRD-PARTY-NOTICES` pointers to `app/` | Update path lines only; run license check after move |
| Dependency | `080-public-history-privacy-scan` | Owns the full-history scan report and the decision among accept, rewrite or fresh repository | Phase 4 consumes its report; phase 6 waits for the chosen option |
| Dependency | `076-retire-upstream-repin` | Deletes `fork/` merge tools and conversion workflow; fork tooling is MOSTLY OURS | No conflict with license layout; retire before phase 6 |
| Dependency | `061`, `064` to `071`, Raycast redesign | Rewrite candidates 3 and 4 depend on their scope | Tie each rewrite to its scheduled packet; do not bulk rewrite untouched screens |
| Dependency | Operator, Apple Developer account, Sparkle key and lawyer review | Release identity, signing, feed and legal confirmation need operator decisions | Record decisions in Q1 to Q8 and section 13 before phase 6 |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 13. OPEN QUESTIONS

| ID | Question | Why it matters | Proposed default |
|----|----------|----------------|------------------|
| Q1 | Does the bundled FluidAudio Qwen3 ASR code stay vendored or become a dependency on the FluidAudio Swift package (already pinned at 0.17.3)? | Decides six Apache files, change statements and duplicate maintenance | Replace with the package plus a thin adapter if streaming/model parity tests pass; otherwise keep vendored with Apache license, NOTICE and change statement; default taken under the overnight directive, 2026-12-16 |
| Q2 | Does git history need rewriting for privacy, or is rotation plus a clean report enough? | The repo has been PUBLIC since 2026-12-02; rewriting does not retract clones | Packet 080 runs the read-only scan first and recommends a fresh public repository from the clean tree under Skilled Transcriber; rotate any secret first; the operator decides in 080 Q6; default taken under the overnight directive, 2026-12-16 |
| Q3 | What does the app's About screen show for licensing? | Users and distributors see one place. It must not imply the whole binary is MIT-only | Show our MIT license plus the upstream MIT notice, a complete third-party acknowledgements list from `THIRD-PARTY-NOTICES` with full notices viewable, and model terms entry points. The About page groups the acknowledgements, leaves out the two entries the Licenses card shows and draws Swift packages on one line, with the complete list in the notices sheet and sentence-case sheet titles. Default taken under the overnight directive, 2026-12-16, revised by the UI review fixes, 2026-12-17 |
| Q4 | Root LICENSE as one file with second upstream notice block, or separate upstream license file? | Affects GitHub license detection and readability | Keep root LICENSE MIT with our copyright and append a clearly labeled upstream MIT notice block verbatim; keep `app/LICENSE` (today `transcriber-app/LICENSE`) as the unchanged upstream copy and reference both in `THIRD-PARTY-NOTICES`; default taken under the overnight directive, 2026-12-16 |
| Q5 | Do we relicense our fork under our MIT and put SPDX MIT on upstream-derived files? | MIT allows sublicensing if the upstream notice travels in substantial copies | Yes, with our root MIT and upstream notice block; Apache-2.0 files stay Apache-2.0; default taken under the overnight directive, 2026-12-16 |
| Q6 | Does SPDX go on every tracked source file and how do we handle the comment rule? | A convention change touches 1,000+ files and the convention checker | Add SPDX lines in phase 2 as a logic-free pass after `074`/`078` settle paths; place after MODULE header per `code-conventions.md:343-348`; no packet or task ids in comments; default taken under the overnight directive, 2026-12-16 |
| Q7 | Which CI runner and budget for app tests and license/secret checks after `076`? | macOS runners cost money or need a self-hosted Mac | Start with a lightweight macOS job for shards and static checks; add hosted runner only if the operator approves the cost; default taken under the overnight directive, 2026-12-16 |
| Q8 | Do we release a new tagged DMG from a fresh repository or from this repository after `078`? | Affects repository history, release URL, Sparkle feed, Homebrew cask and stars/links | Prefer the fresh public repository under Skilled Transcriber recommended by 080 after `078` and `074`; record the decision with the release URL in phase 6; default taken under the overnight directive, 2026-12-16 |

### Points a Lawyer Should Confirm

This is engineering planning, not legal advice. The operator should have a qualified open-source or intellectual-property lawyer confirm at least:

| ID | Point to confirm |
|----|------------------|
| L1 | Whether the root MIT license plus appended upstream MIT notice block, kept package licenses and `THIRD-PARTY-NOTICES` satisfy MIT and Apache-2.0 for a combined MIT-labeled fork |
| L2 | Whether relicensing upstream-derived MIT files under our MIT with the upstream notice preserved is correctly described and labeled |
| L3 | Whether the Apache-2.0 section 4(b) change statements for `qwen3-asr` (rename and any edits), `ai-elements-swift` (adaptation plus fork edits) and `gemma-audio-evaluation` (Swift port) are sufficient |
| L4 | Whether the retained NOTICE files and top-level notices satisfy Apache-2.0 section 4(d), including package-local NOTICE copies inside app resources |
| L5 | Whether any use of the Skilled Transcriber name, icon, domain or screenshot before `078` removal is only nominative attribution and what wording avoids implied endorsement |
| L6 | Whether the model weight terms (CC-BY-4.0 Parakeet Redux and Phonon-2.5, Google MedASR HAI-DEF terms, Gemma and other catalog models) permit redistribution and attribution as planned, and whether the MedASR acceptance flow is sufficient |
| L7 | Whether distributing LocalVQE, ggml, FluidAudio packages and other SPM frameworks requires additional notices, source offers or exception texts (including LGPL-2.1 libsndfile notes in the Phonon notice) |
| L8 | Whether MIT and Apache-2.0 notices cover the app bundle, CLI, Swift packages and DMG distribution equally |
| L9 | Whether our contribution terms (DCO sign-off, inbound MIT, AI-assistance disclosure) and a code of conduct are appropriate |
| L10 | Whether any history rewrite is needed for personal data, and what obligations apply to data already public since 2026-12-02 |
| L11 | Whether the copied upstream website pages, privacy policy and terms of service may be reused or must be replaced with our own text |
| L12 | Whether any patent or trademark filing, license compatibility statement or NOTICE wording needs adjustment before the first tagged public release |
<!-- /ANCHOR:questions -->

---

<!-- ANCHOR:context -->
## 14. CONTEXT

Read on 2026-12-14 at planning time, updated to the live flattened tree on 2026-12-17. The overnight implementation pass changes app sources, tests, catalog, playbook, changelog, scripts and CI; the operator approved on 2026-12-17 and the worker applied the root license, notice and SPDX edits recorded in section 15.

| Source | What it establishes |
|--------|---------------------|
| `LICENSE:1-45` | Root MIT, Copyright (c) 2026 Michel Kerkmeester, with the verbatim upstream MIT notice block appended on 2026-12-17 |
| `app/LICENSE:1-13` | Upstream MIT, Copyright (c) 2026 Pranav Hari; notice condition |
| `app/fork/README.md` and `references/upstream-ideas.md` | Upstream base repository, tag `v0.8.6`, commit `ecc2af26` (`UPSTREAM.json` was deleted by `076`) |
| `app/NOTICE:1-58` | FluidAudio Qwen3, AI Elements Swift, SwiftTerm, Parakeet Redux notices; paths and labels updated to the Skilled Transcriber and `app/` layout on 2026-12-17 with terms, copyrights and attributions unchanged |
| `app/ai-elements-swift/NOTICE:1-15`, `licenses/` | Vercel AI Elements, Lucide ISC, Feather MIT, revisions |
| `app/native/sources/gemma-audio-evaluation/LICENSE`, `README.md:21` | Hugging Face Apache-2.0 source and port |
| `app/native/sources/transcriber-core/qwen3-asr/` | Six vendored FluidAudio Swift files and Apache license |
| `app/native/sources/transcriber-llm/` | MIT LLM.swift wrapper and patch |
| `app/native/sources/native-app/about-view.swift` and `about-acknowledgements.swift` | Current About links, licence documents, acknowledgements and notices sheet |
| `app/native/Package.swift`, `Package.resolved` | 24 package pins, bundled license resources and dependency wiring |
| `app/scripts/release.sh`, `release-preprod.sh`, `build_native_app.sh`, `verify_update_flow.sh` | Upstream identity, signing, download URL, Sparkle key and feed constants |
| `app/docs/index.html`, `privacy.html`, `terms.html`, `app/design-system/README.md:443` | Upstream website pages and brand assets copied into the tree |
| `.github/workflows/README.md`, `doc-checks.yml`, `conversion-tools.yml` | CI runs conversion checker tests, the convention checker, the license check and shell syntax; no macOS app job |
| `specs/system/privacy-scan.md` | Prior scan covered only `specs/system/` (755 files) and gives the blocklist method to reuse |
| Git history `fad49d6` (2026-12-04) and later commits | Import baseline plus 16 early patches; 189 commits total, 181 after import on 2026-12-17 (3,007 tracked files, 1,952 under `app/`) |
| `app/fork/conversion/` | Surviving checkers; `fork-delta.txt` retired by `076`, section 6 blame counts remain the 2026-12-14 measurement |
| Sibling packet `071-models-list-row-fields` | Shape of the seven packet documents copied here |
| Related packets `061`, `063`, `064` to `071`, `074`, `076`, `078`, `080` | Rewrites, path and identity changes and the history privacy scan this plan coordinates with |
<!-- /ANCHOR:context -->

---

<!-- ANCHOR:parked -->
## Parked for the operator

On 2026-12-17 the operator approved doing the three licence-layout items now, and the worker applied them: root `THIRD-PARTY-NOTICES` (T010), the root `LICENSE` upstream block and check-script assertions (T011), the `app/NOTICE` path and product-label edits (T013), the per-file SPDX identifiers (T020, T021) and the `spdx-missing` convention rule (T022). Commits: `docs(app): add the upstream notice and complete the third-party notices` (`b074d23`), `chore(app): add SPDX licence identifiers to the source files` (`0ccf614`) and `docs(app): repoint the feature catalog anchors after the SPDX lines` (`e6d14270`).

What stays parked: the lawyer confirmation list L1 to L12 in section 13 and the tagged release T062 in phase 6. No lawyer review is complete, no release is tagged or published, and no release notes exist yet.

### Applied on 2026-12-17

| Finding | Item | Applied change and evidence |
|---------|------|-----------------------------|
| P1 | Root `THIRD-PARTY-NOTICES` missing (T010) and About `noticeIntro` pointing at it | Created the complete root `THIRD-PARTY-NOTICES` from the section 4 inventory and all 24 `Package.resolved` pins, with the pinned license and notice texts, pointers for bundled copies and an appendix of verbatim package texts; no DRAFT label remains. The Cohere, Gemma and MedASR terms are stated factually with pointers and stay with lawyer confirmation point L6. Evidence: `b074d23`; `bash scripts/check_licenses.sh` prints `pins=24`, `notices_source=root`, `notices=complete`, `missing=0`, exit 0. |
| P1 | Root `LICENSE` upstream MIT notice missing (T011, Q4 default) and check script not checking it | Appended after `LICENSE` line 21 a blank line, `Upstream MIT License`, a blank line and the verbatim `app/LICENSE` lines 1 to 21. Extended `scripts/check_licenses.sh` to assert `Copyright (c) 2026 Pranav Hari` and a second `Permission is hereby granted` grant in root `LICENSE`, keep `app/LICENSE` checked as the upstream-only copy and reject our copyright in it. Evidence: `b074d23`; `bash scripts/check_licenses.sh` prints `pins=24`, `notices_source=root`, `notices=complete`, `missing=0`, exit 0. |
| P1 | `app/NOTICE` stale paths and product label (T013) | Applied only the listed path and product-label edits on lines 1, 6, 13, 16, 17, 19 and 57; every copyright line, licence term and attribution is byte-identical. Evidence: `b074d23`; `git diff -- app/NOTICE` shows only those 7 lines replaced. |
| P1 | SPDX headers on tracked source files (T020, T021) | Added one `SPDX-License-Identifier` line to all 1,059 tracked `.swift`, `.sh`, `.py`, `.m`, `.h` and `.c` files outside `specs/`: `MIT` 1,025, `Apache-2.0` 33 and `ISC` 1 (`ai-icon.swift`, whose provenance header names the Lucide ISC/MIT notices). Every existing line stayed byte-identical: `git diff --numstat` shows 0 deletions for every source file and every added line matches the SPDX pattern (1,058 added lines across the 1,057 source files apart from the checker and test edits). The icon generator template emits the ISC line too. `logic_diff.py` was retired by `076` and is not in the tree; the convention checker, the 0-deletion diff and the catalogue anchors prove the comment-only pass. Evidence: `0ccf614`; `python3 -I app/fork/conversion/convention_check.py app` prints `spdx-missing=0` and `violations=0`. |
| P1 | Convention checker SPDX rule (T022 parked part) | Added the `spdx-missing` rule to `app/fork/conversion/convention_check.py` with the expected identifier per path, the one-line requirement, its order and output count, and added fixtures plus line assertions in `app/fork/conversion/test_convention_check.py`. Evidence: `0ccf614`; `python3 -m unittest test_convention_check` runs 70 tests OK; full discovery runs 118 tests OK; `convention_check.py app` prints `violations=0`; anchors before `entries=276 anchors=991 violations=0`, after the SPDX lines 986 symbol findings, after the repoint in `e6d14270` `entries=276 anchors=991 violations=0`. |
<!-- /ANCHOR:parked -->
