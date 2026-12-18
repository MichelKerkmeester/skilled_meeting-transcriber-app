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

One line per thing that has to be true. A line is ticked only when the command or check beside it ran and its output was read. Planned and parked until 087 to 095 land, so nothing is ticked yet.

## Shared library

- [ ] One invented library serves previews and screenshot tests. Proof: `sample-library.swift` holds the content, and the test file names it through the shared type only.
- [ ] The move changes no screenshot. Proof: pixel comparison of `scratch/renders-before/` and `scratch/renders-after/` prints zero differing PNGs.
- [ ] No preview reaches the Keychain, calendars, Contacts, the real library or the home folder. Proof: in-memory vault, empty calendars, temporary support folder, and the T004 and T016 records.
- [ ] Everything new sits inside `#if DEBUG`. Proof: `fork.sh build` prints `ok` and a read of each new block.

## Previews

- [ ] Sidebar, Meetings with folders, Dictionary, People, Templates, Chat and the Settings window each have one preview at the end of its view file.
- [ ] Each preview builds its own controller.

## Gate and repository

- [ ] `fork.sh previews` exits 0 with `** BUILD SUCCEEDED **`.
- [ ] `gate.sh` logs the preview leg and fails on a broken preview (T019).
- [ ] Warm preview leg time stated, operator decision recorded if over 60 s.
- [ ] `.swiftpm/` ignored, `convention_check.py` at baseline, commits signed off.
- [ ] User guide section present, changelog line present.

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
| Chat view | Chat | The chat header with the model selector and the skills menu |
| Settings window view | Settings | The Settings window on its first section |

4. Compare each with its PNG under `app/assets/screenshots/screens/dark/`. Layout and content should match. Exact pixels will not, because the canvas draws at its own scale.
5. Edit one padding value in one view, watch the canvas update, then undo the edit and close Xcode without saving.
6. Run `git status --short app/muesli-native` and confirm nothing is listed.

Record the result as one dated line in `acceptance-criteria.md` AC-009: which previews drew, which failed and the first error line of any failure.

- [ ] Operator canvas check done and recorded.
