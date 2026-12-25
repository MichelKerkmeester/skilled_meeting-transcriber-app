---
id: MU-001
category: routing
title: "MU-001 -- Workspace surface routing"
description: "Confirms the TRANSCRIBER workspace and per-file labels and the exact IMPLEMENTATION resource route."
expected_surface: TRANSCRIBER
expected_intent: IMPLEMENTATION
expected_resources:
  - references/swift/skilled-transcriber-swift.md
  - references/swiftui/design-system.md
  - references/swiftui/components.md
  - references/swiftui/settings-and-finite.md
  - references/app-internals.md
  - references/workflow-implement.md
version: 1.1.0.0
---

# MU-001 -- Workspace surface routing

This scenario checks that a prompt for a SwiftUI change selects `IMPLEMENTATION` and exactly the expected resources. It also checks that `detectWorkspaceSurface` reports `TRANSCRIBER` for this repository and `null` for the marker-free fixture. The `fileLabels` regression covers `app/scripts/generate_dmg_background.py`.

---

## 1. OVERVIEW

The surface detection block in `graph-metadata.json` names the path markers and the content markers. This scenario ties the detection to the routing map.

---

## 2. SCENARIO CONTRACT

- Objective: confirm the workspace hint, per-file label, intent and exact resource set
- Real user request: `Change how this screen looks.`
- Prompt: `implement a SwiftUI view in the app source`
- Expected execution process: The workspace and per-file matchers read the surface markers. `select_resources_for_request` picks `IMPLEMENTATION` and resolves its resources.
- Expected signals: the resource probe returns `IMPLEMENTATION` and exactly the six `expected_resources` paths. Every path exists under the skill root. The per-file regression requires `TRANSCRIBER`. The workspace outputs are `TRANSCRIBER` and `null`.
- Desired user-visible outcome: the app rules load for app work and stay out of other repositories.
- Pass/fail: PASS only when every probe passes and the intent and resource set match exactly. FAIL for a wrong intent, a missing or extra resource, a wrong label or hint, or a missing path.

---

## 3. TEST EXECUTION

### Prompt

- Prompt: `implement a SwiftUI view in the app source`

### Commands

Set `SKILLED_ROOT` to the Skilled checkout. Run from the repository root.

1. Check the marker list in `graph-metadata.json`. Run `node sk-code--skilled-transcriber/scripts/check-file-labels.cjs "$PWD"` and require `TRANSCRIBER` with no missing label.
2. Run `python3 sk-code--skilled-transcriber/scripts/probe-resource-route.py "implement a SwiftUI view in the app source"`. Require `IMPLEMENTATION` and exactly the six `expected_resources`. Resolve every path under `sk-code--skilled-transcriber/`.
3. Run `node sk-code--skilled-transcriber/scripts/detect-workspace-surface.cjs "$PWD"` and require `TRANSCRIBER`. Run `node sk-code--skilled-transcriber/scripts/detect-workspace-surface.cjs sk-code--skilled-transcriber/manual-testing-playbook/routing/fixtures/marker-free-workspace` and require `null`.
4. Capture both workspace outputs, the file-label output, the route output and the path results in `<verdicts.csv>` with the header `scenario_id,verdict,reason,evidence` as recorder input.
5. Invoke the recorder with the root persistence command and this input.

### Expected

The resource probe returns `IMPLEMENTATION` and exactly the six `expected_resources` paths. Every path exists under the skill root. The per-file regression requires `TRANSCRIBER`. The workspace outputs are `TRANSCRIBER` and `null`. The recorder writes `results.csv`, `README.md` and `source.md`.

### Evidence

The scenario id, the verdict, a one-line reason and the output of each command. Keep the recorder input and the three recorded files. Nothing from the operator's meeting library.

### Pass / Fail

- **Pass**: every probe passes. `select_resources_for_request` returns `IMPLEMENTATION` and exactly the six `expected_resources` before PASS.
- **Fail**: the intent differs, a resource is missing or extra, a label or hint is wrong, or a path is missing.

### Failure Triage

1. For a wrong intent or resource set, compare `INTENT_SIGNALS` and `RESOURCE_MAP` in `ROUTER.md` with the probe output.
2. For a wrong per-file label, compare `surface_detection.pathMarkers` with the matcher output.
3. For a wrong workspace hint, compare the markers in `graph-metadata.json` with the folder names in both workspaces and check the wiring.

### Skip

Record `SKIP` only for a named missing Skilled plugin, `local-*` link, trusted root or marker-free fixture. Name the missing part in the reason line. Do not mark PASS without the required probe outputs.

---

## 4. SOURCE FILES

### Playbook Sources

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the run rules |

### Implementation And Test Anchors

| File | Role |
|---|---|
| `ROUTER.md` | `RESOURCE_MAP["IMPLEMENTATION"]` |
| `graph-metadata.json` | `surface_detection` and `fileLabels` |
| `scripts/probe-resource-route.py` | Executable resource-selection probe |
| `scripts/check-file-labels.cjs` | Per-file regression runner |
| `scripts/detect-workspace-surface.cjs` | Workspace detection wrapper |
| `manual-testing-playbook/routing/fixtures/marker-free-workspace/` | Negative workspace fixture |

---

## 5. SOURCE METADATA

- Group: Routing
- Playbook ID: MU-001
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `routing/workspace-surface-routing.md`
