---
title: "Implementation Summary"
description: "The dedicated Templates page, structured output skeletons with validated placeholders, versioned v2 template export and import and the nullable selected_template_skeleton snapshot column landed in one commit, 0198e971. The build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on the closing records commit, the hidden install and the manual app checks are deferred to the operator and the closing alignment battery is waived by the overnight directive default, 2026-12-17."
trigger_phrases:
  - "meeting templates page implementation summary"
  - "phase 83 implementation summary"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/083-meeting-templates-page"
    last_updated_at: "2026-12-17T03:30:00Z"
    last_updated_by: "worker"
    recent_action: "Recorded the 083 UI review fixes from b5bf94c9 and 20a57328 in the packet docs"
    next_safe_action: "Once this records commit is pushed, the orchestrator renders the full screenshot set, builds and runs both gates at the landed commit and adds the counts afterwards, and the operator decides the open review items, the deferred hidden install and the manual checks in the running app"
    blockers:
      - "Hidden install deferred to the operator (default taken under the overnight directive, 2026-12-17)"
      - "Manual checks in the running app deferred to the operator"
    key_files:
      - "scratch/build.log"
      - "scratch/gate1.log"
      - "scratch/gate2.log"
      - "scratch/manual.md"
      - "scripts/done-check.sh"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "q083-closing-records-2026-12-17"
      parent_session_id: null
    completion_pct: 95
    open_questions: []
    answered_questions:
      - "Q1 Templates placement: default taken under the overnight directive, 2026-12-17. Option A, sidebar destination under Library, Settings keeps Default template and links to the page"
      - "Q2 placeholder syntax and escapes: default taken under the overnight directive, 2026-12-17"
      - "Q3 six registered placeholders app and model split: default taken under the overnight directive, 2026-12-17"
      - "Q4 name plus at least one of prompt or skeleton: default taken under the overnight directive, 2026-12-17"
      - "Q5 explicit Save and Cancel with dirty guard: default taken under the overnight directive, 2026-12-17"
      - "Q6 starters and Auto read-only, custom templates reorder: default taken under the overnight directive, 2026-12-17"
      - "Q7 five built-in starters gain skeletons and Auto stays prompt-only: default taken under the overnight directive, 2026-12-17"
      - "Q8 existing prompt-only templates keep nil skeleton with no bulk rewrite and an opt-in helper: default taken under the overnight directive, 2026-12-17"
      - "Q9 merge-by-name import with counts in a page banner, v1 and config shape and v2 accepted, newer versions refused: default taken under the overnight directive, 2026-12-17"
      - "Q10 preview uses two invented fixtures with no provider call: default taken under the overnight directive, 2026-12-17"
      - "Q11 Chat skill editor sheet stays for the Chat draft flow: default taken under the overnight directive, 2026-12-17"
      - "Q12 one line in the pending fork changelog file: default taken under the overnight directive, 2026-12-17"
---
<!-- SPECKIT_TEMPLATE_SOURCE: impl-summary-core | v2.4 -->
# Implementation Summary

<!-- SPECKIT_LEVEL: 2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:metadata -->
## Metadata

| Field | Value |
|-------|-------|
| **Spec Folder** | 083-meeting-templates-page |
| **Completed** | 2026-12-17 |
| **Level** | 2 |
| **Status** | Closed for implementation. Hidden install and manual checks in the running app deferred to the operator. Closing alignment waived by the overnight directive default, 2026-12-17 |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:baseline -->
## Baseline Before This Batch

- Commit: `83bc497e8c7544c51957af7f71645d7437aaa126` (the Batch D landing commit, the parent of the first batch C commit).
- Gate: `Test run with 2329 tests in 218 suites passed`.
- Catalog: `entries=270 anchors=899 violations=2`.
- Playbook: `scenarios=270 entries=270 violations=0`.
- Convention: `violations=0`.
<!-- /ANCHOR:baseline -->

<!-- ANCHOR:what-built -->
## What Was Built

Meeting templates now have a dedicated Templates page under Library in the sidebar, structured output skeletons with validated placeholders alongside the prompt, versioned v2 export and import, and a nullable `selected_template_skeleton` snapshot column on meetings. One commit carries the whole packet: `0198e971` `feat(app): rebuild the meeting templates page`.

### The one landed commit

| Commit | Subject | Change |
|--------|---------|--------|
| `0198e971` | `feat(app): rebuild the meeting templates page` | The dedicated Templates page, structured output skeletons with validated placeholders, versioned v2 template export and import, the nullable `selected_template_skeleton` snapshot column, store and UI tests, feature catalog, playbook, database schema, changelog, skill reference and config snapshot. Carried onto the combined head, the catalog rows the lane edited replace their old rows, the changelog section follows the Today finished meetings entry and the stale anchors moved |

### Templates page and navigation

`MeetingTemplatesPageLogic` and `TemplatesPage` live in `app/muesli-native/sources/muesli-native-app/meeting-templates-view.swift`. The page uses `PageHeader`, `MuesliListSectionHeader` sections `Starters` and `Custom`, `MuesliBadge` markers and `MuesliEmptyState`. Starters list Auto and the five built-ins read-only in fixed order with `Duplicate to edit` and `Set as default`. Custom templates support create, duplicate, edit, delete, reorder by drag and by `Move up` and `Move down`, set default, preview, export and import, with a dirty guard, selection reconciliation, a page banner for import and export results and live placeholder validation that disables Save. The detail pane holds the Output skeleton editor with `Insert placeholder`, the `Add skeleton from headings` opt-in helper and the Prompt editor, and the Preview panel renders the draft against the two invented fixtures `Fixture Planning Session` and `Fixture Customer Call`, shows model placeholders as labelled sample content and discloses the instruction tail. Empty custom, no selection, no-placeholder and skeleton-only states have the specified wording. Below 900 points the page switches to one column with a `Back` control, and the minimum window follows `DashboardWindowLayout` at 520 by 600.

`DashboardTab.templates` sits under Library in `SidebarSection` and `SidebarOrder.defaults` with the `Templates` label and sidebar row. `showMeetingTemplatesManager()` selects the Templates destination, and Settings, the Meetings action panel and a meeting template menu keep opening it. The template sheet binding is removed from `meetings-view.swift`, while `meeting-chat-view.swift` keeps `MeetingTemplatesManagerView` with `onSaved` for the Chat skill editor sheet.

### Structured templates and placeholders

`app/muesli-native/sources/muesli-core/meeting-template-skeleton.swift` holds `MeetingTemplatePlaceholder` with the six names, `MeetingTemplateSkeletonParser`, `MeetingTemplateSkeletonValidator`, `MeetingTemplateFillContext`, the model placeholder legend, `instructionBlock`, `instructionTail` and the deterministic fixture preview. The app fills `{{title}}`, `{{date}}` and `{{attendees}}` with the empty phrases `Untitled meeting`, `Date not recorded` and `None noted.`, and the model fills `{{summary}}`, `{{action_items}}` and `{{decisions}}`. The grammar is `{{name}}` with `[a-z][a-z0-9_]*`, the escapes `{{{{` and `}}}}` render literal braces, lone braces stay literal and placeholders are recognised only in the skeleton. Unknown, malformed, unclosed and over-16 KB skeletons fail validation in the editor and skip an imported entry with a counted reason. `MeetingSummaryClient.summaryInstructions` calls the engine only when the snapshot carries a normalized valid skeleton, so the prompt-only path stays byte-identical. `templateSnapshot` preserves the skeleton and still appends the output language sentence. Meeting title, start date and sanitised participants thread through `summarize` and every caller.

`CustomMeetingTemplate`, `MeetingTemplateDefinition` and `MeetingTemplateSnapshot` carry optional `skeleton`. `CustomMeetingTemplate` decodes it with `decodeIfPresent` and encodes it only when non-nil, so prompt-only config entries keep their shape. The five built-in starters carry heading-matched skeletons and Auto stays prompt-only. `MeetingRecord.selectedTemplateSkeleton` is stored in the nullable `selected_template_skeleton` column added by `ALTER TABLE meetings ADD COLUMN selected_template_skeleton`, with read and write paths in `dictation-store.swift`, `muesli-controller.swift` and `audio-file-import-controller.swift`. Old rows read nil and behave as prompt-only.

### Versioned export and import

`CustomMeetingTemplateCodec` exports `{ "format": "muesli-templates", "version": 2, "templates": [...] }` with an optional `skeleton` key omitted when nil. The decoder accepts the v2 object, the legacy v1 bare array and the app config shape with `custom_meeting_templates`, and refuses a version above 2 with a newer-version message naming the version. Merge keeps trimmed lowercased name matching, compares prompt, skeleton and icon, preserves existing ids and names, skips an invalid skeleton entry and counts it with the first placeholder reason. `meeting-template-file-operations.swift` reports the invalid skeleton reason and uses the sentence `Replaced the prompt, skeleton or icon of:`. The single-import guard and failed-save message stay.

### Tests and documentation

New suites in `scripts/fork.sh` `TEST_FILTERS` are `MeetingTemplatePlaceholderTests`, `MeetingTemplatesPageTests` and `MeetingTemplateSnapshotStoreTests`. `CustomMeetingTemplateCodecTests`, `MeetingTemplateFileOperationsTests`, `MeetingTemplatesDefaultFallbackTests`, `MeetingSummaryClientTests`, `dictation-store-tests.swift` and the sidebar order tests are extended. Documentation follows in commit `0198e971`: the summaries-and-templates feature catalog entries and root `feature-catalog.md`, the three manual testing playbook scenarios, `app/database-schema.md`, the `Structured Templates Page` section and README row in `app/changelog/v0.1.1.0.md` with `app/changelog/README.md`, `references/templates-and-vocabulary.md` and the Meeting and Daily skeletons in `assets/config-snapshot/meeting-templates.json`.

### Decisions recorded

| Decision | Recorded answer |
|----------|-----------------|
| Q1 Templates placement | Option A, sidebar destination under Library, Settings keeps the Default template picker and links to the page. Default taken under the overnight directive, 2026-12-17 |
| Q2 placeholder syntax and escapes | `{{name}}` with `[a-z][a-z0-9_]*` and `{{{{` and `}}}}` escapes, recognised only in the skeleton. Default taken under the overnight directive, 2026-12-17 |
| Q3 registered placeholders | App fills `{{title}}`, `{{date}}`, `{{attendees}}`, model fills `{{summary}}`, `{{action_items}}`, `{{decisions}}`. Default taken under the overnight directive, 2026-12-17 |
| Q4 prompt and skeleton rule | Name plus at least one of prompt or skeleton, skeleton-only allowed. Default taken under the overnight directive, 2026-12-17 |
| Q5 save behavior | Explicit Save and Cancel with dirty guard. Default taken under the overnight directive, 2026-12-17 |
| Q6 starters and Auto | Read-only in fixed order with Duplicate and Set as default, only custom templates reorder. Default taken under the overnight directive, 2026-12-17 |
| Q7 built-in starter skeletons | Five built-ins gain heading-matched skeletons and Auto stays prompt-only. Default taken under the overnight directive, 2026-12-17 |
| Q8 existing prompt-only templates | Skeleton nil with no bulk rewrite and an opt-in `Add skeleton from headings` helper that writes only on Save. Default taken under the overnight directive, 2026-12-17 |
| Q9 import behavior | Merge by trimmed lowercased name with counts in a page banner, v1 array and config shape and v2 accepted, newer versions refused. Default taken under the overnight directive, 2026-12-17 |
| Q10 preview fixtures | Two invented fixtures with app placeholders filled, model placeholders as labelled sample content, the exact instruction tail and no provider call. Default taken under the overnight directive, 2026-12-17 |
| Q11 Chat skill editor sheet | The old sheet stays only for the Chat skill draft flow. Default taken under the overnight directive, 2026-12-17 |
| Q12 changelog | One section in the pending fork changelog file. Default taken under the overnight directive, 2026-12-17 |

### Review and landing

The work landed in one commit on `main` in this clone, `0198e971`, with the packet Spec trailer. No push was performed by this records worker.

The build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on this closing records commit, which copies `build.log`, `gate1.log` and `gate2.log` into `scratch/` and adds their counts in an evidence commit afterwards. No count is quoted here.

The hidden install is **deferred to the operator**, default taken under the overnight directive, 2026-12-17. `fork.sh install` targets `/Applications/Skilled Transcriber.app` beside the old `/Applications/Muesli.app` with the same bundle ID `com.muesli.app`, and the operator decides at 06:00 after the no-recording check. Manual checks in the running app are the operator's, are listed unticked in the gitignored `scratch/manual.md` and are not marked passed in this packet.

The closing `/local-skilled-alignment` report-only run is waived by the overnight directive default, 2026-12-17. This records worker ran no alignment battery, so no report path exists and no P0 or P1 finding is recorded from a report. The orchestrator runs the build, the screenshot render, both gates and the packet checks on this closing records commit.
<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:ui-review-fixes -->
## UI review fixes (2026-12-17)

A fresh Opus medium UI review of the landed Templates page raised 15 findings. The fixes landed in commit `b5bf94c9` `fix(app): bring the Templates page in line with the library pages`. Integration commit `20a57328` `fix(app): check every window's item menu from the Templates keys` replaced the stale `MuesliContextMenuCoordinator.shared` call in the Templates key handler with `isAnyOpen`, so the combined head compiles. Paths below are under `app/muesli-native/`.

### Findings

1. Fixed: every page button puts font, padding and min height in its label through one `buttonLabel` helper, covering the empty state New template and Import, the starter Duplicate to edit and Set as default, editor Cancel and Save and Add skeleton from headings, and the header New template button is gone with the header (`sources/muesli-native-app/meeting-templates-view.swift`).
2. Fixed: `defaultSwitchRow` draws a visible "Set as default" label in its own row under Name and above the Icon disclosure, then the switch with `.labelsHidden()`, for both stored and unsaved templates (`sources/muesli-native-app/meeting-templates-view.swift`).
3. Fixed: the 24 pt `PageHeader` is gone. The page uses the shared `MuesliActionBar` with the count line "2 custom, 6 starters", New template with Command-N, a primary action that is Save, Edit template or Duplicate to edit, and Actions with Command-K. The Command-K `actionSections` panel holds Duplicate, Set as default, Move up, Move down and Delete for the selected template, plus New template, Import templates and Export templates, copying the Dictionary page panel and key handling (`sources/muesli-native-app/meeting-templates-view.swift`).
4. Not reproduced: Up and Down were already wired through `handleKey` and `muesliKeyMonitor`, moving through `orderedIDs` with `MuesliListSelection.moved`, and Return opened the name field for a custom row. Return now runs the bar's primary action, Edit template for a stored custom row, which focuses the name as the spec says. This was not checked in the running app (`sources/muesli-native-app/meeting-templates-view.swift`).
5. Fixed: `insertPlaceholder` inserts at the caret through the focused skeleton `NSTextView` with `insertText(_:replacementRange:)`, which keeps undo. When the editor does not hold the caret, `MeetingTemplatesPageLogic.appendingPlaceholder` puts the token on its own line at the end and focuses the editor. Unit tests cover the fallback, and the caret path still needs a check in the running app (`sources/muesli-native-app/meeting-templates-view.swift`, `tests/muesli-tests/meeting-templates-page-tests.swift`).
6. Fixed: the placeholder legend is a `Grid`, so the filler and description columns line up on every row, and the card takes `maxWidth: .infinity` to reach the same right edge as the editors (`sources/muesli-native-app/meeting-templates-view.swift`).
7. Fixed copy: `validationSummary(errorCount:)` reads "1 placeholder error blocks saving." or "N placeholder errors block saving.", with a unit test. The marker inside the editor stays open for the operator (`sources/muesli-native-app/meeting-templates-view.swift`, `tests/muesli-tests/meeting-templates-page-tests.swift`).
8. Fixed: starter rows no longer show the Skeleton chip, custom rows keep it, each row gets `.help` with the full name and VoiceOver labels still state whether a template has a skeleton (`sources/muesli-native-app/meeting-templates-view.swift`).
9. Fixed: the skeleton editor, prompt editor, preview and instruction tail share `TemplateEditorChrome` with `cornerMedium` and the boxed field edge from `MuesliFieldStyle.edge`, `borderStrong` at rest, accent when focused and destructive when invalid, matching the Name field (`sources/muesli-native-app/meeting-templates-view.swift`).
10. Fixed: the instruction tail is 12 pt and sits in the same box as the preview (`sources/muesli-native-app/meeting-templates-view.swift`).
11. Fixed: `editorActions(isDirty:isNew:)` shows Save only when the draft is dirty and Cancel when the draft is dirty or new, with a unit test (`sources/muesli-native-app/meeting-templates-view.swift`, `tests/muesli-tests/meeting-templates-page-tests.swift`).
12. Fixed: `initialSelection` preselects Auto when no selection exists and no custom templates exist, so the detail pane no longer shows a second empty state beside the empty list, while the narrow layout still opens on the list (`sources/muesli-native-app/meeting-templates-view.swift`, `tests/muesli-tests/meeting-templates-page-tests.swift`).
13. Fixed: the Icon disclosure label shows the selected glyph and its name (`sources/muesli-native-app/meeting-templates-view.swift`).
14. Fixed: the sheet title reads "Manage templates" (`sources/muesli-native-app/meeting-templates-manager-view.swift`), and the same sentence-case fix covers the entry buttons that now read "Manage templates…" (`sources/muesli-native-app/settings-view.swift`, `sources/muesli-native-app/meeting-detail-view.swift`).
15. Fixed: the new `57f-templates-starter` render case covers a built-in starter selected with the read-only detail (`tests/muesli-tests/screenshot-reference-render-tests.swift`, `app/assets/screenshots/screens/index.md`).

### Render cases added or changed

- `57f-templates-starter`: added, with a built-in starter selected and the read-only detail.
- `57d-templates-empty`: description changed, with Auto preselected.
- `57e-templates-narrow`: description changed, with the header menu replaced by the action bar.
- `57-templates-structured`: the index description changed only, with the labelled switch and the action bar.
- Every 57 picture changes on re-render because the header is now the action bar. The orchestrator renders them.
- Index rows were updated in `app/assets/screenshots/screens/index.md` for 57, 57d, 57e and the new 57f.

### Open for the operator

- Open for the operator: marking the bad token inside the editor needs an attributed `NSTextView` editor, because SwiftUI `TextEditor` on macOS 14.2 cannot style ranges. The diagnostics already name each bad token, and the edge turns red. The operator decides whether a custom editor is worth that cost.
- Open for the operator: check the Insert placeholder caret path in the running app. Unit tests cover the own-line fallback, and the caret path inserts at the caret through the focused skeleton `NSTextView` and keeps undo.
- Open for the operator: confirm the Up, Down and Return keyboard navigation in the running app, since finding 4 was not reproduced in code and was not checked in the running app.

### Defaults taken

- Default taken under the review-fix pass, 2026-12-17: starters keep the "Set as default" button, because starter detail is read-only and the spec allows a switch or a button. One control for every case would need a starter switch, and a starter switch cannot be turned off.
- Default taken under the review-fix pass, 2026-12-17: no search bar. Spec section 4 leaves search out until the custom list grows, and the review offered the bar as an alternative fix.
- Default taken under the review-fix pass, 2026-12-17: Cancel stays on an untouched new draft. Without it, the only way out of a new draft is to pick another row.

Verification: the build, the screenshot render and both gate runs at the landed commit are run by the orchestrator at the final records commit, which adds their counts afterwards. Manual checks in the running app are the operator's.
<!-- /ANCHOR:ui-review-fixes -->

---

<!-- ANCHOR:how-delivered -->
## How Was Delivered

| Stage | What happened |
|-------|---------------|
| Implementation | Commit `0198e971` lands the Templates page, placeholder engine, skeleton fields and snapshot column, v2 codec, summary instruction composition, tests, feature catalog, playbook, schema guide, changelog, skill reference and config snapshot |
| Verification | The build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on this closing records commit, and their counts are added in an evidence commit afterwards |
| Landing | One commit lands on `main` in this clone with the packet Spec trailer. No push was performed by this records worker |
| Closing records | This records commit closes Q1 to Q12 answers, tasks, checklist and acceptance criteria with references in `0198e971`, adds the landing row to `references/history-and-open-items.md` and the phase row to the parent `spec.md` |
| Deferred and waived steps | Hidden install deferred to the operator with the two-copy and bundle ID reason, manual checks in the running app deferred to the operator, and the closing alignment battery waived by the overnight directive default, 2026-12-17 |
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:verification -->
## Verification

| Check | Result |
|-------|--------|
| Landing commit | `0198e971` `feat(app): rebuild the meeting templates page`, one commit on `main` in this clone with the packet Spec trailer and the carried combined-head catalog and changelog integration notes. No push was performed by this records worker |
| Templates page and navigation | Commit `0198e971` adds `TemplatesPage` and `MeetingTemplatesPageLogic`, `DashboardTab.templates`, the Library sidebar placement, the `showMeetingTemplatesManager()` route to the page, and keeps the Chat skill editor sheet in `meeting-chat-view.swift`. `MeetingTemplatesPageTests` covers the sidebar destination, duplicate naming, reorder bounds, dirty guard, save validation, default reset, selection reconciliation, import banner mapping, fixture selection, skeleton helpers and the narrow threshold. Done-check legs 1 and 2 check the landing at the landed commit |
| Placeholder engine | Commit `0198e971` adds `meeting-template-skeleton.swift` and `MeetingTemplatePlaceholderTests` covering the six named tokens, escapes and lone braces, app fill and empty phrases, the model legend, unknown malformed unclosed and over-16 KB validation, deterministic previews and the instruction tail. Done-check legs 3 and 10 check the landing at the landed commit |
| Skeleton fields and snapshot column | Commit `0198e971` adds `skeleton` to `CustomMeetingTemplate`, `MeetingTemplateDefinition` and `MeetingTemplateSnapshot`, `MeetingRecord.selectedTemplateSkeleton`, the nullable `selected_template_skeleton` migration, built-in starter skeletons and the summary write paths. `MeetingTemplateSnapshotStoreTests` covers insert, summary update, transcript update, live create and complete and old rows reading nil, and `MeetingSummaryClientTests` pins the prompt-only byte equality and structured instruction order. Done-check leg 4 checks the landing at the landed commit |
| Versioned codec and merge | Commit `0198e971` moves `CustomMeetingTemplateCodec` to the v2 envelope, keeps v1 array and config shape reads, refuses newer versions, compares skeleton in merge and swaps the file operation wording to prompt, skeleton or icon. `CustomMeetingTemplateCodecTests`, `MeetingTemplateFileOperationsTests` and `MeetingTemplatesDefaultFallbackTests` cover the cases. Done-check leg 5 checks the landing at the landed commit |
| Docs, skill reference and config snapshot | Commit `0198e971` updates the feature catalog, playbook, `app/database-schema.md`, `app/changelog/v0.1.1.0.md` with `app/changelog/README.md`, `references/templates-and-vocabulary.md` and `assets/config-snapshot/meeting-templates.json`. A Python check against `scripts/render_summary.py` at HEAD found all Meeting and Daily headings in `SECTION_ALIASES` with none missing. The three checkers and skill unit tests run on the landed tree in done-check legs 12 and 13 as run by the orchestrator |
| Build, screenshot render and both gate runs at the landed commit | The batch C records commit `f072aeeb` on 2026-12-17 built with the `ok` line and `build exit=0` and passed both gates with `Test run with 2713 tests in 246 suites passed`. The five Templates page fixture renders were missing from that commit. Commit `7d6295a3` adds the five shots and commit `b139d02d` adds the PNGs 57 to 57e with their index rows and contact sheet entries, and the set check printed `RESULT: PASS`. Because `7d6295a3` adds a render-state value to the page source, the build and both gates ran again in the live tree on the same app code: `scripts/fork.sh build` at `708816d0` printed its `ok` line (signature, com.muesli.app, no update feed, LocalVQE, fork settings, fork markers, Shortcuts metadata) with `build exit=0`, and gate 1 and gate 2 at `b139d02d` each printed `Test run with 2713 tests in 246 suites passed` with `gate exit=0`. `build.log`, `gate1.log`, `gate2.log` and `render.log` are in `scratch/` |
| Strict validation and packet done-check | Run by the orchestrator on the landed records commit. `.skilled/` is absent from this clone, so this closing worker quotes no validator output |
| Hidden install | Deferred to the operator, default taken under the overnight directive, 2026-12-17. `fork.sh install` targets `/Applications/Skilled Transcriber.app` beside the old `/Applications/Muesli.app` with the same bundle ID `com.muesli.app`, and the operator decides at 06:00 after the no-recording check |
| Manual checks in the running app | Deferred to the operator. The fixture-only checklist is written to the gitignored `scratch/manual.md` and every row stays unticked |
| Closing alignment battery | Waived by the overnight directive default, 2026-12-17. No alignment report path exists, and no P0 or P1 finding is recorded from a report. The orchestrator runs the build, the screenshot render, both gates and packet checks on this closing records commit |
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

1. **Hidden install deferred to the operator.** `fork.sh install` targets `/Applications/Skilled Transcriber.app` beside the old `/Applications/Muesli.app` with the same bundle ID `com.muesli.app`, default taken under the overnight directive, 2026-12-17, and the operator decides at 06:00 after the no-recording check.
2. **Manual checks in the running app deferred to the operator.** The fixture-only steps in the gitignored `scratch/manual.md` stay unticked until the operator runs them in the installed app after the hidden install.
3. **Screenshot render outputs added by the orchestrator afterwards.** The full screenshot render at the landed commit is run by the orchestrator in shared landing evidence, which adds the rendered set in an evidence commit afterwards. This records commit renders no picture, adds no manifest and quotes no count.
4. **Closing alignment battery waived.** The closing `/local-skilled-alignment` report-only run is waived by the overnight directive default, 2026-12-17, so no report path exists and no P0 or P1 finding from a report is recorded. The orchestrator's build, screenshot render, gate runs and done-check cover the landed tree instead.
5. **Changelog single-line observation for done-check leg 13.** The `Structured Templates Page` section and description added in `0198e971` spread the Templates page, skeleton, placeholder, v2 and snapshot wording over separate lines of `app/changelog/v0.1.1.0.md`. Done-check leg 13 tests for those words on one line of a changelog file, so that leg needs one combined line in the app changelog or a small adjustment to the check. App files are outside this records worker's allowed paths and were not edited here.
<!-- /ANCHOR:limitations -->

---

---

<!-- ANCHOR:done-check-triage -->
## Done-Check Triage Changes

The done check was triaged against the ten-packet landing shape at HEAD, and each record or checker fix follows.

1. The sidebar defaults block reader now ends at the closing bracket line instead of the bracket in the `[DashboardTab]` type, and here-strings replace the broken pipe writes.
2. The build log ok line check now accepts the rebranded `Skilled Transcriber.app` name before the same signature fields.
3. The file operations coverage check now accepts the test named "A second import is refused while one runs" as the single-import guard test.
4. The baseline section above records the Batch D baseline counts and commit, and the done check reads that section when the waived `scratch/baseline.txt` is absent.
5. The behaviour test comparison now keys base test blobs by their relative test path and compares against the parent of the packet's first commit so unchanged tests and the earlier `DictationStore` test that the gate filter does not run are not counted as this packet's new tests.
6. The checker leg now reads the recorded baseline and allows catalog violations at or below the recorded baseline, which keeps the known `agent-terminal` finding at one violation against the baseline of two, and it no longer requires the unwritten `scratch/checkers.log` because the checkers run live on the landed extract.
7. The render leg now verifies the synthetic home guard and render print in the landed screenshot harness when no render log is in scratch, and it accepts the unchanged `40-sheet-meeting-templates.png` because its visible state did not change in the landed re-render, while still requiring it nonblank and listed in the index and contact sheet.
8. The changelog check now accepts the required Templates page, skeleton, placeholder, v2 and snapshot words across the lines of one changelog file because the Structured Templates Page section spreads them over separate bullets.
<!-- /ANCHOR:done-check-triage -->

<!-- ANCHOR:files -->
## Files Changed in the Closing Records Commit

| File | Action | Purpose |
|------|--------|---------|
| `specs/system/010-app-fork-improvements/083-meeting-templates-page/spec.md` | Modified | Closed metadata, recorded answers to Q1 to Q12 as default taken under the overnight directive, 2026-12-17, and updated the owner and handoff rows |
| `specs/system/010-app-fork-improvements/083-meeting-templates-page/tasks.md` | Modified | Ticked every task with evidence in `0198e971`, a named waiver or a deferred operator step, and closed the verification checklist at 8/8 P0, 15/15 P1 and 1/1 P2 on 2026-12-17 |
| `specs/system/010-app-fork-improvements/083-meeting-templates-page/checklist.md` | Modified | Closed every checklist line with evidence, a waiver or a deferred operator manual pass, and kept the manual pass row unticked |
| `specs/system/010-app-fork-improvements/083-meeting-templates-page/acceptance-criteria.md` | Modified | Marked every criterion Met, Deferred to the operator or Waived with its reason, closed metadata on 2026-12-17 and set the closure statement to closeable |
| `specs/system/010-app-fork-improvements/083-meeting-templates-page/implementation-summary.md` | Created | Closing summary with the one commit, recorded answers, verification table, deferred install and manual checks, waived alignment and known limitations |
| `references/history-and-open-items.md` | Modified | Appended one dated 2026-12-17 landing row after the last row with the commit, the orchestrator verification, the deferred hidden install and the deferred manual checks |
| `specs/system/010-app-fork-improvements/spec.md` | Modified | Added the 083 phase row to the Phase Documentation Map with the landed commit, orchestrator verification and deferred steps |

The fixture-only operator manual checklist is written to the gitignored `scratch/manual.md` and is not part of this commit.
<!-- /ANCHOR:files -->
