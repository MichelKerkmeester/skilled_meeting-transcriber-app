---
id: MU-001
category: routing
title: "Workspace surface routing"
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
version: 1.0.0.0
---

# MU-001: Workspace surface routing

This scenario checks that a prompt for a SwiftUI change in the Skilled Transcriber app classifies as `IMPLEMENTATION` and resolves the expected resource set. It also checks that `detectWorkspaceSurface` reports `TRANSCRIBER` for this repository and no hint for a Swift workspace that holds none of the path markers.

---

## 1. OVERVIEW

The surface detection block in `graph-metadata.json` names the path markers and the content markers. This scenario ties the detection to the routing map.

---

## 2. SCENARIO CONTRACT

- Objective: confirm the workspace hint is `TRANSCRIBER` and the `IMPLEMENTATION` resource set resolves.
- Prompt: `change a SwiftUI view in app/native`.
- Expected signals: every `expected_resources` path exists under the skill root. The hint is `TRANSCRIBER` for this repository. A Swift file in another repository that holds none of the path markers returns no `TRANSCRIBER` hint.
- Pass and fail: PASS when the hint matches and every path resolves. FAIL when a path is missing or a repository that holds none of the path markers gets the hint. SKIP when the shared link is not wired and the probe cannot run.

---

## 3. TEST EXECUTION

1. Check the marker list in `graph-metadata.json`.
2. Resolve each expected resource path under `sk-code--skilled-transcriber/`.
3. Run the workspace surface probe when the shared Skilled link exists.
4. Record the hint and the path results in `verdicts.csv`.

---

## 4. SOURCE METADATA

- `SKILL.md` section 2b: `RESOURCE_MAP["IMPLEMENTATION"]`.
- `graph-metadata.json`: `surface_detection`.
