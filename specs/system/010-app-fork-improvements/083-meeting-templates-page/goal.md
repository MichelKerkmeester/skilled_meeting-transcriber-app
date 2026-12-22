---
title: "Goal: Phase 83: meeting-templates-page"
description: "The durable directive this packet executes against and the criteria that decide when it is done."
trigger_phrases:
  - "packet goal"
  - "durable directive"
  - "completion criteria"
  - "goal binding"
importance_tier: "important"
contextType: "planning"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/083-meeting-templates-page"
    last_updated_at: "2026-12-16T05:03:51Z"
    last_updated_by: "create-goal-auto"
    recent_action: "Authored the durable directive"
    next_safe_action: "Execute against the completion criteria"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "create-goal-2026-12-16"
      parent_session_id: null
    completion_pct: 0
    open_questions: []
    answered_questions: []
---
# Goal: Phase 83: meeting-templates-page

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Give meeting templates a dedicated Templates page with a list and detail layout, structured output skeletons with validated placeholders alongside the prompt, versioned backward-compatible import and export, and the matching tests, fixture renders, docs and skill reference alignment.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | Q1 to Q12 take the recommended defaults in `spec.md` section 13: Templates is a sidebar destination under Library (Option A) while Settings keeps Default template and links to the page; placeholder syntax is `{{name}}` with `[a-z][a-z0-9_]*` and `{{{{` and `}}}}` escapes recognised only in the skeleton; six placeholders, app fills `{{title}}`, `{{date}}`, `{{attendees}}`, model fills `{{summary}}`, `{{action_items}}`, `{{decisions}}`; name plus at least one of prompt or skeleton with skeleton-only allowed; explicit Save and Cancel with dirty guard; starters and Auto read-only in fixed order, only custom templates reorder; five built-ins gain heading-matched skeletons, Auto stays prompt-only; prompt-only templates keep nil skeleton with no bulk rewrite and an opt-in helper that writes only on Save; merge-by-name import reports counts in a page banner, accepts v1 array, config shape and v2 and refuses newer versions; preview uses two invented fixtures with no provider call; the Chat skill editor sheet stays for the Chat draft flow; one line goes into the pending fork changelog file |
| D2 | No one-way decision is held by this packet: no history rewrite or new public repo, no bundle ID change, no repo or folder rename, and no deletion of user data. The parent graph loop stops for the operator only if the work reaches one of those |
| D3 | Runs as one item in the 010 parent's one `/deep:loop` graph loop. Done for the packet: `bash scripts/fork.sh build` prints its `ok` line where it changes app code; both runs of `specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scripts/gate.sh` pass where it changes app code; `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/010-app-fork-improvements/083-meeting-templates-page --strict` prints `RESULT: PASSED`; closing `/local-skilled-alignment` report-only run is recorded. Landing: commit, push to public repo, AI Systems mirror and push, and a hidden install after the no-recording check where the app changed |
| D4 | The upstream project is never repinned again; this packet carries no repin decision and edits no upstream or fork state |
| D5 | Scope is Templates page, structured output skeletons with placeholder engine, versioned v2 import and export, tests, fixture renders, docs, skill reference alignment and changelog line. DeepSeek owns all of it: model, migration, codec, engine, tests, wiring, docs, renders, page visual design and SwiftUI view. Summary generation changes only by appending the validated skeleton block; providers, transports, retries, transcript handling, notes storage, Chat skill editor sheet and live skill library stay unchanged. The packet adds no auto-selection, sharing, per-template language, placeholder loops or custom fields, or categories, tags or search; it converts no prompt-only template in place, reads no live library, edits no design-system `DESIGN.md`, `mapping.md` or theme token, and edits no other packet |
| D6 | If `074-flatten-app-layout` has landed before build starts, the same files sit under `app/` and line anchors are re-read at build start. Renders and preview use invented fixtures and a synthetic `CFFIXED_USER_HOME`, never real meetings, people, titles or emails, and never read the live library |

<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [ ] A `Templates` sidebar row sits under Library via `DashboardTab.templates`, `SidebarSection` and `SidebarOrder`, and `Settings`, the `Meetings` action panel and a meeting's template menu open the `Templates` page instead of a modal sheet while `MeetingChatView` still edits and saves skills through its `MeetingTemplatesManagerView` sheet, proven by passing order and page logic tests in `tests/transcriber-tests/meeting-templates-page-tests.swift` and a manual pass recorded in `checklist.md`
- [ ] Templates page offers a list column with `Starters` (Auto and five built-ins, read-only, fixed order) and `Custom` (saved array order, default and skeleton badges), detail states for starter, custom, new draft and no selection, and create, duplicate, edit, delete, reorder by drag and Move up and Move down, default, import, export and fixture preview, with empty custom, no selection, skeleton-only, narrow window and 520 by 600 states, proven by passing page logic tests in `tests/transcriber-tests/meeting-templates-page-tests.swift` and fixture renders for selected structured template, skeleton validation error, preview, empty custom state and narrow window under `assets/screenshots/screens/`
- [ ] `MeetingTemplatePlaceholderTests` in `tests/transcriber-tests/meeting-template-placeholder-tests.swift` passes: parser accepts `{{name}}` with names `[a-z][a-z0-9_]*`, `{{{{` and `}}}}` escapes render as literal braces, lone braces stay literal, app placeholders `{{title}}`, `{{date}}` and `{{attendees}}` fill from meeting context with empty phrases `Untitled meeting`, `Date not recorded` and `None noted.`, model placeholders `{{summary}}`, `{{action_items}}` and `{{decisions}}` stay visible with a model legend, unknown, malformed, unclosed and over-16 KB placeholders fail validation, and preview fills both invented fixtures deterministically
- [ ] `CustomMeetingTemplate`, `MeetingTemplateDefinition` and `MeetingTemplateSnapshot` carry optional `skeleton`, `MeetingRecord` reads and writes nullable `selected_template_skeleton` on meeting insert, update, resume and import paths with old rows reading nil, prompt-only `summaryInstructions` output is byte-identical to baseline, and structured instructions carry prompt block, skeleton block and output-language sentence in the order `spec.md` section 5.5 states, proven by passing `MeetingSummaryClientTests`, codec and store tests and `database-schema.md` naming `selected_template_skeleton`
- [ ] `CustomMeetingTemplateCodec` exports `{ "format": "transcriber-templates", "version": 2, "templates": [...] }`, decodes v2, legacy v1 array and config shape, refuses versions above 2 with a newer-version message, and merges by trimmed lowercased name comparing prompt, skeleton and icon while preserving ids and names, with replaced-names sentence naming prompt, skeleton or icon, proven by passing `CustomMeetingTemplateCodecTests`, `MeetingTemplateFileOperationsTests` and `MeetingTemplatesDefaultFallbackTests` covering v2 round trip, v1 array, config shape, newer-version refusal, skeleton merge, no-change re-import, invalid-skeleton skip count and single-import guard
- [ ] New suites including `MeetingTemplatePlaceholderTests` are listed in `scripts/fork.sh` `TEST_FILTERS`, `bash scripts/fork.sh build` prints its `ok` line, both runs of `specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scripts/gate.sh` from final tree pass with changed suites running, fixture renders ran with `TRANSCRIBER_SCREENSHOT_RENDER=1` and a synthetic `CFFIXED_USER_HOME` and updated `screens/index.md`, contact sheet and Dark PNGs with no manifest left, three checkers equal baseline, feature catalog, manual testing playbook, `database-schema.md` and one pending `changelog/` line name `Templates` page, structured skeletons, placeholders, v2 format and snapshot column, and `references/templates-and-vocabulary.md` plus `assets/config-snapshot/meeting-templates.json` document the `skeleton` field, placeholder syntax, six placeholders, v2 format and renderer-aligned Meeting and Daily headings while `python3 -m unittest discover -s tests` passes
- [ ] `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/010-app-fork-improvements/083-meeting-templates-page --strict` prints `RESULT: PASSED`, every `acceptance-criteria.md` row is `Met` or named not done with evidence, Q1 to Q12 answers are recorded in `spec.md` section 13, closing `/local-skilled-alignment` report-only run is recorded in `implementation-summary.md` with report path and any P0 or P1 finding fixed or recorded, and the packet lands with commit, push to public repo, AI Systems mirror and push, and hidden install after `no-recording check`

<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:log -->
## 4. LOG

Everything below is VOLATILE. It is not part of the directive, it is not copied
into the objective, and it is expected to grow. Progress, evidence, deviations
and findings belong here.

### Progress

| Item | State | Evidence |
|------|-------|----------|
| Goal authored | Done | `create-goal-auto.yaml` run 2026-12-16 with operation `child`, from this packet's `spec.md`, `plan.md`, `tasks.md`, `checklist.md`, `acceptance-criteria.md` and the operator runbook `wednesday-queue.md` |

### Deviations and findings

| Item | Note |
|------|------|
| Budget report | A phase child that is not itself a phase parent is exempt from the 4,000-character durable cap, so `goal.cjs packet` reports `packet_budget=unknown` |
| Operator runbook | Loop context, open-question defaults and landing rules read from `specs/system/010-app-fork-improvements/wednesday-queue.md`; this packet holds no one-way decision |
<!-- /ANCHOR:log -->
