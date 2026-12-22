---
title: "Tasks: Phase 4: template-transfer-snapshot-fallback"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "template transfer snapshot fallback tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 4: template-transfer-snapshot-fallback

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:notation -->
## Task Notation

| Prefix | Meaning |
|--------|---------|
| `[ ]` | Pending |
| `[x]` | Completed |
| `[P]` | Parallelizable |
| `[B]` | Blocked |

**Task Format**: `T### [P?] Description (file path). Verify: <command> prints <expected output>`

Run every command from the system folder. Paste this block into the shell first. Every source edit is made in the authoring clone `$A` at the same relative path as the `$S` or `$T` path a task names. The tree under `transcriber-app/` changes only when `save_patch` applies the saved patch. Run one fork command at a time, because they share one cache.

Rules for the implementing agent, added by the final review of 2026-12-05:

- **Work in number order.** Paste the block again in every new shell. Read the Design Contract in `plan.md` before the first Implementation task. Its names and wording are binding.
- **`scratch/` means the `scratch/` folder of this phase folder**, never a folder in the system root.
- **Line numbers were read at the pin with patches 0001 and 0002.** An earlier phase of this packet can shift them by a few lines in a file it also changes. The Setup tasks confirm each anchor by its text, so trust the text.
- **`gate` is quiet.** It writes the whole output to `$C/gate-last.log` and prints only failure lines, the result line and `gate exit=<code>`. Never print that log whole, because one build writes about 5,000 warning lines. The first gate on this Mac builds for about 150 seconds, and a switch between the clone and the tree builds again.
- **A passing gate has three marks**: the result line reads `Test run with <N> tests in <M> suites passed`, the next line reads `gate exit=0` and N is the count the task names. A filter that selects nothing also exits 0, with `0 tests`, so a lower N is a failure. When you add another number of tests than planned, N moves by that number and you write the reason into `scratch/baseline.txt`.
- **A failing test is named by its display string**, the text inside `@Test("...")`, not by its function name. Find it by its `recorded an issue at <file>` line.
- **`save_patch` runs once per patch.** It refuses an empty change and an existing patch file. To change a patch that is already saved, edit the clone, run the clone gate and then run `resave_patch <file>`. If `save_patch` or `resave_patch` prints an error, mark the task `[B]` with the output and stop.
- **Operator steps are not yours.** A task that starts with `Operator step` or `Wait for install point` stays unchecked. Never run `bash scripts/fork.sh install`. Never read `~/Library/Application Support/Skilled Transcriber`, `meeting-notes/` or `local-settings.json`. Never run `transcriber-cli` or `scripts/file_new_meeting.py` against the real library. A test that needs a database builds a throwaway one in a temp folder. Do every other task, the timeline task and the validate task included, then stop and report which tasks are left for the operator.
- **The commit task waits for a go-ahead.** The last task of this phase commits and pushes it. Do every other task that is yours first, then report and stop. Run the commit task only after the operator gives the go-ahead for this phase. A go-ahead for another phase does not count. The next phase starts after this commit, so the shared tree never holds more than one uncommitted patch.
- **Stop instead of guessing.** When a Setup task prints something else than its Verify states, mark it `[B]` with the output and stop.

```bash
S=transcriber-app/native/TranscriberNative/Sources
T=transcriber-app/native/TranscriberNative/Tests/TranscriberTests
C="$HOME/Library/Caches/transcriber-fork"
A="$C/author/src"

author_clone() {
  rm -rf "$C/author"
  git clone -q --depth 1 --branch "$(sed -n 's/.*"tag": "\(.*\)".*/\1/p' transcriber-app/fork/UPSTREAM.json)" https://github.com/the upstream project.git "$A"
  for p in transcriber-app/fork/patches/*.patch
  do
    git -C "$A" apply --3way "$PWD/$p" && git -C "$A" add -A && git -C "$A" -c user.name=transcriber-fork -c user.email=transcriber-fork@localhost commit -qm "$(basename "$p" .patch)"
  done
}

gate() {
  mkdir -p "$C/src"
  rsync -a --delete --filter='P native/TranscriberNative/LocalVQE/lib/' --exclude=/fork/ --exclude=/.git/ "${2:-transcriber-app}/" "$C/src/" || return 1
  swift test --package-path "$C/src/native/TranscriberNative" --scratch-path "$C/spm/test" --filter "$1" > "$C/gate-last.log" 2>&1
  gate_rc=$?
  grep -E ': error:|recorded an issue|Test .* failed after' "$C/gate-last.log" | sort -u | head -n 40
  tail -n 1 "$C/gate-last.log"
  echo "gate exit=$gate_rc"
  return "$gate_rc"
}

gate_list() {
  sed -n '/^readonly TEST_FILTERS=(/,/^)/p' scripts/fork.sh | grep -v '[()]' | tr -d ' ' | paste -sd'|' -
}

warn_count() {
  grep 'warning:' "$C/gate-last.log" | grep "/$1:" | sort -u | wc -l | tr -d ' '
}

save_patch() {
  if [ -e "transcriber-app/fork/patches/$1" ]
  then
    echo "save_patch: $1 exists, use resave_patch" >&2
    return 1
  fi
  git -C "$A" add -A || return 1
  if git -C "$A" diff --cached --quiet HEAD
  then
    echo "save_patch: the clone holds no change" >&2
    return 1
  fi
  git -C "$A" diff --cached --full-index HEAD > "transcriber-app/fork/patches/$1" &&
    git -C "$A" -c user.name=transcriber-fork -c user.email=transcriber-fork@localhost commit -qm "${1%.patch}" &&
    git apply --directory=transcriber-app "transcriber-app/fork/patches/$1"
}

resave_patch() {
  if [ "$(git -C "$A" log -1 --format=%s)" != "${1%.patch}" ]
  then
    echo "resave_patch: the last commit of the clone is not $1" >&2
    return 1
  fi
  git apply --directory=transcriber-app --reverse "transcriber-app/fork/patches/$1" &&
    git -C "$A" add -A &&
    git -C "$A" -c user.name=transcriber-fork -c user.email=transcriber-fork@localhost commit -q --amend --no-edit &&
    git -C "$A" diff --full-index HEAD~1 HEAD > "transcriber-app/fork/patches/$1" &&
    git apply --directory=transcriber-app "transcriber-app/fork/patches/$1"
}
```
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Rebuild the authoring clone with every saved patch applied (`$A`). Verify: `author_clone && test "$(git -C "$A" rev-list --count HEAD)" -eq "$(( $(ls transcriber-app/fork/patches/*.patch | wc -l) + 1 ))" && echo clone-ok` prints `clone-ok`.
- [x] T002 Confirm the tree equals the clone before any edit (`transcriber-app/native/TranscriberNative`). Verify: `diff -rq "$A/native/TranscriberNative/Sources" $S && diff -rq "$A/native/TranscriberNative/Tests" transcriber-app/native/TranscriberNative/Tests && echo tree-ok` prints `tree-ok` and nothing else.
- [x] T003 Confirm the snapshot rule (`$S/TranscriberCore/MeetingTemplates.swift:368-389`). Verify: `sed -n 376p $S/TranscriberCore/MeetingTemplates.swift` prints `        if !storedID.isEmpty, !storedName.isEmpty, !storedPrompt.isEmpty {`.
- [x] T004 Confirm the manager's header buttons (`$S/TranscriberApp/MeetingTemplatesManagerView.swift:63-80`). Verify: `grep -n 'actionButton("New template"' $S/TranscriberApp/MeetingTemplatesManagerView.swift | cut -d: -f1` prints 71.
- [x] T005 Read the model to copy: the dictionary codec and the dictionary file operations (`$S/TranscriberCore/CustomWordDictionary.swift`, `$S/TranscriberApp/DictionaryFileOperations.swift`). Verify: `grep -c 'public static func merge' $S/TranscriberCore/CustomWordDictionary.swift` prints 1. Patch 0004 moved the line numbers in both files, so read them whole.
- [x] T006 Record the baseline of the suites this phase touches (`$T`). Verify: `gate 'MeetingTemplatesDefaultFallbackTests'` prints `Test run with 8 tests in 1 suite passed` and then `gate exit=0`. Write the count into `scratch/baseline.txt`. 8 is the count measured at this pin on 2026-12-05. Observed 2026-12-05: `Test run with 8 tests in 1 suite passed`, `gate exit=0`.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T007 Create the codec as a `package enum` with `decode`, `encode` and `merge` and a `MergeResult` of templates and three counts, as the Design Contract states (`$S/TranscriberCore/CustomMeetingTemplateCodec.swift`). Verify: `grep -c 'static func' "$A/native/TranscriberNative/Sources/TranscriberCore/CustomMeetingTemplateCodec.swift"` prints 3 or more and `grep -c 'public ' "$A/native/TranscriberNative/Sources/TranscriberCore/CustomMeetingTemplateCodec.swift"` prints 0.
- [x] T008 Create the controller extension with `importTemplates(from:read:completion:)` and `exportTemplates(to:completion:)`, each handing its result message to the completion on the main actor, as the Design Contract states (`$S/TranscriberApp/MeetingTemplateFileOperations.swift`). Verify: `grep -c 'func importTemplates\|func exportTemplates' "$A/native/TranscriberNative/Sources/TranscriberApp/MeetingTemplateFileOperations.swift"` prints 2 and `grep -c 'appState' "$A/native/TranscriberNative/Sources/TranscriberApp/MeetingTemplateFileOperations.swift"` prints 0.
- [x] T009 Add Import and Export buttons beside `New template`, their open and save panels, a private copy of `presentFilePanel` from `DictionaryView.swift:168-181` and a message alert held in view state (`$S/TranscriberApp/MeetingTemplatesManagerView.swift:63-80`). Verify: `grep -c 'importTemplates\|exportTemplates' "$A/native/TranscriberNative/Sources/TranscriberApp/MeetingTemplatesManagerView.swift"` prints 2 or more.
- [x] T010 Add the second branch of the Design Contract to `snapshot(for:)`, after the full snapshot branch and before the call to `resolveSnapshot` (`$S/TranscriberCore/MeetingTemplates.swift:373-389`). Verify: `grep -c 'Saved template' "$A/native/TranscriberNative/Sources/TranscriberCore/MeetingTemplates.swift"` prints 1.
- [x] T011 Create the codec tests `encodeWritesPortableArrayWithoutIDs`, `roundTripKeepsNamePromptIcon`, `decodeAcceptsConfigShape`, `mergeAddsUpdatesAndSkips` and `decodeRejectsWrongShape` (`$T/CustomMeetingTemplateCodecTests.swift`). Verify: `grep -c '@Test' "$A/native/TranscriberNative/Tests/TranscriberTests/CustomMeetingTemplateCodecTests.swift"` prints 5.
- [x] T012 Create the controller tests `importTemplatesReportsCounts` and `exportTemplatesWritesFile` (`$T/MeetingTemplateFileOperationsTests.swift`). Verify: `grep -c '@Test' "$A/native/TranscriberNative/Tests/TranscriberTests/MeetingTemplateFileOperationsTests.swift"` prints 2.
- [x] T013 Add the test `storedPromptSurvivesMissingName` (`$T/MeetingTemplatesDefaultFallbackTests.swift`). Verify: `grep -c 'storedPromptSurvivesMissingName' "$A/native/TranscriberNative/Tests/TranscriberTests/MeetingTemplatesDefaultFallbackTests.swift"` prints 1.
- [x] T014 Run the phase suites against the clone until green (`$A`). Verify: `gate 'CustomMeetingTemplateCodecTests|MeetingTemplateFileOperationsTests|MeetingTemplatesDefaultFallbackTests' "$A"` prints `Test run with 16 tests in 3 suites passed` and then `gate exit=0`. 16 is the baseline plus the 8 tests this phase adds. Observed: `Test run with 20 tests in 3 suites passed`, `gate exit=0`. The count is 20, not 16, because the phase adds 12 tests: the 8 planned plus `importRejectsWrongFileAndStoresNothing`, `importFiveHundredTemplatesStoresAll`, `exportReportsFailureWhenThePathCannotBeWritten` and `mergeKeepsFirstOfRepeatedNames` for the edge cases of `spec.md` and one review finding.
- [x] T015 Save the patch and apply it to the tree (`transcriber-app/fork/patches/0006-template-transfer-and-snapshot-fallback.patch`). Verify: `save_patch 0006-template-transfer-and-snapshot-fallback.patch && git apply --directory=transcriber-app --reverse --check transcriber-app/fork/patches/0006-template-transfer-and-snapshot-fallback.patch && echo applied` prints `applied`.
- [x] T016 Add `CustomMeetingTemplateCodecTests`, `MeetingTemplateFileOperationsTests` and `MeetingTemplatesDefaultFallbackTests` to the `TEST_FILTERS` array that phase 001 introduced, one suite name per line before the closing `)` (`scripts/fork.sh`). Verify: `grep -c 'CustomMeetingTemplateCodecTests' scripts/fork.sh` prints 1 and `bash -n scripts/fork.sh && shellcheck scripts/fork.sh` prints nothing.
- [x] T017 Add the patch row to the key files table and raise the patch count in the status example (`transcriber-app/fork/README.md:33-36,59`). Verify: `grep -c '0006-template-transfer-and-snapshot-fallback.patch' transcriber-app/fork/README.md` prints 1.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T018 Run the phase suites from the tree (`$T`). Verify: `gate 'CustomMeetingTemplateCodecTests|MeetingTemplateFileOperationsTests|MeetingTemplatesDefaultFallbackTests'` prints `Test run with 16 tests in 3 suites passed` and then `gate exit=0`. Observed: `Test run with 20 tests in 3 suites passed`, `gate exit=0`, 20 and not 16 for the reason under T014.
- [x] T019 Run the whole gate list from the tree, read from `scripts/fork.sh` so a missing suite shows (`scripts/fork.sh`). Verify: `gate "$(gate_list)"` prints a result line that ends in `passed` and then `gate exit=0`. The planned count is 214 tests in 14 suites. A lower count means a suite is missing from `TEST_FILTERS`. Observed: `Test run with 222 tests in 14 suites passed`, `gate exit=0`. The plan said 214. The ten earlier filters measure 202 tests in 11 suites and the fallback suite held 8, so the starting count was 210. This phase adds 12, which gives 222. No suite is missing.
- [x] T020 Build and check the staged app, which needs no quit of Skilled Transcriber (`scripts/fork.sh`). Verify: `bash scripts/fork.sh build > "$C/build-last.log" 2>&1 && tail -n 1 "$C/build-last.log"` prints a line that starts with `ok` and names `fork settings`. The build log is long, so never print it whole. Observed: exit 0 and the last line `ok    .../stage/Skilled Transcriber.app: signature, com.skilled.transcriber, no update feed, LocalVQE, fork settings`.
- [ ] T021 Operator item: install point B was retired on purpose by packet 076, so this task no longer runs. The operator confirms the installed Skilled Transcriber app carries the feature. Deferred to the operator on 2026-12-18
- [ ] T022 Operator step: run the user-visible check in the installed app. Verify: Open the Templates page and choose Export: a JSON file is written. Delete one custom template and choose Import with that file: the message reports it and the template is back. Deferred to the operator on 2026-12-18: manual checks in the running app are never ticked in this packet.
- [x] T023 Add a dated line for this patch to the timeline (`references/history-and-open-items.md`). Verify: `grep -c '0006' references/history-and-open-items.md` prints 1 or more.
- [x] T024 Validate this folder (`specs/system/010-app-fork-improvements/004-template-transfer-snapshot-fallback`). Verify: `NODE_OPTIONS="--preserve-symlinks --preserve-symlinks-main" bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/010-app-fork-improvements/004-template-transfer-snapshot-fallback --strict --quiet | grep -c '^RESULT: PASSED'` prints 1. The validator may print a derived metadata repair line first. If `.skilled` is missing in the system folder, mark the task `[B]` and report. Never create a link. Observed at the close of this pass: `RESULT: PASSED` with 0 errors and 0 warnings after `repair-derived.cjs --folder ... --apply`.
- [ ] T025 Operator item: the feature landed in the fresh history that packet 108 published at `6ebeae95`, and the push stays with the operator. The patch file named here was retired by packet 076. Deferred to the operator on 2026-12-18
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [x] All code and record tasks are marked `[x]`. T021, T022 and T025 stay unticked as operator items
- [x] No `[B]` blocked tasks remaining
- [ ] Manual verification in the running app is deferred to the operator
- [x] Superseded by packet 076 on purpose: the patch file no longer exists, and the feature is verified in the tree at `app/native/sources/transcriber-core/custom-meeting-template-codec.swift:56`
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: See `spec.md`
- **Plan**: See `plan.md`
- **Acceptance criteria**: See `acceptance-criteria.md`
- **Build and install order**: See `../spec.md`
<!-- /ANCHOR:cross-refs -->

---

## Verification Checklist

<!-- ANCHOR:protocol -->
## Verification Protocol

| Priority | Handling | Completion Impact |
|----------|----------|-------------------|
| **[P0]** | HARD BLOCKER | Cannot claim done until complete |
| **[P1]** | Required | Must complete OR get user approval |
| **[P2]** | Optional | Can defer with documented reason |

A blocked task is marked `[B]` with the failing command and its output on the next line. The phase stays open until it is cleared.
<!-- /ANCHOR:protocol -->

---

<!-- ANCHOR:pre-impl -->
## Pre-Implementation

- [x] CHK-001 [P0] Requirements documented: `grep -c '^| REQ-' specs/system/010-app-fork-improvements/004-template-transfer-snapshot-fallback/spec.md` prints 6
- [x] CHK-002 [P0] Approach defined: `grep -c '^## ' specs/system/010-app-fork-improvements/004-template-transfer-snapshot-fallback/plan.md` prints 9 or more
- [x] CHK-003 [P1] Every earlier patch is saved: `ls transcriber-app/fork/patches | wc -l` prints 5 before this phase starts
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] The package builds with no new warning in the changed files: after the first clone gate that follows the last source edit, `warn_count <File.swift>` prints at most the count of the pin for each changed source file, which is 9 for `TranscriberController.swift`, 6 for `MeetingSession.swift`, 1 for `MeetingNotificationController.swift` and 0 for every other file this packet changes
- [x] CHK-011 [P0] `bash -n scripts/fork.sh && shellcheck scripts/fork.sh` prints nothing
- [x] CHK-012 [P1] The patch applies cleanly in reverse: `git apply --directory=transcriber-app --reverse --check transcriber-app/fork/patches/0006-template-transfer-and-snapshot-fallback.patch` exits 0
- [x] CHK-013 [P1] No code comment names a spec path, a phase number or a requirement id: `grep -c 'REQ-\|specs/personal' transcriber-app/fork/patches/0006-template-transfer-and-snapshot-fallback.patch` prints 0
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-020 [P0] Every row of `acceptance-criteria.md` is `Met` with observed evidence
- [x] CHK-021 [P0] `gate 'CustomMeetingTemplateCodecTests|MeetingTemplateFileOperationsTests|MeetingTemplatesDefaultFallbackTests'` prints a result line that ends in `passed` and then `gate exit=0`
- [x] CHK-022 [P1] The edge cases of `spec.md` each have a test or a recorded manual check in `scratch/user-check.txt`
- [ ] CHK-023 [P1] Operator item: the user-visible check after install point B stays with the operator. Deferred to the operator on 2026-12-18
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] The export holds no id and no key: test `encodeWritesPortableArrayWithoutIDs` passes
- [x] CHK-031 [P0] A wrong file stores nothing: test `decodeRejectsWrongShape` passes
- [x] CHK-032 [P1] N/A for auth: the phase adds no network call and no credential
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] `spec.md`, `plan.md` and `tasks.md` name the same patch file: `grep -l '0006-template-transfer-and-snapshot-fallback.patch' specs/system/010-app-fork-improvements/004-template-transfer-snapshot-fallback/spec.md specs/system/010-app-fork-improvements/004-template-transfer-snapshot-fallback/plan.md specs/system/010-app-fork-improvements/004-template-transfer-snapshot-fallback/tasks.md | wc -l` prints 3
- [x] CHK-041 [P1] `transcriber-app/fork/README.md` lists the patch: `grep -c '0006-template-transfer-and-snapshot-fallback.patch' transcriber-app/fork/README.md` prints 1
- [x] CHK-042 [P2] `references/history-and-open-items.md` holds the dated timeline line
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-050 [P1] Working notes live in `specs/system/010-app-fork-improvements/004-template-transfer-snapshot-fallback/scratch/` only
- [x] CHK-051 [P1] The authoring clone and the rehearsal stay under `~/Library/Caches/transcriber-fork/`: `git status --short | grep -c author` prints 0
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 8 | 8/8 |
| P1 Items | 10 | 9/10 |
| P2 Items | 1 | 1/1 |

**Verification Date**: 2026-12-18
<!-- /ANCHOR:summary -->

---
