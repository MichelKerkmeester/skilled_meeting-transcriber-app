---
title: "Implementation Plan: Phase 3: vocabulary-folder-improvement"
description: "Add a read-only vocabulary helper, correct and extend the vocabulary and filing references, then wire the catalog, playbook, changelog, guides and manifest for the whole upgrade."
trigger_phrases:
  - "vocabulary folder improvement plan"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 3: vocabulary-folder-improvement

<!-- SPECKIT_LEVEL: 1 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Python 3.9 from macOS, Markdown |
| **Framework** | sk-doc skill format |
| **Storage** | `transcriber.db` read-only, `config.json` read for one key |
| **Testing** | Script runs against the live library, `validate_skill_package.py --strict`, `status.sh` |

### Overview
Write `scripts/vocabulary.py` with two subcommands and prove them against the live library. Correct line 68 of the vocabulary reference, add its review workflow and a structure review to the filing reference. Then wire the release: catalog, playbook, changelog 1.1.2.0, guides, history and manifest.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] Problem statement clear and scope documented
- [x] Success criteria measurable
- [x] Dependencies identified

### Definition of Done
- [ ] All acceptance criteria met
- [ ] `scan` reports the misheard name 28 times and `validate_skill_package.py --strict` exits 0
- [ ] Docs updated (spec/plan/tasks)
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
Read-only helper script

### Key Components
- **`scripts/vocabulary.py export`**: without it an agent would pass `config.json`, which holds API keys, to `--dictionary`, or copy it by hand.
- **`scripts/vocabulary.py scan`**: without it a vocabulary review is one grep per word per meeting with no per-meeting count.

### Data Flow
`export` reads `custom_words` from `config.json` and writes three fields per entry to a path in `$TMPDIR`. `scan` reads the same entries, opens `transcriber.db` in read-only mode, and counts each replacement entry's source form in the transcripts of the chosen range.
<!-- /ANCHOR:architecture -->


---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Setup copies the files this phase edits to `scratch/`. Implementation writes the script, then the two references, then the release files. Verification runs the script, the skill validator, the manifest check and `status.sh`. The ordered work is in `tasks.md`.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

`python3 -I scripts/vocabulary.py scan --from 2026-11-29 --to 2026-12-01` must report the misheard name 28 times. `export` output must hold three keys per entry and no key-like field. A missing `custom_words` must exit 2.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

`python3` and `sqlite3` from macOS, the Skilled repository's `validate_skill_package.py` and `ci-skill-root-metadata.cjs`. No new package.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

Trigger: the script misreports or a validator fails. Delete `scripts/vocabulary.py`, `changelog/v1.1.2.0.md` and the new catalog and playbook files, and restore the edited files from the copies kept outside the repository in `context/spec-scratch/` (git-ignored).
<!-- /ANCHOR:rollback -->

---
