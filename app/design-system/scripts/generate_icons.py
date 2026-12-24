#!/usr/bin/env python3
# ───────────────────────────────────────────────────────────────
# MODULE: Generate Icons
# ───────────────────────────────────────────────────────────────
# SPDX-License-Identifier: Apache-2.0
"""Generate SwiftUI paths from the checked-in Phosphor subset (stdlib only).

Phosphor artwork is filled outline art on a 256 unit grid. SVG endpoint arcs are
converted to cubic Beziers, at most 90 degrees per segment, and smooth cubic
segments are expanded to full cubics. Fails on unsupported SVG elements or
commands rather than silently dropping artwork.
"""
import math
from pathlib import Path
import re
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[1]
APP = ROOT.parent
WEIGHTS = ["bold", "fill", "regular"]


def point(p):
    return f'CGPoint(x: {num(p[0])}, y: {num(p[1])})'


def num(value):
    text = f"{value:.4f}".rstrip("0").rstrip(".")
    return "0" if text in ("", "-0") else text


def arc(start, values, relative):
    rx, ry, degrees, large, sweep, x, y = values
    end = (x + start[0], y + start[1]) if relative else (x, y)
    rx, ry = abs(rx), abs(ry)
    if start == end:
        return [], end
    if rx == 0 or ry == 0:
        return [f'p.addLine(to: {point(end)})'], end
    phi = math.radians(degrees)
    c, s = math.cos(phi), math.sin(phi)
    dx, dy = (start[0] - end[0]) / 2, (start[1] - end[1]) / 2
    xp, yp = c * dx + s * dy, -s * dx + c * dy
    scale = math.sqrt(max(1, xp * xp / (rx * rx) + yp * yp / (ry * ry)))
    rx, ry = rx * scale, ry * scale
    coef = math.sqrt(max(0, (rx * rx * ry * ry - rx * rx * yp * yp - ry * ry * xp * xp)
                         / (rx * rx * yp * yp + ry * ry * xp * xp)))
    if bool(large) == bool(sweep):
        coef = -coef
    cxp, cyp = coef * rx * yp / ry, -coef * ry * xp / rx
    cx = c * cxp - s * cyp + (start[0] + end[0]) / 2
    cy = s * cxp + c * cyp + (start[1] + end[1]) / 2
    a = math.atan2((yp - cyp) / ry, (xp - cxp) / rx)
    b = math.atan2((-yp - cyp) / ry, (-xp - cxp) / rx)
    delta = (b - a) % (2 * math.pi)
    if not sweep:
        delta -= 2 * math.pi
    count = max(1, math.ceil(abs(delta) / (math.pi / 2)))
    step = delta / count

    def pos(t):
        return (cx + c * rx * math.cos(t) - s * ry * math.sin(t),
                cy + s * rx * math.cos(t) + c * ry * math.sin(t))

    def tangent(t):
        return (-c * rx * math.sin(t) - s * ry * math.cos(t),
                -s * rx * math.sin(t) + c * ry * math.cos(t))

    out = []
    for i in range(count):
        t, u = a + i * step, a + (i + 1) * step
        k = 4 / 3 * math.tan(step / 4)
        p0, p1 = pos(t), pos(u)
        d0, d1 = tangent(t), tangent(u)
        cp1 = (p0[0] + k * d0[0], p0[1] + k * d0[1])
        cp2 = (p1[0] - k * d1[0], p1[1] - k * d1[1])
        out.append(f'p.addCurve(to: {point(end if i == count - 1 else p1)}, control1: {point(cp1)}, control2: {point(cp2)})')
    return out, end


def path(d):
    tokens = re.findall(r'[a-zA-Z]|[-+]?(?:\d*\.\d+|\d+\.?\d*)(?:[eE][-+]?\d+)?', d)
    out = []
    cursor = (0.0, 0.0)
    origin = cursor
    last_cubic_control = None
    last_quad_control = None
    cmd = None
    i = 0
    arities = {'M': 2, 'L': 2, 'H': 1, 'V': 1, 'C': 6, 'S': 4, 'Q': 4, 'T': 2, 'A': 7}
    while i < len(tokens):
        if tokens[i].isalpha():
            cmd = tokens[i]
            i += 1
        upper = cmd.upper()
        relative = cmd.islower()
        if upper == 'Z':
            out.append('p.closeSubpath()')
            cursor = origin
            cmd = None
            last_cubic_control = last_quad_control = None
            continue
        if upper not in arities:
            raise ValueError(f'Unsupported command {cmd}')
        n = arities[upper]
        if upper == 'A':
            # SVG arc flags are single characters, even in compact '0022'.
            j = i + 3
            for _ in range(2):
                token = tokens[j]
                if not token or token[0] not in '01':
                    raise ValueError('Invalid arc flag')
                if len(token) > 1:
                    tokens[j:j + 1] = [token[0], token[1:]]
                j += 1
        v = list(map(float, tokens[i:i + n]))
        i += n

        def pt(x, y):
            return (x + cursor[0], y + cursor[1]) if relative else (x, y)

        smooth_cubic = False
        smooth_quad = False
        if upper == 'M':
            end = pt(*v)
            out.append(f'p.move(to: {point(end)})')
            origin = end
            cmd = 'l' if relative else 'L'
        elif upper == 'L':
            end = pt(*v)
            out.append(f'p.addLine(to: {point(end)})')
        elif upper == 'H':
            end = (v[0] + cursor[0] if relative else v[0], cursor[1])
            out.append(f'p.addLine(to: {point(end)})')
        elif upper == 'V':
            end = (cursor[0], v[0] + cursor[1] if relative else v[0])
            out.append(f'p.addLine(to: {point(end)})')
        elif upper == 'C':
            end = pt(*v[4:6])
            c1, c2 = pt(*v[:2]), pt(*v[2:4])
            out.append(f'p.addCurve(to: {point(end)}, control1: {point(c1)}, control2: {point(c2)})')
            last_cubic_control = c2
            smooth_cubic = True
        elif upper == 'S':
            c1 = (2 * cursor[0] - last_cubic_control[0], 2 * cursor[1] - last_cubic_control[1]) \
                if last_cubic_control is not None else cursor
            end = pt(*v[2:4])
            c2 = pt(*v[:2])
            out.append(f'p.addCurve(to: {point(end)}, control1: {point(c1)}, control2: {point(c2)})')
            last_cubic_control = c2
            smooth_cubic = True
        elif upper == 'Q':
            end = pt(*v[2:4])
            c = pt(*v[:2])
            out.append(f'p.addQuadCurve(to: {point(end)}, control: {point(c)})')
            last_quad_control = c
            smooth_quad = True
        elif upper == 'T':
            c = (2 * cursor[0] - last_quad_control[0], 2 * cursor[1] - last_quad_control[1]) \
                if last_quad_control is not None else cursor
            end = pt(*v[:2])
            out.append(f'p.addQuadCurve(to: {point(end)}, control: {point(c)})')
            last_quad_control = c
            smooth_quad = True
        elif upper == 'A':
            lines, end = arc(cursor, v, relative)
            out += lines
        cursor = end
        if not smooth_cubic:
            last_cubic_control = None
        if not smooth_quad:
            last_quad_control = None
    return out


def artwork(file):
    out = []
    root = ET.parse(file).getroot()
    view_box = root.attrib.get('viewBox', '0 0 256 256').split()
    if list(map(float, view_box)) != [0, 0, 256, 256]:
        raise ValueError(f'Unexpected viewBox {view_box} in {file}')
    for e in root:
        tag = e.tag.rsplit('}', 1)[-1]
        a = e.attrib
        if tag == 'path':
            if a.get('fill-rule') not in (None, 'nonzero'):
                raise ValueError(f'Unsupported fill rule in {file}')
            out += path(a['d'])
        else:
            raise ValueError(f'Unsupported element: {tag} in {file}')
    return out


def camel(name):
    head, *rest = name.split('-')
    return head + ''.join(part.title() for part in rest)


def main():
    files = {}
    names = set()
    for weight in WEIGHTS:
        folder = ROOT / 'assets/icons/phosphor' / weight
        entries = sorted(folder.glob('*.svg'))
        if not entries:
            raise SystemExit(f'No Phosphor artwork in {folder}')
        files[weight] = entries
        for f in entries:
            stem = f.stem
            if weight == 'regular':
                if stem.endswith('-regular'):
                    raise ValueError(f'Unexpected suffix in {f}')
                names.add(stem)
            else:
                suffix = f'-{weight}'
                if not stem.endswith(suffix):
                    raise ValueError(f'Unexpected file name {f}')
                names.add(stem[:-len(suffix)])
    ordered = sorted(names, key=camel)
    cases = [(n, camel(n)) for n in ordered]
    if len({c for _, c in cases}) != len(cases):
        raise SystemExit('Two Phosphor names map to one Swift case')
    for weight in WEIGHTS:
        expected = len(ordered)
        if len(files[weight]) != expected:
            raise SystemExit(f'{weight} holds {len(files[weight])} files, expected {expected}')

    result = '''// Generated by app/design-system/scripts/generate_icons.py; do not edit paths manually.
// SPDX-License-Identifier: MIT
// Phosphor Icons 2.1.1 (@phosphor-icons/core). MIT notice: app/native/sources/native-app/resources/licenses/Phosphor-Icons-MIT.txt.
import Foundation
import SwiftUI
import TranscriberCore

extension PerformanceCounters.Name {
    /// The artwork of a glyph was built rather than read from a cache.
    static let phosphorPathBuilds = PerformanceCounters.Name(rawValue: "phosphorPathBuilds")
}

public enum TranscriberPhosphorName: String, CaseIterable, Sendable {
'''
    result += ''.join(f'    case {c}\n' for _, c in cases)
    result += '''}

/// The three Phosphor weights the app draws. Bold is the UI default, Fill marks a state
/// glyph and Regular is kept for display sizes of 24 points and up.
public enum TranscriberPhosphorWeight: String, CaseIterable, Sendable {
    case bold
    case fill
    case regular
}

/// A small glyph composed onto the corner of a primary glyph, for meanings the Phosphor set
/// has no single glyph for.
public enum TranscriberPhosphorBadge: String, CaseIterable, Sendable {
    case plus
    case gear
    case warning
    case questionMark
    case arrowRight
    case microphone
    case magnifyingGlass
    case check
    case record
    case waveform
    case text
    case chat

    public var name: TranscriberPhosphorName {
        switch self {
        case .plus: return .plus
        case .gear: return .gearSix
        case .warning: return .warning
        case .questionMark: return .questionMark
        case .arrowRight: return .arrowRight
        case .microphone: return .microphone
        case .magnifyingGlass: return .magnifyingGlass
        case .check: return .check
        case .record: return .record
        case .waveform: return .waveform
        case .text: return .textAa
        case .chat: return .chatCircleDots
        }
    }
}

/// Phosphor artwork rendered directly as SwiftUI vectors. Decorative by default; the enclosing
/// control supplies its accessible label. `size` is the final frame, already at the design
/// system's 1.2 times optical scale. A badge draws at the glyph's lower trailing corner with a
/// clear gap around it, laid out by `TranscriberPhosphorBadgeLayout`.
public struct TranscriberPhosphorIcon: View {
    public let name: TranscriberPhosphorName
    public let size: CGFloat
    public let weight: TranscriberPhosphorWeight
    public let badge: TranscriberPhosphorBadge?
    public let isDecorative: Bool

    public init(_ name: TranscriberPhosphorName, size: CGFloat = 16, weight: TranscriberPhosphorWeight = .bold, badge: TranscriberPhosphorBadge? = nil,
                isDecorative: Bool = true) {
        self.name = name
        self.size = size
        self.weight = weight
        self.badge = badge
        self.isDecorative = isDecorative
    }

    public var body: some View {
        Group {
            if let badge {
                TranscriberPhosphorBadgedShape(name: name, weight: weight, badge: badge)
                    .fill()
                    .frame(width: size, height: size)
            } else {
                TranscriberPhosphorShape(name: name, weight: weight)
                    .fill()
                    .frame(width: size, height: size)
            }
        }
        .accessibilityHidden(isDecorative)
    }
}

/// The one geometry of a badged glyph, shared by the SwiftUI view and the AppKit image so both
/// draw the same shape. The main glyph shrinks into the top leading corner, the badge sits in
/// the bottom trailing corner, and a clear gap around the badge's outline is cut out of the
/// main glyph. Without the gap the two glyphs' strokes run together at 14 points and the badge
/// stops reading as a separate mark, which is how SF Symbols draws its badge variants too.
public enum TranscriberPhosphorBadgeLayout {
    /// The main glyph's share of the frame.
    public static let glyphScale: CGFloat = 0.84
    /// The badge's share of the frame.
    public static let badgeScale: CGFloat = 0.54
    /// The clear gap around the badge, as a share of the frame. It is close to one Bold stroke
    /// of the main glyph, so the gap reads as deliberate at every glyph size.
    public static let gapScale: CGFloat = 0.08

    /// The main glyph with the gap cut out, and the badge, inside the square `rect`.
    public static func paths(_ name: TranscriberPhosphorName, weight: TranscriberPhosphorWeight, badge: TranscriberPhosphorBadge,
                             in rect: CGRect) -> (glyph: Path, badge: Path) {
        let size = min(rect.width, rect.height)
        let main = size * glyphScale
        let small = size * badgeScale
        let glyph = TranscriberPhosphorShape(name: name, weight: weight)
            .path(in: CGRect(x: rect.minX, y: rect.minY, width: main, height: main))
        let mark = TranscriberPhosphorShape(name: badge.name, weight: .bold)
            .path(in: CGRect(x: rect.minX + size - small, y: rect.minY + size - small, width: small, height: small))
        return (glyph.subtracting(knockout(around: mark, gap: size * gapScale)), mark)
    }

    /// The badge's convex outline grown by `gap`. The outline, not the badge's own contours, so a
    /// badge with a hole, such as the gear or the chat bubble, never lets the main glyph show
    /// through its middle.
    static func knockout(around mark: Path, gap: CGFloat) -> Path {
        var points: [CGPoint] = []
        mark.forEach { element in
            switch element {
            case .move(let a), .line(let a): points.append(a)
            case .quadCurve(let a, let b): points += [a, b]
            case .curve(let a, let b, let c): points += [a, b, c]
            case .closeSubpath: break
            }
        }
        let hull = convexHull(points)
        guard hull.count > 2 else { return mark }
        var outline = Path()
        outline.addLines(hull)
        outline.closeSubpath()
        return outline.union(outline.strokedPath(StrokeStyle(lineWidth: gap * 2, lineJoin: .round)))
    }

    /// Andrew's monotone chain. Curve control points are included, and the hull of a curve's
    /// control points always contains the curve, so the outline never cuts into the badge.
    static func convexHull(_ input: [CGPoint]) -> [CGPoint] {
        let points = input.sorted { $0.x == $1.x ? $0.y < $1.y : $0.x < $1.x }
        guard points.count > 2 else { return points }
        func cross(_ o: CGPoint, _ a: CGPoint, _ b: CGPoint) -> CGFloat {
            (a.x - o.x) * (b.y - o.y) - (a.y - o.y) * (b.x - o.x)
        }
        var lower: [CGPoint] = []
        for point in points {
            while lower.count >= 2 && cross(lower[lower.count - 2], lower[lower.count - 1], point) <= 0 { lower.removeLast() }
            lower.append(point)
        }
        var upper: [CGPoint] = []
        for point in points.reversed() {
            while upper.count >= 2 && cross(upper[upper.count - 2], upper[upper.count - 1], point) <= 0 { upper.removeLast() }
            upper.append(point)
        }
        return Array(lower.dropLast() + upper.dropLast())
    }
}

/// A badged glyph as one shape: the main glyph with its gap, then the badge.
public struct TranscriberPhosphorBadgedShape: Shape {
    public let name: TranscriberPhosphorName
    public let weight: TranscriberPhosphorWeight
    public let badge: TranscriberPhosphorBadge

    public init(name: TranscriberPhosphorName, weight: TranscriberPhosphorWeight = .bold, badge: TranscriberPhosphorBadge) {
        self.name = name
        self.weight = weight
        self.badge = badge
    }

    public func path(in rect: CGRect) -> Path {
        let parts = TranscriberPhosphorBadgeLayout.paths(name, weight: weight, badge: badge, in: rect)
        var p = parts.glyph
        p.addPath(parts.badge)
        return p
    }
}

/// The built artwork in a box, so the thread-safe cache can hold the value type.
private final class TranscriberPhosphorPathBox: @unchecked Sendable {
    let path: Path
    init(_ path: Path) { self.path = path }
}

public struct TranscriberPhosphorShape: Shape {
    public let name: TranscriberPhosphorName
    public let weight: TranscriberPhosphorWeight

    /// The artwork in its own 256 point space, built once per name and weight. A layout pass asks
    /// a shape for its path again whenever its frame moves, and rebuilding the artwork on every
    /// ask was the largest single cost of a window resize. The cached path is the same one the
    /// build functions write, so a cached answer draws exactly what a fresh build drew.
    private static let pathCache = NSCache<NSString, TranscriberPhosphorPathBox>()

    public init(name: TranscriberPhosphorName, weight: TranscriberPhosphorWeight = .bold) {
        self.name = name
        self.weight = weight
    }

    public func path(in rect: CGRect) -> Path {
        Self.basePath(name: name, weight: weight).applying(
            CGAffineTransform(scaleX: rect.width / 256, y: rect.height / 256)
                .concatenating(CGAffineTransform(translationX: rect.minX, y: rect.minY)))
    }

    /// The artwork in its own 256 point space, cached per name and weight. NSCache is thread-safe,
    /// and the name and weight are the whole content of the value, so the cache stays bounded by
    /// the number of glyphs.
    private static func basePath(name: TranscriberPhosphorName, weight: TranscriberPhosphorWeight) -> Path {
        let key = "\(name.rawValue):\(weight.rawValue)" as NSString
        if let boxed = pathCache.object(forKey: key) { return boxed.path }
        var p = Path()
        switch weight {
        case .bold:
            boldPath(name, &p)
        case .fill:
            fillPath(name, &p)
        case .regular:
            regularPath(name, &p)
        }
        PerformanceCounters.count(.phosphorPathBuilds)
        pathCache.setObject(TranscriberPhosphorPathBox(p), forKey: key)
        return p
    }
'''
    for weight in WEIGHTS:
        result += f'\n    private static func {weight}Path(_ name: TranscriberPhosphorName, _ p: inout Path) {{\n        switch name {{\n'
        for n, c in cases:
            fn = f'{n}.svg' if weight == 'regular' else f'{n}-{weight}.svg'
            lines = artwork(ROOT / 'assets/icons/phosphor' / weight / fn)
            result += f'        case .{c}:\n' + ''.join('            ' + line + '\n' for line in lines)
        result += '        }\n    }\n'
    result += '''}
'''
    output = APP / 'native/sources/native-app/design-system/atoms/phosphor-icon.swift'
    if not output.exists() or output.read_text() != result:
        output.write_text(result)
    print(f'Generated {len(ordered)} Phosphor icons in {len(WEIGHTS)} weights')


if __name__ == '__main__':
    main()
