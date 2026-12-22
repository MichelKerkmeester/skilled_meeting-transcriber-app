// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Paths
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation

public enum TranscriberPaths {
    /// The Application Support folder of this process. Only a packaged app and the command line
    /// inside it use the real one, because that folder holds the person's library. A test runner
    /// or a loose build gets a folder of its own under the temporary directory.
    public static let applicationSupportRoot: URL = {
        if isPackaged(executable: Bundle.main.executableURL) {
            return FileManager.default.homeDirectoryForCurrentUser
                .appendingPathComponent("Library/Application Support", isDirectory: true)
        }
        return FileManager.default.temporaryDirectory
            .appendingPathComponent("transcriber-unpackaged-\(ProcessInfo.processInfo.processIdentifier)", isDirectory: true)
            .appendingPathComponent("Application Support", isDirectory: true)
    }()

    /// True when the executable sits directly in an app bundle's `Contents/MacOS` folder. A test
    /// runner inside Xcode's own bundle sits deeper, so it does not count.
    static func isPackaged(executable: URL?) -> Bool {
        guard let folder = executable?.resolvingSymlinksInPath().deletingLastPathComponent(),
              folder.lastPathComponent == "MacOS" else { return false }
        let contents = folder.deletingLastPathComponent()
        let bundle = contents.deletingLastPathComponent()
        guard contents.lastPathComponent == "Contents", bundle.pathExtension == "app",
              let identifier = Bundle(url: bundle)?.bundleIdentifier else { return false }
        return identifier == "com.skilled.transcriber" || (identifier.hasPrefix("com.skilled.transcriber.")
            && identifier != "com.skilled.transcriber.build.intermediate")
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
        DistributedNotificationCenter.default().post(name: dataDidChange, object: nil)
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
