---
title: "Feature Specification: Phase 73: prerelease-version-renumber"
description: "The skill changelog renumbered from 1.x to a pre-release 0.1.x line of 12 entries through 0.1.11.0 with SKILL.md anchored to the newest entry, and the app changelog and bundle default on their own 0.1.x line at 0.1.0.0 and 0.1.1.0 under Skilled Transcriber."
trigger_phrases:
  - "prerelease version renumber"
  - "phase 73 version renumber"
  - "skill changelog 0.1.0.0"
  - "0.1.11.0 skill version"
  - "app changelog version scheme"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 73: prerelease-version-renumber

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1, the operator asked for it on 2026-12-14 |
| **Status** | Closed on 2026-12-17: four commits in the q073 clone, closing records in the single records commit, build, render and both gate runs at the landed commit run by the orchestrator, hidden install deferred to the operator and no tag or release created (parked for the operator) |
| **Created** | 2026-12-14 |
| **Branch** | none; built in the q073 clone as local commits without a branch or push |
| **Parent Spec** | ../spec.md |
| **Phase** | 73 of 73 |
| **Predecessor** | 071-models-list-row-fields (no 072 packet exists in this folder) |
| **Successor** | None |
| **Handoff Criteria** | This packet validates with `RESULT: PASSED`, Q1 to Q7 are answered with dated defaults, every acceptance row is Met or Waived with its reason, the hidden install is deferred to the operator and the orchestrator lands the records commit. |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

**Scope Boundary**: the twelve skill changelog entries and the version string that names them, the `SKILL.md` edition, the changelog index, one dated history line, and the app changelog and bundle version under the Q1 and Q2 answers. It names every other place a version string lives so the build does not miss one.

It does **not** rewrite history. The timeline rows, the spec packets and the per-document frontmatter editions keep the versions they were written with. No app behavior changes, no meeting data is read and no bundle is built.

**Dependencies**:

- `060-changelog-tracking`, which wrote the six entries and the app entry.
- `.skilled/skills/sk-doc/sk-create-changelog/SKILL.md`, the changelog format contract.
- `.skilled/skills/sk-doc/sk-create-frontmatter/references/frontmatter-versioning.md` section 3, the `SKILL.md` anchor rule.
- `078-fork-rebrand-and-sponsor-removal`, which names the app Skilled Transcriber and renames `transcriber-app/` to `app/` with 074; phase 4 waits for that rename so the app changelog path is `app/changelog/` and its first entry is written once under the new name.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### User Request (verbatim, 2026-12-14)

> "Also all changelogs should renumber to 0.1.0.0 and upwards as this is pre release"

### New Operator Decision (verbatim, 2026-12-14)

> "I do not expext to ever repin from source and only take ideas / logic from upstream if they improve a feature we use or add something new we want too"

The upstream project is no longer tracked as a source to repin or merge; it is a reference for ideas only. Constraints that existed only to keep repins working are gone. The app changelog decision therefore leans to its own `0.1.0.0` line with the upstream base noted once in the app changelog README, not in every entry. The bundle version question is left open, with the recommendation updated below. The repin tooling itself is retired in `076-retire-upstream-repin`.

### New Operator Decisions (verbatim, 2026-12-14)

> "Skilled Transcriber will be the name of our app."

> "when we renamed we should also rename transcriber-app folder to /app"

> "And ofcourse update all path references"

The product is Skilled Transcriber, its short label is Transcriber and its CLI is `skilled-transcriber`; the bundle ID, the `transcriber-cli` binary, the skill name and the repository names stay open (078 Q2 to Q5). The app folder becomes `app/` with every path reference updated (074 and 078). The app changelog line therefore starts at `0.1.0.0` under the new name Skilled Transcriber: the pending app entry becomes `app/changelog/v0.1.0.0.md` naming Skilled Transcriber, and the app changelog README names the app as Skilled Transcriber. Future-state paths in this packet use `app/`; the measured blocks below keep the `transcriber-app/` paths read on 2026-12-14.

### Problem Statement

The skill's changelog starts at 1.0.0.0 and ends at 1.1.4.0, and `SKILL.md` carries 1.1.4.0. A 1.x line reads as a shipped product, while nothing here has shipped as a release and there are no git tags. The app changelog uses a third scheme again, the upstream based `v0.8.6-fork.1`.

The operator wants one pre-release signal. The renumber is not a find and replace: the changelog filenames are the version contract, `SKILL.md` has to equal the newest entry, the index links each file, and several documents record the old versions as history that must stay true.

### Purpose

Move the skill changelog to a 0.1.x line in `+0.0.1.0` patch steps through 0.1.11.0, anchor `SKILL.md` at 0.1.11.0, name every version string with its file and line, and apply the answered app decision: its own 0.1.x line with upstream v0.8.6 noted once and the bundle default at 0.1.1.0.
<!-- /ANCHOR:problem -->

---

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

Read on 2026-12-14 in this folder, planning only, no file renamed or edited:

```text
$ ls changelog
README.md  v1.0.0.0.md  v1.1.0.0.md  v1.1.1.0.md  v1.1.2.0.md  v1.1.3.0.md  v1.1.4.0.md

$ ls transcriber-app/changelog
README.md  v0.8.6-fork.1.md

$ rg -n '^version:' SKILL.md
5:version: 1.1.4.0

$ git tag -l | wc -l
0

$ rg -n 'DEFAULT_APP_VERSION' transcriber-app/scripts/build_native_app.sh
26:DEFAULT_APP_VERSION="0.8.6"

$ for f in changelog/v*.md; do git log -1 --format='%ad' --date=short -- "$f"; done
2026-12-02
2026-12-02
2026-12-02
2026-12-02
2026-12-04
2026-12-14
```

Two facts follow. There are no tags, so no tag has to move. The first four entries were committed together on 2026-12-02 by `060-changelog-tracking`, so a file's date is the day it was written down, not the day of the release it records.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope

- The twelve skill changelog files: their names, their frontmatter, their identity phrases and their `version` keys.
- `SKILL.md` frontmatter, the skill edition.
- `changelog/README.md`, the example name and the table of twelve links.
- One dated line in `references/history-and-open-items.md`, and any open item it settles.
- The app changelog and its README, only under the answer to Q1.
- This packet's records.

### Out of Scope

- Rewriting a timeline row, a spec packet or a frontmatter edition of another document.
- Any change to an app source file, a test, a build, a bundle or an install, except the bundle version value and its readers that Q2 may select.
- Any commit, tag or push before the operator's go-ahead.
- Any read of `meeting-notes/`, `local-settings.json`, `config.json` or `~/Library/Application Support/Skilled Transcriber`.

---

### 3.1 Skill Version Mapping

The mapping keeps order and count: twelve releases become twelve releases, one patch step apart.

| Order | Old | New | Entry topic |
|-------|-----|-----|-------------|
| 1 | v1.0.0.0 | v0.1.0.0 | First release: system map, filing rules, guarded move, recaps, templates, status check |
| 2 | v1.1.0.0 | v0.1.1.0 | Feature catalog and a playbook scenario per feature |
| 3 | v1.1.1.0 | v0.1.2.0 | Skill moves to the folder root, status gets its own route |
| 4 | v1.1.2.0 | v0.1.3.0 | CLI reference, improvement workflows, vocabulary helper, filing hook |
| 5 | v1.1.3.0 | v0.1.4.0 | Notes export tree, export move in the hook, re-transcribe route |
| 6 | v1.1.4.0 | v0.1.5.0 | Forked app and build script, fork commands, public repository |
| 7 | v1.1.5.0 | v0.1.6.0 | Canonical Meeting summary renderer, updated default template, post-meeting formatter waiter |
| 8 | v1.1.6.0 | v0.1.7.0 | Batch resummarize helper, workflow reference, router intent, NOTE-004 |
| 9 | v1.1.7.0 | v0.1.8.0 | Generic meeting template names Meeting and Daily |
| 10 | v1.1.8.0 | v0.1.9.0 | Generic operator wording, neutral examples, local rule 9 folder setting, home-relative paths |
| 11 | v1.1.9.0 | v0.1.10.0 | Skilled Transcriber naming, sponsor removal, no network analytics, legal attribution kept |
| 12 | v1.1.10.0 | v0.1.11.0 | Public README and docs marketing from packet 081, recorded as Q7 |

**Dates and order check.** No entry carries a date field, so the order is the in-file signal and it matches one continuous story. The history file dates 1.1.1.0 at 2026-11-29 (`references/history-and-open-items.md:100`), 1.1.2.0 at 2026-12-01 (`:103` and `:104`) and 1.1.3.0 at 2026-12-03 (`:117`), whose file was committed 2026-12-04 at `572a07d`. 1.1.4.0 has no history row: its file was committed 2026-12-14 at `1dde569`. 1.0.0.0 and 1.1.0.0 have no dated line either, and all four early files share the 2026-12-02 commit `a77163d`. One anomaly is already on record: the timeline's 2026-11-28 row carries the folder move that the 1.1.1.0 entry describes, while the 1.1.1.0 row is dated 2026-11-29. The renumber must preserve version order and must not invent or move a date.

**Does the step rule allow a different mapping?** No, not without leaving the lane the operator named. The sk-doc standard computes a patch bump as `{MAJOR}.{MINOR}.{PATCH+1}.0` (`sk-create-changelog/SKILL.md` section 4), which is exactly `+0.0.1.0`. The fourth segment is a build bump, reserved for a hotfix, a typo or a second build of a version that already shipped (`0.1.0.1`). These are twelve separate releases with reader-visible changes, so a build bump would misdescribe eleven of them. Folding two entries into one version would delete a release from the record. Recommendation: the straight patch mapping in the table above. It starts below the standard's default first version of `v1.0.0.0`, which is the operator's deliberate pre-release choice and is recorded as a decision (Q4).

**Tree drift read 2026-12-17.** The tree moved on after this spec was written on 2026-12-14. `changelog/` now holds 12 entries: the six mapped above plus v1.1.5.0, v1.1.6.0, v1.1.7.0, v1.1.8.0, v1.1.9.0 and v1.1.10.0, because packets 019, 020, 078 and 081 added one each. The same patch mapping extends them in order through v0.1.11.0: v1.1.5.0 to v0.1.6.0, v1.1.6.0 to v0.1.7.0, v1.1.7.0 to v0.1.8.0, v1.1.8.0 to v0.1.9.0, v1.1.9.0 to v0.1.10.0 and v1.1.10.0 to v0.1.11.0. `SKILL.md` is anchored at 0.1.11.0. Packet 081's two entries joined the renumber and the bundle default settled at 0.1.1.0, recorded as Q7 in section 7. The app folder is already `app/` after 074 and the product is already named Skilled Transcriber after 078, so the future-state paths in this packet are live paths and the `transcriber-app/` blocks above stay as measurements from 2026-12-14. The two app changelog entries, v0.1.0.0.md and v0.1.1.0.md, have no `version:` key in frontmatter and the packet follows the file as the 060 packet wrote it: title, both identity phrases and H1 change, the body stays.

---

### 3.2 Every Place A Version String Lives

**A. The skill release version, which the renumber changes**

| Place | Line(s) | What it holds |
|-------|---------|---------------|
| `SKILL.md` | 5 | `version: 1.1.4.0`, the skill edition |
| `changelog/v1.0.0.0.md` | 2, 5, 6, 10 | Title, both identity phrases, `version: 1.0.0.0` |
| `changelog/v1.1.0.0.md` | 2, 5, 6, 10 | Title, both identity phrases, `version: 1.1.0.0` |
| `changelog/v1.1.1.0.md` | 2, 5, 6, 10 | Title, both identity phrases, `version: 1.1.1.0` |
| `changelog/v1.1.2.0.md` | 2, 5, 6, 10 | Title, both identity phrases, `version: 1.1.2.0` |
| `changelog/v1.1.3.0.md` | 2, 5, 6, 10 | Title, both identity phrases, `version: 1.1.3.0` |
| `changelog/v1.1.4.0.md` | 2, 5, 6, 11 | Title, both identity phrases, `version: 1.1.4.0` (an extra trigger phrase moves the key to line 11) |
| `changelog/` filenames | six files | The filename is the version contract, so it is also the link target |
| `changelog/README.md` | 17, 25, 26, 27, 28, 29, 30 | The example name `v1.1.2.0.md` and six table rows with link and summary |
| `README.md` | 371 | Links `changelog/`, no version string |
| `changelog/` entry bodies | none | No entry links to another entry and no entry carries a date line |

**B. Historical mentions, which stay as written**

| Place | Lines | What it holds |
|-------|-------|---------------|
| `references/history-and-open-items.md` | 100, 103, 104, 112, 113, 117 | The timeline rows for 1.1.1.0, 1.1.2.0, 1.1.3.0 and the two privacy fixes |
| `specs/system/002-skill-upgrade-cli-and-workflows/003-vocabulary-folder-improvement/` | spec.md 31, 48, 84, 99; plan.md 29, 94; tasks.md 50; implementation-summary.md 65, 75, 78; graph-metadata.json 51, 128, 130; goal.md 48, 117 | The 1.1.2.0 release and its files |
| `specs/system/003-library-open-items/` | spec.md 85; implementation-summary.md 78; graph-metadata.json 51, 129, 131 | `changelog/v1.1.2.0.md` |
| `specs/system/004-external-style-readme/` | spec.md 67, 81; tasks.md 51, 52, 53; implementation-summary.md 63; graph-metadata.json 43, 81, 83 | `changelog/v1.1.2.0.md` |
| `specs/system/005-library-optimize-and-export/` | spec.md 81; implementation-summary.md 62; graph-metadata.json 48, 109, 111 | `changelog/v1.1.3.0.md` |
| `specs/system/007-fork-in-repo-and-repin/` | decision-record.md 74 | `changelog v1.1.3.0` |
| `specs/system/010-app-fork-improvements/060-changelog-tracking/` | spec.md 3, 7, 50 | The 1.1.3.0 to 1.1.4.0 state it measured |

**C. Per-document editions, which are not the skill version**

| Place | Count | Rule |
|-------|-------|------|
| `references/*.md`, `feature-catalog/*.md`, `manual-testing-playbook/*.md`, `ROUTER.md` | 56 files outside `changelog/`, `specs/` and `transcriber-app/` carry `^version:` | Each is that document's own edition, raised when its body changes |
| `transcriber-app/**/*.md` | 631 files, `transcriber-app/ARCHITECTURE.md` among them | Same rule, app docs only |

The source is explicit: `SKILL.md` carries the skill edition and equals the newest changelog entry, while every other doc carries its own edition (`frontmatter-versioning.md` section 3, and `sk-create-changelog/SKILL.md` step 6: never the `README.md` or a hub `ROUTER.md` version). Recommendation: leave all of them alone. `feature-catalog/feature-catalog.md:9` stays 1.1.0.0, `manual-testing-playbook/manual-testing-playbook.md:9` stays 1.2.0.0 and `ROUTER.md:9` stays 1.0.0.0, because renumbering them would claim a document changed when only the skill edition did (Q5).

**D. Places with no version string, checked**

| Place | Result |
|-------|--------|
| `AGENTS.md` (this folder) | No `version:` and no release number |
| `USER-GUIDE.md` | No version string and no changelog reference |
| `README.md` | Links both changelogs at lines 371 and 372, names no version |
| `scripts/*.sh`, `scripts/*.py` | No script reads the skill version. `scripts/status.sh:48` and `scripts/fork.sh:468` read the app bundle version |
| `.skilled` validators | Check the four-part shape and the `SKILL.md` anchor, not a literal number |
| Git tags | None. `git tag -l` is empty, so no tag has to be moved or deleted |

---

### 3.3 The App Changelog Decision (Answered)

The app changelog originally held one pending entry, `transcriber-app/changelog/v0.8.6-fork.1.md`, and its README stated the fork had no version of its own: the build set the app version from upstream, and the fork counter lived in the file name only (`transcriber-app/changelog/README.md:27` and `:35`). It now holds `app/changelog/v0.1.0.0.md` and `app/changelog/v0.1.1.0.md` under Skilled Transcriber.

**Option (a), the recorded decision: renumber the app changelog to its own pre-release line, starting at v0.1.0.0 under the new name Skilled Transcriber, with the upstream base noted once in the app changelog README, not per entry.** The README's version scheme section is rewritten and names upstream `v0.8.6` once as the historical base. The first entry names Skilled Transcriber and its folder is `app/changelog/` after 074 and 078. This satisfies "all changelogs" literally and gives both components a 0.1.x signal. The cost is that 0.1.0.0 now names two different things, the skill's first entry and the app's first entry, and each README names its component.

**Option (b): keep the app on the upstream based scheme and renumber only the skill.**
This is cheaper and keeps the base visible in the app file name. The cost is that the operator's "all changelogs" is only half done, and the app still reads as a fork of a released 0.8.6 line.

**Recommendation: (a), with the upstream base noted once in the app changelog README.** Under the operator decision of 2026-12-14 there is no repin to stay compatible with, so the app line belongs to the fork. Q2 is answered yes: move the bundle version to 0.1.1.0 with the app line, the newest app release after Q7, so About, `status`, diagnostics and the docs stop reporting 0.8.6 while the changelog's newest entry says 0.1.1.0. The only cost is the set of readers below and the historical docs that name 0.8.6, and repin tooling no longer constrains any of it.

**What reads the bundle version** (the blast radius if the operator also moves the bundle):

| Reader | Line | What it does |
|--------|------|--------------|
| `app/scripts/build_native_app.sh` | 26 | `DEFAULT_APP_VERSION="0.8.6"`, the source of the value |
| `app/scripts/build_native_app.sh` | 384, 386, 485, 486 | Writes `CFBundleVersion` and `CFBundleShortVersionString` into both plists |
| `app/scripts/build_native_app.sh` | 28, 29 | `APP_BUNDLE_VERSION` and `APP_SHORT_VERSION` derive from it, and `TRANSCRIBER_BUILD_VERSION` overrides it |
| `app/native/sources/native-app/about-view.swift` | 19 | The About window's `v` value |
| `app/native/sources/native-app/app-identity.swift` | 20 | `marketingVersion`, with the 0.0.0 fallback |
| `app/native/sources/native-app/diagnostic-incident.swift` | 96, 97 | The version and build in a diagnostic report |
| `app/native/sources/native-app/icloud-sync-engine.swift` | 259, 260 | The version recorded for sync |
| `scripts/fork.sh` | 468 | The `installed` line in `status` |
| `scripts/status.sh` | 48 | The status check's app line |
| `app/scripts/create_dmg.sh` | 29 | The DMG name |
| `app/scripts/verify_update_flow.sh` | 286, 287 | Reads both bundle keys in the update check |
| `app/scripts/release-alpha.sh` | 210 | The alpha release names its DMG from the bundle |
| `app/scripts/RELEASE_CHECKLIST.md` | 17, 138 | The checklist step that bumps the two keys, and the installed-value check |
| `app/feature-catalog/app-shell/about-screen.md` | 27 | Records that the Version row reads `CFBundleShortVersionString` |

**Sparkle.** The fork build passes an empty feed, `TRANSCRIBER_SPARKLE_FEED_URL=""` (`scripts/fork.sh:752`), and the post-build check refuses a bundle whose `SUFeedURL` is set (`scripts/fork.sh:430-432`). The fork has no update feed, so a bundle version change cannot break an update. It does change what About and `status` print.

**Fork markers and the repin tools.** The marker check reads literal source strings from `app/fork/markers.json` after the app rename (today `transcriber-app/fork/markers.json`, `scripts/fork.sh:366`), never the version. `transcriber-app/fork/UPSTREAM.json:3` pins `"tag": "v0.8.6"`, but the operator decision of 2026-12-14 retires the pin and `repin` in `076-retire-upstream-repin`. The conversion tools and their tests mention no app version; the one `version: 1.0.0.0` in `conversion/test_check_playbook_scenarios.py:146` is a fixture frontmatter. So a bundle change breaks no repin constraint any more. Under option (a) the app changelog README names `v0.8.6` once as the upstream base the first entry built on.

**Documentation that names 0.8.6 as a fact.** `SKILL.md:117`, `references/system-map.md:35` and `:41`, `references/cli-capabilities.md:16`, `README.md:93`, `manual-testing-playbook/manual-testing-playbook.md:69` and `transcriber-app/changelog/README.md:27` name it as a current fact, so Q2's answer updates them if the bundle moves. Historical rows and phase records keep 0.8.6 as what it was. `transcriber-app/fork/UPSTREAM.json:3` is retired by 076, not updated.

---

### 3.4 The sk-doc Constraints The Renumber Must Keep

Read from `.skilled/skills/sk-doc/` on 2026-12-14.

| Constraint | Source | What it means here |
|------------|--------|--------------------|
| Four dot-separated integers, `^\d+\.\d+\.\d+\.\d+$` | `sk-create-frontmatter/references/frontmatter-versioning.md` section 2, and `sk-create-skill/scripts/package_skill.py:458` | `0.1.5.0` is valid. Three-part or `0.1.5` is not |
| `SKILL.md` equals the newest changelog entry, compared as integer tuples | `frontmatter-versioning.md` section 3 | `SKILL.md:5` becomes 0.1.5.0, the highest filename |
| A changelog entry keeps the version of the release it records | `package_skill.py:936-941` | Each renamed file's `version:` equals its new filename |
| The filename is an exact version contract and is never slug-normalized | `sk-create-changelog/SKILL.md` section 4 | Rename with `git mv`, never by a slug tool |
| Five frontmatter keys in order, both identity phrases, description at most 250 characters, `importance_tier: "normal"`, `contextType: "general"` | `sk-create-changelog/SKILL.md` section 5 | Each entry keeps its shape; only the number changes |
| Compact shape: summary, `## What's New at a Glance`, `## Upgrade`, no `---` rule in the body | `sk-create-changelog/SKILL.md` section 5 and `assets/changelog-template.md` | Content is not rewritten by this packet |
| No version reuse, strictly sequential, one new file per release | `sk-create-changelog/SKILL.md` sections 9 and 10 | Two renames or two releases may not share a number |
| Other docs keep their own edition | `frontmatter-versioning.md` section 3, `sk-create-changelog/SKILL.md` step 6 | The 56 skill docs outside the changelog are untouched |
| Shape gate and voice scan before writing | `check_changelog_shape.py`, `hvr_scan.py` | Run on every renamed entry in phase 5 |
| The first release is normally `v1.0.0.0` | `sk-create-changelog/SKILL.md` section 3 | Starting at 0.1.0.0 is a recorded deviation, the operator's pre-release instruction |

---

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `changelog/v1.0.0.0.md` to `changelog/v0.1.0.0.md` | Rename and edit | Filename, title, both identity phrases, `version` |
| `changelog/v1.1.0.0.md` to `changelog/v0.1.1.0.md` | Rename and edit | Same four fields |
| `changelog/v1.1.1.0.md` to `changelog/v0.1.2.0.md` | Rename and edit | Same four fields |
| `changelog/v1.1.2.0.md` to `changelog/v0.1.3.0.md` | Rename and edit | Same four fields |
| `changelog/v1.1.3.0.md` to `changelog/v0.1.4.0.md` | Rename and edit | Same four fields |
| `changelog/v1.1.4.0.md` to `changelog/v0.1.5.0.md` | Rename and edit | Same four fields, the version key on line 11 |
| `changelog/v1.1.5.0.md` to `changelog/v0.1.6.0.md` | Rename and edit | Same four fields |
| `changelog/v1.1.6.0.md` to `changelog/v0.1.7.0.md` | Rename and edit | Same four fields |
| `changelog/v1.1.7.0.md` to `changelog/v0.1.8.0.md` | Rename and edit | Same four fields |
| `changelog/v1.1.8.0.md` to `changelog/v0.1.9.0.md` | Rename and edit | Same four fields |
| `changelog/v1.1.9.0.md` to `changelog/v0.1.10.0.md` | Rename and edit | Same four fields |
| `changelog/v1.1.10.0.md` to `changelog/v0.1.11.0.md` | Rename and edit | Same four fields, packet 081 entry added under Q7 |
| `SKILL.md` | Modify | `version: 0.1.11.0` on line 5 |
| `changelog/README.md` | Modify | The example name and the twelve table rows |
| `references/history-and-open-items.md` | Modify | One dated line recording the renumber and the mapping, plus the closing landing row |
| `app/changelog/` and `app/changelog/README.md` | Modify, under Q1 (a) | Rename the pending entries to `v0.1.0.0.md` and `v0.1.1.0.md` under the name Skilled Transcriber and rewrite the version scheme section |
| `app/scripts/build_native_app.sh` and its readers | Modify, under Q2 and Q7 | Bundle default 0.1.1.0 with About, status and diagnostics reading it back |
| `specs/system/010-app-fork-improvements/073-prerelease-version-renumber/*` | Create | This packet |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | The twelve skill entries are renamed in order to v0.1.0.0 through v0.1.11.0, with `git mv` so git records a rename |
| REQ-002 | Each renamed entry carries its new number in the title, both identity phrases and the `version` key, and its body, summary and upgrade note are unchanged |
| REQ-003 | `SKILL.md:5` reads `version: 0.1.11.0`, equal to the highest changelog filename, compared as integer tuples |
| REQ-004 | `changelog/README.md` names the new example file and its six rows point at files that exist, each link resolving |
| REQ-005 | No history row, spec packet or other document's old version is rewritten. One dated timeline line records the renumber, both numbers it replaces and the mapping |
| REQ-006 | The 56 per-document `version:` fields outside the changelog keep their values, and the packet records why |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-007 | The app changelog follows the operator's answer to Q1, and Q2 is answered before any bundle value moves |
| REQ-008 | Every renamed entry passes `check_changelog_shape.py`, and the twelve entries and `SKILL.md` pass the four-part shape check |
| REQ-009 | The folder link check passes, `validate.sh --strict` prints `RESULT: PASSED` for this packet, and `git status` shows only intended files |
| REQ-010 | No tracked file gains a meeting title, id, participant name, email address or key, and no forbidden path is read |
| REQ-011 | The commit waits for the operator's go-ahead and names both repositories' state before it runs |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: `ls changelog` lists exactly `README.md` and the twelve entries `v0.1.0.0.md` through `v0.1.11.0.md`, and no `v1.*` file remains.
- **SC-002**: `rg -n '1\.1\.[0-9]+\.0|1\.0\.0\.0' changelog/ SKILL.md` returns only line numbers inside historical spec packets, never a changelog heading, link or `SKILL.md`.
- **SC-003**: `rg -n '^version:' SKILL.md` reads `0.1.11.0`, and the twelve entry `version:` keys equal their filenames.
- **SC-004**: The app changelog holds the operator's chosen scheme, and its README says the same thing as its file names.
- **SC-005**: The shape gate prints `PASS` for each entry, the link check reports no broken target, and this packet validates with `RESULT: PASSED`.
- **SC-006**: `git status --porcelain` in this repository names only the intended files before the commit, and the parent AI Systems repository holds no change from this folder.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | A renamed file breaks a link or a bookmark | A reader lands on a missing file, and the link check fails | Update `changelog/README.md` in the same commit; run the link check over the folder |
| Risk | `SKILL.md` drifts from the newest entry | The frontmatter anchor rule fails and the skill claims a version no entry holds | Compare the two values after the rename, before the commit |
| Risk | An old number survives in a doc a reader trusts | Two schemes appear to be current | The inventory in 3.2 is the checklist; grep the tree at the end |
| Risk | A history row gets "tidied" to the new number | The record becomes false, and a later reader cannot date the old releases | REQ-005 keeps history as written; only a new line is added |
| Risk | The app renumber makes About and the changelog disagree | A reader sees 0.1.0.0 in the file name and 0.8.6 in About | Q1 and Q2 decide it together. The answered decision moves the bundle to 0.1.1.0 with the app line now that repin no longer constrains it, as Q7 records |
| Risk | Two components both start at 0.1.0.0 | A bare number no longer identifies one component | Each changelog README names its component; the history line names both |
| Dependency | `060-changelog-tracking` | It wrote the entries and the app entry, and its README shape is the model | Read both READMEs before editing |
| Dependency | The sk-doc changelog contract | The rename must keep the shape and the anchor rule | Phase 4 runs the shape gate and the version check |
| Dependency | `074-flatten-app-layout` and `078-fork-rebrand-and-sponsor-removal` | The app folder is `app/` after the rename, and the app entry names Skilled Transcriber | Wait for both, then write only `app/changelog/` paths under the new name |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 7. OPEN QUESTIONS

| ID | Question | Why it matters | Proposed default |
|----|----------|----------------|------------------|
| Q1 | Does the app changelog renumber to its own 0.1.x line (a), or stay on `v0.8.6-fork.N` (b)? | It decides whether "all changelogs" includes the app, and how the app README reads | Leaning (a) after the decision of 2026-12-14: the fork's own 0.1.0.0 line under the name Skilled Transcriber, with the upstream base `v0.8.6` noted once in the app changelog README, not per entry |
| Q2 | Under (a), does the bundle version move to 0.1.1.0 as well? | About, `status`, `fork.sh status`, the diagnostics and the docs that name 0.8.6 all follow it. The bundle question stays open in planning | Recommendation updated: yes, move the bundle to 0.1.1.0 with the app line, because repin tooling no longer constrains it and About should not claim 0.8.6 beside a 0.1.x changelog. The operator answers before any reader changes |
| Q3 | Do the entries keep their current dates? | No entry carries a date field, only facts inside the text, so a date can only be invented or preserved | Preserve. Add no date line to an entry |
| Q4 | Is starting at 0.1.0.0 accepted over the standard's `v1.0.0.0` default? | The sk-doc contract states a first version of `v1.0.0.0` | Yes, on the operator's pre-release instruction, recorded in the history line |
| Q5 | Do the 56 per-document `version:` fields stay at 1.x? | Renumbering them would claim a body change that did not happen | Stay. Only `SKILL.md` and the changelog move |
| Q6 | Does the timeline get one line or a line plus a settled decision? | The timeline is the record a later session reads | One dated line that names the mapping and the two numbers it replaces, plus a decision entry only if the operator wants the 0.x start held as a standing choice |
| Q7 | Packet 081 landed first with skill v1.1.10.0 and app v0.8.6-fork.2. Do both join the renumber, and where does the bundle sit? | It decides whether the newest skill and app entries stay on their old lines and whether the bundle reports the newest release | Yes: skill v1.1.10.0 becomes v0.1.11.0 with `SKILL.md` at 0.1.11.0, app v0.8.6-fork.2 becomes v0.1.1.0 and the bundle default moves to 0.1.1.0 |
| Q8 | The body-unchanged leg and the zero-issue validation leg disagree on an old entry that names a playbook id. Which one gives way? | Fixing the body breaks the renumber's byte-identity proof, and keeping it fails a validator rule that postdates the entry | Validation allows the old entry's own issue count, and no more |

### Answers (recorded 2026-12-17)

Each question took its proposed default under the overnight directive, 2026-12-16; the operator answered none of them separately.

| ID | Answer | Decision text |
|----|--------|---------------|
| Q1 | Option (a): the app changelog starts its own 0.1.0.0 line under Skilled Transcriber, with upstream v0.8.6 noted once in `app/changelog/README.md` and not per entry | default taken under the overnight directive, 2026-12-16 |
| Q2 | Yes: the bundle version moves with the app line, to 0.1.1.0 as Q7 extends it, and its readers follow. The bundle ID `com.skilled.transcriber` stays | default taken under the overnight directive, 2026-12-16 |
| Q3 | Preserve: no entry gains a date line and no in-file date moves | default taken under the overnight directive, 2026-12-16 |
| Q4 | Yes: 0.1.0.0 is accepted over the sk-doc default of v1.0.0.0 as the operator's pre-release choice, recorded in the history line | default taken under the overnight directive, 2026-12-16 |
| Q5 | The per-document `version:` fields stay at 1.x; only `SKILL.md` and the changelog move | default taken under the overnight directive, 2026-12-16 |
| Q6 | One dated timeline line naming the mapping and the numbers it replaces, with no new settled-decision entry | default taken under the overnight directive, 2026-12-16 |
| Q7 | Packet 081 landed first and added skill `v1.1.10.0` and app `v0.8.6-fork.2`. Both join the renumber: skill `v1.1.10.0` becomes `v0.1.11.0` and `SKILL.md` reads 0.1.11.0. App `v0.8.6-fork.2` becomes `v0.1.1.0`, one +0.0.1.0 step, and the bundle default moves to 0.1.1.0 so About reports the newest release file | default taken under the overnight directive, 2026-12-17 |
| Q8 | The document validation leg allows each renumbered entry the issue count its old entry already carried, because the body must stay byte-identical. `v0.1.6.0.md` keeps the playbook id its old entry named and no entry may add a new issue | default taken under the overnight directive, 2026-12-17 |
<!-- /ANCHOR:questions -->

---

<!-- ANCHOR:context -->
## 8. CONTEXT

No screenshot or library sample sits in this packet. Every fact above comes from a path, a line and a command in this repository, or from a file under `.skilled/skills/sk-doc/`. The packet reads nothing under `meeting-notes/`, `local-settings.json`, `config.json` or `~/Library/Application Support/Skilled Transcriber`.
<!-- /ANCHOR:context -->
