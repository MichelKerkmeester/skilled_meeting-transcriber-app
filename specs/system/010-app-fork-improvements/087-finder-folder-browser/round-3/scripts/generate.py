#!/usr/bin/env python3
"""Round-three folder styles for the Meetings page Folder mode.

Round two's layout stays as it is: the view switch, the preview pane, the path
bar, the column view and the sidebar behaviour. This round changes only how a
folder is drawn, with three styles that each preview what the folder holds.
The chrome comes from round two's generator, imported unchanged.

Writes one HTML file per screen into ../mockups/<style>/, a page per style and a
comparison index. All meeting titles, folders and initials are placeholders.
Run render.sh afterwards to produce the PNGs headlessly.
"""
import html
import importlib.util
import os

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.normpath(os.path.join(HERE, "..", "mockups"))
R2 = os.path.normpath(os.path.join(HERE, "..", "..", "round-2", "scripts", "generate.py"))

_spec = importlib.util.spec_from_file_location("round2", R2)
r2 = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(r2)

ic, sidebar, topbar, today_line, actbar = r2.ic, r2.sidebar, r2.topbar, r2.today_line, r2.actbar
win, meeting_detail, pathbar, loc_title = r2.win, r2.meeting_detail, r2.pathbar, r2.loc_title
folder_glyph, doc_thumb, FONT_SCREEN = r2.folder_glyph, r2.doc_thumb, r2.FONT_SCREEN

# Clients gains a one-meeting folder and an empty one, so both states show in a real screen.
r2.SUBS["Clients"] = r2.SUBS["Clients"] + [("Quillet", 1, "Fri 27 Nov", "25m"), ("Archive", 0, "", "")]
FOLDERS = r2.FOLDERS
UNFILED = r2.UNFILED
TOTAL = r2.TOTAL

# ---------------------------------------------------------------- preview data (placeholders)
# Newest first: title, short date, day number, month, length.
PREV = {
    "Dailies": [("Platform daily", "Today", "17", "Dec", "20m"), ("Growth daily", "Today", "17", "Dec", "14m"),
                ("Design crit: settings", "Wed 16 Dec", "16", "Dec", "31m")],
    "Launch planning": [("Roadmap review", "Tue 15 Dec", "15", "Dec", "55m"), ("Priorities weekly", "Mon 14 Dec", "14", "Dec", "48m"),
                         ("Platform and product alignment", "Thu 10 Dec", "10", "Dec", "27m")],
    "Random": [("Coffee with design", "Fri 11 Dec", "11", "Dec", "22m"), ("Tooling show and tell", "Wed 9 Dec", "9", "Dec", "35m"),
               ("Offsite planning", "Mon 7 Dec", "7", "Dec", "18m")],
    "Design reviews": [("Settings crit", "Wed 9 Dec", "9", "Dec", "40m"), ("Onboarding flow review", "Tue 1 Dec", "1", "Dec", "52m"),
                       ("Icon pass", "Thu 26 Nov", "26", "Nov", "25m")],
    "Clients": [("Vantor budget review", "Mon 7 Dec", "7", "Dec", "25m"), ("Brennix Labs onboarding", "Fri 4 Dec", "4", "Dec", "35m"),
                ("Halvik scope call", "Thu 3 Dec", "3", "Dec", "42m")],
    "Hiring": [("Designer loop debrief", "Thu 26 Nov", "26", "Nov", "30m"), ("Engineer screen", "Tue 24 Nov", "24", "Nov", "45m"),
               ("Hiring sync", "Wed 18 Nov", "18", "Nov", "20m")],
    "Beta program": [("Search kick-off", "Wed 18 Nov", "18", "Nov", "40m"), ("Notch kick-off", "Tue 3 Nov", "3", "Nov", "30m"),
                  ("Templates kick-off", "Mon 19 Oct", "19", "Oct", "25m")],
    "Unfiled": [("Partner intro call", "Wed 16 Dec", "16", "Dec", "22m"), ("Quick sync", "Mon 14 Dec", "14", "Dec", "9m"),
                ("Untitled meeting", "Fri 11 Dec", "11", "Dec", "12m")],
    "Northwind": [("Northwind weekly", "Mon 7 Dec", "7", "Dec", "30m"), ("Northwind QBR", "Mon 30 Nov", "30", "Nov", "58m"),
                  ("Northwind weekly", "Mon 23 Nov", "23", "Nov", "28m")],
    "Halvik": [("Halvik scope call", "Thu 3 Dec", "3", "Dec", "42m"), ("Halvik launch standup", "Tue 1 Dec", "1", "Dec", "20m"),
               ("Halvik design handoff", "Mon 30 Nov", "30", "Nov", "35m")],
    "Orvel": [("Orvel partner check-in", "Tue 24 Nov", "24", "Nov", "30m"), ("Orvel contract walk", "Tue 17 Nov", "17", "Nov", "25m"),
              ("Orvel intro", "Tue 10 Nov", "10", "Nov", "20m")],
    "Quillet": [("Quillet intro call", "Fri 27 Nov", "27", "Nov", "25m")],
    "Archive": [],
    "D. Core": [("Platform daily", "Today", "17", "Dec", "20m"), ("Platform daily", "Wed 16 Dec", "16", "Dec", "18m"),
                    ("Platform daily", "Tue 15 Dec", "15", "Dec", "22m")],
}
# Relative meeting lengths of the newest twelve, drawn as the folder's waveform strip.
STRIP = [5, 8, 3, 9, 6, 4, 7, 10, 5, 6, 3, 8]
SUBONLY = {"Dailies"}  # folders whose meetings all sit in subfolders

# ---------------------------------------------------------------- tiers

def tier(w):
    """Semantic zoom: what a folder shows depends on its drawn width, not on a scale factor."""
    if w < 64:
        return "s"
    if w < 120:
        return "m"
    return "l"


def esc(t):
    return html.escape(t, quote=True)


_id = [0]


def uid():
    _id[0] += 1
    return _id[0]


BACK = ('<linearGradient id="bk{g}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#8e8a86"/>'
        '<stop offset="1" stop-color="#6f6b67"/></linearGradient>'
        '<linearGradient id="fr{g}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#bdb9b4"/>'
        '<stop offset="1" stop-color="#9e9a95"/></linearGradient>')


def back_path(w, h, k):
    """The Big Sur folder back with its tab, at width w."""
    r = 4.5 * k
    tab_w, tab_h = 22 * k, 5 * k
    return (f'M0 {tab_h + r}a{r} {r} 0 0 1 {r} -{r}h{tab_w - r}c{1.6*k} 0 {2.4*k} .5 {3.2*k} {1.4*k}'
            f'l{3.2*k} {3.6*k}H{w - r}a{r} {r} 0 0 1 {r} {r}V{h - r}a{r} {r} 0 0 1 -{r} {r}H{r}a{r} {r} 0 0 1 -{r} -{r}z')


def strip_svg(x, y, w, h, color, n=12, seed=0):
    gap = w / n
    bw = max(1.2, gap * 0.5)
    out = []
    for i in range(n):
        v = STRIP[(i + seed) % len(STRIP)] / 10
        bh = max(1.5, h * v)
        out.append(f'<rect x="{x + i*gap + (gap-bw)/2:.1f}" y="{y + (h-bh)/2:.1f}" width="{bw:.1f}" height="{bh:.1f}" rx="{bw/2:.1f}" fill="{color}"/>')
    return "".join(out)


def wave_svg(x, y, h, color, n=5):
    hs = [.45, .9, .6, 1, .5][:n]
    out = []
    for i, v in enumerate(hs):
        bh = h * v
        out.append(f'<rect x="{x + i*3.4:.1f}" y="{y + (h-bh)/2:.1f}" width="1.6" height="{bh:.1f}" rx=".8" fill="{color}"/>')
    return "".join(out)


# ---------------------------------------------------------------- style A: pages peek out

def peek_icon(name, w):
    """Graphite folder with the newest meetings rising out of it as paper pages.

    s: blank pages with summary bars. m: the front page is a date leaf (month over day
    number) and the pages behind it carry bars. l: the front page carries the title and
    date, and the front flap a waveform strip of recent lengths.
    """
    g = uid()
    k = w / 64
    h = round(w * 0.86)
    items = PREV.get(name, [])
    t = tier(w)
    tray = name == "Unfiled"
    flap_y = h * (0.58 if t != "s" else 0.50)
    parts = [f'<svg width="{w}" height="{h}" viewBox="0 0 {w} {h}"><defs>{BACK.format(g=g)}'
             f'<filter id="sh{g}" x="-20%" y="-20%" width="140%" height="140%"><feDropShadow dx="0" dy="{.6*k:.1f}" stdDeviation="{.6*k:.1f}" flood-color="#000" flood-opacity=".35"/></filter></defs>']
    top = 5 * k
    if tray:
        parts.append(f'<path d="M{3*k} {top+6*k} {8*k} {top}h{w-16*k}l{5*k} {6*k}V{h-4*k}a{4*k} {4*k} 0 0 1 -{4*k} {4*k}H{7*k}a{4*k} {4*k} 0 0 1 -{4*k} -{4*k}z" fill="url(#bk{g})"/>')
    else:
        parts.append(f'<path d="{back_path(w, h - top, k)}" transform="translate(0 {top})" fill="url(#bk{g})"/>')
    # pages: up to three, newest drawn last (in front)
    n = len(items)
    pw, ph = w * (0.50 if t != "l" else 0.54), h * 0.62
    slots = {1: [(0, 0)], 2: [(-0.13, -7), (0.10, 5)], 3: [(-0.20, -9), (0.19, 8), (0, -1)]}[n] if n else []
    order = list(range(n))[::-1]  # oldest first, newest last
    for pos, idx in enumerate(order):
        dx, rot = slots[pos]
        title, dshort, day, mon, ln = items[idx]
        cx = w / 2 + dx * w
        px, py = cx - pw / 2, h * (0.04 if idx == 0 else 0.13)
        front = idx == 0
        fill = "#f1efec" if front else "#d6d3cf"
        ink, ink2 = "#26221F", "#6d6965"
        body = [f'<rect x="{px:.1f}" y="{py:.1f}" width="{pw:.1f}" height="{ph:.1f}" rx="{2.6*k:.1f}" fill="{fill}" filter="url(#sh{g})"/>']
        if t == "s" or not front:
            for j in range(3):
                body.append(f'<rect x="{px+4*k:.1f}" y="{py+(5+j*5)*k:.1f}" width="{pw*(.7 if j else .5):.1f}" height="{2*k:.1f}" rx="{k:.1f}" fill="{ink2 if j else ink}"/>')
        elif t == "m":
            body.append(f'<text x="{cx:.1f}" y="{py + 13:.1f}" text-anchor="middle" font-family="InterApp" font-size="9.5" font-weight="600" fill="{ink2}" letter-spacing=".5">{mon.upper()}</text>'
                        f'<text x="{cx:.1f}" y="{py + 32:.1f}" text-anchor="middle" font-family="InterApp" font-size="19" font-weight="600" fill="{ink}">{day}</text>')
        else:
            words = title.split()
            l1, l2 = "", ""
            for wd in words:
                if len((l1 + " " + wd).strip()) <= 11 and not l2:
                    l1 = (l1 + " " + wd).strip()
                else:
                    l2 = (l2 + " " + wd).strip()
            if len(l2) > 11:
                l2 = l2[:10].rstrip() + "\u2026"
            tx = px + 6
            body.append(f'<text x="{tx:.1f}" y="{py+15:.1f}" font-family="InterApp" font-size="11" font-weight="600" fill="{ink}">{esc(l1)}</text>')
            if l2:
                body.append(f'<text x="{tx:.1f}" y="{py+28:.1f}" font-family="InterApp" font-size="11" font-weight="600" fill="{ink}">{esc(l2)}</text>')
            body.append(f'<text x="{tx:.1f}" y="{py+(42 if l2 else 29):.1f}" font-family="InterApp" font-size="10" font-weight="500" fill="{ink2}">{esc(dshort)}</text>')
        parts.append(f'<g transform="rotate({rot} {cx:.1f} {py+ph:.1f})">{"".join(body)}</g>')
    # front flap
    fy = flap_y
    if tray:
        parts.append(f'<path d="M{3*k} {fy}h{14*k}l{3*k} {5*k}h{w-46*k}l{3*k} -{5*k}h{14*k}V{h-4*k}a{4*k} {4*k} 0 0 1 -{4*k} {4*k}H{7*k}a{4*k} {4*k} 0 0 1 -{4*k} -{4*k}z" fill="url(#fr{g})"/>')
    else:
        parts.append(f'<rect x="0" y="{fy:.1f}" width="{w}" height="{h-fy:.1f}" rx="{4.5*k:.1f}" fill="url(#fr{g})"/>'
                     f'<path d="M{4.5*k:.1f} {fy+.7:.1f}H{w-4.5*k:.1f}" stroke="rgba(255,255,255,.55)" stroke-width="1"/>')
    if t == "l" and n:
        parts.append(strip_svg(w * .2, fy + (h - fy) * .32, w * .6, (h - fy) * .42, "rgba(38,34,31,.42)", seed=sum(map(ord, name))))
    if n == 0 and t != "s":
        parts.append(f'<text x="{w/2:.1f}" y="{fy + (h-fy)/2 + 4:.1f}" text-anchor="middle" font-family="InterApp" font-size="11" font-weight="500" fill="rgba(38,34,31,.6)">Empty</text>')
    parts.append("</svg>")
    return "".join(parts), h


# ---------------------------------------------------------------- style B: a label on the folder face

def label_icon(name, w, count=None):
    """Graphite folder whose front is a dark index label: the count, the newest date
    and the newest titles. s: the count alone. m: count, date and the newest title.
    l: count, date and the newest three titles.
    """
    g = uid()
    k = w / 64
    t = tier(w)
    h = round(w * (0.86 if t != "s" else 0.8))
    items = PREV.get(name, [])
    cnt = count if count is not None else 0
    top = 4 * k
    parts = [f'<svg width="{w}" height="{h}" viewBox="0 0 {w} {h}"><defs>{BACK.format(g=g)}</defs>',
             f'<path d="{back_path(w, h - top, k)}" transform="translate(0 {top})" fill="url(#bk{g})"/>']
    # paper edges above the label say "it holds pages"
    if items:
        for j, (inset, col) in enumerate(((6, "#cfccc8"), (10, "#efedea"))[:min(2, len(items))]):
            parts.append(f'<rect x="{inset*k:.1f}" y="{top + (6 + j*2.2)*k:.1f}" width="{w-2*inset*k:.1f}" height="{14*k:.1f}" rx="{2*k:.1f}" fill="{col}"/>')
    fy = top + (11 if t != "s" else 12) * k
    parts.append(f'<rect x="0" y="{fy:.1f}" width="{w}" height="{h-fy:.1f}" rx="{4.5*k:.1f}" fill="url(#fr{g})"/>'
                 f'<path d="M{4.5*k:.1f} {fy+.7:.1f}H{w-4.5*k:.1f}" stroke="rgba(255,255,255,.55)" stroke-width="1"/>')
    # the label plate
    m = 4 * k if t != "s" else 5 * k
    lx, ly, lw, lh = m, fy + m, w - 2 * m, h - fy - 2 * m
    parts.append(f'<rect x="{lx:.1f}" y="{ly:.1f}" width="{lw:.1f}" height="{lh:.1f}" rx="{3*k:.1f}" fill="#211d1a" stroke="rgba(255,255,255,.10)"/>')
    ink, ink2, ink3 = "#FFFFFF", "#B4B4B5", "#8C8D8D"
    if t == "s":
        parts.append(f'<text x="{w/2:.1f}" y="{ly + lh/2 + 4.5:.1f}" text-anchor="middle" font-family="InterApp" font-size="13" font-weight="600" fill="{ink if cnt else ink3}">{cnt if cnt else "0"}</text>')
    else:
        pad = 7 if t == "m" else 10
        fs_c = 16 if t == "m" else 18
        y = ly + pad + fs_c * .78
        parts.append(f'<text x="{lx+pad:.1f}" y="{y:.1f}" font-family="InterApp" font-size="{fs_c}" font-weight="600" fill="{ink if cnt else ink3}">{cnt}</text>')
        if items:
            parts.append(f'<text x="{lx+lw-pad:.1f}" y="{y:.1f}" text-anchor="end" font-family="InterApp" font-size="11" font-weight="500" fill="{ink3}">{esc(items[0][1] if t == "l" else items[0][2] + " " + items[0][3])}</text>')
        rows = items[: (1 if t == "m" else 3)]
        if not items:
            parts.append(f'<text x="{lx+pad:.1f}" y="{y + 18:.1f}" font-family="InterApp" font-size="11" font-weight="500" fill="{ink3}">Empty</text>')
        maxc = int((lw - 2 * pad) / 5.5)
        for i, r in enumerate(rows):
            yy = y + 15 + i * 14
            title = r[0]
            tt = title if len(title) <= maxc else title[:maxc - 1].rstrip() + "\u2026"
            parts.append(f'<text x="{lx+pad:.1f}" y="{yy:.1f}" font-family="InterApp" font-size="11" font-weight="500" fill="{ink2}">{esc(tt)}</text>')
    parts.append("</svg>")
    return "".join(parts), h


# ---------------------------------------------------------------- style C: a stack of meeting cards

def stack_icon(name, w):
    """No folder silhouette: the folder is a stack of its meetings, the newest on top,
    with a tab on the back card so it still reads as a folder. s: the top card shows a
    waveform. m: the date, then the title on two lines. l: date and length,
    the title on one line, then the next two meetings as lines. One meeting is a single card. Empty is a dashed outline.
    """
    g = uid()
    t = tier(w)
    h = round(w * 0.80)
    items = PREV.get(name, [])
    n = len(items)
    tray = name == "Unfiled"
    off = max(3, w * 0.045)
    layers = min(n, 3)
    cw, ch = w - 2 * off, h - 2 * off - w * 0.06
    x0, y0 = off, 2 * off + w * 0.06
    r = 6 if t != "s" else 4
    parts = [f'<svg width="{w}" height="{h}" viewBox="0 0 {w} {h}">']
    if n == 0:
        parts.append(f'<rect x="{x0+.5:.1f}" y="{y0+.5:.1f}" width="{cw-1:.1f}" height="{ch-1:.1f}" rx="{r}" fill="none" stroke="#5b5754" stroke-dasharray="4 3"/>'
                     f'<path d="M{x0+r:.1f} {y0+.5:.1f}V{y0-w*.06+r/2:.1f}q0 -{r/2} {r/2} -{r/2}H{x0+w*.3:.1f}q{r/2} 0 {r/2} {r/2}V{y0:.1f}" fill="none" stroke="#5b5754" stroke-dasharray="4 3"/>')
        if t != "s":
            parts.append(f'<text x="{x0+cw/2:.1f}" y="{y0+ch/2+4:.1f}" text-anchor="middle" font-family="InterApp" font-size="11" font-weight="500" fill="#8C8D8D">Empty</text>')
        parts.append("</svg>")
        return "".join(parts), h
    # back cards, offset up and right; the tab sits on the hindmost card
    fills = ["#2a2623", "#231f1c", "#1d1916"]
    for i in range(layers - 1, 0, -1):
        dx, dy = i * off * .55, -i * off
        parts.append(f'<rect x="{x0+dx:.1f}" y="{y0+dy:.1f}" width="{cw-2*dx:.1f}" height="{ch:.1f}" rx="{r}" fill="{fills[i]}" stroke="rgba(255,255,255,.18)"/>')
    tab_y = y0 - (layers - 1) * off - w * 0.06
    tab_x = x0 + (layers - 1) * off * .55
    if not tray:
        parts.append(f'<path d="M{tab_x:.1f} {tab_y + w*.06 + r:.1f}V{tab_y + r/2:.1f}q0 -{r/2} {r/2} -{r/2}H{tab_x + w*.26:.1f}q{r*.6:.1f} 0 {r:.1f} {r*.7:.1f}l{r*.8:.1f} {w*.06 - r*.2:.1f}z" fill="{fills[layers-1] if layers > 1 else fills[0]}" stroke="rgba(255,255,255,.12)"/>')
    # top card
    parts.append(f'<rect x="{x0:.1f}" y="{y0:.1f}" width="{cw:.1f}" height="{ch:.1f}" rx="{r}" fill="#2c2825" stroke="rgba(255,255,255,{.30 if not tray else .18})"'
                 + (' stroke-dasharray="5 3"' if tray else '') + '/>')
    title, dshort, day, mon, ln = items[0]
    ink, ink2, ink3 = "#FFFFFF", "#B4B4B5", "#8C8D8D"
    if t == "s":
        parts.append(wave_svg(x0 + cw / 2 - 7.5, y0 + ch / 2 - 7, 14, ink2))
    else:
        pad = 8 if t == "m" else 11
        y = y0 + pad + 9
        # first row: date at the left, a waveform and the length at the right
        parts.append(f'<text x="{x0+pad:.1f}" y="{y:.1f}" font-family="InterApp" font-size="11" font-weight="500" fill="{ink3}">{esc(dshort)}</text>')
        if t == "l":  # at medium the date and the length do not both fit
            parts.append(f'<text x="{x0+cw-pad:.1f}" y="{y:.1f}" text-anchor="end" font-family="InterApp" font-size="11" font-weight="500" fill="{ink2}">{ln}</text>')
            parts.append(wave_svg(x0 + cw - pad - 6.4 * len(ln) - 23, y - 8.5, 9, ink3))
        fs = 12 if t == "m" else 13
        maxc = int((cw - 2 * pad) / (fs * .52))
        words, lines, cur = title.split(), [], ""
        for wd in words:
            if len((cur + " " + wd).strip()) <= maxc:
                cur = (cur + " " + wd).strip()
            else:
                lines.append(cur)
                cur = wd
        lines.append(cur)
        keep = 2 if t == "m" or n == 1 else 1
        if len(lines) > keep:
            lines = lines[:keep - 1] + [(lines[keep - 1] + " " + lines[keep])[:maxc - 1].rstrip() + "\u2026"]
        for i, l in enumerate(lines):
            parts.append(f'<text x="{x0+pad:.1f}" y="{y + 17 + i*(fs+3):.1f}" font-family="InterApp" font-size="{fs}" font-weight="600" fill="{ink}">{esc(l)}</text>')
        if t == "l":
            mc = int((cw - 2 * pad) / 6.4)
            for i, r_ in enumerate(items[1:3]):
                yy = y + 37 + i * 15
                tt = r_[0] if len(r_[0]) <= mc else r_[0][:mc - 1].rstrip() + "\u2026"
                parts.append(f'<text x="{x0+pad:.1f}" y="{yy:.1f}" font-family="InterApp" font-size="11" font-weight="500" fill="{ink3}">{esc(tt)}</text>')
    parts.append("</svg>")
    return "".join(parts), h


STYLES = {
    "a-peek": ("Pages peek out", peek_icon),
    "b-label": ("A label on the face", label_icon),
    "c-stack": ("A stack of meetings", stack_icon),
}


def icon(style, name, w, count):
    fn = STYLES[style][1]
    if style == "b-label":
        return fn(name, w, count)
    return fn(name, w)


# ---------------------------------------------------------------- tiles and pages

CSS3 = """
.igrid3{display:grid;justify-content:start}
.t3{display:flex;flex-direction:column;align-items:center;padding-top:4px}
.t3 .ib{display:flex;align-items:flex-end;justify-content:center;border-radius:10px;padding:6px}
.t3 .nm{margin-top:4px;font-size:12.5px;font-weight:500;line-height:1.25;text-align:center;padding:1px 6px;border-radius:5px;overflow:hidden;display:-webkit-box;-webkit-line-clamp:2;-webkit-box-orient:vertical}
.t3 .inf{font-size:11px;color:var(--t3);margin-top:2px;white-space:nowrap}
.t3.on .ib{background:rgba(255,255,255,.08)}
.t3.on .nm{background:#4a4745;color:#fff}
.zoom{display:flex;align-items:center;gap:7px;color:var(--t3);font-size:11.5px}
.zoom .trk{position:relative;width:84px;height:3px;border-radius:2px;background:#3a3633}
.zoom .trk i{position:absolute;top:-5px;width:13px;height:13px;border-radius:50%;background:#E6E6E6;box-shadow:0 1px 2px rgba(0,0,0,.5)}
.zoom .sm,.zoom .lg{border:1.3px solid #8C8D8D;border-radius:2px}
.zoom .sm{width:7px;height:6px}.zoom .lg{width:12px;height:10px}
.spec{padding:18px 22px;color:var(--t1)}
.spec h1{font-size:20px;font-weight:600;margin:0 0 4px}
.spec .sub{font-size:13px;color:var(--t2);margin:0 0 14px}
.sg{display:grid;grid-template-columns:120px 100px 150px 200px 1fr;align-items:end;column-gap:16px}
.sg .hd{font-size:11px;font-weight:600;color:var(--t3);letter-spacing:.6px;text-transform:uppercase;padding-bottom:8px;border-bottom:1px solid var(--hair);align-self:end}
.sg .rl{font-size:13px;font-weight:600;color:var(--t1);align-self:center}
.sg .rl em{display:block;font-style:normal;font-weight:400;font-size:12px;color:var(--t3);margin-top:3px}
.sg .cell{display:flex;flex-direction:column;align-items:center;padding:10px 0 6px;border-bottom:1px solid var(--hair);height:100%;justify-content:flex-end}
.sg .rl,.sg .lst{border-bottom:1px solid var(--hair);height:100%;display:flex;flex-direction:column;justify-content:center}
.sg .cell .nm{font-size:12px;font-weight:500;margin-top:4px}
.sg .cell .inf{font-size:11px;color:var(--t3)}
.lst .tr{height:28px;padding:0 6px}
.lst .tr .latest{width:170px;color:var(--t2);font-size:12.5px;overflow:hidden;text-overflow:ellipsis}
.lst .cap{font-size:11px;color:var(--t3);margin:0 6px 4px}
"""

SIZES = {"small": 48, "medium": 96, "large": 144}
KNOB = {"small": 6, "medium": 38, "large": 72}


def tile(style, name, count, info, w, on=False):
    svg, h = icon(style, name, w, count)
    tw = max(96, w + 34)
    cls = "t3" + (" on" if on else "")
    return (f'<div class="{cls}" style="width:{tw}px"><div class="ib">{svg}</div>'
            f'<div class="nm" style="max-width:{tw-6}px">{esc(name)}</div><div class="inf">{info}</div></div>')


def zoom_ctl(size):
    return (f'<span class="zoom"><span class="sm"></span><span class="trk"><i style="left:{KNOB[size]}px"></i></span>'
            f'<span class="lg"></span></span>')


def pathbar_zoom(parts, size, right_txt=""):
    pb = pathbar(parts)
    z = f'<span class="r" style="display:flex;align-items:center;gap:14px">{right_txt}{zoom_ctl(size)}</span>'
    return pb.replace("</div>", z + "</div>", 1) if pb.endswith("</div>") else pb


def folder_info(f):
    name, cnt = f[0], f[1]
    if cnt == 0:
        return "Empty"
    return "1 meeting" if cnt == 1 else f"{cnt} meetings"


def folder_detail3(style, f):
    """Round two's folder summary pane, with the selected folder drawn large in the chosen style."""
    name, cnt, last, rec, ppl, nsub = f
    svg, _ = icon(style, name, 144, cnt)
    rows = "".join(f'<div class="mini">{ic("wave", 14)}<span class="nm">{esc(t[0])}</span><span class="m">{t[1]}</span></div>'
                   for t in PREV.get(name, []))
    sub = f'<span>Subfolders</span><div>{nsub}</div>' if nsub else ""
    return (f'<div class="detail"><div style="display:flex;justify-content:center;margin:4px 0 12px">{svg}</div>'
            f'<h4>{esc(name)}</h4><div class="st">Folder, {folder_info(f).lower()}</div>'
            f'<div class="kv"><span>Last meeting</span><div>{last}</div><span>Recorded</span><div>{rec}</div>'
            f'{sub}<span>People</span><div style="display:flex;align-items:center">{r2.ava(ppl)}</div></div>'
            f'<div class="lab">Newest in this folder</div>{rows}</div>')


def page(body, w=1225, h=800, title="Mockup"):
    css = (r2.CSS + CSS3).replace("FONT/", FONT_SCREEN)
    return (f'<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width={w}">'
            f'<title>{title}</title><style>{css}</style></head>'
            f'<body style="width:{w}px;min-height:{h}px">{body}</body></html>')


def landing(style, size):
    w = SIZES[size]
    folders = FOLDERS + [UNFILED]
    tw = max(96, w + 34)
    grid = "".join(tile(style, f[0], f[1], folder_info(f), w, on=(f[0] == "Launch planning")) for f in folders)
    gap = "14px 4px" if size != "small" else "8px 0"
    main = (topbar() + loc_title("Meetings", f"{len(folders)} folders, {TOTAL} meetings", glyph="m") + today_line()
            + '<div class="body"><div class="pane-c"><div class="scroll">'
            + f'<div class="igrid3" style="grid-template-columns:repeat(auto-fill,{tw}px);gap:{gap}">{grid}</div></div>'
            + pathbar_zoom(["Meetings", "Launch planning"], size, "8 folders, 1 selected") + '</div>'
            + folder_detail3(style, FOLDERS[1]) + '</div>'
            + actbar('<b>Launch planning</b><span>38 meetings</span>',
                     [("Open", "↵", True), ("Enclosing folder", "⌘↑", False), ("View", "⌃⌘1", False), ("Actions", "⌘K", False)]))
    return win(sidebar(), main)


def sidebar_folder(style):
    w = SIZES["medium"]
    tw = w + 34
    subs = r2.SUBS["Clients"]
    tiles = "".join(tile(style, n, c, ("Empty" if c == 0 else "1 meeting" if c == 1 else f"{c} meetings"), w, on=(n == "Quillet"))
                    for n, c, *_ in subs)
    meets = "".join(r2.a_meet_tile(m) for m in r2.MEET["Clients"])
    main = (topbar("Search Clients...") + loc_title("Clients", "5 folders, 5 meetings, 24 in all", back=True)
            + '<div class="body"><div class="pane-c"><div class="scroll">'
            + f'<div class="grp"><b>Folders</b><span>5</span><span class="rule"></span></div>'
            + f'<div class="igrid3" style="grid-template-columns:repeat(auto-fill,{tw}px);gap:10px 4px;margin-bottom:8px">{tiles}</div>'
            + '<div class="grp"><b>Meetings</b><span>5</span><span class="rule"></span><span>Sorted by last meeting</span></div>'
            + '<div class="igrid">' + meets + '</div></div>'
            + pathbar_zoom(["Meetings", "Clients", "Quillet"], "medium", "5 folders, 5 meetings") + '</div>'
            + folder_detail3(style, ("Quillet", 1, "Fri 27 Nov", "25m", 2, 0)) + '</div>'
            + actbar('<b>Quillet</b><span>1 meeting</span>', [("Open", "↵", True), ("Enclosing folder", "⌘↑", False), ("Back", "⌘[", False), ("Actions", "⌘K", False)]))
    return win(sidebar("Clients", ("Clients",)), main)


def specimen(style):
    name, _ = STYLES[style]
    rows = [("Archive", 0, "Empty", "No meetings"), ("Quillet", 1, "One meeting", "A single page"),
            ("Launch planning", 38, "Many meetings", "The newest three"), ("Dailies", 98, "Subfolders only", "Newest from its subfolders"),
            ("Unfiled", 10, "Unfiled", "Always last")]
    cells = ['<div class="hd">State</div><div class="hd">Small, 48</div><div class="hd">Medium, 96</div><div class="hd">Large, 144</div>'
             '<div class="hd">List and column rows</div>']
    for fname, cnt, lab, sub in rows:
        cells.append(f'<div class="rl">{lab}<em>{sub}</em></div>')
        for w in (48, 96, 144):
            svg, _ = icon(style, fname, w, cnt)
            cells.append(f'<div class="cell">{svg}<span class="nm">{esc(fname)}</span></div>')
        latest = PREV.get(fname, [])
        lt = f'{esc(latest[0][0])}, {latest[0][1]}' if latest else "No meetings"
        g = folder_glyph(18, "tray" if fname == "Unfiled" else "plain")
        cells.append(f'<div class="lst"><div class="tr"><span class="n f"><span class="tw"></span>{g}<span class="x">{esc(fname)}</span></span>'
                     f'<span class="latest">{lt}</span><span class="c c-cnt">{cnt}</span></div></div>')
    body = (f'<div class="spec"><h1>{name}: states and sizes</h1>'
            f'<p class="sub">Each folder is drawn at the three icon sizes of the zoom slider. List and column rows keep the 18 point plain folder and gain a Latest column, because a preview cannot read at that size.</p>'
            f'<div class="sg">{"".join(cells)}</div></div>')
    return f'<div style="width:100vw;height:100vh;background:var(--base);overflow:hidden">{body}</div>'


SCREENS = [
    ("1-landing", "Icon view landing at the default medium size, Launch planning selected", lambda s: landing(s, "medium")),
    ("2-sidebar-folder", "A sidebar click on Clients: its five subfolders, among them one with a single meeting and an empty one", sidebar_folder),
    ("3-small", "The landing with the icon size slider at its small end", lambda s: landing(s, "small")),
    ("4-large", "The landing with the icon size slider at its large end", lambda s: landing(s, "large")),
    ("5-specimen", "Every state at every size, and the list and column row", specimen),
]

DESCS = {
    "a-peek": "The round-two Graphite folder stays, and the newest three meetings rise out of it as paper pages. At the default size each page is a date leaf, the day number over the month, so you read how recent a folder is at a glance. At the large size the front page carries its title and date, and the front flap a waveform strip of the recent lengths. Closest to Finder and to what the operator already liked.",
    "b-label": "The folder\u2019s front becomes a dark index label: the meeting count large, the newest date, and the newest titles as readable lines. At the small size the label shows only the count. The most information per folder, and every word on it is real text at 11 points or larger.",
    "c-stack": "The folder becomes a stack of its own meetings, the newest card on top with its date, title, waveform and length, and a tab on the back card so it still reads as a folder. One meeting is a single card and an empty folder a dashed outline. The most distinctive, the least Finder-like.",
}


def dir_page(style):
    name, _ = STYLES[style]
    css = r2.PAGE_CSS.replace("FONT/", FONT_SCREEN)
    fig = "".join(f'<figure><img src="{k}.png" alt="{esc(cap)}" loading="lazy"><figcaption><b>{k.split("-",1)[1].replace("-", " ").capitalize()}.</b> {esc(cap)}</figcaption></figure>'
                  for k, cap, _ in SCREENS)
    html_ = (f'<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">'
             f'<title>{name}</title><style>{css}</style></head>'
             f'<body><main><span class="tag">087 round three</span><h1>{name}</h1><p>{DESCS[style]}</p>'
             f'<p><a href="../index.html">Back to the comparison</a></p>{fig}</main></body></html>')
    with open(os.path.join(OUT, style, "index.html"), "w") as fh:
        fh.write(html_)


def index_page():
    css = r2.PAGE_CSS.replace("FONT/", FONT_SCREEN[3:])
    c = "".join(f'<div class="card"><img src="{s}/1-landing.png" alt="{n} landing"><img src="{s}/5-specimen.png" alt="{n} states">'
                f'<h3>{n}</h3><p>{DESCS[s]}</p><p><a href="{s}/index.html">All five screens</a></p></div>' for s, (n, _) in STYLES.items())
    html_ = (f'<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">'
             f'<title>Folder browser, round three</title><style>{css}</style></head><body><main>'
             f'<span class="tag">087 round three</span><h1>Folder styles that preview what is inside</h1>'
             f'<p>The operator liked round two\u2019s direction A and asked for folders that are more custom styled, with some sort of preview. The layout stays: the view switch, the preview pane, the path bar, the column view and the sidebar click. Only the folder changes. All titles, folders and initials are placeholders.</p>'
             f'<h2>Before: round two</h2><figure><img src="../../round-2/mockups/a-finder/1-landing.png" alt="Round two landing"></figure>'
             f'<h2>The three styles</h2><div class="three">{c}</div>'
             f'<p>The recommendation and how it changes the build plan are in decision.md. The research with every link is research/round-3.md.</p>'
             f'</main></body></html>')
    with open(os.path.join(OUT, "index.html"), "w") as fh:
        fh.write(html_)


def main():
    for style in STYLES:
        d = os.path.join(OUT, style)
        os.makedirs(d, exist_ok=True)
        with open(os.path.join(d, "screens.txt"), "w") as st:
            for key, cap, fn in SCREENS:
                with open(os.path.join(d, key + ".html"), "w") as fh:
                    fh.write(page(fn(style), title=f"{STYLES[style][0]}: {cap}"))
                st.write(f"{key} 1225 {940 if key == '5-specimen' else 800}\n")
        dir_page(style)
    index_page()
    print("wrote", OUT)


if __name__ == "__main__":
    main()
