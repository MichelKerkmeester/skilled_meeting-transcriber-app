---
title: "Decision Record: Phase 6: component layer SwiftPM target"
description: "Whether the design-system layer moves into its own SwiftPM target. The default keeps the layer inside the app target pending the operator."
trigger_phrases:
  - "component layer swiftpm target"
  - "design system target decision"
importance_tier: "normal"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/061-component-library/006-enforcement-and-migration"
    last_updated_at: "2026-12-18T23:00:00Z"
    last_updated_by: "worker"
    recent_action: "Recorded the SwiftPM target default"
    next_safe_action: "Operator confirms keeping the layer in the app target"
    blockers: []
    key_files:
      - "research.md"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "c061-006-decision"
      parent_session_id: null
    completion_pct: 100
    open_questions:
      - "Operator confirmation of the app-target default"
    answered_questions: []
---
# Decision Record: Phase 6: component layer SwiftPM target

<!-- SPECKIT_TEMPLATE_SOURCE: decision-record | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:operator-decisions -->
## Operator Decisions

| ID | Decided | Why | Supersedes | Carried by |
|----|---------|-----|------------|------------|
| Q001 | Default pending operator: keep the design-system layer in the app target under `app/muesli-native/sources/muesli-native-app/design-system/`. It is a folder boundary enforced by tests, not a separate SwiftPM target. | `research.md` section 6 recommends the app target: the boundary is enforced by the convention, catalog and manifest suites, while a separate target turns every shared type and token public and moves the zoom, metrics and bundled Inter font plumbing or injects them across a module boundary. The app has one platform and one Dark appearance, so the compiler boundary buys less than the cost of a second module. | None. This is the first recorded choice. | `decision-record.md`, `research.md` section 6 |
<!-- /ANCHOR:operator-decisions -->

---

## Reasons

- `UIPolishConventionTests`, `DesignSystemAtomTests`, `DesignSystemMoleculeTests`, `DesignSystemOrganismTests`, `DesignSystemCatalogTests` and `DesignSystemConventionTests` read every file recursively and fail on private styles, raw values above the baseline and look-alike recipes.
- A separate target requires every shared type, token and view to become `public`, and moves the zoom, `MuesliMetrics`, `AppFonts` and bundled Inter font plumbing or injects them across a module boundary.
- The screenshot render suite and the `@testable import MuesliNativeApp` suites already exercise the components without a second module import.
- The convention readers walk subfolders, so the folder split stays visible to every rule.

## Trade-offs accepted

- A call site can still reach a primitive palette value or draw a rounded rectangle directly. Tests make that expensive to keep, but the compiler does not prevent it.
- Tokens stay Swift-only. The design-system HTML keeps its own published copy, held in step by `MuesliModeStyleTests` and the token export golden test.

## When to revisit

Revisit after the component layer has been stable for a release, or if the components are reused outside this app (an extension, a second app target or a designer preview app). The first step would extract `MuesliDesignSystem` with `public` API and move the zoom and font plumbing, as `research.md` section 6 describes.
