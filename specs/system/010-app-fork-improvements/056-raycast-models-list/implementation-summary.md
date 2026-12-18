---
title: "Implementation Summary"
description: "Models became decision 3A: one searchable list grouped by category with a status chip per row, the selected model in a detail pane, Return for its main action and every action in Command-K. Closed in the fixB lane on 2026-12-18, with the row restated by 071, the Settings window and Models tab rebuilt by 093, the user guide and Models playbook aligned to HEAD, the dead compact-search fields removed and the records reconciled."
trigger_phrases:
  - "raycast models list implementation summary"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/056-raycast-models-list"
    last_updated_at: "2026-12-18T22:55:00Z"
    last_updated_by: "worker"
    recent_action: "Closed 056 in fixB: guide and playbook aligned, dead search fields removed, gates clean"
    next_safe_action: "Operator runs the Models manual and VoiceOver pass in a signed build"
    blockers: []
    key_files:
      - "app/muesli-native/sources/muesli-native-app/models-list-layout.swift"
      - "app/muesli-native/sources/muesli-native-app/models-view.swift"
      - "app/muesli-native/sources/muesli-native-app/settings-section-list.swift"
      - "references/user-guide.md"
      - "app/manual-testing-playbook/transcription-models/models-page.md"
    completion_pct: 95
    open_questions: []
    answered_questions:
      - "The 093 Settings window keeps the fixed tab order General, Dictation, Meetings, Appearance, Experimental, Models, Shortcuts, About, so Experimental does not move below Models"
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
| **Spec Folder** | 056-raycast-models-list |
| **Completed** | 2026-12-18 |
| **Level** | 2 |
| **Status** | Closed in the fixB lane on 2026-12-18, manual checks in the running app deferred to the operator |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:what-built -->
## What Was Built

### Phase 56: raycast-models-list

Models opens on a "Search models…" bar with an "All categories" scope chip, over one list of every model grouped as Dictation, Live meetings, Cleanup, Quill and, when the build has it, Cotypist. Experimental dictation models sit under "Dictation · Experimental" and installed models this macOS cannot run under "Unavailable on this Mac". The row at HEAD is 36 points: the status pill in a fixed 100 point column before the glyph, then the 16 point glyph, the name, the Language, Precision and Output setting chips after the name where the model exposes them, and the size at the trailing edge. Statuses read Active in green with a dot, Update in blue, Downloaded and Available in gray, Not downloaded as plain tertiary text, Incompatible or Unavailable, and the percent while files arrive. Packet 071 restated the row from the original handoff's glyph, name, size and trailing status chip.

The 330 point pane shows the selected model: a 28 point glyph, the name and its category line, the description, size and state, the variant menu of the Parakeet, Whisper and Bodhan families, the language and foreground Precision menus, the progress, an update notice in blue and the buttons, the main one in Mist, the rest bordered, Delete in coral. Delete and every update, the Nemotron 3.5 update included, ask first, with the alerts the page already had. In a window too narrow for both, the pane moves under a shorter list.

Return runs the selected model's main action, the first of Update, Set Active (or Use for Cleanup, Use for Quill, Use for Cotypist), Download and Pause; the action bar names it. Command Return sets the model active when Return updates it, Control X deletes after the alert and Command-K lists every action of the model, with "Choose variant…", "Show category…" and "Check for model updates". A right click on a row offers the same actions. Escape clears the search.

The original 056 handoff put one "Models" row under the Models heading of the Settings section list, opening the page on the category it last showed. Packet 093 replaced that section list with the separate 940 by 640 Settings window, whose toolbar holds the Models tab beside General, Dictation, Meetings, Appearance, Experimental, Shortcuts and About. A Settings search result for a category or a tour step for a model still selects the right row, so the pane shows the card the step names. Packet 093 retired the narrow and minimum Models renders 31d and 31f.

### How the flows stay
The model cards keep their flow calls: they lose their headers and badges and take the list entry for the pane header and facts. The actions behind Return and Command-K call the same functions the card buttons call, and delete and update set the same confirmation state. Rows are built from the model library and `settingsModelAvailability`; nothing in a view body reads a model file (the Cotypist state reads its cached state as the card did before).

### Shortcuts
Return (main action), Command Return (set active), Control X (delete), Command-K (actions), Escape (clear search, back out of the panel). All pass the main-menu collision test. Command-J is left to the window, since Models has no chat composer.

### Shared files touched (additive)
`settings-section-list.swift` (an optional `SettingsPageSearch` built from the shared field, bar and scope chip), `scripts/fork.sh` (one suite at the end of `TEST_FILTERS`), the render harness (an invented model library through the availability scan, a first-selection environment value, five new shots), `design-system/styles/mapping.md` (Info Blue now also marks the Update chip). `ActivityListModel`, `MuesliActionPanel`, `MuesliActionBar`, `MuesliSelectionPlate`, `MuesliListSectionHeader` and `PeoplePaneFacts` are reused unchanged.

### fixB closure
The fixB lane updated `references/user-guide.md:65` and `app/manual-testing-playbook/transcription-models/models-page.md:34-67` to the HEAD row and navigation. The row leads with its state in a fixed status column, reads Not downloaded where the model is absent and shows Language, Precision and Output chips after the name. Models opens as the Models tab of the Settings window, and Precision sits on its own line under Language in the pane. The lane also removed the dead `compactPlaceholder` and `compactScope` fields from `SettingsPageSearch` (`app/muesli-native/sources/muesli-native-app/settings-section-list.swift:357-364`) and the compact scope branch from `ModelsView` (`app/muesli-native/sources/muesli-native-app/models-view.swift:158-166,298-315`). The guide, playbook, catalog and package record counts agree at HEAD.
<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:how-delivered -->
## How It Was Delivered

The original 056 work was built in the hand-off clone, first at `40385e5`, then rebased onto `85782c0` and `d81a564` after its review. The fixB lane closed the packet at HEAD and recorded the clean verification runs below.
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:verification -->
## Verification

Closed in the fixB lane at head `c2dbdb473d9f95625592bd9db72756f19fa15eaf`, whose `app/` source and tests match the final lane head. The original hand-off records conflicted: `tasks.md` and `acceptance-criteria.md` quoted two clean gates at 2106 tests in 195 suites, while the earlier summary and review said neither full run was clean. The fixB lane supersedes them with the clean runs below.

| Check | Result |
|-------|--------|
| Build | `MUESLI_FORK_CACHE=$HOME/Library/Caches/muesli-fork-fixB bash scripts/fork.sh build` printed `ok    /Users/michelkerkmeester/Library/Caches/muesli-fork-fixB/stage/Skilled Transcriber.app: signature, com.muesli.app, no update feed, LocalVQE, fork settings, fork markers, Shortcuts metadata` and `build exit=0` |
| Gate 1 | `Test run with 3179 tests in 290 suites passed after 50.936 seconds.` and `gate exit=0 seconds=172` |
| Gate 2 | `Test run with 3179 tests in 290 suites passed after 54.807 seconds.` and `gate exit=0 seconds=840` |
| Checkers | Catalog anchors 147 before and 147 after (the clone's parent carries that baseline and this lane added no finding), playbook `violations=0`, convention `violations=55` before and after, README images `RESULT: PASS` with `stale=0` |
| Render | Full 219-picture render at HEAD wrote 219 pictures with 2 unrelated right-click fixture issues. Four pictures changed by this lane's 053 work were copied in `app/assets/screenshots/screens/dark/`: `29-settings-appearance.png`, `29-settings-appearance-full.png`, `36-onboarding-welcome.png` and `51-recording-indicator-styles.png`. `check_set.py` run with plain python3 printed `pngs=219 linked=219 missing_links=0 unlinked=0`, `contact_sheet_images=219 contact_sheet_missing=0`, `blank=0`, `RESULT: PASS` |
| Validator | `bash .../system-spec-kit/runtime/cli/spec/validate.sh specs/system/010-app-fork-improvements/056-raycast-models-list --strict` prints `RESULT: PASSED` |
| Original handoff | Handed back as `scratch/056.patch` on `d81a564` with its earlier logs outside this repository. Its render wrote 117 pictures and its patch check passed on the hand-off clone |
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:decisions -->
## Key Decisions

| Decision | Why |
|----------|-----|
| Keep the model cards and move them into the pane | Every download, pause, update, delete and variant flow lives in those cards; rebuilding them risks a flow, so only their header and buttons changed |
| One Models row in the section list | Decision 3A frees the five category rows; a Settings search for a category still opens that category's first model |
| Families as one row with the variant menu in the pane | The brief puts variant options in the pane, and the active variant is the one the row reports |
| Pane under the list in a narrow window rather than hidden | The pane carries the variant and language menus, which have no other home |
| Return is Pause while downloading, not Command-period | Command-period is the Meeting menu's Stop, and the transfer resumes rather than restarts |
| A count of downloaded models on the bar, not disk size | Disk size would need a disk read the view may not make |
| A model in use with an update shows the Update chip with the Active dot, and the pane reads "Active, update available" | Update is the pressing state, but the list must still mark the model that runs |
| The Nemotron alert's Update has the destructive role | A second Return lands on Cancel, so an update that deletes files first cannot be confirmed by accident |
| Family rows name the variant in use, the pane the variant browsed | The list always marks the active dictation model while the variant menu can still preview another |
| Pane buttons keep one-line labels and wrap as a row | A long label such as "Use Legacy for Cleanup" broke inside its pill in the 330 point pane |
| The sidebar Update badge keeps its ideal width | It is a shared sidebar component, touched because the Models fixture now publishes it in every Models shot |
<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

1. The original hand-off gate runs were not clean and their counts contradicted the packet records. The fixB lane resolved that with two clean gates at HEAD.
2. Remaining mockup differences are in `audit.md`: bar order, count in place of disk size, no key cap in the pane button, families as one row, and the Settings window tab order in place of the sketch's section list order.
3. The live caption download's button reads "Pause", like every other download. It paused before too.
4. No push and no install were performed in this lane.
<!-- /ANCHOR:limitations -->

## Operator Items

- Manual and VoiceOver pass of the Models page in a signed build: chip hit targets and reading, pane dialogs, real bundle logos on the dark list, and whether pausing the live-caption download then pressing Download resumes rather than restarts. Not done in this lane.
- Confirm whether the 3A comparison images under `~/muesli-recovery/056-work/sbs/` still exist or the comparison record is still wanted. They sit outside this repository and were not checked by this lane.
