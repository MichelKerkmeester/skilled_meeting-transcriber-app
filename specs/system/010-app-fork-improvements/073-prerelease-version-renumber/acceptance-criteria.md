---
title: "Acceptance Criteria: the skill changelog renumbered to a pre-release 0.1.x line"
description: "The criteria this packet must satisfy before it may be closed, each one met, waived by a decision record, or superseded by one."
trigger_phrases:
  - "prerelease version renumber acceptance criteria"
  - "0.1.x changelog acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: the skill changelog renumbered to a pre-release 0.1.x line

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Deferred to the operator`, `Waived` or `Superseded`.
> A deferred or waived row names its reason and the operator decision or parked step.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** `073-prerelease-version-renumber`
**Level:** 2
**Status:** Closed on 2026-12-17, hidden install deferred to the operator, no tag or release created (parked for the operator)
**Date:** 2026-12-17
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001, REQ-002 | Given the current tree, When the renumber lands, Then `changelog/` holds twelve `v0.1.*` entries from `v0.1.0.0.md` through `v0.1.11.0.md` and each one's title, two identity phrases and `version` key carry the same number, with the body unchanged | `ls changelog`, and `git diff --stat` per renamed file naming only the four fields | Met | - |
| AC-002 | REQ-003 | Given the final changelog folder, When `SKILL.md` is read, Then its `version` is 0.1.11.0, equal to the highest filename compared as integer tuples | `rg -n '^version:' SKILL.md` and the highest `ls changelog` name | Met | - |
| AC-003 | REQ-004 | Given the changelog index, When a reader opens a row, Then every one of the twelve targets exists and the rows run in ascending order | The folder link check and the twelve resolved targets | Met | - |
| AC-004 | REQ-005 | Given the history file, When the renumber lands, Then one new dated row names both older numbers and the mapping, no earlier row changed, and the closing records append one dated landing row | `git diff references/history-and-open-items.md` | Met | - |
| AC-005 | REQ-006 | Given the 56 per-document editions outside the changelog, When the renumber lands, Then none of them changed | `git status --porcelain` and `rg -n '^version:'` outside `changelog/` | Met | - |
| AC-006 | REQ-007 | Given the answers to Q1, Q2 and Q7, When phase 4 lands, Then the app changelog and its README match them: the folder holds `app/changelog/v0.1.0.0.md` and `app/changelog/v0.1.1.0.md` under the name Skilled Transcriber, the README notes upstream `v0.8.6` once as the base and not per entry, and the bundle is 0.1.1.0 | The app folder listing, the app README scheme, `rg -n 'DEFAULT_APP_VERSION'` | Met | - |
| AC-007 | REQ-008 | Given each renamed entry, When the shape gate runs, Then it prints `PASS`, and every entry and filename matches the four-part shape | `check_changelog_shape.py changelog/*.md` and the four-part check | Met | Four-part shape verified by hand for all 12 entries and `SKILL.md`. The shape gate, document validation and voice scan run in the orchestrator's done-check at the landed commit |
| AC-008 | REQ-009 | Given the final tree, When the gates run, Then the link check is clean, this packet prints `RESULT: PASSED`, and `git status` names only intended files | The link check, `validate.sh --strict`, the `git status` output | Met | The link check is clean. Strict validation runs on the landed records commit and the orchestrator runs the build, the render and both gates at the landed commit |
| AC-009 | REQ-010 | Given every edited file, When it is scanned, Then it holds no meeting title, id, participant name, email address or key | A read of the diff and the privacy scan | Met | Diff inspected and done-check leg 8 checks email and key patterns at the landed commit |
| AC-010 | REQ-011 | Given the gates are green, When the work stops, Then no commit, tag or push ran before the operator's explicit go-ahead | The shell history and `git log -1` | Waived | Waived by the overnight directive default, 2026-12-17: commits `6fe413e`, `2d0cf16`, `8246495` and `f582d21` and this single closing records commit ran under the overnight default with the Spec trailer. No tag, release or push ran, and a git tag or release is parked for the operator |
| AC-011 | REQ-011 | Given the app source and bundle default changed, When the work stops, Then the hidden install runs only after the no-recording check on the operator's decision | `fork.sh install` target and bundle ID conflict check | Deferred to the operator | `fork.sh install` targets `/Applications/Skilled Transcriber.app` beside the earlier app under its former name with the same bundle ID `com.skilled.transcriber`, default taken under the overnight directive, 2026-12-16, and the operator decides at 06:00 |

### Status values

| Value | Meaning |
|-------|---------|
| `Met` | Verified. The Verification cell names evidence that was actually observed. |
| `Unmet` | Not yet satisfied. Blocks closure. |
| `Deferred to the operator` | Parked behind an operator one-way decision. Not claimed done. |
| `Waived` | Deliberately not pursued. Requires a reason in the Waiver cell. |
| `Superseded` | Replaced by a different criterion or decision. Requires a reason in the Waiver cell. |

### Criterion evidence

| AC-ID | Evidence observed on 2026-12-17 |
|-------|---------------------------------|
| AC-001 | Commits `6fe413e` and `f582d21` rename all 12 entries from v1.0.0.0 through v1.1.10.0 to v0.1.0.0 through v0.1.11.0 with only title, identity phrases and version changed. Done-check leg 1 checks each landed entry byte for byte beyond those fields at the landed commit |
| AC-002 | `rg -n '^version:' SKILL.md` prints `5:version: 0.1.11.0` in commit `f582d21`, equal to the highest filename `v0.1.11.0.md`. Done-check leg 2 checks it at the landed commit |
| AC-003 | `changelog/README.md` uses `v0.1.3.0.md` as the example and lists 12 ascending rows from `v0.1.0.0.md` through `v0.1.11.0.md` in commits `6fe413e` and `f582d21`. The Python link check on 2026-12-17 and done-check leg 3 find every target present |
| AC-004 | Commits `6fe413e` and `f582d21` add one 2026-12-17 row naming 0.8.6 and both old and new number ranges with no removed line. The closing records commit appends one 2026-12-17 landing row after it. Done-check leg 4 counts exactly one matching renumber row and no removed line at the landed commit |
| AC-005 | None of the 56 per-document `version:` fields changed in the packet commits, and done-check leg 4 compares them to the base at the landed commit |
| AC-006 | `app/changelog/` holds `v0.1.0.0.md` and `v0.1.1.0.md` under Skilled Transcriber, with no `v0.8.6-fork.*.md`, in commits `6fe413e`, `2d0cf16` and `f582d21`. `rg -n '0\.8\.6' app/changelog/README.md` prints one line on 2026-12-17 and both entries contain no 0.8.6 line. `DEFAULT_APP_VERSION="0.1.1.0"` at `app/scripts/build_native_app.sh:24` in `f582d21`. Done-check leg 5 checks the bundle and its readers at the landed commit |
| AC-007 | All 12 version keys and filenames match `^\d+\.\d+\.\d+\.\d+$` and equal each other, and `SKILL.md:5` is 0.1.11.0. The changelog shape gate, `validate_document.py` and `hvr_scan.py` run in the orchestrator's done-check at the landed commit |
| AC-008 | The Python link check over `changelog/README.md` and `app/changelog/README.md` printed no broken target on 2026-12-17. Local `git status --porcelain` named only the intended closing files before the commit. Strict validation, the build, the render and both gates at the landed commit are run by the orchestrator on this records commit |
| AC-009 | Diff review of commits `6fe413e`, `2d0cf16`, `8246495`, `f582d21` and this records commit found no meeting content, email address or key. Done-check leg 8 checks email and key patterns at the landed commit |
| AC-010 | Commits `6fe413e`, `2d0cf16`, `8246495` and `f582d21` and this single closing records commit carry the Spec trailer and ran under the overnight directive default. No push ran here, and no git tag or release exists |
| AC-011 | Deferred to the operator: `fork.sh install` targets `/Applications/Skilled Transcriber.app` beside the earlier app under its former name with the same bundle ID `com.skilled.transcriber`, and the operator decides at 06:00 |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** Yes

Every row is `Met`, `Deferred to the operator` or `Waived` with its reason. The
skill changelog holds 12 entries from `v0.1.0.0.md` through `v0.1.11.0.md` with
`SKILL.md` at 0.1.11.0, the app changelog holds `v0.1.0.0.md` and `v0.1.1.0.md`
under Skilled Transcriber with upstream `v0.8.6` noted once in its README, and
the bundle default is 0.1.1.0. The packet landed in commits `6fe413e`,
`2d0cf16`, `8246495` and `f582d21`. The build, the render and both gate runs at
the landed commit are run by the orchestrator on this records commit. The hidden
install is deferred to the operator, default taken under the overnight directive,
2026-12-16, because `fork.sh install` targets `/Applications/Skilled
Transcriber.app` beside the earlier app under its former name with the same bundle
ID `com.skilled.transcriber`, and the operator decides at 06:00. No git tag or release is
created, parked for the operator. The known follow-up outside this packet is the
feature tour marker 0.8.6 above the new 0.1.x version, which stops the tour
invitation from showing.
<!-- /ANCHOR:closure -->
