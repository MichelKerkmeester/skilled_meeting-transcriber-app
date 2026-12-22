---
title: "Goal: Phase 78: fork-rebrand-and-sponsor-removal"
description: "The durable directive this packet executes against and the criteria that decide when it is done."
trigger_phrases:
  - "packet goal"
  - "durable directive"
  - "completion criteria"
  - "goal binding"
importance_tier: "important"
contextType: "planning"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/078-fork-rebrand-and-sponsor-removal"
    last_updated_at: "2026-12-16T05:04:29Z"
    last_updated_by: "create-goal-auto"
    recent_action: "Authored the durable directive"
    next_safe_action: "Execute against the completion criteria"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "create-goal-2026-12-16"
      parent_session_id: null
    completion_pct: 0
    open_questions: []
    answered_questions: []
---
# Goal: Phase 78: fork-rebrand-and-sponsor-removal

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Give the Skilled Transcriber fork the name Skilled Transcriber, remove the upstream project sponsor, donation and network-telemetry material while keeping legal attribution, and change visible branding, identity and internal names only in guarded tiers proven on fixtures.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | Runs as one queue packet inside the 010 parent's one `/deep:loop` graph loop. Open questions Q1 to Q7 take each question's proposed default in `spec.md` section 8: Q1 keeps the decided name Skilled Transcriber with display name `Skilled Transcriber`, short label `Transcriber` and kebab form `skilled-transcriber`; Q2 keeps `com.skilled.transcriber` for the first display rebrand; Q3 keeps `transcriber-cli` with a `skilled-transcriber` symlink alias; Q4 keeps `sk-cli-skilled-transcriber` through the first rebrand; Q5 waits for the operator; Q6 removes upstream TelemetryDeck network sending and keeps the operator's own root README badge; Q7 keeps legal attribution with a short upstream credit line in About and README |
| D2 | One-way decisions held by this packet: the bundle ID change (Q2), the GitHub repo rename and the `AI Systems/Skilled Transcriber Meeting Transcriptions` folder rename to `AI Systems/Skilled Transcriber` (Q4, Q5), and any migration touching or deleting the real library or user data (phase 3). The loop stops for the operator before each; the folder rename waits until after tier 1 with no session running inside. This packet holds no history rewrite or new public repo decision |
| D3 | The 2026-12-15 link decision overrides the section 4 remove verdicts for those rows: About and milestone-prompt repo links point to the fork repo `https://github.com/MichelKerkmeester/skilled_meeting-transcriber-app`, Buy Me a Coffee links point to `https://www.buymeacoffee.com/michelkerkmeester`, diagnostic incident issue links point to the fork issues page, and the milestone prompt keeps working with those links; the upstream iOS install link in `iphone-bridge-links.swift` is hidden or removed. This is the first tier 1 item and its contribution milestone and models tests stay green |
| D4 | Tiers stay separate: phase 1 removes upstream sponsor and TelemetryDeck material independent of the name; tier 1 changes only visible strings, artwork, docs and site, with no bundle ID, support folder, keychain, CLI binary or skill name change; tier 2 applies only approved Q2 to Q5 identity choices behind an idempotent fixture-library migration that keeps the old copy until verified and touches the real library only on operator go-ahead after a dated backup; tier 3 internal renames wait for `074-flatten-app-layout` or a recorded deferral. Legal attribution stays: both LICENSE files, app NOTICE and DCO, Phonon license text, third-party credits and a short the upstream project credit |
| D5 | The upstream project is never repinned again; this packet carries no repin decision and edits no repin tooling. Done requires `scripts/fork.sh build` to print its `ok` line and `specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scripts/gate.sh` to pass twice from the final tree where app code changed, `validate.sh --strict` prints `RESULT: PASSED`, and the closing `/local-skilled-alignment` report-only run is recorded in `implementation-summary.md`. Landing is commit, push to the public repo, AI Systems mirror and push, and a hidden install after the no-recording check where the app changed |
| D6 | No tracked file receives an em dash, secret, email address, real meeting content or real person data; tests, renders and screenshots use invented fixtures and a synthetic `CFFIXED_USER_HOME`, never the real library, and nothing under `meeting-notes/`, `local-settings.json`, `config.json` or `~/Library/Application Support/Skilled Transcriber` is read or copied |

<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [ ] The 2026-12-15 link decision holds: About and the milestone prompt link to the fork repo `https://github.com/MichelKerkmeester/skilled_meeting-transcriber-app` and `https://www.buymeacoffee.com/michelkerkmeester`, the diagnostic incident issue links point to the fork issues page, the milestone prompt keeps working with those links and its contribution milestone and models tests pass, and the upstream `the upstream project-ios` install link in `iphone-bridge-links.swift` is hidden or removed
- [ ] `scratch/sponsor-search.txt` leaves only Phonon license text, legal attribution and historical records, with zero upstream sponsor, donation or support hits outside that allowlist, `rg -n 'TelemetryDeckAppID|TelemetryDeck|7F2B7846|F6448386|F12C21C4'` returns no network telemetry hit outside historical docs, local word insights still work without network telemetry, and privacy copy and settings match
- [ ] The root `LICENSE`, the app `LICENSE`, the app `NOTICE` and `DCO`, the Phonon license text and the third-party credits are present and unchanged in substance, a short the upstream project credit appears in About and the README, and `scratch/legal-check.txt` records the check
- [ ] About, menus, onboarding, settings, share card, export footer and app icon renders show Skilled Transcriber, the re-rendered screenshot set from synthetic fixture data shows only Skilled Transcriber with no old visible brand, a visible-brand search over docs, README, website and tier 1 source files leaves only legal and historical hits, and Q1's domain and switch date are recorded with a dated answer or named default
- [ ] The tier 2 fixture migration run twice and rolled back proves equal row and file counts with no loss or duplication, a second run is a no-op, mid-copy failure leaves the source intact and rollback restores the prior state, the real library is untouched by tests, and the permission checklist records TCC, login item, Shortcuts, Cotypist input source, URL scheme alias, signing and Sparkle feed results on the signed fixture build
- [ ] Tier 3 internal renames land only after `074-flatten-app-layout` has landed, renaming modules, the 51 `Skilled Transcriber-*.swift` files and 9 folders mechanically with conversion tests and `logic_diff.py` reporting `logic_changes=0`, or a `decision-record.md` ADR records their deferral
- [ ] Skill docs, catalog, playbook, screenshots and changelog agree on Skilled Transcriber and sponsor removal, both runs of `specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scripts/gate.sh` from the final tree pass, `bash scripts/fork.sh build` prints its `ok` line where app code changed, `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/010-app-fork-improvements/078-fork-rebrand-and-sponsor-removal --strict` prints `RESULT: PASSED`, every row of `acceptance-criteria.md` is `Met` or waived by an ADR, the closing `/local-skilled-alignment` report-only run is recorded with its report path in `implementation-summary.md`, and the packet lands with a commit, push to the public repo, AI Systems mirror and push, and a hidden install after the no-recording check
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:log -->
## 4. LOG

Everything below is VOLATILE. It is not part of the directive, it is not copied
into the objective, and it is expected to grow. Progress, evidence, deviations
and findings belong here.

### Progress

| Item | State | Evidence |
|------|-------|----------|
| Goal authored | Done | `create-goal-auto.yaml` run 2026-12-16 with operation `child`, from this packet's `spec.md`, `plan.md`, `tasks.md`, `checklist.md`, `acceptance-criteria.md` and the operator runbook `wednesday-queue.md` |

### Deviations and findings

| Item | Note |
|------|------|
| Stale placeholder wording | `spec.md` metadata, the "Name Decision (OPEN)" heading and `acceptance-criteria.md` AC-001 still speak of the name as an open placeholder, while the 2026-12-14 name decision, Q1, tasks T020 to T025 and the runbook fix the name as Skilled Transcriber; the goal follows the dated name decision and the 2026-12-15 link decision |
| Doc paths | `spec.md` still names `transcriber-app/` paths and the operator's 2026-12-14 decision renames that folder to `app/` with 074; criteria name artifacts without pinning a folder the layout move may change |
| Operator runbook | Loop context, open-question defaults, one-way stop decisions and landing rules read from `specs/system/010-app-fork-improvements/wednesday-queue.md` |
<!-- /ANCHOR:log -->
