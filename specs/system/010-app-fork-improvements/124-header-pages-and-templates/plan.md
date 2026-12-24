---
title: "Implementation Plan: Header pages and templates"
description: "Build the shared header edit session in the action bar, rebuild Templates on the redesign boards, move People and Dictionary editing onto the session, then verify with renders, checkers, a build and two gates on branch w124."
trigger_phrases:
  - "header pages plan"
  - "template editing plan"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Header pages and templates

<!-- SPECKIT_LEVEL: 2 -->

<!-- ANCHOR:summary -->
## 1. SUMMARY

Compare the header and redesign boards with the SwiftUI views, add one edit session to the shared action bar, and let each editing page publish its draft through it instead of naming its own Save and Cancel.
<!-- /ANCHOR:summary -->

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

Filtered suites after each step, the convention, catalog, playbook, README image and screenshot set checkers, a build through `scripts/app.sh build`, and two full gates with equal counts at or above 3800 tests.
<!-- /ANCHOR:quality-gates -->

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

`TranscriberEditSession` is a value the page computes from its draft. The bar draws it and calls back into the page for Save, Cancel and the error jump. The dashboard passes it through `MeetingsActionBarContent` with two new chrome requests for Cancel and the error jump. Draft state stays on each page and persistence keeps the existing controller calls.
<!-- /ANCHOR:architecture -->

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

1. Design system: the edit session, the context slot and the line-numbered editor.
2. Templates on the redesign boards with tests and renders.
3. People and Dictionary on the session, the count context and Ask on the other headers.
4. Docs, renders, checkers, build and gates.
<!-- /ANCHOR:phases -->

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

Logic tests for the session states and copy, the Templates page and guided stack tests, People and Dictionary layout tests, and fixture-only screenshots viewed one by one.
<!-- /ANCHOR:testing -->

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

SwiftPM, the repository build wrapper, the shared gate script and the private `transcriber-fork-w124` cache.
<!-- /ANCHOR:dependencies -->

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

Revert the local commits in reverse order. No migration or stored data change is involved.
<!-- /ANCHOR:rollback -->

<!-- ANCHOR:phase-deps -->
## L2: PHASE DEPENDENCIES

The design-system slot precedes every page. Renders follow source changes, and the final gates follow the last visual fix.
<!-- /ANCHOR:phase-deps -->
