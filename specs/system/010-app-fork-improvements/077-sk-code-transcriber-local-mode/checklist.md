---
title: "Checklist: sk-code-transcriber-local-mode"
description: "The working checklist for the local-skilled-transcriber sk-code surface: what must be true before the mode is scaffolded, wired and called done, and how each line is proven."
trigger_phrases:
  - "sk code Skilled Transcriber local mode checklist"
  - "local-skilled-transcriber checklist"
importance_tier: "normal"
contextType: "general"
---
# Checklist: sk-code-transcriber-local-mode

One line per thing that had to be true. A line is only ticked when the command or the read beside it
ran and its output was read. The l077 lane closed the locally runnable lines on 2026-12-18 and left
the machine-global wiring, advisor proof, routing run and alignment report unticked as
operator items.

## The reference (local-webflow)

- [x] The local-webflow folder structure is listed: SKILL.md, README.md, graph-metadata.json, references, assets, changelog, manual-testing-playbook, benchmark, and the missing ROUTER.md and leaf manifest.
- [x] The wiring is named with `file:line`: the gitignored symlink in Skilled `.skilled/skills`, `Skilled/.gitignore:233`, `SPECKIT_PRIVATE_SKILL_ROOTS` in `~/.zshrc:75`, the launcher forward, and the runtime skill links.
- [x] The two routing paths are separated: direct `advisor_recommend` returned `local-webflow`, while the direct `compiled-route.cjs` probe did not, and both readings are recorded as observed.
- [x] The Vibe exception is named: generated `.vibe/skills` skips `local-*` sources and A. Nobel has no link there.
- [x] The drifted workflow copies in local-webflow are noted as a warning against copying.

## The proposed mode

- [x] The proposed path is `local-skills/local-skilled-transcriber/`, with `name: local-skilled-transcriber` matching the folder and the description "sk-code TRANSCRIBER surface".
- [x] The structure mirrors local-webflow's shape and names every reference the Skilled Transcriber rules need. The three workflow references are pointer files to the shared doctrine.
- [x] Detection markers cover the settled `app/` packages after 074 and 078, plus `scripts/fork.sh`, and never a bare `.swift`.
- [x] The reference map covers Swift (pointing at 075 Track A), SwiftUI app patterns, settings and Finite Settings, testing and gate and screenshots, build/install/land, privacy, docs alignment, Python and shell.
- [x] Workflow doctrine is one shared source (both pointer files and shared paths named), not a copied trio.
- [x] The changelog starts at `0.1.0.0` per 073, and the benchmark layout mirrors local-webflow's reports folder.
- [x] The graph metadata carries `family: sk-code`, `surface_detection` label TRANSCRIBER, role `specific`, and real `intent_signals`.

## Migration: what moves and what stays

- [x] Every row of spec section 5 names the source with line ranges and a destination or a reason to stay, with a Status per row.
- [x] `app/AGENTS.md` rules are mapped section by section. What stays is the app contract, architecture pointers and legal notices. The file is now a 34-line pointer.
- [x] `CONTRIBUTING.md` moves dev build, test, cache and telemetry rules. The DCO, licence, PR and AI-disclosure contract stays.
- [x] The 059 scripts' gate, checker and land rules move into references. The loop-specific scripts stay runnable in their packet.
- [x] No meeting-library procedure moves out of the `sk-cli-skilled-transcriber` references. Only developer-facing safety facts are cited.
- [x] `references/code-conventions.md` (moved from `app/fork/code-conventions.md` by 072) becomes a pointer. Licence and attribution lines stay byte-identical.

## Wiring

- [x] The four steps are named: repo folder, gitignored Skilled symlink, trusted-root env line, runtime visibility.
- [x] Each runtime here is covered: `.claude` (outer link or a root symlink), `.opencode`, `.pi`, `.vibe` (exception), and the absent `.codex`, `.cursor`, `.devin`.
- [x] The one machine-global write is flagged for operator approval, with its rollback.
- [x] No hub file (`sk-code/SKILL.md`, `mode-registry.json`, `hub-router.json`, `leaf-manifest.json`) needs editing.

## Phases, owner and tasks

- [x] Phase 0 waits for 075 Track A, 074, 078 and 076 (and confirms 073 and 061). The record states that 075 Track A is still planned and the lane brief directed the scaffold now.
- [x] Phases 1 to 5 cover scaffold, migrate, wire, validate and docs, in that order.
- [x] Every phase names DeepSeek as owner, with no visual owner.
- [x] The first tasks are concrete, each with a verify command and expected output.

## Open questions and privacy

- [x] Q1 covers the name (`local-skilled-transcriber`, `local-Skilled Transcriber` or `sk-code-Skilled Transcriber`) under the frontmatter-equals-folder rule with the wiring reason and a recommendation, and future paths use `local-skilled-transcriber` and `app/`. The recorded answer takes the default.
- [x] Q2 covers whether generic Swift rules live in Skilled or only locally, with a default. The recorded answer points at `sk-code-skilled` and records the Track A gap.
- [x] Q3 to Q7 cover the workflow link, Vibe, tracking, the AGENTS.md pointer and the benchmark, each with a recorded answer.
- [x] No secret, email address, colleague name or meeting content is in this packet. Fixtures only.
- [x] No read of `meeting-notes/`, `local-settings.json`, `config.json` or `~/Library/Application Support/Skilled Transcriber` happened.
- [x] The A. Nobel project and the Skilled repo are unchanged. The lane commits locally in the clone and pushes nothing.
- [x] No em dash appears in any file of this packet.
- [x] `validate.sh --strict` on this packet prints `RESULT: PASSED`.

## Operator items left unticked

- [ ] The shared Skilled symlink and `SPECKIT_PRIVATE_SKILL_ROOTS` addition are approved and applied.
- [ ] The advisor prompt probe, workspace surface hint and `quality-gate.cjs --explain` file label return `local-skilled-transcriber` or TRANSCRIBER.
- [ ] The routing playbook run is recorded under `local-skills/local-skilled-transcriber/benchmark/reports/<date>--routing--local/`.
- [ ] The closing `/local-skilled-alignment` report-only run is recorded in `implementation-summary.md`.
- [ ] The commits are pushed and the app is installed only on the operator's go-ahead.

## Closure evidence (2026-12-18)

- `bash specs/system/010-app-fork-improvements/077-sk-code-transcriber-local-mode/scripts/done-check.sh` ran in this clone and its output is recorded in `implementation-summary.md`. The landed-on-origin/main and machine-global wiring legs fail because the lane does not push and the wiring awaits the operator.
- `validate_document.py` validated 33 mode markdown files with zero blocking errors.
- `check_changelog_shape.py` printed `PASS` and `SUMMARY files=1 pass=1 fail=0`.
- `check-markdown-links.cjs` over a staged copy of the mode reported `31 files, 11 links checked, 0 broken`.
- `bash /Users/michelkerkmeester/MEGA/Development/Skilled/.skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/010-app-fork-improvements/077-sk-code-transcriber-local-mode --strict` printed `RESULT: PASSED`.
