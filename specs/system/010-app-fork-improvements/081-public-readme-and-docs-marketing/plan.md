---
title: "Implementation Plan: Phase 81: public-readme-and-docs-marketing"
description: "How Skilled Transcriber gets its public face: wait for 074 and 078 tier 1, finish the style study and outline with the operator's tagline pick, draft the root README with /create:readme, wire README images to the maintained screenshot library with a stale-image check, rebrand the other user-facing docs, prepare the GitHub metadata, and close with a /local-skilled-alignment run."
trigger_phrases:
  - "public readme and docs marketing plan"
  - "phase 81 plan"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 81: public-readme-and-docs-marketing

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Markdown, bash, Python 3 (image check), GitHub metadata via `gh` |
| **Files** | `README.md`, `app/README.md`, `CONTRIBUTING.md`, `app/CONTRIBUTING.md`, `SECURITY.md`, `CODE_OF_CONDUCT.md`, `SKILL.md`, `references/user-guide.md`, `ROADMAP.md`, changelog READMEs, `.github/PULL_REQUEST_TEMPLATE.md`, `app/fork/conversion/check_readme_images.py`, `about-view.swift` |
| **Testing** | `validate_document.py`, `check_readme_references.py`, `check_readme_images.py`, HVR scan, markdown link checker, screenshot index check, strict packet validation |
| **Workers** | DeepSeek for the style study, README draft, docs and the stale-image check. Opus medium only for picking or framing hero visuals if needed |

### Overview

The root README is one document written once from a settled outline and a settled screenshot list. The screenshots stay current without any README edit because the README embeds the library paths directly, and one small check fails when a path is missing, unlisted or older than the newest UI commit. Every other user-facing doc has a listed path and change, and the GitHub metadata is prepared as an exact command and one PNG for operator approval.

### Phased Plan

| Phase | Work | Worker | Record |
|-------|------|--------|--------|
| 0 | Wait for 078 tier 1 name switch and 074 paths. Capture the landed state of 072, 073, 076 and 079, the re-rendered index `Head:` and the current doc baseline | DeepSeek | `W/phase0-state.txt` |
| 1 | Style study and outline (recorded here), operator pick of the tagline (Q1) and answers to Q2 to Q4, screenshot review against the re-rendered index | DeepSeek, Opus medium optional for hero framing | `W/answers.md`, `W/screens.md` |
| 2 | Root README drafted with `/create:readme` and the `sk-create-readme` front-page template, validated, then written and read back | DeepSeek | `W/readme-draft.md`, `W/validate-readme.log` |
| 3 | Screenshot wiring to `app/assets/screenshots/screens/dark/` and the `check_readme_images.py` stale check, wired into the gate and CI and the docs-alignment rule | DeepSeek | `W/check-images.log`, `W/stale-proof.log` |
| 4 | The other docs in section 5 of `spec.md`: app README, contributing and community files, SKILL.md, user guide, ROADMAP.md, changelog READMEs, PR template, brand check of kept skill and app docs | DeepSeek | `W/docs-pass.txt` |
| 5 | GitHub description, homepage, topics and 1280x640 social preview prepared. Applied by the operator or via `gh` after approval | DeepSeek prepares, operator applies | `W/github-metadata.md`, `W/social-preview.png` |
| 6 | Closing `/local-skilled-alignment` report-only run from the repository root on the landed commits (CHK-092 style), every P0 and P1 fixed or recorded | DeepSeek | report path in `implementation-summary.md` |

### Concrete First Tasks

- Phase 0: run `ls app` and confirm `transcriber-app/` is gone, then `head -30 app/assets/screenshots/screens/index.md` and record the `Head:` commit and `app:` line.
- Phase 1: send the operator Q1 to Q4 with the three taglines and the proposed defaults, and record the answers in `spec.md` section 9.
- Phase 2: run `/create:readme` on the root `README.md` with the section 3.2 outline and draft in `scratch/` first.
- Phase 3: write `app/fork/conversion/check_readme_images.py` and prove it fails on a temporarily missing path and on a UI commit newer than the index `Head:`.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [ ] 074 has landed: `app/` exists, `transcriber-app/` does not, the screenshot library lives at `app/assets/screenshots/`
- [ ] 078 tier 1 has landed: the re-rendered screenshots show `Skilled Transcriber` and no `Skilled Transcriber` wordmark
- [ ] 072, 073, 076 and 079 state recorded, so the README and doc targets are known
- [ ] Q1 to Q4 answered, with the picked tagline and the hero decision
- [ ] Baseline of `validate_document.py`, `check_readme_references.py` and the markdown link checker captured

### Definition of Done
- [ ] Root README on GitHub shows the full outline and every image loads
- [ ] `check_readme_images.py --root .` prints `RESULT: PASS` on the final tree and prints `stale` on a simulated missed re-render
- [ ] `validate_document.py README.md`, `check_readme_references.py README.md` and the markdown link checker pass
- [ ] HVR scan on the README is clean: no em dash, no semicolon, no Oxford comma, no banned word
- [ ] Every row of `spec.md` section 5 is done or named not done, and the GitHub metadata is applied or waiting on operator approval only
- [ ] Every row of `acceptance-criteria.md` is `Met` or named not done
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### README shape

The root README keeps the centered hero block from the house style (H1, tagline, badges, nav) and then uses numbered ALL CAPS H2 headings with no emoji, per `072 tasks.md` T060: `1. OVERVIEW` (hero screenshot and What's inside), `2. WHAT IT DOES`, `3. PRIVACY AND ON-DEVICE PROCESSING`, `4. AGENT SKILL AND CLI`, `5. INSTALL AND QUICK START`, `6. HOW IT WORKS`, `7. SHORTCUTS`, `8. FAQ`, `9. ROADMAP`, `10. CREDITS`, `11. LICENSE`, `12. RELATED DOCUMENTS`. Sections separate with one `&nbsp;` line, which the validator allows for a root guide. Each FAQ question is an H3.

### Image wiring

Markdown or centered `<img>` references point straight at `app/assets/screenshots/screens/dark/<shot>.png`. Re-rendering the library overwrites those files in place, so the page updates with no README change. The shot ids are the ones in `app/assets/screenshots/screens/index.md`, and the hero and section picks are in `spec.md` section 4.1.

### The image check

`app/fork/conversion/check_readme_images.py` follows `check_catalog_anchors.py`: `python3 -I app/fork/conversion/check_readme_images.py --root .` exits 0 on pass and 1 on fail. It parses `README.md` (and `app/README.md` if Q4 keeps images there) for `![alt](path)` and `<img src="path">`, skips `http` and `https`, and builds four failure lists:

- `missing`: the local path does not resolve from the document folder.
- `unlisted`: the image is outside the screenshot library or its shot is not linked from `screens/index.md`.
- `moving`: the index marks the shot as moving.
- `stale`: the `Head:` commit in `screens/index.md` is not the same as or a descendant of `git rev-list -1 HEAD -- app/native/sources/native-app`.

Output is one summary line and one `RESULT: PASS` or `RESULT: FAIL` line, with each failing row printed under it. The check runs in the gate's checker step and in the doc-check CI job from 079 Q7. The rule also goes into the docs-alignment reference of the local `sk-code` mode from 077 and into the PR template.

### Other docs

Each path in `spec.md` section 5 gets one edit pass. Legal files stay untouched. Site HTML and docs deleted by 072 get no polish. The About screen gains one tagline line under the title, taken from the Q1 answer, and `SKILL.md` gets the new description line.

### GitHub metadata

Prepared as one `gh repo edit` command with the description, an empty or new homepage, and the topic flags (`--add-topic`), plus a 1280x640 PNG in `scratch/` for the operator to upload in Settings because GitHub's API has no social preview endpoint. Applied only after operator approval.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

### Phase 0: Wait for 074 and 078 tier 1 (DeepSeek)
Verify the paths and the visible name, read the landed state of 072, 073, 076 and 079, record the screenshot index `Head:` and the doc check baseline. No edit starts before this record exists.

### Phase 1: Style study, outline and tagline pick (DeepSeek; Opus medium optional)
Confirm the style study and outline in `spec.md` sections 3 and 4 against the landed tree, put Q1 to Q4 to the operator, and review the hero candidates `01-meetings-list.png` and `02-meetings-today.png` on the re-rendered set. Opus medium is used only if the hero needs a frame or a visual pick.

### Phase 2: README with `/create:readme` (DeepSeek)
Run `/create:readme` on the root `README.md` using the `sk-create-readme` front-page template and the outline. Draft in `scratch/`, validate with `validate_document.py` and `check_readme_references.py`, run the HVR scan, then write `README.md`, read it back from disk and review the rendered anchors and images.

### Phase 3: Screenshot wiring and stale check (DeepSeek)
Add the image references and the check script, wire the check into the gate checker block and CI, add the docs-alignment rule and the PR template line. Prove the check passes on the tree and fails on a missing image, an unlisted shot and a simulated UI commit newer than `Head:`. No screenshot harness code changes.

### Phase 4: Other user-facing docs (DeepSeek)
Apply the section 5 edits to `app/README.md` per Q4, the contributing and community files, `SKILL.md`, `references/user-guide.md`, the changelog READMEs, `.github/PULL_REQUEST_TEMPLATE.md`, and add a short root `ROADMAP.md`. Verify brand and link searches carry only legal attribution and historical lines. Add the changelog entries in the 073 scheme.

### Phase 5: GitHub metadata (DeepSeek prepares, operator applies)
Write `W/github-metadata.md` with the exact `gh repo edit` command and the topics, and `W/social-preview.png` at 1280x640 made from a library screenshot. After the operator's yes, run the command or hand it over, and verify with `gh repo view --json description,homepageUrl,repositoryTopics`. The social preview upload stays with the operator in GitHub Settings.

### Phase 6: Closing alignment (DeepSeek)
Run `/local-skilled-alignment` report-only from the repository root on the landed commits (CHK-092 style, the same closing run packets 064 to 080 use), fix or record every P0 and P1 finding, and keep the report path in `implementation-summary.md`.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

- `validate_document.py README.md` and `check_readme_references.py README.md` from the Skilled repo, plus `node .skilled/skills/system-spec-kit/runtime/cli/check-markdown-links.cjs` across the edited markdown.
- HVR scan: `grep -n` for em dash, semicolon, banned words and setup phrases over the new README and edited docs.
- Anchor check: every nav-line anchor equals a heading anchor in the rendered README.
- `check_readme_images.py` self-test: a fixture README with a good image passes, a deleted file fails `missing`, a shot absent from the index fails `unlisted`, a moving shot fails `moving`, and a temporary commit touching the UI source after `Head:` fails `stale`. The temporary commit is created in a scratch clone, never in the main tree.
- GitHub preview: render the README in a markdown previewer or on a branch of a scratch repository before the operator sees it. No push to the public repository without approval.
- Brand scan: `rg -n 'Skilled Transcriber-HQ|Skilled Transcriber\.works|buymeacoffee\.com/phequals7' README.md app/README.md` returns only the credit line allowed by 078 Q7 and 079.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

- 078 tier 1 for the visible name and the re-rendered screenshots, and 074 for the `app/` paths.
- 072 and 073 for README conformance, the user guide path and the changelog scheme.
- 079 for `THIRD-PARTY-NOTICES`, the upstream MIT notice, the root community files and the credits wording.
- 071 for the re-rendered Models shots after the row change, and every later UI packet for the docs-alignment rule.
- 077 for the local `sk-code` `docs-alignment` reference where the README screenshot rule is added.
- `gh` CLI for the approved metadata change, and the operator for the social preview upload.
- `sk-create-readme` scripts and templates in the Skilled checkout for validation and HVR rules.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

No branch is created by this packet and no file outside its own folder is touched except one queue line. A later build reverts a doc commit with `git revert`, which restores the previous README and docs without touching code. A GitHub metadata change is undone with the previous description, homepage and topics values recorded in `W/github-metadata.md` before the change, and the social preview is replaced by the operator in Settings. No screenshot, license or source file is modified by this plan's own steps except the new tracked check script and `ROADMAP.md`, each reverted by the same commit.
<!-- /ANCHOR:rollback -->
