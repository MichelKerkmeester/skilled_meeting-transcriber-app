---
description: "Find words the app keeps mishearing and propose custom word entries."
argument-hint: "[word ...]"
allowed-tools: Read, Bash, Grep, Glob
---

# /transcriber:vocabulary

Teach the app your names and terms.

---

## 1. PURPOSE

Counts misheard forms and proposes entries for the dictionary.

---

## 2. CONTRACT

**Inputs:** `$ARGUMENTS`: words to look for, or nothing for a full review.

**Outputs:** Proposed entries, and the ones added.

---

## 3. INSTRUCTIONS

Work from the Skilled Transcriber repository root, the folder that holds `sk-cli--skilled-transcriber/`. When the session started above it, find it with `find . -maxdepth 4 -type d -name sk-cli--skilled-transcriber -not -path '*/node_modules/*'` and go there first.

Read `AGENTS.md` there and follow its boundaries and loading order, with the local skill when it exists. Then:

1. Read section 5 of `sk-cli--skilled-transcriber/references/templates-and-vocabulary.md`.
2. Run `python3 -I sk-cli--skilled-transcriber/scripts/vocabulary.py scan`, with one `--term` per word given.
3. Propose entries with how often each form appears. Add them by that reference after a yes.

---

## 4. RULES

- A common word is never replaced, because every transcript would change.
