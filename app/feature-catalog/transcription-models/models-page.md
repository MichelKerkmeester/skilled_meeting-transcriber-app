---
title: "Models page"
description: "The Models screen lists every speech, meeting, cleanup, Quill and Cotypist model in one searchable list grouped by category, with a fixed status column and setting chips per row and the selected model's options and actions in a pane on the right."
trigger_phrases:
  - "models page"
  - "models screen"
  - "download a speech model"
  - "set active model"
  - "delete a model"
version: 1.0.1.0
---

# Models page

## 1. OVERVIEW

The Models screen lists every speech, meeting, cleanup, Quill and Cotypist model in one searchable list grouped by category, with a fixed status column and setting chips per row and the selected model's options and actions in a pane on the right.

It is the "Models" tab of the Settings page. A person opens it from that tab, from a "View cleanup models" or "Choose Model…" link, or from the sidebar's Settings row while a cleanup model has an update, to install a model, to compare installed models, or to change the model that dictation and meetings use.

---

## 2. HOW IT WORKS

### Search, categories and grouping

The Settings page's one search field, "Search settings and models…", filters the list, and a category menu stands above the list as a chip, "All categories" or one of the categories `ModelsCategory` defines: "Transcription", "Live meetings", "Cleanup", "Quill" and "Cotypist". With words in the field the matching models stay the list's own rows, with their buttons and selection, and the matching settings and shortcuts follow them in the same list. When no model matches and a setting or shortcut does, the settings results take the list's place. While a model is open in one column the category chip stands at the far end of the All models line. A section drawn on its own brings its own "Search models…" field. Category headings use the prominent shared heading form, with 14 point semibold primary ink and a hairline above every section but the first. Each heading and its hairline leave with the first row when the list is short. The list groups the rows by category, with the experimental dictation models under "Transcription · Experimental" and installed models this macOS cannot run under "Unavailable on this Mac". Cotypist appears when settingsModelAvailability reports it in the build, or when Cotypist is already the selected category so a direct link does not land on an empty list. A search keeps the rows whose name, company, description, size or category holds every word. The same download can show in two categories, as Gemma 4 does under Cleanup and Quill.

### The company on every row

Every row names the company that made the model, from one source, `ModelMaker`: the original maker, never the runtime and never who converted it, so a fine-tune names the company of its base. A list of 560 points or wider gives the company a column of its own before the size, and a narrower list sets it under the name. A company name is never cut. Model menus in Settings, the meeting model list, the chat and summary model lists and the menu bar's dictation list carry it on each model row's second line.

### Hosted Mistral models

The two Mistral models are listed as hosted models: Voxtral Small 3.1 with the dictation and meeting models, Voxtral Realtime 3.1 with the live meeting models. They have no size and no files, say "Sends audio to Mistral" under the name, and read "Not connected", "Connected", "Active" or "Off in Privacy mode". Their one main button is "Connect", which opens the Mistral connection in Settings, or "Use", which sets the model for final transcripts, or for live text with "Use for dictation" beside it. The first use asks in the pane before any audio leaves this Mac. They never count as downloaded.

### Rows, the status column, chips and the pane

Each row of a model on this Mac is one 36 point line at every width, 44 where the company stands under the name, taller where a row runs to three lines: the state as plain text in a column as wide as its widest word, then the model's glyph, its name, its Language and Precision values as chips after the name when the model exposes them, and its size in gray at the right edge. The size always stands whole. A scrolled list says More above. The chips step down to the first one and then to none, and only then does the name lose its end. A chip value longer than 110 points truncates. A narrow list takes a narrower state column, where a two word state takes two lines. The word that `ModelsListLogic.status` picks: "Active" in green, "Update" in blue (both with a green dot when the model is in use, and "Active, update available" in the pane), "Downloaded" and "Available" (a model macOS provides) in gray, "Not downloaded" in tertiary ink, the percent while files arrive, "Paused" in amber, "Failed" in coral, "Not supported" or "Unavailable". A family row names the variant in use, so the list always marks the active dictation model while the pane browses another variant. `ModelsRowChipResolver` decides which chips the row draws from the model's backend, variant and status. A chip shows the value and a chevron without a border, so it does not read as the category filter, and opens the app's own Menu panel with the current value checked: a Language chip writes the model's existing language setting through `setSettingFromUI`, a Bodhan Precision chip selects an on-disk variant from the same table the pane uses and asks before downloading a variant that is not on disk, a Bodhan Flex Output chip opens the output setting, a one-value setting draws its chip disabled with its value, an incompatible model draws its chips disabled with the reason, and a model with no setting draws no chip. A chip consumes its own click and never selects or opens the model. The row is one labelled accessibility element that names its status, name, company and size, and each chip is a reachable button read once with its setting name and value. The pane on the right shows the selected model: the glyph and name with the category line, the description, the size and state, the "Variant" menu of the Parakeet, Whisper and Bodhan families, the "Language" menus, the "Precision" menu on its own line under Language in the same 80 point label column, the download progress and an update notice. Every language menu uses the shared `TranscriberPopUpButton` language contract through `TranscriberSettingControl`, so Settings and Models draw the same `TranscriberLanguageMenuLogic` panel. It opens focused on the checked language, shows eight whole rows, indicates when more languages scroll and keeps focus inside until a choice or Escape. The Apple Speech System Language row reads "System" and the pane adds the full resolved language line with the built-in status and saved speech explanation. A recommended model repeats its Recommended badge in the row when the row is wide enough. The switching controls sit in the action group and "Delete" in coral sits in its own destructive group below them, each at rem(28) high including "Download". The download progress comes from `ModelsDownloadLogic`. The list row shows its percent, the pane shows the bar and transferred size, the disabled precision chip names when it unlocks, the language and output fields and row chips dim with "Settings unlock when the download finishes.", the Variant menu of a family stays enabled because it only browses, and Pause stays on Return. A cleanup model update notice comes from `ModelsUpdateNoticeLogic`, names the installed build as the alternative and says whether updating switches the active feature. The pane also shows a notice on the Nemotron 3.5 card when a newer build is available. Every delete and update asks first, with the shared confirmation naming the shared file, affected features and disk space for a shared Gemma download and the text "The downloaded model files will be removed from this Mac. You can download the model again later." for a plain delete. The shared-use card draws its uses and the removal block through `ModelsUseLogic` and `ModelsRemovalPolicy`. A general-purpose Gemma card also offers the Change Quill model pop-up, which lists another installed general-purpose model or the missing downloads and never offers the card's own file, while a cleanup-only card omits the pop-up. On a page too narrow for the pane, a row's caret or the Right arrow opens the details in the list's place under an "All models" row, and Left arrow or Escape goes back.

### The action bar, keyboard and availability scans

The action bar counts the listed models and the downloaded ones, reads a count such as "0 of 26 models" while a search or a category is on, and reads "Downloading 1 model" while files arrive. Return runs the selected model's main action, the first of update, set active, connect, download and pause it offers; the bar names it. Command Return sets the model active when Return updates it, Control X deletes after the confirmation and Command K, or Actions in the Settings header, opens every action ahead of the Settings page's own commands, with "Choose variant…", "Ask about meetings" (Command J), "Show category…" and "Check for model updates". The rows and the pane read the model library and `settingsModelAvailability`; nothing in the view reads model files. The availability is scanned at launch, when the Models section opens, when a Settings pane opens, and after every model file change the app makes itself. On a return to the app it is scanned again only when the Models section is showing or a known model folder moved since the last scan, and that check is one stat per folder off the main thread rather than a read of every model file, so a model downloaded or deleted from outside the app is still seen. A Settings search result or a tour step that names a category or a model selects its row.

### Idle release

Speech models leave memory after thirty minutes without use. The transcription coordinator counts every entry that loads, holds or uses a model, and after half an hour without one it asks whether the app is in the foreground, meaning a dictation, a meeting or another audio session is running. Only when the app is quiet and no use began meanwhile does it let go of the loaded speech engines, the cleanup engine, the voice detector and the speaker model. No file and no setting is touched, so the status column keeps reading "Active" or "Downloaded" for a downloaded model, never "Not downloaded". The first dictation after such a pause starts loading the moment its key goes down, the microphone starts at once and the text can follow a few seconds later. Every path loads its model again by itself: dictation, the live preview, a meeting with its live text, voice detection and speakers, the final pass, an import, Quill and Computer Use. The idle release lets go of the shared Gemma engines as well, unless the dictation or Quill preparation plan names Gemma or an entry outside the coordinator runs on a shared engine, and the recording gate then forgets the Gemma plans. A busy app at the end of the pause is asked again later with a growing wait, and a sleeping Mac counts the pause by the wall clock.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/models-view.swift` | Handler | line 31: ModelsView declares the Models screen, its list entries, actions and pane cards |
| `native/sources/native-app/models-list-layout.swift` | Shared | ModelsListLogic groups, searches and labels the rows; ModelsRowChipResolver picks the row chips; ModelsListRow draws the fixed status column, glyph, name, chips and size |
| `native/sources/native-app/app-state.swift` | Shared | line 66: ModelsCategory declares the category titles and their order |
| `native/sources/native-app/models.swift` | Shared | BackendOption holds the label, the size label, the description, the installed check and the compatibility check for each model |
| `native/sources/native-app/model-availability-folders.swift` | Shared | line 12: ModelAvailabilityFolders holds the known model folders and the cheap look at their modification dates |
| `native/sources/native-app/settings-page.swift` | Handler | line 1066: modelsSection draws ModelsView (line 1067) for the models tab that case .models (line 1044) routes to |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/design-system-molecule-tests.swift` | Automated test | Checks the prominent heading's bright pixels, type role, spacing and divider |
| `native/tests/transcriber-tests/models-tests.swift` | Automated test | Suite "BackendOption" checks that BackendOption.compatibleOptions keeps only the options the running macOS supports |
| `native/tests/transcriber-tests/models-list-layout-tests.swift` | Automated test | Suites "Models list layout", "Models row chip resolver", "Models list row layout", "Models row chip actions" and "Models list row accessibility" check the status chips, grouping, search, resolver chip rules, fixed status column, row order, chip click routing, Language readback and row accessibility labels |
| `native/tests/transcriber-tests/model-maker-tests.swift` | Automated test | Suites "Model maker" and "Models hosted rows" check that every model names a company, the menus carry it and the hosted rows have their categories, states and buttons |
| `native/tests/transcriber-tests/model-availability-return-tests.swift` | Automated test | Suites "Model availability on return" and "Model availability folders" count the scans over ten returns, with none when nothing moved, one after a changed folder and one when Models is open, and check the folder look and its change detection |

---

## 4. SOURCE METADATA

- Group: Transcription models
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `transcription-models/models-page.md`
- Origin: upstream

Related references:
- [model-downloads.md](model-downloads.md) - Transfers the files a card installs
- [med-asr-terms.md](med-asr-terms.md) - Asks for terms before the MedASR download starts
