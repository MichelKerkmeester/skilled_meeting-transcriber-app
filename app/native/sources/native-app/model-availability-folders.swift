// ───────────────────────────────────────────────────────────────
// MODULE: Model Availability Folders
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import TranscriberCore

/// The known model folders and the cheap look at their modification dates. The roots are the
/// ones the storage usage measures. A model downloaded or deleted from outside the app moves a
/// folder's date, so one stat per folder tells whether the availability scan is due again,
/// without reading the model files. The look runs off the main thread.
enum ModelAvailabilityFolders {
    /// The roots that hold the downloaded model files, the same ones the storage usage measures.
    static func roots(home: URL, support: URL, fluidAudio: URL) -> [URL] {
        [support.appendingPathComponent("Models", isDirectory: true),
         home.appendingPathComponent(".cache/transcriber/models", isDirectory: true),
         fluidAudio,
         home.appendingPathComponent("Documents/huggingface/models/argmaxinc/whisperkit-coreml", isDirectory: true)]
    }

    /// The roots of this Mac, for the look the controller runs.
    static var defaultRoots: [URL] {
        roots(home: FileManager.default.homeDirectoryForCurrentUser,
              support: AppIdentity.supportDirectoryURL,
              fluidAudio: ManagedASRModelPlans.fluidAudioModelsRoot())
    }

    /// The folders to watch: each root and the model folders directly inside it. A new or
    /// deleted model folder moves its root's date, and a change inside a model folder moves
    /// that folder's own date.
    static func folders(under roots: [URL], fileManager: FileManager = .default) -> [URL] {
        roots.flatMap { root in
            var folders = [root]
            if let children = try? fileManager.contentsOfDirectory(
                at: root, includingPropertiesForKeys: [.isDirectoryKey], options: []) {
                folders += children.filter { child in
                    (try? child.resourceValues(forKeys: [.isDirectoryKey]))?.isDirectory == true
                }
            }
            return folders
        }
    }

    /// One stat per folder: its modification date. A folder that is not there has no entry.
    static func modificationDates(of folders: [URL], fileManager: FileManager = .default) -> [URL: Date] {
        var dates: [URL: Date] = [:]
        for folder in folders {
            guard let attributes = try? fileManager.attributesOfItem(atPath: folder.path),
                  let date = attributes[.modificationDate] as? Date else { continue }
            dates[folder] = date
        }
        return dates
    }

    /// The look this Mac gives now, for the reader the controller injects.
    static func modificationDates() -> [URL: Date] {
        modificationDates(of: folders(under: defaultRoots))
    }

    /// Whether the look differs from the one the last scan recorded: a folder moved, appeared
    /// or went away. Nothing recorded yet means a scan is due, so no change is ever missed.
    static func changed(since recorded: [URL: Date]?, now: [URL: Date]) -> Bool {
        guard let recorded else { return true }
        guard recorded.count == now.count else { return true }
        return recorded.contains { folder, date in now[folder] != date }
    }
}
