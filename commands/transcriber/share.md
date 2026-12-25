---
description: "Put a meeting summary on the page your local skill names, without personnel topics."
argument-hint: "<meeting id or title> [more]"
allowed-tools: Read, Write, Edit, Bash, Grep, Glob
---

# /transcriber:share

Send a summary to the one place you allowed.

---

## 1. PURPOSE

Publishes or updates a summary by the rules in your local skill.

---

## 2. CONTRACT

**Inputs:** `$ARGUMENTS`: one or more meetings. Without one, ask which.

**Outputs:** The page link per meeting and what was left out.

---

## 3. INSTRUCTIONS

Work from the Skilled Transcriber repository root, the folder that holds `sk-cli--skilled-transcriber/`. When the session started above it, find it with `find . -maxdepth 4 -type d -name sk-cli--skilled-transcriber -not -path '*/node_modules/*'` and go there first.

Read `AGENTS.md` there and follow its boundaries and loading order, with the local skill when it exists. Then:

1. Read `sk-local--skilled-transcriber/references/sharing.md`. When it does not exist, stop: say no destination is set and offer `/transcriber:local-skill`.
2. Check that its permission covers each meeting. Name the ones it does not cover and leave them out.
3. Find the page in `assets/folder-map.json` of the local skill. Update a page that exists and add one that does not.
4. Follow the steps in `sharing.md`, read the page back and run the local skill check.

---

## 4. RULES

- The permission covers only its own destination and meetings. Anything else needs a new yes.
- Leave out what the local skill says stays out.
- Never overwrite an edit someone made on the page.
