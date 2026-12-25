---
title: "Skilled Transcriber Meetings Router"
description: "Sibling router for sk-cli-skilled-transcriber: the intent signals, the resource map and the no-match checklist a reader parses first."
trigger_phrases:
  - "sk-cli-skilled-transcriber router"
  - "sk-cli-skilled-transcriber routing"
importance_tier: normal
contextType: general
version: 1.1.0.0
router_state: active
skill_pointer: SKILL.md
---

# Skilled Transcriber Meetings Router

The machine router for [`SKILL.md`](./SKILL.md). `SKILL.md` keeps the short routing prose and the
link that points here. This file holds the declaration a reader parses to decide what loads.

---

## 1. OVERVIEW

### Purpose

Requests reach this skill when they are about the operator's Skilled Transcriber library: recaps, action items, filing, notes, templates, vocabulary, batch re-summarization, the database or the setup's history. Each request family maps to one reference under `references/`. The system map is the base model and always loads first.

The router answers one question: given a request, which skill-local resources load, in what order, and
what happens when nothing matches. Every path below stays inside `references/` and `assets/`, and no resource
other than `DEFAULT_RESOURCE` loads before an intent selects it.

### Usage

- Deciding which reference a Skilled Transcriber request loads.
- Checking what happens when no intent matches.

---

## 2. INTENT MODEL

- **`STATUS`**: status, how is my Skilled Transcriber, library doing, settings, config, configuration, is Skilled Transcriber working. Loads only the system map, then `bash sk-cli--skilled-transcriber/scripts/status.sh` gives the live numbers.
- **`RECAP`**: recap, daily recap, weekly recap, yesterday, today, summary of, summaries of, what did we decide, decisions, prepare me, catch me up. Loads `references/recaps-and-actions.md`.
- **`ACTIONS`**: action item, to-dos for me, todos for me, open items for me, what's open, whats open, still open, follow-ups, follow ups, tick off, mark done. Loads `references/recaps-and-actions.md`.
- **`FILING`**: file, move, folder, regroup, put all, organise, organize, unfiled, strategy person, filing rules, folder structure, restructure, empty folders. Loads `references/filing.md`, whose structure review covers the tree as a whole.
- **`NOTES_TEMPLATES`**: rewrite notes, edit notes, template, meeting template, daily template, custom words, vocabulary, dictionary, misspelled, keeps writing, mishearing, misheard, tick it off. Loads `references/templates-and-vocabulary.md`, including the vocabulary review.
- **`DATABASE`**: database, sqlite, schema, title, participants, people, recording path, duration, re-transcribe, retranscribe. Loads `references/data-model.md`.
- **`IMPROVE`**: improve, improvement, better transcript, transcript quality, fix the transcript, speaker, who said, reading copy, compare models, best model, model is best, review the summary, check the notes. Loads `references/improving-meetings.md`.
- **`RESUMMARIZE`**: resummarize, re-summarize, regenerate summaries, regenerate all summaries, resummarize meetings, re-summarize meetings, resummarize all meetings, re-summarize all meetings, updated template, updated templates, refresh summaries, rebuild summaries, batch summaries, batch resummarize. Loads `references/batch-resummarize.md`.
- **`CLI`**: transcriber-cli, Skilled Transcriber cli, the cli, cli command, cli help, transcription model, which model, transcribe, dictation, Skilled Transcriber templates, model terms. Loads `references/cli-capabilities.md`.
- **`HISTORY`**: setup to-do, open items of the setup, to-do list, todo list, what changed, history, decided, biscotti, minutes app, trash, automatic, automatically, turn on. Loads `references/history-and-open-items.md`.
- **`USER_GUIDE`**: Skilled Transcriber user guide, Skilled Transcriber steps, Skilled Transcriber keyboard shortcuts, meeting filing rules, Skilled Transcriber help. Loads `references/user-guide.md`.
- **`REVIEW_STANDARDS`**: review standards, Skilled Transcriber review, code review checklist, review severity levels, review priorities. Loads `references/review-standards.md`.
- **`CODE_CONVENTIONS`**: code conventions, fork code conventions, swift header comment rules, kebab case file names, sk-code-skilled-transcriber swift reference. Loads `references/code-conventions.md`.
- **`UPSTREAM_IDEAS`**: upstream ideas, review upstream releases, upstream project ideas. Loads `references/upstream-ideas.md`.
- **`APP`**: app reference, `Skilled Transcriber app`, fork, keychain, where are my api keys, chat architecture, ask meetings, history skills, slash skills, typography, font, medasr, phonon, cleanup model, cleanup models, screen recording. Loads `references/app/README.md`, whose table picks the one app reference a request needs.

Every route loads `references/system-map.md` first as `DEFAULT_RESOURCE`.

---

## 3. MACHINE ROUTER

The one machine-readable projection of the intent model above, written as `## MACHINE ROUTER` so every
reader finds it. This section is the last in the file, and it holds the only pseudocode.

```python
import re
from pathlib import Path

SKILL_ROOT = Path(__file__).resolve().parent
RESOURCE_BASES = (SKILL_ROOT / "references", SKILL_ROOT / "assets")

DEFAULT_RESOURCE = "references/system-map.md"

INTENT_SIGNALS = {
    "STATUS": {"weight": 3, "keywords": ["status", "how is my Skilled Transcriber", "library doing", "settings", "config", "configuration", "is Skilled Transcriber working"]},
    "RECAP": {"weight": 4, "keywords": ["recap", "daily recap", "weekly recap", "yesterday", "today", "summary of", "summaries of", "what did we decide", "decisions", "prepare me", "catch me up"]},
    "ACTIONS": {"weight": 4, "keywords": ["action item", "to-dos for me", "todos for me", "open items for me", "what's open", "whats open", "still open", "follow-ups", "follow ups", "tick off", "mark done"]},
    "FILING": {"weight": 4, "keywords": ["file", "move", "folder", "regroup", "put all", "organise", "organize", "unfiled", "strategy person", "filing rules", "folder structure", "restructure", "empty folders"]},
    "NOTES_TEMPLATES": {"weight": 3, "keywords": ["rewrite notes", "edit notes", "template", "meeting template", "daily template", "custom words", "vocabulary", "dictionary", "misspelled", "keeps writing", "mishearing", "misheard", "tick it off"]},
    "DATABASE": {"weight": 3, "keywords": ["database", "sqlite", "schema", "title", "participants", "people", "recording path", "duration", "re-transcribe", "retranscribe"]},
    "IMPROVE": {"weight": 4, "keywords": ["improve", "improvement", "better transcript", "transcript quality", "fix the transcript", "speaker", "who said", "reading copy", "compare models", "best model", "model is best", "review the summary", "check the notes"]},
    "RESUMMARIZE": {"weight": 5, "keywords": ["resummarize", "re-summarize", "regenerate summaries", "regenerate all summaries", "resummarize meetings", "re-summarize meetings", "resummarize all meetings", "re-summarize all meetings", "updated template", "updated templates", "refresh summaries", "rebuild summaries", "batch summaries", "batch resummarize"]},
    "CLI": {"weight": 3, "keywords": ["transcriber-cli", "Skilled Transcriber cli", "the cli", "cli command", "cli help", "transcription model", "which model", "transcribe", "dictation", "Skilled Transcriber templates", "model terms"]},
    "HISTORY": {"weight": 3, "keywords": ["setup to-do", "open items of the setup", "to-do list", "todo list", "what changed", "history", "decided", "biscotti", "minutes app", "trash", "automatic", "automatically", "turn on"]},
    "USER_GUIDE": {"weight": 3, "keywords": ["Skilled Transcriber user guide", "Skilled Transcriber steps", "Skilled Transcriber keyboard shortcuts", "meeting filing rules", "Skilled Transcriber help"]},
    "REVIEW_STANDARDS": {"weight": 4, "keywords": ["review standards", "Skilled Transcriber review", "code review checklist", "review severity levels", "review priorities"]},
    "CODE_CONVENTIONS": {"weight": 4, "keywords": ["code conventions", "fork code conventions", "swift header comment rules", "kebab case file names", "sk-code-skilled-transcriber swift reference"]},
    "UPSTREAM_IDEAS": {"weight": 4, "keywords": ["upstream ideas", "review upstream releases", "upstream project ideas"]},
    "APP": {"weight": 4, "keywords": ["app reference", "Skilled Transcriber app", "fork", "keychain", "where are my api keys", "chat architecture", "ask meetings", "history skills", "slash skills", "typography", "font", "medasr", "phonon", "cleanup model", "cleanup models", "screen recording"]},
}

RESOURCE_MAP = {
    "STATUS": ["references/system-map.md"],
    "RECAP": ["references/recaps-and-actions.md"],
    "ACTIONS": ["references/recaps-and-actions.md"],
    "FILING": ["references/filing.md"],
    "NOTES_TEMPLATES": ["references/templates-and-vocabulary.md"],
    "DATABASE": ["references/data-model.md"],
    "IMPROVE": ["references/improving-meetings.md"],
    "RESUMMARIZE": ["references/batch-resummarize.md"],
    "CLI": ["references/cli-capabilities.md"],
    "HISTORY": ["references/history-and-open-items.md"],
    "USER_GUIDE": ["references/user-guide.md"],
    "REVIEW_STANDARDS": ["references/review-standards.md"],
    "CODE_CONVENTIONS": ["references/code-conventions.md"],
    "UPSTREAM_IDEAS": ["references/upstream-ideas.md"],
    "APP": ["references/app/README.md"],
}

UNKNOWN_FALLBACK_CHECKLIST = [
    "Confirm the request is about the operator's Skilled Transcriber meetings, notes, folders or settings",
    "Name the meetings involved: a date range, a person, a folder or a title",
    "Say whether the result should stay in the chat or be written back to Skilled Transcriber",
]

def discover_markdown_resources() -> set[str]:
    docs = []
    for base in RESOURCE_BASES:
        if base.exists():
            docs.extend(path for path in base.rglob("*.md") if path.is_file())
    return {doc.relative_to(SKILL_ROOT).as_posix() for doc in docs}

def _guard_in_skill(relative_path: str) -> str:
    resolved = (SKILL_ROOT / relative_path).resolve()
    resolved.relative_to(SKILL_ROOT)
    if resolved.suffix.lower() != ".md":
        raise ValueError(f"Only skill-local markdown resources are routable: {relative_path}")
    return resolved.relative_to(SKILL_ROOT).as_posix()

def _keyword_matches(keyword, text):
    keyword = keyword.lower()
    # Whole words only, so "move" never fires inside "remove", "the cli" never inside
    # "the client" and "transcribe" never inside "re-transcribe". A trailing s, es, d
    # or ed counts, and so does ing, with a final e dropped: "folders", "moved",
    # "filing" and "improving" all match their keywords.
    stem = keyword[:-1] if keyword.endswith("e") else keyword
    forms = rf"(?:{re.escape(keyword)}(?:s|es|d|ed)?|{re.escape(stem)}ing)"
    return re.search(rf"(?<![a-z0-9-]){forms}(?![a-z0-9-])", text) is not None

def select_resources_for_request(request, inventory):
    text = request.lower().replace("\u2019", "'")
    scores = {}
    for intent, spec in INTENT_SIGNALS.items():
        matched = [keyword for keyword in spec["keywords"] if _keyword_matches(keyword, text)]
        # A keyword inside a longer matched keyword is the same signal, so "daily
        # recap" scores once, not again for "recap".
        hits = sum(1 for keyword in matched if not any(keyword != other and keyword in other for other in matched))
        if hits:
            scores[intent] = hits * spec["weight"]
    if not scores:
        return []
    ranked = sorted(scores, key=scores.get, reverse=True)
    selected = [DEFAULT_RESOURCE]
    for intent in ranked[:2]:
        selected.extend(RESOURCE_MAP[intent])
    return selected

def route_resources(request):
    inventory = discover_markdown_resources()
    selected = select_resources_for_request(request, inventory)
    if not selected:
        return {"load_level": "UNKNOWN_FALLBACK", "needs_disambiguation": True, "resources": [], "checklist": UNKNOWN_FALLBACK_CHECKLIST}

    loaded, missing = [], []
    for relative_path in selected:
        guarded = _guard_in_skill(relative_path)
        if guarded in loaded or guarded in missing:
            continue
        if guarded not in inventory:
            missing.append(guarded)
            continue
        load(guarded)
        loaded.append(guarded)
    if missing:
        # A renamed or deleted reference surfaces here, so the session stops and
        # reports it instead of improvising the procedure that file held.
        return {"load_level": "MISSING_RESOURCE", "resources": loaded, "missing_resources": missing}
    return {"resources": loaded}
```

A request that matches no intent returns `UNKNOWN_FALLBACK` with that checklist, never a silent default
and never an empty result. A mapped reference that is missing from the folder comes back in
`missing_resources` under `load_level` `MISSING_RESOURCE`: report it and stop rather than guess at its procedure.
Keywords match whole words with their plural, past and -ing forms, a keyword inside a longer matched one
scores once, and
the bullets in section 2 list exactly the keywords of the machine block. At most the two best-scoring intents load, after the system map.
