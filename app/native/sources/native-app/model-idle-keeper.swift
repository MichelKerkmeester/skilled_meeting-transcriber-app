// ───────────────────────────────────────────────────────────────
// MODULE: Model Idle Keeper
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation

/// Lets go of the loaded speech models after a long pause without use, so the app
/// does not keep gigabytes of model weights in memory all day.
///
/// Every entry that loads, holds or uses a model begins a use here and ends it
/// when the entry returns, throws or is cancelled. The keeper counts the running
/// uses and remembers when the last one ended. After the idle interval without a
/// use it asks the foreground activity on the main actor, and only when the app is
/// not busy and no use began meanwhile it runs the release.
///
/// The clock is injected and reads the wall clock, so a sleeping Mac counts the
/// pause correctly: nothing runs while the Mac sleeps, and the check that was
/// scheduled before the sleep fires late after the wake and sees the full pause.
/// A use that starts during a release waits for the release to finish, so the
/// caller loads its model again afterwards. When the app is busy at the end of
/// the pause the keeper asks again later with a growing pause, never every second.
actor ModelIdleKeeper {
    typealias Clock = @Sendable () -> Date
    typealias ForegroundActivity = @MainActor @Sendable () -> Bool
    typealias Release = @Sendable () async -> Void

    struct Snapshot: Equatable, Sendable {
        let activeUseCount: Int
        let lastUseEndedAt: Date?
        let isReleasing: Bool
        let releaseCount: Int
        let busyRetryDelay: TimeInterval
    }

    private struct ReleaseOperation {
        let id: UUID
        let task: Task<Void, Never>
    }

    private let clock: Clock
    private let foregroundActivity: ForegroundActivity
    private let release: Release
    private let idleInterval: TimeInterval
    private let busyRetryInterval: TimeInterval
    private let maximumBusyRetryInterval: TimeInterval

    private var activeUseCount = 0
    private var lastUseEndedAt: Date?
    private var checkTask: Task<Void, Never>?
    private var releaseOperation: ReleaseOperation?
    private var releaseCount = 0
    private var busyRetryDelay: TimeInterval

    init(
        clock: @escaping Clock = { Date() },
        foregroundActivity: @escaping ForegroundActivity,
        release: @escaping Release,
        idleInterval: TimeInterval = 30 * 60,
        busyRetryInterval: TimeInterval = 60,
        maximumBusyRetryInterval: TimeInterval = 30 * 60
    ) {
        self.clock = clock
        self.foregroundActivity = foregroundActivity
        self.release = release
        self.idleInterval = idleInterval
        self.busyRetryInterval = busyRetryInterval
        self.maximumBusyRetryInterval = maximumBusyRetryInterval
        self.busyRetryDelay = busyRetryInterval
    }

    /// Begins one use of the models. A use that starts during a release waits for
    /// it first, so the caller loads its model again once the release has finished.
    func beginUse() async {
        if let operation = releaseOperation {
            await operation.task.value
            finishReleaseIfCurrent(operation.id)
        }
        activeUseCount += 1
        checkTask?.cancel()
        checkTask = nil
    }

    /// Ends one use. When the last running use ends, the idle pause starts here.
    func endUse() async {
        precondition(activeUseCount > 0, "Model use ended without a matching begin")
        activeUseCount -= 1
        guard activeUseCount == 0 else { return }
        lastUseEndedAt = clock()
        busyRetryDelay = busyRetryInterval
        scheduleCheck(after: idleInterval)
    }

    /// The idle check. The scheduled task calls it when the pause should be over,
    /// and tests call it directly after moving an invented clock.
    func checkIdle() async {
        guard activeUseCount == 0, releaseOperation == nil, let lastEnd = lastUseEndedAt else { return }
        let idle = clock().timeIntervalSince(lastEnd)
        guard idle >= idleInterval else {
            scheduleCheck(after: idleInterval - idle)
            return
        }
        // The answer runs on the main actor, and a use may begin while it waits.
        let busy = await MainActor.run { foregroundActivity() }
        guard activeUseCount == 0, releaseOperation == nil, lastUseEndedAt == lastEnd else { return }
        if busy {
            // A busy app is asked again later, with a growing pause, not every second.
            scheduleCheck(after: busyRetryDelay)
            busyRetryDelay = min(busyRetryDelay * 2, maximumBusyRetryInterval)
            return
        }
        startRelease()
    }

    func snapshot() -> Snapshot {
        Snapshot(
            activeUseCount: activeUseCount,
            lastUseEndedAt: lastUseEndedAt,
            isReleasing: releaseOperation != nil,
            releaseCount: releaseCount,
            busyRetryDelay: busyRetryDelay
        )
    }

    /// Stops the scheduled check, for a teardown that must not release anything.
    func cancelScheduledCheck() {
        checkTask?.cancel()
        checkTask = nil
    }

    private func scheduleCheck(after delay: TimeInterval) {
        checkTask?.cancel()
        checkTask = Task { [weak self] in
            do {
                try await Task.sleep(for: .seconds(max(delay, 0)))
            } catch {
                return
            }
            await self?.checkIdle()
        }
    }

    private func startRelease() {
        let id = UUID()
        let release = self.release
        releaseCount += 1
        let task = Task { [weak self] in
            await release()
            await self?.finishReleaseIfCurrent(id)
        }
        releaseOperation = ReleaseOperation(id: id, task: task)
    }

    private func finishReleaseIfCurrent(_ id: UUID) {
        if releaseOperation?.id == id {
            releaseOperation = nil
        }
    }
}
