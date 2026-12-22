#!/usr/bin/env bash
# Item completion check for the OpenRouter removal packet. Code, test and doc legs
# read the commit carrying the packet Spec trailer. Build and gate logs must carry
# the recorded head line. Read-only and fast: no builds, no test suites and no
# network. Operator rows stay FAIL until ticked in scratch/manual.md.
set -uo pipefail

root="$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "FAIL not in a git repository"; exit 1; }
cd "$root" || { echo "FAIL cannot enter repository root"; exit 1; }

fail=0
say() {
  echo "$1 $2"
  [ "$1" = "FAIL" ] && fail=1
}
report() {
  if [ "$1" -eq 1 ]; then say OK "$2"; else say FAIL "$2"; fi
}

PKT="specs/system/010-app-fork-improvements/111-openrouter-removal"
SCRATCH="$PKT/scratch"
SRC="app/mue""sli-native/sources"
TESTS="app/mue""sli-native/tests/mue""sli-tests"
PACKET_SPEC="system/010-app-fork-improvements/111-openrouter-removal"

blob() { git show "$1:$2" 2>/dev/null; }
has() { grep -Fq -- "$3" <<< "$(blob "$1" "$2")"; }

# 0. Code and render commits carry the packet Spec trailer.
CODE="$(git log HEAD --format=%H --grep="^Spec: $PACKET_SPEC\$" --grep='^feat(app): ' --all-match -n 1 2>/dev/null | sed -n '1p')"
RENDERS="$(git log HEAD --format=%H --grep="^Spec: $PACKET_SPEC\$" --grep='^chore(app): ' --all-match -n 1 2>/dev/null | sed -n '1p')"
leg0=1
[ -n "$CODE" ] && git cat-file -e "${CODE}^{commit}" 2>/dev/null && git merge-base --is-ancestor "$CODE" HEAD 2>/dev/null || leg0=0
[ -n "$RENDERS" ] && git cat-file -e "${RENDERS}^{commit}" 2>/dev/null && git merge-base --is-ancestor "$RENDERS" HEAD 2>/dev/null || leg0=0
if [ "$leg0" = "1" ]; then
  git diff --quiet "$CODE" HEAD -- "$SRC" app/mue''sli-native/tests app/mue''sli-native/Package.swift app/feature-catalog app/manual-testing-playbook app/database-schema.md app/design-system/mue''sli-design-system.html app/changelog references README.md scripts app/scripts || leg0=0
fi
if [ "$leg0" = "1" ]; then
  say OK "code commit ${CODE:0:8} and render commit ${RENDERS:0:8} carry the packet Spec trailer and only the packet records changed after them"
else
  say FAIL "missing or stale packet commits"
fi

# 1. OpenRouter source removal, kept generic endpoint.
leg1=1
for gone in \
  "$SRC/mue""sli-native-app/open-router-auth-manager.swift" \
  "$SRC/mue""sli-native-app/open-router-transcription-client.swift" \
  "$TESTS/open-router-auth-tests.swift" \
  "$TESTS/open-router-transcription-client-tests.swift"; do
  git cat-file -e "$CODE:$gone" 2>/dev/null && leg1=0
done
if [ -n "$CODE" ]; then
  if git grep -nE 'OpenRouterAuthManager|OpenRouterTranscriptionClient|OpenRouterModelCatalog|OpenRouterModelSelection|OpenRouterCredentialStore|OpenRouterCredentialResolver|OpenRouterHostedDictationSession|OpenRouterDictationModelSelection|OpenRouterModelCatalogLoadState|LLMBackendOption\.openRouter|DictationProvider\.openRouter|MeetingSummaryBackendOption\.openRouter|\.openRouter\b|openRouterAuth|openRouterModel|openRouterAPIKey|openRouterDictationModel|postProcessorOpenRouterModel|openRouterSummary|openRouterTranscription|openRouterURL|extractOpenRouterText' "$CODE" -- "$SRC" >/dev/null 2>&1; then
    leg1=0
  fi
  for pair in \
    "$SRC/mue""sli-native-app/llm-backend-option.swift|static let customLLM" \
    "$SRC/mue""sli-native-app/settings-view.swift|customLLMSettingsRows" \
    "$SRC/mue""sli-native-app/meeting-summary-client.swift|summarizeWithChatCompletions" \
    "$SRC/mue""sli-native-app/meeting-summary-client.swift|resolveCustomLLMURL" \
    "$SRC/mue""sli-native-app/meeting-summary-client.swift|extractChatCompletionsText" \
    "$SRC/mue""sli-native-app/meeting-text-generation-client.swift|CustomLLMRequestHeaders.apply" \
    "$SRC/mue""sli-native-app/transcript-cleanup-client.swift|cleanWithChatCompletions"; do
    path="${pair%%|*}"; needle="${pair#*|}"
    has "$CODE" "$path" "$needle" || leg1=0
  done
else
  leg1=0
fi
report "$leg1" "OpenRouter source files and symbols are gone, generic Custom LLM paths and headers stay"

# 2. Migration and fallback.
leg2=1
if [ -n "$CODE" ]; then
  fs="$SRC/mue""sli-native-app/config-store.swift"
  for needle in 'deleteRemovedOpenRouterCredential' 'containsRemovedOpenRouterState' 'removedOpenRouterKeys' '"openrouter-auth"' '"openrouter-auth.json"' 'try migration.delete()'; do
    has "$CODE" "$fs" "$needle" || leg2=0
  done
  has "$CODE" "$SRC/mue""sli-native-app/models.swift" 'MeetingSummaryBackendOption.resolved(' || leg2=0
  has "$CODE" "$SRC/mue""sli-native-app/models.swift" 'cleaned.backend = nil' || leg2=0
  has "$CODE" "$SRC/mue""sli-native-app/models.swift" 'cleaned.model = nil' || leg2=0
  has "$CODE" "$SRC/mue""sli-native-app/chat-model-catalog.swift" 'MeetingSummaryBackendOption.all.first(where: { $0.backend == backend })' || leg2=0
  has "$CODE" "$SRC/mue""sli-cli/transcribe-command.swift" '== "openrouter"' || leg2=0
  has "$CODE" "$SRC/mue""sli-cli/transcribe-command.swift" '? "chatgpt" : decodedBackend' || leg2=0
  for needle in 'openRouterConfigMigratesToSupportedDefault' 'storedOpenRouterCredentialDeletedOnLoad'; do
    has "$CODE" "$TESTS/config-store-tests.swift" "$needle" || leg2=0
  done
  has "$CODE" "$TESTS/credential-migration-tests.swift" 'failedOpenRouterCredentialDeletionDoesNotHideOtherStoredProviderCredentials' || leg2=0
  has "$CODE" "$TESTS/mue""sli-cli-tests.swift" 'summaryConfigMigratesOpenRouterSelection' || leg2=0
else
  leg2=0
fi
report "$leg2" "old config falls back to supported defaults, keeps unrelated keys and deletes a stored OpenRouter credential"

# 3. Tests, suites and filters.
leg3=1
if [ -n "$CODE" ]; then
  hp="$TESTS/hosted-dictation-policy-tests.swift"
  for needle in '@Suite("Hosted dictation policy")' 'struct HostedDictationPolicyTests' 'func fallbackPolicy' 'func activationPolicy'; do
    has "$CODE" "$hp" "$needle" || leg3=0
  done
  if git grep -qE 'OpenRouterAuthTests|OpenRouterTranscriptionClientTests' "$CODE" -- scripts/fork.sh app/scripts/run_ci_test_shard.sh >/dev/null 2>&1; then leg3=0; fi
  has "$CODE" scripts/fork.sh '  HostedDictationPolicyTests' || leg3=0
  has "$CODE" app/scripts/run_ci_test_shard.sh 'HostedDictationPolicyTests' || leg3=0
  has "$CODE" "$TESTS/README.md" 'hosted-dictation-policy-tests.swift' || leg3=0
  if git grep -qi 'openrouter' "$CODE" -- "$TESTS/README.md" >/dev/null 2>&1; then leg3=0; fi
else
  leg3=0
fi
report "$leg3" "OpenRouter suites are gone, hosted dictation policy suite is registered and mixed suites compile"

# 4. Docs, catalog and playbook.
leg4=1
if [ -n "$CODE" ]; then
  if git grep -qi 'openrouter' "$CODE" -- app/feature-catalog app/manual-testing-playbook README.md references/app/credential-storage.md references/app/meeting-chat-architecture.md >/dev/null 2>&1; then
    leg4=0
  fi
  has "$CODE" app/changelog/v0.1.1.0.md '## OpenRouter Removal' || leg4=0
  [ -s "$PKT/acceptance-criteria.md" ] || leg4=0
else
  leg4=0
fi
cat_out="$(python3 -I -B app/fork/conversion/check_catalog_anchors.py --catalog app/feature-catalog --root app --features app/fork/features.tsv 2>&1 | tail -1)"
play_out="$(python3 -I -B app/fork/conversion/check_playbook_scenarios.py --playbook app/manual-testing-playbook --catalog app/feature-catalog 2>&1 | tail -1)"
conv_out="$(python3 -I -B app/fork/conversion/convention_check.py app 2>&1 | tail -1)"
img_out="$(python3 -I -B app/fork/conversion/check_readme_images.py --root . 2>&1 | tail -1)"
[[ "$cat_out" == "entries=280 anchors=1114 violations=0" ]] || leg4=0
[[ "$play_out" == "scenarios=280 entries=280 violations=0" ]] || leg4=0
[[ "$conv_out" == "violations=0" ]] || leg4=0
[[ "$img_out" == "RESULT: PASS" ]] || leg4=0
report "$leg4" "catalog [$cat_out], playbook [$play_out], convention [$conv_out], README images [$img_out] and docs offer no OpenRouter"

# 5. Renders.
leg5=1
[ -s "app/assets/screenshots/screens/dark/27b-settings-dictation-provider-menu.png" ] || leg5=0
grep -Fq 'Head: ' app/assets/screenshots/screens/index.md || leg5=0
if ! grep -Fq "Head: $CODE" app/assets/screenshots/screens/index.md; then leg5=0; fi
grep -Fq 'pngs=225 linked=225 missing_links=0 unlinked=0' "$SCRATCH/check-set.log" 2>/dev/null || leg5=0
grep -Fq 'RESULT: PASS' "$SCRATCH/check-set.log" 2>/dev/null || leg5=0
grep -Fq 'SCREENSHOT-RENDER wrote 225 pictures' "$SCRATCH/render.log" 2>/dev/null || leg5=0
report "$leg5" "the changed Provider menu render is taken, indexes name the code head and check_set.py PASS at 225 pictures"

# 6. Build, gates and evidence logs.
leg6=1
build="$SCRATCH/build.log"
[ -s "$build" ] || leg6=0
if [ "$leg6" = "1" ]; then
  [ "$(grep -E '^head=' "$build" | head -1)" = "head=$CODE" ] || leg6=0
  grep -Eq '^ok[[:space:]]+[^:]+: signature, com\.(skilled\.transcriber|[a-z]+\.app), no update feed, LocalVQE, fork settings, fork markers, Shortcuts metadata$' "$build" || leg6=0
  grep -Fq 'build exit=0' "$build" || leg6=0
fi
counts=""
for n in 1 2; do
  log="$SCRATCH/gate$n.log"
  [ -s "$log" ] || leg6=0
  if [ -s "$log" ]; then
    ghead="$(sed -n 's/^head: //p' "$log" | head -1)"
    if [ -n "$ghead" ] && git rev-parse --verify "${ghead}^{commit}" >/dev/null 2>&1; then
      gsha="$(git rev-parse "${ghead}^{commit}")"
      if ! { git merge-base --is-ancestor "$gsha" HEAD 2>/dev/null && git diff --quiet "$gsha" HEAD -- app references README.md scripts; }; then leg6=0; fi
    else
      leg6=0
    fi
    tail -n 1 "$log" | grep -Eq '^gate exit=0 seconds=[0-9]+$' || leg6=0
    if grep -aEq 'Test run with [0-9]+ tests in [0-9]+ suites failed|Suite "[^"]+" failed|Test "[^"]+" failed|recorded an issue|with [1-9][0-9]* failures?' "$log"; then leg6=0; fi
    c="$(grep -aoE 'Test run with [0-9]+ tests in [0-9]+ suites passed' "$log" | tail -1)"
    [ -n "$c" ] || leg6=0
    if [ -z "$counts" ]; then counts="$c"; elif [ "$c" != "$counts" ]; then leg6=0; fi
  fi
done
[ "$counts" = "Test run with 3194 tests in 294 suites passed" ] || leg6=0
report "$leg6" "build ok and both gates exit 0 with equal counts ($counts) and no failures"

# 7. Records, questions and validation.
leg7=1
ac_file="$PKT/acceptance-criteria.md"
if [ -s "$ac_file" ]; then
  rows=0
  while IFS= read -r line; do
    case "$line" in
      '| AC-'*)
        rows=$((rows + 1))
        status="$(printf '%s\n' "$line" | awk -F'|' '{gsub(/^[ \t]+|[ \t]+$/,"",$6); print $6}')"
        evidence="$(printf '%s\n' "$line" | awk -F'|' '{gsub(/^[ \t]+|[ \t]+$/,"",$5); print $5}')"
        if [ -z "$status" ] || [ "$status" = "Unmet" ] || [ -z "$evidence" ]; then leg7=0; fi
        ;;
    esac
  done < "$ac_file"
  [ "$rows" -ge 11 ] || leg7=0
else
  leg7=0
fi
qtable="$(sed -n '/^## 11\. OPEN QUESTIONS AND ANSWERS/,/^<!-- \/ANCHOR:questions -->/p' "$PKT/spec.md")"
for i in 1 2 3 4 5 6 7 8 9 10 11 12; do
  printf '%s\n' "$qtable" | grep -Eq "^\| Q$i \|" || leg7=0
done
printf '%s\n' "$qtable" | grep -qi 'answer' || leg7=0
summary="$PKT/implementation-summary.md"
[ -s "$summary" ] || leg7=0
grep -q 'RESULT: PASSED' "$summary" || leg7=0
grep -Eq 'P0|P1' "$summary" || leg7=0
for f in spec.md plan.md tasks.md checklist.md acceptance-criteria.md implementation-summary.md description.json graph-metadata.json goal.md scripts/done-check.sh scripts/check_set.py; do
  [ -s "$PKT/$f" ] || leg7=0
done
if [ -x .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh ]; then
  bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh "$PKT" --strict 2>&1 | grep -q 'RESULT: PASSED' || leg7=0
else
  leg7=0
fi
report "$leg7" "packet docs, 12 recorded answers, every acceptance row and strict validation hold"

# 8. Operator manual rows.
manual="$SCRATCH/manual.md"
row() {
  if [ -s "$manual" ] && grep -Fq -- "- [x] $1" "$manual"; then
    say OK "$2"
  else
    say FAIL "$2 (operator: tick '$1' in scratch/manual.md after checking it)"
  fi
}
row "manual: provider menus" "manual: in the installed app, the Dictations Provider menu lists Local and OpenAI without OpenRouter, Meeting summaries lists no OpenRouter and Settings and onboarding show no OpenRouter rows while the Custom LLM endpoint still answers"
row "manual: old OpenRouter config" "manual: a copy of an old config naming OpenRouter starts with ChatGPT, keeps unrelated settings and shows no OpenRouter row"

echo
if [ "$fail" -eq 0 ]; then echo "RESULT: PASS"; else echo "RESULT: FAIL"; fi
exit "$fail"
