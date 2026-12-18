---
title: "Design review: Phase 56: raycast-models-list"
description: "The Opus high review of the Models list: one must-fix on the unconfirmed Nemotron update, eight should-fix items, the claims it could not confirm, and the fixB resolution at HEAD."
trigger_phrases:
  - "raycast models list review"
importance_tier: "normal"
contextType: "general"
---
# Design review: Phase 56, raycast-models-list

Reviewer: Opus, read only. Inputs: the hand-off patch (base 40385e5), the applied tree in the hand-off clone, the comparison images in the hand-off work folder outside this repository, decision 3A (section 3 of `specs/system/context/screenshots/decision-pages/next-wave-decisions/index.html`), `muesli-app/design-system/styles/raycast/DESIGN.md`, `styles/mapping.md` and `muesli-app/AGENTS.md`. Nothing was built, run, tested or launched. Line numbers point at the applied tree under `muesli-app/native/muesli-native/sources/muesli-native-app/` at review time.

## Verdict

**Changes requested: one must-fix. Resolved at HEAD in the fixB lane on 2026-12-18.** The list, the pane, the chips, the bar, Command-K, the narrow layout and the single Models row follow 3A closely, and the Finite Settings contract holds. One flow got less safe. Return, a double-click and Command-K can now start the Nemotron 3.5 update. That update deletes the installed model before it downloads the new build, and no confirmation runs first. The docs say every update asks first, which is not true for this model.

## Resolution at HEAD

The must-fix is fixed at HEAD. `app/muesli-native/sources/muesli-native-app/models-view.swift:925-955` routes the Nemotron update action through `nemotronToUpdate`, the alert at `:1119-1136` confirms before `updateNemotron35`, and the pane's Update button at `:1789` sets the same state. The review's should-fix items are in the landed tree: family rows name the active variant, Apple Speech reads Available, the Nemotron notice uses `ModelsUpdateNotice` with a single filled action, Info Blue is recorded in both ledgers, the minimum renders were retired by 093 and the pause wording and narrow truncation were settled in the landed tree. Packet 071 restated the row into the fixed 100 point status column before the glyph with setting chips after the name. Packet 093 moved Models into the separate Settings window as a toolbar tab and retired the narrow and minimum Models shots 31d and 31f. The original gate conflict in `tasks.md` and `acceptance-criteria.md` was superseded by the fixB lane build and two clean gates at head `c2dbdb47`. The two operator items that remain, the manual and VoiceOver pass in a signed build and whether the external 3A comparison images stay, are listed in `implementation-summary.md`. This review record stays as the original read-only review.

## Must-fix

1. **The Nemotron 3.5 update runs on Return with no confirmation, and it deletes the installed files first.**
   - Where: `models-view.swift:862-864`. `backendActions` adds an `update` action that calls `updateNemotron35(option)` directly. `primaryAction` at `:734-741` puts `update` first, so Return, the row double-click (`:351`, `onActivate`) and the panel all reach it. `updateNemotron35` (`:2333` onward) unloads the transcriber, deletes the files and then downloads.
   - Why it matters: the pane button did this before, but it took a deliberate click on a card. Now it is the default key on a list row. That includes the first search result when Return is pressed from the search field. If the user is offline or the download fails, they lose a working dictation model with one key.
   - The docs make the opposite claim: `feature-catalog/transcription-models/models-page.md:27` ("Every delete and update asks first"), the risk row in `spec.md` ("nothing deletes without the alert") and `implementation-summary.md` ("Delete and Update ask first").
   - Fix: add `@State private var nemotronToUpdate: BackendOption?` and an alert in `dialogs(_:)` beside the cleanup update alert. Example text: "Update Nemotron 3.5? The installed files are removed first, then the new build downloads. Dictation with this model is unavailable until it finishes." Set that state from the action (`:862-864`), retitle the action "Update…", and point the pane's `Update` button (`:1921`) at the same state. The pane, Return, double-click and Command-K then share one confirmation, as the cleanup update already does.

## Should-fix

1. **A family row's chip follows the variant being browsed, not the model in use.** `listEntries` builds the Parakeet, Whisper and Bodhan rows from `selectedParakeetModel` and the other browse states (`:581`, `:586`, the Bodhan loop), so `isActive` is true only when the browsed variant is the active one. The playbook shows the effect in step 4: choosing Parakeet v3 in the pane turns the row from Active to Download. The list then has no Active dictation row, even though one is in use.
   - Fix: derive the family row's chip from the family (Active when `appState.selectedBackend` is any variant of it), and leave the browsed variant to the pane's facts. Or reset the browse selection to the active variant when the row loses selection.
2. **The row and the pane disagree for system-managed models.** Apple Speech shows "System managed" in the size column with a "Downloaded" chip. The pane says "Available" (`:522`, `downloadedLabel: "Available"`). Downloaded is wrong for a model macOS provides.
   - Fix: in `backendStatus`, or where the entry is built, map `option.isSystemManaged` plus downloaded to a chip reading "Available" in the gray ink. A new `ModelsListStatus.available` case is enough, and it must count as on this Mac in `isDownloaded`.
3. **The Nemotron update notice uses the old style.** `:1911-1924` still draws "A newer model build is available." in secondary text with a Mist icon and a filled Update button. The Set Active below it is also filled, so the pane shows two Mist buttons. The cleanup update uses `ModelsUpdateNotice` and makes Set Active secondary.
   - Fix: use `ModelsUpdateNotice`, and pass `prominent: false` to the Set Active button when an update is offered. This matches 3A, which has one filled primary.
4. **The color ledgers disagree on Info Blue.** The patch adds "the Update chip and update notice of the Models page" to Info Blue in `mapping.md` section 4. The Muesli extension table in `raycast/DESIGN.md:508` still gives Info Blue only "Agent activity on screen".
   - The blue chip itself is allowed. An available update is a status, AGENTS.md allows color for status, the rendered chip is text on the gray chip and the notice is an 8 percent tint with a 25 percent edge (inside the extension's "text, dots, thin edges, 15 percent tints" rule), and the operator approved "Update (blue)" in 3A.
   - Fix: extend the `DESIGN.md:508` role cell to match the ledger, so the two records agree.
5. **Truncation at the minimum window** (`31f`, `models-minimum.png`). The search placeholder reads "Searc…" between two chips. "Apple Speech" truncates to "App…" because the `fixedSize` size column ("System managed") wins over the title (`models-list-layout.swift:326-332`).
   - Fix: give the title `layoutPriority(1)` and let the size column truncate or hide under a width threshold. Or show "Built in" for system-managed models. When `isCompact`, shorten the scope chip label (for example, to the category name with no "All" prefix).
6. **The family pane repeats itself.** The Parakeet and Whisper panes show the size twice (the Size fact and the label beside the Variant menu) and two descriptions (the family subtitle and the variant description). Drop the size beside the picker, because the facts already follow the variant. Keep one paragraph: the variant description, or the subtitle only when no variant text exists.
7. **The moved em dash string.** `:1164` "Paused [em dash] select Download to resume" is a verbatim move, not new copy. The same string appears at `:2218`, `:2244`, `:2281` and in `model-library-state.swift:79`, and "Paused [em dash] select Update to resume" at `:2020`. Changing only the moved line would give the same pane two wordings.
   - Recommendation: fix the whole class in one change, all of them to "Paused: select Download to resume" (and "…Update…"). If `model-library-state.swift` must stay out of this packet's scope, file it as the immediate follow-up and record the deviation. It should not wait for a later pass.
8. **Out of scope, exposed by the new fixture:** every new shot shows the sidebar Models badge truncated to "↓ Up…" (`sidebar-view.swift:78-87`, `modelsUpdateCTA`). That is a pre-existing component, but these screenshots now publish it. Track it as a follow-up.

## Known choices, judged

- **One Models row in place of 049's five category rows:** accepted. It follows 3A ("frees five sidebar slots"). Settings search and tour steps still reach a category through `open(_:)` and `firstEntryID`. The fixed Settings order (General to Experimental, then Models) is kept, and leaving out the sketch's reordering is recorded.
- **Update chip in Info Blue:** accepted (see should-fix 4 for the ledger parity).
- **Return pauses while downloading:** accepted as a recorded deviation. 3A draws "Cancel ⌘." in the bar. I confirmed that Command-period is the Meeting menu's "Stop Recording" (`app-delegate.swift:326-331`), so it cannot be reused. Pause also resumes rather than discards (claimed, see unconfirmed). Nit: the left of the bar could read "Downloading 1 model" during a download, as 3A shows, in place of the count.
- **Moved em dash string:** see should-fix 7.

## Checked and holding

- **Fidelity to 3A:** confirmed from the images. Search bar with the "All categories" chip, 36 point rows with glyph, name, gray size and chip, category headings with "Dictation · Experimental" and "Unavailable on this Mac", a selected plate, a pane with glyph 28, title, category line, facts, notice and Mist, bordered and coral buttons, a percent chip plus a pane bar while downloading, and a bar with count, Return action, Set Active ⌘↵ and Actions ⌘K. The audit lists the remaining differences with reasons.
- **Every flow kept:** confirmed by reading. Download, pause, set active (backend, live backend, Use for Cleanup or Quill, Use for Cotypist), cleanup update with its alert, delete through `modelToDelete`, `postProcModelToDelete`, `showDeleteLiveCaptionModelConfirmation` and `cotypistModelToDelete`, and the unavailable-download delete. The variant menus are in the pane and in "Choose variant…", and the language menus (Parakeet, Whisper, Cohere, Bodhan, Qwen, Apple Speech, Nemotron) stay `MuesliSettingControl`. MedASR terms and Bodhan output are kept. Control X goes through the same confirmation state.
- **Keyboard and Command-K:** the keys are wired through `ActivityListModel.handle`, and the panel lists the model actions plus "Show category…" and "Check for model updates" (image `31e`). Escape clears the search through the shared handling.
- **Finite Settings:** confirmed by reading. `listEntries` reads `downloadedModels`, the download sets, `cleanupModelUpdates` and `settingsModelAvailability`. The Cotypist category gate uses `settingsModelAvailability.cotypistAvailable`. The `cotypist.state(of:)` disk fallback cannot fire because `modelStates` is seeded for every case. No new definition bypasses `muesli-settings-definitions.swift`, and the variant menu is transient view state.
- **Narrow windows:** `31d` puts the pane under a 45 percent list, and the minimum window moves the sections into a menu (truncation in should-fix 5).
- **Fixtures only:** the harness seeds an invented library through `settingsAvailabilityScan`, runs no network check and restores the default scan closure on reset.

## Unconfirmed claims

- **Gate:** "the gate passes twice" (REQ-003) is not met as written. Both full runs failed, with 14 and 8 issues. The author calls them load flakes that pass alone. I did not rerun them.
- **Other checks I did not run:** the build `ok` line, `git apply --check`, the checker counts and the menu collision test for `ModelsShortcuts`. I read the test but did not run it.
- **Resume after pause:** that a paused live caption download resumes on the next Download, rather than restarting.
- **Bundle logos:** how they look in the app. The renders show initials only. `ModelsGlyph` draws a bundle logo on a white tile, and a column of white tiles on the dark list may read louder than 3A's gray chips. Check this in a real build.
- **Fixture reset:** the reset leaves `cleanupCatalogCheckedAt` set and restores `latestCleanupReleases` to `bundledLatest`. Whether that matches the value at start was not checked.
