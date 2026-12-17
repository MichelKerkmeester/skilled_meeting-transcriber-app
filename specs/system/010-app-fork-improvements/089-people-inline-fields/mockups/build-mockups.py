#!/usr/bin/env python3
"""Builds the People page mockups from one shared chrome, so the three options
differ only in the content area. Writes self-contained HTML (inline CSS and JS). The only
outside reference is the repository's bundled Inter, with a system fallback."""
import json, pathlib, sys

OUT = pathlib.Path(sys.argv[1])
FONT = "../../../../../app/assets/fonts"

PEOPLE = [
    dict(id="riley", name="Riley", email="riley@example.com", source="Contacts", meetings=31, last="2026-12-17", lastLabel="Today", samples=4, voice=True),
    dict(id="jordan", name="Jordan", email="jordan@example.com", source="Local", meetings=14, last="2026-12-16", lastLabel="16 Dec", samples=3, voice=True),
    dict(id="sam", name="Sam", email="sam@example.com", source="Local", meetings=9, last="2026-12-15", lastLabel="15 Dec", samples=2, voice=True),
    dict(id="morgan", name="Morgan", email="morgan@example.com", source="Contacts", meetings=7, last="2026-12-12", lastLabel="12 Dec", samples=1, voice=True),
    dict(id="avery", name="Avery", email="", source="Local", meetings=2, last="2026-12-02", lastLabel="2 Dec", samples=1, voice=True),
    dict(id="quinn", name="Quinn", email="quinn@example.com", source="Calendar", meetings=3, last="2026-11-28", lastLabel="28 Nov", samples=0, voice=False),
]
UNNAMED = [
    dict(label="Speaker 3", meeting="Zorvane quarterly planning", date="17 Dec", guess="Sam"),
    dict(label="Speaker 2", meeting="Halvik launch standup", date="16 Dec", guess=None),
]
JORDAN_MEETINGS = [
    ("Halvik launch standup", "16 Dec", "0:32"),
    ("Quillet design review", "11 Dec", "0:47"),
    ("Zorvane quarterly planning", "9 Dec", "1:05"),
]

CSS = """
@font-face{font-family:InterApp;font-weight:400;src:local("Inter Regular"),local("Inter-Regular"),url(%(f)s/Inter-Regular.ttf)}
@font-face{font-family:InterApp;font-weight:500;src:local("Inter Medium"),local("Inter-Medium"),url(%(f)s/Inter-Medium.ttf)}
@font-face{font-family:InterApp;font-weight:600;src:local("Inter SemiBold"),local("Inter-SemiBold"),url(%(f)s/Inter-SemiBold.ttf)}
:root{color-scheme:dark;
 --bg-deep:#0B0908;--bg-base:#0F0D0B;--bg-raised:#181513;--bg-hover:#1C1916;--surface:#201C19;--selected:#26221F;
 --border:rgba(255,255,255,.19);--border-strong:rgba(255,255,255,.36);--hair:#24201E;--slate:#2F3031;--iron:#454647;
 --t1:#FFFFFF;--t2:#B4B4B5;--t3:#8C8D8D;--mist:#E6E6E6;--coral:#FF6363;--amber:#FFC531;--green:#59D499;--info:#56C2FF}
*{box-sizing:border-box;min-width:0}
body{margin:0;background:var(--bg-deep);color:var(--t1);font:14px/1.45 InterApp,Inter,system-ui,-apple-system,sans-serif;-webkit-font-smoothing:antialiased}
.page{max-width:1280px;margin:0 auto;padding:28px 16px 64px}
.page h1{font-size:24px;font-weight:500;margin:0 0 6px}
.page .lede{color:var(--t2);margin:0 0 18px;max-width:80ch}
.page .tag{display:inline-block;font-size:11px;font-weight:500;color:var(--t2);border:1px solid var(--slate);border-radius:6px;padding:1px 7px;margin-right:6px}
.fit{overflow-x:auto;padding-bottom:6px}
.win{width:1200px;height:760px;display:flex;background:var(--bg-base);border:1px solid var(--border);border-radius:12px;overflow:hidden;margin:0 auto}
/* sidebar */
.side{width:196px;flex:none;background:var(--bg-base);border-right:1px solid var(--hair);padding:12px 8px;display:flex;flex-direction:column;gap:1px;font-size:14px}
.brand{display:flex;align-items:center;gap:8px;font-weight:600;font-size:15px;padding:2px 8px 12px}
.brand i{width:10px;height:10px;background:var(--coral);transform:rotate(45deg);border-radius:2px}
.sh{font-size:11px;font-weight:500;color:var(--t3);padding:10px 8px 3px}
.si{display:flex;align-items:center;gap:9px;padding:5px 8px;border-radius:8px;color:var(--t2)}
.si svg{width:15px;height:15px;flex:none;stroke:currentColor;fill:none;stroke-width:1.5}
.si.on{background:var(--selected);color:var(--t1)}
.si .n{margin-left:auto;font-size:11px;color:var(--t3)}
.si .kbd{margin-left:auto}
/* main column */
.main{flex:1;display:flex;flex-direction:column}
.tool{height:48px;flex:none;display:flex;align-items:center;gap:8px;padding:0 12px 0 16px;border-bottom:1px solid var(--hair)}
.search{flex:1;display:flex;align-items:center;gap:10px;color:var(--t3);font-size:15px}
.search svg{width:16px;height:16px;stroke:var(--t3);fill:none;stroke-width:1.6}
.chip{display:inline-flex;align-items:center;gap:6px;height:26px;padding:0 9px;border:1px solid var(--slate);border-radius:8px;color:var(--t2);font-size:12px;font-weight:500;background:var(--bg-base);cursor:default;white-space:nowrap}
.chip b{color:var(--t1);font-weight:500}
.chip svg{width:10px;height:10px;stroke:currentColor;fill:none;stroke-width:1.8}
.seg{display:inline-flex;border:1px solid var(--slate);border-radius:8px;overflow:hidden;height:26px}
.seg span{width:30px;display:grid;place-items:center;color:var(--t3)}
.seg span+span{border-left:1px solid var(--slate)}
.seg span.on{background:var(--selected);color:var(--t1)}
.seg svg{width:14px;height:14px;stroke:currentColor;fill:none;stroke-width:1.5}
.body{flex:1;display:flex;overflow:hidden}
.bar{height:40px;flex:none;display:flex;align-items:center;gap:14px;padding:0 12px 0 16px;border-top:1px solid var(--hair);background:var(--bg-raised);font-size:13px;color:var(--t2)}
.bar .count{color:var(--t1);font-weight:500;margin-right:auto}
.bar .sep{width:1px;height:16px;background:var(--hair)}
.bar .act{display:flex;align-items:center;gap:6px}
.bar .act.primary{color:var(--t1);font-weight:500}
.kbd{display:inline-grid;place-items:center;min-width:22px;height:18px;padding:0 5px;border:1px solid var(--slate);border-radius:5px;font-size:11px;font-weight:500;color:var(--t2);background:var(--bg-base)}
/* shared table */
.tbl{width:100%%;border-collapse:separate;border-spacing:0;font-size:14px}
.tbl th{position:sticky;top:0;background:var(--bg-base);height:30px;text-align:left;font-size:11px;font-weight:500;color:var(--t3);padding:0 10px;border-bottom:1px solid var(--hair);white-space:nowrap;user-select:none;cursor:pointer}
.tbl th:hover{color:var(--t2)}
.tbl th.sorted{color:var(--t1)}
.tbl th .ar{display:inline-block;margin-left:4px;font-size:9px;color:var(--t2)}
.tbl th.num,.tbl td.num{text-align:right}
.tbl td{height:40px;padding:0 10px;border-bottom:1px solid var(--hair);color:var(--t2);white-space:nowrap;vertical-align:middle}
.tbl tr.sel td{background:var(--selected)}
.tbl tr.sel td:first-child{border-radius:8px 0 0 8px}
.tbl tr.sel td:last-child{border-radius:0 8px 8px 0}
.tbl tr.group td{height:30px;font-size:11px;font-weight:500;color:var(--t3);background:var(--bg-base);border-bottom:1px solid var(--hair)}
.tbl tr.group td .dot{display:inline-block;width:6px;height:6px;border-radius:50%%;background:var(--amber);margin-right:6px;vertical-align:1px}
.tbl tr.group.amber td{color:var(--amber)}
.tbl tr.child td{height:32px;font-size:13px;background:var(--bg-deep)}
.av{display:inline-grid;place-items:center;width:24px;height:24px;border-radius:50%%;background:var(--iron);color:var(--t1);font-size:10px;font-weight:600;flex:none}
.av.q{background:var(--surface);border:1px dashed var(--border-strong);color:var(--t3)}
.av.lg{width:40px;height:40px;font-size:14px}
.namecell{display:flex;align-items:center;gap:10px}
/* inline field: caret-only at rest, a plate on hover, a hairline box while editing */
.f{display:inline-flex;align-items:center;height:26px;padding:0 6px;margin-left:-6px;border-radius:6px;border:1px solid transparent;color:var(--t1);min-width:60px;max-width:100%%}
.f.dim{color:var(--t2)}
.f.ph{color:var(--t3)}
.f:hover{background:var(--bg-hover);border-color:var(--hair)}
.f.edit{background:var(--bg-raised);border-color:var(--border-strong)}
.f.edit::after{content:"";display:inline-block;width:1px;height:15px;background:var(--t1);margin-left:1px;animation:blink 1s steps(1) infinite}
@keyframes blink{50%%{opacity:0}}
@media (prefers-reduced-motion:reduce){.f.edit::after{animation:none}}
.lock{display:inline-flex;align-items:center;gap:4px;font-size:11px;color:var(--t3);margin-left:6px}
.lock svg{width:10px;height:10px;stroke:currentColor;fill:none;stroke-width:1.6}
.src{display:inline-block;font-size:11px;font-weight:500;padding:1px 7px;border-radius:6px;border:1px solid var(--slate);color:var(--t2)}
.play{display:inline-flex;align-items:center;gap:7px;color:var(--t2);font-size:13px}
.play i{display:inline-grid;place-items:center;width:22px;height:22px;border-radius:50%%;border:1px solid var(--slate);background:var(--bg-raised)}
.play i svg{width:8px;height:8px;fill:var(--t1)}
.bars{display:inline-flex;gap:2px;align-items:center;height:14px}
.bars b{display:block;width:2px;background:var(--t3);border-radius:1px}
.none{color:var(--t3)}
.link{color:var(--mist);text-decoration:underline;text-decoration-color:var(--slate);text-underline-offset:3px}
.sug{display:inline-flex;align-items:center;gap:5px;font-size:12px;color:var(--t2);border:1px dashed var(--border-strong);border-radius:6px;padding:1px 7px;margin-left:8px}
.dis{display:inline-grid;place-items:center;width:14px;height:14px;color:var(--t3)}.dis svg{width:9px;height:9px;fill:currentColor}.dis.open svg{transform:rotate(90deg)}
.more{color:var(--t3)}
/* menu overlay */
.menu{position:absolute;min-width:210px;background:var(--bg-raised);border:1px solid var(--border);border-radius:10px;padding:5px;font-size:13px;color:var(--t2);box-shadow:0 12px 32px rgba(0,0,0,.5);z-index:5}
.menu .mi{display:flex;align-items:center;gap:8px;height:26px;padding:0 8px;border-radius:6px}
.menu .mi.on{background:var(--selected);color:var(--t1)}
.menu .mi .ck{width:12px;color:var(--t1)}
.menu .mi .kbd{margin-left:auto}
.menu hr{border:0;border-top:1px solid var(--hair);margin:4px 2px}
.menu .mh{font-size:11px;color:var(--t3);padding:4px 8px 2px}
.notes{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:16px;margin-top:20px}
@media(max-width:900px){.notes{grid-template-columns:minmax(0,1fr)}}
.notes div{background:var(--bg-base);border:1px solid var(--hair);border-radius:12px;padding:14px 16px}
.notes h3{margin:0 0 6px;font-size:13px;font-weight:600}
.notes ul{margin:0;padding-left:18px;color:var(--t2);font-size:13px}
.notes li{margin:3px 0}
""" % {"f": FONT}

ICON = {
 "search": '<svg viewBox="0 0 16 16"><circle cx="7" cy="7" r="5"/><path d="M11 11l3.5 3.5"/></svg>',
 "list": '<svg viewBox="0 0 16 16"><path d="M2 4h12M2 8h12M2 12h12"/></svg>',
 "grid": '<svg viewBox="0 0 16 16"><rect x="2" y="2" width="5" height="5" rx="1"/><rect x="9" y="2" width="5" height="5" rx="1"/><rect x="2" y="9" width="5" height="5" rx="1"/><rect x="9" y="9" width="5" height="5" rx="1"/></svg>',
 "cols": '<svg viewBox="0 0 16 16"><rect x="2" y="2.5" width="12" height="11" rx="1.5"/><path d="M6 2.5v11M10 2.5v11"/></svg>',
 "down": '<svg viewBox="0 0 10 10"><path d="M2 3.5l3 3 3-3"/></svg>',
 "lock": '<svg viewBox="0 0 10 10"><rect x="2" y="4.5" width="6" height="4.5" rx="1"/><path d="M3.5 4.5V3a1.5 1.5 0 013 0v1.5"/></svg>',
 "tri": '<svg viewBox="0 0 8 8"><path d="M2 0.8l4.2 3.2L2 7.2z"/></svg>',
 "playtri": '<svg viewBox="0 0 8 8"><path d="M1.5 0.5l6 3.5-6 3.5z"/></svg>',
 "meet": '<svg viewBox="0 0 16 16"><circle cx="6" cy="6" r="2.5"/><path d="M1.5 14c.5-2.5 2.3-4 4.5-4s4 1.5 4.5 4M11 4.5c1 .8 1 2.2 0 3M12.8 3c2 1.6 2 4.4 0 6"/></svg>',
 "doc": '<svg viewBox="0 0 16 16"><path d="M4 1.5h5.5L12.5 4.5v10h-8.5z"/><path d="M9.5 1.5v3h3"/></svg>',
 "people": '<svg viewBox="0 0 16 16"><rect x="1.5" y="3" width="13" height="10" rx="1.5"/><circle cx="6" cy="7" r="1.6"/><path d="M3.5 11c.4-1.2 1.4-1.8 2.5-1.8s2.1.6 2.5 1.8M10 6.5h3M10 9h2"/></svg>',
 "book": '<svg viewBox="0 0 16 16"><path d="M3 2h9a1 1 0 011 1v11H4a1 1 0 01-1-1z"/><path d="M3 12a1 1 0 011-1h9"/></svg>',
 "chat": '<svg viewBox="0 0 16 16"><path d="M2 3h12v8H6l-3 2.5V11H2z"/></svg>',
 "gear": '<svg viewBox="0 0 16 16"><circle cx="8" cy="8" r="2.2"/><path d="M8 1.5v2M8 12.5v2M1.5 8h2M12.5 8h2M3.4 3.4l1.4 1.4M11.2 11.2l1.4 1.4M3.4 12.6l1.4-1.4M11.2 4.8l1.4-1.4"/></svg>',
 "wave": '<svg viewBox="0 0 16 16"><path d="M2 8h1M5 5v6M8 3v10M11 5v6M14 8h-1"/></svg>',
}

def initials(n):
    return n[:1].upper() if n else "?"

def bars(n=18, seed=3):
    hs = [(i * 7 + seed * 5) % 11 + 3 for i in range(n)]
    return '<span class="bars">' + "".join(f'<b style="height:{h}px"></b>' for h in hs) + "</span>"

def sidebar():
    def si(icon, label, on=False, n=""):
        return f'<div class="si{" on" if on else ""}">{ICON[icon]}<span>{label}</span>{f"<span class=n>{n}</span>" if n else ""}</div>'
    return ('<aside class="side"><div class="brand"><i></i>Transcriber</div>'
            f'<div class="si">{ICON["search"]}<span>Search</span><span class="kbd">⌘F</span></div>'
            '<div class="sh">Library</div>' + si("meet", "Meetings", n="48") + si("doc", "Templates") +
            si("people", "People", on=True, n="6") + si("book", "Dictionary", n="35") +
            '<div class="sh">Capture</div>' + si("wave", "Dictations", n="8") +
            '<div class="sh">App</div>' + si("chat", "Chat") + si("gear", "Settings") + '</aside>')

def toolbar(view, sort_label, extra=""):
    seg = "".join(f'<span class="{ "on" if v==view else "" }" title="{t}">{ICON[v]}</span>' for v, t in (("list", "List ⌘1"), ("grid", "Cards ⌘2"), ("cols", "Columns ⌘3")))
    return (f'<div class="tool"><div class="search">{ICON["search"]}<span>Search people, emails or meetings…</span></div>'
            f'{extra}<span class="chip">Everyone {ICON["down"]}</span>'
            f'<span class="chip" id="sortchip">Sort: <b>{sort_label}</b> {ICON["down"]}</span>'
            f'<span class="seg">{seg}</span></div>')

def actionbar(count, primary, primary_key):
    return (f'<div class="bar"><span class="count">{count}</span>'
            f'<span class="act primary">{primary} <span class="kbd">{primary_key}</span></span><span class="sep"></span>'
            '<span class="act">Play <span class="kbd">Space</span></span><span class="sep"></span>'
            '<span class="act">Ask <span class="kbd">⌘J</span></span><span class="sep"></span>'
            '<span class="act">Actions <span class="kbd">⌘K</span></span></div>')

def page(title, lede, tags, win_inner, notes):
    tag_html = "".join(f'<span class="tag">{t}</span>' for t in tags)
    notes_html = "".join(f'<div><h3>{h}</h3><ul>{"".join(f"<li>{li}</li>" for li in items)}</ul></div>' for h, items in notes)
    return f"""<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>{title}</title><style>{CSS}</style></head>
<body><div class="page"><h1>{title}</h1><p class="lede">{lede}</p><p>{tag_html}</p>
<div class="fit"><div class="win">{sidebar()}<div class="main">{win_inner}</div></div></div>
<div class="notes">{notes_html}</div></div>
<script>{SORT_JS}</script></body></html>"""

# Header click sorts the person rows of any table with data-sortable. The unnamed group stays on top,
# as Finder keeps folders on top. Click the sorted header again to reverse.
SORT_JS = r"""
document.querySelectorAll('table[data-sortable]').forEach(function(t){
  var heads=t.querySelectorAll('th[data-k]');
  heads.forEach(function(h){h.addEventListener('click',function(){
    var k=h.dataset.k, asc=!(h.classList.contains('sorted')&&h.dataset.dir==='asc');
    if(!h.classList.contains('sorted')) asc=(h.dataset.def!=='desc');
    heads.forEach(function(o){o.classList.remove('sorted');var a=o.querySelector('.ar');if(a)a.textContent='';});
    h.classList.add('sorted');h.dataset.dir=asc?'asc':'desc';h.querySelector('.ar').textContent=asc?'▲':'▼';
    var tb=t.tBodies[t.tBodies.length-1];
    var blocks=[];var cur=null;
    Array.prototype.forEach.call(tb.rows,function(r){if(r.dataset.p){cur={key:r.dataset[k]||'',rows:[r]};blocks.push(cur);}else if(cur){cur.rows.push(r);}});
    blocks.sort(function(a,b){var x=a.key,y=b.key;var nx=parseFloat(x),ny=parseFloat(y);
      var c=(!isNaN(nx)&&!isNaN(ny))?nx-ny:x.localeCompare(y);return asc?c:-c;});
    blocks.forEach(function(b){b.rows.forEach(function(r){tb.appendChild(r);});});
    var chip=document.querySelector('#sortchip b');if(chip)chip.textContent=h.dataset.label+(asc?' ↑':' ↓');
  });});
});
"""

def row_attrs(p):
    return (f'data-p="1" data-name="{p["name"].lower()}" data-email="{p["email"] or "~"}" data-source="{p["source"]}" '
            f'data-meetings="{p["meetings"]}" data-last="{p["last"].replace("-", "")}" data-voice="{p["samples"]}"')

def th(label, key, sorted_dir=None, num=False, default="asc"):
    cls = (" num" if num else "") + (" sorted" if sorted_dir else "")
    ar = {"asc": "▲", "desc": "▼"}.get(sorted_dir, "")
    return f'<th class="{cls.strip()}" data-k="{key}" data-label="{label}" data-def="{default}" data-dir="{sorted_dir or ""}">{label}<span class="ar">{ar}</span></th>'

def name_field(p, editing=False):
    if p["source"] == "Contacts":
        return f'<span class="f" title="Contacts owns this name">{p["name"]}</span><span class="lock" title="Name from Contacts">{ICON["lock"]}</span>'
    cls = "f edit" if editing else "f"
    return f'<span class="{cls}">{p["name"]}</span>'

def email_field(p, editing=False):
    if not p["email"]:
        return '<span class="f ph">Add email</span>'
    return f'<span class="f dim{" edit" if editing else ""}">{p["email"]}</span>'

def voice_cell(p, playing=False):
    if not p["voice"]:
        return '<span class="none">No voice yet</span>'
    s = "sample" if p["samples"] == 1 else "samples"
    return f'<span class="play"><i>{ICON["playtri"]}</i>{bars(12, p["samples"])} {p["samples"]} {s}</span>'

# ---------------- Option A: Finder list view ----------------
def option_a():
    rows = []
    rows.append('<tbody><tr class="group amber"><td colspan="7"><span class="dot"></span>NEEDS A NAME · 2 · stays on top whatever the sort</td></tr>')
    for i, u in enumerate(UNNAMED):
        sug = f'<span class="sug">Sounds like {u["guess"]}? <span class="kbd">⌥↵</span></span>' if u["guess"] else ""
        rows.append(f'<tr><td><span class="dis"></span></td><td><div class="namecell"><span class="av q">?</span>'
                    f'<span class="f ph">Who is {u["label"]}?</span>{sug}</div></td>'
                    f'<td colspan="2"><span class="link">{u["meeting"]}</span></td><td class="num">1</td><td>{u["date"]}</td>'
                    f'<td><span class="play"><i>{ICON["playtri"]}</i>{bars(12, i+5)}</span></td></tr>')
    rows.append('</tbody><tbody>')
    rows.append('<tr class="group"><td colspan="7">PEOPLE · 6</td></tr>')
    for p in PEOPLE:
        sel = p["id"] == "jordan"
        dis = ICON["tri"]
        rows.append(f'<tr class="{"sel" if sel else ""}" {row_attrs(p)}><td><span class="dis{" open" if sel else ""}">{dis}</span></td>'
                    f'<td><div class="namecell"><span class="av">{initials(p["name"])}</span>{name_field(p, editing=sel)}</div></td>'
                    f'<td>{email_field(p)}</td><td><span class="src">{p["source"]}</span></td>'
                    f'<td class="num"><span class="link">{p["meetings"]}</span></td><td>{p["lastLabel"]}</td><td>{voice_cell(p)}</td></tr>')
        if sel:
            for t, d, dur in JORDAN_MEETINGS:
                rows.append(f'<tr class="child"><td></td><td style="padding-left:44px" colspan="3"><span style="color:var(--t1)">{t}</span></td>'
                            f'<td class="num">{dur}</td><td>{d}</td><td class="none">Open ⌘↓</td></tr>')
            rows.append('<tr class="child"><td></td><td style="padding-left:44px" colspan="6"><span class="more">11 more meetings · Show all in Meetings →</span></td></tr>')
    rows.append("</tbody>")
    head = ('<thead><tr><th style="width:28px"></th>' + th("Name", "name") + th("Email", "email") + th("Source", "source") +
            th("Meetings", "meetings", num=True, default="desc") + th("Last met", "last", "desc", default="desc") + th("Voice", "voice", default="desc") + "</tr></thead>")
    table = f'<table class="tbl" data-sortable>{head}{"".join(rows)}</table>'
    menu = ('<div class="menu" style="right:120px;top:52px;display:none" id="m"></div>')
    inner = (toolbar("list", "Last met ↓") +
             f'<div class="body"><div style="flex:1;overflow:auto;padding:0 8px;position:relative">{table}{menu}</div></div>' +
             actionbar("6 people · 2 voices need a name", "Edit name", "↵"))
    notes = [
        ("What you see", ["Every field sits in its own column and is editable in place: click a name or email, or press Return on the selected row.",
                          "Names Contacts owns show a lock and open Contacts instead of a field.",
                          "The disclosure triangle (or →) folds a person's meetings out under the row, as Finder list view does with a folder.",
                          "Unnamed voices stay pinned on top with a 'Who is…?' field and the voice match suggestion."]),
        ("Sorting and keys", ["Click a header to sort, click again to reverse. The Sort chip mirrors it and offers the same keys.",
                              "↑↓ move rows, Return edits the name, Tab moves to the email, Esc reverts, Return commits.",
                              "→ and ← fold meetings out and in, ⌘↓ opens the meeting, Space plays the voice sample.",
                              "⌘1 / ⌘2 / ⌘3 switch list, cards and columns."]),
        ("Trade-offs", ["Densest option: about 15 people fit without scrolling at 100 percent zoom.",
                        "Closest to Finder and to the Dictionary table, so one shared component serves both pages.",
                        "The row plays the first sample. Other samples play from the Actions panel."]),
    ]
    return page("People: Option A, Finder list", "A sortable table with every field visible and editable in place, a disclosure row for meetings, and no detail pane.",
                ["Recommended", "List view ⌘1", "Shares the Dictionary table"], inner, notes)

# ---------------- Option B: Cards ----------------
def option_b():
    cards = []
    for i, u in enumerate(UNNAMED):
        sug = f'<span class="sug">Sounds like {u["guess"]}?</span>' if u["guess"] else ""
        cards.append(f'<div class="card need"><div class="ch"><span class="av lg q">?</span><div><div class="eyebrow">NEEDS A NAME</div>'
                     f'<span class="f ph">Who is {u["label"]}?</span></div></div>'
                     f'<div class="kv"><span>Heard in</span><span class="link">{u["meeting"]}</span></div>'
                     f'<div class="kv"><span>Date</span><span>{u["date"]}</span></div>'
                     f'<div class="kv"><span>Voice</span><span class="play"><i>{ICON["playtri"]}</i>{bars(16, i+4)}</span></div>'
                     f'<div class="foot">{sug or "<span class=none>No voice match yet</span>"}</div></div>')
    for p in PEOPLE:
        sel = p["id"] == "sam"
        pool = JORDAN_MEETINGS + [("Weekly product sync", "4 Dec", "")]
        k = PEOPLE.index(p) % len(pool)
        meet = "".join(f'<div class="mrow"><span>{t}</span><span>{d}</span></div>' for t, d, _ in (pool[k:] + pool[:k])[:2])
        cards.append(f'<div class="card{" selc" if sel else ""}"><div class="ch"><span class="av lg">{initials(p["name"])}</span><div>'
                     f'<div>{name_field(p, editing=sel)}</div><div>{email_field(p)}</div></div></div>'
                     f'<div class="kv"><span>Source</span><span class="src">{p["source"]}</span></div>'
                     f'<div class="kv"><span>Meetings</span><span class="link">{p["meetings"]}</span></div>'
                     f'<div class="kv"><span>Last met</span><span>{p["lastLabel"]}</span></div>'
                     f'<div class="kv"><span>Voice</span>{voice_cell(p)}</div>'
                     f'<div class="foot">{meet}</div></div>')
    css = """<style>
.grid{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:10px;padding:14px 16px;align-content:start}
.card{background:var(--bg-raised);border:1px solid var(--hair);border-radius:12px;padding:12px;display:flex;flex-direction:column;gap:6px;font-size:13px}
.card.need{border-color:rgba(255,197,49,.35)}
.card.selc{border-color:var(--border-strong);background:var(--selected)}
.card .ch{display:flex;gap:10px;align-items:center;margin-bottom:4px}
.card .eyebrow{font-size:11px;font-weight:500;color:var(--amber)}
.kv{display:flex;justify-content:space-between;align-items:center;color:var(--t3);height:22px}
.kv>span:first-child{flex:none;margin-right:12px}.kv>span:last-child{color:var(--t2);overflow:hidden;text-overflow:ellipsis;white-space:nowrap}.card .f{white-space:nowrap}.card .ch>div{overflow:hidden}
.foot{border-top:1px solid var(--hair);padding-top:6px;margin-top:2px;min-height:44px}
.mrow{display:flex;justify-content:space-between;color:var(--t2);font-size:12px;height:20px}
.mrow span:last-child{color:var(--t3)}
.menu{right:44px;top:52px}
</style>"""
    menu = ('<div class="menu"><div class="mh">Sort by</div>'
            '<div class="mi"><span class="ck"></span>Name</div><div class="mi on"><span class="ck">✓</span>Last met</div>'
            '<div class="mi"><span class="ck"></span>Meetings</div><div class="mi"><span class="ck"></span>Voice samples</div>'
            '<div class="mi"><span class="ck"></span>Source</div><hr>'
            '<div class="mi"><span class="ck"></span>Ascending</div><div class="mi on"><span class="ck">✓</span>Descending</div><hr>'
            '<div class="mi"><span class="ck">✓</span>Unnamed voices on top</div></div>')
    inner = (css + toolbar("grid", "Last met ↓") +
             f'<div class="body" style="position:relative"><div class="grid" style="flex:1;overflow:auto">{"".join(cards)}</div>{menu}</div>' +
             actionbar("6 people · 2 voices need a name", "Edit name", "↵"))
    notes = [
        ("What you see", ["One card per person with every field on its face: name and email fields, source, meeting count, last met, a voice player and the two latest meetings.",
                          "Unnamed voices come first as amber-edged cards with a 'Who is…?' field.",
                          "The sort menu is open to show its keys. Cards have no headers, so the menu is the only sort control."]),
        ("Sorting and keys", ["Sort chip: Name, Last met, Meetings, Voice samples, Source, then Ascending or Descending, as Finder's View > Sort By.",
                              "Arrow keys move across the grid, Return edits the name, Tab walks the fields, Space plays.",
                              "⌘1 / ⌘2 / ⌘3 switch views."]),
        ("Trade-offs", ["Friendliest to read with few people and the most room for the voice and meetings.",
                        "Least dense: about 6 full cards per screen, and comparing one field down many people is slow.",
                        "No column headers, so it cannot share the Dictionary's sortable table as is."]),
    ]
    return page("People: Option B, cards", "A grid of person cards, each showing every field editable in place, sorted from a Finder-style sort menu.",
                ["Icon view ⌘2", "Most room per person"], inner, notes)

# ---------------- Option C: table plus meetings column ----------------
def option_c():
    rows = ['<tbody><tr class="group amber"><td colspan="5"><span class="dot"></span>NEEDS A NAME · 2</td></tr>']
    for i, u in enumerate(UNNAMED):
        rows.append(f'<tr><td><div class="namecell"><span class="av q">?</span><span class="f ph">Who is {u["label"]}?</span></div></td>'
                    f'<td><span class="none">{u["meeting"]}</span></td><td class="num">1</td><td>{u["date"]}</td>'
                    f'<td><span class="play"><i>{ICON["playtri"]}</i></span></td></tr>')
    rows.append('</tbody><tbody><tr class="group"><td colspan="5">PEOPLE · 6</td></tr>')
    for p in sorted(PEOPLE, key=lambda q: q["name"].lower()):
        sel = p["id"] == "jordan"
        voice = (f'<span class="play"><i>{ICON["playtri"]}</i>{p["samples"]}</span>' if p["voice"] else '<span class="none">None</span>')
        rows.append(f'<tr class="{"sel" if sel else ""}" {row_attrs(p)}><td><div class="namecell"><span class="av">{initials(p["name"])}</span>{name_field(p)}</div></td>'
                    f'<td>{email_field(p, editing=sel)}</td><td class="num">{p["meetings"]}</td><td>{p["lastLabel"]}</td><td>{voice}</td></tr>')
    rows.append("</tbody>")
    head = ("<thead><tr>" + th("Name", "name", "asc") + th("Email", "email") + th("Meetings", "meetings", num=True, default="desc") +
            th("Last met", "last", default="desc") + th("Voice", "voice", default="desc") + "</tr></thead>")
    meetings = "".join(f'<div class="mc{" on" if i==0 else ""}"><span class="mi2">{ICON["doc"]}</span><span class="t">{t}</span><span class="d">{d}</span><span class="d">{dur}</span><span class="chev">›</span></div>'
                       for i, (t, d, dur) in enumerate(JORDAN_MEETINGS + [("Weekly product sync", "4 Dec", "0:58"), ("Roadmap review", "27 Nov", "1:12"), ("Hiring loop debrief", "20 Nov", "0:25")]))
    css = """<style>
.colpane{width:330px;flex:none;border-left:1px solid var(--hair);display:flex;flex-direction:column;background:var(--bg-base)}
.colpane .hd{padding:12px 14px 8px;border-bottom:1px solid var(--hair)}
.colpane .hd .t{font-size:11px;font-weight:500;color:var(--t3)}
.colpane .hd .n{font-size:14px;font-weight:600;margin-top:2px}
.mc{display:grid;grid-template-columns:18px minmax(0,1fr) auto auto 10px;gap:8px;align-items:center;height:34px;padding:0 10px;margin:0 6px;border-radius:8px;font-size:13px;color:var(--t1)}
.mc .t{overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
.mc.on{background:var(--selected)}
.mc .d{color:var(--t3);font-size:12px}
.mc .chev{color:var(--t3)}
.mi2 svg{width:14px;height:14px;stroke:var(--t3);fill:none;stroke-width:1.4}
.samp{border-top:1px solid var(--hair);padding:10px 14px;display:flex;flex-direction:column;gap:8px;font-size:12px;color:var(--t2)}
.path{display:flex;align-items:center;gap:6px;font-size:12px;color:var(--t3);padding:0 16px;height:28px;border-top:1px solid var(--hair);background:var(--bg-base)}
.path b{color:var(--t1);font-weight:500}
</style>"""
    pane = (f'<div class="colpane"><div class="hd"><div class="t">MEETINGS WITH</div><div class="n">Jordan · 14</div></div>'
            f'<div style="flex:1;overflow:auto;padding-top:6px">{meetings}</div>'
            f'<div class="samp"><div style="color:var(--t3);font-size:11px;font-weight:500">VOICE SAMPLES · 3</div>'
            + "".join(f'<div class="play"><i>{ICON["playtri"]}</i>{bars(22, k)} 0:0{k+4} · {JORDAN_MEETINGS[k][0]}</div>' for k in range(3)) +
            '</div></div>')
    table = f'<table class="tbl" data-sortable>{head}{"".join(rows)}</table>'
    inner = (css + toolbar("cols", "Name ↑") +
             f'<div class="body"><div style="flex:1;overflow:auto;padding:0 8px">{table}</div>{pane}</div>' +
             '<div class="path">People <span>›</span> <b>Jordan</b> <span>›</span> Halvik launch standup</div>' +
             actionbar("6 people · 2 voices need a name", "Open meeting", "⌘↓"))
    notes = [
        ("What you see", ["The same inline-editable table as Option A, narrower, with a Finder-style second column on the right.",
                          "The right column lists the selected person's meetings and voice samples. Fields never move into it.",
                          "A path bar at the bottom names where the selection sits, as Finder's path bar does."]),
        ("Sorting and keys", ["Header click sorts, the Sort chip mirrors it.",
                              "→ moves focus into the meetings column, ← back to the people. Return on a meeting opens it.",
                              "Return on a person edits the name, Tab walks to the email."]),
        ("Trade-offs", ["Meetings are one keystroke away and stay visible while you edit.",
                        "The table loses about 330 points of width, so Source drops to the name's lock badge.",
                        "Two focus regions to manage, which the current list already avoids."]),
    ]
    return page("People: Option C, table plus meetings column", "The inline table of Option A beside a Finder-style column that lists the selected person's meetings and voice samples.",
                ["Column view ⌘3", "Meetings always visible"], inner, notes)

OUT.mkdir(parents=True, exist_ok=True)
(OUT / "option-a-finder-list.html").write_text(option_a())
(OUT / "option-b-cards.html").write_text(option_b())
(OUT / "option-c-table-and-meetings-column.html").write_text(option_c())
print("wrote", sorted(p.name for p in OUT.glob("*.html")))
