#!/usr/bin/env python3
"""Generates the 091 chat settings mockups: three option pages and an index.

Every color, radius and type size comes from app/design-system/styles/mapping.md.
"""
import sys
from pathlib import Path

OUT = Path(sys.argv[1])

# ---------------------------------------------------------------- icons
def svg(path, size=16, stroke="currentColor", fill="none", sw=1.6):
    return (f'<svg width="{size}" height="{size}" viewBox="0 0 24 24" fill="{fill}" stroke="{stroke}" '
            f'stroke-width="{sw}" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">{path}</svg>')

I = {
    "panel": '<rect x="3" y="4" width="18" height="16" rx="2"/><path d="M9 4v16"/>',
    "pen": '<path d="M12 20h9"/><path d="M16.5 3.5a2.1 2.1 0 0 1 3 3L7 19l-4 1 1-4Z"/>',
    "search": '<circle cx="11" cy="11" r="7"/><path d="m20 20-3.5-3.5"/>',
    "sparkles": '<path d="M12 3v4M12 17v4M3 12h4M17 12h4M6 6l2 2M16 16l2 2M6 18l2-2M16 8l2-2"/>',
    "sliders": '<path d="M4 6h10M18 6h2M4 12h4M12 12h8M4 18h12M20 18h0"/><circle cx="16" cy="6" r="2"/><circle cx="10" cy="12" r="2"/><circle cx="18" cy="18" r="2"/>',
    "plus": '<path d="M12 5v14M5 12h14"/>',
    "up": '<path d="M12 19V5M6 11l6-6 6 6"/>',
    "down": '<path d="m6 9 6 6 6-6"/>',
    "updown": '<path d="m7 9 5-5 5 5M7 15l5 5 5-5"/>',
    "check": '<path d="M5 12l5 5L20 7"/>',
    "brain": '<path d="M9 4a3 3 0 0 0-3 3 3 3 0 0 0-2 5 3 3 0 0 0 2 5 3 3 0 0 0 3 3h0V4Z"/><path d="M15 4a3 3 0 0 1 3 3 3 3 0 0 1 2 5 3 3 0 0 1-2 5 3 3 0 0 1-3 3h0V4Z"/>',
    "eye": '<path d="M2 12s4-7 10-7 10 7 10 7-4 7-10 7S2 12 2 12Z"/><circle cx="12" cy="12" r="3"/>',
    "tool": '<path d="M14.7 6.3a4 4 0 0 0-5.4 5.4L3 18l3 3 6.3-6.3a4 4 0 0 0 5.4-5.4l-2.5 2.5-2.4-.6-.6-2.4Z"/>',
    "chip": '<rect x="6" y="6" width="12" height="12" rx="2"/><path d="M9 2v4M15 2v4M9 18v4M15 18v4M2 9h4M2 15h4M18 9h4M18 15h4"/>',
    "x": '<path d="M6 6l12 12M18 6 6 18"/>',
    "info": '<circle cx="12" cy="12" r="9"/><path d="M12 11v5M12 8h0"/>',
    "folder": '<path d="M3 7a2 2 0 0 1 2-2h4l2 2h8a2 2 0 0 1 2 2v8a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2Z"/>',
    "doc": '<path d="M14 3H7a2 2 0 0 0-2 2v14a2 2 0 0 0 2 2h10a2 2 0 0 0 2-2V8Z"/><path d="M14 3v5h5"/>',
    "lock": '<rect x="5" y="11" width="14" height="10" rx="2"/><path d="M8 11V8a4 4 0 0 1 8 0v3"/>',
    "dl": '<path d="M12 4v12M7 11l5 5 5-5M5 20h14"/>',
    "star": '<path d="m12 3 2.7 5.6 6.1.9-4.4 4.3 1 6.1L12 17l-5.4 2.9 1-6.1L3.2 9.5l6.1-.9Z"/>',
    "clock": '<circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 2"/>',
    "at": '<circle cx="12" cy="12" r="4"/><path d="M16 12v1.5a2.5 2.5 0 0 0 5 0V12a9 9 0 1 0-3.5 7.1"/>',
    "clip": '<path d="m21 11-8.5 8.5a5 5 0 0 1-7-7L14 4a3.5 3.5 0 0 1 5 5l-8.5 8.5a2 2 0 0 1-3-3L15 7"/>',
    "reset": '<path d="M3 12a9 9 0 1 0 3-6.7L3 8"/><path d="M3 3v5h5"/>',
}
def ic(name, size=16, **kw):
    return svg(I[name], size, **kw)

# ---------------------------------------------------------------- css
CSS = """
:root{
  --deep:#0B0908;--base:#0F0D0B;--raised:#181513;--hover:#1C1916;--chip:#201C19;--sel:#26221F;
  --edge:rgba(255,255,255,.19);--edge-strong:rgba(255,255,255,.36);--hair:#24201E;--slate:#2F3031;--iron:#454647;
  --t1:#FFFFFF;--t2:#B4B4B5;--t3:#8C8D8D;--mist:#E6E6E6;--on-mist:#454647;
  --green:#59D499;--blue:#56C2FF;--amber:#FFC531;--coral:#FF6363;--badge:#737373;
  --r-s:6px;--r-m:8px;--r-l:16px;
  color-scheme:dark;
}
*{box-sizing:border-box}
body{margin:0;background:var(--deep);color:var(--t1);font:14px/1.45 Inter,-apple-system,BlinkMacSystemFont,"SF Pro Text",system-ui,sans-serif;font-feature-settings:"tnum" 1}
main{max-width:1600px;margin:0 auto;padding:32px 24px 72px}
h1{font-size:24px;font-weight:500;margin:0 0 6px}
h2{font-size:18px;font-weight:500;margin:40px 0 6px}
p.lead{color:var(--t2);max-width:900px;margin:0 0 12px}
.note{background:var(--raised);border:1px solid var(--slate);border-radius:10px;padding:12px 16px;color:var(--t2);max-width:1100px}
.note b{color:var(--t1)}
.refs{font-size:12px;color:var(--t3);margin-top:8px}.refs a{color:var(--t2)}
.grid{display:grid;grid-template-columns:repeat(auto-fill,minmax(760px,1fr));gap:24px;margin-top:16px}
figure{margin:0}figcaption{font-size:13px;color:var(--t2);margin:0 0 8px}
figcaption b{color:var(--t1);font-weight:600}
/* window */
.win{position:relative;display:flex;width:760px;height:660px;border:1px solid var(--edge);border-radius:var(--r-l);overflow:hidden;background:var(--base);box-shadow:0 18px 40px rgba(0,0,0,.45)}
.lights{position:absolute;top:14px;left:14px;display:flex;gap:8px;z-index:3}.lights i{width:12px;height:12px;border-radius:50%;background:#3a3633;display:block}
.side{width:220px;flex:none;background:var(--base);border-right:1px solid var(--hair);display:flex;flex-direction:column;padding:40px 10px 0}
.side .lbl{font-size:11px;font-weight:500;color:var(--t3);margin:0 4px 8px}
.sfield{display:flex;align-items:center;gap:8px;height:28px;padding:0 8px;color:var(--t3);font-size:13px}
.sgroup{font-size:11px;font-weight:600;color:var(--t3);margin:14px 8px 4px}
.srow{height:32px;display:flex;align-items:center;padding:0 8px;border-radius:var(--r-m);font-size:13px;color:var(--t2);white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.srow.on{background:var(--sel);color:var(--t1)}
.sbar{margin-top:auto;height:36px;border-top:1px solid var(--hair);display:flex;align-items:center;gap:8px;padding:0 6px;font-size:12px;color:var(--t2)}
.sbar b{color:var(--t1);font-weight:600}.sp{flex:1}
kbd{font:500 11px Inter,system-ui;background:var(--chip);border:1px solid var(--slate);border-radius:5px;padding:0 5px;color:var(--t2);display:inline-block;line-height:17px;min-width:18px;text-align:center}
.main{flex:1;min-width:0;display:flex;flex-direction:column;position:relative}
.noside .hdr{padding-left:80px}
.hdr{height:44px;flex:none;display:flex;align-items:center;gap:8px;padding:0 12px;border-bottom:1px solid var(--hair)}
.ib{width:32px;height:32px;border-radius:var(--r-m);background:var(--chip);display:flex;align-items:center;justify-content:center;color:var(--t2);flex:none}
.ib.flat{background:transparent}.ib.hot{background:var(--hover);color:var(--t1)}
.grp{display:flex;align-items:center;background:var(--chip);border-radius:var(--r-m)}.grp .ib{background:transparent}.grp .dv{width:1px;height:16px;background:var(--hair)}
.ttl{display:flex;flex-direction:column;min-width:0;gap:2px;flex:0 1 auto;overflow:hidden}
.ttl .t{font-size:13px;font-weight:600;line-height:16px;white-space:nowrap}
.ttl .s{display:flex;gap:6px;align-items:center;font-size:11px;color:var(--t3);line-height:14px;white-space:nowrap;overflow:hidden}
.ttl .t{overflow:hidden;text-overflow:ellipsis}
.mchip{display:inline-flex;align-items:center;gap:4px;height:18px;padding:0 6px 0 4px;border-radius:var(--r-s);color:var(--t2);font-size:11px}
.mchip.on{background:var(--hover);color:var(--t1);outline:1px solid var(--slate)}
.dot{width:3px;height:3px;border-radius:50%;background:var(--t3);display:inline-block}
.conv{flex:1;overflow:hidden;padding:24px 28px;display:flex;flex-direction:column;gap:22px}
.q{align-self:flex-end;max-width:70%;background:var(--chip);border-radius:var(--r-m);padding:10px 12px;font-size:14px}
.a{font-size:15px;line-height:1.55;color:var(--t1)}.a .c{color:var(--t2);font-size:12px;background:var(--chip);border-radius:4px;padding:0 4px}
.a ul{margin:6px 0 0;padding-left:18px}.a li{margin:3px 0}
.dim{opacity:.35}
/* composer */
.cwrap{padding:8px 12px 12px;flex:none}
.comp{display:flex;align-items:center;gap:8px;min-height:44px;padding:0 10px 0 10px;background:var(--raised);border:1px solid var(--edge);border-radius:var(--r-m)}
.comp .pl{flex:1;color:var(--t3);font-size:14px;line-height:18px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.comp .pl.typed{color:var(--t1);white-space:normal}
.cbtn{width:24px;height:24px;border-radius:var(--r-m);display:flex;align-items:center;justify-content:center;color:var(--t2);flex:none}
.send{background:var(--mist);color:var(--on-mist)}.send.off{opacity:.5}
.comp.multi{align-items:flex-end;padding-top:13px;padding-bottom:10px}
.comp.multi .pl{align-self:flex-start}
.comp2{background:var(--raised);border:1px solid var(--edge);border-radius:var(--r-m);padding:12px 10px 8px}
.comp2 .pl{color:var(--t3);font-size:14px;line-height:18px;padding:0 4px 10px}
.comp2 .row{display:flex;align-items:center;gap:6px}
.pill{display:inline-flex;align-items:center;gap:5px;height:24px;padding:0 8px;border-radius:var(--r-m);background:var(--chip);color:var(--t2);font-size:12px;white-space:nowrap}
.pill.on{background:var(--sel);color:var(--t1);outline:1px solid var(--slate)}
/* popovers and panels */
.pop{position:absolute;z-index:5;background:var(--raised);border:1px solid var(--edge-strong);border-radius:12px;box-shadow:0 18px 36px rgba(0,0,0,.5);overflow:hidden}
.psearch{height:38px;display:flex;align-items:center;gap:8px;padding:0 12px;border-bottom:1px solid var(--hair);color:var(--t3);font-size:13px}
.ph{font-size:11px;font-weight:600;color:var(--t3);padding:10px 12px 4px;display:flex;align-items:center;gap:6px}
.ph .r{margin-left:auto;font-weight:500}
.mrow{height:32px;display:flex;align-items:center;gap:8px;margin:0 6px;padding:0 8px;border-radius:var(--r-m);font-size:13px;color:var(--t1);white-space:nowrap}
.mrow.sel{background:var(--sel)}.mrow.off{color:var(--t3)}
.mrow .lg{width:18px;height:18px;border-radius:5px;background:var(--iron);display:flex;align-items:center;justify-content:center;font-size:10px;font-weight:600;color:var(--t1);flex:none}
.bdg{display:inline-flex;align-items:center;gap:3px;height:18px;padding:0 5px;border-radius:var(--r-s);border:1px solid var(--slate);color:var(--t3);font-size:11px;font-weight:500}
.bdg.g{color:var(--green);border-color:rgba(89,212,153,.35)}
.bdg.n{background:var(--badge);color:#fff;border-color:transparent}
.pfoot{height:34px;border-top:1px solid var(--hair);display:flex;align-items:center;gap:10px;padding:0 12px;font-size:11px;color:var(--t3);background:var(--base)}
.pfoot kbd{font-size:10px}
.insp{width:300px;flex:none;border-left:1px solid var(--hair);background:var(--base);display:flex;flex-direction:column;overflow:hidden}
.ih{height:44px;display:flex;align-items:center;gap:8px;padding:0 12px;border-bottom:1px solid var(--hair);font-size:13px;font-weight:600}
.ib2{font-size:12px;color:var(--t2);font-weight:500;display:flex;align-items:center;gap:4px}
.isec{padding:12px 14px;border-bottom:1px solid var(--hair)}
.isec h4{margin:0 0 8px;font-size:11px;font-weight:600;color:var(--t3);display:flex;align-items:center;gap:6px}
.isec h4 .r{margin-left:auto;font-weight:500;color:var(--t3)}
.field{display:flex;align-items:center;gap:8px;height:30px;padding:0 10px;background:var(--raised);border:1px solid var(--edge);border-radius:var(--r-m);font-size:13px;color:var(--t1)}
.field .r{margin-left:auto;color:var(--t3);display:flex}
.seg{display:flex;background:var(--chip);border-radius:var(--r-m);padding:2px;gap:2px}
.seg span{flex:1;text-align:center;font-size:12px;color:var(--t2);height:24px;line-height:24px;border-radius:6px}
.seg span.on{background:var(--mist);color:var(--on-mist);font-weight:600}
.seg.dis span{color:#5d5b59}
.ta{min-height:64px;padding:8px 10px;background:var(--raised);border:1px solid var(--edge);border-radius:var(--r-m);font-size:13px;color:var(--t1);line-height:18px}
.ta.ph{color:var(--t3)}
.hint{font-size:11px;color:var(--t3);margin-top:6px;line-height:15px}
.hint.w{color:var(--amber)}
.tg{display:flex;align-items:center;gap:8px;height:28px;font-size:13px;color:var(--t1)}
.sw{margin-left:auto;width:26px;height:16px;border-radius:8px;background:var(--iron);position:relative;flex:none}
.sw::after{content:"";position:absolute;top:2px;left:2px;width:12px;height:12px;border-radius:50%;background:#9c9c9d}
.sw.on{background:var(--green)}.sw.on::after{left:12px;background:#fff}
.btn{display:inline-flex;align-items:center;gap:6px;height:28px;padding:0 10px;border-radius:var(--r-m);background:var(--chip);color:var(--t1);font-size:12px;font-weight:500}
.btn.pri{background:var(--mist);color:var(--on-mist);font-weight:600}
.kv{display:flex;justify-content:space-between;font-size:12px;color:var(--t2);height:22px;align-items:center}.kv b{color:var(--t1);font-weight:500}
.scrim{position:absolute;inset:0;background:rgba(0,0,0,.45);z-index:4}
.sheet{position:absolute;z-index:5;left:50%;top:50%;transform:translate(-50%,-50%);width:520px;background:var(--raised);border:1px solid var(--edge-strong);border-radius:var(--r-l);box-shadow:0 24px 48px rgba(0,0,0,.55);overflow:hidden}
.tabs{display:flex;gap:4px;padding:8px 12px;border-bottom:1px solid var(--hair)}
.tabs span{font-size:12px;color:var(--t2);padding:4px 10px;border-radius:var(--r-m)}.tabs span.on{background:var(--sel);color:var(--t1)}
/* composer anatomy */
.anat{display:flex;gap:24px;flex-wrap:wrap}
.anat .cell{width:740px}
.guide{position:relative}
.guide .gl{position:absolute;left:-6px;right:-6px;top:50%;border-top:1px dashed rgba(86,194,255,.7)}
.guide .gtag{position:absolute;right:-4px;top:-18px;font-size:10px;color:var(--blue)}
.bad .gl{border-color:rgba(255,99,99,.7)}.bad .gtag{color:var(--coral)}
.measure{font-size:11px;color:var(--t3);margin-top:8px;line-height:16px}
table.cmp{border-collapse:collapse;margin-top:12px;font-size:13px;max-width:1200px}
table.cmp th,table.cmp td{border-bottom:1px solid var(--hair);padding:8px 12px;text-align:left;vertical-align:top;color:var(--t2)}
table.cmp th{color:var(--t1);font-weight:600;font-size:12px}
table.cmp td:first-child{color:var(--t1);white-space:nowrap}
.cards{display:grid;grid-template-columns:repeat(auto-fill,minmax(480px,1fr));gap:20px;margin-top:16px}
.card{display:block;text-decoration:none;color:inherit;background:var(--raised);border:1px solid var(--slate);border-radius:var(--r-l);overflow:hidden}
.card img{display:block;width:100%;border-bottom:1px solid var(--hair)}
.card .cb{padding:12px 16px}.card h3{margin:0 0 4px;font-size:15px;font-weight:600}.card p{margin:0;color:var(--t2);font-size:13px}
.rec{color:var(--green);font-weight:600}
@media (max-width:820px){.grid,.cards{grid-template-columns:1fr}.win{transform:scale(.5);transform-origin:top left;margin-bottom:-330px}}
"""

def page(title, body):
    return (f'<!DOCTYPE html><html lang="en"><head><meta charset="utf-8">'
            f'<meta name="viewport" content="width=device-width,initial-scale=1"><title>{title}</title>'
            f'<style>{CSS}</style></head><body><main>{body}</main></body></html>\n')

# ---------------------------------------------------------------- shared parts
SIDEBAR = f'''<div class="side"><div class="lbl">Recent</div>
<div class="sfield">{ic("search",14)}Search chats…</div>
<div class="sgroup">Today</div>
<div class="srow on">Prep for Vantor budget review</div>
<div class="srow">Summarize Halvik standup</div>
<div class="sgroup">Yesterday</div>
<div class="srow">Action items this week</div>
<div class="srow">Draft follow-up to Zorvane</div>
<div class="sbar"><b>4 chats</b><span class="sp"></span>Actions <kbd>⌘K</kbd></div></div>'''

def header(sub, settings_hot=False, title="Prep for Vantor budget review"):
    return f'''<div class="hdr"><div class="ib">{ic("panel")}</div><div class="ib">{ic("pen")}</div>
<div class="ttl"><div class="t">{title}</div><div class="s">{sub}</div></div><span class="sp"></span>
<div class="ib">{ic("search")}</div>
<div class="grp"><div class="ib">{ic("sparkles")}</div><span class="dv"></span><div class="ib{' hot' if settings_hot else ''}">{ic("sliders")}</div></div></div>'''

CONV = '''<div class="conv"><div class="q">What did we agree on the Q1 budget?</div>
<div class="a">The Vantor team agreed to hold Q1 spend flat and move the tooling line to Q2 <span class="c">S1</span>.
<ul><li>Owner for the revised sheet: the finance lead <span class="c">S2</span></li><li>Review again on the 14th</li></ul></div></div>'''

def composer(multi=False, typed=None):
    cls = "comp multi" if multi else "comp"
    txt = typed or "Ask anything, @ a meeting, or / for skills…"
    pcls = "pl typed" if typed else "pl"
    send = "send" if typed else "send off"
    return f'''<div class="cwrap"><div class="{cls}"><div class="cbtn">{ic("plus")}</div><div class="{pcls}">{txt}</div><div class="cbtn {send}">{ic("up",14,sw=2)}</div></div></div>'''

def window(main_inner, side=True, extra=""):
    return f'<div class="win"><div class="lights"><i></i><i></i><i></i></div>{SIDEBAR if side else ""}<div class="main{"" if side else " noside"}">{main_inner}</div>{extra}</div>'

def lg(t):
    return f'<span class="lg">{t}</span>'

BADGE = {
    "think": f'<span class="bdg" title="Thinking levels">{ic("brain",11)}Thinking</span>',
    "vision": f'<span class="bdg" title="Reads images and PDF pages">{ic("eye",11)}Vision</span>',
    "tools": f'<span class="bdg" title="Searches the library with tools">{ic("tool",11)}Tools</span>',
    "local": f'<span class="bdg g" title="Runs on this Mac">{ic("lock",11)}On this Mac</span>',
}
def ctx(t):
    return f'<span class="bdg">{t}</span>'

def mrow(logo, name, badges="", sel=False, off=False, right=""):
    cls = "mrow" + (" sel" if sel else "") + (" off" if off else "")
    tick = f'<span style="margin-left:auto;display:flex;color:var(--t1)">{ic("check",14,sw=2)}</span>' if sel else f'<span style="margin-left:auto;font-size:11px;color:var(--t3)">{right}</span>'
    return f'<div class="{cls}">{lg(logo)}<span>{name}</span>{badges}{tick}</div>'

MODEL_LIST = (
    f'<div class="ph">Anthropic <span class="r">Connected</span></div>'
    + mrow("A", "Claude Sonnet 5.5", f'{BADGE["think"]}{BADGE["vision"]}{ctx("1M")}', sel=True)
    + mrow("A", "Claude Opus 5.5", f'{BADGE["think"]}{BADGE["vision"]}{ctx("1M")}')
    + f'<div class="ph">ChatGPT <span class="r">Signed in</span></div>'
    + mrow("G", "GPT-6.1 Sol", f'{BADGE["think"]}{BADGE["tools"]}{ctx("500K")}')
    + f'<div class="ph">Claude Code <span class="r">CLI on this Mac</span></div>'
    + mrow("C", "Claude Sonnet", f'<span class="bdg">Follows CLI</span>')
    + f'<div class="ph">On this Mac</div>'
    + mrow("G4", "Gemma 4 E4B", f'{BADGE["local"]}{BADGE["tools"]}')
    + mrow("G4", "Gemma 4 E2B", "", off=True, right=f'<span style="display:inline-flex;gap:4px;align-items:center">{ic("dl",12)}Download in Models</span>')
    + f'<div class="ph">Not connected</div>'
    + mrow("O", "OpenAI, OpenRouter, Ollama, LM Studio, Custom", "", off=True, right="Connect…")
)

# ---------------------------------------------------------------- composer anatomy (shared)
def anatomy(variant="single"):
    before = f'''<div class="cell"><figcaption><b>Today</b> · the + sits on the row's bottom edge, the placeholder hugs the top, Send floats between</figcaption>
<div class="guide bad"><div class="comp" style="align-items:flex-end;padding-bottom:4px;padding-top:4px;min-height:44px;background:var(--raised)">
<div class="cbtn" style="width:auto;height:14px;align-self:flex-end;margin-bottom:2px">{ic("plus",12)}</div>
<div class="pl" style="align-self:flex-start;margin-top:5px;padding-left:12px">Ask about your meetings, @ a meeting, / for skills…</div>
<div class="cbtn send off" style="align-self:flex-end;margin-bottom:6px;border-radius:50%;background:var(--chip);color:var(--t3)">{ic("up",14,sw=2)}</div></div>
<span class="gl"></span><span class="gtag">three different vertical anchors</span></div>
<div class="measure">HStack(alignment: .bottom) pins + and Send to the bottom. The placeholder sits in a ZStack(.topLeading) at a guessed 6 pt top. The + is a Menu with the borderless button style, which drops its 24 pt frame, so only the bare glyph draws.</div></div>'''
    if variant == "two-row":
        after = f'''<div class="cell"><figcaption><b>Option B</b> · two rows: text on top, controls on one shared baseline below</figcaption>
<div class="guide"><div class="comp2"><div class="pl">Ask anything, @ a meeting, or / for skills…</div>
<div class="row"><div class="cbtn" style="background:var(--chip)">{ic("plus")}</div><span class="pill">{ic("sparkles",12)}Claude Sonnet 5.5{ic("down",12)}</span><span class="pill">{ic("brain",12)}High</span><span class="sp"></span><div class="cbtn send off">{ic("up",14,sw=2)}</div></div></div>
<span class="gl" style="top:auto;bottom:20px"></span><span class="gtag">one control baseline</span></div>
<div class="measure">80 pt tall at rest. The editor owns the top row and grows upward to six lines. Every control is a 24 pt square or chip on the bottom row, so no control competes with the text for a baseline.</div></div>'''
    else:
        after = f'''<div class="cell"><figcaption><b>Corrected</b> · one 44 pt row, every part centred on one line</figcaption>
<div class="guide"><div class="comp"><div class="cbtn" style="background:var(--chip)">{ic("plus")}</div><div class="pl">Ask anything, @ a meeting, or / for skills…</div><div class="cbtn send off">{ic("up",14,sw=2)}</div></div>
<span class="gl"></span><span class="gtag">centre line at 22 pt</span></div>
<div style="height:14px"></div>
<div class="guide"><div class="comp multi"><div class="cbtn" style="background:var(--chip)">{ic("plus")}</div><div class="pl typed">Compare the Vantor and Halvik budget threads and list every number that changed between the two reviews, with who said it</div><div class="cbtn send">{ic("up",14,sw=2)}</div></div>
<span class="gl" style="top:auto;bottom:21px"></span><span class="gtag">grown: controls pin 10 pt from the bottom</span></div>
<div class="measure">+ and Send are real 24 pt squares (Button plus an anchored menu, not a borderless Menu label). One line: HStack(alignment: .center). Grown: controls pin to the last line at (44 minus 24) / 2 = 10 pt. The placeholder takes its offsets from the editor's own textContainerInset and the 5 pt line fragment padding, so caret and placeholder share one baseline.</div></div>'''
    return f'<div class="anat">{before}{after}</div>'

# ---------------------------------------------------------------- option A
def option_a():
    sub_closed = f'<span class="mchip">{ic("chip",11)}Claude Sonnet 5.5 · High{ic("down",10)}</span><span class="dot"></span><span>{ic("folder",11)} Planning · last 30 days</span>'
    sub_open = sub_closed.replace('class="mchip"', 'class="mchip on"', 1)

    picker = f'''<div class="pop" style="left:238px;top:46px;width:420px">
<div class="psearch">{ic("search",14)}Search models…<span class="sp"></span><kbd>⌥⌘M</kbd></div>
<div class="ph">This chat</div>
{mrow("·", "Use chat default", '<span class="bdg">Claude Sonnet 5.5 · High</span>')}
{MODEL_LIST}
<div class="pfoot"><kbd>↵</kbd> this chat <kbd>⌘↵</kbd> default <span class="sp"></span><kbd>→</kbd> settings</div></div>'''

    f1 = window(header(sub_open) + f'<div class="dim" style="display:flex;flex-direction:column;flex:1">{CONV}{composer()}</div>', extra=picker)

    insp = f'''<div class="insp"><div class="ih">Chat settings<span class="sp"></span><span class="ib2">{ic("reset",12)}Reset</span><div class="ib flat" style="width:24px;height:24px">{ic("x",14)}</div></div>
<div class="isec"><h4>Model <span class="r">this chat only</span></h4>
<div class="field">{ic("chip",14)}Claude Sonnet 5.5<span class="r">{ic("updown",14)}</span></div>
<div style="height:8px"></div><div class="seg"><span>Low</span><span>Medium</span><span class="on">High</span><span>Max</span></div>
<div class="hint">Thinking. Shown only for a model with thinking levels.</div></div>
<div class="isec"><h4>Creativity</h4><div class="seg"><span>None</span><span class="on">Low</span><span>Medium</span><span>High</span></div>
<div class="hint">Low keeps answers close to the meeting record.</div></div>
<div class="isec"><h4>Instructions</h4><div class="ta">Answer in short bullets. Name the owner of every action.</div>
<div class="hint">Added to this chat only. The library rules stay on top.</div></div>
<div class="isec"><h4>Meeting context</h4><div class="field">{ic("folder",14)}Planning · last 30 days<span class="r">Change…</span></div></div>
<div class="isec"><h4>Skills and tools</h4>
<div class="tg">{ic("search",14)}Search meeting library<span class="sw on"></span></div>
<div class="tg">{ic("doc",14)}Read attached documents<span class="sw on"></span></div>
<div class="tg">{ic("sparkles",14)}Skills on /<span class="sw on"></span></div></div>
<div class="isec" style="border:0"><span class="btn">Save as chat default</span></div></div>'''
    f2 = window(header(sub_closed, settings_hot=True) + CONV + composer(), side=False, extra=insp)

    msettings = f'''<div class="pop" style="left:238px;top:46px;width:420px">
<div class="psearch"><kbd>←</kbd><span style="color:var(--t1);font-weight:600">Claude Sonnet 5.5</span><span class="sp"></span><span class="bdg">Anthropic API</span></div>
<div style="padding:12px 14px;display:flex;flex-direction:column;gap:12px">
<div style="display:flex;gap:6px;flex-wrap:wrap">{BADGE["think"]}{BADGE["vision"]}{BADGE["tools"]}{ctx("1M context")}</div>
<div><div class="ph" style="padding:0 0 6px">Thinking</div><div class="seg"><span>Low</span><span>Medium</span><span class="on">High</span><span>Max</span></div></div>
<div><div class="ph" style="padding:0 0 6px">Creativity</div><div class="seg"><span>None</span><span class="on">Low</span><span>Medium</span><span>High</span></div>
<div class="hint">Anthropic fixes creativity while thinking runs, so Low applies to answers without thinking.</div></div>
<div><div class="ph" style="padding:0 0 6px">Answer length</div><div class="field">No added limit<span class="r">{ic("updown",14)}</span></div></div>
<div><div class="kv"><span>Context budget for sources</span><b>about 680K tokens</b></div><div class="kv"><span>Where questions go</span><b>Anthropic, with your API key</b></div></div>
</div>
<div class="pfoot"><kbd>←</kbd> back to models <span class="sp"></span><span class="btn" style="height:22px">Make default for new chats</span></div></div>'''
    f3 = window(header(sub_open) + f'<div class="dim" style="display:flex;flex-direction:column;flex:1">{CONV}{composer()}</div>', extra=msettings)

    body = f'''<h1>Option A · Raycast parity: header model picker and a chat settings inspector</h1>
<p class="lead">The model stays in the title, as packet 070 placed it, but becomes a real control: a chip with the provider glyph, the model's display name and the thinking level, opening a searchable picker grouped by provider with capability badges. The sliders button opens a docked inspector for this chat. Every value is per chat and starts from a chat default that no longer moves the meeting summary model.</p>
<div class="note"><b>Inspired by</b> Raycast's title bar model picker and settings sidebar (manual.raycast.com/ai/ai-chat), Raycast's Models and Presets sheet with its plan badges (<a href="../research/research.md">reference</a>), Fabric's searchable header model list (<a href="../research/research.md">reference</a>) and BoltAI's chat profile that overrides the global profile.</div>
<div class="grid">
<figure><figcaption><b>A1 · Model selector open</b> · click the chip or press <kbd>⌥⌘M</kbd> · type to filter · <kbd>↵</kbd> this chat, <kbd>⌘↵</kbd> default</figcaption>{f1}</figure>
<figure><figcaption><b>A2 · Chat settings</b> · the sliders button or <kbd>⌥⌘I</kbd> docks an inspector at the trailing edge, the sidebar folds to make room</figcaption>{f2}</figure>
<figure><figcaption><b>A3 · Model settings</b> · <kbd>→</kbd> on a highlighted model shows what it can do and its knobs, inside the same popover</figcaption>{f3}</figure>
</div>
<h2>A4 · Composer, corrected</h2>{anatomy()}'''
    return page("Option A chat settings", body)

# ---------------------------------------------------------------- option B
def option_b():
    sub = f'<span>{ic("folder",11)} Planning · last 30 days</span>'
    menu = f'''<div class="pop" style="left:60px;bottom:52px;width:360px">
<div class="ph">Model</div>
{mrow("A", "Claude Sonnet 5.5", f'{BADGE["think"]}{ctx("1M")}', sel=True)}
{mrow("A", "Claude Opus 5.5", f'{BADGE["think"]}{ctx("1M")}')}
{mrow("G", "GPT-6.1 Sol", f'{BADGE["think"]}{BADGE["tools"]}')}
{mrow("G4", "Gemma 4 E4B", BADGE["local"])}
<div class="mrow">{lg("…")}<span>More models</span><span style="margin-left:auto;display:flex;color:var(--t3)">{ic("down",12)}</span></div>
<div style="height:1px;background:var(--hair);margin:6px 0"></div>
<div class="mrow"><span style="display:flex;color:var(--t2)">{ic("brain",14)}</span>Thinking<span style="margin-left:auto;color:var(--t3);font-size:12px">High ›</span></div>
<div class="mrow"><span style="display:flex;color:var(--t2)">{ic("sliders",14)}</span>Creativity<span style="margin-left:auto;color:var(--t3);font-size:12px">Low ›</span></div>
<div style="height:6px"></div></div>'''
    comp_b = f'''<div class="cwrap"><div class="comp2"><div class="pl">Ask anything, @ a meeting, or / for skills…</div>
<div class="row"><div class="cbtn" style="background:var(--chip)">{ic("plus")}</div><span class="pill on">{ic("chip",12)}Claude Sonnet 5.5{ic("down",12)}</span><span class="pill">{ic("brain",12)}High</span><span class="sp"></span><div class="cbtn send off">{ic("up",14,sw=2)}</div></div></div></div>'''
    comp_b_rest = comp_b.replace('pill on', 'pill')
    f1 = window(header(sub) + f'<div class="dim" style="flex:1">{CONV}</div>' + comp_b, extra=menu)

    sheet = f'''<div class="scrim"></div><div class="sheet"><div class="ih">Chat settings<span class="sp"></span><div class="ib flat" style="width:24px;height:24px">{ic("x",14)}</div></div>
<div class="tabs"><span class="on">General</span><span>Instructions</span><span>Context</span><span>Skills</span></div>
<div class="isec"><h4>Model</h4><div class="field">{ic("chip",14)}Claude Sonnet 5.5 · Anthropic<span class="r">{ic("updown",14)}</span></div></div>
<div class="isec"><h4>Thinking</h4><div class="seg"><span>Low</span><span>Medium</span><span class="on">High</span><span>Max</span></div></div>
<div class="isec"><h4>Creativity</h4><div class="seg"><span>None</span><span class="on">Low</span><span>Medium</span><span>High</span></div></div>
<div class="isec" style="display:flex;gap:8px;border:0"><span class="btn">Save as chat default</span><span class="sp"></span><span class="btn">Cancel</span><span class="btn pri">Done</span></div></div>'''
    f2 = window(header(sub, settings_hot=True) + CONV + comp_b_rest, extra=sheet)

    sub_menu = f'''<div class="pop" style="left:60px;bottom:52px;width:360px">
<div class="ph">Model</div>
{mrow("A", "Claude Sonnet 5.5", f'{BADGE["think"]}{ctx("1M")}', sel=True)}
{mrow("A", "Claude Opus 5.5", f'{BADGE["think"]}{ctx("1M")}')}
{mrow("G", "GPT-6.1 Sol", f'{BADGE["think"]}{BADGE["tools"]}')}
{mrow("G4", "Gemma 4 E4B", BADGE["local"])}
<div class="mrow">{lg("…")}<span>More models</span></div>
<div style="height:1px;background:var(--hair);margin:6px 0"></div>
<div class="mrow sel"><span style="display:flex;color:var(--t2)">{ic("brain",14)}</span>Thinking<span style="margin-left:auto;color:var(--t3);font-size:12px">High ›</span></div>
<div class="mrow"><span style="display:flex;color:var(--t2)">{ic("sliders",14)}</span>Creativity<span style="margin-left:auto;color:var(--t3);font-size:12px">Low ›</span></div><div style="height:6px"></div></div>
<div class="pop" style="left:424px;bottom:120px;width:220px">
<div class="ph">Thinking</div>
<div class="mrow">Low</div><div class="mrow">Medium</div><div class="mrow sel">High<span style="margin-left:auto;display:flex">{ic("check",14,sw=2)}</span></div><div class="mrow">Max</div>
<div class="hint" style="padding:4px 12px 10px">More thinking reads more sources and answers slower.</div></div>'''
    f3 = window(header(sub) + f'<div class="dim" style="flex:1">{CONV}</div>' + comp_b, extra=sub_menu)

    body = f'''<h1>Option B · Composer controls: model and thinking chips beside the text</h1>
<p class="lead">The model leaves the title line and sits in the composer as a chip, next to a thinking chip, the way Claude desktop, Gemini and Perplexity place it. The menu opens upward with nested Thinking and Creativity submenus. Instructions, context and skills move into a modal Chat settings sheet. The composer becomes two rows, which fixes the alignment by construction but costs about 36 pt of height.</p>
<div class="note"><b>Inspired by</b> Claude desktop's model menu beside Send (support.claude.com article 8664678), Gemini's model menu with a Thinking level submenu (<a href="../research/research.md">reference</a>), Dropbox Dash's composer settings menu (<a href="../research/research.md">reference</a>) and Plane's composer model menu (<a href="../research/research.md">reference</a>).</div>
<div class="grid">
<figure><figcaption><b>B1 · Model selector open</b> · the chip in the composer opens upward, four recent models plus More models</figcaption>{f1}</figure>
<figure><figcaption><b>B2 · Chat settings</b> · the sliders button opens a modal sheet with four tabs</figcaption>{f2}</figure>
<figure><figcaption><b>B3 · Model settings</b> · Thinking and Creativity are submenus of the same menu</figcaption>{f3}</figure>
</div>
<h2>B4 · Composer, two rows</h2>{anatomy("two-row")}'''
    return page("Option B chat settings", body)

# ---------------------------------------------------------------- option C
def option_c():
    sub_closed = f'<span class="mchip">{ic("sparkles",11)}Recap writer · Claude Sonnet 5.5{ic("down",10)}</span>'
    sub_open = sub_closed.replace('class="mchip"', 'class="mchip on"', 1)
    def prow(name, model, sel=False, note=""):
        cls = "mrow" + (" sel" if sel else "")
        tick = f'<span style="margin-left:auto;display:flex">{ic("check",14,sw=2)}</span>' if sel else f'<span style="margin-left:auto;font-size:11px;color:var(--t3)">{note}</span>'
        return f'<div class="{cls}">{lg(ic("sparkles",11))}<span>{name}</span><span class="bdg">{model}</span>{tick}</div>'
    picker = f'''<div class="pop" style="left:238px;top:46px;width:420px">
<div class="tabs"><span class="on">Presets</span><span>Models</span><span class="sp"></span><kbd>⌥⌘M</kbd></div>
<div class="psearch" style="border-top:0">{ic("search",14)}Search presets…</div>
<div class="ph">Yours</div>
{prow("Meeting Q&amp;A", "Inherit", note="default")}
{prow("Recap writer", "Claude Sonnet 5.5", sel=True)}
{prow("Follow-up drafter", "GPT-6.1 Sol")}
{prow("Private, on this Mac", "Gemma 4 E4B")}
<div class="ph">Starters</div>
{prow("Decisions only", "Inherit")}
<div class="mrow">{lg(ic("plus",11))}<span>New preset…</span></div>
<div class="pfoot"><kbd>↵</kbd> use in this chat <span class="sp"></span><kbd>⌘E</kbd> edit preset</div></div>'''
    f1 = window(header(sub_open) + f'<div class="dim" style="display:flex;flex-direction:column;flex:1">{CONV}{composer()}</div>', extra=picker)

    insp = f'''<div class="insp"><div class="ih">{ic("sparkles",14)}Recap writer<span class="sp"></span><span class="ib2">Preset</span><div class="ib flat" style="width:24px;height:24px">{ic("x",14)}</div></div>
<div class="isec"><h4>Model</h4><div class="field">{ic("chip",14)}Claude Sonnet 5.5<span class="r">{ic("updown",14)}</span></div>
<div class="hint">A preset with a fixed model locks the picker. Inherit follows the chat default.</div></div>
<div class="isec"><h4>Instructions</h4><div class="ta">Write a recap with Decisions, Actions and Open questions. One line each. Name owners.</div></div>
<div class="isec"><h4>Creativity and thinking</h4><div class="seg"><span>None</span><span class="on">Low</span><span>Medium</span><span>High</span></div><div style="height:8px"></div><div class="seg"><span>Low</span><span class="on">Medium</span><span>High</span><span>Max</span></div></div>
<div class="isec"><h4>Starting context</h4><div class="field">{ic("folder",14)}Meetings from the last 7 days<span class="r">Change…</span></div></div>
<div class="isec"><h4>Skills</h4><div class="tg">Daily recap<span class="sw on"></span></div><div class="tg">Possible follow-ups<span class="sw on"></span></div><div class="tg">Find meetings<span class="sw"></span></div></div>
<div class="isec" style="border:0;display:flex;gap:8px"><span class="btn">Detach from preset</span><span class="sp"></span><span class="btn pri">Save preset</span></div></div>'''
    f2 = window(header(sub_closed, settings_hot=True) + CONV + composer(), side=False, extra=insp)

    models_tab = f'''<div class="pop" style="left:238px;top:46px;width:420px">
<div class="tabs"><span>Presets</span><span class="on">Models</span><span class="sp"></span><kbd>⌥⌘M</kbd></div>
<div class="psearch" style="border-top:0">{ic("search",14)}Search models…</div>
<div class="hint w" style="padding:8px 12px 0">Recap writer fixes its model. Choosing another detaches this chat from the preset.</div>
{MODEL_LIST}
<div class="pfoot"><kbd>↵</kbd> use in this chat <span class="sp"></span><kbd>→</kbd> model settings</div></div>'''
    f3 = window(header(sub_open) + f'<div class="dim" style="display:flex;flex-direction:column;flex:1">{CONV}{composer()}</div>', extra=models_tab)

    body = f'''<h1>Option C · Presets first: a preset carries model, instructions, creativity and skills</h1>
<p class="lead">The title line names the preset and its model. The picker has two tabs, Presets and Models, the way Raycast's iOS sheet reads "Models &amp; Presets". The inspector edits the preset itself, and a chat can detach to keep one-off changes. This is the most capable option and the largest build, because presets need storage, an editor and import or export.</p>
<div class="note"><b>Inspired by</b> Raycast Presets with Name and Icon, Model or Inherit, Instructions, AI Extensions and Reasoning Effort (manual.raycast.com/ai/presets), Raycast's Chats, Presets and Commands tabs (<a href="../research/research.md">reference</a>), the Raycast composer preset chip (<a href="../research/research.md">reference</a>) and Delphi's creativity and instructions settings (<a href="../research/research.md">reference</a>).</div>
<div class="grid">
<figure><figcaption><b>C1 · Selector open on Presets</b> · <kbd>⌥⌘M</kbd> · the selected preset brings its model</figcaption>{f1}</figure>
<figure><figcaption><b>C2 · Chat settings are the preset</b> · edits save to the preset, Detach keeps them in this chat only</figcaption>{f2}</figure>
<figure><figcaption><b>C3 · Model settings</b> · the Models tab, with the lock notice when a preset fixes the model</figcaption>{f3}</figure>
</div>
<h2>C4 · Composer, corrected</h2>{anatomy()}'''
    return page("Option C chat settings", body)

# ---------------------------------------------------------------- index
def index():
    rows = [
        ("Where the model lives", "Title line chip, as 070 set it", "Composer chip beside Send", "Title line, as preset plus model"),
        ("Picker", "Searchable popover, grouped by provider, capability badges", "Short upward menu, four models plus More models", "Two tabs, Presets and Models"),
        ("Keyboard", "⌥⌘M picker, ⌥⌘I settings, arrows and return", "Menu keys only, no filter", "⌥⌘M picker, ⌘E edit preset"),
        ("Chat settings", "Docked inspector, live, per chat", "Modal sheet with four tabs", "Docked inspector that edits the preset"),
        ("Per chat versus default", "Each chat overrides a chat default. Summaries keep their own model", "Same data model as A", "Preset is the default unit, chat can detach"),
        ("Composer", "One 44 pt row, centred", "Two rows, about 80 pt", "One 44 pt row, centred"),
        ("Fits the Raycast reference", "Closest", "Departs, Raycast keeps the model up top", "Close, adds presets"),
        ("Build size", "Medium", "Medium", "Large"),
    ]
    trs = "".join(f"<tr><td>{a}</td><td>{b}</td><td>{c}</td><td>{d}</td></tr>" for a, b, c, d in rows)
    cards = "".join(
        f'<a class="card" href="{href}"><img src="png/{png}" alt="{alt}"><div class="cb"><h3>{t}</h3><p>{p}</p></div></a>'
        for href, png, alt, t, p in [
            ("option-a-header-picker-inspector.html", "option-a.png", "Option A mockups", "A · Header picker and inspector", "Raycast parity. The model chip in the title opens a grouped, searchable picker. A docked inspector holds this chat's settings."),
            ("option-b-composer-controls.html", "option-b.png", "Option B mockups", "B · Composer controls", "Model and thinking chips in a two-row composer. A modal sheet holds the rest."),
            ("option-c-presets.html", "option-c.png", "Option C mockups", "C · Presets first", "Presets bundle model, instructions, creativity and skills. Two-tab picker."),
        ])
    body = f'''<h1>Chat settings and model selector · three options</h1>
<p class="lead">Medium fidelity, the real Dark tokens from app/design-system/styles/mapping.md, fixture names. Every option shows the model selector open, the chat settings, the model settings and the composer. The composer fix applies to all three.</p>
<div class="note"><span class="rec">Recommended: A.</span> It keeps 070's header decision and Raycast's layout, makes the model a visible control with a real name instead of the raw id "sonnet", and gives per-chat settings a home without a modal. Presets from C can follow later on the same per-chat settings record.</div>
<div class="cards">{cards}</div>
<h2>Side by side</h2>
<table class="cmp"><tr><th></th><th>A · Header picker and inspector</th><th>B · Composer controls</th><th>C · Presets first</th></tr>{trs}</table>
<p class="refs">Reference screens: the Mobbin links in research/research.md section 4. Findings and sources: research/research.md. Decision and build plan: decision.md.</p>'''
    return page("Chat settings options", body)

OUT.mkdir(parents=True, exist_ok=True)
(OUT / "option-a-header-picker-inspector.html").write_text(option_a())
(OUT / "option-b-composer-controls.html").write_text(option_b())
(OUT / "option-c-presets.html").write_text(option_c())
(OUT / "index.html").write_text(index())
print("ok")
