// ───────────────────────────────────────────────────────────────
// MODULE: Mirror Host Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import CryptoKit
import Foundation
import Testing
@testable import TranscriberApp
@testable import TranscriberCore

/// Downloads come from the project's own release mirror. Only model groups whose licence does not
/// clear a copy on another host still name their publisher, and only in the model source table.
@Suite("mirror-host-tests")
struct MirrorHostTests {
    /// Model groups that stay with their publisher, with the ids the table holds for each.
    private static let pinned: [(group: String, ids: [String])] = [
        ("MedASR", [ModelSourceTable.medASR]),
        ("Cohere Transcribe conversion", [ModelSourceTable.cohereTranscribe]),
        ("Gemma 4", [ModelSourceTable.gemma4E2BLiteRT, ModelSourceTable.gemma4CleanupLiteRT, ModelSourceTable.gemma4CleanupMLX]),
        ("LFM 2.5", [ModelSourceTable.lfm25CleanupGGUF, ModelSourceTable.lfm25CleanupMLX]),
        ("Bodhan", [ModelSourceTable.bodhanCore, ModelSourceTable.bodhanFlex, ModelSourceTable.bodhanCoreInt8, ModelSourceTable.bodhanFlexInt8]),
        ("SenseVoice Small", [ModelSourceTable.senseVoiceSmall]),
        ("s1-mini", [ModelSourceTable.s1Mini]),
    ]

    /// The former hosts, put together from parts so a search for them never finds this file.
    private static let formerHosts: [String] = {
        let name = "mue" + "sli"
        return ["assets.\(name).works", "\(name).works", "\(name)-hq", "phequals7." + "github.io"]
    }()

    static func formerHost(in text: String) -> String? {
        let lowered = text.lowercased()
        return formerHosts.first { lowered.contains($0) }
    }

    @Test("no source, script or test names a former download host outside the model source table")
    func noFormerHostRemains() throws {
        let app = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
        var folders = ["native/sources", "native/tests", "scripts", "xcode", "docs"].map { app.appendingPathComponent($0) }
        // A gate copies the app folder alone. In the repository the scripts beside it count too.
        let repository = app.deletingLastPathComponent()
        if FileManager.default.fileExists(atPath: repository.appendingPathComponent("scripts/app.sh").path) {
            folders += ["scripts", "sk-cli--skilled-transcriber/scripts"].map { repository.appendingPathComponent($0) }
        }
        var read = 0
        for folder in folders {
            let files = FileManager.default.enumerator(at: folder, includingPropertiesForKeys: nil)
            while let file = files?.nextObject() as? URL {
                guard ["swift", "sh", "py", "json", "yml", "m", "h", "plist"].contains(file.pathExtension),
                      file.lastPathComponent != "model-source-table.swift",
                      let text = try? String(contentsOf: file, encoding: .utf8) else { continue }
                read += 1
                #expect(Self.formerHost(in: text) == nil, "\(file.lastPathComponent) names a former download host")
            }
        }
        #expect(read > 500)
        // The scan has to fail on a planted host, or a pass proves nothing.
        #expect(Self.formerHost(in: "let url = \"https://assets.Mue" + "sli.works/a\"") != nil)
    }

    @Test("pinned model groups keep their publisher, and every cleared model resolves to the mirror")
    func repositoriesResolveToTheirHost() {
        #expect(Self.pinned.map(\.group) == ["MedASR", "Cohere Transcribe conversion", "Gemma 4", "LFM 2.5", "Bodhan", "SenseVoice Small", "s1-mini"])
        for (group, ids) in Self.pinned {
            for id in ids {
                let url = ModelSourceTable.fileURL(repository: id, revision: "main", index: 0, path: "a.bin")
                #expect(url.host() == "huggingface.co", "\(group) left its publisher")
                #expect(!ModelSourceTable.isMirrored(id))
            }
        }
        #expect(ModelSourceTable.mirrorBaseURL.absoluteString == "https://github.com/MichelKerkmeester/skilled_meeting-transcriber-app/releases/download/downloads-identity-v1/")
        for model in [ManagedCleanupModel.qwen08, .qwen, .qwen08MLX, .qwenMLX,
                      CleanupModelRelease.qwen08V14.artifact, CleanupModelRelease.qwen2BV14.artifact] {
            #expect(model.files.allSatisfy { $0.remoteURL.absoluteString.hasPrefix(ModelSourceTable.mirrorBaseURL.absoluteString) })
        }
        #expect(CleanupModelCatalog.defaultURL.deletingLastPathComponent() == ModelSourceTable.mirrorBaseURL)
    }

    @Test("every manifest a model plan names sits in the mirror release and carries a pinned digest")
    func manifestsArePinned() {
        let names = ["parakeet-tdt-0.6b-v2", "parakeet-tdt-0.6b-v3", "parakeet-unified-en-0.6b", "openai_whisper-tiny", "openai_whisper-tiny.en",
                     "openai_whisper-small", "openai_whisper-small.en", "openai_whisper-medium.en", "openai_whisper-large-v3-v20240930_626MB", "phonon-2.5-coreml"]
        for name in names {
            let mirror = ModelSourceTable.mirror(for: name)
            #expect(mirror?.manifestURL.deletingLastPathComponent() == ModelSourceTable.mirrorBaseURL, "\(name)")
            #expect(mirror?.sha256.count == 64, "\(name)")
        }
        #expect(ModelSourceTable.mirror(for: "openai_whisper-base") == nil)
        #expect(ModelSourceTable.mirrorAssetName(slug: "a", index: 3, path: "Encoder.mlmodelc/weights/weight.bin") == "a__3__weight.bin")
    }

    @Test("a checksum list accepts its own files and refuses a changed one")
    func checksumList() throws {
        struct List: Codable, Equatable {
            struct Asset: Codable, Equatable { let name: String; let bytes: Int; let sha256: String }
            let tag: String
            let assets: [Asset]
        }
        func digest(_ data: Data) -> String { SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined() }
        let file = Data("weights".utf8)
        let text = #"{"tag": "downloads-identity-v1", "assets": [{"name": "a__0__model.bin", "bytes": 7, "sha256": "\#(digest(file))"}]}"#
        let list = try JSONDecoder().decode(List.self, from: Data(text.utf8))
        #expect(ModelSourceTable.mirrorBaseURL.lastPathComponent == list.tag)
        #expect(list.assets[0].bytes == file.count)
        #expect(list.assets[0].sha256 == digest(file))
        #expect(list.assets[0].sha256 != digest(Data("weightz".utf8)))
    }
}
