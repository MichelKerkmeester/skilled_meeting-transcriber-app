// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Paths
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation

public enum TranscriberPaths {
    /// The one check behind everything a test or render host must keep away from: the person's
    /// folders, preferences, Keychain and login items, and the speakers. Always true in the shipped
    /// app and its command line, because both executables sit in the app bundle.
    public static let isPackagedProcess = isPackaged(executable: Bundle.main.executableURL)

    /// The Application Support folder of this process. Only a packaged app and the command line
    /// inside it use the real one, because that folder holds the person's library. A test runner
    /// or a loose build gets a folder of its own under the temporary directory.
    public static let applicationSupportRoot: URL = {
        if isPackagedProcess {
            return FileManager.default.homeDirectoryForCurrentUser
                .appendingPathComponent("Library/Application Support", isDirectory: true)
        }
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("transcriber-unpackaged-\(ProcessInfo.processInfo.processIdentifier)", isDirectory: true)
            .appendingPathComponent("Application Support", isDirectory: true)
        let accountLibrary = String(cString: getpwuid(getuid()).pointee.pw_dir) + "/Library/"
        precondition(!root.path.hasPrefix(accountLibrary), "A test host or a loose build would use the person's own folder \(root.path). Point TMPDIR outside ~/Library.")
        return root
    }()

    /// True when the executable sits directly in an app bundle's `Contents/MacOS` folder. A test
    /// runner inside Xcode's own bundle sits deeper, so it does not count.
    static func isPackaged(executable: URL?) -> Bool {
        containingAppBundle(executable: executable) != nil
    }

    /// The app bundle that contains the executable, symlinks resolved, when it is one of this
    /// product's apps. A command line tool inside `Contents/MacOS` shares its app's preferences
    /// domain and support folder. The path is resolved here rather than read from `Bundle.main`,
    /// because a tool started through a symlink may not have the app as its main bundle.
    public static func containingAppBundle(executable: URL? = Bundle.main.executableURL) -> Bundle? {
        guard let folder = executable?.resolvingSymlinksInPath().deletingLastPathComponent(),
              folder.lastPathComponent == "MacOS" else { return nil }
        let contents = folder.deletingLastPathComponent()
        let bundleURL = contents.deletingLastPathComponent()
        guard contents.lastPathComponent == "Contents", bundleURL.pathExtension == "app",
              let bundle = Bundle(url: bundleURL), let identifier = bundle.bundleIdentifier,
              identifier == "com.skilled.transcriber"
                || (identifier.hasPrefix("com.skilled.transcriber.")
                    && identifier != "com.skilled.transcriber.build.intermediate") else { return nil }
        return bundle
    }

    /// The support folder of the app that contains the executable, named the way that app names
    /// it in its Info.plist, so a bundled tool reads the config and consent of the same app.
    /// Nil when the executable sits in no app bundle of this product.
    public static func containingAppSupportDirectory(executable: URL? = Bundle.main.executableURL) -> URL? {
        guard let info = containingAppBundle(executable: executable)?.infoDictionary else { return nil }
        func name(_ key: String) -> String? {
            guard let value = info[key] as? String else { return nil }
            let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty ? nil : trimmed
        }
        return defaultSupportDirectoryURL(appName: name("TranscriberSupportDirectoryName")
            ?? name("CFBundleName") ?? "Skilled Transcriber")
    }

    public static func defaultSupportDirectoryURL(appName: String = "Skilled Transcriber") -> URL {
        applicationSupportRoot.appendingPathComponent(appName, isDirectory: true)
    }

    public static func defaultDatabaseURL(appName: String = "Skilled Transcriber") -> URL {
        defaultSupportDirectoryURL(appName: appName).appendingPathComponent("transcriber.db")
    }
}

public enum TranscriberNotifications {
    public static let dataDidChange = Notification.Name("com.skilled.transcriber.dataChanged")

    public static func postDataDidChange() {
        postDataDidChange(through: DistributedNotificationCenter.default())
    }

    /// Posted for immediate delivery, for the reason `DictionaryChanges` gives: the app is inactive
    /// while a command runs, and a notice that waits leaves it with rows the command already replaced.
    public static func postDataDidChange(through poster: DictionaryChanges.Poster) {
        poster.postNotificationName(dataDidChange, object: nil, userInfo: nil, deliverImmediately: true)
    }
}

/// The notice a second process (the command line) sends after it wrote the dictionary of
/// config.json, so the running app takes the new words in before its next save of any setting.
public enum DictionaryChanges {
    public static let crossProcessDidChange = Notification.Name("com.skilled.transcriber.dictionaryChanged")

    /// The one call the notice goes out through, so a test can read the delivery flag it carries.
    public protocol Poster {
        func postNotificationName(_ name: Notification.Name, object: String?, userInfo: [AnyHashable: Any]?, deliverImmediately: Bool)
    }

    /// Posted for immediate delivery because AppKit suspends distributed delivery while an app is
    /// inactive, and Transcriber sits in the menu bar, inactive while the command runs in Terminal. A
    /// suspendable notice would wait for the app to activate, and a save in between would write the
    /// app's older words over the ones the command already reported as written.
    public static func postAcrossProcesses(through poster: Poster = DistributedNotificationCenter.default()) {
        poster.postNotificationName(crossProcessDidChange, object: nil, userInfo: nil, deliverImmediately: true)
    }
}

extension DistributedNotificationCenter: DictionaryChanges.Poster {}
