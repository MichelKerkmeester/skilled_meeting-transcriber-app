---
name: sk-code-skilled-transcriber
description: "sk-code TRANSCRIBER surface: Skilled Transcriber Swift, SwiftUI, testing, build, privacy and docs rules."
allowed-tools: [Read, Bash, Grep, Glob]
version: 0.1.2.0
metadata:
  family: sk-code
---

<!-- Keywords: Skilled Transcriber, sk-code-skilled-transcriber, sk-code, TRANSCRIBER, Swift, SwiftUI, TranscriberTheme, transcriber-cli, GATE_TEST_FILTERS, LocalVQE, app.sh, privacy, docs alignment -->

# Skilled Transcriber Surface - App Evidence

Read-only evidence for the Skilled Transcriber app fork in this repository. This surface owns the app-specific Swift, SwiftUI, testing, build, privacy, docs and script rules that the shared `sk-code` hub does not cover.

---

## 1. WHEN TO USE

- A task touches the Skilled Transcriber app fork, its packages, its input method sources or its build wrapper.
- The change touches `TranscriberTheme`, `transcriberSettingDefinitions`, `transcriber-cli` or `GATE_TEST_FILTERS`.
- The task needs Skilled Transcriber build, install, privacy, docs alignment or verification rules.

### When NOT to Use

- Meeting-library operations (recaps, filing, templates and vocabulary): use the `sk-cli-skilled-transcriber` skill.
- Generic Swift style, concurrency or quality standards: use the shared `sk-code-skilled` Swift surface from packet 075 Track A when present, reached through `sk-code`.
- Review findings or author-side quality gates: use `sk-code-review` or `sk-code-quality` from the hub.

---

## 2. SMART ROUTING

The reference map below is the human view. The machine-readable block in section 2b is the complete routing map for this skill. No other skill projects it and no drift guard mirrors it.

The surface covers `app/`, the packages under `app/native/`, the input method sources at `app/native/sources/cotypist-input-method/` and `scripts/app.sh`. The operator-facing skill lives in `sk-cli--skilled-transcriber/` at the repository root.

- Implementation and quality: `references/swift/skilled-transcriber-swift.md`, `references/swiftui/design-system.md`, `references/swiftui/components.md`, `references/swiftui/settings-and-finite.md`.
- Testing and debugging: `references/testing/swift-testing.md`, `references/testing/gate.md`, `references/testing/screenshots.md`, `references/debugging.md`, `references/verification.md`.
- Build, land and app internals: `references/build-and-land.md`, `references/app-internals.md`, `references/python-and-shell.md`.
- Privacy and docs: `references/privacy.md`, `references/docs-alignment.md`.
- Shared implement, debug and verify doctrine: `references/workflow-implement.md`, `references/workflow-debug.md`, `references/workflow-verify.md`.

### 2b. Machine-readable routing

```python
# sk-code-skilled-transcriber owns its intent to reference routing. Paths are relative to
# this skill root. It is the only routing map for this skill.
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
```

---

## 3. HOW IT WORKS

1. The advisor or the `sk-code` hub detects the `TRANSCRIBER` surface from the activation markers in `graph-metadata.json`, filed as `surface_detection` with label `TRANSCRIBER`. A bare `.swift` marker is never used. The path markers name this repository's own folders and scripts, so a workspace matches only when it holds one of those paths or sits inside one.
2. The intent in the request selects references from the resource map above.
3. The shared `sk-code` implement, debug and verify doctrine applies through `references/workflow-*.md`.
4. The acting agent makes the change. This surface stays read-only evidence.
5. Verification runs the build, the filtered gate and the checkers named in `references/verification.md`.

### Read-only contract

The frontmatter allows `Read`, `Bash`, `Grep` and `Glob` only. The surface never edits files, never runs an install and never writes the meeting library.

---

## 4. RULES

### ALWAYS

- Read the target source and its folder `README.md` before changing it.
- Use the design-system tokens and the shared settings definitions.
- Add a new test suite to `GATE_TEST_FILTERS` in `scripts/gate-config.sh` and to one shard's filter list in `app/scripts/run_ci_test_shard.sh` in the same commit.
- Keep fixtures synthetic and never commit meeting content, names or email addresses.
- Verify against the commit and app lane that actually ran.

### NEVER

- Never add a native `Menu`, menu-style `Picker`, `NSPopUpButton`, `NSMenu` or `.contextMenu` for a dropdown. Use the shared action panel (`TranscriberActionPanel`).
- Never hardcode colours or sizes outside the design-system tokens.
- Never read `meeting-notes/`, `local-settings.json`, `config.json` or `~/Library/Application Support/Skilled Transcriber` while working on app code.
- Never install or relaunch the app without the operator's yes.

### ESCALATE IF

- A rule needs a machine-global write such as a Skilled symlink or a trusted-root change.
- A change touches the database schema or user data without a backup plan.
- A gate fails three fixes in a row for the same symptom.

---

## 5. SUCCESS CRITERIA

- The changed behaviour has tests in `GATE_TEST_FILTERS` and the filtered gate passes twice.
- The build prints its `ok` line and the checkers stay at baseline.
- The feature catalog, playbook and changelog match the changed behaviour.
- No private data, colleague name or email address enters a tracked file.

---

## 6. INTEGRATION POINTS

- Shared hub: `sk-code` reaches this surface through its `surface_detection` block and `family: sk-code`.
- Shared workflow doctrine: `references/workflow-implement.md`, `references/workflow-debug.md` and `references/workflow-verify.md` point at the single shared source under `sk-code/shared/references/`.
- Repository docs: `app/AGENTS.md`, `app/maintenance/README.md`, `sk-cli--skilled-transcriber/references/system-map.md` and `sk-cli--skilled-transcriber/references/history-and-open-items.md` point here.

---

## 7. REFERENCES AND RELATED RESOURCES

- Entry: `README.md`.
- Detection and graph identity: `graph-metadata.json`.
- Checklists: `assets/checklists/`.
- Templates: `assets/templates/`.
- Changelog: `changelog/v0.1.2.0.md` (earlier entries in `changelog/`).
- Playbook: `manual-testing-playbook/manual-testing-playbook.md`.
- Benchmark layout: `benchmark/README.md`.
