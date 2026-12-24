#!/usr/bin/env bash
# ───────────────────────────────────────────────────────────────
# COMPONENT: CHECK NOTES PAGE
# ───────────────────────────────────────────────────────────────
# SPDX-License-Identifier: Apache-2.0
# Compiles the notes page alone, without the app, a window or a package, and runs the named cases
# and seeded random edits over every command. A failure prints its seed, its step and the notes.
# It also puts a limit on the time of a key and a command in a long list.
# Usage: check_notes_page.sh [seeds] [steps per seed] [first seed]
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SOURCES="${ROOT}/app/native/sources/native-app"
TESTS="${ROOT}/app/native/tests/transcriber-tests"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/notes-page.XXXXXX")"
trap 'rm -rf "${WORK}"' EXIT

cat >"${WORK}/main.swift" <<'SWIFT'
import Foundation

let arguments = CommandLine.arguments.dropFirst().compactMap { UInt64($0) }
let cases = NotesPageCase.all.compactMap { $0.problem() }
cases.forEach { print("case \($0)") }
let run = NotesPageRandomRun(seeds: arguments[2]..<(arguments[2] + arguments[0]), stepsPerSeed: Int(arguments[1]))
run.failures.prefix(25).forEach { print($0) }
let missed = NotesPageRandomRun.knownActions.subtracting(run.actionNames).sorted()
if !missed.isEmpty { print("never run: \(missed.joined(separator: ", "))") }
let slow = NotesPageTime.problems()
slow.forEach { print("slow: \($0)") }
print("cases=\(NotesPageCase.all.count) failed=\(cases.count) steps=\(run.steps) exact=\(run.exactSteps)/\(run.textSteps) seeds_failed=\(run.failures.count) slow=\(slow.count) slash_menus=\(run.slashMenusUsed)")
exit(cases.isEmpty && run.failures.isEmpty && missed.isEmpty && slow.isEmpty && run.slashMenusUsed > 0 ? 0 : 1)
SWIFT

nice -n 15 xcrun swiftc -O -swift-version 5 -o "${WORK}/check" \
  "${SOURCES}/notes-block-document.swift" "${SOURCES}/notes-block-interactions.swift" "${SOURCES}/notes-block-page.swift" \
  "${TESTS}/notes-page-run.swift" "${TESTS}/notes-page-cases.swift" "${WORK}/main.swift"
nice -n 15 "${WORK}/check" "${1:-60}" "${2:-80}" "${3:-1}"
