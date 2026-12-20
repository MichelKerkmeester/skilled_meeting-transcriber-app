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
| **Status** | Planned: child planned in the identity lane on 2026-12-20, build not started |
| **Evidence** | `scripts/done-check.sh`, `scratch/` logs, tests and command outputs named below, all pending the build |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | R-001 | Given the child predecessor head, When the inventory runs, Then `PKT/scratch/download-inventory.tsv` under the git-ignored packet scratch root records every URL and file fetched from `assets.muesli.works`, `muesli-hq.github.io`, `Muesli-HQ` GitHub releases, bare `muesli.works` and `pHequals7.github.io/muesli` with path:line, size, checksum source, licence and redistribution verdict, plus the 21 Hugging Face `Muesli-HQ` repos separately split into cleared repos and the 7 blocked groups | Row counts are 9 manifests, 4 catalog and feed rows, 27 DMG rows, 2 bare `muesli.works` rows, 1 `pHequals7.github.io/muesli` row, cleared Hugging Face repo rows and 21 repo rows, every path:line resolves, the 7 blocked groups are named and the manifest rows carry 51958 manifest bytes, 166 files and 4843962785 model bytes | Unmet | - |
| AC-002 | R-002 | Given the inventory, When the licence audit runs, Then the 9 key mirror manifests are cleared as 3 CC-BY-4.0 and 6 MIT with attribution retained, every cleared Hugging Face repo gets a mirror destination with attribution, and the 7 blocked model groups are named with evidence path:line and kept on upstream hosts under A10 with nothing mirrored | `PKT/scratch/licence-audit.md` lists all allowed manifests, every cleared Hugging Face repo and the names MedASR, Cohere Transcribe conversion, Gemma 4, LFM 2.5, Bodhan, SenseVoice Small and s1-mini with evidence, and no blocked model is staged or mirrored | Unmet | - |
| AC-003 | R-003 | Given the cleared mirror set, When staging runs, Then `PKT/scratch/mirror-release/` holds 9 key manifests in format `transcriber-model-manifest-v1`, 166 flattened key model files, cleared Hugging Face repo assets and manifests with new mirror model ids in the one model source table, `transcriber-mirror-checksums.json`, cleared `cleanup-models.json` and `cleanup-models.json.sig` with our own key, and planning pins are in `PKT/scratch/mirror-pins.tsv` | Every asset SHA-256 equals the checksum manifest, key model bytes total 4843962785, cleared repo assets and manifests verify, 9 key manifests match the new format, no staged manifest carries an upstream host or the old format and no blocked model asset is staged | Unmet | - |
| AC-004 | R-004 | Given the child predecessor head, When code and scripts change, Then one mirror base URL constant is used, the 9 manifest URLs, resolver host and format with digest pin verification, cleanup catalog URL, key at `cleanup-model-catalog.swift:21` and signature fetch, the one model source table with cleared repo mirror destinations and the 7 blocked groups' upstream repository IDs as the named exception, and release scripts point at the operator repo with renamed artifacts and an empty local update feed | `rg` upstream host scan over app sources, scripts and tests including bare `muesli.works` and `pHequals7.github.io` returns no hit outside the named blocked rows in the model source table, build prints its ok line with no update feed, release script tests pass and the catalog key differs from the upstream production key at :21 | Unmet | - |
| AC-005 | R-005 | Given the mirror code, When tests run, Then `mirror-host-tests.swift` scans app sources, scripts and tests with encoded needle patterns for every upstream host including bare `muesli.works` and `pHequals7.github.io`, checks the mirror base, manifest URLs, cleared repo mirror destinations, format and checksum verification, reports the 7 blocked group names and is registered in `TEST_FILTERS` | The suite passes in both gates, a planted upstream host fixture fails, the report lists the 7 group names and the needles contain no readable old token in tracked source | Unmet | - |
| AC-006 | R-006 | Given the staged mirror files under `PKT/scratch/`, When the upload gate is evaluated, Then `PKT/scratch/upload-command.txt` holds the exact operator repo tag upload command, nothing is uploaded, tagged or pushed in the lane and `PKT/scratch/operator-yes.md` stays absent until the operator writes it | Upload command names the operator repo and tag, no automatic upload path exists, no lane log records a push or tag and the operator yes remains the only gate | Unmet | - |
| AC-007 | R-007 | Given the finished child tree, When verification runs, Then build, previews, 119 checker tests, model download, cleanup catalog, mirror host and checksum tests, two full gates with `Suite "Identity migration" passed` and strict validation pass, with outputs recorded in `PKT/scratch/mirror-evidence.md` | Both gate logs end `gate exit=0 seconds=<n>` with zero failures and equal counts, the new suite lines appear in both logs, `validate.sh` prints `RESULT: PASSED` and every evidence command has exit status and excerpt | Unmet | - |
| AC-008 | R-007 | Given the finished child tree, When strict validation and done-check run, Then strict validation prints `RESULT: PASSED` and `scripts/done-check.sh` has no automated FAIL except operator manual rows | `validate.sh PKT --strict --no-recursive` output and `PKT/scratch/done-check.log` | Unmet | - |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

Closeable: No. The packet is planned and every build criterion is Unmet. Manual operator checks and the release upload stay the operator to run.
<!-- /ANCHOR:closure -->
