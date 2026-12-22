// ───────────────────────────────────────────────────────────────
// MODULE: About Acknowledgements
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import AppKit
import Foundation
import SwiftUI

// MARK: - 2. NOTICE MODELS
struct AboutBundledNotice: Equatable, Sendable {
    let subdirectory: String
    let fileName: String
    let fileExtension: String

    var resourcePath: String {
        "\(subdirectory)/\(fileName).\(fileExtension)"
    }
}

struct AboutLicenseDocument: Identifiable, Equatable, Sendable {
    let id: String
    let title: String
    let summary: String
    let body: String
}

struct AboutAcknowledgement: Identifiable, Equatable, Sendable {
    enum Group: String, CaseIterable, Sendable {
        case appAndUpstream = "App and upstream"
        case vendored = "Vendored and adapted source"
        case packages = "Swift packages"
        case models = "Models"
        case assets = "Fonts and assets"
    }

    let id: String
    let group: Group
    let name: String
    let summary: String
    let license: String
    let copyright: String
    let noticePath: String?
    let packageIdentity: String?
    let bundledNotices: [AboutBundledNotice]

    init(
        id: String,
        group: Group,
        name: String,
        summary: String,
        license: String,
        copyright: String,
        noticePath: String? = nil,
        packageIdentity: String? = nil,
        bundledNotices: [AboutBundledNotice] = []
    ) {
        self.id = id
        self.group = group
        self.name = name
        self.summary = summary
        self.license = license
        self.copyright = copyright
        self.noticePath = noticePath
        self.packageIdentity = packageIdentity
        self.bundledNotices = bundledNotices
    }
}

struct AboutAcknowledgementSection: Identifiable, Equatable, Sendable {
    let group: AboutAcknowledgement.Group
    let entries: [AboutAcknowledgement]

    var id: String { group.rawValue }

    /// Packages carry no summary worth a paragraph on About, so they draw as one-line rows.
    var drawsCompactRows: Bool { group == .packages }
}

/// Where the notices sheet opens, so each About button lands on the part it names.
enum AboutNoticesFocus: Hashable, Identifiable, Sendable {
    case top
    case acknowledgement(String)
    case modelTerms

    var id: String { scrollID ?? "top" }

    /// The scroll anchor the sheet opens at, or nil to stay at the top.
    var scrollID: String? {
        switch self {
        case .top:
            return nil
        case .acknowledgement(let id):
            return Self.anchorID(forAcknowledgement: id)
        case .modelTerms:
            return AboutAcknowledgements.modelTermsSectionID
        }
    }

    static func anchorID(forAcknowledgement id: String) -> String {
        "acknowledgement-\(id)"
    }
}

struct AboutModelTerms: Identifiable, Equatable, Sendable {
    let id: String
    let name: String
    let terms: String
    let urlString: String
}

// MARK: - 3. ACKNOWLEDGEMENT CATALOG
enum AboutAcknowledgements {
    static let appName = "Skilled Transcriber"
    static let repositoryURLString = "https://github.com/MichelKerkmeester/skilled_meeting-transcriber-app"
    static let thirdPartyNoticePath = "THIRD-PARTY-NOTICES"
    static let noticesTitle = "All notices"
    static let thirdPartySectionTitle = "Third-party notices"
    static let modelTermsSectionTitle = "Model terms"
    static let modelTermsSectionID = "model-terms"

    /// Acknowledgements the About page's Licenses card already names, so its list does not repeat them.
    static let licensesCardIDs: Set<String> = ["app", "inherited-code"]

    static let noticeIntro = """
    Skilled Transcriber is based on work by Pranav Hari, MIT. The app and its own code are \
    licensed under the Apache License 2.0, Copyright (c) 2026 Michel Kerkmeester, and the \
    inherited code keeps its MIT notice. Third-party components remain under their own \
    licenses, and downloaded models remain subject to their own model terms. Full notices \
    are collected in THIRD-PARTY-NOTICES and in the bundled license files.
    """

    static let appLicenseText = """
    Apache License, Version 2.0

    Copyright (c) 2026 Michel Kerkmeester

    Licensed under the Apache License, Version 2.0 (the "License");
    you may not use this software except in compliance with the License.
    You may obtain a copy of the License at

    http://www.apache.org/licenses/LICENSE-2.0

    Unless required by applicable law or agreed to in writing, software
    distributed under the License is distributed on an "AS IS" BASIS,
    WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
    See the License for the specific language governing permissions and
    limitations under the License. The full license text is the LICENSE file
    of the repository, and the NOTICE file there carries the upstream notice.
    """

    static let upstreamLicenseText = """
    MIT License

    Copyright (c) 2026 Pranav Hari

    Permission is hereby granted, free of charge, to any person obtaining a copy
    of this software and associated documentation files (the "Software"), to deal
    in the Software without restriction, including without limitation the rights
    to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
    copies of the Software, and to permit persons to whom the Software is
    furnished to do so, subject to the following conditions:

    The above copyright notice and this permission notice shall be included in all
    copies or substantial portions of the Software.

    THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
    IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
    FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
    AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
    LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
    OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
    SOFTWARE.
    """

    static let appLicense = AboutLicenseDocument(
        id: "app-license",
        title: "Skilled Transcriber license",
        summary: "Apache License 2.0, Copyright (c) 2026 Michel Kerkmeester",
        body: appLicenseText
    )

    static let upstreamLicense = AboutLicenseDocument(
        id: "upstream-license",
        title: "Inherited code license",
        summary: "Based on work by Pranav Hari, MIT, Copyright (c) 2026 Pranav Hari",
        body: upstreamLicenseText
    )

    private static let mlxSwiftNotice = AboutBundledNotice(
        subdirectory: "licenses",
        fileName: "MLX-Swift-MIT",
        fileExtension: "txt"
    )
    private static let mlxSwiftLMNotice = AboutBundledNotice(
        subdirectory: "licenses",
        fileName: "MLX-Swift-LM-MIT",
        fileExtension: "txt"
    )
    private static let swiftTransformersNotice = AboutBundledNotice(
        subdirectory: "licenses",
        fileName: "Swift-Transformers-Apache-2.0",
        fileExtension: "txt"
    )
    private static let xgrammarLicense = AboutBundledNotice(
        subdirectory: "licenses",
        fileName: "XGrammar-Apache-2.0",
        fileExtension: "txt"
    )
    private static let xgrammarNotice = AboutBundledNotice(
        subdirectory: "licenses",
        fileName: "XGrammar-NOTICE",
        fileExtension: "txt"
    )
    private static let phononLicense = AboutBundledNotice(
        subdirectory: "licenses",
        fileName: "Phonon-2.5-CC-BY-4.0",
        fileExtension: "txt"
    )
    private static let phononNotice = AboutBundledNotice(
        subdirectory: "licenses",
        fileName: "Phonon-2.5-NOTICE",
        fileExtension: "txt"
    )
    private static let interFontLicense = AboutBundledNotice(
        subdirectory: "fonts",
        fileName: "OFL",
        fileExtension: "txt"
    )

    static let acknowledgements: [AboutAcknowledgement] = [
        AboutAcknowledgement(
            id: "app",
            group: .appAndUpstream,
            name: "Skilled Transcriber",
            summary: "The app and its own code in this repository.",
            license: "Apache-2.0",
            copyright: "Copyright (c) 2026 Michel Kerkmeester"
        ),
        AboutAcknowledgement(
            id: "inherited-code",
            group: .appAndUpstream,
            name: "Inherited code by Pranav Hari",
            summary: "The open-source macOS app this fork is based on. MIT license.",
            license: "MIT",
            copyright: "Copyright (c) 2026 Pranav Hari",
            noticePath: "LICENSE"
        ),
        AboutAcknowledgement(
            id: "fluid-audio-qwen3-asr",
            group: .vendored,
            name: "FluidAudio Qwen3 ASR",
            summary: "Vendored CoreML Qwen3 speech recognition sources, copied from FluidAudio v0.15.1 and renamed with the TranscriberQwen3 prefix.",
            license: "Apache-2.0",
            copyright: "FluidAudio v0.15.1 (ASR/Qwen3/)",
            noticePath: "native/sources/transcriber-core/qwen3-asr/LICENSE-Apache-2.0"
        ),
        AboutAcknowledgement(
            id: "ai-elements",
            group: .vendored,
            name: "AI Elements Swift",
            summary: "AI Elements for SwiftUI, adapted from Vercel AI Elements (Copyright 2023 Vercel, Inc.) and rewritten for SwiftUI by Pranav Hari and contributors.",
            license: "Apache-2.0",
            copyright: "Copyright 2026 Pranav Hari and contributors; Copyright 2023 Vercel, Inc.",
            noticePath: "native/sources/native-app/resources/licenses/AI-Elements-NOTICE.txt"
        ),
        AboutAcknowledgement(
            id: "phosphor",
            group: .vendored,
            name: "Phosphor Icons",
            summary: "SVG-to-SwiftUI converted icon artwork in the design system icon atoms.",
            license: "MIT",
            copyright: "Copyright (c) 2023 Phosphor Icons",
            noticePath: "native/sources/native-app/resources/licenses/Phosphor-Icons-MIT.txt"
        ),
        AboutAcknowledgement(
            id: "gemma-audio-port",
            group: .vendored,
            name: "Gemma audio evaluation port",
            summary: "Native Swift port of the Apache-2.0 Hugging Face Transformers Gemma4 audio reference algorithm.",
            license: "Apache-2.0",
            copyright: "Copyright 2018- The Hugging Face team; HuggingFace/Google 2026",
            noticePath: "native/sources/gemma-audio-evaluation/LICENSE"
        ),
        AboutAcknowledgement(
            id: "transcriber-llm-wrapper",
            group: .vendored,
            name: "transcriber-llm wrapper (LLM.swift)",
            summary: "Local wrapper around the pinned obra/LLM.swift fork with a generation budget patch.",
            license: "MIT",
            copyright: "Copyright (c) 2023 eastriver",
            noticePath: "native/sources/transcriber-llm/LICENSE"
        ),
        AboutAcknowledgement(
            id: "meeting-transcriber-vocabulary",
            group: .vendored,
            name: "Meeting Transcriber vocabulary prompt",
            summary: "Adapted prompt token budget rule from Meeting Transcriber (github.com/pasrom/meeting-transcriber).",
            license: "MIT",
            copyright: "Copyright (c) 2025 pasrom"
        ),
        AboutAcknowledgement(
            id: "whisper-segment-seeker",
            group: .vendored,
            name: "WhisperKit SegmentSeeker adaptation",
            summary: "Adapted alignment and token-span handling from WhisperKit.",
            license: "MIT",
            copyright: "Copyright (c) 2024 argmax, inc."
        ),
        AboutAcknowledgement(
            id: "xgrammar",
            group: .vendored,
            name: "XGrammar",
            summary: "Constrained tool generation runtime with its Apache-2.0 license and NOTICE bundled with the app.",
            license: "Apache-2.0",
            copyright: "Copyright (c) 2024 by XGrammar Contributors",
            noticePath: "native/sources/native-app/resources/licenses/XGrammar-Apache-2.0.txt",
            bundledNotices: [xgrammarLicense, xgrammarNotice]
        ),
        AboutAcknowledgement(
            id: "package-dtln-aec-coreml",
            group: .packages,
            name: "dtln-aec-coreml",
            summary: "Audio echo cancellation and diarization support model package.",
            license: "MIT",
            copyright: "Copyright (c) 2026 Anthropic",
            packageIdentity: "dtln-aec-coreml"
        ),
        AboutAcknowledgement(
            id: "package-eventsource",
            group: .packages,
            name: "EventSource",
            summary: "Server-sent event client for Swift.",
            license: "MIT",
            copyright: "Copyright 2025 Mattt",
            packageIdentity: "eventsource"
        ),
        AboutAcknowledgement(
            id: "package-fluidaudio",
            group: .packages,
            name: "FluidAudio",
            summary: "CoreML speech models and inference stack for Parakeet, Qwen3 ASR, Silero VAD and speaker diarization.",
            license: "Apache-2.0",
            copyright: "FluidInference",
            noticePath: "NOTICE",
            packageIdentity: "fluidaudio"
        ),
        AboutAcknowledgement(
            id: "package-h",
            group: .packages,
            name: "h",
            summary: "Swift package helper library.",
            license: "Apache-2.0",
            copyright: "diana ma (@tayloraswift)",
            packageIdentity: "h"
        ),
        AboutAcknowledgement(
            id: "package-llm-swift",
            group: .packages,
            name: "LLM.swift",
            summary: "Local GGUF inference dependency behind the transcriber-llm wrapper.",
            license: "MIT",
            copyright: "Copyright (c) 2023 eastriver; obra fork",
            noticePath: "native/sources/transcriber-llm/LICENSE",
            packageIdentity: "llm.swift"
        ),
        AboutAcknowledgement(
            id: "package-mlx-audio-swift",
            group: .packages,
            name: "mlx-audio-swift",
            summary: "Speech model implementations for MLX Swift.",
            license: "MIT",
            copyright: "Copyright (c) 2025 Prince Canuma",
            packageIdentity: "mlx-audio-swift"
        ),
        AboutAcknowledgement(
            id: "package-mlx-swift",
            group: .packages,
            name: "MLX Swift",
            summary: "Native Apple-silicon machine learning inference for Gemma and Bodhan runtimes.",
            license: "MIT",
            copyright: "Copyright (c) 2023 ml-explore",
            noticePath: "native/sources/native-app/resources/licenses/MLX-Swift-MIT.txt",
            packageIdentity: "mlx-swift",
            bundledNotices: [mlxSwiftNotice]
        ),
        AboutAcknowledgement(
            id: "package-mlx-swift-lm",
            group: .packages,
            name: "MLX Swift LM",
            summary: "Language-model inference and speculative decoding for MLX Swift.",
            license: "MIT",
            copyright: "Copyright (c) 2024 ml-explore",
            noticePath: "native/sources/native-app/resources/licenses/MLX-Swift-LM-MIT.txt",
            packageIdentity: "mlx-swift-lm",
            bundledNotices: [mlxSwiftLMNotice]
        ),
        AboutAcknowledgement(
            id: "package-sparkle",
            group: .packages,
            name: "Sparkle",
            summary: "Software update framework for macOS.",
            license: "MIT",
            copyright: "Copyright (c) 2006-2013 Andy Matuschak and other listed contributors",
            packageIdentity: "sparkle"
        ),
        AboutAcknowledgement(
            id: "package-swift-argument-parser",
            group: .packages,
            name: "Swift Argument Parser (swift-argument-parser)",
            summary: "Command-line argument handling for transcriber-cli.",
            license: "Apache-2.0",
            copyright: "swift-argument-parser contributors",
            packageIdentity: "swift-argument-parser"
        ),
        AboutAcknowledgement(
            id: "package-swift-asn1",
            group: .packages,
            name: "SwiftASN1",
            summary: "ASN.1 encoding and decoding for Swift.",
            license: "Apache-2.0",
            copyright: "Copyright 2022 The SwiftASN1 Project",
            packageIdentity: "swift-asn1"
        ),
        AboutAcknowledgement(
            id: "package-swift-atomics",
            group: .packages,
            name: "Swift Atomics",
            summary: "Atomic operations for Swift.",
            license: "Apache-2.0 with Swift Runtime Library Exception",
            copyright: "Swift Atomics contributors",
            packageIdentity: "swift-atomics"
        ),
        AboutAcknowledgement(
            id: "package-swift-collections",
            group: .packages,
            name: "Swift Collections",
            summary: "Collection data structures for Swift.",
            license: "Apache-2.0",
            copyright: "Swift Collections contributors",
            packageIdentity: "swift-collections"
        ),
        AboutAcknowledgement(
            id: "package-swift-crypto",
            group: .packages,
            name: "Swift Crypto",
            summary: "Cross-platform cryptographic APIs for Swift.",
            license: "Apache-2.0",
            copyright: "Copyright 2019 The SwiftCrypto Project",
            packageIdentity: "swift-crypto"
        ),
        AboutAcknowledgement(
            id: "package-swift-huggingface",
            group: .packages,
            name: "Swift Hugging Face",
            summary: "Hugging Face Hub client for Swift.",
            license: "Apache-2.0",
            copyright: "Hugging Face",
            packageIdentity: "swift-huggingface"
        ),
        AboutAcknowledgement(
            id: "package-swift-jinja",
            group: .packages,
            name: "Swift Jinja",
            summary: "Jinja template engine for Swift.",
            license: "Apache-2.0",
            copyright: "Hugging Face",
            packageIdentity: "swift-jinja"
        ),
        AboutAcknowledgement(
            id: "package-swift-numerics",
            group: .packages,
            name: "Swift Numerics",
            summary: "Numerical APIs for Swift.",
            license: "Apache-2.0",
            copyright: "Swift Numerics contributors",
            packageIdentity: "swift-numerics"
        ),
        AboutAcknowledgement(
            id: "package-swift-png",
            group: .packages,
            name: "Swift PNG",
            summary: "PNG decoding and encoding for Swift.",
            license: "Apache-2.0; examples public domain",
            copyright: "diana ma (@tayloraswift) and contributors",
            packageIdentity: "swift-png"
        ),
        AboutAcknowledgement(
            id: "package-swift-syntax",
            group: .packages,
            name: "Swift Syntax",
            summary: "Swift syntax tree library used by source tooling.",
            license: "Apache-2.0",
            copyright: "Swift Syntax contributors",
            packageIdentity: "swift-syntax"
        ),
        AboutAcknowledgement(
            id: "package-swift-transformers",
            group: .packages,
            name: "Hugging Face Swift Transformers",
            summary: "Native Swift tokenization for the MLX models.",
            license: "Apache-2.0",
            copyright: "Copyright 2022 Hugging Face SAS",
            noticePath: "native/sources/native-app/resources/licenses/Swift-Transformers-Apache-2.0.txt",
            packageIdentity: "swift-transformers",
            bundledNotices: [swiftTransformersNotice]
        ),
        AboutAcknowledgement(
            id: "package-swiftterm",
            group: .packages,
            name: "SwiftTerm",
            summary: "Terminal view for the Agent terminal screen.",
            license: "MIT",
            copyright: "Copyright (c) 2019-2026 Miguel de Icaza and listed contributors",
            noticePath: "NOTICE",
            packageIdentity: "swiftterm"
        ),
        AboutAcknowledgement(
            id: "package-whisperkit",
            group: .packages,
            name: "WhisperKit",
            summary: "Swift Whisper inference on CoreML and the Neural Engine.",
            license: "MIT",
            copyright: "Copyright (c) 2024 argmax, inc.",
            packageIdentity: "whisperkit"
        ),
        AboutAcknowledgement(
            id: "package-yyjson",
            group: .packages,
            name: "yyjson",
            summary: "Fast JSON library for C.",
            license: "MIT",
            copyright: "Copyright (c) 2020 YaoYuan",
            packageIdentity: "yyjson"
        ),
        AboutAcknowledgement(
            id: "package-zipfoundation",
            group: .packages,
            name: "ZIPFoundation",
            summary: "ZIP archive support for Swift.",
            license: "MIT",
            copyright: "Copyright (c) 2017-2025 Thomas Zoechling",
            noticePath: "native/sources/transcriber-core/resources/ZIPFoundation-LICENSE.txt",
            packageIdentity: "zipfoundation"
        ),
        AboutAcknowledgement(
            id: "localvqe",
            group: .models,
            name: "LocalVQE by localai-org",
            summary: "On-device acoustic echo cancellation runtime and model; built from the pinned localai-org/LocalVQE ref and staged in the app bundle.",
            license: "Apache-2.0",
            copyright: "Copyright 2024-2026 Richard Sherwood Palethorpe"
        ),
        AboutAcknowledgement(
            id: "ggml",
            group: .models,
            name: "ggml runtime",
            summary: "Tensor runtime libraries bundled with the LocalVQE runtime.",
            license: "MIT",
            copyright: "ggml contributors"
        ),
        AboutAcknowledgement(
            id: "parakeet",
            group: .models,
            name: "Parakeet models (Unified, v2, v3, Redux, Realtime EOU)",
            summary: "CoreML Parakeet speech models by FluidInference, based on NVIDIA Parakeet TDT models. Parakeet Redux by Moondream was converted by FluidInference and is used without further modification.",
            license: "CC-BY-4.0",
            copyright: "Moondream, NVIDIA and FluidInference",
            noticePath: "NOTICE"
        ),
        AboutAcknowledgement(
            id: "phonon",
            group: .models,
            name: "Phonon-2.5 by Fermion Research",
            summary: "CC-BY-4.0 model weights based on NVIDIA Parakeet TDT 0.6B v3, with a Core ML conversion and bundled runtime dependency notices.",
            license: "CC-BY-4.0",
            copyright: "Copyright 2026 Fermion Research; NVIDIA Corporation",
            noticePath: "native/sources/native-app/resources/licenses/Phonon-2.5-NOTICE.txt",
            bundledNotices: [phononLicense, phononNotice]
        ),
        AboutAcknowledgement(
            id: "medasr",
            group: .models,
            name: "MedASR by Google",
            summary: "English medical dictation model under Google's HAI-DEF Terms of Use and Prohibited Use Policy. Terms acceptance is required in Models or the CLI; the app's Apache-2.0 license does not replace them.",
            license: "Google HAI-DEF Terms of Use and Prohibited Use Policy",
            copyright: "Google LLC",
            noticePath: "native/sources/transcriber-core/resources/med-asr/LICENSE.txt"
        ),
        AboutAcknowledgement(
            id: "whisper",
            group: .models,
            name: "Whisper models",
            summary: "OpenAI Whisper speech models converted for Core ML and served through WhisperKit.",
            license: "MIT",
            copyright: "OpenAI; Core ML conversion by Argmax",
            noticePath: "NOTICE"
        ),
        AboutAcknowledgement(
            id: "qwen3-asr-model",
            group: .models,
            name: "Qwen3 ASR",
            summary: "Multilingual Qwen3-ASR speech model converted for Core ML by FluidInference.",
            license: "Apache-2.0",
            copyright: "Qwen team and FluidInference"
        ),
        AboutAcknowledgement(
            id: "nemotron",
            group: .models,
            name: "Nemotron 3.5 ASR",
            summary: "NVIDIA streaming multilingual speech model converted for Core ML by FluidInference.",
            license: "OpenMDW 1.1",
            copyright: "NVIDIA"
        ),
        AboutAcknowledgement(
            id: "sensevoice",
            group: .models,
            name: "SenseVoice Small",
            summary: "Compact multilingual speech model converted for Core ML by FluidInference.",
            license: "SenseVoice model license",
            copyright: "FunAudioLLM"
        ),
        AboutAcknowledgement(
            id: "cohere",
            group: .models,
            name: "Cohere Transcribe 2B",
            summary: "Multilingual speech model converted for Core ML.",
            license: "Apache-2.0",
            copyright: "CohereLabs"
        ),
        AboutAcknowledgement(
            id: "bodhan",
            group: .models,
            name: "Bodhan Core and Flex",
            summary: "Indic and English speech models with Core ML and MLX conversions.",
            license: "Indic Open Model License v1",
            copyright: "Bodhan AI"
        ),
        AboutAcknowledgement(
            id: "gemma",
            group: .models,
            name: "Gemma 4 E2B and E4B",
            summary: "On-device audio and text models from Google via MLX Community conversions and fine-tunes.",
            license: "Gemma 4 license",
            copyright: "Google and MLX Community"
        ),
        AboutAcknowledgement(
            id: "granite-voxtral",
            group: .models,
            name: "Granite Speech 4.1 and Voxtral Mini",
            summary: "Optional MLX Speech models downloaded on demand.",
            license: "Apache-2.0",
            copyright: "IBM and Mistral AI"
        ),
        AboutAcknowledgement(
            id: "cleanup-cotypist",
            group: .models,
            name: "Cleanup and Cotypist models",
            summary: "Fine-tuned Qwen, LFM, Gemma and s1-mini models downloaded on demand for cleanup and typeahead; each model card governs its terms.",
            license: "Qwen 3.5 Apache-2.0; LFM 1.0; Gemma 4 license; and s1-mini license",
            copyright: "Qwen, LiquidAI, Google and superwhisper"
        ),
        AboutAcknowledgement(
            id: "inter",
            group: .assets,
            name: "Inter by the Inter Project Authors",
            summary: "The app typeface, copied unchanged from Inter 4.1.",
            license: "SIL Open Font License 1.1",
            copyright: "Copyright (c) 2016 The Inter Project Authors (https://github.com/rsms/inter)",
            noticePath: "native/sources/native-app/resources/fonts/OFL.txt",
            bundledNotices: [interFontLicense]
        )
    ]

    static let modelTerms: [AboutModelTerms] = [
        AboutModelTerms(
            id: "medasr",
            name: "MedASR by Google",
            terms: "HAI-DEF Terms of Use and Prohibited Use Policy",
            urlString: "https://developers.google.com/health-ai-developer-foundations/terms"
        ),
        AboutModelTerms(
            id: "phonon",
            name: "Phonon-2.5 by Fermion Research",
            terms: "CC BY 4.0 attribution and notice",
            urlString: "https://creativecommons.org/licenses/by/4.0/"
        ),
        AboutModelTerms(
            id: "parakeet-redux",
            name: "Parakeet Redux by Moondream",
            terms: "CC BY 4.0 attribution and notice",
            urlString: "https://creativecommons.org/licenses/by/4.0/"
        ),
        AboutModelTerms(
            id: "localvqe",
            name: "LocalVQE by localai-org",
            terms: "Apache License 2.0",
            urlString: "https://github.com/localai-org/LocalVQE"
        )
    ]

    static func acknowledgements(in group: AboutAcknowledgement.Group) -> [AboutAcknowledgement] {
        acknowledgements.filter { $0.group == group }
    }

    /// The About page list in group order, without the entries the Licenses card already shows
    /// and without groups left empty, so the page reads as headed groups rather than one long run.
    static func aboutPageSections() -> [AboutAcknowledgementSection] {
        AboutAcknowledgement.Group.allCases.compactMap { group in
            let entries = acknowledgements(in: group).filter { !licensesCardIDs.contains($0.id) }
            return entries.isEmpty ? nil : AboutAcknowledgementSection(group: group, entries: entries)
        }
    }

    /// Every bundled license text keyed by its resource path, read once so the sheet never
    /// touches the bundle while it draws its rows.
    static func bundledNoticeTexts() -> [String: String] {
        var texts: [String: String] = [:]
        for entry in acknowledgements {
            for bundledNotice in entry.bundledNotices where texts[bundledNotice.resourcePath] == nil {
                if let text = noticeText(for: bundledNotice) {
                    texts[bundledNotice.resourcePath] = text
                }
            }
        }
        return texts
    }

    /// License files break their lines at 80 columns, which is wider than the sheet, so drawing
    /// them as is wraps every line twice. This joins the breaks inside each paragraph and keeps
    /// the blank lines between paragraphs, so the text wraps once, at the sheet's width.
    static func reflowedForDisplay(_ text: String) -> String {
        text.components(separatedBy: "\n\n")
            .map { paragraph in
                paragraph.split(separator: "\n")
                    .map { $0.trimmingCharacters(in: .whitespaces) }
                    .filter { !$0.isEmpty }
                    .joined(separator: " ")
            }
            .joined(separator: "\n\n")
    }

    static func noticeText(for bundledNotice: AboutBundledNotice) -> String? {
        guard let url = Bundle.module.url(
            forResource: bundledNotice.fileName,
            withExtension: bundledNotice.fileExtension,
            subdirectory: bundledNotice.subdirectory
        ) else { return nil }
        return try? String(contentsOf: url, encoding: .utf8)
    }

    static func fullNoticesText() -> String {
        var parts: [String] = [noticeIntro, appLicenseText, upstreamLicenseText]
        for entry in acknowledgements {
            var lines = [
                "\(entry.name) (\(entry.license))",
                entry.copyright,
                entry.summary
            ]
            if let noticePath = entry.noticePath {
                lines.append("Notice: \(noticePath)")
            }
            for bundledNotice in entry.bundledNotices {
                if let text = noticeText(for: bundledNotice) {
                    lines.append("\(bundledNotice.resourcePath)\n\(text)")
                }
            }
            parts.append(lines.joined(separator: "\n"))
        }
        let terms = modelTerms.map { "\($0.name): \($0.terms) (\($0.urlString))" }
        parts.append("Model terms\n" + terms.joined(separator: "\n"))
        return parts.joined(separator: "\n\n")
    }
}

// MARK: - 4. VERSION BLOCK AND NOTICES LAYOUT
/// One version card on the About page: the available or ready update, the version installed on
/// this Mac and the one action that invokes the existing updater directly.
struct AboutVersionBlock: Equatable {
    let title: String
    let installedLine: String
    let message: String?
    let updaterTitle: String?
    let updateAvailable: Bool
    let systemImage: String
    /// Whether the block shows the menu bar fallback guidance for a failed update check.
    var showsUpdateFallback = false
}

enum AboutVersionLogic {
    static let updaterTitle = "Open updater"

    static func block(installedVersion: String, status: SparkleUpdateStatus) -> AboutVersionBlock {
        let installed = "Installed on this Mac · v\(installedVersion)"
        switch status {
        case .available(let version):
            return AboutVersionBlock(title: "Version \(version) is available", installedLine: installed, message: nil,
                                     updaterTitle: updaterTitle, updateAvailable: true, systemImage: "arrow.down.circle")
        case .downloaded(let version):
            return AboutVersionBlock(title: "Version \(version) is ready to install", installedLine: installed,
                                     message: updaterTitle, updaterTitle: updaterTitle, updateAvailable: true,
                                     systemImage: "arrow.down.circle")
        case .installing(let version):
            return AboutVersionBlock(title: "Installing version \(version)", installedLine: installed,
                                     message: "The app may relaunch when installation finishes.",
                                     updaterTitle: updaterTitle, updateAvailable: true, systemImage: "arrow.down.circle")
        case .upToDate:
            return AboutVersionBlock(title: "Skilled Transcriber is up to date", installedLine: installed, message: nil,
                                     updaterTitle: nil, updateAvailable: false, systemImage: "checkmark.circle")
        case .checking:
            return AboutVersionBlock(title: "Checking for updates", installedLine: installed,
                                     message: "\(AppIdentity.displayName) is checking the appcast for the latest version.",
                                     updaterTitle: nil, updateAvailable: false,
                                     systemImage: "arrow.triangle.2.circlepath")
        case .busy(let message):
            return AboutVersionBlock(title: "Updater is busy", installedLine: installed, message: message,
                                     updaterTitle: updaterTitle, updateAvailable: false, systemImage: "clock.arrow.circlepath")
        case .disabled(let message):
            return AboutVersionBlock(title: "Updates are disabled", installedLine: installed, message: message,
                                     updaterTitle: updaterTitle, updateAvailable: false, systemImage: "minus.circle.fill")
        case .failed(let message):
            return AboutVersionBlock(title: "Update check failed", installedLine: installed, message: message,
                                     updaterTitle: updaterTitle, updateAvailable: false,
                                     systemImage: "exclamationmark.triangle.fill",
                                     showsUpdateFallback: true)
        case .idle:
            return AboutVersionBlock(title: "Installed on this Mac", installedLine: installed, message: nil,
                                     updaterTitle: nil, updateAvailable: false, systemImage: "info.circle")
        }
    }
}

/// One section of the notices sheet, named in the sheet header while it is the current section
/// and offered in the pinned jump menu.
struct AboutNoticesSection: Identifiable, Equatable {
    let id: String
    let title: String
}

enum AboutNoticesLayout {
    static let jumpTitle = "Jump to section"
    static let doneTitle = "Done"
    static let sections: [AboutNoticesSection] = [
        AboutNoticesSection(id: "app-license", title: AboutAcknowledgements.appLicense.title),
        AboutNoticesSection(id: "upstream-license", title: AboutAcknowledgements.upstreamLicense.title),
        AboutNoticesSection(id: "third-party", title: AboutAcknowledgements.thirdPartySectionTitle),
        AboutNoticesSection(id: AboutAcknowledgements.modelTermsSectionID, title: AboutAcknowledgements.modelTermsSectionTitle),
    ]

    /// The section the sheet header names: the section the sheet opened at or the one chosen in
    /// the jump menu. Manual scrolling leaves it unchanged.
    static func currentSection(anchor: String?) -> AboutNoticesSection {
        guard let anchor else { return sections[0] }
        if anchor == AboutAcknowledgements.modelTermsSectionID { return sections[3] }
        if anchor.hasPrefix("acknowledgement-") { return sections[2] }
        return sections.first { $0.id == anchor } ?? sections[0]
    }

    /// The jump menu's one section of section entries, printed through the shared action panel.
    static func jumpSections() -> [TranscriberActionSection] {
        [TranscriberActionSection(id: "notices", title: "Sections", actions: sections.map { section in
            TranscriberAction(id: section.id, title: section.title, symbol: "doc.text")
        })]
    }
}

struct AboutNoticesView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let focus: AboutNoticesFocus
    @State private var expandedNotices: Set<String>
    @State private var noticeTexts: [String: String] = [:]
    @State private var currentSectionID: String?
    @State private var showsJumpMenu = false

    init(focus: AboutNoticesFocus = .top, expandedNotices: Set<String> = []) {
        self.focus = focus
        _expandedNotices = State(initialValue: expandedNotices)
    }

    private var currentSection: AboutNoticesSection {
        AboutNoticesLayout.currentSection(anchor: currentSectionID ?? focus.scrollID)
    }

    var body: some View {
        ScrollViewReader { proxy in
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing16) {
                header(proxy: proxy)
                if showsJumpMenu {
                    jumpPanel(proxy: proxy)
                }

                Text(AboutAcknowledgements.noticeIntro)
                    .font(TranscriberTheme.callout())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)

                ScrollView {
                    VStack(alignment: .leading, spacing: TranscriberTheme.spacing24) {
                        noticeDocument(AboutAcknowledgements.appLicense)
                            .id("app-license")
                        noticeDocument(AboutAcknowledgements.upstreamLicense)
                            .id("upstream-license")

                        noticeSection(AboutAcknowledgements.thirdPartySectionTitle) {
                            ForEach(AboutAcknowledgements.acknowledgements) { entry in
                                acknowledgementRow(entry)
                                    .id(AboutNoticesFocus.anchorID(forAcknowledgement: entry.id))
                            }
                        }
                        .id("third-party")

                        noticeSection(AboutAcknowledgements.modelTermsSectionTitle) {
                            ForEach(AboutAcknowledgements.modelTerms) { term in
                                modelTermsRow(term)
                            }
                        }
                        .id(AboutAcknowledgements.modelTermsSectionID)
                    }
                    .padding(.bottom, TranscriberTheme.spacing24)
                }
                .onAppear {
                    if noticeTexts.isEmpty {
                        noticeTexts = AboutAcknowledgements.bundledNoticeTexts()
                    }
                    guard let anchor = focus.scrollID else { return }
                    currentSectionID = AboutNoticesLayout.currentSection(anchor: anchor).id
                    // Scroll after the loaded texts have laid out, so the anchor sits at the top.
                    DispatchQueue.main.async {
                        proxy.scrollTo(anchor, anchor: .top)
                    }
                }
            }
        }
        .padding(TranscriberTheme.spacing24)
        .frame(minWidth: rem(620), minHeight: rem(520))
        .background(TranscriberTheme.backgroundBase)
    }

    /// The pinned header: the current section in the title, the Jump to section trigger and Done
    /// with a comfortable target. Done stays visible while the notices scroll beneath it.
    private func header(proxy: ScrollViewProxy) -> some View {
        HStack(alignment: .center, spacing: TranscriberTheme.spacing12) {
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing2) {
                Text(AboutAcknowledgements.noticesTitle)
                    .font(TranscriberTheme.sectionHeading())
                    .foregroundStyle(TranscriberTheme.textTertiary)
                PageTitle(currentSection.title)
                    .accessibilityIdentifier("about.notices.currentSection")
            }
            Spacer(minLength: TranscriberTheme.spacing12)
            Button(AboutNoticesLayout.jumpTitle) {
                showsJumpMenu.toggle()
            }
            .buttonStyle(.transcriber(.secondary))
            .frame(minHeight: TranscriberTheme.controlHeight)
            .accessibilityIdentifier("about.notices.jump")
            // A read-only sheet: Escape closes it, as on the other Done sheets.
            Button(AboutNoticesLayout.doneTitle) { dismiss() }
                .buttonStyle(.transcriber(.secondary))
                .controlSize(TranscriberTheme.controlSize(.regular))
                .frame(minHeight: TranscriberTheme.controlHeight)
                .keyboardShortcut(.cancelAction)
                .accessibilityLabel("Done")
        }
    }

    /// The jump menu drawn by the shared action panel, offering every section of the notices.
    private func jumpPanel(proxy: ScrollViewProxy) -> some View {
        TranscriberActionPanel(sections: AboutNoticesLayout.jumpSections(),
                          selectedID: currentSection.id,
                          query: .constant(""),
                          onRun: { action in
            showsJumpMenu = false
            guard let section = AboutNoticesLayout.sections.first(where: { $0.id == action.id }) else { return }
            currentSectionID = section.id
            withAnimation(TranscriberMotion.animation(TranscriberMotion.navigation, reduceMotion: reduceMotion)) {
                proxy.scrollTo(section.id, anchor: .top)
            }
        })
        .frame(maxHeight: rem(220))
        .accessibilityIdentifier("about.notices.jumpPanel")
    }

    private func expansion(of resourcePath: String) -> Binding<Bool> {
        Binding(
            get: { expandedNotices.contains(resourcePath) },
            set: { isExpanded in
                if isExpanded {
                    expandedNotices.insert(resourcePath)
                } else {
                    expandedNotices.remove(resourcePath)
                }
            }
        )
    }

    @ViewBuilder
    private func noticeSection(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
            Text(title)
                .font(TranscriberTheme.sectionHeading())
                .foregroundStyle(TranscriberTheme.textTertiary)
                .padding(.leading, AboutAcknowledgementsMetrics.sectionHeadingLeadingInset)
                .accessibilityAddTraits(.isHeader)
            TranscriberCard(inset: TranscriberTheme.spacing16) {
                VStack(alignment: .leading, spacing: 0) {
                    content()
                }
            }
        }
    }

    @ViewBuilder
    private func noticeDocument(_ document: AboutLicenseDocument) -> some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
            Text(document.title)
                .font(TranscriberTheme.sectionHeading())
                .foregroundStyle(TranscriberTheme.textTertiary)
                .padding(.leading, AboutAcknowledgementsMetrics.sectionHeadingLeadingInset)
                .accessibilityAddTraits(.isHeader)
            TranscriberCard(inset: TranscriberTheme.spacing16) {
                VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
                    Text(document.summary)
                        .font(TranscriberTheme.body())
                        .foregroundStyle(TranscriberTheme.textPrimary)
                    Text(AboutAcknowledgements.reflowedForDisplay(document.body))
                        .font(TranscriberTheme.font(size: AboutAcknowledgementsMetrics.documentBodyFontSize, design: .monospaced))
                        .foregroundStyle(TranscriberTheme.textSecondary)
                        .textSelection(.enabled)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    @ViewBuilder
    private func acknowledgementRow(_ entry: AboutAcknowledgement) -> some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing4) {
            acknowledgementDetails(entry)
            ForEach(entry.bundledNotices, id: \.resourcePath) { bundledNotice in
                if let text = noticeTexts[bundledNotice.resourcePath] {
                    DisclosureGroup("Full license text: \(bundledNotice.resourcePath)", isExpanded: expansion(of: bundledNotice.resourcePath)) {
                        Text(text)
                            .font(TranscriberTheme.font(size: AboutAcknowledgementsMetrics.noticePathFontSize, design: .monospaced))
                            .foregroundStyle(TranscriberTheme.textSecondary)
                            .textSelection(.enabled)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.top, TranscriberTheme.spacing4)
                    }
                    .font(TranscriberTheme.callout())
                    .foregroundStyle(TranscriberTheme.accentText)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, TranscriberTheme.spacing8)
    }

    /// The name, license, copyright, summary and notice path read as one VoiceOver stop.
    @ViewBuilder
    private func acknowledgementDetails(_ entry: AboutAcknowledgement) -> some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing4) {
            HStack(alignment: .firstTextBaseline, spacing: TranscriberTheme.spacing8) {
                Text(entry.name)
                    .font(TranscriberTheme.headline())
                    .foregroundStyle(TranscriberTheme.textPrimary)
                Spacer(minLength: TranscriberTheme.spacing8)
                Text(entry.license)
                    .font(TranscriberTheme.metadata())
                    .foregroundStyle(TranscriberTheme.textTertiary)
                    .multilineTextAlignment(.trailing)
            }
            Text(entry.copyright)
                .font(TranscriberTheme.caption())
                .foregroundStyle(TranscriberTheme.textTertiary)
            Text(entry.summary)
                .font(TranscriberTheme.callout())
                .foregroundStyle(TranscriberTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            if let noticePath = entry.noticePath {
                Text("Notice: \(noticePath)")
                    .font(TranscriberTheme.font(size: AboutAcknowledgementsMetrics.noticePathFontSize, design: .monospaced))
                    .foregroundStyle(TranscriberTheme.textTertiary)
                    .textSelection(.enabled)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    /// A model's terms row: the inline terms and URL plus an Open link that leaves the app, drawn
    /// with the external link glyph so it reads apart from the inline disclosures above it.
    @ViewBuilder
    private func modelTermsRow(_ term: AboutModelTerms) -> some View {
        HStack(alignment: .top, spacing: TranscriberTheme.spacing12) {
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing4) {
                Text(term.name)
                    .font(TranscriberTheme.headline())
                    .foregroundStyle(TranscriberTheme.textPrimary)
                Text(term.terms)
                    .font(TranscriberTheme.callout())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                Text(term.urlString)
                    .font(TranscriberTheme.font(size: AboutAcknowledgementsMetrics.noticePathFontSize, design: .monospaced))
                    .foregroundStyle(TranscriberTheme.textTertiary)
                    .textSelection(.enabled)
            }
            .accessibilityElement(children: .combine)
            Spacer(minLength: TranscriberTheme.spacing12)
            Button {
                if let url = URL(string: term.urlString) {
                    NSWorkspace.shared.open(url)
                }
            } label: {
                HStack(spacing: TranscriberTheme.spacing4) {
                    Text("Open")
                    TranscriberIcon(.arrowUpRight, size: TranscriberTheme.glyphSmall)
                }
            }
            .buttonStyle(.transcriber(.secondary))
            .help("Opens \(term.name) terms in your browser")
            .accessibilityLabel("Open \(term.name) terms in browser")
            .accessibilityHint("External link, opens in your browser")
        }
        .padding(.vertical, TranscriberTheme.spacing8)
    }
}

// MARK: - ABOUT ACKNOWLEDGEMENTS METRICS
/// Local text sizes and insets for the acknowledgements list. The theme applies the window zoom
/// when it builds a font or reads a length.
private enum AboutAcknowledgementsMetrics {
    static let documentBodyFontSize: CGFloat = 12
    static let noticePathFontSize: CGFloat = 11

    static var sectionHeadingLeadingInset: CGFloat { rem(2) }
}
