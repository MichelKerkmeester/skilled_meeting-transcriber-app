---
title: Local Skill Contract
description: What a local Skilled Transcriber skill holds, how a session finds it and how it stays private.
trigger_phrases:
  - "what belongs in the local skill"
  - "how the local skill loads"
  - "private repository for the local skill"
importance_tier: normal
contextType: general
version: 0.1.0.0
---

# Local Skill Contract

One fixed folder name lets every session find a local skill, and lets everyone without one ignore the subject.

---

## 1. OVERVIEW

### Purpose

Public skills that stay generic, with one private place for the facts of a single setup.

### When to Use

- Deciding whether a fact is local or public.
- Checking why a session did or did not load the local skill.

### Core Principle

The public skill owns the steps. The local skill owns the facts.

---

## 2. WHAT GOES WHERE

| Fact | Place |
|---|---|
| Names, nicknames, roles, regular attendees | Local: `references/people.md` |
| Folder tree, series, meeting name format | Local: `references/folders-and-names.md` |
| Where summaries go and what stays out | Local: `references/sharing.md` |
| Dated operator exceptions and open items | Local: `references/decisions.md` |
| App folder to shared page | Local: `assets/folder-map.json` |
| Filing rules | `local-settings.json` at the root, with a copy in the local skill |
| Spellings and mishearings | The app's custom words |
| Steps, safety rules and scripts for any library | Public: `sk-cli--skilled-transcriber/` |

Never in the local skill: transcripts, summaries, recordings, database copies, email addresses and API keys.

---

## 3. HOW IT LOADS

- `AGENTS.md` Step 1 and `sk-cli--skilled-transcriber/SKILL.md` both say: when `sk-local--skilled-transcriber/SKILL.md` exists, read it after the public skill.
- The check is a file check. Without the folder the step does nothing, and a session does not mention it.
- The public skill routes first. The local router then adds its own references.
- A local fact wins over a public example. A boundary in `AGENTS.md` wins over a local fact, except where the operator recorded a dated exception.

No public file links to a file inside the local folder, so a checkout without it has no broken link.

---

## 4. PRIVACY

- `.gitignore` in this repository already lists `/sk-local--skilled-transcriber/`. The scaffolder and the checker both test it.
- Because git skips the folder, nothing backs it up. A private repository inside the folder solves that, and the outer repository keeps ignoring it.
- Ask before creating a remote. Create it private, read the visibility back and push only then: `gh repo view OWNER/NAME --json visibility`.
- GitHub may refuse branch rules and secret scanning for a private repository on a free plan. Say which settings were refused.

---

## 5. KEEPING IT TRUE

Update the local skill in the same turn as a renamed folder, a new series or a changed exception. A renamed folder also needs its filing rule changed, because the hook finds a folder by name. Run `check_local_skill.py` afterwards.

---

## 6. RELATED RESOURCES

- [Setup workflow](./setup-workflow.md) - the interview and the build.
