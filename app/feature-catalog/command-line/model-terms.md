---
title: "Read model terms"
description: "The model-terms command prints the MedASR terms and the prohibited use policy and records acceptance on this Mac only when the caller passes the accept flag."
trigger_phrases:
  - "read model terms"
  - "transcriber-cli model-terms"
  - "medasr license"
  - "accept medasr terms"
version: 1.0.0.0
---

# Read model terms (transcriber-cli model-terms)

## 1. OVERVIEW

The model-terms command prints the MedASR terms and the prohibited use policy and records acceptance on this Mac only when the caller passes the accept flag.

A person runs it in a terminal to read the terms before using MedASR or to record acceptance without opening the app.

---

## 2. HOW IT WORKS

`transcriber-cli model-terms medasr` writes the text that `MedASRLicense.agreementText()` returns to standard output as plain text. The output is not a JSON envelope. The text holds a short introduction, the bundled license and the bundled prohibited use policy. `validate()` rejects any model name other than `medasr` with the message "Terms are available for medasr."

Reading never grants acceptance. With `--accept` the command calls `MedASRLicense.accept()`, which writes the `version` and `acceptedAt` record to `ModelLicenses/medasr.json` under the default support folder and then prints "MedASR terms accepted." Without the flag the last line reads "To accept: transcriber-cli model-terms medasr --accept". The command declares no path options, so the record always lands in the default support folder.

`isAccepted` reads that record back. It returns false when the file is missing, when it cannot be decoded or when the stored `version` differs from the current one.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/transcriber-cli/model-terms-command.swift` | Handler | line 9: ModelTermsCommand parses the model name and `--accept` and prints the terms |
| `native/sources/transcriber-core/med-asr-license.swift` | Shared | line 9: MedASRLicense loads the bundled agreement and stores the acceptance record |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/med-asr-tests.swift` | Automated test | `cliAcceptance` checks that reading records nothing and that `--accept` stores the acceptance |

---

## 4. SOURCE METADATA

- Group: Command line
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `command-line/model-terms.md`
- Origin: upstream

Related references:
- [transcribe.md](transcribe.md) - Transcribes a local audio file with a bundled model
- [info.md](info.md) - Reports the resolved support folder
