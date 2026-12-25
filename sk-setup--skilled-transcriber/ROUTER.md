---
title: "Skilled Transcriber Local Setup Router"
description: "Sibling router for sk-setup-skilled-transcriber: the intent signals, the resource map and the no-match checklist a reader parses first."
trigger_phrases:
  - "sk-setup-skilled-transcriber router"
  - "sk-setup-skilled-transcriber routing"
importance_tier: normal
contextType: general
version: 0.1.0.0
router_state: active
skill_pointer: SKILL.md
---

# Skilled Transcriber Local Setup Router

The machine router for [`SKILL.md`](./SKILL.md). `SKILL.md` keeps the short routing prose and the link that points here.

---

## 1. OVERVIEW

### Purpose

Requests reach this skill when the operator wants to build, extend or check their own local skill.

The router answers one question: given a request, which skill-local resources load, in what order, and what happens when nothing matches. Every path below stays inside this skill folder.

### Usage

- Deciding which reference a request loads.
- Checking what happens when no intent matches.

---

## 2. INTENT MODEL

- **`SETUP`**: set up, setup, create, build, extend, local skill, private skill, personal skill, teach, remember. Loads `references/setup-workflow.md`, then the contract.
- **`CONTRACT`**: what belongs, how does it load, ignored, git, private repository, backup, check my local skill, validate. Loads `references/local-skill-contract.md`.

---

## 3. MACHINE ROUTER

The one machine-readable projection of the intent model above. This section is the last in the file, and it holds the only pseudocode.

```python
import re
from pathlib import Path

SKILL_ROOT = Path(__file__).resolve().parent
RESOURCE_BASES = (SKILL_ROOT / "references", SKILL_ROOT / "assets")

DEFAULT_RESOURCE = "references/local-skill-contract.md"

INTENT_SIGNALS = {
    "SETUP": {"weight": 4, "keywords": ["set up", "setup", "create", "build", "extend", "local skill", "private skill", "personal skill", "teach", "remember"]},
    "CONTRACT": {"weight": 4, "keywords": ["what belongs", "how does it load", "ignored", "git", "private repository", "backup", "check my local skill", "validate"]},
}

RESOURCE_MAP = {
    "SETUP": ["references/setup-workflow.md", "references/local-skill-contract.md"],
    "CONTRACT": ["references/local-skill-contract.md"],
}

UNKNOWN_FALLBACK_CHECKLIST = [
    "Confirm the request is about building, extending or checking a local skill",
    "Say what a session should remember: people, folders, meeting names or a sharing destination",
    "Send a request about the meetings themselves to sk-cli--skilled-transcriber",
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

def select_resources_for_request(request, inventory):
    text = request.lower()
    scores = {}
    for intent, spec in INTENT_SIGNALS.items():
        hits = sum(1 for word in spec["keywords"] if re.search(rf"(?<![a-z0-9-]){re.escape(word)}s?(?![a-z0-9-])", text))
        if hits:
            scores[intent] = hits * spec["weight"]
    selected = []
    for intent in sorted(scores, key=scores.get, reverse=True)[:2]:
        selected.extend(RESOURCE_MAP[intent])
    return selected

def route_resources(request):
    inventory = discover_markdown_resources()
    selected = select_resources_for_request(request, inventory)
    if not selected:
        return {"load_level": "UNKNOWN_FALLBACK", "needs_disambiguation": True, "resources": [], "checklist": UNKNOWN_FALLBACK_CHECKLIST}

    loaded = []
    for relative_path in selected:
        guarded = _guard_in_skill(relative_path)
        if guarded in inventory and guarded not in loaded:
            load(guarded)
            loaded.append(guarded)
    return {"resources": loaded}
```

A request that matches no intent returns `UNKNOWN_FALLBACK` with that checklist, never a silent default. 
