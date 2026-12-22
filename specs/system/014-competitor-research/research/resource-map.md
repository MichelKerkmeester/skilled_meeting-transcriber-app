---
title: "Resource Map, What the Skilled Transcriber meeting app and its Skilled Transcriber Meetings skill can learn from competing open-source meeting apps: Biscotti, Meetily, Anarlog, Minutes, Humla, Shiyin and Meeting Transcriber (clones in specs/system/context/repositories/). Compare features, logic and architecture: meeting detection, recording, transcription models, diarization and persistent speaker identity, summaries and templates, custom vocabulary, search and retrieval, MCP servers, CLIs and automation APIs, export and storage, and privacy. For each idea name the repo and file:line that shows it, how Skilled Transcriber does it today (transcriber-app/ source, file:line), the user value, the effort to bring it into Skilled Transcriber as a fork patch or a skill change, and licence constraints (Biscotti uses PolyForm Perimeter: learn from it, never copy code). Rank ideas by value against effort. Read only specs/system/context/repositories/, transcriber-app/ and this folder's git-tracked docs. Never read meeting-notes/, local-settings.json, specs/personal/ or ~/Library/Application Support/Skilled Transcriber, and never run transcriber-cli or any Skilled Transcriber database command."
description: "Auto-generated research resource map from convergence evidence."
---
# Resource Map

<!-- SPECKIT_TEMPLATE_SOURCE: resource-map | v1.1 -->

---

## Summary

- **Total references**: 316
- **By category**: READMEs=1, Documents=76, Commands=0, Agents=0, Skills=0, Specs=229, Scripts=0, Tests=0, Config=1, Meta=9
- **Missing on disk**: 39
- **Scope**: research convergence output for 014-competitor-research
- **Generated**: 2026-12-05T12:44:59.098Z

> **Action vocabulary**: `Created` · `Updated` · `Analyzed` · `Removed` · `Cited` · `Validated` · `Moved` · `Renamed`.
> **Status vocabulary**: `OK` · `MISSING` · `PLANNED`.

## 1. READMEs

| Path | Action | Status | Note |
|------|--------|--------|------|
| transcriber-app/README.md | Cited | OK | Citations=2; Iterations=2 |

---

## 2. Documents

> Long-form markdown artifacts that are not READMEs: guides, specs, references, install docs, catalogs, playbooks.

| Path | Action | Status | Note |
|------|--------|--------|------|
| transcriber-app/database-schema.md | Cited | OK | Citations=8; Iterations=8 |
| transcriber-app/database-schema.md:13-24,224-244,312-330 | Cited | MISSING | Citations=3; Iterations=3 |
| transcriber-app/database-schema.md:224-244,312-330 | Cited | MISSING | Citations=1; Iterations=1 |
| transcriber-app/docs/history-skills.md | Cited | OK | Citations=1; Iterations=1 |
| transcriber-app/docs/privacy.html | Cited | OK | Citations=1; Iterations=1 |
| transcriber-app/fork/patches/0001-auto-record-detected-meetings.patch | Cited | OK | Citations=2; Iterations=2 |
| transcriber-app/native/TranscriberNative/Package.swift | Cited | OK | Citations=3; Iterations=3 |
| transcriber-app/native/TranscriberNative/Sources | Cited | OK | Citations=1; Iterations=1 |
| transcriber-app/native/TranscriberNative/Sources/TranscriberCLI/TranscriberCLI.swift | Cited | OK | Citations=3; Iterations=3 |
| transcriber-app/native/TranscriberNative/Sources/TranscriberCLI/TranscribeCommand.swift | Cited | OK | Citations=1; Iterations=1 |
| transcriber-app/native/TranscriberNative/Sources/TranscriberCore/ClaudeCodeSummarizer.swift | Cited | OK | Citations=1; Iterations=1 |
| transcriber-app/native/TranscriberNative/Sources/TranscriberCore/CredentialVault.swift | Cited | OK | Citations=1; Iterations=1 |
| transcriber-app/native/TranscriberNative/Sources/TranscriberCore/CustomWordDictionary.swift | Cited | OK | Citations=3; Iterations=3 |
| transcriber-app/native/TranscriberNative/Sources/TranscriberCore/CustomWordMatcher.swift | Cited | OK | Citations=6; Iterations=6 |
| transcriber-app/native/TranscriberNative/Sources/TranscriberCore/DictationStore.swift | Cited | OK | Citations=5; Iterations=5 |
| transcriber-app/native/TranscriberNative/Sources/TranscriberCore/GlobalSearchIndex.swift | Cited | OK | Citations=2; Iterations=2 |
| transcriber-app/native/TranscriberNative/Sources/TranscriberCore/GranolaImport.swift | Cited | OK | Citations=1; Iterations=1 |
| transcriber-app/native/TranscriberNative/Sources/TranscriberCore/InsightsWordAnalyzer.swift | Cited | OK | Citations=1; Iterations=1 |
| transcriber-app/native/TranscriberNative/Sources/TranscriberCore/ManagedASRModelDownloads.swift | Cited | OK | Citations=1; Iterations=1 |
| transcriber-app/native/TranscriberNative/Sources/TranscriberCore/MedASRLicense.swift | Cited | OK | Citations=2; Iterations=2 |
| transcriber-app/native/TranscriberNative/Sources/TranscriberCore/MeetingChatModels.swift | Cited | OK | Citations=1; Iterations=1 |
| transcriber-app/native/TranscriberNative/Sources/TranscriberCore/MeetingChatRetrieval.swift | Cited | OK | Citations=4; Iterations=4 |
| transcriber-app/native/TranscriberNative/Sources/TranscriberCore/MeetingSummaryOutputPolicy.swift | Cited | OK | Citations=2; Iterations=2 |
| transcriber-app/native/TranscriberNative/Sources/TranscriberCore/MeetingTemplates.swift | Cited | OK | Citations=3; Iterations=3 |
| transcriber-app/native/TranscriberNative/Sources/TranscriberCore/TranscriberModelMirrorManifestResolver.swift | Cited | OK | Citations=1; Iterations=1 |
| transcriber-app/native/TranscriberNative/Sources/TranscriberCore/ParakeetRuntimePolicy.swift | Cited | OK | Citations=1; Iterations=1 |
| transcriber-app/native/TranscriberNative/Sources/TranscriberCore/StorageModels.swift | Cited | OK | Citations=4; Iterations=4 |
| transcriber-app/native/TranscriberNative/Sources/TranscriberApp/AboutView.swift | Cited | OK | Citations=1; Iterations=1 |
| transcriber-app/native/TranscriberNative/Sources/TranscriberApp/BodhanBackend.swift | Cited | OK | Citations=1; Iterations=1 |
| transcriber-app/native/TranscriberNative/Sources/TranscriberApp/BufferedTranscriptionSession.swift | Cited | OK | Citations=3; Iterations=3 |
| transcriber-app/native/TranscriberNative/Sources/TranscriberApp/CohereTranscribeBackend.swift | Cited | OK | Citations=1; Iterations=1 |
| transcriber-app/native/TranscriberNative/Sources/TranscriberApp/CoreAudioSystemRecorder.swift | Cited | OK | Citations=1; Iterations=1 |
| transcriber-app/native/TranscriberNative/Sources/TranscriberApp/DiarizerRuntimePolicy.swift | Cited | OK | Citations=3; Iterations=3 |
| transcriber-app/native/TranscriberNative/Sources/TranscriberApp/LiveDictationTextTarget.swift | Cited | OK | Citations=1; Iterations=1 |
| transcriber-app/native/TranscriberNative/Sources/TranscriberApp/LocalVQEProcessor.swift | Cited | OK | Citations=1; Iterations=1 |
| transcriber-app/native/TranscriberNative/Sources/TranscriberApp/MeetingAssertionAutoStop.swift | Cited | OK | Citations=1; Iterations=1 |
| transcriber-app/native/TranscriberNative/Sources/TranscriberApp/MeetingAudioRecoveryDeadlines.swift | Cited | OK | Citations=1; Iterations=1 |
| transcriber-app/native/TranscriberNative/Sources/TranscriberApp/MeetingCandidateResolver.swift | Cited | OK | Citations=1; Iterations=1 |
| transcriber-app/native/TranscriberNative/Sources/TranscriberApp/MeetingCaptureLifecycle.swift | Cited | OK | Citations=3; Iterations=3 |
| transcriber-app/native/TranscriberNative/Sources/TranscriberApp/MeetingCaptureShutdown.swift | Cited | OK | Citations=1; Iterations=1 |
| transcriber-app/native/TranscriberNative/Sources/TranscriberApp/MeetingDetailView.swift | Cited | OK | Citations=1; Iterations=1 |
| transcriber-app/native/TranscriberNative/Sources/TranscriberApp/MeetingDetector.swift | Cited | OK | Citations=1; Iterations=1 |
| transcriber-app/native/TranscriberNative/Sources/TranscriberApp/MeetingExporter.swift | Cited | OK | Citations=3; Iterations=3 |
| transcriber-app/native/TranscriberNative/Sources/TranscriberApp/MeetingMarkdownAutoExporter.swift | Cited | OK | Citations=4; Iterations=4 |
| transcriber-app/native/TranscriberNative/Sources/TranscriberApp/MeetingMicRecording.swift | Cited | OK | Citations=1; Iterations=1 |
| transcriber-app/native/TranscriberNative/Sources/TranscriberApp/MeetingMonitor.swift | Cited | OK | Citations=1; Iterations=1 |
| transcriber-app/native/TranscriberNative/Sources/TranscriberApp/MeetingNeuralAec.swift | Cited | OK | Citations=2; Iterations=2 |
| transcriber-app/native/TranscriberNative/Sources/TranscriberApp/MeetingRecordingTranscriber.swift | Cited | OK | Citations=4; Iterations=4 |
| transcriber-app/native/TranscriberNative/Sources/TranscriberApp/MeetingSession.swift | Cited | OK | Citations=4; Iterations=4 |
| transcriber-app/native/TranscriberNative/Sources/TranscriberApp/MeetingSignalRefreshPolicy.swift | Cited | OK | Citations=1; Iterations=1 |
| transcriber-app/native/TranscriberNative/Sources/TranscriberApp/MeetingSummaryClient.swift | Cited | OK | Citations=3; Iterations=3 |
| transcriber-app/native/TranscriberNative/Sources/TranscriberApp/MeetingTranscriptHealthMonitor.swift | Cited | OK | Citations=1; Iterations=1 |
| transcriber-app/native/TranscriberNative/Sources/TranscriberApp/Models.swift | Cited | OK | Citations=5; Iterations=5 |
| transcriber-app/native/TranscriberNative/Sources/TranscriberApp/TranscriberController.swift | Cited | OK | Citations=1; Iterations=1 |
| transcriber-app/native/TranscriberNative/Sources/TranscriberApp/TranscriberSettingsDefinitions.swift | Cited | OK | Citations=3; Iterations=3 |
| transcriber-app/native/TranscriberNative/Sources/TranscriberApp/ParakeetUnifiedBackend.swift | Cited | OK | Citations=1; Iterations=1 |
| transcriber-app/native/TranscriberNative/Sources/TranscriberApp/SpeakerAttribution.swift | Cited | OK | Citations=3; Iterations=3 |
| transcriber-app/native/TranscriberNative/Sources/TranscriberApp/SystemAudioRecorder.swift | Cited | OK | Citations=2; Iterations=2 |
| transcriber-app/native/TranscriberNative/Sources/TranscriberApp/TelemetryPrivacy.swift | Cited | OK | Citations=1; Iterations=1 |
| transcriber-app/native/TranscriberNative/Sources/TranscriberApp/TranscriptFormatter.swift | Cited | OK | Citations=7; Iterations=7 |
| transcriber-app/native/TranscriberNative/Sources/TranscriberApp/TranscriptionRuntime.swift | Cited | OK | Citations=3; Iterations=3 |
| transcriber-app/native/TranscriberNative/Sources/TranscriberApp/TranscriptReconciler.swift | Cited | OK | Citations=2; Iterations=2 |
| transcriber-app/native/TranscriberNative/Sources/TranscriberApp/WhisperCppBackend.swift | Cited | OK | Citations=3; Iterations=3 |
| transcriber-app/native/TranscriberNative/Sources/TranscriberApp/WhisperPreviewSegmentSeeker.swift | Cited | OK | Citations=1; Iterations=1 |
| transcriber-app/native/TranscriberNative/Sources/TranscriberNativeCLI/TranscribeCommand.swift | Cited | MISSING | Citations=1; Iterations=1 |
| transcriber-app/native/TranscriberNative/Tests/TranscriberTests/CleanupMLXEvaluationTests.swift | Cited | OK | Citations=1; Iterations=1 |
| transcriber-app/NOTICE | Cited | OK | Citations=1; Iterations=1 |
| transcriber-app/README.md:101-124,194-204 | Cited | MISSING | Citations=1; Iterations=1 |
| transcriber-app/README.md:108-124,194-204 | Cited | MISSING | Citations=3; Iterations=3 |
| transcriber-app/README.md:108-124,201-204 | Cited | MISSING | Citations=2; Iterations=2 |
| node .skilled/skills/system-deep-loop/runtime/scripts/frontier-admit.cjs block | Cited | MISSING | Citations=1; Iterations=1 |
| references/data-model.md | Cited | OK | Citations=1; Iterations=1 |
| references/filing.md | Cited | OK | Citations=2; Iterations=2 |
| references/improving-meetings.md | Cited | OK | Citations=7; Iterations=7 |
| references/recaps-and-actions.md | Cited | OK | Citations=1; Iterations=1 |
| references/templates-and-vocabulary.md | Cited | OK | Citations=3; Iterations=3 |

---

## 6. Specs

> `.opencode/specs/**` and `specs/**`. Takes precedence over `Config` for spec-folder JSON metadata.

| Path | Action | Status | Note |
|------|--------|--------|------|
| specs/system/014-competitor-research/research/lineages/deepseek-1/findings-registry.json | Cited | OK | Citations=1; Iterations=1 |
| specs/system/014-competitor-research/research/lineages/deepseek-1/iterations/iteration-001.md | Cited | OK | Citations=2; Iterations=2 |
| specs/system/014-competitor-research/research/lineages/deepseek-1/iterations/iteration-002.md | Cited | OK | Citations=2; Iterations=2 |
| specs/system/014-competitor-research/research/lineages/deepseek-1/iterations/iteration-003.md | Cited | OK | Citations=1; Iterations=1 |
| specs/system/014-competitor-research/research/lineages/deepseek-1/iterations/iteration-004.md | Cited | OK | Citations=1; Iterations=1 |
| specs/system/014-competitor-research/research/lineages/deepseek-1/iterations/iteration-006.md | Cited | OK | Citations=1; Iterations=1 |
| specs/system/014-competitor-research/research/lineages/deepseek-1/iterations/iteration-009.md | Cited | OK | Citations=1; Iterations=1 |
| specs/system/014-competitor-research/research/lineages/deepseek-2/deep-research-strategy.md | Cited | OK | Citations=10; Iterations=10 |
| specs/system/014-competitor-research/research/lineages/deepseek-2/frontier-focus.txt | Cited | OK | Citations=10; Iterations=10 |
| specs/system/014-competitor-research/research/lineages/deepseek-2/iterations/iteration-001.md | Cited | OK | Citations=1; Iterations=1 |
| specs/system/014-competitor-research/research/lineages/deepseek-2/iterations/iteration-009.md | Cited | OK | Citations=1; Iterations=1 |
| specs/system/014-competitor-research/research/lineages/deepseek-3/deep-research-strategy.md | Cited | OK | Citations=1; Iterations=1 |
| specs/system/014-competitor-research/research/lineages/deepseek-3/findings-registry.json | Cited | OK | Citations=1; Iterations=1 |
| specs/system/014-competitor-research/research/lineages/deepseek-3/iterations/iteration-002.md | Cited | OK | Citations=1; Iterations=1 |
| specs/system/014-competitor-research/research/lineages/deepseek-3/iterations/iteration-007.md | Cited | OK | Citations=1; Iterations=1 |
| specs/system/014-competitor-research/research/lineages/deepseek-3/steer.md (absent) | Cited | MISSING | Citations=10; Iterations=10 |
| specs/system/014-competitor-research/research/lineages/luna-1/findings-registry.json | Cited | OK | Citations=1; Iterations=1 |
| specs/system/014-competitor-research/research/lineages/luna-1/frontier-nodes.jsonl | Cited | OK | Citations=1; Iterations=1 |
| specs/system/014-competitor-research/research/lineages/luna-1/iterations/iteration-001.md | Cited | OK | Citations=1; Iterations=1 |
| specs/system/014-competitor-research/research/lineages/luna-1/iterations/iteration-002.md | Cited | OK | Citations=1; Iterations=1 |
| specs/system/014-competitor-research/research/lineages/luna-1/iterations/iteration-003.md | Cited | OK | Citations=1; Iterations=1 |
| specs/system/014-competitor-research/research/lineages/luna-1/iterations/iteration-004.md | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/anarlog/apps/cli/src/cli.rs | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/anarlog/apps/cli/src/cli.rs:95-110,283-287 | Cited | MISSING | Citations=1; Iterations=1 |
| specs/system/context/repositories/anarlog/apps/desktop-gpui/src/meeting/automation/apps.rs | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/anarlog/apps/desktop-gpui/src/meeting/automation/detect.rs | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/anarlog/apps/mobile/src/data/provider-transcription.ts | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/anarlog/browser-meeting-extension/extension/meeting-speakers.js | Cited | OK | Citations=2; Iterations=2 |
| specs/system/context/repositories/anarlog/Cargo.toml | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/anarlog/crates/analytics/src/lib.rs | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/anarlog/crates/e2ee/src/lib.rs | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/anarlog/crates/export-core/src/typst/compile.rs | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/anarlog/crates/pyannote-local/src/pipeline.rs | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/anarlog/crates/template-eval/src/lib.rs | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/anarlog/crates/voiceprint/src/matching.rs | Cited | OK | Citations=2; Iterations=2 |
| specs/system/context/repositories/anarlog/docs/agents/cli.mdx | Cited | OK | Citations=2; Iterations=2 |
| specs/system/context/repositories/anarlog/docs/agents/mcp.mdx | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/anarlog/docs/automations.mdx | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/anarlog/docs/customize-summaries.mdx | Cited | OK | Citations=3; Iterations=3 |
| specs/system/context/repositories/anarlog/docs/help.mdx | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/anarlog/docs/models-and-providers.mdx | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/anarlog/LICENSE.enterprise | Cited | OK | Citations=2; Iterations=2 |
| specs/system/context/repositories/anarlog/LICENSING.md | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/anarlog/packages/changelog/content/desktop/1.4.14.md | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/anarlog/README.md | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/anarlog/README.md:1-106,136 | Cited | MISSING | Citations=1; Iterations=1 |
| specs/system/context/repositories/anarlog/README.md:1,105-106,136 | Cited | MISSING | Citations=1; Iterations=1 |
| specs/system/context/repositories/anarlog/tools/meeting-capture/Sources/MeetingAccessibility/MeetingAdapter.swift | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/Biscotti/App/ConnectingMCP.md | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/Biscotti/App/ImportingExporting.md | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/Biscotti/LICENSE.md:1-3,31-37 | Cited | MISSING | Citations=2; Iterations=2 |
| specs/system/context/repositories/Biscotti/Packages/AudioCapture/Sources/AudioCapture/AudioFrameCount.swift | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/Biscotti/Packages/BiscottiKit/Sources/DataStore/Models/Voiceprint.swift | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/Biscotti/Packages/BiscottiKit/Sources/ImportExport/MeetingCSVExporter.swift | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/Biscotti/Packages/BiscottiKit/Sources/Intelligence/HardwareProbing.swift | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/Biscotti/Packages/BiscottiKit/Sources/Intelligence/Intelligence+VoiceprintDebug.swift | Cited | OK | Citations=2; Iterations=2 |
| specs/system/context/repositories/Biscotti/Packages/BiscottiKit/Sources/Intelligence/IntelligencePrompts.swift | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/Biscotti/Packages/BiscottiKit/Sources/Intelligence/VoiceprintEvidence.swift | Cited | OK | Citations=2; Iterations=2 |
| specs/system/context/repositories/Biscotti/Packages/BiscottiKit/Sources/Intelligence/VoiceprintReport.swift | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/Biscotti/Packages/BiscottiKit/Sources/MCPServer/HTTPChannelHandler.swift | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/Biscotti/Packages/BiscottiKit/Sources/MCPServer/MeetingToolCatalog.swift | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/Biscotti/Packages/BiscottiKit/Sources/MCPServer/ToolArgumentDecoding.swift | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/Biscotti/Packages/BiscottiKit/Sources/MeetingDetection/MeetingDetector.swift | Cited | OK | Citations=2; Iterations=2 |
| specs/system/context/repositories/Biscotti/Packages/BiscottiKit/Sources/ModelManagementUI/SpeechEngineRowBuilder.swift | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/Biscotti/Packages/BiscottiKit/Sources/Recording/RecordingController.swift | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/Biscotti/Packages/BiscottiKit/Sources/SettingsUI/SettingsVocabularySection.swift | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/Biscotti/Packages/BiscottiKit/Sources/SummaryPromptUI/MeetingReferenceChip.swift | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/Biscotti/Packages/BiscottiKit/Sources/TranscriptionService/TranscriptionService.swift | Cited | OK | Citations=2; Iterations=2 |
| specs/system/context/repositories/Biscotti/Packages/BiscottiKit/Sources/Vocabulary/VocabularyAssembler.swift | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/Biscotti/Packages/BiscottiKit/Sources/Vocabulary/VocabularyService.swift | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/Biscotti/Packages/BiscottiKit/Sources/VoiceprintMatching/VoiceprintConfig.swift | Cited | OK | Citations=2; Iterations=2 |
| specs/system/context/repositories/Biscotti/Packages/BiscottiKit/Sources/VoiceprintMatching/VoiceprintMatcher.swift | Cited | OK | Citations=2; Iterations=2 |
| specs/system/context/repositories/Biscotti/Packages/Transcription/Package.swift | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/Biscotti/Packages/Transcription/Sources/Transcription/AppleSpeech/AppleWordGrouping.swift | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/Biscotti/Packages/Transcription/Sources/Transcription/EmbeddingSetBuilder.swift | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/Biscotti/Packages/Transcription/Sources/Transcription/InProcessTranscriptionEngine.swift | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/Biscotti/Packages/Transcription/Sources/Transcription/MethodResolver.swift | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/Biscotti/Packages/Transcription/Sources/Transcription/SegmentBuilder.swift | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/Biscotti/Packages/Transcription/Sources/Transcription/TranscriptionMethod.swift | Cited | OK | Citations=2; Iterations=2 |
| specs/system/context/repositories/Biscotti/Packages/Transcription/Sources/Transcription/TranscriptResult.swift | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/Biscotti/Packages/Transcription/Sources/Transcription/TranscriptSanitizer.swift | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/Biscotti/Packages/Transcription/Sources/Transcription/VocabularyFormatter.swift | Cited | OK | Citations=2; Iterations=2 |
| specs/system/context/repositories/Biscotti/Packages/Transcription/Tests/TranscriptionTests/GroundTruth.swift | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/Biscotti/Packages/Transcription/Tests/TranscriptionTests/TranscriptChunker.swift | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/Biscotti/README.md | Cited | OK | Citations=2; Iterations=2 |
| specs/system/context/repositories/humla/docs/design/per-language-transcription.md | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/humla/docs/features/chat.md | Cited | OK | Citations=2; Iterations=2 |
| specs/system/context/repositories/humla/LICENSE:1,5-10 | Cited | MISSING | Citations=1; Iterations=1 |
| specs/system/context/repositories/humla/README.md | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/humla/README.md:86-96,109-116 | Cited | MISSING | Citations=1; Iterations=1 |
| specs/system/context/repositories/humla/README.md:86-96,120-121,258 | Cited | MISSING | Citations=1; Iterations=1 |
| specs/system/context/repositories/humla/speaker-diarize/Package.swift | Cited | OK | Citations=5; Iterations=5 |
| specs/system/context/repositories/humla/speaker-diarize/Sources/DiarizeCore/ClusteringThreshold.swift | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/humla/speaker-diarize/Sources/speaker-diarize/main.swift | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/humla/src-tauri/crates/echo-probe/src/lib.rs | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/humla/src-tauri/src/auto_detect.rs | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/humla/src-tauri/src/bin/humla-mcp.rs | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/humla/src-tauri/src/diarize.rs | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/humla/src-tauri/src/export_doc/pdf.rs | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/humla/src-tauri/src/local_whisper.rs | Cited | OK | Citations=2; Iterations=2 |
| specs/system/context/repositories/humla/src-tauri/src/mcp/mod.rs | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/humla/src-tauri/src/mcp/server.rs | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/humla/src-tauri/src/mic_monitor.rs | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/humla/src-tauri/src/org_policy.rs | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/humla/src-tauri/src/playback_mix.rs | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/humla/src-tauri/src/recording.rs | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/humla/src-tauri/src/stt/adapter.rs | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/humla/src-tauri/src/stt/custom.rs | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/humla/src-tauri/src/stt/deepgram.rs | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/humla/src/content/releases.ts | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/humla/src/content/releases.ts:242-244,454-459 | Cited | MISSING | Citations=1; Iterations=1 |
| specs/system/context/repositories/humla/src/lib/webhook.ts | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/meetily/backend/app/transcript_processor.py | Cited | OK | Citations=2; Iterations=2 |
| specs/system/context/repositories/meetily/frontend/API.md | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/meetily/frontend/src-tauri/src/analytics/analytics.rs | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/meetily/frontend/src-tauri/src/audio_v2/sync.rs | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/meetily/frontend/src-tauri/src/audio/device_detection.rs | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/meetily/frontend/src-tauri/src/audio/post_processor.rs | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/meetily/frontend/src-tauri/src/audio/recording_manager.rs | Cited | OK | Citations=2; Iterations=2 |
| specs/system/context/repositories/meetily/frontend/src-tauri/src/audio/retranscription.rs | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/meetily/frontend/src-tauri/src/audio/stt.rs | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/meetily/frontend/src-tauri/src/audio/transcription/provider.rs | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/meetily/frontend/src-tauri/src/audio/vad.rs | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/meetily/frontend/src-tauri/src/database/manager.rs | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/meetily/frontend/src-tauri/src/lib.rs | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/meetily/frontend/src-tauri/src/parakeet_engine/model.rs | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/meetily/frontend/src-tauri/src/summary/template_commands.rs | Cited | OK | Citations=2; Iterations=2 |
| specs/system/context/repositories/meetily/frontend/src-tauri/src/whisper_engine/acceleration.rs | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/meetily/frontend/src-tauri/src/whisper_engine/parallel_processor.rs | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/meetily/frontend/src-tauri/src/whisper_engine/system_monitor.rs | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/meetily/README.md | Cited | OK | Citations=2; Iterations=2 |
| specs/system/context/repositories/meetily/README.md:47,218-245 | Cited | MISSING | Citations=1; Iterations=1 |
| specs/system/context/repositories/meetily/README.md:47,238-245 | Cited | MISSING | Citations=1; Iterations=1 |
| specs/system/context/repositories/meeting-transcriber/app/MeetingTranscriber/Sources | Cited | OK | Citations=2; Iterations=2 |
| specs/system/context/repositories/meeting-transcriber/app/MeetingTranscriber/Sources/AppSettings+TerminologyRules.swift | Cited | OK | Citations=2; Iterations=2 |
| specs/system/context/repositories/meeting-transcriber/app/MeetingTranscriber/Sources/AudioMixer.swift | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/meeting-transcriber/app/MeetingTranscriber/Sources/DebugRPCServer.swift:1-20,27-42,45-60 | Cited | MISSING | Citations=1; Iterations=1 |
| specs/system/context/repositories/meeting-transcriber/app/MeetingTranscriber/Sources/DebugRPCServer.swift:1-20,27-42,45-60,84-97 | Cited | MISSING | Citations=1; Iterations=1 |
| specs/system/context/repositories/meeting-transcriber/app/MeetingTranscriber/Sources/DebugRPCServer+V1.swift:67-80,129-148 | Cited | MISSING | Citations=1; Iterations=1 |
| specs/system/context/repositories/meeting-transcriber/app/MeetingTranscriber/Sources/LiveTranscriptFile.swift:6-24,49-68,71-82,99-128 | Cited | MISSING | Citations=1; Iterations=1 |
| specs/system/context/repositories/meeting-transcriber/app/MeetingTranscriber/Sources/MicInputDetector.swift | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/meeting-transcriber/app/MeetingTranscriber/Sources/ParakeetEngine.swift | Cited | OK | Citations=4; Iterations=4 |
| specs/system/context/repositories/meeting-transcriber/app/MeetingTranscriber/Sources/ParakeetVocabularyConfiguration.swift | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/meeting-transcriber/app/MeetingTranscriber/Sources/ParticipantReader.swift | Cited | OK | Citations=2; Iterations=2 |
| specs/system/context/repositories/meeting-transcriber/app/MeetingTranscriber/Sources/PowerAssertionDetector.swift | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/meeting-transcriber/app/MeetingTranscriber/Sources/ProtocolGenerator.swift | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/meeting-transcriber/app/MeetingTranscriber/Sources/ProtocolTemplates.swift | Cited | OK | Citations=2; Iterations=2 |
| specs/system/context/repositories/meeting-transcriber/app/MeetingTranscriber/Sources/SpeakerMatcher.swift | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/meeting-transcriber/app/MeetingTranscriber/Sources/TerminologyNormalizer.swift | Cited | OK | Citations=2; Iterations=2 |
| specs/system/context/repositories/meeting-transcriber/app/MeetingTranscriber/Sources/WhisperVocabularyPrompt.swift | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/meeting-transcriber/app/MeetingTranscriber/Tests/Quality/DERCalculatorTests.swift | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/meeting-transcriber/app/MeetingTranscriber/Tests/Quality/QualityBaselineGate.swift | Cited | OK | Citations=2; Iterations=2 |
| specs/system/context/repositories/meeting-transcriber/CLAUDE.md:20,27,104-105,158 | Cited | MISSING | Citations=2; Iterations=2 |
| specs/system/context/repositories/meeting-transcriber/docs/architecture-macos.md | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/meeting-transcriber/docs/architecture-macos.md:468,788-803 | Cited | MISSING | Citations=1; Iterations=1 |
| specs/system/context/repositories/meeting-transcriber/docs/architecture/transcription.md | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/meeting-transcriber/docs/automation-api.md | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/meeting-transcriber/docs/automation-api.md:3-13,18-52,64-80 | Cited | MISSING | Citations=2; Iterations=2 |
| specs/system/context/repositories/meeting-transcriber/docs/automation-api.md:18-52,64-80 | Cited | MISSING | Citations=2; Iterations=2 |
| specs/system/context/repositories/meeting-transcriber/docs/live-transcript.md:12-19,21-37,48-74 | Cited | MISSING | Citations=1; Iterations=1 |
| specs/system/context/repositories/meeting-transcriber/docs/stream-deck.md:25-45,102-122 | Cited | MISSING | Citations=2; Iterations=2 |
| specs/system/context/repositories/meeting-transcriber/LICENSE:1,5-13 | Cited | MISSING | Citations=1; Iterations=1 |
| specs/system/context/repositories/meeting-transcriber/README.md | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/meeting-transcriber/README.md:103,105-107 | Cited | MISSING | Citations=1; Iterations=1 |
| specs/system/context/repositories/meeting-transcriber/THIRD-PARTY-NOTICES.md | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/meeting-transcriber/tools | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/meeting-transcriber/tools/audiotap/Sources/AggregateRunState.swift | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/meeting-transcriber/tools/mt-cli/Sources/RPCClient.swift:30-43,69-79,101-107 | Cited | MISSING | Citations=1; Iterations=1 |
| specs/system/context/repositories/minutes/crates/core/src/diarize_tracks.rs | Cited | OK | Citations=2; Iterations=2 |
| specs/system/context/repositories/minutes/crates/core/src/diarize.rs | Cited | OK | Citations=4; Iterations=4 |
| specs/system/context/repositories/minutes/crates/core/src/dictation_disfluency.rs | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/minutes/crates/core/src/entity_resolution_eval.rs | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/minutes/crates/core/src/health.rs | Cited | OK | Citations=2; Iterations=2 |
| specs/system/context/repositories/minutes/crates/core/src/live_partials.rs | Cited | OK | Citations=2; Iterations=2 |
| specs/system/context/repositories/minutes/crates/core/src/name_correction.rs | Cited | OK | Citations=2; Iterations=2 |
| specs/system/context/repositories/minutes/crates/core/src/name_eval.rs | Cited | OK | Citations=2; Iterations=2 |
| specs/system/context/repositories/minutes/crates/core/src/overlays.rs | Cited | OK | Citations=3; Iterations=3 |
| specs/system/context/repositories/minutes/crates/core/src/parakeet.rs | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/minutes/crates/core/src/partial_quality.rs | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/minutes/crates/core/src/pipeline.rs | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/minutes/crates/core/src/search.rs | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/minutes/crates/core/src/semantic_search.rs | Cited | OK | Citations=2; Iterations=2 |
| specs/system/context/repositories/minutes/crates/core/src/streaming_whisper.rs | Cited | OK | Citations=3; Iterations=3 |
| specs/system/context/repositories/minutes/crates/core/src/summarize.rs | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/minutes/crates/core/src/system_audio_backend.rs | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/minutes/crates/core/src/template.rs | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/minutes/crates/core/src/vocabulary.rs | Cited | OK | Citations=3; Iterations=3 |
| specs/system/context/repositories/minutes/crates/core/src/voice.rs | Cited | OK | Citations=2; Iterations=2 |
| specs/system/context/repositories/minutes/crates/mcp/src/capabilities.ts | Cited | OK | Citations=2; Iterations=2 |
| specs/system/context/repositories/minutes/crates/mcp/src/httpTransport.ts | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/minutes/crates/mcp/src/index.ts | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/minutes/crates/sherpa-plugin/src/offline.rs | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/minutes/crates/whisper-guard/src/lib.rs | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/minutes/docs/call-auto-record.md | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/minutes/docs/integration/agent-integrations.md | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/minutes/docs/integration/agent-integrations.md:17-39,41-52,55-65,78-101 | Cited | MISSING | Citations=1; Iterations=1 |
| specs/system/context/repositories/minutes/docs/plans/every-name-right-2026-06-11.md | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/minutes/manifest.mcpb.json | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/minutes/NOTICE | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/minutes/README.md | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/minutes/README.md:10,22-37,69-103,120-149 | Cited | MISSING | Citations=1; Iterations=1 |
| specs/system/context/repositories/minutes/README.md:10,120-142 | Cited | MISSING | Citations=1; Iterations=1 |
| specs/system/context/repositories/minutes/README.md:35-37,55-61 | Cited | MISSING | Citations=1; Iterations=1 |
| specs/system/context/repositories/minutes/README.md:35-37,55-61,95-103 | Cited | MISSING | Citations=1; Iterations=1 |
| specs/system/context/repositories/minutes/tauri/src-tauri/src/call_auto_record.rs | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/minutes/tauri/src-tauri/src/call_detect.rs | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/minutes/tooling/skills/sources/minutes-mcp-recall/references/tool-map.md | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/Shiyin/.github/README.md | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/Shiyin/Package.swift:8,29 | Cited | MISSING | Citations=1; Iterations=1 |
| specs/system/context/repositories/Shiyin/README.md | Cited | OK | Citations=2; Iterations=2 |
| specs/system/context/repositories/Shiyin/Sources/Shiyin/Capture/Recorder.swift | Cited | OK | Citations=3; Iterations=3 |
| specs/system/context/repositories/Shiyin/Sources/Shiyin/Capture/VoiceEnrollment.swift | Cited | OK | Citations=2; Iterations=2 |
| specs/system/context/repositories/Shiyin/Sources/Shiyin/MCP/MCPServer.swift:4-5,33-55 | Cited | MISSING | Citations=2; Iterations=2 |
| specs/system/context/repositories/Shiyin/Sources/Shiyin/MCP/MCPTools.swift | Cited | OK | Citations=2; Iterations=2 |
| specs/system/context/repositories/Shiyin/Sources/Shiyin/MCP/MCPTools.swift:4-23,27-64,70-89 | Cited | MISSING | Citations=2; Iterations=2 |
| specs/system/context/repositories/Shiyin/Sources/Shiyin/Notes/AskPrompt.swift | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/Shiyin/Sources/Shiyin/Notes/NotesPrompt.swift | Cited | OK | Citations=2; Iterations=2 |
| specs/system/context/repositories/Shiyin/Sources/Shiyin/Services/AppSettings.swift | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/Shiyin/Sources/Shiyin/Services/MeetingDetector.swift | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/Shiyin/Sources/Shiyin/Store/AppDatabase.swift | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/Shiyin/Sources/Shiyin/Store/AppDatabase+Migrations.swift | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/Shiyin/Sources/Shiyin/Store/AppModel.swift | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/Shiyin/Sources/Shiyin/Store/SpeakerActions.swift | Cited | OK | Citations=2; Iterations=2 |
| specs/system/context/repositories/Shiyin/Sources/Shiyin/Store/Voiceprints.swift | Cited | OK | Citations=2; Iterations=2 |
| specs/system/context/repositories/Shiyin/Sources/Shiyin/Transcribe/Diarizer.swift | Cited | OK | Citations=2; Iterations=2 |
| specs/system/context/repositories/Shiyin/Sources/Shiyin/Transcribe/GlossaryOrder.swift | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/Shiyin/Sources/Shiyin/Transcribe/SpeakerRecheck.swift | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/Shiyin/Sources/Shiyin/Transcribe/SystemTranscriber.swift | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/Shiyin/Sources/Shiyin/Views/MCPSettings.swift | Cited | OK | Citations=1; Iterations=1 |

---

## 9. Config

> Machine-readable configuration: `.json`, `.jsonc`, `.yaml`, `.yml`, `.toml`, `.env.example`.

| Path | Action | Status | Note |
|------|--------|--------|------|
| assets/config-snapshot/meeting-templates.json | Cited | OK | Citations=1; Iterations=1 |

---

## 10. Meta

> Repository-wide governance artifacts such as `AGENTS.md`, `CLAUDE.md`, `LICENSE`, and root `README.md`.

| Path | Action | Status | Note |
|------|--------|--------|------|
| transcriber-app/LICENSE | Cited | OK | Citations=1; Iterations=1 |
| specs/system/context/repositories/anarlog/LICENSE | Cited | OK | Citations=5; Iterations=5 |
| specs/system/context/repositories/Biscotti/LICENSE.md | Cited | OK | Citations=6; Iterations=6 |
| specs/system/context/repositories/humla/CLAUDE.md | Cited | OK | Citations=2; Iterations=2 |
| specs/system/context/repositories/humla/LICENSE | Cited | OK | Citations=5; Iterations=5 |
| specs/system/context/repositories/meetily/LICENSE.md | Cited | OK | Citations=5; Iterations=5 |
| specs/system/context/repositories/meeting-transcriber/LICENSE | Cited | OK | Citations=6; Iterations=6 |
| specs/system/context/repositories/minutes/LICENSE | Cited | OK | Citations=6; Iterations=6 |
| specs/system/context/repositories/Shiyin/LICENSE | Cited | OK | Citations=7; Iterations=7 |

---

---

## Lineage Delta Sources

| Lineage | Delta |
|---------|-------|
| deepseek-1 | lineages/deepseek-1/deltas/iter-001.jsonl |
| deepseek-1 | lineages/deepseek-1/deltas/iter-002.jsonl |
| deepseek-1 | lineages/deepseek-1/deltas/iter-003.jsonl |
| deepseek-1 | lineages/deepseek-1/deltas/iter-004.jsonl |
| deepseek-1 | lineages/deepseek-1/deltas/iter-005.jsonl |
| deepseek-1 | lineages/deepseek-1/deltas/iter-006.jsonl |
| deepseek-1 | lineages/deepseek-1/deltas/iter-007.jsonl |
| deepseek-1 | lineages/deepseek-1/deltas/iter-008.jsonl |
| deepseek-1 | lineages/deepseek-1/deltas/iter-009.jsonl |
| deepseek-1 | lineages/deepseek-1/deltas/iter-010.jsonl |
| deepseek-2 | lineages/deepseek-2/deltas/iter-001.jsonl |
| deepseek-2 | lineages/deepseek-2/deltas/iter-002.jsonl |
| deepseek-2 | lineages/deepseek-2/deltas/iter-003.jsonl |
| deepseek-2 | lineages/deepseek-2/deltas/iter-004.jsonl |
| deepseek-2 | lineages/deepseek-2/deltas/iter-005.jsonl |
| deepseek-2 | lineages/deepseek-2/deltas/iter-006.jsonl |
| deepseek-2 | lineages/deepseek-2/deltas/iter-007.jsonl |
| deepseek-2 | lineages/deepseek-2/deltas/iter-008.jsonl |
| deepseek-2 | lineages/deepseek-2/deltas/iter-009.jsonl |
| deepseek-2 | lineages/deepseek-2/deltas/iter-010.jsonl |
| deepseek-3 | lineages/deepseek-3/deltas/iter-001.jsonl |
| deepseek-3 | lineages/deepseek-3/deltas/iter-002.jsonl |
| deepseek-3 | lineages/deepseek-3/deltas/iter-003.jsonl |
| deepseek-3 | lineages/deepseek-3/deltas/iter-004.jsonl |
| deepseek-3 | lineages/deepseek-3/deltas/iter-005.jsonl |
| deepseek-3 | lineages/deepseek-3/deltas/iter-006.jsonl |
| deepseek-3 | lineages/deepseek-3/deltas/iter-007.jsonl |
| deepseek-3 | lineages/deepseek-3/deltas/iter-008.jsonl |
| deepseek-3 | lineages/deepseek-3/deltas/iter-009.jsonl |
| deepseek-3 | lineages/deepseek-3/deltas/iter-010.jsonl |
| luna-1 | lineages/luna-1/deltas/iter-001.jsonl |
| luna-1 | lineages/luna-1/deltas/iter-002.jsonl |
| luna-1 | lineages/luna-1/deltas/iter-003.jsonl |
| luna-1 | lineages/luna-1/deltas/iter-004.jsonl |
| luna-1 | lineages/luna-1/deltas/iter-005.jsonl |
| luna-2 | lineages/luna-2/deltas/iter-001.jsonl |
| luna-2 | lineages/luna-2/deltas/iter-002.jsonl |
| luna-2 | lineages/luna-2/deltas/iter-003.jsonl |
| luna-2 | lineages/luna-2/deltas/iter-004.jsonl |
| luna-2 | lineages/luna-2/deltas/iter-005.jsonl |
