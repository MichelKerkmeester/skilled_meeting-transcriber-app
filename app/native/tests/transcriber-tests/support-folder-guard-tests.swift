// ───────────────────────────────────────────────────────────────
// MODULE: Support Folder Guard Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import Testing
@testable import TranscriberApp
@testable import TranscriberCore

/// The real support folder holds a person's library, so no test process may resolve to it.
@Suite("Support folder guard")
struct SupportFolderGuardTests {
    @Test("a test process never resolves its default folder or database inside the person's own Library")
    func testHostStaysOutOfTheLiveFolder() {
        let library = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library").path + "/"
        for url in [TranscriberPaths.applicationSupportRoot, TranscriberPaths.defaultSupportDirectoryURL(),
                    TranscriberPaths.defaultDatabaseURL(), AppIdentity.supportDirectoryURL] {
            #expect(!url.path.hasPrefix(library), "\(url.path) is the person's own folder")
        }
    }

    @Test("only an executable of the packaged app resolves to the real folder")
    func packagedExecutables() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("packaged-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: folder) }
        func executable(_ identifier: String) throws -> URL {
            let contents = folder.appendingPathComponent("\(identifier).app/Contents")
            try FileManager.default.createDirectory(at: contents.appendingPathComponent("MacOS"), withIntermediateDirectories: true)
            let info = try PropertyListSerialization.data(fromPropertyList: ["CFBundleIdentifier": identifier], format: .xml, options: 0)
            try info.write(to: contents.appendingPathComponent("Info.plist"))
            return contents.appendingPathComponent("MacOS/transcriber-cli")
        }
        #expect(TranscriberPaths.isPackaged(executable: try executable("com.skilled.transcriber")))
        #expect(TranscriberPaths.isPackaged(executable: try executable("com.skilled.transcriber.dev.a")))
        #expect(!TranscriberPaths.isPackaged(executable: try executable("com.apple.dt.Xcode")))
        #expect(!TranscriberPaths.isPackaged(executable: folder.appendingPathComponent("transcriber-cli")))
        #expect(!TranscriberPaths.isPackaged(executable: nil))
    }
}
