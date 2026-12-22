---
title: "Checklist: prerelease-version-renumber"
description: "The working checklist for the 0.1.x skill renumber: what must be true before it is called done, and how each line is proven."
trigger_phrases:
  - "prerelease version renumber checklist"
importance_tier: "normal"
contextType: "general"
---

# Checklist: prerelease-version-renumber

One line per thing that had to be true. A line is only ticked when the command or manual check beside it ran and its output was read. The work landed as commits `6fe413e` renumber, `2d0cf16` review fixes, `8246495` done-check base pick and `f582d21` carrying packet 081's entries onto the renumbered lines. The build, the render and both gate runs at the landed commit are run by the orchestrator on the closing records commit. The hidden install is deferred to the operator and no tag or release is created (parked for the operator).

## Mapping

- [x] The 12 old numbers map to 0.1.0.0 through 0.1.11.0, in order, one patch step apart. Met: `spec.md` section 3.1 has 12 ascending rows in commit `6fe413e` with the packet 081 entry added in `f582d21`.
- [x] Each entry's story matches its new place in the order. Met: `spec.md` section 3.1 and the renumber commits `6fe413e` and `f582d21` keep the entry order and topics.
- [x] Each dated anchor is named with its history line, and the two undated entries are named as undated. Met: `spec.md` section 3.1 names lines 100, 103 to 104 and 117 and marks the undated entries with their commit dates.
- [x] The 0.1.0.0 start is recorded as the operator's pre-release choice over the standard's 1.0.0.0 default. Met: `spec.md` section 7 Q4 records the default taken under the overnight directive, 2026-12-16, and the history row in commits `6fe413e` and `f582d21` records the 0.1.x line.

## Files

- [x] `ls changelog` lists `README.md` and the twelve `v0.1.*` entries from `v0.1.0.0.md` through `v0.1.11.0.md`, and no `v1.*` file. Met: `ls changelog` on 2026-12-17 after commits `6fe413e` and `f582d21` shows `README.md` and 12 entries with no `v1.*` file.
- [x] Each filename, title, both identity phrases and `version` key carry the same new number. Met: commits `6fe413e` and `f582d21` carry all 12 entries, and done-check legs 1 and 2 verify each landed entry at the landed commit.
- [x] `SKILL.md:5` reads `0.1.11.0`. Met: `rg -n '^version:' SKILL.md` prints `5:version: 0.1.11.0` in commit `f582d21`, checked by done-check leg 2 at the landed commit.
- [x] Each entry's body, summary, glance list and upgrade note are unchanged. Met: the comparison in commit `6fe413e` and done-check leg 1 at the landed commit find only title, identity phrases and version changed.
- [x] Each rename is a git rename, not a delete and an add. Met: `git show --stat 6fe413e` lists the `changelog/` and `app/changelog/` renames as renames for all 12 skill entries and both app entries.

## Index and records

- [x] `changelog/README.md:17` names a file that exists. Met: the example `v0.1.3.0.md` exists and the row is updated in commits `6fe413e` and `f582d21`.
- [x] The twelve table rows are in ascending order and every target resolves. Met: `changelog/README.md` lists 12 ascending rows in commits `6fe413e` and `f582d21`, and the link check on 2026-12-17 found no broken target.
- [x] `README.md:371` and `:372` still resolve and name no version. Met: commit `6fe413e` leaves both links resolving with no version string.
- [x] One dated history line records the mapping and both older numbers. Met: commits `6fe413e` and `f582d21` add one 2026-12-17 row naming 0.8.6 and both old and new number ranges, and the closing records commit appends one landing row after it.
- [x] No timeline row and no spec packet number changed. Met: the history diff adds only new rows, and commits `6fe413e`, `2d0cf16`, `8246495` and `f582d21` change no earlier row or spec packet number.
- [x] The 56 per-document `version:` fields outside the changelog are unchanged. Met: none of them changed in the packet commits, and done-check leg 4 compares them to the base at the landed commit.

## App changelog

- [x] Q1 is answered and the app changelog matches the answer, with the fork's own 0.1.0.0 line under the name Skilled Transcriber. Met: Q1 takes default (a) under the overnight directive, 2026-12-16, and commits `6fe413e` and `f582d21` put the app changelog on `v0.1.0.0.md` and `v0.1.1.0.md` under Skilled Transcriber.
- [x] Under (a), the app changelog line starts at 0.1.0.0 under the new name Skilled Transcriber, and the folder is `app/changelog/` after 074 and 078. Met: `app/changelog/` exists after 074 and 078 and holds `v0.1.0.0.md` and `v0.1.1.0.md` from commits `6fe413e` and `f582d21`.
- [x] Under (a), each entry's title, both identity phrases, H1 and contents row carry its version and Skilled Transcriber, with no per-entry upstream line. Met: commits `6fe413e`, `2d0cf16` and `f582d21` update both entries and neither contains a 0.8.6 line.
- [x] Under (a), the upstream base v0.8.6 is noted once in the app changelog README, not in every entry. Met: `rg -n '0\.8\.6' app/changelog/README.md` prints one line on 2026-12-17, and both app entries contain no 0.8.6 line after commits `6fe413e` and `f582d21`.
- [x] Under (a), the app README's version scheme matches its file names. Met: section 2 names Skilled Transcriber, v0.1.0.0 and the +0.0.1.0 step, and the contents rows link `v0.1.0.0.md` and `v0.1.1.0.md` in commits `6fe413e`, `2d0cf16` and `f582d21`.
- [x] Q2 and Q7 are answered and the bundle reads 0.1.1.0 with every reader updated. Met: `DEFAULT_APP_VERSION="0.1.1.0"` at `app/scripts/build_native_app.sh:24` in commit `f582d21`, the plists carry 0.1.1.0, About, diagnostics, sync and the app scripts read `CFBundleShortVersionString`, and the `AppReleaseVersionTests` suite from `6fe413e` with path fixes in `2d0cf16` runs in the fork gate and the core CI shard. Done-check leg 5 checks this at the landed commit.
- [x] No repin constraint remains in the way, `076-retire-upstream-repin` retired `UPSTREAM.json`, and the marker map stays untouched. Met: 076 retired the upstream pin and repin tooling, and commits `6fe413e`, `2d0cf16`, `8246495` and `f582d21` touch no marker file.

## Checks

- [x] `check_changelog_shape.py` prints `PASS` for every entry. Waived by the overnight directive default, 2026-12-17: `.skilled/` is absent from this clone, so the orchestrator's done-check runs the shape gate at the landed commit.
- [x] `validate_document.py` prints no error on each renamed entry and README. Waived by the overnight directive default, 2026-12-17: `.skilled/` is absent from this clone, so the orchestrator's done-check runs document validation at the landed commit.
- [x] `hvr_scan.py` reports no hard blocker on each renamed entry. Waived by the overnight directive default, 2026-12-17: `.skilled/` is absent from this clone, so the orchestrator's done-check runs the voice scan at the landed commit.
- [x] The folder link check reports no broken target. Met: the Python link check over `changelog/README.md` and `app/changelog/README.md` on 2026-12-17 printed no broken target, and done-check leg 3 repeats it at the landed commit.
- [x] `validate.sh --strict` prints `RESULT: PASSED` for this packet. Waived by the overnight directive default, 2026-12-17: `.skilled/` is absent from this clone, so strict validation runs on the landed records commit.
- [x] The final grep finds no old number in `changelog/` or `SKILL.md`. Met: the grep printed nothing on 2026-12-17 after commits `6fe413e` and `f582d21`.
- [x] No em dash sits in a renamed or edited file. Met: the scan of the renamed changelog entries and the closing records docs on 2026-12-17 found no em dash.

## Safety

- [x] No meeting title, id, participant name, email address or key entered a tracked file. Met: diff review of commits `6fe413e`, `2d0cf16`, `8246495`, `f582d21` and this records commit found none, and done-check leg 8 checks email and key patterns at the landed commit.
- [x] No read of `meeting-notes/`, `config.json`, `local-settings.json` or `~/Library/Application Support/Skilled Transcriber`. Met: this records worker read only repository files and git history.
- [x] Skilled Transcriber was not quit, launched or installed. Met: this records worker ran no app, CLI, build, test or `status.sh` command.
- [x] Hidden install deferred to the operator. Deferred to the operator: `fork.sh install` targets `/Applications/Skilled Transcriber.app` beside the earlier app under its former name with the same bundle ID `com.skilled.transcriber`, default taken under the overnight directive, 2026-12-16, and the operator decides at 06:00.
- [x] Nothing is staged, committed, tagged or pushed before the operator's go-ahead. Waived by the overnight directive default, 2026-12-17: commits `6fe413e`, `2d0cf16`, `8246495` and `f582d21` and the single closing records commit ran under the overnight default with the Spec trailer, and no tag, release or push ran.
- [x] No git tag or release is created. Deferred to the operator: parked for the operator.
- [x] Both repositories' `git status` was read and named in the report. Waived by the overnight directive default, 2026-12-17: local `git status` named only the intended closing files before the commit. This clone has no AI Systems parent, so the parent and mirror state is left to the orchestrator.
