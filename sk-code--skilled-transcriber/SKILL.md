---
name: sk-code-skilled-transcriber
description: "sk-code TRANSCRIBER surface: Skilled Transcriber Swift, SwiftUI, testing, build, privacy and docs rules."
allowed-tools: [Read, Bash, Grep, Glob]
version: 0.1.4.0
metadata:
  family: sk-code
---

<!-- Keywords: Skilled Transcriber, sk-code-skilled-transcriber, sk-code, TRANSCRIBER, Swift, SwiftUI, TranscriberTheme, transcriber-cli, transcriber-cli folders, GATE_TEST_FILTERS, LocalVQE, app.sh, privacy, docs alignment -->

# Skilled Transcriber Surface - App Evidence

Read-only evidence for the Skilled Transcriber app fork in this repository. This surface owns the app-specific Swift, SwiftUI, testing, build, privacy, docs and script rules that the shared `sk-code` hub does not cover.

---

## 1. WHEN TO USE

- A task touches the Skilled Transcriber app fork, its packages, its input method sources or its build wrapper.
- The change touches `TranscriberTheme`, `transcriberSettingDefinitions`, `transcriber-cli` or `GATE_TEST_FILTERS`.
- The change touches `transcriber-cli folders`, its checked folder store, `folder_order` writer or open-app relay.
- The task needs Skilled Transcriber build, install, privacy, docs alignment or verification rules.

### When NOT to Use

- Meeting-library operations (recaps, filing, templates and vocabulary): use the `sk-cli-skilled-transcriber` skill.
- Generic Swift style, concurrency or quality standards: use the shared `sk-code-skilled` Swift surface from packet 075 Track A when present, reached through `sk-code`.
- Review findings or author-side quality gates: use `sk-code-review` or `sk-code-quality` from the hub.

---

## 2. SMART ROUTING

The `sk-code` hub routes a request here when the `TRANSCRIBER` surface detection matches, through the path markers or content markers in `graph-metadata.json`.
This surface covers `app/`, the packages under `app/native/`, the input method sources at `app/native/sources/cotypist-input-method/` and `scripts/app.sh`.
The operator-facing skill lives in `sk-cli--skilled-transcriber/` at the repository root.

Read [`ROUTER.md`](./ROUTER.md) before selecting skill-local resources and open only the matched files.
`ROUTER.md` holds the `DEFAULT_RESOURCE`, `INTENT_SIGNALS` and `RESOURCE_MAP` block and the guarded router pseudocode for all intents.

Implementation and quality requests start at `references/swift/skilled-transcriber-swift.md` and the SwiftUI references under `references/swiftui/`.
Testing, debugging and verification requests start at the references under `references/testing/`, `references/debugging.md` and `references/verification.md`.
Build, app internals, privacy, docs alignment and the shared workflow doctrine live in the remaining files under `references/`.

A request that matches no intent returns `UNKNOWN_FALLBACK` with the router checklist instead of a silent default.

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

- Never add a native `Menu`, menu-style `Picker`, `NSPopUpButton`, `NSMenu`, `.contextMenu` or `.popover` for a dropdown or choice list. Use `TranscriberActionPanel` for a menu. Native popovers remain for cards and editors, such as the meeting-chat citation, not for choice lists.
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
- Machine router: `ROUTER.md`.
- Detection and graph identity: `graph-metadata.json`.
- Checklists: `assets/checklists/`.
- Templates: `assets/templates/`.
- Changelog: `changelog/v0.1.4.0.md` (earlier entries in `changelog/`).
- Playbook: `manual-testing-playbook/manual-testing-playbook.md`.
- Benchmark layout: `benchmark/README.md`.
