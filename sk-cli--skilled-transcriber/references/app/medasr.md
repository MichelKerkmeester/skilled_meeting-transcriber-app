---
title: "Skilled Transcriber MedASR"
description: "What Google MedASR is in Skilled Transcriber, how its terms acceptance and runtime work, and why it is not offered for meeting transcription."
trigger_phrases:
  - "medasr"
  - "google medasr terms"
  - "medasr model"
  - "medasr dictation"
  - "medasr runtime"
importance_tier: normal
contextType: implementation
version: 1.0.0.0
---

# Skilled Transcriber MedASR

Reach for this when a user asks about MedASR, its terms gate, its local runtime or whether it can transcribe meetings.

---

## 1. OVERVIEW

### Purpose

Records the MedASR terms, acceptance file, pinned conversion and runtime facts a session needs to explain or check the model safely.

### When to Use

- Explaining the MedASR terms acceptance prompt or why acceptance is required again.
- Checking the pinned conversion, cache location or bounded-window behaviour.
- Answering whether MedASR transcribes meetings or needs a Hugging Face account.

### Boundaries

- **Terms gate:** The operator accepts the Google HAI-DEF terms in the app or through the CLI; a session never runs `model-terms medasr --accept` without the operator's yes.
- **Commands:** They live in [`cli-capabilities.md`](../cli-capabilities.md) §3 and §4 and are not restated here.

### Key Sources

- [`med-asr-model.swift`](../../../app/native/sources/transcriber-core/med-asr-model.swift): id, revision, sample rate, window size and required legal files.
- [`med-asr-license.swift`](../../../app/native/sources/transcriber-core/med-asr-license.swift): `MedASRLicense` and the acknowledgement file.
- [`med-asr-frontend.swift`](../../../app/native/sources/native-app/med-asr-frontend.swift) and [`med-asr-backend.swift`](../../../app/native/sources/native-app/med-asr-backend.swift): bounded overlap windows and Core ML inference.
- [`models-view.swift`](../../../app/native/sources/native-app/models-view.swift): the Models card and terms sheet.

Taken from `app/docs/medasr.md` on 2026-12-04.

---

## 2. WHAT IT IS AND TERMS ACCEPTANCE

MedASR provides local English medical dictation and CLI file transcription on macOS 14.2 or later. It is a separate model card with Google's logo; it is not selected by default or offered for meeting transcription.

1. Choose **Download** or **Set Active** on MedASR under Models.
2. Review the full Google HAI-DEF terms and prohibited-use policy, then choose **Agree & Continue**.

No Hugging Face account or token is required. Cancel starts no download and makes no selection change. Existing installations must also accept before preparation. A versioned acknowledgement is stored locally at `~/Library/Application Support/Skilled Transcriber/ModelLicenses/medasr.json`, shared by the app and CLI on this Mac. It contains only the terms version and acceptance date; it is not synced or exported. Deleting the weights preserves acceptance; changed terms require renewed acceptance. Voice commands cannot grant acceptance and direct users to Models first.

The complete terms and policy ship in the app and CLI resources, so they are available before download and offline. The distributed weights retain the license, Notice, prohibited-use policy and conversion modification record. Google's use restrictions are incorporated into the acceptance agreement; the app's Apache-2.0 license does not replace them. The Hugging Face repository also publishes those obligations for direct downloaders.

---

## 3. RUNTIME

- **Pinned conversion:** `ModelSourceTable.medASR`, the publisher's own repository, revision `07d490538e4c77141a68767a7dd5efe946ad5f15`, derived from Google's `google/medasr`. Runtime assets occupy approximately 212 MB under `~/Library/Application Support/FluidAudio/Models/medasr-coreml`.
- **Model:** The 105M-parameter Conformer-CTC model runs through Core ML with CPU and Neural Engine compute enabled. An Accelerate frontend uses the conversion's exact mel and window tables. FluidAudio 0.17.3 supplies audio conversion and CTC text decoding; this addition does not update the shared transcription engine dependency.
- **Preparation:** Preparation includes a short silent warmup before the model becomes ready. Longer recordings use bounded 20-second windows with four seconds of overlap and continuous CTC decoding. Spoken punctuation controls are rendered as punctuation and paragraph breaks.
- **Legal scope:** The conversion includes Google's license, Notice, prohibited-use policy and modification record. This is not a clinical accuracy certification; conversion validation was performed on the maintainer's M5 Mac, and other supported Macs need device testing.

---

## 4. RELATED RESOURCES

- [`cli-capabilities.md`](../cli-capabilities.md): the `model-terms medasr` and `transcribe --model medasr` rows and their verdicts.
- [`phonon-2-5.md`](./phonon-2-5.md): the other managed local ASR model with its own terms and attribution.
- [`system-map.md`](../system-map.md): the transcription setup and support folder.
- [`database-schema.md`](../../../app/database-schema.md): the model licence acknowledgement outside SQLite.
