#!/usr/bin/env bash
# ───────────────────────────────────────────────────────────────
# COMPONENT: APP INSTALL TEST
# ───────────────────────────────────────────────────────────────
# SPDX-License-Identifier: Apache-2.0
# Runs the install step of app.sh against folders of its own: a home, an Applications folder and a
# small stand-in app. It never reads or writes the real ones and never opens an app. The running
# app cases start a small program of their own from a stand-in bundle and use the real check.
#
# Exit Codes:
#   0 - Every case holds
#   1 - A case failed

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly SCRIPT_DIR
EARLIER="$(printf 'TXVlc2xp' | base64 -D)"
readonly EARLIER
readonly NAME="Skilled Transcriber"
WORK="$(mktemp -d)"
readonly WORK
# A program that only waits, so a case can run it from inside a stand-in bundle.
readonly SLEEPER="${WORK}/sleeper"
printf '#include <unistd.h>\nint main(void) { return sleep(120) != 0; }\n' > "${WORK}/sleeper.c"
/usr/bin/cc -o "${SLEEPER}" "${WORK}/sleeper.c"
started=""
cleanup() { [[ -z "${started}" ]] || kill "${started}" 2>/dev/null || true; rm -rf "${WORK}"; }
trap cleanup EXIT
failures=0

check() {
  local text="$1"
  shift
  if "$@"; then echo "ok    ${text}"; else echo "FAIL  ${text}"; failures=$((failures + 1)); fi
}

# A fresh home with a staged stand-in app that carries a valid local signature.
new_case() {
  ROOT="$(mktemp -d)"
  SUPPORT="${ROOT}/home/Library/Application Support/${NAME}"
  BACKUPS="${ROOT}/home/Library/Application Support/${NAME} Backups"
  EARLIER_SUPPORT="${ROOT}/home/Library/Application Support/${EARLIER}"
  APPS="${ROOT}/Applications"
  mkdir -p "${ROOT}/home/Library/Application Support" "${APPS}"
  make_app "${ROOT}/cache/stage/${NAME}.app" new
}

# make_app <bundle> <version> [bundle id] [executable name]
make_app() {
  local id="${3:-com.skilled.transcriber}" name="${4:-Transcriber}"
  mkdir -p "$1/Contents/MacOS"
  cp "${SLEEPER}" "$1/Contents/MacOS/${name}"
  /usr/libexec/PlistBuddy -c "Add :CFBundleIdentifier string ${id}" -c "Add :CFBundleExecutable string ${name}" \
    -c "Add :CFBundleShortVersionString string $2" "$1/Contents/Info.plist" >/dev/null
  codesign --force --sign - "$1" 2>/dev/null
}

run_install() {
  HOME="${ROOT}/home" TRANSCRIBER_APPLICATIONS_DIR="${APPS}" TRANSCRIBER_CACHE="${ROOT}/cache" TRANSCRIBER_NO_OPEN=1 \
    bash -c '
      source "$1/app.sh"
      # The stand-in holds none of the features the real check looks for.
      verify_app() { :; }
      eval "${TEST_HOOK:-}"
      shift
      main install "$@"' _ "${SCRIPT_DIR}" "$@" 2>&1
}

tree() { (cd "$1" && find . -type f -exec shasum {} + | sort); }
absent() { [[ ! -e "$1" ]]; }
says() { [[ "${output}" == *"$1"* ]]; }
lacks() { [[ "${output}" != *"$1"* ]]; }

echo "== the earlier folder is there and the current one is not"
new_case
mkdir -p "${EARLIER_SUPPORT}"
echo '{"kept": 1}' > "${EARLIER_SUPPORT}/config.json"
before="$(tree "${EARLIER_SUPPORT}")"
output="$(run_install --dry-run)"
check "a dry run passes" says "Dry run"
check "a dry run makes no backup folder" absent "${BACKUPS}"
check "a dry run installs nothing" absent "${APPS}/${NAME}.app"
output="$(run_install)"
check "the app is installed" test -d "${APPS}/${NAME}.app"
check "the current support folder is not made" absent "${SUPPORT}"
check "the earlier folder keeps every byte" test "${before}" = "$(tree "${EARLIER_SUPPORT}")"
check "the earlier config is backed up" compgen -G "${BACKUPS}/earlier-config-*.json"
check "settings wait for the first launch" says "no config yet"

echo "== the current folder is there and the earlier one is not"
new_case
mkdir -p "${SUPPORT}"
echo '{"kept": 1}' > "${SUPPORT}/config.json"
make_app "${APPS}/${NAME}.app" old
output="$(run_install)"
check "the config is backed up" grep -qs '"kept": 1' "${BACKUPS}"/config-*.json
check "missing settings are added" grep -q auto_record_detected_meeting_platforms "${SUPPORT}/config.json"
check "a kept setting stays" grep -q '"kept": 1' "${SUPPORT}/config.json"
check "the replaced app is backed up" compgen -G "${BACKUPS}/${NAME}-*.app"
check "the way back is printed" says "To undo: quit"
check "the earlier folder is not made" absent "${EARLIER_SUPPORT}"

echo "== a clean Mac"
new_case
output="$(run_install)"
check "a missing config is no error" says "Installed."
check "no support folder is made" absent "${SUPPORT}"
check "no command to restore a missing app is printed" lacks "To undo"
# A second install in the same minute would meet its own backup, so this one gets another stamp.
output="$(date() { echo 2030-01-01-0000; }; export -f date; run_install)"
check "a replaced app has its way back" says "To undo: quit"
check "no command to restore a missing config is printed" lacks "and: cp"

echo "== an earlier app is installed"
new_case
make_app "${APPS}/${EARLIER}.app" old
output="$(run_install)"
check "the earlier app stays" test -d "${APPS}/${EARLIER}.app"
check "the way back to the earlier app is printed" says "To go back to the earlier app"
check "the record names both signatures" test "$(grep -c '^Identifier=' "${BACKUPS}"/install-*.txt)" -ge 2

echo "== an earlier build sits at the current path"
new_case
make_app "${APPS}/${NAME}.app" old "test.earlier" "${EARLIER}"
output="$(run_install)"
check "the way back restores the earlier app in its place" says "That puts the earlier app back"
check "it says where new work stays" says "New work stays in '${SUPPORT}'"
check "it says that later work is not copied" says "does not copy it"

# refuses <text> <bundle> <executable> [link]: the install must stop while that program runs.
refuses() {
  local text="$1" bundle="$2" name="$3" link="${4:-}" before status=0
  before="$(tree "${APPS}")"
  if [[ -n "${link}" ]]; then
    ln -s "${bundle}/Contents/MacOS/${name}" "${link}"
    "${link}" &
  else
    "${bundle}/Contents/MacOS/${name}" &
  fi
  started=$!
  sleep 0.5
  output="$(run_install)" || status=$?
  kill "${started}" && wait "${started}" 2>/dev/null || true
  started=""
  check "${text}: the install is refused" test "${status}" = 2
  check "${text}: nothing is replaced" test "${before}" = "$(tree "${APPS}")"
  check "${text}: no backup is made" absent "${BACKUPS}"
}

echo "== a running app"
new_case
make_app "${APPS}/${NAME}.app" old
refuses "the current app" "${APPS}/${NAME}.app" Transcriber
new_case
make_app "${APPS}/${NAME}.app" old "test.earlier" "${EARLIER}"
refuses "an earlier build at the current path" "${APPS}/${NAME}.app" "${EARLIER}"
new_case
make_app "${APPS}/${EARLIER}.app" old "test.earlier" "${EARLIER}"
refuses "an earlier app beside it" "${APPS}/${EARLIER}.app" "${EARLIER}"
new_case
make_app "${APPS}/${NAME}.app" old
cp "${SLEEPER}" "${APPS}/${NAME}.app/Contents/MacOS/transcriber-cli"
refuses "a command started through a link" "${APPS}/${NAME}.app" transcriber-cli "${ROOT}/command"
output="$(run_install)"
check "the install passes once it has stopped" says "Installed."

echo "== the bundle was replaced under its running app"
new_case
make_app "${APPS}/${NAME}.app" old
"${APPS}/${NAME}.app/Contents/MacOS/Transcriber" &
started=$!
sleep 0.5
rm -rf "${APPS}/${NAME}.app"
make_app "${APPS}/${NAME}.app" new
status=0
output="$(run_install)" || status=$?
check "the install is refused" test "${status}" = 2
rm -rf "${APPS}/${NAME}.app"
status=0
output="$(run_install)" || status=$?
check "it is refused as well when the bundle is gone" says "is running, maybe with a recording"
kill "${started}" && wait "${started}" 2>/dev/null || true
started=""

echo "== an app opened during the install"
new_case
make_app "${APPS}/${NAME}.app" old
before="$(tree "${APPS}")"
status=0
# The first check passes, then the backup step takes the place of a person who opens the app.
output="$(TEST_HOOK='ditto() { command ditto "$@"; "${APP}/Contents/MacOS/Transcriber" >/dev/null 2>&1 & echo $! > "${HOME}/pid"; sleep 0.5; }' run_install)" || status=$?
kill "$(cat "${ROOT}/home/pid")" 2>/dev/null || true
check "the install stops before it replaces the app" test "${status}" = 2
check "the running app keeps its files" test "${before}" = "$(tree "${APPS}")"

if (( failures > 0 )); then
  echo "${failures} case(s) failed"
  exit 1
fi
echo "install test passed"
