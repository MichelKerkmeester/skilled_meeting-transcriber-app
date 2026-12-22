#!/usr/bin/env bash
# ───────────────────────────────────────────────────────────────
# COMPONENT: CHECK LICENSES
# ───────────────────────────────────────────────────────────────
# SPDX-License-Identifier: Apache-2.0
# Checks the licence and notice layout of the flattened fork tree: required
# licence files exist, the top-level THIRD-PARTY-NOTICES file exists, every
# Package.resolved pin is credited in the About acknowledgements source and in
# that notices file, the main third-party components are named, no third-party
# copyright line credits this product and every path in the notices exists.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PKG_RESOLVED="${ROOT}/app/native/Package.resolved"
ABOUT_SOURCE="${ROOT}/app/native/sources/native-app/about-acknowledgements.swift"
NOTICES_FILE="${NOTICES_FILE:-${ROOT}/THIRD-PARTY-NOTICES}"
DRAFT_NOTICES_HINT="specs/system/010-app-fork-improvements/079-public-release-and-licensing/scratch/THIRD-PARTY-NOTICES"

missing=0
uncovered=0

check_file() {
  local path="$1"
  if [[ ! -s "${ROOT}/${path}" ]]; then
    echo "missing ${path}"
    missing=$((missing + 1))
  fi
}

for path in \
  LICENSE \
  app/LICENSE \
  app/NOTICE \
  app/native/sources/transcriber-core/qwen3-asr/LICENSE-Apache-2.0 \
  app/native/sources/native-app/resources/licenses/Apache-2.0.txt \
  app/native/sources/native-app/resources/licenses/AI-Elements-NOTICE.txt \
  app/native/sources/native-app/resources/licenses/AI-Elements-LICENSE \
  app/native/sources/native-app/resources/licenses/Phosphor-Icons-MIT.txt \
  app/native/sources/gemma-audio-evaluation/LICENSE \
  app/native/sources/transcriber-llm/LICENSE \
  app/native/sources/native-app/resources/licenses/MLX-Swift-MIT.txt \
  app/native/sources/native-app/resources/licenses/MLX-Swift-LM-MIT.txt \
  app/native/sources/native-app/resources/licenses/Swift-Transformers-Apache-2.0.txt \
  app/native/sources/native-app/resources/licenses/XGrammar-Apache-2.0.txt \
  app/native/sources/native-app/resources/licenses/XGrammar-NOTICE.txt \
  app/native/sources/native-app/resources/licenses/Phonon-2.5-CC-BY-4.0.txt \
  app/native/sources/native-app/resources/licenses/Phonon-2.5-NOTICE.txt \
  app/native/sources/native-app/resources/fonts/OFL.txt \
  app/native/sources/transcriber-core/resources/ZIPFoundation-LICENSE.txt \
  app/native/sources/transcriber-core/resources/med-asr/LICENSE.txt \
  app/native/sources/transcriber-core/resources/med-asr/PROHIBITED_USE_POLICY.txt
do
  check_file "${path}"
done

check_contains() {
  local path="$1" text="$2"
  if ! grep -qiF -- "${text}" "${ROOT}/${path}"; then
    echo "missing text '${text}' in ${path}"
    missing=$((missing + 1))
  fi
}

# First-party code is Apache-2.0. The root LICENSE is the unmodified Apache
# text, and the root NOTICE names the copyright holder and carries the upstream
# MIT notice, which must survive byte for byte.
check_contains "LICENSE" "Apache License"
check_contains "LICENSE" "Version 2.0, January 2004"
if grep -qF -- "Permission is hereby granted" "${ROOT}/LICENSE" 2>/dev/null; then
  echo "LICENSE must stay the Apache text; the upstream MIT notice belongs in NOTICE"
  missing=$((missing + 1))
fi
check_file NOTICE
check_contains "NOTICE" "Skilled Transcriber"
check_contains "NOTICE" "Copyright 2026 Michel Kerkmeester"
check_contains "NOTICE" "Based on work by Pranav Hari"
if [[ -s "${ROOT}/NOTICE" && -s "${ROOT}/app/LICENSE" ]]; then
  if ! python3 -I - "${ROOT}/NOTICE" "${ROOT}/app/LICENSE" <<'PY'
import sys

notice = open(sys.argv[1], encoding="utf-8").read()
upstream = open(sys.argv[2], encoding="utf-8").read().rstrip("\n")
sys.exit(0 if upstream in notice else 1)
PY
  then
    echo "NOTICE does not reproduce the upstream MIT notice of app/LICENSE verbatim"
    missing=$((missing + 1))
  fi
fi
check_contains "app/LICENSE" "MIT License"
check_contains "app/LICENSE" "Copyright (c) 2026 Pranav Hari"
check_contains "app/LICENSE" "Permission is hereby granted"
if grep -qF -- "Michel Kerkmeester" "${ROOT}/app/LICENSE" 2>/dev/null; then
  echo "app/LICENSE must stay the upstream-only copy"
  missing=$((missing + 1))
fi
check_contains "app/NOTICE" "FluidAudio"
check_contains "app/NOTICE" "Apache License"
check_contains "app/NOTICE" "AI Elements"
check_contains "app/NOTICE" "SwiftTerm"
check_contains "app/NOTICE" "Parakeet"

if [[ ! -s "${PKG_RESOLVED}" ]]; then
  echo "missing app/native/Package.resolved"
  missing=$((missing + 1))
fi

pins=""
if [[ -s "${PKG_RESOLVED}" ]]; then
  pins="$(python3 -I - "${PKG_RESOLVED}" <<'PY'
import json
import sys

data = json.load(open(sys.argv[1], encoding="utf-8"))
for pin in data.get("pins", []):
    identity = pin.get("identity", "")
    location = pin.get("location", "")
    if identity:
        print(f"{identity}\t{location}")
PY
)"
fi
pin_count=0
while IFS=$'\t' read -r identity location; do
  [[ -n "${identity}" ]] || continue
  pin_count=$((pin_count + 1))
  if [[ ! -f "${ABOUT_SOURCE}" ]] || ! grep -qF -- "\"${identity}\"" "${ABOUT_SOURCE}"; then
    echo "about acknowledgements missing package pin ${identity}"
    uncovered=$((uncovered + 1))
  fi
done <<< "${pins}"

notice_file=""
if [[ "${NOTICES_FILE}" == "${ROOT}/THIRD-PARTY-NOTICES" ]]; then
  notice_kind="root"
else
  notice_kind="override"
fi
if [[ -s "${NOTICES_FILE}" ]]; then
  notice_file="${NOTICES_FILE}"
else
  notice_kind="missing"
  echo "missing THIRD-PARTY-NOTICES at repository root (phase 1 draft: ${DRAFT_NOTICES_HINT}; set NOTICES_FILE to check that draft or another path)"
  missing=$((missing + 1))
fi

if [[ -n "${notice_file}" ]]; then
  while IFS=$'\t' read -r identity location; do
    [[ -n "${identity}" ]] || continue
    needle="${identity}"
    if [[ "${identity}" == "h" ]]; then
      needle="${location}"
    fi
    if ! grep -qiF -- "${needle}" "${notice_file}"; then
      echo "notices missing package pin ${identity}"
      uncovered=$((uncovered + 1))
    fi
  done <<< "${pins}"
fi

for name in \
  "Skilled Transcriber" "Pranav Hari" "FluidAudio" "Qwen3" "Apache" "AI Elements" "Vercel" \
  "Phosphor" "Gemma" "Hugging Face" "SwiftTerm" "LLM.swift" "WhisperKit" \
  "Meeting Transcriber" "ZIPFoundation" "swift-argument-parser" "Sparkle" \
  "dtln" "LocalVQE" "Parakeet" "Phonon" "MedASR" "Inter" "XGrammar" "MLX" \
  "THIRD-PARTY-NOTICES"
do
  if [[ ! -f "${ABOUT_SOURCE}" ]] || ! grep -qiF -- "${name}" "${ABOUT_SOURCE}"; then
    echo "about acknowledgements missing ${name}"
    uncovered=$((uncovered + 1))
  fi
done

# A name on the right line and a path that still exists need more than a search for one word.
if [[ "${notice_kind}" == "root" ]] && ! python3 -I "${ROOT}/scripts/checks/check_notice_lines.py" --root "${ROOT}"; then
  missing=$((missing + 1))
fi

echo "pins=${pin_count}"
echo "notices_source=${notice_kind}"
if [[ -z "${notice_file}" ]]; then
  echo "notices=missing"
elif [[ "${uncovered}" -eq 0 ]]; then
  echo "notices=complete"
else
  echo "notices=missing${uncovered}"
fi
echo "missing=${missing}"
if [[ "${missing}" -ne 0 || "${uncovered}" -ne 0 ]]; then
  exit 1
fi
