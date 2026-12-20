---
title: "Models page"
description: "The Models screen lists every speech, meeting, cleanup, Quill and Cotypist model in one searchable list grouped by category, with a fixed status column and setting chips per row and the selected model's options and actions in a pane on the right."
trigger_phrases:
  - "models page"
  - "models screen"
  - "download a speech model"
  - "set active model"
  - "delete a model"
version: 1.0.0.0
---

# Models page

## 1. OVERVIEW

The Models screen lists every speech, meeting, cleanup, Quill and Cotypist model in one searchable list grouped by category, with a fixed status column and setting chips per row and the selected model's options and actions in a pane on the right.

It is the "Models" tab of the Settings page. A person opens it from that tab, from a "View cleanup models" or "Choose Model…" link, or from the sidebar's Settings row while a cleanup model has an update, to install a model, to compare installed models, or to change the model that dictation and meetings use.

---

## 2. HOW IT WORKS

The screen puts a "Search models…" field over the list, under the Settings page's section navigation, the shared `MuesliSearchBar` with its clear button and only a caret on focus, with a category menu as its scope chip, "All categories" or one of the categories `ModelsCategory` defines: "Dictation", "Live meetings", "Cleanup", "Quill" and "Cotypist". The list groups the rows by category, with the experimental dictation models under "Dictation · Experimental" and installed models this macOS cannot run under "Unavailable on this Mac". "Cotypist" appears only when `settingsModelAvailability` reports Cotypist in the build. A search keeps the rows whose name, description, size or category holds every word. The same download can show in two categories, as Gemma 4 does under Cleanup and Quill.

Each row is a 36 point line with its status pill in a fixed 100 point column before the glyph, then the model's glyph, its name, its Language and Precision values as chips after the name when the model exposes them, and its size in gray at the right edge. The name keeps its width first: on a narrow row the size steps aside, then the chips step down to the first one and then to none, and a chip value longer than 110 points truncates. The status chip that `ModelsListLogic.status` picks: "Active" in green, "Update" in blue (with the green dot when the model is in use, and "Active, update available" in the pane), "Downloaded" and "Available" (a model macOS provides) in gray, "Not downloaded" as plain tertiary text without a pill, the percent while files arrive, "Incompatible" or "Unavailable". A family row names the variant in use, so the list always marks the active dictation model while the pane browses another variant. `ModelsRowChipResolver` decides which chips the row draws from the model's backend, variant and status. A chip shows the value and a chevron without a border, so it does not read as the category filter, and opens a native menu with the current value checked: a Language chip writes the model's existing language setting through `setSettingFromUI`, a Bodhan Precision chip selects an on-disk variant from the same table the pane uses and asks before downloading a variant that is not on disk, a Bodhan Flex Output chip opens the output setting, a one-value setting draws its chip disabled with its value, an incompatible model draws its chips disabled with the reason, and a model with no setting draws no chip. A chip consumes its own click and never selects or opens the model. The row is one labelled accessibility element that names its status, name and size, and each chip is a reachable button read once with its setting name and value. The pane on the right shows the selected model: the glyph and name with the category line, the description, the size and state, the "Variant" menu of the Parakeet, Whisper and Bodhan families, the "Language" menus, the "Precision" menu on its own line under Language in the same 64 point label column, the download progress and an update notice. Every language menu uses the shared `MuesliPopUpButton` language contract through `MuesliSettingControl`, so Settings and Models draw the same `MuesliLanguageMenuLogic` panel. It opens focused on the checked language, shows eight whole rows, indicates when more languages scroll and keeps focus inside until a choice or Escape. The Apple Speech System Language row reads "System" and the pane adds the full resolved language line with the built-in status and saved speech explanation. A recommended model repeats its Recommended badge in the row when the row is wide enough. The switching controls sit in the action group and "Delete" in coral sits in its own destructive group below them, each at rem(28) high including "Download". The download progress comes from `ModelsDownloadLogic`. The list row shows its percent, the pane shows the bar and transferred size, the disabled precision chip names when it unlocks, and Pause stays on Return. A cleanup model update notice comes from `ModelsUpdateNoticeLogic`, names the installed build as the alternative and says whether updating switches the active feature. The pane also shows a notice on the Nemotron 3.5 card when a newer build is available. Every delete and update asks first, with the shared confirmation naming the shared file, affected features and disk space for a shared Gemma download and the text "The downloaded model files will be removed from this Mac. You can download the model again later." for a plain delete. The shared-use card draws its uses and the removal block through `ModelsUseLogic` and `ModelsRemovalPolicy`. A general-purpose Gemma card also offers the Change Quill model pop-up, which lists another installed general-purpose model or the missing downloads and never offers the card's own file, while a cleanup-only card omits the pop-up. In a narrow window the pane moves under a shorter list.

The action bar counts the listed models and the downloaded ones, and reads "Downloading 1 model" while files arrive. Return runs the selected model's main action, the first of update, set active, download and pause it offers; the bar names it. Command Return sets the model active when Return updates it, Control X deletes after the confirmation and Command K opens every action, with "Choose variant…", "Show category…" and "Check for model updates". The rows and the pane read the model library and `settingsModelAvailability`; nothing in the view reads model files. A Settings search result or a tour step that names a category or a model selects its row.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `muesli-native/sources/muesli-native-app/models-view.swift` | Handler | line 31: ModelsView declares the Models screen, its list entries, actions and pane cards |
| `muesli-native/sources/muesli-native-app/models-list-layout.swift` | Shared | ModelsListLogic groups, searches and labels the rows; ModelsRowChipResolver picks the row chips; ModelsListRow draws the fixed status column, glyph, name, chips and size |
| `muesli-native/sources/muesli-native-app/app-state.swift` | Shared | line 66: ModelsCategory declares the category titles and their order |
| `muesli-native/sources/muesli-native-app/models.swift` | Shared | BackendOption holds the label, the size label, the description, the installed check and the compatibility check for each model |
| `muesli-native/sources/muesli-native-app/dashboard-root-view.swift` | Handler | Shows ModelsView for the models tab |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `muesli-native/tests/muesli-tests/models-tests.swift` | Automated test | Suite "BackendOption" checks that BackendOption.compatibleOptions keeps only the options the running macOS supports |
| `muesli-native/tests/muesli-tests/models-list-layout-tests.swift` | Automated test | Suites "Models list layout", "Models row chip resolver", "Models list row layout", "Models row chip actions" and "Models list row accessibility" check the status chips, grouping, search, resolver chip rules, fixed status column, row order, chip click routing, Language readback and row accessibility labels |

---

## 4. SOURCE METADATA

- Group: Transcription models
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `transcription-models/models-page.md`
- Origin: upstream

Related references:
- [model-downloads.md](model-downloads.md) - Transfers the files a card installs
- [med-asr-terms.md](med-asr-terms.md) - Asks for terms before the MedASR download starts
