---
title: "Acceptance Criteria: upstream repin and merge tooling retired"
description: "The criteria this packet must satisfy before it may be closed, each one met, waived by a decision record, or superseded by one."
trigger_phrases:
  - "retire upstream repin acceptance criteria"
  - "phase 76 acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: upstream repin and merge tooling retired

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** `076-retire-upstream-repin`
**Level:** 2
**Status:** Closed 2026-12-16. Every box is closed: five waived by the operator's answer of 2026-12-16 and every criterion Met
**Date:** 2026-12-16
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given the inventory, When each row is read, Then every item has a path, a `file:line` and one verdict, and the delete, keep and rewrite sets cover every repin item | `spec.md` section 3, `scratch/worker-report.md` T001 and drift notes | Met | - |
| AC-002 | REQ-002 | Given the final tree, When `transcriber-app/fork` is listed, Then `UPSTREAM.json`, the repin-only tools, tests, map, delta and test data are gone, and no tracked script or doc imports or calls them | Landed tree `943ee16`, `scratch/worker-report.md` T010 to T012, `scratch/review.md` done-check static legs, amended leftover search exit 1 | Met | - |
| AC-003 | REQ-003 | Given `scripts/fork.sh`, When its text is searched, Then no `repin`, pin helper or `UPSTREAM.json` reference remains. `status` prints no base or upstream line, `repin` is refused, and `build` and `install` still work | `scratch/review.md` fork.sh static integrity and done-check static legs, landed `scripts/fork.sh` grep returns none, `scratch/build.log` and `scratch/gate1.log` at head `943ee16` | Met | - |
| AC-004 | REQ-003 | Given the build output, When `verify_app` runs, Then it still checks the signature, bundle ID, empty feed, LocalVQE, settings, fork markers and Shortcuts metadata | `scratch/build.log` line 710 ok line at head `943ee16`: signature, com.skilled.transcriber, no update feed, LocalVQE, fork settings, fork markers, Shortcuts metadata | Met | - |
| AC-005 | REQ-004 | Given the final tree, When the surviving validators and data are listed, Then `convention_check.py`, `check_catalog_anchors.py`, `check_playbook_scenarios.py`, their tests, `exclusions.txt`, `features.tsv`, `markers.json` and `settings.json` remain | Landed tree `943ee16` lists 8 conversion files plus `features.tsv`, `markers.json`, `settings.json`. `scratch/review.md` done-check static legs confirms the eight-file list | Met | - |
| AC-006 | REQ-005 | Given every legal notice, When `git diff` is read, Then root and app `LICENSE`, `NOTICE`, `DCO`, native licence and notice files are byte-identical, and attribution sentences remain in the docs | `scratch/review.md` legal checks passed from HEAD^ and BASE, `scratch/fix-report.md` item 3 restores the exact attribution wording, landed legal diff from `399acd3` to `943ee16` is empty | Met | - |
| AC-007 | REQ-006 | Given every current doc and script, When the leftover search runs, Then no doc or script describes a pin, a repin, a `remove` list or a merge procedure, and the upstream base appears only once as history in the ideas note or README | `scratch/fix-report.md` Verification records the amended leftover `git grep` printed nothing with exit 1, rerun on `943ee16` exit 1, operator decision `Mixed` of 2026-12-16 in `spec.md` section 8 | Met | - |
| AC-008 | REQ-007 | Given `references/upstream-ideas.md`, When it is read, Then it is short, indexed in `references/README.md`, links resolve, and it describes reviewing upstream for ideas without a merge step | `scratch/worker-report.md` T028, `scratch/review.md` links resolve and file indexed, check-markdown-links reports 0 broken links | Met | - |
| AC-009 | REQ-008 | Given the final tree, When the gate runs twice, Then both pass with the baseline test and suite counts, and the three checkers and surviving tool tests print their baselines | `scratch/gate1.log` and `scratch/gate2.log` both passed with 2321 tests in 213 suites at head `943ee16`, `scratch/checkers.log` Ran 103 tests OK, three checkers rerun on the current landed tree match the recorded current baseline `entries=276 anchors=991 violations=1`, `scenarios=276 entries=276 violations=0`, `violations=0` | Met | - |
| AC-010 | REQ-009 | Given the final tree, When the doc checks run, Then the link checker is clean, edited docs have no `render_*` warning, `check_changelog_shape.py` prints `fail=0`, `package_skill.py --check` holds its baseline, and this packet prints `RESULT: PASSED` | Doc checks pass: `check-markdown-links.cjs` reports `700 files, 3077 links checked, 0 broken`, exit 0; `validate_document.py references/upstream-ideas.md` prints `VALID`, exit 0, no `render_*` warning (one `document_type_fallback` warning); `check_changelog_shape.py transcriber-app/changelog/README.md` prints `PASS` and `SUMMARY files=1 pass=1 fail=0`, exit 0; `package_skill.py --check` on a copy named `sk-cli-skilled-transcriber` prints `Result: PASS`, exit 0. `validate.sh --strict` printed `RESULT: PASSED` with `Errors: 0  Warnings: 0`, exit 0, read on 2026-12-16 before these closing-record edits. A rerun after the edits can fail only on GENERATED_METADATA; the orchestrator repairs the generated metadata | Met | - |
| AC-011 | REQ-010 | Given the final tree, When `git status` is read, Then only intended files changed, completed spec packets and old history rows are untouched, and one dated history row records the retirement | Landed diff `399acd3` to `943ee16`, `scratch/review.md` commit scope, history diff adds one 2026-12-16 row and removes none. One unrelated pre-existing working-tree edit at `transcriber-app/design-system/styles/raycast/DESIGN.md` is untouched | Met | - |
| AC-012 | REQ-011, REQ-012 | Given the catalog and playbook entries, When they are checked, Then each is updated or recorded as no change. Given the phase log, Then no commit, stage, push or install ran before the operator's go-ahead and no private file was read | `scratch/worker-report.md` T026 records no change needed, line 5 records no database or meeting operation, `scratch/fix-report.md` records the review fixes, `scratch/install.log` records the hidden install after landing, `git diff --cached` is empty | Met | - |

### Status values

| Value | Meaning |
|-------|---------|
| `Met` | Verified. The Verification cell names evidence that was actually observed. |
| `Unmet` | Not yet satisfied. Blocks closure. |
| `Waived` | Deliberately not pursued. Requires an ADR in the Waiver cell. |
| `Superseded` | Replaced by a different criterion or decision. Requires an ADR in the Waiver cell. |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** Yes

Every criterion is Met and every box is closed. The operator answered "Record waivers, close (Recommended)" on 2026-12-16. Five boxes are waived by that answer:
- T003: fork.sh status before the change was never captured; the ok line and test counts are reconstructed in scratch/baseline.txt.
- T005: git status before the change was never captured; legal hashes are reconstructed exactly from git in scratch/legal-before.txt.
- T025: moved to packet 073, which owns the version scheme and already lists changelog/README.md.
- CHK-031: the loop's hidden install at 2026-12-16 21:34 quit and relaunched Skilled Transcriber, by the loop's install rule.
- CHK-051: the review fix changed transcriber-app/native/ai-elements-swift/tests/ai-elements-swift-tests/README.md to drop a stale repin-step sentence.

T045 and AC-010 closed on validation: `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/010-app-fork-improvements/076-retire-upstream-repin --strict` printed `RESULT: PASSED` with `Errors: 0  Warnings: 0`, exit 0, read on 2026-12-16. A rerun after these closing-record edits can fail only on GENERATED_METADATA; the orchestrator repairs the generated metadata. The doc gate fixes remain in the working tree: `references/upstream-ideas.md` wraps the upstream URL as a link and `transcriber-app/changelog/README.md` splits the semicolon sentence.

**RecC lane closure (2026-12-18):** the generated graph metadata and description were regenerated from the current packet docs and strict validation printed `RESULT: PASSED` with `Errors: 0  Warnings: 0`. The landed tree is at HEAD under the current paths: `app/` after `074-flatten-app-layout` and `078-fork-rebrand-and-sponsor-removal`, the root changelog renamed by `073-prerelease-version-renumber` (the exempt old release note now sits at `changelog/v0.1.5.0.md:23`), and `app/fork/conversion/` holds the three checkers plus `081-public-readme-and-docs-marketing`'s `check_readme_images.py` and its test. All five legal notices exist, `references/upstream-ideas.md` is indexed at `references/README.md:37`, and a leftover search at HEAD only hits `THIRD-PARTY-NOTICES:18`, `changelog/v0.1.5.0.md:23`, the exempt test comments and the active history rows. No operator item remains.
<!-- /ANCHOR:closure -->
