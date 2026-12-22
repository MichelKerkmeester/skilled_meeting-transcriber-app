---
title: "Implementation Summary"
description: "The app docs move landed as one squashed commit, fcd1375: eight app notes became routed skill references under references/app/, 48 stale upstream files were deleted, two keeps stayed byte-identical, and the widened document scope conformed by sk-doc mode. The build, the render and both gates at the landed commit are run by the orchestrator, the hidden install is deferred to the operator and packet 073 renames the skill changelogs to 0.1.x in the same push."
trigger_phrases:
  - "app docs to skill references implementation summary"
  - "phase 72 implementation summary"
  - "app docs move implementation summary"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/072-app-docs-to-skill-references"
    last_updated_at: "2026-12-17T03:00:00Z"
    last_updated_by: "worker"
    recent_action: "Closed the 072 app-docs-to-skill-references packet records from the landed commit fcd1375"
    next_safe_action: "After the orchestrator pushes the landing batch and records the build and gate counts in an evidence commit, the operator decides the deferred hidden install at 06:00"
    blockers:
      - "Hidden install deferred to the operator (2026-12-16 overnight directive)"
    key_files:
      - "specs/system/010-app-fork-improvements/072-app-docs-to-skill-references/inventory.md"
      - "specs/system/010-app-fork-improvements/072-app-docs-to-skill-references/scripts/done-check.sh"
      - "references/app/README.md"
      - "scratch/build.log"
      - "scratch/gate1.log"
      - "scratch/gate2.log"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "q072-closing-records-2026-12-17"
      parent_session_id: null
    completion_pct: 98
    open_questions: []
    answered_questions:
      - "Q1 typography reference: default taken under the overnight directive, 2026-12-16"
      - "Q2 app AGENTS.md keeps the sentence and drops the link: default taken under the overnight directive, 2026-12-16"
      - "Q3 retired by the operator decision of 2026-12-14"
      - "Q4 system-map credentials and cleanup fetch fixed, root AGENTS.md boundary stays the operator's text: default taken under the overnight directive, 2026-12-16"
      - "Q5 meeting-chat-architecture moves to references/app: default taken under the overnight directive, 2026-12-16"
      - "Q6 one references/app/README.md index and one app/ row: default taken under the overnight directive, 2026-12-16"
      - "Q7 superseded by packet 073"
      - "Q8 user guide moves to references/user-guide.md: default taken under the overnight directive, 2026-12-16"
      - "Q9 playbook split layout and bullet contract kept as the accepted adaptation: default taken under the overnight directive, 2026-12-16"
      - "Q10 database-schema conforms in place, review standards and code conventions become references: default taken under the overnight directive, 2026-12-16"
      - "Q11 design-system README and mapping stay in place: default taken under the overnight directive, 2026-12-16"
      - "Q12 five app-bundled SKILL.md files stay in place unchanged: default taken under the overnight directive, 2026-12-16"
---
<!-- SPECKIT_TEMPLATE_SOURCE: impl-summary-core | v2.4 -->
# Implementation Summary

<!-- SPECKIT_LEVEL: 2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:metadata -->
## Metadata

| Field | Value |
|-------|-------|
| **Spec Folder** | 072-app-docs-to-skill-references |
| **Completed** | 2026-12-17 |
| **Level** | 2 |
| **Status** | Closed: landed as fcd1375. The hidden install is deferred to the operator and packets 073 and 081 land in the same push. |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:what-built -->
## What Was Built

Every one of the 58 items under `app/docs` has one verdict in the `sk-create-skill` formats. Eight notes became routed references under `references/app/`, 0 became assets, 2 stayed byte-identical where a script, test or README resolves them, and 48 stale upstream files were deleted. The routing trio gained the `APP` intent: `ROUTER.md` section 2 holds the `APP` bullet and section 3 maps `APP` to `references/app/README.md`, `SKILL.md` section 2 names the route in one sentence, and `references/README.md` carries one `app/` row with the usage sentence. The `system-map.md` credential and privacy sentences now match `references/app/credential-storage.md` and name the cleanup model catalog fetch.

The widened scope conformed the tracked markdown outside `specs/` to its `sk-doc` target. `USER-GUIDE.md` moved to `references/user-guide.md`, `app/REVIEW.md` moved to `references/review-standards.md` and `app/fork/code-conventions.md` moved to `references/code-conventions.md`. `app/database-schema.md` conformed in place. The front pages, `app/CONTRIBUTING.md`, the code-folder READMEs, `app/ARCHITECTURE.md`, the catalog and playbook trees and the skill assets and references conformed by mode. `inventory.md` sections 12 and 13 record the live re-count, the Q9 playbook adaptation and the `MUE-221` gap fix. This packet changes no app code and no test, and `app/fork/` tooling is untouched.

### The eight references

`references/app/` holds eight references and its index:

| Reference | Source note | Topic |
|-----------|-------------|-------|
| `credential-storage.md` | `app/docs/credential-storage.md` | Keychain namespace, accounts, migration and failure rules, saved `config.json` holding settings only |
| `cleanup-model-updates.md` | `app/docs/cleanup-model-updates.md` | Cleanup slots, releases, signed catalog checks, install and rollback |
| `meeting-chat-architecture.md` | `app/docs/meeting-chat-architecture.md` | Shared task runner, chat permissions, citation validation, threads, evidence and privacy mode |
| `history-skills.md` | `app/docs/history-skills.md` | Slash picker, built-in skills, scopes, tags and external agent commands |
| `meeting-screen-recording.md` | `app/docs/meeting-screen-recording.md` | Starting screen recording, announcement, limits table, storage and deletion |
| `medasr.md` | `app/docs/medasr.md` | Terms gate, acknowledgement file and pinned local runtime |
| `phonon-2-5.md` | `app/docs/phonon-2.5.md` | Weights, revisions, cache, compute policy and attribution |
| `typography.md` | `app/docs/typography.md` | Inter faces, token tiers, type roles, Settings hierarchy and exceptions |

`references/app/README.md` lists all eight with what each settles and its upstream origin and date.

### The landed commit

| Commit | Subject | Change |
|--------|---------|--------|
| `fcd1375` | `docs(skill): move the app docs into skill references` | One squashed commit that squashes the lane's nine checkpoint commits and its review fix `695b9af`. It adds the nine references under `references/app/`, retargets the moved and deleted links, adds the `APP` route, moves the user guide, review standards and code conventions into `references/`, conforms the widened document set, deletes the 48 stale `app/docs` files and adds `inventory.md` sections 12 and 13 and the `spec.md` live re-count |

### Integration notes

- `app/docs/privacy.html` conflicted with a packet 078 fix and was deleted as the `spec.md` row says.
- `README.md` and `references/user-guide.md` kept the newer landed wording with the lane's new links.
- `changelog/v1.1.9.0.md` and `changelog/v1.1.10.0.md` took the lane's shorter sentences so all 13 skill changelogs pass `check_changelog_shape.py`. Packet 073 lands right after in the same push and renames the skill changelog files to `v0.1.x`, so those two files are now `changelog/v0.1.10.0.md` and `changelog/v0.1.11.0.md`. Any reference to the old file names is historical.

### Decisions recorded

| Decision | Recorded answer |
|----------|-----------------|
| Q1 | `typography.md` stays a reference at `references/app/typography.md`, with Key Sources at `app/AGENTS.md` and `app/design-system/styles/mapping.md`, default taken under the overnight directive, 2026-12-16 |
| Q2 | `app/AGENTS.md` keeps the sentence, drops the link and names `references/app/meeting-chat-architecture.md`, default taken under the overnight directive, 2026-12-16 |
| Q3 | Closed by the operator decision of 2026-12-14: no `remove` entry and no `UPSTREAM.json` edit, packet 076 retired the tooling |
| Q4 | `references/system-map.md` fixes the credential sentence and names the cleanup catalog fetch. The root `AGENTS.md` section 1 boundary wording stays the operator's text, default taken under the overnight directive, 2026-12-16 |
| Q5 | `meeting-chat-architecture.md` moves to `references/app/`, with its two database links corrected and the Time Turner anchor reduced to a sentence, default taken under the overnight directive, 2026-12-16 |
| Q6 | One `references/app/README.md` index plus one `app/` row and usage sentence in `references/README.md`, default taken under the overnight directive, 2026-12-16 |
| Q7 | Superseded by packet 073, which owns the 0.1.x changelog scheme |
| Q8 | `USER-GUIDE.md` moves to `references/user-guide.md` and all live links retarget, default taken under the overnight directive, 2026-12-16 |
| Q9 | The two playbook trees keep the split layout and the bullet contract as the accepted adaptation, and `check_playbook_scenarios.py` stays the validator, default taken under the overnight directive, 2026-12-16 |
| Q10 | `database-schema.md` stays in `app/` and conforms in place. `REVIEW.md` becomes `references/review-standards.md` and `code-conventions.md` becomes `references/code-conventions.md`, default taken under the overnight directive, 2026-12-16 |
| Q11 | `app/design-system/README.md` and `app/design-system/styles/mapping.md` stay in place, with `mapping.md` as the Style Reference, default taken under the overnight directive, 2026-12-16 |
| Q12 | The five app-bundled `SKILL.md` files stay in place unchanged, default taken under the overnight directive, 2026-12-16 |

### Shared landing and verification

The shared evidence for this landing batch covers packets 081, 072 and 073, which land together on one push. The orchestrator builds, renders the screenshot set and runs both gates on the final records commit, and copies `build.log`, `gate1.log` and `gate2.log` into `scratch/`. In these docs the line is the build and both gate runs at the landed commit. No counts are quoted here, and the orchestrator adds them in an evidence commit afterwards.

The hidden install is **deferred to the operator** (default taken under the overnight directive, 2026-12-16), because `fork.sh install` targets `/Applications/Skilled Transcriber.app` beside the earlier app under its former name with the same bundle ID, and the operator decides at 06:00.
<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:how-delivered -->
## How Was Delivered

| Stage | What happened |
|-------|---------------|
| Squash and landing | The lane's nine checkpoint commits and its review fix `695b9af` were squashed into one commit, `fcd1375`, with the packet Spec trailer. No push was performed by this records worker |
| App docs move | The eight notes became references under `references/app/` with an index, the `APP` route landed in `ROUTER.md` and `SKILL.md`, the inbound links and code comments were retargeted or reduced to sentences, 48 stale upstream files were deleted and the two keeps stayed byte-identical |
| Widened conformance | `USER-GUIDE.md`, `app/REVIEW.md` and `app/fork/code-conventions.md` became references, `app/database-schema.md` conformed in place, the front pages, contributing guide, code-folder READMEs, architecture, catalog and playbook trees conformed, and the changelog sentences were split for the shape check |
| Verification | The build and both gate runs at the landed commit are run by the orchestrator on the final records commit, with the screenshot render on the same commit and the counts added in an evidence commit afterwards |
| Deferred install and parked steps | The hidden install is deferred to the operator with the two-copy and bundle ID reason, and the parked and recorded open items are listed below |
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:verification -->
## Verification

| Check | Result |
|-------|--------|
| Landing commit | `fcd1375` `docs(skill): move the app docs into skill references` is one squashed commit on `main` in this clone and carries the packet Spec trailer. It squashes the lane's nine checkpoint commits and its review fix `695b9af`. No push was performed by this records worker |
| Build at the landed commit | In the Batch D binding commit `8fcfe2c` on 2026-12-17, which carries the 081, 072 and 073 Spec lines: `scripts/fork.sh build` printed its `ok` line (signature, com.skilled.transcriber, no update feed, LocalVQE, fork settings, fork markers, Shortcuts metadata) with `build exit=0`, and gate 1 and gate 2 each printed `Test run with 2329 tests in 218 suites passed`. `build.log`, `gate1.log` and `gate2.log` with `head=8fcfe2c` are in `scratch/`. No screenshot render ran at `8fcfe2c`, which changes no app file. The done-check passed every leg (11 OK, 0 FAIL) in the live tree at `8fcfe2c` |
| Screenshot render at the landed commit | The screenshot render at the landed commit is run by the orchestrator on the final records commit. Its counts are added in an evidence commit afterwards |
| Gate 1 and gate 2 at the landed commit | In the Batch D binding commit `8fcfe2c` on 2026-12-17, which carries the 081, 072 and 073 Spec lines: `scripts/fork.sh build` printed its `ok` line (signature, com.skilled.transcriber, no update feed, LocalVQE, fork settings, fork markers, Shortcuts metadata) with `build exit=0`, and gate 1 and gate 2 each printed `Test run with 2329 tests in 218 suites passed`. `build.log`, `gate1.log` and `gate2.log` with `head=8fcfe2c` are in `scratch/`. No screenshot render ran at `8fcfe2c`, which changes no app file. The done-check passed every leg (11 OK, 0 FAIL) in the live tree at `8fcfe2c` |
| Packet gate | Strict packet validation on this packet folder is part of the orchestrator's landing checks on the final records commit. The build and both gates at the landed commit are run by the orchestrator, with counts added in an evidence commit afterwards |
| Inventory and mapping | `spec.md` section 3 holds 58 rows reading 8 Reference, 0 Asset, 2 Keep and 48 Delete. `inventory.md` sections 1 to 11 hold the 704 and 695 baseline with the 8 vendored and 1 docs keep exclusions, and sections 12 and 13 record the live re-count of 1372 tracked markdown files with 688 outside `specs/` |
| References and routing | `references/app/` holds nine files with eight formatted references and an index. `ROUTER.md` maps `APP` to `references/app/README.md` and keeps `RECAP` on `references/recaps-and-actions.md`. `SMART ROUTING` measures 4 non-blank lines and 132 words at HEAD |
| App docs keeps | `app/docs` holds only `app/docs/dictation-recovery-dev-testing.md` and `app/docs/models/cleanup-models.json`, both byte-identical to the commit before `fcd1375`. The 48 Delete rows are absent, and the 8 moved Reference source notes now live under `references/app/` |
| Changelog shape | `fcd1375` splits long sentences in `changelog/v1.1.9.0.md` and `changelog/v1.1.10.0.md`, which packet 073 renamed to `changelog/v0.1.10.0.md` and `changelog/v0.1.11.0.md` in the same push. The orchestrator runs the changelog shape check over all 13 skill changelogs at the landed commit |
| Hidden install | Deferred to the operator (default taken under the overnight directive, 2026-12-16). `fork.sh install` targets `/Applications/Skilled Transcriber.app` beside the earlier app under its former name with the same bundle ID, and the operator decides at 06:00 |
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

1. **Hidden install deferred to the operator.** The shared landing batch leaves the hidden install to the operator (default taken under the overnight directive, 2026-12-16) because `fork.sh install` targets `/Applications/Skilled Transcriber.app` beside the earlier app under its former name with the same bundle ID, and the operator decides at 06:00.
2. **No separate 072 changelog entry.** `fcd1375` did not add a new release file. It shortened sentences in `changelog/v1.1.9.0.md` and `changelog/v1.1.10.0.md` so all 13 skill changelogs pass `check_changelog_shape.py`, and packet 073 renamed those two files to `changelog/v0.1.10.0.md` and `changelog/v0.1.11.0.md` in the same push.
3. **Root `AGENTS.md` boundary wording stays as written.** Q4 fixes `references/system-map.md` and `references/app/credential-storage.md`, while the root `AGENTS.md` section 1 sentence that says `config.json` holds API keys stays the operator's text and is recorded as an operator open item. `references/cli-capabilities.md` was not edited by this packet.
4. **Validation counts arrive after these records.** The build, the render and both gate runs at the landed commit are run by the orchestrator on the final records commit, with the counts added in an evidence commit afterwards. The scratch logs referenced by the packet tasks are not tracked in this clone.
5. **The squashed commit removes more paths from `app/docs` than the 48 Delete rows.** `fcd1375` removes 56 files from `app/docs`, namely the 48 Delete rows and the 8 Reference source notes that moved to `references/app/`, and leaves the 2 keeps.
6. **Parked steps.** No packet task is parked. The shared batch leaves the hidden install and the evidence counts with the operator and the orchestrator. The Q9 adaptation is recorded as accepted and no playbook leaf was converted to the 9-column row.
<!-- /ANCHOR:limitations -->

---

<!-- ANCHOR:files -->
## Files Changed in the Closing Records Commit

| File | Action | Purpose |
|------|--------|---------|
| `specs/system/010-app-fork-improvements/072-app-docs-to-skill-references/spec.md` | Modified | Closed the metadata, stated that all twelve questions are answered, kept the recorded defaults and the live re-count |
| `specs/system/010-app-fork-improvements/072-app-docs-to-skill-references/tasks.md` | Modified | Ticked every task and verification checklist line with evidence or a named waiver, updated the verification summary to 21/21 P0, 17/17 P1 and 2/2 P2 on 2026-12-17 |
| `specs/system/010-app-fork-improvements/072-app-docs-to-skill-references/checklist.md` | Modified | Closed every checklist line with evidence or a named waiver |
| `specs/system/010-app-fork-improvements/072-app-docs-to-skill-references/acceptance-criteria.md` | Modified | Every AC row Met with evidence, metadata closed 2026-12-17 and closure statement `Closeable: Yes` |
| `specs/system/010-app-fork-improvements/072-app-docs-to-skill-references/implementation-summary.md` | Created | Full closing summary with the landed commit, integration notes, verification table, deferred install, parked steps, known limitations and continuity metadata |
| `references/history-and-open-items.md` | Modified | Added the dated 2026-12-17 landing row with the commit, integration notes, the deferred hidden install and the packet reference |
| `specs/system/010-app-fork-improvements/spec.md` | Modified | Added the 072 phase row to the Phase Documentation Map |
<!-- /ANCHOR:files -->
