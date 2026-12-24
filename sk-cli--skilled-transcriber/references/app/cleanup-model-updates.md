---
title: "Skilled Transcriber Cleanup Model Updates"
description: "How Skilled Transcriber's managed cleanup models update from the signed catalog, how the catalog is verified, and how install and rollback keep the live model working."
trigger_phrases:
  - "cleanup model updates"
  - "cleanup models catalog"
  - "Skilled Transcriber cleanup model"
  - "cleanup model update pill"
  - "cleanup model rollback"
importance_tier: normal
contextType: implementation
version: 1.0.0.0
---

# Skilled Transcriber Cleanup Model Updates

Reach for this when a session explains or checks how Cleanup Lite or Pro Cleanup receives a new model without an app release.

---

## 1. OVERVIEW

### Purpose

Explains the slot, release and signed-catalog contract that lets Skilled Transcriber offer a newer cleanup model, verify it, install it safely and roll it back by sequence.

### When to Use

- Explaining why an **Update** pill or button appears on Models and what confirming it does.
- Checking the published catalog or a catalog entry against the app-side validation rules.
- Investigating a staged install, a failed swap or a rollback to an earlier release.

### Key Sources

- [`cleanup-model-release.swift`](../../../app/native/sources/native-app/cleanup-model-release.swift): `CleanupModelSlot`, `CleanupModelRelease`, `CleanupModelInstallation` and the bundled releases.
- [`cleanup-model-catalog.swift`](../../../app/native/sources/native-app/cleanup-model-catalog.swift): signature verification, schema check, filtering and `fetchLatest`.
- [`cleanup_model_catalog.py`](../../../app/scripts/cleanup_model_catalog.py): catalog maintenance and validation script.
- [`cleanup-models.json`](../../../app/docs/models/cleanup-models.json): the published catalog, kept at this exact path because a Swift test and two scripts resolve it.
- [`controller.swift`](../../../app/native/sources/native-app/controller.swift): `checkCleanupModelUpdates`, capped at once every six hours.

Taken from `app/docs/cleanup-model-updates.md` on 2026-12-04.

---

## 2. RELEASE MODEL

Skilled Transcriber-published cleanup models (Cleanup Lite and Pro Cleanup on Qwen 3.5) can be updated without shipping a new app. Installed users see an **Update** pill on the sidebar's Models row; the model's card moves to the top of Models → Cleanup with an **Update** button (release notes on hover and in the confirmation), and its select button reads **Use Legacy for Cleanup** until updated. Nothing downloads until the user confirms. Versions are internal and never shown to users.

- **Slots:** Each managed cleanup option (`PostProcessorOption.id`) is a `CleanupModelSlot` with a fixed runtime (`mlx-qwen3.5`), prompt contract and model filename. Only the weights change between releases.
- **Releases:** A `CleanupModelRelease` pins a `skilled-transcriber/*` repository to a full commit hash, with every file's size and SHA-256. Releases are ordered by an integer `sequence` (v14 → 14).
- **Bundled releases:** `cleanup-model-release.swift` holds the newest release each app build knows. An app update that bundles a newer release shows the update offline.
- **Signed catalog:** `app/docs/models/cleanup-models.json` is served by the project's own mirror release at `https://github.com/MichelKerkmeester/skilled_meeting-transcriber-app/releases/download/downloads-identity-v1/cleanup-models.json`, with a detached Ed25519 signature in `cleanup-models.json.sig` made by the Sparkle update key. The app checks it at launch and when the Models page opens, at most every six hours. An unsigned, tampered or malformed catalog is ignored.
- **App-side checks:** A catalog entry is used only if its slot exists, its runtime and model filename match the slot, its repo is under `skilled-transcriber/`, its revision is a commit hash, its file names are plain, and `minimum_app_version` (optional) is met. The highest valid `sequence` per slot wins; the catalog can never downgrade the bundled release.

Every repository ID the app uses is in `model-source-table.swift`. IDs under `skilled-transcriber/` download from the mirror release, and each asset name carries the position of the file in its list. A catalog entry from any other owner is refused.

Pro Cleanup on LFM 2.5 is retired. A stored choice of it loads as Cleanup Lite, and the first launch deletes its files when their install record names its repository.

---

## 3. INSTALL, ROLLBACK AND SLOT IDS

- **Staging:** Downloads go to a sibling staging folder named `<live-folder>.pending-<revision-prefix>` beside the live folder. Files unchanged from the installed build are APFS-cloned, so only changed files are fetched. After every size and digest verifies, a `.transcriber-cleanup-release.json` marker is written and the folder is swapped into place. The old model keeps working until the swap; then the loaded engine is dropped and the next dictation loads the new build. Launch-time recovery restores a swap that was cut short.
- **Rolling back a bad release:** A published release cannot be revoked, and installed copies stay. Publish a new entry with a higher `sequence` that pins the previous good commit; installed users are offered it as an update.
- **Slot ids:** Slot ids are historical (`qwen35-2b-cleanup-v12` hosts v14); never rename them, or installed users lose their selection.

---

## 4. RELATED RESOURCES

- [`cli-capabilities.md`](../cli-capabilities.md): CLI commands and model list.
- [`system-map.md`](../system-map.md): the privacy line that names the cleanup catalog fetch.
- [`feature-catalog.md`](../../../app/feature-catalog/feature-catalog.md): the cleanup source feature entry.
