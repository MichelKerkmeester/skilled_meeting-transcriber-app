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
| AC-001 | R-001 | Given the child predecessor head, When the inventory runs, Then `scratch/download-inventory.tsv` records every URL and file fetched from `assets.muesli.works`, `muesli-hq.github.io` and `Muesli-HQ` GitHub releases with path:line, size, checksum source, licence and redistribution verdict, plus the 21 Hugging Face `Muesli-HQ` repos separately | Row counts are 9 manifests, 4 catalog and feed rows, 27 DMG rows and 21 repo rows, every path:line resolves and the manifest rows carry 51958 manifest bytes, 166 files and 4843962785 model bytes | Unmet | - |
| AC-002 | R-002 | Given the inventory, When the licence audit runs, Then the 9 mirror manifests are cleared as 3 CC-BY-4.0 and 6 MIT with attribution retained and the 7 blocked or unconfirmed model groups are named with evidence path:line and excluded | `scratch/licence-audit.md` lists all allowed manifests, names MedASR, Cohere Transcribe conversion, Gemma 4, LFM 2.5, Bodhan, SenseVoice Small and s1-mini with evidence and no blocked model is staged | Unmet | - |
| AC-003 | R-003 | Given the cleared mirror set, When staging runs, Then `scratch/mirror-release/` holds 9 manifests in format `transcriber-model-manifest-v1`, 166 flattened model files, `transcriber-mirror-checksums.json`, cleared `cleanup-models.json` and `cleanup-models.json.sig` with our own key, and planning pins are in `scratch/mirror-pins.tsv` | Every asset SHA-256 equals the checksum manifest, model bytes total 4843962785, 9 manifests match the new format and no staged manifest carries an upstream host or the old format | Unmet | - |
| AC-004 | R-004 | Given the child predecessor head, When code and scripts change, Then one mirror base URL constant is used, the 9 manifest URLs, resolver host and format with digest pin verification, cleanup catalog URL, key and signature fetch, and release scripts point at the operator repo with renamed artifacts and an empty local update feed | `rg` upstream host scan over app sources, scripts and tests returns no hit, build prints its ok line with no update feed, release script tests pass and the catalog key differs from the upstream production key | Unmet | - |
| AC-005 | R-005 | Given the mirror code, When tests run, Then `mirror-host-tests.swift` scans app sources, scripts and tests with encoded needle patterns for the upstream hosts and old repo owner, checks the mirror base, manifest URLs, format and checksum verification and is registered in `TEST_FILTERS` | The suite passes in both gates, a planted upstream host fixture fails and the needles contain no readable old token in tracked source | Unmet | - |
| AC-006 | R-006 | Given the staged mirror files, When the upload gate is evaluated, Then `scratch/upload-command.txt` holds the exact operator repo tag upload command, nothing is uploaded, tagged or pushed in the lane and `scratch/operator-yes.md` stays absent until the operator writes it | Upload command names the operator repo and tag, no automatic upload path exists, no lane log records a push or tag and the operator yes remains the only gate | Unmet | - |
| AC-007 | R-007 | Given the finished child tree, When verification runs, Then build, previews, 119 checker tests, model download, cleanup catalog, mirror host and checksum tests, two full gates with `Suite "Identity migration" passed` and strict validation pass, with outputs recorded in `scratch/mirror-evidence.md` | Both gate logs end `gate exit=0 seconds=<n>` with zero failures and equal counts, the new suite lines appear in both logs, `validate.sh` prints `RESULT: PASSED` and every evidence command has exit status and excerpt | Unmet | - |
| AC-008 | R-007 | Given the finished child tree, When strict validation and done-check run, Then strict validation prints `RESULT: PASSED` and `scripts/done-check.sh` has no automated FAIL except operator manual rows | `validate.sh PKT --strict --no-recursive` output and `scratch/done-check.log` | Unmet | - |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

Closeable: No. The packet is planned and every build criterion is Unmet. Manual operator checks and the release upload stay the operator to run.
<!-- /ANCHOR:closure -->
