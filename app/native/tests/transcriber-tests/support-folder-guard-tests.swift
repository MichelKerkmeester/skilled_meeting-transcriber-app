// ───────────────────────────────────────────────────────────────
// MODULE: Support Folder Guard Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import AVFoundation
import HeadlessPresentationTestSupport
import Testing
@testable import TranscriberApp
@testable import TranscriberCore

/// Stands in for the Foundation function in every file of this test target, because a name of the module
/// itself wins. The original answers with the folder of the account and cannot be replaced at run time.
func NSTemporaryDirectory() -> String {
    FileManager.default.temporaryDirectory.path + "/"
}

/// Stops a hand-run check before it looks for a model in the temporary home of this host, or downloads one that
/// goes away with it. A folder the person named passes, and the loader itself then names a file that is missing.
func requireLastingModelHome(_ folder: URL = FileManager.default.homeDirectoryForCurrentUser) throws {
    let host = FileManager.default.temporaryDirectory.deletingLastPathComponent().lastPathComponent
    guard !folder.pathComponents.contains(host) else { throw ModelHomeGoesAway() }
}

struct ModelHomeGoesAway: Error, CustomStringConvertible {
    var description: String { TranscriberTestHostModelsHint }
}

/// The real support folder holds a person's library, so no test process may resolve to it, and a
/// test run on a Mac in use must not be heard. `TestHostIsolation.m` enforces both at load.
@Suite("Support folder guard")
struct SupportFolderGuardTests {
    /// The account's own home. Foundation answers with the temporary one of this host.
    private let accountHome = URL(fileURLWithPath: String(cString: getpwuid(getuid()).pointee.pw_dir)).resolvingSymlinksInPath().path

    @Test("a test process never resolves its default folder, database or model stores inside the person's own home")
    func testHostStaysOutOfTheLiveFolder() throws {
        let support = try #require(FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first)
        let documents = try #require(FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first)
        for url in [TranscriberPaths.applicationSupportRoot, TranscriberPaths.defaultSupportDirectoryURL(),
                    TranscriberPaths.defaultDatabaseURL(), AppIdentity.supportDirectoryURL,
                    FileManager.default.homeDirectoryForCurrentUser, support, documents,
                    ManagedASRModelPlans.fluidAudioModelsRoot(), ManagedASRModelPlans.mlxSpeechModelsRoot(),
                    URL(fileURLWithPath: NSString("~/.config").expandingTildeInPath)] {
            for path in [url.path, url.resolvingSymlinksInPath().path] {
                #expect(!(path + "/").hasPrefix(accountHome + "/"), "\(path) is the person's own folder")
            }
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

    @Test("the kernel ends a process of the test host that opens a sealed path and keeps it from the system sounds")
    func sealHolds() throws {
        let sealed = TranscriberTestHostSealedPaths()
        let earlier = LegacyIdentityTable.self
        for path in ["Library/Application Support/Skilled Transcriber", "Library/Application Support/Skilled Transcriber Backups",
                     "Library/Application Support/Skilled Transcriber Migration", "Library/Application Support/\(earlier.supportDirectoryName)",
                     "Library/Application Support/FluidAudio", "Documents/huggingface", ".cache/transcriber", ".cache/\(earlier.cacheFolderName)",
                     ".config/transcriber", ".config/\(earlier.cacheFolderName)", "Library/Keychains/login.keychain-db",
                     "Library/Preferences/com.skilled.transcriber.plist", "Library/Preferences/\(earlier.bundleIdentifier).plist"] {
            #expect(sealed.contains("\(accountHome)/\(path)"), "\(path) is not sealed")
        }
        // The planted cases touch decoys only: a child that opens the folder, one that writes into it, one
        // that writes a sealed preference domain through macOS, and one that asks whether the folder is there.
        let decoy = try #require(sealed.last)
        #expect(decoy.contains("transcriber-test-host-decoy"))
        let planted = decoy + "/planted-\(UUID().uuidString)"
        // The signal that ended the command, 0 when it succeeded, else its status below 0.
        func status(_ command: String, _ arguments: String...) throws -> Int32 {
            let child = Process()
            child.executableURL = URL(fileURLWithPath: "/bin/sh")
            child.arguments = ["-c", "exec 2>/dev/null; " + command] + arguments
            child.standardOutput = FileHandle.nullDevice
            try child.run()
            child.waitUntilExit()
            let code = child.terminationStatus
            return child.terminationReason == .uncaughtSignal ? code : code > 128 ? code - 128 : -code
        }
        for command in [": < \"$0\"", ": > \"$1\"", "/usr/bin/defaults write \"$2\" planted 1"] {
            let killed = try status(command, decoy, planted, TranscriberTestHostDecoyDomain)
            #expect(killed == SIGKILL, "\(command) ended with \(killed)")
        }
        #expect(try status("/usr/bin/stat \"$0\"", decoy) < 0)
        // A domain without a file cannot end its reader, so this one asks for the app's own. It must
        // never answer: the reader is ended, or finds nothing on a Mac without the app.
        #expect(try status("/usr/bin/defaults read \"$0\"", "com.skilled.transcriber") != 0)
    }

    @Test("the general clipboard is one of this host's own, so a test never replaces what the person copied")
    func clipboardIsAStandIn() {
        // The name alone, because a write would already do the harm this guards against.
        #expect(NSPasteboard.general.name != .general)
        #expect(NSPasteboard.general.name == NSPasteboard.general.name)
    }

    @Test("a sound the app asks for is noted and silent, and one that goes around its output is caught")
    @MainActor
    func soundsStaySilent() throws {
        let sound = try #require(NSSound(named: "Tink"))
        let recorder = SoundOutput.Recorder()
        let escaped = TranscriberTestHostSoundsPlayed {
            SoundOutput.$recorder.withValue(recorder) {
                SoundOutput.beep()
                #expect(SoundOutput.play(sound, named: "Tink"))
            }
        }
        #expect(escaped == 0)
        #expect(recorder.requests == ["beep", "Tink"])
        // The planted cases: the same sound and two players without the app's output.
        #expect(TranscriberTestHostSoundsPlayed { sound.play() } == 1)
        let file = URL(fileURLWithPath: "/System/Library/Sounds/Tink.aiff")
        let player = try AVAudioPlayer(contentsOf: file)
        #expect(TranscriberTestHostSoundsPlayed { player.play() } == 1)
        let media = AVPlayer(url: file)
        #expect(TranscriberTestHostSoundsPlayed { media.play() } == 1)
        #expect(TranscriberTestHostSoundsPlayed { media.rate = 1 } == 1)
        #expect(TranscriberTestHostSoundsPlayed { media.playImmediately(atRate: 1) } == 1)
    }

    @Test("only the app's own output files reach a system sound call")
    func soundCallsStayBehindTheOutput() throws {
        let native = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        // The play calls of macOS take nothing or a time, whatever the variable is called. The app's own
        // players take a name, data or a sample.
        let call = try Regex(#"AudioServicesPlay|NSBeep\(|NSSound\.beep\(|\.play\(\s*(\)|at)|\.playImmediately\(|\.startSpeaking\(|\.speak\("#)
        for planted in ["clip.play()", "node?.play(at: nil)", "player.play(atTime: 1)", "media.playImmediately(atRate: 1)"] {
            #expect(planted.contains(call), "\(planted) would pass")
        }
        let files = try #require(FileManager.default.enumerator(at: native.appendingPathComponent("sources"), includingPropertiesForKeys: nil))
        var found: Set<String> = []
        for case let file as URL in files where file.pathExtension == "swift" {
            if try String(contentsOf: file, encoding: .utf8).contains(call) { found.insert(file.lastPathComponent) }
        }
        #expect(found == ["sound-controller.swift"])
    }

    @Test("every temporary file lies in one folder of this host, and that folder goes away when a host ends")
    func temporaryFilesGoAway() async throws {
        let folder = FileManager.default.temporaryDirectory
        #expect(folder.deletingLastPathComponent().lastPathComponent == "transcriber-test-host-\(getpid())")
        #expect(URL.temporaryDirectory == folder)
        #expect(NSTemporaryDirectory() == folder.path + "/")
        #expect(TranscriberPaths.applicationSupportRoot.path.hasPrefix(folder.path + "/"))

        // An exit test runs in a host of its own, which has ended when its result is here.
        let ended = try #require(await #expect(processExitsWith: .success, observing: [\.standardOutputContent]) {
            let folder = FileManager.default.temporaryDirectory
            try Data("left".utf8).write(to: folder.appendingPathComponent("left-\(UUID().uuidString).db"))
            print("temporary folder: \(folder.path)")
        })
        let output = String(decoding: ended.standardOutputContent, as: UTF8.self)
        let line = try #require(output.split(separator: "\n").first { $0.hasPrefix("temporary folder: ") })
        let left = URL(fileURLWithPath: String(line.dropFirst("temporary folder: ".count))).deletingLastPathComponent()
        #expect(left.lastPathComponent.hasPrefix("transcriber-test-host-"))
        #expect(left.lastPathComponent != "transcriber-test-host-\(getpid())")
        #expect(!FileManager.default.fileExists(atPath: left.path), "\(left.path) is still there")
    }

    @Test("a host removes what a crashed one left and nothing of a running one")
    func deadFoldersAreRemoved() throws {
        let child = Process()
        child.executableURL = URL(fileURLWithPath: "/usr/bin/true")
        try child.run()
        child.waitUntilExit()
        let dead = child.processIdentifier
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("dead-folders-\(UUID().uuidString)")
        let gone = ["transcriber-test-host-\(dead)", "transcriber-unpackaged-\(dead)"]
        let kept = ["transcriber-test-host-\(getpid())", "transcriber-unpackaged-\(getpid())", "transcriber-test-host-decoy",
                    "transcriber-test-host-\(dead)-notes", "other-\(dead)"]
        for name in gone + kept {
            let place = folder.appendingPathComponent(name).appendingPathComponent("Files")
            try FileManager.default.createDirectory(at: place, withIntermediateDirectories: true)
            try Data("left".utf8).write(to: place.appendingPathComponent("library.db"))
        }
        TranscriberTestHostRemoveDeadFolders(folder.path)
        #expect(try Set(FileManager.default.contentsOfDirectory(atPath: folder.path)) == Set(kept))
    }

    @Test("no source asks for the temporary folder past FileManager, which is where a host gets its own")
    func temporaryFolderHasOneSource() throws {
        let target = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
        let native = target.deletingLastPathComponent().deletingLastPathComponent()
        let anywhere = try Regex(#"NSTemporaryDirectory\b|\bconfstr\("#)
        // In this target the bare name is the stand-in above, so only a way around that one counts.
        let pastTheStandIn = try Regex(#"Foundation\.NSTemporaryDirectory\b|\bconfstr\("#)
        let bare = "NSTemporaryDirectory" + "()"
        #expect(bare.contains(anywhere))
        #expect(!bare.contains(pastTheStandIn))
        #expect(("Foundation." + bare).contains(pastTheStandIn))
        for folder in ["sources", "tests"] {
            let files = try #require(FileManager.default.enumerator(at: native.appendingPathComponent(folder), includingPropertiesForKeys: nil))
            for case let file as URL in files where file.pathExtension == "swift" {
                let call = file.deletingLastPathComponent().lastPathComponent == target.lastPathComponent ? pastTheStandIn : anywhere
                let found = try String(contentsOf: file, encoding: .utf8).contains(call)
                #expect(!found, "\(file.lastPathComponent) has to use FileManager.default.temporaryDirectory")
            }
        }
    }

    @Test("a hand-run check stops with the hint in the temporary home and runs in a home the person named")
    func modelHomeHasToLast() throws {
        let host = FileManager.default.temporaryDirectory.deletingLastPathComponent()
        let models = ".cache/transcriber/models/mlx-evaluation/planted"
        for home in [host, host.resolvingSymlinksInPath()].map({ $0.appendingPathComponent("Home") }) {
            for folder in [home, home.appendingPathComponent(models)] {
                #expect(throws: ModelHomeGoesAway.self) { try requireLastingModelHome(folder) }
            }
        }
        #expect(String(describing: ModelHomeGoesAway()) == TranscriberTestHostModelsHint)
        // A named home may lie in the temporary folder of the account, as the one in the README does.
        try requireLastingModelHome(host.deletingLastPathComponent().appendingPathComponent("tmp.planted/" + models))
    }

    @Test("preference domains, the Keychain and the login items are stand-ins")
    func settingsAreStandIns() throws {
        let name = "com.skilled.transcriber.guard-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defaults.set(true, forKey: "planted")
        defaults.synchronize()
        #expect(UserDefaults(suiteName: name)?.bool(forKey: "planted") == true)
        #expect(defaults.persistentDomain(forName: name)?["planted"] as? Bool == true)
        #expect(!FileManager.default.fileExists(atPath: "\(accountHome)/Library/Preferences/\(name).plist"))
        defaults.removePersistentDomain(forName: name)
        #expect(UserDefaults(suiteName: name)?.object(forKey: "planted") == nil)
        #expect(UserDefaults(suiteName: "com.skilled.transcriber")?.persistentDomain(forName: "com.skilled.transcriber")?.isEmpty ?? true)

        UserDefaults.standard.set(true, forKey: name)
        #expect(CFPreferencesCopyAppValue(name as CFString, kCFPreferencesCurrentApplication) == nil)
        UserDefaults.standard.removeObject(forKey: name)

        // The login Keychain is sealed, so a vault that reached it would end the host here.
        let vault = KeychainCredentialVault(supportDirectory: URL(fileURLWithPath: "/guard-\(UUID().uuidString)"))
        try vault.write(Data("planted".utf8), account: "guard")
        #expect(try vault.read("guard") == Data("planted".utf8))
        try vault.remove("guard")
        #expect(try vault.read("guard") == nil)

        let login = SystemLaunchAtLoginManager()
        try login.setEnabled(true)
        #expect(login.registrationState == .disabled)
    }
}
