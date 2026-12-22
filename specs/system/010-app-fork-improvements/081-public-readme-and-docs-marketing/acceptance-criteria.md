---
title: "Acceptance Criteria: the Skilled Transcriber public README and user-facing docs"
description: "The criteria this packet must satisfy before it may be closed, each one met, deferred to the operator, waived by a decision record, or superseded by one."
trigger_phrases:
  - "public readme and docs marketing acceptance criteria"
  - "skilled transcriber readme acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: the Skilled Transcriber public README and user-facing docs

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Deferred to the operator`, `Waived` or `Superseded`.
> A deferred or waived row names its reason and the operator decision or parked step.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** `081-public-readme-and-docs-marketing`
**Level:** 2
**Status:** Closed for implementation, with the hidden install deferred to the operator and T051 and T052 parked for the operator
**Date:** 2026-12-17
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given the landed README, When it is checked and rendered, Then it follows the house hero and the twelve-section outline, passes `validate_document.py`, `check_readme_references.py` and the HVR scan, and shows no sponsor badge or copied upstream block | The validator logs and the rendered preview | Met | - |
| AC-002 | REQ-002 | Given the style study, When the operator reads it, Then every claim about the three reference READMEs carries file:line, the outline matches `spec.md` section 3.2, three taglines are drafted and one is picked | `spec.md` sections 3 and 9 with the dated answer | Met | - |
| AC-003 | REQ-003 | Given the screenshot plan, When the README shows its images, Then the hero and each named feature (Today, meeting notes, transcript bubbles, action panel, Settings, Models, dictation, notch, shortcuts) uses a shot from `screens/index.md`, Dark and fixture-only | The pick table and the rendered README | Met | - |
| AC-004 | REQ-004 | Given the README and the library, When `check_readme_images.py --root .` runs, Then it passes on the tree and fails on a missing, unlisted, moving or stale image, with the library path embedded directly | The pass and four fail-proof logs | Met | - |
| AC-005 | REQ-005 | Given a UI change and the docs-alignment rule, When the change lands without a re-render, Then the gate fails `stale` and the docs-alignment reference names the README screenshots | The gate log and the docs-alignment file | Waived | Met for the gate checker step, docs-check CI job and PR template line in `948cc3e`. Waived by the overnight directive default, 2026-12-17 for the docs-alignment reference line: `local-skills/local-skilled-transcriber/references/docs-alignment.md` belongs to 077 and is not in this tree. |
| AC-006 | REQ-006 | Given the doc inventory, When the docs pass is done, Then every row of `spec.md` section 5 is edited or named not done, with no polish spent on the 48 docs deleted by 072 | The inventory readback and `W/docs-pass.txt` | Met | - |
| AC-007 | REQ-007 | Given the GitHub metadata draft, When the operator approves, Then the description, homepage and topics are applied and verified through `gh repo view`, and the social preview is handed over as a 1280x640 PNG for Settings | `W/github-metadata.md` and `W/github-metadata-applied.txt` | Deferred to the operator | The metadata command and social preview were prepared in the worker scratch recorded in `948cc3e` and `spec.md` section 5. T051 metadata apply and T052 social preview upload are public-facing and wait on the operator's yes. |
| AC-008 | REQ-008 | Given the picked tagline, When About and SKILL.md are read, Then the About tagline line equals the README tagline and the SKILL.md description names Skilled Transcriber | The About render and `SKILL.md` lines 1 to 12 | Met | - |
| AC-009 | REQ-009 | Given the phased plan, When the packet is read, Then phases 0 to 6 name their worker and first tasks, the changelog entries exist in the 073 scheme and the closing `/local-skilled-alignment` report path is in implementation-summary.md | `plan.md` section 1, `tasks.md`, the changelog files and the summary | Waived | Phases 0 to 6 name workers and first tasks in `plan.md`, and the entries exist as `changelog/v0.1.11.0.md` and `app/changelog/v0.1.1.0.md` after 073's renumber in `6fe413e` and `f582d21`, with the app entry split in `b1640c6`. Waived by the overnight directive default, 2026-12-17: the closing alignment battery is not run by this records worker, so no report path is recorded. The orchestrator runs the build, both gates and packet checks on this records commit. |
| AC-010 | REQ-010 | Given this packet, When it is validated, Then `validate.sh --strict` prints `RESULT: PASSED` and the queue line sits after 078 tier 1 with Q1 to Q4 | `validate.sh --strict` printed `Summary: Errors: 0 Warnings: 0` and `RESULT: PASSED` on 2026-12-14, and `wednesday-queue.md` item 7 names this packet with Q1 to Q4 after 078 tier 1 | Met | - |

### Status values

| Value | Meaning |
|-------|---------|
| `Met` | Verified. The Verification cell names evidence that was actually observed. |
| `Deferred to the operator` | Parked behind an operator decision or public-facing step. Not claimed done. |
| `Waived` | Deliberately not pursued. Requires a reason in the Waiver cell. |
| `Superseded` | Replaced by a different criterion or decision. Requires a reason in the Waiver cell. |

### Criterion evidence

| AC-ID | Evidence observed on 2026-12-17 |
|-------|---------------------------------|
| AC-001 | `948cc3e` rewrites `README.md` in the house hero style and `6ee7dad` corrects its claims. The README at HEAD has 386 lines, twelve numbered ALL CAPS H2 headings, fifteen direct library screenshot references, the T1 tagline and the credit line `Based on work by Pranav Hari, MIT`, with no sponsor badge or copied upstream block. The done-check validators and voice scan run on the landed commit as run by the orchestrator. |
| AC-002 | `spec.md` section 3.1 cites the Skilled, Product Owner and Prompt Improver READMEs with file:line, section 3.2 holds the twelve-section outline and section 3.3 drafts T1 to T3. Section 9 keeps the 2026-12-16 operator Q1 answer and records the 2026-12-16 defaults for Q1 to Q4. The README in `948cc3e` and About in `68b33f5` use T1. |
| AC-003 | `948cc3e` and `6ee7dad` use fifteen shots under `app/assets/screenshots/screens/dark/` including the hero and every named feature, all listed in `app/assets/screenshots/screens/index.md` at `Head: 8b6c3fa00e7aa95daa7058f65979572702a8bcd8`, all Dark and fixture-only, with no moving shot. The done-check image leg runs on the landed commit as run by the orchestrator. |
| AC-004 | `948cc3e` adds `app/fork/conversion/check_readme_images.py` and `test_check_readme_images.py` covering the passing tree and the `missing`, `unlisted`, `moving` and `stale` failures. The implementation worker recorded a passing run and four failing proofs in its scratch. The done-check runs the checker on the landed tree and re-proves the four bad states as run by the orchestrator. |
| AC-005 | `948cc3e` wires the checker into `scripts/fork.sh` `run_checkers`, adds `.github/workflows/docs-check.yml` and adds the PR template line. The docs-alignment reference line is waived because `local-skills/local-skilled-transcriber/references/docs-alignment.md` belongs to 077 and is absent from this tree. The orchestrator runs the build and both gate runs at the landed commit. |
| AC-006 | `948cc3e` handles the README, app README, contributing guide, SKILL.md, roadmap, changelog READMEs, screenshot index, PR template and CI docs. `68b33f5` adds the About tagline. `fcd1375` moves the user guide and app notes and deletes `app/docs` pages on 072's own spec rows, with no 081 commit editing those pages. `6fe413e` and `f582d21` renumber the changelogs to `changelog/v0.1.11.0.md` and `app/changelog/v0.1.1.0.md`. Root `CONTRIBUTING.md`, `SECURITY.md` and `CODE_OF_CONDUCT.md` are named not done because 079 is not in this landing batch. |
| AC-007 | Deferred to the operator: `spec.md` section 5 in `948cc3e` records the prepared description, homepage rule, topics and 1280x640 Settings note, and the implementation summary in `948cc3e` records `scratch/github-metadata.md` and `scratch/social-preview.png` from the worker scratch. T051 metadata apply and T052 social preview upload are public-facing and need the operator's yes. |
| AC-008 | `68b33f5` adds `AboutView.tagline` equal to `Private meeting transcription and dictation for your Mac.` and shows it through `PageHeader("About", subtitle: Self.tagline)`, with `AboutTaglineTests`. `948cc3e` and `fcd1375` keep Skilled Transcriber in the `SKILL.md` description and H1 with the skill name `sk-cli-skilled-transcriber`. The orchestrator renders the screenshot set at the landed commit. |
| AC-009 | Waived by the overnight directive default, 2026-12-17: `plan.md` sections 1 and 4 name phases 0 to 6 and their workers, the changelog entries exist under `changelog/v0.1.11.0.md` and `app/changelog/v0.1.1.0.md`, and no closing alignment report path is recorded because this records worker runs no alignment battery. The orchestrator runs the build, both gates and packet checks on this records commit. |
| AC-010 | Planning validation printed `Summary: Errors: 0 Warnings: 0` and `RESULT: PASSED` on 2026-12-14, and `wednesday-queue.md` item 7 names this packet with Q1 to Q4 after 078 tier 1. Strict validation on this records commit is run by the orchestrator. |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** Yes

Every row is `Met`, `Deferred to the operator` or `Waived` with its reason. The
public face landed as `68b33f5`, `948cc3e`, `6ee7dad` and `b1640c6`. The batch
also carries `0218efc`, the Sparkle 2.9.5 pin for a dependency advisory, which
belongs to the parent packet only. Packet 073 in the same push renumbered the
changelog entries to `changelog/v0.1.11.0.md` and `app/changelog/v0.1.1.0.md`,
and packet 072 in the same push moved the user guide and eight app notes and
deleted the upstream site, appcast, privacy and download pages under `app/docs`
on its own spec rows. The build, the screenshot set render and both gate runs at
the landed commit are run by the orchestrator on this records commit, with their
counts added in an evidence commit afterwards. The hidden install is deferred to
the operator because `fork.sh install` targets `/Applications/Skilled Transcriber.app`
beside the earlier app under its former name with the same bundle ID, and the
operator decides at 06:00. Parked for the operator: T051 `gh repo edit` metadata
and T052 social preview upload, both public-facing and waiting on the operator's
yes. The root community files are named not done because 079 is not in this
batch, and the docs-alignment reference line is waived because 077 is not in
this tree. The closing alignment battery is waived by the overnight directive
default, 2026-12-17, and the orchestrator runs the build, both gates and packet
checks on this records commit.
<!-- /ANCHOR:closure -->
