#!/usr/bin/env bash
# ───────────────────────────────────────────────────────────────
# COMPONENT: TRANSCRIBER SPM CACHE
# ───────────────────────────────────────────────────────────────
# SPDX-License-Identifier: Apache-2.0

# Shared SwiftPM scratch-path resolution for local Transcriber builds.
#
# Resolution precedence, unless disabled:
#   1. TRANSCRIBER_SWIFTPM_SCRATCH_PATH, when explicitly set
#   2. TRANSCRIBER_EXTERNAL_SPM_CACHE_ROOT/<channel>, when that root exists
#   3. ~/Library/Caches/transcriber-spm/<channel>
#
# TRANSCRIBER_DISABLE_SWIFTPM_SCRATCH_PATH=1 takes precedence over all other path
# settings and lets SwiftPM use the package-local .build directory.

[[ -n "${_TRANSCRIBER_SPM_CACHE_LOADED:-}" ]] && return 0
_TRANSCRIBER_SPM_CACHE_LOADED=1

transcriber_spm_scratch_disabled() {
  [[ "${TRANSCRIBER_DISABLE_SWIFTPM_SCRATCH_PATH:-0}" == "1" ]]
}

transcriber_default_spm_cache_root() {
  local external_root="${TRANSCRIBER_EXTERNAL_SPM_CACHE_ROOT:-}"
  if [[ -n "$external_root" && -d "$external_root" ]]; then
    printf '%s\n' "$external_root"
  else
    printf '%s\n' "$HOME/Library/Caches/transcriber-spm"
  fi
}

transcriber_resolve_spm_scratch_path() {
  local channel="${1:-dev}"
  if [[ -n "${TRANSCRIBER_SWIFTPM_SCRATCH_PATH:-}" ]]; then
    printf '%s\n' "$TRANSCRIBER_SWIFTPM_SCRATCH_PATH"
    return 0
  fi
  if [[ -n "${TRANSCRIBER_SWIFTPM_SCRATCH_CHANNEL:-}" ]]; then
    channel="$TRANSCRIBER_SWIFTPM_SCRATCH_CHANNEL"
  fi
  printf '%s/%s\n' "$(transcriber_default_spm_cache_root)" "$channel"
}

transcriber_worktree_spm_scratch_channel() {
  local channel="${1:-dev}"
  local root="${2:-$PWD}"
  local root_name
  local root_hash
  root_name="$(basename "$root")"
  root_hash="$(printf '%s' "$root" | cksum | awk '{print $1}')"
  printf 'worktrees/%s-%s/%s\n' "$root_name" "$root_hash" "$channel"
}

transcriber_spm_artifacts_dir() {
  local package_dir="$1"
  local scratch_path="${2:-}"
  if [[ -n "$scratch_path" ]]; then
    printf '%s/artifacts\n' "$scratch_path"
  else
    printf '%s/.build/artifacts\n' "$package_dir"
  fi
}
