---
title: "Implementation Summary"
description: "Models becomes decision 3A: one searchable list grouped by category with a status chip per row, the selected model in a detail pane, Return for its main action and every action in Command-K, handed back as a patch on 40385e5."
trigger_phrases:
  - "raycast models list implementation summary"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/056-raycast-models-list"
    last_updated_at: "2026-12-12T18:30:00Z"
    last_updated_by: "claude-opus"
    recent_action: "Models list and pane built, gates run twice, build and patch check done"
    next_safe_action: "Design review of the comparison images, then the coordinator lands the patch"
    blockers: []
    key_files:
      - "muesli-app/native/muesli-native/sources/muesli-native-app/models-list-layout.swift"
      - "muesli-app/native/muesli-native/sources/muesli-native-app/models-view.swift"
      - "muesli-app/native/muesli-native/sources/muesli-native-app/settings-section-list.swift"
    completion_pct: 95
    open_questions:
      - "Should Experimental move below Models in the section list, as the 3A sketch draws it?"
    answered_questions: []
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
| **Completed** | 2026-12-12, for the hand-back; review and landing are the coordinator's |
| **Level** | 2 |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:what-built -->
## What Was Built

### Phase 56: raycast-models-list

Models opens on a "Search models…" bar with an "All categories" scope chip, over one list of every model grouped as Dictation, Live meetings, Cleanup, Quill and, when the build has it, Cotypist. Experimental dictation models sit under "Dictation · Experimental" and installed models this macOS cannot run under "Unavailable on this Mac". Each row is 36 points: a 16 point glyph, the name, the size in gray and a status chip, Active in green with a dot, Update in blue, Download and Downloaded in gray, the percent while files arrive.

The 330 point pane shows the selected model: a 28 point glyph, the name and its category line, the description, size and state, the variant menu of the Parakeet, Whisper and Bodhan families, the language menus, the progress, an update notice in blue and the buttons, the main one in Mist, the rest bordered, Delete in coral. Delete and every update, the Nemotron 3.5 update included, ask first, with the alerts the page already had. In a window too narrow for both, the pane moves under a shorter list.

Return runs the selected model's main action, the first of Update, Set Active (or Use for Cleanup, Use for Quill, Use for Cotypist), Download and Pause; the action bar names it. Command Return sets the model active when Return updates it, Control X deletes after the alert and Command-K lists every action of the model, with "Choose variant…", "Show category…" and "Check for model updates". A right click on a row offers the same actions. Escape clears the search.

The Settings section list now has one "Models" row under the Models heading; it opens the page on the category it last showed. A Settings search result for a category or a tour step for a model selects that row, so the pane shows the card the step names.

### How the flows stay
The model cards keep their flow calls: they lose their headers and badges and take the list entry for the pane header and facts. The actions behind Return and Command-K call the same functions the card buttons call, and delete and update set the same confirmation state. Rows are built from the model library and `settingsModelAvailability`; nothing in a view body reads a model file (the Cotypist state reads its cached state as the card did before).

### Shortcuts
Return (main action), Command Return (set active), Control X (delete), Command-K (actions), Escape (clear search, back out of the panel). All pass the main-menu collision test. Command-J is left to the window, since Models has no chat composer.

### Shared files touched (additive)
`settings-section-list.swift` (an optional `SettingsPageSearch` built from the shared field, bar and scope chip; the Models group becomes one row), `scripts/fork.sh` (one suite at the end of `TEST_FILTERS`), the render harness (an invented model library through the availability scan, a first-selection environment value, five new shots), `design-system/styles/mapping.md` (Info Blue now also marks the Update chip). `ActivityListModel`, `MuesliActionPanel`, `MuesliActionBar`, `MuesliSelectionPlate`, `MuesliListSectionHeader` and `PeoplePaneFacts` are reused unchanged.
<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:how-delivered -->
## How It Was Delivered

See Verification below for every check and its output.
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:verification -->
## Verification

Built in the clone `~/muesli-recovery/056`, first at `40385e5`, then rebased onto `85782c0` and `d81a564` after the review, and handed back as `scratch/056.patch` with `scratch/056.patch.files.txt`.

| Check | Result |
|-------|--------|
| Gate 1 (`~/muesli-recovery/056-work/loop/r1-gate1.log`) | `Test run with 2106 tests in 195 suites passed after 52.658 seconds.` |
| Gate 2 (`loop/r1-gate2.log`) | `Test run with 2106 tests in 195 suites passed after 53.908 seconds.` |
| Gate verdict | Clean twice on the round 1 tree. The seed runs (`loop/gate1.log`, `gate2.log`) failed only in load flakes that passed alone |
| Delta | +7 tests and +1 suite against 2099 in 194 on `85782c0` (`ModelsListLayoutTests`) |
| Build (`build3.log`) | `ok    …/muesli-fork-recovery-056/stage/Muesli.app: signature, com.muesli.app, no update feed, LocalVQE, fork settings, fork markers, Shortcuts metadata`, `build exit=0` |
| Checkers | anchors 42 (same findings as `d81a564` after moving shifted anchors), playbook 0, convention 21 and 0 |
| Render (`render-r5.log`) | `wrote 117 pictures`; the 23 Settings and Models pictures copied |
| Changelog | `check_changelog_shape.py` passes both files of `muesli-app/changelog/` |
| Patch | `git apply --check` on a clean `d81a564` clone exits 0, and `git apply --cached --check` against nested main `d81a564` exits 0 (66 files) |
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

1. Neither full gate run was clean: both failed only in suites the brief names as load flakes (and two timing tests) that pass when run alone; the machine ran other designers' builds at the same time.
2. Remaining mockup differences are in `audit.md`: bar order, count in place of disk size, no key cap in the pane button, families as one row, section list order.
3. The live caption download's button now reads "Pause", like every other download; it paused before too.
<!-- /ANCHOR:limitations -->
