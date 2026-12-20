#!/usr/bin/env bash
# ───────────────────────────────────────────────────────────────
# COMPONENT: MUESLI FORK
# ───────────────────────────────────────────────────────────────
# SPDX-License-Identifier: Apache-2.0
# Builds and installs the forked Skilled Transcriber app. The folder app/ is the source of
# the fork and is edited directly. Upstream Muesli is an ideas reference only and is
# not merged into this tree. The patch files were deleted and live in git history.
#
# Usage:
#   fork.sh status                        Installed app, staged build, fork marker count
#   fork.sh build                         Build and sign to the staging folder, then verify
#   fork.sh previews                      Build the Debug SwiftUI previews with xcodebuild
#   fork.sh install                       Replace /Applications/Skilled Transcriber.app with the staged
#                                         build, after dated backups. Skilled Transcriber must be closed
#
# Environment:
#   MUESLI_FORK_CACHE       Build cache and staging (default ~/Library/Caches/muesli-fork/<tree>)
#   MUESLI_FORK_BACKUP_DIR  App backups (default ~/Library/Application Support/muesli-fork/backups)
#   MUESLI_SIGN_IDENTITY    Signing identity (default: the first "Apple Development" identity)
#
# Exit Codes:
#   0 - Done
#   1 - A step failed: a failed check, test or build
#   2 - Refused before any change: bad usage, Skilled Transcriber running

set -euo pipefail

# ───────────────────────────────────────────────────────────────
# 1. CONFIGURATION
# ───────────────────────────────────────────────────────────────

SKILL_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
readonly SKILL_ROOT
readonly APP_SRC="${SKILL_ROOT}/app"
# The fork layer lives inside the app tree; upstream ships no fork/ folder of its own.
readonly FORK_DIR="${APP_SRC}/fork"
readonly SETTINGS_FILE="${FORK_DIR}/settings.json"
# One literal per fork feature, a literal only that change adds: a built app proves each feature is in it.
readonly MARKERS_FILE="${FORK_DIR}/markers.json"
# Builds run from a copy in the cache: upstream's scripts write into their own
# tree (dist-native/, local-vqe/lib/), and app/ sits in a synced folder.
# Each source tree keeps its own cache, so alternating between checkouts never
# swaps one tree over another in the same build folder and forces a cold rebuild.
readonly TREE_ID="$(basename "${SKILL_ROOT}" | tr -cs 'A-Za-z0-9._-' '-')$(printf '%s' "${SKILL_ROOT}" | shasum -a 256 | cut -c1-12)"
readonly CACHE="${MUESLI_FORK_CACHE:-${HOME}/Library/Caches/muesli-fork/${TREE_ID}}"
readonly BUILD_SRC="${CACHE}/src"
readonly STAGE_DIR="${CACHE}/stage"
readonly STAGED_APP="${STAGE_DIR}/Skilled Transcriber.app"
readonly BACKUP_DIR="${MUESLI_FORK_BACKUP_DIR:-${HOME}/Library/Application Support/muesli-fork/backups}"
readonly APP="/Applications/Skilled Transcriber.app"
readonly SUPPORT="${HOME}/Library/Application Support/Muesli"
readonly CONFIG="${SUPPORT}/config.json"
readonly BUNDLE_ID="com.muesli.app"
readonly LSREGISTER="/System/Library/Frameworks/CoreServices.framework/Versions/Current/Frameworks/LaunchServices.framework/Versions/Current/Support/lsregister"

# ───────────────────────────────────────────────────────────────
# 2. HELPERS
# ───────────────────────────────────────────────────────────────

die() {
  echo "fork.sh: $*" >&2
  exit 1
}

refuse() {
  echo "fork.sh: $*" >&2
  exit 2
}

sync_build_src() {
  mkdir -p "${BUILD_SRC}"
  # Protect the built LocalVQE runtime: it is not in the tree and takes minutes to rebuild.
  rsync -a --delete --filter='P muesli-native/local-vqe/lib/' --exclude=/fork/ "${APP_SRC}/" "${BUILD_SRC}/"
}

# Suites the gate runs, one name per line. A change that adds tests adds its suites here.
# A filter matches a suite by its type name. A test file that holds several suites needs one
# line per suite, because a kebab-case file name never matches a suite name.
readonly TEST_FILTERS=(
  AppConfigTests
  AppConfigAppearanceTests
  MeetingAutoStopPolicyTests
  MeetingCallEndPolicyTests
  MeetingCallBoundaryPolicyTests
  MeetingSilenceAutoStopTests
  MeetingSplitServiceTests
  MeetingSignalProbeTests
  MeetingSummaryBackendTests
  MeetingResummarizationPolicyTests
  MeetingTemplateResolutionTests
  MeetingHookRunnerTests
  MeetingHookIntegrationTests
  CustomWordDictionaryTests
  DictionaryFileOperationsTests
  GlobalSearchTests
  GlobalSearchWorkerTests
  MuesliCLITests
  ForkQueryPlanTests
  CustomMeetingTemplateCodecTests
  MeetingTemplateFileOperationsTests
  MeetingTemplatesDefaultFallbackTests
  MeetingTemplatePlaceholderTests
  MeetingTemplatesPageTests
  MeetingTemplatesGuidedStackTests
  MeetingTemplateSnapshotStoreTests
  MeetingCandidateResolverTests
  MeetingNotificationControllerTests
  MeetingNowOverlayLogicTests
  MeetingNowOverlayLifecycleTests
  MeetingNowOverlayTimerTests
  FloatingSurfacesTests
  NotchIndicatorTests
  FeedbackCapturePillTests
  RecordingIndicatorStyleTests
  QuillAssistantTests
  GoogleCalendarTests
  MeetingSummaryClientTests
  HostedDictationPolicyTests
  MeetingMarkdownAutoExporterTests
  MeetingSessionDiagnosticsTests
  TranscriptFormatterTests
  MicrophoneBleedFilterTests
  MeetingNeuralAecTests
  MeetingTranscriptRepairTests
  StreamingVadControllerTests
  MeetingChatRetrievalTests
  MeetingChatContextBudgetTests
  ChatModelSettingsTests
  ChatModelPickerTests
  ChatComposerRowTests
  ChatSkillsCatalogTests
  ChatSkillsSlashTests
  ChatSkillsPanelTests
  ChatAnswerMarkdownTests
  InsightsTests
  InsightsBklitChartTests
  MeetingVocabularyTests
  TranscriptReconcilerTests
  MeetingRecordingTranscriberTests
  CustomWordMetadataTests
  DictionaryBrowserTests
  DictionaryTableTests
  MuesliInlineTableTests
  CustomWordCorpusTests
  MeetingVocabularyCorpusTests
  ComputerUseSettingsTests
  UpdateFailureGuidanceTests
  FeedbackCaptureTranscriptTests
  MeetingRecordingWriterTests
  MeetingCaptureModeTests
  MeetingCaptureModeTraceTests
  MeetingCaptureModeChoicesTests
  MeetingCaptureModeControlTests
  JaroWinklerTests
  CustomWordMatcherApplyTests
  MeetingSummaryCapNoticeTests
  UpdateActionRoutingTests
  SidebarHitAreaTests
  SpeakerVoiceprintMatcherTests
  SpeakerIdentityStoreTests
  MeetingParticipantStoreTests
  SpeakerPrintAccumulatorTests
  SpeakerIdentitySettingsTests
  SpeakerIdentityCaptureTests
  SpeakerIdentityPrivacyTests
  SpeakerNameLayerTests
  SpeakerAssignmentServiceTests
  SpeakerBackfillAlignmentTests
  SpeakerRosterTests
  SpeakerReviewStoreReadTests
  SpeakerCLIReadTests
  SpeakerCLIWriteTests
  SpeakerCLIReviewTests
  SpeakerCLIBinaryTests
  SpeakerCrossProcessTests
  SpeakerSamplePlayerTests
  SpeakerThresholdCalibrationTests
  SpeakerNameSummaryInputTests
  SpeakerStopNamingTests
  SpeakerRetranscriptionRemapTests
  SpeakerRetranscriptionNamingTests
  SpeakerSampleRemovalTests
  SpeakerSampleRemovalMemoryOffTests
  SpeakerNameChatInputTests
  LiveProvisionalSpeakerNamesTests
  SpeakerForgetMergeTests
  SpeakerNameExportTests
  SpeakerNameCLITests
  SpeakerBackfillServiceTests
  AgentTerminalLaunchPlanTests
  AgentTerminalFolderPreparerTests
  AgentTerminalGuardrailTests
  ChatPageModeTests
  ChatPopoverLayoutTests
  ChatPopoverKeyTests
  ChatWindowControllerTests
  ChatPopoverNavigationTests
  SpeakerNameSurfaceTests
  PeopleViewModelTests
  PeopleSidebarOrderTests
  LiveSpeakerGrouperTests
  SystemChunkPurityTests
  LiveSpeakerNamingTests
  WindowAppearanceTests
  SpeakerViewRenderTests
  SpeakerStopSaveFailureTests
  SpeakerMergeRetranscriptionTests
  SpeakerDroppedNameRecordTests
  SpeakerRetranscriptionRecordTests
  SpeakerNameHistorySQLTests
  SpeakerNameCitationTests
  SpeakerBackfillReviewBusyTests
  SpeakerBackfillReviewStartTests
  SpeakerResumeLabelTests
  SpeakerMergeDroppedUndoTests
  SpeakerDroppedNameOptionTests
  SpeakerCitationSurfaceTests
  SpeakerCaptureConfirmedSampleTests
  SpeakerSourcesRefreshTests
  SpeakerResumeStopSummaryTests
  SpeakerNameHistoryBatchTests
  SpeakerChatExportThreadTests
  SpeakerReviewFixStoreTests
  SpeakerReviewFixViewTests
  SpeakerMergeConfirmUndoTests
  SpeakerSampleRemovalAtomicTests
  SpeakerResumeEmptyNotesTests
  SpeakerViewWiringTests
  SpeakerDetailWiringTests
  SpeakerStoreRuleTests
  SpeakerNamingRuleTests
  SpeakerPeoplePageTests
  SpeakerMeetingViewTests
  SpeakerBackfillWriteTests
  SpeakerPlaybackExportTests
  SpeakerNameChangeThreadTests
  SpeakerJournalPruneTests
  SpeakerPeopleFailedReadTests
  SpeakerIdentifierNameTests
  SpeakerBackfillLastReviewTests
  SpeakerSurfaceStateTests
  DictionaryConfigFileTests
  DictionaryApplyReportTests
  DictionaryExternalChangeTests
  DictionaryCLIReadTests
  DictionaryCLIWriteTests
  DictionaryCLIBinaryTests
  MuesliZoomStepTests
  MuesliZoomPersistenceTests
  ZoomPreviewBudgetTests
  ZoomMenuTests
  FeedbackWindowZoomTests
  AIBubbleZoomTests
  MuesliMetricsTests
  MuesliColorRolesTests
  MuesliModeStyleTests
  MuesliTokenTierTests
  DesignTokenExportTests
  DesignSystemManifestTests
  DesignSystemComponentsTests
  DesignSystemAtomTests
  DesignSystemMoleculeTests
  DesignSystemOrganismTests
  DesignSystemCatalogTests
  DesignSystemConventionTests
  OnboardingFlowTests
  OnboardingProgressTests
  OnboardingRedesignTests
  DesignReviewExperimentalTests
  MuesliDarkOnlyAppearanceTests
  MuesliNeutralAccentTests
  MarkdownEditorZoomTests
  NotesBlockEditorSpikeTests
  NotesBlockEditorTests
  NotesMarkdownCorpusTests
  ZoomDashboardWindowTests
  ZoomSheetFitTests
  TimeTurnerFocusZoomTests
  SpeakerPickerKeyboardTests
  SpeakerPickerAddPersonTests
  WavWriterChannelTests
  MeetingRecordingChannelTests
  MeetingRecordingStereoWriterTests
  MeetingRecordingAACBitrateTests
  MeetingRecordingFormatDefaultTests
  StereoRecordingFullPassTests
  SpeakerRetranscriptionRoutesTests
  MeetingFullPassPolicyTests
  MeetingMicrophoneDeliveryTests
  MLXSpeechBackendTests
  MLXSpeechWiringTests
  UIPolishConventionTests
  MeetingNotesSwitchTests
  MeetingRegenerateUndoTests
  MeetingPlaybackModelTests
  MuesliSearchHighlightTests
  MeetingMarkMomentTests
  RecordingSideBySideTests
  MeetingNotesCheckboxTests
  MeetingNotesMarkdownBlockTests
  TranscriptSpeakerRowTests
  TranscriptTurnsTests
  TranscriptProcessingTabsTests
  TranscriptFindTests
  MeetingSearchTargetTests
  TranscriptPlayFromLineTests
  ScreenshotReferenceRenderTests
  MuesliListSelectionTests
  MuesliKeyRoutingTests
  MuesliActionPanelTests
  TodayOverviewTests
  MeetingsBottomEdgeTests
  MergedMeetingsBrowserTests
  MeetingsAreaDesignTests
  FolderSummaryTests
  FolderBrowserTests
  MuesliTileGridTests
  FolderMeetingRowsStoreTests
  MeetingsNavigationTests
  MeetingBrowserLogicTests
  MeetingDetailPrimaryActionTests
  MeetingDetailActionPanelTests
  MeetingDetailKeyTests
  MeetingDetailHeaderTests
  MeetingsComposerPanelTests
  MuesliActionPanelStateTests
  MeetingsListGapTests
  MeetingsPreviewCopyTests
  MeetingPageTests
  MeetingsFiguresLineTests
  MeetingsActivityScopeTests
  MeetingsActivityActionTests
  TimelineRedirectTests
  ActivityRowTests
  ActivityActionTests
  ActivityKeyTests
  ActivityHeaderTests
  GlobalSearchScopeTests
  GlobalSearchRowTests
  GlobalSearchActionTests
  GlobalSearchMatchTextTests
  MuesliSearchBarTests
  SidebarSectionTests
  SidebarShortcutTests
  PeopleListLayoutTests
  PeopleTableTests
  PeopleFactsReadTests
  ActionBarHeaderTests
  PeopleStoreTests
  SettingsSectionListTests
  SettingsWindowTabsTests
  SettingsWindowRoutingTests
  SettingsWindowSearchTests
  MuesliToolbarTabsKeysTests
  SettingsFormStyleTests
  ShortcutsTableTests
  CalendarReaderTests
  UIInspectionTests
  ModelsListLayoutTests
  ForkBrandingTests
  ForkVisibleBrandTests
  ForkSponsorRemovalTests
  AboutTaglineTests
  AppReleaseVersionTests
  ModelsRowChipResolverTests
  ModelsListRowLayoutTests
  ModelsRowChipActionTests
  ModelsListRowAccessibilityTests
  ItemContextMenuTests
  ItemContextMenuConventionTests
  AboutAcknowledgementsTests
  AboutNoticesViewTests
  DictationStoreTests
  MeetingDiscardSheetTests
  MeetingStopPhaseTests
  MeetingDiscardOrderTests
  MeetingStopAbandonGateTests
  PhosphorIconTests
  MenuPanelV2Tests
  NativeDropdownGuardTests
  MenuPanelTriggerTests
  PageHistoryRoutingTests
  MenuContextV2Tests
  StatusPanelMenuTests
  NotificationChevronMenuTests
  SettingsDefinitionOrderTests
  ExportFormatTests
  DateFieldCalendarTests
  FolderSectionsTests
  ActionCopyOrderTests
  ResponsiveSidebarTests
  CleanupPresetRowTests
  MuesliBridgeDeviceIdentityTests
  MeetingContactIdentityTests
  GranolaImportTests
  GlobalSearchPresentationTests
  OverlayDismissLayerTests
  PasteShortcutTests
  SidebarToggleShortcutTests
  SettingsReviewTests
)

run_checkers() {
  python3 -I "${SKILL_ROOT}/app/fork/conversion/check_readme_images.py" --root "${SKILL_ROOT}"
}

run_tests() {
  local filter
  filter="$(printf '%s|' "${TEST_FILTERS[@]}")"
  filter="${filter%|}"
  run_checkers
  sync_build_src
  echo "== tests: ${filter}"
  swift test --package-path "${BUILD_SRC}/muesli-native" \
    --scratch-path "${CACHE}/spm/test" --filter "${filter}"
  # The shared library's own XCTests, the markdown parser among them, live in their own package.
  echo "== tests: AIElementsSwift"
  swift test --package-path "${BUILD_SRC}/ai-elements-swift" \
    --scratch-path "${CACHE}/spm/ai-elements-test"
}

muesli_running() {
  pgrep -f "${APP}/Contents/MacOS/Muesli" >/dev/null 2>&1 \
    || pgrep -f "/Applications/Muesli.app/Contents/MacOS/Muesli" >/dev/null 2>&1
}

verify_markers() {
  local app="$1" file="$2" name marker found path entries
  [[ -f "${file}" ]] || die "missing ${file}"
  # Parse into a variable first: a failing parser behind a process substitution would
  # end the loop with no entry and let the check print ok over nothing.
  entries="$(python3 -c '
import json, sys
for name, marker in json.load(open(sys.argv[1])).items():
    print(name + "\t" + marker)
' "${file}")" || die "cannot read the marker map ${file}"
  [[ -n "${entries}" ]] || die "the marker map ${file} holds no entry, so no fork feature is proven"
  # The built app is the evidence for each fork feature.
  while IFS=$'\t' read -r name marker; do
    # A short literal is in the app with or without the fork feature, so it proves nothing.
    (( ${#marker} >= 16 )) || die "${name} has a marker under 16 bytes: ${marker}"
    found=0
    for path in "${app}/Contents/MacOS/"*; do
      [[ -f "${path}" ]] || continue
      # Read each file directly: piping strings into grep -q dies of SIGPIPE under pipefail.
      if grep -qaF -- "${marker}" "${path}"; then
        found=1
        break
      fi
    done
    (( found == 1 )) || die "fork feature ${name} has a marker that is in no file of ${app}/Contents/MacOS/: ${marker}"
  done <<< "${entries}"
}

# The Shortcuts actions of the app, one intent type name per line, as Metadata.appintents keys them.
# A change that adds an intent adds its name here.
readonly SHORTCUT_ACTIONS=(
  StartDictationIntent
  StopDictationIntent
  StartMeetingIntent
  StopMeetingIntent
  GetLastDictationIntent
  GetLastMeetingIntent
)

verify_shortcuts() {
  local app="$1" folder data actions name
  folder="${app}/Contents/Resources/Metadata.appintents"
  data="${folder}/extract.actionsdata"
  [[ -d "${folder}" ]] || die "no ${folder}, so the Shortcuts app would list no muesli action"
  [[ -f "${data}" ]] || die "no ${data}, so the Shortcuts app would list no muesli action"
  # Parse into a variable first, so a failing parser cannot look like an app with no action to miss.
  actions="$(python3 -c '
import json, sys
actions = json.load(open(sys.argv[1]))["actions"]
if not isinstance(actions, dict):
    sys.exit("actions is not a map")
print("\n".join(actions))
' "${data}")" || die "cannot read the actions in ${data}"
  [[ -n "${actions}" ]] || die "${data} holds no action"
  for name in "${SHORTCUT_ACTIONS[@]}"; do
    grep -qxF -- "${name}" <<< "${actions}" || die "Shortcuts action ${name} is missing from ${data}"
  done
}

verify_app() {
  local app="$1" feed bundle key
  codesign --verify --deep --strict "${app}" || die "signature check failed: ${app}"
  bundle="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "${app}/Contents/Info.plist")"
  [[ "${bundle}" == "${BUNDLE_ID}" ]] || die "bundle ID is ${bundle}, expected ${BUNDLE_ID}"
  feed="$(/usr/libexec/PlistBuddy -c 'Print :SUFeedURL' "${app}/Contents/Info.plist" 2>/dev/null || true)"
  # An empty feed keeps Sparkle from starting, so no upstream release replaces the fork.
  [[ -z "${feed}" ]] || die "SUFeedURL is set (${feed}); an upstream update would replace the fork"
  # shellcheck source=/dev/null
  source "${BUILD_SRC}/scripts/localvqe_runtime.sh"
  muesli_localvqe_runtime_is_complete "${app}/Contents/MacOS" || die "LocalVQE runtime incomplete in ${app}"
  # Each setting the fork needs must be known to the binary, or the built app would ignore it.
  while IFS= read -r key; do
    # Read the binary directly: piping strings into grep -q dies of SIGPIPE under pipefail.
    grep -qaF -- "${key}" "${app}/Contents/MacOS/Muesli" || die "binary does not know setting ${key}"
  done < <(python3 -c 'import json,sys; print("\n".join(json.load(open(sys.argv[1]))))' "${SETTINGS_FILE}")
  verify_markers "${app}" "${MARKERS_FILE}"
  verify_shortcuts "${app}"
  echo "ok    ${app}: signature, ${BUNDLE_ID}, no update feed, LocalVQE, fork settings, fork markers, Shortcuts metadata"
}

# ───────────────────────────────────────────────────────────────
# 3. COMMANDS
# ───────────────────────────────────────────────────────────────

cmd_status() {
  local version team kind markers
  # Count in an assignment: a failure inside the echo would print a blank count and exit 0.
  markers="$(python3 -c 'import json,sys; print(len(json.load(open(sys.argv[1]))))' "${MARKERS_FILE}" 2>/dev/null)" \
    || die "cannot read the marker map ${MARKERS_FILE}"
  echo "fork      tree is the source, ${markers} fork feature marker(s)"
  if [[ -d "${APP}" ]]; then
    version="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "${APP}/Contents/Info.plist")"
    team="$(codesign -dv "${APP}" 2>&1 | sed -n 's/^TeamIdentifier=//p')"
    kind="upstream"
    [[ -z "$(/usr/libexec/PlistBuddy -c 'Print :SUFeedURL' "${APP}/Contents/Info.plist" 2>/dev/null || true)" ]] && kind="fork"
    echo "installed ${version}, ${kind} build, team ${team}"
  fi
  [[ -d "${STAGED_APP}" ]] && echo "staged    ${STAGED_APP}"
  return 0
}

cmd_build() {
  local identity libdir xcconfig
  [[ -d "${APP_SRC}" ]] || refuse "app/ is missing"
  echo "== check: README images"
  run_checkers
  sync_build_src
  libdir="${BUILD_SRC}/muesli-native/local-vqe/lib"
  # shellcheck source=/dev/null
  source "${BUILD_SRC}/scripts/localvqe_runtime.sh"
  if ! muesli_localvqe_runtime_is_complete "${libdir}"; then
    echo "== LocalVQE runtime"
    LOCALVQE_REPO="${CACHE}/localvqe" MUESLI_LOCALVQE_LIB_DIR="${libdir}" "${BUILD_SRC}/scripts/build_localvqe.sh"
  fi
  identity="${MUESLI_SIGN_IDENTITY:-$(security find-identity -v -p codesigning | sed -n 's/.*"\(Apple Development: .*\)"$/\1/p' | head -1)}"
  [[ -n "${identity}" ]] || refuse "no Apple Development signing identity found; set MUESLI_SIGN_IDENTITY"
  mkdir -p "${STAGE_DIR}"
  # Two kinds of file stop the Xcode build. Xcode would copy both READMEs of the app shell folder to
  # one Resources/README.md. The .metal files need the Metal Toolchain, which Xcode does not include.
  # Without them the app carries no MLX shader library, as a SwiftPM build carries none.
  xcconfig="${CACHE}/xcodebuild.xcconfig"
  echo 'EXCLUDED_SOURCE_FILE_NAMES = *.metal */muesli-native-app-shell/*.md' > "${xcconfig}"
  echo "== build: release, signed locally, to ${STAGE_DIR}"
  # Local signing keeps a stable identity, so macOS permission grants survive rebuilds.
  # The xcodebuild path needs xcodegen and full Xcode. It is the only path that makes Metadata.appintents, which the Shortcuts app needs to find the actions.
  # SwiftTerm, the terminal of the Agent terminal, ships a build tool plugin that reads git state and writes
  # two generated Swift files. xcodebuild stops at a package plugin it was not told to trust, so this build trusts
  # the plugins of its packages. SwiftPM builds and the gate run that plugin without asking.
  MUESLI_TRUST_PACKAGE_PLUGINS=1 \
  MUESLI_INSTALL_DIR="${STAGE_DIR}" \
  MUESLI_USE_XCODE_BUILD=1 \
  MUESLI_XCODEBUILD_DERIVED_DATA="${CACHE}/xcodebuild/release" \
  XCODE_XCCONFIG_FILE="${xcconfig}" \
  MUESLI_SKIP_SIGN=1 \
  MUESLI_SIGN_IDENTITY="${identity}" \
  MUESLI_ENTITLEMENTS="${BUILD_SRC}/scripts/MuesliLocalOnly.entitlements" \
  MUESLI_LOCALVQE_LIB_DIR="${libdir}" \
  MUESLI_REQUIRE_LOCALVQE=1 \
  MUESLI_SPARKLE_FEED_URL="" \
  MUESLI_SWIFTPM_SCRATCH_PATH="${CACHE}/spm/release" \
    "${BUILD_SRC}/scripts/build_native_app.sh" release
  # Xcode registers its throwaway app with macOS, which then knows the same actions a second time.
  # An incremental build registers nothing, and unregistering an unknown app exits non-zero.
  "${LSREGISTER}" -u "${CACHE}/xcodebuild/release/Build/Products/Release/Muesli.app" >/dev/null 2>&1 || true
  verify_app "${STAGED_APP}"
}

cmd_previews() {
  [[ -d "${APP_SRC}" ]] || refuse "app/ is missing"
  echo "== previews: Debug build of MuesliNativeAppCore to ${CACHE}/xcodebuild/previews"
  sync_build_src
  (
    cd "${BUILD_SRC}/muesli-native"
    xcodebuild -scheme MuesliNativeAppCore -configuration Debug \
      -destination 'platform=macOS,arch=arm64' \
      -skipPackagePluginValidation -skipMacroValidation \
      -derivedDataPath "${CACHE}/xcodebuild/previews" build
  )
}

cmd_install() {
  local stamp app_backup config_backup
  [[ -d "${STAGED_APP}" ]] || refuse "no staged build at ${STAGED_APP}; run fork.sh build"
  muesli_running && refuse "Skilled Transcriber is running. Quit it first; when to quit is the operator's call."
  verify_app "${STAGED_APP}"
  stamp="$(date +%Y-%m-%d-%H%M)"
  app_backup="${BACKUP_DIR}/Muesli-${stamp}.app"
  config_backup="${SUPPORT}/config-backup-${stamp}.json"
  mkdir -p "${BACKUP_DIR}"
  [[ -e "${app_backup}" || -e "${config_backup}" ]] && refuse "a backup for ${stamp} exists; wait a minute and rerun"
  cp -p "${CONFIG}" "${config_backup}"
  if [[ -d "${APP}" ]]; then
    ditto "${APP}" "${app_backup}"
  fi
  rm -rf "${APP}"
  ditto "${STAGED_APP}" "${APP}" || die "copy into ${APP} failed; restore ${app_backup}"
  codesign --verify --deep --strict "${APP}" || die "installed app fails its signature check; restore ${app_backup}"

  # Add the fork's settings where the config does not set them yet; never overwrite a choice.
  python3 - "${CONFIG}" "${SETTINGS_FILE}" <<'PY'
import json, re, sys
config_path, settings_path = sys.argv[1:3]
raw = open(config_path).read()
match = re.search(r'\n( +)"', raw)
config = json.loads(raw)
added = [k for k in json.load(open(settings_path)) if k not in config]
for key in added:
    config[key] = json.load(open(settings_path))[key]
if added:
    open(config_path, "w").write(json.dumps(config, indent=len(match.group(1)) if match else 2, ensure_ascii=False))
print("settings added: " + (", ".join(added) if added else "none, already set"))
PY

  open -a "${APP}"
  echo "Installed. Backups: ${app_backup} and ${config_backup}"
  echo "To undo: quit Skilled Transcriber, then: rm -rf '${APP}' && ditto '${app_backup}' '${APP}' && cp -p '${config_backup}' '${CONFIG}'"
}

# ───────────────────────────────────────────────────────────────
# 4. MAIN
# ───────────────────────────────────────────────────────────────

main() {
  local command="${1:-}"
  shift || true
  case "${command}" in
    status) cmd_status ;;
    build) cmd_build ;;
    previews) cmd_previews ;;
    install) cmd_install ;;
    *) refuse "usage: fork.sh status | build | previews | install" ;;
  esac
}

main "$@"
