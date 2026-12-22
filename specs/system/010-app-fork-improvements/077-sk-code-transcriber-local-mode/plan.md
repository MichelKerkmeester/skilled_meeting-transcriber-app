---
title: "Implementation Plan: Phase 77: sk-code-transcriber-local-mode"
description: "How the local-skilled-transcriber sk-code surface is built after 075 Track A, 074, 078 and 076 land: wait and read the settled tree, scaffold from sk-create-skill templates, migrate the Skilled Transcriber rules, wire the shared skills root and trusted root, validate with skill validators and a routing test, then update the docs. Owner DeepSeek throughout."
trigger_phrases:
  - "sk code Skilled Transcriber local mode plan"
  - "local-skilled-transcriber plan"
  - "phase 77 plan"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 77: sk-code-transcriber-local-mode

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Markdown with YAML frontmatter, JSON metadata, symlinks, shell commands |
| **Mode path** | `local-skills/local-skilled-transcriber/` in this repository, linked from `Skilled/.skilled/skills/local-skilled-transcriber` |
| **Files read as sources** | `app/AGENTS.md`, `app/CONTRIBUTING.md`, `references/code-conventions.md` (moved from `app/fork/code-conventions.md` by 072), `app/fork/README.md`, `app/design-system/`, `scripts/fork.sh`, `059-ui-ux-improvement-loop/scripts/{gate,node-check}.sh`, the skill references, `references/history-and-open-items.md` |
| **Reference pattern** | `~/MEGA/Development/Websites/A. Nobel & Zn./local-skills/local-webflow` (read only) |
| **Testing** | `sk-doc` document validators, `check_changelog_shape.py`, `ci-skill-root-metadata.cjs` (skips `local-*`), `skill-advisor.cjs advisor_recommend`, `compiled-route.cjs`, `sk-code-quality` `quality-gate.cjs --explain`, `validate.sh --strict` |
| **Owner** | DeepSeek in every phase; no visual owner |

### Overview

The local mode is evidence, not a worker: a `SKILL.md` with a machine routing block, a reference map by domain, checklists and templates, a changelog at `0.1.0.0`, a manual testing playbook, a benchmark layout and `graph-metadata.json` naming family `sk-code` and `surface_detection` label `TRANSCRIBER`. It is wired the A. Nobel way: one gitignored symlink in the shared Skilled skills root, one new trusted root in `SPECKIT_PRIVATE_SKILL_ROOTS`, and the frontmatter `name: local-skilled-transcriber` matching the folder so discovery accepts it.

Nothing proceeds until phase 0 confirms that 075 Track A (the generic Swift surface in Skilled), 074 (the flatten), 078 (the Skilled Transcriber name and `app/` folder rename) and 076 (the repin retirement) have landed. After that the phases are ordered: scaffold, migrate, wire, validate, docs. Each phase is one reviewable change; no phase commits without the operator's go-ahead.

### Scope Reminder

This plan was written for the later build. The l077 lane executed phases 1 and 2, the local validation in phase 4 and the docs in phase 5 on 2026-12-18. It created `local-skills/local-skilled-transcriber/`, slimmed the pointer documents and wrote the closure records. It did not execute the phase 3 machine-global wiring, the advisor or workspace routing proof, the playbook routing run, the closing alignment or a push. It edited nothing in the Skilled checkout, `~/.zshrc`, A. Nobel, `scripts/` or the 059 loop scripts.

<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] This packet validates with `RESULT: PASSED` (2026-12-18, see `implementation-summary.md`)
- [x] The operator answers Q1 to Q7 take their recorded defaults in `spec.md` section 10 on 2026-12-18 under goal D1 and the l077 lane brief
- [x] Phase 0 confirms the settled tree: 074 and 078 tier 1 landed, 076's `fork.sh` commands are `status`, `build` and `install`, 073 is closed, 061 has its component code, and 075 Track A remains planned and is recorded as a known gap
- [ ] The operator approves the one machine-global write (`~/.zshrc` trusted root) and the one Skilled-side symlink before phase 3. Still open as an operator item

### Definition of Done
- [x] `local-skills/local-skilled-transcriber/` exists with every shape item in spec section 4.2, with the three workflow references as pointer files
- [x] Every rule in the migration table has moved or stayed as decided, with no duplicate authority
- [ ] The symlink, trusted root and runtime visibility are in place and observed. Operator item, not done in l077
- [ ] The local validators pass. The routing test shows the advisor and sk-code detection pick `local-skilled-transcriber`/TRANSCRIBER for a Swift change under `app/` only after the operator approves the wiring
- [x] No tracked file in `local-skills/local-skilled-transcriber/` carries meeting content, an email address or a colleague name
- [x] Every row of `acceptance-criteria.md` is `Met`
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

```text
local-skills/local-skilled-transcriber/
  SKILL.md                  name: local-skilled-transcriber, description "sk-code TRANSCRIBER surface: ...", allowed-tools read-only, version 0.1.0.0
  README.md                 at-a-glance, routing, verification, related
  graph-metadata.json       family sk-code, surface_detection TRANSCRIBER, edges.siblings sk-code
  references/
    workflow-{implement,debug,verify}.md   shared doctrine, symlink or pointer
    swift/  swiftui/  testing/  debugging/  verification/
    build-and-land.md  privacy.md  docs-alignment.md  python-and-shell.md  app-internals.md
  assets/checklists/        skilled-transcriber-debugging-checklist.md, skilled-transcriber-verification-checklist.md
  assets/templates/         SwiftUI view, swift-testing suite, catalog entry, playbook scenario
  changelog/                README.md, v0.1.0.0.md
  manual-testing-playbook/  manual-testing-playbook.md plus category folders
  benchmark/                README.md, reports/README.md
```

Wiring after phase 3:

```text
repo local-skills/local-skilled-transcriber
  <- symlink Skilled/.skilled/skills/local-skilled-transcriber  (gitignored by Skilled/.gitignore:233)
  <- trusted by SPECKIT_PRIVATE_SKILL_ROOTS in ~/.zshrc
  -> visible through .skilled/skills, .claude/skills, .opencode/skills, .pi/skills
  -> optionally Skilled/.vibe/skills/local-skilled-transcriber (preserved local-* link, Q4)
  -> advisor_recommend returns local-skilled-transcriber on Skilled Transcriber prompts
  -> sk-code stack detection returns TRANSCRIBER ahead of SKILLED
```

No hub file changes: `sk-code/SKILL.md`, `mode-registry.json`, `hub-router.json` and `leaf-manifest.json` stay untouched (spec section 2, `sk-code/README.md:166-176`).
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Every phase owner is DeepSeek. Records for a phase live in that phase's own packet or work folder at build time; this packet only specifies them.

### Phase 0: Wait and read the settled state (owner DeepSeek)

Blocked until these land: `075-sk-code-alignment` Track A (the Swift surface in `sk-code-skilled` under `sk-code/sk-code-skilled`), `074-flatten-app-layout` and `078` (`transcriber-app/native/*` to `app/*`, product name Skilled Transcriber, all path references), `076-retire-upstream-repin` (`scripts/fork.sh` reduced to `status`, `build`, `install`). Also confirm `073-prerelease-version-renumber` has settled the changelog line and `061-component-library` has landed its component tiers (or note what is still pending).

1. Read the git log and packet status of 075, 074, 078, 076, 073 and 061; record the commit each landed at.
2. Re-read the settled tree: the four package paths after 074, `scripts/fork.sh` usage and `TEST_FILTERS` at lines 79-370, `app/AGENTS.md` and `app/CONTRIBUTING.md` pre-migration line ranges at commit `2a15bfa9`, `059` gate and land checks, `references/code-conventions.md` fate under 075 Track B, and the Swift surface files from 075 Track A.
3. Re-read the A. Nobel reference (`local-webflow` files, the Skilled symlink and `.zshrc:75`) and confirm the wiring still matches spec section 2.
4. Confirm Q1 to Q7 answers and record the settled paths in the build's baseline record.

Records: `baseline.txt` naming the five packets and commits, the package paths, the `fork.sh` commands, the Swift surface folder and the runner links.

### Phase 1: Scaffold the mode from sk-create-skill templates (owner DeepSeek)

1. Create `local-skills/local-skilled-transcriber/` using the `sk-create-skill` templates under `.skilled/skills/sk-doc/sk-create-skill/assets/skill/`: `skill-md-template.md` for `SKILL.md`, `skill-reference-template.md` for references, `skill-asset-template.md` for checklists and templates. Mirror local-webflow's private shape: `SKILL.md` with section 2b `SMART ROUTING`, `README.md`, `graph-metadata.json`, `references/`, `assets/`, `changelog/`, `manual-testing-playbook/`, `benchmark/`.
2. Author `graph-metadata.json` with `skill_id: local-skilled-transcriber`, `family: sk-code`, `surface_detection` label `TRANSCRIBER` role `specific` and the markers in spec section 4.3; `edges.siblings` names `sk-code`. Fill `domains` and `intent_signals` with real user phrases.
3. Author `changelog/v0.1.0.0.md` and `changelog/README.md` on the `0.1.0.0` pre-release line per 073, and set `SKILL.md` `version: 0.1.0.0`.
4. Author the playbook index plus first routing/verification scenarios and the benchmark layout (`benchmark/README.md`, `benchmark/reports/README.md`).
5. Run the document and changelog validators on the scaffold; confirm `ci-skill-root-metadata.cjs` skips the `local-*` folder (by its documented rule) and check the `surface_detection` block by hand against `stack-detection.md:92-130`.

Records: the scaffold file list, the validator outputs and the hand-checked marker table.

### Phase 2: Migrate the rules (owner DeepSeek)

1. **Swift:** write `references/swift/skilled-transcriber-swift.md` with Skilled Transcriber specifics (kebab-case names, `// MODULE:` banner, `// MARK: - N.` dividers at 200 lines, comment exemptions, brand words, ObjC/C form, ratchet and file-move rules) and point at `sk-code-skilled`'s Swift surface from 075 Track A for generic style, quality, concurrency and SwiftUI state. Do not copy the generic rules (Q2).
2. **SwiftUI and design system:** write `references/swiftui/design-system.md`, `components.md` and `settings-and-finite.md` from `app/AGENTS.md:145-283` at `2a15bfa9`, `app/design-system/README.md`, `app/design-system/styles/mapping.md` and the 061 specs. Cover `TranscriberTheme` tokens, `rem`, Dark-only, Inter/`AppFonts`, component tiers, action panel, `SettingsRow`, `TranscriberSettingControl`, `SettingsPresentationCatalog`, `voiceRestriction` and `publicDiscovery`.
3. **Testing:** write `references/testing/swift-testing.md`, `gate.md` and `screenshots.md` from `app/AGENTS.md:3-66` at `2a15bfa9`, `app/CONTRIBUTING.md:109-138` at `2a15bfa9`, `scripts/fork.sh:79-370`, the 059 `gate.sh` and `node-check.sh`, and the screenshot render harness. Include `TEST_FILTERS`, the one-gate lock and flake rerun, the checkers and the render suite opt-in.
4. **Build, install and land:** write `references/build-and-land.md` from `scripts/fork.sh`, `app/fork/README.md:108-175`, `app/AGENTS.md:3-90` at `2a15bfa9`, and the 059 land checks: build copy, LocalVQE, xcodebuild/App Intents, staged app verification, `status.sh`, land sequence, install rules (refuse while Skilled Transcriber runs, dated backups, one-line undo, operator yes, nothing recording, installed equals staged, deferred reason).
5. **Privacy:** write `references/privacy.md` with fixtures only, forbidden reads (`meeting-notes/`, `local-settings.json`, `config.json`, `~/Library/Application Support/Skilled Transcriber`), no meeting content/names/emails in tracked files, anonymous telemetry, temp support folders.
6. **Docs alignment:** write `references/docs-alignment.md` from the 059 `DOCS` line and change-set checks, catalog/playbook checkers, the `0.1.0.0` changelog scheme and the screenshot index rules.
7. **Python and shell:** write `references/python-and-shell.md` with repo script header forms, `shellcheck`, the deferred strict-mode decision, and pointers to `sk-code-skilled` Python and shell surfaces; no copy.
8. **App internals:** write `references/app-internals.md` from `app/AGENTS.md:92-143`, `:200-227`, `:285-299` at `2a15bfa9` (SQLite/data rules, Ask Meetings, recording lifecycle, Gemma evaluation builds).
9. **Debug and verify:** write `references/debugging.md` and `references/verification.md`, plus the two checklists under `assets/checklists/`.
10. **Slim the sources** per the Q6 default: replace the moved rules in `app/AGENTS.md` with a pointer to the mode and the app's identity and architecture pointers, keeping legal notices and `CONTRIBUTING.md`'s contributor contract intact. Update `references/code-conventions.md` to a pointer where 075 Track B says so, and `app/CONTRIBUTING.md`'s dev sections likewise.

Records: a migration checklist showing each row of spec section 5 done or deliberately stayed, and the diff of the slimmed sources.

### Phase 3: Wire and route (owner DeepSeek, after operator approval)

1. Create the gitignored link `Skilled/.skilled/skills/local-skilled-transcriber -> <repo>/local-skills/local-skilled-transcriber` (never stage it; confirm `git -C Skilled status --short` stays clean of it).
2. Append `<repo>/local-skills` to `SPECKIT_PRIVATE_SKILL_ROOTS` in `~/.zshrc`; open a fresh shell and confirm the variable names both existing roots and the new one.
3. Refresh and smoke-test the advisor: `node .skilled/bin/skill-advisor.cjs skill_graph_scan --trusted`, then `advisor_recommend` on a Skilled Transcriber Swift prompt returns `local-skilled-transcriber`.
4. Confirm visibility in each runtime present: `.skilled/skills`, `.opencode/skills`, `.pi/skills` (and `.claude/skills` through the outer link or a new repo root `.claude` symlink); decide Vibe per Q4 and add the preserved `.vibe/skills/local-skilled-transcriber` link only if approved.
5. Record the rollback: remove the symlink, remove the one path from `~/.zshrc`, delete the mode folder.

Records: `links.txt` with each resolved path, the zshrc diff line, the advisor output, and `git -C Skilled status --short`.

### Phase 4: Validate (owner DeepSeek)

1. Run the skill validators on the mode: `validate_document.py` on `SKILL.md`, `README.md` and every reference; `check_changelog_shape.py` on the changelog; any `validate_skill_package.py` applicable to a `local-*` skill (record if it refuses because of the private name and why); link check over the mode's markdown.
2. Routing test that shows sk-code picks `local-skilled-transcriber` for a Swift change here:
   - Prompt probe: `advisor_recommend --json '{"prompt":"change a SwiftUI view in app/native"}' --format json` returns `local-skilled-transcriber` at the top.
   - Workspace hint probe: the plugin's `detectWorkspaceSurface` on this repo returns TRANSCRIBER (or the expected label) without any other repo being matched.
   - File label probe: `quality-gate.cjs --explain` on a synthetic changed `app/native/sources/native-app/<fixture>.swift` labels it TRANSCRIBER ahead of SKILLED.
   - Compiled route probe: record whether `compiled-route.cjs --hub sk-code --prompt ... --surface-hint TRANSCRIBER` includes the mode; if it does not (as observed for WEBFLOW), record the gap and keep the advisor and quality-gate path as the working proof.
3. Run the mode's manual testing playbook scenarios (at least the routing and verification scenarios) and save the run under `benchmark/reports/<date>--routing--local/`.
4. Re-run `run-all-drift-guards.sh` in Skilled to confirm nothing there changed (the link is gitignored).
5. Re-run the 077 packet's `validate.sh --strict` once the build packet's records exist.

Records: `validators.log`, `routing-test.log`, `playbook-run/`, `guards.log`.

### Phase 5: Docs (owner DeepSeek)

1. Add the mode to the repo's own documentation: `SKILL.md`/`README.md` or `USER-GUIDE.md` only where they describe the development setup (keep the meeting-library scope clean), `references/system-map.md` build row or a note pointing at the mode, and one dated line in `references/history-and-open-items.md`.
2. Record the mode in `app/AGENTS.md` as the pointer (Q6) and in `app/fork/README.md` where build/install rules are named.
3. Update the mode's changelog if anything changed after `0.1.0.0`, run `check_changelog_shape.py`, and check markdown links with `check-markdown-links.cjs`.
4. Add the packet's closure records and report the operator's remaining step (approve the commit and the machine-global wiring at build time).

Records: the doc diffs, link check, changelog check and the timeline line.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

- **Document gates:** `validate_document.py`, `check_changelog_shape.py`, `check-markdown-links.cjs`, and the mode's manual testing playbook.
- **Discovery gates:** `advisor_recommend` returns `local-skilled-transcriber`; `detectWorkspaceSurface` returns TRANSCRIBER for this repo and no label for a non-Skilled-Transcriber Swift repo; `quality-gate.cjs --explain` labels a synthetic Skilled Transcriber Swift file TRANSCRIBER first.
- **Negative controls:** a prompt and workspace with no Skilled Transcriber marker must not return `local-skilled-transcriber` or TRANSCRIBER; a staged `local-*` path in Skilled must still be refused by the private-skill gate; `git -C Skilled status --short` must show the link as ignored, not untracked.
- **Privacy check:** scan the mode folder for meeting content, email addresses, colleague names and forbidden path reads before commit; fixtures only.
- **No app build in this packet:** the mode writes documentation and metadata only; the app build and gate belong to the later build packet whose source changes would trigger them.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

- Operator answers Q1 to Q7 before phase 1.
- `075-sk-code-alignment` Track A landed (generic Swift surface in Skilled), plus Track B's pointer decision for `code-conventions.md`.
- `074-flatten-app-layout` and `078`'s app folder rename landed (product is Skilled Transcriber and package paths are at `app/` root).
- `076-retire-upstream-repin` landed (`fork.sh` reduced to `status`, `build`, `install`).
- `073-prerelease-version-renumber` settled (changelog line `0.1.0.x`).
- `061-component-library` landed enough that the UI reference points at real component files and tests.
- `072-app-docs-to-skill-references` decision on app docs so references point at the right copy.
- Operator approval for the machine-global writes: the Skilled symlink and `~/.zshrc` `SPECKIT_PRIVATE_SKILL_ROOTS`.
- A writable Skilled checkout at phase 3 (the symlink lives there) and an advisor refresh.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

No database, meeting, app or installed bundle is touched by the packet or the later build. The build's reversible steps:

- **Machine-global wiring:** delete `Skilled/.skilled/skills/local-skilled-transcriber` and remove the one appended `<repo>/local-skills` segment from `SPECKIT_PRIVATE_SKILL_ROOTS` in `~/.zshrc`, then open a new shell. If the Vibe link was added, delete `Skilled/.vibe/skills/local-skilled-transcriber`. The Skilled git status stays clean because the links are gitignored.
- **Repo content:** delete `local-skills/local-skilled-transcriber/` and revert the pointer edits in `app/AGENTS.md`, `app/CONTRIBUTING.md`, `references/code-conventions.md`, `app/fork/README.md`, `references/system-map.md` and `references/history-and-open-items.md` before the build commit, or revert the build commits in reverse order after it.
- **Only after the operator's go-ahead** may a build commit stage any of it; nothing in this planning packet is staged or committed.
<!-- /ANCHOR:rollback -->
