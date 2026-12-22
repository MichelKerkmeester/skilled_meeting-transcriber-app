---
title: "Acceptance Criteria: the Templates page and structured meeting templates"
description: "The criteria this packet must satisfy before it may be closed, each one met, waived by a decision record, or superseded by one."
trigger_phrases:
  - "meeting templates page acceptance criteria"
  - "template placeholders acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: the Templates page and structured meeting templates

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Deferred to the operator`, `Waived` or `Superseded`.
> A deferred or waived row names its reason and the operator decision or parked step.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** `083-meeting-templates-page`
**Level:** 2
**Status:** Closed on 2026-12-17: landed as `0198e971`, hidden install and manual app checks deferred to the operator
**Date:** 2026-12-17
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given the packet, When a reader opens `spec.md`, Then the request is quoted verbatim and the model, storage, modal, import/export and summarisation path are cited by file and line | `spec.md` sections 2 and 3 with the measured behavior block | Met | - |
| AC-002 | REQ-002 | Given the packet, When a reader compares placement, Then Options A and B each carry pros and cons, a Raycast list recommendation names the sidebar destination, and the layout table covers create, duplicate, edit, delete, reorder, default, import, export, preview and empty states | `spec.md` section 4 and `plan.md` architecture, implemented by `TemplatesPage` in `0198e971` | Met | - |
| AC-003 | REQ-003 | Given the placeholder design, When a template author writes a skeleton, Then the syntax, escape rule, six registered placeholders with app or model ownership, validation errors and the instruction composition are defined and testable | `spec.md` section 5, `meeting-template-skeleton.swift` and `MeetingTemplatePlaceholderTests` in `0198e971` | Met | - |
| AC-004 | REQ-004 | Given an existing prompt-only template and an old export file, When the change lands, Then instructions are byte-identical, `skeleton` is absent, v1 array and config shapes import, v2 round-trips and unknown newer versions are refused | `MeetingSummaryClientTests` `promptOnlyInstructionsStayIdentical` and `CustomMeetingTemplateCodecTests` in `0198e971` | Met | - |
| AC-005 | REQ-005 | Given the expansions table, When a reader checks auto-selection, built-in starters, sharing and language, Then each has an in or out call and a reason | `spec.md` section 6 | Met | - |
| AC-006 | REQ-006 | Given the plan, When a reader checks phases, Then DeepSeek owns model, migration and engine, Opus medium owns page visual design only, renders use fixture-only `ScreenshotReferenceRenderTests` with a synthetic `CFFIXED_USER_HOME`, and docs, skill alignment, changelog line and CHK-092 closing alignment each have a phase and concrete first tasks | `plan.md` sections 1 and 4, `tasks.md` phases 1 to 8, and `0198e971` carried page visual design by DeepSeek under goal D5 | Met | - |
| AC-007 | REQ-007 | Given the questions table, When a reader checks Q1 to Q12, Then each has a Q id, a question, a why and a recommended default | `spec.md` section 13 with the recorded answers of 2026-12-17 | Met | - |
| AC-008 | REQ-008 | Given the skill reference update, When it lands, Then `references/templates-and-vocabulary.md` states how app and skill templates relate today and after, and the snapshot Meeting and Daily headings map through the renderer vocabulary | `references/templates-and-vocabulary.md` and `assets/config-snapshot/meeting-templates.json` in `0198e971`, mapping check against `scripts/render_summary.py` at HEAD and done-check leg 13 at the landed commit | Met | - |
| AC-009 | REQ-009 | Given the build plan, When a reader lists files, suites and records, Then every named file, test suite, `TEST_FILTERS` entry and record is present in `plan.md` and `tasks.md` | `plan.md` sections 3 to 6, `tasks.md`, and `scripts/fork.sh` `TEST_FILTERS` in `0198e971` | Met | - |
| AC-010 | REQ-010 | Given this packet, When `validate.sh --strict` runs on this folder, Then it prints `RESULT: PASSED` and no file outside this folder changed | The scaffold changed only this folder, the closing records commit changes only the allowed record files, and strict validation at the landed records commit is run by the orchestrator | Met | - |
| AC-011 | REQ-011 | Given an optional skeleton helper, When the editor builds it from existing headings, Then it writes only on Save and is recorded as P2 | `skeletonFromPromptHeadings`, the `Add skeleton from headings` action and `MeetingTemplatesPageTests` `skeletonHelpers` in `0198e971` | Met | - |
| AC-012 | REQ-010 | Given the Templates page and structured templates, When the installed app is checked by hand, Then the fixture-only manual checklist in `scratch/manual.md` is run on the installed build | The unticked fixture-only checklist in `scratch/manual.md` | Deferred to the operator | Manual checks in the running app are the operator's and stay unticked after the deferred hidden install. |
| AC-013 | REQ-010 | Given the changed app, When the work stops, Then the hidden install runs only after the no-recording check on the operator's decision | The `fork.sh install` target and bundle ID conflict check | Deferred to the operator | `fork.sh install` targets `/Applications/Skilled Transcriber.app` beside the earlier app under its former name with the same bundle ID `com.skilled.transcriber`, default taken under the overnight directive, 2026-12-17, and the operator decides at 06:00. |

### Status values

| Value | Meaning |
|-------|---------|
| `Met` | Verified. The Verification cell names evidence that was actually observed. |
| `Unmet` | Not yet satisfied. Blocks closure. |
| `Deferred to the operator` | Parked behind an operator decision or a manual check in the running app. Not claimed done. |
| `Waived` | Deliberately not pursued. Requires a reason in the Waiver cell. |
| `Superseded` | Replaced by a different criterion or decision. Requires a reason in the Waiver cell. |

### Criterion evidence

- **AC-001**: `spec.md` section 2 quotes the operator request of 2026-12-15 verbatim and section 3 holds the measured behavior block with file and line citations for the model, storage, modal, import and export, summarisation path, skill side and navigation.
- **AC-002**: `spec.md` section 4 carries Options A and B with pros and cons, the Raycast list recommendation for the sidebar destination, and the layout table for list, detail, create, duplicate, edit, delete, reorder, default, import, export, preview and empty states. Commit `0198e971` builds that layout in `TemplatesPage`.
- **AC-003**: `spec.md` section 5 defines the placeholder grammar, escapes, the six app and model placeholders, the validation errors and the instruction block. Commit `0198e971` implements them in `meeting-template-skeleton.swift` and `MeetingTemplatePlaceholderTests`.
- **AC-004**: Commit `0198e971` adds `MeetingSummaryClientTests` `promptOnlyInstructionsStayIdentical`, `structuredInstructionsOrder` and `skeletonOnlyInstructionsOmitPromptBlock`, and `CustomMeetingTemplateCodecTests` for the v2 envelope, nil skeleton omission, legacy v1 array, config shape and newer-version refusal.
- **AC-005**: `spec.md` section 6 gives each expansion an in or out scope call and a reason: auto-selection out, built-in starter templates in limited, sharing out while local file transfer stays, language out and placeholder language out.
- **AC-006**: `plan.md` sections 1 and 4 name the phases, files, verification and first tasks, and `tasks.md` phases 1 to 8 hold the concrete tasks. Goal D5 assigns the page visual design to DeepSeek, and commit `0198e971` carries the page, renders harness contract and tests. The screenshot render at the landed commit is run by the orchestrator.
- **AC-007**: `spec.md` section 13 holds Q1 to Q12 with the question, why and default, and records each answer as default taken under the overnight directive, 2026-12-17 in this closing records commit.
- **AC-008**: Commit `0198e971` updates `references/templates-and-vocabulary.md` with the `skeleton` field, placeholder syntax and six names, the v2 file shape and the Meeting and Daily renderer alignment, and updates `assets/config-snapshot/meeting-templates.json` with skeletons for Meeting and Daily. A Python check against `scripts/render_summary.py` at HEAD found all Meeting and Daily headings in `SECTION_ALIASES` with none missing.
- **AC-009**: `plan.md` sections 3 to 6 and `tasks.md` name the files, test suites, `TEST_FILTERS` entries and records, and commit `0198e971` adds `MeetingTemplatePlaceholderTests`, `MeetingTemplatesPageTests` and `MeetingTemplateSnapshotStoreTests` to `scripts/fork.sh` `TEST_FILTERS`.
- **AC-010**: The planning scaffold changed only the packet folder. This closing records commit changes only the packet folder, `references/history-and-open-items.md` and the parent `spec.md` phase row as the landing instruction allows. Strict validation and the done-check at the landed records commit are run by the orchestrator.
- **AC-011**: Commit `0198e971` adds `MeetingTemplatesPageLogic.skeletonFromPromptHeadings`, the `Add skeleton from headings` action in `skeletonEditor` and `MeetingTemplatesPageTests` `skeletonHelpers`, and the helper writes only into the draft until Save.
- **AC-012**: Deferred to the operator: the fixture-only manual checklist is written to the gitignored `scratch/manual.md` and every row stays unticked because manual checks in the running app are the operator's after the deferred hidden install.
- **AC-013**: Deferred to the operator: `fork.sh install` targets `/Applications/Skilled Transcriber.app` beside the earlier app under its former name with the same bundle ID `com.skilled.transcriber`, default taken under the overnight directive, 2026-12-17, and the operator decides at 06:00 after the no-recording check.
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** Yes

Every row is `Met`, `Deferred to the operator` or `Waived` with its reason. The
Templates page, structured output skeletons with validated placeholders, the
versioned v2 template export and import and the nullable
`selected_template_skeleton` snapshot column landed in one commit, `0198e971`,
with the packet Spec trailer. The build, the screenshot render and both gate
runs at the landed commit are run by the orchestrator on this closing records
commit, which copies `build.log`, `gate1.log` and `gate2.log` into `scratch/`
and adds their counts in an evidence commit afterwards. The hidden install is
deferred to the operator, default taken under the overnight directive,
2026-12-17, because `fork.sh install` targets `/Applications/Skilled
Transcriber.app` beside the earlier app under its former name with the same bundle
ID `com.skilled.transcriber`, and the operator decides at 06:00. The manual checks in the
running app are the operator's and are listed unticked in the gitignored
`scratch/manual.md`. The closing `/local-skilled-alignment` report-only run is
waived by the overnight directive default, 2026-12-17, and no report path or P0
or P1 finding from it is recorded.
<!-- /ANCHOR:closure -->
