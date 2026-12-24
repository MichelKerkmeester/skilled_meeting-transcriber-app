// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Zoom Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import Testing
@testable import TranscriberApp

// These suites never touch the process-wide `TranscriberTheme.zoom`, so they are safe in a parallel run.

@Suite("Zoom step ladder")
struct TranscriberZoomStepTests {
    @Test("the ladder runs from 67 to 200 percent in browser steps")
    func ladderValues() {
        #expect(TranscriberZoomStep.allCases.map(\.rawValue) == [67, 75, 80, 90, 100, 110, 125, 150, 175, 200])
        #expect(TranscriberZoomStep.actualSize == .percent100)
    }

    @Test("larger and smaller walk the ladder and stop only at its ends")
    func ladderWalk() {
        let steps = TranscriberZoomStep.allCases
        for (index, step) in steps.enumerated() {
            #expect(step.larger == (index + 1 < steps.count ? steps[index + 1] : nil))
            #expect(step.smaller == (index > 0 ? steps[index - 1] : nil))
        }
        #expect(TranscriberZoomStep.percent200.larger == nil)
        #expect(TranscriberZoomStep.percent67.smaller == nil)
    }

    @Test("actual size is exactly one, bit for bit")
    func actualSizeFactorIsExactlyOne() {
        #expect(TranscriberZoomStep.percent100.factor.bitPattern == (1.0 as CGFloat).bitPattern)
        #expect(TranscriberZoomStep.percent200.factor == 2)
        #expect(TranscriberZoomStep.percent125.factor == 1.25)
    }
}

@Suite("Fluid scale")
struct TranscriberFluidScaleTests {
    private func isolatedZoom() throws -> (TranscriberZoom, UserDefaults, String) {
        let name = "TranscriberFluidScaleTests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        return (TranscriberZoom(defaults: defaults), defaults, name)
    }

    @Test("the curve is flat, straight, flat, straight and flat", arguments: [
        (800.0, 90.0), (1000.0, 90.0), (1220.0, 95.0), (1440.0, 100.0), (1920.0, 100.0),
        (3840.0, 107.2), (5120.0, 112.0), (6000.0, 112.0),
    ])
    func curve(width: Double, percent: Double) {
        #expect(abs(Double(TranscriberFluidScale.percent(atWidth: CGFloat(width))) - percent) < 0.0001)
    }

    @Test("the scale is the nearest step of the curve, and exactly one over the designed widths", arguments: [
        (800.0, 90), (1000.0, 90), (1220.0, 96), (1440.0, 100), (1920.0, 100), (3840.0, 108),
        (5120.0, 112), (6000.0, 112),
    ])
    func steps(width: Double, percent: Int) {
        #expect(TranscriberFluidScale.scale(width: CGFloat(width)) == CGFloat(percent) / 100)
        #expect(TranscriberFluidScale.scale(width: 1600).bitPattern == (1.0 as CGFloat).bitPattern)
    }

    @Test("a width beside a border keeps the scale it has, a width past it does not")
    func hysteresis() {
        // The border between 98 and 100 lies at 1396 points.
        #expect(TranscriberFluidScale.scale(width: 1394) == 0.98)
        #expect(TranscriberFluidScale.scale(width: 1398) == 1)
        #expect(TranscriberFluidScale.scale(width: 1400, current: 0.98) == 0.98)
        #expect(TranscriberFluidScale.scale(width: 1406, current: 0.98) == 1)
        #expect(TranscriberFluidScale.scale(width: 1390, current: 1) == 1)
        #expect(TranscriberFluidScale.scale(width: 1386, current: 1) == 0.98)
        // A jump takes the new width's step, and both ends stay reachable.
        #expect(TranscriberFluidScale.scale(width: 6000, current: 0.9) == 1.12)
        #expect(TranscriberFluidScale.scale(width: 800, current: 1.12) == 0.9)
        #expect(TranscriberFluidScale.scale(width: 0, current: 1.04) == 1.04)
    }

    @Test("the factor is the operator's step times the scale, and only the step is stored")
    func stepAndScale() throws {
        let (zoom, defaults, name) = try isolatedZoom()
        defer { defaults.removePersistentDomain(forName: name) }
        zoom.followsWindowWidth = true
        zoom.windowWidthChanged(to: 1000)
        #expect(zoom.scale == 0.9)
        #expect(zoom.factor == 0.9)
        #expect(zoom.step == .percent100 && zoom.isActualSize)
        #expect(defaults.object(forKey: TranscriberZoom.preferenceKey) == nil)

        zoom.set(.percent150)
        #expect(abs(zoom.factor - 1.35) < 0.0001)
        #expect(defaults.integer(forKey: TranscriberZoom.preferenceKey) == 150)
        zoom.windowWidthChanged(to: 5120)
        #expect(abs(zoom.factor - 1.68) < 0.0001)
        #expect(zoom.step == .percent150)
        #expect(defaults.integer(forKey: TranscriberZoom.preferenceKey) == 150)
        zoom.reset()
        #expect(zoom.factor == 1.12)
    }

    @Test("a model the app did not turn on stays at scale 1 whatever the width")
    func offByDefault() throws {
        let (zoom, defaults, name) = try isolatedZoom()
        defer { defaults.removePersistentDomain(forName: name) }
        zoom.windowWidthChanged(to: 800)
        #expect(zoom.scale == 1)
        #expect(zoom.factor.bitPattern == (1.0 as CGFloat).bitPattern)
    }

    @Test("the scale alone never takes text under 11 points")
    func textFloor() {
        func size(_ points: CGFloat, step: CGFloat, scale: CGFloat) -> CGFloat {
            TranscriberFluidScale.textSize(points, factor: step * scale, stepFactor: step)
        }
        #expect(size(12, step: 1, scale: 0.9) == 11)
        #expect(size(11, step: 1, scale: 0.9) == 11)
        #expect(size(14, step: 1, scale: 0.9) == 14 * 0.9)
        // A role designed under the floor keeps its own size.
        #expect(size(10, step: 1, scale: 0.9) == 10)
        // The operator's own zoom goes under the floor as before, and the scale adds nothing.
        #expect(size(12, step: 0.9, scale: 0.9) == 12 * 0.9)
        #expect(size(12, step: 0.67, scale: 1) == 12 * 0.67)
        #expect(size(12, step: 1, scale: 1.12) == 12 * 1.12)
    }
}

@Suite("Zoom and the place of a list")
struct TranscriberZoomScrollPlaceTests {
    @Test("a list comes back to the very same place through every step, and shows the same row on the way")
    func placeThroughTheSteps() {
        let place = TranscriberZoomScrollPlace(offset: 60, factor: 1)
        #expect(place.offset(at: 1.5) == 90)
        #expect(abs(place.offset(at: 0.67) - 40.2) < 0.001)
        #expect(place.offset(at: 1) == 60)
        // A place chosen at 150 percent is exact there, whatever came between.
        let zoomed = TranscriberZoomScrollPlace(offset: 135, factor: 1.5)
        #expect(zoomed.offset(at: 1.5) == 135)
        #expect(abs(zoomed.offset(at: 1) - 90) < 0.001)
        #expect(TranscriberZoomScrollPlace().offset(at: 2) == 0)
    }
}

private final class NoticeBox: @unchecked Sendable {
    private let lock = NSLock()
    private var value = 0
    func bump() { lock.lock(); value += 1; lock.unlock() }
    var count: Int { lock.lock(); defer { lock.unlock() }; return value }
}

@Suite("Zoom persistence")
struct TranscriberZoomPersistenceTests {
    private func isolatedDefaults() throws -> (UserDefaults, String) {
        let name = "TranscriberZoomPersistenceTests-\(UUID().uuidString)"
        return (try #require(UserDefaults(suiteName: name)), name)
    }

    @Test("the stored key is the one earlier launches wrote")
    func storedKeyIsTheOnDiskContract() {
        #expect(TranscriberZoom.preferenceKey == "dashboard.zoom.v1")
    }

    @Test("a step that is copied in after the first read is used after a reload")
    func reloadReadsTheStoredStep() throws {
        let (defaults, name) = try isolatedDefaults()
        defer { defaults.removePersistentDomain(forName: name) }
        let zoom = TranscriberZoom(defaults: defaults)
        #expect(zoom.isActualSize)
        defaults.set(125, forKey: TranscriberZoom.preferenceKey)
        zoom.reload()
        #expect(zoom.step == .percent125)
        zoom.zoomIn()
        #expect(defaults.integer(forKey: TranscriberZoom.preferenceKey) == 150)
    }

    @Test("a step change posts the change notice once with the model, and a no-op posts none")
    func stepChangePostsOneNotice() throws {
        let (defaults, name) = try isolatedDefaults()
        defer { defaults.removePersistentDomain(forName: name) }
        let zoom = TranscriberZoom(defaults: defaults)
        let box = NoticeBox()
        let token = NotificationCenter.default.addObserver(
            forName: TranscriberZoom.didChangeNotification, object: zoom, queue: nil
        ) { _ in box.bump() }
        defer { NotificationCenter.default.removeObserver(token) }
        zoom.zoomIn()
        #expect(box.count == 1)
        zoom.set(.percent110)
        #expect(box.count == 1)
        zoom.set(.percent200)
        zoom.reset()
        #expect(box.count == 3)
        zoom.reset()
        #expect(box.count == 3)
    }

    @Test("a missing key opens at actual size")
    func missingKeyOpensAtActualSize() throws {
        let (defaults, name) = try isolatedDefaults()
        defer { defaults.removePersistentDomain(forName: name) }
        let zoom = TranscriberZoom(defaults: defaults)
        #expect(zoom.step == .percent100)
        #expect(zoom.factor == 1)
        #expect(zoom.isActualSize)
    }

    @Test("zooming in persists the new step for the next launch")
    func zoomInPersists() throws {
        let (defaults, name) = try isolatedDefaults()
        defer { defaults.removePersistentDomain(forName: name) }
        let zoom = TranscriberZoom(defaults: defaults)
        zoom.zoomIn()
        #expect(zoom.step == .percent110)
        #expect(defaults.integer(forKey: TranscriberZoom.preferenceKey) == 110)
        #expect(TranscriberZoom(defaults: defaults).step == .percent110)
    }

    @Test("zooming out persists the new step for the next launch")
    func zoomOutPersists() throws {
        let (defaults, name) = try isolatedDefaults()
        defer { defaults.removePersistentDomain(forName: name) }
        let zoom = TranscriberZoom(defaults: defaults)
        zoom.zoomOut()
        #expect(zoom.step == .percent90)
        #expect(TranscriberZoom(defaults: defaults).step == .percent90)
    }

    @Test("values that are not on the ladder open at actual size", arguments: [0, 95, 500, -100])
    func offLadderValuesOpenAtActualSize(stored: Int) throws {
        let (defaults, name) = try isolatedDefaults()
        defer { defaults.removePersistentDomain(forName: name) }
        defaults.set(stored, forKey: TranscriberZoom.preferenceKey)
        #expect(TranscriberZoom(defaults: defaults).step == .percent100)
    }

    @Test("a non-numeric stored value opens at actual size")
    func nonNumericValueOpensAtActualSize() throws {
        let (defaults, name) = try isolatedDefaults()
        defer { defaults.removePersistentDomain(forName: name) }
        defaults.set("huge", forKey: TranscriberZoom.preferenceKey)
        #expect(TranscriberZoom(defaults: defaults).step == .percent100)
    }

    @Test("every ladder value round trips through the store")
    func everyStepRoundTrips() throws {
        let (defaults, name) = try isolatedDefaults()
        defer { defaults.removePersistentDomain(forName: name) }
        for step in TranscriberZoomStep.allCases {
            defaults.set(step.rawValue, forKey: TranscriberZoom.preferenceKey)
            #expect(TranscriberZoom(defaults: defaults).step == step)
        }
    }

    @Test("reset writes actual size")
    func resetWritesActualSize() throws {
        let (defaults, name) = try isolatedDefaults()
        defer { defaults.removePersistentDomain(forName: name) }
        defaults.set(150, forKey: TranscriberZoom.preferenceKey)
        let zoom = TranscriberZoom(defaults: defaults)
        #expect(zoom.step == .percent150)
        zoom.reset()
        #expect(zoom.step == .percent100)
        #expect(defaults.integer(forKey: TranscriberZoom.preferenceKey) == 100)
    }

    @Test("the ends of the ladder ignore a further step and write nothing")
    func endsIgnoreFurtherSteps() throws {
        let (defaults, name) = try isolatedDefaults()
        defer { defaults.removePersistentDomain(forName: name) }
        defaults.set(200, forKey: TranscriberZoom.preferenceKey)
        let top = TranscriberZoom(defaults: defaults)
        #expect(!top.canZoomIn)
        #expect(top.canZoomOut)
        // A sentinel shows whether the no-op step wrote to the store.
        defaults.set("sentinel", forKey: TranscriberZoom.preferenceKey)
        top.zoomIn()
        #expect(top.step == .percent200)
        #expect(defaults.string(forKey: TranscriberZoom.preferenceKey) == "sentinel")

        defaults.set(67, forKey: TranscriberZoom.preferenceKey)
        let bottom = TranscriberZoom(defaults: defaults)
        #expect(!bottom.canZoomOut)
        #expect(bottom.canZoomIn)
        defaults.set("sentinel", forKey: TranscriberZoom.preferenceKey)
        bottom.zoomOut()
        #expect(bottom.step == .percent67)
        #expect(defaults.string(forKey: TranscriberZoom.preferenceKey) == "sentinel")
    }

    @Test("an unchanged step writes nothing")
    func unchangedStepWritesNothing() throws {
        let (defaults, name) = try isolatedDefaults()
        defer { defaults.removePersistentDomain(forName: name) }
        let zoom = TranscriberZoom(defaults: defaults)
        zoom.reset()
        zoom.set(.percent100)
        #expect(defaults.object(forKey: TranscriberZoom.preferenceKey) == nil)
    }

    @Test("an isolated store never changes the process-wide zoom")
    func isolatedStoreLeavesGlobalZoomAlone() throws {
        let (defaults, name) = try isolatedDefaults()
        defer { defaults.removePersistentDomain(forName: name) }
        let before = TranscriberTheme.zoom.step
        let zoom = TranscriberZoom(defaults: defaults)
        zoom.set(.percent175)
        #expect(TranscriberTheme.zoom.step == before)
        #expect(zoom !== TranscriberTheme.zoom)
    }
}
