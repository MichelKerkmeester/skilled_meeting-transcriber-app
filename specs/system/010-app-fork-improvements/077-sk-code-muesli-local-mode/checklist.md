---
title: "Checklist: sk-code-muesli-local-mode"
description: "The working checklist for the local-skilled-transcriber sk-code surface: what must be true before the mode is scaffolded, wired and called done, and how each line is proven."
trigger_phrases:
  - "sk code muesli local mode checklist"
  - "local-skilled-transcriber checklist"
importance_tier: "normal"
contextType: "general"
---

# Checklist: sk-code-muesli-local-mode

One line per thing that had to be true. A line is only ticked when the command or the read beside it
ran and its output was read. This packet is planning and scaffold only, so every line is open.

## The reference (local-webflow)

- [ ] The local-webflow folder structure is listed: SKILL.md, README.md, graph-metadata.json, references, assets, changelog, manual-testing-playbook, benchmark, and the missing ROUTER.md and leaf manifest.
- [ ] The wiring is named with `file:line`: the gitignored symlink in Skilled `.skilled/skills`, `Skilled/.gitignore:233`, `SPECKIT_PRIVATE_SKILL_ROOTS` in `~/.zshrc:75`, the launcher forward, and the runtime skill links.
- [ ] The two routing paths are separated: direct `advisor_recommend` returned `local-webflow`, while the direct `compiled-route.cjs` probe did not, and both readings are recorded as observed.
- [ ] The Vibe exception is named: generated `.vibe/skills` skips `local-*` sources and A. Nobel has no link there.
- [ ] The drifted workflow copies in local-webflow are noted as a warning against copying.

## The proposed mode

- [ ] The proposed path is `local-skills/local-skilled-transcriber/`, with `name: local-skilled-transcriber` matching the folder and the description "sk-code TRANSCRIBER surface".
- [ ] The structure mirrors local-webflow's shape and names every reference the Skilled Transcriber rules need.
- [ ] Detection markers cover the settled `app/` packages after 074 and 078, plus `scripts/fork.sh`, and never a bare `.swift`.
- [ ] The reference map covers Swift (pointing at 075 Track A), SwiftUI app patterns, settings and Finite Settings, testing and gate and screenshots, build/install/land, privacy, docs alignment, Python and shell.
- [ ] Workflow doctrine is one shared source (symlink or pointer), not a copied trio.
- [ ] The changelog starts at `0.1.0.0` per 073, and the benchmark layout mirrors local-webflow's reports folder.
- [ ] The graph metadata carries `family: sk-code`, `surface_detection` label TRANSCRIBER, role `specific`, and real `intent_signals`.

## Migration: what moves and what stays

- [ ] Every row of spec section 5 names the source with line ranges and a destination or a reason to stay.
- [ ] `app/AGENTS.md` rules are mapped section by section; what stays is the app contract, architecture pointers and legal notices.
- [ ] `CONTRIBUTING.md` moves dev build, test, cache and telemetry rules; the DCO, licence, PR and AI-disclosure contract stays.
- [ ] The 059 scripts' gate, checker and land rules move into references; the loop-specific scripts stay runnable in their packet.
- [ ] No meeting-library procedure moves out of the `sk-muesli-meetings` references; only developer-facing safety facts are cited.
- [ ] `app/fork/code-conventions.md` becomes a pointer where 075 Track B says so; licence and attribution lines stay byte-identical.

## Wiring

- [ ] The four steps are named: repo folder, gitignored Skilled symlink, trusted-root env line, runtime visibility.
- [ ] Each runtime here is covered: `.claude` (outer link or a root symlink), `.opencode`, `.pi`, `.vibe` (exception), and the absent `.codex`, `.cursor`, `.devin`.
- [ ] The one machine-global write is flagged for operator approval, with its rollback.
- [ ] No hub file (`sk-code/SKILL.md`, `mode-registry.json`, `hub-router.json`, `leaf-manifest.json`) needs editing.

## Phases, owner and tasks

- [ ] Phase 0 waits for 075 Track A, 074, 078 and 076 (and confirms 073 and 061).
- [ ] Phases 1 to 5 cover scaffold, migrate, wire, validate and docs, in that order.
- [ ] Every phase names DeepSeek as owner, with no visual owner.
- [ ] The first tasks are concrete, each with a verify command and expected output.

## Open questions and privacy

- [ ] Q1 covers the name (`local-skilled-transcriber`, `local-muesli` or `sk-code-muesli`) under the frontmatter-equals-folder rule with the wiring reason and a recommendation, and future paths use `local-skilled-transcriber` and `app/`.
- [ ] Q2 covers whether generic Swift rules live in Skilled or only locally, with a default.
- [ ] Q3 to Q7 cover the workflow link, Vibe, tracking, the AGENTS.md pointer and the benchmark.
- [ ] No secret, email address, colleague name or meeting content is in this packet; fixtures only.
- [ ] No read of `meeting-notes/`, `local-settings.json`, `config.json` or `~/Library/Application Support/Muesli` happened.
- [ ] The A. Nobel project and the Skilled repo are unchanged; nothing is staged or committed.
- [ ] No em dash appears in any file of this packet.
- [ ] `validate.sh --strict` on this packet prints `RESULT: PASSED`.
