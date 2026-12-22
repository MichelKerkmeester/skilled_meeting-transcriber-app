---
title: "Goal: Phase 81: public-readme-and-docs-marketing"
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
    packet_pointer: "system/010-app-fork-improvements/081-public-readme-and-docs-marketing"
    last_updated_at: "2026-12-16T05:05:00Z"
    last_updated_by: "scaffold"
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
# Goal: Phase 81: public-readme-and-docs-marketing

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Give Skilled Transcriber its public face through a root README in the house marketing style wired directly to the fixture-only screenshot library with a stale-image check, plus the rebranded user-facing docs, the prepared GitHub metadata and the picked tagline on the About screen and SKILL.md.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | Runs as one item in the 010 parent's `/deep:loop` graph loop. Open questions Q1 to Q4 take each question's proposed default: Q1 tagline T1 `Private meeting transcription and dictation for your Mac.`, Q2 Dark-only hero, Q3 stills only, Q4 both root `README.md` and `app/README.md`. No edit rests on an unanswered question |
| D2 | One-way decisions held by this packet: none. Stop for the operator only if the work reaches a history rewrite or new public repo, the bundle ID change, a repo or folder rename, or deletion of user data. The `transcriber-app/` to `app/` rename belongs to 074 and 078 |
| D3 | The upstream project is never repinned again. This packet carries no repin decision and changes no repin tooling. `076-retire-upstream-repin` owns the tooling retirement |
| D4 | Root `README.md` is the Skilled Transcriber marketing front page in the house hero style and `app/README.md` stays a short developer and build front page that links it (Q4 default both). README images reference `app/assets/screenshots/screens/dark/<shot>.png` directly from the fixture-only library and every new path is written under `app/` after 074, with doc edits waiting for 074 and 078 tier 1. GitHub metadata changes wait for the operator's approval |
| D5 | Done: `scripts/fork.sh build` prints its `ok` line and `specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scripts/gate.sh` passes twice, because this packet edits `about-view.swift`, `validate.sh --strict` prints `RESULT: PASSED`, and the closing `/local-skilled-alignment` report-only run on the landed commits is recorded in `implementation-summary.md`. Landing: commit then push the public repo, mirror commit and push to AI Systems, and a hidden install after the no-recording check |

<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [ ] `W/answers.md` holds a dated answer for Q1 to Q4 with the picked Q1 tagline quoted verbatim, `W/screens.md` names a hero and feature shot that exists under `app/assets/screenshots/screens/dark/`, is linked from `app/assets/screenshots/screens/index.md` and is not marked moving, and `spec.md` sections 3 and 9 keep the file:line style citations, the twelve-section outline and three tagline options
- [ ] `README.md` shows the centered hero and all twelve numbered ALL CAPS sections with every H2 matching `^## [0-9]+\. [A-Z]`, runs between 350 and 500 lines, passes `validate_document.py README.md` and `check_readme_references.py README.md` with no blocking error, clears an HVR scan with no em dash character and no semicolon in prose, and carries the exact line `Based on work by Pranav Hari, MIT` linking `LICENSE` and `THIRD-PARTY-NOTICES` with no sponsor badge or copied upstream block
- [ ] `README.md` embeds each screenshot by relative path under `app/assets/screenshots/screens/dark/` with no copy step, the hero and the nine named features (Today, meeting notes, transcript bubbles, action panel, Settings, Models, dictation, notch, shortcuts) each use a shot linked in `app/assets/screenshots/screens/index.md`, Dark and fixture-only with none marked moving or taken from `context/` or the live app, `python3 -I app/fork/conversion/check_readme_images.py --root .` prints `readme_images=` with `missing=0 unlisted=0 moving=0 stale=0` and `RESULT: PASS`, and `W/stale-proof.log` records four `RESULT: FAIL` runs each naming `missing`, `unlisted`, `moving` and `stale`
- [ ] `app/fork/conversion/check_readme_images.py` runs in the gate checker step and the doc-check CI job so the gate fails `stale` when a UI change lands without a re-render, `local-skills/local-skilled-transcriber/references/docs-alignment.md` names the README screenshots, and `.github/PULL_REQUEST_TEMPLATE.md` holds one checklist line for the screenshot re-render
- [ ] `W/docs-pass.txt` records every inventory row edited or named not done with none of the 48 docs deleted by 072 touched, `SKILL.md` frontmatter names `Skilled Transcriber` and keeps `sk-cli-skilled-transcriber` unless 078 Q4 renamed it, the About tagline line equals the picked Q1 tagline, `app/README.md` links the root README with no sponsor logo or Star History block, and `ROADMAP.md` exists with no packet id
- [ ] `W/github-metadata.md` holds the exact `gh repo edit` command for description, homepage and topics, the 1280x640 `W/social-preview.png` made from a library screenshot and the note that Social preview uploads in Settings, and the repository metadata is applied only after the operator's approval with `W/github-metadata-applied.txt` recording `gh repo view` description, homepage and topics and no upstream homepage, or is left waiting on that approval only
- [ ] `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/010-app-fork-improvements/081-public-readme-and-docs-marketing --strict` prints `RESULT: PASSED`, entries for this change exist under `changelog/` and `app/changelog/` in the 073 scheme, `implementation-summary.md` names the report path of the closing `/local-skilled-alignment` report-only run with no P0 or P1 finding unnamed, `scripts/fork.sh build` prints its `ok` line, and `specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scripts/gate.sh` passes on both runs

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
| Goal authored | Done | create-goal-auto.yaml run 2026-12-16 with operation child from spec.md, plan.md, tasks.md, checklist.md and acceptance-criteria.md |

### Deviations and findings

| Item | Note |
|------|------|
| Operator runbook | Loop context, open-question defaults and landing rules read from `specs/system/010-app-fork-improvements/wednesday-queue.md`; this packet holds no one-way decision |
<!-- /ANCHOR:log -->
