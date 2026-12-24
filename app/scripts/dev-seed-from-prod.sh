#!/usr/bin/env bash
# ───────────────────────────────────────────────────────────────
# COMPONENT: DEV SEED FROM PROD
# ───────────────────────────────────────────────────────────────
# SPDX-License-Identifier: Apache-2.0
set -euo pipefail

# Safely seed TranscriberDev from production data without touching production files.
#
# Default behavior:
# - Reads from ~/Library/Application Support/Skilled Transcriber
# - Writes to ~/Library/Application Support/TranscriberDev
# - Stages the current dev support dir first so unrelated dev-only files are preserved
# - Overlays production transcriber.db / sidecars and config.json into the staged temp directory
# - Validates the staged files
# - Clears the paths of the recordings in the staged library, so a delete in the dev app removes no production audio
# - Turns the post-meeting hook and the Markdown auto export off where they point at production
# - Backs up the current dev support dir
# - Swaps the staged directory into place
#
# Usage:
#   ./scripts/dev-seed-from-prod.sh
#   ./scripts/dev-seed-from-prod.sh --db-only
#   ./scripts/dev-seed-from-prod.sh --prod-dir "/path/to/Skilled Transcriber" --dev-dir "/path/to/TranscriberDev"
#   ./scripts/dev-seed-from-prod.sh --dry-run

# 1. CONFIGURATION
PROD_SUPPORT_DIR="${TRANSCRIBER_PROD_SUPPORT_DIR:-$HOME/Library/Application Support/Skilled Transcriber}"
DEV_SUPPORT_DIR="${TRANSCRIBER_DEV_SUPPORT_DIR:-$HOME/Library/Application Support/TranscriberDev}"
COPY_CONFIG=1
DRY_RUN=0
FORCE=0
SWAPPED_OLD_DEV=0
SEEDED_DEV=0

# 2. HELPERS
usage() {
  cat <<'EOF'
Safely seed TranscriberDev from production data.

Options:
  --prod-dir PATH   Override the production support directory.
  --dev-dir PATH    Override the dev support directory.
  --db-only         Copy only transcriber.db, not config.json. The dev config keeps its
                    settings, but a hook or an export folder of production is turned off.
  --dry-run         Print the planned actions without modifying files.
  --force           Continue even if Skilled Transcriber or TranscriberDev appears to be running.
  --help            Show this help text.
EOF
}

log() {
  printf '%s\n' "$*"
}

die() {
  printf 'ERROR: %s\n' "$*" >&2
  exit 1
}

resolve_path() {
  python3 - "$1" <<'PY'
from pathlib import Path
import sys

print(Path(sys.argv[1]).expanduser().resolve(strict=False))
PY
}

require_safe_support_dir() {
  local label="$1"
  local path="$2"
  local home_support
  home_support="$(resolve_path "$HOME/Library/Application Support")"

  [[ -n "$path" ]] || die "$label path resolved to empty string."
  [[ "$path" != "/" ]] || die "$label path cannot be /."
  [[ "$path" == "$home_support"/* ]] || die "$label path must live under $home_support."
}

running_processes() {
  # ps prints the whole path, and "Skilled Transcriber.app" has a space, so only the last path part counts.
  ps ax -o pid=,comm= | awk '{ count = split($0, part, "/"); name = part[count]; sub(/^ *[0-9]+ +/, "", name) }
    name ~ /^Transcriber(Dev[ABC]?)?$/ { print }'
}

run_or_echo() {
  if [[ "$DRY_RUN" -eq 1 ]]; then
    printf '[dry-run] '
    printf '%q ' "$@"
    printf '\n'
    return 0
  fi
  "$@"
}

validate_sqlite_db() {
  local db_path="$1"
  python3 - "$db_path" <<'PY'
import sqlite3
import sys

path = sys.argv[1]
conn = sqlite3.connect(path)
try:
    result = conn.execute("PRAGMA quick_check").fetchone()
finally:
    conn.close()

if not result or result[0].lower() != "ok":
    raise SystemExit(f"SQLite quick_check failed for {path}: {result!r}")
PY
}

validate_json_file() {
  local json_path="$1"
  python3 - "$json_path" <<'PY'
import json
import sys
from pathlib import Path

json.loads(Path(sys.argv[1]).read_text())
PY
}

# A dev meeting would otherwise land in the operator's export folder, and the live hook would file the
# production meeting that has the same id. A hook or folder of the dev app's own stays on.
switch_off_live_outputs() {
  local staged="$1"
  local production="$2"
  python3 - "$staged" "$production" <<'PY'
import json
import os
import sys


def place(value):
    """Return a path setting in the form a Mac disk compares it."""
    return os.path.realpath(os.path.expanduser(str(value or "").strip())).casefold()


staged, production = sys.argv[1:]
with open(staged, encoding="utf-8") as file:
    config = json.load(file)
try:
    with open(production, encoding="utf-8") as file:
        live = json.load(file)
except (OSError, ValueError) as error:
    print(f"Warning: the production config cannot be read, so check the hook and export of the dev app: {error}")
    sys.exit(0)
off = []
for switch, setting, name in (
    ("meeting_hook_enabled", "meeting_hook_path", "post-meeting hook"),
    ("auto_export_markdown_enabled", "auto_export_markdown_folder_path", "Markdown auto export"),
):
    if config.get(switch) and place(config.get(setting)) == place(live.get(setting)):
        config[switch] = False
        off.append(name)
if off:
    # Written in place, so the file keeps its mode. It can hold keys, and nothing of it is printed.
    with open(staged, "w", encoding="utf-8") as file:
        json.dump(config, file, ensure_ascii=False, indent=2)
        file.write("\n")
    print(f"Turned off in the dev app, because it points at production: {', '.join(off)}.")
PY
}

# The rows name the production audio by its full path, and the app deletes that file with its meeting.
# All paths go, because no row of a seeded library has a recording of the dev app.
forget_production_recordings() {
  local db_path="$1"
  python3 - "$db_path" <<'PY'
import sqlite3
import sys

conn = sqlite3.connect(sys.argv[1])
present = {row[1] for row in conn.execute("PRAGMA table_info(meetings)")}
columns = [name for name in ("saved_recording_path", "mic_audio_path", "system_audio_path") if name in present]
cleared = 0
if columns:
    with conn:
        cleared = conn.execute(
            f"UPDATE meetings SET {', '.join(f'{name} = NULL' for name in columns)} "
            f"WHERE {' OR '.join(f'{name} IS NOT NULL' for name in columns)}"
        ).rowcount
conn.close()
if cleared:
    print(f"Left out the recordings of {cleared} meeting(s), so the dev app can never delete production audio.")
PY
}

# 3. ARGUMENTS
while [[ $# -gt 0 ]]; do
  case "$1" in
    --prod-dir)
      [[ $# -ge 2 ]] || die "--prod-dir requires a path."
      PROD_SUPPORT_DIR="$2"
      shift 2
      ;;
    --dev-dir)
      [[ $# -ge 2 ]] || die "--dev-dir requires a path."
      DEV_SUPPORT_DIR="$2"
      shift 2
      ;;
    --db-only)
      COPY_CONFIG=0
      shift
      ;;
    --dry-run)
      DRY_RUN=1
      shift
      ;;
    --force)
      FORCE=1
      shift
      ;;
    --help|-h)
      usage
      exit 0
      ;;
    *)
      die "Unknown argument: $1"
      ;;
  esac
done

# 4. PATHS
PROD_SUPPORT_DIR="$(resolve_path "$PROD_SUPPORT_DIR")"
DEV_SUPPORT_DIR="$(resolve_path "$DEV_SUPPORT_DIR")"

require_safe_support_dir "Production support directory" "$PROD_SUPPORT_DIR"
require_safe_support_dir "Dev support directory" "$DEV_SUPPORT_DIR"
# A Mac disk finds one folder under several spellings, so the folders are compared and not only their names.
[[ "$PROD_SUPPORT_DIR" != "$DEV_SUPPORT_DIR" && ! "$PROD_SUPPORT_DIR" -ef "$DEV_SUPPORT_DIR" ]] || die "Production and dev support directories must differ."

# 5. STAGING
PROD_DB="$PROD_SUPPORT_DIR/transcriber.db"
PROD_DB_SHM="$PROD_SUPPORT_DIR/transcriber.db-shm"
PROD_DB_WAL="$PROD_SUPPORT_DIR/transcriber.db-wal"
PROD_CONFIG="$PROD_SUPPORT_DIR/config.json"
DEV_PARENT="$(dirname "$DEV_SUPPORT_DIR")"
TIMESTAMP="$(date +%Y%m%d-%H%M%S)"
BACKUP_DIR="${DEV_SUPPORT_DIR}.backup.${TIMESTAMP}"
ROLLOVER_DIR="${DEV_SUPPORT_DIR}.swap.${TIMESTAMP}"
if [[ "$DRY_RUN" -eq 1 ]]; then
  STAGE_DIR="${DEV_PARENT}/transcriber-dev-seed-stage.${TIMESTAMP}"
else
  mkdir -p "$DEV_PARENT"
  STAGE_DIR="$(mktemp -d "${DEV_PARENT}/transcriber-dev-seed-stage.XXXXXX")"
fi

# 6. CLEANUP
cleanup() {
  if [[ -d "$STAGE_DIR" ]]; then
    rm -rf "$STAGE_DIR"
  fi
  if [[ "$SWAPPED_OLD_DEV" -eq 1 && "$SEEDED_DEV" -eq 0 && -d "$ROLLOVER_DIR" && ! -e "$DEV_SUPPORT_DIR" ]]; then
    mv "$ROLLOVER_DIR" "$DEV_SUPPORT_DIR"
  fi
}

trap cleanup EXIT

# 7. PREFLIGHT
if [[ "$FORCE" -ne 1 ]]; then
  if running="$(running_processes)" && [[ -n "$running" ]]; then
    printf 'Refusing to seed while Skilled Transcriber or TranscriberDev is running:\n%s\n' "$running" >&2
    die "Quit both apps or rerun with --force."
  fi
fi

[[ -f "$PROD_DB" ]] || die "Production database not found at $PROD_DB."
if [[ "$COPY_CONFIG" -eq 1 && ! -f "$PROD_CONFIG" ]]; then
  log "Warning: production config.json was not found at $PROD_CONFIG. Continuing with DB only."
  COPY_CONFIG=0
fi

# 8. SEED
log "Seeding dev data with professional safety guards."
log "  Production: $PROD_SUPPORT_DIR"
log "  Dev:        $DEV_SUPPORT_DIR"
log "  Backup:     $BACKUP_DIR"
log "  Mode:       $([[ "$COPY_CONFIG" -eq 1 ]] && echo 'db + config' || echo 'db only')"

run_or_echo mkdir -p "$STAGE_DIR"
if [[ -d "$DEV_SUPPORT_DIR" ]]; then
  run_or_echo ditto "$DEV_SUPPORT_DIR" "$STAGE_DIR"
fi
# The dev library's own journal would be replayed over the production pages.
run_or_echo rm -f "$STAGE_DIR/transcriber.db" "$STAGE_DIR/transcriber.db-shm" "$STAGE_DIR/transcriber.db-wal"
run_or_echo ditto "$PROD_DB" "$STAGE_DIR/transcriber.db"
if [[ -f "$PROD_DB_SHM" ]]; then
  run_or_echo ditto "$PROD_DB_SHM" "$STAGE_DIR/transcriber.db-shm"
fi
if [[ -f "$PROD_DB_WAL" ]]; then
  run_or_echo ditto "$PROD_DB_WAL" "$STAGE_DIR/transcriber.db-wal"
fi
if [[ "$COPY_CONFIG" -eq 1 ]]; then
  run_or_echo ditto "$PROD_CONFIG" "$STAGE_DIR/config.json"
fi

# 9. VALIDATION
if [[ "$DRY_RUN" -eq 0 ]]; then
  forget_production_recordings "$STAGE_DIR/transcriber.db"
  validate_sqlite_db "$STAGE_DIR/transcriber.db"
  if [[ -f "$STAGE_DIR/config.json" ]]; then
    validate_json_file "$STAGE_DIR/config.json"
    # With --db-only this is the dev app's own config, which an earlier seed can have copied from production.
    if [[ -f "$PROD_CONFIG" ]]; then
      switch_off_live_outputs "$STAGE_DIR/config.json" "$PROD_CONFIG"
    fi
  fi
else
  log "[dry-run] leave out the paths of the production recordings"
  log "[dry-run] turn off a post-meeting hook and a Markdown auto export that point at production"
fi

# 10. SWAP
if [[ -d "$DEV_SUPPORT_DIR" ]]; then
  run_or_echo ditto "$DEV_SUPPORT_DIR" "$BACKUP_DIR"
  run_or_echo mv "$DEV_SUPPORT_DIR" "$ROLLOVER_DIR"
  if [[ "$DRY_RUN" -eq 0 ]]; then
    SWAPPED_OLD_DEV=1
  fi
fi

run_or_echo mv "$STAGE_DIR" "$DEV_SUPPORT_DIR"
if [[ "$DRY_RUN" -eq 0 ]]; then
  SEEDED_DEV=1
fi

if [[ -d "$ROLLOVER_DIR" ]]; then
  run_or_echo rm -rf "$ROLLOVER_DIR"
fi

trap - EXIT
cleanup

# 11. SUMMARY
log ""
if [[ "$DRY_RUN" -eq 1 ]]; then
  log "Dry run complete. No files were modified."
else
  log "Seed complete."
  if [[ -d "$BACKUP_DIR" ]]; then
    log "To restore the previous dev state:"
    log "  rm -rf \"$DEV_SUPPORT_DIR\""
    log "  ditto \"$BACKUP_DIR\" \"$DEV_SUPPORT_DIR\""
  else
    log "No previous dev support directory existed, so no backup was needed."
  fi
fi
