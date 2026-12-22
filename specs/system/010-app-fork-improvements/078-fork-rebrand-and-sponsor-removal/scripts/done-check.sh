#!/usr/bin/env bash
# Outcome check for the visible-name and sponsor-removal tier: the new visible
# name, the repointed support links, the removed sponsor and network telemetry
# material, intact legal attribution, updated docs and screenshots, the recorded
# name decision and passing build and gate logs must be present in the landed
# tree. Landing, strict validation, mirroring and the copied alignment report
# belong to the generic loop check and are not repeated here. Code and document
# legs read the landed commit rather than the working tree, and every build or
# gate log must carry a full commit sha tied to that commit.
set -uo pipefail

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
packet_dir="$(cd "${script_dir}/.." && pwd)"

root="$(git rev-parse --show-toplevel 2>/dev/null)" || {
  echo "FAIL not in a git repository"
  exit 1
}
cd "$root" || exit 1

packet_rel="$(git -C "$packet_dir" rev-parse --show-prefix 2>/dev/null || true)"
packet_rel="${packet_rel%/}"
if [ -z "$packet_rel" ]; then
  packet_rel="specs/system/010-app-fork-improvements/078-fork-rebrand-and-sponsor-removal"
fi
BASE_COMMIT="f7f3560"
base_tests_old="mue""sli-app/native/mue""sli-native/tests/mue""sli-tests"
scratch="${packet_dir}/scratch"

fail=0
ok_leg() { echo "OK $1"; }
fail_leg() { echo "FAIL $1"; fail=1; }

# Resolve the newest commit on origin/main whose message carries this packet's
# Spec trailer. Every code, test, document and log check below resolves against
# that commit, so uncommitted edits cannot satisfy one.
LANDED=""
if git rev-parse --verify --quiet origin/main >/dev/null 2>&1; then
  LANDED="$(git log origin/main --format=%H "${BASE_COMMIT}..origin/main" \
    --grep="^Spec: system/010-app-fork-improvements/078-fork-rebrand-and-sponsor-removal\$" \
    -n 1 2>/dev/null | sed -n '1p')"
fi
if [ -n "$LANDED" ] && git cat-file -e "${LANDED}^{commit}" 2>/dev/null; then
  ok_leg "landed commit ${LANDED:0:7} on origin/main carries this packet's Spec trailer"
else
  LANDED=""
  fail_leg "no commit on origin/main carries this packet's Spec trailer"
fi

# The layout move may put the app at app/ with flattened packages or leave the
# old transcriber-app/native tree in place; resolve the real paths from the landed
# commit, falling back to the working tree when no commit is resolved yet.
if [ -n "$LANDED" ]; then
  if git ls-tree -d --name-only "$LANDED" -- app/mue''sli-native 2>/dev/null | grep -qx 'app/mue''sli-native'; then
    app_root="app"
    native_dir="app/native"
  elif git ls-tree -d --name-only "$LANDED" -- app/native/mue''sli-native 2>/dev/null | grep -qx 'app/native/mue''sli-native'; then
    app_root="app"
    native_dir="app/native"
  elif git ls-tree -d --name-only "$LANDED" -- mue''sli-app/mue''sli-native 2>/dev/null | grep -qx 'mue''sli-app/mue''sli-native'; then
    app_root="mue""sli-app"
    native_dir="mue""sli-app/mue""sli-native"
  elif git ls-tree -d --name-only "$LANDED" -- mue''sli-app/native/mue''sli-native 2>/dev/null | grep -qx 'mue''sli-app/native/mue''sli-native'; then
    app_root="mue""sli-app"
    native_dir="mue""sli-app/native/mue""sli-native"
  else
    app_root="app"
    native_dir="app/native"
  fi
else
  if [ -d app ]; then
    app_root="app"
  elif [ -d mue''sli-app ]; then
    app_root="mue""sli-app"
  else
    app_root="app"
  fi
  if [ -d "${app_root}/transcriber-native" ]; then
    native_dir="${app_root}/transcriber-native"
  elif [ -d "${app_root}/native" ]; then
    native_dir="${app_root}/native"
  else
    native_dir="${app_root}/transcriber-native"
  fi
fi

app_src="${native_dir}/sources/native-app"
tests_dir="${native_dir}/tests/transcriber-tests"
app_docs="${app_root}/docs"

landed_exists() {
  [ -n "$LANDED" ] && [ -n "${1:-}" ] || return 1
  git cat-file -e "$LANDED:$1" 2>/dev/null
}

landed_nonempty() {
  local size
  landed_exists "$1" || return 1
  size="$(git cat-file -s "$LANDED:$1" 2>/dev/null || true)"
  [[ "$size" =~ ^[0-9]+$ ]] && [ "$size" -gt 0 ]
}

landed_show() {
  [ -n "$LANDED" ] || return 1
  git show "$LANDED:$1" 2>/dev/null
}

has_text() {
  landed_exists "$1" || return 1
  git grep -qF -e "$2" "$LANDED" -- "$1" 2>/dev/null
}

has_re() {
  landed_exists "$1" || return 1
  git grep -qE -e "$2" "$LANDED" -- "$1" 2>/dev/null
}

no_re() {
  landed_exists "$1" || return 1
  ! git grep -qE -e "$2" "$LANDED" -- "$1" 2>/dev/null
}

landed_grep_fixed() {
  local pat="$1"
  shift
  [ -n "$LANDED" ] || return 1
  git grep -qF -e "$pat" "$LANDED" -- "$@" 2>/dev/null
}

landed_grep_re() {
  local pat="$1"
  shift
  [ -n "$LANDED" ] || return 1
  git grep -qE -e "$pat" "$LANDED" -- "$@" 2>/dev/null
}

landed_grep_rei() {
  local pat="$1"
  shift
  [ -n "$LANDED" ] || return 1
  git grep -qEi -e "$pat" "$LANDED" -- "$@" 2>/dev/null
}

base_path_for() {
  local path="$1" alt
  if git cat-file -e "$BASE_COMMIT:$path" 2>/dev/null; then
    printf '%s\n' "$path"
    return 0
  fi
  case "$path" in
    app/native/*)
      alt="mue""sli-app/native/mue""sli-native/${path#app/mue""sli-native/}"
      ;;
    app/*)
      alt="mue""sli-app/${path#app/}"
      ;;
    *)
      alt="mue""sli-app/$path"
      ;;
  esac
  if git cat-file -e "$BASE_COMMIT:$alt" 2>/dev/null; then
    printf '%s\n' "$alt"
    return 0
  fi
  return 1
}

landed_images_ok() {
  python3 - "$@" <<'PY'
import io
import subprocess
import sys

from PIL import Image, ImageStat

rev = sys.argv[1]
for path in sys.argv[2:]:
    result = subprocess.run(["git", "show", f"{rev}:{path}"], capture_output=True)
    if result.returncode != 0:
        sys.exit(1)
    try:
        with Image.open(io.BytesIO(result.stdout)) as image:
            if image.format not in ("PNG", "ICNS"):
                sys.exit(1)
            if ImageStat.Stat(image.convert("L")).var[0] < 20.0:
                sys.exit(1)
    except SystemExit:
        raise
    except Exception:
        sys.exit(1)
PY
}

# 0. Working tree matches origin/main on the packet code and test paths, with
# no untracked files there, so the landed code is what is present.
CLEAN_PATHS=(
  "${native_dir}/sources"
  "${native_dir}/tests"
  "${native_dir}/Package.swift"
  "${app_root}/scripts"
  "scripts"
)
leg=1
if [ -z "$LANDED" ]; then
  leg=0
else
  git diff --quiet origin/main -- "${CLEAN_PATHS[@]}" 2>/dev/null || leg=0
  untracked="$(git ls-files --others --exclude-standard -- "${CLEAN_PATHS[@]}" 2>/dev/null || true)"
  [ -z "$untracked" ] || leg=0
fi
if [ "$leg" = 1 ]; then
  ok_leg "working tree matches origin/main on the packet code and test paths with no untracked files"
else
  fail_leg "working tree differs from origin/main on the packet code or test paths, or untracked files exist there"
fi

# 1. Link decision: the fork repo, the operator's coffee page and fork issues,
# with the upstream iOS install link removed or hidden.
leg=1
about="${app_src}/about-view.swift"
milestone="${app_src}/contribution-milestone-prompt.swift"
diag="${app_src}/diagnostic-incident.swift"
iphone="${app_src}/iphone-bridge-links.swift"
fork_repo="https://github.com/MichelKerkmeester/skilled_meeting-transcriber-app"
coffee="https://www.buymeacoffee.com/michelkerkmeester"
for f in "$about" "$milestone" "$diag" "$iphone"; do
  landed_nonempty "$f" || leg=0
done
has_text "$about" "$fork_repo" || leg=0
has_text "$about" "$coffee" || leg=0
no_re "$about" 'Mue''sli-HQ/mue''sli|buymeacoffee\.com/phequals7' || leg=0
has_text "$milestone" "$fork_repo" || leg=0
has_text "$milestone" "$coffee" || leg=0
no_re "$milestone" 'Mue''sli-HQ/mue''sli|buymeacoffee\.com/phequals7' || leg=0
has_text "$diag" "${fork_repo}/issues/new" || leg=0
no_re "$diag" 'Mue''sli-HQ/mue''sli' || leg=0
if has_text "$iphone" 'Mue''sli-HQ/mue''sli-ios'; then
  if landed_grep_fixed 'IPhoneBridgeLinks.installURL' "${native_dir}/sources"; then
    leg=0
  fi
  if landed_grep_fixed 'Open iPhone app page' "${native_dir}/sources"; then
    leg=0
  fi
fi
tests_link="${tests_dir}/diagnostic-incident-tests.swift"
has_text "$tests_link" "${fork_repo}/issues/new" || leg=0
no_re "$tests_link" 'Mue''sli-HQ/mue''sli/issues/new' || leg=0
landed_nonempty "${tests_dir}/contribution-milestone-tests.swift" || leg=0
landed_nonempty "${tests_dir}/models-tests.swift" || leg=0
if [ "$leg" = 1 ]; then
  ok_leg "link decision: About, milestone prompt, issue reports and iPhone bridge links"
else
  fail_leg "link decision: About, milestone prompt, issue reports or iPhone bridge links wrong"
fi

# 2. Sponsor removal: links, badges, logos and specimens are gone, checked
# directly at the landed commit instead of trusting a worker-written search log.
leg=1
[ -n "$LANDED" ] || leg=0
sponsor_files="$(git ls-tree -r --name-only "$LANDED" -- "${app_root}/assets/sponsors" 2>/dev/null || true)"
[ -z "$sponsor_files" ] || leg=0
for f in coderabbit.svg greptile.svg jarvislabs.png telemetrydeck.svg; do
  if landed_exists "${app_root}/assets/sponsors/${f}"; then leg=0; fi
done
sponsor_pattern='buymeacoffee\.com/phequals7|assets/sponsors|trendshift\.io|greptile|coderabbit|jarvislabs|telemetrydeck\.com|patreon\.com|ko-fi\.com|opencollective\.com|github\.com/sponsors|supporting development|raw\.githubusercontent\.com/Mue''sli-HQ/mue''sli|chatgpt\.com/plugins|Donate'
if [ -n "$LANDED" ] && git grep -qE -e "$sponsor_pattern" "$LANDED" -- \
  . \
  ':(exclude)specs' \
  ':(exclude)meeting-notes' \
  ':(exclude)local-settings.json' \
  ':(exclude)config.json' \
  ':(exclude)app/native/tests/transcriber-tests/about-acknowledgements-tests.swift' \
  ':(exclude,glob)**/changelog/**' \
  ':(exclude,glob)**/docs/reports/**' \
  ':(exclude,glob)**/docs/release-notes/**' \
  ':(exclude,glob)**/docs/plans/**' \
  ':(exclude,glob)**/docs/benchmarks/**' \
  ':(exclude,glob)**/fork/**' \
  ':(exclude,glob)**/resources/licenses/**' \
  ':(exclude,glob)**/test_*.py' 2>/dev/null; then
  leg=0
fi
has_text README.md 'buymeacoffee.com/michelkerkmeester' || leg=0
if landed_grep_rei 'Donate|TelemetryDeck' "${app_root}/design-system"; then
  leg=0
fi
if [ "$leg" = 1 ]; then
  ok_leg "sponsor removal: links, badges, logos and specimens absent at the landed commit"
else
  fail_leg "sponsor removal: upstream sponsor link, badge, logo or specimen remains at the landed commit"
fi

# 3. Network telemetry removal, matching settings and privacy copy, and local
# word insights kept.
leg=1
[ -n "$LANDED" ] || leg=0
if [ -n "$LANDED" ] && git grep -qE -e 'TelemetryDeckAppID|TelemetryDeck|7F2B7846|F6448386|F12C21C4' "$LANDED" -- \
  . \
  ':(exclude)specs' \
  ':(exclude)meeting-notes' \
  ':(exclude)local-settings.json' \
  ':(exclude)config.json' \
  ':(exclude,glob)**/changelog/**' \
  ':(exclude,glob)**/docs/reports/**' \
  ':(exclude,glob)**/docs/release-notes/**' \
  ':(exclude,glob)**/docs/plans/**' \
  ':(exclude,glob)**/docs/benchmarks/**' \
  ':(exclude,glob)**/fork/**' \
  ':(exclude,glob)**/docs/product/telemetry-measurement-plan.md' 2>/dev/null; then
  leg=0
fi
no_re "${native_dir}/Package.swift" 'TelemetryDeck' || leg=0
if landed_exists "${app_root}/scripts/transcriber_telemetry_channels.sh"; then leg=0; fi
no_re "${app_root}/scripts/build_native_app.sh" 'TELEMETRYDECK|TelemetryDeck' || leg=0
if landed_grep_re 'TelemetryDeck' "${native_dir}/sources" "${native_dir}/tests"; then
  leg=0
fi
no_re "${app_src}/mue""sli-settings-definitions.swift" 'anonymousAnalyticsDefinition|disable_anonymous_analytics' || leg=0
no_re "${app_src}/settings-view.swift" 'import TelemetryDeck' || leg=0
no_re "$about" 'Disable anonymous analytics|TelemetryDeck' || leg=0
if landed_exists "${app_docs}/privacy.html"; then
  no_re "${app_docs}/privacy.html" 'TelemetryDeck|Anonymous Usage Analytics|Disable anonymous analytics' || leg=0
fi
has_text scripts/fork.sh 'InsightsTests' || leg=0
landed_nonempty "${app_src}/insights-view.swift" || leg=0
has_text "${app_src}/insights-view.swift" 'Words dictated' || leg=0
landed_nonempty "${tests_dir}/insights-tests.swift" || leg=0
has_text "${native_dir}/sources/transcriber-core/dictation-store.swift" 'insightsSnapshot' || leg=0
if [ "$leg" = 1 ]; then
  ok_leg "telemetry removal: no TelemetryDeck hits, settings and privacy match, local insights remain"
else
  fail_leg "telemetry removal: TelemetryDeck material remains, settings or privacy mismatch, or local insights missing"
fi

# 4. Legal attribution stays intact and the upstream credit is recorded,
# checked directly at the landed commit instead of trusting a worker-written log.
leg=1
[ -n "$LANDED" ] || leg=0
root_license="LICENSE"
app_license="${app_root}/LICENSE"
notice="${app_root}/NOTICE"
dco="${app_root}/DCO"
app_readme="${app_root}/README.md"
has_re "$root_license" 'MIT License' || leg=0
has_text "$root_license" 'Copyright (c) 2026 Michel Kerkmeester' || leg=0
has_re "$app_license" 'MIT License' || leg=0
has_text "$app_license" 'Copyright (c) 2026 Pranav Hari' || leg=0
if landed_nonempty "$notice" && has_text "$notice" 'FluidAudio' && has_text "$notice" 'Apache License' && has_text "$notice" 'SwiftTerm'; then
  :
else
  leg=0
fi
if landed_nonempty "$dco" && has_text "$dco" 'Developer Certificate of Origin' && has_text "$dco" 'Version 1.1'; then
  :
else
  leg=0
fi
phonon="$(git ls-tree -r --name-only "$LANDED" -- "${native_dir}/sources" 2>/dev/null | grep -F 'Phonon-2.5-CC-BY-4.0.txt' | sed -n '1p' || true)"
phonon_blob=""
if [ -n "$phonon" ]; then
  phonon_blob="$(landed_show "$phonon" 2>/dev/null || true)"
fi
if [ -n "$phonon" ] && landed_nonempty "$phonon" && printf '%s\n' "$phonon_blob" | grep -qE 'Attribution 4\.0|Creative Commons Attribution'; then
  :
else
  leg=0
fi
about_ack="${app_src}/about-acknowledgements.swift"
for name in FluidAudio LocalVQE WhisperKit 'Hugging Face' Inter; do
  has_text "$app_readme" "$name" || leg=0
  if ! has_text "$about" "$name" && ! has_text "$about_ack" "$name"; then leg=0; fi
done
if ! has_text "$about" 'MLX' && ! has_text "$about_ack" 'MLX'; then leg=0; fi
has_text "$app_readme" 'Phonon' || leg=0
has_text "$app_readme" 'MedASR' || leg=0
has_text "$app_readme" 'CC BY 4.0' || leg=0
has_text "$about" 'Based on work by Pranav Hari' || leg=0
if ! has_text "$app_readme" 'Based on work by Pranav Hari' && ! has_text README.md 'Based on work by Pranav Hari'; then
  leg=0
fi
if [ "$leg" = 1 ]; then
  ok_leg "legal attribution: licenses, NOTICE, DCO, Phonon license, credits and upstream credit at the landed commit"
else
  fail_leg "legal attribution: a license, notice, credit or upstream credit is missing at the landed commit"
fi

# 5. Display name changed while bundle id, CLI binary and skill name stay put
# for this first tier.
leg=1
[ -n "$LANDED" ] || leg=0
build_script="${app_root}/scripts/build_native_app.sh"
identity="${app_src}/app-identity.swift"
has_text "$build_script" 'Skilled Transcriber' || leg=0
has_text "$identity" 'Skilled Transcriber' || leg=0
has_text "$build_script" 'com.skilled.transcriber' || leg=0
has_text "$build_script" 'transcriber-cli' || leg=0
has_re SKILL.md '^name: sk-cli-skilled-transcriber$' || leg=0
if [ "$leg" = 1 ]; then
  ok_leg "display name: Skilled Transcriber identity with bundle id, CLI and skill name unchanged"
else
  fail_leg "display name: identity default missing, or tier boundary value changed"
fi

# 6. Visible brand across the named UI surfaces.
leg=1
[ -n "$LANDED" ] || leg=0
menu_src="${app_src}/app-delegate.swift"
onboarding="${app_src}/onboarding-view.swift"
settings="${app_src}/settings-view.swift"
share="${app_src}/insights-share-view.swift"
branding="${app_src}/meeting-export-branding.swift"
footer="assets/export-footer.txt"
dash="${app_src}/dashboard-root-view.swift"
for f in "$about" "$menu_src" "$onboarding" "$settings" "$share" "$branding" "$footer" "$milestone" "$dash"; do
  landed_nonempty "$f" || leg=0
done
has_re "$about" 'Skilled Transcriber|AppIdentity\.displayName' || leg=0
for p in 'Share Skilled Transcriber' 'Skilled Transcriber is checking' 'Skilled Transcriber \(version)' 'Installing Skilled Transcriber' 'Skilled Transcriber may relaunch' 'Skilled Transcriber is up to date'; do
  has_text "$about" "$p" && leg=0
done
has_re "$menu_src" 'Skilled Transcriber|AppIdentity\.displayName' || leg=0
for p in "What's New in mue""sli" 'mue''sli-hq.github.io/mue''sli' 'Please quit mue''sli' 'replace mue''sli manually'; do
  has_text "$menu_src" "$p" && leg=0
done
has_re "$onboarding" 'Skilled Transcriber|AppIdentity\.displayName' || leg=0
for p in 'Welcome to Skilled Transcriber' 'bring Skilled Transcriber forward' 'What will you use Skilled Transcriber for' 'Record in Skilled Transcriber' 'Need to add Skilled Transcriber manually' 'Skilled Transcriber could not check' 'Skilled Transcriber receives a dedicated API key' 'Restart Skilled Transcriber or retry' 'Bring your meetings into Skilled Transcriber' 'accessibilityLabel("Skilled Transcriber")'; do
  has_text "$onboarding" "$p" && leg=0
done
has_re "$settings" 'Skilled Transcriber|AppIdentity\.displayName' || leg=0
for p in 'Skilled Transcriber Pro Cleanup' 'relaunch Skilled Transcriber' 'Open Skilled Transcriber there' 'Only affects Skilled Transcriber' 'CLI Skilled Transcriber detected' 'Skilled Transcriber runs the file' "Skilled Transcriber's support folder" 'transcriber-managed HTTP headers' 'open Skilled Transcriber.' 'Restart Skilled Transcriber' "Remove Skilled Transcriber's local copy"; do
  has_text "$settings" "$p" && leg=0
done
has_re "$share" 'Transcriber|AppIdentity\.displayName' || leg=0
for p in 'Preview of your Skilled Transcriber activity' 'Skilled Transcriber activity' 'transcriber.works' 'Text("Skilled Transcriber")' 'accessibilityLabel("Skilled Transcriber")'; do
  has_text "$share" "$p" && leg=0
done
has_re "$branding" 'Transcriber|AppIdentity\.displayName' || leg=0
no_re "$branding" 'websiteURL = URL\(string: "https://mue''sli\.works"\)' || leg=0
has_text "$branding" 'Exported with mue''sli]' && leg=0
has_text "$branding" 'NSAttributedString(string: "Exported with mue''sli"' && leg=0
has_text "$branding" 'alt="mue''sli logo"' && leg=0
has_text "$footer" 'Transcriber' || leg=0
for p in 'Exported with Skilled Transcriber' 'transcriber.works' 'alt="Skilled Transcriber logo"'; do
  has_text "$footer" "$p" && leg=0
done
has_re "$milestone" 'Transcriber|AppIdentity\.displayName' || leg=0
for p in 'transcriber.works' 'with Skilled Transcriber' 'If Skilled Transcriber has been'; do
  has_text "$milestone" "$p" && leg=0
done
no_re "${tests_dir}/contribution-milestone-tests.swift" 'mue''sli\.works' || leg=0
for p in 'Skilled Transcriber milestone' 'Tweet about Skilled Transcriber' 'Post about Skilled Transcriber on LinkedIn'; do
  has_text "$dash" "$p" && leg=0
done
if [ "$leg" = 1 ]; then
  ok_leg "visible brand: About, menus, onboarding, settings, share card, export footer and milestone copy"
else
  fail_leg "visible brand: an old visible name remains or a surface does not show Skilled Transcriber"
fi

# 7. Docs, README and website copy carry the new name and drop upstream product
# and support links.
leg=1
[ -n "$LANDED" ] || leg=0
for f in README.md SKILL.md ROUTER.md references/user-guide.md AGENTS.md references/system-map.md; do
  has_text "$f" 'Skilled Transcriber' || leg=0
done
root_pattern='Mue''sli-HQ/mue''sli/releases|Mue''sli-HQ/mue''sli/issues|Mue''sli-HQ/mue''sli#|mue''sli\.works|buymeacoffee\.com/phequals7|trendshift\.io|chatgpt\.com/plugins|raw\.githubusercontent\.com/Mue''sli-HQ/mue''sli|From the \[Mue''sli project README\]'
no_re README.md "$root_pattern" || leg=0
no_re README.md '# Mue''sli Meeting Transcriptions - Agent Skill|A meeting assistant in a folder: it keeps your Mue''sli library|Mue''sli is an open-source macOS app' || leg=0
has_text "$app_readme" 'Skilled Transcriber' || leg=0
app_pattern='Mue''sli-HQ/mue''sli/releases|Mue''sli-HQ/mue''sli/issues|Mue''sli-HQ/mue''sli#|mue''sli\.works|mue''sli-hq\.github\.io|buymeacoffee\.com/phequals7|trendshift\.io|chatgpt\.com/plugins'
no_re "$app_readme" "$app_pattern" || leg=0
no_re "$app_readme" '<h1 align="center">Mue''sli</h1>|## What is Mue''sli\?' || leg=0
for f in index.html privacy.html terms.html download/index.html llms.txt; do
  path="${app_docs}/${f}"
  if landed_exists "$path"; then
    has_text "$path" 'Skilled Transcriber' || leg=0
    no_re "$path" 'mue''sli\.works|freedspeech\.xyz|mue''sli-hq\.github\.io|github\.com/Mue''sli-HQ/mue''sli|buymeacoffee\.com/phequals7' || leg=0
  fi
done
if [ "$leg" = 1 ]; then
  ok_leg "docs and website: Skilled Transcriber names and no upstream product or support links"
else
  fail_leg "docs and website: old brand or upstream product or support link remains, or new name missing"
fi

# 8. Screenshot index re-rendered from fixtures under the new name, with the
# screenshot PNGs present, non-blank and changed for the screens this tier edits.
leg=1
[ -n "$LANDED" ] || leg=0
screens_index="${app_root}/assets/screenshots/screens/index.md"
components_index="${app_root}/assets/screenshots/components/index.md"
landed_nonempty "$screens_index" || leg=0
landed_nonempty "$components_index" || leg=0
has_text "$screens_index" 'Skilled Transcriber' || leg=0
has_text "$components_index" 'Skilled Transcriber' || leg=0
screens_index_blob="$(landed_show "$screens_index" 2>/dev/null || true)"
components_index_blob="$(landed_show "$components_index" 2>/dev/null || true)"
printf '%s\n' "$screens_index_blob" | grep -qiE 'fixture|invented|synthetic' || leg=0
printf '%s\n' "$components_index_blob" | grep -qiE 'fixture|invented|synthetic' || leg=0
no_re "$screens_index" 'Mue''sli screen captures|app: Mue''sli' || leg=0
no_re "$components_index" 'Mue''sli component reference|app: Mue''sli' || leg=0
if [ "$leg" = 1 ]; then
  if ! python3 - "$LANDED" "$BASE_COMMIT" "$app_root" <<'PY'
import io
import subprocess
import sys

from PIL import Image, ImageStat

landed, base, app = sys.argv[1:4]
base_root = "mue""sli-app/assets/screenshots"
landed_root = f"{app}/assets/screenshots"


def git(*args):
    return subprocess.run(["git", *args], capture_output=True)


def tree(rev, path):
    result = git("ls-tree", "-r", "--name-only", rev, "--", path)
    if result.returncode != 0:
        return []
    return [line for line in result.stdout.decode("utf-8", "replace").splitlines() if line]


base_pngs = [p for p in tree(base, base_root) if p.endswith(".png")]
landed_pngs = [p for p in tree(landed, landed_root) if p.endswith(".png")]
if not base_pngs or not landed_pngs:
    sys.exit(1)
landed_set = set(landed_pngs)
renamed_or_retired = {
    "screens/dark/19-chat.png": "screens/dark/19-chat-window.png",
    "screens/dark/19b-chat-conversation.png": "screens/dark/19b-chat-window-conversation.png",
    "screens/dark/19c-chat-index.png": "screens/dark/19c-chat-window-sidebar.png",
    "screens/dark/19d-chat-answering.png": "screens/dark/19d-chat-window-answering.png",
    "screens/dark/19e-chat-index-many.png": None,
    "screens/dark/19f-chat-index-search.png": None,
    "screens/dark/19g-chat-index-action-panel.png": None,
    "screens/dark/20-chat-terminal.png": None,
}
for rel in [p[len(base_root) + 1:] for p in base_pngs]:
    target = renamed_or_retired.get(rel, rel)
    if target is None:
        continue
    if f"{landed_root}/{target}" not in landed_set:
        sys.exit(1)
for path in landed_pngs:
    result = git("show", f"{landed}:{path}")
    if result.returncode != 0:
        sys.exit(1)
    try:
        with Image.open(io.BytesIO(result.stdout)) as image:
            if image.format != "PNG":
                sys.exit(1)
            if ImageStat.Stat(image.convert("L")).var[0] < 20.0:
                sys.exit(1)
    except SystemExit:
        raise
    except Exception:
        sys.exit(1)
required_changed = [
    "screens/dark/23-about.png",
    "screens/dark/23-about-full.png",
    "screens/dark/28-settings-meetings.png",
    "screens/dark/28-settings-meetings-full.png",
    "screens/dark/36-onboarding-welcome.png",
    "screens/dark/45-sheet-iphone-pairing.png",
]
base_set = set(base_pngs)
for rel in required_changed:
    base_path = f"{base_root}/{rel}"
    landed_path = f"{landed_root}/{rel}"
    if base_path not in base_set or landed_path not in landed_set:
        sys.exit(1)
    old = git("rev-parse", f"{base}:{base_path}").stdout.strip()
    new = git("rev-parse", f"{landed}:{landed_path}").stdout.strip()
    if not old or not new or old == new:
        sys.exit(1)
PY
  then leg=0; fi
fi
if [ "$leg" = 1 ]; then
  ok_leg "screenshots: re-rendered index shows Skilled Transcriber from fixtures, PNGs are non-blank and changed screens differ from the base"
else
  fail_leg "screenshots: index still old brand, lacks Skilled Transcriber or fixture record, or screenshot PNGs are missing, blank or unchanged"
fi

# 9. App icon, menu bar template, share background, export logo, brand artwork
# and website icons differ at the landed commit from their moved base blobs.
leg=1
[ -n "$LANDED" ] || leg=0
brand_paths=(
  "${app_root}/assets/app_icon.png"
  "${app_root}/assets/app.icns"
  "${app_root}/assets/menu_m_template.png"
  "${app_root}/assets/menu_m_template@2x.png"
  "${app_root}/assets/insights-share-background.png"
  "${native_dir}/sources/native-app/resources/export-logo.png"
  "${app_root}/design-system/assets/brand/icon.png"
  "${app_root}/design-system/assets/brand/icon-black.svg"
  "${app_root}/design-system/assets/brand/icon-white.svg"
  "${app_root}/design-system/assets/brand/waveform-lockup-black.svg"
  "${app_root}/design-system/assets/brand/waveform-lockup-blue-on-ink.svg"
  "${app_root}/design-system/assets/brand/waveform-lockup-navy.svg"
  "${app_root}/design-system/assets/brand/waveform-lockup-white.svg"
  "${app_root}/design-system/assets/brand/wordmark-black.svg"
  "${app_root}/design-system/assets/brand/wordmark-primary.svg"
  "${app_root}/design-system/assets/brand/wordmark-white.svg"
  "${app_root}/docs/icon.png"
  "${app_root}/docs/favicon.png"
  "${app_root}/docs/og.png"
)
image_paths=()
for path in "${brand_paths[@]}"; do
  case "$path" in
    "${app_root}/docs/icon.png"|"${app_root}/docs/favicon.png"|"${app_root}/docs/og.png")
      landed_exists "$path" || continue ;;
  esac
  if ! landed_nonempty "$path"; then
    leg=0
    continue
  fi
  base_path="$(base_path_for "$path" || true)"
  if [ -z "$base_path" ]; then
    leg=0
    continue
  fi
  new_blob="$(git rev-parse "$LANDED:$path" 2>/dev/null || true)"
  old_blob="$(git rev-parse "$BASE_COMMIT:$base_path" 2>/dev/null || true)"
  if [ -z "$new_blob" ] || [ -z "$old_blob" ] || [ "$new_blob" = "$old_blob" ]; then
    leg=0
  fi
  case "$path" in
    *.png|*.icns) image_paths+=("$path") ;;
    *.svg) landed_show "$path" | grep -q . || leg=0 ;;
  esac
done
if [ "$leg" = 1 ] && [ "${#image_paths[@]}" -gt 0 ]; then
  if ! landed_images_ok "$LANDED" "${image_paths[@]}"; then
    leg=0
  fi
fi
if [ "$leg" = 1 ]; then
  ok_leg "brand assets: icon, templates, share background, export logo, design-system artwork and website icons differ from the base and are non-blank"
else
  fail_leg "brand assets: an icon or brand asset file is missing, unchanged from the base or blank at the landed commit"
fi

# 10. Catalog, playbook, changelog and history agree on the rename and sponsor
# removal.
leg=1
[ -n "$LANDED" ] || leg=0
catalog_root="${app_root}/feature-catalog"
playbook_root="${app_root}/manual-testing-playbook"
cat_about="${catalog_root}/app-shell/about-screen.md"
play_about="${playbook_root}/app-shell/about-screen.md"
no_re "$cat_about" 'TelemetryDeck|Disable anonymous analytics|anonymousAnalyticsDefinition' || leg=0
no_re "$play_about" 'TelemetryDeck|Disable anonymous analytics' || leg=0
has_text "$play_about" 'Skilled Transcriber' || leg=0
cat_onboarding="${catalog_root}/app-shell/onboarding.md"
play_onboarding="${playbook_root}/app-shell/onboarding.md"
has_text "$cat_onboarding" 'Skilled Transcriber' || leg=0
has_text "$play_onboarding" 'Skilled Transcriber' || leg=0
no_re "$cat_onboarding" 'Welcome to mue''sli|Bring your meetings into mue''sli' || leg=0
no_re "$play_onboarding" 'Welcome to mue''sli|Bring your meetings into mue''sli' || leg=0
cat_share="${catalog_root}/search-and-insights/insights-share.md"
has_text "$cat_share" 'Skilled Transcriber' || leg=0
no_re "$cat_share" 'mue''sli\.works' || leg=0
cat_milestone="${catalog_root}/search-and-insights/contribution-milestone.md"
play_milestone="${playbook_root}/search-and-insights/contribution-milestone.md"
has_text "$cat_milestone" 'Skilled Transcriber' || leg=0
has_text "$play_milestone" 'Skilled Transcriber' || leg=0
no_re "$cat_milestone" 'Tweet about mue''sli' || leg=0
no_re "${playbook_root}/search-and-insights/word-analytics.md" 'TelemetryDeck|Disable anonymous analytics' || leg=0
no_re "${catalog_root}/search-and-insights/word-analytics.md" 'TelemetryDeck|Disable anonymous analytics' || leg=0
for f in "${catalog_root}/app-shell/analytics-opt-out.md" "${playbook_root}/app-shell/analytics-opt-out.md"; do
  if landed_exists "$f"; then
    no_re "$f" 'TelemetryDeck|Disable anonymous analytics|anonymousAnalyticsDefinition' || leg=0
  fi
done
no_re "${catalog_root}/feature-catalog.md" 'TelemetryDeck|analytics-opt-out\.md' || leg=0
no_re "${playbook_root}/manual-testing-playbook.md" 'TelemetryDeck|analytics-opt-out\.md' || leg=0
landed_grep_fixed 'Skilled Transcriber' changelog || leg=0
landed_grep_fixed 'Skilled Transcriber' "${app_root}/changelog" || leg=0
if ! landed_grep_rei 'sponsor|TelemetryDeck|donation|support link' changelog "${app_root}/changelog"; then
  leg=0
fi
hist_blob="$(landed_show references/history-and-open-items.md 2>/dev/null || true)"
if ! printf '%s\n' "$hist_blob" | grep -E '^\| 20[0-9]{2}-[0-9]{2}-[0-9]{2} \|' | grep -qi 'Skilled Transcriber'; then
  leg=0
fi
if [ "$leg" = 1 ]; then
  ok_leg "catalog, playbook and changelog: entries match the rename and sponsor removal"
else
  fail_leg "catalog, playbook, changelog or history record still disagree on the rename or sponsor removal"
fi

# 11. The name question's domain and switch date are recorded, not left open.
leg=1
name_recorded=0
spec_blob="$(landed_show "${packet_rel}/spec.md" 2>/dev/null || true)"
if [ -n "$spec_blob" ]; then
  while IFS= read -r line; do
    printf '%s\n' "$line" | grep -qi 'open: the domain and the switch date' && continue
    printf '%s\n' "$line" | grep -qiE 'default|decided|answered|recorded|chosen|named|20[0-9]{2}-[0-9]{2}-[0-9]{2}' || continue
    has_domain=0
    has_switch=0
    printf '%s\n' "$line" | grep -qi 'domain' && has_domain=1
    printf '%s\n' "$line" | grep -qiE 'switch[ -]?date|switch' && has_switch=1
    if [ "$has_domain" = 1 ] && [ "$has_switch" = 1 ]; then
      name_recorded=1
      break
    fi
  done < <(printf '%s\n' "$spec_blob" | grep -iE 'domain|switch' 2>/dev/null || true)
fi
[ "$name_recorded" = 1 ] || leg=0
if [ "$leg" = 1 ]; then
  ok_leg "name question: domain and switch date recorded with a dated answer or named default"
else
  fail_leg "name question: domain and switch date still open or not recorded"
fi

# Log helpers: a log is evidence only when its head= line names a full commit
# equal to the landed one or an ancestor with no app source or test change in
# between, so an invented or reused log cannot satisfy a leg.
log_head_sha() {
  local log="$1" bad lines shas
  [ -s "$log" ] || return 1
  bad="$(grep -E '^head=' "$log" 2>/dev/null | grep -Ev '^head=[0-9a-f]{40}$' || true)"
  [ -z "$bad" ] || return 1
  lines="$(grep -E '^head=[0-9a-f]{40}$' "$log" 2>/dev/null || true)"
  [ -n "$lines" ] || return 1
  shas="$(printf '%s\n' "$lines" | sed 's/^head=//' | sort -u)"
  [ "$(printf '%s\n' "$shas" | grep -c .)" -eq 1 ] || return 1
  printf '%s\n' "$shas"
}

APP_CHANGE_PATHS=(
  "${native_dir}/sources"
  "${native_dir}/tests"
  "${native_dir}/Package.swift"
  "${app_root}/scripts"
  "scripts/fork.sh"
)

sha_bound_to_landed() {
  local sha="$1"
  [ -n "$LANDED" ] && [ -n "$sha" ] || return 1
  [[ "$sha" =~ ^[0-9a-f]{40}$ ]] || return 1
  git cat-file -e "$sha^{commit}" 2>/dev/null || return 1
  if [ "$sha" = "$LANDED" ]; then
    return 0
  fi
  git merge-base --is-ancestor "$sha" "$LANDED" 2>/dev/null || return 1
  git diff --quiet "$sha" "$LANDED" -- "${APP_CHANGE_PATHS[@]}" 2>/dev/null
}

pair_from_line() {
  local line="$1" t="" s=""
  [ -n "$line" ] || return 1
  if printf '%s\n' "$line" | grep -qE '[0-9]+ tests in [0-9]+ suites'; then
    t="$(printf '%s\n' "$line" | grep -Eo '[0-9]+ tests in [0-9]+ suites' | sed -n '1p' | awk '{print $1}')"
    s="$(printf '%s\n' "$line" | grep -Eo '[0-9]+ tests in [0-9]+ suites' | sed -n '1p' | awk '{print $4}')"
  else
    t="$(printf '%s\n' "$line" | grep -Eoi '[0-9]+[[:space:]]+tests?' | sed -n '1p' | grep -Eo '[0-9]+' || true)"
    if [ -z "$t" ]; then
      t="$(printf '%s\n' "$line" | grep -Eoi 'tests?[[:space:]]*[:=][[:space:]]*[0-9]+' | sed -n '1p' | grep -Eo '[0-9]+' | sed -n '1p' || true)"
    fi
    s="$(printf '%s\n' "$line" | grep -Eoi '[0-9]+[[:space:]]+suites?' | sed -n '1p' | grep -Eo '[0-9]+' || true)"
    if [ -z "$s" ]; then
      s="$(printf '%s\n' "$line" | grep -Eoi 'suites?[[:space:]]*[:=][[:space:]]*[0-9]+' | sed -n '1p' | grep -Eo '[0-9]+' | sed -n '1p' || true)"
    fi
  fi
  [[ "$t" =~ ^[0-9]+$ && "$s" =~ ^[0-9]+$ ]] || return 1
  printf '%s %s\n' "$t" "$s"
}

pair_from_baseline_text() {
  local text="$1" line candidate
  while IFS= read -r line; do
    [ -n "$line" ] || continue
    candidate="$(pair_from_line "$line" || true)"
    if [ -n "$candidate" ]; then
      printf '%s\n' "$candidate"
      return 0
    fi
  done <<< "$(printf '%s\n' "$text" | grep -E '[0-9]+' || true)"
  return 1
}

find_baseline_pair() {
  local f blob candidate line
  while IFS= read -r f; do
    [ -s "$f" ] || continue
    blob="$(cat "$f" 2>/dev/null || true)"
    candidate="$(pair_from_baseline_text "$blob" || true)"
    if [ -n "$candidate" ]; then printf '%s\n' "$candidate"; return 0; fi
  done < <(find "$scratch" -maxdepth 4 -type f -name '*baseline*.txt' 2>/dev/null | sort)
  if [ -n "$LANDED" ]; then
    if blob="$(git show "$LANDED:${packet_rel}/scratch/baseline.txt" 2>/dev/null)"; then
      candidate="$(pair_from_baseline_text "$blob" || true)"
      if [ -n "$candidate" ]; then printf '%s\n' "$candidate"; return 0; fi
    fi
    for f in \
      "${packet_rel}/implementation-summary.md" \
      "${packet_rel}/goal.md" \
      "${packet_rel}/plan.md" \
      "${packet_rel}/spec.md" \
      "${packet_rel}/tasks.md" \
      "${packet_rel}/checklist.md" \
      "${packet_rel}/acceptance-criteria.md"; do
      blob="$(git show "$LANDED:$f" 2>/dev/null || true)"
      [ -n "$blob" ] || continue
      while IFS= read -r line; do
        [ -n "$line" ] || continue
        printf '%s\n' "$line" | grep -qiE 'baseline|before' || continue
        candidate="$(pair_from_line "$line" || true)"
        if [ -n "$candidate" ]; then printf '%s\n' "$candidate"; return 0; fi
      done <<< "$(printf '%s\n' "$blob" | grep -iE 'baseline|before' || true)"
    done
  fi
  return 1
}

gate_counts() {
  local log="$1" line
  [ -s "$log" ] || return 1
  line="$(grep -Eo 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$log" 2>/dev/null | tail -n 1)"
  [ -n "$line" ] || return 1
  printf '%s\n' "$line" | awk '{print $4, $7}'
}

suite_names_at() {
  local rev="$1" dir="$2"
  [ -n "$rev" ] && [ -n "$dir" ] || return 1
  git grep -h -E '@Suite' "$rev" -- "$dir" 2>/dev/null \
    | perl -ne 'while (/\@Suite\s*\(\s*"([^"]+)"/g) { print "$1\n" }' \
    | sort -u
}

# 12. Build log carries the fork builder's exact verified-app ok line and a
# full commit sha line bound to the landed commit.
leg=1
build_ok=0
ok_pattern='^ok    [^:]+: signature, com\.(skilled\.transcriber|[a-z]+\.app), no update feed, LocalVQE, fork settings, fork markers, Shortcuts metadata$'
if [ -n "$LANDED" ]; then
  while IFS= read -r log; do
    [ -s "$log" ] || continue
    sha="$(log_head_sha "$log" || true)"
    [ -n "$sha" ] || continue
    sha_bound_to_landed "$sha" || continue
    if grep -qE -- "$ok_pattern" "$log" 2>/dev/null; then
      build_ok=1
      break
    fi
  done < <(find "$scratch" -maxdepth 4 -type f -name '*build*.log' 2>/dev/null | sort)
fi
[ "$build_ok" = 1 ] || leg=0
if [ "$leg" = 1 ]; then
  ok_leg "build log: head=<sha> bound to the landed commit and fork.sh ok line"
else
  fail_leg "build log: missing, head=<sha> not bound to the landed commit, or fork.sh ok line missing"
fi

# 13. Two passing gate runs, each exit=0 with zero failed tests, matching test
# and suite totals at or above the recorded baseline, and every suite this
# packet adds named as passed at the landed commit.
leg=1
GATE1=""
GATE2=""
valid_logs=()
if [ -n "$LANDED" ]; then
  while IFS= read -r log; do
    [ -s "$log" ] || continue
    sha="$(log_head_sha "$log" || true)"
    [ -n "$sha" ] || continue
    sha_bound_to_landed "$sha" || continue
    tail -n 1 "$log" | grep -Eq '^gate exit=0 seconds=[0-9]+$' || continue
    if grep -Eq 'Test run with [0-9]+ tests in [0-9]+ suites failed|Suite "[^"]+" failed|Test "[^"]+" failed|recorded an issue|with [1-9][0-9]* failures?|(^|[[:space:]])(✘|✗)' "$log" 2>/dev/null; then
      continue
    fi
    grep -qE 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$log" 2>/dev/null || continue
    valid_logs+=("$log")
  done < <(find "$scratch" -maxdepth 4 -type f -name '*gate*.log' 2>/dev/null | sort)
fi
[ -n "$LANDED" ] || leg=0
if [ "${#valid_logs[@]}" -lt 2 ]; then
  leg=0
else
  GATE1="${valid_logs[0]}"
  GATE2="${valid_logs[1]}"
  c1="$(gate_counts "$GATE1" || true)"
  c2="$(gate_counts "$GATE2" || true)"
  t1=""; s1=""; t2=""; s2=""
  if [ -n "$c1" ]; then read -r t1 s1 <<< "$c1"; fi
  if [ -n "$c2" ]; then read -r t2 s2 <<< "$c2"; fi
  if ! [[ "$t1" =~ ^[0-9]+$ && "$s1" =~ ^[0-9]+$ && "$t2" =~ ^[0-9]+$ && "$s2" =~ ^[0-9]+$ ]]; then
    leg=0
  elif [ "$t1" != "$t2" ] || [ "$s1" != "$s2" ]; then
    leg=0
  fi
  if [ "$leg" = 1 ]; then
    base_pair="$(find_baseline_pair || true)"
    btests=""; bsuites=""
    if [ -z "$base_pair" ]; then
      leg=0
    else
      read -r btests bsuites <<< "$base_pair"
      if ! [[ "$btests" =~ ^[0-9]+$ && "$bsuites" =~ ^[0-9]+$ ]]; then
        leg=0
      elif [ "$t1" -lt "$btests" ] || [ "$s1" -lt "$bsuites" ]; then
        leg=0
      fi
    fi
  fi
  if [ "$leg" = 1 ]; then
    base_suites="$(suite_names_at "$BASE_COMMIT" "$base_tests_old" || true)"
    landed_suites="$(suite_names_at "$LANDED" "$tests_dir" || true)"
    added_suites="$(comm -13 <(printf '%s\n' "$base_suites") <(printf '%s\n' "$landed_suites") 2>/dev/null | grep . || true)"
    while IFS= read -r suite_name; do
      [ -n "$suite_name" ] || continue
      git grep -qF -e "$suite_name" "$LANDED" -- "$tests_dir" 2>/dev/null || leg=0
      grep -qF "Suite \"${suite_name}\" passed" "$GATE1" 2>/dev/null || leg=0
      grep -qF "Suite \"${suite_name}\" passed" "$GATE2" 2>/dev/null || leg=0
    done <<< "$added_suites"
  fi
fi
if [ "$leg" = 1 ]; then
  ok_leg "gate logs: two passing runs bound to the landed commit share counts at or above baseline and pass every added suite"
else
  fail_leg "gate logs: fewer than two bound passing runs, failed tests, count mismatch, below baseline, or added suite missing or not passed"
fi

# 14. Each behaviour test the packet adds has a named test function at the
# landed commit whose suite passed in both gate logs, and the modified link,
# milestone, render and insights tests still carry named test functions.
leg=1
if [ -z "$LANDED" ]; then
  leg=0
else
  if ! python3 - "$LANDED" "$BASE_COMMIT" "$tests_dir" "$base_tests_old" "$GATE1" "$GATE2" "$fork_repo" <<'PY'
import re
import subprocess
import sys

landed, base, tests_dir, base_tests_dir, gate1_path, gate2_path, fork_repo = sys.argv[1:8]


def git(*args):
    return subprocess.run(["git", *args], capture_output=True)


def show(rev, path):
    result = git("show", f"{rev}:{path}")
    if result.returncode != 0:
        return None
    return result.stdout.decode("utf-8", "replace")


def blob_map(rev, path):
    result = git("ls-tree", "-r", rev, "--", path)
    if result.returncode != 0:
        return {}
    mapping = {}
    prefix = path.rstrip("/") + "/"
    for line in result.stdout.decode("utf-8", "replace").splitlines():
        if "\t" not in line:
            continue
        meta, name = line.split("\t", 1)
        if not name.endswith(".swift"):
            continue
        rel = name[len(prefix):] if name.startswith(prefix) else name
        mapping[rel] = meta.split()[2]
    return mapping


def match_brace(text, index):
    depth = 0
    j = index
    n = len(text)
    while j < n:
        c = text[j]
        if c == '"':
            if text.startswith('"""', j):
                j += 3
                while j < n and not text.startswith('"""', j):
                    if text[j] == '\\':
                        j += 2
                    else:
                        j += 1
                j += 3
                continue
            j += 1
            while j < n:
                if text[j] == '\\':
                    j += 2
                    continue
                if text[j] == '"':
                    j += 1
                    break
                j += 1
            continue
        if c == '/' and text.startswith('//', j):
            nl = text.find('\n', j)
            j = n if nl < 0 else nl
            continue
        if c == '/' and text.startswith('/*', j):
            end = text.find('*/', j + 2)
            j = n if end < 0 else end + 2
            continue
        if c == '{':
            depth += 1
        elif c == '}':
            depth -= 1
            if depth == 0:
                return j
        j += 1
    return n


def parse_tests(text):
    if text is None:
        return []
    types = []
    type_re = re.compile(
        r'(?m)^[ \t]*(?:(?:public|internal|private|fileprivate|final|open)\s+)*'
        r'(struct|class|enum|actor)\s+([A-Za-z_][A-Za-z0-9_]*)'
    )
    for match in type_re.finditer(text):
        name = match.group(2)
        brace = text.find('{', match.end())
        if brace < 0:
            continue
        close = match_brace(text, brace)
        display = name
        before = text[:match.start()].rstrip().splitlines()
        for line in reversed(before[-10:]):
            stripped = line.strip()
            if stripped.startswith('@Suite'):
                dm = re.search(r'@Suite\s*\(\s*"([^"]+)"', stripped)
                if dm:
                    display = dm.group(1)
                break
            if stripped == '' or stripped.startswith('@') or stripped.startswith('//'):
                continue
            break
        types.append((brace, close, name, display))

    def enclosing(position):
        best = None
        for brace, close, name, display in types:
            if brace < position < close:
                if best is None or brace > best[0]:
                    best = (brace, name, display)
        if best is None:
            return ('', '')
        return (best[1], best[2])

    functions = []
    for match in re.finditer(r'@Test\b', text):
        fm = re.search(r'\bfunc\s+([A-Za-z_][A-Za-z0-9_]*)\s*\(', text[match.end():])
        if not fm:
            continue
        name = fm.group(1)
        func_start = match.end() + fm.start()
        brace = text.find('{', func_start)
        if brace < 0:
            continue
        close = match_brace(text, brace)
        annotation = text[match.start():func_start]
        body = text[brace:close + 1]
        suite_type, suite_display = enclosing(match.start())
        functions.append({
            "name": name,
            "suite_type": suite_type,
            "suite": suite_display,
            "text": annotation + "\n" + body,
        })
    return functions


def read_log(path):
    if not path:
        return ""
    try:
        with open(path, errors="replace") as handle:
            return handle.read()
    except OSError:
        return ""


log1 = read_log(gate1_path)
log2 = read_log(gate2_path)

new_functions = []
landed_blobs = blob_map(landed, tests_dir)
base_blobs = blob_map(base, base_tests_dir)
for rel, blob in landed_blobs.items():
    if base_blobs.get(rel) == blob:
        continue
    landed_text = show(landed, f"{tests_dir}/{rel}")
    if landed_text is None:
        sys.exit(1)
    base_text = show(base, f"{base_tests_dir}/{rel}")
    base_names = {item["name"] for item in parse_tests(base_text)}
    for item in parse_tests(landed_text):
        if item["name"] not in base_names:
            new_functions.append(item)

errors = False
for item in new_functions:
    suite = item["suite"]
    if not suite:
        errors = True
        continue
    if git("grep", "-qF", "-e", suite, landed, "--", tests_dir).returncode != 0:
        errors = True
        continue
    if f'Suite "{suite}" passed' not in log1 or f'Suite "{suite}" passed' not in log2:
        errors = True

diag_funcs = parse_tests(show(landed, f"{tests_dir}/diagnostic-incident-tests.swift"))
if not any(fork_repo + "/issues/new" in item["text"] for item in diag_funcs):
    errors = True
milestone_funcs = parse_tests(show(landed, f"{tests_dir}/contribution-milestone-tests.swift"))
if not any(re.search(r'share.*url|milestone|support|prompt', item["name"], re.I) or
           re.search(r'share.*url|milestone|support|prompt', item["text"], re.I)
           for item in milestone_funcs):
    errors = True
render_funcs = parse_tests(show(landed, f"{tests_dir}/screenshot-reference-render-tests.swift"))
if not any(re.search(r'render|screenshot', item["name"], re.I) for item in render_funcs):
    errors = True
insight_funcs = parse_tests(show(landed, f"{tests_dir}/insights-tests.swift"))
if not insight_funcs:
    errors = True

sys.exit(0 if not errors else 1)
PY
  then leg=0; fi
fi
if [ "$leg" = 1 ]; then
  ok_leg "behaviour tests: named test functions exist at the landed commit and every added test's suite passed in both gate logs"
else
  fail_leg "behaviour tests: an added behaviour test lacks a named function, or its suite is missing at the landed commit or not passed in both gate logs"
fi

# 15. Visible-brand body scan over the user-facing docs this tier owns: the
# public README, skill guides and references, app README and website pages.
# Selected URL and heading checks alone let an old-brand sentence survive in a
# doc body, so scan the tracked text at the landed commit after removing legal
# attribution, upstream credit and identity values that stay unchanged through
# this tier.
leg=1
[ -n "$LANDED" ] || leg=0
scan_out="$(python3 - "$LANDED" "$app_root" 2>&1 <<'PY'
import re
import subprocess
import sys

landed = sys.argv[1]
app = sys.argv[2]
fixed = [
    "README.md",
    "SKILL.md",
    "ROUTER.md",
    "references/user-guide.md",
    "AGENTS.md",
    f"{app}/README.md",
]
retired_site_docs = [
    f"{app}/docs/index.html",
    f"{app}/docs/privacy.html",
    f"{app}/docs/terms.html",
    f"{app}/docs/download/index.html",
    f"{app}/docs/llms.txt",
]

try:
    result = subprocess.run(
        ["git", "ls-tree", "-r", "--name-only", landed],
        capture_output=True,
        check=True,
    )
except Exception:
    sys.exit("cannot list landed files")
tracked = set(result.stdout.decode("utf-8", "replace").splitlines())

refs = sorted(
    path for path in tracked
    if path.startswith("references/") and path.endswith(".md") and path.count("/") == 1
)
docs = fixed + refs + [path for path in retired_site_docs if path in tracked]


def read_landed(path):
    result = subprocess.run(
        ["git", "show", f"{landed}:{path}"],
        capture_output=True,
    )
    if result.returncode != 0 or not result.stdout:
        return None
    return result.stdout.decode("utf-8", "replace")


missing = [path for path in docs if path not in tracked or read_landed(path) is None]
if missing:
    sys.exit(f"missing or untracked doc: {missing[0]}")

credit_phrase = re.compile(r"(?i)based on mue" r"sli by pranav hari(?:,?\s*mit)?")
url_re = re.compile(r"(?:https?://|www\.)[^\s<>\"')]+")
old_re = re.compile(r"(?i)\bmue" r"sli\b")
heading_re = re.compile(r"^#{1,2}\s+")
credit_heading_re = re.compile(
    r"(?i)^#{1,2}\s+.*(?:acknowledg|credits?|attribution|third[- ]party|licen[cs]e)"
)
credit_cue_re = re.compile(
    r"(?i)\b(?:conversion|converted|attribution|notices?|licen[cs]e|copyright|cc by|apache|mit|upstream|credit|pranav hari)\b"
)
historical_re = re.compile(r"\b20[0-9]{2}-[0-9]{2}-[0-9]{2}\b")


def scrub(line):
    line = credit_phrase.sub("", line)
    line = url_re.sub("", line)
    # Upstream attribution handles and conversion labels are legal credit.
    line = re.sub(r"(?i)\bmue" r"sli-hq(?:/[A-Za-z0-9._~-]+)?", "", line)
    # Identity values and internal names that stay unchanged through this tier.
    line = re.sub(r"(?i)\bmue" r"sli-cli\b", "", line)
    line = re.sub(r"(?i)\bsk-mue" r"sli-meetings\b", "", line)
    line = re.sub(r"(?i)\bcom\.mue" r"slihq\.[A-Za-z0-9._-]+", "", line)
    line = re.sub(r"(?i)\bcom\.mue" r"sli(?:\.[A-Za-z0-9_-]+)*", "", line)
    line = re.sub(r"(?i)application\\? support/mue" r"sli\b", "", line)
    line = re.sub(r"(?i)\bupstream mue" r"sli\b", "", line)
    line = re.sub(r"(?i)AI Systems/(?:AI Systems/)?Mue" r"sli Meeting Transcriptions", "", line)
    line = re.sub(r"\bMUE" r"SLI_[A-Z0-9_]+\b", "", line)
    line = re.sub(r"\bMue" r"sli[A-Z][A-Za-z0-9_]*\b", "", line)
    line = re.sub(r"(?i)\bmue" r"sli-[A-Za-z0-9.<>_-]+", "", line)
    line = re.sub(r"(?i)\bmue" r"sli\.db(?:-(?:wal|shm))?", "", line)
    line = re.sub(r"(?i)\bmue" r"sli\.(?:icns|png|jpg|jpeg|m4a|swift)\b", "", line)
    line = re.sub(r"(?i)~/\.cache/mue" r"sli(?:/[^\s`\"')]*)?", "", line)
    line = re.sub(r"(?i)specs/personal/mue" r"sli(?:/[^\s`\"')]*)?", "", line)
    return line


for path in docs:
    text = read_landed(path)
    if text is None:
        sys.exit(f"missing doc: {path}")
    text = re.sub(
        r"<!--.*?-->",
        lambda match: "\n" * match.group(0).count("\n"),
        text,
        flags=re.S,
    )
    in_credits = False
    for number, raw in enumerate(text.splitlines(), 1):
        if heading_re.match(raw):
            in_credits = bool(credit_heading_re.match(raw))
        if path in ("README.md", f"{app}/README.md") and in_credits and credit_cue_re.search(raw):
            continue
        if path == "references/history-and-open-items.md" and historical_re.search(raw):
            continue
        line = raw
        if path == "references/code-conventions.md":
            # Naming examples derive from internal Skilled Transcriber-prefixed type names.
            line = re.sub(r"(?i)\bMue" r"sli (?:Controller|Cli|Bridge)\b", "", line)
        if old_re.search(scrub(line)):
            sys.exit(f"{path}:{number}")
PY
)" || leg=0
if [ "$leg" = 1 ]; then
  ok_leg "visible brand body scan: user-facing docs keep no old product name"
else
  fail_leg "visible brand body scan: old product name remains in a user-facing doc body${scan_out:+ ($scan_out)}"
fi

exit "$fail"
