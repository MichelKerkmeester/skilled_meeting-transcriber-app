---
id: MU-001
category: routing
title: "MU-001 -- Workspace surface routing"
description: "Confirms a Skilled Transcriber workspace and prompt route to the TRANSCRIBER specific surface ahead of SKILLED."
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

This scenario checks that a prompt for a SwiftUI change in the Skilled Transcriber app classifies as `IMPLEMENTATION` and resolves the expected resource set. It also checks that `detectWorkspaceSurface` reports `TRANSCRIBER` for this repository and no hint for a Swift workspace that holds none of the path markers.

---

## 1. OVERVIEW

The surface detection block in `graph-metadata.json` names the path markers and the content markers. This scenario ties the detection to the routing map.

---

## 2. SCENARIO CONTRACT

- Objective: confirm the workspace hint is `TRANSCRIBER` and the `IMPLEMENTATION` resource set resolves
- Real user request: `Change how this screen looks.`
- Prompt: `change a SwiftUI view in app/native`
- Expected execution process: The router reads the workspace markers, picks the `TRANSCRIBER` surface and loads the `IMPLEMENTATION` resources.
- Expected signals: every `expected_resources` path exists under the skill root. The hint is `TRANSCRIBER` for this repository. A Swift file in another repository that holds none of the path markers returns no `TRANSCRIBER` hint.
- Desired user-visible outcome: the app rules load for app work and stay out of other repositories.
- Pass/fail: PASS if the hint matches and every path resolves. FAIL if a path is missing or a repository that holds none of the path markers gets the hint.

---

## 3. TEST EXECUTION

### Prompt

- Prompt: `change a SwiftUI view in app/native`

### Commands

1. Check the marker list in `graph-metadata.json`.
2. Resolve each expected resource path under `sk-code--skilled-transcriber/`.
3. Run the workspace surface probe when the shared Skilled link exists.
4. Record the hint and the path results in `verdicts.csv`.

### Expected

Every `expected_resources` path exists under the skill root. The hint is `TRANSCRIBER` for this repository. A Swift file in another repository that holds none of the path markers returns no `TRANSCRIBER` hint.

### Evidence

The scenario id, the verdict, a one-line reason and the output of each command. Nothing from the operator's meeting library.

### Pass / Fail

- **Pass**: the hint matches and every path resolves.
- **Fail**: a path is missing or a repository that holds none of the path markers gets the hint.

### Failure Triage

1. For a missing path, compare `RESOURCE_MAP` in `ROUTER.md` with the files in `references/`.
2. For a wrong hint, compare the markers in `graph-metadata.json` with the folder names in both repositories.

### Skip

Record `SKIP` when the shared link is missing and the probe cannot run. Name the missing link in the reason line.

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
| `graph-metadata.json` | `surface_detection` |

---

## 5. SOURCE METADATA

- Group: Routing
- Playbook ID: MU-001
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `routing/workspace-surface-routing.md`
