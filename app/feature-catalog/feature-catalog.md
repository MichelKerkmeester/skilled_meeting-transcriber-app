---
title: "Skilled Transcriber app: Feature Catalog"
description: "The feature inventory of the forked Skilled Transcriber app, one entry per feature, each anchored to a file and line of the source tree."
trigger_phrases:
  - "Skilled Transcriber app feature catalog"
  - "Skilled Transcriber app features"
  - "fork features of the Skilled Transcriber app"
  - "feature catalog"
last_updated: "2026-12-25"
version: 1.0.0.0
---

# Skilled Transcriber app: Feature Catalog

This catalog covers the native app. See the [agent skill catalog](../../sk-cli--skilled-transcriber/feature-catalog/feature-catalog.md).

This document lists what the forked Skilled Transcriber app does today. It groups the features by area, gives each one a short description and links to the entry file that names the source files, the tests and the origin of the feature.

---

## 1. OVERVIEW

Use this catalog to find a feature and the code where it starts. Each H3 below is one feature and links to one entry file in the folder of its section. An entry describes the behavior the code shows, lists its source files and names at least one line and symbol as an anchor.

Each entry carries an origin line. `upstream` marks a feature the fork did not touch. `fork-added` marks a feature that exists through a fork feature, and `fork-changed` marks an upstream feature whose behavior a fork feature changed. The fork feature names are the ones in [`../maintenance/features.tsv`](../maintenance/features.tsv). The last section links every entry of the fork.

The catalog describes the app, not one installation. A feature stays listed when a setup keeps it switched off.

The anchors are checked by `scripts/checks/check_catalog_anchors.py`. Run it after any change to the source tree, because a changed file moves lines.

---

## 2. DICTATION

### Dictation hotkey

#### Description

A keyboard shortcut that the app listens for system-wide starts and stops dictation, using the recording mode saved in Settings.

#### Current Reality

Upstream feature. It starts at `HotkeyMonitor` in `hotkey-monitor.swift`.

#### Source Files

See [`dictation/dictation-hotkey.md`](dictation/dictation-hotkey.md) for full implementation and test file listings.

---

### Hold to talk

#### Description

Holding the dictation shortcut records while the key is down, and releasing it stops the take.

#### Current Reality

Upstream feature. It starts at `PushToTalkEnablementPolicy` in `push-to-talk-enablement-policy.swift`.

#### Source Files

See [`dictation/push-to-talk.md`](dictation/push-to-talk.md) for full implementation and test file listings.

---

### Press to toggle

#### Description

A key combination can be set to start dictation on one press and stop it on the next press.

#### Current Reality

Upstream feature. It starts at `dictationCombinationActivation` in `models.swift`.

#### Source Files

See [`dictation/press-to-toggle.md`](dictation/press-to-toggle.md) for full implementation and test file listings.

---

### Double-tap dictation

#### Description

Two quick taps of the dictation key start a hands-free session, and a later press stops it.

#### Current Reality

Upstream feature. It starts at `enableDoubleTapDictation` in `models.swift`.

#### Source Files

See [`dictation/double-tap-dictation.md`](dictation/double-tap-dictation.md) for full implementation and test file listings.

---

### Live streaming dictation

#### Description

With a local streaming model the transcript appears at the cursor while the user speaks, chunk by chunk.

#### Current Reality

Upstream feature. It starts at `StreamingDictationController` in `streaming-dictation-controller.swift`.

#### Source Files

See [`dictation/streaming-dictation.md`](dictation/streaming-dictation.md) for full implementation and test file listings.

---

### Watch text appear

#### Description

Buffered live dictation writes committed text into the focused app while the user speaks, before the final transcript replaces it.

#### Current Reality

Upstream feature. It starts at `BufferedDictationPreviewDelivery` in `buffered-dictation-preview-delivery.swift`.

#### Source Files

See [`dictation/buffered-live-preview.md`](dictation/buffered-live-preview.md) for full implementation and test file listings.

---

### Insert dictated text

#### Description

The finished transcript is staged on the clipboard, pasted into the frontmost app and the previous clipboard contents are restored.

#### Current Reality

Upstream feature. It starts at `PasteController` in `paste-controller.swift`.

#### Source Files

See [`dictation/dictation-paste.md`](dictation/dictation-paste.md) for full implementation and test file listings.

---

### Custom paste shortcut

#### Description

The paste shortcut control records the keyboard chord that Skilled Transcriber sends to paste text and saves it as the paste shortcut.

#### Current Reality

Upstream feature. It starts at `PasteShortcutControl` in `paste-shortcut-control.swift`.

#### Source Files

See [`dictation/custom-paste-shortcut.md`](dictation/custom-paste-shortcut.md) for full implementation and test file listings.

---

### Floating recording indicator

#### Description

A small floating panel shows the dictation state and offers stop and cancel controls while Skilled Transcriber records.

#### Current Reality

Upstream feature. It starts at `FloatingIndicatorController` in `floating-indicator-controller.swift`.

#### Source Files

See [`dictation/floating-indicator.md`](dictation/floating-indicator.md) for full implementation and test file listings.

---

### Notch recording indicator

#### Description

The notch surface shows dictation and meeting activity around the camera notch and reports outcomes beside it.

#### Current Reality

Upstream feature. It starts at `NotchIndicatorController` in `notch-indicator-controller.swift`, and a recording meeting draws the fork's recording island, `RecordingIslandView` in `recording-island.swift`, with close, the running recorded time, live waveform bars, pause and stop on even gaps.

#### Source Files

See [`dictation/notch-indicator.md`](dictation/notch-indicator.md) for full implementation and test file listings.

---

### Recording indicator style

#### Description

The recording indicator style chooses between the classic floating pill, the minimal style and the notch surface.

#### Current Reality

Upstream feature. It starts at `RecordingIndicatorStyle` in `design-system/organisms/recording-indicator-picker.swift`.

#### Source Files

See [`dictation/indicator-style.md`](dictation/indicator-style.md) for full implementation and test file listings.

---

### Pause media during dictation

#### Description

Pause media during dictation pauses media that is already playing on the speakers when a dictation starts and resumes it when the dictation ends.

#### Current Reality

Upstream feature. It starts at `MediaPlaybackController` in `media-playback-controller.swift`.

#### Source Files

See [`dictation/pause-media-during-dictation.md`](dictation/pause-media-during-dictation.md) for full implementation and test file listings.

---

### Mute system audio while dictating

#### Description

Mute system audio while dictating quiets the default output device for the length of a dictation and puts the previous values back afterwards.

#### Current Reality

Upstream feature. It starts at `AudioDuckingController` in `audio-ducking-controller.swift`.

#### Source Files

See [`dictation/mute-system-audio.md`](dictation/mute-system-audio.md) for full implementation and test file listings.

---

### App context for dictation

#### Description

App context for dictation reads the frontmost app, the text before the cursor and the selected text and adds them to the cleanup prompt for a dictation.

#### Current Reality

Upstream feature. It starts at `ScreenContextCapture` in `screen-context-capture.swift`.

#### Source Files

See [`dictation/app-context.md`](dictation/app-context.md) for full implementation and test file listings.

---

### Dictations history

#### Description

The dictation history lists past dictations by day as one-line keyboard rows under a search field: Return copies, Command-Return pastes into the front app, Command-Y shows the full text and Control-X deletes, plus source, app and date filters.

#### Current Reality

Upstream feature that the fork feature `raycast-layout-timeline-dictations` changed. It starts at `DictationsView` in `dictations-view.swift`, and the rows, keys and actions start at `ActivityListLogic` in `activity-list-layout.swift`.

#### Source Files

See [`dictation/dictations-history.md`](dictation/dictations-history.md) for full implementation and test file listings.

---

### Failed dictation recovery

#### Description

Failed recordings stay on this Mac and the user can retry them locally, discard them or open the audio in Finder.

#### Current Reality

Upstream feature. It starts at `FailedDictationsView` in `failed-dictations-view.swift`.

#### Source Files

See [`dictation/failed-dictations.md`](dictation/failed-dictations.md) for full implementation and test file listings.

---

### Hosted dictation fallback

#### Description

When a hosted dictation provider fails, the app transcribes the saved recording with a local fallback model instead of losing the dictation.

#### Current Reality

Upstream feature. It starts at `HostedDictationFallbackPolicy` in `hosted-dictation-session.swift`.

#### Source Files

See [`dictation/hosted-dictation-fallback.md`](dictation/hosted-dictation-fallback.md) for full implementation and test file listings.

---

### Voice notes

#### Description

The Record voice note button records a note and saves its transcript in the history instead of pasting it into another app.

#### Current Reality

Upstream feature. It starts at `voiceNoteButton` in `dictations-view.swift`.

#### Source Files

See [`dictation/voice-notes.md`](dictation/voice-notes.md) for full implementation and test file listings.

---

### Microphone selection

#### Description

The microphone setting chooses the input device that dictation records from or lets the app follow the system input.

#### Current Reality

Upstream feature. It starts at `AudioInputDeviceInfo` in `audio-route-controller.swift`.

#### Source Files

See [`dictation/microphone-selection.md`](dictation/microphone-selection.md) for full implementation and test file listings.

---

## 3. TRANSCRIPTION MODELS

### Models page

#### Description

The Models screen lists every speech, meeting, cleanup, Quill and Cotypist model in one searchable list grouped by prominent category headings, with a fixed status column and setting chips per row and the selected model's options and actions in a pane on the right.

#### Current Reality

Upstream feature. It starts at `ModelsView` in `models-view.swift`.

#### Source Files

See [`transcription-models/models-page.md`](transcription-models/models-page.md) for full implementation and test file listings.

---

### Model downloads

#### Description

The model download coordinator transfers the files of a model manifest, reports phase, byte and rate progress and validates each file.

#### Current Reality

Upstream feature. It starts at `ModelDownloadCoordinator` in `model-download-coordinator.swift`.

#### Source Files

See [`transcription-models/model-downloads.md`](transcription-models/model-downloads.md) for full implementation and test file listings.

---

### MedASR license terms

#### Description

MedASR requires an explicit acceptance of Google's terms, which the app collects in a scrollable alert and records in a versioned local file.

#### Current Reality

Upstream feature. It starts at `MedASRTermsPresentation` in `med-asr-terms-presentation.swift`.

#### Source Files

See [`transcription-models/med-asr-terms.md`](transcription-models/med-asr-terms.md) for full implementation and test file listings.

---

### Parakeet speech backend

#### Description

The Parakeet backend loads a FluidAudio Core ML model and decodes dictation, live caption windows and meeting audio on the Mac.

#### Current Reality

Upstream feature. It starts at `FluidAudioTranscriber` in `fluid-audio-backend.swift` for v2, v3 and Redux, and at `ParakeetUnifiedTranscriber` in `parakeet-unified-backend.swift` for Unified. Unified is also the AppConfig dictation default and CLI default.

#### Source Files

See [`transcription-models/parakeet-backend.md`](transcription-models/parakeet-backend.md) for full implementation and test file listings.

---

### Phonon-2.5 backend

#### Description

The Phonon-2.5 backend loads a FluidAudio Core ML model and transcribes dictation and meeting audio in 25 languages on the Mac.

#### Current Reality

Upstream feature. It starts at `BackendOption.phonon25` in `models.swift`, with meeting selection through `supportsMeetingTranscription` and meeting-language reporting through `MeetingModelLanguages.supported(by:)` in `meeting-model-menu.swift`.

#### Source Files

See [`transcription-models/phonon-backend.md`](transcription-models/phonon-backend.md) for full implementation and test file listings.

---

### Whisper speech backend

#### Description

The Whisper backend loads a WhisperKit Core ML model and returns text with optional segment and word timings for dictation, live captions and meetings.

#### Current Reality

Upstream feature that the fork feature `meeting-custom-words` changed. It starts at `WhisperKitTranscriber` in `whisper-cpp-backend.swift`.

#### Source Files

See [`transcription-models/whisper-backend.md`](transcription-models/whisper-backend.md) for full implementation and test file listings.

---

### Qwen3 ASR backend

#### Description

The Qwen3 ASR backend loads a Core ML model and transcribes audio with automatic detection or a pinned language.

#### Current Reality

Upstream feature. It starts at `Qwen3AsrTranscriber` in `qwen3-asr-backend.swift`.

#### Source Files

See [`transcription-models/qwen3-backend.md`](transcription-models/qwen3-backend.md) for full implementation and test file listings.

---

### Granite Speech backend

#### Description

The Granite Speech backend loads IBM's Granite Speech 4.1 model through MLX and transcribes audio on the GPU.

#### Current Reality

Fork feature `mlx-speech-models`. It starts at `MLXSpeechTranscriber` in `mlx-speech-backend.swift`.

#### Source Files

See [`transcription-models/granite-speech-backend.md`](transcription-models/granite-speech-backend.md) for full implementation and test file listings.

---

### Voxtral backend

#### Description

The Voxtral backend loads Mistral's Voxtral Mini model through MLX and transcribes audio on the GPU with automatic language detection.

#### Current Reality

Fork feature `mlx-speech-models`. It starts at `MLXSpeechTranscriber` in `mlx-speech-backend.swift`.

#### Source Files

See [`transcription-models/voxtral-backend.md`](transcription-models/voxtral-backend.md) for full implementation and test file listings.

---

### Bodhan speech backend

#### Description

The Bodhan backend transcribes Indian-language speech with the Core and Flex models and an output script choice.

#### Current Reality

Upstream feature. It starts at `BodhanTranscriber` in `bodhan-backend.swift`.

#### Source Files

See [`transcription-models/bodhan-backend.md`](transcription-models/bodhan-backend.md) for full implementation and test file listings.

---

### Nemotron streaming backend

#### Description

The Nemotron streaming backend turns speech into live text while dictation or a meeting is running.

#### Current Reality

Upstream feature. It starts at `Nemotron35StreamingTranscriber` in `nemotron35-streaming-backend.swift`.

#### Source Files

See [`transcription-models/nemotron-backend.md`](transcription-models/nemotron-backend.md) for full implementation and test file listings.

---

### Parakeet Live live caption model

#### Description

The Parakeet Live model is the default live caption backend and writes fast English captions during meetings.

#### Current Reality

Upstream feature. It starts at `MeetingLiveCaptionBackend.parakeetRealtimeEOU` in `models.swift`.

#### Source Files

See [`transcription-models/parakeet-live-backend.md`](transcription-models/parakeet-live-backend.md) for full implementation and test file listings.

---

### Preview of the final model live caption backend

#### Description

The live model list offers a preview of the final model, which writes live text from the model chosen for the final transcript while a meeting runs.

#### Current Reality

Upstream feature. It starts at `MeetingLiveCaptionBackend.selectedModelBuffered` in `models.swift`.

#### Source Files

See [`transcription-models/final-model-preview.md`](transcription-models/final-model-preview.md) for full implementation and test file listings.

---

### Cohere Transcribe backend

#### Description

The Cohere Transcribe backend transcribes dictation with a selected language and returns the text when processing finishes.

#### Current Reality

Upstream feature. It starts at `CohereTranscribeTranscriber` in `cohere-transcribe-backend.swift`.

#### Source Files

See [`transcription-models/cohere-backend.md`](transcription-models/cohere-backend.md) for full implementation and test file listings.

---

### SenseVoice backend

#### Description

The SenseVoice backend transcribes audio locally with the SenseVoice Small model.

#### Current Reality

Upstream feature. It starts at `SenseVoiceTranscriber` in `sense-voice-backend.swift`.

#### Source Files

See [`transcription-models/sense-voice-backend.md`](transcription-models/sense-voice-backend.md) for full implementation and test file listings.

---

### MedASR backend

#### Description

The MedASR backend transcribes English medical dictation locally after the user accepts the model terms.

#### Current Reality

Upstream feature. It starts at `MedASRTranscriber` in `med-asr-backend.swift`.

#### Source Files

See [`transcription-models/med-asr-backend.md`](transcription-models/med-asr-backend.md) for full implementation and test file listings.

---

### Apple Speech backend

#### Description

The Apple Speech backend transcribes audio with the system speech analyzer and the language assets that the operating system manages.

#### Current Reality

Upstream feature. It starts at `AppleSpeechAnalyzerTranscriber` in `apple-speech-analyzer-backend.swift`.

#### Source Files

See [`transcription-models/apple-speech-backend.md`](transcription-models/apple-speech-backend.md) for full implementation and test file listings.

---

### Gemma audio backend

#### Description

The Gemma audio backend transcribes a dictation recording on this Mac with the native MLX engine for the selected Gemma 4 model.

#### Current Reality

Upstream feature. It starts at `GemmaNativeAudioTranscriber` in `gemma-native-audio-transcriber.swift`.

#### Source Files

See [`transcription-models/gemma-audio-backend.md`](transcription-models/gemma-audio-backend.md) for full implementation and test file listings.

---

### OpenAI dictation backend

#### Description

The OpenAI dictation backend streams microphone audio to OpenAI over a WebSocket and uses the returned transcript as the dictation result.

#### Current Reality

Upstream feature. It starts at `OpenAITranscriptionClient` in `openai-transcription-client.swift`.

#### Source Files

See [`transcription-models/openai-dictation-backend.md`](transcription-models/openai-dictation-backend.md) for full implementation and test file listings.

---

### Mistral transcription

#### Description

With a Mistral key, dictation, live meeting text and finished transcripts can use the Voxtral 3.1 models that Mistral runs, after one confirmation that audio leaves this Mac.

#### Current Reality

Added by the fork feature `mistral-transcription`. It starts at `MistralTranscriptionClient` in `mistral-transcription-client.swift` and `MistralRealtimeSession` in `mistral-realtime-client.swift`.

#### Source Files

See [`transcription-models/mistral-backend.md`](transcription-models/mistral-backend.md) for full implementation and test file listings.

---

### Whisper language

#### Description

The Whisper language setting pins the spoken language that a Whisper model decodes, or lets WhisperKit detect it.

#### Current Reality

Upstream feature. It starts at `whisperLanguage` in `models.swift`.

#### Source Files

See [`transcription-models/whisper-language.md`](transcription-models/whisper-language.md) for full implementation and test file listings.

---

### Bodhan language

#### Description

The Bodhan language setting tells a Bodhan model which Indian language to expect, or lets the model detect it.

#### Current Reality

Upstream feature. It starts at `BodhanLanguage` in `bodhan-backend.swift`.

#### Source Files

See [`transcription-models/bodhan-language.md`](transcription-models/bodhan-language.md) for full implementation and test file listings.

---

## 4. MEETING RECORDING

### Start and stop a meeting recording

#### Description

Skilled Transcriber records a meeting from the microphone and the system audio and stops capture when the recording ends.

#### Current Reality

Upstream feature. It starts at `MeetingCaptureLifecycle` in `meeting-capture-lifecycle.swift`.

#### Source Files

See [`meeting-recording/start-stop-meeting.md`](meeting-recording/start-stop-meeting.md) for full implementation and test file listings.

---

### Meeting microphone capture

#### Description

Skilled Transcriber records the meeting microphone on its own capture graph and follows the input route while the meeting runs.

#### Current Reality

Upstream feature. It starts at `MeetingMicRecording` in `meeting-mic-recording.swift`.

#### Source Files

See [`meeting-recording/meeting-microphone.md`](meeting-recording/meeting-microphone.md) for full implementation and test file listings.

---

### System audio capture

#### Description

Skilled Transcriber captures the audio that other apps play and adds it to the meeting as the system audio track.

#### Current Reality

Upstream feature. It starts at `SystemAudioRecorder` in `system-audio-recorder.swift`.

#### Source Files

See [`meeting-recording/system-audio-capture.md`](meeting-recording/system-audio-capture.md) for full implementation and test file listings.

---

### Core Audio tap capture

#### Description

The Core Audio tap backend records the system audio mix from a private aggregate device during a meeting.

#### Current Reality

Upstream feature. It starts at `CoreAudioSystemRecorder` in `core-audio-system-recorder.swift`.

#### Source Files

See [`meeting-recording/core-audio-tap.md`](meeting-recording/core-audio-tap.md) for full implementation and test file listings.

---

### Live transcript

#### Description

The live transcript pane of a recording meeting shows committed captions and provisional streaming tails while speech is transcribed.

#### Current Reality

Upstream feature that the fork feature `meeting-custom-words` changed. It starts at `LiveRecordingTranscriptPane` in `live-recording-transcript-pane.swift`.

#### Source Files

See [`meeting-recording/live-transcript.md`](meeting-recording/live-transcript.md) for full implementation and test file listings.

---

### Model choice per meeting

#### Description

One small control names the live and the final transcription model of a meeting and changes them before, during and after it, or as the default.

#### Current Reality

Added by the fork feature `meeting-model-choice`. It starts at `MeetingModelControl` in `design-system/organisms/meeting-model-control.swift` and `MeetingModelResolver` in `meeting-model-choice.swift`.

#### Source Files

See [`meeting-recording/meeting-model-choice.md`](meeting-recording/meeting-model-choice.md) for full implementation and test file listings.

---

### Transcript beside the indicator

#### Description

Hovering the recording indicator during a meeting shows a compact live transcript panel beside it.

#### Current Reality

Upstream feature. It starts at `FloatingMeetingTranscriptPanelController` in `floating-meeting-transcript-panel.swift`.

#### Source Files

See [`meeting-recording/floating-transcript.md`](meeting-recording/floating-transcript.md) for full implementation and test file listings.

---

### Pause and resume a recording

#### Description

The Pause control holds the meeting recording without ending it and the same control resumes capture.

#### Current Reality

Upstream feature. It starts at `RecordingPauseButton` in `recording-pause-button.swift`.

#### Source Files

See [`meeting-recording/pause-resume-recording.md`](meeting-recording/pause-resume-recording.md) for full implementation and test file listings.

---

### Live meeting or In person

#### Description

Each meeting records as a Live meeting, the call audio plus your mic with the speakers split, or In person, the mic alone. The mode is picked on a Today card, from the Up next line's menu or a live row's actions, in the notification or in Settings, and switches while the meeting records.

#### Current Reality

Fork feature (`capture-mode-switch`). It starts at `MeetingCaptureModeSwitch` in `design-system/molecules/capture-mode-switch.swift`.

#### Source Files

See [`meeting-recording/capture-mode.md`](meeting-recording/capture-mode.md) for full implementation and test file listings.

---

### Screen recording of a meeting

#### Description

Skilled Transcriber records the meeting screen into a video file and writes the meeting audio into the same file.

#### Current Reality

Upstream feature. It starts at `ScreenVideoRecorder` in `screen-video-recorder.swift`.

#### Source Files

See [`meeting-recording/screen-recording.md`](meeting-recording/screen-recording.md) for full implementation and test file listings.

---

### Choose the screen to record

#### Description

A meeting screen recording starts only after the user picks a window or a display in a confirmation sheet.

#### Current Reality

Upstream feature. It starts at `MeetingScreenSourcePicker` in `meeting-screen-source-picker.swift`.

#### Source Files

See [`meeting-recording/screen-source-picker.md`](meeting-recording/screen-source-picker.md) for full implementation and test file listings.

---

### Echo cancellation

#### Description

Echo cancellation removes the meeting audio that the speakers play back from the microphone track before it is transcribed and saved.

#### Current Reality

Upstream feature that the fork feature `mic-bleed-transcript` changed. It starts at `MeetingNeuralAec` in `meeting-neural-aec.swift`, now with host-time anchored reference frames, the delay estimate on the active processor and a default-off voice-processing flag.

#### Source Files

See [`meeting-recording/echo-cancellation.md`](meeting-recording/echo-cancellation.md) for full implementation and test file listings.

---

### Microphone bleed filter

#### Description

The microphone route drops its own sentences when their words repeat the system route in the same moment, and every transcript line is capped at 600 characters and 90 seconds.

#### Current Reality

Added by the fork feature `mic-bleed-transcript`. It starts at `MicrophoneBleedFilter` in `microphone-bleed-filter.swift`, with the repair command in `meeting-transcript-repair.swift`.

#### Source Files

See [`meeting-recording/microphone-bleed-filter.md`](meeting-recording/microphone-bleed-filter.md) for full implementation and test file listings.

---

### Speaker labels

#### Description

The meeting transcript puts a speaker label at the start of every line so a reader can tell who spoke.

#### Current Reality

Upstream feature that the fork feature `speaker-identification` changed. It starts at `SpeakerAttribution` in `speaker-attribution.swift`.

#### Source Files

See [`meeting-recording/speaker-labels.md`](meeting-recording/speaker-labels.md) for full implementation and test file listings.

---

### Identify in-room speakers

#### Description

With the option on, a meeting recording diarizes the microphone track so the transcript can name each person in the room.

#### Current Reality

Upstream feature that the fork feature `speaker-identification` changed. It starts at `diarizeMicrophoneAudio` in `models.swift`.

#### Source Files

See [`meeting-recording/diarize-microphone.md`](meeting-recording/diarize-microphone.md) for full implementation and test file listings.

---

### Speaker labeling failure signal

#### Description

When speaker labeling of the system audio fails, the meeting writes the reason to stderr and appends it to a log file in the support folder.

#### Current Reality

Added by the fork feature `system-diarization-failure-signal`. It starts at `recordSystemDiarizationFailure` in `system-diarization-failure-log.swift`.

#### Source Files

See [`meeting-recording/system-diarization-failure.md`](meeting-recording/system-diarization-failure.md) for full implementation and test file listings.

---

### Save the meeting recording

#### Description

The Save meeting recordings setting decides whether the audio of a meeting is dropped, kept without a question or kept after an answer.

#### Current Reality

Upstream feature. It starts at `meetingRecordingSavePolicy` in `models.swift`.

#### Source Files

See [`meeting-recording/recording-save-policy.md`](meeting-recording/recording-save-policy.md) for full implementation and test file listings.

---

### Import an audio file

#### Description

An audio file dropped on the meetings screen or chosen in the Import menu becomes a meeting with a transcript, notes and a saved recording.

#### Current Reality

Upstream feature that the fork feature `meeting-custom-words` changed. It starts at `AudioFileImportController` in `audio-file-import-controller.swift`.

#### Source Files

See [`meeting-recording/audio-file-import.md`](meeting-recording/audio-file-import.md) for full implementation and test file listings.

---

### Chunk cut waits for the speech end

#### Description

When a meeting audio chunk reaches its maximum length during speech, the cut waits for the end of speech before it rotates.

#### Current Reality

Upstream feature that the fork feature `defer-forced-chunk-rotation-to-speech-end` changed. It starts at `StreamingVadController` in `streaming-vad-controller.swift`.

#### Source Files

See [`meeting-recording/forced-chunk-rotation.md`](meeting-recording/forced-chunk-rotation.md) for full implementation and test file listings.

---

### Quick note meeting

#### Description

Start meeting, Command-N on an uncovered page, starts a meeting recording at once with no calendar event and no detected meeting. The shortcut is disabled while recording or starting and when global search or Meeting Now covers the page. Only the Meetings tab passes a selected folder.

#### Current Reality

Upstream feature. It starts at `startQuickNoteMeeting` in `controller.swift`.

#### Source Files

See [`meeting-recording/quick-note.md`](meeting-recording/quick-note.md) for full implementation and test file listings.

---

### Follow-up meeting

#### Description

A completed meeting can start a linked follow-up meeting that carries the earlier notes into the new summary.

#### Current Reality

Upstream feature. It starts at `canStartFollowUp` in `meeting-follow-up-policy.swift`.

#### Source Files

See [`meeting-recording/follow-up-meeting.md`](meeting-recording/follow-up-meeting.md) for full implementation and test file listings.

---

### Resume a finished meeting

#### Description

A completed meeting can be reopened for more recording, and the new transcript is appended to the earlier one on the same meeting.

#### Current Reality

Upstream feature that the fork feature `speaker-identification` changed. It starts at `MeetingResumePolicy` in `meeting-resume-policy.swift`.

#### Source Files

See [`meeting-recording/resume-meeting.md`](meeting-recording/resume-meeting.md) for full implementation and test file listings.

---

### Discard a recording

#### Description

Stop and discard ends a live meeting recording and processes nothing, and a meeting still processing after a plain Stop can be discarded before its notes are saved.

#### Current Reality

Upstream feature that the fork feature `stop-and-discard` changed. It starts at `discardMeetingWithConfirmation` and `discardProcessingMeetingWithConfirmation` in `controller.swift`. One sheet asks with Cancel on Return and the destructive button last, and the row leads the Delete group on every surface, apart from Stop.

#### Source Files

See [`meeting-recording/discard-recording.md`](meeting-recording/discard-recording.md) for full implementation and test file listings.

---

### Recording file format

#### Description

The Recording format setting chooses the file type of the meeting recording that Skilled Transcriber saves to disk, and the default WAV keeps the microphone and the system audio on separate channels.

#### Current Reality

Upstream feature that the fork feature `two-channel-recording` changed. It starts at `MeetingRecordingFileFormat` in `meeting-recording-writer.swift`, where the default is `wav` and a saved recording keeps the microphone and the system audio on separate channels.

#### Source Files

See [`meeting-recording/recording-format.md`](meeting-recording/recording-format.md) for full implementation and test file listings.

---

### Microphone recovery

#### Description

When the microphone track stops delivering samples during a meeting, Skilled Transcriber opens a recovery episode and asks the microphone recorder for a new capture attempt.

#### Current Reality

Upstream feature. It starts at `MeetingMicRecoveryTrigger` in `meeting-mic-recovery-coordinator.swift`.

#### Source Files

See [`meeting-recording/microphone-recovery.md`](meeting-recording/microphone-recovery.md) for full implementation and test file listings.

---

### Voice memory

#### Description

The app keeps one voice sample per speaker of a finished meeting in local tables so it can recognize those voices later.

#### Current Reality

Added by the fork feature `speaker-identification`. It starts at `SpeakerIdentityCapture` in `speaker-identity-capture.swift`.

#### Source Files

See [`meeting-recording/voice-memory.md`](meeting-recording/voice-memory.md) for full implementation and test file listings.

---

### Automatic speaker naming

#### Description

A finished meeting or an imported audio file names a speaker label after the person whose confirmed voice the label matches.

#### Current Reality

Added by the fork feature `speaker-identification`. It starts at `SpeakerVoiceprintMatcher` in `speaker-voiceprint-matcher.swift`.

#### Source Files

See [`meeting-recording/automatic-speaker-naming.md`](meeting-recording/automatic-speaker-naming.md) for full implementation and test file listings.

---

### Live speaker names

#### Description

While a meeting records, a remote line of the live transcript can carry the name of a person as a provisional label.

#### Current Reality

Added by the fork feature `speaker-identification`. It starts at `LiveSpeakerNaming` in `live-speaker-naming.swift`.

#### Source Files

See [`meeting-recording/live-speaker-names.md`](meeting-recording/live-speaker-names.md) for full implementation and test file listings.

---

## 5. MEETING DETECTION

### Meeting detection

#### Description

Skilled Transcriber combines microphone, camera, app, browser and audio signals to decide that a meeting is taking place.

#### Current Reality

Upstream feature that the fork feature `auto-record-detected-meetings` changed. It starts at `MeetingDetector` in `meeting-detector.swift`.

#### Source Files

See [`meeting-detection/meeting-detection-signals.md`](meeting-detection/meeting-detection-signals.md) for full implementation and test file listings.

---

### Browser call detection

#### Description

Skilled Transcriber reads the page URL of a browser window or tab and reports a call that runs there.

#### Current Reality

Upstream feature. It starts at `BrowserMeetingActivityCollector` in `browser-meeting-activity-collector.swift`.

#### Source Files

See [`meeting-detection/browser-meeting-activity.md`](meeting-detection/browser-meeting-activity.md) for full implementation and test file listings.

---

### Camera activity detection

#### Description

Skilled Transcriber listens to the system camera devices and reports when any of them is running.

#### Current Reality

Upstream feature. It starts at `CameraActivityMonitor` in `camera-activity-monitor.swift`.

#### Source Files

See [`meeting-detection/camera-activity.md`](meeting-detection/camera-activity.md) for full implementation and test file listings.

---

### Microphone activity detection

#### Description

Skilled Transcriber watches the default input device and reports when the microphone is running.

#### Current Reality

Upstream feature. It starts at `MicrophoneActivityMonitor` in `microphone-activity-observer.swift`.

#### Source Files

See [`meeting-detection/microphone-activity.md`](meeting-detection/microphone-activity.md) for full implementation and test file listings.

---

### App audio attribution

#### Description

Skilled Transcriber asks CoreAudio which processes are running audio input and maps each one to an app.

#### Current Reality

Upstream feature. It starts at `AudioProcessAttributionCollector` in `audio-process-attribution-collector.swift`.

#### Source Files

See [`meeting-detection/audio-attribution.md`](meeting-detection/audio-attribution.md) for full implementation and test file listings.

---

### Detected meeting prompt

#### Description

A small card names the detected meeting and offers to start transcribing it.

#### Current Reality

Upstream feature that the fork feature `auto-record-detected-meetings` changed. It starts at `MeetingNotificationController` in `meeting-notification-controller.swift`.

#### Source Files

See [`meeting-detection/detection-notification.md`](meeting-detection/detection-notification.md) for full implementation and test file listings.

---

### Detected meeting notifications

#### Description

A Settings switch turns the detected meeting card on or off.

#### Current Reality

Upstream feature that the fork feature `auto-record-detected-meetings` changed. It starts at `showMeetingDetectionNotification` in `models.swift`.

#### Source Files

See [`meeting-detection/detection-notification-setting.md`](meeting-detection/detection-notification-setting.md) for full implementation and test file listings.

---

### Mute detection for an app

#### Description

The app skips meeting detection for calls that come from applications a person marks as muted.

#### Current Reality

Upstream feature. It starts at `mutedMeetingDetectionAppBundleIDs` in `models.swift`.

#### Source Files

See [`meeting-detection/mute-detection-apps.md`](meeting-detection/mute-detection-apps.md) for full implementation and test file listings.

---

### Auto-record detected meetings

#### Description

A detected meeting starts recording at once when its platform is listed in the auto-record configuration.

#### Current Reality

Added by the fork feature `auto-record-detected-meetings`. It starts at `autoRecordDetectedMeetingIfEnabled` in `controller.swift`.

#### Source Files

See [`meeting-detection/auto-record-detected.md`](meeting-detection/auto-record-detected.md) for full implementation and test file listings.

---

### Stop recording when a meeting ends

#### Description

The app stops a meeting recording on certain end evidence. A reliable release stops at once with Undo. A corroborated source counts down and an unreliable source counts down with the silence safety net. A likely end shows a quiet notice with Stop recording while recording continues.

#### Current Reality

Upstream feature that the fork feature `call-end-detection` changed. It starts at `MeetingAutoStopPolicy` in `meeting-auto-stop-policy.swift`, and `MeetingCallEndPolicy` picks the reliable, corroborated or unreliable path.

#### Source Files

See [`meeting-detection/auto-stop-meeting.md`](meeting-detection/auto-stop-meeting.md) for full implementation and test file listings.

---

### Call-end detection

#### Description

Every call source reports its own end signal, class and stop path: a certain end stops at once with Undo or counts down with a silence safety net, while an uncertain end shows a quiet notice with Stop recording and keeps recording.

#### Current Reality

Added by the fork feature `call-end-detection`. It starts at `MeetingCallEndPolicy` in `meeting-call-end-policy.swift`, fed by `MeetingEndSignalReader` in `meeting-end-signals.swift`.

#### Source Files

See [`meeting-detection/call-end-detection.md`](meeting-detection/call-end-detection.md) for full implementation and test file listings.

---

### Calendar monitoring

#### Description

The app reads events and attendees from the calendars that macOS Calendar exposes for meeting detection and upcoming meetings.

#### Current Reality

Upstream feature. It starts at `CalendarMonitor` in `calendar-monitor.swift`.

#### Source Files

See [`meeting-detection/calendar-monitor.md`](meeting-detection/calendar-monitor.md) for full implementation and test file listings.

---

### Calendar access

#### Description

The app asks for full macOS Calendar access and shows whether that access is allowed.

#### Current Reality

Upstream feature. It starts at `CalendarPermissionState` in `calendar-integration-views.swift` and surfaces in the Settings "Calendars" row in `settings-view.swift` and the "Calendars on this Mac" card.

#### Source Files

See [`meeting-detection/calendar-access.md`](meeting-detection/calendar-access.md) for full implementation and test file listings.

---

### Include or hide calendars

#### Description

A person chooses which calendars supply meetings and hides the other calendars from the meeting lists.

#### Current Reality

Upstream feature. It starts at `disabledCalendarIDs` in `models.swift`.

#### Source Files

See [`meeting-detection/calendar-include-hide.md`](meeting-detection/calendar-include-hide.md) for full implementation and test file listings.

---

### Upcoming meetings window

#### Description

The upcoming meetings window sets how far ahead the menu bar and reminder checks reach. The calendar cache and Meetings Today band can also show later events from the widest three-day read.

#### Current Reality

Upstream feature. It starts at `UpcomingMeetingsWindow` in `upcoming-meetings-window.swift`.

#### Source Files

See [`meeting-detection/upcoming-meetings-window.md`](meeting-detection/upcoming-meetings-window.md) for full implementation and test file listings.

---

### Scheduled meeting reminders

#### Description

Scheduled meeting reminders show a panel for a calendar meeting with a join link at its start time or a chosen lead time before it.

#### Current Reality

Upstream feature. It starts at `ScheduledMeetingNotificationLeadTime` in `scheduled-meeting-notification-lead-time.swift`.

#### Source Files

See [`meeting-detection/scheduled-meeting-notifications.md`](meeting-detection/scheduled-meeting-notifications.md) for full implementation and test file listings.

---

### Calendar auto-record

#### Description

Calendar auto-record starts a meeting recording when a calendar event with a join link begins, and asks first when a call may already be active.

#### Current Reality

Upstream feature that the fork feature `late-calendar-auto-record` changed. It starts at `lateAutoRecordEvents` in `scheduled-meeting-notification-policy.swift`.

#### Source Files

See [`meeting-detection/calendar-auto-record.md`](meeting-detection/calendar-auto-record.md) for full implementation and test file listings.

---

### Default join action

#### Description

The default join action sets which of the three meeting actions is armed on the primary button of the meeting panel and on the Today band of the Meetings page.

#### Current Reality

Upstream feature. It starts at `MeetingJoinDefaultAction` in `meeting-join-default-action.swift`.

#### Source Files

See [`meeting-detection/meeting-join-action.md`](meeting-detection/meeting-join-action.md) for full implementation and test file listings.

---

### Upcoming meetings in the menu bar

#### Description

The menu bar menu lists the upcoming calendar meetings in groups, with the time of each event and a submenu to record it or hide it.

#### Current Reality

Upstream feature. It starts at `upcomingSections` in `status-bar-controller.swift`.

#### Source Files

See [`meeting-detection/upcoming-in-menu-bar.md`](meeting-detection/upcoming-in-menu-bar.md) for full implementation and test file listings.

---

### Google Calendar account

#### Description

The Google Calendar account layer signs in with OAuth and keeps access and refresh tokens in the credential vault.

#### Current Reality

Upstream feature. It starts at `GoogleCalendarAuthManager` in `google-calendar-auth-manager.swift`.

#### Source Files

See [`meeting-detection/google-calendar-account.md`](meeting-detection/google-calendar-account.md) for full implementation and test file listings.

---

### Meetings with a link only

#### Description

The meeting link filter hides calendar events that have no join link from the calendar surfaces while the cached event list keeps them.

#### Current Reality

Upstream feature. It starts at `updateCalendarMeetingLinkFilter` in `controller.swift`.

#### Source Files

See [`meeting-detection/meeting-links-only.md`](meeting-detection/meeting-links-only.md) for full implementation and test file listings.

---

### Meeting now overlay

#### Description

The Meeting now overlay is a veil over the whole active display, above every app and the menu bar, when a calendar meeting is about to start or already running.

#### Current Reality

Added by the fork feature `meeting-now-overlay`. It starts at `MeetingNowLogic` and `MeetingNowOverlay` in `design-system/organisms/meeting-now-overlay.swift`, which hosts the theme artwork in `overlay-artwork/` behind one opaque card, inside `MeetingDisplayPanel`, the borderless panel that covers the active display.

#### Source Files

See [`meeting-detection/meeting-now-overlay.md`](meeting-detection/meeting-now-overlay.md) for full implementation and test file listings.

---

## 6. MEETINGS LIBRARY

### Meetings screen

#### Description

The Meetings screen is a keyboard browser of meetings with one path header, a search row with Privacy and the date range, the Today band, date-grouped rows with people, a detail pane and an action bar.

#### Current Reality

Upstream feature that the fork feature `meetings-list-review` changed. It starts at `MeetingsView` in `meetings-view.swift`.

#### Source Files

See [`meetings-library/meetings-screen.md`](meetings-library/meetings-screen.md) for full implementation and test file listings.

---

### Today overview

#### Description

The Today band at the top of the Meetings page shows live, upcoming, processing and failed meetings of the current local day as cards in time order, with finished meetings behind one quiet Finished disclosure, a count line and a day line. It folds to the Up next line and says what is missing when no calendar can be read. Each card's action row is a button: Stop on a live card and the armed join or Add to meetings action on an upcoming card, with a warning before Stop finalizes the recording.

#### Current Reality

Fork feature `raycast-layout-pilot`. It starts at `TodayOverviewLogic` in `meetings-today-overview.swift`, and the finished grouping starts at `TodayFinishedGroupLogic` in `today-finished-group.swift`.

#### Source Files

See [`meetings-library/today-overview.md`](meetings-library/today-overview.md) for full implementation and test file listings.

---

### Meetings list keyboard and actions

#### Description

The Meetings list is driven from the keyboard: the arrow keys move a selection, Return runs its primary action, the action bar names it and Command-K opens every action.

#### Current Reality

Fork feature `raycast-layout-pilot`. It starts at `TranscriberKeyRouting` in `list-keyboard.swift`.

#### Source Files

See [`meetings-library/meetings-list-keyboard.md`](meetings-library/meetings-list-keyboard.md) for full implementation and test file listings.

---

### Meetings activity feed

#### Description

The Meetings page's activity scope shows meetings, dictations, Quill conversations and Cotypist sessions in one day-grouped keyboard list of one-line rows, with search, filters and a gray line of figures. It replaced the Timeline page.

#### Current Reality

Upstream feature that the fork feature `raycast-layout-timeline-dictations` changed, and that this fork moved from the Timeline page into Meetings. It starts at `ActivityFeedView` in `activity-feed-view.swift`, the scopes start at `MeetingsActivityScope` in `meetings-list-layout.swift`, and the rows, keys and actions start at `ActivityListLogic` in `activity-list-layout.swift`.

#### Source Files

See [`meetings-library/meetings-activity.md`](meetings-library/meetings-activity.md) for full implementation and test file listings.

---

### Meeting folders

#### Description

Meeting folders group meetings into a tree of named folders that the first column of the meetings browser shows.

#### Current Reality

Upstream feature that the fork feature `meetings-list-review` changed. It starts at `createFolder` in `dictation-store.swift`.

#### Source Files

See [`meetings-library/meeting-folders.md`](meetings-library/meeting-folders.md) for full implementation and test file listings.

---

### Folder browser

#### Description

The Meetings page is one Finder-style browser: column 1 lists All meetings, Unfiled and the folders, the chosen place opens as date-grouped meeting rows or a folder's subfolders and meetings, one header row carries the full path, and meeting rows link their people to a hover person card.

#### Current Reality

Upstream feature that the fork feature `meetings-list-review` changed. The browser starts at `folderBrowserPage` in `meetings-view.swift`. Its rules start at `FolderSummaryLogic` and `FolderBrowserLogic` in `meetings-list-layout.swift`, its views start at `TranscriberBrowserColumns` in `meetings-folder-browser.swift` and `TranscriberPathBar` in `path-bar.swift`, and its people parts start at `TranscriberPersonTrigger` in `person-card.swift`.

#### Source Files

See [`meetings-library/folder-browser.md`](meetings-library/folder-browser.md) for full implementation and test file listings.

---

### Meeting list filters

#### Description

The meeting list filters meetings by date range, sort order and the device that made the recording.

#### Current Reality

Upstream feature that the fork feature `meetings-list-review` changed. It starts at `MeetingBrowserFilter` in `meetings-view.swift`.

#### Source Files

See [`meetings-library/meeting-filters.md`](meetings-library/meeting-filters.md) for full implementation and test file listings.

---

### Meeting detail view

#### Description

The approved meeting page shows one meeting with a path bar, a title header with people, an inset player card, Notes and Transcript tabs with always-visible page actions, the always-editable notes block editor with its block handles and the floating Notes toolbar over a selection, a context rail, recording and processing surfaces and a 38 point action bar.

#### Current Reality

Upstream feature that the fork features `speaker-identification` and `raycast-layout-meeting-detail` changed. It starts at `MeetingDetailView` in `meeting-detail-view.swift`, and the keys and actions start at `MeetingDetailActionLogic` in `meeting-detail-chrome.swift`.

#### Source Files

See [`meetings-library/meeting-detail.md`](meetings-library/meeting-detail.md) for full implementation and test file listings.

---

### Meeting notes editing

#### Description

Meeting notes are an always-editable notes block editor: blocks render as styled text, hover and focus block handles, a floating Notes toolbar over a selection, a selection bubble and page actions, round-trip Markdown losslessly and save edits to the meeting.

#### Current Reality

Upstream feature that the fork feature meeting-notes-toolbar changed. Editable notes start at NotesBlockEditor in notes-block-editor.swift, hosted by MeetingDetailView.documentReader; MeetingNotesView in meeting-notes-view.swift remains for read-only previews and imports.

#### Source Files

See [`meetings-library/meeting-notes.md`](meetings-library/meeting-notes.md) for full implementation and test file listings.

---

### Rich text notes editor

#### Description

The rich text notes editor shows Markdown as styled text and applies heading, bold, bullet and checkbox commands.

#### Current Reality

Upstream feature that the fork feature `live-meeting-layout` changed. It starts at `NotesBlockEditor` in `notes-block-editor.swift`.

#### Source Files

See [`meetings-library/rich-text-editor.md`](meetings-library/rich-text-editor.md) for full implementation and test file listings.

---

### Meeting transcript view

#### Description

The meeting transcript view shows a meeting's transcript as speaker gutter turns with a find bar and following playback, a visible transcript action bar with page actions such as Add to notes, and allows transcript edits.

#### Current Reality

Upstream feature that the fork feature `speaker-identification` changed. It starts at `MeetingDocumentMode` in `meeting-detail-view.swift`.

#### Source Files

See [`meetings-library/transcript-view.md`](meetings-library/transcript-view.md) for full implementation and test file listings.

---

### Meeting participants

#### Description

The meeting participants control lists the people attached to a meeting and lets the user add, remove and find them.

#### Current Reality

Upstream feature. It starts at `MeetingPeopleSheet` in `meeting-participants-view.swift`.

#### Source Files

See [`meetings-library/meeting-participants.md`](meetings-library/meeting-participants.md) for full implementation and test file listings.

---

### Save a participant as a contact

#### Description

The participants menu opens a sheet that writes a new person to Apple Contacts and attaches that person to the meeting.

#### Current Reality

Upstream feature. It starts at `MeetingContactCreator` in `meeting-contact-creator.swift`.

#### Source Files

See [`meetings-library/meeting-contacts.md`](meetings-library/meeting-contacts.md) for full implementation and test file listings.

---

### Recording player

#### Description

The recording player plays the saved audio of a meeting and draws its waveform so the user can drag to another point.

#### Current Reality

Upstream feature that the fork feature `transcript-and-player-review` changed. It starts at `MeetingRecordingPlayerView` in `meeting-recording-player-view.swift`.

#### Source Files

See [`meetings-library/recording-player.md`](meetings-library/recording-player.md) for full implementation and test file listings.

---

### Re-transcribe a recording

#### Description

Re-transcription runs the chosen transcription model over the saved recording again and replaces the transcript and the notes.

#### Current Reality

Upstream feature that the fork features `meeting-custom-words` and `two-channel-recording` changed. It starts at `MeetingRecordingTranscriber` in `meeting-recording-transcriber.swift`, where a two-channel recording is transcribed and diarized one channel at a time.

#### Source Files

See [`meetings-library/re-transcription.md`](meetings-library/re-transcription.md) for full implementation and test file listings.

---

### Automatic full pass after a meeting

#### Description

After a meeting ends with a saved recording, the automatic full pass transcribes the recording again in full and replaces the live transcript, unless you edit it meanwhile.

#### Current Reality

Added by the fork feature `automatic-full-pass`. It starts at `MeetingFullPassPolicy` in `meeting-full-pass-policy.swift`, which decides from the setting, the meeting state and the saved recording.

#### Source Files

See [`meetings-library/automatic-full-pass.md`](meetings-library/automatic-full-pass.md) for full implementation and test file listings.

---

### Split a stored long recording

#### Description

One stored long recording splits into separate meetings at clock cuts or long silences, dry run first, with one backup and the original audio kept.

#### Current Reality

Added by the fork feature `call-end-detection`. It starts at `MeetingSplitService` in `meeting-split-service.swift` and is exposed as the Split recording action and `transcriber-cli meetings split`.

#### Source Files

See [`meetings-library/split-recording.md`](meetings-library/split-recording.md) for full implementation and test file listings.

---

### Rename a meeting

#### Description

The title of a meeting is an editable field in the meeting header that writes each new name to the meeting.

#### Current Reality

Upstream feature. It starts at `MarqueeTitleTextField` in `meeting-detail-view.swift`.

#### Source Files

See [`meetings-library/meeting-title-edit.md`](meetings-library/meeting-title-edit.md) for full implementation and test file listings.

---

### People directory

#### Description

The people view of the meetings screen lists the people of the meetings and opens the meetings that each person attended.

#### Current Reality

Upstream feature that the fork feature `speaker-identification` changed. It starts at `MeetingPeopleDirectory` in `meetings-view.swift`.

#### Source Files

See [`meetings-library/people-directory.md`](meetings-library/people-directory.md) for full implementation and test file listings.

---

### Related meetings

#### Description

The meeting context rail lists the meetings that share a participant first, under 'With the same people', then the other meetings of the open meeting's folder, five rows to a page. The shared group loads for every meeting, the folder group only when the meeting is filed.

#### Current Reality

Upstream feature. It starts at `MeetingDetailView.loadContextRail` in `meeting-detail-view.swift`, with the row rules at `ContextRailModel.relatedRows` in `context-rail.swift`.

#### Source Files

See [`meetings-library/related-meetings.md`](meetings-library/related-meetings.md) for full implementation and test file listings.

---

### Meeting video playback

#### Description

The meeting media area plays the screen recordings captured for a meeting and offers the controls that start, pause or stop a capture.

#### Current Reality

Upstream feature. It starts at `MeetingScreenVideoCard` in `meeting-media-view.swift`.

#### Source Files

See [`meetings-library/meeting-media.md`](meetings-library/meeting-media.md) for full implementation and test file listings.

---

### Name a speaker

#### Description

The avatar or name in a transcript row's speaker column opens the shared people panel that names the person who spoke.

#### Current Reality

Added by the fork feature `speaker-identification`. It starts at `MeetingTranscriptView.transcriptTurn` in `meeting-transcript-view.swift` and `TranscriptSpeakerPicker.trigger` in `transcript-speaker-picker.swift`. `MeetingSpeakerChip.title` remains only the display-name helper.

#### Source Files

See [`meetings-library/name-a-speaker.md`](meetings-library/name-a-speaker.md) for full implementation and test file listings.

---

### Speaker name suggestions

#### Description

A name the voice matcher is not sure enough to apply waits as a chip above the transcript until the user accepts or rejects it.

#### Current Reality

Added by the fork feature `speaker-identification`. It starts at `MeetingSpeakerSuggestionChips` in `meeting-speaker-assignment-view.swift`.

#### Source Files

See [`meetings-library/speaker-name-suggestions.md`](meetings-library/speaker-name-suggestions.md) for full implementation and test file listings.

---

### Speaker names in exports, summaries and chat

#### Description

An applied speaker name stands in for its speaker label wherever the transcript is read, while the saved transcript keeps the label.

#### Current Reality

Added by the fork feature `speaker-identification`. It starts at `SpeakerNameLayer` in `speaker-name-layer.swift`.

#### Source Files

See [`meetings-library/speaker-names-in-outputs.md`](meetings-library/speaker-names-in-outputs.md) for full implementation and test file listings.

---

### Speaker names after a re-transcription

#### Description

Re-transcribing a meeting renumbers its speakers, so the app matches names to voices again instead of keeping the labels they had.

#### Current Reality

Added by the fork feature `speaker-identification`. It starts at `SpeakerRetranscriptionNaming` in `speaker-retranscription-naming.swift`.

#### Source Files

See [`meetings-library/re-transcription-speaker-names.md`](meetings-library/re-transcription-speaker-names.md) for full implementation and test file listings.

---

### Review older meetings for speaker names

#### Description

The review listens again to meetings that kept their recording and proposes names that the user accepts or rejects.

#### Current Reality

Added by the fork feature `speaker-identification`. It starts at `reviewSection` in `people-view.swift`.

#### Source Files

See [`meetings-library/older-meeting-speaker-review.md`](meetings-library/older-meeting-speaker-review.md) for full implementation and test file listings.

---

### People page

#### Description

The People screen lists the voices this Mac remembers as a sortable table with every field on its row, a name and an email that edit in place, a voice that plays on Space and meetings that fold out under the row.

#### Current Reality

Added by the fork feature `people-page`. It starts at `PeopleView` in `people-view.swift`.

#### Source Files

See [`meetings-library/people-page.md`](meetings-library/people-page.md) for full implementation and test file listings.

---

### Voice samples of a person

#### Description

The People table plays the newest stored voice sample of a person from the row, and the Command-K panel deletes the samples one by one.

#### Current Reality

Added by the fork feature `people-page`. It starts at `PeopleVoiceCell` in `people-table.swift`.

#### Source Files

See [`meetings-library/voice-samples.md`](meetings-library/voice-samples.md) for full implementation and test file listings.

---

### Forget stored voices

#### Description

The People screen forgets the voice of one person or every stored voice on this Mac.

#### Current Reality

Added by the fork feature `people-page`. It starts at `ForgetAllVoicesButton` in `person-voice-detail-view.swift`.

#### Source Files

See [`meetings-library/forget-voices.md`](meetings-library/forget-voices.md) for full implementation and test file listings.

---

### Voice match calibration

#### Description

The People screen replays every automatic naming threshold over the confirmed voice samples and shows how often each one named them right, wrong or not at all.

#### Current Reality

Added by the fork feature `people-page`. It starts at `calibrationSection` in `people-view.swift`.

#### Source Files

See [`meetings-library/voice-match-calibration.md`](meetings-library/voice-match-calibration.md) for full implementation and test file listings.

---

## 7. SUMMARIES AND TEMPLATES

### Meeting notes by a model

#### Description

A finished meeting recording gets markdown notes written by the selected model from the transcript.

#### Current Reality

Upstream feature that the fork feature `summary-output-language-and-length-guard` changed. It starts at `MeetingSummaryClient` in `meeting-summary-client.swift`.

#### Source Files

See [`summaries-and-templates/meeting-summary.md`](summaries-and-templates/meeting-summary.md) for full implementation and test file listings.

---

### Meeting summary provider

#### Description

The Summary provider menu chooses which service writes meeting notes and supplies the model for meeting chat.

#### Current Reality

Upstream feature. It starts at `MeetingTextGenerationClient` in `meeting-text-generation-client.swift`.

#### Source Files

See [`summaries-and-templates/summary-backend.md`](summaries-and-templates/summary-backend.md) for full implementation and test file listings.

---

### Sign in with ChatGPT

#### Description

The account row in Settings signs in to a ChatGPT account and makes it the summary backend.

#### Current Reality

Upstream feature. It starts at `ChatGPTAuthManager` in `chatgpt-auth-manager.swift`.

#### Source Files

See [`summaries-and-templates/chatgpt-sign-in.md`](summaries-and-templates/chatgpt-sign-in.md) for full implementation and test file listings.

---

### Custom LLM endpoint

#### Description

The Custom LLM backend sends meeting notes to an OpenAI-compatible or Anthropic Messages endpoint that the user runs.

#### Current Reality

Upstream feature. It starts at `customLLMSettingsRows` in `settings-view.swift`.

#### Source Files

See [`summaries-and-templates/custom-llm-endpoint.md`](summaries-and-templates/custom-llm-endpoint.md) for full implementation and test file listings.

---

### Ollama and LM Studio servers

#### Description

The Ollama and LM Studio backends send meeting notes to a model server that the user runs.

#### Current Reality

Upstream feature. It starts at `ollamaURL` in `models.swift`.

#### Source Files

See [`summaries-and-templates/local-llm-servers.md`](summaries-and-templates/local-llm-servers.md) for full implementation and test file listings.

---

### Summary thinking level

#### Description

The summary thinking setting sets the reasoning effort that ChatGPT and OpenAI receive with meeting-summary and meeting-chat requests.

#### Current Reality

Upstream feature. It starts at `meetingSummaryReasoningEffort` in `models.swift`. `ChatRequestOverlay.config` in `chat-model-catalog.swift` applies session settings over chatDefault over the summary settings for meeting chat.

#### Source Files

See [`summaries-and-templates/summary-reasoning.md`](summaries-and-templates/summary-reasoning.md) for full implementation and test file listings.

---

### Summary retries

#### Description

The summary retries setting decides how often Skilled Transcriber runs a failed meeting summary again before it reports the error.

#### Current Reality

Upstream feature. It starts at `MeetingSummaryRetryPolicy` in `meeting-summary-client.swift`.

#### Source Files

See [`summaries-and-templates/summary-retries.md`](summaries-and-templates/summary-retries.md) for full implementation and test file listings.

---

### Summary output language

#### Description

The meeting summary output language key adds one sentence to the template prompt so the model writes the notes in the chosen language.

#### Current Reality

Added by the fork feature `summary-output-language-and-length-guard`. It starts at `templateSnapshot` in `meeting-summary-client.swift`.

#### Source Files

See [`summaries-and-templates/summary-output-language.md`](summaries-and-templates/summary-output-language.md) for full implementation and test file listings.

---

### Transcript length guard

#### Description

The transcript cap keeps a long meeting transcript inside a character limit and names the characters that were left out.

#### Current Reality

Added by the fork feature `summary-output-language-and-length-guard`. It starts at `transcriptCap` in `meeting-summary-client.swift`.

#### Source Files

See [`summaries-and-templates/summary-transcript-cap.md`](summaries-and-templates/summary-transcript-cap.md) for full implementation and test file listings.

---

### Summary output limit

#### Description

The output token limit setting caps the tokens a summary model may write for one meeting, with No added limit as the default and no row when the backend is ChatGPT or Claude Code.

#### Current Reality

Upstream feature. It starts at `summary_output_limit` in `settings-definitions.swift`.

#### Source Files

See [`summaries-and-templates/summary-output-limit.md`](summaries-and-templates/summary-output-limit.md) for full implementation and test file listings.

---

### Meeting note templates

#### Description

A meeting template gives the summary model the sections and optional structured output skeleton with validated placeholders to follow for one meeting.

#### Current Reality

Upstream feature that the fork feature `template-transfer-and-snapshot-fallback` changed. It starts at `MeetingTemplates` in `meeting-templates.swift`, with the placeholder engine in `meeting-template-skeleton.swift`.

#### Source Files

See [`summaries-and-templates/meeting-templates.md`](summaries-and-templates/meeting-templates.md) for full implementation and test file listings.

---

### Templates manager

#### Description

The dedicated Templates page lists read-only starters and custom meeting templates and lets the user create, duplicate, edit, delete, reorder, set default, see a sample result, export and import them.

#### Current Reality

Upstream feature that the fork feature `template-transfer-and-snapshot-fallback` changed. The page starts at `TemplatesPage` in `meeting-templates-view.swift`; the old manager view stays only for the Chat skill editor sheet.

#### Source Files

See [`summaries-and-templates/templates-manager.md`](summaries-and-templates/templates-manager.md) for full implementation and test file listings.

---

### Export and import templates

#### Description

The Templates page exports custom meeting templates, including their optional output skeletons, in a versioned v2 JSON file and imports v2, legacy v1 and config-shaped files back into the list.

#### Current Reality

Added by the fork feature `template-transfer-and-snapshot-fallback`. It starts at `exportTemplates` in `meeting-template-file-operations.swift`, with the codec in `custom-meeting-template-codec.swift`.

#### Source Files

See [`summaries-and-templates/template-export-import.md`](summaries-and-templates/template-export-import.md) for full implementation and test file listings.

---

### Re-summarize a meeting

#### Description

Re-summarize sends a saved meeting through the summary backend again and replaces its generated notes.

#### Current Reality

Upstream feature that the fork feature `template-transfer-and-snapshot-fallback` changed. It starts at `resummarize` in `controller.swift`.

#### Source Files

See [`summaries-and-templates/resummarize.md`](summaries-and-templates/resummarize.md) for full implementation and test file listings.

---

### Claude Code summaries

#### Description

Claude Code summaries run the installed Claude Code command line on this Mac to write meeting notes from the transcript.

#### Current Reality

Upstream feature. It starts at `ClaudeCodeSummarizer` in `claude-code-summarizer.swift`.

#### Source Files

See [`summaries-and-templates/claude-code-backend.md`](summaries-and-templates/claude-code-backend.md) for full implementation and test file listings.

---

### Anthropic API summaries

#### Description

Anthropic API summaries send the meeting transcript to the Anthropic Messages API and save the returned notes.

#### Current Reality

Upstream feature. It starts at `AnthropicAPISettings` in `anthropic-api-settings.swift`.

#### Source Files

See [`summaries-and-templates/anthropic-api.md`](summaries-and-templates/anthropic-api.md) for full implementation and test file listings.

---

### OpenAI API summaries

#### Description

OpenAI API summaries send the meeting transcript to the OpenAI Responses API and save the returned notes.

#### Current Reality

Upstream feature. It starts at `OpenAIAPISettings` in `openai-api-settings.swift`.

#### Source Files

See [`summaries-and-templates/openai-api.md`](summaries-and-templates/openai-api.md) for full implementation and test file listings.

---

### On-device summary model

#### Description

The on-device summary model writes meeting notes with a downloaded Gemma 4 model that runs on this Mac.

#### Current Reality

Upstream feature. It starts at `gemmaChatModel` in `models.swift`.

#### Source Files

See [`summaries-and-templates/on-device-summary-model.md`](summaries-and-templates/on-device-summary-model.md) for full implementation and test file listings.

---

## 8. MEETING CHAT

### Chat about meetings

#### Description

The separate non-modal chat window and the floating Ask panel share one compact 44 point header and composer. They answer questions about saved meetings with a model that reads the conversations in the chosen scope.

#### Current Reality

Upstream feature redesigned as the shared chat surface. It starts at `MeetingChatView` in `meeting-chat-view.swift`, with the shared chrome in `chat-popover-chrome.swift` and the window in `chat-window-controller.swift`.

#### Source Files

See [`meeting-chat/meeting-chat.md`](meeting-chat/meeting-chat.md) for full implementation and test file listings.

---

### Chat scope

#### Description

The scope picker sets which saved meetings and which dates a chat conversation can search.

#### Current Reality

Upstream feature. It starts at `MeetingChatScopePicker` in `meeting-chat-scope-picker.swift`.

#### Source Files

See [`meeting-chat/chat-scope.md`](meeting-chat/chat-scope.md) for full implementation and test file listings.

---

### Chat citations

#### Description

Each chat answer keeps the meeting passages it used and the app shows the excerpt behind every numbered marker.

#### Current Reality

Upstream feature that the fork feature `speaker-identification` changed. It starts at `MeetingChatCitationView` in `meeting-chat-citation-view.swift`.

#### Source Files

See [`meeting-chat/chat-citations.md`](meeting-chat/chat-citations.md) for full implementation and test file listings.

---

### Chat attachments

#### Description

The composer attaches images, PDFs, Markdown and text files to a question and keeps each original file in place.

#### Current Reality

Upstream feature. It starts at `ChatFileReader` in `chat-file-reader.swift`.

#### Source Files

See [`meeting-chat/chat-attachments.md`](meeting-chat/chat-attachments.md) for full implementation and test file listings.

---

### Chat model choice

#### Description

The model chip opens a searchable picker grouped by provider, and the chat settings panel sets this chat's model, thinking, creativity, instructions and whether this chat may search saved meetings.

#### Current Reality

Fork-changed feature (chat-settings-and-model-selector). It starts at `ChatModelPickerSections` in `chat-model-picker.swift` and `ChatSettingsInspector` in `chat-settings-inspector.swift`. Each chat keeps its own model over a chat default, and meeting summaries keep theirs.

#### Source Files

See [`meeting-chat/chat-model-picker.md`](meeting-chat/chat-model-picker.md) for full implementation and test file listings.

---

### Chat quick actions

#### Description

The Chat composer offers prepared questions for next steps, decisions, a follow-up email and a weekly recap.

#### Current Reality

Upstream feature. It starts at `MeetingChatQuickAction` in `meeting-chat-quick-action.swift`.

#### Source Files

See [`meeting-chat/chat-quick-actions.md`](meeting-chat/chat-quick-actions.md) for full implementation and test file listings.

---

### Chat library and document tools

#### Description

The chat searches saved history and reads attached documents through registered tools.

#### Current Reality

Upstream feature that the fork feature `speaker-identification` changed. It starts at `ChatLibraryTools` in `chat-library-tools.swift`.

#### Source Files

See [`meeting-chat/chat-tools.md`](meeting-chat/chat-tools.md) for full implementation and test file listings.

---

### Export a chat answer

#### Description

A finished chat answer can be copied or saved as Markdown or PDF with its numbered sources.

#### Current Reality

Upstream feature that the fork feature `speaker-identification` changed. It starts at `MeetingChatExporter` in `meeting-chat-exporter.swift`.

#### Source Files

See [`meeting-chat/chat-export.md`](meeting-chat/chat-export.md) for full implementation and test file listings.

---

### Chat passage retrieval

#### Description

Meeting chat picks short passages from the meetings in scope and sends them to the model as evidence.

#### Current Reality

Upstream feature that the fork feature `meeting-chat-excerpt-cap-and-stop-words` changed. It starts at `MeetingChatRetrieval` in `meeting-chat-retrieval.swift`.

#### Source Files

See [`meeting-chat/chat-retrieval.md`](meeting-chat/chat-retrieval.md) for full implementation and test file listings.

---

### Chat sessions

#### Description

Meeting chat keeps each conversation as a session that can be reopened, renamed or deleted.

#### Current Reality

Upstream feature. It starts at `MeetingChatStore` in `meeting-chat-store.swift`.

#### Source Files

See [`meeting-chat/chat-sessions.md`](meeting-chat/chat-sessions.md) for full implementation and test file listings.

---

### Chat skills

#### Description

The book icon in the Chat header opens a searchable skills menu grouped by source with a line per skill, and Manage skills shows, hides, reorders, previews, duplicates, edits and deletes them.

#### Current Reality

Added by the fork feature `chat-skills-menu`. It starts at `ChatSkillsMenu` in `chat-skills-menu.swift` and `ChatSkillsManagerView` in `chat-skills-manager-view.swift`. The menu is the app's Menu panel with its filter field, and hiding a skill tidies the menu without taking it from Chat.

#### Source Files

See [`meeting-chat/chat-skills.md`](meeting-chat/chat-skills.md) for full implementation and test file listings.

---

## 9. DICTIONARY

### Dictionary in meeting transcripts

#### Description

Skilled Transcriber applies the personal dictionary to meeting transcripts, imported recordings and live captions.

#### Current Reality

Added by the fork feature `meeting-custom-words`. It starts at `MeetingVocabulary` in `meeting-vocabulary.swift`.

#### Source Files

See [`dictionary/meeting-custom-words.md`](dictionary/meeting-custom-words.md) for full implementation and test file listings.

---

### Vocabulary prompt for meeting models

#### Description

A Whisper meeting model receives dictionary terms as prompt tokens for the audio it transcribes.

#### Current Reality

Added by the fork feature `meeting-custom-words`. It starts at `WhisperKitTranscriber` in `whisper-cpp-backend.swift`.

#### Source Files

See [`dictionary/whisper-meeting-vocabulary.md`](dictionary/whisper-meeting-vocabulary.md) for full implementation and test file listings.

---

### Dictionary screen

#### Description

The Dictionary destination shows saved words as an editable table and lets a person add, edit in place, tag, sort, filter and delete them.

#### Current Reality

Upstream feature that the fork feature `dictionary-sort-filter-tags` changed. It starts at `DictionaryView` in `dictionary-view.swift`.

#### Source Files

See [`dictionary/dictionary-screen.md`](dictionary/dictionary-screen.md) for full implementation and test file listings.

---

### Custom word matching

#### Description

The matcher replaces near-miss transcriptions with the saved spelling when the score reaches the threshold on the entry.

#### Current Reality

Upstream feature that the fork feature `meeting-custom-words` changed. It starts at `CustomWordMatcher` in `custom-word-matcher.swift`.

#### Source Files

See [`dictionary/word-matching.md`](dictionary/word-matching.md) for full implementation and test file listings.

---

### Matching threshold

#### Description

One similarity range sets how close a transcribed word must be to a saved word before the dictionary replaces it.

#### Current Reality

Upstream feature that the fork feature `dictionary-threshold-and-import-diagnostics` changed. It starts at `thresholdRange` in `custom-word-matcher.swift`.

#### Source Files

See [`dictionary/matching-threshold.md`](dictionary/matching-threshold.md) for full implementation and test file listings.

---

### Word replacements

#### Description

A dictionary entry holds the word to match and the text that should replace it.

#### Current Reality

Upstream feature that the fork feature `dictionary-threshold-and-import-diagnostics` changed. It starts at `CustomWord` in `custom-word-matcher.swift`.

#### Source Files

See [`dictionary/replacements.md`](dictionary/replacements.md) for full implementation and test file listings.

---

### Import and export the dictionary

#### Description

The Dictionary screen imports custom words from a JSON file and exports them back to a portable JSON file.

#### Current Reality

Upstream feature that the fork feature `dictionary-threshold-and-import-diagnostics` changed. It starts at `DictionaryFileOperation` in `dictionary-file-operations.swift`.

#### Source Files

See [`dictionary/dictionary-import-export.md`](dictionary/dictionary-import-export.md) for full implementation and test file listings.

---

### Word suggestions from corrections

#### Description

After a dictation the app reads focused app text and offers to add a noticed correction to the dictionary.

#### Current Reality

Upstream feature that the fork feature `dictionary-sort-filter-tags` changed. It starts at `DictionarySuggestionPromptController` in `dictionary-suggestion-prompt-controller.swift`.

#### Source Files

See [`dictionary/dictionary-suggestions.md`](dictionary/dictionary-suggestions.md) for full implementation and test file listings.

---

### Dictionary search, sort and filters

#### Description

The Dictionary screen narrows the word table with search text, replacement, threshold and tag, then sorts it by any column.

#### Current Reality

Added by the fork feature `dictionary-sort-filter-tags`. It starts at `DictionaryQuery` in `dictionary-browser.swift`.

#### Source Files

See [`dictionary/dictionary-search-sort.md`](dictionary/dictionary-search-sort.md) for full implementation and test file listings.

---

### Dictionary tags

#### Description

Tags group dictionary words, appear in each word's Tags cell and filter the word table.

#### Current Reality

Added by the fork feature `dictionary-sort-filter-tags`. It starts at `DictionaryTagsCell` in `dictionary-view.swift`.

#### Source Files

See [`dictionary/dictionary-tags.md`](dictionary/dictionary-tags.md) for full implementation and test file listings.

---

### Dictionary bulk actions

#### Description

The Dictionary screen selects many words, adds a tag to them or deletes them in one step.

#### Current Reality

Added by the fork feature `dictionary-sort-filter-tags`. It starts at `DictionaryEdits` in `dictionary-browser.swift`.

#### Source Files

See [`dictionary/dictionary-bulk-actions.md`](dictionary/dictionary-bulk-actions.md) for full implementation and test file listings.

---

## 10. TRANSCRIPT CLEANUP

### AI transcript cleanup

#### Description

The app sends a dictated transcript to a language model and inserts the cleaned reply in place of the raw words.

#### Current Reality

Upstream feature. It starts at `TranscriptCleanupClient` in `transcript-cleanup-client.swift`.

#### Source Files

See [`transcript-cleanup/transcript-cleanup.md`](transcript-cleanup/transcript-cleanup.md) for full implementation and test file listings.

---

### Filler word removal

#### Description

The app drops spoken fillers such as uh and um from dictation text and from meeting transcripts.

#### Current Reality

Upstream feature. It starts at `FillerWordFilter` in `filler-word-filter.swift`.

#### Source Files

See [`transcript-cleanup/filler-words.md`](transcript-cleanup/filler-words.md) for full implementation and test file listings.

---

### Cleanup prompts manager

#### Description

Users write the cleanup instructions as named presets and choose which preset the cleanup model receives.

#### Current Reality

Upstream feature. It starts at `TranscriptCleanupPromptsManagerView` in `transcript-cleanup-prompts-manager-view.swift`.

#### Source Files

See [`transcript-cleanup/cleanup-prompts.md`](transcript-cleanup/cleanup-prompts.md) for full implementation and test file listings.

---

### Cleanup model source

#### Description

The app reads the newest on-device cleanup model builds from a signed catalog and keeps the last verified release set, initially the bundled builds, when that catalog cannot be verified.

#### Current Reality

Upstream feature. It starts at `CleanupModelCatalog` in `cleanup-model-catalog.swift`.

#### Source Files

See [`transcript-cleanup/cleanup-source.md`](transcript-cleanup/cleanup-source.md) for full implementation and test file listings.

---

### On-device cleanup model

#### Description

An on-device cleanup model is a pinned set of files that the app checks by size and SHA-256 before it loads the weights.

#### Current Reality

Upstream feature. It starts at `ManagedCleanupModel` in `managed-cleanup-model.swift`.

#### Source Files

See [`transcript-cleanup/on-device-cleanup-model.md`](transcript-cleanup/on-device-cleanup-model.md) for full implementation and test file listings.

---

### Cleanup thinking level

#### Description

The user picks how much reasoning the hosted cleanup model spends before it returns the cleaned text.

#### Current Reality

Upstream feature. It starts at `transcriptCleanupReasoningEffort` in `models.swift`.

#### Source Files

See [`transcript-cleanup/cleanup-thinking.md`](transcript-cleanup/cleanup-thinking.md) for full implementation and test file listings.

---

### Per-app dictation formatting

#### Description

Dictated text takes the capitalization and the final period of the saved rule for the app that receives it.

#### Current Reality

Upstream feature. It starts at `DictationAppFormatting` in `dictation-app-formatting.swift`.

#### Source Files

See [`transcript-cleanup/app-formatting.md`](transcript-cleanup/app-formatting.md) for full implementation and test file listings.

---

### Formatting by app settings

#### Description

The App formatting settings section lets a user add an app, pick a template and set capitalization and the final period for that app.

#### Current Reality

Upstream feature. It starts at `DictationFormattingSettingsView` in `dictation-formatting-settings-view.swift`.

#### Source Files

See [`transcript-cleanup/app-formatting-settings.md`](transcript-cleanup/app-formatting-settings.md) for full implementation and test file listings.

---

## 11. SEARCH AND INSIGHTS

### Global search panel

#### Description

The global search panel searches dictations, meetings, commands, Quill, Cotypist and chats from one field.

#### Current Reality

Upstream feature that the fork features `global-search-terms-and-cli-search` and `raycast-layout-search-sidebar` changed. It starts at `GlobalSearchPanel` in `global-search-panel.swift`, and the scope menu, rows and actions start at `GlobalSearchScope` in `global-search-layout.swift`.

#### Source Files

See [`search-and-insights/global-search.md`](search-and-insights/global-search.md) for full implementation and test file listings.

---

### Search results view

#### Description

The search results view shows dictation and meeting matches in two tabs and opens a meeting from its row.

#### Current Reality

Unreachable upstream code. SearchResultsView remains in search-results-view.swift, but no app code instantiates it and performSearch(query:) has no callers; the dashboard routes search to GlobalSearchOverlay.

#### Source Files

See [`search-and-insights/search-results.md`](search-and-insights/search-results.md) for full implementation and test file listings.

---

### Insights

#### Description

The Insights screen shows period and lifetime dictation totals, a daily activity bar chart, a numbered dictation streaks calendar, app, speech model and meeting type breakdowns, typing suggestion figures, separate word chips, a first-dictation state and a local Save image PNG. Every card can be dragged, hidden and restored on the page, with the order kept between launches.

#### Current Reality

Upstream feature that the fork feature `insights-editable-cards` changed. It starts at `InsightsView` in `insights-view.swift`, with the order and store in `insights-layout.swift` and the controls in `insights-card-editing.swift`.

#### Source Files

See [`search-and-insights/insights.md`](search-and-insights/insights.md) for full implementation and test file listings.

---

### Share insights

#### Description

Save image renders the current insights snapshot as a fixed-size local aggregate PNG of totals, streaks and aggregate breakdowns, with anonymous meeting type ranks and no transcript, person name, template name, meeting title or email address.

#### Current Reality

Upstream feature. It starts at `InsightsShareRenderer` in `insights-share-view.swift`.

#### Source Files

See [`search-and-insights/insights-share.md`](search-and-insights/insights-share.md) for full implementation and test file listings.

---

### Word analytics

#### Description

Local word counts keep the dictated word total and its Insights breakdown on this Mac. Skilled Transcriber sends no network analytics.

#### Current Reality

Upstream feature. It starts at `DictationWordAnalytics` in `dictation-word-analytics.swift`.

#### Source Files

See [`search-and-insights/word-analytics.md`](search-and-insights/word-analytics.md) for full implementation and test file listings.

---

### Insights word analysis

#### Description

The insights word analyzer counts word frequencies in dictations and meeting transcripts and drops stop words for the detected language.

#### Current Reality

Upstream feature that the fork feature `meeting-chat-excerpt-cap-and-stop-words` changed. It starts at `InsightsWordAnalyzer` in `insights-word-analyzer.swift`.

#### Source Files

See [`search-and-insights/insights-word-analysis.md`](search-and-insights/insights-word-analysis.md) for full implementation and test file listings.

---

### Achievements

#### Description

Achievements turn library milestones into tiered badges on eight tracks, celebrate one newly reached tier in a card and list every track in the Achievements section of Insights.

#### Current Reality

Fork-changed feature that replaces the contribution milestone prompt. It starts at `AchievementTrack` in `achievements.swift`.

#### Source Files

See [`search-and-insights/contribution-milestone.md`](search-and-insights/contribution-milestone.md) for full implementation and test file listings.

---

## 13. TYPING SUGGESTIONS

### Inline typing suggestions

#### Description

While you type in any app, Cotypist shows the next words after the caret as ghost text that a Tab press inserts.

#### Current Reality

Upstream feature. It starts at `CotypistService` in `cotypist-service.swift`.

#### Source Files

See [`typing-suggestions/cotypist-suggestions.md`](typing-suggestions/cotypist-suggestions.md) for full implementation and test file listings.

---

### Suggestion model

#### Description

Cotypist runs a local base model on this Mac to continue the text before the caret, with a prompt cache that survives between keystrokes.

#### Current Reality

Upstream feature. It starts at `CotypistEngine` in `cotypist-engine.swift`.

#### Source Files

See [`typing-suggestions/cotypist-engine.md`](typing-suggestions/cotypist-engine.md) for full implementation and test file listings.

---

### Add the Cotypist input source

#### Description

Turning Cotypist on selects its input source and downloads the model when it is missing, with a floating guide in System Settings until the source has been added.

#### Current Reality

Upstream feature. It starts at `CotypistSetup` in `cotypist-setup.swift`.

#### Source Files

See [`typing-suggestions/cotypist-setup.md`](typing-suggestions/cotypist-setup.md) for full implementation and test file listings.

---

### Keep suggestions quiet in apps

#### Description

Cotypist keeps quiet in the applications the user adds to a list, where each app is its own saved setting.

#### Current Reality

Upstream feature. It starts at `CotypistQuietApps` in `cotypist-quiet-apps.swift`.

#### Source Files

See [`typing-suggestions/cotypist-quiet-apps.md`](typing-suggestions/cotypist-quiet-apps.md) for full implementation and test file listings.

---

### Suggestion length and frequency

#### Description

The suggestion length and frequency settings set how many words Cotypist shows and how sure the model must be before it shows anything.

#### Current Reality

Upstream feature. It starts at `CotypistShaper` in `cotypist-shaper.swift`.

#### Source Files

See [`typing-suggestions/cotypist-shaping.md`](typing-suggestions/cotypist-shaping.md) for full implementation and test file listings.

---

## 14. COMPUTER USE

### Computer use agent

#### Description

The computer use agent observes the active screen and runs one tool action at a time until a spoken task is done or stopped.

#### Current Reality

Upstream feature. It starts at `ComputerUsePlannerRuntime` in `computer-use-planner-runtime.swift`.

#### Source Files

See [`computer-use/computer-use-agent.md`](computer-use/computer-use-agent.md) for full implementation and test file listings.

---

### Computer use actions

#### Description

The computer use actions are the screen reads, clicks, typing, key presses, scrolling, dragging and browser calls that Skilled Transcriber can run on the Mac.

#### Current Reality

Upstream feature. It starts at `ComputerUseToolRegistry` in `computer-use-tool-registry.swift`.

#### Source Files

See [`computer-use/computer-use-tools.md`](computer-use/computer-use-tools.md) for full implementation and test file listings.

---

### Cursor overlay

#### Description

The cursor overlay holds the shared marker for a computer use action and lets the floating indicator decide when to show it.

#### Current Reality

Upstream feature. It starts at `ComputerUseCursorOverlay` in `computer-use-cursor-overlay.swift`.

#### Source Files

See [`computer-use/computer-use-cursor.md`](computer-use/computer-use-cursor.md) for full implementation and test file listings.

---

### Questions during a run

#### Description

Questions during a run ask the user to pick or type a missing choice before the spoken command continues.

#### Current Reality

Upstream feature. It starts at `ComputerUseQuestionPresenter` in `computer-use-question.swift`.

#### Source Files

See [`computer-use/computer-use-questions.md`](computer-use/computer-use-questions.md) for full implementation and test file listings.

---

### Computer use settings

#### Description

The Computer Use settings choose the planner, the Planner provider row and model, the thinking effort and the execution timeout.

#### Current Reality

Upstream feature. It starts at `ComputerUseSettings` in `computer-use-settings.swift`.

#### Source Files

See [`computer-use/computer-use-settings.md`](computer-use/computer-use-settings.md) for full implementation and test file listings.

---

### On-device planner

#### Description

The on-device planner chooses each computer use step with a local Gemma model instead of a hosted model.

#### Current Reality

Upstream feature. It starts at `ComputerUseLocalPlanner` in `computer-use-local-planner.swift`.

#### Source Files

See [`computer-use/computer-use-local-planner.md`](computer-use/computer-use-local-planner.md) for full implementation and test file listings.

---

### Quill rewrites selected text

#### Description

Quill turns a spoken instruction into one replacement for the highlighted text or one insertion at the cursor.

#### Current Reality

Upstream feature. It starts at `QuilTransformationPrompt` in `quil-transformation.swift`.

#### Source Files

See [`computer-use/quill-rewrite.md`](computer-use/quill-rewrite.md) for full implementation and test file listings.

---

### Quill assistant window

#### Description

The Quill assistant window shows the answer below the notch with the spoken question, a Copy button and a Follow up button.

#### Current Reality

Upstream feature. It starts at `QuillAssistantView` in `design-system/organisms/quill-answer-panel.swift`.

#### Source Files

See [`computer-use/quill-assistant.md`](computer-use/quill-assistant.md) for full implementation and test file listings.

---

### Quill instruction preview

#### Description

The Quill instruction preview shows the transcribed instruction below the notch while the edit is still running.

#### Current Reality

Upstream feature. It starts at `QuilInstructionPreview` in `quil-instruction-preview.swift`.

#### Source Files

See [`computer-use/quill-instruction-preview.md`](computer-use/quill-instruction-preview.md) for full implementation and test file listings.

---

### Browser automation

#### Description

Browser automation lists and drives Google Chrome tabs for a computer use run through AppleScript.

#### Current Reality

Upstream feature. It starts at `ComputerUseBrowserAutomation` in `computer-use-browser-automation.swift`.

#### Source Files

See [`computer-use/computer-use-browser.md`](computer-use/computer-use-browser.md) for full implementation and test file listings.

---

## 15. EXPORT AND HOOKS

### Export a meeting

#### Description

The Export menu on a meeting writes its notes, transcript or full record to a Markdown or PDF file.

#### Current Reality

Upstream feature that the fork feature `speaker-identification` changed. It starts at `MeetingExporter` in `meeting-exporter.swift`.

#### Source Files

See [`export-and-hooks/meeting-export.md`](export-and-hooks/meeting-export.md) for full implementation and test file listings.

---

### Automatic Markdown export

#### Description

Automatic export writes a finished meeting to a folder the user chooses, as Markdown, PDF or both.

#### Current Reality

Upstream feature that the fork feature `auto-export-overwrite-and-log-rotation` changed. It starts at `MeetingMarkdownAutoExporter` in `meeting-markdown-auto-exporter.swift`.

#### Source Files

See [`export-and-hooks/auto-export.md`](export-and-hooks/auto-export.md) for full implementation and test file listings.

---

### Post-meeting hook

#### Description

The post-meeting hook runs an executable the user chooses after each completed meeting and records the run in a log.

#### Current Reality

Upstream feature that the fork feature `harden-meeting-hook-runner` changed. It starts at `MeetingHookRunner` in `meeting-hook-runner.swift`.

#### Source Files

See [`export-and-hooks/meeting-hook.md`](export-and-hooks/meeting-hook.md) for full implementation and test file listings.

---

### Import from Granola

#### Description

Granola import reads a Granola CSV or ZIP export and adds each document as a meeting with its summary, notes and transcript.

#### Current Reality

Upstream feature. It starts at `GranolaImportView` in `granola-import-view.swift`.

#### Source Files

See [`export-and-hooks/granola-import.md`](export-and-hooks/granola-import.md) for full implementation and test file listings.

---

### iCloud sync

#### Description

The Settings iCloud sync section shows private-text-sync state. This local-only build has no iCloud container, so sync stays off and no text leaves the Mac through iCloud sync.

#### Current Reality

Upstream feature that the fork feature `local-build-settings` changed. It starts at `TranscriberICloudSyncEngine` in `icloud-sync-engine.swift`.

#### Source Files

See [`export-and-hooks/icloud-sync.md`](export-and-hooks/icloud-sync.md) for full implementation and test file listings.

---

### Sync with iPhone or iPad

#### Description

The setup sheet shows a QR code and a copyable link for iPhone or iPad, but this local-only build cannot start discovery or pair a device.

#### Current Reality

Upstream feature. It starts at `ICloudSyncFlowPolicy` in `iphone-bridge-card.swift`.

#### Source Files

See [`export-and-hooks/iphone-bridge.md`](export-and-hooks/iphone-bridge.md) for full implementation and test file listings.

---

### Record origin badge

#### Description

The record origin badge marks a dictation or meeting that came from an iPhone, an iPad or a Granola import.

#### Current Reality

Upstream feature. It starts at `SyncOriginDisplay` in `sync-origin-display.swift`.

#### Source Files

See [`export-and-hooks/sync-origin.md`](export-and-hooks/sync-origin.md) for full implementation and test file listings.

---

## 16. COMMAND LINE

### Show the command spec

#### Description

The spec command prints every transcriber-cli command with its usage line, summary and examples as JSON.

#### Current Reality

Upstream feature that the fork feature `global-search-terms-and-cli-search` changed. It starts at `SpecCommand` in `cli.swift`.

#### Source Files

See [`command-line/spec.md`](command-line/spec.md) for full implementation and test file listings.

---

### Show resolved paths

#### Description

The info command reports the support folder and the database file that transcriber-cli resolved, with the bundle and executable paths it found.

#### Current Reality

Upstream feature. It starts at `InfoCommand` in `cli.swift`.

#### Source Files

See [`command-line/info.md`](command-line/info.md) for full implementation and test file listings.

---

### Read model terms

#### Description

The model-terms command prints the MedASR terms and the prohibited use policy and records acceptance on this Mac only when the caller passes the accept flag.

#### Current Reality

Upstream feature. It starts at `ModelTermsCommand` in `model-terms-command.swift`.

#### Source Files

See [`command-line/model-terms.md`](command-line/model-terms.md) for full implementation and test file listings.

---

### Transcribe an audio file

#### Description

The transcribe command turns a local audio file into text with a local model, or with Mistral when you ask for it, and prints text, Markdown or JSON.

#### Current Reality

Upstream feature. It starts at `TranscribeCommand` in `transcribe-command.swift`.

#### Source Files

See [`command-line/transcribe.md`](command-line/transcribe.md) for full implementation and test file listings.

---

### List meetings

#### Description

The meetings list command prints recent meetings with the id, title, start time, duration, word count, folder, status and applied template.

#### Current Reality

Upstream feature. It starts at `MeetingsListCommand` in `cli.swift`.

#### Source Files

See [`command-line/meetings-list.md`](command-line/meetings-list.md) for full implementation and test file listings.

---

### Get a meeting

#### Description

The meetings get command returns one stored meeting as JSON, with the raw transcript, the formatted notes and the audio and recording paths.

#### Current Reality

Upstream feature that the fork feature `speaker-identification` changed. It starts at `MeetingsGetCommand` in `cli.swift`.

#### Source Files

See [`command-line/meetings-get.md`](command-line/meetings-get.md) for full implementation and test file listings.

---

### Search meetings

#### Description

The meetings search command finds stored meetings that hold every word of a query and prints the id, title, start time and an excerpt.

#### Current Reality

Added by the fork feature `global-search-terms-and-cli-search`. It starts at `MeetingsSearchCommand` in `cli.swift`.

#### Source Files

See [`command-line/meetings-search.md`](command-line/meetings-search.md) for full implementation and test file listings.

---

### Update meeting notes

#### Description

The meetings update-notes command replaces the stored notes of one meeting with text supplied on standard input or in a file.

#### Current Reality

Upstream feature that the fork feature `speaker-identification` changed. It starts at `MeetingsUpdateNotesCommand` in `cli.swift`.

#### Source Files

See [`command-line/meetings-update-notes.md`](command-line/meetings-update-notes.md) for full implementation and test file listings.

---

### List people for speaker naming

#### Description

The speakers people command lists the people of the meeting library with their person id, their display name and the count of their confirmed voice samples.

#### Current Reality

Added by the fork feature `cli-speaker-assignment`. It starts at `SpeakersPeopleCommand` in `speakers-command.swift`.

#### Source Files

See [`command-line/speakers-people.md`](command-line/speakers-people.md) for full implementation and test file listings.

---

### Show the speakers of a meeting

#### Description

The speakers show command lists the speaker labels of one meeting with the applied name, the suggestions and how sure each one is, and the people ruled out.

#### Current Reality

Added by the fork feature `cli-speaker-assignment`. It starts at `SpeakersShowCommand` in `speakers-command.swift`.

#### Source Files

See [`command-line/speakers-show.md`](command-line/speakers-show.md) for full implementation and test file listings.

---

### Name a speaker label

#### Description

The speakers assign command names a speaker label of one meeting that has no name yet, locks it and makes its voice teaching evidence, as the label menu of the app does. With --create it first adds a person for a name nobody has.

#### Current Reality

Added by the fork feature `cli-speaker-assignment`. It starts at `SpeakersAssignCommand` in `speakers-command.swift`.

#### Source Files

See [`command-line/speakers-assign.md`](command-line/speakers-assign.md) for full implementation and test file listings.

---

### Rename a speaker label

#### Description

The speakers rename command moves a speaker label of one meeting that already holds a name to another person, with the same lock and teaching rules as a first name. --create adds a person for a name nobody has, and --remove-person deletes the person the label leaves when nothing else uses them.

#### Current Reality

Added by the fork feature `cli-speaker-assignment`. It starts at `SpeakersRenameCommand` in `speakers-command.swift`.

#### Source Files

See [`command-line/speakers-rename.md`](command-line/speakers-rename.md) for full implementation and test file listings.

---

### Clear a speaker name

#### Description

The speakers clear command removes the name from a speaker label of one meeting, and the label's voice print stops teaching. It is the printed undo of an assign on a label that held nothing else, and with --remove-person the undo of an assign --create.

#### Current Reality

Added by the fork feature `cli-speaker-assignment`. It starts at `SpeakersClearCommand` in `speakers-command.swift`.

#### Source Files

See [`command-line/speakers-clear.md`](command-line/speakers-clear.md) for full implementation and test file listings.

---

### Accept a speaker suggestion

#### Description

The speakers accept command turns the name suggestion on one speaker label into a locked user name and keeps the review batch of that suggestion.

#### Current Reality

Added by the fork feature `cli-speaker-assignment`. It starts at `SpeakersAcceptCommand` in `speakers-command.swift`.

#### Source Files

See [`command-line/speakers-accept.md`](command-line/speakers-accept.md) for full implementation and test file listings.

---

### Reject a speaker suggestion

#### Description

The speakers reject command records that a speaker label of one meeting is not a given person, removes that person's suggestion or name from the label and stops the matcher proposing them there.

#### Current Reality

Added by the fork feature `cli-speaker-assignment`. It starts at `SpeakersRejectCommand` in `speakers-command.swift`.

#### Source Files

See [`command-line/speakers-reject.md`](command-line/speakers-reject.md) for full implementation and test file listings.

---

### Remove an unused person

#### Description

The speakers remove-person command deletes a person nothing in the library refers to, given by id or exact name. When anything still refers to them it refuses, writes nothing and lists what does by kind, count and meeting.

#### Current Reality

Added by the fork feature `cli-speaker-assignment`. It starts at `SpeakersRemovePersonCommand` in `speakers-command.swift`.

#### Source Files

See [`command-line/speakers-remove-person.md`](command-line/speakers-remove-person.md) for full implementation and test file listings.

---

### Run the older meetings speaker review

#### Description

The speakers review run command listens again to the kept recordings of older meetings and stores name suggestions from stored voices as one review batch. It names nothing.

#### Current Reality

Added by the fork feature `cli-speaker-assignment`. It starts at `SpeakersReviewRunCommand` in `speakers-review-command.swift`.

#### Source Files

See [`command-line/speakers-review-run.md`](command-line/speakers-review-run.md) for full implementation and test file listings.

---

### List speaker review batches

#### Description

The speakers review list command lists the review batches of the library, newest first, with their start time, meetings and counts.

#### Current Reality

Added by the fork feature `cli-speaker-assignment`. It starts at `SpeakersReviewListCommand` in `speakers-review-command.swift`.

#### Source Files

See [`command-line/speakers-review-list.md`](command-line/speakers-review-list.md) for full implementation and test file listings.

---

### Show a speaker review batch

#### Description

The speakers review show command lists the name rows of one review batch with the meeting, the label, the person, the state and how sure each suggestion is.

#### Current Reality

Added by the fork feature `cli-speaker-assignment`. It starts at `SpeakersReviewShowCommand` in `speakers-review-command.swift`.

#### Source Files

See [`command-line/speakers-review-show.md`](command-line/speakers-review-show.md) for full implementation and test file listings.

---

### Accept a speaker review batch

#### Description

The speakers review accept command accepts every suggestion of one review batch that nobody decided yet, one by one, as Accept all on the review sheet of the app does.

#### Current Reality

Added by the fork feature `cli-speaker-assignment`. It starts at `SpeakersReviewAcceptCommand` in `speakers-review-command.swift`.

#### Source Files

See [`command-line/speakers-review-accept.md`](command-line/speakers-review-accept.md) for full implementation and test file listings.

---

### Reject a speaker review batch

#### Description

The speakers review reject command rejects every suggestion of one review batch that nobody decided yet, so the matcher stops proposing those people on those labels.

#### Current Reality

Added by the fork feature `cli-speaker-assignment`. It starts at `SpeakersReviewRejectCommand` in `speakers-review-command.swift`.

#### Source Files

See [`command-line/speakers-review-reject.md`](command-line/speakers-review-reject.md) for full implementation and test file listings.

---

### Undo a speaker review batch

#### Description

The speakers review undo command removes one review batch: its voice prints, the names it suggested or applied and the rejections made on its labels since it began.

#### Current Reality

Added by the fork feature `cli-speaker-assignment`. It starts at `SpeakersReviewUndoCommand` in `speakers-review-command.swift`.

#### Source Files

See [`command-line/speakers-review-undo.md`](command-line/speakers-review-undo.md) for full implementation and test file listings.

---

### List the dictionary words

#### Description

The dictionary list command lists the words of the Skilled Transcriber dictionary with the Dictionary screen's search, filters and sort, the shown and total counts and the tag counts.

#### Current Reality

Added by the fork feature `cli-dictionary`. It starts at `DictionaryListCommand` in `dictionary-command.swift`.

#### Source Files

See [`command-line/dictionary-list.md`](command-line/dictionary-list.md) for full implementation and test file listings.

---

### Show a dictionary word

#### Description

The dictionary show command prints one word of the Skilled Transcriber dictionary, found by its id or by its text.

#### Current Reality

Added by the fork feature `cli-dictionary`. It starts at `DictionaryShowCommand` in `dictionary-command.swift`.

#### Source Files

See [`command-line/dictionary-show.md`](command-line/dictionary-show.md) for full implementation and test file listings.

---

### Add dictionary words

#### Description

The dictionary add command adds one or more words to the dictionary in config.json, safe while Skilled Transcriber runs, with a dated backup and a check that the words stayed.

#### Current Reality

Added by the fork feature `cli-dictionary`. It starts at `DictionaryAddCommand` in `dictionary-command.swift`.

#### Source Files

See [`command-line/dictionary-add.md`](command-line/dictionary-add.md) for full implementation and test file listings.

---

### Edit dictionary words

#### Description

The dictionary edit command changes the replacement, threshold, tags or text of one or more dictionary words in config.json and keeps their ids and added dates.

#### Current Reality

Added by the fork feature `cli-dictionary`. It starts at `DictionaryEditCommand` in `dictionary-command.swift`.

#### Source Files

See [`command-line/dictionary-edit.md`](command-line/dictionary-edit.md) for full implementation and test file listings.

---

### Remove dictionary words

#### Description

The dictionary remove command removes one or more words, found by id or text, from the dictionary in config.json.

#### Current Reality

Added by the fork feature `cli-dictionary`. It starts at `DictionaryRemoveCommand` in `dictionary-command.swift`.

#### Source Files

See [`command-line/dictionary-remove.md`](command-line/dictionary-remove.md) for full implementation and test file listings.

---

### Import a dictionary file

#### Description

The dictionary import command merges a portable dictionary file or a Skilled Transcriber config.json into the dictionary in config.json, as the Dictionary screen's import does, and counts what it added, updated, skipped and adjusted.

#### Current Reality

Added by the fork feature `cli-dictionary`. It starts at `DictionaryImportCommand` in `dictionary-command.swift`.

#### Source Files

See [`command-line/dictionary-import.md`](command-line/dictionary-import.md) for full implementation and test file listings.

---

### Export the dictionary

#### Description

The dictionary export command writes the dictionary as the Dictionary screen's portable JSON file to a new path, or returns its words, and never changes config.json.

#### Current Reality

Added by the fork feature `cli-dictionary`. It starts at `DictionaryExportCommand` in `dictionary-command.swift`.

#### Source Files

See [`command-line/dictionary-export.md`](command-line/dictionary-export.md) for full implementation and test file listings.

---

### Try the dictionary on a text

#### Description

The dictionary apply command runs the dictionary over a text or a meeting transcript, line by line as the app does, and lists each replacement. It saves nothing.

#### Current Reality

Added by the fork feature `cli-dictionary`. It starts at `DictionaryApplyCommand` in `dictionary-command.swift`.

#### Source Files

See [`command-line/dictionary-apply.md`](command-line/dictionary-apply.md) for full implementation and test file listings.

---

### Manage meeting folders from the command line

#### Description

The folders commands list, create, rename, move, reorder and delete meeting folders and file meetings, with dry runs, private backups, a confirmed delete and an open-app relay.

#### Current Reality

Added by the fork feature `cli-meeting-folders`. It starts at `FoldersCommand` in `folders-command.swift`. Every write takes `--dry-run` and answers with `before` and `after`. Folder backups carry no meeting titles. Reorder changes only `folder_order` and retries one overwritten write. Delete without `--confirm` lists what moves and writes nothing. The open app reads folders, meetings and the new order without saving its older order.

#### Source Files

See [`command-line/folders.md`](command-line/folders.md) for full implementation and test file listings.

---

### List dictations

#### Description

The dictations list command returns recent dictations as JSON rows with their ID, timestamp, duration, word count and app context.

#### Current Reality

Upstream feature. It starts at `DictationsListCommand` in `cli.swift`.

#### Source Files

See [`command-line/dictations-list.md`](command-line/dictations-list.md) for full implementation and test file listings.

---

### Get a dictation

#### Description

The dictations get command returns one dictation record, including its raw text, by ID.

#### Current Reality

Upstream feature. It starts at `DictationsGetCommand` in `cli.swift`.

#### Source Files

See [`command-line/dictations-get.md`](command-line/dictations-get.md) for full implementation and test file listings.

---

### Sample history

#### Description

The history sample command returns bounded samples of the selected saved sources for a fixed interval.

#### Current Reality

Upstream feature. It starts at `HistorySample` in `history-command.swift`.

#### Source Files

See [`command-line/history-sample.md`](command-line/history-sample.md) for full implementation and test file listings.

---

### Read a history record

#### Description

The history read command returns one current text record from a selected history source together with the revision that identifies it.

#### Current Reality

Upstream feature. It starts at `HistoryRead` in `history-command.swift`.

#### Source Files

See [`command-line/history-read.md`](command-line/history-read.md) for full implementation and test file listings.

---

### List skills

#### Description

The skills list command prints the built-in history tasks and the meeting templates that a caller can run over local history.

#### Current Reality

Upstream feature. It starts at `SkillsList` in `history-command.swift`.

#### Source Files

See [`command-line/skills-list.md`](command-line/skills-list.md) for full implementation and test file listings.

---

### Get a skill

#### Description

The skills get command prints the instructions of one history skill or one meeting template.

#### Current Reality

Upstream feature. It starts at `SkillsGet` in `history-command.swift`.

#### Source Files

See [`command-line/skills-get.md`](command-line/skills-get.md) for full implementation and test file listings.

---

### Inspect and drive the running window

#### Description

The ui commands have the running Skilled Transcriber draw its own window into a PNG, print its accessibility tree and focus, press keys, click and open a sidebar destination, for an agent that checks the real app. Off unless UI inspection is on.

#### Current Reality

Added by the fork feature `cli-ui-inspection`. It starts at `UICommand` in `ui-command.swift`.

#### Source Files

See [`command-line/ui-inspection.md`](command-line/ui-inspection.md) for full implementation and test file listings.

---

## 17. APP SHELL

### Menu bar menu

#### Description

The menu bar menu opens the dashboard, controls meeting recording, switches models and reaches settings and updates.

#### Current Reality

Upstream feature. It starts at `StatusBarController` in `status-bar-controller.swift`.

#### Source Files

See [`app-shell/menu-bar-menu.md`](app-shell/menu-bar-menu.md) for full implementation and test file listings.

---

### Menu bar icon

#### Description

A setting chooses the symbol that the app draws in the menu bar and in the idle floating indicator.

#### Current Reality

Upstream feature. It starts at `MenuBarIconRenderer` in `menu-bar-icon-renderer.swift`.

#### Source Files

See [`app-shell/menu-bar-icon.md`](app-shell/menu-bar-icon.md) for full implementation and test file listings.

---

### Dashboard window

#### Description

The dashboard window holds every Skilled Transcriber screen in one resizable window and brings the app forward when it opens.

#### Current Reality

Upstream feature that the fork feature `dark-only-raycast` changed. It starts at `RecentHistoryWindowController` in `recent-history-window-controller.swift`.

#### Source Files

See [`app-shell/dashboard-window.md`](app-shell/dashboard-window.md) for full implementation and test file listings.

---

### Sidebar navigation

#### Description

The sidebar lists the app screens and the meeting folders and changes the screen when a person selects a row.

#### Current Reality

Upstream feature that the fork features `people-page` and `raycast-layout-search-sidebar` changed. It starts at `SidebarView` in `sidebar-view.swift`, and the sections, keys and row accessories start at `SidebarSection` in `sidebar-order.swift`.

#### Source Files

See [`app-shell/sidebar.md`](app-shell/sidebar.md) for full implementation and test file listings.

---

### Reorder sidebar items and sections

#### Description

A person drags sidebar rows or whole sections, or uses their menus and VoiceOver actions, and the app keeps both orders.

#### Current Reality

Upstream feature that the fork feature `raycast-layout-search-sidebar` changed: a row moves within its sidebar section and a heading moves its whole section. `SidebarOrder` stores row and section tokens, and `allSections` and `numberedDisplayOrder` drive the column, rail and keys. It starts at `SidebarOrder` in `sidebar-order.swift`.

#### Source Files

See [`app-shell/sidebar-order.md`](app-shell/sidebar-order.md) for full implementation and test file listings.

---

### Settings page and panes

#### Description

Settings, Models, Shortcuts and About are one regular page in the main window with its own section navigation, a search over every setting and shortcut, section back and forward history and deep links that land on the right section.

#### Current Reality

Upstream feature that the fork features `speaker-identification` and `settings-modal` changed. It starts at `SettingsPageView` in `settings-page.swift`, `SettingsSectionHistory` in `settings-page.swift` and `SettingsView` in `settings-view.swift`. Every caller opens the page through `openSettings` on the controller, and the sidebar keeps one Settings row at its foot, selected while the page is open. The page draws the Settings header with Find, Ask and Actions, a full-width search header, a side list of sections from a 1024 point window and header tabs below it, and each pane's groups in cards in a centred 784 point column.

#### Source Files

See [`app-shell/settings-window.md`](app-shell/settings-window.md) for full implementation and test file listings.

---

### Launch at login

#### Description

The Launch at login switch registers the app as a login item so macOS starts it when the person logs in.

#### Current Reality

Upstream feature. It starts at `LaunchAtLoginCoordinator` in `launch-at-login-manager.swift`.

#### Source Files

See [`app-shell/launch-at-login.md`](app-shell/launch-at-login.md) for full implementation and test file listings.

---

### Application menus

#### Description

The app builds the macOS menu bar with the application menu and the Edit, View, Meeting and Window menus.

#### Current Reality

Upstream feature that the fork feature `raycast-layout-search-sidebar` changed: the View menu opens seven destinations with Command-1 to Command-7, Dictations on Command-5, Insights on Command-6 and Chat on Command-7 in the default order. It starts at `standardMenus` in `app-delegate.swift`.

#### Source Files

See [`app-shell/app-menus.md`](app-shell/app-menus.md) for full implementation and test file listings.

---

### Onboarding

#### Description

The approved first-run onboarding window at 800 by 560: eight steps in seven views with the Setup rail, selectable use-case cards, speech model compare cards with background download progress, the shortcut keyboard preview, the shared Permissions and Meetings view, a live practice dictation and a Finish view with workflow shortcuts.

#### Current Reality

Fork change in this design wave: the window opens at 800 by 560 with `TranscriberSetupSteps`, `OnboardingFlow` orders the eight steps in seven views, `OnboardingSetupState` holds the pure view state, and `OnboardingProgress` stores schema five progress. It starts at `OnboardingView` in `onboarding-view.swift`.

#### Source Files

See [`app-shell/onboarding.md`](app-shell/onboarding.md) for full implementation and test file listings.

---

### Onboarding permission gate

#### Description

The shared Permissions and Meetings onboarding view shows one card of permission rows with their purpose, status and Allow access action, plus the meeting start prompt or Manual choice, and keeps the real permission gate authoritative. Set up later skips ungranted permissions and advances to the next active step or Finish. The Finish button completes setup and opens Meetings or Dictations according to completionTab.

#### Current Reality

Fork change in this design wave: the shared Permissions and Meetings view draws permission rows from `OnboardingPermissionGate` and the Meeting setup card. It starts at `OnboardingPermissionGate` in `onboarding-progress.swift`.

#### Source Files

See [`app-shell/onboarding-permissions.md`](app-shell/onboarding-permissions.md) for full implementation and test file listings.

---

### Permissions settings

#### Description

The Permissions section of Settings lists each system permission with its grant state, a grant button and an always-visible arrow button that opens the matching System Settings pane.

#### Current Reality

Upstream feature. It starts at `SettingsPermissionRefreshReason` in `settings-view.swift`.

#### Source Files

See [`app-shell/permissions.md`](app-shell/permissions.md) for full implementation and test file listings.

---

### Permission drag guide

#### Description

A small floating guide sits over System Settings and shows a draggable row the user can drop into the permission list.

#### Current Reality

Upstream feature. It starts at `AccessibilityPermissionGuideCopy` in `accessibility-permission-guide-controller.swift`.

#### Source Files

See [`app-shell/accessibility-guide.md`](app-shell/accessibility-guide.md) for full implementation and test file listings.

---

### Shortcuts screen

#### Description

The Shortcuts screen lists every shortcut of the app in one table grouped by prominent area headings and records a new key for a global shortcut in its key-cap cell. One conflict starts Replace shortcut, and several conflicts are visited in table order.

#### Current Reality

Upstream feature. It starts at `ShortcutsView` in `shortcuts-view.swift`.

#### Source Files

See [`app-shell/shortcuts-screen.md`](app-shell/shortcuts-screen.md) for full implementation and test file listings.

---

### Theme and appearance

#### Description

TranscriberTheme holds the colors, fonts and spacing the screens draw from: one achromatic Dark palette, a neutral Mist accent and Inter, all taken from the Raycast Style Reference. The Appearance pane adds the overlay theme picker, whose themes resolve every chrome colour through the same roles and may use their own palette only inside overlay artwork.

#### Current Reality

Upstream feature that the fork feature `mode-style-references` changed. It starts at `TranscriberTheme` in `design-system/tokens/theme.swift`.

#### Source Files

See [`app-shell/theme.md`](app-shell/theme.md) for full implementation and test file listings.

---

### Keyboard focus rings

#### Description

The shared focus modality shows a focus ring only after keyboard navigation moved focus and clears every stuck ring on a pointer press.

#### Current Reality

A fork design-system behavior that starts at `TranscriberFocusModalityLogic` in `design-system/tokens/focus-modality.swift`. The shared button styles, tab controls, switches, sliders, menu triggers and custom controls read it.

#### Source Files

See [`app-shell/keyboard-focus.md`](app-shell/keyboard-focus.md) for full implementation and test file listings.

---

### Local theme connector

#### Description

A local MCP server in transcriber-cli over stdio that lists, reads, creates, updates, applies, deletes and previews meeting overlay themes on Veil's theme tool shape, with sample-data previews, no network call and theme library sync off by default.

#### Current Reality

Added by the fork feature `veil-connector`. It starts at `ConnectorServer` and `ConnectorCommand` in `transcriber-cli/connector/server.swift`, `ConnectorTools` in `transcriber-cli/connector/tools.swift`, `ConnectorThemeStore` and `ThemeLibrarySync` in `transcriber-cli/connector/theme-store.swift`, and `OverlayThemePreview` in `overlay-theme-preview.swift`.

#### Source Files

See [`app-shell/connector.md`](app-shell/connector.md) for full implementation and test file listings.

---

### Sound effects

#### Description

The app plays cue sounds for dictation, Quill and model preparation events, and the meeting overlay plays synthesized chimes, Mac system sounds, custom audio files or a Spotify song with an optional music pause and Spotify start.

#### Current Reality

Upstream feature that the fork feature `veil-sounds` changed. It starts at `SoundController` in `sound-controller.swift` and adds `ChimeSynth` in `chime-synth.swift`, `OverlaySounds` and `OverlaySoundPlayer` in `overlay-sounds.swift`, and `MusicControl` in `music-control.swift`.

#### Source Files

See [`app-shell/sound-effects.md`](app-shell/sound-effects.md) for full implementation and test file listings.

---

### App updates

#### Description

The app checks for application updates through Sparkle and installs a chosen update.

#### Current Reality

Upstream feature that the fork feature `local-build-settings` changed. It starts at `SparkleUpdateDelegate` in `app-delegate.swift`.

#### Source Files

See [`app-shell/updates.md`](app-shell/updates.md) for full implementation and test file listings.

---

### What's New in Skilled Transcriber

#### Description

The What's New in Skilled Transcriber menu item opens the feature tour from the application menu or the menu bar icon menu.

#### Current Reality

Upstream feature. It starts at `showWhatsNew` in `controller.swift`.

#### Source Files

See [`app-shell/whats-new.md`](app-shell/whats-new.md) for full implementation and test file listings.

---

### Privacy mode

#### Description

Privacy mode keeps new activity temporary and saves only meetings and their recordings.

#### Current Reality

Upstream feature. It starts at `ContentPrivacy` in `content-privacy.swift`.

#### Source Files

See [`app-shell/privacy-mode.md`](app-shell/privacy-mode.md) for full implementation and test file listings.

---

### Diagnostic incident reports

#### Description

A failure report sheet shows an anonymized diagnostic summary and can open a prefilled GitHub issue for review.

#### Current Reality

Upstream feature. It starts at `DiagnosticIncidentReportView` in `diagnostic-incident-report-view.swift`.

#### Source Files

See [`app-shell/diagnostics.md`](app-shell/diagnostics.md) for full implementation and test file listings.

---

### Local storage usage

#### Description

The Local storage section of Settings shows how much disk space the app data and downloaded models use.

#### Current Reality

Upstream feature that the fork feature `raycast-full-look` changed. It starts at `LocalStorageUsageView` in `local-storage-usage-view.swift`.

#### Source Files

See [`app-shell/storage-usage.md`](app-shell/storage-usage.md) for full implementation and test file listings.

---

### About screen

#### Description

The About screen shows the app name, tagline, version, update guidance, support links, app data folder, the app and upstream licenses, a full notices sheet and the libraries the app credits.

#### Current Reality

Upstream feature. It starts at `AboutView` in `about-view.swift`.

#### Source Files

See [`app-shell/about-screen.md`](app-shell/about-screen.md) for full implementation and test file listings.

---

### Feature tour

#### Description

The feature tour dims the dashboard, points a callout at one control per step and walks the user through the steps of the latest tour.

#### Current Reality

Upstream feature. It starts at `FeatureTourOverlay` in `feature-tour-view.swift`.

#### Source Files

See [`app-shell/feature-tour.md`](app-shell/feature-tour.md) for full implementation and test file listings.

---

### Marauder's Map countdown

#### Description

After a dictation speaks the activation phrase the countdown plays a chosen clip in the seconds before a calendar meeting starts and shows the remaining time in the menu bar.

#### Current Reality

Upstream feature. It starts at `MaraudersMapDetector` in `marauders-map-detector.swift`.

#### Source Files

See [`app-shell/marauders-map.md`](app-shell/marauders-map.md) for full implementation and test file listings.

---

### Shortcuts app actions

#### Description

The app intents give the Shortcuts app and Siri actions that start and stop dictation or a meeting recording and read back the last dictation or the last meeting notes.

#### Current Reality

Upstream feature. It starts at `TranscriberAppShortcuts` in `app-shortcuts.swift`.

#### Source Files

See [`app-shell/app-intents.md`](app-shell/app-intents.md) for full implementation and test file listings.

---

### Clear history

#### Description

Clear history deletes every saved dictation or every saved meeting after a destructive confirmation in the General settings pane.

#### Current Reality

Upstream feature that the fork feature `speaker-identification` changed. It starts at `SettingsClearHistoryButton` in `settings-section-list.swift`.

#### Source Files

See [`app-shell/clear-history.md`](app-shell/clear-history.md) for full implementation and test file listings.

---

### Main window zoom

#### Description

The View menu zooms the main window like a browser, from 67 to 200 percent, and the app remembers the level.

#### Current Reality

Added by the fork feature `main-window-zoom`. It starts at `addZoomItems` in `app-delegate.swift`.

#### Source Files

See [`app-shell/zoom.md`](app-shell/zoom.md) for full implementation and test file listings.

---

### Agent terminal

#### Description

The Terminal face of the separate chat window starts a login shell in the operator's agent folder only when the operator clicks Start, shows a permanent notice about where content goes and is off in private mode.

#### Current Reality

Added by the fork feature `agent-terminal`. It starts at `AgentTerminalStartPolicy` in `agent-terminal-start-policy.swift`.

#### Source Files

See [`app-shell/agent-terminal.md`](app-shell/agent-terminal.md) for full implementation and test file listings.

---

### Item context menu

#### Description

Right-clicking, Control-clicking or pressing Shift-F10 on an item opens the shared action panel anchored to it with only that item's actions, and Command-K labels its item and page groups.

#### Current Reality

Added by the fork feature `item-context-menu`. It starts at `TranscriberContextMenuHostBridge.present` in `item-context-menu.swift` and `TranscriberMenuPanelLayout.place` in `menu-panel.swift`.

#### Source Files

See [`app-shell/item-context-menu.md`](app-shell/item-context-menu.md) for full implementation and test file listings.

---

### Phosphor icons

#### Description

Every changeable glyph in the app is a generated Phosphor SwiftUI vector: Bold for line glyphs, Fill for state glyphs, Regular for display sizes of 24 points and up, with composed badges on the sixteen weak matches and a read-time translation for stored SF Symbol names.

#### Current Reality

Added by the fork feature `phosphor-icons`. It starts at `TranscriberIcon` in `icon.swift`, `TranscriberPhosphorIcon` in `phosphor-icon.swift` and `TranscriberGlyphTranslation` in `glyph-translation.swift`.

#### Source Files

See [`app-shell/phosphor-icons.md`](app-shell/phosphor-icons.md) for full implementation and test file listings.

---

### Custom Menu panel

#### Description

Every dropdown, context menu, picker list, pop-up button, pull-down, scope chip, status panel and date field is a custom design-system control from the Menu panel v2 family, with a mark column, drill-in pages, type-to-select, the full keyboard table, an AppKit menu accessibility bridge and a custom date field and calendar.

#### Current Reality

Added by the fork feature `custom-menu-panel`. It starts at `TranscriberActionPanel` in `design-system/organisms/action-panel.swift`, `TranscriberMenuPanelHost` and `TranscriberPopUpButton` in `menu-panel.swift` and `TranscriberDateField` in `date-field.swift`.

#### Source Files

See [`app-shell/custom-menu-panel.md`](app-shell/custom-menu-panel.md) for full implementation and test file listings.

---

### Responsive sidebar overlay

#### Description

Below the compact breakpoint the dashboard sidebar starts as the icon rail, opens the full sidebar as a dismissable overlay above the detail, and remembers the regular collapse choice across the round trip.

#### Current Reality

Added by the fork feature `responsive-sidebar-overlay`. It starts at `DashboardSidebarPresentation` in `dashboard-sidebar-presentation.swift`, `DashboardSidebarOverlay` in `dashboard-sidebar-overlay.swift`, `TranscriberOverlayDismissLayer` in `overlay-dismiss-layer.swift` and `DashboardContentLayout` in `dashboard-root-view.swift`.

#### Source Files

See [`app-shell/sidebar-overlay.md`](app-shell/sidebar-overlay.md) for full implementation and test file listings.

---

## 18. FORK FEATURES

The entries below are the fork's. Each line names the fork feature, the entry and whether the fork added or changed it.

| Fork feature | Entry | Mark |
|---|---|---|
| `auto-record-detected-meetings` | [Meeting detection](meeting-detection/meeting-detection-signals.md) | fork-changed |
| `auto-record-detected-meetings` | [Detected meeting prompt](meeting-detection/detection-notification.md) | fork-changed |
| `auto-record-detected-meetings` | [Detected meeting notifications](meeting-detection/detection-notification-setting.md) | fork-changed |
| `auto-record-detected-meetings` | [Auto-record detected meetings](meeting-detection/auto-record-detected.md) | fork-added |
| `call-end-detection` | [Call-end detection](meeting-detection/call-end-detection.md) | fork-added |
| `call-end-detection` | [Stop recording when a meeting ends](meeting-detection/auto-stop-meeting.md) | fork-changed |
| `call-end-detection` | [Split a stored long recording](meetings-library/split-recording.md) | fork-added |
| `capture-mode-switch` | [Live meeting or In person](meeting-recording/capture-mode.md) | fork-added |
| `harden-meeting-hook-runner` | [Post-meeting hook](export-and-hooks/meeting-hook.md) | fork-changed |
| `dictionary-threshold-and-import-diagnostics` | [Matching threshold](dictionary/matching-threshold.md) | fork-changed |
| `dictionary-threshold-and-import-diagnostics` | [Word replacements](dictionary/replacements.md) | fork-changed |
| `dictionary-threshold-and-import-diagnostics` | [Import and export the dictionary](dictionary/dictionary-import-export.md) | fork-changed |
| `global-search-terms-and-cli-search` | [Global search panel](search-and-insights/global-search.md) | fork-changed |
| `global-search-terms-and-cli-search` | [Show the command spec](command-line/spec.md) | fork-changed |
| `global-search-terms-and-cli-search` | [Search meetings](command-line/meetings-search.md) | fork-added |
| `template-transfer-and-snapshot-fallback` | [Meeting note templates](summaries-and-templates/meeting-templates.md) | fork-changed |
| `template-transfer-and-snapshot-fallback` | [Templates manager](summaries-and-templates/templates-manager.md) | fork-changed |
| `template-transfer-and-snapshot-fallback` | [Export and import templates](summaries-and-templates/template-export-import.md) | fork-added |
| `template-transfer-and-snapshot-fallback` | [Re-summarize a meeting](summaries-and-templates/resummarize.md) | fork-changed |
| `late-calendar-auto-record` | [Calendar auto-record](meeting-detection/calendar-auto-record.md) | fork-changed |
| `meeting-now-overlay` | [Meeting now overlay](meeting-detection/meeting-now-overlay.md) | fork-added |
| `summary-output-language-and-length-guard` | [Meeting notes by a model](summaries-and-templates/meeting-summary.md) | fork-changed |
| `summary-output-language-and-length-guard` | [Summary output language](summaries-and-templates/summary-output-language.md) | fork-added |
| `summary-output-language-and-length-guard` | [Transcript length guard](summaries-and-templates/summary-transcript-cap.md) | fork-added |
| `auto-export-overwrite-and-log-rotation` | [Automatic Markdown export](export-and-hooks/auto-export.md) | fork-changed |
| `system-diarization-failure-signal` | [Speaker labeling failure signal](meeting-recording/system-diarization-failure.md) | fork-added |
| `defer-forced-chunk-rotation-to-speech-end` | [Chunk cut waits for the speech end](meeting-recording/forced-chunk-rotation.md) | fork-changed |
| `meeting-chat-excerpt-cap-and-stop-words` | [Chat passage retrieval](meeting-chat/chat-retrieval.md) | fork-changed |
| `meeting-chat-excerpt-cap-and-stop-words` | [Insights word analysis](search-and-insights/insights-word-analysis.md) | fork-changed |
| `meeting-custom-words` | [Whisper speech backend](transcription-models/whisper-backend.md) | fork-changed |
| `meeting-custom-words` | [Live transcript](meeting-recording/live-transcript.md) | fork-changed |
| `meeting-custom-words` | [Import an audio file](meeting-recording/audio-file-import.md) | fork-changed |
| `meeting-custom-words` | [Re-transcribe a recording](meetings-library/re-transcription.md) | fork-changed |
| `meeting-custom-words` | [Dictionary in meeting transcripts](dictionary/meeting-custom-words.md) | fork-added |
| `meeting-custom-words` | [Vocabulary prompt for meeting models](dictionary/whisper-meeting-vocabulary.md) | fork-added |
| `meeting-custom-words` | [Custom word matching](dictionary/word-matching.md) | fork-changed |
| `dictionary-sort-filter-tags` | [Dictionary screen](dictionary/dictionary-screen.md) | fork-changed |
| `dictionary-sort-filter-tags` | [Word suggestions from corrections](dictionary/dictionary-suggestions.md) | fork-changed |
| `dictionary-sort-filter-tags` | [Dictionary search, sort and filters](dictionary/dictionary-search-sort.md) | fork-added |
| `dictionary-sort-filter-tags` | [Dictionary tags](dictionary/dictionary-tags.md) | fork-added |
| `dictionary-sort-filter-tags` | [Dictionary bulk actions](dictionary/dictionary-bulk-actions.md) | fork-added |
| `local-build-settings` | [iCloud sync](export-and-hooks/icloud-sync.md) | fork-changed |
| `local-build-settings` | [App updates](app-shell/updates.md) | fork-changed |
| `speaker-identification` | [Voice memory](meeting-recording/voice-memory.md) | fork-added |
| `speaker-identification` | [Automatic speaker naming](meeting-recording/automatic-speaker-naming.md) | fork-added |
| `speaker-identification` | [Live speaker names](meeting-recording/live-speaker-names.md) | fork-added |
| `speaker-identification` | [Name a speaker](meetings-library/name-a-speaker.md) | fork-added |
| `speaker-identification` | [Speaker name suggestions](meetings-library/speaker-name-suggestions.md) | fork-added |
| `speaker-identification` | [Speaker names in exports, summaries and chat](meetings-library/speaker-names-in-outputs.md) | fork-added |
| `speaker-identification` | [Speaker names after a re-transcription](meetings-library/re-transcription-speaker-names.md) | fork-added |
| `speaker-identification` | [Review older meetings for speaker names](meetings-library/older-meeting-speaker-review.md) | fork-added |
| `people-page` | [People page](meetings-library/people-page.md) | fork-added |
| `people-page` | [Voice samples of a person](meetings-library/voice-samples.md) | fork-added |
| `people-page` | [Forget stored voices](meetings-library/forget-voices.md) | fork-added |
| `people-page` | [Voice match calibration](meetings-library/voice-match-calibration.md) | fork-added |
| `speaker-identification` | [Clear history](app-shell/clear-history.md) | fork-changed |
| `speaker-identification` | [Settings page and panes](app-shell/settings-window.md) | fork-changed |
| `people-page` | [Sidebar navigation](app-shell/sidebar.md) | fork-changed |
| `speaker-identification` | [Get a meeting](command-line/meetings-get.md) | fork-changed |
| `speaker-identification` | [Update meeting notes](command-line/meetings-update-notes.md) | fork-changed |
| `speaker-identification` | [Export a meeting](export-and-hooks/meeting-export.md) | fork-changed |
| `speaker-identification` | [Chat citations](meeting-chat/chat-citations.md) | fork-changed |
| `speaker-identification` | [Export a chat answer](meeting-chat/chat-export.md) | fork-changed |
| `speaker-identification` | [Chat library and document tools](meeting-chat/chat-tools.md) | fork-changed |
| `mic-bleed-transcript` | [Microphone bleed filter](meeting-recording/microphone-bleed-filter.md) | fork-added |
| `mic-bleed-transcript` | [Echo cancellation](meeting-recording/echo-cancellation.md) | fork-changed |
| `speaker-identification` | [Identify in-room speakers](meeting-recording/diarize-microphone.md) | fork-changed |
| `speaker-identification` | [Resume a finished meeting](meeting-recording/resume-meeting.md) | fork-changed |
| `speaker-identification` | [Speaker labels](meeting-recording/speaker-labels.md) | fork-changed |
| `speaker-identification` | [People directory](meetings-library/people-directory.md) | fork-changed |
| `speaker-identification` | [Meeting transcript view](meetings-library/transcript-view.md) | fork-changed |
| `cli-speaker-assignment` | [List people for speaker naming](command-line/speakers-people.md) | fork-added |
| `cli-speaker-assignment` | [Show the speakers of a meeting](command-line/speakers-show.md) | fork-added |
| `cli-speaker-assignment` | [Name a speaker label](command-line/speakers-assign.md) | fork-added |
| `cli-speaker-assignment` | [Rename a speaker label](command-line/speakers-rename.md) | fork-added |
| `cli-speaker-assignment` | [Clear a speaker name](command-line/speakers-clear.md) | fork-added |
| `cli-speaker-assignment` | [Accept a speaker suggestion](command-line/speakers-accept.md) | fork-added |
| `cli-speaker-assignment` | [Reject a speaker suggestion](command-line/speakers-reject.md) | fork-added |
| `cli-speaker-assignment` | [Remove an unused person](command-line/speakers-remove-person.md) | fork-added |
| `cli-speaker-assignment` | [Run the older meetings speaker review](command-line/speakers-review-run.md) | fork-added |
| `cli-speaker-assignment` | [List speaker review batches](command-line/speakers-review-list.md) | fork-added |
| `cli-speaker-assignment` | [Show a speaker review batch](command-line/speakers-review-show.md) | fork-added |
| `cli-speaker-assignment` | [Accept a speaker review batch](command-line/speakers-review-accept.md) | fork-added |
| `cli-speaker-assignment` | [Reject a speaker review batch](command-line/speakers-review-reject.md) | fork-added |
| `cli-speaker-assignment` | [Undo a speaker review batch](command-line/speakers-review-undo.md) | fork-added |
| `cli-dictionary` | [List the dictionary words](command-line/dictionary-list.md) | fork-added |
| `cli-dictionary` | [Show a dictionary word](command-line/dictionary-show.md) | fork-added |
| `cli-dictionary` | [Add dictionary words](command-line/dictionary-add.md) | fork-added |
| `cli-dictionary` | [Edit dictionary words](command-line/dictionary-edit.md) | fork-added |
| `cli-dictionary` | [Remove dictionary words](command-line/dictionary-remove.md) | fork-added |
| `cli-dictionary` | [Import a dictionary file](command-line/dictionary-import.md) | fork-added |
| `cli-dictionary` | [Export the dictionary](command-line/dictionary-export.md) | fork-added |
| `cli-dictionary` | [Try the dictionary on a text](command-line/dictionary-apply.md) | fork-added |
| `cli-meeting-folders` | [Manage meeting folders from the command line](command-line/folders.md) | fork-added |
| `main-window-zoom` | [Main window zoom](app-shell/zoom.md) | fork-added |
| `agent-terminal` | [Agent terminal](app-shell/agent-terminal.md) | fork-added |
| `two-channel-recording` | [Recording file format](meeting-recording/recording-format.md) | fork-changed |
| `two-channel-recording` | [Re-transcribe a recording](meetings-library/re-transcription.md) | fork-changed |
| `automatic-full-pass` | [Automatic full pass after a meeting](meetings-library/automatic-full-pass.md) | fork-added |
| `mlx-speech-models` | [Granite Speech backend](transcription-models/granite-speech-backend.md) | fork-added |
| `mlx-speech-models` | [Voxtral backend](transcription-models/voxtral-backend.md) | fork-added |
| `mlx-speech-models` | [Transcribe an audio file](command-line/transcribe.md) | fork-changed |
| `meeting-notes-toolbar` | [Meeting notes editing](meetings-library/meeting-notes.md) | fork-changed |
| `meetings-list-review` | [Meetings screen](meetings-library/meetings-screen.md) | fork-changed |
| `meetings-list-review` | [Meeting folders](meetings-library/meeting-folders.md) | fork-changed |
| `meetings-list-review` | [Folder browser](meetings-library/folder-browser.md) | fork-changed |
| `meetings-list-review` | [Meeting list filters](meetings-library/meeting-filters.md) | fork-changed |
| `meetings-list-review` | [People directory](meetings-library/people-directory.md) | fork-changed |
| `transcript-and-player-review` | [Recording player](meetings-library/recording-player.md) | fork-changed |
| `transcript-and-player-review` | [Meeting transcript view](meetings-library/transcript-view.md) | fork-changed |
| `transcript-and-player-review` | [Global search panel](search-and-insights/global-search.md) | fork-changed |
| `live-meeting-layout` | [Live transcript](meeting-recording/live-transcript.md) | fork-changed |
| `live-meeting-layout` | [Sidebar navigation](app-shell/sidebar.md) | fork-changed |
| `live-meeting-layout` | [Rich text notes editor](meetings-library/rich-text-editor.md) | fork-changed |
| `mode-style-references` | [Theme and appearance](app-shell/theme.md) | fork-changed |
| `mode-style-references` | [Keyboard focus rings](app-shell/keyboard-focus.md) | fork-changed |
| `dark-only-raycast` | [Dashboard window](app-shell/dashboard-window.md) | fork-changed |
| `raycast-full-look` | [Local storage usage](app-shell/storage-usage.md) | fork-changed |
| `raycast-layout-pilot` | [Today overview](meetings-library/today-overview.md) | fork-added |
| `raycast-layout-pilot` | [Meetings list keyboard and actions](meetings-library/meetings-list-keyboard.md) | fork-added |
| `raycast-layout-meeting-detail` | [Meeting detail view](meetings-library/meeting-detail.md) | fork-changed |
| `raycast-layout-timeline-dictations` | [Meetings activity feed](meetings-library/meetings-activity.md) | fork-changed |
| `raycast-layout-timeline-dictations` | [Dictations history](dictation/dictations-history.md) | fork-changed |
| `raycast-layout-search-sidebar` | [Global search panel](search-and-insights/global-search.md) | fork-changed |
| `raycast-layout-search-sidebar` | [Sidebar navigation](app-shell/sidebar.md) | fork-changed |
| `raycast-layout-search-sidebar` | [Reorder sidebar items and sections](app-shell/sidebar-order.md) | fork-changed |
| `raycast-layout-search-sidebar` | [Application menus](app-shell/app-menus.md) | fork-changed |
| `cli-ui-inspection` | [Inspect and drive the running window](command-line/ui-inspection.md) | fork-added |
| `item-context-menu` | [Item context menu](app-shell/item-context-menu.md) | fork-added |
| `chat-skills-menu` | [Chat skills](meeting-chat/chat-skills.md) | fork-added |
| `chat-settings-and-model-selector` | [Chat model choice](meeting-chat/chat-model-picker.md) | fork-changed |
| `settings-modal` | [Settings page and panes](app-shell/settings-window.md) | fork-changed |
| `stop-and-discard` | [Discard a recording](meeting-recording/discard-recording.md) | fork-changed |
| `phosphor-icons` | [Phosphor icons](app-shell/phosphor-icons.md) | fork-added |
| `custom-menu-panel` | [Custom Menu panel](app-shell/custom-menu-panel.md) | fork-added |
| `responsive-sidebar-overlay` | [Responsive sidebar overlay](app-shell/sidebar-overlay.md) | fork-added |
| `veil-sounds` | [Sound effects](app-shell/sound-effects.md) | fork-changed |
| `veil-connector` | [Local theme connector](app-shell/connector.md) | fork-added |
| `insights-achievements` | [Achievements](search-and-insights/contribution-milestone.md) | fork-changed |
| `mistral-transcription` | [Mistral transcription](transcription-models/mistral-backend.md) | fork-added |
| `meeting-model-choice` | [Model choice per meeting](meeting-recording/meeting-model-choice.md) | fork-added |
| `insights-editable-cards` | [Insights](search-and-insights/insights.md) | fork-changed |
