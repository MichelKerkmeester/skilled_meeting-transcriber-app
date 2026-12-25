// ───────────────────────────────────────────────────────────────
// MODULE: Dictionary External Change Relay
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import TranscriberCore

/// Takes a dictionary or folder order another process wrote to config.json into the running
/// app's copy when that process posts its notice. The app saves its whole config from memory on
/// any setting change, so without this its next save would write its older values over the new ones.
@MainActor
final class DictionaryExternalChangeRelay {
    /// Registers the cross-process notice with the handler to run on the main actor and returns the
    /// token that cancels it. A test passes its own to capture the handler and call it directly.
    typealias Handler = @MainActor @Sendable () -> Void
    typealias Subscription = (_ handler: @escaping Handler) -> NSObjectProtocol?
    typealias Cancellation = (NSObjectProtocol) -> Void

    private weak var controller: TranscriberController?
    private let configURL: URL
    private let cancellation: Cancellation
    private let folderRefresh: FolderExternalChangeRelay.Refresh
    private var observer: NSObjectProtocol?
    private var folderObserver: NSObjectProtocol?

    /// The observer holds the controller weakly and not the relay, so dropping the relay without a
    /// stop still ends the listening through `deinit`. The controller read the file before this
    /// listens, and a notice posted in between reached nobody, so the file is checked once here.
    /// That check ignores ids: a stored word without an id gets a new random one on every read, so
    /// comparing ids would save the whole config at every launch with no command line write behind it.
    init(
        controller: TranscriberController,
        configURL: URL,
        distributed: DistributedNotificationCenter = .default(),
        subscription: Subscription? = nil,
        cancellation: Cancellation? = nil,
        folderSubscription: Subscription? = nil,
        folderRefresh: @escaping FolderExternalChangeRelay.Refresh = { $0.refreshLibrary() }
    ) {
        self.controller = controller
        self.configURL = configURL
        self.folderRefresh = folderRefresh
        self.observer = nil
        if let cancellation {
            self.cancellation = cancellation
        } else if subscription == nil {
            self.cancellation = { distributed.removeObserver($0) }
        } else {
            self.cancellation = { _ in }
        }
        let handler: Handler = { [weak self] in self?.handleNotice() }
        let subscribe = subscription ?? { handler in
            distributed.addObserver(
                forName: DictionaryChanges.crossProcessDidChange,
                object: nil,
                queue: .main
            ) { _ in
                MainActor.assumeIsolated { handler() }
            }
        }
        observer = subscribe(handler)
        let folderHandler: Handler = { [weak self] in self?.handleFolderNotice() }
        if let folderSubscription {
            folderObserver = folderSubscription(folderHandler)
        } else if subscription == nil {
            folderObserver = distributed.addObserver(
                forName: FolderChanges.crossProcessDidChange,
                object: nil,
                queue: .main
            ) { _ in
                MainActor.assumeIsolated { folderHandler() }
            }
        }
        Self.reload(configURL: configURL, into: controller, ignoringIDs: true)
        FolderExternalChangeRelay.reload(configURL: configURL, into: controller, refresh: folderRefresh)
    }

    deinit {
        if let observer { cancellation(observer) }
        if let folderObserver { cancellation(folderObserver) }
    }

    func stop() {
        if let observer {
            cancellation(observer)
            self.observer = nil
        }
        if let folderObserver {
            cancellation(folderObserver)
            self.folderObserver = nil
        }
    }

    private func handleFolderNotice() {
        guard folderObserver != nil, let controller else { return }
        FolderExternalChangeRelay.reload(configURL: configURL, into: controller, force: true, refresh: folderRefresh)
    }

    private func handleNotice() {
        guard observer != nil, let controller else { return }
        Self.reload(configURL: configURL, into: controller)
    }

    /// Reads only the dictionary of the file, with the strict decoder, and applies it through the
    /// same path a Dictionary screen edit takes. A file, key or value that cannot be read applies
    /// nothing, so a broken file never replaces the app's words with the built-in default. A list
    /// equal to the app's copy applies nothing either, so a notice alone never makes the app save.
    /// With `ignoringIDs` a list that differs from the app's copy only in ids also applies nothing.
    @discardableResult
    static func reload(configURL: URL, into controller: TranscriberController, ignoringIDs: Bool = false) -> Bool {
        guard let words = DictionaryConfigFile.readBack(configURL) else { return false }
        let held = controller.config.customWords
        let same = ignoringIDs ? sameContent(words, held) : words == held
        guard !same else { return false }
        controller.updateConfig { $0.customWords = words }
        return true
    }

    /// Every stored field of a word except its id, in order.
    private static func sameContent(_ lhs: [CustomWord], _ rhs: [CustomWord]) -> Bool {
        lhs.count == rhs.count && zip(lhs, rhs).allSatisfy { a, b in
            a.word == b.word
                && a.replacement == b.replacement
                && a.matchingThreshold == b.matchingThreshold
                && a.addedAt == b.addedAt
                && a.tags == b.tags
        }
    }
}
