---
title: "Feature Specification: Start tracking changelogs for the sk-cli-skilled-transcriber skill and the Skilled Transcriber fork app"
description: "The skill changelog stopped at v1.1.3.0 while the skill and its docs kept changing, and the forked app had no changelog at all. This packet writes the pending skill entry and starts an app changelog."
trigger_phrases:
  - "changelog tracking"
  - "Skilled Transcriber fork changelog"
  - "sk-cli-skilled-transcriber v1.1.4.0"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Start tracking changelogs for the sk-cli-skilled-transcriber skill and the Skilled Transcriber fork app

<!-- SPECKIT_LEVEL: 1 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 1 |
| **Priority** | P2 |
| **Status** | Complete |
| **Created** | 2026-12-12 |
| **Branch** | none; built in the clone `~/transcriber-recovery/060` at `85782c0` and handed back as `~/transcriber-recovery/scratch/060.patch` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
The skill changelog ends at v1.1.3.0 from 2026-12-04, but 118 commits landed after it, many of them in the skill's references, guide, catalog and playbook. The forked app in `transcriber-app/` has no changelog, so the Raycast redesign has no user-facing record.

### Purpose
Every later change to the skill or the app has a changelog file to land in, starting with the work already on main.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
$ git log --oneline 572a07d..85782c0 | wc -l
     118
$ ls changelog
README.md v1.0.0.0.md v1.1.0.0.md v1.1.1.0.md v1.1.2.0.md v1.1.3.0.md
$ ls transcriber-app/changelog
ls: transcriber-app/changelog: No such file or directory
$ defaults read /Applications/Skilled Transcriber.app/Contents/Info CFBundleShortVersionString
0.8.6
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Write `changelog/v1.1.4.0.md` for the skill work since v1.1.3.0, set `SKILL.md` to 1.1.4.0 and add its row to `changelog/README.md`.
- Create `transcriber-app/changelog/` with a README that settles the fork version scheme and a first entry for the Raycast redesign.
- Link the app changelog from `transcriber-app/README.md` and the root `README.md`.

### Out of Scope
- The feature catalogs and playbooks - none of them lists changelogs.
- Setting a fork version inside the app build - the scheme lives in file names only, and the build script is not this packet's.
- A history row for skill 1.1.4.0 in `references/history-and-open-items.md` - not asked for.

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `changelog/v1.1.4.0.md` | Create | The pending skill entry |
| `changelog/README.md` | Modify | The v1.1.4.0 row, and one long sentence split |
| `SKILL.md` | Modify | Version 1.1.4.0 |
| `transcriber-app/changelog/README.md` | Create | Scope, version scheme, contents and usage |
| `transcriber-app/changelog/v0.8.6-fork.1.md` | Create | The Raycast redesign entry |
| `transcriber-app/README.md` | Modify | Link in Resources |
| `README.md` | Modify | Link in the tree and in Related Documents |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| REQ-001 | Every changelog file passes the shape checker | `check_changelog_shape.py` prints `PASS` for each file and `fail=0` |
| REQ-002 | The patch applies to a clean `85782c0` | `git apply --check` exits 0 |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| REQ-003 | Plain language with no em dashes, no semicolons, no packet ids and no colleague names | `hvr_scan.py` reports 0 hard blockers on each new file |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: The shape checker run over `changelog/*.md` and `transcriber-app/changelog/*.md` prints `SUMMARY files=9 pass=9 fail=0`.
- **SC-002**: `git apply --check` of `060.patch` on a fresh clone at `85782c0` exits 0.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Dependency | The shape checker in the Skilled repository | Without it no PASS can be shown | Run it from the AI Systems root, where `.skilled` resolves |
| Risk | Peers land new app work on main before this patch | The app entry would miss it | The entry covers commits up to `85782c0` only, and later work gets the next fork version |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 7. OPEN QUESTIONS

- None.
<!-- /ANCHOR:questions -->

---
