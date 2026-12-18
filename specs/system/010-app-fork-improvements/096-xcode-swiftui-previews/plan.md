---
title: "Implementation Plan: Phase 96: xcode-swiftui-previews"
description: "How the shared debug sample library, the post-wave previews, the preview build gate leg, the ignore rule and the Xcode setup guide are built, after 087 to 095 land."
trigger_phrases:
  - "xcode swiftui previews plan"
  - "phase 96 plan"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 96: xcode-swiftui-previews

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift, SwiftUI on macOS, Swift Testing, bash |
| **Files** | New `sample-library.swift`, `screenshot-reference-render-tests.swift`, seven view files, `scripts/fork.sh`, the 059 `gate.sh`, `.gitignore`, `references/user-guide.md`, one changelog line |
| **Testing** | Pixel comparison of the screenshot reference across the move, the gate with its new preview build leg, `fork.sh build`, the operator's canvas check |
| **Workers** | DeepSeek for every step, per the epic's worker rule. The canvas check is the operator's |
| **Start condition** | 087 to 095 landed on main |

### Overview

Move first, then add. The library move is the one structural change and it lands alone with a pixel-identical render as its proof. Previews, the gate leg, the ignore rule and the guide follow in a second commit. The Onlook worktree is a reference to read, never a source to cherry-pick, because its fixture copy and its three previews are replaced.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] 087 to 095 have landed on main (present in the start tree at `2a15bfa9`, listed in `scratch/baseline.txt`)
- [x] Baseline captured at the start commit: gate test count, screenshot count, `convention_check.py` counts, a full reference render kept for the pixel comparison (`scratch/baseline.txt` and `scratch/renders-before/`)
- [x] View files for Chat and the Settings window named from the tree after 091 and 093 (`meeting-chat-view.swift` and `settings-window.swift`, in `scratch/surfaces.md`)
- [x] Every page to preview checked for home folder, Contacts and microphone reads (`scratch/surfaces.md`)

### Definition of Done
- [x] Every acceptance row Met, Deferred to the operator or Waived with its reason
- [x] Pixel comparison shows zero differing pixels across the move
- [x] `fork.sh build` prints `ok`, two gate runs pass with the preview leg, warm leg time stated
- [x] `validate.sh --strict` prints `RESULT: PASSED`
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

- `sample-library.swift` (app target, `#if DEBUG`): the invented content, the fixed base date, an in-memory vault, and one builder that takes a support folder and a vault and returns a seeded controller plus the IDs a caller needs.
- `Fixture` (test target): calls the builder with `TestCredentialVault`, keeps its shot state and `reset`.
- Previews: each calls the builder with a fresh temporary folder and the in-memory vault, applies the page's render state and returns the view.
- `fork.sh previews`: the Debug `xcodebuild` from `spec.md` section 4.3. `gate.sh` calls it once and logs `previews exit=<n> seconds=<n>`.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

### Phase 0: Baseline
Capture the counts and the full reference render at the start commit. Name the Chat and Settings window files. Check each page for home, Contacts and microphone reads.

### Phase 1: Shared library
Move the content and builder into `sample-library.swift`, rebase `Fixture` on it, render the reference again and compare pixels. Land this alone.

### Phase 2: Previews
Add one preview block per surface. Build each in the gate's Debug test build.

### Phase 3: Gate leg, ignore rule, guide
Add `fork.sh previews` and the `gate.sh` call, the `.gitignore` line, the user guide section and the changelog line. Measure the warm leg.

### Phase 4: Verification and landing
`fork.sh build`, two gate runs, `validate.sh --strict`, commits with `--signoff` and the Spec trailer, then hand the operator the canvas check.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

| Check | Proves | Headless |
|-------|--------|----------|
| Pixel comparison of the reference before and after the move | The shared library reproduces the old fixture exactly | Yes |
| Gate `swift test` | Previews and the library compile in Debug with the test target | Yes |
| Gate preview leg (`xcodebuild` Debug) | Xcode's build system, scheme and macro trust path compile the previews | Yes |
| `fork.sh build` | Release carries none of it | Yes |
| Operator canvas check | Each preview draws | No, Xcode GUI only |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

- 087 to 095 landed. 087 and 090 rebuild Meetings and Templates, 091 and 093 touch the dashboard root and move Settings into a window, 088 and 089 rebuild Dictionary and People, 092 and 094 touch Chat and recording, and 095 restyles every icon.
- Xcode with the `MuesliNativeAppCore` scheme for the gate leg.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

Each of the two commits reverts on its own with `git revert`. The library move commit is the one that touches tests, and reverting it restores the test-only `Fixture`. No data, config or release artifact changes.
<!-- /ANCHOR:rollback -->
