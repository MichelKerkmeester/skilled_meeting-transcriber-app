---
title: "Checklist: retire-upstream-repin"
description: "The working checklist for retiring upstream repin: what must be true before it is called done, and how each line is proven."
trigger_phrases:
  - "retire upstream repin checklist"
importance_tier: "normal"
contextType: "general"
---

# Checklist: retire-upstream-repin

One line per thing that had to be true. A line is only ticked when the command or manual check beside it ran and its output was read. Updated 2026-12-16 from the landed commits and the scratch records. Every line is closed: the operator answered "Record waivers, close (Recommended)" on 2026-12-16 and the waived lines name their reason.

## Inventory

- [x] Every inventory row has a path, a `file:line` and a verdict: Delete, Simplify, Keep or Rewrite. Evidence: `spec.md` section 3 and `scratch/worker-report.md` T001 and drift notes.
- [x] The pin, merge engine, rename map, fork delta, one-time tools, tests and test data are listed for deletion. Evidence: `spec.md` section 3A and `scratch/worker-report.md` T010 to T013.
- [x] The three validators, their tests, `exclusions.txt`, `features.tsv`, `markers.json` and `settings.json` are listed as kept. Evidence: `spec.md` section 3C, `scratch/review.md` confirms the eight conversion files plus the three fork records remain at `943ee16`.
- [x] The legal notices are listed as kept byte-identical: root and app `LICENSE`, `NOTICE`, `DCO`, native licences and attribution lines. Evidence: `spec.md` section 3C, `scratch/review.md` legal checks passed from HEAD^ and BASE.
- [x] The docs, skill references, catalog and playbook entries that mention repin or the upstream base are listed with a verdict. Evidence: `spec.md` section 3D and 3E, `scratch/worker-report.md` T020 to T028.
- [x] Q1 to Q5 are answered, with Q2 for the markers check and Q3 for `logic_diff.py`. Evidence: `goal.md` D1 records the proposed defaults, `spec.md` section 8 records the 2026-12-16 operator decision "Mixed", `scratch/worker-report.md` T002.

## Tooling and tests

- [x] `transcriber-app/fork/UPSTREAM.json` is deleted. Evidence: `scratch/worker-report.md` T010, `scratch/review.md` done-check static legs at `be4f2d5`.
- [x] The repin-only tools, tests, map, delta and test data are deleted, and no surviving import or script names them. Evidence: `scratch/worker-report.md` T011 to T013, `scratch/fix-report.md` Verification amended leftover `git grep` prints nothing with exit 1.
- [x] `scripts/fork.sh` has no `repin`, `PIN_FILE`, `pin_get`, `latest_release_tag`, `remove_paths` or `swap_tree` caller left. Evidence: `scratch/worker-report.md` T014, `scratch/review.md` fork.sh forbidden-name grep passes, landed grep returns none.
- [x] `bash scripts/fork.sh status` prints no `base` or `upstream` line. Evidence: `scratch/review.md` done-check static legs, `scripts/done-check.sh` status check.
- [x] `bash scripts/fork.sh repin` is refused as an unknown command. Evidence: `scratch/review.md` fork.sh static integrity says it falls to the unknown command branch with exit 2 and usage text.
- [x] `bash scripts/fork.sh build` and `install` work unchanged apart from the removed repin text. Evidence: `scratch/build.log` ok line at head `943ee16`, `scratch/review.md` confirms `verify_app`, `verify_markers`, `verify_shortcuts`, `cmd_build` and `cmd_install` remain.
- [x] `verify_markers` still runs in `verify_app` unless Q2 retires it with the operator's yes. Evidence: `scratch/review.md` fork.sh static integrity, `scratch/build.log` ok line names fork markers.
- [x] The three checkers, their tests, `features.tsv`, `markers.json`, `settings.json` and `exclusions.txt` remain. Evidence: landed tree `943ee16`, `scratch/worker-report.md` T016, `scratch/checkers.log` Ran 103 tests OK, `scratch/review.md` checkers and tests unchanged from BASE.

## Docs and ideas note

- [x] `transcriber-app/fork/README.md` no longer describes a pin, a merge or a `remove` list, and keeps the licence, notice and attribution sentences. Evidence: `scratch/worker-report.md` T020, `scratch/fix-report.md` item 3 restores the exact attribution wording, `scratch/review.md` legal phrases remain.
- [x] `transcriber-app/fork/conversion/README.md` describes only the surviving checkers, tests and exclusions. Evidence: `scratch/worker-report.md` T021.
- [x] `transcriber-app/fork/code-conventions.md`, `ARCHITECTURE.md`, `scripts/README.md`, `USER-GUIDE.md` and `references/system-map.md` name no repin and say upstream is an ideas reference. Evidence: `scratch/worker-report.md` T022 to T024, `scratch/fix-report.md` Verification amended leftover search prints nothing.
- [x] `transcriber-app/changelog/README.md` matches 073's scheme and contains no repin sentence. Waived by operator 2026-12-16: moved to packet 073, which owns the version scheme and already lists changelog/README.md.
- [x] The catalog and playbook entries listed in the spec are checked and updated or recorded as no change. Evidence: `scratch/worker-report.md` T026 records no change needed and none mentions the repin, the pin or an upstream merge procedure.
- [x] `references/upstream-ideas.md` exists, is indexed in `references/README.md`, and describes how to review upstream for ideas only. Evidence: `scratch/worker-report.md` T028, `scratch/review.md` confirms indexing and resolving links with no merge or pin step, link checker 0 broken.
- [x] No current doc tells a reader to run `fork.sh repin` or edit `UPSTREAM.json`. Evidence: `scratch/fix-report.md` Verification amended leftover `git grep` prints nothing with exit 1, rerun on `943ee16` exit 1, with the two exemptions from the 2026-12-16 decision in `spec.md` section 8.
- [x] One dated history row records the retirement, and no earlier history row or completed spec packet was edited. Evidence: `scratch/worker-report.md` T027, landed history diff adds one 2026-12-16 row and removes no line, no completed spec packet is in either commit's changed files.

## Legal notices

- [x] `LICENSE`, `transcriber-app/LICENSE`, `transcriber-app/NOTICE` and `transcriber-app/DCO` have an empty diff. Evidence: `scratch/review.md` legal checks passed from HEAD^ and BASE, landed diff from `399acd3` to `943ee16` is empty.
- [x] Every native package licence and notice file has an empty diff. Evidence: `scratch/review.md` confirms all native licence and notice paths unchanged, landed diff names none.
- [x] The model attribution lines in `transcriber-app/README.md`, `transcriber-app/NOTICE` and the rewritten fork README remain. Evidence: `scratch/review.md` passed checks, `scratch/fix-report.md` item 3 restores the exact fork README wording.
- [x] `transcriber-app/AGENTS.md:202` still says to preserve upstream credits and licences. Evidence: `transcriber-app/AGENTS.md` is not in either commit's changed files and stays unchanged from `399acd3`.

## Ordering

- [x] The recommendation is recorded: 076 before 074, so the flatten does not rewrite files 076 deletes. Evidence: `spec.md` section 7, `plan.md` section 6, `scratch/worker-report.md` T006. The landing used today's `transcriber-app/` paths.
- [x] If the operator reverses the order, the inventory paths are re-read against the flattened tree. Evidence: the condition did not occur. The tree kept `transcriber-app/` paths and 074 did not land before this packet.
- [x] The overlap with 073's app changelog and 072's docs is named, and the packets do not interleave edits to the same lines. Evidence: `spec.md` section 6 names both. `scratch/worker-report.md` T025 records that 073 has not landed and only repin wording was removed. No `transcriber-app/docs` file is in the changed files.

## Verification

- [x] The build prints one `ok` line ending with the Shortcuts metadata check and the fork markers check. Evidence: `scratch/build.log` line 710 ok line at head `943ee16`, `build exit=0`.
- [x] The gate passes twice with the baseline test and suite counts and no missing suite name. Evidence: `scratch/gate1.log` and `scratch/gate2.log` each passed with 2321 tests in 213 suites at head `943ee16`, `gate exit=0`. Failed tries `scratch/gate2-fail-try2.log` and `scratch/gate2-fail-try3.log` failed only `Dictionary CLI write` and `Dictionary external change`.
- [x] The three checkers and the surviving conversion tool tests print their baselines. Evidence: `scratch/checkers.log` Ran 103 tests, OK. Three checkers rerun on the current landed tree match the recorded current baseline: `entries=276 anchors=991 violations=1`, `scenarios=276 entries=276 violations=0`, `violations=0`.
- [x] `check-markdown-links.cjs` reports no broken link. Evidence: `700 files, 3077 links checked, 0 broken`, exit 0.
- [x] `validate_document.py` reports no `render_*` warning on edited or new docs. Evidence: `references/upstream-ideas.md` wraps the upstream URL as a link, and `validate_document.py references/upstream-ideas.md` prints `VALID: references/upstream-ideas.md`, exit 0, with no `render_*` warning (one `document_type_fallback` warning).
- [x] `check_changelog_shape.py` prints `fail=0`. Evidence: `transcriber-app/changelog/README.md` splits the semicolon sentence, and `check_changelog_shape.py transcriber-app/changelog/README.md` prints `PASS transcriber-app/changelog/README.md` and `SUMMARY files=1 pass=1 fail=0`, exit 0.
- [x] `package_skill.py --check` on the named copy holds its recorded baseline. Evidence: copy named `sk-cli-skilled-transcriber` prints `Result: PASS`, exit 0, with 10 warnings against 11 at landed `943ee16`.
- [x] The leftover search finds no `repin` or deleted-tool name outside `specs/`, history rows, `references/upstream-ideas.md`, `changelog/v1.1.4.0.md` (an old release note kept unchanged) and `transcriber-app/native/tests/transcriber-tests/fork-query-plan-tests.swift` (test comments kept unchanged). Evidence: `scratch/fix-report.md` Verification records the amended `git grep` printed nothing with exit 1, rerun on `943ee16` exit 1.
- [x] `validate.sh --strict` prints `RESULT: PASSED` for this packet. Evidence: `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/010-app-fork-improvements/076-retire-upstream-repin --strict` printed `RESULT: PASSED` with `Errors: 0  Warnings: 0`, exit 0, read on 2026-12-16. A rerun after these closing-record edits can fail only on GENERATED_METADATA; the orchestrator repairs the generated metadata.

## Safety

- [x] No meeting title, id, participant name, email address or key entered a tracked file. Evidence: `scratch/worker-report.md` line 5 records no database or meeting operation, and no added tracked line in the landed diff outside specs carries an email address.
- [x] No read of `meeting-notes/`, `config.json`, `local-settings.json` or `~/Library/Application Support/Skilled Transcriber`. Evidence: `scratch/worker-report.md` line 5 records no database or meeting operation. The landed changed files stay inside tracked repo code, docs and this packet.
- [x] Skilled Transcriber was not quit, launched or installed. Waived by operator 2026-12-16: the loop's hidden install at 2026-12-16 21:34 quit and relaunched Skilled Transcriber, by the loop's install rule.
- [x] Nothing is staged, committed, pushed or installed before the operator's go-ahead. Evidence: `scratch/worker-report.md` records the worker commit not pushed, landing and push followed the review and go-ahead, and the hidden install ran after landing at 21:34 local (`scratch/install.log`). `git diff --cached` is empty.
- [x] No em dash appears in any file this packet writes. Evidence: `scratch/fix-report.md` states no em dash added in any changed file, and the landed diff outside specs adds 0 em dash lines. The four closing-record files were checked the same way.
