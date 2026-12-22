---
title: "Implementation Plan: Phase 009: own download mirror"
description: "Inventory every upstream URL and file fetched from assets.oldname.works, oldname-hq.github.io, Oldname-HQ GitHub releases, bare oldname.works, pHequals7.github.io/oldname and the Hugging Face model repos with rg and path:line, audit licences, keep the 7 blocked model groups on upstream hosts as the named A10 exception in one model source table, give every cleared Hugging Face repo a mirror destination, stage our own mirror release files in github.com/MichelKerkmeester/skilled_meeting-transcriber-app with manifests carrying pinned SHA-256 checksums, point code and tests at the mirror, prove no upstream host remains outside the named blocked rows and leave the upload to the operator's fresh yes."
trigger_phrases:
  - "own download mirror plan"
  - "upstream download inventory plan"
  - "model licence redistribution audit plan"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 009: own download mirror

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language** | Swift 6, Bash, Python release scripts, JSON, TSV |
| **Mirror host** | `github.com/MichelKerkmeester/skilled_meeting-transcriber-app` release assets, default tag `downloads-identity-v1` |
| **Mirror set** | 9 rewritten key manifests in format `transcriber-model-manifest-v1`, 166 flattened key model files, 4843962785 bytes, cleared Hugging Face repo assets and manifests, 1 checksum manifest, cleanup catalog and signature |
| **Licences** | Mirror models CC-BY-4.0 and MIT, cleared Hugging Face repos Phonon 2.5 CC-BY-4.0 and Qwen 3.5 cleanup and Cotypist Apache-2.0, cleared cleanup models Apache-2.0, the 7 blocked groups kept on upstream hosts with nothing mirrored and named |
| **Branch** | `identity-009`, builds sequentially after 008 in packet 116 |
| **Gate** | `scripts/app.sh` build, shared `scripts/gate-config.sh`, two full gate runs and child `scripts/done-check.sh` |

### Overview

Record the upstream inventory with path:line, size, checksum source, licence and redistribution verdict, keep the 7 blocked model groups on their current upstream Hugging Face repositories with their repository IDs only in the one model source table as the named A10 zero-hit exception, give every cleared Hugging Face repo a mirror destination, stage our own mirror release files with pinned SHA-256 checksums, point the resolver, model plans, cleanup catalog, release scripts and tests at the operator repo, add the encoded-pattern upstream host test that names the 7 blocked groups, and record the release upload as an operator step waiting for a fresh yes.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready

- [ ] The previous child closed on strict validation, done-check and two gate runs and the tree is clean.
- [ ] Inventory rows and the licence audit are recorded in `PKT/scratch/`, ignored by `.gitignore`, and rechecked at head. No repo-root `scratch/` is used.
- [ ] The operator repo name and the fresh yes rule are recorded and no upload credential is used in the lane.

### Definition of Done

- [ ] Every requirement R-001 to R-007 is met and proven by its verification command with observed exit status and output.
- [ ] Every upstream URL and file has a row with size, checksum source, licence and distribution verdict, the 7 blocked groups are named and kept on upstream hosts, and every cleared Hugging Face repo has a mirror destination.
- [ ] Staged mirror manifests, key model files, cleared Hugging Face repo assets and checksum manifest verify and no upstream host string appears in any staged manifest; nothing is staged for the blocked groups.
- [ ] Code, scripts and tests point at the operator repo, cleared Hugging Face repos resolve only to the mirror, the local build keeps no update feed and the mirror host test lists the 7 blocked groups and passes in both gates.
- [ ] Nothing is uploaded, tagged or pushed and the upload command waits for the operator's fresh yes.
- [ ] `scripts/done-check.sh` prints no automated FAIL and `validate.sh --strict --no-recursive` prints `RESULT: PASSED`.
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern

One mirror base URL constant for release assets in the operator repo, one model source table holding every model repository ID with the 7 blocked model groups' upstream Hugging Face IDs as the named A10 zero-hit exception, new manifests with pinned per-file and per-manifest SHA-256, one release checksum manifest, cleared-only cleanup catalog with our own Ed25519 key, and an operator upload gate. Upstream hosts are retired outside the named exception and a test with encoded needle patterns proves none remains.

### Key Components

- Inventory and audit in `PKT/scratch/download-inventory.tsv`, `PKT/scratch/licence-audit.md` and `PKT/scratch/mirror-pins.tsv`, all under the git-ignored packet scratch root.
- Staging in `PKT/scratch/mirror-release/` with 9 key manifests, 166 flattened key model files, cleared Hugging Face repo assets and manifests, `transcriber-mirror-checksums.json`, `cleanup-models.json` and `cleanup-models.json.sig`.
- Resolver and model plans at `app/native/sources/transcriber-core/` use the mirror base, new manifest format and manifest digest pins, and the one model source table for cleared mirror destinations and blocked upstream IDs.
- Release scripts and catalog at `cleanup-model-catalog.swift:21` and `app/scripts/` use the operator repo and renamed artifacts, with the local update feed empty.
- Mirror host test builds upstream host needles from encoded bytes, lists the 7 blocked groups by name and runs in the filtered gate.

### Data Flow

Build stages the mirror release directory from read-only upstream fetches, re-hashes every file, writes the checksum manifest and cleanup catalog signature, and compiles the staged manifest SHA-256 pins into the resolver and model plan constants. At runtime the app fetches a manifest from the operator repo release URL, verifies its SHA-256 pin, decodes format `transcriber-model-manifest-v1`, downloads each cleared file asset from the same tag and verifies its bytes and SHA-256, while the 7 blocked model groups resolve through their upstream Hugging Face repository IDs in the one model source table. The operator uploads the staged directory after a fresh yes. No upstream host remains in app sources, scripts or tests outside the named blocked model rows in the model source table.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`, which owns every Setup, Implementation and Verification checkbox and task state.

1. Record the upstream inventory and licence audit with path:line including bare `oldname.works` and `pHequals7.github.io/oldname`, name the 7 blocked model groups kept on upstream hosts and give every cleared Hugging Face repo a mirror destination.
2. Stage the mirror release files, rewrite the 9 key manifests in the new format, flatten the 166 key model files, stage the cleared Hugging Face repo assets and manifests, write the checksum manifest, build the cleared cleanup catalog with our own key and stage nothing for the blocked groups.
3. Point code, release scripts and tests at the mirror, fill the one model source table with the cleared mirror destinations while keeping the 7 blocked upstream IDs there as the named A10 exception, add the encoded-pattern host test that names the 7 groups, keep the local update feed empty and fix the `cleanup-model-catalog.swift:21` citation.
4. Run build, previews, all tests, both gates and strict validation, record evidence and write the operator upload command under `PKT/scratch/`.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

| Test Type | Scope | Tools |
|-----------|-------|-------|
| Inventory and audit | Row counts, path:line resolution, size and checksum fields, blocked model entries | done-check script and `rg` |
| Mirror staging | Asset count, bytes, re-hash against manifest and checksum manifest, new format, cleared-only catalog | staging script and `sha256sum` |
| Resolver and models | Mirror manifest decode, manifest digest pin verification, per-file bytes and SHA-256, cleanup catalog signature | `ModelDownloadCoordinatorTests`, cleanup tests, mirror host tests |
| Host scan | No upstream host or old model owner string in app sources, scripts and tests with encoded needles outside the named A10 blocked model rows in the one model source table, and the 7 group names listed | `mirror-host-tests` and done-check scan |
| Build and release scripts | Build ok line with no update feed, release script syntax and verify_update_flow tests against operator repo names | `scripts/app.sh build`, `verify_update_flow.sh`, `test_merge_appcast_item.py` |
| Gate | Two full gate runs, 119 checker tests, `Suite "Identity migration" passed`, strict validation | logs recorded in scratch |
| Manual | Operator reviews inventory, audit and checksums, writes the fresh yes and runs the upload command | Operator only, recorded in scratch |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|------------|------|--------|-------------------|
| Children 001 to 008 | renamed paths, symbols, identity, legacy table, docs and catalogs | Green before 009 | Work on the renamed tree |
| Upstream manifest, catalog and cleared Hugging Face repo fetches at staging | Network read only | Available at planning head | Re-fetch, compare to `PKT/scratch/mirror-pins.tsv`, stop if a digest changed |
| Operator GitHub repo and upload permission | Operator controlled | Pending operator yes | Stage all files locally under `PKT/scratch/mirror-release/` and print the upload command. Missing yes blocks only the upload |
| Model licence terms for blocked groups | Legal and operator | Answered by A10 | Keep the 7 blocked model groups on their current upstream Hugging Face repositories, hold their repository IDs in the one model source table as the named exception, mirror nothing for them and list the 7 group names in every zero-hit done-check |
| Child 007 model source table | Internal, build order | Green before 009 | Fill the cleared Hugging Face mirror destinations in that table and leave the blocked upstream IDs there unchanged |
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: a build, test or check fails outside this child's repair, a licence audit or checksum verification fails, an upstream host stays, or the operator rejects the mirror.
- **Procedure**: Revert the 009 commits on branch identity and delete `PKT/scratch/mirror-release/` and `PKT/scratch/upload-command.txt`. No release was uploaded, tagged or pushed in the lane, so there is nothing to unpublish. Re-fetching upstream inputs is safe and read-only. Keep the pre-116 reference and scratch evidence.
<!-- /ANCHOR:rollback -->
