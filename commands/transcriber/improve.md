---
description: "Check one meeting: transcript reading, speaker names and summary, with a yes before each write."
argument-hint: "<meeting id or title>"
allowed-tools: Read, Write, Edit, Bash, Grep, Glob
---

# /transcriber:improve

Make one meeting more reliable.

---

## 1. PURPOSE

Finds what is wrong in one meeting and fixes the parts you approve.

---

## 2. CONTRACT

**Inputs:** `$ARGUMENTS`: a meeting id or part of a title. Without one, ask which meeting.

**Outputs:** Findings, applied fixes and the backup path.

---

## 3. INSTRUCTIONS

Work from the Skilled Transcriber repository root, the folder that holds `sk-cli--skilled-transcriber/`. When the session started above it, find it with `find . -maxdepth 4 -type d -name sk-cli--skilled-transcriber -not -path '*/node_modules/*'` and go there first.

Read `AGENTS.md` there and follow its boundaries and loading order, with the local skill when it exists. Then:

1. Resolve the meeting. Show the matches when a title fits more than one.
2. Read `sk-cli--skilled-transcriber/references/improving-meetings.md` and run its check for this meeting.
3. Report the findings, then ask once which fixes to apply.
4. Apply them by that reference and read the result back.

---

## 4. RULES

- Never edit a transcript.
- Never name a speaker on a voice match alone.
