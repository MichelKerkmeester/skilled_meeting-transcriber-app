---
title: "Acceptance Criteria: own download mirror"
description: "The criteria this packet must satisfy before it may be closed, each one met, deferred to the operator with a reason, waived or superseded."
trigger_phrases:
  - "own download mirror acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: own download mirror

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when every row below is `Met`, `Deferred to the operator`, `Waived` or `Superseded`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Packet** | `system/010-app-fork-improvements/116-identity-cleanup/009-own-download-mirror` |
| **Level** | 2 |
| **Status** | Done: closed on 2026-12-22 in the identity lane at head `6261b280` |
| **Evidence** | `scripts/done-check.sh` and the logs and records in `scratch/` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | R-001 | Given the child predecessor head, When the inventory runs, Then `PKT/scratch/download-inventory.tsv` under the git-ignored packet scratch root records every URL and file fetched from `assets.oldname.works`, `oldname-hq.github.io`, `Oldname-HQ` GitHub releases, bare `oldname.works` and `pHequals7.github.io/oldname` with path:line, size, checksum source, licence and redistribution verdict, plus the 21 Hugging Face `Oldname-HQ` repos separately split into cleared repos and the 7 blocked groups | Row counts are 9 manifests, 4 catalog and feed rows, 27 DMG rows, 2 bare `oldname.works` rows, 1 `pHequals7.github.io/oldname` row, cleared Hugging Face repo rows and 21 repo rows, every path:line resolves, the 7 blocked groups are named and the manifest rows carry 51958 manifest bytes, 166 files and 4843962785 model bytes. Observed 2026-12-22: scratch/download-inventory.tsv holds 222 asset rows and 64 host rows: 9 manifests, 4 feeds and catalogs, 27 disk images, 3 sites and 21 model repositories, each with its code lines | Met | - |
| AC-002 | R-002 | Given the inventory, When the licence audit runs, Then the 9 key mirror manifests are cleared as 3 CC-BY-4.0 and 6 MIT with attribution retained, every cleared Hugging Face repo gets a mirror destination with attribution, and the 7 blocked model groups are named with evidence path:line and kept on upstream hosts under A10 with nothing mirrored | `PKT/scratch/licence-audit.md` lists all allowed manifests, every cleared Hugging Face repo and the names MedASR, Cohere Transcribe conversion, Gemma 4, LFM 2.5, Bodhan, SenseVoice Small and s1-mini with evidence, and no blocked model is staged or mirrored. Observed 2026-12-22: scratch/licence-audit.md clears 222 files and names the seven groups that stay with their publisher, with their line in the model source table | Met | - |
| AC-003 | R-003 | Given the cleared mirror set, When staging runs, Then `PKT/scratch/mirror-release/` holds 9 key manifests in format `transcriber-model-manifest-v1`, 166 flattened key model files, cleared Hugging Face repo assets and manifests with new mirror model ids in the one model source table, `transcriber-mirror-checksums.json`, cleared `cleanup-models.json` and `cleanup-models.json.sig` with our own key, and planning pins are in `PKT/scratch/mirror-pins.tsv` | Every asset SHA-256 equals the checksum manifest, key model bytes total 4843962785, cleared repo assets and manifests verify, 9 key manifests match the new format, no staged manifest carries an upstream host or the old format and no blocked model asset is staged. Observed 2026-12-22: scratch/verify_mirror.log reads assets=242 bytes=14141318509 differs=0 unlisted=0, and the catalog signature verifies against the public key of the app | Met | - |
| AC-004 | R-004 | Given the child predecessor head, When code and scripts change, Then one mirror base URL constant is used, the 9 manifest URLs, resolver host and format with digest pin verification, cleanup catalog URL, key at `cleanup-model-catalog.swift:21` and signature fetch, the one model source table with cleared repo mirror destinations and the 7 blocked groups' upstream repository IDs as the named exception, and release scripts point at the operator repo with renamed artifacts and an empty local update feed | `rg` upstream host scan over app sources, scripts and tests including bare `oldname.works` and `pHequals7.github.io` returns no hit outside the named blocked rows in the model source table, build prints its ok line with no update feed, release script tests pass and the catalog key differs from the upstream production key at :21. Observed 2026-12-22: commit b3a1b653. MirrorHostTests finds no former host outside the model source table | Met | - |
| AC-005 | R-005 | Given the mirror code, When tests run, Then `mirror-host-tests.swift` scans app sources, scripts and tests with encoded needle patterns for every upstream host including bare `oldname.works` and `pHequals7.github.io`, checks the mirror base, manifest URLs, cleared repo mirror destinations, format and checksum verification, reports the 7 blocked group names and is registered in `TEST_FILTERS` | The suite passes in both gates, a planted upstream host fixture fails, the report lists the 7 group names and the needles contain no readable old token in tracked source. Observed 2026-12-22: suite mirror-host-tests passes in both gates, and its scan fails on a planted host | Met | - |
| AC-006 | R-006 | Given the staged mirror files under `PKT/scratch/`, When the upload gate is evaluated, Then `PKT/scratch/upload-command.txt` holds the exact operator repo tag upload command, nothing is uploaded, tagged or pushed in the lane and `PKT/scratch/operator-yes.md` stays absent until the operator writes it | Upload command names the operator repo and tag, no automatic upload path exists, no lane log records a push or tag and the operator yes remains the only gate. Observed 2026-12-22: scratch/upload-command.txt names the repository and the tag. Nothing was uploaded, and scratch/operator-yes.md does not exist | Met | - |
| AC-007 | R-007 | Given the finished child tree, When verification runs, Then build, previews, 119 checker tests, model download, cleanup catalog, mirror host and checksum tests, two full gates with `Suite "Identity migration" passed` and strict validation pass, with outputs recorded in `PKT/scratch/mirror-evidence.md` | Both gate logs end `gate exit=0 seconds=<n>` with zero failures and equal counts, the new suite lines appear in both logs, `validate.sh` prints `RESULT: PASSED` and every evidence command has exit status and excerpt. Observed 2026-12-22: scratch/build.log prints the ok line for com.skilled.transcriber and build exit=0, both gate logs in scratch/ read 4069 tests in 344 suites passed with gate exit=0 at `ce4fe16a`, with ModelDownloadCoordinatorTests and CleanupModelUpdateTests in the gate | Met | - |
| AC-008 | R-007 | Given the finished child tree, When strict validation and done-check run, Then strict validation prints `RESULT: PASSED` and `scripts/done-check.sh` has no automated FAIL except operator manual rows | `validate.sh PKT --strict --no-recursive` output and `PKT/scratch/done-check.log`. Observed 2026-12-22: scratch/done-check.log ends RESULT: PASS | Met | - |
| AC-009 | R-008 | Given a stored choice of a removed cleanup download, in the current settings or in an earlier library, When the app loads it, Then the choice is a model the app offers, cleanup stays on or off, no download starts, and only a model folder whose record names the retired repository is deleted | `PostProcessorOptionTests`, `ComputerUseSettingsTests`, `IdentityMigrationTests` and `RetiredFeatureCleanupTests`. Observed 2026-12-22: on the code before, the four new stored-choice tests fail with 18 issues. After the change they pass | Met | - |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

Closeable: Yes. AC-001 to AC-008 are Met at head `6261b280`, AC-009 at `5ac22c32`. The upload of the release waits for a fresh yes of the operator.
<!-- /ANCHOR:closure -->
