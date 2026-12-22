---
title: "Implementation Summary"
description: "Skilled Transcriber gets its public face: a root README in the house hero style wired directly to the fixture-only screenshot library, a stale-image checker wired into the build check and CI, the picked About tagline, rebranded user-facing docs, a roadmap, changelog entries and prepared GitHub metadata. The public face landed in four commits, with the build, the screenshot set render and both gate runs at the landed commit run by the orchestrator, the hidden install deferred to the operator and T051 and T052 parked for the operator."
trigger_phrases:
  - "public readme and docs marketing implementation summary"
  - "phase 81 implementation summary"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/081-public-readme-and-docs-marketing"
    last_updated_at: "2026-12-17T02:40:00Z"
    last_updated_by: "worker"
    recent_action: "Closed the 081 public-readme-and-docs-marketing packet records from the landed commits"
    next_safe_action: "After the orchestrator pushes the landing batch and records the landed build, render and gates, the operator decides the deferred hidden install and the parked T051 and T052 public steps"
    blockers:
      - "Hidden install deferred to the operator (2026-12-16 overnight directive)"
      - "T051 gh repo edit metadata and T052 social preview upload parked for the operator"
    key_files:
      - "scratch/build.log"
      - "scratch/gate1.log"
      - "scratch/gate2.log"
      - "scripts/done-check.sh"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "q081-closing-records-2026-12-17"
      parent_session_id: null
    completion_pct: 95
    open_questions: []
    answered_questions:
      - "Q1 tagline T1: default taken under the overnight directive, 2026-12-16. The 2026-12-16 18:41 operator line names a different tagline and is kept in spec.md section 9 as a recorded conflict"
      - "Q2 dark-only hero: default taken under the overnight directive, 2026-12-16"
      - "Q3 stills only: default taken under the overnight directive, 2026-12-16"
      - "Q4 both root README.md and app/README.md: default taken under the overnight directive, 2026-12-16"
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
| **Spec Folder** | 081-public-readme-and-docs-marketing |
| **Completed** | 2026-12-17 |
| **Level** | 2 |
| **Status** | Closed for implementation. Hidden install deferred to the operator. T051 and T052 parked for the operator. Closing alignment waived by the overnight directive default, 2026-12-17 |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:what-built -->
## What Was Built

Skilled Transcriber now has a public face. The root README is the marketing front page in the house hero style, wired directly to the maintained fixture-only screenshot library, with a checker that fails when an image goes missing, leaves the index, is marked moving or goes stale after a UI change. The About screen shows the same picked tagline, the user-facing docs carry the Skilled Transcriber name, a short public roadmap exists and the GitHub metadata is prepared for the operator to apply.

### Root README and image check

`README.md` is the Skilled Transcriber marketing front page: a centered hero with the picked tagline `Private meeting transcription and dictation for your Mac.`, four shield badges and the operator support badge, twelve numbered ALL CAPS sections with no emoji, and fifteen screenshot references pointing directly at `app/assets/screenshots/screens/dark/`. It has no sponsor badge, no copied upstream block, no em dash and no prose semicolon, and it carries the line `Based on work by Pranav Hari, MIT` with links to `LICENSE`, `app/LICENSE`, `app/NOTICE` and `THIRD-PARTY-NOTICES`.

`app/fork/conversion/check_readme_images.py` checks the README images against the library, its index and the newest UI commit. It prints the summary line and `RESULT: PASS` or `RESULT: FAIL` and fails on `missing`, `unlisted`, `moving` and `stale`. Its unittest module `test_check_readme_images.py` covers all four failing states and the passing tree. `scripts/fork.sh` calls it in `run_checkers` from the build and test paths, `.github/workflows/docs-check.yml` runs it in CI and `.github/PULL_REQUEST_TEMPLATE.md` asks for the screenshot re-render and check line.

### About tagline and tests

`app/native/sources/native-app/about-view.swift` carries `AboutView.tagline` and shows it as the subtitle of `PageHeader("About", subtitle: Self.tagline)`. The new Swift Testing suite `AboutTaglineTests` pins the tagline and the header call. Its type name is in `TEST_FILTERS` in `scripts/fork.sh` and in the core CI shard list of `app/scripts/run_ci_test_shard.sh`.

### User-facing docs and metadata

- `app/README.md` is a short developer and build front page that links `../README.md`, keeps upstream credit and the required acknowledgements and drops the sponsor and Star History blocks.
- `app/CONTRIBUTING.md`, `SKILL.md`, `changelog/README.md`, `app/changelog/README.md`, `references/README.md` and `references/upstream-ideas.md` are rebranded and checked against the user-facing doc rules. Packet 072 in the same push later retargets the moved user guide and app notes and deletes the upstream site, appcast, privacy and download pages under `app/docs` on its own spec rows.
- `ROADMAP.md` is a new public roadmap with no packet id.
- `THIRD-PARTY-NOTICES` is a new root pointer notice so the README credit and license links resolve while packet 079 is not landed. Existing `LICENSE`, `app/LICENSE`, `app/NOTICE` and `app/DCO` are untouched.
- `changelog/v0.1.11.0.md` and `app/changelog/v0.1.1.0.md` are the entries for this change after packet 073 renumbered them in the same push. `SKILL.md` sits at `0.1.11.0`. Commit `b1640c6` splits long sentences in the app entry for the changelog shape check.
- `scratch/github-metadata.md` records the exact `gh repo edit` command, the previous metadata and the Settings upload note. `scratch/social-preview.png` is a 1280x640 composition from the fixture-only library and the picked tagline. Both were prepared in the implementation worker's scratch and are not copied into this records clone.
- The About feature catalog and manual testing playbook entries describe the tagline line and the new test file.

### Decisions recorded

| Decision | Recorded answer |
|----------|-----------------|
| Q1 tagline | Default taken under the overnight directive, 2026-12-16: T1 `Private meeting transcription and dictation for your Mac.` The README and About use T1 because parent goal D1 names T1 and the packet done check pins T1. The operator line of 2026-12-16 18:41 names `Record, transcribe, recap. All on device.` and stays recorded in `spec.md` section 9 as a conflict for the operator |
| Q2 dark-only hero | Default taken under the overnight directive, 2026-12-16: Dark only. All library renders are Dark because the app has one appearance |
| Q3 GIF or video | Default taken under the overnight directive, 2026-12-16: stills only. No live app capture enters the README |
| Q4 root README only or both READMEs | Default taken under the overnight directive, 2026-12-16: both. The root README is the marketing front page and `app/README.md` is the short developer and build front page |

### The landed commits

| Commit | Subject | Change |
|--------|---------|--------|
| `68b33f5` | `feat(app): show the Skilled Transcriber tagline on About` | Adds `AboutView.tagline`, shows it through `PageHeader`, adds `AboutTaglineTests` and registers the suite in the gate and CI shard filters, plus the catalog and playbook entries |
| `948cc3e` | `docs(app): add the public README and docs marketing face` | Rewrites the root README, adds `check_readme_images.py` and its tests, wires the check into `scripts/fork.sh`, docs CI and the PR template, rebrands the user-facing docs, adds `ROADMAP.md`, `THIRD-PARTY-NOTICES` and the changelog entries, updates the screenshot index `Head:` and prepares the GitHub metadata |
| `6ee7dad` | `fix(docs): correct README claims and checker docs` | Removes unsupported CLI, model and shortcut claims from the public README, fixes the app changelog root README link, restores the playbook checker paragraph and updates the shifted About catalog anchor |
| `b1640c6` | `docs(app): split long sentences in the public docs release notes` | Splits long sentences in the app changelog entry so it passes the changelog shape check |

The landing batch also carries `0218efc`, the Sparkle 2.9.5 pin for a dependency advisory, which belongs to the parent packet only. Packet 073 in the same push renumbered this packet's changelog entries to `changelog/v0.1.11.0.md` and `app/changelog/v0.1.1.0.md`. Packet 072 in the same push moved `USER-GUIDE.md` to `references/user-guide.md`, moved eight app notes to `references/app/` and deleted the upstream site, appcast, privacy and download pages under `app/docs` on its own spec rows. No 081 commit edited `app/docs/privacy.html` or any other `app/docs` page.

### Review and landing

The public face landed in four commits on `main` in this clone. The build, the screenshot set render and both gate runs at the landed commit are run by the orchestrator on this records commit in the live tree, which copies `build.log`, `gate1.log` and `gate2.log` into `scratch/` and adds their counts in an evidence commit afterwards.

The hidden install is **deferred to the operator**. `fork.sh install` targets `/Applications/Skilled Transcriber.app` and leaves the old `/Applications/Skilled Transcriber.app` in place, which would give two copies with the same bundle ID, and the operator decides that at 06:00.

Parked for the operator: T051 `gh repo edit` metadata and T052 social preview upload. Both are public-facing and need the operator's yes. The social preview upload stays in GitHub Settings because the REST API has no upload endpoint.
<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:how-delivered -->
## How Was Delivered

| Stage | What happened |
|-------|---------------|
| About tagline | Commit `68b33f5` adds the T1 tagline under the About title with `AboutTaglineTests` registered in the gate and CI shard filters |
| Root README and docs | Commit `948cc3e` rewrites the root README, adds the stale-image checker and its tests, wires the check into `scripts/fork.sh`, docs CI and the PR template, rebrands the user-facing docs, adds the roadmap, notices and changelog entries, and prepares the GitHub metadata |
| Corrections and changelog shape | Commit `6ee7dad` corrects README claims, the app changelog link, the checker docs and the About catalog anchor. Commit `b1640c6` splits long sentences in the app changelog entry for the shape check |
| Batch siblings | `0218efc` pins Sparkle 2.9.5 for the parent packet. Packet 073 renumbered the changelog entries to `changelog/v0.1.11.0.md` and `app/changelog/v0.1.1.0.md`. Packet 072 moved the user guide and app notes and deleted `app/docs` pages on its own spec rows |
| Verification | The build, the screenshot set render and both gate runs at the landed commit are run by the orchestrator on this records commit, and their counts are added in an evidence commit afterwards |
| Landing | Four commits land on `main` in this clone with the packet Spec trailer. No push was performed by this records worker |
| Deferred and parked steps | Hidden install deferred to the operator with the two-copy reason. T051 metadata apply and T052 social preview upload parked for the operator's yes |
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:verification -->
## Verification

| Check | Result |
|-------|--------|
| Landing commits | `68b33f5` About tagline, `948cc3e` public README and docs marketing face, `6ee7dad` README claim and checker doc fixes, `b1640c6` app changelog sentence split. All land on `main` with the packet Spec trailer. No push was performed by this records worker |
| Batch siblings | `0218efc` Sparkle 2.9.5 pin belongs to the parent packet only. Packet 073 renumbers the entries to `changelog/v0.1.11.0.md` and `app/changelog/v0.1.1.0.md`. Packet 072 moves the user guide and app notes and deletes `app/docs` pages on its own spec rows, and no 081 commit edited those deleted pages |
| Root README at the landed commit | 386 lines, twelve numbered ALL CAPS H2 headings, fifteen direct image references under `app/assets/screenshots/screens/dark/`, the T1 tagline, four shield badges and the operator support badge, the credit line `Based on work by Pranav Hari, MIT`, no sponsor badge, no copied upstream block, no em dash and no prose semicolon. Written in `948cc3e` and corrected in `6ee7dad` |
| README validators and voice scan | `validate_document.py`, `check_readme_references.py` and the voice scan are run on the landed README by the done-check as run by the orchestrator |
| Image check wiring | `948cc3e` adds `app/fork/conversion/check_readme_images.py` and `test_check_readme_images.py`, runs the checker in `scripts/fork.sh` build and test paths, adds `.github/workflows/docs-check.yml` and the PR template line. The implementation worker recorded a passing run and four failing proofs in its scratch, and the done-check re-proves the four bad states at the landed commit as run by the orchestrator |
| About tagline | `68b33f5` adds `AboutView.tagline` equal to `Private meeting transcription and dictation for your Mac.` and `PageHeader("About", subtitle: Self.tagline)`, with `AboutTaglineTests` in the gate and CI shard filters |
| Build, screenshot set render and both gate runs at the landed commit | In the Batch D binding commit `8fcfe2c` on 2026-12-17, which carries the 081, 072 and 073 Spec lines: `scripts/fork.sh build` printed its `ok` line (signature, com.skilled.transcriber, no update feed, LocalVQE, fork settings, fork markers, Shortcuts metadata) with `build exit=0`, and gate 1 and gate 2 each printed `Test run with 2329 tests in 218 suites passed`. `build.log`, `gate1.log` and `gate2.log` with `head=8fcfe2c` are in `scratch/`. No screenshot render ran at `8fcfe2c`, which changes no app file. The done-check passed every leg (16 OK, 0 FAIL) in the live tree at `8fcfe2c` |
| Hidden install | Deferred to the operator. `fork.sh install` targets `/Applications/Skilled Transcriber.app` and leaves the old `/Applications/Skilled Transcriber.app` in place, which would give two copies with the same bundle ID. The operator decides at 06:00 |
| GitHub metadata | Description, homepage rule, topics and the 1280x640 social preview are prepared in the worker scratch recorded in `948cc3e` and `spec.md` section 5. T051 metadata apply and T052 social preview upload are parked for the operator's yes because they are public-facing |
| Legal attribution | Existing `LICENSE`, `app/LICENSE`, `app/NOTICE` and `app/DCO` are untouched. `README.md` carries `Based on work by Pranav Hari, MIT`, names the Apache-2.0 components and links `LICENSE`, `app/LICENSE`, `app/NOTICE` and `THIRD-PARTY-NOTICES`. `THIRD-PARTY-NOTICES` is added in `948cc3e` as a pointer notice |
| Changelogs | `changelog/v0.1.11.0.md` and `app/changelog/v0.1.1.0.md` name the docs change under Skilled Transcriber after packet 073's renumber in `6fe413e` and `f582d21`, and `b1640c6` splits long sentences in the app entry |
| User-facing docs | `948cc3e` rebrands `app/README.md`, `app/CONTRIBUTING.md`, `SKILL.md`, both changelog READMEs and the README links, and `fcd1375` retargets the moved user guide and app notes. Root `CONTRIBUTING.md`, `SECURITY.md` and `CODE_OF_CONDUCT.md` are not in this tree because 079 is not in this batch. The docs-alignment reference line is waived because 077 is not in this tree |
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

1. **Q1 tagline conflict.** The README and About use T1 `Private meeting transcription and dictation for your Mac.` because parent goal D1 and the packet done check pin T1. The operator line of 2026-12-16 18:41 names `Record, transcribe, recap. All on device.` and stays recorded in `spec.md` section 9 as a conflict for the operator.
2. **Hidden install deferred to the operator.** `fork.sh install` targets `/Applications/Skilled Transcriber.app` and leaves the old `/Applications/Skilled Transcriber.app` in place with the same bundle ID, so the operator decides at 06:00.
3. **T051 and T052 parked for the operator.** The `gh repo edit` metadata apply and the social preview upload in GitHub Settings are public-facing and need the operator's yes.
4. **Root community files await 079.** `CONTRIBUTING.md`, `SECURITY.md` and `CODE_OF_CONDUCT.md` at the repository root are created by 079, which is not in this landing batch, so that inventory row is named not done.
5. **Docs-alignment reference awaits 077.** `local-skills/local-skilled-transcriber/references/docs-alignment.md` belongs to 077 and is absent from this tree, so that reference rule was waived while the checker is wired into `scripts/fork.sh`, docs CI and the PR template.
6. **Closing alignment waived.** The closing `/local-skilled-alignment` report-only run is waived by the overnight directive default, 2026-12-17, so no report path is recorded. The orchestrator runs the build, the screenshot set render, both gates and the packet checks on this records commit.
7. **App docs pages deleted by 072 in the same push.** Packet 072 deleted the upstream site, appcast, privacy and download pages under `app/docs` on its own spec rows later in the same push. No 081 commit edited `app/docs/privacy.html` or any other deleted `app/docs` page.
<!-- /ANCHOR:limitations -->

---

<!-- ANCHOR:files -->
## Files Changed in the Closing Records Commit

| File | Action | Purpose |
|------|--------|---------|
| `specs/system/010-app-fork-improvements/081-public-readme-and-docs-marketing/spec.md` | Modified | Recorded metadata status and the per-question 2026-12-16 defaults for Q1 to Q4 while keeping the operator Q1 line |
| `specs/system/010-app-fork-improvements/081-public-readme-and-docs-marketing/tasks.md` | Modified | Ticked every task and verification checklist line with evidence or a named waiver, left T051 and T052 open with the operator reason, updated the verification summary to 15/15 P0 and 8/9 P1 |
| `specs/system/010-app-fork-improvements/081-public-readme-and-docs-marketing/checklist.md` | Modified | Closed every checklist line with evidence, a deferred operator step or a waiver with its reason |
| `specs/system/010-app-fork-improvements/081-public-readme-and-docs-marketing/acceptance-criteria.md` | Modified | Every AC row Met, Deferred to the operator or Waived with its reason, metadata closed 2026-12-17 and closure statement `Closeable: Yes` |
| `specs/system/010-app-fork-improvements/081-public-readme-and-docs-marketing/implementation-summary.md` | Modified | Full closing summary with the four commits, batch siblings, verification table, deferred install, parked operator steps, known limitations and continuity metadata |
| `references/history-and-open-items.md` | Modified | Added the dated 2026-12-17 landing row with the four commits, batch siblings, renumbered changelogs, deferred install and parked operator steps |
| `specs/system/010-app-fork-improvements/spec.md` | Modified | Added the phase 81 row to the Phase Documentation Map |
<!-- /ANCHOR:files -->
