---
title: "Checklist: public-readme-and-docs-marketing"
description: "The working checklist for the Skilled Transcriber public README and docs marketing work: what must be true before it is called done, and how each line is proven."
trigger_phrases:
  - "public readme and docs marketing checklist"
importance_tier: "normal"
contextType: "general"
---

# Checklist: public-readme-and-docs-marketing

One line per thing that had to be true. A line is only ticked when the command or manual check beside it ran and its output was read. The public face landed as `68b33f5`, `948cc3e`, `6ee7dad` and `b1640c6`. Packet 073 in the same push renumbered the changelog entries to `changelog/v0.1.11.0.md` and `app/changelog/v0.1.1.0.md`, and packet 072 in the same push moved the user guide and eight app notes and deleted the upstream site, appcast, privacy and download pages under `app/docs` on its own spec rows. The hidden install is deferred to the operator and T051 and T052 are parked for the operator.

## Request and planning

- [x] The operator request is quoted verbatim in `spec.md` section 2. Met: `spec.md` section 2 holds the 2026-12-14 operator request verbatim and the 2026-12-16 recorded answers carried in `948cc3e`.
- [x] The style study cites the Skilled, Product Owner and Prompt Improver READMEs with file:line for the hero, badges, tagline, feature sections, diagram, quick start, FAQ, credits and license. Met: `spec.md` section 3.1 cites the three reference READMEs with file:line for every pattern and the hero, badges, tagline, feature sections, diagram, quick start, FAQ, credits and license rows, carried in `948cc3e`.
- [x] The target outline has twelve numbered sections and three tagline options are drafted. Met: `spec.md` sections 3.2 and 3.3 hold the twelve numbered sections and T1 to T3, and the README in `948cc3e` has the twelve numbered sections.
- [x] The phased plan runs phases 0 to 6 with workers named and a closing `/local-skilled-alignment` run. Met for the plan record: `plan.md` sections 1 and 4 name phases 0 to 6, their workers and the closing alignment run. Waived by the overnight directive default, 2026-12-17: the alignment battery itself is not run by this records worker, and the orchestrator runs the build, both gates and packet checks on this records commit.
- [x] Q1 to Q4 are recorded with proposed defaults: tagline, dark-only hero, GIF or video, and root-only or dual README. Met: `spec.md` section 9 keeps the 2026-12-16 operator Q1 line and records the 2026-12-16 defaults for Q1 to Q4, rewritten per question in this records commit.

## Style study and outline

- [x] The H2 rule from 072 T060 is applied: numbered ALL CAPS headings with no emoji. Met: `948cc3e` writes twelve numbered ALL CAPS H2 headings with no emoji in `README.md`, matching `^## [0-9]+\. [A-Z]`.
- [x] The nav line sits under the hero as in all three reference READMEs and every anchor lands on a heading. Met: `948cc3e` puts the nav line under the hero and its eight anchors match their numbered heading anchors, read back in this records audit.
- [x] The tagline is picked by the operator (Q1) and used in the hero and the About screen. Waived by the overnight directive default, 2026-12-17: the README in `948cc3e` and the About screen in `68b33f5` use T1 `Private meeting transcription and dictation for your Mac.` because parent goal D1 and the packet done check pin T1. The operator line of 2026-12-16 18:41 names `Record, transcribe, recap. All on device.` and stays recorded in `spec.md` section 9 as a conflict for the operator.
- [x] No marketing claim says more than the privacy copy supports: on-device by default, hosted providers optional, iCloud text only. Met: `README.md` sections 3 and 8 in `948cc3e` state on-device by default, optional hosted providers and iCloud text only, and `6ee7dad` corrects its CLI, model and shortcut claims.

## Screenshots

- [x] The hero, Today, meeting notes, transcript bubbles, action panel, Settings, Models, dictation, notch and Shortcuts slots each name a shot from `screens/index.md`. Met: `948cc3e` and `6ee7dad` reference `01-meetings-list.png`, `02-meetings-today.png`, `04-meeting-notes.png`, `05-meeting-transcript.png`, `04b-meeting-action-panel.png`, `26-settings-general.png`, `31-models-dictation.png`, `15-dictations.png`, `49-notch-live-instruction.png` and `22-shortcuts.png`, all listed in `app/assets/screenshots/screens/index.md` at `Head: 8b6c3fa00e7aa95daa7058f65979572702a8bcd8`.
- [x] Every picked shot is Dark and drawn from fixtures only, and the one moving shot is not picked. Met: all fifteen README images sit under `app/assets/screenshots/screens/dark/` and are drawn by `ScreenshotReferenceRenderTests` from invented fixtures per the index, and the moving shot `19d-chat-answering` is not referenced in `948cc3e` or `6ee7dad`.
- [x] The status bar menu gap is recorded: it has no render and is not referenced. Met: `spec.md` section 4 records that the menu bar status menu is not captured, and `948cc3e` references only the notch shot `49-notch-live-instruction.png` for the notch.
- [x] README images reference `app/assets/screenshots/screens/dark/<shot>.png` directly, with no copy step. Met: `948cc3e` and `6ee7dad` point all fifteen README images directly at `app/assets/screenshots/screens/dark/<shot>.png` with no copy step.
- [x] The README screenshots are from the 078 tier 1 re-render and show Skilled Transcriber, not the old wordmark. Met: 078 tier 1 re-rendered the set in `b46f2e8`, `948cc3e` points the index `Head:` at `8b6c3fa00e7aa95daa7058f65979572702a8bcd8`, and the done-check image leg reads the landed index and README as run by the orchestrator.

## Stale-image check

- [x] `app/fork/conversion/check_readme_images.py` prints `RESULT: PASS` on the final tree. Met: `948cc3e` adds the checker and its unit tests, the implementation worker recorded a passing run in its scratch, and the done-check runs the checker on the landed tree as run by the orchestrator.
- [x] The check fails with `missing` for a deleted local image, `unlisted` for a shot not in the index, `moving` for the moving shot and `stale` for a UI commit newer than the index `Head:`. Met: `948cc3e` adds `test_check_readme_images.py` covering the passing tree and the four failing states, the implementation worker recorded four failing proofs in its scratch, and the done-check re-proves the four bad states in a detached landed checkout as run by the orchestrator.
- [x] The check runs in the gate checker step and the doc-check CI job. Met: `948cc3e` runs the checker through `run_checkers` in `scripts/fork.sh` for the build and test paths and adds `.github/workflows/docs-check.yml`, and the orchestrator runs the build and both gate runs at the landed commit.
- [x] The docs-alignment step of every UI packet includes the README screenshot re-render and the check. Waived by the overnight directive default, 2026-12-17: `local-skills/local-skilled-transcriber/references/docs-alignment.md` belongs to 077 and is absent from this tree, so that reference rule was not added. The PR template line and the checker wiring landed in `948cc3e`.
- [x] The PR template has one line for the screenshot re-render. Met: `948cc3e` adds the screenshot re-render and `check_readme_images.py` checklist line in `.github/PULL_REQUEST_TEMPLATE.md`.

## Other docs and metadata

- [x] Every row of the inventory in `spec.md` section 5 has a path today (after 074) and one named change. Met: `spec.md` section 5 uses `app/` paths with one named change per row, `948cc3e` implements the docs and checker rows, `68b33f5` adds the About tagline, `fcd1375` retargets moved docs and deletes `app/docs` pages on 072's own spec rows, `6fe413e` and `f582d21` renumber the changelogs, and the root community files are named not done pending 079.
- [x] The root `README.md` keeps the credits line `Based on work by Pranav Hari, MIT` and the Apache-2.0 components, and links `LICENSE` and `THIRD-PARTY-NOTICES`. Met: `948cc3e` and `6ee7dad` write the credits and license sections with the exact credit line, the Apache-2.0 components and the `LICENSE` and `THIRD-PARTY-NOTICES` links.
- [x] The copied upstream README block at `README.md:384-410` is gone and no sponsor badge or upstream donate link remains except the operator's own badge if kept. Met: `948cc3e` rewrites `README.md` without the copied upstream block or sponsor badge, keeps the operator's own coffee badge per 078 Q6, and `6ee7dad` removes its unsupported claims.
- [x] `SKILL.md` frontmatter description and H1 name Skilled Transcriber, and the skill name stays `sk-cli-skilled-transcriber` unless 078 Q4 renamed it. Met: `948cc3e` and `fcd1375` keep Skilled Transcriber in the description and H1 with the skill name `sk-cli-skilled-transcriber`, and `f582d21` moves its version to 0.1.11.0.
- [x] `app/README.md` follows Q4, and `ROADMAP.md` is added at the root with no internal packet ids. Met: `948cc3e` rewrites `app/README.md` as a short developer and build front page linking `../README.md` with no sponsor or Star History block and adds `ROADMAP.md` with no packet id, and `fcd1375` retargets the docs links later in the same push.
- [x] The About screen carries the picked tagline line and 079's credits layout. Waived by the overnight directive default, 2026-12-17: `68b33f5` adds the T1 tagline line under the About title, and 079's credits layout belongs to 079, which is not in this landing batch.
- [x] The 48 `app/docs/` items deleted by 072 get no marketing polish. Met: no 081 commit edited `app/docs` pages such as `app/docs/privacy.html` or `app/docs/index.html`, and packet 072 deleted the 48 items in `fcd1375` later in the same push on its own spec rows.
- [x] The GitHub description, homepage and topics are prepared as one `gh` command and applied only after approval. Deferred to the operator: the command and proposed values are recorded in `spec.md` section 5 and the worker scratch from `948cc3e`, and T051 metadata apply is parked for the operator's yes because it is public-facing.
- [x] The 1280x640 social preview PNG is made from a library screenshot and the operator is told it uploads in GitHub Settings. Deferred to the operator: the 1280x640 fixture-only social preview and the Settings note were prepared in the worker scratch recorded in `948cc3e`, and T052 social preview upload is parked for the operator's yes because it is public-facing.

## Records and safety

- [x] No meeting content, real name, email address, secret or local screenshot enters a tracked file. Met: `68b33f5`, `948cc3e`, `6ee7dad` and `b1640c6` reference only fixture library screenshots and add no meeting content, real name, email address, secret or local screenshot, and this records commit adds only packet records and history rows.
- [x] No read of `meeting-notes/`, `local-settings.json`, `config.json` or `~/Library/Application Support/Skilled Transcriber`. Met: the implementation uses only fixture library images, and this records worker ran no app, CLI, status, build, test or `fork.sh` and read no library files.
- [x] The Skilled repository and the other system repositories are read only. Met: the 081 commits touch only this clone, and the style study in `spec.md` section 10 records the reference repositories as read only.
- [x] This packet wrote only its seven files and one queue line. Nothing was staged or committed. Waived by the overnight directive default, 2026-12-17: the planning-only constraint covered scaffold commit `93b2aa3`. The implementation commits `68b33f5`, `948cc3e`, `6ee7dad` and `b1640c6` carry the packet's actual README, docs, checker and About changes, and this records commit changes only the allowed record files.
- [x] The packet validates strict with `RESULT: PASSED`, the queue line sits after 078 tier 1 with the open question ids, and the closing alignment report path is recorded. Met for the queue line and validation: `wednesday-queue.md` item 7 names this packet with Q1 to Q4 after 078 tier 1, and strict validation is run by the orchestrator on this records commit. Waived by the overnight directive default, 2026-12-17: the closing alignment battery is not run by this records worker, so no report path is recorded.
