#!/usr/bin/env bash
# ───────────────────────────────────────────────────────────────
# COMPONENT: DEV SEED TEST
# ───────────────────────────────────────────────────────────────
# SPDX-License-Identifier: Apache-2.0
# Runs dev-seed-from-prod.sh in a home folder made for the test, with invented libraries and a
# stand-in for ps. It never reads a real library and never looks at the running apps.
#
# Exit Codes:
#   0 - Every case holds
#   1 - A case failed

set -euo pipefail

SCRIPTS="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly SCRIPTS
WORK="$(mktemp -d)"
readonly WORK
trap 'rm -rf "${WORK}"' EXIT
readonly SUPPORT="${WORK}/home/Library/Application Support"
failures=0

check() {
  local text="$1"
  shift
  if "$@"; then echo "ok    ${text}"; else echo "FAIL  ${text}"; failures=$((failures + 1)); fi
}

# library <folder> <text>: a library with one title and no journal files, as after a restored backup.
# A third argument leaves a filled journal behind, as a killed app does.
library() {
  mkdir -p "$1"
  python3 -I - "$1" "$2" "${3:-}" <<'PY'
import pathlib, shutil, sqlite3, sys
folder, text, journal = pathlib.Path(sys.argv[1]), sys.argv[2], sys.argv[3]
work = folder / "work.db"
db = sqlite3.connect(work)
db.execute("PRAGMA journal_mode=WAL")
db.execute("CREATE TABLE meetings (title TEXT)")
db.executemany("INSERT INTO meetings VALUES (?)", [(text,)] * 200)
db.commit()
if not journal:
    db.close()
for name in ("work.db", "work.db-wal", "work.db-shm") if journal else ("work.db",):
    shutil.copy(folder / name, folder / name.replace("work", "transcriber"))
PY
  rm -f "$1"/work.db*
  echo '{}' > "$1/config.json"
}

seed() {
  mkdir -p "${WORK}/bin"
  printf '#!/bin/sh\ncat <<"LIST"\n%s\nLIST\n' "$1" > "${WORK}/bin/ps"
  chmod +x "${WORK}/bin/ps"
  shift
  HOME="${WORK}/home" PATH="${WORK}/bin:${PATH}" TRANSCRIBER_PROD_SUPPORT_DIR="" TRANSCRIBER_DEV_SUPPORT_DIR="" \
    bash "${SCRIPTS}/dev-seed-from-prod.sh" "$@" > "${WORK}/output" 2>&1
}
fails_with() { local text="$1"; shift; ! seed "$@" && grep -q "${text}" "${WORK}/output"; }
refuses() { fails_with "Refusing to seed" "$@"; }
titles() { python3 -I -c 'import sqlite3,sys; print(*{r[0] for r in sqlite3.connect(sys.argv[1]).execute("SELECT title FROM meetings")})' "$1"; }

library "${SUPPORT}/Skilled Transcriber" production
library "${SUPPORT}/TranscriberDev" development journal
check "the dev library has a journal to begin with" test -s "${SUPPORT}/TranscriberDev/transcriber.db-wal"

readonly APPS="/Applications"
check "a running app is seen behind the space in its path" \
  refuses "  501 ${APPS}/Skilled Transcriber.app/Contents/MacOS/Transcriber" --dry-run
check "a running dev app is seen" refuses "  502 ${APPS}/TranscriberDev.app/Contents/MacOS/TranscriberDev" --dry-run
check "another program with the word in its path is not" \
  seed "  503 ${APPS}/Skilled Transcriber.app/Contents/MacOS/transcriber-cli" --dry-run
check "a dry run leaves the dev library" test -s "${SUPPORT}/TranscriberDev/transcriber.db-wal"

if [[ "${SUPPORT}/Skilled Transcriber" -ef "${SUPPORT}/skilled transcriber" ]]; then
  check "the production folder in other capitals is no dev folder" \
    fails_with "must differ" "  504 /sbin/launchd" --dev-dir "${SUPPORT}/skilled transcriber"
  check "the production library is untouched" \
    test "$(titles "${SUPPORT}/Skilled Transcriber/transcriber.db")$(find "${SUPPORT}" -name '*.backup.*')" = production
fi

check "the seed runs" seed "  504 /sbin/launchd"
check "the dev library holds the production rows only" \
  test "$(titles "${SUPPORT}/TranscriberDev/transcriber.db")" = production

# The production hook and export folder must not work for the dev app.
config() {
  python3 -I - "$1" "$2" "$3" <<'PY'
import json, sys
path, hook, folder = sys.argv[1:]
json.dump({"meeting_hook_enabled": True, "meeting_hook_path": hook, "auto_export_markdown_enabled": True,
           "auto_export_markdown_folder_path": folder, "user_name": "Zoë"}, open(path, "w", encoding="utf-8"))
PY
  chmod 600 "$1"
}
switches() {
  python3 -I - "$1" <<'PY'
import json, sys
config = json.load(open(sys.argv[1], encoding="utf-8"))
print(config["meeting_hook_enabled"], config["auto_export_markdown_enabled"], config["user_name"] == "Zoë")
PY
}
readonly LIVE="${SUPPORT}/Skilled Transcriber/config.json"
readonly DEV="${SUPPORT}/TranscriberDev/config.json"
config "${LIVE}" /live/hook.py /live/meeting-notes
cp "${LIVE}" "${WORK}/live-before.json"
check "the seed runs with a live hook and export" seed "  504 /sbin/launchd"
check "both are off in the dev app and nothing else changed" test "$(switches "${DEV}")" = "False False True"
check "the output says so" grep -q "Turned off in the dev app.*post-meeting hook, Markdown auto export" "${WORK}/output"
check "the dev config stays private" test "$(stat -f %Lp "${DEV}")" = 600
check "the production config is untouched" cmp -s "${LIVE}" "${WORK}/live-before.json"
config "${DEV}" /live/hook.py /dev/exports
check "a seed of the library alone runs" seed "  504 /sbin/launchd" --db-only
check "it turns off a live hook of an earlier seed and keeps a folder of the dev app" \
  test "$(switches "${DEV}")" = "False True True"

# The app deletes the file a row names, so no row of the dev library may name a production recording.
recordings() {
  python3 -I - "$@" <<'PY'
import sqlite3, sys
db = sqlite3.connect(sys.argv[1])
if len(sys.argv) > 2:
    for column in ("saved_recording_path", "mic_audio_path", "system_audio_path"):
        db.execute(f"ALTER TABLE meetings ADD COLUMN {column} TEXT")
    db.execute("UPDATE meetings SET saved_recording_path=? WHERE rowid % 2", (sys.argv[2],))
    db.execute("UPDATE meetings SET mic_audio_path=?, system_audio_path=? WHERE rowid % 3 = 0", (sys.argv[2],) * 2)
    db.commit()
print(db.execute("SELECT count(saved_recording_path) + count(mic_audio_path) + count(system_audio_path) FROM meetings")
      .fetchone()[0])
PY
}
readonly AUDIO="${SUPPORT}/Skilled Transcriber/meeting-recordings/a.m4a"
mkdir -p "$(dirname "${AUDIO}")"
echo sound > "${AUDIO}"
named="$(recordings "${SUPPORT}/Skilled Transcriber/transcriber.db" "${AUDIO}")"
for option in "" --db-only; do
  # shellcheck disable=SC2086
  check "a library with recordings is seeded ${option}" seed "  504 /sbin/launchd" ${option}
  check "no row of the dev library names a recording" \
    test "$(recordings "${SUPPORT}/TranscriberDev/transcriber.db")" = 0
  check "the output says so" grep -q "Left out the recordings of 133 meeting" "${WORK}/output"
done
check "the dev library still has every row" \
  test "$(python3 -I -c 'import sqlite3,sys; print(sqlite3.connect(sys.argv[1]).execute("SELECT count(*) FROM meetings").fetchone()[0])' "${SUPPORT}/TranscriberDev/transcriber.db")" = 200
check "the production library and its recording are untouched" \
  test "$(recordings "${SUPPORT}/Skilled Transcriber/transcriber.db")$(cat "${AUDIO}")" = "${named}sound"

if (( failures > 0 )); then
  echo "${failures} case(s) failed"
  exit 1
fi
echo "dev seed test passed"
