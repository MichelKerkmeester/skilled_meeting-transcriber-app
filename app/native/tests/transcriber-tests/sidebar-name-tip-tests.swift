// ───────────────────────────────────────────────────────────────
// MODULE: Sidebar Name Tip Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import SwiftUI
import Testing
import TranscriberCore
@testable import TranscriberApp

@MainActor
@Suite("Sidebar name tip", .serialized)
struct SidebarNameTipTests {
    private let font = TranscriberTheme.nativeFont(size: 13)

    private func folder(_ id: Int64, _ name: String, parent: Int64? = nil) -> MeetingFolder {
        MeetingFolder(id: id, name: name, parentID: parent, createdAt: "")
    }

    @Test("a name is cut only when it needs more than its room")
    func cutNames() {
        let name = "Quarterly partner workshops"
        let width = (name as NSString).size(withAttributes: [.font: font]).width
        #expect(!SidebarNameTip.isCut(name, room: width, font: font))
        #expect(!SidebarNameTip.isCut(name, room: width - 0.4, font: font))
        #expect(SidebarNameTip.isCut(name, room: width - 1, font: font))
        #expect(!SidebarNameTip.isCut("", room: 0, font: font))
    }

    @Test("the folders above stand under the name")
    func details() {
        let folders = [folder(1, "Clients"), folder(2, "Design", parent: 1), folder(3, "Workshops", parent: 2)]
        #expect(SidebarNameTip.detail(for: folders[0], heldSelection: nil, in: folders) == nil)
        let path = MeetingsListLogic.folderPath(2, folders: folders) ?? ""
        #expect(path.contains("Clients") && path.contains("Design"))
        #expect(SidebarNameTip.detail(for: folders[2], heldSelection: nil, in: folders) == "In \(path)")
        #expect(SidebarNameTip.detail(for: folders[0], heldSelection: "Workshops", in: folders)
            == "Contains selected folder Workshops")
    }

    @Test("a cut name reports its rest and a whole one never does")
    func probeReports() async throws {
        func reports(width: CGFloat) async throws -> (cuts: [Bool], rests: Int) {
            let log = ProbeLog()
            let host = NSHostingView(rootView: SidebarNameProbe(
                name: "Quarterly partner workshops", font: font, delay: .milliseconds(10),
                onMeasure: { log.cuts.append($0) }, onRest: { log.rests += 1 }).frame(width: width, height: 20))
            // Far outside every screen and never ordered in.
            let window = NSWindow(contentRect: NSRect(x: -20_000, y: -20_000, width: 400, height: 100),
                                  styleMask: [.titled], backing: .buffered, defer: false)
            window.contentView = host
            defer { window.contentView = nil }
            host.layoutSubtreeIfNeeded()
            CATransaction.flush()
            for _ in 0..<40 where log.cuts.isEmpty || (log.cuts.last == true && log.rests == 0) {
                try await Task.sleep(for: .milliseconds(25))
            }
            // Room for a rest that must not come.
            try await Task.sleep(for: .milliseconds(60))
            return (log.cuts, log.rests)
        }
        let cut = try await reports(width: 60)
        #expect(cut.cuts == [true])
        #expect(cut.rests == 1)
        let whole = try await reports(width: 390)
        #expect(whole.cuts == [false])
        #expect(whole.rests == 0)
    }
}

@MainActor
private final class ProbeLog {
    var cuts: [Bool] = []
    var rests = 0
}
