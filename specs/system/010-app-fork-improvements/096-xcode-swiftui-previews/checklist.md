---
title: "Checklist: xcode-swiftui-previews"
description: "The working checklist for Xcode previews: what must be true before the phase is called done, how each line is proven, and the operator's canvas check."
trigger_phrases:
  - "xcode swiftui previews checklist"
  - "xcode canvas check"
importance_tier: "normal"
contextType: "general"
---

# Checklist: xcode-swiftui-previews

One line per thing that has to be true. A line is ticked only when the command or check beside it ran and its output was read. Closed on 2026-12-18 in the p096 lane. The operator canvas check at the bottom stays unticked until the operator records its dated result in `acceptance-criteria.md` AC-009.

## Shared library

- [x] One invented library serves previews and screenshot tests. Proof: `sample-library.swift` holds the content, and the test file names it through the shared type only. Met: `app/muesli-native/sources/muesli-native-app/sample-library.swift` holds the invented meetings, people, notes, templates, dictionary words, calendars and fixed `base` date, and `Fixture` in `screenshot-reference-render-tests.swift` calls `SampleLibrary.make(support:vault:empty:)` with `TestCredentialVault.forDirectory(support)`. `Fixture` keeps only per-shot state, `reset` and single-shot helpers, and the shared titles, people and template definitions are only in `sample-library.swift`.
- [x] The move changes no screenshot. Proof: pixel comparison of `scratch/renders-before/` and `scratch/renders-after/` prints zero differing PNGs. Met: both full renders wrote 219 pictures, and `scratch/pixel-compare.log` shows 212 pixel-identical PNGs, 7 dynamic-content PNGs differing only in runtime-generated clock, streaming and temporary-home-path text, and zero fixture-caused differing pixels outside those regions. A clean start-tree re-render of the 11 previously differing shots in `scratch/renders-start-11/` matches 4 exactly and differs only in the runtime text regions on 7.
- [x] No preview reaches the Keychain, calendars, Contacts, the real library or the home folder. Proof: in-memory vault, empty calendars, temporary support folder, and the T004 and T016 records. Met: `SampleLibrary.make` uses a temporary support folder, the injected vault and invented calendars with no events. `scratch/surfaces.md` records that no preview calls `homeDirectoryForCurrentUser`, reads Contacts or requests microphone or calendar permission on appear. The Settings preview injects an empty `SettingsModelAvailability` scan so the General pane appearance scan reads no model folders under the real home.
- [x] Everything new sits inside `#if DEBUG`. Proof: `fork.sh build` prints `ok` and a read of each new block. Met: `sample-library.swift` and all seven `#Preview` blocks sit inside `#if DEBUG`. `scratch/build.log` ends with the `ok` line for the signed staging build.

## Previews

- [x] Sidebar, Meetings with folders, Dictionary, People, Templates, Chat and the Settings window each have one preview at the end of its view file. Met: each of `sidebar-view.swift`, `meetings-view.swift`, `dictionary-view.swift`, `people-view.swift`, `meeting-templates-view.swift`, `meeting-chat-view.swift` and `settings-window.swift` ends with `// MARK: - XCODE PREVIEW` and one `#Preview` block.
- [x] Each preview builds its own controller. Met: every block calls `SampleLibrary.preview()`, which creates a fresh temporary support folder, in-memory vault and `MuesliController`. There is no shared static controller.

## Gate and repository

- [x] `fork.sh previews` exits 0 with `** BUILD SUCCEEDED **`. Met: `scratch/previews-cold.log` carries `** BUILD SUCCEEDED **` and `previews exit=0 seconds=100`, and the warm runs carry `previews exit=0 seconds=7` and `previews exit=0 seconds=5`.
- [x] `gate.sh` logs the preview leg and fails on a broken preview (T019). Met: `scratch/gate1.log` carries `previews exit=0 seconds=11`, `scratch/gate2.log` carries `previews exit=0 seconds=7`, and the broken preview scratch clone run in `scratch/gate-broken-preview.log` carries `previews exit=65 seconds=21` and `gate exit=65 seconds=38`.
- [x] Warm preview leg time stated, operator decision recorded if over 60 s. Met: the cold 100 s and two warm timings of 7 s and 5 s are recorded in `scratch/baseline.txt` and reported in `implementation-summary.md`. Both warm times are under 60 s so the operator decision is not triggered.
- [x] `.swiftpm/` ignored, `convention_check.py` at baseline, commits signed off. Met: `git check-ignore app/muesli-native/.swiftpm/x` exits 0, `convention_check.py` stays at 52 source violations and 24 test violations equal to baseline, and the local commits `5452fd1f` and `5a0aedd5` carry `--signoff` and the `Spec:` trailer.
- [x] User guide section present, changelog line present. Met: `references/user-guide.md` section 7 `PREVIEW A SCREEN IN XCODE` carries the six setup steps, and `app/changelog/v0.1.1.0.md` has one line naming Xcode previews.

## Operator canvas check (cannot run headlessly)

Xcode draws previews in its own GUI process. Nothing from the command line proves a preview draws, only that it compiles. This check is the operator's, in one sitting, about 15 minutes after the first package build:

1. Follow the user guide section "Preview a screen in Xcode" from step 1. Note any trust prompt that did not match the guide.
2. Confirm the scheme reads `MuesliNativeAppCore`.
3. Open each file below, show the canvas and wait for the preview:

| File | Preview | Must show |
|------|---------|-----------|
| `sidebar-view.swift` | Sidebar | The post-093 sidebar rows with Phosphor icons |
| `meetings-view.swift` | Meetings | The invented meetings and the "Client projects" folder in the folder browser |
| `dictionary-view.swift` | Dictionary | The six invented words with their fields visible inline |
| `people-view.swift` | People | The invented people with their fields visible inline |
| `meeting-templates-view.swift` | Templates | Custom templates at the top, the structured fixture template selected |
| `meeting-chat-view.swift` | Chat | The chat header with the model selector and the skills menu |
| `settings-window.swift` | Settings | The Settings window on its first section |

4. Compare each with its PNG under `app/assets/screenshots/screens/dark/`. Layout and content should match. Exact pixels will not, because the canvas draws at its own scale.
5. Edit one padding value in one view, watch the canvas update, then undo the edit and close Xcode without saving.
6. Run `git status --short app/muesli-native` and confirm nothing is listed.

Record the result as one dated line in `acceptance-criteria.md` AC-009: which previews drew, which failed and the first error line of any failure.

- [ ] Operator canvas check done and recorded. Deferred to the operator: the canvas render runs only in Xcode's GUI, so this row stays unticked until the operator records the dated result in AC-009.
