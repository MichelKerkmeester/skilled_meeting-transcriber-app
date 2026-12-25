---
name: sk-setup-skilled-transcriber
description: "Set up a private local skill with your own people, folders, meeting names and sharing rules for Skilled Transcriber."
allowed-tools: [Read, Write, Edit, Bash, Glob, Grep]
version: 0.1.3.0
---

<!-- Keywords: set up my local skill, create a local skill, personal skill, private skill, local folders and names, teach the agent my team, sk-local, Skilled Transcriber setup -->

# Skilled Transcriber Local Setup

Builds one git-ignored skill, `sk-local--skilled-transcriber/`, that teaches a session the names and habits of one Skilled Transcriber library. The public skills stay generic and work the same without it.

---

## 1. WHEN TO USE

### Activation Triggers

Use this skill when the operator:

- asks to set up, create or extend a local or private skill for their meetings,
- wants a session to remember their colleagues, folders, meeting names or sharing destination,
- asks to check whether the local skill still matches the library,
- wants the `/transcriber` commands in OpenCode, Pi or a folder above this one.

Representative phrases: "set up my local skill", "teach the agent my team", "remember my folders", "check my local skill".

### When NOT to Use

- Filing, recaps, templates and any library change: `sk-cli--skilled-transcriber/`.
- Work on the app's code: `sk-code--skilled-transcriber/`.
- A lesson that holds for every user: change the public skill instead.

---

## 2. SMART ROUTING

A request to build the local skill loads the setup workflow. A question about what belongs in it, how it loads or how it stays private loads the contract. A request to check it loads the contract and runs the checker.

A request about the meetings themselves matches nothing here. Send it to `sk-cli--skilled-transcriber/`.

The machine router, its intent signals and resource map live in [`ROUTER.md`](./ROUTER.md), which calls `discover_markdown_resources()` and `_guard_in_skill()` and returns `UNKNOWN_FALLBACK` on no match. Read it before loading a skill-local resource.

---

## 3. HOW IT WORKS

### Workflow

1. **Look first.** Read the live folders, series and people. If `sk-local--skilled-transcriber/` exists, extend it and never scaffold over it.
2. **Interview.** Ask only what the library cannot answer, per `references/setup-workflow.md`.
3. **Scaffold.** Run `python3 -I sk-setup--skilled-transcriber/scripts/init_local_skill.py`. It writes the package from `assets/templates/`.
4. **Fill.** Replace every `{{PLACEHOLDER}}` with a checked fact or `UNKNOWN`. Delete a reference the operator does not need, with its router entry.
5. **Check.** Run `python3 -I sk-setup--skilled-transcriber/scripts/check_local_skill.py`.
6. **Back up.** Offer a private repository, per `references/local-skill-contract.md`.

### Output Contract

One folder at the repository root that git ignores, with no placeholder left. The report names what was filled, what is `UNKNOWN` and what the operator still has to decide.

### Verification

`check_local_skill.py` exits 0 and prints no `FAIL` line. `git status --short` lists nothing from the local folder.

---

## 4. RULES

### ✅ ALWAYS

1. Read a name, folder or series from the library before writing it down.
2. Write `UNKNOWN` for a role or fact nobody confirmed.
3. Record each operator exception with its date and its exact scope.
4. Keep the folder name `sk-local--skilled-transcriber`, because `AGENTS.md` and `.gitignore` look for that name.

### ❌ NEVER

1. Copy a fact from the local skill into a tracked file.
2. Put a transcript, summary, recording, database copy, email address or API key in the local skill.
3. Repeat a procedure the public skill owns. Link to it.
4. Create a remote or push without the operator's yes.

### ⚠️ ESCALATE IF

1. The operator wants to send meeting content to an outside service. `AGENTS.md` forbids it until the operator names the destination and the meetings.
2. Git does not ignore the folder, or already tracks a file in it.
3. A local rule contradicts a boundary in `AGENTS.md`.

---

## 5. SUCCESS CRITERIA

- The local skill exists, git ignores it and the checker passes.
- A new session reads it right after the public skill.
- A checkout without the folder behaves as before.

---

## 6. INTEGRATION POINTS

### Inputs

- `sk-cli--skilled-transcriber/scripts/status.sh` for the live folder tree.
- `local-settings.json` for the filing rules, which stay in that file.
- `commands/README.md` for the slash commands and `scripts/link_commands.py`, which links them into an agent.

### Outputs

- `sk-local--skilled-transcriber/`, read by the optional step in `AGENTS.md` and in `sk-cli--skilled-transcriber/SKILL.md`.

---

## 7. REFERENCES AND RELATED RESOURCES

### Core References

- [Setup workflow](./references/setup-workflow.md) - the interview and the build.
- [Local skill contract](./references/local-skill-contract.md) - what goes in, how it loads and how it stays private.
- [Commands](../commands/README.md) - `/transcriber:local-skill` starts this skill, and `/transcriber:doctor` runs its check.

### Templates and Assets

- [`assets/templates/`](./assets/templates/) - the files the scaffolder copies.

### Loading Notes

- Templates are for the scaffolder. Do not load them to answer a question.
