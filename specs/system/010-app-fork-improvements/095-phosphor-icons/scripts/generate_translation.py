#!/usr/bin/env python3
"""Write the SF symbol to Phosphor descriptor table in the app from mapping.tsv.

The table is read at render time for names that come from stored data or shared
string tables. Unknown names return nil so the caller can fall back to SF Symbols.
Usage: generate_translation.py <mapping.tsv> <out.swift>
"""
import csv
import sys

source, out = sys.argv[1:3]

BADGES = {
    "question-mark": "questionMark",
    "gear-six": "gear",
    "warning": "warning",
    "arrow-right": "arrowRight",
    "plus": "plus",
    "waveform": "waveform",
    "chat-circle-dots": "chat",
    "record": "record",
    "check": "check",
    "text-aa": "text",
    "magnifying-glass": "magnifyingGlass",
    "microphone": "microphone",
}

WEIGHTS = {"bold": "line", "fill": "state", "regular": "display"}


def camel(name):
    head, *rest = name.split("-")
    return head + "".join(part.title() for part in rest)


rows = []
for row in csv.DictReader(open(source), delimiter="\t"):
    if row["source"] != "sf-symbol":
        continue
    if row["changeable"] == "no" or not row["phosphor_name"]:
        continue
    weight = WEIGHTS[row["weight"]]
    badge = None
    note = row["notes"]
    if "composed with " in note and " badge" in note:
        glyph = note.split("composed with ", 1)[1].split(" badge", 1)[0].strip()
        if glyph not in BADGES:
            sys.exit(f"Unknown badge glyph {glyph!r} for {row['current_name']}")
        badge = BADGES[glyph]
    rows.append((row["current_name"], camel(row["phosphor_name"]), weight, badge))

rows.sort()
lines = []
for symbol, name, weight, badge in rows:
    extra = f", badge: .{badge}" if badge else ""
    lines.append(f'        "{symbol}": TranscriberGlyphDescriptor(name: .{name}, weight: .{weight}{extra}),')

body = '''// ───────────────────────────────────────────────────────────────
// MODULE: Skilled Transcriber Glyph Translation
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: MIT
import AIElementsSwift

/// What one stored SF Symbol name draws as a Phosphor glyph. The weight is the default line
/// or state weight for the name, and the badge carries the composed meaning of a weak match.
struct TranscriberGlyphDescriptor: Equatable {
    let name: AIIconName
    let weight: TranscriberGlyphWeight
    let badge: TranscriberIconBadge?

    init(name: AIIconName, weight: TranscriberGlyphWeight, badge: TranscriberIconBadge? = nil) {
        self.name = name
        self.weight = weight
        self.badge = badge
    }
}

/// The one SF Symbol to Phosphor table, generated from the icon mapping. Template icons, chat
/// skill icons and the menu bar icon setting hold SF names in stored data. Rendering translates
/// them here on read and never rewrites the stored value. An unknown name returns nil so the
/// caller falls back to the system symbol.
enum TranscriberGlyphTranslation {
    static func descriptor(for symbol: String) -> TranscriberGlyphDescriptor? {
        table[symbol]
    }

    static let table: [String: TranscriberGlyphDescriptor] = [
''' + "\n".join(lines) + '''
    ]
}
'''
open(out, "w").write(body)
print(f"Wrote {len(rows)} translated symbol names to {out}")
