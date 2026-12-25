// ───────────────────────────────────────────────────────────────
// MODULE: Folder Changes
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation

/// A content-free notice that a second process changed folders or their order.
public enum FolderChanges {
    public static let crossProcessDidChange = Notification.Name("com.skilled.transcriber.foldersChanged")

    public static func postAcrossProcesses(through poster: DictionaryChanges.Poster = DistributedNotificationCenter.default()) {
        poster.postNotificationName(crossProcessDidChange, object: nil, userInfo: nil, deliverImmediately: true)
    }
}
