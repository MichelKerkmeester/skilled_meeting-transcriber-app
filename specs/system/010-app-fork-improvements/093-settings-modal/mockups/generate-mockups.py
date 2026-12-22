#!/usr/bin/env python3
"""Generate the 093 settings-modal mockups: three option pages and an index.

Every page is self-contained: inline CSS and inline SVG, no external requests.
Colors are the TranscriberTheme Dark roles from app/design-system/styles/mapping.md.
"""
import sys, pathlib

OUT = pathlib.Path(sys.argv[1])

CSS = r"""
:root{
 --deep:#0B0908;--base:#0F0D0B;--raised:#181513;--hover:#1C1916;--chip:#201C19;--sel:#26221F;
 --border:rgba(255,255,255,.19);--hair:#24201E;--slate:#2F3031;--iron:#454647;
 --t1:#FFFFFF;--t2:#B4B4B5;--t3:#8C8D8D;--mist:#E6E6E6;--on:#454647;
 --green:#59D499;--blue:#56C2FF;--coral:#FF6363;--amber:#FFC531;
 color-scheme:dark}
*{box-sizing:border-box}
body{margin:0;background:#050403;color:var(--t1);font:13px/1.45 Inter,-apple-system,"SF Pro Text",system-ui,sans-serif;-webkit-font-smoothing:antialiased}
main{max-width:1320px;margin:0 auto;padding:28px 24px 72px}
h1{font-size:22px;font-weight:600;margin:0 0 4px}
h2{font-size:17px;font-weight:600;margin:40px 0 6px}
p.lead,p.cap{color:var(--t2);max-width:900px;margin:4px 0 12px}
.note{background:var(--raised);border:1px solid var(--slate);border-radius:10px;padding:10px 14px;color:var(--t2);max-width:900px}
.note b{color:var(--t1)}
kbd{font:500 10.5px Inter,system-ui;background:var(--chip);border:1px solid var(--slate);border-radius:4px;padding:0 5px;color:var(--t2);white-space:nowrap}
svg.i{width:14px;height:14px;stroke:currentColor;fill:none;stroke-width:1.6;stroke-linecap:round;stroke-linejoin:round;flex:none}
/* desktop stage */
.stage{position:relative;width:1240px;height:780px;border-radius:14px;overflow:hidden;
 background:radial-gradient(1200px 700px at 20% 10%,#1d1a2a,#0c0b10 60%,#060508);border:1px solid #1a1817}
.frame-label{font-size:12px;color:var(--t3);margin:22px 0 6px;letter-spacing:.02em;text-transform:uppercase}
/* main window */
.mw{position:absolute;left:30px;top:24px;width:1000px;height:700px;background:var(--deep);border:1px solid var(--border);
 border-radius:12px;overflow:hidden;display:flex;box-shadow:0 30px 80px rgba(0,0,0,.55)}
.mw .side{width:200px;background:var(--base);border-right:1px solid var(--hair);padding:38px 8px 8px;flex:none;position:relative}
.lights{position:absolute;left:14px;top:14px;display:flex;gap:8px}
.lights i{width:12px;height:12px;border-radius:50%;background:#ff5f57;display:block}
.lights i:nth-child(2){background:#febc2e}.lights i:nth-child(3){background:#28c840}
.lights.dimmed i:nth-child(2),.lights.dimmed i:nth-child(3){background:#3a3634}
.srch{display:flex;align-items:center;gap:8px;height:28px;padding:0 8px;color:var(--t2);border-radius:6px}
.srch kbd{margin-left:auto}
.sh{font-size:11px;font-weight:600;color:var(--t3);margin:12px 8px 3px}
.si{display:flex;align-items:center;gap:8px;height:28px;padding:0 8px;border-radius:6px;color:var(--t2);font-size:13px;white-space:nowrap}
.si.on{background:var(--sel);color:var(--t1)}
.si em{margin-left:auto;font-style:normal;color:var(--t3);font-size:11px}
.si .ext{margin-left:auto;color:var(--t3)}
.si.sub{padding-left:28px}
.mw .page{flex:1;display:flex;flex-direction:column;min-width:0;background:var(--base)}
.bar{height:46px;display:flex;align-items:center;gap:10px;padding:0 16px;border-bottom:1px solid var(--hair);color:var(--t3);flex:none}
.rows{padding:8px}
.gh{font-size:11px;font-weight:600;color:var(--t3);margin:10px 8px 4px}
.r{display:flex;align-items:center;gap:10px;height:34px;padding:0 10px;border-radius:7px;color:var(--t1)}
.r.sel{background:var(--sel)}
.sq{width:20px;height:20px;border-radius:5px;background:var(--iron);flex:none;display:flex;align-items:center;justify-content:center;font-size:9px;font-weight:600;color:var(--t2)}
.r .m{margin-left:auto;color:var(--t3);font-size:12px;white-space:nowrap}
.dimmer{position:absolute;inset:0;background:rgba(0,0,0,.52)}
/* settings content primitives */
.pane{padding:18px 28px 18px;overflow:hidden}
.sgh{font-size:11px;font-weight:600;color:var(--t3);margin:16px 0 2px;letter-spacing:.01em}
.sgh:first-child{margin-top:0}
.row{display:flex;align-items:center;gap:20px;min-height:44px;border-bottom:1px solid var(--hair);padding:6px 0}
.row .l{flex:1;min-width:0}.row .l b{display:block;font-weight:400;font-size:14px;color:var(--t1)}
.row .l small{display:block;color:var(--t3);font-size:12px}
.sw{width:30px;height:18px;border-radius:9px;background:var(--iron);position:relative;flex:none}
.sw::after{content:"";position:absolute;left:2px;top:2px;width:14px;height:14px;border-radius:50%;background:#cfcfcf}
.sw.on{background:var(--green)}.sw.on::after{left:14px;background:#fff}
.pop{display:flex;align-items:center;justify-content:space-between;gap:8px;width:220px;height:26px;padding:0 10px;border-radius:7px;
 background:var(--chip);border:1px solid var(--slate);color:var(--t1);font-size:12.5px;flex:none}
.pop::after{content:"\2303";transform:rotate(180deg);color:var(--t3);font-size:10px}
.btn{height:26px;padding:0 11px;border-radius:7px;background:var(--chip);border:1px solid var(--slate);color:var(--t1);font-size:12px;display:inline-flex;align-items:center;gap:6px;flex:none;white-space:nowrap}
.btn.pri{background:var(--mist);color:var(--on);border-color:var(--mist);font-weight:600}
.btn.danger{color:var(--coral)}
.ok{color:var(--green);font-size:12px;display:flex;align-items:center;gap:6px}.ok::before{content:"";width:7px;height:7px;border-radius:50%;background:var(--green)}
.flash{background:rgba(230,230,230,.08);box-shadow:inset 3px 0 0 var(--mist);border-radius:6px;padding-left:10px;margin-left:-10px}
/* models list */
.ml{display:flex;flex:1;min-height:0}
.mlist{flex:1;min-width:0;padding:6px 8px;overflow:hidden;border-right:1px solid var(--hair)}
.mrow{display:flex;align-items:center;gap:8px;height:30px;padding:0 8px;border-radius:6px;font-size:13px;white-space:nowrap}
.mrow.sel{background:var(--sel)}
.mrow .g{width:18px;height:18px;border-radius:4px;background:var(--iron);font-size:8px;font-weight:700;color:var(--t2);display:flex;align-items:center;justify-content:center;flex:none}
.mrow .n{min-width:0;overflow:hidden;text-overflow:ellipsis}
.mrow .c{display:flex;gap:4px;margin-left:auto}
.cp{font-size:11px;height:20px;line-height:18px;padding:0 6px;border-radius:5px;border:1px solid var(--slate);background:var(--deep);color:var(--t2)}
.cp i{font-style:normal;color:var(--t3)}
.mrow .z{width:62px;text-align:right;color:var(--t3);font-size:11.5px}
.st{width:84px;text-align:right;font-size:11.5px;color:var(--t2)}
.st.act{color:var(--green)}.st.act::before{content:"\25CF ";font-size:8px;vertical-align:1px}
.st.upd{color:var(--blue)}
.mdet{width:300px;flex:none;padding:16px 18px;color:var(--t2);font-size:12.5px}
.mdet h3{margin:0 0 2px;color:var(--t1);font-size:15px;font-weight:600}
.kv{display:grid;grid-template-columns:70px 1fr;gap:6px 10px;margin:14px 0}
.kv span:nth-child(odd){color:var(--t3)}.kv span:nth-child(even){color:var(--t1)}
.foot{height:34px;border-top:1px solid var(--hair);display:flex;align-items:center;gap:12px;padding:0 14px;color:var(--t3);font-size:11.5px;flex:none}
.foot .sp{flex:1}
/* shortcuts */
.stbl{padding:6px 12px}
.srow{display:flex;align-items:center;height:30px;padding:0 8px;border-radius:6px;font-size:13px}
.srow.sel{background:var(--sel)}
.srow .a{flex:1}.srow .s{width:110px;color:var(--t3);font-size:12px}.srow .k{width:140px;display:flex;gap:3px;justify-content:flex-end}
.srow .k kbd{font-size:11px;padding:1px 6px;color:var(--t1)}
.srow .fx{color:var(--t3);font-size:11px;margin-right:6px}
.rec{border:1px solid var(--mist);border-radius:5px;padding:1px 8px;font-size:11px;color:var(--t1);background:rgba(230,230,230,.08)}
/* search results */
.sres{padding:10px 14px}
.hitpage{display:flex;align-items:center;gap:8px;font-size:11px;font-weight:600;color:var(--t3);margin:12px 6px 4px}
.hitpage .n{font-weight:500;color:var(--t3);margin-left:auto}
.hit{display:flex;align-items:center;gap:10px;height:32px;padding:0 10px;border-radius:6px;font-size:13px}
.hit.sel{background:var(--sel)}
.hit small{color:var(--t3);font-size:11.5px}
.hit .go{margin-left:auto;color:var(--t3);font-size:11px}
mark{background:rgba(230,230,230,.22);color:var(--t1);border-radius:2px;padding:0 1px}
/* callouts on the stage */
.callout{position:absolute;background:#151312;border:1px solid var(--slate);border-radius:8px;padding:7px 10px;font-size:11.5px;color:var(--t2);max-width:250px;box-shadow:0 8px 24px rgba(0,0,0,.5)}
.callout b{color:var(--t1)}
.crumb{display:inline-flex;align-items:center;gap:6px;font-size:11.5px;color:var(--t2);background:var(--chip);border:1px solid var(--slate);border-radius:999px;padding:2px 9px}
table.cmp{border-collapse:collapse;width:100%;max-width:1240px;font-size:13px;margin-top:8px}
table.cmp th,table.cmp td{border-bottom:1px solid var(--hair);padding:8px 10px;text-align:left;vertical-align:top}
table.cmp th{color:var(--t3);font-weight:600;font-size:12px}
table.cmp td:first-child{color:var(--t2);width:190px}
.good{color:var(--green)}.bad{color:var(--coral)}.mid{color:var(--amber)}
a{color:var(--mist)}
.thumbs{display:grid;grid-template-columns:repeat(3,1fr);gap:14px;margin-top:10px}
.thumbs figure{margin:0;background:var(--raised);border:1px solid var(--slate);border-radius:10px;padding:10px}
.thumbs img{width:100%;border-radius:6px;display:block}
.thumbs figcaption{font-size:12px;color:var(--t2);margin-top:8px}
.rec-badge{display:inline-block;font-size:11px;font-weight:600;background:var(--mist);color:var(--on);border-radius:5px;padding:1px 7px;margin-left:6px;vertical-align:2px}
.refs{display:grid;grid-template-columns:repeat(4,1fr);gap:10px}
.refs figure{margin:0}.refs img{width:100%;border-radius:6px;border:1px solid var(--slate)}
.refs figcaption{font-size:11px;color:var(--t3)}
"""

def svg(name):
    p = {
     "gear":'<circle cx="8" cy="8" r="2.2"/><path d="M8 1.5v2M8 12.5v2M1.5 8h2M12.5 8h2M3.4 3.4l1.4 1.4M11.2 11.2l1.4 1.4M3.4 12.6l1.4-1.4M11.2 4.8l1.4-1.4"/>',
     "mic":'<rect x="6" y="1.8" width="4" height="8" rx="2"/><path d="M3.5 8a4.5 4.5 0 0 0 9 0M8 12.5v2"/>',
     "people":'<circle cx="6" cy="5.5" r="2.3"/><path d="M1.8 13.5c.5-2.4 2.2-3.6 4.2-3.6s3.7 1.2 4.2 3.6"/><circle cx="11.3" cy="5" r="1.8"/><path d="M11.5 9.2c1.5.2 2.4 1.3 2.8 3"/>',
     "brush":'<path d="M13.5 2.5 7 9"/><path d="M6.5 9.2c-1.6 0-2.7 1.1-2.7 2.6 0 .9-.6 1.6-1.6 1.7 3.2 1.3 6-.4 5.4-3.2z"/>',
     "flask":'<path d="M6 1.8h4M6.6 1.8v4.4L2.8 13a1 1 0 0 0 .9 1.4h8.6a1 1 0 0 0 .9-1.4L9.4 6.2V1.8"/><path d="M4.6 10h6.8"/>',
     "cube":'<path d="M8 1.8 13.5 4.6v6.8L8 14.2 2.5 11.4V4.6z"/><path d="M2.5 4.6 8 7.4l5.5-2.8M8 7.4v6.8"/>',
     "cmd":'<path d="M5.5 5.5h5v5h-5z"/><path d="M5.5 5.5H4a1.5 1.5 0 1 1 1.5-1.5zM10.5 5.5V4A1.5 1.5 0 1 1 12 5.5zM10.5 10.5H12a1.5 1.5 0 1 1-1.5 1.5zM5.5 10.5V12A1.5 1.5 0 1 1 4 10.5z"/>',
     "info":'<circle cx="8" cy="8" r="6.2"/><path d="M8 7.2v4M8 4.9v.1"/>',
     "search":'<circle cx="7" cy="7" r="4.4"/><path d="m10.4 10.4 3.4 3.4"/>',
     "x":'<path d="M4 4l8 8M12 4l-8 8"/>',
     "chat":'<path d="M2.5 3.5h11v7.5H7l-3 2.5v-2.5H2.5z"/>',
     "term":'<rect x="1.8" y="2.8" width="12.4" height="10.4" rx="2"/><path d="m4.5 6.5 2 1.6-2 1.6M8.2 10h3"/>',
     "cal":'<rect x="2.2" y="3" width="11.6" height="10.8" rx="2"/><path d="M2.2 6.5h11.6M5.5 1.8v2.4M10.5 1.8v2.4"/>',
     "folder":'<path d="M1.8 4.2c0-.8.6-1.4 1.4-1.4h3l1.4 1.6h5.2c.8 0 1.4.6 1.4 1.4v6c0 .8-.6 1.4-1.4 1.4H3.2c-.8 0-1.4-.6-1.4-1.4z"/>',
     "book":'<path d="M2.5 2.5h4.2c.8 0 1.3.5 1.3 1.3v9.7c0-.7-.5-1.2-1.3-1.2H2.5zM13.5 2.5H9.3c-.8 0-1.3.5-1.3 1.3v9.7c0-.7.5-1.2 1.3-1.2h4.2z"/>',
     "tmpl":'<rect x="2.5" y="1.8" width="11" height="12.4" rx="1.6"/><path d="M5 5h6M5 8h6M5 11h3.5"/>',
     "wave":'<path d="M2 8h1.5M4.5 5v6M7 3v10M9.5 5.5v5M12 7v2M14 8h-.5"/>',
     "clock":'<circle cx="8" cy="8" r="6"/><path d="M8 4.8V8l2.2 1.4"/>',
     "cam":'<rect x="1.8" y="4" width="9" height="8" rx="1.6"/><path d="m10.8 7 3.4-2v6l-3.4-2"/>',
     "arrow":'<path d="M5 3h8v8M13 3 3 13"/>',
    }[name]
    return f'<svg class="i" viewBox="0 0 16 16">{p}</svg>'

# ---------- main window ----------
SIDEBAR_AFTER = [
  ("Library", [("Meetings","people","9",False),("Client projects","folder","2","sub"),("Templates","tmpl","",False),("People","people","",False),("Dictionary","book","6",False)]),
  ("Capture", [("Time Turner","clock","",False),("Dictations","wave","8",False),("Vidshots","cam","",False)]),
  ("App", [("Chat","chat","","win"),("Terminal","term","","win")]),
]
SIDEBAR_BEFORE = [
  ("Library", [("Meetings","people","9",False),("Client projects","folder","2","sub"),("Templates","tmpl","",False),("People","people","",False),("Dictionary","book","6",False)]),
  ("Capture", [("Time Turner","clock","",False),("Dictations","wave","8",False),("Vidshots","cam","",False)]),
  ("App", [("Chat","chat","","win"),("Terminal","term","","win"),("Models","cube","",False),("Shortcuts","cmd","",False),("Settings","gear","",False),("About","info","",False)]),
]

def sidebar(groups, on="Meetings", settings_row=True):
    h = ['<div class="side"><div class="lights"><i></i><i></i><i></i></div>',
         f'<div class="srch">{svg("search")}Search<kbd>&#8984;F</kbd></div>']
    for title, items in groups:
        h.append(f'<div class="sh">{title}</div>')
        for name, ic, count, kind in items:
            cls = "si" + (" on" if name == on else "") + (" sub" if kind == "sub" else "")
            tail = f"<em>{count}</em>" if count else (f'<span class="ext">{svg("arrow")}</span>' if kind == "win" else "")
            h.append(f'<div class="{cls}">{svg(ic)}{name}{tail}</div>')
    if settings_row:
        h.append('<div style="position:absolute;left:8px;right:8px;bottom:8px;border-top:1px solid var(--hair);padding-top:6px">'
                 f'<div class="si">{svg("gear")}Settings<em>&#8984;,</em></div></div>')
    h.append('</div>')
    return "".join(h)

def meetings_page():
    rows = [("Today",[("Weekly product sync","10:00","sel"),("Design review","11:30",""),("1:1 check-in","14:00","")]),
            ("Yesterday",[("Roadmap planning","09:30",""),("Customer call","13:00",""),("Standup","16:15","")]),
            ("Monday",[("Sprint retro","10:00",""),("Hiring panel","15:00","")])]
    h = [f'<div class="page"><div class="bar">{svg("search")}Search meetings&#8230;</div><div class="rows">']
    for g, items in rows:
        h.append(f'<div class="gh">{g}</div>')
        for t, m, s in items:
            h.append(f'<div class="r {s}"><span class="sq">{svg("cal")}</span>{t}<span class="m">{m}</span></div>')
    h.append('</div></div>')
    return "".join(h)

def main_window(dim=False, groups=SIDEBAR_AFTER, page=None, style="", settings_row=True):
    return (f'<div class="mw" style="{style}">' + sidebar(groups, settings_row=settings_row) + (page or meetings_page())
            + ('<div class="dimmer"></div>' if dim else "") + '</div>')

# ---------- settings content ----------
def general_pane(flash=None):
    def row(label, ctrl, sub="", key=None):
        cls = "row" + (" flash" if key and key == flash else "")
        s = f"<small>{sub}</small>" if sub else ""
        return f'<div class="{cls}"><div class="l"><b>{label}</b>{s}</div>{ctrl}</div>'
    return ('<div class="pane">'
      '<div class="sgh">General</div>'
      + row("Launch at login", '<span class="sw on"></span>')
      + row("Open dashboard on launch", '<span class="sw"></span>')
      + '<div class="sgh">iCloud sync</div>'
      + row("Sync with iPhone or iPad", '<span class="btn">Set up sync</span>', "Set up private iCloud text sync.")
      + '<div class="sgh">Permissions</div>'
      + row("Microphone", '<span class="btn">Grant</span>')
      + row("Accessibility", '<span class="ok">Granted</span>')
      + row("Screen Recording", '<span class="ok">Granted</span>')
      + row("Calendars", '<span class="ok">Granted</span>')
      + '<div class="sgh">Data</div>'
      + '<div class="row"><span class="btn danger">Clear dictation history</span><span class="btn danger">Clear meeting history</span></div>'
      + '</div>')

def meetings_pane(flash="summary"):
    def row(label, ctrl, sub="", key=None):
        cls = "row" + (" flash" if key and key == flash else "")
        s = f"<small>{sub}</small>" if sub else ""
        return f'<div class="{cls}"><div class="l"><b>{label}</b>{s}</div>{ctrl}</div>'
    return ('<div class="pane">'
      '<div class="sgh">Meeting summaries</div>'
      + row("Summary backend", '<span class="pop">Claude Code</span>', "Used for summaries and as the default for chat.", "summary")
      + row("Output token limit", '<span class="pop">No added limit (default)</span>')
      + '<div class="sgh">Meeting notes</div>'
      + row("Default template", '<span class="pop">Meeting</span>')
      + row("Templates", '<span class="btn">Manage Templates&#8230;</span>')
      + '<div class="sgh">Recording</div>'
      + row("Auto-record calendar meetings", '<span class="sw on"></span>')
      + row("Default capture mode", '<span class="pop">Mic and system audio</span>')
      + '</div>')

MODELS = [
 ("Dictation", [
   ("AS","Apple Speech",[],"System","Available",""),
   ("PA","Parakeet",[("Language","English")],"~565 MB","Active","act"),
   ("WH","Whisper",[("Language","Auto")],"~250 MB","Downloaded",""),
   ("BC","Bodhan Core",[("Language","Auto"),("Output","Text")],"~1.27 GB","Download",""),
   ("CT","Cohere Transcribe",[("Language","Auto")],"~3.8 GB","Download",""),
 ]),
 ("Live meetings", [
   ("NM","Nemotron 3.5 Multilingual",[("Language","Auto")],"~665 MB","Update","upd"),
   ("PL","Parakeet Live Captions",[],"~430 MB","Downloaded",""),
 ]),
 ("Cleanup", [
   ("QW","Qwen3 1.7B",[],"~1.1 GB","Active","act"),
   ("GE","Gemma 4 E2B",[],"~3.55 GB","Downloaded",""),
 ]),
]

def models_view(sel="Parakeet", narrow=False, chips=True, detail=True, query=None):
    h = ['<div class="ml"><div class="mlist">']
    for g, rows in MODELS:
        h.append(f'<div class="gh">{g}</div>')
        for gl, n, cps, size, st, stc in rows:
            c = ""
            if chips and cps:
                c = '<span class="c">' + "".join(f'<span class="cp"><i>{t}</i> {v}</span>' for t, v in cps) + '</span>'
            else:
                c = '<span class="c"></span>'
            h.append(f'<div class="mrow{" sel" if n==sel else ""}"><span class="g">{gl}</span><span class="n">{n}</span>{c}'
                     + ("" if narrow else f'<span class="z">{size}</span>')
                     + f'<span class="st {stc}">{st}</span></div>')
    h.append('</div>')
    if detail:
        h.append('<div class="mdet"><h3>Parakeet</h3><div>Dictation &#183; on device</div>'
                 '<p style="margin:10px 0 0">The best English dictation. Lowest error rate, newest architecture, instant. '
                 'For other languages, choose Parakeet v3.</p>'
                 '<div class="kv"><span>Size</span><span>~565 MB</span><span>Status</span><span class="good">Active</span>'
                 '<span>Variant</span><span>Unified</span><span>Language</span><span>English</span></div>'
                 '<span class="btn">Set Active</span> <span class="btn danger">Delete</span></div>')
    h.append('</div>')
    return "".join(h)

def models_footer():
    return ('<div class="foot">27 models &#183; 9 downloaded<span class="sp"></span>Set Active <kbd>&#8984;&#8629;</kbd> '
            'Actions <kbd>&#8984;K</kbd></div>')

SHORTCUTS = [
 ("Dictation", [("Hold to dictate","Global",["fn"],False,""),("Hands-free dictation","Global",["&#8963;","&#8997;","Space"],False,"sel"),
                ("Quill: rewrite selection","Global",["&#8963;","&#8997;","Q"],False,"")]),
 ("Meetings", [("Start or stop meeting","Global",["&#8963;","&#8997;","M"],False,""),("Open meeting overlay","Global",["&#8963;","&#8997;","O"],False,"")]),
 ("Navigation", [("Search","In app",["&#8984;","F"],True,""),("Settings","In app",["&#8984;",","],True,""),("Meetings","In app",["&#8984;","1"],True,"")]),
]

def shortcuts_view(recording=False):
    h = ['<div class="stbl">']
    for g, rows in SHORTCUTS:
        h.append(f'<div class="gh">{g}</div>')
        for a, s, keys, fixed, sel in rows:
            if recording and sel:
                k = '<span class="rec">Press keys&#8230; esc cancels</span>'
            else:
                k = ("".join(f"<kbd>{x}</kbd>" for x in keys))
            fx = '<span class="fx">Fixed</span>' if fixed else ""
            h.append(f'<div class="srow {sel}"><span class="a">{a}</span><span class="s">{s}</span><span class="k">{fx}{k}</span></div>')
    h.append('</div>')
    return "".join(h)

def shortcuts_footer():
    return ('<div class="foot">14 shortcuts &#183; 5 global<span class="sp"></span>Record <kbd>&#8629;</kbd> Clear <kbd>&#9003;</kbd> '
            'Actions <kbd>&#8984;K</kbd></div>')

def search_results(q="mic"):
    def hl(s):
        i = s.lower().find(q)
        return s if i < 0 else s[:i] + "<mark>" + s[i:i+len(q)] + "</mark>" + s[i+len(q):]
    groups = [
      ("General", "gear", 1, [("Microphone","Permissions","sel")]),
      ("Dictation", "mic", 2, [("Microphone","Transcription &#183; Automatic",""),("Watch text appear during hands-free mode","Speech recognition","")]),
      ("Meetings", "people", 3, [("Microphone","Transcription",""),("Identify in-room speakers","Transcription &#183; mic",""),("Filter speaker bleed from mic lines","Transcription","")]),
      ("Shortcuts", "cmd", 1, [("Hands-free dictation","Mic toggle &#183; Global","")]),
    ]
    h = ['<div class="sres">']
    for page, ic, n, hits in groups:
        h.append(f'<div class="hitpage">{svg(ic)}{page}<span class="n">{n}</span></div>')
        for t, sub, sel in hits:
            h.append(f'<div class="hit {sel}"><span>{hl(t)}</span><small>{sub}</small><span class="go">{"&#8629;" if sel else ""}</span></div>')
    h.append('</div>')
    return "".join(h)

def search_footer():
    return '<div class="foot">7 results in 4 pages<span class="sp"></span>Open <kbd>&#8629;</kbd> Clear <kbd>esc</kbd></div>'

TABS = [("General","gear"),("Dictation","mic"),("Meetings","people"),("Appearance","brush"),("Experimental","flask"),
        ("Models","cube"),("Shortcuts","cmd"),("About","info")]

# ---------- Option A: separate window with top toolbar ----------
def opt_a_window(tab, body, footer="", query=None, crumb=None, left=150, top=56, w=940, h=640):
    tabs = []
    for name, ic in TABS:
        on = name == tab
        sty = ("background:var(--sel);color:var(--t1)" if on else "color:var(--t2)")
        tabs.append(f'<div style="display:flex;flex-direction:column;align-items:center;gap:3px;width:78px;padding:6px 0 5px;border-radius:7px;{sty};font-size:11px">'
                    f'<span style="transform:scale(1.25)">{svg(ic)}</span>{name}</div>')
    field = (f'<div style="margin-left:auto;display:flex;align-items:center;gap:6px;width:190px;height:26px;padding:0 8px;border-radius:7px;'
             f'background:var(--raised);border:1px solid {"var(--mist)" if query else "var(--slate)"};color:{"var(--t1)" if query else "var(--t3)"};font-size:12px">'
             f'{svg("search")}{query if query else "Search"}<kbd style="margin-left:auto">{"esc" if query else "&#8984;F"}</kbd></div>')
    title = "Search" if query else tab
    cr = f'<div style="padding:8px 16px 0"><span class="crumb">{svg("chat")}{crumb}</span></div>' if crumb else ""
    return (f'<div style="position:absolute;left:{left}px;top:{top}px;width:{w}px;height:{h}px;background:var(--base);border:1px solid var(--border);'
            f'border-radius:12px;overflow:hidden;display:flex;flex-direction:column;box-shadow:0 40px 100px rgba(0,0,0,.7)">'
            f'<div style="position:relative;flex:none;border-bottom:1px solid var(--hair);background:var(--deep)">'
            f'<div class="lights dimmed" style="top:12px"><i></i><i></i><i></i></div>'
            f'<div style="text-align:center;font-size:12.5px;font-weight:600;color:var(--t2);padding-top:9px">{title}</div>'
            f'<div style="display:flex;align-items:center;gap:2px;padding:6px 12px 8px">{"".join(tabs)}{field}</div></div>'
            f'{cr}<div style="flex:1;min-height:0;display:flex;flex-direction:column;overflow:hidden">{body}</div>{footer}</div>')

# ---------- Option B: in-window overlay modal ----------
NAV_B = [("Settings",[("General","gear"),("Dictation","mic"),("Meetings","people"),("Appearance","brush"),("Experimental","flask")]),
         ("Tools",[("Models","cube"),("Shortcuts","cmd")]),("",[("About","info")])]

def opt_b_modal(tab, body, footer="", query=None, crumb=None, counts=None):
    nav = [f'<div style="width:196px;flex:none;border-right:1px solid var(--hair);padding:10px 8px;background:var(--deep)">'
           f'<div style="display:flex;align-items:center;gap:6px;height:28px;padding:0 8px;border-radius:7px;background:var(--raised);'
           f'border:1px solid {"var(--mist)" if query else "var(--slate)"};color:{"var(--t1)" if query else "var(--t3)"};font-size:12px">'
           f'{svg("search")}{query if query else "Search settings"}<kbd style="margin-left:auto">{"esc" if query else "&#8984;F"}</kbd></div>']
    for g, items in NAV_B:
        if g:
            nav.append(f'<div class="sh">{g}</div>')
        else:
            nav.append('<div style="height:10px"></div>')
        for name, ic in items:
            on = name == tab and not query
            n = (counts or {}).get(name)
            if query and not n:
                nav.append(f'<div class="si" style="opacity:.4">{svg(ic)}{name}</div>')
                continue
            nav.append(f'<div class="si{" on" if on or (query and name=="General") else ""}">{svg(ic)}{name}{f"<em>{n}</em>" if n else ""}</div>')
    nav.append('</div>')
    head = (f'<div style="height:44px;flex:none;display:flex;align-items:center;gap:10px;padding:0 14px 0 18px;border-bottom:1px solid var(--hair)">'
            f'<b style="font-size:14px;font-weight:600">{"Search" if query else tab}</b>'
            + (f'<span class="crumb">{svg("chat")}{crumb}</span>' if crumb else "")
            + f'<span style="margin-left:auto;color:var(--t3);font-size:11px">esc</span>'
            f'<span style="width:24px;height:24px;border-radius:6px;display:flex;align-items:center;justify-content:center;color:var(--t2);background:var(--chip)">{svg("x")}</span></div>')
    return (f'<div style="position:absolute;left:100px;top:74px;width:840px;height:600px;background:var(--base);border:1px solid var(--border);'
            f'border-radius:14px;overflow:hidden;display:flex;box-shadow:0 40px 100px rgba(0,0,0,.75)">'
            + "".join(nav) + f'<div style="flex:1;min-width:0;display:flex;flex-direction:column">{head}'
            f'<div style="flex:1;min-height:0;display:flex;flex-direction:column;overflow:hidden">{body}</div>{footer}</div></div>')

# ---------- Option C: sheet on the main window ----------
def opt_c_sheet(tab, body, footer="", query=None, crumb=None):
    seg = []
    for name, ic in TABS:
        on = name == tab and not query
        seg.append(f'<span style="padding:3px 9px;border-radius:5px;font-size:11.5px;{"background:var(--mist);color:var(--on);font-weight:600" if on else "color:var(--t2)"}">{name}</span>')
    return (f'<div style="position:absolute;left:150px;top:25px;width:700px;height:560px;background:var(--base);border:1px solid var(--border);'
            f'border-top:none;border-radius:0 0 12px 12px;overflow:hidden;display:flex;flex-direction:column;box-shadow:0 30px 80px rgba(0,0,0,.7)">'
            f'<div style="flex:none;padding:12px 14px 10px;border-bottom:1px solid var(--hair);display:flex;flex-direction:column;gap:9px">'
            f'<div style="display:flex;align-items:center;gap:8px"><div style="display:flex;gap:1px;background:var(--raised);border:1px solid var(--slate);border-radius:7px;padding:2px">{"".join(seg)}</div></div>'
            f'<div style="display:flex;align-items:center;gap:6px;height:26px;padding:0 8px;border-radius:7px;background:var(--raised);'
            f'border:1px solid {"var(--mist)" if query else "var(--slate)"};color:{"var(--t1)" if query else "var(--t3)"};font-size:12px">{svg("search")}{query or "Search settings"}'
            + (f'<span class="crumb" style="margin-left:auto">{svg("chat")}{crumb}</span>' if crumb else '<kbd style="margin-left:auto">&#8984;F</kbd>')
            + f'</div></div><div style="flex:1;min-height:0;display:flex;flex-direction:column;overflow:hidden">{body}</div>'
            + (footer or "")
            + '<div style="flex:none;height:46px;border-top:1px solid var(--hair);display:flex;align-items:center;justify-content:flex-end;gap:8px;padding:0 14px">'
              '<span style="color:var(--t3);font-size:11px;margin-right:auto">Changes apply at once</span><span class="btn pri">Done</span></div></div>')

def callout(x, y, html, w=240):
    return f'<div class="callout" style="left:{x}px;top:{y}px;max-width:{w}px">{html}</div>'

def chat_window(x=780, y=360, dim=False):
    return (f'<div style="position:absolute;left:{x}px;top:{y}px;width:420px;height:380px;background:var(--base);border:1px solid var(--border);'
            f'border-radius:12px;overflow:hidden;box-shadow:0 30px 80px rgba(0,0,0,.6)">'
            f'<div style="height:38px;border-bottom:1px solid var(--hair);display:flex;align-items:center;padding:0 12px 0 70px;color:var(--t2);font-size:12px;position:relative">'
            f'<div class="lights" style="top:13px"><i></i><i></i><i></i></div>Chat &#183; Weekly product sync</div>'
            f'<div style="padding:14px;color:var(--t2);font-size:12.5px">What did we decide about the release date?</div>'
            f'<div style="position:absolute;left:12px;right:12px;bottom:12px;border:1px solid var(--slate);border-radius:10px;background:var(--raised);padding:8px 10px">'
            f'<div style="color:var(--t3);margin-bottom:6px">Ask about this meeting&#8230;</div>'
            f'<div style="display:flex;gap:6px;align-items:center;font-size:11px;color:var(--t2)"><span class="cp">Claude Code &#8964;</span>'
            f'<span class="cp" style="border-color:var(--mist);color:var(--t1)">AI Settings&#8230;</span></div></div>'
            + ('<div class="dimmer"></div>' if dim else "") + '</div>')

# ---------- pages ----------
FRAMES = []
def page(title, desc, frames, extra=""):
    FRAMES.append((title, [f[2] for f in frames]))
    body = [f'<!DOCTYPE html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">'
            f'<title>{title}</title><style>{CSS}</style></head><body><main><h1>{title}</h1><p class="lead">{desc}</p>{extra}']
    for i, (label, cap, inner) in enumerate(frames, 1):
        body.append(f'<div class="frame-label" id="f{i}">{i}. {label}</div><p class="cap">{cap}</p><div class="stage">{inner}</div>')
    body.append('</main></body></html>')
    return "".join(body)

def build_a():
    mw = main_window(style="left:20px;top:20px;filter:brightness(.8)")
    f1 = mw + opt_a_window("General", general_pane()) + callout(1100-10, 70,
        "<b>Own window, Command-comma.</b> Minimize and zoom are dimmed. Closes with Esc or Command-W. Reopens on the last tab.", 140)
    f2 = mw + opt_a_window("General", search_results(), search_footer(), query="mic") + callout(1100-10, 70,
        "<b>Command-F</b> searches every tab: the settings index, Models and Shortcuts. Return opens the hit and flashes its row. Esc clears, a second Esc closes.", 140)
    f3 = (main_window(style="left:20px;top:20px;filter:brightness(.7)") + chat_window(860, 420, dim=True)
          + opt_a_window("Models", models_view(), models_footer(), crumb="Opened from Chat: Dictation model", top=40)
          + callout(1100-10, 60, "<b>Deep link.</b> Chat, Today and alerts call one route: open the window on Models, select the category and row. The chat window keeps its place behind.", 140))
    f4 = mw + opt_a_window("Shortcuts", shortcuts_view(recording=True), shortcuts_footer()) + callout(1100-10, 70,
        "<b>Shortcuts tab.</b> The recorder owns Esc while it records, so Esc cancels the recording first and only then closes the window.", 140)
    f5 = mw + opt_a_window("Meetings", meetings_pane(), crumb="Opened from Chat: AI Settings", top=56) + callout(1100-10, 70,
        "<b>Chat link to global AI defaults.</b> Chat's own per-conversation options stay in the chat window (packets 091 and 092). Its AI Settings link lands here, on the flashed row.", 140)
    return page("Option A: settings window with a top toolbar",
        "A separate Raycast-style window, 940 by 640 points at 100 percent zoom. A noncustomizable toolbar of eight panes, General to About, with search at its trailing edge. Models and Shortcuts are tabs, not sidebar pages. Inspired by Raycast Settings and Apple's settings window guidance (research.md section 2), and the dark Flora and Dialpad modals in research/references/mobbin/.",
        [("Open state","Opened with Command-comma from the main window, the menu bar menu or the app menu. The main window stays usable behind it.",f1),
         ("Search across every tab","Typing in the toolbar field replaces the pane with grouped hits and per-page counts, from the existing SettingsSearchIndex.",f2),
         ("Deep link: Models from Chat, with row chips","The Models list keeps its row chips at this size: list 600 points, detail pane 300 points.",f3),
         ("Shortcuts tab, recorder active","The shortcuts table, unchanged, in its own tab.",f4),
         ("Deep link: chat AI Settings to Meetings","The global default the chat picker reads from.",f5)])

def build_b():
    mw = main_window(dim=True, style="left:20px;top:20px")
    counts = {"General":1,"Dictation":2,"Meetings":3,"Shortcuts":1}
    f1 = mw + opt_b_modal("General", general_pane()) + callout(960, 90,
        "<b>Overlay inside the main window.</b> Dims the page, closes on Esc, Command-W, the X or a click on the dim. Bound to this one window.", 250)
    f2 = mw + opt_b_modal("General", search_results(), search_footer(), query="mic", counts=counts) + callout(960, 90,
        "<b>Search in the nav.</b> Pages without hits fade, pages with hits show counts, as the current Settings search does.", 250)
    f3 = (mw + chat_window(900, 440, dim=False) + opt_b_modal("Models", models_view(detail=False), models_footer(), crumb="From Chat")
          + callout(960, 90, "<b>Deep link from the chat window</b> must first raise the main window, then open the overlay on it. The detail pane drops at this width, row chips stay.", 250))
    f4 = mw + opt_b_modal("Shortcuts", shortcuts_view(recording=True), shortcuts_footer()) + callout(960, 90,
        "<b>Shortcuts.</b> Same table. Esc conflict as in A: the recorder takes it first.", 250)
    return page("Option B: overlay modal in the main window",
        "A Raycast-dark card, 840 by 600 points, drawn over the dimmed main window, with a left list of panes like the web modals of ChatGPT, Plane and ClickUp (research/references/mobbin/). Nothing leaves the main window.",
        [("Open state","Command-comma raises the main window if it is hidden, then shows the overlay.",f1),
         ("Search","The search field heads the nav list.",f2),
         ("Deep link: Models from Chat, with row chips","At 840 points the list and a 300-point pane do not both fit beside the nav, so the pane moves into the action panel.",f3),
         ("Shortcuts tab","",f4)])

def build_c():
    mw = main_window(dim=True, style="left:0;top:0;width:1000px;height:700px")
    f1 = mw + opt_c_sheet("General", general_pane())
    f1 += callout(870, 120, "<b>Sheet on the main window.</b> Slides from the title bar, blocks the window until Done or Esc. Moves with the window.", 300)
    f2 = mw + opt_c_sheet("General", search_results(), query="mic") + callout(870, 120,
        "<b>Search</b> under the tab strip. Eight tabs already crowd a 700-point sheet.", 300)
    f3 = (mw + opt_c_sheet("Models", models_view(narrow=True, detail=False), crumb="From Chat")
          + callout(870, 120, "<b>Models at sheet size.</b> Size column and detail pane both drop, chips survive. At the main window minimum, 520 points wide, the sheet is narrower still.", 300))
    f4 = mw + opt_c_sheet("Shortcuts", shortcuts_view()) + callout(870, 120, "<b>Shortcuts.</b> Fits, but the Done bar costs a row.", 300)
    return page("Option C: sheet attached to the main window",
        "A native macOS sheet, 700 by 560 points, hung from the main window's title bar, with a segmented tab strip and a Done button. Apple reserves sheets for short scoped tasks (research.md section 2).",
        [("Open state","",f1),("Search","",f2),("Deep link: Models from Chat, with row chips","",f3),("Shortcuts tab","",f4)])

def sidebar_demo(groups, label, settings_row):
    return (f'<figure style="margin:0"><figcaption style="font-size:12px;color:var(--t3);margin-bottom:6px">{label}</figcaption>'
            f'<div style="position:relative;width:200px;height:560px;border:1px solid var(--border);border-radius:10px;overflow:hidden;background:var(--base)">'
            + sidebar(groups, settings_row=settings_row).replace('class="side"', 'class="side" style="width:200px;height:100%;position:relative;padding:38px 8px 8px"')
            + '</div></figure>')

def build_index():
    th = lambda f, cap, href: f'<figure><a href="{href}"><img src="{f}" alt=""></a><figcaption>{cap}</figcaption></figure>'
    refs = ["flora-preferences-modal-dark.jpg","dialpad-preferences-modal.jpg","plane-preferences-modal.jpg","clickup-search-settings-modal.jpg",
            "chatgpt-settings-modal.jpg","zoom-settings-modal.jpg","linear-settings-page.jpg"]
    refhtml = "".join(f'<figure><img src="../research/references/mobbin/{r}" alt=""><figcaption>{r.rsplit(".",1)[0]}</figcaption></figure>' for r in refs)
    rows = [
     ("Matches the ask", '<span class="good">Yes, this is how Raycast does it</span>', '<span class="mid">Modal, but not Raycast</span>', '<span class="mid">Modal, but not Raycast</span>'),
     ("Close", "Esc, Command-W, red button", "Esc, Command-W, X, click outside", "Esc, Done"),
     ("Open without the main window", '<span class="good">Yes, from the menu bar menu</span>', '<span class="bad">Must open and raise the main window</span>', '<span class="bad">Must open the main window</span>'),
     ("Deep link from the chat window", '<span class="good">Opens beside chat</span>', '<span class="mid">Raises the main window first</span>', '<span class="mid">Raises the main window first</span>'),
     ("Main window while open", '<span class="good">Usable</span>', '<span class="bad">Blocked</span>', '<span class="bad">Blocked</span>'),
     ("Models list with chips", '<span class="good">List, chips, size and detail pane</span>', '<span class="mid">Chips stay, the detail pane drops</span>', '<span class="bad">Chips stay, size and pane drop</span>'),
     ("Multiple displays, Stage Manager", "Own window, own frame, can sit on another display", "Follows the main window", "Follows the main window"),
     ("Zoom (Command-plus)", "Own choice: fixed, or follow the main window zoom", "Inherits the main window zoom", "Inherits the main window zoom"),
     ("Apple guidance", '<span class="good">Settings window with toolbar panes</span>', "Not a platform pattern on macOS", '<span class="bad">Sheets are for short scoped tasks</span>'),
     ("Build cost", "Medium: new window controller, route change", "Medium: overlay host, focus trap", "Low to medium: .sheet host, but layout cuts"),
    ]
    tbl = '<table class="cmp"><tr><th></th><th>A. Settings window <span class="rec-badge">Recommended</span></th><th>B. Overlay modal</th><th>C. Sheet</th></tr>' + \
          "".join(f"<tr><td>{a}</td><td>{b}</td><td>{c}</td><td>{d}</td></tr>" for a, b, c, d in rows) + "</table>"
    sidebars = ('<div style="display:flex;gap:28px;flex-wrap:wrap;margin-top:10px">'
                + sidebar_demo(SIDEBAR_BEFORE, "Today: App group holds six rows", False)
                + sidebar_demo(SIDEBAR_AFTER, "Proposed: only main pages, Settings row opens the window", True)
                + '</div>')
    return ('<!DOCTYPE html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">'
            f'<title>Settings modal options</title><style>{CSS}</style></head><body><main>'
            '<h1>Settings as a modal: three options</h1>'
            '<p class="lead">The operator asked for a Settings that is "a modal that easily closable and viewable like raycast does", with Models and Shortcuts in it too, '
            'and a rule that "only main items can be pages in main window". Each option below shows the open state, search, a Models deep link with the row chips, and Shortcuts. '
            'Dark only, built from the TranscriberTheme roles in app/design-system/styles/mapping.md. The decision and its reasons are in decision.md.</p>'
            '<div class="note"><b>Recommendation: A, a separate settings window with a top toolbar.</b> It is the Raycast pattern the operator named, it opens from the menu bar without the dashboard, '
            'it leaves the main window usable, and it is the only option where the Models list keeps its detail pane.</div>'
            '<h2>The three options</h2><div class="thumbs">'
            + th("png/option-a-window-1.png", "A. Separate settings window, top toolbar, Command-comma", "option-a-window.html")
            + th("png/option-b-overlay-1.png", "B. Overlay modal inside the main window", "option-b-overlay.html")
            + th("png/option-c-sheet-1.png", "C. Sheet on the main window", "option-c-sheet.html")
            + '</div><h2>Deep link to Models, with row chips</h2><div class="thumbs">'
            + th("png/option-a-window-3.png", "A. List, chips, size and detail pane all fit", "option-a-window.html#f3")
            + th("png/option-b-overlay-3.png", "B. Detail pane drops", "option-b-overlay.html#f3")
            + th("png/option-c-sheet-3.png", "C. Size and detail pane drop", "option-c-sheet.html#f3")
            + '</div><h2>Side by side</h2>' + tbl
            + '<h2>Sidebar after the change</h2><p class="cap">Main pages stay in the main window. Chat and Terminal stay as window launchers. Models, Shortcuts and About move into the settings window, '
              'and one Settings row at the foot of the sidebar opens it. Judgment calls (Templates, Terminal, Chat, Insights) are listed in decision.md section 4.</p>'
            + sidebars
            + '<h2>Reference screens (Mobbin)</h2><p class="cap">Mobbin catalogs web and iOS apps, and it holds no Raycast macOS screens: searches for Raycast settings returned other apps. '
              'These web settings modals informed option B and the dark styling. Raycast itself is cited from its manual and changelog in research.md.</p>'
            + f'<div class="refs">{refhtml}</div>'
            + '</main></body></html>')

OUT.mkdir(parents=True, exist_ok=True)
(OUT / "option-a-window.html").write_text(build_a())
(OUT / "option-b-overlay.html").write_text(build_b())
(OUT / "option-c-sheet.html").write_text(build_c())
(OUT / "index.html").write_text(build_index())
import json
FR = pathlib.Path(sys.argv[2]); FR.mkdir(parents=True, exist_ok=True)
names = ["option-a-window","option-b-overlay","option-c-sheet"]
for name, (title, inners) in zip(names, FRAMES):
    for i, inner in enumerate(inners, 1):
        (FR / f"{name}-{i}.html").write_text(f'<!DOCTYPE html><html><head><meta charset="utf-8"><style>{CSS} body{{margin:0;background:#050403}} .stage{{border-radius:0;border:none}}</style></head><body><div class="stage">{inner}</div></body></html>')
print("ok")
