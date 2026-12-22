// ───────────────────────────────────────────────────────────────
// MODULE: Icon Geometry Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import XCTest
import SwiftUI
@testable import TranscriberApp

final class IconGeometryTests: XCTestCase {
    func testConvertedArtworkStaysInsideViewBoxAndScales() {
        for icon in TranscriberPhosphorName.allCases {
            for weight in TranscriberPhosphorWeight.allCases {
                let shape = TranscriberPhosphorShape(name: icon, weight: weight)
                let path = shape.path(in: CGRect(x: 0, y: 0, width: 256, height: 256))
                XCTAssertFalse(path.isEmpty, "\(icon.rawValue) \(weight.rawValue)")
                let bounds = path.boundingRect
                XCTAssertTrue(bounds.minX.isFinite && bounds.maxY.isFinite, "\(icon.rawValue) \(weight.rawValue)")
                XCTAssertTrue(CGRect(x: -0.1, y: -0.1, width: 256.2, height: 256.2).contains(bounds),
                              "\(icon) \(weight): \(bounds)")
            }
            let shape = TranscriberPhosphorShape(name: icon)
            let path = shape.path(in: CGRect(x: 0, y: 0, width: 256, height: 256))
            let bounds = path.boundingRect
            let scaled = shape.path(in: CGRect(x: 5, y: 7, width: 512, height: 512)).boundingRect
            XCTAssertEqual(scaled.minX, bounds.minX * 2 + 5, accuracy: 0.001, icon.rawValue)
            XCTAssertEqual(scaled.minY, bounds.minY * 2 + 7, accuracy: 0.001, icon.rawValue)
            XCTAssertEqual(scaled.width, bounds.width * 2, accuracy: 0.001, icon.rawValue)
        }
    }

    func testBadgesDrawInsideTheGlyphFrame() {
        let size: CGFloat = 16
        for badge in TranscriberPhosphorBadge.allCases {
            let paths = TranscriberPhosphorImage.paths(.microphone, weight: .bold, size: size, badge: badge)
            XCTAssertEqual(paths.count, 2, badge.rawValue)
            for path in paths {
                let bounds = Path(path).boundingRect
                XCTAssertTrue(CGRect(x: -0.01, y: -0.01, width: size + 0.02, height: size + 0.02).contains(bounds),
                              "\(badge.rawValue): \(bounds)")
            }
        }
    }

    func testBadgeKeepsAClearGapFromTheMainGlyph() {
        let size: CGFloat = 14
        let frame = CGRect(x: 0, y: 0, width: size, height: size)
        let gap = size * TranscriberPhosphorBadgeLayout.gapScale
        for name in [TranscriberPhosphorName.microphone, .folderSimple, .waveform, .clock, .scan] {
            for badge in TranscriberPhosphorBadge.allCases {
                let parts = TranscriberPhosphorBadgeLayout.paths(name, weight: .bold, badge: badge, in: frame)
                XCTAssertFalse(parts.glyph.isEmpty, "\(name.rawValue) \(badge.rawValue)")
                // Grow the badge by slightly less than the gap: nothing of the main glyph may
                // remain inside it, or the two strokes touch.
                let near = parts.badge.union(parts.badge.strokedPath(StrokeStyle(lineWidth: gap * 1.8, lineJoin: .round)))
                let touching = parts.glyph.intersection(near).boundingRect
                XCTAssertTrue(touching.isNull || touching.width * touching.height < 0.01,
                              "\(name.rawValue) \(badge.rawValue): \(touching)")
            }
        }
    }
}

extension IconGeometryTests {
    struct Manifest: Decodable {
        let package: String
        let version: String
        let license: String
        let files: [String: String]
    }

    static var nativeRoot: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    }

    func testPinnedPhosphorSubsetMatchesManifest() throws {
        let root = Self.nativeRoot
        let data = try Data(contentsOf: root.appendingPathComponent("../design-system/assets/icons/phosphor/manifest.json"))
        let manifest = try JSONDecoder().decode(Manifest.self, from: data)
        XCTAssertEqual(manifest.package, "@phosphor-icons/core")
        XCTAssertEqual(manifest.version, "2.1.1")
        XCTAssertEqual(manifest.license, "MIT")
        XCTAssertEqual(manifest.files.count, 600)
        for (path, expected) in manifest.files {
            let url = root.appendingPathComponent("../design-system/assets/icons/phosphor/\(path)")
            let bytes = try Data(contentsOf: url)
            XCTAssertEqual(IconGeometryTests.sha256(bytes), expected, path)
        }
        XCTAssertTrue(FileManager.default.fileExists(atPath:
            root.appendingPathComponent("sources/native-app/resources/licenses/Phosphor-Icons-MIT.txt").path))
    }

    func testEveryPhosphorNameResolvesInTheGeneratedEnum() throws {
        let root = Self.nativeRoot
        let bold = try FileManager.default.contentsOfDirectory(atPath:
            root.appendingPathComponent("../design-system/assets/icons/phosphor/bold").path)
        let names = Set(bold.map { file -> String in
            let stem = URL(fileURLWithPath: file).deletingPathExtension().lastPathComponent
            return stem.hasSuffix("-bold") ? String(stem.dropLast(5)) : stem
        })
        let cases = Set(TranscriberPhosphorName.allCases.map(\.rawValue))
        for name in names {
            let camel = name.split(separator: "-").enumerated().map { index, part in
                index == 0 ? String(part) : part.prefix(1).uppercased() + part.dropFirst()
            }.joined()
            XCTAssertTrue(cases.contains(camel), "\(name) does not resolve to an TranscriberPhosphorName case")
        }
    }

    static func sha256(_ data: Data) -> String {
        // A small SHA-256 so the test needs no extra import on the test target.
        let k: [UInt32] = [
            0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5,
            0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174,
            0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
            0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967,
            0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85,
            0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
            0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3,
            0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2
        ]
        var h: [UInt32] = [0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a, 0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19]
        var message = [UInt8](data)
        let bitLength = UInt64(message.count) * 8
        message.append(0x80)
        while message.count % 64 != 56 { message.append(0) }
        for shift in stride(from: 56, through: 0, by: -8) {
            message.append(UInt8((bitLength >> UInt64(shift)) & 0xff))
        }
        for chunk in stride(from: 0, to: message.count, by: 64) {
            var w = [UInt32](repeating: 0, count: 64)
            for i in 0..<16 {
                let j = chunk + i * 4
                w[i] = UInt32(message[j]) << 24 | UInt32(message[j + 1]) << 16
                    | UInt32(message[j + 2]) << 8 | UInt32(message[j + 3])
            }
            for i in 16..<64 {
                let s0 = rotr(w[i - 15], 7) ^ rotr(w[i - 15], 18) ^ (w[i - 15] >> 3)
                let s1 = rotr(w[i - 2], 17) ^ rotr(w[i - 2], 19) ^ (w[i - 2] >> 10)
                w[i] = w[i - 16] &+ s0 &+ w[i - 7] &+ s1
            }
            var a = h[0], b = h[1], c = h[2], d = h[3], e = h[4], f = h[5], g = h[6], hh = h[7]
            for i in 0..<64 {
                let s1 = rotr(e, 6) ^ rotr(e, 11) ^ rotr(e, 25)
                let ch = (e & f) ^ (~e & g)
                let temp1 = hh &+ s1 &+ ch &+ k[i] &+ w[i]
                let s0 = rotr(a, 2) ^ rotr(a, 13) ^ rotr(a, 22)
                let maj = (a & b) ^ (a & c) ^ (b & c)
                let temp2 = s0 &+ maj
                hh = g; g = f; f = e; e = d &+ temp1; d = c; c = b; b = a; a = temp1 &+ temp2
            }
            h[0] = h[0] &+ a; h[1] = h[1] &+ b; h[2] = h[2] &+ c; h[3] = h[3] &+ d
            h[4] = h[4] &+ e; h[5] = h[5] &+ f; h[6] = h[6] &+ g; h[7] = h[7] &+ hh
        }
        return h.map { String(format: "%08x", $0) }.joined()
    }

    static func rotr(_ value: UInt32, _ count: UInt32) -> UInt32 {
        (value >> count) | (value << (32 - count))
    }
}
