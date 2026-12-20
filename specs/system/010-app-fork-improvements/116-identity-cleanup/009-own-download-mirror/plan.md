---
title: "Implementation Plan: Phase 009: own download mirror"
description: "Inventory every upstream URL and file fetched from assets.muesli.works, muesli-hq.github.io and Muesli-HQ GitHub releases with rg and path:line, audit licences and name blocked models, stage our own mirror release files in github.com/MichelKerkmeester/skilled_meeting-transcriber-app with manifests carrying pinned SHA-256 checksums, point code and tests at the mirror, prove no upstream host remains and leave the upload to the operator's fresh yes."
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
| **Mirror set** | 9 rewritten manifests in format `transcriber-model-manifest-v1`, 166 flattened model files, 4843962785 bytes, 1 checksum manifest, cleanup catalog and signature |
| **Licences** | Mirror models CC-BY-4.0 and MIT, cleared cleanup models Apache-2.0, blocked models excluded and named |
| **Branch** | `identity-009`, builds sequentially after 008 in packet 116 |
| **Gate** | `scripts/app.sh` build, shared `scripts/gate-config.sh`, two full gate runs and child `scripts/done-check.sh` |

### Overview

Record the upstream inventory with path:line, size, checksum source, licence and redistribution verdict, name every blocked or unconfirmed model, stage our own mirror release files with pinned SHA-256 checksums, point the resolver, model plans, cleanup catalog, release scripts and tests at the operator repo, add the encoded-pattern upstream host test, and record the release upload as an operator step waiting for a fresh yes.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready

- [ ] The previous child closed on strict validation, done-check and two gate runs and the tree is clean.
- [ ] Inventory rows and the licence audit are recorded in `scratch/` and rechecked at head.
- [ ] The operator repo name and the fresh yes rule are recorded and no upload credential is used in the lane.

### Definition of Done

- [ ] Every requirement R-001 to R-007 is met and proven by its verification command with observed exit status and output.
- [ ] Every upstream URL and file has a row with size, checksum source, licence and distribution verdict and blocked models are named.
- [ ] Staged mirror manifests, model files and checksum manifest verify and no upstream host string appears in any staged manifest.
- [ ] Code, scripts and tests point at the operator repo, the local build keeps no update feed and the mirror host test passes in both gates.
- [ ] Nothing is uploaded, tagged or pushed and the upload command waits for the operator's fresh yes.
- [ ] `scripts/done-check.sh` prints no automated FAIL and `validate.sh --strict --no-recursive` prints `RESULT: PASSED`.
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern

One mirror base URL constant for release assets in the operator repo, new manifests with pinned per-file and per-manifest SHA-256, one release checksum manifest, cleared-only cleanup catalog with our own Ed25519 key, and an operator upload gate. Upstream hosts are retired and a test with encoded needle patterns proves none remains.

### Key Components

- Inventory and audit in `scratch/download-inventory.tsv`, `scratch/licence-audit.md` and `scratch/mirror-pins.tsv`.
- Staging in `scratch/mirror-release/` with 9 manifests, 166 flattened model files, `transcriber-mirror-checksums.json`, `cleanup-models.json` and `cleanup-models.json.sig`.
- Resolver and model plans at `app/native/sources/transcriber-core/` use the mirror base, new manifest format and manifest digest pins.
- Release scripts and catalog at `cleanup-model-catalog.swift` and `app/scripts/` use the operator repo and renamed artifacts, with the local update feed empty.
- Mirror host test builds upstream host needles from encoded bytes and runs in the filtered gate.

### Data Flow

Build stages the mirror release directory from read-only upstream fetches, re-hashes every file, writes the checksum manifest and cleanup catalog signature, and compiles the staged manifest SHA-256 pins into the resolver and model plan constants. At runtime the app fetches a manifest from the operator repo release URL, verifies its SHA-256 pin, decodes format `transcriber-model-manifest-v1`, downloads each file asset from the same tag and verifies its bytes and SHA-256. The operator uploads the staged directory after a fresh yes. No upstream host remains in app sources, scripts or tests.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`, which owns every Setup, Implementation and Verification checkbox and task state.

1. Record the upstream inventory and licence audit with path:line and name every blocked or unconfirmed model.
2. Stage the mirror release files, rewrite the 9 manifests in the new format, flatten the 166 model files, write the checksum manifest and build the cleared cleanup catalog with our own key.
3. Point code, release scripts and tests at the mirror, add the encoded-pattern host test and keep the local update feed empty.
4. Run build, previews, all tests, both gates and strict validation, record evidence and write the operator upload command.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

| Test Type | Scope | Tools |
|-----------|-------|-------|
| Inventory and audit | Row counts, path:line resolution, size and checksum fields, blocked model entries | done-check script and `rg` |
| Mirror staging | Asset count, bytes, re-hash against manifest and checksum manifest, new format, cleared-only catalog | staging script and `sha256sum` |
| Resolver and models | Mirror manifest decode, manifest digest pin verification, per-file bytes and SHA-256, cleanup catalog signature | `ModelDownloadCoordinatorTests`, cleanup tests, mirror host tests |
| Host scan | No upstream host or old model owner string in app sources, scripts and tests with encoded needles | `mirror-host-tests` and done-check scan |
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
| Upstream manifest and catalog fetches at staging | Network read only | Available at planning head | Re-fetch, compare to `scratch/mirror-pins.tsv`, stop if a digest changed |
| Operator GitHub repo and upload permission | Operator controlled | Pending operator yes | Stage all files locally and print the upload command. Missing yes blocks only the upload |
| Model licence terms for blocked groups | Legal and operator | Open | Exclude blocked models, name them in the audit and record the operator question |
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: a build, test or check fails outside this child's repair, a licence audit or checksum verification fails, an upstream host stays, or the operator rejects the mirror.
- **Procedure**: Revert the 009 commits on branch identity and delete `scratch/mirror-release/` and `scratch/upload-command.txt`. No release was uploaded, tagged or pushed in the lane, so there is nothing to unpublish. Re-fetching upstream inputs is safe and read-only. Keep the pre-116 reference and scratch evidence.
<!-- /ANCHOR:rollback -->
