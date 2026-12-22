---
title: "Implementation Plan: Phase 76: retire-upstream-repin"
description: "Retire the upstream repin and merge tooling in four phases: verify the file:line inventory, delete the pin and repin-only tools and simplify fork.sh, rewrite the docs and add the light upstream-ideas note, then verify the build, gate, checkers and legal notices. Owner DeepSeek. Recommended before 074."
trigger_phrases:
  - "retire upstream repin plan"
  - "phase 76 plan"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 76: retire-upstream-repin

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Bash, Python 3, Markdown; no Swift source change |
| **Files** | `transcriber-app/fork/UPSTREAM.json`, the repin-only files under `transcriber-app/fork/conversion/`, `scripts/fork.sh`, the fork and skill docs, `.github` wording, `references/upstream-ideas.md` |
| **Testing** | `bash scripts/fork.sh build`, the gate twice, conversion tool tests, the three checkers, `check-markdown-links.cjs`, `validate_document.py`, `check_changelog_shape.py`, `package_skill.py --check`, `validate.sh --strict` |
| **Owner** | DeepSeek in every phase |

### Overview

The retirement is deletion and wording, not new behavior. The inventory in `spec.md` section 3 lists every item with its `file:line` and a verdict. Phase 1 confirms that inventory and captures the baseline. Phase 2 deletes the pin, the repin-only tools, tests and data and reduces `scripts/fork.sh` to `status`, `build` and `install`, keeping the marker check and the validators. Phase 3 rewrites the docs, adds `references/upstream-ideas.md` and keeps every legal notice. Phase 4 proves the result with the build, the gate, the checkers and a clean diff.

The recommended order is 076 before 074, so the flatten does not rewrite `native/` paths in the rename map and merge tests that this packet deletes. The app folder is renamed `transcriber-app/` to `app/` with 074 and 078; this packet uses today's `transcriber-app/` paths because it lands first, and the docs it rewrites are path-updated to `app/` by 074. The product is Skilled Transcriber. The full reasoning is in `spec.md` section 7.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [ ] This packet validates with `RESULT: PASSED`
- [ ] Q1 to Q5 are answered, with Q2 for the marker check and Q3 for `logic_diff.py` and the conversion tools
- [ ] The baseline is captured on the machine that will run the phases

### Definition of Done
- [ ] No `UPSTREAM.json`, repin-only tool, test or data file remains
- [ ] `scripts/fork.sh status`, `build` and `install` work without the pin, and `verify_markers` still runs
- [ ] Every legal notice has an empty diff
- [ ] The docs describe upstream as an ideas reference only and `references/upstream-ideas.md` exists
- [ ] The build prints `ok`, the gate passes twice, the three checkers hold their baselines, and the doc checkers pass
- [ ] Every row of `acceptance-criteria.md` is `Met`
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

- **One source of changes.** `transcriber-app/` is the fork's own tree. No pin, map or merge command links it to upstream.
- **Delete the appendage, not the archive.** `UPSTREAM.json`, `renames.json`, `fork-delta.txt`, the merge engine, the one-time conversion tools and their tests go; timeline rows, completed spec packets and git history keep the past.
- **Keep the checks the fork still runs.** `convention_check.py`, `check_catalog_anchors.py`, `check_playbook_scenarios.py` and their tests stay; `verify_markers`, `markers.json`, `features.tsv` and `settings.json` stay unless Q2 says otherwise.
- **Upstream stays an idea source.** `references/upstream-ideas.md` holds a short human procedure for reading upstream changes and porting ideas by hand, with no merge, pin or `remove` list.
- **Legal notices stay byte-identical.** No edit touches `LICENSE`, `NOTICE`, `DCO`, package licences, model attributions or upstream credit sentences.
- **Command surface shrinks.** `scripts/fork.sh` exposes `status`, `build` and `install`; its status output no longer prints an upstream base or newest tag.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

### Phase 1: Inventory and baseline (owner DeepSeek)

Re-read every row of `spec.md` section 3 against the tree and record any drift in `W/inventory.md`. Capture the baseline before any change: `bash scripts/fork.sh build` (`ok` line, test and suite counts), the gate twice, the surviving converter tests, the three checkers, the doc checkers and `git status`. Answer Q1 to Q5 and record them in `spec.md` section 8. Records: `W/inventory.md`, `W/baseline.txt`, `W/gate-before.log`, `W/checkers-before.txt`.

### Phase 2: Retire the tooling and tests (owner DeepSeek)

Delete `transcriber-app/fork/UPSTREAM.json`; the repin-only tools and tests listed in `spec.md` section 3A (`upstream_merge.py`, `test_upstream_merge.py`, `renames.json`, `fork-delta.txt`, `apply_mechanical.py`, `test_apply_mechanical.py`, `plan_slices.py`, `test_plan_slices.py`, `kebab_names.py`, `test_kebab_names.py`, plus `logic_diff.py`, `test_logic_diff.py` and `testdata/` if Q3 retires them). Simplify `scripts/fork.sh`: delete `PIN_FILE`, `pin_get`, `latest_release_tag`, `remove_paths`, `swap_tree` when unused, `cmd_repin`, the pin preflight and the `repin` dispatch; strip the base and upstream lines from `cmd_status`; update the header, usage and exit-code text; keep `verify_markers`, `verify_shortcuts`, `verify_app`, `cmd_build` and `cmd_install`. Check whether `.github/workflows/conversion-tools.yml` and its comment still name the right tools. Records: `W/delete.txt`, `W/fork-sh.diff`, `W/test-run.log`.

### Phase 3: Docs and the upstream-ideas note (owner DeepSeek)

Rewrite the docs in `spec.md` section 3D: `transcriber-app/fork/README.md`, `transcriber-app/fork/conversion/README.md`, `transcriber-app/fork/code-conventions.md` at the repin-only lines, `transcriber-app/ARCHITECTURE.md` at the conversion-tools and ADR lines, `scripts/README.md`, `USER-GUIDE.md`, `references/system-map.md`, the history file (keep old rows, add one dated retirement row), `.github` wording and `.github/PULL_REQUEST_TEMPLATE.md` if Q3 touches `logic_diff.py`. Update `transcriber-app/changelog/README.md` for repin wording only after 073 settles its scheme. Check the catalog and playbook entries listed in section 3D and record no-change where none names the repin. Create `references/upstream-ideas.md`, add its row in `references/README.md` and route it per Q5. Verify every legal notice is byte-identical and every attribution sentence in the rewritten README stays. Records: `W/docs-diff.txt`, `W/links.log`, `W/legal-diff.txt`.

### Phase 4: Verification and closure (owner DeepSeek)

Run the checks from the final tree: `bash scripts/fork.sh build` for the `ok` line, the gate twice, `python3 -I -m unittest discover -p 'test_*.py'` in `transcriber-app/fork/conversion`, the three checkers, `node .skilled/skills/system-spec-kit/runtime/cli/check-markdown-links.cjs`, `validate_document.py` on edited docs, `check_changelog_shape.py`, `package_skill.py --check` on the named copy, a final `rg` for `repin|UPSTREAM\\.json` outside `specs/`, history and the ideas note, and `validate.sh --strict` on this packet. Read `git status --porcelain` and name every intended file; commit only on the operator's go-ahead. Records: `W/build-after.log`, `W/gate1.log`, `W/gate2.log`, `W/checkers-after.txt`, `W/validate.log`, `W/status.txt`.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

- **Build and status**: `bash scripts/fork.sh build` prints one `ok` line whose checks still include fork markers and Shortcuts metadata; `bash scripts/fork.sh status` prints no upstream base or tag line; `bash scripts/fork.sh repin` is refused as an unknown command.
- **Gate**: the 059 gate passes twice from the final tree with the same test and suite counts and every baseline suite name present.
- **Validators**: the surviving converter tests print `OK`; the catalog anchor checker, playbook scenario checker and convention checker print their baseline counts.
- **Docs**: link checker clean; `validate_document.py` reports no `render_*` warning on edited or new docs; the changelog shape check prints `fail=0`; the package check holds its recorded baseline on the named copy.
- **Legal**: `git diff -- LICENSE transcriber-app/LICENSE transcriber-app/NOTICE transcriber-app/DCO` and the native licence and notice paths are empty, and a grep of rewritten docs still finds the attribution sentences.
- **Leftover check**: `rg -n "repin|UPSTREAM\\.json|upstream_merge|renames\\.json|fork-delta"` over tracked files outside completed spec packets, old history rows and `references/upstream-ideas.md` returns nothing.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

- Operator answers to Q1 to Q5 before phase 2.
- `074-flatten-app-layout`, recommended after this packet; if it lands first, re-read the inventory paths against the flattened `app/` tree.
- `078-fork-rebrand-and-sponsor-removal`, which names the app Skilled Transcriber and renames the app folder to `app/` with 074; after both the docs rewritten here live under `app/`.
- `073-prerelease-version-renumber`, for the app changelog scheme and the bundle decision; coordinate the repin wording in `transcriber-app/changelog/README.md` (later `app/changelog/README.md`).
- `072-app-docs-to-skill-references`, which owns `transcriber-app/docs` and shared skill docs.
- `075-sk-code-alignment`, which treats upstream-derived code as our own and may update `.github/PULL_REQUEST_TEMPLATE.md` and the `code-conventions.md` pointer.
- `xcodegen` and full Xcode on the build Mac for the build proof.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

No branch is created and no database or meeting data is touched. Every deletion is a tracked file recoverable from the commit before the retirement.

- Before the commit: `git checkout -- .` and `git clean -fd transcriber-app references` restore the tree; nothing is staged until the operator says so.
- After the commit: revert the phase commits in reverse order. The deletions return from git history, `scripts/fork.sh` and the docs return to their previous text, and `references/upstream-ideas.md` is removed.
- A deleted file needed later is recovered with `git show <before-commit>:transcriber-app/fork/UPSTREAM.json > "${TMPDIR}UPSTREAM.json"` and never by re-pinning upstream.
- The installed app is untouched unless phase 4 takes an install, and `fork.sh install` prints its own undo line.
<!-- /ANCHOR:rollback -->
