<div align="center">

# Skilled Transcriber - Private Meeting Notes and Dictation for macOS

**Private meeting transcription and dictation for your Mac.**

[![License](https://img.shields.io/github/license/MichelKerkmeester/skilled_meeting-transcriber-app?style=for-the-badge&color=7bd88f&labelColor=222222)](LICENSE)
[![Platform](https://img.shields.io/badge/platform-macOS%2014.2%2B-555555?style=for-the-badge&logo=apple)](https://www.apple.com/macos/)
[![Swift](https://img.shields.io/badge/Swift-6.3-f05138?style=for-the-badge&logo=swift&logoColor=white)](https://www.swift.org)
[![On-device](https://img.shields.io/badge/on--device-by%20default-5ad4e6?style=for-the-badge&labelColor=222222)](#3-privacy-and-on-device-processing)

<a href="https://www.buymeacoffee.com/michelkerkmeester"><img src="https://raw.githubusercontent.com/MichelKerkmeester/skilled-agent-harness_spec-driven-loops/main/.github/buy-me-a-coffee.png" alt="Buy me a coffee" width="184" /></a>

**[Overview](#1-overview)** · **[What it does](#2-what-it-does)** · **[Privacy](#3-privacy-and-on-device-processing)** · **[Skill and CLI](#4-agent-skill-and-cli)** · **[Install](#5-install-and-quick-start)** · **[How it works](#6-how-it-works)** · **[Shortcuts](#7-shortcuts)** · **[FAQ](#8-faq)**

</div>

&nbsp;

## 1. OVERVIEW

Skilled Transcriber is a native macOS app that records your meetings, transcribes them on your Mac and turns them into notes. It also turns speech into text in any text field, so dictation works beside your meetings. Speech recognition runs on your Mac by default.

The repository holds two halves of one workflow. The app keeps a local library of meetings, notes, transcripts, recordings and dictations. An agent skill in `sk-cli--skilled-transcriber/` reads that library through the bundled `transcriber-cli`, writes recaps and open action items, files new meetings by your rules and edits notes with a rollback.

Runs as a macOS app at `/Applications/Skilled Transcriber.app` and as a skill in Claude Code, OpenCode and Pi, or any agent CLI that reads `AGENTS.md`.

<p align="center">
  <img src="app/assets/screenshots/screens/dark/01-meetings-list.png" alt="Skilled Transcriber meetings browser with column 1, the Today band, day-grouped meeting rows with avatar stacks, the preview pane and the action bar" width="900" />
</p>
<p align="center"><sub>Every screenshot in this README is drawn from invented fixture data by the fixture-only screenshot library.</sub></p>

**What's inside**

- **On-device dictation** - hold a hotkey, double-tap for hands-free recording or use press to toggle, then paste text at your cursor.
- **Meeting recording** - capture your microphone and system audio with speaker labels and no bot in the call.
- **Meeting notes** - summaries, decisions, action items and a Markdown notes editor, with templates and re-summarization.
- **Transcript turns** - one row per turn with a time gutter and a speaker column, speaker chips you can click to name and a transcript find bar.
- **Meeting alerts** - a full screen notice before a calendar meeting starts, with join, transcribe and snooze, and a recording that can stop by itself when the call ends.
- **Ask Meetings** - chat with your notes and transcripts, attach meetings and open cited passages.
- **Writing help** - Quill rewrites selected text from a spoken instruction, and Cotypist suggests the next words while you type, with a model on this Mac.
- **Local models** - such as Parakeet, Nemotron, Whisper, Qwen3 ASR, SenseVoice, Cohere, Bodhan, Apple Speech, Phonon-2.5, MedASR, Gemma 4 E2B and E4B, Granite Speech 4.1 and Voxtral Mini, with optional hosted providers such as Mistral and OpenAI.
- **Insights** - period and lifetime totals, a daily activity chart, dictation streaks and breakdowns by app, model and meeting type, all counted from the library on this Mac.
- **Agent skill and CLI** - daily and weekly recaps, action items, filing rules, folder commands and safe notes edits.
- **Library tools** - search across everything, a dictionary of custom words you edit in place in a sortable table, People voice memory in the same kind of table, Shortcuts and Siri actions.

&nbsp;

## 2. WHAT IT DOES

### The meetings browser

The Meetings page is one keyboard-first browser. Column 1 lists All meetings, Unfiled and your folders, and a place opens as meeting rows grouped by day, or inside a folder by week and month. The browser offers Icons, List and Columns. Without a picked view it chooses Columns on a wide page and List on a narrow page. A picked view stays for that place. Icons shows folder tiles with a 56-day (eight-week) meeting timeline. One header row holds back, forward and the full path. Click a linked part to open the place it names or, where present, its caret to list the places inside that part. The Today band shows today's meetings and events as cards with the present time on a day line, and folds to one Up next line. Rows show who took part, and hovering a face opens a person card with Open in People, Meetings with the person and Rename speaker. Up and down move the selection, Return opens the meeting, and Command K lists every action.

### Meeting notes and summaries

A finished meeting opens on its notes: a summary, decisions, action items, a Markdown editor and a generated summary you can regenerate with another model or template. Notes and Transcript are tabs over the document, with the player above them when a recording exists.

<p align="center">
  <img src="app/assets/screenshots/screens/dark/04-meeting-notes.png" alt="A finished meeting on its notes with summary, decisions, action items and Notes and Transcript tabs" width="900" />
</p>

### Transcript turns

The transcript reads as one row per turn: a time on the left, the speaker chip in its own column and the message beside it. Click a Speaker 1 chip to pick or add the person, and every turn of that voice follows. The find bar above the transcript steps through matches.

<p align="center">
  <img src="app/assets/screenshots/screens/dark/05-meeting-transcript.png" alt="A meeting transcript drawn as one gutter row per turn with a time, a speaker chip and the message" width="900" />
</p>

### Live recording

Record a meeting as a Live meeting with the call and your microphone, or In person with only your microphone. Notes and the live transcript sit side by side in a wide window, and the live meeting keeps Stop on the page. Stop and discard, Option-Command-period, ends a recording you do not want without transcribing or summarizing it, after a sheet where Return cancels.

### Meeting alerts and call end

One minute before a calendar meeting starts, a notice can cover the whole screen with the title, the time, who is coming and a countdown. Join it, transcribe it, snooze it for a minute or press Escape. The lead time and the notice itself are choices in the Meetings settings. While a call records, the app watches the signals of that call. With **Stop recording when a meeting ends** on, a clear end stops the recording, at once with Undo or after a countdown. An unclear end only shows a notice and keeps recording.

### Templates

A template tells the summary which sections to write. The Templates page holds your own templates and six starters: Auto and five built-in templates. A template can be instructions alone or a page layout with placeholders such as the title, the attendees and the action items, with a preview beside it.

### Ask Meetings

Ask Meetings opens the separate chat window with Command J. The Ask button in the action bar opens the same chat as a floating composer in the lower corner of the page. Attach saved meetings with `@`, continue with follow-ups and open a cited passage to check the source in the meeting.

### Dictation and the notch

Dictation works anywhere: hold the hotkey, double-tap for hands-free recording or press to toggle. Dictations collect in one searchable list, Return copies the text and Command Return pastes it. During dictation and live meetings a recording indicator shows that recording is live: the classic floating capsule by default, with Minimal and the Notch style around the camera notch as options in Settings.

<p align="center">
  <img src="app/assets/screenshots/screens/dark/15-dictations.png" alt="The Dictations list with one-line dictations under the search field" width="900" />
</p>

### Models

Models opens on one searchable list grouped as Transcription, Live meetings, Cleanup, Quill and Cotypist. Rows show the maker when known and the model state. Local downloads show a size. The two hosted Mistral rows have no size or downloaded files, say Sends audio to Mistral and show connection state. The detail pane shows the controls applicable to the selected model, including Connect or Use for a hosted model. Choose Parakeet for English, multilingual models for other languages and local or hosted cleanup when you want it. One small control names the live and the final model of a meeting. You can change either before the meeting, while it runs, afterwards with Re-transcribe or as the default.

With your own Mistral key, the Voxtral 3.1 models can write dictation, live text and finished transcripts with speaker labels. They stay off until you choose one, and the first choice asks before any audio leaves your Mac. The live test with a real key is still open.

<p align="center">
  <img src="app/assets/screenshots/screens/dark/31-models-dictation.png" alt="The Models list with every model by category, their states and the model detail pane" width="900" />
</p>

### People and search

People is a sortable table of everyone with a stored voice, with each name, email, source, meeting count, last met and voice on its row. Names edit in place, Space plays a voice, the meetings fold out under a row and the voices nobody has named yet stay pinned on top. Global search with Command F looks across dictations, meetings, chats, commands, Quill and Cotypist entries and the People directory, with a scope menu, match counts and cited excerpts.

### Insights

Insights turns the library into figures that stay on this Mac. Pick a period from 7 days to All time for the totals of dictated and transcribed words, meetings and dictation pace, a Daily activity bar chart, a Dictation streaks calendar and breakdowns by app, speech model and meeting type. Drag a card by its grip to move it or hide it, and the Cards button brings back what you hid, with Undo and Reset layout. Save image writes a local aggregate PNG that names no meeting, person or template. A quiet period offers All time instead of empty cards.

### Sidebar, action panel and settings

Drag the Library, Capture and App sections of the sidebar into the order you want. Settings stays at the foot. A folder name that does not fit shows whole when you hover over it. Every list screen shares the same keyboard model. Command K opens a filterable action panel with every action and its key. Settings is a regular page in the main window with its own section navigation for General, Dictation, Meetings, Appearance, Experimental, Models, Shortcuts and About and one search over every setting and shortcut. Command-comma opens it on its last section.

&nbsp;

## 3. PRIVACY AND ON-DEVICE PROCESSING

Skilled Transcriber is local-first. On-device speech recognition is the default, no bot joins your call, and recordings and transcripts stay on your Mac.

Hosted providers are optional. If you choose a hosted transcription model, a hosted dictation provider, a hosted cleanup model or a hosted summary backend, the app sends the content needed for that task to the provider you selected. OpenAI, Mistral, Anthropic, a custom endpoint or your chosen local server each carry their own terms. The Privacy switch in the Meetings search row and its note describe what is stored.

Nothing syncs to a cloud account. The app sends no network analytics. The local word counts in Insights come from the database on this Mac.

&nbsp;

## 4. AGENT SKILL AND CLI

The skill sits in `sk-cli--skilled-transcriber/` at the repository root and loads in Claude Code, OpenCode and Pi, or any agent CLI that reads `AGENTS.md`. It teaches an agent how your library is laid out, which folders a meeting belongs in and which changes need the app closed or a dated backup first.

- **Your own local skill** - say "set up my local skill" and [the setup skill](sk-setup--skilled-transcriber/README.md) builds a private, git-ignored one with your colleagues, folders and meeting names.
- **Daily and weekly recaps** - built from meeting notes and transcripts instead of screen capture, decision-first, with owners and sources.
- **Open action items** - unticked items from app summaries and your written notes, grouped by owner.
- **Filing rules** - your ordered folder rules, applied in order, with a question when a meeting sits on the edge of a rule.
- **Folder commands** - `transcriber-cli folders` provides `list`, `create`, `rename`, `move`, `reorder` and `delete` (with `--confirm`). `transcriber-cli folders file` files one or more meetings. Writes support `--dry-run`, create dated backups and read back the result. Folder and meeting-folder writes may run while the app is open.
- **Safe notes edits** - one summary line changed through `transcriber-cli meetings update-notes`, while your written notes stay untouched.
- **Improvement workflows** - reading copies, speaker names only where the transcript proves them, model comparisons and batch re-summarization.

### Slash commands

Ask in your own words, or start a task with a command. They work in Claude Code when you open it in this folder. [Commands](commands/README.md) explains OpenCode and Pi.

| Command | What it does |
|---|---|
| [`/transcriber:doctor`](commands/transcriber/doctor.md) | Check the library, app, skills, local skill and commands |
| [`/transcriber:local-skill`](commands/transcriber/local-skill.md) | Build or check a private skill with your own names and folders |
| [`/transcriber:recap`](commands/transcriber/recap.md) | Daily or weekly recap |
| [`/transcriber:actions`](commands/transcriber/actions.md) | Open action items per owner |
| [`/transcriber:file`](commands/transcriber/file.md) | File new meetings by your rules |
| [`/transcriber:folders`](commands/transcriber/folders.md) | Review the folder structure |
| [`/transcriber:improve`](commands/transcriber/improve.md) | Check and fix one meeting |
| [`/transcriber:resummarize`](commands/transcriber/resummarize.md) | Regenerate many summaries |
| [`/transcriber:vocabulary`](commands/transcriber/vocabulary.md) | Find misheard words |
| [`/transcriber:share`](commands/transcriber/share.md) | Put a summary on the page you allowed |

### The CLI

The CLI binary is `transcriber-cli` inside the app bundle. It reads meetings, notes, transcripts, speakers, dictations, folders and the dictionary as JSON, changes folders, speaker names and the dictionary, and transcribes audio files with any installed model. Read the [Skill](sk-cli--skilled-transcriber/SKILL.md), the [User Guide](sk-cli--skilled-transcriber/references/user-guide.md), the [CLI capabilities](sk-cli--skilled-transcriber/references/cli-capabilities.md) and the [system map](sk-cli--skilled-transcriber/references/system-map.md) for the full contract.

```bash
export PATH="/Applications/Skilled Transcriber.app/Contents/MacOS:$PATH"
transcriber-cli info
transcriber-cli meetings list --limit 10
transcriber-cli meetings get 42
transcriber-cli folders list
```

&nbsp;

## 5. INSTALL AND QUICK START

### Requirements

| Need | Requirement |
| --- | --- |
| Mac | Apple Silicon, macOS 14.2 or later. Some models need macOS 15 or 26. |
| App build | Xcode 26.6 with Swift 6.3 on macOS 26, plus `xcodegen`, `cmake` and an Apple Development signing identity. Set `TRANSCRIBER_SIGN_IDENTITY` to choose another local signing identity. A fresh clone also downloads LocalVQE ref `134aa7fd73d6a61dcab24c4f0c70bc49a38c0494` and the Swift package dependencies. There is no ready-made download yet. |
| Agent skill | Claude Code, OpenCode, Pi or another agent CLI that reads `AGENTS.md`, plus `python3` and `sqlite3` from macOS. |

### Install the app

There is no published release yet, so you build the app yourself. Clone this repository and run the build from its root:

```bash
git clone https://github.com/MichelKerkmeester/skilled_meeting-transcriber-app.git
cd skilled_meeting-transcriber-app
bash scripts/app.sh build
bash scripts/app.sh install
```

`app.sh build` builds the app from `app/`, signs it to the staging folder and prints an `ok` line with the signature, bundle ID, LocalVQE runtime, maintenance settings, maintenance markers and Shortcuts metadata. `app.sh install` replaces `/Applications/Skilled Transcriber.app` after dated backups. Quit the app before installing. Then open it once, so onboarding can walk you through the permissions and the model downloads.

### Verify the install

From the repository root, check the app status and then the live library:

```bash
bash scripts/app.sh status
bash sk-cli--skilled-transcriber/scripts/status.sh
```

`app.sh status` prints the app tree, the installed version and any staged build. `sk-cli--skilled-transcriber/scripts/status.sh` prints one `ok` line per area and exits 0 when the library, recordings, folders, templates, hook and privacy settings look as expected. A `FAIL` line names the area that needs attention.

### First task

Open the repository folder in your agent CLI and ask for `daily recap`. The skill reads the library, groups the meetings by day and leads with what was decided. Ask `what's open for me` for the open action items, `file my new meetings` to apply your filing rules or `status` for a short library report.

&nbsp;

## 6. HOW IT WORKS

Three building blocks sit in one folder:

1. **Record and transcribe on the Mac.** The app captures your microphone and system audio, transcribes speech on-device by default and writes recordings, transcripts, notes and dictations to the library on disk.
2. **Keep the library on disk.** Meetings, folders, people, notes, transcripts and audio live in `~/Library/Application\ Support/Skilled\ Transcriber/`. The SQLite database and the recordings folder are the single source of truth.
3. **Let the skill read and file.** The skill calls the bundled `transcriber-cli` and a few Python helpers. Reads go through the CLI. Folder and speaker changes go through the CLI too, also while the app is open. Writes that the CLI does not support happen with the app closed, after a dated backup, and are read back before the agent reports them.

```text
 microphone and system audio
             │
             ▼
 ┌─────────────────────────────┐
 │ Skilled Transcriber app     │
 │ on-device speech, notes,    │
 │ chat, dictionary, People    │
 └─────────────────────────────┘
             │ writes
             ▼
 ┌─────────────────────────────┐        ┌─────────────────────────────┐
 │ Library on this Mac         │◀──────▶│ Agent skill in your CLI     │
 │ library database, recordings│  reads │ recaps, actions, filing     │
 └─────────────────────────────┘  writes│ folder changes, notes edits │
                                         └─────────────────────────────┘
```

The app is one Swift package (`app/native`) whose targets keep a one-way dependency direction. `app/ARCHITECTURE.md` describes the targets, the dictation and meeting flows and the build. The skill's references describe the library schema, the files and the rules for each change.

&nbsp;

## 7. SHORTCUTS

The app is built for the keyboard. Every list shares search, selection, Return for the main action and Command K for every other action. The complete table is in the Shortcuts section of the Settings page. The [user guide](sk-cli--skilled-transcriber/references/user-guide.md) explains common tasks.

| Keys | Action |
| --- | --- |
| Command K | Open the action panel for the selection |
| Command J | Open Ask Meetings chat |
| Command F | Find in the open meeting's transcript, search everything or find a setting on the Settings page |
| Command Shift F | Find words in the open chat in the chat window |
| Command 1 to Command 7 | Open a sidebar page, counted from the top of the sidebar |
| Command N | Start meeting from any page |
| Shift Command N | Add a word in Dictionary or create a template in Templates |
| Command R | Regenerate notes or rename a person |
| Command T | Change the meeting template or join the next meeting |
| Command E | Export a meeting or export the dictionary |
| Command Shift M | Move to folder, merge two people or mark the moment while recording |
| Command L | Switch between Live meeting and In person |
| Command Shift C | Copy the meeting summary |
| Option Command 1 | Show the meeting notes |
| Option Command 2 | Show the meeting transcript |
| Command Return | Send a chat message or paste a dictation to the front app |

&nbsp;

## 8. FAQ

### Is my meeting content sent anywhere?

No, not by default. Transcription and speech recognition run on your Mac, and the library stays in `~/Library/Application\ Support/Skilled\ Transcriber/`. If you choose a hosted provider for dictation, cleanup, Quill or summaries, the content needed for that task is sent to the provider you selected.

### Does it join calls with a bot?

No. Skilled Transcriber records your microphone and system audio on your Mac. No bot joins the meeting and no meeting platform account is needed.

### Do I need an API key?

No API key is needed for on-device dictation, local meeting transcription, dictionary features or the agent skill. Hosted summary and dictation providers are optional and need their own key or sign-in.

### What Mac does it need?

Skilled Transcriber runs on Apple Silicon with macOS 14.2 or later. Some models need macOS 15, and Apple Speech needs macOS 26. Detailed model requirements appear on the Models page and in the [user guide](sk-cli--skilled-transcriber/references/user-guide.md).

### Can I use the skill without the app?

The skill reads and files the library that Skilled Transcriber keeps on disk and calls the CLI bundled inside the app. Install the app first, then open the repository folder in Claude Code, OpenCode, Pi or another agent CLI.

### How do the README screenshots stay current?

Every local README screenshot comes from the tracked screenshot library under `app/assets/screenshots/screens/dark/`. The library is drawn from invented fixture data by `ScreenshotReferenceRenderTests`, and the README references the library files directly, so a new drawing updates the page without a copy step. These pictures are drawn again after every design round, the full library when a design version closes. `scripts/checks/check_readme_images.py` runs in the build check and CI and fails when a README image is missing, unlisted, moving or older than the newest UI commit.

### Where do my settings and backups live?

The app, its CLI and the skill share one folder at `~/Library/Application\ Support/Skilled\ Transcriber/`. Changes the skill makes take a dated backup first, and `sk-cli--skilled-transcriber/scripts/status.sh` reports whether the library, templates, hook and privacy settings look healthy.

&nbsp;

## 9. ROADMAP

Skilled Transcriber is in pre-release. The short public roadmap is in [ROADMAP.md](ROADMAP.md), with what is landing next and what stays out of scope. Release notes for the skill live in the [skill changelog](sk-cli--skilled-transcriber/changelog/), and the app's notes live in the [app changelog](app/changelog/).

&nbsp;

## 10. CREDITS

Based on work by Pranav Hari, MIT. See [LICENSE](LICENSE), [NOTICE](NOTICE) and [THIRD-PARTY-NOTICES](THIRD-PARTY-NOTICES).

Skilled Transcriber is a fork of an open-source project by Pranav Hari, used under its MIT license. The app bundles and credits these third-party projects:

- [FluidAudio](https://github.com/FluidInference/FluidAudio) by FluidInference: CoreML speech models and the vendored Qwen3 ASR code under Apache-2.0.
- [AI Elements Swift](https://github.com/MichelKerkmeester/skilled_meeting-transcriber-app): an independent SwiftUI adaptation of Vercel AI Elements concepts under Apache-2.0, with Phosphor icons under the MIT license.
- [Hugging Face Transformers](https://github.com/huggingface/swift-transformers) and [XGrammar](https://github.com/mlc-ai/xgrammar): tokenization and constrained tool generation, with the Gemma audio evaluation port under Apache-2.0.
- [LocalVQE](https://github.com/localai-org/LocalVQE) by localai-org: on-device acoustic echo cancellation.
- [WhisperKit](https://github.com/argmaxinc/WhisperKit) by Argmax: Whisper inference on CoreML and the Apple Neural Engine.
- [MLX Swift](https://github.com/ml-explore/mlx-swift) `0.32.3` and [MLX Swift LM](https://github.com/ml-explore/mlx-swift-lm) `3.32.3` by ml-explore: on-device Gemma inference in native Swift.
- [SwiftTerm](https://github.com/migueldeicaza/SwiftTerm) by Miguel de Icaza and contributors, under MIT.
- [Inter](https://rsms.me/inter/) by the Inter Project Authors, under the SIL Open Font License.
- Model families including Parakeet, Whisper, Qwen3 ASR, Nemotron, Cohere Transcribe, SenseVoice, Bodhan and Gemma, plus the Skilled Transcriber Cleanup Lite and Pro Cleanup models and Superwhisper S1-mini, each under its own model license or terms.

Notices and full license texts live in [THIRD-PARTY-NOTICES](THIRD-PARTY-NOTICES), [app/NOTICE](app/NOTICE) and the bundled `licenses` folders.

&nbsp;

## 11. LICENSE

Our own code and documentation are licensed under the [Apache License 2.0](LICENSE), Copyright (c) 2026 Michel Kerkmeester. Upstream code stays under its MIT notice, reproduced in [NOTICE](NOTICE) and kept in [app/LICENSE](app/LICENSE). The vendored Apache-2.0 components stay under Apache-2.0 with their notices intact in [app/NOTICE](app/NOTICE) and [THIRD-PARTY-NOTICES](THIRD-PARTY-NOTICES). Downloaded models and model weights follow their own terms, and the app shows those terms on the Models page.

&nbsp;

## 12. RELATED DOCUMENTS

**Start here**

- [User Guide](sk-cli--skilled-transcriber/references/user-guide.md) - your own steps in Skilled Transcriber.
- [Skill](sk-cli--skilled-transcriber/SKILL.md) - workflow, rules and references for the agent skill.
- [Local Skill Setup](sk-setup--skilled-transcriber/README.md) - build a private skill for your own people and folders.
- [Commands](commands/README.md) - the ten slash commands and how each agent finds them.
- [Agent Bootstrap](AGENTS.md) - identity, boundaries and the change protocol.
- [Router](sk-cli--skilled-transcriber/ROUTER.md) - intents, resources and loading rules.
- [System Map](sk-cli--skilled-transcriber/references/system-map.md) - where the app keeps its data and how each part changes.

**App**

- [App README](app/README.md) - the developer and build front page.
- [Architecture](app/ARCHITECTURE.md) - packages, targets, flows and the build.
- [Screenshot Library](app/assets/screenshots/screens/index.md) - every fixture-only screen capture with its commit, size and state.
- [Feature Catalog](app/feature-catalog/feature-catalog.md) - what the app does, with source anchors and tests.
- [Manual Testing Playbook](app/manual-testing-playbook/manual-testing-playbook.md) - how each feature is checked by hand.
- [Database Schema](app/database-schema.md) - tables, triggers and sync fields.
- [Maintenance Records](app/maintenance/README.md) - feature records, markers and build commands.

**Contributing and security**

- [Contributing Guide](app/CONTRIBUTING.md) - local builds, signing, tests and pull request rules.
- [Developer Certificate of Origin](app/DCO) - sign-off requirements for contributions.
- Security reports - open a private vulnerability report through the repository Security tab.

**Releases**

- [Roadmap](ROADMAP.md) - what is planned next.
- [Skill Changelog](sk-cli--skilled-transcriber/changelog/) - release notes for the skill.
- [Setup Skill Changelog](sk-setup--skilled-transcriber/changelog/) - release notes for the setup skill and the commands.
- [App Changelog](app/changelog/) - release notes for the app.

**Legal**

- [License](LICENSE) - Apache 2.0 for our code and documentation.
- [Notice](NOTICE) - the copyright notice and the upstream MIT notice.
- [Upstream License](app/LICENSE) - the MIT notice of the upstream project.
- [Third-Party Notices](THIRD-PARTY-NOTICES) - third-party components, licenses and notices.
- [App Notice](app/NOTICE) - vendored and bundled notices.

**References**

- [Filing](sk-cli--skilled-transcriber/references/filing.md) - folder rules, guarded moves and the post-meeting hook.
- [Recaps and Actions](sk-cli--skilled-transcriber/references/recaps-and-actions.md) - daily and weekly recaps and open action items.
- [Templates and Vocabulary](sk-cli--skilled-transcriber/references/templates-and-vocabulary.md) - templates, custom words and the vocabulary review.
- [Improving Meetings](sk-cli--skilled-transcriber/references/improving-meetings.md) - reading copies, speaker names, model comparison and summary review.
- [Batch Resummarize](sk-cli--skilled-transcriber/references/batch-resummarize.md) - regenerate many summaries after template changes.
- [CLI Capabilities](sk-cli--skilled-transcriber/references/cli-capabilities.md) - every CLI command, model and dictionary format.
- [Data Model](sk-cli--skilled-transcriber/references/data-model.md) - tables, fields and the write procedure.
- [History and Open Items](sk-cli--skilled-transcriber/references/history-and-open-items.md) - dated timeline and settled decisions.

**App references**

- [App References](sk-cli--skilled-transcriber/references/app/README.md) - credentials, cleanup model updates, Chat architecture, history skills, meeting screen recording, MedASR, Phonon-2.5 and typography.
