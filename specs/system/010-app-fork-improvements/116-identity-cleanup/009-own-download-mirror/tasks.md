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

- [ ] T001 Record every upstream URL and file fetched from `assets.muesli.works`, `muesli-hq.github.io` and `Muesli-HQ` GitHub releases with `rg` and path:line in `scratch/download-inventory.tsv`, with size, checksum source, licence and redistribution verdict, plus the separate Hugging Face `Muesli-HQ` model repo list. Verify: 9 manifest rows, 4 catalog and feed rows, 27 DMG rows and 21 model repo rows resolve to paths and lines.
- [ ] T002 Record the licence and redistribution audit in `scratch/licence-audit.md`, clearing the 3 CC-BY-4.0 and 6 MIT mirror manifests and naming the 7 blocked or unconfirmed model groups with evidence path:line. Verify: audit lists every allowed manifest and every blocked group and no blocked model enters the mirror set.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [ ] T003 Stage the mirror release directory: rewrite 9 manifests in format `transcriber-model-manifest-v1`, flatten the 166 model files to release-safe asset names, write `transcriber-mirror-checksums.json`, record planning pins in `scratch/mirror-pins.tsv`, and build `cleanup-models.json` and `cleanup-models.json.sig` from cleared releases with our own Ed25519 key. Verify: staged asset SHA-256 values equal the checksum manifest, model bytes total 4843962785 and staged manifests carry no upstream host or old format.
- [ ] T004 Point code, catalog and release scripts at the mirror: one mirror base URL constant, 9 manifest URLs in `managed-asr-model-downloads.swift`, trusted host and format with manifest digest pin verification in the resolver, cleanup catalog URL, key and signature fetch, and operator repo and renamed artifact names in `build_native_app.sh`, `release.sh`, `release-preprod.sh`, `release-alpha.sh`, `merge_appcast_item.py` and `verify_update_flow.sh`, keeping the local feed empty. Verify: upstream host scan returns no hit, build ok line shows no update feed and release tests pass.
- [ ] T005 Add `mirror-host-tests.swift` with encoded needle patterns for the three upstream hosts and old repo owner string, mirror base and manifest URL checks, manifest format and checksum verification, and register it in `TEST_FILTERS`. Verify: the suite passes in both gates, a planted fixture fails and every manifest URL test asserts the mirror base.
- [ ] T006 Stage the operator upload command in `scratch/upload-command.txt` for the operator repo release tag and make no upload, tag or push. Verify: the command names the operator repo and tag, no automatic upload path exists in app scripts, `scratch/operator-yes.md` is absent until the operator writes it and no lane log records a push or tag.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification and close

- [ ] T007 Run build, previews, the 119 checker tests, `ModelDownloadCoordinatorTests`, cleanup catalog tests, mirror host and checksum tests, two full gates with `Suite "Identity migration" passed` and strict validation. Verify: both gate logs end `gate exit=0 seconds=<n>` with zero failures and equal counts and `validate.sh` prints `RESULT: PASSED`.
- [ ] T008 Record inventory, audit, staged file count and bytes, checksum verification, host scan and gate outputs in `scratch/mirror-evidence.md`. Verify: every command has exit status and excerpt.
- [ ] T009 Run strict validation on this folder and record the output. Verify: `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh PKT --strict --no-recursive` prints `RESULT: PASSED`.
- [ ] T010 Run `PKT/scripts/done-check.sh` and capture every leg status in `PKT/scratch/done-check.log`. Verify: no automated FAIL and only operator manual rows remain.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [ ] All tasks are marked `[x]` with evidence and no `[B]` blocked task remains. The operator upload stays an operator step.
- [ ] Every requirement verification command ran and its observed output is recorded
- [ ] Inventory, licence audit, staged mirror checksums and host scan are complete and clean
- [ ] Both gate runs passed with zero failures, equal counts and `Suite "Identity migration" passed`
- [ ] `PKT/scripts/done-check.sh` has no automated FAIL and strict validation prints `RESULT: PASSED`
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

- [ ] CHK-101 [P0] Previous child closed cleanly and the four checker baselines are recorded
- [ ] CHK-102 [P0] Inventory rows and licence audit match the tree at head
- [ ] CHK-103 [P0] Planning pins and the operator repo name are recorded in `PKT/scratch/` before staging
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [ ] CHK-110 [P0] No code comment names a packet, task, requirement or acceptance id
- [ ] CHK-111 [P0] No new prose uses an em dash or semicolon
- [ ] CHK-112 [P1] Code follows the renamed sk-code and local `sk-code-skilled-transcriber` style
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [ ] CHK-120 [P0] Every requirement verification command passes and its output is recorded
- [ ] CHK-121 [P0] Two full gate runs pass with zero failures and equal counts at or above baseline
- [ ] CHK-122 [P0] All 119 checker tests pass from `scripts/checks`
- [ ] CHK-123 [P0] Mirror host, checksum, model download and cleanup catalog tests pass with individual result lines in both gates
- [ ] CHK-124 [P1] Operator manual and installed-app checks stay open for the operator
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [ ] CHK-130 [P0] No secret, real email address, real colleague name or private meeting content appears in a tracked file or log
- [ ] CHK-131 [P0] No push, upload, tag or install happens in the lane
- [ ] CHK-132 [P0] Every mirror file has a pinned SHA-256 and every file digest verifies
- [ ] CHK-133 [P0] Blocked or unconfirmed models are excluded from the mirror and named in the audit
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [ ] CHK-140 [P0] Active docs, catalog entries, playbook scenarios and anchors touched by this child are updated
- [ ] CHK-141 [P0] Spec, plan, tasks, acceptance, checklist, description, graph metadata and done-check are present and aligned
- [ ] CHK-142 [P0] Strict validation prints `RESULT: PASSED`
- [ ] CHK-143 [P0] The inventory carries size, checksum source, licence and redistribution verdict for every row and the operator upload gate is recorded
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [ ] CHK-150 [P1] Only this child folder and its named app paths change
- [ ] CHK-151 [P1] Scratch evidence lives under `PKT/scratch/` and staged release files never leave scratch until the operator says yes
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

- Planned only. Every task, checklist row and acceptance row starts open until the build lane records observed command output and exit status.
<!-- /ANCHOR:summary -->
