---
description: "Find words the app keeps mishearing and propose custom word entries."
argument-hint: "[word ...]"
allowed-tools: Read, Edit, Bash
---

# /transcriber:vocabulary

Teach the app your names and terms.

---

## 1. PURPOSE

Counts misheard forms and proposes entries for the dictionary.

---

## 2. CONTRACT

**Inputs:** Words to look for. Empty means a full review. Typed after the command: `$ARGUMENTS`

**Outputs:** The proposed entries with their counts, then what was added after your yes. The reply ends with one `STATUS=` line.

**Limits:**

- Never replaces a common word, because that would change every transcript.
- Adds nothing before a yes.

---

## 3. INSTRUCTIONS

### Step 1: Open The Library Folder

- Work from the folder that holds `sk-cli--skilled-transcriber/`. When the session started above it, find it with `find . -maxdepth 4 -type d -name sk-cli--skilled-transcriber -not -path '*/node_modules/*'` and go there.
- Read `AGENTS.md` and follow its boundaries and loading order, with the local skill when it exists.

### Step 2: Scan

- Read section 5 of `sk-cli--skilled-transcriber/references/templates-and-vocabulary.md`.
- Run `python3 -I sk-cli--skilled-transcriber/scripts/vocabulary.py scan`, with one `--term` per word given.

### Step 3: Ask Before Writing

- Show each proposed entry, how often it appears and an example.
- Ask one question for the whole plan and wait. Without a yes, write nothing.

### Step 4: Add And Check

- Add the approved entries by section 4 of that reference.
- Read the dictionary back.

### Step 5: Return Status

- Success: `STATUS=OK ADDED=<count>`
- Declined at the question: `STATUS=CANCELLED ACTION=cancelled`
- Failure: `STATUS=FAIL ERROR="<message>"`

---

## 4. EXAMPLES

| Invocation | Result |
|---|---|
| `/transcriber:vocabulary` | Reviews every entry |
| `/transcriber:vocabulary Kubernetes` | Counts that spelling and proposes an entry |

---

## 5. RELATED COMMANDS

- `/transcriber:improve`: corrects a meeting the word already reached
