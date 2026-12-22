// ───────────────────────────────────────────────────────────────
// MODULE: Model Source Table
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import Foundation

// MARK: - 2. MODEL SOURCE TABLE
/// Every model repository id the app and the command line use, in one place. A stored model choice,
/// a download marker and a catalog row all hold one of these ids, so a rename happens here once.
public enum ModelSourceTable {
    // MARK: - 2.1 PINNED TO THEIR UPSTREAM REPOSITORY
    // The licences of these model groups do not clear a copy on another host, so their downloads
    // and their published file names stay with the publisher: MedASR, the Cohere Transcribe
    // conversion, Gemma 4, LFM 2.5, Bodhan, SenseVoice Small and s1-mini.
    public static let medASR = "Muesli-HQ/medasr-coreml"
    public static let cohereTranscribe = "Muesli-HQ/cohere-transcribe-coreml-mixed-precision"
    public static let gemma4E2BLiteRT = "litert-community/gemma-4-E2B-it-litert-lm"
    public static let gemma4E4BLiteRT = "litert-community/gemma-4-E4B-it-litert-lm"
    public static let gemma4E2BMLX = "mlx-community/gemma-4-e2b-it-4bit"
    public static let gemma4E4BMLX = "mlx-community/gemma-4-e4b-it-4bit"
    public static let gemma4E2BBaseMLX = "mlx-community/gemma-4-e2b-4bit"
    public static let gemma4E2BAssistant = "mlx-community/gemma-4-E2B-it-assistant-bf16"
    public static let gemma4E4BAssistant = "mlx-community/gemma-4-E4B-it-assistant-bf16"
    public static let gemma4CleanupLiteRT = "Muesli-HQ/gemma4-e2b-muesli-cleanup-v12-litert"
    public static let gemma4CleanupLiteRTFile = "gemma4-e2b-muesli-v12-mtp.litertlm"
    public static let gemma4CleanupMLX = "Muesli-HQ/gemma4-e2b-muesli-cleanup-v12-mlx-4bit"
    public static let lfm25CleanupGGUF = "Muesli-HQ/lfm25-1.2b-muesli-cleanup-v12-gguf"
    public static let lfm25CleanupGGUFFile = "lfm25-muesli-v12-Q4_K_M.gguf"
    public static let lfm25CleanupMLX = "Muesli-HQ/lfm25-1.2b-muesli-cleanup-v12-mlx-8bit"
    public static let bodhanCore = "Muesli-HQ/indic-transcribe-core-coreml"
    public static let bodhanCoreInt8 = "Muesli-HQ/indic-transcribe-core-coreml-int8"
    public static let bodhanFlex = "Muesli-HQ/indic-transcribe-flex-coreml"
    public static let bodhanFlexInt8 = "Muesli-HQ/indic-transcribe-flex-coreml-int8"
    public static let senseVoiceSmall = "FluidInference/sensevoice-small-coreml"
    public static let s1Mini = "superwhisper/s1-mini-GGUF"

    // MARK: - 2.2 HELD BY THE PROJECT'S OWN MIRROR
    /// The owner part of the ids whose files the project's release mirror holds.
    public static let mirrorOwner = "skilled-transcriber"
    public static let phonon25 = "skilled-transcriber/phonon-2.5-coreml"
    public static let qwen08CleanupV12GGUF = "skilled-transcriber/qwen35-0.8b-cleanup-v12-gguf"
    public static let qwen2BCleanupV12GGUF = "skilled-transcriber/qwen35-2b-cleanup-v12-gguf"
    public static let qwen08CleanupV12MLX = "skilled-transcriber/qwen35-0.8b-cleanup-v12-mlx-8bit"
    public static let qwen2BCleanupV12MLX = "skilled-transcriber/qwen35-2b-cleanup-v12-mlx-8bit"
    public static let qwen08CleanupV14MLX = "skilled-transcriber/qwen35-0.8b-cleanup-v14-mlx-8bit"
    public static let qwen2BCleanupV14MLX = "skilled-transcriber/qwen35-2b-cleanup-v14-mlx-8bit"
    public static let qwen08Cotypist = "skilled-transcriber/qwen35-0.8b-base-cotypist-mlx-4bit"
    public static let qwen2BCotypist = "skilled-transcriber/qwen35-2b-base-cotypist-mlx-4bit"
    public static let qwen3PostprocV2 = "skilled-transcriber/qwen3-postproc-v2"
    public static let qwen35PostprocV3 = "skilled-transcriber/qwen35-postproc-v3-gguf"

    // MARK: - 2.3 PUBLIC REPOSITORIES
    public static let parakeetV2 = "FluidInference/parakeet-tdt-0.6b-v2-coreml"
    public static let parakeetV3 = "FluidInference/parakeet-tdt-0.6b-v3-coreml"
    public static let parakeetRedux = "FluidInference/parakeet-redux-coreml"
    public static let parakeetUnified = "FluidInference/parakeet-unified-en-0.6b-coreml"
    public static let parakeetRealtimeEOU = "FluidInference/parakeet-realtime-eou-120m-coreml"
    public static let parakeetRealtimeEOU320 = "FluidInference/parakeet-realtime-eou-120m-coreml/320ms"
    public static let nemotron35Multilingual = "FluidInference/Nemotron-3.5-ASR-Streaming-Multilingual-0.6b-CoreML"
    public static let qwen3ASR = "FluidInference/qwen3-asr-0.6b-coreml"
    public static let graniteSpeech41 = "ibm-granite/granite-speech-4.1-2b"
    public static let voxtralMini4Bit = "mzbac/voxtral-mini-3b-4bit-mixed"
    public static let whisperKit = "argmaxinc/whisperkit-coreml"
    public static let qwen35Basic = "unsloth/Qwen3.5-0.8B-GGUF"

    // MARK: - 2.4 MIRROR LOCATIONS
    /// The release that holds the mirrored files. A release asset has no folders, so every file has
    /// a flat name made of its model, its position in the file list and its base name.
    public static let mirrorBaseURL = URL(string: "https://github.com/MichelKerkmeester/skilled_meeting-transcriber-app/releases/download/downloads-identity-v1/")!

    public static func isMirrored(_ repository: String) -> Bool {
        repository.hasPrefix(mirrorOwner + "/")
    }

    /// Repositories a signed cleanup catalog may name: the project's own mirror and the one LFM
    /// cleanup repository that stays with its publisher.
    public static func isTrustedCleanupRepository(_ repository: String) -> Bool {
        isMirrored(repository) || repository == lfm25CleanupGGUF
    }

    public static func mirrorSlug(_ name: String) -> String {
        String(name.split(separator: "/").last ?? "").lowercased()
            .replacingOccurrences(of: "[^a-z0-9.-]+", with: "-", options: .regularExpression)
    }

    public static func mirrorAssetName(slug: String, index: Int, path: String) -> String {
        "\(slug)__\(index)__\((path as NSString).lastPathComponent)"
    }

    public static func mirrorAssetURL(slug: String, index: Int, path: String) -> URL {
        mirrorBaseURL.appendingPathComponent(mirrorAssetName(slug: slug, index: index, path: path))
    }

    public static func mirrorManifestURL(slug: String) -> URL {
        mirrorBaseURL.appendingPathComponent("manifest-\(slug).json")
    }

    /// Digests of the published manifests this build trusts, by model name.
    private static let mirrorManifestDigests: [String: String] = [
        "parakeet-tdt-0.6b-v2": "8d05984ac5fc4246e2157866dbae1e293ae61bab4b06c5e1964ceee454714e4d",
        "parakeet-tdt-0.6b-v3": "fb3c417e1eeb2a3f9d152bd253f38cb47d086c6834d3741d7f95050f37bd3c53",
        "parakeet-unified-en-0.6b": "07437068bbccb17cce5a59d991adcc3aeaaaa447b7f2394b52d4433725a4d6d9",
        "openai-whisper-tiny": "6a3cd1bd7fc1e1d0e3b1a70c2975071357d7a8996ee054cf307019f6037fc135",
        "openai-whisper-tiny.en": "577da96040cdc7bfda47e71fc237452b2a182013156df60aaf8d0eb5b54bd734",
        "openai-whisper-small": "f8b86d946efa43370ea3891f9c50070c0746b654862238ca8d8bda6af61ba0d3",
        "openai-whisper-small.en": "531b416189265a2b4180d502ca7fe435f91179265a8d2c849929a4ef4d32a1ee",
        "openai-whisper-medium.en": "9909cc3cada1d34eaa9a5a5fde3b4bc1fa98915703de14372f8644ebe88e0445",
        "openai-whisper-large-v3-v20240930-626mb": "ce0d316c0d15055a345adf3b9bc5d4932a43801187668a7da66fe2f78209c97c",
        "phonon-2.5-coreml": "9c7539749c908cc7880ea0073c704a1bb579433a7b47d829b7ca9c333d6e1f0e",
    ]

    /// The mirror of one model, or nil when the release holds no manifest for it.
    public static func mirror(for name: String) -> TranscriberModelMirror? {
        let slug = mirrorSlug(name)
        return mirrorManifestDigests[slug].map { TranscriberModelMirror(manifestURL: mirrorManifestURL(slug: slug), sha256: $0) }
    }

    /// Where one pinned file of a repository downloads from.
    public static func fileURL(repository: String, revision: String, index: Int, path: String) -> URL {
        if isMirrored(repository) {
            return mirrorAssetURL(slug: mirrorSlug(repository), index: index, path: path)
        }
        return URL(string: "https://huggingface.co/\(repository)/resolve/\(revision)/\(path)?download=1")!
    }
}
