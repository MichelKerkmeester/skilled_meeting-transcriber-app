---
title: "Tasks: Phase 009: own download mirror"
description: "Ordered tasks for own download mirror: inventory, licence audit, mirror staging, code redirection, host test, operator upload gate, verification, done-check and strict validation of packet 116 child 009."
trigger_phrases:
  - "own download mirror tasks"
  - "upstream download inventory tasks"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 009: own download mirror

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:notation -->
## Task Notation

| Prefix | Meaning |
|--------|---------|
| `[ ]` | Pending |
| `[x]` | Completed |
| `[P]` | Parallelizable |
| `[B]` | Blocked |

**Task Format**: `T### [P?] Description (file path). Verify: <command> prints <expected output>`.

Let `PKT` be `specs/system/010-app-fork-improvements/116-identity-cleanup/009-own-download-mirror` and commands run from the repository root.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Inventory and licence audit

- [x] T001 Record every upstream URL and file fetched from `assets.oldname.works`, `oldname-hq.github.io`, `Oldname-HQ` GitHub releases, bare `oldname.works`, `pHequals7.github.io/oldname` and the Hugging Face model repos with `rg` and path:line in `PKT/scratch/download-inventory.tsv`, with size, checksum source, licence and redistribution verdict, the separate Hugging Face `Oldname-HQ` model repo list split into cleared repos with a mirror destination and the 7 blocked groups kept upstream, and all scratch paths under `PKT/scratch/` and never repo-root `scratch/`. Verify: 9 manifest rows, 4 catalog and feed rows, 27 DMG rows, 2 bare `oldname.works` rows, 1 `pHequals7.github.io/oldname` row, cleared Hugging Face repo rows and 21 model repo rows resolve to paths and lines, and the 7 blocked groups are listed by name. Done 2026-12-22: scratch/download-inventory.tsv holds 222 asset rows and 64 host rows: 9 manifests, 4 feeds and catalogs, 27 disk images, 3 sites and 21 model repositories, each with its code lines.
- [x] T002 Record the licence and redistribution audit in `PKT/scratch/licence-audit.md`, clearing the 3 CC-BY-4.0 and 6 MIT key mirror manifests and every cleared Hugging Face repo (Phonon 2.5 CC-BY-4.0 and Qwen 3.5 cleanup and Cotypist Apache-2.0) with a mirror destination, and naming the 7 blocked model groups kept on upstream hosts under A10 with evidence path:line and nothing mirrored for them. Verify: audit lists every allowed manifest, every cleared Hugging Face repo and every blocked group by name (MedASR, Cohere Transcribe conversion, Gemma 4, LFM 2.5, Bodhan, SenseVoice Small, s1-mini), and no blocked model enters the mirror set. Done 2026-12-22: scratch/licence-audit.md clears 222 files and names the seven groups that stay with their publisher, with their line in the model source table.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T003 Stage the mirror release directory under `PKT/scratch/mirror-release/`: rewrite 9 key manifests in format `transcriber-model-manifest-v1`, flatten the 166 key model files to release-safe asset names, stage the cleared Hugging Face repo assets and manifests with new mirror model ids from the model source table, write `transcriber-mirror-checksums.json`, record planning pins in `PKT/scratch/mirror-pins.tsv`, and build `cleanup-models.json` and `cleanup-models.json.sig` from cleared releases with our own Ed25519 key. Stage nothing for the 7 blocked groups. Verify: staged asset SHA-256 values equal the checksum manifest, key model bytes total 4843962785, cleared repo assets and manifests verify, staged manifests carry no upstream host or old format and no blocked model asset exists. Done 2026-12-22: scratch/verify_mirror.log reads assets=242 bytes=14141318509 differs=0 unlisted=0, and the catalog signature verifies against the public key of the app.
- [x] T004 Point code, catalog and release scripts at the mirror: one mirror base URL constant, 9 manifest URLs in `managed-asr-model-downloads.swift`, trusted host and format with manifest digest pin verification in the resolver, cleanup catalog URL, key at `cleanup-model-catalog.swift:21` and signature fetch, cleared Hugging Face repo destinations in the one model source table `app/native/sources/transcriber-core/model-source-table.swift` while the 7 blocked groups' upstream IDs remain there as the named A10 exception, and operator repo and renamed artifact names in `build_native_app.sh`, `release.sh`, `release-preprod.sh`, `release-alpha.sh`, `merge_appcast_item.py` and `verify_update_flow.sh`, keeping the local feed empty. Verify: upstream host scan including bare `oldname.works` and `pHequals7.github.io` returns no hit outside the named blocked rows in the model source table, build ok line shows no update feed and release tests pass. Done 2026-12-22: commit b3a1b653. MirrorHostTests finds no former host outside the model source table.
- [x] T005 Add `mirror-host-tests.swift` with encoded needle patterns for `assets.oldname.works`, `oldname-hq.github.io`, `github.com/Oldname-HQ`, `Oldname-HQ/`, bare `oldname.works` and `pHequals7.github.io`, mirror base and manifest URL checks, manifest format and checksum verification, a report listing the 7 blocked group names and the cleared repo mirror destinations, and register it in `TEST_FILTERS`. Verify: the suite passes in both gates, a planted fixture fails, the needles carry no readable old token in tracked source and every manifest URL test asserts the mirror base. Done 2026-12-22: suite mirror-host-tests passes in both gates, and its scan fails on a planted host.
- [x] T006 Stage the operator upload command in `PKT/scratch/upload-command.txt` for the operator repo release tag under the ignored packet scratch root and make no upload, tag or push. Verify: the command names the operator repo and tag, no automatic upload path exists in app scripts, `PKT/scratch/operator-yes.md` is absent until the operator writes it and no lane log records a push or tag. Done 2026-12-22: scratch/upload-command.txt names the repository and the tag. Nothing was uploaded, and scratch/operator-yes.md does not exist.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification and close

- [x] T007 Run build, previews, the checker tests, `ModelDownloadCoordinatorTests`, cleanup catalog tests, mirror host and checksum tests, two full gates with `Suite "Identity migration" passed` and strict validation. Verify: both gate logs end `gate exit=0 seconds=<n>` with zero failures and equal counts and `validate.sh` prints `RESULT: PASSED`. Done 2026-12-22: scratch/build.log prints the ok line for com.skilled.transcriber and build exit=0, both gate logs in scratch/ read 4069 tests in 344 suites passed with gate exit=0 at `ce4fe16a`, with ModelDownloadCoordinatorTests and CleanupModelUpdateTests in the gate.
- [x] T008 Record inventory, audit, staged file count and bytes, cleared Hugging Face repo mirror evidence, 7 blocked group evidence, checksum verification, host scan and gate outputs in `PKT/scratch/mirror-evidence.md`. Verify: every command has exit status and excerpt and the named A10 exception is recorded. Done 2026-12-22: scratch/mirror-evidence.md records each command with its result.
- [x] T009 Run strict validation on this folder and record the output. Verify: `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh PKT --strict --no-recursive` prints `RESULT: PASSED`. Done 2026-12-22: strict validation prints RESULT: PASSED with 0 errors and 0 warnings.
- [x] T010 Run `PKT/scripts/done-check.sh` and capture every leg status in `PKT/scratch/done-check.log`. Verify: no automated FAIL and only operator manual rows remain. Done 2026-12-22: scratch/done-check.log ends RESULT: PASS.
- [x] T011 Remove the two cleanup downloads of the operator decision of 2026-12-22 with their descriptors, option, slot, release, catalog entry and licence row, map the stored choices and delete the LFM files on the first launch when their record names the repository (`model-source-table.swift`, `managed-cleanup-model.swift`, `cleanup-model-release.swift`, `models.swift`, `gemma4-litert-backend.swift`, `retired-feature-cleanup.swift`, `identity-migration.swift`, `cleanup_model_catalog.py`). Verify: the stored-choice tests fail before and pass after. Done 2026-12-22: 18 issues before, none after, at `5ac22c32`.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [x] All tasks are marked `[x]` with evidence and no `[B]` blocked task remains. The operator upload stays an operator step. Done 2026-12-22: every task above carries its evidence.
- [x] Every requirement verification command ran and its observed output is recorded. Done 2026-12-22: the outputs are in scratch/ and in the rows above.
- [x] Inventory, licence audit, staged mirror checksums and host scan are complete and clean. Done 2026-12-22: scratch/verify_mirror.log reads assets=248 differs=0 unlisted=0, the six licence and notice texts of 2026-12-22 included, and the host scan passes.
- [x] Both gate runs passed with zero failures, equal counts and `Suite "Identity migration" passed`. Done 2026-12-22: both gate logs in scratch/ read 4069 tests in 344 suites passed with gate exit=0 at `ce4fe16a`.
- [x] `PKT/scripts/done-check.sh` has no automated FAIL and strict validation prints `RESULT: PASSED`. Done 2026-12-22: strict validation prints RESULT: PASSED with 0 errors and 0 warnings.
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: `spec.md`
- **Plan**: `plan.md`
- **Checklist**: `checklist.md`
- **Acceptance**: `acceptance-criteria.md`
<!-- /ANCHOR:cross-refs -->

---

## Verification Checklist

<!-- ANCHOR:protocol -->
## Verification Protocol

| Priority | Handling | Completion Impact |
|----------|----------|-------------------|
| **[P0]** | Hard blocker | Cannot claim done until complete |
| **[P1]** | Required | Complete or get operator approval |
| **[P2]** | Optional | Can defer with a documented reason |
<!-- /ANCHOR:protocol -->

---

<!-- ANCHOR:pre-impl -->
## Pre-Implementation

- [x] CHK-101 [P0] Previous child closed cleanly and the four checker baselines are recorded. Done 2026-12-22: convention, catalog, playbook and licence checks report no violation, README images stale=0 and the checker tests print OK.
- [x] CHK-102 [P0] Inventory rows and licence audit match the tree at head, list the 7 blocked model groups by name and name every cleared Hugging Face repo mirror destination. Done 2026-12-22: the rows were compared with the tree at the start of the child.
- [x] CHK-103 [P0] Planning pins and the operator repo name are recorded in `PKT/scratch/` under the git-ignored packet scratch root and never in repo-root `scratch/` before staging. Done 2026-12-22: the maps lie in scratch/.
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-110 [P0] No code comment names a packet, task, requirement or acceptance id. Done 2026-12-22: the convention check prints violations=0 and the added comments name no packet.
- [x] CHK-111 [P0] No new prose uses an em dash or semicolon. Done 2026-12-22: the commit helper counts em dashes in added lines, and only moved test strings and older comments hold one.
- [x] CHK-112 [P1] Code follows the renamed sk-code and local `sk-code-skilled-transcriber` style. Done 2026-12-22: the convention check prints violations=0.
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-120 [P0] Every requirement verification command passes and its output is recorded. Done 2026-12-22: the outputs are in scratch/ and in the rows above.
- [x] CHK-121 [P0] Two full gate runs pass with zero failures and equal counts at or above baseline. Done 2026-12-22: both gate logs in scratch/ read 4069 tests in 344 suites passed with gate exit=0 at `ce4fe16a`.
- [x] CHK-122 [P0] All checker tests pass from `scripts/checks`. Done 2026-12-22: convention, catalog, playbook and licence checks report no violation, README images stale=0 and the checker tests print OK.
- [x] CHK-123 [P0] Mirror host, checksum, model download and cleanup catalog tests pass with individual result lines in both gates. Done 2026-12-22: suites mirror-host-tests, ModelDownloadCoordinator and CleanupModelUpdateTests pass in both gates.
- [x] CHK-124 [P1] Operator manual and installed-app checks stay open for the operator. Done 2026-12-22: scratch/manual.md holds the rows, all unticked.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-130 [P0] No secret, real email address, real colleague name or private meeting content appears in a tracked file or log. Done 2026-12-22: the prose scan finds no key, address or meeting text, and the signing key lies outside git.
- [x] CHK-131 [P0] No push, upload, tag or install happens in the lane. Done 2026-12-22: git log shows only local commits and no tag, and nothing was installed.
- [x] CHK-132 [P0] Every mirror file has a pinned SHA-256 and every file digest verifies. Done 2026-12-22: scratch/verify_mirror.log reads assets=248 differs=0 unlisted=0, the six licence and notice texts of 2026-12-22 included.
- [x] CHK-133 [P0] Blocked or unconfirmed models are excluded from the mirror and named in the audit. Done 2026-12-22: scratch/licence-audit.md names the seven groups and scratch/mirror-release holds none of their files.
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-140 [P0] Active docs, catalog entries, playbook scenarios and anchors touched by this child are updated. Done 2026-12-22: convention, catalog, playbook and licence checks report no violation, README images stale=0 and the checker tests print OK.
- [x] CHK-141 [P0] Spec, plan, tasks, acceptance, checklist, description, graph metadata and done-check are present and aligned. Done 2026-12-22: scratch/done-check.log ends RESULT: PASS.
- [x] CHK-142 [P0] Strict validation prints `RESULT: PASSED`. Done 2026-12-22: strict validation prints RESULT: PASSED with 0 errors and 0 warnings.
- [x] CHK-143 [P0] The inventory carries size, checksum source, licence and redistribution verdict for every row and the operator upload gate is recorded. Done 2026-12-22: each file row of scratch/download-inventory.tsv holds size, checksum, licence and source, and scratch/licence-audit.md holds the verdict.
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-150 [P1] Only this child folder and its named app paths change. Done 2026-12-22: git status is clean and each commit names its files.
- [x] CHK-151 [P1] Scratch evidence lives under `PKT/scratch/` and staged release files never leave scratch until the operator says yes. Done 2026-12-22: scratch/ is ignored by git.
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

- Closed 2026-12-22 in the identity lane at head `6261b280`. Every row names the evidence that was read.
<!-- /ANCHOR:summary -->
