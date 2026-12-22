---
title: "Implementation Plan: Phase 83: meeting-templates-page"
description: "How the Templates page, structured output skeletons, placeholder engine and versioned import/export are built: data model and migration, placeholder engine and tests, page visual design, wiring, fixture-only renders, docs, skill reference alignment, changelog line and closing alignment."
trigger_phrases:
  - "meeting templates page plan"
  - "template placeholders plan"
  - "phase 83 plan"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 83: meeting-templates-page

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift, SwiftUI on macOS, Swift Testing |
| **Files** | `transcriber-core/meeting-templates.swift`, new `transcriber-core/meeting-template-skeleton.swift`, `custom-meeting-template-codec.swift`, `storage-models.swift`, `dictation-store.swift`, `models.swift`, `controller.swift`, `meeting-summary-client.swift`, new `meeting-templates-view.swift`, navigation files, tests, renders, docs, two skill reference files |
| **Storage** | Optional `skeleton` key on config entries; nullable `selected_template_skeleton` meeting column; v2 JSON file with legacy v1, config shape and bare array reading |
| **Testing** | Extended template codec and fallback suites, new placeholder engine and page logic suites in `scripts/fork.sh` `TEST_FILTERS`, `MeetingSummaryClientTests` byte-equality checks, `ScreenshotReferenceRenderTests` fixture renders |
| **Workers** | DeepSeek for phases 0, 1, 2, 4, 6, 7 and 8; Opus medium for phase 3 (page visual design and SwiftUI view only) |
| **Paths** | Read on 2026-12-16 with `transcriber-app/`; if 074 has landed before build, use `app/` and re-read line anchors |

### Overview

One optional `skeleton` field carries the whole feature: config entry, template definition, snapshot and stored meeting. A pure placeholder engine in `transcriber-core` owns the grammar, the six-name registry, validation, app-filled substitution, the model placeholder legend, instruction composition and the deterministic fixture preview. `MeetingSummaryClient.summaryInstructions` calls it only when a skeleton exists, so prompt-only output stays byte-identical. The management surface becomes a dedicated page with a list and detail layout, reached from the sidebar and every existing Manage Templates entry. The codec moves to a versioned v2 file while still reading v1 and config shapes.

### Packet Size And Optional Phase Children

The scope fits one Level 2 planning packet: the model, engine and page share one data contract and one set of tests. The build is borderline large, roughly 900 to 1,500 lines across model, engine, page and tests. If the operator wants smaller landings, split the build into two phase children under this folder without changing the design:

| Proposed child | Contents | Phases |
|----------------|----------|--------|
| `001-template-model-and-placeholders` | Data model, migration, codec v2, placeholder engine, instruction composition and all unit and integration tests | 0, 1, 2, 4 |
| `002-templates-page-and-renders` | Navigation, page, visual design, fixture renders, docs, skill alignment, changelog and closing alignment | 3, 5, 6, 7, 8 |

Either way this folder stays the planning parent and only this folder is scaffolded now.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [ ] Q1 to Q12 answered, or the recommended defaults accepted on the record
- [ ] Baseline captured from the current tree: gate test count, `scripts/fork.sh` suite list, screenshot count and three checker counts
- [ ] Current line anchors re-read in `meeting-templates.swift`, `meeting-summary-client.swift`, `meeting-templates-manager-view.swift`, `custom-meeting-template-codec.swift`, `dictation-store.swift`, `sidebar-order.swift` and `screenshot-reference-render-tests.swift`
- [ ] Checked whether 074 flattened `transcriber-app/` to `app/` and whether 078 changed visible names, so paths and labels match the tree
- [ ] Fixture meeting names and template examples confirmed invented and free of real library data

### Definition of Done
- [ ] Prompt-only `summaryInstructions` output is byte-identical to the baseline, proven by test
- [ ] Placeholder engine suite covers parse, escape, app fill, model legend, validation errors, unknown names, size limit and preview determinism
- [ ] Codec suite covers v2 round trip, v1 array import, config shape import, newer-version refusal, and merge with skeleton change
- [ ] A structured template reaches all summary backends through the shared `summaryInstructions` helper and its stored snapshot survives a round trip through the database
- [ ] The Templates page covers list, detail, create, duplicate, edit, delete, reorder, default, import, export, preview and empty states at normal, narrow and minimum window sizes
- [ ] New and updated suites run in both gates through `scripts/fork.sh` `TEST_FILTERS`
- [ ] Fixture renders exist for the page states and were reviewed beside the design-system rules, drawn with a synthetic `CFFIXED_USER_HOME`
- [ ] Feature catalog, playbook, database schema, skill reference, config snapshot and app changelog line follow the change
- [ ] Closing `/local-skilled-alignment` report-only run completed and every P0 and P1 finding fixed or recorded, with the report path in `implementation-summary.md`
- [ ] Every row of `acceptance-criteria.md` is `Met` or named not done
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Data model

- `CustomMeetingTemplate` (`transcriber-core/meeting-templates.swift:8-50`) gains `skeleton: String?`. Its custom decoder uses `decodeIfPresent`; its encoder omits nil so old config entries do not change shape.
- `MeetingTemplateDefinition` (`:68-93`) and `MeetingTemplateSnapshot` (`:53-65`) gain `skeleton: String?` with `nil` defaults so every existing initialiser and test compiles.
- `MeetingTemplates.customDefinition` (`:303-312`) copies the skeleton through; `snapshot(for:)` (`:376-405`) reads the stored skeleton when present.
- `MeetingRecord` (`transcriber-core/storage-models.swift:486-670`) gains `selectedTemplateSkeleton: String?`, mirrored in `dictation-store.swift` schema, the four `ALTER TABLE` migrations beside `:267-276`, the select column lists at `:82`, and the insert, update and summary write paths around `:1943`, `:2932`, `:4458`, `:4881`, `:4920`, `:6749`. `transcriber-app/database-schema.md:332` is updated.
- `AppConfig.customMeetingTemplates` (`transcriber-app/native/sources/native-app/models.swift:2404`, keys at `:2618`, decode at `:2917`) needs no key change because the nested template Codable carries the optional field.
- Built-in definitions: the five `builtIns` entries (`meeting-templates.swift:133-256`) gain skeletons whose headings match their existing `##` headings; `auto` (`:107-131`) stays prompt-only.

### Placeholder engine (`transcriber-core/meeting-template-skeleton.swift`)

Pure, value-type, no I/O:

1. `MeetingTemplatePlaceholder` enum with six cases: `title`, `date`, `attendees` (app-filled) and `summary`, `action_items`, `decisions` (model-filled). Each has its raw token, filler, a one-line model legend description where relevant and an empty behaviour.
2. `MeetingTemplateSkeletonParser` tokenizes `{{name}}`, escapes `{{{{` and `}}}}` left to right, and reports malformed or unclosed braces with character ranges.
3. `MeetingTemplateSkeletonValidator` returns `[Diagnostic]` with code and range: unknown placeholder, malformed placeholder, unclosed placeholder, size above 16 KB. `valid(String?)` treats nil or whitespace-only as no skeleton.
4. `TemplateFillContext` carries `title`, `date` (formatted string from an injected formatter) and `attendees` (`[String]` after the existing participant sanitising at `meeting-summary-client.swift:754-793`). `renderAppPlaceholders(skeleton:, context:)` substitutes the three app names and leaves model tokens intact, honouring escapes.
5. `instructionBlock(prompt:skeleton:context:)` builds the skeleton section of the system prompt exactly as written in `spec.md` section 5.5; `MeetingSummaryClient.summaryInstructions` delegates to it only when the snapshot skeleton is valid and non-empty. Prompt-only path returns before touching the engine.
6. `preview(template:fixture:)` fills app placeholders from an invented fixture and replaces model tokens with labelled sample text; deterministic and unit tested. Fixtures live in the engine or tests as two constants, `Fixture Planning Session` and `Fixture Customer Call`.

### Summarisation composition

- `MeetingSummaryClient.summarize` (`meeting-summary-client.swift:288-332`) gains an optional template context (title already exists; add meeting start date and participant names where callers have them) and forwards it to `summaryInstructions` at every backend call (`:386`, `:477`, `:905`, `:980`, `:1039`, `:1090`, `:1316`, `:1390`).
- `templateSnapshot(_:outputLanguage:)` (`:241-251`) copies the skeleton field and keeps appending the language sentence once at the end of the prompt.
- Callers updated to pass context: `controller.swift` resummarize (`:7077`), retranscription (`:7377`), resume (`:10543`), recording start (`:8549`, `:8962`), `meeting-session.swift:1192`, `audio-file-import-controller.swift:251`. Defaults keep existing tests and call sites compiling.
- Stored snapshot writers add `selectedTemplateSkeleton` beside `selectedTemplatePrompt` at `controller.swift:7112`, `:7413`, `:8567`, `:10338`, `:10363`, `audio-file-import-controller.swift:290` and `selectRecordingTemplate` (`:7030-7049`).

### Codec and file operations

- `CustomMeetingTemplateCodec` (`custom-meeting-template-codec.swift:9-182`):
  - `encode` writes `{ "format": "transcriber-templates", "version": 2, "templates": [ { name, prompt, icon, skeleton? } ] }`, sorted keys and trailing newline.
  - `decode` first tries a root object with `format`/`version`; version 2 maps fields, version 1 or a bare array maps legacy entries, an object with `custom_meeting_templates` maps config shape, a version above 2 throws `unsupportedVersion(Int)` with a localized message.
  - Skeleton validation on decode: an entry with an invalid skeleton is skipped and counted, with the first reason carried in `MergeResult` for the message. Validation is skipped for nil skeleton.
  - `merge` compares `prompt`, `skeleton` and `icon`; `replacedNamesSentence` wording in `meeting-template-file-operations.swift:54-61` changes to "prompt, skeleton or icon".
- `meeting-template-file-operations.swift` keeps the single-import guard, detached IO and existing message shape; only wording and the error message for newer versions change.

### Navigation and page

- Q1 default: add `DashboardTab.templates`, include it in `SidebarOrder.defaults` after `.meetings` or in the Library section per `SidebarSection.of` (`sidebar-order.swift:90-110`), add a sidebar row and keep the saved-order fallback for old saved strings (`SidebarOrder.tabs(from:)` ignores unknown or missing defaults and re-adds them).
- `TranscriberController.showMeetingTemplatesManager` (`controller.swift:6856-6859`) becomes the single open path: select the templates destination and clear any presented sheet; existing call sites in `settings-view.swift:2464`, `meetings-view.swift:1252`, `meeting-detail-view.swift:1366` and `:2992` keep working. The sheet binding in `meetings-view.swift:476-488` is removed.
- `MeetingChatView` (`meeting-chat-view.swift:177-186`) keeps `MeetingTemplatesManagerView` for the skill draft sheet. The old manager view either drops its template management branch or stays unchanged for that path; decide at build start by checking whether the sheet is opened anywhere else.
- New `meeting-templates-view.swift`: `TemplatesPage` with `PageHeader`, list column with `TranscriberListSectionHeader` sections Starters and Custom, detail pane states (starter read-only, custom view, custom edit, unsaved new draft, no selection), skeleton editor with validation line and placeholder insert menu, prompt editor, preview panel with fixture picker, banner for import/export results, delete confirmation alert, file panels. All colors, fonts, radii and spacing through `TranscriberTheme` and `rem`; empty state through `TranscriberEmptyState`; badges through `TranscriberBadge`.
- Controller helpers (pure logic in a small `MeetingTemplatesPageLogic` type for testability): `duplicateCustomMeetingTemplate(id:) -> String?`, `moveCustomMeetingTemplate(id:direction:)`, `setDefault` reuses `updateDefaultMeetingTemplate(id:)` (`:4408-4413`), `save` reuses extended `createCustomMeetingTemplate` and `updateCustomMeetingTemplate` (`:4416-4435`), `delete` reuses `:4437-4444`.
- Reorder is array order in `config.customMeetingTemplates`; selected migration/fallback tests cover index moves and the default reset rule.

### Renders

- Extend `Fixture.make` seeding in `screenshot-reference-render-tests.swift:414-435` with invented custom templates (prompt-only and structured) through the fixture config only.
- Add shots to `ScreenCatalog` around the existing sheet entry at `:1397`: a Templates page with a structured template selected, the skeleton editor with a validation error, the preview state, the empty custom state and a narrow window. Keep `40-sheet-meeting-templates` if the old sheet still renders for Chat skills; otherwise retire it with the notes updated in the index.
- Run with the documented environment: `CFFIXED_USER_HOME` set to a fresh temporary directory, `TRANSCRIBER_SCREENSHOT_RENDER=1`, `TRANSCRIBER_SCREENSHOT_ROOT` pointing at the screenshot folder, and `TRANSCRIBER_SCREENSHOT_ONLY` for fast iteration. The suite refuses the real home (`screenshot-reference-render-tests.swift:62-71`).
- Update `transcriber-app/assets/screenshots/screens/index.md`, the contact sheet and the `Head:` line per the index procedure; remove the temporary manifest afterward.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

### Phase 0: Baseline and answers (logic owner, DeepSeek)
Capture gate test counts, `scripts/fork.sh` `TEST_FILTERS`, screenshot count and checker counts in `scratch/baseline.txt`. Re-read every cited line anchor. Confirm whether 074 and 078 landed and adjust paths and visible labels. Ask Q1 to Q12 or accept the defaults on the record. Record in `scratch/answers.md` and update `spec.md` section 13 with dated answers.

### Phase 1: Data model, migration and codec v2 (logic owner, DeepSeek)
Add `skeleton` to `CustomMeetingTemplate`, `MeetingTemplateDefinition`, `MeetingTemplateSnapshot`; add `selectedTemplateSkeleton` to `MeetingRecord` and the `selected_template_skeleton` migration in `dictation-store.swift`; update `MeetingTemplates` resolution, `customDefinition` and `snapshot(for:)`; add built-in starter skeletons. Extend controller create/update/duplicate/reorder/default/delete helpers. Move `CustomMeetingTemplateCodec` to v2 encode, v2/v1/config decode and unknown-version refusal; update merge and file operation messages. Extend `custom-meeting-template-codec-tests.swift`, `meeting-template-file-operations-tests.swift` and `meeting-templates-default-fallback-tests.swift`. Update `transcriber-app/database-schema.md`. Records: `scratch/phase1-tests.log`.

### Phase 2: Placeholder engine and tests (logic owner, DeepSeek)
Create `transcriber-core/meeting-template-skeleton.swift` with parser, validator, registry, app fill, model legend, instruction composition and fixture preview. Wire into `meeting-summary-client.swift` and thread context through `summarize` and its callers. Add `meeting-template-placeholder-tests.swift` covering prompt-only byte equality, every registered placeholder, escapes, malformed and unknown tokens, size limit, empty phrases, preview determinism and stored snapshot round trip; add the suite name to `scripts/fork.sh` `TEST_FILTERS`. Records: `scratch/phase2-tests.log`.

### Phase 3: Page visual design (visual owner, Opus medium, visual UI only)
Design and build the SwiftUI page in `meeting-templates-view.swift` against the design system: header, list column with sections and badges, detail states, skeleton and prompt editors, validation presentation, placeholder menu, preview panel, empty states, narrow and minimum window layouts, focus and accessibility labels. Touch no model, codec, controller logic or test logic beyond view previews. Record the states and a short visual note in `scratch/design.md`.

### Phase 4: Wiring and interaction logic (logic owner, DeepSeek)
Add the Templates destination to `DashboardTab`, `SidebarOrder`, `SidebarSection` and the sidebar; route `showMeetingTemplatesManager` to the page; remove the template sheet binding from `meetings-view.swift`; keep the Chat skill editor sheet working through `meeting-chat-view.swift:177-186`; connect page actions to controller helpers and file operations; implement dirty guard and selection reconciliation. Add page logic tests (duplicate naming, reorder moves, validation gating, default reset, import banner mapping) and list the suite in `TEST_FILTERS` if new. Records: `scratch/phase4-tests.log`.

### Phase 5: Fixture-only screenshot renders (visual owner with logic owner, Opus medium for review, DeepSeek for harness wiring)
Seed invented templates in `Fixture.make`, add the page shots, run `ScreenshotReferenceRenderTests` with a synthetic `CFFIXED_USER_HOME` and `TRANSCRIBER_SCREENSHOT_RENDER=1`, regenerate `screens/dark/` files and `index.md` rows, review the renders against the design-system rules and the empty, narrow and error states. Records: render log and `scratch/renders.md`.

### Phase 6: Docs, playbook and changelog (logic owner, DeepSeek)
Update `transcriber-app/feature-catalog/summaries-and-templates/meeting-templates.md`, `templates-manager.md`, `template-export-import.md`, `feature-catalog.md` entries and any new page entry; update the matching `transcriber-app/manual-testing-playbook/summaries-and-templates/` scenarios; update `transcriber-app/database-schema.md` if not already done; add one line to the pending `transcriber-app/changelog/` fork file under the current version scheme. Verify with the three checkers holding baseline. Records: checker output in `scratch/checkers.log`.

### Phase 7: Skill reference alignment (logic owner, DeepSeek)
Update `references/templates-and-vocabulary.md` section 3 with the structured template format, placeholder syntax and registry, the v2 export shape and how Meeting and Daily align with `scripts/render_summary.py` section names. Update `assets/config-snapshot/meeting-templates.json` with skeletons for Meeting and Daily whose headings match `SECTION_ORDER` and `SECTION_ALIASES` (`scripts/render_summary.py:70-90`), keeping the same ids and names. Update tests or fixtures for the snapshot if any exist; do not touch `meeting-notes/`, `config.json` or the live library. Records: `scratch/skill-alignment.log`.

### Phase 8: Verification and closing alignment (logic owner, DeepSeek)
Run the gate twice from the final tree, run the three checkers, validate this packet with `validate.sh --strict` after finalising tasks and acceptance criteria, then run `/local-skilled-alignment` report-only from the repository root on the landed commits (CHK-092 style). Fix or record every P0 and P1 finding and keep the report path in `implementation-summary.md`. Records: `scratch/gate1.log`, `scratch/gate2.log`, report path, updated `acceptance-criteria.md`.

### Concrete First Tasks

- Phase 0: run `swift test --package-path transcriber-app/native --filter "MeetingTemplatesDefaultFallbackTests|CustomMeetingTemplateCodecTests|MeetingTemplateFileOperationsTests|MeetingSummaryClientTests"` and record the count; record `git rev-parse HEAD` and whether `app/` exists.
- Phase 0: send Q1 to Q12 with the recommended defaults and record the answers in `spec.md` section 13.
- Phase 1: add `skeleton` to `CustomMeetingTemplate` in `transcriber-core/meeting-templates.swift:8-50` with `decodeIfPresent` and nil-omitting encode, then run `CustomMeetingTemplateCodecTests` to see the expected new-field failures before extending the codec.
- Phase 2: create `transcriber-template-skeleton.swift` and write the first three tests (escape `{{{{title}}}}`, app fill of title/date/attendees, unknown `{{owner}}` diagnostic) before wiring `MeetingSummaryClient.summaryInstructions`.
- Phase 3: build the static page in `meeting-templates-view.swift` from a fixture config with one prompt-only and one structured template, and render one normal-window shot through `ScreenshotReferenceRenderTests`.
- Phase 5: run the render command with `FIXTURE_HOME=$(mktemp -d)` and `CFFIXED_USER_HOME="$FIXTURE_HOME" TRANSCRIBER_SCREENSHOT_RENDER=1 TRANSCRIBER_SCREENSHOT_ONLY=<new-shot-names> TRANSCRIBER_SCREENSHOT_ROOT=... swift test --package-path ... --filter ScreenshotReferenceRenderTests`.
- Phase 8: run `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/010-app-fork-improvements/083-meeting-templates-page --strict` and require `RESULT: PASSED`.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

- **Placeholder engine suite** (new `MeetingTemplatePlaceholderTests` in `transcriber-app/native/tests/transcriber-tests/meeting-template-placeholder-tests.swift`): parse tokens, escapes `{{{{` and `}}}}`, lone braces, every registered placeholder, unknown `{{owner}}`, malformed `{{ title }}` and `{{}}`, unclosed `{{`, size ceiling, app fill with empty attendees and missing date, model legend text, preview determinism for both fixtures, and prompt-only path returning nil/empty contribution.
- **Codec and file operation suites** (extend existing suites): v2 round trip with and without skeleton, v1 bare array import, config shape import, newer version refusal, invalid skeleton skip count, merge compares skeleton, no-change re-import, message wording, single-import guard, failed save message.
- **Template model suite** (extend `MeetingTemplatesDefaultFallbackTests`): snapshot carries skeleton from stored fields, old stored row without skeleton stays prompt-only, built-in skeletons resolve, duplicate keeps id fresh and name unique, reorder moves preserve selection and default.
- **Summarisation integration** (extend `MeetingSummaryClientTests`): prompt-only `summaryInstructions` byte-equal to the baseline; structured template includes prompt block, skeleton block and language sentence in the right order; app placeholders substituted with meeting title, date and attendees; skeleton-only template omits the prompt block; `templateSnapshot` preserves skeleton.
- **Database round trip** (store tests nearest `dictation-store` coverage): meeting insert, update, resume and import write and read `selected_template_skeleton`; an old row with null reads as nil; schema guide updated.
- **Page logic tests** (pure `MeetingTemplatesPageLogic`): duplicate naming, reorder boundaries, dirty guard rules, default badge resolution after delete, import banner mapping, fixture preview selection.
- **Renders**: extend `ScreenshotReferenceRenderTests` with fixture templates and the page states. Run only with `TRANSCRIBER_SCREENSHOT_RENDER=1`, a synthetic `CFFIXED_USER_HOME` and `TRANSCRIBER_SCREENSHOT_ROOT`. No snapshot diff test; review the PNGs and index rows.
- **Gate**: add new suites to `scripts/fork.sh` `TEST_FILTERS` beside `CustomMeetingTemplateCodecTests` (`scripts/fork.sh:147-149`), run the gate twice, run the three checkers, and validate this packet with `validate.sh --strict`.
- **Manual pass**: open the page from Settings, Meetings action panel and a meeting menu; create, edit, duplicate, reorder, set default, delete, import v1 and v2, export and preview; verify at normal, narrow and minimum widths and at 200 percent zoom; keyboard only pass for selection, save, cancel and reorder.
- **Skill side**: run `python3 -m unittest discover -s tests` in the repository root after the reference and snapshot updates, and `python3 -I scripts/render_summary.py --help` or the existing renderer unit tests to confirm the canonical vocabulary still matches the snapshot headings.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

- `meeting-templates.swift`, `meeting-summary-client.swift`, `models.swift`, `dictation-store.swift`, `controller.swift`, `meeting-templates-manager-view.swift`, `custom-meeting-template-codec.swift` at the line anchors cited in `spec.md` section 2.
- `TranscriberTheme`, `TranscriberButtonStyle`, `PageHeader`, `TranscriberListSectionHeader`, `TranscriberEmptyState`, `TranscriberBadge`, `transcriberCard` and `transcriberField` from the design system; `transcriber-app/design-system/README.md` read only.
- `scripts/fork.sh` `TEST_FILTERS` and the root gate commands.
- `ScreenshotReferenceRenderTests` harness with `Fixture.make` and `TRANSCRIBER_SCREENSHOT_RENDER`, `TRANSCRIBER_SCREENSHOT_ROOT`, `CFFIXED_USER_HOME`.
- Skill renderer `scripts/render_summary.py` section order and aliases and the snapshot JSON.
- The `sk-doc` validators for feature catalog, playbook and changelog shape if the build edits those docs.
- `/local-skilled-alignment` report-only command and Swift support from 075 before the closing run.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

No branch is created and no live data is changed by this packet. At build time, if the change lands and must be undone, revert the phase commits in reverse order. The reversible pieces are separate: the skeleton column is nullable and ignored by older readers after a code revert, the config key is optional and ignored when absent, and the v2 export files stay readable as plain JSON. Restore any pre-existing template file from the user's earlier export if a migration test wrote a temporary file outside the repository; the packet creates no user-facing migration.
<!-- /ANCHOR:rollback -->
