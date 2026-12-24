---
title: "Feature Specification: Phase 009: own download mirror"
description: "Inventory every URL and file the app fetches from assets.oldname.works, oldname-hq.github.io and Oldname-HQ GitHub releases, bare oldname.works, pHequals7.github.io/oldname and the Hugging Face model repos with rg and path:line, record each size, checksum source, licence and redistribution verdict, name the 7 blocked model groups kept on upstream hosts as the named A10 exception in one model source table, give every cleared Hugging Face repo a mirror destination, plan and stage our own mirror as release files in github.com/MichelKerkmeester/skilled_meeting-transcriber-app with manifests carrying pinned SHA-256 checksums, point code and tests at the mirror, add a test that no upstream host remains outside the named blocked model rows and mark the release file upload as an operator step that waits for a fresh yes."
trigger_phrases:
  - "own download mirror"
  - "upstream download inventory"
  - "model licence redistribution audit"
  - "mirror release files"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 009: own download mirror

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1, operator amendments A9 and A10 downloads and licence rules |
| **Status** | Done: closed on 2026-12-22 in the identity lane at head `6261b280`. The upload of the release waits for a fresh yes of the operator. |
| **Created** | 2026-12-20 |
| **Branch** | `identity-009` |
| **Parent Spec** | `../spec.md` |
| **Parent Packet** | `system/010-app-fork-improvements/116-identity-cleanup` |
| **Phase** | 009 of 012, builds after 008-docs-and-catalogs |
| **Predecessor** | 008-docs-and-catalogs |
| **Successor** | 010-specs-and-docs-scrub |
| **Handoff Criteria** | The upstream download inventory with path:line, size, checksum source, licence and redistribution verdict is recorded for every URL and file fetched from `assets.oldname.works`, `oldname-hq.github.io`, `Oldname-HQ` GitHub releases, bare `oldname.works`, `pHequals7.github.io/oldname` and the Hugging Face model repos. The licence audit names the 7 blocked or unconfirmed model groups (MedASR, Cohere Transcribe conversion, Gemma 4, LFM 2.5, Bodhan, SenseVoice Small and s1-mini) kept on their current upstream Hugging Face repositories in the one model source table as the named A10 exception and mirrored for nothing, and gives every cleared Hugging Face repo (Phonon 2.5 and the Qwen 3.5 cleanup and Cotypist models) a mirror destination. Our own mirror release file set is staged in the packet scratch root under the git-ignored specs scratch path with new manifests carrying pinned SHA-256 checksums and a checksum manifest. Code, release scripts and tests point at `github.com/MichelKerkmeester/skilled_meeting-transcriber-app` releases, the no-upstream-host test passes and names the 7 blocked groups, and no upstream host remains in app sources, scripts or tests outside the named blocked model rows in the one model source table. The release file upload is recorded as an operator step that waits for a fresh yes and nothing is uploaded in the lane. Strict validation prints `RESULT: PASSED` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement

The app still fetches models and catalogs from upstream hosts that carry the old name. `app/oldname-native/sources/oldname-core/managed-asr-model-downloads.swift` points at nine manifests on `assets.oldname.works` at lines 230, 246, 296, 435 and 451, and `oldname-model-mirror-manifest-resolver.swift:64,103` trusts only that host and the format `oldname-r2-model-manifest-v1`. `cleanup-model-catalog.swift:16,114` fetches `https://oldname-hq.github.io/oldname/models/cleanup-models.json` and its `.sig` sibling at `:21` for the production public key, and `build_native_app.sh:29,30`, `release-preprod.sh:63,396`, `release.sh:178,251,263,326`, `merge_appcast_item.py:33` and `verify_update_flow.sh:16,161` name `oldname-hq.github.io` or `github.com/Oldname-HQ/oldname/releases` downloads. The stable and preprod appcasts list 27 upstream DMG URLs. Bare `oldname.works` also appears at `meeting-export-branding.swift:40` and `fork-branding-tests.swift:28`, and `pHequals7.github.io/oldname` at `test_merge_appcast_item.py:88`. Hugging Face `Oldname-HQ/...` model repository IDs appear in 12 source files, including the cleared Phonon 2.5 and Qwen 3.5 cleanup and Cotypist repos and the blocked MedASR, Cohere Transcribe, Gemma 4, LFM 2.5 and Bodhan repos. Amendment A9 requires every manifest and file fetched from these upstream hosts to move to our own mirror as release files in the operator's GitHub repo `github.com/MichelKerkmeester/skilled_meeting-transcriber-app`, with pinned checksums, after checking each model's licence allows redistribution, and with the upload waiting for the operator's fresh yes. Amendment A10 answers the blocked-model question: the 7 blocked model groups (MedASR, Cohere Transcribe conversion, Gemma 4, LFM 2.5, Bodhan, SenseVoice Small and s1-mini) keep downloading from their current upstream Hugging Face repositories, their repository IDs are the one named exception to the zero-hit rule, held in one model source table and listed by name in every zero-hit done-check, and nothing is mirrored for them. The cleared Hugging Face repos get a mirror destination in this child.

### Purpose

Inventory every upstream URL and file with `rg` and path:line, record its size, checksum source, licence and redistribution verdict, name every model that may not be redistributed, design and stage our own mirror release files with manifests carrying pinned SHA-256 checksums, redirect the resolver, model plans, cleanup catalog, release scripts and tests at the operator repo, prove no upstream host remains, and stop before any upload until the operator says yes.
<!-- /ANCHOR:problem -->

---

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

```text
# Verified at head d0eb685a on 2026-12-20 with rg and read-only manifest fetches
$ git grep -n 'assets.oldname.works' -- app/oldname-native/sources app/oldname-native/tests
app/oldname-native/sources/oldname-core/managed-asr-model-downloads.swift:230
app/oldname-native/sources/oldname-core/managed-asr-model-downloads.swift:435
app/oldname-native/sources/oldname-core/oldname-model-mirror-manifest-resolver.swift:64
app/oldname-native/tests/oldname-tests/model-download-coordinator-tests.swift:489,610,613,...
$ git grep -n 'oldname-hq.github.io' -- app scripts references
app/oldname-native/sources/oldname-native-app/cleanup-model-catalog.swift:16
app/scripts/build_native_app.sh:29
app/scripts/release-preprod.sh:18,63
app/scripts/verify_update_flow.sh:16
references/app/cleanup-model-updates.md:52
$ git grep -n 'github.com/Oldname-HQ/oldname/releases' -- app/scripts
app/scripts/merge_appcast_item.py:33
app/scripts/release-alpha.sh:140
app/scripts/release-preprod.sh:396
app/scripts/release.sh:178,251,263,326,658,659
app/scripts/verify_update_flow.sh:161
# Planning fetch of live upstream manifests and feeds on 2026-12-20
$ 9 manifest URLs under https://assets.oldname.works/models/.../legacy-local-v1/manifest.json
manifest bytes total 51958, model files 166, model bytes 4843962785, licences CC-BY-4.0 and MIT
$ https://oldname-hq.github.io/oldname/appcast.xml 34307 bytes, 12 items
$ https://oldname-hq.github.io/oldname/appcast-preprod.xml 32000 bytes, 15 items
$ https://oldname-hq.github.io/oldname/models/cleanup-models.json 5103 bytes, 3 releases
$ https://oldname-hq.github.io/oldname/models/cleanup-models.json.sig HTTP 404 at planning head
```
<!-- /ANCHOR:measured-behavior -->

**Ordering:** This child builds after child 008 and after child 006. Child 006 moved the skill references from `references/` to `sk-cli--skilled-transcriber/references/`, so the planning-head citation `references/app/cleanup-model-updates.md:52` above is read at `sk-cli--skilled-transcriber/references/app/cleanup-model-updates.md:52` at this child's head. The moved skill library scripts live under `sk-cli--skilled-transcriber/scripts/` and join the host scan paths.

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope

- Upstream inventory in `PKT/scratch/download-inventory.tsv`, where `PKT` is this child folder and its `scratch/` is ignored by `.gitignore` `/specs/system/**/scratch/`, never a repo-root `scratch/`. Every row is verified with `rg` and path:line and with a read-only fetch on 2026-12-20 for live remote files:
  - Nine `assets.oldname.works` model manifest URLs, their manifest size and SHA-256, model id, file count, total model bytes, source licence and source repository.
  - The two `oldname-hq.github.io` appcast feeds and the cleanup catalog and signature URLs.
  - The 27 `github.com/Oldname-HQ/oldname/releases` DMG URLs from the stable and preprod appcasts, their sizes and Sparkle signatures.
  - The bare `oldname.works` rows at `meeting-export-branding.swift:40` and `fork-branding-tests.swift:28` and the `pHequals7.github.io/oldname` row at `test_merge_appcast_item.py:88`, each with its path:line and verdict.
  - The 23 `Oldname-HQ/...` literal strings in code and catalog, of which 21 are Hugging Face model repositories, recorded separately because they sit outside the named hosts. The cleared Hugging Face repos (Phonon 2.5 CC-BY-4.0 at `parakeet-runtime-policy.swift:9` and the Qwen 3.5 cleanup and Cotypist repos Apache-2.0 at `cleanup-model-release.swift:276,287`, `managed-cleanup-model.swift:69,72`, `qwen-cleanup-mlx-artifacts.swift:9,17`, `cotypist-engine.swift:58-59` and `models.swift:1517,1538`) get mirror destination rows. The 7 blocked model groups (MedASR, Cohere Transcribe conversion, Gemma 4, LFM 2.5, Bodhan, SenseVoice Small and s1-mini) are listed by name with their upstream Hugging Face repository IDs and the named A10 exception.
- Licence and redistribution audit in `PKT/scratch/licence-audit.md` covering each mirror candidate, each cleared Hugging Face repo and each blocked model group, with the exact licence name, whether terms are bundled in the repo and the redistribution verdict.
- Our own mirror design and staging in `PKT/scratch/mirror-release/`:
  - Release files in `github.com/MichelKerkmeester/skilled_meeting-transcriber-app` under one release tag, default `downloads-identity-v1`.
  - Nine rewritten manifests in format `transcriber-model-manifest-v1`, each with `modelID`, `version`, source licence and revision, and files with `relativePath`, flat release asset `assetName`, `bytes` and pinned `sha256`. Flat asset names avoid the GitHub release asset restriction that asset names carry no slash.
  - Mirror release assets and one rewritten manifest entry in the same format for every cleared Hugging Face repo the audit names: Phonon 2.5 and the Qwen 3.5 cleanup and Cotypist models. Their new mirror model IDs live in the one model source table and their old `Oldname-HQ/...` IDs are mapped there only through the compatibility map and encoded legacy table. Nothing is staged or mirrored for the 7 blocked model groups.
  - A release checksum manifest `transcriber-mirror-checksums.json` listing every release asset with its bytes and pinned SHA-256, including the nine manifests, the 166 model files, the cleared Hugging Face repo assets and the cleanup catalog files.
  - A rewritten cleanup catalog and its detached signature served from the mirror base with our own Ed25519 key, replacing the upstream production key constant at `cleanup-model-catalog.swift:21`, and containing only releases cleared in the licence audit.
  - Release artifact names and download URLs renamed off the old name and pointed at the operator repo.
- Code and test changes:
  - One mirror base URL constant and trusted mirror host in the resolver and model plans at `managed-asr-model-downloads.swift:230,246,296,435,451` and `oldname-model-mirror-manifest-resolver.swift:64,103`, with manifest SHA-256 pin verification added before decode.
  - One model source table at `app/native/sources/transcriber-core/model-source-table.swift` created by child 007 holds every model repository ID. This child fills the cleared Hugging Face repo mirror destinations there and keeps the 7 blocked model groups' upstream Hugging Face repository IDs there as the named A10 zero-hit exception, with no other source file carrying a `Oldname-HQ/` owner literal.
  - Cleanup catalog default URL and signature handling at `cleanup-model-catalog.swift:16,21,114`.
  - Build and release scripts at `build_native_app.sh:29,30,588`, `release.sh:178,251,263,326,658,659`, `release-preprod.sh:18,63,396`, `release-alpha.sh:140`, `merge_appcast_item.py:33` and `verify_update_flow.sh:16,161`, keeping the local build update feed empty.
  - Tests at `model-download-coordinator-tests.swift`, `cleanup-model-update-tests.swift`, `fork-branding-tests.swift` (or its renamed successor), `test_merge_appcast_item.py` and `verify_update_flow.sh` updated to the mirror, including the bare `oldname.works` and `pHequals7.github.io/oldname` literals at `fork-branding-tests.swift:28` and `test_merge_appcast_item.py:88`.
  - A new test that no upstream host remains in app sources, scripts and tests, including the moved skill library scripts under `sk-cli--skilled-transcriber/scripts/`, outside the named blocked model rows in the one model source table. Host patterns are built from encoded bytes or fragments so the later specs and docs scrub does not rewrite its needles. The test lists the 7 blocked group names.
- Licence audit of the Hugging Face model repositories: name the 7 blocked model groups kept on upstream hosts under A10 with no mirror destination, and name the cleared repos with their mirror destination and attribution obligation. No blocked model is staged or mirrored.
- Operator upload gate: staged release files, checksum manifest and the exact `gh release create` command recorded in `PKT/scratch/upload-command.txt`. The upload is an outward publish and waits for the operator's fresh yes. Nothing is uploaded, tagged or pushed in the lane.
- Removal of two cleanup downloads, by the operator decision of 2026-12-22, because their published file names carry the former name: the LiteRT file of the Gemma 4 cleanup model and the GGUF of the LFM 2.5 cleanup model. Both file names leave the tree. The Gemma 4 cleanup model stays on its MLX files.

### Out of Scope

- Uploading, tagging or pushing any release file. Only the operator may give the fresh yes and run the upload.
- Mirroring upstream signed DMG binaries or the upstream Sparkle update feed. The local build sets `OLDNAME_SPARKLE_FEED_URL` empty at `scripts/app.sh:544` (the wrapper renamed from `scripts/fork.sh` by child 001) so no update feed is fetched, and upstream signed app bundles are not our artifacts. Our own release pipeline builds and publishes our own artifacts to the operator repo.
- Spec folders, changelog and general docs scrub of the old name, including this spec's old-value quotes. Child 010 rewrites every remaining mention across specs, docs, notices, assets, root scripts and tests, with only the named A10 blocked model rows in the model source table allowed.
- Apart from the two removed cleanup downloads, changing model behaviour, model choices or model downloads that already use a non-upstream host such as Hugging Face `FluidInference` or `argmaxinc` and carry no old name, except mirroring the cleared Hugging Face repos named in the audit.
- Mirroring anything for the 7 blocked model groups, which stay on their upstream Hugging Face repositories under A10.
- Executing the history rewrite. Child 011 plans it.

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `app/native/sources/transcriber-core/oldname-model-mirror-manifest-resolver.swift` (renamed in 002 and 003) | Modify | Mirror base URL, trusted host, new manifest format and manifest SHA-256 pin verification |
| `app/native/sources/transcriber-core/managed-asr-model-downloads.swift` | Modify | Nine manifest URLs point at the mirror with pinned manifest digests |
| `app/native/sources/transcriber-core/model-source-table.swift` | Modify | One model source table with mirror destinations for the cleared Hugging Face repos and the 7 blocked model groups' upstream repository IDs as the named A10 exception |
| `app/native/sources/native-app/cleanup-model-catalog.swift` | Modify | Mirror catalog URL, our own Ed25519 key at :21, signature fetch |
| `app/native/sources/native-app/parakeet-runtime-policy.swift`, `cleanup-model-release.swift`, `managed-cleanup-model.swift`, `qwen-cleanup-mlx-artifacts.swift`, `cotypist-engine.swift`, `models.swift`, `meeting-export-branding.swift` | Modify | Cleared Hugging Face repos point at the mirror destination through the model source table and the legacy export footer literals leave the source for the encoded legacy table |
| `app/docs/models/cleanup-models.json` | Modify | Cleared mirror catalog source synced with the release asset |
| `app/scripts/build_native_app.sh`, `release.sh`, `release-preprod.sh`, `release-alpha.sh`, `merge_appcast_item.py`, `verify_update_flow.sh` | Modify | Operator repo, renamed artifacts, empty local feed, no upstream host |
| `app/native/tests/transcriber-tests/model-download-coordinator-tests.swift`, `cleanup-model-update-tests.swift`, renamed `fork-branding-tests.swift`, `app/scripts/test_merge_appcast_item.py` | Modify | Mirror URLs, manifest format, checksum pins, cleared repo mirror IDs and encoded upstream host patterns including bare `oldname.works` and `pHequals7.github.io/oldname` |
| `app/native/tests/transcriber-tests/mirror-host-tests.swift` | Create | Test that no upstream host remains in app sources, scripts and tests outside the named A10 blocked model rows and that mirror checksums verify |
| `specs/system/010-app-fork-improvements/116-identity-cleanup/009-own-download-mirror/scratch/download-inventory.tsv`, `licence-audit.md`, `mirror-release/`, `upload-command.txt`, `mirror-pins.tsv` | Create | Inventory, audit, staged mirror release files and operator upload gate under the git-ignored packet scratch root, never repo-root `scratch/` |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

| ID | Requirement | Verification | Priority |
|----|-------------|--------------|----------|
| R-001 | Record the complete upstream download inventory in `PKT/scratch/download-inventory.tsv` with `rg` and path:line for every URL and file fetched from `assets.oldname.works`, `oldname-hq.github.io`, `Oldname-HQ` GitHub releases, bare `oldname.works` and `pHequals7.github.io/oldname`. The inventory holds the nine manifest URLs and their code lines at `managed-asr-model-downloads.swift:230,246,296,435,451` and `oldname-model-mirror-manifest-resolver.swift:64,103`, each with manifest bytes, manifest SHA-256, model id, file count, total model bytes and licence. It holds the four `oldname-hq.github.io` URLs with code lines at `cleanup-model-catalog.swift:16,114`, `build_native_app.sh:29`, `release-preprod.sh:63` and `verify_update_flow.sh:16`, each with bytes, item count or release count and checksum source. It holds the 27 GitHub release DMG URLs with code lines at `release.sh:178,251,263,326`, `release-preprod.sh:396`, `merge_appcast_item.py:33` and `verify_update_flow.sh:161`, each with byte length and Sparkle signature presence. It holds the bare `oldname.works` rows at `meeting-export-branding.swift:40` and `fork-branding-tests.swift:28` and the `pHequals7.github.io/oldname` row at `test_merge_appcast_item.py:88`. It also lists the 21 Hugging Face `Oldname-HQ` model repositories and their code lines as a separate host group, splitting them into the cleared Hugging Face repos with a mirror destination (Phonon 2.5 and the Qwen 3.5 cleanup and Cotypist repos) and the 7 blocked model groups kept on upstream hosts (MedASR, Cohere Transcribe conversion, Gemma 4, LFM 2.5, Bodhan, SenseVoice Small and s1-mini). | Every row names a source path and line, a size, a checksum source, a licence and a redistribution verdict. The inventory counts 9 manifest rows, 4 catalog and feed rows, 27 DMG rows, 2 bare `oldname.works` rows, 1 `pHequals7.github.io/oldname` row, cleared Hugging Face repo rows and 21 model repo rows, with the 7 blocked groups listed by name, and every path:line resolves at the child predecessor head | P0 |
| R-002 | Record the licence and redistribution audit in `PKT/scratch/licence-audit.md`. Every mirror candidate licence allows redistribution: the three FluidAudio Parakeet manifests and models are CC-BY-4.0 with attribution, and the six WhisperKit manifests and models are MIT with notice retained. Every cleared Hugging Face repo gets a mirror destination with its attribution obligation: Phonon 2.5 CC-BY-4.0 at `parakeet-runtime-policy.swift:9` and the Qwen 3.5 cleanup and Cotypist models Apache-2.0 at `cleanup-model-release.swift:272,283`, `managed-cleanup-model.swift:62,65`, `qwen-cleanup-mlx-artifacts.swift:10,18`, `cotypist-engine.swift:59-60` and `models.swift:1506,1527`. Name the 7 blocked model groups and keep them on their current upstream Hugging Face repositories under A10, excluded from the mirror and mirrored for nothing: Google MedASR (`Oldname-HQ/medasr-coreml` at `med-asr-model.swift:9`, Google HAI-DEF Terms of Use with required acceptance), Cohere Transcribe conversion (`Oldname-HQ/cohere-transcribe-coreml-mixed-precision` at `cohere-transcribe-backend.swift:212` and `models.swift:143`, Core ML conversion card absent), Gemma 4 models (the MLX cleanup build at `gemma-native-audio-models.swift:75` and `cleanup-mlx-evaluation.swift:159`, plus `litert-community/gemma-4-*` at `gemma4-litert-backend.swift:65-66`, terms not bundled), LFM 2.5 models (the MLX build at `cleanup-mlx-evaluation.swift:149`, terms not bundled), Bodhan models (`Oldname-HQ/indic-transcribe-*` at `bodhan-model-store.swift:20-23`, terms not bundled), SenseVoice Small (`FluidInference/sensevoice-small-coreml` at `managed-asr-model-downloads.swift:305`, license not bundled) and s1-mini (`superwhisper/s1-mini-GGUF` at `models.swift:1546`, license not bundled). R-008 removed the LiteRT cleanup download of Gemma 4 and the GGUF cleanup download of LFM 2.5. Each blocked group lists its repositories, licence name, evidence source and code path:line. | The audit lists all 9 key manifests and every cleared Hugging Face repo as allowed with their attribution obligation, names the 7 blocked model groups with their upstream repository IDs and evidence, and no blocked model appears in the staged mirror file set | P0 |
| R-003 | Design and stage our own mirror in `PKT/scratch/mirror-release/` for the operator repo `github.com/MichelKerkmeester/skilled_meeting-transcriber-app` under one release tag, default `downloads-identity-v1`. Rewrite the 9 key manifests to format `transcriber-model-manifest-v1` with model id, version, licence, source revision and files carrying relative path, flat release asset name, bytes and pinned SHA-256. Stage the 166 model files flattened to release-safe asset names with their bytes unchanged from the upstream objects and re-hash each file at staging. Also stage the cleared Hugging Face repo artifacts (Phonon 2.5 and the Qwen 3.5 cleanup and Cotypist models) flattened to release-safe names with their own manifest entries carrying new mirror model ids from the model source table and pinned SHA-256 values, with nothing staged for the 7 blocked model groups. Write `transcriber-mirror-checksums.json` listing every release asset with bytes and pinned SHA-256, including the 9 manifests, 166 model files, cleared Hugging Face repo assets and the cleanup catalog files. Build the cleanup catalog release asset and its detached Ed25519 signature from the cleared set only, with our own key. Record the upstream manifest digests from planning in `PKT/scratch/mirror-pins.tsv` and compare staged files to the upstream byte counts and SHA-256 values. | `PKT/scratch/mirror-release/transcriber-mirror-checksums.json` parses and lists 9 manifests, 166 model files, the cleared Hugging Face repo assets and the catalog assets. Every asset's computed SHA-256 equals its listed digest, the 166 file bytes equal the upstream manifest bytes total 4843962785, the 9 key manifests and cleared repo manifests match the new format, no old manifest format or upstream host string appears in any staged manifest or checksum file, and no blocked model asset is staged | P0 |
| R-004 | Point code, manifests, catalog and scripts at the mirror and remove every upstream host outside the named A10 exception. Introduce one mirror base URL constant for the operator repo releases. Update the 9 key manifest URLs at `managed-asr-model-downloads.swift:230,246,296,435,451`, the trusted host and format at `oldname-model-mirror-manifest-resolver.swift:64,103`, with manifest SHA-256 pin verification before decode, the cleanup catalog URL, signature fetch and production public key at `cleanup-model-catalog.swift:16,21,114`, the cleared Hugging Face repo destinations in the one model source table at `app/native/sources/transcriber-core/model-source-table.swift`, and the build and release scripts at `build_native_app.sh:29,30,588`, `release.sh:178,251,263,326,658,659`, `release-preprod.sh:18,63,396`, `release-alpha.sh:140`, `merge_appcast_item.py:33` and `verify_update_flow.sh:16,161`. Release artifact names become `SkilledTranscriber-<version>.dmg`, `SkilledTranscriberPreprod-<version>.dmg` and `SkilledTranscriberCanary-<version>.dmg` in the operator repo. The local build keeps its update feed empty. Upstream signed DMGs and appcasts are retired, not mirrored. The 7 blocked model groups keep their current upstream Hugging Face repository IDs only in the one model source table as the named A10 zero-hit exception. | `rg` for `assets.oldname.works`, `oldname-hq.github.io`, `github.com/Oldname-HQ`, `Oldname-HQ/`, bare `oldname.works` and `pHequals7.github.io` over `app/native/sources app/native/tests app/scripts scripts sk-cli--skilled-transcriber/scripts` returns no line outside encoded legacy bytes and the named blocked model rows inside the one model source table. `scripts/app.sh build` prints its `ok` line with no update feed. `verify_update_flow.sh` and release script tests pass against the operator repo names. The cleanup catalog key is our own and differs from the upstream production key at `cleanup-model-catalog.swift:21` | P0 |
| R-005 | Add the mirror host test in `app/native/tests/transcriber-tests/mirror-host-tests.swift`. It scans app sources, scripts and tests for `assets.oldname.works`, `oldname-hq.github.io`, `github.com/Oldname-HQ`, `Oldname-HQ/`, bare `oldname.works` and `pHequals7.github.io` and the old model repo owner string, builds its needle patterns from encoded bytes or fragments so the later 010 scrub does not rewrite them, and fails on any hit outside the named A10 blocked model rows in the one model source table. It lists the 7 blocked model groups by name (MedASR, Cohere Transcribe conversion, Gemma 4, LFM 2.5, Bodhan, SenseVoice Small and s1-mini) in its report, asserts the cleared Hugging Face repos resolve only to the mirror destination in the model source table, verifies that the mirror base URL is the operator repo, that every manifest URL in the model plans starts with the mirror base, that the mirror manifest format is `transcriber-model-manifest-v1`, and that the checksum manifest verifies against staged files in fixture form. Register the suite in `TEST_FILTERS`. | `mirror-host-tests` passes in both gate logs, the needle patterns contain no readable old token in tracked source, the report lists the 7 blocked group names, a deliberately planted upstream host fixture fails the test, and every manifest URL test at `model-download-coordinator-tests.swift:1386-1415` asserts the mirror base | P0 |
| R-006 | Make the release file upload an explicit operator step that waits for a fresh yes. The lane stages `PKT/scratch/mirror-release/` and writes the exact upload command for the operator repo release tag to `PKT/scratch/upload-command.txt`. The lane never runs `gh release create`, `gh release upload` or `git push`, never creates a tag and records no upload. The operator yes is recorded in `PKT/scratch/operator-yes.md` by the operator before running the upload. The task instructions state that the upload is an outward publish and cannot run without that fresh yes. | `PKT/scratch/upload-command.txt` is non-empty and names the operator repo and tag. `rg -n 'gh release (create\|upload)' app/scripts scripts app/native` finds no automatic upload path added by this child. The done-check confirms no upload marker exists in `PKT/scratch/operator-yes.md` until the operator writes it, and the lane log records no push or tag | P0 |
| R-007 | Run build, previews, the 119 checker tests, `ModelDownloadCoordinatorTests`, the cleanup catalog tests, the mirror host and checksum tests, two full gates with equal counts at or above baseline and `Suite "Identity migration" passed`, and strict validation. Record the inventory, audit, staged file count and bytes, checksum verification, host scan and gate outputs in `PKT/scratch/mirror-evidence.md`. | Both gate logs end `gate exit=0 seconds=<n>` with zero failures and equal counts, the new suite lines appear in both logs, `validate.sh PKT --strict --no-recursive` prints `RESULT: PASSED`, and `PKT/scratch/mirror-evidence.md` records every command, exit status and excerpt | P0 |
| R-008 | Remove the two cleanup downloads whose published file names carry the former name, and everything that served only them. A stored choice of the LFM 2.5 model loads as Cleanup Lite, a stored choice of the Gemma 4 cleanup model keeps its row on the MLX files, and cleanup stays on or off as it was. The first launch deletes the LFM files once, only when the install record in the current model folder names the repository. The earlier library is never changed. | A search for both file names prints nothing, only repository ids carry the former name in `model-source-table.swift`, and the stored-choice tests in `models-tests.swift`, `computer-use-settings-tests.swift` and `identity-migration-tests.swift` fail on the code before and pass after | P0 |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: The upstream download inventory records every URL and file fetched from the upstream hosts including bare `oldname.works` and `pHequals7.github.io/oldname` with path:line, size, checksum source, licence and redistribution verdict, and lists the 21 Hugging Face `Oldname-HQ` model repositories separately, split into cleared repos with a mirror destination and the 7 blocked groups kept upstream under A10.
- **SC-002**: The licence audit clears the 9 key manifests (3 CC-BY-4.0 and 6 MIT) and every cleared Hugging Face repo with its attribution obligation, names the 7 blocked or unconfirmed model groups kept on upstream hosts, and none of the blocked groups is staged or mirrored.
- **SC-003**: The staged mirror release file set has 9 rewritten key manifests in format `transcriber-model-manifest-v1`, 166 key files with total bytes 4843962785, cleared Hugging Face repo assets with manifest entries and new mirror model IDs in the one model source table, a checksum manifest with pinned SHA-256 digests and a cleanup catalog signed with our own key, and every digest verifies.
- **SC-004**: Code, scripts and tests point at `github.com/MichelKerkmeester/skilled_meeting-transcriber-app` releases, cleared Hugging Face repos resolve only to the mirror, no upstream host remains outside the named A10 blocked model rows in the one model source table, the local build keeps no update feed, and the mirror host test is registered, lists the 7 blocked group names and passes.
- **SC-005**: The upload command is staged and the upload is recorded as an operator step waiting for a fresh yes, with nothing uploaded, tagged or pushed in the lane.
- **SC-006**: Build, previews, checker tests, model and catalog tests, both gates with `Suite "Identity migration" passed`, and strict validation pass.
- **SC-007**: Neither removed file name is in the tree, every stored cleanup choice resolves to a model the app offers, and no other cleanup, Gemma 4 or LFM model changed.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | A model licence does not allow mirroring or its terms are absent from the repo | High | Audit every model before staging, keep the 7 blocked groups on their upstream Hugging Face repository IDs in the one model source table as the named A10 exception with nothing mirrored, and give every cleared Hugging Face repo a mirror destination with attribution |
| Risk | Old-owner Hugging Face repository IDs in scattered source files breach the zero-hit rule | High | Child 007 creates the one model source table holding every repository ID. This child keeps only the 7 blocked groups' upstream IDs there, lists the 7 group names in every zero-hit done-check, and the host test fails any old-owner literal outside that table |
| Risk | GitHub release asset names cannot carry slashes and a flattened name collides | Medium | Deterministic flat asset names with model slug, index and basename, checked for collisions before staging, mapped in the manifest |
| Risk | GitHub release asset limits reject a large file or asset count | Medium | Largest file is 913426224 bytes under the 2 GiB asset limit, 166 files plus 9 manifests plus catalog files stay under the release asset count limit, and staging checks every size |
| Risk | A stale upstream host or redirect stays in code, scripts or tests | High | One mirror base constant, an encoded-pattern host scan test over app sources, scripts and tests, and done-check scans |
| Risk | The scrub in child 010 rewrites the old host strings inside the host test needle | Medium | The test builds its needle patterns from encoded bytes or fragments, never as readable old literals, and the named A10 blocked rows stay only in the one model source table |
| Risk | The upload leaks into the lane or runs without a yes | High | Stage only in `PKT/scratch/`, write the command for the operator, make no push or tag call, require `PKT/scratch/operator-yes.md` before upload and prove the lane did not publish |
| Risk | Live upstream manifests or catalog change between planning and build | Medium | Re-fetch at staging, compare to the recorded planning pins in `PKT/scratch/mirror-pins.tsv`, record any difference and stop if a digest no longer matches |
| Dependency | Child 008 closed and children 001 to 007 renamed paths, symbols, identity and legacy values | Green before 009 | Work on the renamed tree and update the new paths |
| Dependency | Operator GitHub repo and release upload permission | Operator controlled | Stage everything locally and leave the upload to the operator's fresh yes |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:design -->
## 7. DESIGN

### Upstream inventory at planning head d0eb685a

Nine manifests fetched read-only on 2026-12-20 from `https://assets.oldname.works/`:

| Manifest path | Code reference | Bytes | Files | Model bytes | Licence | Source repository |
|---------------|----------------|-------|-------|-------------|---------|-------------------|
| `models/fluidaudio/parakeet-tdt-0.6b-v2/legacy-local-v1/manifest.json` | `managed-asr-model-downloads.swift:230` | 5606 | 21 | 464413247 | CC-BY-4.0 | `FluidInference/parakeet-tdt-0.6b-v2-coreml` |
| `models/fluidaudio/parakeet-tdt-0.6b-v3/legacy-local-v1/manifest.json` | `managed-asr-model-downloads.swift:246,435` | 6557 | 21 | 483105645 | CC-BY-4.0 | `FluidInference/parakeet-tdt-0.6b-v3-coreml` |
| `models/fluidaudio/parakeet-unified-en-0.6b/legacy-local-v1/manifest.json` | `managed-asr-model-downloads.swift:296,435` | 5001 | 14 | 614080920 | CC-BY-4.0 | `FluidInference/parakeet-unified-en-0.6b-coreml` |
| `models/whisperkit/openai_whisper-tiny/legacy-local-v1/manifest.json` | `managed-asr-model-downloads.swift:451,435` | 5893 | 19 | 76635397 | MIT | `argmaxinc/whisperkit-coreml` |
| `models/whisperkit/openai_whisper-tiny.en/legacy-local-v1/manifest.json` | `managed-asr-model-downloads.swift:451,435` | 5953 | 19 | 76623141 | MIT | `argmaxinc/whisperkit-coreml` |
| `models/whisperkit/openai_whisper-small/legacy-local-v1/manifest.json` | `managed-asr-model-downloads.swift:451,435` | 5917 | 19 | 486487465 | MIT | `argmaxinc/whisperkit-coreml` |
| `models/whisperkit/openai_whisper-small.en/legacy-local-v1/manifest.json` | `managed-asr-model-downloads.swift:451,435` | 5977 | 19 | 486510962 | MIT | `argmaxinc/whisperkit-coreml` |
| `models/whisperkit/openai_whisper-medium.en/legacy-local-v1/manifest.json` | `managed-asr-model-downloads.swift:451,435` | 5392 | 17 | 1529387770 | MIT | `argmaxinc/whisperkit-coreml` |
| `models/whisperkit/openai_whisper-large-v3-v20240930_626MB/legacy-local-v1/manifest.json` | `managed-asr-model-downloads.swift:451,435` | 5662 | 17 | 626718238 | MIT | `argmaxinc/whisperkit-coreml` |

Totals: 9 manifests, 51958 manifest bytes, 166 model files, 4843962785 model bytes. The full manifest SHA-256 values and every file row are recorded at build time in `PKT/scratch/download-inventory.tsv` and `PKT/scratch/mirror-pins.tsv` under the ignored packet scratch root. The planning fetch gave manifest SHA-256 `bc2aa2cd9ea3901d7d27aad02d0451eb3539ee5413120ad0935712bb348c295c` for parakeet v2, `f8b5ef22b0e992d8ea3d845e30f8afd0fff23e635ea7ed1959bd806869a6cf1c` for parakeet v3, `f030d5ae731ccfa46543b18b853d93392d634e3060f9aa5e79f7a68536c74c34` for parakeet unified, `b8f3045dd84126eccbe2d53bb11c5a8a7cf5e15040f4c018b977afdf48752785` for tiny, `82e55a74b35c7ea7f266a0af610d1ff653b9679c9b470a559b594c22a55b025b` for tiny.en, `cf274593c02b098f5214ec8f7caac993a754e1b3775e95195695b850584a24cb` for small, `b6681baaf7111bbe15c73abae175c360e3affbea00a99c277d40a4d10cfe3d1b` for small.en, `4a0f07b516e0f16441430ff22a10aec11e4222cf3f396922f0766b1d5b486d3f` for medium.en and `de74b5e3ab377e25bd530575d2b6a017373806ba70c15ca14c37bea14a127814` for large-v3. Checksum source for model files: the manifest `files[].sha256` and `bytes` pair, verified by `OldnameModelMirrorManifestResolver` at `oldname-model-mirror-manifest-resolver.swift:103-150`. Checksum source for manifests and the checksum manifest after staging: our own SHA-256 pins, verified in code before decode.

Host group `oldname-hq.github.io`:

| URL | Code reference | Size and content | Checksum source | Licence and verdict |
|-----|----------------|------------------|-----------------|---------------------|
| `https://oldname-hq.github.io/oldname/appcast.xml` | `build_native_app.sh:29`, `verify_update_flow.sh:16` | 34307 bytes, 12 items, enclosure lengths 70087020 to 166752498 | Sparkle Ed25519 `edSignature` per enclosure, no digest of the feed itself | Project update metadata, own app DMG under MIT code with third-party notices. Not mirrored: local build sets empty feed, upstream signed app is not ours. Retired |
| `https://oldname-hq.github.io/oldname/appcast-preprod.xml` | `release-preprod.sh:18,63` | 32000 bytes, 15 items, enclosure lengths 73407490 to 166809678 | Same Sparkle signature per enclosure | Same as stable. Retired |
| `https://oldname-hq.github.io/oldname/models/cleanup-models.json` | `cleanup-model-catalog.swift:16`, `cleanup_model_catalog.py:8` | Live 5103 bytes, 3 releases with model bytes 820012275, 2020082119 and 1855257369. Checked-in v14 copy differs with 2 releases | Detached Ed25519 `cleanup-models.json.sig` fetched at `cleanup-model-catalog.swift:114` with key at `:22`, plus per-file size and SHA-256 inside each release | Catalog metadata, own project MIT. Model entries cleared for redistribution only (Qwen 3.5 Apache-2.0). Mirrored with our own signature and cleared entries. The live signature URL returned HTTP 404 at planning head, recorded as an unresolved upstream gap |
| `https://oldname-hq.github.io/oldname/models/cleanup-models.json.sig` | `cleanup-model-catalog.swift:114` | HTTP 404 at planning head, expected base64 Ed25519 signature | Generated with our own key at staging | Same as catalog. Mirrored with our own signature |

Host group `github.com/Oldname-HQ/oldname/releases`: 27 DMG URLs, 12 stable `Oldname-<version>.dmg` from 0.6.8 to 0.8.8 with lengths 70087020 to 166752498 bytes and 15 preprod `OldnamePreprod-<version>.dmg` from 0.6.8-preprod.3 to 0.8.8-preprod.2 with lengths 73407490 to 166809678 bytes. Code references `release.sh:178,251,263,326`, `release-preprod.sh:396`, `release-alpha.sh:140`, `merge_appcast_item.py:33`, `verify_update_flow.sh:161`. Checksum source: Sparkle Ed25519 signature in the appcast per enclosure, none for other releases. Licence: MIT code with bundled third-party notices. Verdict: not mirrored, these are upstream signed app bundles and our own release pipeline publishes our own artifacts under renamed filenames to the operator repo.

### Licence audit summary

- Allowed to mirror: three FluidAudio Parakeet models under CC-BY-4.0 (attribution and no-endorsement notice retained in THIRD-PARTY-NOTICES and About) and six WhisperKit conversions under MIT (OpenAI Whisper and Argmax Core ML notice retained). The 9 key manifests and 166 files are the key mirror set.
- Cleared Hugging Face repos with a mirror destination in this child: Phonon 2.5 under CC-BY-4.0 (`Oldname-HQ/phonon-2.5-coreml` at `parakeet-runtime-policy.swift:9`) and the Qwen 3.5 cleanup and Cotypist models under Apache-2.0 (`Oldname-HQ/qwen35-0.8b-oldname-cleanup-v12-gguf` and `Oldname-HQ/qwen35-2b-oldname-cleanup-v12-gguf` at `managed-cleanup-model.swift:62,65`, MLX v12 artifacts at `qwen-cleanup-mlx-artifacts.swift:10,18`, Cotypist base models at `cotypist-engine.swift:59-60`, cleanup v14 releases at `cleanup-model-release.swift:272,283`, and retired postproc models at `models.swift:1506,1527`). Each gets release assets, a manifest entry, a new mirror model id in the one model source table and pinned SHA-256 checksums. The `phequals/` prefix forms map to the same destinations.
- Cleared for the cleanup catalog: Qwen 3.5 based cleanup models under Apache-2.0 with attribution.
- The 7 blocked model groups kept on their current upstream Hugging Face repositories under A10, not mirrored: Google MedASR (`Oldname-HQ/medasr-coreml` at `med-asr-model.swift:9`, Google HAI-DEF Terms of Use, acceptance required, not an open-source licence), Cohere Transcribe conversion (`Oldname-HQ/cohere-transcribe-coreml-mixed-precision` at `cohere-transcribe-backend.swift:212` and `models.swift:143`, conversion card absent, terms unconfirmed), Gemma 4 models (`Oldname-HQ/gemma4-e2b-oldname-cleanup-v12-mlx-4bit` at `gemma-native-audio-models.swift:75` and `cleanup-mlx-evaluation.swift:159`, plus `litert-community/gemma-4-E2B-it-litert-lm` and `E4B` at `gemma4-litert-backend.swift:65-66`, Gemma 4 terms not bundled), LFM 2.5 models (`Oldname-HQ/lfm25-1.2b-oldname-cleanup-v12-mlx-8bit` at `cleanup-mlx-evaluation.swift:149`, used by the evaluation tests only, LFM 1.0 terms not bundled), Bodhan models (`Oldname-HQ/indic-transcribe-*` at `bodhan-model-store.swift:20-23`, Indic Open Model License v1 terms not bundled), SenseVoice Small (`FluidInference/sensevoice-small-coreml` at `managed-asr-model-downloads.swift:305`, SenseVoice model license not bundled), s1-mini (`superwhisper/s1-mini-GGUF` at `models.swift:1546`, s1-mini license not bundled). Their repository IDs live only in the one model source table as the named zero-hit exception, and every zero-hit done-check lists the 7 group names.
- Removed on 2026-12-22, so no longer downloaded from any host: the Gemma 4 cleanup files for LiteRT (`Oldname-HQ/gemma4-e2b-oldname-cleanup-v12-litert`) and the LFM 2.5 cleanup files as GGUF (`Oldname-HQ/lfm25-1.2b-oldname-cleanup-v12-gguf`). Both descriptors are gone from `managed-cleanup-model.swift`. The LiteRT ID left the model source table. The GGUF ID stays there only so the first launch can recognize an earlier download and delete it (`retired-feature-cleanup.swift:125`) and the library copy can leave it behind.

### Mirror layout

The operator repo release tag default `downloads-identity-v1` carries flat release assets. A model file asset name is `<model-slug>__<file-index>__<basename>` with path separators never present. Each manifest is `manifest-<model-slug>.json` in format `transcriber-model-manifest-v1` and lists `relativePath`, `assetName`, `bytes` and `sha256`. The same layout carries the cleared Hugging Face repo models, with mirror model ids from the one model source table. `transcriber-mirror-checksums.json` holds the keys `tag` and `assets`, and each asset entry holds `name`, `bytes` and `sha256`. The app resolves the manifest URL from the mirror base constant, verifies the downloaded manifest bytes against a compiled SHA-256 pin, decodes the new format, and downloads every file from its asset name under the same tag while verifying each `bytes` and `sha256`, except the 7 blocked model groups which stay on their upstream Hugging Face repositories with their IDs in the one model source table. The cleanup catalog release assets `cleanup-models.json` and `cleanup-models.json.sig` are fetched from the same base and verified with our own Ed25519 public key compiled in place of the upstream production key at `cleanup-model-catalog.swift:21`.

### Operator upload gate

`PKT/scratch/upload-command.txt` records the exact command, for example `gh release create downloads-identity-v1 --repo MichelKerkmeester/skilled_meeting-transcriber-app --title "Skilled Transcriber model mirror v1" PKT/scratch/mirror-release/*`. The lane never runs it. The operator reviews `PKT/scratch/download-inventory.tsv`, `PKT/scratch/licence-audit.md` and the staged checksums, writes the fresh yes in `PKT/scratch/operator-yes.md`, and runs the command or tells the lane to run it. Nothing is uploaded, tagged or pushed before that. After the upload the operator records the release URL in `PKT/scratch/operator-yes.md`. All scratch paths stay under the packet folder `specs/system/010-app-fork-improvements/116-identity-cleanup/009-own-download-mirror/scratch/`, ignored by `.gitignore`, never a repo-root `scratch/`.
<!-- /ANCHOR:design -->

---

<!-- ANCHOR:questions -->
## 8. OPEN QUESTIONS AND DEFAULTS

Defaults taken pending the operator in this non-interactive planning run:

1. Mirror repo is `github.com/MichelKerkmeester/skilled_meeting-transcriber-app`, the public counterpart named in the root README. Release tag default is `downloads-identity-v1`, the `--repo` owner and the tag can be changed by the operator before upload.
2. Flat asset naming is `<model-slug>__<file-index>__<basename>` for model files, `manifest-<model-slug>.json` for manifests and `transcriber-mirror-checksums.json` for the release checksum manifest.
3. Manifest format is `transcriber-model-manifest-v1`. New manifest SHA-256 pins replace the upstream manifest digests at staging and are compiled into the resolver and model plans.
4. Upstream signed DMG files and appcasts are retired, not mirrored. The local build keeps its update feed empty and our own release pipeline publishes our own renamed artifacts to the operator repo.
5. Blocked or unconfirmed models are excluded from the mirror and from the mirrored cleanup catalog, and recorded in `PKT/scratch/licence-audit.md`. Under A10 the 7 blocked model groups keep downloading from their current upstream Hugging Face repositories, their repository IDs live only in the one model source table as the named zero-hit exception, and nothing is mirrored for them.
6. The upload is an operator step that waits for a fresh yes. The operator may run the staged command or tell the lane to run it after writing the yes.
7. The cleared Hugging Face repos the audit names (Phonon 2.5 and the Qwen 3.5 cleanup and Cotypist models) get a mirror destination in this child with new mirror model ids in the one model source table, release assets and pinned SHA-256 checksums.
8. All scratch paths live under the packet scratch root `specs/system/010-app-fork-improvements/116-identity-cleanup/009-own-download-mirror/scratch/`, ignored by `.gitignore` `/specs/system/**/scratch/`. No repo-root `scratch/` is created.

Open questions for the operator: none blocking. The blocked-model question was answered by A10 in favor of keeping the 7 blocked model groups on their current upstream Hugging Face repositories with nothing mirrored.
<!-- /ANCHOR:questions -->
