---
description: "Share a meeting summary on the page your local skill names, without personnel topics."
argument-hint: "<meeting> [meeting ...]"
allowed-tools: Read, Write, Edit, Bash
---

# /transcriber:share

Send a summary to the one place you allowed.

### MANDATORY INPUT GATE

**STATUS: BLOCKED** until `<meeting>` is bound.

1. Take `<meeting>` from the text typed after the command: `$ARGUMENTS`
2. Treat an absent or whitespace-only value as missing. Do not infer it from conversation history, open files, screenshots or the most recent meeting.
3. When it is missing, ask "Which meeting should I share?" and accept an id, part of a title or a date. Stop and wait. Use only the typed text or that reply.

---

## 1. PURPOSE

Adds or updates a summary by the sharing rules in your local skill.

---

## 2. CONTRACT

**Inputs:** One or more meeting ids or titles.

**Outputs:** The page of each shared meeting, and the meetings left out. The reply ends with one `STATUS=` line.

**Limits:**

- The recorded permission covers only its own destination and meetings. Anything else needs a new yes.
- Never overwrites an edit someone made on the page.
- A tool for the destination that this command does not list asks for permission when it runs.

---

## 3. INSTRUCTIONS

### Step 1: Open The Library Folder

- Work from the folder that holds `sk-cli--skilled-transcriber/`. When the session started above it, find it with `find . -maxdepth 4 -type d -name sk-cli--skilled-transcriber -not -path '*/node_modules/*'` and go there.
- Read `AGENTS.md` and follow its boundaries and loading order, with the local skill when it exists.

### Step 2: Read The Sharing Rules

- Read `sk-local--skilled-transcriber/references/sharing.md`.
- When it does not exist, stop before any other check, say no destination is set and name `/transcriber:local-skill`.

### Step 3: Check The Permission

- Name each meeting the permission does not cover, and leave it out.

### Step 4: Write The Page

- Look the meeting up in `sk-local--skilled-transcriber/assets/folder-map.json`. Update a page that exists and add one that does not.
- Follow the steps in `sharing.md` and leave out what it says stays out.

### Step 5: Read Back

- Read the page back and compare it with the summary.
- Run `python3 -I sk-setup--skilled-transcriber/scripts/check_local_skill.py`.

### Step 6: Return Status

- Success: `STATUS=OK PAGES=<count>`
- No sharing rules: `STATUS=FAIL ERROR="no destination set"`
- Failure: `STATUS=FAIL ERROR="<message>"`

---

## 4. EXAMPLES

| Invocation | Result |
|---|---|
| `/transcriber:share 214` | Adds or updates the page of meeting 214 |
| `/transcriber:share 212 214` | Both, each on its own page |
| `/transcriber:share` | Asks which meeting |

---

## 5. RELATED COMMANDS

- `/transcriber:local-skill`: records where summaries may go
- `/transcriber:improve`: makes the summary right first
