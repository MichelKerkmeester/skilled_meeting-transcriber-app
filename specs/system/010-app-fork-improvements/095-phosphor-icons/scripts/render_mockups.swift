// Renders the packet's icon sheet and screen mockups headlessly with SwiftUI's ImageRenderer.
// Usage: swift render_mockups.swift <mapping.tsv> <phosphor assets dir> <lucide svg dir> <inter font dir> <out dir>
import AppKit
import CoreText
import SwiftUI

let argv = CommandLine.arguments
let mappingPath = argv[1], phRoot = argv[2], lucideRoot = argv[3], fontDir = argv[4], outDir = argv[5]

for face in ["Regular", "Medium", "SemiBold"] {
    CTFontManagerRegisterFontsForURL(URL(fileURLWithPath: "\(fontDir)/Inter-\(face).ttf") as CFURL, .process, nil)
}

// MARK: - Tokens (values from TranscriberPalette and design-system/styles/mapping.md)
func hex(_ v: Int) -> Color { Color(red: Double((v >> 16) & 0xFF) / 255, green: Double((v >> 8) & 0xFF) / 255, blue: Double(v & 0xFF) / 255) }
struct Theme {
    let window, page, raised, hover, chip, selected, hairline, border, text, text2, text3, coral, amber, keyEdge: Color
    static let dark = Theme(window: hex(0x0B0908), page: hex(0x0F0D0B), raised: hex(0x181513), hover: hex(0x1C1916),
                            chip: hex(0x201C19), selected: hex(0x26221F), hairline: hex(0x24201E), border: hex(0x3D3B39),
                            text: hex(0xFFFFFF), text2: hex(0xB4B4B5), text3: hex(0x8C8D8D), coral: hex(0xFF6363),
                            amber: hex(0xFFC531), keyEdge: hex(0x2F3031))
    // Light exists only to prove the glyphs tint as templates; the app itself is Dark only.
    static let light = Theme(window: hex(0xF4F4F5), page: hex(0xFFFFFF), raised: hex(0xF4F4F5), hover: hex(0xEDEDEE),
                             chip: hex(0xE8E8E9), selected: hex(0xE4E4E5), hairline: hex(0xE2E2E3), border: hex(0xD0D0D2),
                             text: hex(0x111111), text2: hex(0x4A4A4C), text3: hex(0x6A6B6C), coral: hex(0xD93636),
                             amber: hex(0x9A6B00), keyEdge: hex(0xC8C8CA))
}
func inter(_ size: CGFloat, _ w: String = "Regular") -> Font { .custom("Inter-\(w)", size: size) }

// MARK: - Mapping
struct Row { let source, current, phosphor, weight, changeable, notes: String; let uses: Int }
let rows: [Row] = try! String(contentsOfFile: mappingPath, encoding: .utf8).split(separator: "\n").dropFirst().compactMap { line in
    let c = line.split(separator: "\t", omittingEmptySubsequences: false).map(String.init)
    guard c.count >= 7, c[0] == "sf-symbol" || c[0] == "lucide-aiicon" else { return nil }
    return Row(source: c[0], current: c[1], phosphor: c[3], weight: c[4], changeable: c[5], notes: c[6], uses: Int(c[2]) ?? 0)
}
let bySF = Dictionary(uniqueKeysWithValues: rows.filter { $0.source == "sf-symbol" }.map { ($0.current, $0) })
let byLucide = Dictionary(uniqueKeysWithValues: rows.filter { $0.source == "lucide-aiicon" }.map { ($0.current, $0) })

// MARK: - Glyph loading
var cache: [String: NSImage] = [:]
func svg(_ path: String) -> NSImage? {
    if let hit = cache[path] { return hit }
    guard let img = NSImage(contentsOf: URL(fileURLWithPath: path)) else { return nil }
    img.isTemplate = true
    cache[path] = img
    return img
}
func phImage(_ name: String, _ weight: String) -> NSImage? {
    svg(weight == "regular" ? "\(phRoot)/regular/\(name).svg" : "\(phRoot)/\(weight)/\(name)-\(weight).svg")
}
func kebab(_ s: String) -> String {
    var out = ""
    for ch in s {
        if ch.isUppercase || (ch.isNumber && !(out.last?.isNumber ?? false)) { out += "-" }
        out += ch.lowercased()
    }
    return out
}

/// What a slot draws today and what it draws after the swap.
enum Was { case sf(String), lucide(String) }
enum Look { case today, phosphor(String) }   // the associated value is the default line weight

struct Glyph: View {
    let was: Was
    let size: CGFloat            // the SF point size, or the Lucide frame, the screen uses today
    var sfWeight: Font.Weight = .medium
    let look: Look
    var color: Color
    var body: some View {
        switch look {
        case .today:
            switch was {
            case .sf(let n): Image(systemName: n).font(.system(size: size, weight: sfWeight)).foregroundStyle(color).frame(width: size * 1.25, height: size * 1.25)
            case .lucide(let n): tinted(svg("\(lucideRoot)/\(kebab(n)).svg"), side: size)
            }
        case .phosphor(let lineWeight):
            let row: Row? = { switch was { case .sf(let n): return bySF[n]; case .lucide(let n): return byLucide[n] } }()
            if let row, !row.phosphor.isEmpty {
                // Fill rows keep Fill, line rows take the weight under test.
                tinted(phImage(row.phosphor, row.weight == "fill" ? "fill" : lineWeight), side: phosphorSide)
            } else if case .sf(let n) = was {
                Image(systemName: n).font(.system(size: size, weight: sfWeight)).foregroundStyle(color).frame(width: size * 1.25, height: size * 1.25)
            }
        }
    }
    /// A Lucide frame already matches its drawn size; an SF point size is scaled by the measured 1.2 optical factor.
    var phosphorSide: CGFloat { if case .lucide = was { return size } else { return (size * 1.2).rounded() } }
    func tinted(_ img: NSImage?, side: CGFloat) -> some View {
        Group {
            if let img { Image(nsImage: img).renderingMode(.template).resizable().interpolation(.high).frame(width: side, height: side) }
            else { Text("?").font(inter(10)).frame(width: side, height: side) }
        }.foregroundStyle(color)
    }
}

// MARK: - Shared bits
struct KeyCap: View {
    let t: Theme; let label: String
    var body: some View {
        Text(label).font(inter(11, "Medium")).foregroundStyle(t.text2).padding(.horizontal, 5).frame(height: 18)
            .background(RoundedRectangle(cornerRadius: 4).fill(t.chip))
            .overlay(RoundedRectangle(cornerRadius: 4).stroke(t.keyEdge, lineWidth: 1))
    }
}
struct Badge: View {
    let text: String; let color: Color
    var body: some View {
        Text(text).font(inter(11, "Medium")).foregroundStyle(color).padding(.horizontal, 6).frame(height: 18)
            .background(Capsule().fill(color.opacity(0.12)))
    }
}
struct Caption: View {
    let t: Theme; let title: String; let detail: String
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(inter(13, "SemiBold")).foregroundStyle(t.text)
            Text(detail).font(inter(11)).foregroundStyle(t.text3)
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Icon sheet
struct SheetCell: View {
    let t: Theme; let row: Row
    var body: some View {
        let was: Was = row.source == "sf-symbol" ? .sf(row.current) : .lucide(row.current)
        HStack(spacing: 8) {
            Glyph(was: was, size: 16, look: .today, color: t.text).frame(width: 24, height: 24)
            Text("→").font(inter(11)).foregroundStyle(t.text3)
            if row.phosphor.isEmpty {
                Text("SF").font(inter(10, "Medium")).foregroundStyle(t.text3).frame(width: 24, height: 24)
            } else {
                Glyph(was: was, size: 16, look: .phosphor("bold"), color: t.text).frame(width: 24, height: 24)
            }
            VStack(alignment: .leading, spacing: 1) {
                Text(row.source == "sf-symbol" ? row.current : "AIIcon .\(row.current)").font(inter(10.5, "Medium")).foregroundStyle(t.text).lineLimit(1)
                Text(row.phosphor.isEmpty ? "stays a system symbol" : "\(row.phosphor) · \(row.weight)\(row.notes.contains("weak") ? " · weak match" : "")")
                    .font(inter(10)).foregroundStyle(row.notes.contains("weak") ? t.amber : t.text3).lineLimit(1)
            }
            Spacer(minLength: 0)
        }.padding(.horizontal, 8).frame(width: 280, height: 38)
        .background(RoundedRectangle(cornerRadius: 6).fill(t.raised))
    }
}
struct IconSheet: View {
    let t: Theme; let name: String
    var body: some View {
        let cols = 5
        let chunks = stride(from: 0, to: rows.count, by: cols).map { Array(rows[$0..<min($0 + cols, rows.count)]) }
        VStack(alignment: .leading, spacing: 6) {
            Text("Icon map, \(name): today (SF Symbols at 16 pt medium, Lucide at 16 pt) beside Phosphor (Bold line, Fill for state glyphs, frame 1.2x)")
                .font(inter(15, "SemiBold")).foregroundStyle(t.text)
            Text("\(rows.filter { $0.source == "sf-symbol" }.count) SF Symbols and \(rows.filter { $0.source == "lucide-aiicon" }.count) Lucide icons from mapping.tsv. Amber notes mark a weak match.")
                .font(inter(12)).foregroundStyle(t.text2).padding(.bottom, 6)
            ForEach(chunks.indices, id: \.self) { i in
                HStack(spacing: 6) { ForEach(chunks[i], id: \.current) { SheetCell(t: t, row: $0) } }
            }
        }.padding(20).background(t.page)
    }
}

// MARK: - Sidebar
struct SidebarItem { let was: Was; let label: String; var trailing: String = ""; var badge: String = ""; var selected = false; var indent = false; var dot = false }
struct Sidebar: View {
    let t: Theme; let look: Look; let title: String
    let sections: [(String, [SidebarItem])] = [
        ("", [SidebarItem(was: .sf("magnifyingglass"), label: "Search", trailing: "⌘F")]),
        ("Library", [SidebarItem(was: .sf("person.2"), label: "Meetings", trailing: "9", selected: true, dot: true),
                     SidebarItem(was: .sf("folder"), label: "Client projects", trailing: "2", indent: true),
                     SidebarItem(was: .sf("doc.text"), label: "Templates"),
                     SidebarItem(was: .sf("person.text.rectangle"), label: "People"),
                     SidebarItem(was: .sf("character.book.closed"), label: "Dictionary", trailing: "6")]),
        ("Capture", [SidebarItem(was: .sf("clock.arrow.circlepath"), label: "Time Turner", badge: "New"),
                     SidebarItem(was: .sf("waveform"), label: "Dictations", trailing: "8"),
                     SidebarItem(was: .sf("viewfinder"), label: "Vidshots", badge: "New")]),
        ("App", [SidebarItem(was: .sf("bubble.left.and.bubble.right"), label: "Chat"),
                 SidebarItem(was: .sf("terminal"), label: "Terminal"),
                 SidebarItem(was: .sf("cpu"), label: "Models"),
                 SidebarItem(was: .sf("command"), label: "Shortcuts"),
                 SidebarItem(was: .sf("gearshape"), label: "Settings"),
                 SidebarItem(was: .sf("info.circle"), label: "About")]),
    ]
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Caption(t: t, title: title, detail: captionDetail).padding(.bottom, 10)
            HStack(spacing: 8) {
                RoundedRectangle(cornerRadius: 2).fill(t.coral).frame(width: 9, height: 9).rotationEffect(.degrees(45))
                Text("Transcriber").font(inter(15, "SemiBold")).foregroundStyle(t.text)
                Spacer()
                Glyph(was: .sf("sidebar.left"), size: 13, look: look, color: t.text2)
            }.padding(.horizontal, 10).frame(height: 30)
            ForEach(sections.indices, id: \.self) { s in
                if !sections[s].0.isEmpty {
                    Text(sections[s].0).font(inter(11, "Medium")).foregroundStyle(t.text3).padding(.leading, 10).padding(.top, 10).padding(.bottom, 4)
                }
                ForEach(sections[s].1.indices, id: \.self) { i in row(sections[s].1[i]) }
            }
        }.padding(12).frame(width: 236).background(t.page)
    }
    var captionDetail: String {
        switch look { case .today: return "SF Symbols, 13 pt medium"; case .phosphor(let w): return "Phosphor \(w.capitalized), 16 pt frame" }
    }
    func row(_ it: SidebarItem) -> some View {
        HStack(spacing: 8) {
            Glyph(was: it.was, size: 13, look: look, color: it.selected ? t.text : t.text2).frame(width: 20, height: 20)
            Text(it.label).font(inter(13, it.selected ? "Medium" : "Regular")).foregroundStyle(it.selected ? t.text : t.text2)
            if it.dot { Circle().fill(t.coral).frame(width: 6, height: 6) }
            Spacer()
            if !it.badge.isEmpty { Text(it.badge).font(inter(11, "Medium")).foregroundStyle(t.text).padding(.horizontal, 6).frame(height: 18).background(Capsule().fill(t.chip)) }
            if it.trailing.hasPrefix("⌘") { KeyCap(t: t, label: it.trailing) } else if !it.trailing.isEmpty { Text(it.trailing).font(inter(11, "Medium")).foregroundStyle(t.text3) }
        }.padding(.leading, it.indent ? 26 : 10).padding(.trailing, 10).frame(height: 29)
        .background(RoundedRectangle(cornerRadius: 6).fill(it.selected ? t.selected : .clear))
    }
}

// MARK: - Today strip and list
struct Today: View {
    let t: Theme; let look: Look; let title: String
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Caption(t: t, title: title, detail: look.isToday ? "SF Symbols as shipped" : "Phosphor Bold, Fill for state glyphs").padding(.bottom, 10)
            HStack(spacing: 10) {
                Glyph(was: .sf("magnifyingglass"), size: 14, look: look, color: t.text2)
                Text("Search meetings…").font(inter(15)).foregroundStyle(t.text3)
                Spacer()
                seg(.sf("calendar"), "Date", on: true); seg(.sf("folder"), "Folder", on: false)
                HStack(spacing: 4) { Text("All meetings").font(inter(12, "Medium")); Glyph(was: .sf("chevron.down"), size: 9, sfWeight: .semibold, look: look, color: t.text2) }
                    .foregroundStyle(t.text).padding(.horizontal, 10).frame(height: 24).background(RoundedRectangle(cornerRadius: 6).stroke(t.border))
            }.padding(.horizontal, 16).frame(height: 46)
            Rectangle().fill(t.hairline).frame(height: 1)
            HStack(spacing: 14) {
                stat("0", "day streak"); stat("93", "words dictated"); stat("73", "avg WPM")
                Spacer()
                Glyph(was: .sf("eye.slash"), size: 12, look: look, color: t.text2)
                Text("Privacy").font(inter(12, "Medium")).foregroundStyle(t.text)
                Capsule().fill(t.chip).frame(width: 34, height: 18).overlay(Circle().fill(.white).frame(width: 14, height: 14).padding(2), alignment: .leading)
                HStack(spacing: 2) { Glyph(was: .sf("line.3.horizontal.decrease"), size: 12, look: look, color: t.text2); Glyph(was: .sf("chevron.down"), size: 8, sfWeight: .semibold, look: look, color: t.text2) }
            }.padding(.horizontal, 16).frame(height: 36)
            Rectangle().fill(t.hairline).frame(height: 1)
            HStack(spacing: 8) {
                Text("Today").font(inter(15, "SemiBold")).foregroundStyle(t.text)
                Text("Thursday, 9 October").font(inter(12)).foregroundStyle(t.text2)
                Text("2 recorded · 1 live · 3 coming up").font(inter(12)).foregroundStyle(t.text2)
                Spacer(); KeyCap(t: t, label: "⌘T"); Text("next meeting").font(inter(12)).foregroundStyle(t.text2)
            }.padding(.horizontal, 16).padding(.top, 12)
            HStack(spacing: 8) {
                card(time: "8:53 · 25m", name: "Vantor budget review", live: false) { Badge(text: "Processing", color: t.amber) }
                card(time: "11:03 · live 20m", name: "Halvik launch standup", live: true) {
                    HStack(spacing: 6) {
                        HStack(spacing: 4) { Circle().fill(t.coral).frame(width: 7, height: 7); Text("Recording").font(inter(11, "Medium")).foregroundStyle(t.coral) }
                            .padding(.horizontal, 6).frame(height: 18).background(Capsule().fill(t.coral.opacity(0.12)))
                        Text("Stop").font(inter(11)).foregroundStyle(t.text2); KeyCap(t: t, label: "⌘.")
                    }
                }
                card(time: "12:08 to 12:38", name: "Quillet weekly sync", live: false, join: true) { HStack(spacing: 4) { Text("Join only").font(inter(11)).foregroundStyle(t.text2); KeyCap(t: t, label: "↵") } }
            }.padding(.horizontal, 16).padding(.top, 10)
            HStack(spacing: 6) {
                Glyph(was: .sf("chevron.right"), size: 11, sfWeight: .semibold, look: look, color: t.text2)
                Text("Finished (1)").font(inter(12, "Medium")).foregroundStyle(t.text2)
            }.padding(.horizontal, 22).padding(.vertical, 12)
            Rectangle().fill(t.hairline).frame(height: 1)
            Text("Today").font(inter(11, "Medium")).foregroundStyle(t.text3).padding(.horizontal, 16).padding(.top, 10).padding(.bottom, 4)
            listRow(.sf("record.circle"), "Halvik launch standup", selected: true) { Badge(text: "Recording", color: t.coral); Text("11:03").font(inter(11, "Medium")).foregroundStyle(t.text2) }
            listRow(.sf("waveform"), "Zorvane quarterly planning") { Text("9:53   25m").font(inter(11, "Medium")).foregroundStyle(t.text2) }
            listRow(.sf("hourglass"), "Vantor budget review") { Badge(text: "Processing", color: t.amber); Text("8:53   25m").font(inter(11, "Medium")).foregroundStyle(t.text2) }
            listRow(.sf("waveform"), "Brennix Labs onboarding") {
                Text("Client projects").font(inter(11, "Medium")).foregroundStyle(t.text2).padding(.horizontal, 6).frame(height: 18).background(RoundedRectangle(cornerRadius: 4).fill(t.chip))
                Text("9:53   35m").font(inter(11, "Medium")).foregroundStyle(t.text2)
            }
        }.padding(.bottom, 10).frame(width: 700).background(t.page)
    }
    func seg(_ w: Was, _ label: String, on: Bool) -> some View {
        HStack(spacing: 5) { Glyph(was: w, size: 12, look: look, color: on ? t.text : t.text2); Text(label).font(inter(12, "Medium")).foregroundStyle(on ? t.text : t.text2) }
            .padding(.horizontal, 8).frame(height: 24).background(RoundedRectangle(cornerRadius: 6).fill(on ? t.selected : .clear))
            .overlay(RoundedRectangle(cornerRadius: 6).stroke(on ? t.border : .clear))
    }
    func stat(_ n: String, _ l: String) -> some View { HStack(spacing: 4) { Text(n).font(inter(12, "SemiBold")).foregroundStyle(t.text); Text(l).font(inter(12)).foregroundStyle(t.text2) } }
    func card<C: View>(time: String, name: String, live: Bool, join: Bool = false, @ViewBuilder foot: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(time).font(inter(12, "Medium")).foregroundStyle(live ? t.coral : t.text2)
                Spacer()
                if join {
                    HStack(spacing: 4) {
                        Glyph(was: .sf("video"), size: 10, look: look, color: t.text2)
                        Glyph(was: .sf("person.2"), size: 10, look: look, color: t.text2)
                    }.padding(.horizontal, 4).frame(height: 16).background(RoundedRectangle(cornerRadius: 4).stroke(t.border))
                }
            }
            Text(name).font(inter(12, "SemiBold")).foregroundStyle(t.text)
            foot()
        }.padding(9).frame(width: 214, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 8).fill(live ? t.coral.opacity(0.10) : t.page))
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(live ? t.coral.opacity(0.5) : t.border))
    }
    func listRow<C: View>(_ w: Was, _ name: String, selected: Bool = false, @ViewBuilder trailing: () -> C) -> some View {
        HStack(spacing: 10) {
            Glyph(was: w, size: 12, look: look, color: selected ? t.text : t.text2).frame(width: 18)
            Text(name).font(inter(13, "SemiBold")).foregroundStyle(t.text)
            Spacer(); trailing()
        }.padding(.horizontal, 12).frame(height: 34)
        .background(RoundedRectangle(cornerRadius: 6).fill(selected ? t.selected : .clear)).padding(.horizontal, 6)
    }
}
extension Look { var isToday: Bool { if case .today = self { return true } else { return false } } }

// MARK: - Actions panel
struct ActionsPanel: View {
    let t: Theme; let look: Look; let title: String
    let items: [(Was, String, String, Bool)] = [
        (.sf("arrow.up.right.square"), "Open notes", "↵", true), (.sf("doc.on.doc"), "Copy notes", "⇧⌘C", true),
        (.sf("pause.fill"), "Pause recording", "", false), (.sf("stop.fill"), "Stop recording", "⌘.", false),
        (.sf("pencil"), "Rename…", "⌘R", true), (.sf("folder"), "Move to folder…", "⇧⌘M", true),
        (.sf("trash"), "Delete meeting…", "⌃X", false),
    ]
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Caption(t: t, title: title, detail: look.isToday ? "SF Symbols, 12 pt" : "Phosphor Bold, 14 pt frame, Fill for pause and stop").padding(.bottom, 10)
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 8) { Glyph(was: .sf("magnifyingglass"), size: 12, look: look, color: t.text3); Text("Search actions…").font(inter(13)).foregroundStyle(t.text3) }
                    .padding(.horizontal, 10).frame(height: 34)
                Rectangle().fill(t.hairline).frame(height: 1)
                Text("Halvik launch standup").font(inter(11, "Medium")).foregroundStyle(t.text3).padding(.horizontal, 14).padding(.top, 8).padding(.bottom, 4)
                ForEach(items.indices, id: \.self) { i in
                    let it = items[i]
                    HStack(spacing: 10) {
                        Glyph(was: it.0, size: 12, look: look, color: it.3 ? t.text : t.text3).frame(width: 18)
                        Text(it.1).font(inter(13, "Medium")).foregroundStyle(it.3 ? t.text : t.text3)
                        Spacer(); if !it.2.isEmpty { KeyCap(t: t, label: it.2) }
                    }.padding(.horizontal, 10).frame(height: 32)
                    .background(RoundedRectangle(cornerRadius: 6).fill(i == 0 ? t.selected : .clear)).padding(.horizontal, 6)
                }
                Text("View").font(inter(11, "Medium")).foregroundStyle(t.text3).padding(.horizontal, 14).padding(.top, 8).padding(.bottom, 4)
                HStack(spacing: 10) { Glyph(was: .sf("checkmark"), size: 12, look: look, color: t.text).frame(width: 18); Text("Group by Date").font(inter(13, "Medium")).foregroundStyle(t.text); Spacer() }.padding(.horizontal, 16).frame(height: 32)
                HStack(spacing: 10) { Glyph(was: .sf("folder"), size: 12, look: look, color: t.text).frame(width: 18); Text("Group by Folder").font(inter(13, "Medium")).foregroundStyle(t.text); Spacer(); KeyCap(t: t, label: "⌥⌘G") }.padding(.horizontal, 16).frame(height: 32)
            }.padding(.bottom, 6).frame(width: 330)
            .background(RoundedRectangle(cornerRadius: 12).fill(t.raised)).overlay(RoundedRectangle(cornerRadius: 12).stroke(t.border))
        }.padding(14).background(t.window)
    }
}

// MARK: - Chat header and composer
struct ChatHeader: View {
    let t: Theme; let look: Look; let title: String
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Caption(t: t, title: title, detail: look.isToday ? "Lucide strokes from ai-elements-swift plus SF sparkles" : "Phosphor Bold through the same icon sizes").padding(.bottom, 10)
            HStack(spacing: 14) {
                Glyph(was: .lucide("panelLeft"), size: 16, look: look, color: t.text2)
                Glyph(was: .lucide("squarePen"), size: 16, look: look, color: t.text2)
                VStack(alignment: .leading, spacing: 1) {
                    Text("What is still open after the planning…").font(inter(14, "SemiBold")).foregroundStyle(t.text).lineLimit(1).fixedSize()
                    Text("gpt-6.1-sol · Medium · Zorvane quarterly…").font(inter(11)).foregroundStyle(t.text3)
                }
                Spacer()
                Glyph(was: .lucide("search"), size: 16, look: look, color: t.text2)
                Glyph(was: .sf("sparkles"), size: 14, look: look, color: t.text).padding(6).background(RoundedRectangle(cornerRadius: 6).fill(t.selected))
                Glyph(was: .lucide("slidersHorizontal"), size: 16, look: look, color: t.text2)
            }.padding(.horizontal, 16).frame(height: 52)
            Rectangle().fill(t.hairline).frame(height: 1)
            Spacer().frame(height: 18)
            HStack(spacing: 6) {
                Glyph(was: .lucide("fileText"), size: 12, look: look, color: t.text2)
                Text("Zorvane quarterly planning").font(inter(12, "Medium")).foregroundStyle(t.text)
                Glyph(was: .lucide("x"), size: 11, look: look, color: t.text2)
            }.padding(.horizontal, 8).frame(height: 26).background(RoundedRectangle(cornerRadius: 6).fill(t.raised))
                .overlay(RoundedRectangle(cornerRadius: 6).stroke(t.border)).padding(.horizontal, 14)
            HStack(alignment: .bottom, spacing: 12) {
                Glyph(was: .sf("plus"), size: 14, look: look, color: t.text2)
                Text("Ask about your meetings, @ a meeting, / for skills…").font(inter(14)).foregroundStyle(t.text3)
                Spacer()
                Glyph(was: .sf("arrow.up"), size: 12, sfWeight: .semibold, look: look, color: t.text3).frame(width: 26, height: 26).background(Circle().fill(t.chip))
            }.padding(14).frame(height: 64).background(RoundedRectangle(cornerRadius: 14).fill(t.raised))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(t.border)).padding(14)
        }.frame(width: 460).background(t.page)
    }
}

// MARK: - Output
@MainActor func save<V: View>(_ view: V, _ name: String, scale: CGFloat = 2) {
    let r = ImageRenderer(content: view.environment(\.colorScheme, .dark))
    r.scale = scale
    guard let cg = r.cgImage else { fatalError("render failed: \(name)") }
    let data = NSBitmapImageRep(cgImage: cg).representation(using: .png, properties: [:])!
    try! data.write(to: URL(fileURLWithPath: "\(outDir)/\(name).png"))
    print(name, cg.width, "x", cg.height)
}
func pair<A: View, B: View>(_ t: Theme, _ a: A, _ b: B, vertical: Bool = false) -> some View {
    Group {
        if vertical { VStack(alignment: .leading, spacing: 18) { a; b } } else { HStack(alignment: .top, spacing: 18) { a; b } }
    }.padding(18).background(t.window)
}

MainActor.assumeIsolated {
    let d = Theme.dark
    save(IconSheet(t: d, name: "dark"), "icon-sheet-dark", scale: 1.5)
    save(IconSheet(t: .light, name: "light"), "icon-sheet-light", scale: 1.5)
    save(pair(d, Sidebar(t: d, look: .today, title: "Today"), Sidebar(t: d, look: .phosphor("bold"), title: "Proposed")), "screen-sidebar")
    save(pair(d, Today(t: d, look: .today, title: "Today"), Today(t: d, look: .phosphor("bold"), title: "Proposed"), vertical: true), "screen-today-card")
    save(pair(d, ActionsPanel(t: d, look: .today, title: "Today"), ActionsPanel(t: d, look: .phosphor("bold"), title: "Proposed")), "screen-actions-panel")
    save(pair(d, ChatHeader(t: d, look: .today, title: "Today"), ChatHeader(t: d, look: .phosphor("bold"), title: "Proposed"), vertical: true), "screen-chat-header")
    save(HStack(alignment: .top, spacing: 18) {
        Sidebar(t: d, look: .today, title: "SF Symbols (today)")
        Sidebar(t: d, look: .phosphor("regular"), title: "Phosphor Regular")
        Sidebar(t: d, look: .phosphor("bold"), title: "Phosphor Bold (chosen)")
    }.padding(18).background(d.window), "weight-comparison")
}
