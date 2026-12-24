---
title: "Implementation Summary"
description: "Every identity value on disk has its present name, and the first launch copies an earlier library without touching it."
trigger_phrases:
  - "phase 007 implementation summary"
  - "identity migration implementation summary"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/116-identity-cleanup/007-identity-migration"
    last_updated_at: "2026-12-22T04:00:00Z"
    last_updated_by: "worker"
    recent_action: "Kept typed test keys out of other apps and handed the paste test boards back"
    next_safe_action: "Run the gate on the merged tree and close T023 to T026"
    blockers: []
    key_files:
      - "scratch/manual.md"
      - "scripts/done-check.sh"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "identity-007-closing-2026-12-22"
      parent_session_id: null
    completion_pct: 95
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: impl-summary-core | v2.4 -->
# Implementation Summary

<!-- SPECKIT_LEVEL: 2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:metadata -->
## Metadata

| Field | Value |
|-------|-------|
| **Spec Folder** | 007-identity-migration |
| **Completed** | 2026-12-22, closed in the identity lane |
| **Level** | 2 |
| **Status** | Done: closed on 2026-12-22 at head `6261b280`, review findings fixed the same day on branch `l116`. The build and both gates ran at `ce4fe16a`. The later fix `ff2447b5` was covered by the identity suites only, 87 tests in 6 suites, and the landing gate runs everything again. T023, the temporary folder of a test host, T024, the message of a hand-run check without a model, T025, the clipboard of a test host, and T026, the typed keys and boards of the paste tests, are built and stay open until that gate. |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:what-built -->
## What Was Built

Every identity value on disk has its present name, and the first launch copies an earlier library without touching it.

- The app keeps its library in its own support folder under its own bundle identifier, database, command, environment and Keychain names.
- `IdentityBootstrap` takes a lock and reads a journal before any store opens. `IdentityMigration` builds the copy in a hidden folder on the same volume, checks the database and the row counts and moves it into place with a rename that never replaces anything.
- The copy waits for a library at rest. It stops while the earlier app, its command or any other program holds a file of it open for writing, and it compares size, time and identity of every file after the copy and again right before the rename. A change starts the copy again, three times at most.
- A damaged search index is rebuilt in the copy. Row counts are taken from ordinary tables, and a current folder counts as empty only when no table a person fills holds a row.
- Stored paths follow every renamed part, in the database, in JSON of any size and in preferences. A path outside the copied folders stays.
- A dated backup or a nested database with tables of a removed feature is cleaned, or stays behind and is named when it is damaged.
- Each model stands alone. A model that fails is named and tried again at the next launches, three times in all.
- Every stop explains itself and offers **Try again** or **Quit**. A copied library that disappears is reported and copied again only on request. What is left in the current folder moves to the backups then, and the last notice names every such folder. Later use of the earlier version is reported once per use, and only when the content of its database changed.
- The originals are only read. Data of removed features is not copied, backed up or deleted.
- The command line and the Shortcuts actions ask for the app first and copy nothing.
- The former values live in one encoded table. Every model id lives in one source table.
- A process outside a packaged app gets a temporary support folder, so a test run cannot reach a library. The same check now silences sounds and replaces the Keychain, the login items and the shared theme settings with stand-ins.
- The test bundle seals itself at load. The kernel ends a test host that opens a library folder, a preference file or the login Keychain, no alert beep is heard, and every preference domain lives in a temporary folder.
- A test host has a temporary home, so model stores start empty, and the seal covers the real stores, the backups, the settings folder and the preference domains. A host that cannot be sealed stops before its first test.
- Every temporary file of a test host lies in one folder that goes away when the host ends. The next host removes what a crashed one left. Files a person reads after a run go to one kept folder with fixed names. A bare `NSTemporaryDirectory()` in a test reaches the same folder, so a test from another branch needs no edit at the merge.
- A check that is run by hand and needs an installed model stops in the temporary home, says how to name one with cloned models and downloads nothing. In a home the person named it runs as before.
- The general clipboard of a test host is its own, for the app code and for the copy and paste of AppKit. Before, one gate test wiped what the person had copied.
- The test of typed text collects its key events and posts none, so no run of the tests types into the app in front. The paste tests hand every pasteboard they make back at their end.
- The installer looks for programs that run from either bundle, also right before it replaces the app. It also counts an app whose bundle was replaced under it. It refuses to go on when it cannot look. It backs up both settings files and prints a way back only for what it replaced.
<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:how-delivered -->
## How It Was Delivered

The identity lane built it in its own clone, in commits that each name this packet. The build ran in the lane cache and the gates ran in the shared queue. Nothing was pushed, uploaded or installed.
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:decisions -->
## Key Decisions

- The Keychain profile for notarization keeps its former name, encoded in the release scripts. Default pending operator.
- The label of the signing certificate shows another id than the team. Its organizational unit is the team PYJLSWYJ2N, so the signing setup is right.
- Three tests outside the gate list failed in a focused run: the empty API key in the settings test, the logo brightness in the PDF footer test and a timing assumption in the locked recovery test. The rename left the code and the limits they check as they were, so they look older than this packet. They were not run at the earlier head to prove it.
<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:verification -->
## Verification

| Check | Result |
|-------|--------|
| Build | scratch/build.log prints the ok line for com.skilled.transcriber and build exit=0 |
| Gate runs | both gate logs in scratch/ read 4069 tests in 344 suites passed with gate exit=0 at `ce4fe16a` |
| Checkers | convention, catalog, playbook and licence checks report no violation, README images stale=0 and the checker tests print OK |
| Strict validation | strict validation prints RESULT: PASSED with 0 errors and 0 warnings |
| Test host isolation | the gate at `24059b8c` without any mute reads 4076 tests in 345 suites passed with gate exit=0, and the system sound log names no test host during it. A planted reach ended its run with signal 9 and a planted sound with a message, both gate exit=1 |
| Review findings of the test host | a full gate on these edits before the commit `c7f4d060` reads 4076 tests in 345 suites passed with gate exit=0. A later gate of the same code with a tracing library failed with 15 issues, all in tests that wait on time, on a Mac with a load above 90. The cause is inferred and was not tested again |
| Temporary folder of a test host | not compiled in the test bundle, not run, no picture. The isolation file alone passed in a small program for a normal end, a killed run and a dead folder. The stand-in for `NSTemporaryDirectory()` of `4fe31314` passed in the same kind of program, and both changed test files parse |
| Hand-run checks without a model | not compiled in the test bundle, not run with a model, no picture. The changed Swift files parse. `TestHostIsolation.m` of `07ee6de9` compiled into a small program, which read the hint, left nothing after a normal end and removed the folder of a killed run at the next start. `requireLastingModelHome()` of `50984b51` ran in the same kind of program: it stopped in the temporary home and passed in a named one. The same call in the Cotypist comparison, `4a4b87fa`, parses and did not run |
| Clipboard of a test host | not compiled in the test bundle, not run there, no picture. In a small program with the isolation file of `6e094921` a text view pasted from the stand-in, the change count of the real clipboard stayed the same, and the stand-in was empty after the program ended |
| Typed keys and boards of the paste tests | not compiled in the test bundle, not run there, no picture. The typing code of `398821db` and the helpers of `eb097847` ran in a small program that posted nothing: six events in order with the right keys, shift, mark and text, and an empty board after the test was gone. The same program without the release, and with the earlier waits, found the text still there |
| Done-check | scratch/done-check.log ends RESULT: PASS |
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

- A program that opens the earlier library in the moment between the last comparison and the rename is not seen. The window is one system call long, and the notice about later use of the earlier version covers what it writes afterwards.
- The process check sees programs of the same user only. A library that another user's program writes to is refused earlier, because every file has to belong to the person.
- Test hosts of trees older than the support folder check still open the default folders. One of them wrote to the earlier library's database file on 2026-12-22 at 10:46:43, most likely by folding a pending log into it, and another left an empty database file beside the present library at 11:01:51. Both stop once those trees take this change.
- A test host is not kept from posting key and mouse events. Every test that types or sends a paste today hands over its own function for it, and a new test has to do the same. The unfiltered runs of `release.sh`, `release-preprod.sh`, `release-alpha.sh` and `RELEASE_CHECKLIST.md` reach every such test.
- A test host that is killed leaves its own clipboard behind in the clipboard server of macOS. Nobody else reads it.
- A test host still reads two user fonts, and its data change notices still reach a running app.
- A render or check that brings its own home folder keeps it, and whoever made that folder removes it. A command line tool that a test starts uses the temporary folder of the account. Its support folder is removed when the host ends.
- Files that earlier test runs left in the temporary folder were not removed by this change, except folders named after a test host or a loose program that no longer runs.
- The new notices are system alerts and have no picture in the screenshot set.
- 2026-12-22: the notice after the copy now lists the forgotten permissions with a button each, in `app/native/sources/native-app/identity-launch.swift`. The buttons were checked by tests with stand-ins, not against a running copy.
- The install, the first launch and the confirmation of the copied library stay with the operator, listed in `scratch/manual.md`.
<!-- /ANCHOR:limitations -->
