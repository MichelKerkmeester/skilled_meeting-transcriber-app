#!/usr/bin/env bash
# ───────────────────────────────────────────────────────────────
# COMPONENT: GATE CONFIG
# ───────────────────────────────────────────────────────────────
# SPDX-License-Identifier: Apache-2.0
# Shared gate definition: the Swift package path and the test suite filter.
# scripts/app.sh and the external gate runners source this file so one
# definition drives every gate run. Sourcing fails closed: an empty filter or
# a suite name that no test declaration in the package provides exits nonzero
# and names the offender, so a rename cannot silently drop a suite from the gate.

# Repository root, resolved from this file's own location so a caller can
# source it from any working directory.
GATE_REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# Package path relative to the repository root. A rename of the package tree
# updates this line in the same change, because every gate reader sources it.
GATE_PACKAGE_PATH="app/native"

# Suites the gate runs, one name per line. A change that adds tests adds its
# suites here. A filter matches a suite by its type name. A test file that
# holds several suites needs one line per suite, because a kebab-case file
# name never matches a suite name.
GATE_TEST_FILTERS=(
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
  TranscriberCLITests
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
  TranscriberInlineTableTests
  CustomWordCorpusTests
  MeetingVocabularyCorpusTests
  ComputerUseSettingsTests
  UpdateFailureGuidanceTests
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
  TranscriberZoomStepTests
  TranscriberZoomPersistenceTests
  ZoomMenuTests
  TranscriberBubbleZoomTests
  MarkdownBlockTests
  IconGeometryTests
  ReasoningDurationTests
  TranscriberMetricsTests
  TranscriberColorRolesTests
  TranscriberModeStyleTests
  TranscriberTokenTierTests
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
  TranscriberDarkOnlyAppearanceTests
  TranscriberNeutralAccentTests
  NotesBlockEditorSpikeTests
  NotesBlockEditorTests
  NotesMarkdownCorpusTests
  ZoomDashboardWindowTests
  ZoomSheetFitTests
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
  TranscriberSearchHighlightTests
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
  TranscriberListSelectionTests
  TranscriberKeyRoutingTests
  TranscriberActionPanelTests
  TodayOverviewTests
  MeetingsBottomEdgeTests
  MergedMeetingsBrowserTests
  MeetingsAreaDesignTests
  FolderSummaryTests
  FolderBrowserTests
  TranscriberTileGridTests
  FolderMeetingRowsStoreTests
  MeetingsNavigationTests
  MeetingBrowserLogicTests
  MeetingDetailPrimaryActionTests
  MeetingDetailActionPanelTests
  MeetingDetailKeyTests
  MeetingDetailHeaderTests
  MeetingsComposerPanelTests
  TranscriberActionPanelStateTests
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
  TranscriberSearchBarTests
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
  TranscriberToolbarTabsKeysTests
  SettingsFormStyleTests
  ShortcutsTableTests
  CalendarReaderTests
  UIInspectionTests
  ModelsListLayoutTests
  ForkBrandingTests
  IdentityMigrationTests
  SupportFolderGuardTests
  MirrorHostTests
  IPhoneBridgeLinksTests
  ModelDownloadCoordinatorTests
  CleanupModelUpdateTests
  TranscriberCleanupV2Tests
  ChatGPTAuthTests
  ChatGPTResponsesTransportTests
  MenuBarIconRendererTests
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
  TranscriberBridgeDeviceIdentityTests
  MeetingContactIdentityTests
  GranolaImportTests
  GlobalSearchPresentationTests
  OverlayDismissLayerTests
  PasteShortcutTests
  SidebarToggleShortcutTests
  SettingsReviewTests
  RetiredFeatureCleanupTests
)

# Fail closed on an empty filter.
if [ "${#GATE_TEST_FILTERS[@]}" -eq 0 ]; then
  echo "gate-config.sh: the test filter is empty, refusing to run a gate over no suites" >&2
  return 1 2>/dev/null || exit 1
fi

# Suite type names the package test sources declare. A filter matches a suite
# by its type name, so the declarations are the authority on what exists.
# The membership check below uses grep, not an associative array, because the
# system bash is 3.2 and has no associative arrays.
_gate_declared_list="$(
  grep -rhoE '\b(struct|class|actor)[[:space:]]+[A-Za-z_][A-Za-z0-9_]*' \
    "${GATE_REPO_ROOT}/${GATE_PACKAGE_PATH}/tests" 2>/dev/null \
    | awk '{print $2}' | sort -u
)"

# Reject any filter name that no test declaration provides, naming each miss.
_gate_missing=0
for _gate_suite in "${GATE_TEST_FILTERS[@]}"; do
  # A pipe would end early on a match and fail the check in a caller that sets pipefail.
  if ! grep -qxF -- "${_gate_suite}" <<<"${_gate_declared_list}"; then
    echo "gate-config.sh: suite ${_gate_suite} has no test declaration in ${GATE_PACKAGE_PATH}/tests" >&2
    _gate_missing=1
  fi
done
if [ "${_gate_missing}" -ne 0 ]; then
  unset _gate_declared_list _gate_missing _gate_suite
  return 1 2>/dev/null || exit 1
fi
unset _gate_declared_list _gate_missing _gate_suite
