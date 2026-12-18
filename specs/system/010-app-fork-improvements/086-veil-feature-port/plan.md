---
title: "Implementation Plan: Phase 86: veil-feature-port"
description: "Read the Veil source and our app, write the five-question research with file:line evidence from both trees, then scaffold and register the ten port child packets 097 to 106. No app code changes."
trigger_phrases:
  - "veil feature port plan"
importance_tier: "normal"
contextType: "research"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 86: veil-feature-port

<!-- SPECKIT_LEVEL: 1 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Read-only static analysis over Swift sources in both trees |
| **Storage** | None, the research writes docs only |
| **Testing** | `validate.sh --strict` on every packet touched, plus each child done-check |

### Overview
The plan answers the operator request of 2026-12-17 in two movements. First the research: inventory every Veil feature with its source file, map Veil's UI/UX onto our tokens and components, classify each feature as present, partial or missing in our app, name the conflicts with a recommendation each, and plan the port as ordered phases. Second the scaffolding: write the ten child packets 097 to 106 from the phase plan, register them and this packet in the parent phase map and graph metadata, and close this packet's records. The Veil source stays read-only at its external path and no app code changes.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] Problem statement clear and scope documented
- [x] Success criteria measurable
- [x] Dependencies identified

### Definition of Done
- [x] All five research questions answered with file:line evidence from both trees
- [x] Ten child packets scaffolded with spec, plan, tasks, checklist, description, graph metadata and a done-check
- [x] Parent phase map, graph metadata children_ids and goal log updated
- [x] `validate.sh --strict` prints `RESULT: PASSED` on this packet, on every child and on the parent
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
Static reading of both trees with every claim cited to a file and line, then docs-only scaffolding modeled on the passing packets 085 and 107

### Key Components
- **Veil source tree**: read-only at `specs/system/context/repositories/veil-main` outside this clone, 123 Swift files under `Sources/Veil`
- **Our app tree**: `app/muesli-native/sources/muesli-native-app/` (472 files), `app/design-system/` and the feature catalog
- **Research output**: `research/research.md`, sections Q1 to Q5 answering REQ-001 to REQ-005
- **Child packets**: `097-veil-port-foundation` to `106-bluetooth-audio-widget`, each Level 1 with a done-check whose planning legs pass now and whose build legs fail until built
- **Parent registration**: phase map rows 86 and 97 to 106, children_ids entries, and a goal log line without binding rows

### Data Flow
Every research claim reads a file in one of the two trees and cites its path and line. The phase plan in section Q5 becomes the per-packet data for the child scaffolds. The parent registration reads the child folders and statuses and records them in the map, the graph metadata and the goal log.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`. It owns the Setup, Research and Closing phase checkboxes and task state.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

No app code changes, so no build and no gate run. Verification is `validate.sh --strict` on this packet, on each of the ten children and on the parent with `--no-recursive`, plus one run of each child done-check, whose build legs are expected to fail while the phases are planned. Every Veil citation in `research/research.md` was line-verified against the external tree before it was written.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

- The Veil source tree at its external read-only path, without which no citation can be verified
- Packet 064's placement decision at `064-meeting-now-overlay/spec.md:81` and `:132`, which the cross-app panel conflict reads
- The passing Level 1 model packet 085 and the Level 2 model packet 107, which the child scaffolds copy
- The operator's product decisions, which this research names but does not settle
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

Trigger: a citation that does not resolve or a child packet that fails validation. Revert the lane commits on branch `r086`. Nothing is pushed and no app code changed, so reverting removes only docs. The Veil source was never modified.
<!-- /ANCHOR:rollback -->

---
