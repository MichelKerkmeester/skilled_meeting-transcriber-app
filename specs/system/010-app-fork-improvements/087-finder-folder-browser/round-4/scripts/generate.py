#!/usr/bin/env python3
"""Round-four folder tiles for the Meetings page Folder mode.

The operator asked for "more minimal dark folders that dont literally need to look
like folders". Round two's layout stays: the view switch, the preview pane, the path
bar, the column view and the sidebar behaviour. Round three's chrome and data are
imported unchanged. Only the folder drawing changes: six flat dark tiles that each
preview what the folder holds in a quiet way.

Writes one HTML file per screen into ../mockups/<style>/, a comparison sheet into
../mockups/comparison/ and an index page. All titles, folders and people are
placeholders. Run render.sh afterwards to produce the PNGs headlessly.
"""
import html
import importlib.util
import os
import random

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.normpath(os.path.join(HERE, "..", "mockups"))
R3 = os.path.normpath(os.path.join(HERE, "..", "..", "round-3", "scripts", "generate.py"))

_spec = importlib.util.spec_from_file_location("round3", R3)
r3 = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(r3)
r2 = r3.r2

PREV, FOLDERS, UNFILED = r3.PREV, r3.FOLDERS, r3.UNFILED
esc, tier = r3.esc, r3.tier

# ---------------------------------------------------------------- tokens (values from mapping.md)
RAISED, HOVER, SELECTED, PRIMARY, BASE = "#181513", "#1C1916", "#26221F", "#201C19", "#0F0D0B"
T1, T2, T3, MIST = "#FFFFFF", "#B4B4B5", "#8C8D8D", "#E6E6E6"
EDGE = {"rest": "rgba(255,255,255,.10)", "hover": "rgba(255,255,255,.19)", "sel": "rgba(255,255,255,.36)"}
FILL = {"rest": RAISED, "hover": HOVER, "sel": SELECTED}
MARK_FAINT, MARK = "rgba(255,255,255,.20)", "rgba(255,255,255,.40)"
TAG = {"Clients": "#56C2FF", "Hiring": "#59D499"}  # only the dot style shows tags, and only as an option

COUNTS = {f[0]: f[1] for f in FOLDERS + [UNFILED]}
COUNTS.update({n: c for n, c, *_ in r2.SUBS["Clients"]})
COUNTS.update({n: c for n, c, *_ in r2.SUBS["Dailies"]})
MONTH_OFFSET = {"Dec": 0, "Nov": 30, "Oct": 61}
TODAY_DAY = 17


def days_ago(item):
    return MONTH_OFFSET[item[3]] + TODAY_DAY - int(item[2])


def ago_label(n):
    if n == 0:
        return "Today"
    if n == 1:
        return "Yesterday"
    if n < 7:
        return f"{n}d ago"
    return f"{n // 7}w ago"


def timeline(name):
    """Meetings in the last eight weeks: (days ago, minutes). Deterministic placeholders."""
    items = PREV.get(name, [])
    cnt = COUNTS.get(name, len(items))
    rng = random.Random(name)
    out = [(days_ago(i), int(i[4].rstrip("m"))) for i in items]
    extra = min(max(0, round(cnt * 0.4) - len(out)), 34)
    oldest_new = max([d for d, _ in out], default=0)
    for _ in range(extra):
        out.append((rng.randint(oldest_new, 55), rng.choice([12, 18, 20, 25, 30, 35, 45, 55])))
    return sorted(out)


def initials(name):
    words = [w for w in name.replace(".", " ").replace("-", " ").split() if w]
    if len(words) == 1:
        return words[0][0].upper()
    return (words[0][0] + words[1][0]).upper()


def dims(w):
    return w, round(w * 0.78)


def radius(w):
    t = tier(w)
    return {"s": 6, "m": 8, "l": 16}[t]


def frame(w, h, state, kind="rest", inset=0.5):
    """The shared tile: a flat raised plate with a hairline edge. Empty is unfilled,
    Unfiled has a dashed edge."""
    r = radius(w)
    fill = "none" if kind == "empty" else FILL[state]
    dash = ' stroke-dasharray="4 3"' if kind in ("unfiled", "empty") else ""
    edge = EDGE[state] if kind != "empty" else (EDGE["hover"] if state == "rest" else EDGE[state])
    return f'<rect x="{inset}" y="{inset}" width="{w-2*inset}" height="{h-2*inset}" rx="{r}" fill="{fill}" stroke="{edge}"{dash}/>'


def kind_of(name):
    if name == "Unfiled":
        return "unfiled"
    if not PREV.get(name):
        return "empty"
    return "rest"


def txt(x, y, s, size=11, weight=500, fill=T3, anchor="start", ls=0):
    return (f'<text x="{x:.1f}" y="{y:.1f}" text-anchor="{anchor}" font-family="InterApp" font-size="{size}" '
            f'font-weight="{weight}" fill="{fill}"' + (f' letter-spacing="{ls}"' if ls else "") + f'>{esc(s)}</text>')


def fit(s, chars):
    return s if len(s) <= chars else s[:max(1, chars - 1)].rstrip() + "\u2026"


def svg(w, h, body):
    return f'<svg width="{w}" height="{h}" viewBox="0 0 {w} {h}">{body}</svg>'


def empty_word(w, h):
    return txt(w / 2, h / 2 + 4, "Empty", anchor="middle") if tier(w) != "s" else ""


# ---------------------------------------------------------------- 1. outline and count
def outline_icon(name, w, state="rest"):
    """A flat tile with a hairline edge. The count sits large and light in the bottom left,
    a recency dot in the top right: filled Mist for a meeting in the last seven days,
    a ring for older, nothing when empty. The info line under the name shows the last date."""
    w, h = dims(w)
    t = tier(w)
    k = kind_of(name)
    items = PREV.get(name, [])
    b = [frame(w, h, state, k)]
    if not items:
        b.append(empty_word(w, h))
        return svg(w, h, "".join(b)), h
    cnt = COUNTS.get(name, len(items))
    pad = {"s": 6, "m": 10, "l": 14}[t]
    fs = {"s": 13, "m": 24, "l": 32}[t]
    b.append(txt(pad, h - pad, str(cnt), size=fs, weight=400 if t != "s" else 500, fill=T2))
    d = days_ago(items[0])
    rr = {"s": 2.5, "m": 3.5, "l": 4}[t]
    cx, cy = w - pad - rr, pad + rr
    if d <= 7:
        b.append(f'<circle cx="{cx}" cy="{cy}" r="{rr}" fill="{MIST}"/>')
    else:
        b.append(f'<circle cx="{cx}" cy="{cy}" r="{rr-.6}" fill="none" stroke="{T3}" stroke-width="1.2"/>')
    if t == "l":
        b.append(txt(pad, pad + 10, ago_label(d), fill=T3))
    return svg(w, h, "".join(b)), h


# ---------------------------------------------------------------- 2. timeline
def timeline_icon(name, w, state="rest"):
    """The tile's lower half is a faint eight-week timeline: one bar per meeting at its
    date, its height the meeting's length, the newest bar in Mist. Medium adds the
    newest date, large adds the newest length and the month marks under the axis."""
    w, h = dims(w)
    t = tier(w)
    k = kind_of(name)
    items = PREV.get(name, [])
    b = [frame(w, h, state, k)]
    if not items:
        b.append(empty_word(w, h))
        return svg(w, h, "".join(b)), h
    pad = {"s": 5, "m": 9, "l": 12}[t]
    base = h - pad - (12 if t == "l" else 0)
    top = h * (0.30 if t == "s" else 0.42)
    span = w - 2 * pad
    bw = {"s": 1.2, "m": 1.6, "l": 2}[t]
    b.append(f'<path d="M{pad} {base+.5:.1f}H{w-pad}" stroke="rgba(255,255,255,.10)"/>')
    tl = timeline(name)
    for i, (d, m) in enumerate(sorted(tl, key=lambda x: -x[0])):
        x = pad + span * (1 - d / 56) - bw / 2
        bh = max(2, (base - top) * min(1, m / 60))
        newest = d == min(dd for dd, _ in tl) and i == len(tl) - 1
        b.append(f'<rect x="{x:.1f}" y="{base-bh:.1f}" width="{bw}" height="{bh:.1f}" rx="{bw/2}" fill="{MIST if newest else MARK}"/>')
    if t != "s":
        first = items[0]
        lab = first[1] if t == "l" else (first[1] if first[1] == "Today" else f"{first[2]} {first[3]}")
        b.append(txt(pad, pad + 10, lab, fill=T2))
    if t == "l":
        b.append(txt(w - pad, pad + 10, items[0][4], fill=T3, anchor="end"))
        for lab, d in (("Nov", 17 + 13), ("Dec", 17 - 1)):
            x = pad + span * (1 - d / 56)
            b.append(txt(x, h - pad + 1, lab, fill=T3))
    return svg(w, h, "".join(b)), h


# ---------------------------------------------------------------- 3. hairline rows
def rows_icon(name, w, state="rest"):
    """The newest three meetings as hairline rows. Small: three bars whose width follows the
    title length. Medium: the date of each and a length bar. Large: the titles, the dates staying in the pane."""
    w, h = dims(w)
    t = tier(w)
    k = kind_of(name)
    items = PREV.get(name, [])
    b = [frame(w, h, state, k)]
    if not items:
        b.append(empty_word(w, h))
        return svg(w, h, "".join(b)), h
    pad = {"s": 6, "m": 9, "l": 12}[t]
    n = 3
    rh = (h - 2 * pad) / n
    for i in range(n):
        y0 = pad + i * rh
        if i:
            b.append(f'<path d="M{pad} {y0:.1f}H{w-pad}" stroke="rgba(255,255,255,.10)"/>')
        if i >= len(items):
            continue
        it = items[i]
        ink = T1 if i == 0 else T2
        if t == "s":
            bw = (w - 2 * pad) * min(1, .35 + len(it[0]) / 34)
            b.append(f'<rect x="{pad}" y="{y0 + rh/2 - 1.2:.1f}" width="{bw:.1f}" height="2.4" rx="1.2" fill="{MIST if i == 0 else MARK}"/>')
        elif t == "m":
            lab = it[1] if it[1] == "Today" else f"{it[2]} {it[3]}"
            b.append(txt(pad, y0 + rh / 2 + 4, lab, fill=ink))
            mins = int(it[4].rstrip("m"))
            lw = 22 * min(1, mins / 60)
            b.append(f'<rect x="{w-pad-lw:.1f}" y="{y0 + rh/2 - 1.2:.1f}" width="{lw:.1f}" height="2.4" rx="1.2" fill="{MARK}"/>')
        else:
            b.append(txt(pad, y0 + rh / 2 + 4, fit(it[0], 19), fill=ink, weight=500))
    return svg(w, h, "".join(b)), h


# ---------------------------------------------------------------- 4. monogram
def monogram_icon(name, w, state="rest"):
    """The folder's initials, large and light, are its identity. A short line of up to
    seven dots under them counts the meetings of the last two weeks. Large adds the
    newest title. Unfiled shows a dash instead of initials."""
    w, h = dims(w)
    t = tier(w)
    k = kind_of(name)
    items = PREV.get(name, [])
    b = [frame(w, h, state, k)]
    mono = "\u2013" if name == "Unfiled" else initials(name)
    fs = {"s": 15, "m": 24, "l": 32}[t]
    ink = T3 if not items else T2
    if t == "l":
        pad = 14
        b.append(txt(pad, pad + fs * .74, mono, size=fs, weight=500, fill=ink))
    else:
        b.append(txt(w / 2, h / 2 + fs * .36 - (4 if t == "m" else 0), mono, size=fs, weight=500, fill=ink, anchor="middle"))
    if not items:
        if t != "s":
            b.append(txt(w / 2 if t == "m" else 14, h - (10 if t == "m" else 14), "Empty", anchor="middle" if t == "m" else "start"))
        return svg(w, h, "".join(b)), h
    recent = sum(1 for d, _ in timeline(name) if d <= 14)
    dots = min(7, recent)
    if t != "s":
        r = 2 if t == "m" else 2.4
        gap = 7 if t == "m" else 8
        total = 7 * gap
        x0 = (w - total) / 2 + gap / 2 if t == "m" else 14 + r
        y = h - (12 if t == "m" else 16)
        for i in range(7):
            b.append(f'<circle cx="{x0 + i*gap:.1f}" cy="{y}" r="{r}" fill="{MIST if i < dots else "rgba(255,255,255,.12)"}"/>')
    if t == "l":
        b.append(txt(14, h - 32, fit(items[0][0], 19), fill=T2))
    return svg(w, h, "".join(b)), h


# ---------------------------------------------------------------- 5. dot and age
def dot_icon(name, w, state="rest"):
    """Almost nothing: a dot in the top left and the age of the newest meeting in the
    bottom left. The dot is Mist by default and takes a folder's tag colour only when the
    operator sets one. A meeting today adds a ring around the dot."""
    w, h = dims(w)
    t = tier(w)
    k = kind_of(name)
    items = PREV.get(name, [])
    b = [frame(w, h, state, k)]
    pad = {"s": 7, "m": 11, "l": 14}[t]
    r = {"s": 3, "m": 4, "l": 5}[t]
    col = TAG.get(name, MIST) if items else "none"
    if items:
        b.append(f'<circle cx="{pad + r}" cy="{pad + r}" r="{r}" fill="{col}"/>')
        if days_ago(items[0]) == 0:
            b.append(f'<circle cx="{pad + r}" cy="{pad + r}" r="{r + 3}" fill="none" stroke="{col}" stroke-opacity=".40" stroke-width="1.2"/>')
    else:
        b.append(f'<circle cx="{pad + r}" cy="{pad + r}" r="{r - .6}" fill="none" stroke="{T3}" stroke-width="1.2"/>')
    if t != "s":
        lab = ago_label(days_ago(items[0])) if items else "Empty"
        b.append(txt(pad, h - pad, lab, fill=T2 if items else T3, size=11 if t == "m" else 12))
    if t == "l" and items:
        b.append(txt(pad, h - pad - 18, fit(items[0][0], 19), fill=T3))
    return svg(w, h, "".join(b)), h


# ---------------------------------------------------------------- 6. two layers
def layers_icon(name, w, state="rest"):
    """One flat card with up to two cards behind it, drawn in two tones of the surface
    ladder, no paper and no tab. The number of layers says empty, one or many. The front
    card shows the newest date at medium and the newest title at large."""
    w, h = dims(w)
    t = tier(w)
    items = PREV.get(name, [])
    n = len(items)
    k = kind_of(name)
    r = radius(w)
    step = {"s": 3, "m": 5, "l": 7}[t]
    layers = 0 if n <= 1 else (1 if COUNTS.get(name, n) < 10 else 2)
    fh = h - 2 * step
    b = []
    if n == 0:
        b.append(f'<rect x=".5" y="{2*step+.5}" width="{w-1}" height="{fh-1}" rx="{r}" fill="none" stroke="{EDGE["hover"]}" stroke-dasharray="4 3"/>')
        if t != "s":
            b.append(txt(w / 2, 2 * step + fh / 2 + 4, "Empty", anchor="middle"))
        return svg(w, h, "".join(b)), h
    tones = [PRIMARY, "#1A1715"]
    for i in range(layers, 0, -1):
        inset = i * step * 1.4
        b.append(f'<rect x="{inset+.5:.1f}" y="{2*step - i*step + .5:.1f}" width="{w-2*inset-1:.1f}" height="{fh-1}" rx="{r}" fill="{tones[i-1] if state == "rest" else FILL[state]}" stroke="{EDGE["rest"]}"/>')
    dash = ' stroke-dasharray="4 3"' if k == "unfiled" else ""
    b.append(f'<rect x=".5" y="{2*step+.5}" width="{w-1}" height="{fh-1}" rx="{r}" fill="{FILL[state]}" stroke="{EDGE[state]}"{dash}/>')
    y0 = 2 * step
    pad = {"s": 6, "m": 9, "l": 12}[t]
    it = items[0]
    if t == "m":
        lab = it[1] if it[1] == "Today" else f"{it[2]} {it[3]}"
        b.append(txt(pad, y0 + pad + 10, lab, fill=T2))
        b.append(txt(pad, y0 + fh - pad, it[4], fill=T3))
    elif t == "l":
        b.append(txt(pad, y0 + pad + 10, it[1], fill=T3))
        words, l1, l2 = it[0].split(), "", ""
        for wd in words:
            if len((l1 + " " + wd).strip()) <= 17 and not l2:
                l1 = (l1 + " " + wd).strip()
            else:
                l2 = (l2 + " " + wd).strip()
        b.append(txt(pad, y0 + pad + 30, l1, size=13, weight=600, fill=T1))
        if l2:
            b.append(txt(pad, y0 + pad + 46, fit(l2, 17), size=13, weight=600, fill=T1))
        b.append(txt(pad, y0 + fh - pad, it[4], fill=T3))
    else:
        b.append(f'<rect x="{pad}" y="{y0 + fh/2 - 1.2:.1f}" width="{(w-2*pad)*.6:.1f}" height="2.4" rx="1.2" fill="{MARK}"/>')
    return svg(w, h, "".join(b)), h


# ---------------------------------------------------------------- list and column row glyphs (18 point)
def row_glyph(style, name):
    items = PREV.get(name, [])
    w, h = 18, 14
    dash = ' stroke-dasharray="2 1.5"' if name == "Unfiled" or not items else ""
    plate = f'<rect x=".5" y=".5" width="17" height="13" rx="3.5" fill="{RAISED if items else "none"}" stroke="rgba(255,255,255,.36)"{dash}/>'
    mark = ""
    if style == "a-outline" and items:
        mark = f'<circle cx="13" cy="4.5" r="1.8" fill="{MIST if days_ago(items[0]) <= 7 else "none"}" stroke="{MIST}" stroke-width=".9"/>'
    elif style == "b-timeline" and items:
        mark = "".join(f'<rect x="{3+i*2.6:.1f}" y="{10-hh}" width="1.2" height="{hh}" fill="{MIST if i == 4 else MARK}"/>' for i, hh in enumerate((3, 5, 2, 4, 6)))
    elif style == "c-rows" and items:
        mark = "".join(f'<rect x="3.5" y="{3.6+i*3:.1f}" width="{(9, 11, 7)[i]}" height="1.3" rx=".6" fill="{MIST if i == 0 else MARK}"/>' for i in range(3))
    elif style == "d-monogram":
        mark = f'<text x="9" y="10.4" text-anchor="middle" font-family="InterApp" font-size="8" font-weight="600" fill="{T2}">{esc(initials(name)[:1] if name != "Unfiled" else "-")}</text>'
    elif style == "e-dot" and items:
        mark = f'<circle cx="5.5" cy="5" r="2" fill="{TAG.get(name, MIST)}"/>'
    elif style == "f-layers" and items:
        plate = (f'<rect x="3" y=".5" width="12" height="4" rx="1.5" fill="{PRIMARY}" stroke="rgba(255,255,255,.19)"/>'
                 f'<rect x=".5" y="3" width="17" height="10.5" rx="3" fill="{RAISED}" stroke="rgba(255,255,255,.36)"' + dash + '/>')
    return f'<svg width="{w}" height="{h}" viewBox="0 0 {w} {h}">{plate}{mark}</svg>'


STYLES = {
    "a-outline": ("Outline and count", outline_icon),
    "b-timeline": ("Timeline", timeline_icon),
    "c-rows": ("Hairline rows", rows_icon),
    "d-monogram": ("Monogram", monogram_icon),
    "e-dot": ("Dot and age", dot_icon),
    "f-layers": ("Two layers", layers_icon),
}

DESCS = {
    "a-outline": "A flat raised tile with a hairline edge. The meeting count sits large and light in the bottom left, and a recency dot in the top right: filled for a meeting in the last seven days, a ring for older. The info line under the name shows the last date, so the count is not said twice.",
    "b-timeline": "A flat tile whose lower half is a faint eight-week timeline of the folder's meetings: one hairline bar per meeting at its date, its height the meeting's length, the newest in Mist. Busy folders read as dense, quiet ones as sparse, at every size.",
    "c-rows": "The newest three meetings as hairline rows on a flat tile. At small each row is a bar, at medium a date and a length bar, at large the title. The most literal preview of the six.",
    "d-monogram": "The folder's initials, large and light, on a flat tile, with seven dots under them that fill for the meetings of the last two weeks. Identity first, activity second.",
    "e-dot": "The quietest tile: a dot in the top left and the age of the newest meeting in the bottom left. The dot is Mist and takes a tag colour only when the operator sets one. A meeting today adds a ring.",
    "f-layers": "One flat card with up to two cards behind it in two tones of the surface ladder: no layer for one meeting, one for a few, two for many. The front card shows the newest date at medium and its title at large.",
}

STATE = {"style": None}


def icon4(style, name, w, count=None, state="rest"):
    return STYLES[style][1](name, w, state)


def info4(style, f):
    name, cnt = f[0], f[1]
    if cnt == 0:
        return "Empty"
    if style == "a-outline":
        it = PREV.get(name, [])
        return it[0][1] if it else ""
    return "1 meeting" if cnt == 1 else f"{cnt} meetings"


def tile4(style, name, count, info, w, on=False, hov=False):
    state = "sel" if on else ("hover" if hov else "rest")
    s, h = icon4(style, name, w, count, state)
    tw = max(96, w + 34)
    cls = "t3 t4" + (" on" if on else "")
    return (f'<div class="{cls}" style="width:{tw}px"><div class="ib">{s}</div>'
            f'<div class="nm" style="max-width:{tw-6}px">{esc(name)}</div><div class="inf">{info}</div></div>')


CSS4 = """
.t4 .ib{padding:4px;background:none!important}
.t4 .nm{margin-top:6px}
.cmp{padding:20px 24px;color:var(--t1)}
.cmp h1{font-size:20px;font-weight:600;margin:0 0 4px}
.cmp .sub{font-size:13px;color:var(--t2);margin:0 0 10px}
.cmp .crow{display:grid;grid-template-columns:150px repeat(7,1fr);align-items:end;border-top:1px solid var(--hair);padding:8px 0 6px}
.cmp .crow .lb{align-self:center;font-size:13px;font-weight:600}
.cmp .crow .lb em{display:block;font-style:normal;font-weight:400;font-size:11px;color:var(--t3);margin-top:3px}
.cmp .t3{padding-top:0}
.sg4{display:grid;grid-template-columns:130px 90px 140px 190px 1fr;align-items:end;column-gap:16px}
.sg4 .hd{font-size:11px;font-weight:600;color:var(--t3);letter-spacing:.6px;text-transform:uppercase;padding-bottom:8px;border-bottom:1px solid var(--hair)}
.sg4 .rl{font-size:13px;font-weight:600;align-self:stretch;display:flex;flex-direction:column;justify-content:center;border-bottom:1px solid var(--hair)}
.sg4 .rl em{display:block;font-style:normal;font-weight:400;font-size:12px;color:var(--t3);margin-top:3px}
.sg4 .cell{display:flex;flex-direction:column;align-items:center;padding:10px 0 6px;border-bottom:1px solid var(--hair);align-self:stretch;justify-content:flex-end}
.sg4 .cell .nm{font-size:12px;font-weight:500;margin-top:5px}
.sg4 .lst{border-bottom:1px solid var(--hair);align-self:stretch;display:flex;flex-direction:column;justify-content:center}
.lst .tr{height:28px;padding:0 6px;display:flex;align-items:center;gap:8px;font-size:13px;border-radius:6px}
.lst .tr .x{flex:1;min-width:0;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.lst .tr .latest{width:170px;color:var(--t2);font-size:12px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.lst .tr .c{width:24px;text-align:right;color:var(--t3);font-size:12px}
.lst .tr.sel{background:#26221F}
.stt{display:flex;gap:28px;margin-top:14px;align-items:flex-end}
.stt figure{margin:0;display:flex;flex-direction:column;align-items:center}
.stt figcaption{font-size:11px;color:var(--t3);margin-top:6px}
"""


def install(style):
    """Point round three's landing and pane at this round's tiles."""
    r3.CSS3 = r3.CSS3 + CSS4 if CSS4 not in r3.CSS3 else r3.CSS3
    r3.tile = lambda st, name, count, info, w, on=False: tile4(st, name, count, info4(st, (name, count)), w, on=on, hov=(name == "Random" and not on))
    r3.icon = lambda st, name, w, count: icon4(st, name, w, count, "rest")


def row_html(style, name, cnt, sel=False):
    latest = PREV.get(name, [])
    lt = f'{esc(latest[0][0])}, {latest[0][1]}' if latest else "No meetings"
    return (f'<div class="tr{" sel" if sel else ""}">{row_glyph(style, name)}<span class="x">{esc(name)}</span>'
            f'<span class="latest">{lt}</span><span class="c">{cnt}</span></div>')


def specimen(style):
    name, _ = STYLES[style]
    rows = [("Archive", 0, "Empty", "No meetings"), ("Quillet", 1, "One meeting", "A single meeting"),
            ("Launch planning", 38, "Many meetings", "Newest three, last eight weeks"),
            ("Dailies", 98, "Subfolders only", "Newest from its subfolders"), ("Unfiled", 10, "Unfiled", "Always last, dashed edge")]
    cells = ['<div class="hd">State</div><div class="hd">Small, 48</div><div class="hd">Medium, 96</div><div class="hd">Large, 144</div>'
             '<div class="hd">List and column row</div>']
    for fname, cnt, lab, sub in rows:
        cells.append(f'<div class="rl">{lab}<em>{sub}</em></div>')
        for w in (48, 96, 144):
            s, _ = icon4(style, fname, w, cnt)
            cells.append(f'<div class="cell">{s}<span class="nm">{esc(fname)}</span></div>')
        cells.append(f'<div class="lst">{row_html(style, fname, cnt, sel=(fname == "Launch planning"))}</div>')
    states = "".join(
        f'<figure>{tile4(style, "Launch planning", 38, info4(style, ("Launch planning", 38)), w, on=(st == "sel"), hov=(st == "hover"))}<figcaption>{cap}</figcaption></figure>'
        for w, st, cap in ((96, "rest", "Rest, medium"), (96, "hover", "Hover: hover fill, stronger edge"), (96, "sel", "Selected: selected plate, strong edge, name pill"),
                           (144, "sel", "Selected, large")))
    body = (f'<div class="spec"><h1>{name}: states and sizes</h1>'
            f'<p class="sub">{esc(DESCS[style])}</p>'
            f'<div class="sg4">{"".join(cells)}</div>'
            f'<div class="stt">{states}</div></div>')
    return f'<div style="width:100vw;min-height:100vh;background:var(--base);overflow:hidden">{body}</div>'


def comparison():
    folders = [("Dailies", 98), ("Launch planning", 38), ("Random", 19), ("Clients", 24), ("Quillet", 1), ("Archive", 0), ("Unfiled", 10)]
    rows = []
    for st, (nm, _) in STYLES.items():
        tiles = "".join(tile4(st, n, c, info4(st, (n, c)), 96, on=(n == "Launch planning")) for n, c in folders)
        rows.append(f'<div class="crow"><div class="lb">{nm}<em>{st[0].upper()}</em></div>{tiles}</div>')
    body = (f'<div class="cmp"><h1>Round four: six minimal folder tiles at the default size</h1>'
            f'<p class="sub">Medium, 96 points. Launch planning is selected. Quillet holds one meeting, Archive none. Placeholder names only.</p>'
            f'{"".join(rows)}</div>')
    return f'<div style="width:100vw;min-height:100vh;background:var(--base);overflow:hidden">{body}</div>'


SCREENS = [
    ("1-landing", "Icon view landing at the default medium size, Launch planning selected and Random hovered", lambda s: r3.landing(s, "medium")),
    ("2-specimen", "Empty, one, many, subfolders only and Unfiled at three sizes, the list row, and the rest, hover and selected states", specimen),
]


def page(body, w=1225, h=800, title="Mockup"):
    return r3.page(body, w=w, h=h, title=title)


def dir_page(style):
    name, _ = STYLES[style]
    css = r2.PAGE_CSS.replace("FONT/", r2.FONT_SCREEN)
    fig = "".join(f'<figure><img src="{k}.png" alt="{esc(cap)}" loading="lazy"><figcaption>{esc(cap)}</figcaption></figure>'
                  for k, cap, _ in SCREENS)
    out = (f'<!doctype html><html lang="en"><head><meta charset="utf-8"><title>{name}</title><style>{css}</style></head>'
           f'<body><main><span class="tag">087 round four</span><h1>{name}</h1><p>{esc(DESCS[style])}</p>'
           f'<p><a href="../index.html">Back to the comparison</a></p>{fig}</main></body></html>')
    with open(os.path.join(OUT, style, "index.html"), "w") as fh:
        fh.write(out)


def index_page():
    css = r2.PAGE_CSS.replace("FONT/", r2.FONT_SCREEN[3:])
    cards = "".join(f'<div class="card"><img src="{s}/1-landing.png" alt="{n} landing"><img src="{s}/2-specimen.png" alt="{n} states">'
                    f'<h3>{n}</h3><p>{esc(DESCS[s])}</p><p><a href="{s}/index.html">Both screens</a></p></div>' for s, (n, _) in STYLES.items())
    out = (f'<!doctype html><html lang="en"><head><meta charset="utf-8"><title>Folder browser, round four</title><style>{css}</style></head><body><main>'
           f'<span class="tag">087 round four</span><h1>Minimal dark folder tiles</h1>'
           f'<p>The operator asked for more minimal dark folders that do not need to look like folders. Round two\u2019s layout stays, and only the folder drawing changes. All titles, folders and people are placeholders.</p>'
           f'<h2>All six at the default size</h2><figure><img src="comparison/comparison.png" alt="Comparison sheet"></figure>'
           f'<h2>The six tiles</h2><div class="three">{cards}</div>'
           f'<p>The recommendation and the build notes are in decision.md.</p></main></body></html>')
    with open(os.path.join(OUT, "index.html"), "w") as fh:
        fh.write(out)


def main():
    for style in STYLES:
        install(style)
        d = os.path.join(OUT, style)
        os.makedirs(d, exist_ok=True)
        with open(os.path.join(d, "screens.txt"), "w") as st:
            for key, cap, fn in SCREENS:
                with open(os.path.join(d, key + ".html"), "w") as fh:
                    fh.write(page(fn(style), title=f"{STYLES[style][0]}: {cap}"))
                st.write(f"{key} 1225 {1180 if key == '2-specimen' else 800}\n")
        dir_page(style)
    d = os.path.join(OUT, "comparison")
    os.makedirs(d, exist_ok=True)
    with open(os.path.join(d, "comparison.html"), "w") as fh:
        fh.write(page(comparison(), title="Round four comparison"))
    with open(os.path.join(d, "screens.txt"), "w") as st:
        st.write("comparison 1225 900\n")
    index_page()
    print("wrote", OUT)


if __name__ == "__main__":
    main()
