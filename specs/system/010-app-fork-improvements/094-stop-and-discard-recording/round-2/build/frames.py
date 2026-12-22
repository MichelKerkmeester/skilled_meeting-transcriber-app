#!/usr/bin/env python3
"""Writes the round-two mockup frames as static HTML next to this folder.

Two drawing modes, kept apart on purpose:
- native: what AppKit draws (NSMenu, NSAlert). System font, system metrics, and only the
  parts the app controls are changed (titles, order, separators, key equivalents).
- design system: what the app draws itself (action panels, notch, pill). Inter and the
  TranscriberTheme role values from app/design-system/styles/mapping.md, with no system blue.
"""
from pathlib import Path

OUT = Path(__file__).resolve().parent.parent
ASSETS = "../../../../../app"

TOKENS = """
:root{
  --deep:#0B0908; --base:#0F0D0B; --raised:#181513; --hover:#1C1916; --surface:#201C19;
  --selected:#26221F; --border:rgba(255,255,255,.19); --strong:rgba(255,255,255,.36);
  --hairline:#24201E; --listborder:#2F3031; --iron:#454647; --mist:#E6E6E6;
  --t1:#FFFFFF; --t2:#B4B4B5; --t3:#8C8D8D; --coral:#FF6363; --amber:#FFC531; --green:#59D499;
}
"""

FONTS = f"""
@font-face{{font-family:Inter;src:url({ASSETS}/assets/fonts/Inter-Regular.ttf);font-weight:400}}
@font-face{{font-family:Inter;src:url({ASSETS}/assets/fonts/Inter-Medium.ttf);font-weight:500}}
@font-face{{font-family:Inter;src:url({ASSETS}/assets/fonts/Inter-SemiBold.ttf);font-weight:600}}
"""

BASE_CSS = TOKENS + FONTS + """
*{box-sizing:border-box;margin:0;padding:0}
body{background:var(--deep);color:var(--t1);font-family:Inter;font-size:13px;padding:28px;width:1280px}
h1{font-size:20px;font-weight:600;margin-bottom:6px}
.lede{color:var(--t2);font-size:13px;line-height:1.5;max-width:1100px;margin-bottom:22px}
.grid{display:grid;grid-template-columns:1fr 1fr;gap:20px;align-items:start}
.grid.one{grid-template-columns:1fr}
.card{background:var(--base);border:1px solid var(--border);border-radius:16px;overflow:hidden;display:flex;flex-direction:column}
.card-head{display:flex;align-items:center;gap:8px;padding:12px 16px;border-bottom:1px solid var(--hairline)}
.card-head b{font-weight:600;font-size:13px}
.card-head span{color:var(--t3);font-size:12px}
.tag{margin-left:auto;font-size:11px;font-weight:500;border-radius:6px;padding:2px 7px}
.tag.native{color:var(--t2);background:rgba(180,180,181,.12)}
.tag.ds{color:var(--green);background:rgba(89,212,153,.12)}
.stage{padding:22px;display:flex;justify-content:center;align-items:flex-start;gap:24px;flex:1}
.note{border-top:1px solid var(--hairline);padding:12px 16px;color:var(--t2);font-size:12px;line-height:1.55}
.note b{color:var(--t1);font-weight:600}
.note .c{color:var(--coral)}

/* ---------- design system action panel (TranscriberActionPanel) ---------- */
.panel{width:330px;background:var(--raised);border:1px solid var(--listborder);border-radius:12px;
  box-shadow:0 18px 25px rgba(0,0,0,.8);position:relative;overflow:hidden;flex:none}
.panel:before{content:"";position:absolute;top:1px;left:12px;right:12px;height:1px;background:rgba(255,255,255,.07)}
.panel .q{height:34px;display:flex;align-items:center;padding:0 10px;color:var(--t3);font-size:13px;border-bottom:1px solid var(--hairline)}
.panel .body{padding:6px}
.panel .sec{color:var(--t3);font-size:11px;font-weight:500;padding:6px 10px 3px}
.panel .rule{height:1px;background:var(--hairline);margin:4px 0}
.row{height:32px;display:flex;align-items:center;gap:10px;padding:0 10px;border-radius:7px;font-weight:500;font-size:13px}
.row.sel{background:var(--selected)}
.row .ic{width:15px;display:flex;justify-content:center;color:var(--t2)}
.row .ic svg{width:12px;height:12px}
.row .t{flex:1;white-space:nowrap}
.row.destr{color:var(--coral)} .row.destr .ic{color:var(--coral)}
.row.off{color:var(--t3)} .row.off .ic{color:var(--t3)}
.cap{font-size:11px;font-weight:500;color:var(--t1);min-width:18px;height:17px;padding:0 5px;display:inline-flex;
  align-items:center;justify-content:center;background:var(--surface);border:1px solid var(--listborder);border-radius:4px;
  box-shadow:inset 0 1px 0 rgba(255,255,255,.08)}
.row.off .cap{color:var(--t3)}
.panel-label{color:var(--t3);font-size:11px;font-weight:500;margin-bottom:8px;text-align:left}

/* ---------- native macOS dark menu (NSMenu as AppKit draws it) ---------- */
.desk{background:#16181c;border-radius:10px;width:100%;position:relative;overflow:hidden}
.menubar{height:26px;background:rgba(30,30,32,.92);display:flex;align-items:center;padding:0 12px;gap:16px;
  font-family:-apple-system,system-ui;font-size:13px;color:rgba(255,255,255,.92)}
.menubar .app{font-weight:700}
.menubar .open{background:rgba(255,255,255,.18);border-radius:5px;padding:1px 7px;margin:0 -7px}
.menubar .right{margin-left:auto;display:flex;gap:16px;align-items:center}
.si{display:inline-flex;align-items:center;justify-content:center;background:rgba(255,255,255,.18);border-radius:5px;padding:2px 6px}
.nmenu{font-family:-apple-system,system-ui;font-size:13px;color:rgba(255,255,255,.88);
  background:rgba(40,40,42,.96);border:.5px solid rgba(255,255,255,.2);border-radius:11px;padding:5px;
  box-shadow:0 0 0 .5px rgba(0,0,0,.8),0 10px 30px rgba(0,0,0,.55);position:absolute}
.ni{height:22px;display:flex;align-items:center;padding:0 9px 0 20px;border-radius:6px;white-space:nowrap}
.ni .k{margin-left:auto;padding-left:28px;color:rgba(255,255,255,.5);letter-spacing:1px}
.ni .sub{margin-left:auto;padding-left:28px;color:rgba(255,255,255,.5)}
.ni.off{color:rgba(255,255,255,.28)} .ni.off .k{color:rgba(255,255,255,.2)}
.ni.hl{background:var(--hl,#0a5fd6);color:#fff} .ni.hl .k{color:rgba(255,255,255,.85)}
.ni.hdr{color:rgba(255,255,255,.5);font-size:11px;font-weight:600;padding-left:9px;height:20px}
.nsep{height:1px;background:rgba(255,255,255,.11);margin:5px 9px}
.flag{position:absolute;font-family:Inter;font-size:11px;font-weight:500;color:var(--t2);display:flex;align-items:center;gap:6px}
.flag i{display:inline-block;width:18px;height:1px;background:var(--t3)}

/* ---------- native NSAlert sheet, darkAqua, macOS 26 layout ---------- */
.alert{width:300px;background:#1d1d1f;border:.5px solid rgba(255,255,255,.18);border-radius:22px;padding:20px;
  font-family:-apple-system,system-ui;color:rgba(255,255,255,.9);box-shadow:0 18px 40px rgba(0,0,0,.6)}
.alert img{width:56px;height:56px;border-radius:12px;display:block;margin-bottom:14px}
.alert .ttl{font-weight:700;font-size:13px;margin-bottom:6px}
.alert .msg{font-size:12px;line-height:1.45;color:rgba(255,255,255,.85);margin-bottom:12px}
.alert .chk{font-size:12px;display:flex;align-items:center;gap:7px;margin-bottom:14px}
.alert .chk i{width:14px;height:14px;border-radius:4px;border:1px solid rgba(255,255,255,.35);background:rgba(255,255,255,.06)}
.ab{height:28px;border-radius:14px;display:flex;align-items:center;justify-content:center;font-size:13px;margin-top:8px;
  background:rgba(255,255,255,.12);color:rgba(255,255,255,.92)}
.ab.neutral{background:var(--surface);border:1px solid var(--strong);color:#fff}
.ab.destr{background:rgba(255,69,58,.22);color:#ff6961}
.keyhint{font-family:Inter;font-size:11px;color:var(--t3);margin-top:3px;text-align:center}

/* ---------- order map ---------- */
.map{display:grid;grid-template-columns:150px repeat(5,1fr);gap:0;border:1px solid var(--border);border-radius:16px;overflow:hidden;background:var(--base)}
.map > div{padding:9px 12px;border-bottom:1px solid var(--hairline);border-right:1px solid var(--hairline);font-size:12px;line-height:1.5}
.map .h{font-weight:600;color:var(--t1);background:var(--raised);font-size:12px}
.map .g{color:var(--t3);font-weight:500;font-size:11px}
.map .destr{color:var(--coral);font-weight:500}
.map .na{color:var(--t3)}
.map .grp-d{background:rgba(255,99,99,.06)}
.map .k{color:var(--t3);font-size:11px;margin-left:4px}
.rules{margin-top:20px;display:grid;grid-template-columns:1fr 1fr;gap:14px 28px;color:var(--t2);font-size:12.5px;line-height:1.55}
.rules b{color:var(--t1);font-weight:600}

/* ---------- notch and pill ---------- */
.notch{display:flex;height:34px;background:#000;border-radius:0 0 12px 12px;color:#fff;font-family:Inter;align-items:center;
  border:.75px solid rgba(255,255,255,.08);border-top:none}
.wing{display:flex;align-items:center;gap:4px;padding:0 7px;height:100%}
.cut{width:180px;height:100%;background:#000}
.nb{width:22px;height:22px;display:flex;align-items:center;justify-content:center;border-radius:6px}
.nb.hot{outline:1px dashed var(--coral);outline-offset:2px}
.nb.stop{outline:1px dashed var(--t2);outline-offset:2px}
.nt{display:flex;flex-direction:column;font-size:10px;font-weight:600;line-height:1.2}
.nt small{font-size:9px;font-weight:400;color:rgba(255,255,255,.6)}
.wave{display:flex;gap:2px;align-items:center;height:20px}
.wave i{width:2px;background:var(--coral);border-radius:1px}
.pill{display:flex;align-items:center;height:28px;background:rgba(20,20,20,.94);border-radius:14px;border:1px solid rgba(255,255,255,.12);
  padding:0 2px;gap:8px;font-family:Inter;font-size:10px;font-weight:600;color:#fff}
.tip{font-family:Inter;font-size:11px;color:var(--t1);background:var(--raised);border:1px solid var(--listborder);border-radius:6px;padding:4px 8px;display:inline-block}
"""

SVG = {
    "open": '<svg viewBox="0 0 12 12"><path d="M3 9L9 3M4.5 3H9v4.5" stroke="currentColor" stroke-width="1.4" fill="none"/></svg>',
    "copy": '<svg viewBox="0 0 12 12"><rect x="3.5" y="3.5" width="7" height="7" rx="1.5" stroke="currentColor" fill="none" stroke-width="1.2"/><path d="M2 8V2.5A.5.5 0 0 1 2.5 2H8" stroke="currentColor" fill="none" stroke-width="1.2"/></svg>',
    "pause": '<svg viewBox="0 0 12 12"><rect x="2.5" y="2" width="2.5" height="8" fill="currentColor"/><rect x="7" y="2" width="2.5" height="8" fill="currentColor"/></svg>',
    "stop": '<svg viewBox="0 0 12 12"><rect x="2.5" y="2.5" width="7" height="7" rx="1" fill="currentColor"/></svg>',
    "mode": '<svg viewBox="0 0 12 12"><circle cx="4" cy="4.5" r="2" stroke="currentColor" fill="none" stroke-width="1.2"/><circle cx="8.5" cy="4.5" r="2" stroke="currentColor" fill="none" stroke-width="1.2"/><path d="M1 11c.5-2 2-3 3-3s2.5 1 3 3M6 11c.5-2 1.5-3 2.5-3s2 1 2.5 3" stroke="currentColor" fill="none" stroke-width="1.1"/></svg>',
    "mark": '<svg viewBox="0 0 12 12"><path d="M3 1.5h6v9L6 8.5 3 10.5z" stroke="currentColor" fill="none" stroke-width="1.2"/></svg>',
    "screen": '<svg viewBox="0 0 12 12"><circle cx="6" cy="6" r="4.5" stroke="currentColor" fill="none" stroke-width="1.2"/><circle cx="6" cy="6" r="2" fill="currentColor"/></svg>',
    "rename": '<svg viewBox="0 0 12 12"><path d="M2 10l1-3 5.5-5.5 2 2L5 9z" stroke="currentColor" fill="none" stroke-width="1.2"/></svg>',
    "folder": '<svg viewBox="0 0 12 12"><path d="M1.5 3h3l1 1h5v5.5h-9z" stroke="currentColor" fill="none" stroke-width="1.2"/></svg>',
    "people": '<svg viewBox="0 0 12 12"><circle cx="4.5" cy="4" r="2" stroke="currentColor" fill="none" stroke-width="1.2"/><path d="M1 10.5c.5-2 2-3 3.5-3s3 1 3.5 3" stroke="currentColor" fill="none" stroke-width="1.2"/><path d="M8 2.2a2 2 0 0 1 0 3.6M9.5 7.6c.8.5 1.3 1.5 1.5 2.9" stroke="currentColor" fill="none" stroke-width="1.1"/></svg>',
    "bin": '<svg viewBox="0 0 12 12"><path d="M1.5 2.5h9M3 2.5l.6 8h4.8l.6-8M4.5 2.5V1.5h3v1M5 5l2 3M7 5L5 8" stroke="currentColor" fill="none" stroke-width="1.1"/></svg>',
    "trash": '<svg viewBox="0 0 12 12"><path d="M1.5 2.5h9M3 2.5l.6 8h4.8l.6-8M4.5 2.5V1.5h3v1" stroke="currentColor" fill="none" stroke-width="1.2"/></svg>',
    "notes": '<svg viewBox="0 0 12 12"><rect x="2" y="1.5" width="8" height="9" rx="1" stroke="currentColor" fill="none" stroke-width="1.2"/><path d="M4 4.5h4M4 6.5h4M4 8.5h2.5" stroke="currentColor" stroke-width="1"/></svg>',
    "quote": '<svg viewBox="0 0 12 12"><path d="M2 3h8M2 6h8M2 9h5" stroke="currentColor" stroke-width="1.3"/></svg>',
    "ask": '<svg viewBox="0 0 12 12"><path d="M1.5 2h6v4.5h-3L2.5 8V6.5h-1zM8.5 4.5h2v4h-1V10L8 8.5H5.5V7.5" stroke="currentColor" fill="none" stroke-width="1.05"/></svg>',
    "template": '<svg viewBox="0 0 12 12"><rect x="1.5" y="2" width="8" height="8.5" rx="1" stroke="currentColor" fill="none" stroke-width="1.2"/><path d="M5 7.5l5-5.5" stroke="currentColor" stroke-width="1.2"/></svg>',
}


def row(icon, title, key=None, kind="", new=False):
    cls = "row " + kind
    cap = f'<span class="cap">{key}</span>' if key else ""
    badge = ' <span class="cap" style="color:var(--green);background:rgba(89,212,153,.12);border-color:transparent;box-shadow:none">New</span>' if new else ""
    return f'<div class="{cls}"><span class="ic">{SVG[icon]}</span><span class="t">{title}{badge}</span>{cap}</div>'


def panel(query, sections):
    body = []
    for i, (title, rows) in enumerate(sections):
        if i:
            body.append('<div class="rule"></div>')
        if title:
            body.append(f'<div class="sec">{title}</div>')
        body.extend(rows)
    return f'<div class="panel"><div class="q">{query}</div><div class="body">{"".join(body)}</div></div>'


def card(title, sub, tag, stage, note, stage_style=""):
    tagcls = "native" if tag.startswith("Native") else "ds"
    return (f'<div class="card"><div class="card-head"><b>{title}</b><span>{sub}</span>'
            f'<span class="tag {tagcls}">{tag}</span></div>'
            f'<div class="stage" style="{stage_style}">{stage}</div><div class="note">{note}</div></div>')


def page(name, title, lede, body, grid="grid"):
    html = (f'<!doctype html><html><head><meta charset="utf-8"><title>{title}</title>'
            f'<style>{BASE_CSS}</style></head><body><h1>{title}</h1><p class="lede">{lede}</p>'
            f'<div class="{grid}">{body}</div></body></html>')
    (OUT / name).write_text(html)


def ni(title, key="", kind="", sub=False):
    k = f'<span class="k">{key}</span>' if key else ""
    s = '<span class="sub">›</span>' if sub else ""
    return f'<div class="ni {kind}">{title}{k}{s}</div>'


SEP = '<div class="nsep"></div>'

# ---------------------------------------------------------------- 01 order map
def order_map():
    cols = ["Status bar menu", "App Meeting menu", "Meetings actions panel", "Meeting page panel", "Notch and pill"]
    k = lambda s: f'<span class="k">{s}</span>'
    rows = [
        ("1. Go to the meeting", ["Open Skilled Transcriber", '<span class="na">not in this menu</span>',
                                  "Open notes " + k("↵") + "<br>Copy notes " + k("⇧⌘C"),
                                  "Copy notes " + k("⇧⌘C") + "<br>Show notes " + k("⌥⌘1") + "<br>Show transcript " + k("⌥⌘2") + "<br>Ask about this meeting " + k("⌘J"),
                                  "Meeting title (opens home)"], ""),
        ("2. Recording, common first", ["Keep Recording (countdown only)<br>Stop Meeting Recording<br>Pause Meeting Recording<br>Record Screen…",
                                        "Stop Recording " + k("⌘."),
                                        "Stop recording " + k("⌘.") + "<br>Pause recording<br>Switch to In person " + k("⌘L"),
                                        "Stop recording " + k("⌘.") + "<br>Pause recording<br>Switch to In person " + k("⌘L") + "<br>Mark this moment " + k("⇧⌘M") + "<br>Record screen…",
                                        "Pause, then Stop, both in the right wing"], ""),
        ("3. Notes and organize", ['<span class="na">Recent Dictations and the rest of the menu follow group 4</span>',
                                   '<span class="na">none</span>',
                                   "Rename… " + k("⌘R") + "<br>Move to folder… " + k("⇧⌘M"),
                                   "Change template… " + k("⌘T") + "<br>Rename…<br>Move to folder…<br>Edit people… " + k("⇧⌘P"),
                                   '<span class="na">none</span>'], ""),
        ("4. Destructive, last and apart", ['<span class="destr">Stop and Discard Recording…</span>',
                                            '<span class="destr">Stop and Discard Recording…</span> ' + k("⌥⌘."),
                                            '<span class="destr">Stop and discard…</span> ' + k("⌥⌘.") + '<br><span class="na">Delete meeting… (off while live)</span>',
                                            '<span class="destr">Stop and discard…</span> ' + k("⌥⌘.") + '<br><span class="na">Delete meeting… (off while live)</span>',
                                            '<span class="destr">Discard (x)</span> in the left wing or left end, across from Stop'], "grp-d"),
        ("While processing, after a plain Stop", ["Stop items gone, the menu shows Start Meeting Recording",
                                                  '<span class="na">Stop Recording off</span><br><span class="destr">Discard and Stop Processing…</span> ' + k("⌥⌘."),
                                                  "Open meeting " + k("↵") + '<br><span class="destr">Discard and stop processing…</span> ' + k("⌥⌘."),
                                                  "Meeting group, Organize group, then<br>" + '<span class="destr">Discard and stop processing…</span> ' + k("⌥⌘."),
                                                  '<span class="na">indicators hidden, no change</span>'], "grp-d"),
    ]
    cells = ['<div class="h">Group</div>'] + [f'<div class="h">{c}</div>' for c in cols]
    for g, vals, extra in rows:
        cells.append(f'<div class="g {extra}">{g}</div>')
        cells += [f'<div class="{extra}">{v}</div>' for v in vals]
    grid = '<div class="map">' + "".join(cells) + "</div>"
    rules = """<div class="rules">
<div><b>1. One order, four groups.</b> Go to the meeting, then recording, then notes and organize, then destructive. Every surface keeps the groups it has in this order and drops the ones it lacks, so the same thing sits in the same place everywhere. HIG Menus: put related items together and separate groups with a separator.</div>
<div><b>2. Common first.</b> Stop ends every recording once, so it leads the recording group. Pause and capture mode are occasional and follow it. The countdown's Keep Recording leads only while the countdown runs, because then it is the urgent choice. HIG Menus: list the most frequently used items first.</div>
<div><b>3. Destructive last, in its own group.</b> Stop and discard leaves the recording group and moves to the end, beside Delete meeting, with a separator and at least two rows between it and Stop. A slip off Stop lands on Pause or a separator, never on Discard. HIG Menus: put destructive items at the end, apart from frequent ones.</div>
<div><b>4. Never an alternate.</b> ⌥⌘. reads as Stop with a modifier, but the Meeting menu item is not an Option alternate of Stop. An alternate would draw Discard in Stop's exact slot while Option is held. HIG: alternates are for close variants, and a destructive action needs its own visible item.</div>
<div><b>5. Ellipsis where a confirmation follows.</b> Every discard item opens the sheet, so each title ends in an ellipsis. Stop has its own 068 warning sheet but keeps its short title, as today. HIG Menus: an ellipsis means more input is needed before the action runs.</div>
<div><b>6. Same words, case per surface.</b> Native menus take title case (Stop and Discard Recording…). The app's panels take sentence case (Stop and discard…), as their other rows do. "Keep recording" in the status menu becomes "Keep Recording" to match its menu.</div>
</div>"""
    page("01-order-map.html", "Round two, frame 1. One order on every surface",
         "Each column is a surface this feature touches. Rows are the four groups, top to bottom in the order they appear. Coral marks the destructive group. The same groups keep the same order everywhere.",
         grid + rules, grid="grid one")


# ---------------------------------------------------------------- 02 status bar menu
def status_menu():
    icon = '<span class="si"><svg width="14" height="12" viewBox="0 0 14 12"><path d="M1 6h1M3.5 3v6M6 1v10M8.5 3.5v5M11 5v2M13 6h0" stroke="white" stroke-width="1.4" stroke-linecap="round"/></svg></span>'
    bar = f'<div class="menubar"><span class="right">{icon}<span>Wi-Fi</span><span>Thu 17 Dec 12:07</span></span></div>'
    items = (ni("Open Skilled Transcriber") + SEP +
             ni("Stop Meeting Recording") + ni("Pause Meeting Recording") + ni("Record Screen…") + SEP +
             ni("Stop and Discard Recording…") + SEP +
             ni("Recent Dictations", sub=True) + ni("Dictation Model", sub=True) + ni("Cleanup Model", sub=True) +
             ni("Meetings Backend", sub=True) + SEP + ni("Time Turner", sub=True) + ni("Settings…") +
             ni("What’s New in Skilled Transcriber") + ni("Check for Updates…") + SEP + ni("Quit"))
    menu = f'<div class="nmenu" style="top:30px;right:120px;width:270px">{items}</div>'
    flags = ('<div class="flag" style="top:88px;right:20px"><i></i>group 2, Stop first</div>'
             '<div class="flag" style="top:170px;right:20px"><i></i>group 4, alone</div>')
    desk = f'<div class="desk" style="height:500px">{bar}{menu}{flags}</div>'
    live = card("Live recording, at rest", "status item menu", "Native NSMenu", desk,
                "<b>As macOS draws it.</b> <code>status-bar-controller.swift</code> builds a plain <code>NSMenu</code> and sets it as <code>statusItem.menu</code>. "
                "AppKit draws the material, font, highlight and separators, and the app's dark appearance makes it dark. "
                "The app controls only titles, order, separators, key equivalents and item images. "
                "Discard moves from last in the recording block to its own group under a separator, two rows and a separator away from Stop. "
                "No key equivalents are shown here, as today: the keys belong to the Meeting menu. No images are added, because no other item in this menu has one.")
    items2 = (ni("Open Skilled Transcriber") + SEP + ni("Keep Recording") + ni("Stop Meeting Recording") +
              ni("Pause Meeting Recording") + ni("Record Screen…") + SEP + ni("Stop and Discard Recording…") + SEP +
              ni("Recent Dictations", sub=True))
    desk2 = f'<div class="desk" style="height:250px">{bar}<div class="nmenu" style="top:30px;right:120px;width:270px">{items2}</div></div>'
    count = card("Call-end countdown running", "same menu, cut at the first submenu", "Native NSMenu", desk2,
                 "While the call-end countdown runs, <b>Keep Recording</b> leads the group because it is the urgent choice, and it takes title case like its neighbours. Today it reads \"Keep recording\" and sits after Pause.")
    hl_rows = lambda hl: (f'<div class="nmenu" style="position:relative;width:270px;--hl:{hl}">' + ni("Stop Meeting Recording") +
                          ni("Pause Meeting Recording") + ni("Record Screen…") + SEP + ni("Stop and Discard Recording…", kind="hl") + "</div>")
    strip = (f'<div><div class="panel-label">System accent Blue, the macOS default</div>{hl_rows("#0a5fd6")}</div>'
             f'<div><div class="panel-label">System accent Graphite</div>{hl_rows("#6b6b70")}</div>')
    hl = card("Hover highlight", "drawn by macOS, not the app", "Native NSMenu", strip,
              "<b>The blue in round one is not the app's.</b> A native menu highlights the hovered row in the person's system accent colour, the one set in System Settings, Appearance. "
              "The app has no accent colour asset, and none would help: a Mist accent under white menu text fails contrast. "
              "A custom panel is the only way to draw this highlight in design-system colours. This plan keeps the native menu, because a custom panel would have to rebuild its five submenus, menu keyboard navigation, type-to-select and VoiceOver, for one colour. decision.md section 5 has the reasoning.",
              stage_style="gap:40px")
    page("02-status-bar-menu.html", "Round two, frame 2. Status bar menu, native",
         "The menu macOS draws from the status item. Only titles, order and separators change.", live + count + hl)


# ---------------------------------------------------------------- 03 Meeting menu
def meeting_menu():
    bar = ('<div class="menubar"><span style="font-size:15px"></span><span class="app">Skilled Transcriber</span><span>Edit</span><span>View</span>'
           '<span class="open">Meeting</span><span>Window</span><span class="right"><span>Thu 17 Dec 12:07</span></span></div>')
    m1 = ni("Stop Recording", "⌘.") + SEP + ni("Stop and Discard Recording…", "⌥⌘.")
    m2 = ni("Stop Recording", "⌘.", kind="off") + SEP + ni("Discard and Stop Processing…", "⌥⌘.")
    d1 = f'<div class="desk" style="height:150px">{bar}<div class="nmenu" style="top:30px;left:268px;width:300px">{m1}</div></div>'
    d2 = f'<div class="desk" style="height:150px">{bar}<div class="nmenu" style="top:30px;left:268px;width:300px">{m2}</div></div>'
    a = card("Recording", "Meeting menu in the app's menu bar", "Native NSMenu", d1,
             "Stop keeps ⌘. and stays first. Discard moves below a separator, takes ⌥⌘. and the title \"Stop and Discard Recording…\". "
             "It is a separate item, never <code>isAlternate</code> of Stop, so holding Option never swaps Stop for Discard in the same slot. "
             "AppKit draws the key column, so the keys here are real menu key equivalents and work from every window.")
    b = card("Processing after a plain Stop", "before the persist gate", "Native NSMenu", d2,
             "Stop is off because nothing records. The same slot and key now read \"Discard and Stop Processing…\". "
             "Once the notes are saved the item turns off again, and Delete meeting in the panels takes over.")
    page("03-meeting-menu.html", "Round two, frame 3. App Meeting menu, native",
         "Round one drew the status bar menu and the Meeting menu as one frame. They are two native menus, and only this one carries the keys.", a + b)


# ---------------------------------------------------------------- 04 Meetings actions panel
def list_panel():
    live = panel("Search actions…", [
        ("Fixture standup", [row("open", "Open notes", "↵", "sel"), row("copy", "Copy notes", "⇧⌘C", "off")]),
        ("Recording", [row("stop", "Stop recording", "⌘."), row("pause", "Pause recording"),
                       row("mode", "Switch to In person", "⌘L")]),
        ("Organize", [row("rename", "Rename…", "⌘R"), row("folder", "Move to folder…", "⇧⌘M")]),
        ("Delete", [row("bin", "Stop and discard…", "⌥⌘.", "destr", new=True), row("trash", "Delete meeting…", "^X", "off")]),
    ])
    proc = panel("Search actions…", [
        ("Fixture standup", [row("open", "Open meeting", "↵", "sel"), row("copy", "Copy notes", "⇧⌘C", "off")]),
        ("Organize", [row("rename", "Rename…", "⌘R"), row("folder", "Move to folder…", "⇧⌘M")]),
        ("Delete", [row("bin", "Discard and stop processing…", "⌥⌘.", "destr", new=True), row("trash", "Delete meeting…", "^X", "off")]),
    ])
    a = card("Live meeting selected", "Meetings list, ⌘K", "Design system", live,
             "Today this panel is one flat section: Open, Copy, Pause, capture mode, Stop, Rename, Move, Delete. "
             "Round two splits it into the same named groups the meeting page uses, and Stop moves above Pause. "
             "<b class=\"c\">Stop and discard…</b> sits in the Delete group, four rows and two hairlines below Stop. "
             "Drawn as <code>TranscriberActionPanel</code> draws it: raised <code>#181513</code>, 12 point corner, <code>#2F3031</code> edge, "
             "32 point Inter 13 medium rows, the <code>#26221F</code> selection plate, key caps on <code>#201C19</code>, coral <code>#FF6363</code> for destructive ink.")
    b = card("Processing after a plain Stop", "same panel, same slot", "Design system", proc,
             "The recording group is gone because nothing records. The discard row keeps its slot at the top of the Delete group and its key. "
             "Once the notes are saved it disappears and Delete meeting… turns on.")
    page("04-meetings-actions-panel.html", "Round two, frame 4. Meetings actions panel",
         "The panel the operator opened in round one. Same groups and order as the meeting page.", a + b)


# ---------------------------------------------------------------- 05 Meeting page panel
def page_panel():
    live = panel("Fixture standup…", [
        ("Meeting", [row("copy", "Copy notes", "↵", "sel"), row("notes", "Show notes", "⌥⌘1", "off"),
                     row("quote", "Show transcript", "⌥⌘2"), row("ask", "Ask about this meeting", "⌘J")]),
        ("Recording", [row("stop", "Stop recording", "⌘."), row("pause", "Pause recording"),
                       row("mode", "Switch to In person", "⌘L"), row("mark", "Mark this moment", "⇧⌘M"),
                       row("screen", "Record screen…")]),
        ("Notes", [row("template", "Change template…", "⌘T")]),
        ("Organize", [row("rename", "Rename…"), row("folder", "Move to folder…"), row("people", "Edit people…", "⇧⌘P")]),
        ("Delete", [row("bin", "Stop and discard…", "⌥⌘.", "destr", new=True), row("trash", "Delete meeting…", "^X", "off")]),
    ])
    proc = panel("Fixture standup…", [
        ("Meeting", [row("copy", "Copy notes", "↵", "sel"), row("ask", "Ask about this meeting", "⌘J")]),
        ("Organize", [row("rename", "Rename…"), row("folder", "Move to folder…", "⇧⌘M"), row("people", "Edit people…", "⇧⌘P")]),
        ("Delete", [row("bin", "Discard and stop processing…", "⌥⌘.", "destr", new=True), row("trash", "Delete meeting…", "^X", "off")]),
    ])
    a = card("Live meeting page", "⌘K on the page", "Design system", live,
             "The page already groups Meeting, Recording, Notes, Organize and Delete, and already puts Stop first. "
             "Today Discard recording… is the last row of the Recording group, right under Record screen…. "
             "It leaves that group for the top of the Delete group, which the page already draws last with a hairline. "
             "The panel's scroll cap can hide the Delete group on a small window. Typing \"discard\" or pressing ⌥⌘. reaches it, and the panel never needs to be scrolled to discard.")
    b = card("Processing after a plain Stop", "groups with no rows are dropped", "Design system", proc,
             "The Recording and Notes groups have no rows while processing, so they are dropped as today. The discard row and key stay in the same place as on the list panel.")
    page("05-meeting-page-panel.html", "Round two, frame 5. Meeting page panel",
         "Same group order as the list panel. Only the discard row moves.", a + b)


# ---------------------------------------------------------------- 06 sheets
def sheets():
    icon = f'<img src="{ASSETS}/design-system/assets/brand/icon.png">'
    discard = (f'<div><div class="alert">{icon}<div class="ttl">Stop and discard “Fixture standup”?</div>'
               '<div class="msg">Recording stops now and nothing is processed: no transcript, no summary, no notes export, no filing hook. The audio and live transcript are deleted. This cannot be undone.</div>'
               '<div class="chk"><i></i>Keep my written notes as a note-only meeting</div>'
               '<div class="ab neutral">Cancel</div><div class="ab">Stop and process instead</div><div class="ab destr">Stop and discard</div></div>'
               '<div class="keyhint">Return cancels. ⌘⌫ discards. Esc cancels.</div></div>')
    stop = (f'<div><div class="alert">{icon}<div class="ttl">Stop recording?</div>'
            '<div class="msg">The recording of “Fixture standup” will be finalized and cannot be undone.</div>'
            '<div class="ab neutral">Cancel</div><div class="ab destr">Stop recording</div><div class="ab">Discard instead…</div></div>'
            '<div class="keyhint">Return cancels. ⌘⌫ stops.</div></div>')
    a = card("Stop and discard sheet", "NSAlert on the main window", "Native NSAlert", discard,
             "Both sheets are <code>NSAlert</code>, as the 068 Stop warning is today, so they are drawn the way the app's own render of that warning shows them: "
             "app icon, bold title, message, stacked full-width buttons. Round one drew custom buttons with key caps, which AppKit never draws. "
             "Button order puts the destructive one last: Cancel, Stop and process instead, Stop and discard. "
             "<b>No system blue:</b> Cancel answers Return, so AppKit would fill it with the system accent. The plan sets its <code>bezelColor</code> to <code>surfacePrimary</code> <code>#201C19</code> with a <code>borderStrong</code> edge, drawn here. "
             "That AppKit honours <code>bezelColor</code> on an alert's default button on macOS 26 is not verified yet, see the build plan.")
    b = card("068 Stop warning, with a way out", "NSAlert, today's sheet plus one button", "Native NSAlert", stop,
             "Cancel and Stop recording keep their places and keys. <b>Discard instead…</b> is added last. It is not destructive itself: it ends this sheet and opens the discard sheet, which asks again.")
    page("06-sheets.html", "Round two, frame 6. Confirmation sheets, native",
         "What macOS draws for the two alerts, with the app's controllable parts set.", a + b)


# ---------------------------------------------------------------- 07 notch and pill
def notch_pill():
    wave = '<div class="wave">' + "".join(f'<i style="height:{h}px"></i>' for h in (6, 12, 16, 9, 14, 7, 11, 5)) + "</div>"
    x = '<svg width="9" height="9" viewBox="0 0 9 9"><path d="M1 1l7 7M8 1L1 8" stroke="white" stroke-width="1.6"/></svg>'
    pz = '<svg width="10" height="10" viewBox="0 0 10 10"><rect x="1.5" y="1" width="2.5" height="8" fill="white"/><rect x="6" y="1" width="2.5" height="8" fill="white"/></svg>'
    st = '<svg width="10" height="10" viewBox="0 0 10 10"><rect x="1" y="1" width="8" height="8" rx="1" fill="white"/></svg>'
    notch = (f'<div><div class="notch"><div class="wing" style="width:190px"><span class="nb hot">{x}</span>'
             f'<div class="nt">Fixture standup<small>Meeting on</small></div></div><div class="cut"></div>'
             f'<div class="wing" style="width:150px;justify-content:flex-end">{wave}<span class="nb">{pz}</span><span class="nb stop">{st}</span></div></div>'
             '<div style="display:flex;justify-content:space-between;margin-top:14px"><span class="tip">Stop and discard…</span><span class="tip">Stop and save meeting</span></div></div>')
    pill = (f'<div><div class="pill" style="width:210px"><span class="nb hot">{x}</span><span>Meeting on</span><span style="flex:1"></span>{wave}<span class="nb stop">{st}</span></div>'
            '<div style="display:flex;justify-content:space-between;margin-top:14px;width:210px"><span class="tip">Stop and discard…</span><span class="tip">Stop meeting recording</span></div></div>')
    a = card("Notch", "custom NSPanel, SwiftUI", "Design system", notch,
             "There is no menu here. The notch is two wings of icon buttons. Discard (x) is in the left wing and Pause and Stop are in the right wing, with the camera cutout between them, "
             "so a slip from Stop cannot reach Discard. That already meets the rule, and the layout stays. Only the tooltip and accessibility label change to \"Stop and discard…\".")
    b = card("Floating pill", "custom NSPanel, AppKit", "Design system", pill,
             "Same rule: Discard (x) at the left end, Stop at the right end, the waveform between. Only the label changes. "
             "When a dictation overlaps the meeting, the two buttons become Cancel dictation and Finish dictation, and the meeting cannot be discarded from the pill. That is unchanged.")
    page("07-notch-and-pill.html", "Round two, frame 7. Notch and floating pill",
         "No order to change, because both are two-button controls. The rule here is distance, and both already keep Discard across from Stop.", a + b)


# ---------------------------------------------------------------- index
def index():
    frames = [("01-order-map", "One order on every surface"), ("02-status-bar-menu", "Status bar menu, native"),
              ("03-meeting-menu", "App Meeting menu, native"), ("04-meetings-actions-panel", "Meetings actions panel"),
              ("05-meeting-page-panel", "Meeting page panel"), ("06-sheets", "Confirmation sheets, native"),
              ("07-notch-and-pill", "Notch and floating pill")]
    body = "".join(f'<div class="card"><div class="card-head"><b>{i+1}. {t}</b><span><a style="color:var(--t2)" href="{n}.html">{n}.html</a></span></div>'
                   f'<div class="stage"><img src="{n}.png" style="width:100%;border-radius:8px"></div></div>' for i, (n, t) in enumerate(frames))
    page("index.html", "Stop and discard, round two",
         "Sort order and design-system pass on Option A. Native frames show what AppKit draws. Design-system frames use the TranscriberTheme roles.",
         body, grid="grid one")


if __name__ == "__main__":
    order_map(); status_menu(); meeting_menu(); list_panel(); page_panel(); sheets(); notch_pill(); index()
    print("wrote", sorted(p.name for p in OUT.glob("*.html")))
