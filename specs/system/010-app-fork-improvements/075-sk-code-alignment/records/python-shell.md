# Python and shell audit against the existing checklists

Checked on 2026-12-18 from the repository root at head `2a15bfa9`. The shared checklists are `.skilled/skills/sk-code/sk-code-skilled/assets/checklists/python-checklist.md` and `shell-checklist.md` in the Skilled checkout. Line numbers below refer to those files.

## Shell

### Checklist gaps

| Checklist line | Rule | Result | Disposition |
|---|---|---|---|
| `shell-checklist.md:47` | Portable bash shebang | Pass across all 35 `app/scripts/*.sh` and 3 root `scripts/*.sh` files | None |
| `shell-checklist.md:58` | COMPONENT header after the shebang | Pass, `convention_check.py app` prints `header-missing=0` over 56 files and `convention_check.py scripts` prints `header-missing=0` over 10 files | None |
| `shell-checklist.md:73` | Strict mode `set -euo pipefail` immediately after the header | Gap in 5 files under `app/scripts/`. `localvqe_runtime.sh`, `muesli_spm_cache.sh` and `release_publication_gate.sh` are sourced helpers, and adding strict options there would change the caller. `monitor-memory.sh` and `sample_core_test_hang.sh` are standalone monitors, and `sample_core_test_hang.sh` sets only `set -u` | Decision: the three sourced helpers stay without strict options because strict mode belongs to the caller. The two standalone monitors stay unchanged in this packet and wait for a later shell cleanup |
| `shell-checklist.md:90` | All variable expansions quoted | No SC2086 finding in the ShellCheck run over `app/scripts/*.sh` | None |
| `shell-checklist.md:110` and `:116` | No commented-out code, WHY comments only | The convention checker comment rules read `comment-lowercase=0`, `comment-trailing=0`, `comment-issue-id=0` and `comment-history=0` over `app/scripts` (56 files) and `scripts` (10 files) | None |
| `shell-checklist.md:283` | Script passes ShellCheck without warnings | Gap: 18 findings over `app/scripts/*.sh` plus 1 in `scripts/fork.sh:44` (`SC2155`). Every finding is listed below with its disposition | Decision: the `SC1091` notes are informational because default ShellCheck does not follow sourced files, the `SC2162` notes are interactive release prompts, the `SC2034`, `SC2155` and `SC2295` findings are recorded as deferred cleanup outside this packet |

### ShellCheck findings

Command run: `shellcheck -f gcc app/scripts/*.sh` from the repository root. It exited 1 with these 18 findings, and `shellcheck -f gcc scripts/*.sh` added one finding in `scripts/fork.sh:44` (`SC2155`, current working directory is `readonly TREE_ID="$(...)"`). All findings break `shell-checklist.md:283`.

```text
app/scripts/build_native_app.sh:10:8: note: Not following: ./scripts/muesli_spm_cache.sh was not specified as input (see shellcheck -x). [SC1091]
app/scripts/build_native_app.sh:11:8: note: Not following: ./scripts/localvqe_runtime.sh was not specified as input (see shellcheck -x). [SC1091]
app/scripts/create_dmg.sh:160:1: warning: attempt appears unused. Verify use (or export if used externally). [SC2034]
app/scripts/release-alpha.sh:32:8: note: Not following: ./scripts/muesli_spm_cache.sh was not specified as input (see shellcheck -x). [SC1091]
app/scripts/release-alpha.sh:58:1: warning: SIGN_IDENTITY appears unused. Verify use (or export if used externally). [SC2034]
app/scripts/release-alpha.sh:107:3: note: read without -r will mangle backslashes. [SC2162]
app/scripts/release-alpha.sh:109:5: note: read without -r will mangle backslashes. [SC2162]
app/scripts/release-preprod.sh:31:8: note: Not following: ./scripts/muesli_spm_cache.sh was not specified as input (see shellcheck -x). [SC1091]
app/scripts/release-preprod.sh:118:3: note: read without -r will mangle backslashes. [SC2162]
app/scripts/release-preprod.sh:120:5: note: read without -r will mangle backslashes. [SC2162]
app/scripts/release.sh:42:8: note: Not following: ./scripts/muesli_spm_cache.sh was not specified as input (see shellcheck -x). [SC1091]
app/scripts/release.sh:43:8: note: Not following: ./scripts/release_publication_gate.sh was not specified as input (see shellcheck -x). [SC1091]
app/scripts/release.sh:118:3: note: read without -r will mangle backslashes. [SC2162]
app/scripts/release.sh:120:5: note: read without -r will mangle backslashes. [SC2162]
app/scripts/release.sh:289:11: warning: Declare and assign separately to avoid masking return values. [SC2155]
app/scripts/sign_cleanup_model_catalog.sh:58:24: note: Expansions inside ${..} need to be quoted separately, otherwise they match as patterns. [SC2295]
app/scripts/test_localvqe_runtime_validation.sh:9:8: note: Not following: ./scripts/localvqe_runtime.sh was not specified as input (see shellcheck -x). [SC1091]
app/scripts/test_packaged_cli.sh:9:8: note: Not following: ./scripts/localvqe_runtime.sh was not specified as input (see shellcheck -x). [SC1091]
```

## Python

Scope: 36 tracked Python files under `scripts/`, `app/` and `tests/`. All 36 parse with `ast.parse`, and `python3 -m unittest discover -s tests -q` prints `Ran 28 tests in 0.018s` and `OK`.

### Checklist gaps

| Checklist line | Rule | Result | Disposition |
|---|---|---|---|
| `python-checklist.md:47` | Portable shebang | Gap in 3 files. `app/scripts/generate_gemma_audio_references.py:1`, `app/scripts/indic_mel_parity/compare_mels.py:1` and `app/scripts/indic_mel_parity/dump_torch_mel.py:1` start with the box rule line instead of `#!/usr/bin/env python3` | Decision: left unchanged in this packet, recorded for a later script cleanup |
| `python-checklist.md:58` | Header comment after the shebang | The 33 files under `scripts/` and `app/` carry a header accepted by `convention_check.py`. Root `tests/test_collect_meetings.py`, `tests/test_export_footer.py` and `tests/test_render_summary.py` carry no header, and `tests/test_file_new_meeting.py` and `tests/test_resummarize_meetings.py` carry `# COMPONENT:` instead of `# MODULE:`. The checklist wording says `COMPONENT` while the repository checker expects `MODULE` for Python | Fix: the seven root scripts moved from `# COMPONENT:` to `# MODULE:` in this lane. Decision: the root `tests/` files are outside the checker roots and stay unchanged. The shared checklist wording drift is recorded for the operator |
| `python-checklist.md:72` | Module docstring | Gap in 6 files: `app/scripts/indic_mel_parity/compare_mels.py`, `app/scripts/indic_mel_parity/dump_torch_mel.py`, `app/scripts/merge_appcast_item.py`, `app/scripts/test_merge_appcast_item.py`, `app/scripts/test_verify_cloud_entitlements.py` and `app/scripts/update_appcast_release_notes.py` | Decision: left unchanged in this packet, recorded for a later script cleanup |
| `python-checklist.md:91` | No commented-out code | No separate machine rule. The convention checker comment rules read zero across `app` and `scripts` | None |
| `python-checklist.md:117` | Functions use snake_case | 7 occurrences of `setUp` across 6 test files (`app/fork/conversion/test_check_catalog_anchors.py:69`, `test_check_playbook_scenarios.py:392`, `test_check_readme_images.py:61`, `test_convention_check.py:79`, `tests/test_file_new_meeting.py:36`, `:93`, `tests/test_render_summary.py:65`) | Decision: unittest framework override, accepted exception |
| `python-checklist.md:154` | All function signatures have type hints | Gap: 75 function signatures across 14 files lack at least one parameter or return annotation. Files: `app/ai-elements-swift/scripts/generate_icons.py`, `app/scripts/cleanup_model_catalog.py`, `app/scripts/diagnose_core_crash.py`, `app/scripts/generate_dmg_background.py`, `app/scripts/generate_gemma_audio_references.py`, `app/scripts/medasr_frontend_reference.py`, `app/scripts/test_diagnose_core_crash.py`, `app/scripts/test_time_turner_cli.py`, `scripts/render_summary.py`, `tests/test_collect_meetings.py`, `tests/test_export_footer.py`, `tests/test_file_new_meeting.py`, `tests/test_render_summary.py` and `tests/test_resummarize_meetings.py` | Decision: no annotation sweep in this packet, recorded for a later typing pass |
| `python-checklist.md:169` | Public functions have Google-style docstrings | Gap: 263 public functions across 28 files lack a docstring | Decision: no docstring sweep in this packet, recorded for a later documentation pass |
| `python-checklist.md:193` and `:194` | No bare except clauses, specific exceptions only | Pass: no bare `except:` in the 36 files | None |
| `python-checklist.md:293` | Lines under 120 characters | Gap in 10 files: `app/ai-elements-swift/scripts/generate_icons.py`, `app/scripts/cleanup_model_catalog.py`, `app/scripts/diagnose_core_crash.py`, `app/scripts/generate_gemma_audio_references.py`, `app/scripts/test_meeting_video_encoding.py`, `app/scripts/test_merge_appcast_item.py`, `app/scripts/test_time_turner_cli.py`, `scripts/export_notes.py`, `scripts/move_meetings.py` and `tests/test_render_summary.py` | Decision: no line wrapping in this packet, recorded for a later style pass |
| `python-checklist.md:141`, `:216`, `:235`, `:261`, `:281`, `:300` | Constant naming, early returns, TODO format, import order, f-strings, dataclasses | Advisory checks with no configured Python linter or formatter gate in this repository. The lane's Q1 and Q6 default chooses swift-format for Swift and adds no Python formatter | Decision: left to a later tooling pass and not enforced here |

### Python validation evidence

- `python3 -I app/fork/conversion/convention_check.py scripts` printed `header-missing=0`, `spdx-missing=0`, `comment-lowercase=0`, `comment-trailing=0`, `comment-issue-id=0`, `files=10 skipped=0`, `violations=0` after the header fix.
- `python3 -I app/fork/conversion/convention_check.py app` printed `header-missing=0`, `spdx-missing=55`, `comment-lowercase=0`, `comment-trailing=0`, `comment-issue-id=0`, `comment-history=112 (advice)`, `files=1091 skipped=12`, `violations=55`. The 55 findings all belong to the licence pass of packet 079 and sit in included files.
- `python3 -m unittest discover -s tests -q` printed `Ran 28 tests in 0.018s` and `OK`.
