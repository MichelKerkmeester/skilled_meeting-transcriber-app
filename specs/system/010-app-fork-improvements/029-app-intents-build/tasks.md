---
title: "Tasks: Phase 29: app-intents-build"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "app intents build tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 29: app-intents-build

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

Run every command from the system folder. Paste this block into the shell first. Run one fork command or one build at a time, because they share one cache.

Rules for the orchestrating session:

- **Work in number order.** Paste the block again in every new shell. Read the Design Contract in `plan.md` before the first Implementation task. Its names and wording are binding.
- **Measure first.** Tasks T008 to T011 run before `scripts/fork.sh` changes. A claim the source does not confirm is a test or a note, never a patch. The check in T013 is written from `scratch/probe.txt`, not from a guess.
- **`scratch/` means the `scratch/` folder of this phase folder**, never a folder in the system root. `$SC` is its full path.
- **Line numbers move.** The lines of `scripts/fork.sh` in `spec.md` were read at commit `10cea73`. Phase 025 edits `cmd_repin` and `cmd_status`, which sit above `cmd_build`, so every task here names a function or a pattern and no absolute line.
- **Counts are read at run time.** The baselines of T004 to T007 are the numbers every later task compares with. The printed 906 tests in 43 suites were read from the parent spec and are confirmed by T004.
- **`gate` is quiet.** It writes the whole output to `$C/gate-last.log` and prints only failure lines, the result line and `gate exit=<code>`. Never print that log whole. Never run `swift test` on the main package without the filter.
- **A passing gate has three marks**: the result line reads `Test run with <N> tests in <M> suites passed`, the next line reads `gate exit=0` and `gate_names` prints the names of the baseline.
- **The delta check runs in the background.** It takes about 12 minutes. `delta_bg` starts it with `nohup` and writes the PID to `scratch/delta-run.pid`. Poll its output file with `tail -n 1`. Never start a second one while one runs.
- **The probe never touches the stage folder of `fork.sh`.** It writes to `$C/stage-probe`, so the build of today stays as the "before" bundle until T023.
- **The signing identity is never written down.** The probe log is filtered with `grep -v` on the lines that print it, the signature compare prints only a short hash and `same` or `different`, and no document or file in `scratch/` holds the name.
- **Append a line to `scratch/state.md` after each task**, so another session can pick up.
- **Nothing is committed in this repository before the commit task.**
- **Operator steps are not yours.** A task that starts with `Operator step` stays unchecked. Never run `bash scripts/fork.sh install`. Never read `~/Library/Application Support/Skilled Transcriber`, `meeting-notes/`, `local-settings.json` or `config.json`. Never open an installed app.
- **The commit task waits for a go-ahead.** Do every other task that is yours first, then report and stop. Phase 026 starts after this commit.
- **Stop instead of guessing.** When a task prints something else than its Verify states, mark it `[B]` with the output and stop.

```bash
P=specs/system/010-app-fork-improvements/029-app-intents-build
SC="$PWD/$P/scratch"
C="$HOME/Library/Caches/transcriber-fork"
U="$C/upstream/base"
K="$PWD/transcriber-app/fork/conversion"
STAGED="$C/stage/Skilled Transcriber.app"
PROBE="$C/stage-probe/Skilled Transcriber.app"

gate() {
  mkdir -p "$C/src"
  rsync -a --delete --filter='P native/local-vqe/lib/' --exclude=/fork/ --exclude=/.git/ "${2:-transcriber-app}/" "$C/src/" || return 1
  swift test --package-path "$C/src/native" --scratch-path "$C/spm/test" --filter "$1" > "$C/gate-last.log" 2>&1
  gate_rc=$?
  grep -E ': error:|recorded an issue|Test .* failed after' "$C/gate-last.log" | sort -u | head -n 40
  tail -n 1 "$C/gate-last.log"
  echo "gate exit=$gate_rc"
  return "$gate_rc"
}

gate_list() {
  sed -n '/^readonly TEST_FILTERS=(/,/^)/p' scripts/fork.sh | grep -v '[()]' | tr -d ' ' | paste -sd'|' -
}

# Passed test names of the last gate run, one per line, sorted, without times.
gate_names() {
  grep -E 'Test ("|[A-Za-z_`]).* passed after' "$C/gate-last.log" | grep -v 'Test run with' | sed -E 's/^.*Test (.*) passed after [0-9.]+ seconds\.?$/\1/' | sort
}

upstream_base() {
  rm -rf "$U"
  git -c advice.detachedHead=false clone -q --depth 1 --branch "$(sed -n 's/.*"tag": "\(.*\)".*/\1/p' transcriber-app/fork/UPSTREAM.json)" https://github.com/the upstream project.git "$U"
}

# Start the delta check in the background: output name.
delta_bg() {
  nohup python3 -I "$K/logic_diff.py" --old-dir "$U" --new-dir transcriber-app --renames "$K/renames.json" --expect "$K/fork-delta.txt" > "$SC/$1" 2>&1 &
  echo $! > "$SC/delta-run.pid"
}

# Run a command and append its label, seconds and exit code to scratch/build-time.txt.
timed() {
  local label="$1" start rc
  shift
  start=$(date +%s)
  "$@" > "$C/timed-last.log" 2>&1
  rc=$?
  echo "$label seconds=$(( $(date +%s) - start )) exit=$rc" | tee -a "$SC/build-time.txt"
  return "$rc"
}

# The new build path with the inputs of cmd_build, into a stage folder of its own.
xcode_probe() {
  local identity
  identity="$(security find-identity -v -p codesigning | sed -n 's/.*"\(Apple Development: .*\)"$/\1/p' | head -1)"
  [ -n "$identity" ] || return 2
  TRANSCRIBER_INSTALL_DIR="$C/stage-probe" \
  TRANSCRIBER_USE_XCODE_BUILD=1 \
  TRANSCRIBER_XCODEBUILD_DERIVED_DATA="$C/xcodebuild/release" \
  TRANSCRIBER_SKIP_SIGN=1 \
  TRANSCRIBER_SIGN_IDENTITY="$identity" \
  TRANSCRIBER_ENTITLEMENTS="$C/src/scripts/LocalOnly.entitlements" \
  TRANSCRIBER_LOCALVQE_LIB_DIR="$C/src/native/local-vqe/lib" \
  TRANSCRIBER_REQUIRE_LOCALVQE=1 \
  TRANSCRIBER_SPARKLE_FEED_URL="" \
  TRANSCRIBER_SWIFTPM_SCRATCH_PATH="$C/spm/release" \
    bash "$C/src/scripts/build_native_app.sh" release
}

bundle_list() {
  (cd "$1" && find . | LC_ALL=C sort)
}

# Short hashes, so a compare never prints the signing identity.
sig_hash() {
  codesign -d -r- "$1" 2>&1 | sed -n 's/^designated => //p' | shasum -a 256 | cut -c1-16
}

ent_hash() {
  codesign -d --entitlements :- "$1" 2>/dev/null | shasum -a 256 | cut -c1-16
}

# How many files of Contents/MacOS and of Contents/Frameworks hold a string.
where_string() {
  for dir in MacOS Frameworks
  do
    printf '%s %s\n' "$dir" "$(grep -rlaF -- "$2" "$1/Contents/$dir" 2>/dev/null | wc -l | tr -d ' ')"
  done
}

# The action keys of an extract.actionsdata file and the count of its auto shortcuts.
action_keys() {
  python3 -I - "$1" <<'PY'
import json
import sys
data = json.load(open(sys.argv[1]))
print(sorted(data["actions"]))
print(len(data["autoShortcuts"]))
PY
}

first_value() {
  python3 -I - "$1" <<'PY'
import json
import sys
print(list(json.load(open(sys.argv[1])).values())[0])
PY
}

first_key() {
  python3 -I - "$1" <<'PY'
import json
import sys
print(list(json.load(open(sys.argv[1])))[0])
PY
}

# For check=keys. The other kinds replace the text of the name instead.
drop_action() {
  python3 -I - "$1" "$2" <<'PY'
import json
import sys
data = json.load(open(sys.argv[1]))
del data["actions"][sys.argv[2]]
json.dump(data, open(sys.argv[1], "w"))
PY
}

# A copy of fork.sh without its last line, so one function can run on a doctored app copy.
fork_lib() {
  rm -rf "$C/work/fork-lib"
  mkdir -p "$C/work/fork-lib/scripts"
  ln -s "$PWD/transcriber-app" "$C/work/fork-lib/transcriber-app"
  sed '$d' scripts/fork.sh > "$C/work/fork-lib/scripts/fork.sh"
}

lib_run() {
  bash -c 'source "$1" && shift && "$@"' _ "$C/work/fork-lib/scripts/fork.sh" "$@"
}
```
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

**No decision gate.** The operator answered the three questions on 2026-12-08. Section 10 of `spec.md` holds each answer.

- [x] T001 Confirm phase 025 is committed and the tree is clean (`transcriber-app`, `scripts/fork.sh`). Verify: `git merge-base --is-ancestor "$(cat specs/system/010-app-fork-improvements/025-upstream-update/scratch/commit.txt)" HEAD && echo prev-ok` prints `prev-ok` and `git status --short -- transcriber-app scripts/fork.sh references` prints nothing. Result: `prev-ok`, status clean.
- [x] T002 Confirm the tools (`/Applications/Xcode.app`, `xcodegen`). Verify: `xcode-select -p` prints `/Applications/Xcode.app/Contents/Developer`, `xcodebuild -version | head -n 1` prints `Xcode 26.6` or a higher number and `xcodegen --version` prints `Version: 2.49.0` or a higher number. Result: Xcode 26.6, xcodegen 2.49.0.
- [x] T003 Re-read the sources and confirm the facts of `spec.md` section 2 (`scripts/fork.sh`, `transcriber-app/scripts/build_native_app.sh`, `transcriber-app/native/xcode/project.yml`). Verify: `grep -c 'TRANSCRIBER_USE_XCODE_BUILD=0' scripts/fork.sh` prints 1, `grep -c 'USE_XCODE_BUILD' transcriber-app/scripts/build_native_app.sh` prints 8, `awk 'NR>262 && /USE_XCODE_BUILD/' transcriber-app/scripts/build_native_app.sh | wc -l` prints 0, `grep -c 'product: TranscriberAppCore' transcriber-app/native/xcode/project.yml` prints 1 and `grep -c 'AppShortcut(' transcriber-app/native/sources/native-app-shell/app-intents/app-shortcuts.swift` prints 6. A different number goes into `scratch/sources.txt` with the new line, and the plan is read again. Result: 1, 8, 0, 1, 6 as stated.
- [x] T004 Record the gate baseline (`scratch/gate-names-before.txt`). Verify: `gate "$(gate_list)"` prints `Test run with 906 tests in 43 suites passed` and `gate exit=0`, and `gate_names > "$SC/gate-names-before.txt" && wc -l < "$SC/gate-names-before.txt"` prints the number of names, which goes into `scratch/state.md`. Result: 906 tests in 43 suites, exit 0, 904 names, equal to phase 025.
- [x] T005 Record the delta baseline, in the background (`scratch/delta-before.txt`). Verify: `[ -d "$U" ] || upstream_base`, then `delta_bg delta-before.txt`, and when it has finished `tail -n 1 "$SC/delta-before.txt"` prints a line that starts with `delta=same`. That line is the value every later delta check must print. Result: `delta=same files=56`.
- [x] T006 Record the static baselines (`scripts/fork.sh`, `transcriber-app/fork/conversion`). Verify: `bash -n scripts/fork.sh` prints nothing, `shellcheck scripts/fork.sh` prints nothing, `python3 -I -m unittest discover -s transcriber-app/fork/conversion -p "test_*.py" 2>&1 | tail -n 1` prints `OK`, `python3 -I "$K/check_catalog_anchors.py" --catalog transcriber-app/feature-catalog --root transcriber-app | tail -n 1` and `python3 -I "$K/check_playbook_scenarios.py" --playbook transcriber-app/manual-testing-playbook --catalog transcriber-app/feature-catalog | tail -n 1` each print a line that ends with `violations=0`. Result: Static clean, `Ran 318 tests` OK, both checkers `violations=0`.
- [x] T007 Build as today, timed, and record the bundle (`scratch/build-time.txt`, `scratch/before.txt`). The build syncs `$C/src` too. Verify: `timed before-warm bash scripts/fork.sh build` prints `before-warm seconds=<n> exit=0`, `tail -n 1 "$C/timed-last.log"` starts with `ok` and ends with `fork markers`, `ls "$STAGED/Contents/Resources" | grep -c appintents` prints 0, and `bundle_list "$STAGED" > "$SC/bundle-before.txt"`, `sig_hash "$STAGED"` and `ent_hash "$STAGED"` are saved in `scratch/before.txt` as the lines `sig=<hash>` and `ent=<hash>`. The stage folder is not touched again until T023. Result: `before-warm seconds=16 exit=0` after one untimed warm-up. `before.txt` saved.
- [x] T008 Run the probe cold (`$C/xcodebuild/release`, `$C/stage-probe`). No DerivedData exists, so this run resolves and compiles every package. Run it in the background with the log in a file if the tool call limit is near. Verify: `[ ! -d "$C/xcodebuild" ] && timed xcodebuild-cold xcode_probe` prints `xcodebuild-cold seconds=<n> exit=0`, `ls "$PROBE/Contents/Resources/Metadata.appintents"` lists at least one file, and the filtered log holds no line that starts `error:`. On a failure mark `[B]`, keep the filtered log tail in `scratch/probe-failure.txt` and stop. `scripts/fork.sh` has not changed, so there is nothing to undo. Result: Two failed runs first (probe-failure.txt): app shell READMEs, missing Metal Toolchain. With the settings file: `xcodebuild-cold seconds=688 exit=0`.
- [x] T009 Run the probe warm (`$C/stage-probe`). Verify: `timed xcodebuild-warm xcode_probe` prints `xcodebuild-warm seconds=<n> exit=0` and `"$PROBE"` still holds `Metadata.appintents`. Result: `xcodebuild-warm seconds=12 exit=0`.
- [x] T010 Measure what the probe built (`scratch/probe.txt`). Verify, each result written into the file under its own heading: (a) `ls -la "$PROBE/Contents/Resources/Metadata.appintents"` names every file, (b) `action_keys "$PROBE/Contents/Resources/Metadata.appintents/extract.actionsdata"` prints the action keys and the count of auto shortcuts, (c) `where_string "$PROBE" "$(first_value transcriber-app/fork/markers.json)"` and `where_string "$PROBE" "$(first_key transcriber-app/fork/settings.json)"` print the count for `MacOS` and for `Frameworks`, and the file names `markers=macos` when both strings are in `MacOS` and `markers=frameworks` when either one is only in `Frameworks`, (d) `[ "$(sig_hash "$PROBE")" = "$(sig_hash "$STAGED")" ] && echo same` prints `same` and so does the same compare with `ent_hash`, (e) `source transcriber-app/scripts/localvqe_runtime.sh && transcriber_localvqe_runtime_is_complete "$PROBE/Contents/MacOS" && echo complete` prints `complete`, (f) `codesign --verify --deep --strict "$PROBE" && echo signed` prints `signed`, (g) `diff <(bundle_list "$PROBE") "$SC/bundle-before.txt" | grep -c '^[<>]'` prints a count, with the added and removed top-level names written out. A `different` in (d), or a string found in neither folder in (c), is a finding for the operator and stops the phase. Result: probe.txt: markers=macos, sig same, ent same, complete, signed.
- [x] T011 Choose the check from the measured file (`scratch/probe.txt`). Verify: the file holds one line `check=<keys|titles|auto|folder>` and the six names that `verify_shortcuts` will search, each of them found in the probe's `extract.actionsdata` by `action_keys` or `grep -cF`, with the count of each. If none of `keys`, `titles` and `auto` finds six, the phase stops and the operator is asked, because `folder` alone does not prove six actions. Result: `check=keys`, six names, count 1 each.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T012 Switch the build path in `cmd_build` and replace the comment (`scripts/fork.sh`). Verify: `git diff -U0 HEAD -- scripts/fork.sh | grep -E '^[-+][^-+]'` shows one line out, `TRANSCRIBER_USE_XCODE_BUILD=0 \`, two lines in, `TRANSCRIBER_USE_XCODE_BUILD=1 \` and `TRANSCRIBER_XCODEBUILD_DERIVED_DATA="${CACHE}/xcodebuild/release" \`, and one comment line out and one in, and `bash -n scripts/fork.sh` prints nothing. Result: As stated, plus the settings file and `XCODE_XCCONFIG_FILE` lines and the unregister step (spec section 10).
- [x] T013 Write `verify_shortcuts`, call it from `verify_app` and change the `ok` line (`scripts/fork.sh`). Verify: `grep -c 'verify_shortcuts' scripts/fork.sh` prints 2, `grep -c 'fork markers, Shortcuts metadata' scripts/fork.sh` prints 1, `bash -n scripts/fork.sh` prints nothing and `shellcheck scripts/fork.sh` prints nothing. Result: grep counts 2 and 1, shellcheck clean.
- [x] T014 Widen the two readers only if the probe says the strings sit in a framework (`scripts/fork.sh`). Verify: when `scratch/probe.txt` says `markers=macos`, `git diff -U0 HEAD -- scripts/fork.sh | grep -c 'Contents/Frameworks'` prints 0 and the task is marked done as not needed. When it says `markers=frameworks`, `verify_markers` and the settings loop of `verify_app` read `Contents/Frameworks` as well and the line that names `Contents/MacOS` as the only place is changed with them. Result: Not needed, `markers=macos`.
- [x] T015 [P] Update the fork README (`transcriber-app/fork/README.md`). Verify: `grep -c 'TRANSCRIBER_USE_XCODE_BUILD=0' transcriber-app/fork/README.md` prints 0, `grep -c 'TRANSCRIBER_USE_XCODE_BUILD=1' transcriber-app/fork/README.md` prints 1 or more, `grep -c '029 app-intents-build' transcriber-app/fork/README.md` prints 1 and the row names the probe's build times. Result: Counts 0, 1, 1. The row names the build times.
- [x] T016 [P] Supersede ADR-010 and add ADR-012 (`transcriber-app/ARCHITECTURE.md`). Verify: `grep -c 'Superseded by ADR-012' transcriber-app/ARCHITECTURE.md` prints 1, `grep -c '^| ADR-012' transcriber-app/ARCHITECTURE.md` prints 1 and `grep -c 'ships without Shortcuts metadata' transcriber-app/ARCHITECTURE.md` prints 1, the superseded row. Result: 1, 1, 1.
- [x] T017 [P] Rewrite the second precondition of MUE-228 (`transcriber-app/manual-testing-playbook/app-shell/app-intents.md`). Verify: `grep -c 'record `SKIP` there' transcriber-app/manual-testing-playbook/app-shell/app-intents.md` prints 1 and `grep -c 'The build of this fork carries none' transcriber-app/manual-testing-playbook/app-shell/app-intents.md` prints 0. The bullet says that a build made with `TRANSCRIBER_USE_XCODE_BUILD=0` carries none and records `SKIP`, and that `fork.sh build` carries the metadata. Result: 1 and 0.
- [x] T018 [P] Rewrite the sentence on the metadata file (`transcriber-app/feature-catalog/app-shell/app-intents.md`). Verify: `grep -c 'the build makes the app without the App Intents metadata file' transcriber-app/feature-catalog/app-shell/app-intents.md` prints 0 and `python3 -I "$K/check_catalog_anchors.py" --catalog transcriber-app/feature-catalog --root transcriber-app | tail -n 1` ends with `violations=0`. Result: 0, `violations=0`.
- [x] T019 [P] Add one dated line to the timeline (`references/history-and-open-items.md`). Verify: `grep -c 'app-intents-build\|Shortcuts metadata' references/history-and-open-items.md` prints 1 or more, and the line names the build times of `scratch/build-time.txt`. Result: Line added with the build times.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T020 Run the static checks and confirm what must not change (`scripts/fork.sh`, `transcriber-app`). Verify: `bash -n scripts/fork.sh` and `shellcheck scripts/fork.sh` print nothing, `git diff --quiet HEAD -- transcriber-app/scripts transcriber-app/native && echo untouched` prints `untouched`, and `git diff -U0 HEAD -- scripts/fork.sh | grep -cE '^[-+]  [A-Za-z]+Tests$'` prints 0, so the `TEST_FILTERS` block is as before. Result: Clean, `untouched`, 0 filter lines.
- [x] T021 Prove the new check fails for the right reason (`scratch/negative.txt`). Make `fork_lib`, then three `ditto` copies of `"$STAGED"` under `$C/work/doctored`: `none` without `Metadata.appintents`, `bad` with a `extract.actionsdata` that holds the text `not json` and `short` with one of the six actions removed from the JSON by `drop_action` or, for another kind of check, by replacing its text. Verify: `lib_run verify_shortcuts "$STAGED"` exits 0 and prints nothing, `lib_run verify_shortcuts "$C/work/doctored/none"` exits 1 with a message that names `Metadata.appintents`, the `bad` copy exits 1 with a message that names `extract.actionsdata`, the `short` copy exits 1 with `Shortcuts action <name> is missing`, and `grep -c 'verify_shortcuts "${app}"' scripts/fork.sh` prints 1. Write each exit code and message into the file. Delete `$C/work/doctored` afterwards. Result: negative.txt: six copies exit 1, staged exit 0, `verify_app` fails the signed bundle that passed before. Ran after T023.
- [x] T022 Run the whole gate list from the tree (`scripts/fork.sh`). Verify: `gate "$(gate_list)"` prints `Test run with 906 tests in 43 suites passed` and then `gate exit=0`, and `gate_names | diff - "$SC/gate-names-before.txt"` prints nothing. Result: 906 in 43 suites, names equal.
- [x] T023 Build the staged app with the new path and time it (`scripts/fork.sh`). Verify: `timed fork-build-warm bash scripts/fork.sh build` prints `fork-build-warm seconds=<n> exit=0`, `tail -n 1 "$C/timed-last.log"` starts with `ok` and ends with `Shortcuts metadata`, `ls "$STAGED/Contents/Resources" | grep -c appintents` prints 1 and `scratch/build-time.txt` holds the four labels `before-warm`, `xcodebuild-cold`, `xcodebuild-warm` and `fork-build-warm`. Result: `fork-build-warm seconds=19 exit=0`, `ok` line ends `Shortcuts metadata`, count 1.
- [x] T024 Compare the staged app with the build of today (`$STAGED`, `scratch/before.txt`). Verify: `[ "$(sig_hash "$STAGED")" = "$(sed -n 's/^sig=//p' "$SC/before.txt")" ] && echo same` prints `same`, the same compare of `ent_hash` with the `ent=` line prints `same`, `codesign --verify --deep --strict "$STAGED" && echo signed` prints `signed` and `source transcriber-app/scripts/localvqe_runtime.sh && transcriber_localvqe_runtime_is_complete "$STAGED/Contents/MacOS" && echo complete` prints `complete`. Result: same, same, signed, complete.
- [x] T025 Run the checkers and the delta check again (`transcriber-app`). Verify: `python3 -I -m unittest discover -s transcriber-app/fork/conversion -p "test_*.py" 2>&1 | tail -n 1` prints `OK`, the catalog and playbook checkers of T006 each print a line that ends with `violations=0`, and `delta_bg delta-after.txt` then `tail -n 1 "$SC/delta-after.txt"` prints the same line as `scratch/delta-before.txt`. Result: `OK`, `violations=0` twice, `delta=same files=56` before and after.
- [ ] T026 Operator step: run MUE-228 by hand on the staged build before install point E (`$STAGED`). The operator quits Skilled Transcriber, opens the staged app and follows `transcriber-app/manual-testing-playbook/app-shell/app-intents.md`. No agent opens the app. The result is `PASS`, or `SKIP` with the blocker, for example that the Shortcuts app does not list an app outside `/Applications`. Verify: the operator reports the verdict and the session that closes the phase writes it into `scratch/lane-check.txt`. A `SKIP` for that reason leaves MUE-228 to the sample run of phase 026. Deferred to the operator on 2026-12-18 in the recB lane. Listed in implementation-summary.md and never ticked.
- [x] T027 Confirm that the sample of phase 026 holds MUE-228 (`specs/system/010-app-fork-improvements/023-manual-testing-playbook/scratch/sample.txt`). Verify: `grep -c '^MUE-228$' specs/system/010-app-fork-improvements/023-manual-testing-playbook/scratch/sample.txt` prints 1. If the sample was written again without it, the answer goes to the operator, since the sample is phase 023's file. Result: 1.
- [x] T028 Validate this folder and the parent (`specs/system/010-app-fork-improvements`). Verify: `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/010-app-fork-improvements --recursive --strict | grep -c '^RESULT: PASSED'` prints 30 and no `RESULT: FAILED` line is printed. Result: 30 `RESULT: PASSED`, 0 failed, on 2026-12-09.
- [x] T029 Commit and push this phase, only on the operator's go-ahead for this phase (`main`). Report the proofs, the gate, the build and the build times first and wait. After the go-ahead, stage only `scripts/fork.sh`, `transcriber-app/fork/README.md`, `transcriber-app/ARCHITECTURE.md`, `transcriber-app/manual-testing-playbook/app-shell/app-intents.md`, `transcriber-app/feature-catalog/app-shell/app-intents.md` and `references/history-and-open-items.md`. Suggested subject: `build(transcriber-app): build the fork with xcodebuild so it carries Shortcuts metadata`, with a body. The packet docs under `specs/personal/` are git-ignored and stay out. Verify: `git show --stat --format= HEAD | wc -l` prints 7 (six files and the summary line), `git branch -r --contains HEAD | wc -l` prints 1 or more and the commit id is written into `scratch/commit.txt`. Stop if any other file is staged. Result: 3aeba65 pushed to `origin/main` on 2026-12-09, the go-ahead taken as recommended under the operator's overnight instruction. The stat count printed 7, two remote branches contain it and `scratch/commit.txt` holds `3aeba65`. Before the commit the orchestrating session rebuilt (`ok ... Shortcuts metadata`), reran the gate (`906 tests in 43 suites passed`, 904 passed names equal to `scratch/gate-names-before.txt`), shellcheck (no output) and validate (30 `RESULT: PASSED`).
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [ ] All tasks marked `[x]`. The orchestrating session stops with only the `Operator step` and commit tasks open. The commit task closes on the operator's go-ahead for this phase. Open at the recB head: T026 is the operator's step and stays unticked by design, and T029 landed as 3aeba65 on 2026-12-09. Every other task carries `[x]` with evidence
- [x] No `[B]` blocked tasks remaining. Evidence: no task line carries `[B]` at the recB head, the matches in this file are the notation table, the protocol rules and T008's instruction text
- [ ] Manual verification passed. Operator item: the MUE-228 hand run (T026) never ran
- [x] `specs/system/010-app-fork-improvements/029-app-intents-build/scratch/commit.txt` holds a commit id that `main` contains and the last line of `bash scripts/fork.sh build` ends with `Shortcuts metadata`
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

- [x] CHK-001 [P0] Requirements documented: `grep -c '^| REQ-' specs/system/010-app-fork-improvements/029-app-intents-build/spec.md` prints 9
- [x] CHK-002 [P0] Approach defined: `grep -c '^## ' specs/system/010-app-fork-improvements/029-app-intents-build/plan.md` prints 9 or more
- [x] CHK-003 [P1] Phase 025 is committed: `git merge-base --is-ancestor "$(cat specs/system/010-app-fork-improvements/025-upstream-update/scratch/commit.txt)" HEAD && echo prev-ok` prints `prev-ok`
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] No Swift source, test or app script changed: `git diff --quiet HEAD -- transcriber-app/native transcriber-app/scripts && echo untouched` prints `untouched`
- [x] CHK-011 [P0] The signature, the entitlements and LocalVQE of the staged app equal the build of today: T024 prints `same`, `same`, `signed` and `complete`
- [x] CHK-012 [P0] The new check fails on each doctored copy with its own message: `scratch/negative.txt` holds three exit codes of 1
- [x] CHK-013 [P1] `bash -n scripts/fork.sh` and `shellcheck scripts/fork.sh` print nothing
- [x] CHK-014 [P1] The `ok` line names the new check: `tail -n 1 "$C/timed-last.log"` ends with `Shortcuts metadata`
- [x] CHK-015 [P1] No comment names a spec path or a requirement id: `git diff -U0 HEAD -- scripts/fork.sh | grep -E '^\+' | grep -c 'specs/personal\|REQ-[0-9]\|phase 0'` prints 0
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [ ] CHK-020 [P0] Every row of `acceptance-criteria.md` is `Met` with observed evidence. Open: AC-009 is Deferred to the operator, every other row is Met with observed evidence
- [x] CHK-021 [P0] `gate "$(gate_list)"` prints `Test run with 906 tests in 43 suites passed` and then `gate exit=0`, with the baseline test names
- [ ] CHK-022 [P1] The by-hand run of MUE-228 is recorded in `scratch/lane-check.txt`. Operator item: T026 never ran, so the file does not exist
- [x] CHK-023 [P1] The build times of `scratch/build-time.txt` are in the fork README row and the timeline line
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] No agent ran `bash scripts/fork.sh install`, opened an installed app or read the Skilled Transcriber support folder
- [x] CHK-031 [P0] No file of this packet holds the signing identity: `grep -rl 'Apple Development:' specs/system/010-app-fork-improvements/029-app-intents-build | wc -l` prints 0
- [x] CHK-032 [P1] The probe wrote only to `$C/stage-probe` and `$C/xcodebuild`: the stage folder of `fork.sh` is as T007 left it until T023
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] No live statement says the fork build ships without Shortcuts metadata: `grep -rn 'without Shortcuts metadata\|The build of this fork carries none' transcriber-app scripts | grep -v 'Superseded by ADR-012' | grep -v '^transcriber-app/AGENTS.md' | wc -l` prints 0
- [x] CHK-041 [P2] `references/history-and-open-items.md` holds the dated timeline line
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-050 [P1] Working notes live in `specs/system/010-app-fork-improvements/029-app-intents-build/scratch/` only
- [x] CHK-051 [P1] The folders `$C/stage-probe`, `$C/work/doctored` and `$C/work/fork-lib` are removed after the phase
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 9 | 8/9 |
| P1 Items | 10 | 9/10 |
| P2 Items | 1 | 1/1 |

**Verification Date**: 2026-12-09. CHK-020 waits for AC-008 and AC-009, CHK-022 for the operator's run
<!-- /ANCHOR:summary -->

---
