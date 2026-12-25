---
title: "Skilled Transcriber Surface Router"
description: "Sibling router for sk-code-skilled-transcriber: the default resources, intent signals, resource map and no-match checklist a reader parses first."
trigger_phrases:
  - "sk-code-skilled-transcriber router"
  - "skilled transcriber surface routing"
importance_tier: normal
contextType: general
version: 1.0.0.0
router_state: active
skill_pointer: SKILL.md
---

# Skilled Transcriber Surface Router

The machine router for [`SKILL.md`](./SKILL.md). `SKILL.md` keeps the short routing prose and the link that points here. This file holds the declaration a reader parses to decide what loads.

---

## 1. OVERVIEW

### Purpose

Route requests for the Skilled Transcriber app fork to the surface references: implementation, code quality, debugging, verification, testing, build and land, UI design system, settings, privacy, docs alignment and language standards.

The router answers one question: given a request, which skill-local resources load, in what order, and what happens when nothing matches. Every path below stays inside this skill folder, and no resource other than `DEFAULT_RESOURCE` loads before an intent selects it.

### Usage

- Selecting the surface references for an app request that matched the `TRANSCRIBER` marker.
- Checking which files an intent loads before reading them.
- Returning `UNKNOWN_FALLBACK` when no intent matches.

---

## 2. INTENT MODEL

- **`IMPLEMENTATION`** fires on implement, build, add feature, change the app, swift view and app source. It loads the Swift reference, the three SwiftUI references, the app internals reference and the implement workflow.
- **`CODE_QUALITY`** fires on quality gate, code quality, comment rules, kebab case, header comment and convention. It loads the Swift reference and the Python and shell reference.
- **`DEBUGGING`** fires on debug, broken, failing test, gate failure, flake and build error. It loads the debugging reference, the debugging checklist and the debug workflow.
- **`VERIFICATION`** fires on verify, done, completion claim, gate twice, checker and proof. It loads the verification reference, the verification checklist and the verify workflow.
- **`TESTING`** fires on swift testing, unit test, test suite, GATE_TEST_FILTERS, screenshot render and fixture. It loads the Swift testing, gate and screenshot references.
- **`BUILD_AND_LAND`** fires on app.sh, build the app, install the app, LocalVQE, xcodebuild and land the change. It loads the build and land reference and the Python and shell reference.
- **`UI_DESIGN_SYSTEM`** fires on TranscriberTheme, design system, rem token, dark only, component, SettingsRow and action panel. It loads the design-system and components references.
- **`SETTINGS`** fires on Skilled Transcriber setting, settings definition, TranscriberSettingControl, SettingsPresentationCatalog, voice restriction and Finite Settings. It loads the settings reference and the components reference.
- **`PRIVACY`** fires on privacy, fixture only, meeting-notes, local-settings.json, config.json, public repo and telemetry. It loads the privacy reference.
- **`DOCS_ALIGNMENT`** fires on feature catalog, playbook scenario, changelog, checker, DOCS line and screenshot index. It loads the docs alignment reference.
- **`LANGUAGE_STANDARDS`** fires on swift, objective-c, shell script, python script, shellcheck and convention check. It loads the Swift reference and the Python and shell reference.

A request that fires no intent returns `UNKNOWN_FALLBACK` with the checklist below.

---

## 3. MACHINE ROUTER

The one machine-readable projection of the intent model above, written as `## MACHINE ROUTER` so every reader finds it. This section is the last in the file, and it holds the only pseudocode.

```python
from pathlib import Path

# sk-code-skilled-transcriber owns its intent to reference routing. Paths are relative to
# this skill root. It is the only routing map for this skill.
SKILL_ROOT = Path(__file__).resolve().parent
RESOURCE_BASES = (SKILL_ROOT / "references", SKILL_ROOT / "assets")

DEFAULT_RESOURCE = [
    "references/swift/skilled-transcriber-swift.md",
    "references/verification.md",
]

INTENT_SIGNALS = {
    "IMPLEMENTATION":      {"weight": 1, "keywords": ["implement", "build", "add feature", "change the app", "swift view", "app source"]},
    "CODE_QUALITY":        {"weight": 1, "keywords": ["quality gate", "code quality", "comment rules", "kebab case", "header comment", "convention"]},
    "DEBUGGING":           {"weight": 1, "keywords": ["debug", "broken", "failing test", "gate failure", "flake", "build error"]},
    "VERIFICATION":        {"weight": 1, "keywords": ["verify", "done", "completion claim", "gate twice", "checker", "proof"]},
    "TESTING":             {"weight": 1, "keywords": ["swift testing", "unit test", "test suite", "GATE_TEST_FILTERS", "screenshot render", "fixture"]},
    "BUILD_AND_LAND":      {"weight": 1, "keywords": ["app.sh", "build the app", "install the app", "LocalVQE", "xcodebuild", "land the change"]},
    "UI_DESIGN_SYSTEM":    {"weight": 1, "keywords": ["TranscriberTheme", "design system", "rem token", "dark only", "component", "SettingsRow", "action panel"]},
    "SETTINGS":            {"weight": 1, "keywords": ["Skilled Transcriber setting", "settings definition", "TranscriberSettingControl", "SettingsPresentationCatalog", "voice restriction", "Finite Settings"]},
    "PRIVACY":             {"weight": 1, "keywords": ["privacy", "fixture only", "meeting-notes", "local-settings.json", "config.json", "public repo", "telemetry"]},
    "DOCS_ALIGNMENT":      {"weight": 1, "keywords": ["feature catalog", "playbook scenario", "changelog", "checker", "DOCS line", "screenshot index"]},
    "LANGUAGE_STANDARDS":  {"weight": 1, "keywords": ["swift", "objective-c", "shell script", "python script", "shellcheck", "convention check"]},
}

RESOURCE_MAP = {
    "IMPLEMENTATION": [
        "references/swift/skilled-transcriber-swift.md",
        "references/swiftui/design-system.md",
        "references/swiftui/components.md",
        "references/swiftui/settings-and-finite.md",
        "references/app-internals.md",
        "references/workflow-implement.md",
    ],
    "CODE_QUALITY": [
        "references/swift/skilled-transcriber-swift.md",
        "references/python-and-shell.md",
    ],
    "DEBUGGING": [
        "references/debugging.md",
        "assets/checklists/skilled-transcriber-debugging-checklist.md",
        "references/workflow-debug.md",
    ],
    "VERIFICATION": [
        "references/verification.md",
        "assets/checklists/skilled-transcriber-verification-checklist.md",
        "references/workflow-verify.md",
    ],
    "TESTING": [
        "references/testing/swift-testing.md",
        "references/testing/gate.md",
        "references/testing/screenshots.md",
    ],
    "BUILD_AND_LAND": [
        "references/build-and-land.md",
        "references/python-and-shell.md",
    ],
    "UI_DESIGN_SYSTEM": [
        "references/swiftui/design-system.md",
        "references/swiftui/components.md",
    ],
    "SETTINGS": [
        "references/swiftui/settings-and-finite.md",
        "references/swiftui/components.md",
    ],
    "PRIVACY": [
        "references/privacy.md",
    ],
    "DOCS_ALIGNMENT": [
        "references/docs-alignment.md",
    ],
    "LANGUAGE_STANDARDS": [
        "references/swift/skilled-transcriber-swift.md",
        "references/python-and-shell.md",
    ],
}

UNKNOWN_FALLBACK_CHECKLIST = [
    "Confirm the app surface or task intent",
    "Provide one concrete input or expected output",
    "Confirm the verification command set before completion",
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
    text = str(request).lower()
    scores = {
        intent: sum(cfg["weight"] for keyword in cfg["keywords"] if keyword.lower() in text)
        for intent, cfg in INTENT_SIGNALS.items()
    }
    if not scores or max(scores.values() or [0]) == 0:
        return []
    intent = max(scores, key=scores.get)
    return [path for path in RESOURCE_MAP.get(intent, []) if path in inventory]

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

A request that matches no intent returns `UNKNOWN_FALLBACK` with that checklist, never a silent default and never an empty result. Replace `select_resources_for_request` with the domain-specific selection logic, and keep the guarded load: the guard is what keeps a path inside this skill folder.
