#!/usr/bin/env python3
"""Round-two folder browser mockups for the Meetings page.

Writes one HTML file per screen into ../mockups/<direction>/, matching the shipped
app chrome (1225 by 800, narrow 860 by 760), then a page per direction and a
comparison index. All meeting titles, folders and initials are placeholders.
Run render.sh afterwards to produce the PNGs headlessly.
"""
import os

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.normpath(os.path.join(HERE, "..", "mockups"))
FONT_SCREEN = "../../../../../../../app/assets/fonts/"
SHOTS_INDEX = "../../../../../../app/assets/screenshots/screens/dark/"

# ---------------------------------------------------------------- tokens + css

CSS = r"""
@font-face{font-family:InterApp;src:url('FONT/Inter-Regular.ttf');font-weight:400}
@font-face{font-family:InterApp;src:url('FONT/Inter-Medium.ttf');font-weight:500}
@font-face{font-family:InterApp;src:url('FONT/Inter-SemiBold.ttf');font-weight:600}
:root{
--deep:#0B0908;--base:#0F0D0B;--raised:#181513;--hover:#1C1916;--chip:#201C19;--sel:#26221F;
--hair:#23201E;--border:rgba(255,255,255,.19);--strong:rgba(255,255,255,.36);--slate:#2F3031;--iron:#454647;
--t1:#FFFFFF;--t2:#B4B4B5;--t3:#8C8D8D;--mist:#E6E6E6;--coral:#FF6363;--amber:#FFC531;--green:#59D499;
--focus:#3A3836;
}
*{box-sizing:border-box}
html,body{margin:0;padding:0;background:var(--base);color:var(--t1);font-family:InterApp,Inter,system-ui,sans-serif;-webkit-font-smoothing:antialiased}
body{overflow:hidden}
svg{display:block;flex:none}
.win{display:flex;width:100vw;height:100vh;background:var(--base);font-size:14px;line-height:1.3;overflow:hidden;position:relative}
/* sidebar */
.side{width:197px;flex:none;border-right:1px solid var(--hair);display:flex;flex-direction:column;padding:7px 0 0}
.brand{display:flex;align-items:center;height:22px;padding:0 9px 0 18px;margin-bottom:6px}
.brand .dia{width:11px;height:11px;background:var(--coral);transform:rotate(45deg);border-radius:2px;margin-right:13px}
.brand b{font-size:16px;font-weight:600;letter-spacing:-.1px}
.brand .tg{margin-left:auto;color:var(--t2)}
.si{display:flex;align-items:center;height:29px;margin:0 9px 0 8px;padding:0 8px 0 8px;border-radius:8px;color:var(--t1);font-size:14px;font-weight:500;white-space:nowrap;gap:10px;position:relative}
.si svg{color:var(--t2)}
.si em{margin-left:auto;font-style:normal;font-size:11px;font-weight:500;color:var(--t3)}
.si .kb{margin-left:auto}
.si.on{background:var(--sel)}
.si.l1{padding-left:24px}.si.l2{padding-left:40px}
.si .disc{position:absolute;left:-1px;color:var(--t3)}
.si.l1 .disc{left:3px}
.si .nm{overflow:hidden;text-overflow:ellipsis}
.sh{font-size:12px;font-weight:500;color:var(--t3);padding:9px 16px 4px}
.badge-new{margin-left:auto;font-size:11px;font-weight:600;background:#2a2725;color:var(--t1);border-radius:6px;padding:2px 6px}
/* main */
.main{flex:1;min-width:0;display:flex;flex-direction:column}
.top{height:48px;flex:none;display:flex;align-items:center;gap:8px;padding:0 12px 0 16px;border-bottom:1px solid var(--hair)}
.top .q{display:flex;align-items:center;gap:10px;color:var(--t3);font-size:15px;flex:1;min-width:0;white-space:nowrap;overflow:hidden}
.top .q svg{color:var(--t2)}
.seg{display:flex;align-items:center;height:26px;border:1px solid var(--border);border-radius:8px;padding:2px;gap:2px;flex:none}
.seg span{display:flex;align-items:center;gap:6px;height:20px;padding:0 8px;border-radius:6px;color:var(--t2);font-size:13px;font-weight:500;white-space:nowrap}
.seg span.on{background:#353433;color:var(--t1);box-shadow:inset 0 0 0 1px rgba(255,255,255,.22)}
.seg.ic span{padding:0 6px}
.btn{display:flex;align-items:center;gap:6px;height:26px;padding:0 9px;border:1px solid var(--border);border-radius:8px;color:var(--t1);font-size:13px;font-weight:500;white-space:nowrap;flex:none}
.btn svg{color:var(--t2)}
.vsep{width:1px;height:18px;background:var(--hair);flex:none;margin:0 2px}
/* location row */
.loc{height:40px;flex:none;display:flex;align-items:center;gap:6px;padding:0 14px 0 12px;border-bottom:1px solid var(--hair);white-space:nowrap}
.nav{display:flex;gap:2px}
.nav i{width:26px;height:24px;border-radius:6px;display:flex;align-items:center;justify-content:center;color:var(--t2)}
.nav i.off{color:#4d4946}
.loc .title{display:flex;align-items:center;gap:8px;font-size:15px;font-weight:600;margin-left:4px}
.loc .meta{margin-left:auto;font-size:12px;color:var(--t3);font-weight:500}
.crumb{display:flex;align-items:center;gap:4px;font-size:13px;font-weight:500;color:var(--t2);margin-left:4px}
.crumb span{display:flex;align-items:center;gap:6px;height:24px;padding:0 6px;border-radius:6px}
.crumb span.cur{color:var(--t1);background:var(--chip)}
.crumb .sep{color:#5b5754;padding:0}
/* today folded */
.today{height:34px;flex:none;display:flex;align-items:center;gap:10px;padding:0 16px;border-bottom:1px solid var(--hair);font-size:12.5px;color:var(--t2);white-space:nowrap;overflow:hidden}
.today b{color:var(--t1);font-weight:600;font-size:13.5px}
.today .dot{width:3px;height:3px;border-radius:50%;background:#5b5754}
.today .r{margin-left:auto;display:flex;gap:8px;align-items:center;color:var(--t3)}
.kbd{display:inline-flex;align-items:center;justify-content:center;height:20px;min-width:20px;padding:0 5px;border-radius:5px;background:var(--chip);border:1px solid var(--slate);color:var(--t1);font-size:11px;font-weight:600;letter-spacing:.2px}
/* body */
.body{flex:1;min-height:0;display:flex}
.pane-c{flex:1;min-width:0;display:flex;flex-direction:column;position:relative}
.scroll{flex:1;min-height:0;overflow:hidden;padding:14px 16px 0}
.grp{display:flex;align-items:center;gap:8px;font-size:12px;font-weight:500;color:var(--t3);margin:2px 2px 8px;white-space:nowrap}
.grp b{color:var(--t2);font-weight:500}
.grp .rule{flex:1;height:1px;background:var(--hair)}
/* path bar (Finder places it at the foot of the window body) */
.pathbar{height:26px;flex:none;display:flex;align-items:center;gap:3px;padding:0 12px;border-top:1px solid var(--hair);font-size:12px;color:var(--t2);white-space:nowrap;position:relative}
.pathbar span{display:flex;align-items:center;gap:5px;height:20px;padding:0 5px;border-radius:5px}
.pathbar span.cur{color:var(--t1)}
.pathbar span.open{background:var(--sel);color:var(--t1)}
.pathbar .sep{color:#5b5754;padding:0}
.pathbar .r{margin-left:auto;color:var(--t3);font-size:11.5px}
/* detail pane */
.detail{width:330px;flex:none;border-left:1px solid var(--hair);padding:20px 18px 0;overflow:hidden}
.detail h4{margin:0;font-size:16px;font-weight:600;line-height:1.3}
.detail .st{font-size:14px;color:var(--t2);margin:3px 0 14px}
.kv{display:grid;grid-template-columns:90px 1fr;gap:9px 0;font-size:13px;padding:14px 0;border-top:1px solid var(--hair);border-bottom:1px solid var(--hair);margin-bottom:14px}
.kv span{color:var(--t3)}
.detail .lab{font-size:13px;color:var(--t3);margin:0 0 12px}
.detail h5{margin:0 0 6px;font-size:15px;font-weight:600}
.detail p{margin:0 0 14px;font-size:14px;line-height:1.45;color:var(--t1)}
.detail ul{margin:0 0 12px;padding-left:20px;font-size:14px;line-height:1.45}
.dhead{display:flex;gap:12px;align-items:flex-start;margin-bottom:14px}
.mini{display:flex;align-items:center;gap:8px;height:28px;font-size:13px;color:var(--t1);white-space:nowrap}
.mini svg{color:var(--t3)}
.mini .m{margin-left:auto;color:var(--t3);font-size:12px}
.mini .nm{overflow:hidden;text-overflow:ellipsis}
.ava{display:flex}
.ava i{width:22px;height:22px;border-radius:50%;background:#34302d;border:2px solid var(--base);margin-left:-5px;font-style:normal;font-size:8.5px;font-weight:600;color:var(--t2);display:flex;align-items:center;justify-content:center}
.ava i:first-child{margin-left:0}
/* action bar */
.act{height:38px;flex:none;display:flex;align-items:center;gap:10px;padding:0 10px 0 12px;border-top:1px solid var(--hair);background:var(--raised);font-size:13px;color:var(--t2);white-space:nowrap;overflow:hidden}
.act b{color:var(--t1);font-weight:600}
.act .sp{margin-left:auto}
.act .h{display:flex;align-items:center;gap:7px}
.act .h.w{color:var(--t1);font-weight:500}
.act .bar{width:1px;height:16px;background:#2c2826}
/* meeting rows (shipped list style) */
.row{display:flex;align-items:center;gap:12px;height:36px;padding:0 10px;border-radius:8px;white-space:nowrap}
.row.on{background:var(--sel)}
.row svg{color:var(--t2)}
.row .tt{font-size:14px;font-weight:600;overflow:hidden;text-overflow:ellipsis;flex:1;min-width:0}
.row .m{font-size:12px;font-weight:500;color:var(--t2);display:flex;gap:10px}
.row .m .d{color:var(--t2)}
.row .m .l{width:34px;text-align:right}
/* table (list view) */
.th{display:flex;align-items:center;height:28px;padding:0 10px;font-size:12px;font-weight:500;color:var(--t3);border-bottom:1px solid var(--hair);margin:0 0 4px;white-space:nowrap}
.th span{display:flex;align-items:center;gap:4px}
.th span.on{color:var(--t1)}
.tr{display:flex;align-items:center;height:30px;padding:0 10px;border-radius:6px;font-size:13px;white-space:nowrap}
.tr.on{background:var(--sel)}
.tr.on.key{background:#3a3634}
.tr .n{flex:1;min-width:0;display:flex;align-items:center;gap:8px;overflow:hidden}
.tr .n .x{overflow:hidden;text-overflow:ellipsis}
.tr .n.f .x{font-weight:500}
.tr .c{color:var(--t2);font-size:12.5px}
.tr .c3{color:var(--t3)}
.tw{width:16px;display:flex;justify-content:center;color:var(--t3)}
.c-date{width:128px}.c-cnt{width:72px;text-align:right;justify-content:flex-end}.c-len{width:76px;text-align:right;justify-content:flex-end}.c-ppl{width:70px;justify-content:flex-end;text-align:right}.c-fold{width:140px}
/* columns view */
.cols{flex:1;min-width:0;display:flex}
.col{flex:none;border-right:1px solid var(--hair);padding:8px 6px;overflow:hidden}
.cols .col:last-child{flex:1 1 auto;border-right:none}
.ci{display:flex;align-items:center;gap:8px;height:26px;padding:0 6px 0 8px;border-radius:6px;font-size:13px;white-space:nowrap}
.ci .x{flex:1;min-width:0;overflow:hidden;text-overflow:ellipsis}
.ci .m{color:var(--t3);font-size:12px;font-weight:500}
.ci .chev{color:var(--t3)}
.ci.on{background:var(--sel)}
.ci.key{background:#3d3a37}
.ci.key .m,.ci.key .chev{color:var(--t2)}
.ci svg.w{color:var(--t3)}
.colhead{font-size:11.5px;font-weight:500;color:var(--t3);padding:2px 8px 6px;white-space:nowrap;display:flex;gap:6px}
.colsep{height:1px;background:var(--hair);margin:6px 8px}
/* finder icon view */
.igrid{display:grid;grid-template-columns:repeat(auto-fill,122px);gap:10px 0;justify-content:start}
.tile{width:122px;display:flex;flex-direction:column;align-items:center;padding-top:4px}
.tile .ib{width:90px;height:78px;display:flex;align-items:center;justify-content:center;border-radius:8px}
.tile .nm{margin-top:4px;font-size:12.5px;font-weight:500;line-height:1.25;text-align:center;max-width:116px;padding:1px 6px;border-radius:5px;overflow:hidden;display:-webkit-box;-webkit-line-clamp:2;-webkit-box-orient:vertical}
.tile .inf{font-size:11px;color:var(--t3);margin-top:2px;white-space:nowrap}
.tile.on .ib{background:rgba(255,255,255,.08)}
.tile.on .nm{background:#4a4745;color:#fff}
.tile.hov .ib{background:rgba(255,255,255,.04)}
/* label-right grid (direction B) */
.rgrid{display:grid;grid-template-columns:repeat(auto-fill,minmax(232px,1fr));gap:4px 12px}
.rt{display:flex;align-items:center;gap:12px;height:58px;padding:0 10px;border-radius:10px}
.rt .tx{min-width:0}
.rt .nm{font-size:14px;font-weight:600;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.rt .inf{font-size:12px;color:var(--t3);margin-top:3px;white-space:nowrap}
.rt .inf b{color:var(--t2);font-weight:500}
.rt.on{background:var(--sel)}
/* drawer (direction C) */
.drawer{grid-column:1/-1;position:relative;margin:6px -6px 10px;background:var(--raised);border:1px solid var(--hair);border-radius:12px;padding:12px 12px 8px}
.drawer:before{content:"";position:absolute;top:-7px;left:var(--nx,50px);width:12px;height:12px;background:var(--raised);border-left:1px solid var(--hair);border-top:1px solid var(--hair);transform:rotate(45deg)}
.dh{display:flex;align-items:center;gap:8px;margin:0 2px 8px;white-space:nowrap}
.dh b{font-size:14px;font-weight:600}
.dh .m{font-size:12px;color:var(--t3)}
.dh .r{margin-left:auto;display:flex;align-items:center;gap:8px;font-size:12px;color:var(--t2)}
.subs{display:flex;gap:6px;margin:0 0 8px;flex-wrap:wrap}
.chipf{display:flex;align-items:center;gap:7px;height:30px;padding:0 10px 0 8px;border-radius:8px;background:var(--chip);font-size:13px;font-weight:500;white-space:nowrap}
.chipf em{font-style:normal;color:var(--t3);font-size:11.5px}
.more{display:flex;align-items:center;gap:8px;height:30px;padding:0 10px;font-size:12.5px;color:var(--t3)}
/* popover */
.pop{position:absolute;background:#1d1a18;border:1px solid var(--border);border-radius:10px;box-shadow:0 18px 50px rgba(0,0,0,.7);padding:5px;font-size:13px;z-index:5;width:232px}
.pop .it{display:flex;align-items:center;gap:8px;height:26px;padding:0 8px;border-radius:6px;white-space:nowrap}
.pop .it em{margin-left:auto;font-style:normal;color:var(--t3);font-size:11.5px}
.pop .it.on{background:#3d3a37}
.pop .it .ck{width:12px;color:var(--t1)}
.pop .hd{font-size:11.5px;color:var(--t3);padding:5px 8px 3px}
.pop .sepl{height:1px;background:var(--hair);margin:4px 6px}
.note{position:absolute;font-size:11.5px;color:var(--t1);background:#3b3836;border-radius:6px;padding:4px 8px;white-space:nowrap;z-index:6}
"""

# ---------------------------------------------------------------- icons

def ic(name, s=16, sw=1.4, cls=""):
    P = {
        "search": '<circle cx="8.5" cy="8.5" r="5.5"/><path d="M12.6 12.6 17 17"/>',
        "sidebar": '<rect x="2.5" y="4" width="15" height="12" rx="2.5"/><path d="M7.5 4v12M4.4 7h1.4M4.4 9.4h1.4"/>',
        "meetings": '<circle cx="7.5" cy="7" r="3"/><path d="M2.5 16.5c.3-2.9 2.3-4.6 5-4.6s4.7 1.7 5 4.6"/><path d="M13.6 5.2c.9 1.1.9 2.9 0 4M15.7 3.7c1.8 2 1.8 5.3 0 7.3"/>',
        "folder": '<path d="M2.6 6.2V5a1.4 1.4 0 0 1 1.4-1.4h3.5l1.7 1.9H16a1.4 1.4 0 0 1 1.4 1.4v8.2A1.4 1.4 0 0 1 16 16.5H4a1.4 1.4 0 0 1-1.4-1.4z"/><path d="M2.6 7.6h14.8"/>',
        "doc": '<path d="M5 2.8h6.6l3.4 3.4v11H5z"/><path d="M11.4 2.8v3.6H15M7.5 10.2h5M7.5 13.2h5"/>',
        "people": '<rect x="2.5" y="4.5" width="15" height="11" rx="2"/><circle cx="7" cy="9" r="1.7"/><path d="M4.7 13c.4-1.1 1.2-1.7 2.3-1.7s1.9.6 2.3 1.7M11.3 8.4h3.9M11.3 11.4h2.8"/>',
        "book": '<path d="M4.5 3.5h9.5a1.5 1.5 0 0 1 1.5 1.5v11.5H6a1.5 1.5 0 0 1-1.5-1.5z"/><path d="M4.5 15a1.5 1.5 0 0 1 1.5-1.5h9.5M8 11.2l2-5.2 2 5.2M8.7 9.5h2.6"/>',
        "turner": '<circle cx="10" cy="10" r="7"/><path d="M5 5l10 10M10 3v14M3 10h14"/>',
        "wave": '<path d="M3.5 8v4M6.5 5.5v9M9.5 3.5v13M12.5 6.5v7M15.5 8.5v3"/>',
        "vid": '<path d="M3 7V4.5A1.5 1.5 0 0 1 4.5 3H7M13 3h2.5A1.5 1.5 0 0 1 17 4.5V7M17 13v2.5a1.5 1.5 0 0 1-1.5 1.5H13M7 17H4.5A1.5 1.5 0 0 1 3 15.5V13"/><circle cx="10" cy="10" r="2"/>',
        "chat": '<path d="M3 5.5A2 2 0 0 1 5 3.5h7a2 2 0 0 1 2 2v4a2 2 0 0 1-2 2H8l-3 2.5v-2.5A2 2 0 0 1 3 9.5z"/><path d="M14 7.5h1a2 2 0 0 1 2 2v3.5a2 2 0 0 1-2 2v2l-2.5-2H10a2 2 0 0 1-2-1.6"/>',
        "term": '<rect x="2.5" y="4" width="15" height="12" rx="2"/><path d="M5.5 8l2.3 2-2.3 2M9.5 12.5h4"/>',
        "cpu": '<rect x="5" y="5" width="10" height="10" rx="1.5"/><rect x="8" y="8" width="4" height="4"/><path d="M8 2.5v2.5M12 2.5v2.5M8 15v2.5M12 15v2.5M2.5 8H5M2.5 12H5M15 8h2.5M15 12h2.5"/>',
        "cmd": '<path d="M7.5 7.5h5v5h-5zM7.5 7.5V5.5a2 2 0 1 0-2 2zM12.5 7.5V5.5a2 2 0 1 1 2 2zM7.5 12.5v2a2 2 0 1 1-2-2zM12.5 12.5v2a2 2 0 1 0 2-2z"/>',
        "gear": '<circle cx="10" cy="10" r="2.6"/><path d="M10 2.8v2M10 15.2v2M2.8 10h2M15.2 10h2M4.9 4.9l1.4 1.4M13.7 13.7l1.4 1.4M4.9 15.1l1.4-1.4M13.7 6.3l1.4-1.4"/>',
        "info": '<circle cx="10" cy="10" r="7"/><path d="M10 9v4.5M10 6.4v.2"/>',
        "chl": '<path d="M12 4.5 6.5 10l5.5 5.5"/>',
        "chr": '<path d="M8 4.5l5.5 5.5L8 15.5"/>',
        "chd": '<path d="M5 7.5l5 5 5-5"/>',
        "chu": '<path d="M5 12.5l5-5 5 5"/>',
        "grid": '<rect x="3.5" y="3.5" width="5.2" height="5.2" rx="1.2"/><rect x="11.3" y="3.5" width="5.2" height="5.2" rx="1.2"/><rect x="3.5" y="11.3" width="5.2" height="5.2" rx="1.2"/><rect x="11.3" y="11.3" width="5.2" height="5.2" rx="1.2"/>',
        "list": '<path d="M7.5 5.5h9M7.5 10h9M7.5 14.5h9"/><circle cx="4" cy="5.5" r=".6"/><circle cx="4" cy="10" r=".6"/><circle cx="4" cy="14.5" r=".6"/>',
        "columns": '<rect x="2.5" y="4" width="15" height="12" rx="2"/><path d="M7.5 4v12M12.5 4v12"/>',
        "sort": '<path d="M6.5 4v12M3.8 13.3 6.5 16l2.7-2.7M13.5 16V4M10.8 6.7 13.5 4l2.7 2.7"/>',
        "tray": '<path d="M3 11.5l2-7h10l2 7v4a1 1 0 0 1-1 1H4a1 1 0 0 1-1-1z"/><path d="M3 11.5h4l1 2h4l1-2h4"/>',
        "speaker": '<path d="M3.5 8h2.5l3.5-3v10L6 12H3.5z"/><path d="M12.5 7.5c.8.8.8 4.2 0 5M14.5 6c1.6 1.6 1.6 6.4 0 8"/>',
        "ppl": '<circle cx="7.5" cy="7.5" r="2.6"/><path d="M3 15.5c.3-2.4 2-3.8 4.5-3.8s4.2 1.4 4.5 3.8"/><path d="M12.6 5.2a2.4 2.4 0 0 1 0 4.6M14.3 11.9c1.4.5 2.3 1.7 2.5 3.6"/>',
        "copy": '<rect x="6.5" y="6.5" width="10" height="10" rx="2"/><path d="M13.5 6.5V5a1.5 1.5 0 0 0-1.5-1.5H5A1.5 1.5 0 0 0 3.5 5v7A1.5 1.5 0 0 0 5 13.5h1.5"/>',
        "eye": '<path d="M2.5 10s2.8-5 7.5-5 7.5 5 7.5 5-2.8 5-7.5 5-7.5-5-7.5-5z"/><circle cx="10" cy="10" r="2.2"/>',
        "check": '<path d="M4.5 10.5l3.5 3.5 7.5-8"/>',
        "up": '<path d="M10 16V4M5 9l5-5 5 5"/>',
        "expand": '<path d="M11.5 3.5h5v5M8.5 16.5h-5v-5M16.5 3.5l-5.5 5.5M3.5 16.5 9 11"/>',
    }
    c = f' class="{cls}"' if cls else ""
    return (f'<svg{c} width="{s}" height="{s}" viewBox="0 0 20 20" fill="none" stroke="currentColor" '
            f'stroke-width="{sw}" stroke-linecap="round" stroke-linejoin="round">{P[name]}</svg>')


_gid = [0]


def folder_glyph(w=64, kind="plain", open_=False):
    """macOS Big Sur folder silhouette in the Graphite tint (the system's no-hue accent).

    kind: plain, papers (sheets peeking out, used by direction C), tray (Unfiled).
    """
    _gid[0] += 1
    g = _gid[0]
    h = round(w * 0.8)
    if kind == "tray":
        return (f'<svg width="{w}" height="{h}" viewBox="0 0 64 51">'
                f'<defs><linearGradient id="t{g}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#77736f"/><stop offset="1" stop-color="#5c5955"/></linearGradient></defs>'
                f'<path d="M8 12.5 13 6h38l5 6.5V44a4 4 0 0 1-4 4H12a4 4 0 0 1-4-4z" fill="url(#t{g})"/>'
                f'<path d="M8 27h14l3 5h14l3-5h14v17a4 4 0 0 1-4 4H12a4 4 0 0 1-4-4z" fill="#8d8985"/>'
                f'<path d="M8 27h14l3 5h14l3-5h14" fill="none" stroke="rgba(255,255,255,.35)" stroke-width="1"/>'
                f'</svg>')
    papers = ""
    if kind == "papers":
        papers = ('<g transform="rotate(-7 26 20)"><rect x="11" y="7" width="30" height="34" rx="2.5" fill="#d9d6d2"/>'
                  '<path d="M16 12h16M16 16h20M16 20h13" stroke="#9a9692" stroke-width="1.6" stroke-linecap="round"/></g>'
                  '<g transform="rotate(6 40 20)"><rect x="23" y="5" width="30" height="34" rx="2.5" fill="#efedea"/>'
                  '<path d="M28 10h17M28 14h20M28 18h11" stroke="#a9a5a1" stroke-width="1.6" stroke-linecap="round"/></g>')
    front_top = (22 if kind == "papers" else 16) + (2 if open_ else 0)
    return (f'<svg width="{w}" height="{h}" viewBox="0 0 64 51">'
            f'<defs><linearGradient id="b{g}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#8e8a86"/><stop offset="1" stop-color="#6f6b67"/></linearGradient>'
            f'<linearGradient id="f{g}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#bdb9b4"/><stop offset="1" stop-color="#9e9a95"/></linearGradient></defs>'
            f'<path d="M3 8.5A4.5 4.5 0 0 1 7.5 4h14.2a4 4 0 0 1 3 1.4L28 9h28.5A4.5 4.5 0 0 1 61 13.5V43a4.5 4.5 0 0 1-4.5 4.5h-49A4.5 4.5 0 0 1 3 43z" fill="url(#b{g})"/>'
            f'{papers}'
            f'<rect x="3" y="{front_top}" width="58" height="{47.5-front_top}" rx="4.5" fill="url(#f{g})"/>'
            f'<path d="M7.5 {front_top+.6}h49" stroke="rgba(255,255,255,.55)" stroke-width="1.1" stroke-linecap="round"/>'
            f'</svg>')


def doc_thumb(lines=3, dur="35m", w=46):
    """A meeting as a Quick Look style page thumbnail: title bar, summary lines, waveform tag."""
    h = round(w * 1.26)
    ls = "".join(f'<rect x="7" y="{20+i*5.5}" width="{[30,26,31,22][i%4]}" height="2.2" rx="1.1" fill="#6d6965"/>' for i in range(lines))
    return (f'<svg width="{w}" height="{h}" viewBox="0 0 46 58">'
            f'<path d="M4 2.5h27l11 11V53a2.5 2.5 0 0 1-2.5 2.5h-35A2.5 2.5 0 0 1 2 53V5A2.5 2.5 0 0 1 4.5 2.5z" fill="#24201d" stroke="rgba(255,255,255,.22)"/>'
            f'<path d="M31 2.5v8.5a2.5 2.5 0 0 0 2.5 2.5H42" fill="#2e2a27" stroke="rgba(255,255,255,.22)"/>'
            f'<rect x="7" y="9" width="18" height="3" rx="1.5" fill="#d8d6d3"/><rect x="7" y="14" width="12" height="2.2" rx="1.1" fill="#8c8d8d"/>'
            f'{ls}'
            f'<g stroke="#b4b4b5" stroke-width="1.3" stroke-linecap="round"><path d="M8 45.5v3M10.5 44v6M13 45v4M15.5 46v2"/></g>'
            f'<text x="38" y="50" text-anchor="end" font-family="InterApp,Inter" font-size="6.5" font-weight="600" fill="#b4b4b5">{dur}</text>'
            f'</svg>')


def mini_folder(s=16):
    return folder_glyph(s)


# ---------------------------------------------------------------- data (placeholders)

FOLDERS = [
    # name, count, last, recorded, people, subfolders
    ("Dailies", 98, "Today 13:00", "31h 10m", 11, 4),
    ("Launch planning", 38, "Tue 15 Dec", "22h 47m", 9, 0),
    ("Random", 19, "Fri 11 Dec", "7h 32m", 14, 0),
    ("Design reviews", 12, "Wed 9 Dec", "6h 05m", 6, 0),
    ("Clients", 24, "Mon 7 Dec", "11h 20m", 12, 3),
    ("Hiring", 6, "Thu 26 Nov", "3h 10m", 5, 0),
    ("Beta program", 4, "Wed 18 Nov", "1h 10m", 8, 0),
]
UNFILED = ("Unfiled", 10, "Wed 16 Dec", "3h 12m", 7, 0)
TOTAL = sum(f[1] for f in FOLDERS) + UNFILED[1]

SUBS = {
    "Dailies": [("D. Core", 36, "Today 13:00", "11h 40m"), ("D. Funnel", 35, "Today 9:30", "10h 05m"),
                ("D. Craft", 25, "Wed 16 Dec", "8h 55m"), ("D. Metrics", 2, "Fri 4 Dec", "30m")],
    "Clients": [("Northwind", 9, "Mon 7 Dec", "4h 10m"), ("Halvik", 7, "Thu 3 Dec", "3h 25m"),
                ("Orvel", 3, "Tue 24 Nov", "1h 15m")],
}

MEET = {
    "Launch planning": [
        ("Roadmap review", "Tue 15 Dec", "15:02", "55m", 5),
        ("Priorities weekly", "Mon 14 Dec", "10:32", "48m", 6),
        ("Platform and product alignment", "Thu 10 Dec", "11:36", "27m", 4),
        ("Roadmap review", "Tue 8 Dec", "14:59", "1h 21m", 7),
        ("Pricing page findings", "Mon 7 Dec", "15:00", "16m", 3),
        ("Priorities weekly", "Mon 7 Dec", "13:45", "17m", 6),
        ("Q1 bets brainstorm", "Thu 3 Dec", "15:16", "44m", 5),
        ("Onboarding funnel deep dive", "Wed 2 Dec", "13:40", "36m", 4),
        ("Priorities weekly", "Mon 30 Nov", "13:45", "13m", 6),
        ("Retention metrics follow-up", "Mon 30 Nov", "11:04", "39m", 4),
        ("Priorities weekly", "Mon 23 Nov", "10:32", "10m", 6),
        ("Q4 review", "Thu 19 Nov", "13:45", "38m", 8),
        ("Feed ranking findings", "Tue 17 Nov", "15:30", "20m", 3),
        ("Pricing page findings", "Mon 16 Nov", "17:01", "49m", 4),
    ],
    "Clients": [
        ("Vantor budget review", "Mon 7 Dec", "8:53", "25m", 3),
        ("Brennix Labs onboarding", "Fri 4 Dec", "9:53", "35m", 4),
        ("Telodo roadmap sync", "Wed 25 Nov", "13:45", "40m", 5),
        ("Zorvane quarterly planning", "Thu 19 Nov", "9:53", "1h 02m", 6),
        ("Silparth renewal call", "Tue 10 Nov", "16:00", "28m", 2),
    ],
    "Halvik": [
        ("Halvik scope call", "Thu 3 Dec", "16:00", "42m", 3),
        ("Halvik launch standup", "Tue 1 Dec", "9:30", "20m", 5),
        ("Halvik design handoff", "Mon 30 Nov", "14:00", "35m", 4),
        ("Halvik pricing review", "Thu 26 Nov", "11:00", "31m", 3),
        ("Halvik kickoff", "Tue 24 Nov", "10:00", "50m", 6),
        ("Halvik analytics walkthrough", "Thu 19 Nov", "15:30", "27m", 2),
        ("Halvik intro call", "Mon 9 Nov", "13:00", "20m", 2),
    ],
    "D. Core": [
        ("Platform daily", "Today", "13:00", "20m", 6),
        ("Platform daily", "Wed 16 Dec", "13:00", "18m", 6),
        ("Platform daily", "Tue 15 Dec", "13:00", "22m", 5),
        ("Platform daily", "Mon 14 Dec", "13:00", "19m", 6),
        ("Platform daily", "Fri 11 Dec", "13:00", "15m", 4),
        ("Platform daily", "Thu 10 Dec", "13:00", "21m", 6),
        ("Platform daily", "Wed 9 Dec", "13:00", "17m", 6),
        ("Platform daily", "Tue 8 Dec", "13:00", "23m", 5),
    ],
}

MEETING_TITLES = {m[0] for v in MEET.values() for m in v}

RECENT = [
    ("Platform daily", "Dailies / D. Core", "Today 13:00", "20m"),
    ("Growth daily", "Dailies / D. Funnel", "Today 9:30", "14m"),
    ("Design crit: settings", "Dailies / D. Craft", "Wed 16 Dec", "31m"),
    ("Partner intro call", "Unfiled", "Wed 16 Dec", "22m"),
    ("Roadmap review", "Launch planning", "Tue 15 Dec", "55m"),
]

INITIALS = ["AV", "JM", "RK", "SL", "TB", "NP", "EW"]


def ava(n):
    shown = INITIALS[:min(n, 4)]
    extra = f'<span style="font-size:12px;color:var(--t3);margin-left:6px;align-self:center">+{n-4}</span>' if n > 4 else ""
    return '<div class="ava">' + "".join(f"<i>{x}</i>" for x in shown) + "</div>" + extra


# ---------------------------------------------------------------- chrome

def sidebar(active="Meetings", expanded=("Dailies",), narrow=False):
    def row(label, icon, count=None, cls="", extra="", tree=None):
        on = " on" if label == active else ""
        cnt = f"<em>{count}</em>" if count is not None else ""
        return f'<div class="si{on} {cls}">{extra}{icon}<span class="nm">{label}</span>{cnt}</div>'

    s = ['<div class="side">',
         '<div class="brand"><i class="dia"></i><b>Transcriber</b><span class="tg">' + ic("sidebar", 18) + '</span></div>',
         '<div class="si">' + ic("search") + '<span>Search</span><span class="kb kbd">⌘F</span></div>',
         '<div class="sh">Library</div>',
         row("Meetings", ic("meetings"), TOTAL)]
    for name, cnt, *_ , subs in FOLDERS:
        if subs:
            op = name in expanded
            disc = f'<span class="disc">{ic("chd" if op else "chr", 12, 1.6)}</span>'
            s.append(row(name, ic("folder"), cnt, "l1", disc))
            if op:
                for sn, sc, *_x in SUBS[name]:
                    s.append(row(sn, ic("folder"), sc, "l2"))
        else:
            s.append(row(name, ic("folder"), cnt, "l1"))
    s += [row("People", ic("people")), row("Dictionary", ic("book"), 35), row("Templates", ic("doc")),
          '<div class="sh">Capture</div>', row("Dictations", ic("wave"), 8),
          '<div class="sh">App</div>', row("Chat", ic("chat")), row("Settings", ic("gear")),
          "</div>"]
    return "".join(s)


def topbar(query="Search meetings and folders...", view="grid", sort="Last meeting", narrow=False):
    views = "".join(f'<span class="{"on" if v == view else ""}">{ic(v, 15)}</span>' for v in ("grid", "list", "columns"))
    date_folder = ('<div class="seg"><span>' + ic("doc", 14) + 'Date</span><span class="on">' + ic("folder", 14) + 'Folder</span></div>')
    sortb = f'<div class="btn">{ic("sort", 14)}{sort}{ic("chd", 12, 1.6)}</div>' if not narrow else f'<div class="btn">{ic("sort", 14)}{ic("chd", 12, 1.6)}</div>'
    return (f'<div class="top"><div class="q">{ic("search", 17)}<span>{query}</span></div>'
            f'<div class="seg ic">{views}</div>{sortb}<span class="vsep"></span>{date_folder}</div>')


def today_line(narrow=False):
    if narrow:
        return ('<div class="today"><b>Today</b><span>1 recorded</span><span class="dot"></span><span>next 13:20 Growth daily</span>'
                '<span class="r"><span class="kbd">⌘T</span></span></div>')
    return ('<div class="today"><b>Today</b><span>Thu 17 Dec</span><span class="dot"></span><span>1 recorded, 3 coming up</span>'
            '<span class="dot"></span><span>Next 13:20 Growth daily</span>'
            '<span class="r"><span class="kbd">⌘T</span>join next<span class="kbd">⌥⌘T</span>show today</span></div>')


def actbar(left, hints):
    h = []
    for i, (lab, key, white) in enumerate(hints):
        if i:
            h.append('<span class="bar"></span>')
        h.append(f'<span class="h{" w" if white else ""}">{lab}<span class="kbd">{key}</span></span>')
    return f'<div class="act">{left}<span class="sp"></span>{"".join(h)}</div>'


def page(body, w=1225, h=800, title="Mockup"):
    css = CSS.replace("FONT/", FONT_SCREEN)
    return (f'<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width={w}">'
            f'<title>{title}</title><style>{css}</style></head>'
            f'<body style="width:{w}px;height:{h}px">{body}</body></html>')


def win(side, main):
    return f'<div class="win">{side}<div class="main">{main}</div></div>'


# ---------------------------------------------------------------- shared panes

def meeting_detail(title="Roadmap review", folder="Launch planning", date="15 Dec 2026 at 15:02, 55 min", people="5 people"):
    return (f'<div class="detail"><div style="display:flex;gap:10px"><div style="flex:1"><h4>{title}</h4>'
            f'<div class="st">Completed</div></div><span style="color:var(--t2);margin-top:2px">{ic("copy", 17)}</span></div>'
            f'<div class="kv"><span>Date</span><div>{date}</div><span>People</span><div>{people}</div>'
            f'<span>Folder</span><div>{folder}</div><span>Template</span><div>Meeting</div></div>'
            f'<div class="lab">Notes</div><h5>Summary</h5>'
            f'<p>The team ranked the next quarter\u2019s bets and agreed to test the new onboarding path with a small group first.</p>'
            f'<h5>Decisions</h5><ul><li>Ship the onboarding test to the first cohort.</li><li>Keep the old pricing page until the test ends.</li></ul>'
            f'<h5>Action items</h5>'
            f'<div class="mini" style="font-size:14px;gap:9px"><span style="width:13px;height:13px;border:1.4px solid var(--t2);border-radius:3px"></span>RK drafts the test plan.</div>'
            f'<div class="mini" style="font-size:14px;gap:9px"><span style="width:13px;height:13px;border:1.4px solid var(--t2);border-radius:3px"></span>SL books the review for next week.</div></div>')


def folder_detail(f, subs=None, recent=None):
    name, cnt, last, rec, ppl, nsub = f
    rows = "".join(f'<div class="mini">{ic("wave", 14)}<span class="nm">{t}</span><span class="m">{d}</span></div>'
                   for t, d in (recent or []))
    sub = f'<span>Subfolders</span><div>{nsub}</div>' if nsub else ""
    return (f'<div class="detail"><div class="dhead">{folder_glyph(44)}<div><h4>{name}</h4><div class="st" style="margin:2px 0 0">Folder, {cnt} meetings</div></div></div>'
            f'<div class="kv"><span>Last meeting</span><div>{last}</div><span>Recorded</span><div>{rec}</div>'
            f'{sub}<span>People</span><div style="display:flex;align-items:center">{ava(ppl)}</div></div>'
            f'<div class="lab">Newest in this folder</div>{rows}</div>')


# ---------------------------------------------------------------- direction A: Finder icon view

def a_tile(f, on=False, hov=False, size=72):
    name, cnt = f[0], f[1]
    kind = "tray" if name == "Unfiled" else "plain"
    cls = "tile" + (" on" if on else "") + (" hov" if hov else "")
    return (f'<div class="{cls}"><div class="ib">{folder_glyph(size, kind)}</div>'
            f'<div class="nm">{name}</div><div class="inf">{cnt} meetings</div></div>')


def a_meet_tile(m, on=False):
    t, d, tm, dur, p = m
    dur_s = dur.replace(" ", "")
    cls = "tile" + (" on" if on else "")
    return (f'<div class="{cls}"><div class="ib">{doc_thumb(3, dur_s, 52)}</div>'
            f'<div class="nm">{t}</div><div class="inf">{d}</div></div>')


def pathbar(parts, right="", open_idx=None):
    out = []
    for i, p in enumerate(parts):
        if i:
            out.append(f'<span class="sep">{ic("chr", 10, 1.8)}</span>')
        cls = "cur" if i == len(parts) - 1 else ""
        if open_idx == i:
            cls += " open"
        if p == "Meetings":
            glyph = ic("meetings", 13)
        elif i == len(parts) - 1 and p in MEETING_TITLES:
            glyph = ic("wave", 13)
        else:
            glyph = folder_glyph(15)
        out.append(f'<span class="{cls}">{glyph}{p}</span>')
    r = f'<span class="r">{right}</span>' if right else ""
    return f'<div class="pathbar">{"".join(out)}{r}</div>'


def loc_title(title, meta, back=False, fwd=False, glyph="folder"):
    g = folder_glyph(20) if glyph == "folder" else ic("meetings", 17)
    return (f'<div class="loc"><div class="nav"><i class="{"" if back else "off"}">{ic("chl", 15, 1.7)}</i>'
            f'<i class="{"" if fwd else "off"}">{ic("chr", 15, 1.7)}</i></div>'
            f'<div class="title">{g}{title}</div><span class="meta">{meta}</span></div>')


def dir_a():
    shots = {}
    folders = FOLDERS + [UNFILED]
    # 1 landing
    grid = "".join(a_tile(f, on=(f[0] == "Launch planning")) for f in folders)
    main = (topbar() + loc_title("Meetings", f"{len(folders)} folders, {TOTAL} meetings", glyph="m") + today_line()
            + '<div class="body"><div class="pane-c"><div class="scroll"><div class="igrid">' + grid + '</div></div>'
            + pathbar(["Meetings", "Launch planning"], "8 folders, 1 selected") + '</div>'
            + folder_detail(FOLDERS[1], recent=[("Roadmap review", "Tue 15 Dec"), ("Priorities weekly", "Mon 14 Dec"), ("Platform and product alignment", "Thu 10 Dec")])
            + '</div>' + actbar('<b>Launch planning</b><span>38 meetings</span>',
                                [("Open", "↵", True), ("Enclosing folder", "⌘↑", False), ("View", "⌃⌘1", False), ("Actions", "⌘K", False)]))
    shots["1-landing"] = ("Folder mode landing: every folder closed, icon view", win(sidebar(), main))

    # 2 inside a folder with subfolders and meetings
    clients = FOLDERS[4]
    subs = "".join(a_tile((n, c)) for n, c, *_ in SUBS["Clients"])
    meets = "".join(a_meet_tile(m, on=(i == 1)) for i, m in enumerate(MEET["Clients"]))
    main = (topbar("Search Clients...") + loc_title("Clients", "3 folders, 5 meetings, 24 in all", back=True)
            + '<div class="body"><div class="pane-c"><div class="scroll">'
            + '<div class="grp"><b>Folders</b><span>3</span><span class="rule"></span></div><div class="igrid" style="margin-bottom:10px">' + subs + '</div>'
            + '<div class="grp"><b>Meetings</b><span>5</span><span class="rule"></span><span>Sorted by last meeting</span></div><div class="igrid">' + meets + '</div>'
            + '</div>' + pathbar(["Meetings", "Clients", "Brennix Labs onboarding"], "5 meetings, 3 folders") + '</div>'
            + meeting_detail("Brennix Labs onboarding", "Clients", "4 Dec 2026 at 9:53, 35 min", "4 people") + '</div>'
            + actbar('<b>Brennix Labs onboarding</b>', [("Open meeting", "↵", True), ("Enclosing folder", "⌘↑", False), ("Back", "⌘[", False), ("Actions", "⌘K", False)]))
    shots["2-inside"] = ("Inside Clients: subfolders first, meetings as note thumbnails", win(sidebar("Clients", ("Clients",)), main))

    # 3 sidebar click arrival: Halvik, path bar menu open to reach siblings
    meets = "".join(a_meet_tile(m) for m in MEET["Halvik"])
    pop = ('<div class="pop" style="left:70px;bottom:28px">'
           '<div class="hd">Clients</div>'
           f'<div class="it"><span class="ck"></span>{folder_glyph(16)}Northwind<em>9</em></div>'
           f'<div class="it on"><span class="ck">{ic("check", 12, 2)}</span>{folder_glyph(16)}Halvik<em>7</em></div>'
           f'<div class="it"><span class="ck"></span>{folder_glyph(16)}Orvel<em>3</em></div>'
           '<div class="sepl"></div><div class="hd">Meetings</div>'
           + "".join(f'<div class="it"><span class="ck"></span>{folder_glyph(16, "tray" if f[0]=="Unfiled" else "plain")}{f[0]}<em>{f[1]}</em></div>' for f in folders if f[0] != "Clients")
           + '</div>')
    main = (topbar("Search Halvik...") + loc_title("Halvik", "7 meetings, 3h 25m", back=True)
            + '<div class="body"><div class="pane-c"><div class="scroll">'
            + '<div class="grp"><b>Meetings</b><span>7</span><span class="rule"></span><span>Sorted by last meeting</span></div><div class="igrid">' + meets + '</div>'
            + '</div>' + pathbar(["Meetings", "Clients", "Halvik"], "Click any part of the path for its folders", open_idx=1) + pop
            + '</div>'
            + folder_detail(("Halvik", 7, "Thu 3 Dec", "3h 25m", 6, 0), recent=[("Halvik scope call", "Thu 3 Dec"), ("Halvik launch standup", "Tue 1 Dec"), ("Halvik design handoff", "Mon 30 Nov")])
            + '</div>' + actbar('<b>Halvik</b><span>7 meetings</span>', [("Open", "↵", True), ("Enclosing folder", "⌘↑", False), ("Back", "⌘[", False), ("Actions", "⌘K", False)]))
    shots["3-sidebar-arrival"] = ("Sidebar click on Halvik: the browser navigates there, the path bar reaches every other folder", win(sidebar("Halvik", ("Clients",)), main))

    # 4 list view with sort headers (Finder list view, folders collapsed with disclosure)
    rows = []
    for f in folders:
        name, cnt, last, rec, ppl, nsub = f
        disc = ic("chr", 11, 1.8) if nsub else ""
        on = " on key" if name == "Launch planning" else ""
        g = folder_glyph(18, "tray" if name == "Unfiled" else "plain")
        rows.append(f'<div class="tr{on}"><span class="n f"><span class="tw">{disc}</span>{g}<span class="x">{name}</span></span>'
                    f'<span class="c c-date">{last}</span><span class="c c-cnt">{cnt}</span><span class="c c-len">{rec}</span><span class="c c-ppl">{ppl}</span></div>')
    head = (f'<div class="th"><span style="flex:1;padding-left:24px">Name</span><span class="c-date on">Last meeting{ic("chd", 10, 2)}</span>'
            f'<span class="c-cnt">Meetings</span><span class="c-len">Recorded</span><span class="c-ppl">People</span></div>')
    main = (topbar(view="list") + loc_title("Meetings", f"{len(folders)} folders, {TOTAL} meetings", glyph="m") + today_line()
            + '<div class="body"><div class="pane-c"><div class="scroll">' + head + "".join(rows) + '</div>'
            + pathbar(["Meetings", "Launch planning"]) + '</div>'
            + folder_detail(FOLDERS[1], recent=[("Roadmap review", "Tue 15 Dec"), ("Priorities weekly", "Mon 14 Dec"), ("Platform and product alignment", "Thu 10 Dec")])
            + '</div>' + actbar('<b>Launch planning</b><span>38 meetings</span>', [("Expand", "→", True), ("Sort", "click a header", False), ("View", "⌃⌘2", False), ("Actions", "⌘K", False)]))
    shots["4-list"] = ("List view: Finder list with disclosure triangles, every header sorts", win(sidebar(), main))

    # 5 column view
    c1 = "".join(f'<div class="ci{" on" if f[0]=="Clients" else ""}">{folder_glyph(16, "tray" if f[0]=="Unfiled" else "plain")}<span class="x">{f[0]}</span><span class="m">{f[1]}</span><span class="chev">{ic("chr", 11, 1.8)}</span></div>' for f in folders)
    c2 = "".join(f'<div class="ci">{folder_glyph(16)}<span class="x">{n}</span><span class="m">{c}</span><span class="chev">{ic("chr", 11, 1.8)}</span></div>' for n, c, *_ in SUBS["Clients"])
    c2 += '<div class="colsep"></div>' + "".join(f'<div class="ci{" key" if i==1 else ""}">{ic("wave", 14, 1.4, "w")}<span class="x">{m[0]}</span><span class="m">{m[1].split(" ",1)[1]}</span><span class="m" style="width:44px;text-align:right">{m[3]}</span></div>' for i, m in enumerate(MEET["Clients"]))
    main = (topbar(view="columns") + loc_title("Clients", "3 folders, 5 meetings", back=True)
            + '<div class="body"><div class="pane-c"><div class="cols">'
            + f'<div class="col" style="width:206px"><div class="colhead">Meetings</div>{c1}</div>'
            + f'<div class="col" style="width:330px;border-right:none"><div class="colhead">Clients</div>{c2}</div>'
            + '</div>' + pathbar(["Meetings", "Clients", "Brennix Labs onboarding"]) + '</div>'
            + meeting_detail("Brennix Labs onboarding", "Clients", "4 Dec 2026 at 9:53, 35 min", "4 people") + '</div>'
            + actbar('<b>Brennix Labs onboarding</b>', [("Open meeting", "↵", True), ("Previous column", "←", False), ("View", "⌃⌘3", False), ("Actions", "⌘K", False)]))
    shots["5-columns"] = ("Column view: the operator\u2019s Finder reference, with the meeting as the preview column", win(sidebar("Clients", ("Clients",)), main))

    # 6 narrow
    grid = "".join(a_tile(f, on=(f[0] == "Launch planning")) for f in folders)
    main = (topbar("Search meetings...", narrow=True) + loc_title("Meetings", f"{TOTAL} meetings", glyph="m") + today_line(True)
            + '<div class="body"><div class="pane-c"><div class="scroll"><div class="igrid">' + grid + '</div></div>'
            + pathbar(["Meetings", "Launch planning"]) + '</div></div>'
            + actbar('<b>Launch planning</b>', [("Open", "↵", True), ("Up", "⌘↑", False), ("Actions", "⌘K", False)]))
    shots["6-narrow"] = ("Narrow window, 860 by 760: the preview pane drops, the grid reflows", win(sidebar(), main))
    return shots


# ---------------------------------------------------------------- direction B: library grid, then columns

def b_tile(f, on=False):
    name, cnt, last = f[0], f[1], f[2]
    kind = "tray" if name == "Unfiled" else "plain"
    return (f'<div class="rt{" on" if on else ""}">{folder_glyph(44, kind)}<div class="tx"><div class="nm">{name}</div>'
            f'<div class="inf"><b>{cnt}</b> meetings, {last}</div></div></div>')


def crumb_loc(parts, back=True, meta=""):
    out = []
    for i, p in enumerate(parts):
        if i:
            out.append(f'<span class="sep">{ic("chr", 11, 1.8)}</span>')
        g = ic("meetings", 14) if p == "Meetings" else folder_glyph(16)
        out.append(f'<span class="{"cur" if i == len(parts)-1 else ""}">{g}{p}</span>')
    return (f'<div class="loc"><div class="nav"><i class="{"" if back else "off"}">{ic("chl", 15, 1.7)}</i><i class="off">{ic("chr", 15, 1.7)}</i></div>'
            f'<div class="crumb">{"".join(out)}</div><span class="meta">{meta}</span></div>')


def recent_rows(n=5, on=None):
    out = []
    for i, (t, f, d, l) in enumerate(RECENT[:n]):
        out.append(f'<div class="row{" on" if on == i else ""}">{ic("wave", 15)}<span class="tt">{t}</span>'
                   f'<span class="m"><span style="color:var(--t3)">{folder_glyph(14)}</span><span>{f}</span></span>'
                   f'<span class="m"><span class="d">{d}</span><span class="l">{l}</span></span></div>')
    return "".join(out)


def dir_b():
    shots = {}
    folders = FOLDERS + [UNFILED]
    # 1 landing
    grid = "".join(b_tile(f, on=(f[0] == "Launch planning")) for f in folders)
    main = (topbar() + crumb_loc(["Meetings"], back=False, meta=f"{len(folders)} folders, {TOTAL} meetings") + today_line()
            + '<div class="body"><div class="pane-c"><div class="scroll">'
            + '<div class="grp"><b>Folders</b><span>8</span><span class="rule"></span><span>Last meeting first</span></div>'
            + '<div class="rgrid" style="margin-bottom:18px">' + grid + '</div>'
            + '<div class="grp"><b>Recent</b><span>across all folders</span><span class="rule"></span><span>Show all</span><span class="kbd">⌘0</span></div>'
            + recent_rows() + '</div></div></div>'
            + actbar('<b>Launch planning</b><span>38 meetings</span>', [("Open in columns", "↵", True), ("View", "⌃⌘1", False), ("Actions", "⌘K", False)]))
    shots["1-landing"] = ("Folder mode landing: a closed folder grid with labels at the right, recent meetings below", win(sidebar(), main))

    def col_folders(sel, w=200, key=False):
        items = "".join(f'<div class="ci{(" key" if key else " on") if f[0]==sel else ""}">{folder_glyph(16, "tray" if f[0]=="Unfiled" else "plain")}<span class="x">{f[0]}</span><span class="m">{f[1]}</span><span class="chev">{ic("chr", 11, 1.8)}</span></div>' for f in folders)
        return f'<div class="col" style="width:{w}px"><div class="colhead">Meetings</div>{items}</div>'

    # 2 inside: open Clients from the grid lands in columns, siblings stay in column 1
    c2 = "".join(f'<div class="ci">{folder_glyph(16)}<span class="x">{n}</span><span class="m">{c}</span><span class="chev">{ic("chr", 11, 1.8)}</span></div>' for n, c, *_ in SUBS["Clients"])
    c2 += '<div class="colsep"></div>' + "".join(f'<div class="ci{" key" if i==0 else ""}">{ic("wave", 14, 1.4, "w")}<span class="x">{m[0]}</span><span class="m">{m[1].split(" ",1)[1]}</span><span class="m" style="width:44px;text-align:right">{m[3]}</span></div>' for i, m in enumerate(MEET["Clients"]))
    main = (topbar("Search Clients...", view="columns") + crumb_loc(["Meetings", "Clients"], meta="3 folders, 5 meetings")
            + '<div class="body"><div class="cols">' + col_folders("Clients", 210)
            + f'<div class="col" style="width:300px;border-right:none"><div class="colhead">Clients</div>{c2}</div></div>'
            + meeting_detail("Vantor budget review", "Clients", "7 Dec 2026 at 8:53, 25 min", "3 people") + '</div>'
            + actbar('<b>Vantor budget review</b>', [("Open meeting", "↵", True), ("Back to grid", "⌃⌘1", False), ("Previous column", "←", False), ("Actions", "⌘K", False)]))
    shots["2-inside"] = ("Inside Clients: opening a folder switches to columns, every other folder stays in column one", win(sidebar("Clients", ("Clients",)), main))

    # 3 sidebar arrival on Halvik: two levels of siblings visible, folder summary in the last column
    c2 = "".join(f'<div class="ci{" on" if n=="Halvik" else ""}">{folder_glyph(16)}<span class="x">{n}</span><span class="m">{c}</span><span class="chev">{ic("chr", 11, 1.8)}</span></div>' for n, c, *_ in SUBS["Clients"])
    c2 += '<div class="colsep"></div>' + "".join(f'<div class="ci">{ic("wave", 14, 1.4, "w")}<span class="x">{m[0]}</span></div>' for m in MEET["Clients"])
    c3 = "".join(f'<div class="ci">{ic("wave", 14, 1.4, "w")}<span class="x">{m[0]}</span><span class="m">{m[1].split(" ",1)[1]}</span></div>' for m in MEET["Halvik"])
    main = (topbar("Search Halvik...", view="columns") + crumb_loc(["Meetings", "Clients", "Halvik"], meta="7 meetings, 3h 25m")
            + '<div class="body"><div class="cols">' + col_folders("Clients", 186)
            + f'<div class="col" style="width:186px"><div class="colhead">Clients</div>{c2}</div>'
            + f'<div class="col" style="width:326px;border-right:none"><div class="colhead">Halvik</div>{c3}</div></div>'
            + folder_detail(("Halvik", 7, "Thu 3 Dec", "3h 25m", 6, 0), recent=[("Halvik scope call", "Thu 3 Dec"), ("Halvik launch standup", "Tue 1 Dec"), ("Halvik design handoff", "Mon 30 Nov")])
            + '</div>' + actbar('<b>Halvik</b><span>7 meetings</span>', [("Open first meeting", "→", True), ("Enclosing folder", "⌘↑", False), ("Back", "⌘[", False), ("Actions", "⌘K", False)]))
    shots["3-sidebar-arrival"] = ("Sidebar click on Halvik: columns open at it, its siblings and every top folder stay on screen", win(sidebar("Halvik", ("Clients",)), main))

    # 4 list view inside Launch planning with sort headers
    rows = []
    for i, m in enumerate(MEET["Launch planning"][:13]):
        t, d, tm, dur, p = m
        on = " on key" if i == 0 else ""
        rows.append(f'<div class="tr{on}" style="height:32px"><span class="n"><span class="tw" style="color:var(--t2)">{ic("wave", 14)}</span><span class="x" style="font-weight:500">{t}</span></span>'
                    f'<span class="c c-date">{d}, {tm}</span><span class="c c-len">{dur}</span><span class="c c-ppl">{p}</span></div>')
    head = (f'<div class="th"><span style="flex:1;padding-left:24px">Name</span><span class="c-date on">Date{ic("chd", 10, 2)}</span>'
            f'<span class="c-len">Length</span><span class="c-ppl">People</span></div>')
    main = (topbar("Search Launch planning...", view="list", sort="Date") + crumb_loc(["Meetings", "Launch planning"], meta="38 meetings, 22h 47m")
            + '<div class="body"><div class="pane-c"><div class="scroll">' + head + "".join(rows) + '</div></div>'
            + meeting_detail() + '</div>'
            + actbar('<b>Roadmap review</b>', [("Open meeting", "↵", True), ("Sort by column", "click header", False), ("View", "⌃⌘2", False), ("Actions", "⌘K", False)]))
    shots["4-list"] = ("List view inside Launch planning: a sortable table, date descending", win(sidebar("Launch planning"), main))

    # 5 column view, three levels deep
    c2 = "".join(f'<div class="ci{" on" if n=="D. Core" else ""}">{folder_glyph(16)}<span class="x">{n}</span><span class="m">{c}</span><span class="chev">{ic("chr", 11, 1.8)}</span></div>' for n, c, *_ in SUBS["Dailies"])
    c3 = "".join(f'<div class="ci{" key" if i==0 else ""}">{ic("wave", 14, 1.4, "w")}<span class="x">{m[1]}</span><span class="m">{m[3]}</span></div>' for i, m in enumerate(MEET["D. Core"]))
    main = (topbar("Search D. Core...", view="columns") + crumb_loc(["Meetings", "Dailies", "D. Core"], meta="36 meetings")
            + '<div class="body"><div class="cols">' + col_folders("Dailies", 186)
            + f'<div class="col" style="width:176px"><div class="colhead">Dailies</div>{c2}</div>'
            + f'<div class="col" style="width:186px;border-right:none"><div class="colhead">D. Core, by date</div>{c3}</div></div>'
            + meeting_detail("Platform daily", "Dailies / D. Core", "17 Dec 2026 at 13:00, 20 min", "6 people") + '</div>'
            + actbar('<b>Platform daily</b><span>Today 13:00</span>', [("Open meeting", "↵", True), ("Previous column", "←", False), ("View", "⌃⌘3", False), ("Actions", "⌘K", False)]))
    shots["5-columns"] = ("Column view three levels deep: a recurring series reads as dates, not repeated titles", win(sidebar("D. Core", ("Dailies",)), main))

    # 6 narrow
    grid = "".join(b_tile(f, on=(f[0] == "Launch planning")) for f in folders)
    main = (topbar("Search meetings...", narrow=True) + crumb_loc(["Meetings"], back=False, meta=f"{TOTAL} meetings") + today_line(True)
            + '<div class="body"><div class="pane-c"><div class="scroll">'
            + '<div class="grp"><b>Folders</b><span>8</span><span class="rule"></span></div>'
            + '<div class="rgrid" style="grid-template-columns:repeat(2,minmax(0,1fr));margin-bottom:14px">' + grid + '</div>'
            + '<div class="grp"><b>Recent</b><span class="rule"></span></div>' + recent_rows(3).replace('<span class="m"><span style="color:var(--t3)">', '<span class="m" style="display:none"><span>')
            + '</div></div></div>'
            + actbar('<b>Launch planning</b>', [("Open", "↵", True), ("Actions", "⌘K", False)]))
    shots["6-narrow"] = ("Narrow window: two columns of folders, recent meetings keep their titles", win(sidebar(), main))
    return shots


# ---------------------------------------------------------------- direction C: inline open grid

def c_tile(f, on=False, opened=False):
    name, cnt, last = f[0], f[1], f[2]
    kind = "tray" if name == "Unfiled" else "papers"
    when = "Today" if last.startswith("Today") else last
    cls = "tile" + (" on" if on or opened else "")
    return (f'<div class="{cls}"><div class="ib">{folder_glyph(72, kind, open_=opened)}</div>'
            f'<div class="nm">{name}</div><div class="inf">{cnt} \u00b7 {when}</div></div>')


def c_drawer(title, meta, nx, subs=None, meets=None, sel=None, more=None, cols=True):
    s = f'<div class="drawer" style="--nx:{nx}px"><div class="dh">{folder_glyph(18)}<b>{title}</b><span class="m">{meta}</span>'
    s += f'<span class="r">Open as folder<span class="kbd">⌘↓</span><span style="color:var(--t3)">{ic("expand", 14)}</span></span></div>'
    if subs:
        s += '<div class="subs">' + "".join(f'<span class="chipf">{folder_glyph(16)}{n}<em>{c}</em></span>' for n, c, *_ in subs) + '</div>'
    if meets:
        if cols:
            s += (f'<div class="th" style="margin:0 0 2px"><span style="flex:1;padding-left:24px">Name</span><span class="c-date on">Date{ic("chd", 10, 2)}</span>'
                  f'<span class="c-len">Length</span><span class="c-ppl">People</span></div>')
        for i, m in enumerate(meets):
            on = " on key" if sel == i else ""
            s += (f'<div class="tr{on}"><span class="n"><span class="tw" style="color:var(--t2)">{ic("wave", 14)}</span><span class="x" style="font-weight:500">{m[0]}</span></span>'
                  f'<span class="c c-date">{m[1]}, {m[2]}</span><span class="c c-len">{m[3]}</span><span class="c c-ppl">{m[4]}</span></div>')
    if more:
        s += f'<div class="more">{more}</div>'
    return s + '</div>'


def dir_c():
    shots = {}
    folders = FOLDERS + [UNFILED]
    # 1 landing
    grid = "".join(c_tile(f, on=(f[0] == "Launch planning")) for f in folders)
    main = (topbar() + crumb_loc(["Meetings"], back=False, meta=f"{len(folders)} folders, {TOTAL} meetings") + today_line()
            + '<div class="body"><div class="pane-c"><div class="scroll"><div class="igrid">' + grid + '</div></div></div>'
            + folder_detail(FOLDERS[1], recent=[("Roadmap review", "Tue 15 Dec"), ("Priorities weekly", "Mon 14 Dec"), ("Platform and product alignment", "Thu 10 Dec")])
            + '</div>' + actbar('<b>Launch planning</b><span>38 meetings</span>', [("Peek inside", "Space", True), ("Open as folder", "⌘↓", False), ("View", "⌃⌘1", False), ("Actions", "⌘K", False)]))
    shots["1-landing"] = ("Folder mode landing: closed folders that show they hold meetings", win(sidebar(), main))

    # 2 inside: Clients opened in place, the grid stays around it
    row1 = folders[:5]
    row2 = folders[5:]
    g = "".join(c_tile(f, opened=(f[0] == "Clients")) for f in row1)
    dr = c_drawer("Clients", "3 folders, 5 meetings", 4*122+61, subs=SUBS["Clients"], meets=MEET["Clients"], sel=1)
    g += dr + "".join(c_tile(f) for f in row2)
    main = (topbar() + crumb_loc(["Meetings"], back=False, meta=f"{len(folders)} folders, {TOTAL} meetings")
            + '<div class="body"><div class="pane-c"><div class="scroll"><div class="igrid">' + g + '</div></div></div>'
            + meeting_detail("Brennix Labs onboarding", "Clients", "4 Dec 2026 at 9:53, 35 min", "4 people") + '</div>'
            + actbar('<b>Brennix Labs onboarding</b>', [("Open meeting", "↵", True), ("Close folder", "Space", False), ("Open as folder", "⌘↓", False), ("Actions", "⌘K", False)]))
    shots["2-inside"] = ("Inside Clients without leaving the grid: subfolders as chips, meetings as a sortable list", win(sidebar(), main))

    # 3 sidebar arrival: Launch planning opens in place, scrolled into view, other folders above and below
    g = "".join(c_tile(f, opened=(f[0] == "Launch planning")) for f in row1)
    dr = c_drawer("Launch planning", "38 meetings, 22h 47m", 122+61, meets=MEET["Launch planning"][:7], sel=0,
                  more=f'{ic("chd", 12, 1.6)}31 more meetings in this folder<span style="margin-left:auto">Open as folder</span><span class="kbd">⌘↓</span>')
    g += dr + "".join(c_tile(f) for f in row2)
    main = (topbar("Search Launch planning...") + crumb_loc(["Meetings", "Launch planning"], meta="38 meetings")
            + '<div class="body"><div class="pane-c"><div class="scroll"><div class="igrid">' + g + '</div></div></div>'
            + meeting_detail() + '</div>'
            + actbar('<b>Roadmap review</b>', [("Open meeting", "↵", True), ("Next folder", "⌥⌘↓", False), ("Close folder", "Space", False), ("Actions", "⌘K", False)]))
    shots["3-sidebar-arrival"] = ("Sidebar click on Launch planning: it opens in place, every other folder stays above and below", win(sidebar("Launch planning"), main))

    # 4 list view: outline with one folder expanded, folders on top
    rows = []
    for f in folders:
        name, cnt, last, rec, ppl, nsub = f
        exp = name == "Clients"
        disc = ic("chd" if exp else "chr", 11, 1.8)
        g = folder_glyph(18, "tray" if name == "Unfiled" else "plain")
        rows.append(f'<div class="tr"><span class="n f"><span class="tw">{disc}</span>{g}<span class="x">{name}</span></span>'
                    f'<span class="c c-date">{last}</span><span class="c c-cnt">{cnt}</span><span class="c c-len">{rec}</span><span class="c c-ppl">{ppl}</span></div>')
        if exp:
            for n, c, l, r in SUBS["Clients"]:
                rows.append(f'<div class="tr"><span class="n f" style="padding-left:22px"><span class="tw">{ic("chr", 11, 1.8)}</span>{folder_glyph(18)}<span class="x">{n}</span></span>'
                            f'<span class="c c-date">{l}</span><span class="c c-cnt">{c}</span><span class="c c-len">{r}</span><span class="c c-ppl"></span></div>')
            for i, m in enumerate(MEET["Clients"][:4]):
                on = " on key" if i == 1 else ""
                rows.append(f'<div class="tr{on}"><span class="n" style="padding-left:22px"><span class="tw"></span><span style="color:var(--t2)">{ic("wave", 14)}</span><span class="x">{m[0]}</span></span>'
                            f'<span class="c c-date">{m[1]}</span><span class="c c-cnt c3"></span><span class="c c-len">{m[3]}</span><span class="c c-ppl">{m[4]}</span></div>')
            rows.append('<div class="tr"><span class="n" style="padding-left:46px;color:var(--t3);font-size:12.5px">1 more meeting</span></div>')
    head = (f'<div class="th"><span style="flex:1;padding-left:24px">Name</span><span class="c-date on">Last meeting{ic("chd", 10, 2)}</span>'
            f'<span class="c-cnt">Meetings</span><span class="c-len">Recorded</span><span class="c-ppl">People</span></div>')
    main = (topbar(view="list") + crumb_loc(["Meetings"], back=False, meta=f"{len(folders)} folders, {TOTAL} meetings")
            + '<div class="body"><div class="pane-c"><div class="scroll">' + head + "".join(rows) + '</div></div>'
            + meeting_detail("Brennix Labs onboarding", "Clients", "4 Dec 2026 at 9:53, 35 min", "4 people") + '</div>'
            + actbar('<b>Brennix Labs onboarding</b>', [("Open meeting", "↵", True), ("Collapse", "←", False), ("View", "⌃⌘2", False), ("Actions", "⌘K", False)]))
    shots["4-list"] = ("List view: the same in-place opening as an outline, folders kept on top", win(sidebar(), main))

    # 5 column view
    c1 = "".join(f'<div class="ci{" on" if f[0]=="Launch planning" else ""}">{folder_glyph(16, "tray" if f[0]=="Unfiled" else "plain")}<span class="x">{f[0]}</span><span class="m">{f[1]}</span><span class="chev">{ic("chr", 11, 1.8)}</span></div>' for f in folders)
    c2 = "".join(f'<div class="ci{" key" if i==0 else ""}">{ic("wave", 14, 1.4, "w")}<span class="x">{m[0]}</span><span class="m">{m[1].split(" ",1)[1]}</span><span class="m" style="width:46px;text-align:right">{m[3]}</span></div>' for i, m in enumerate(MEET["Launch planning"]))
    main = (topbar("Search Launch planning...", view="columns") + crumb_loc(["Meetings", "Launch planning"], meta="38 meetings")
            + '<div class="body"><div class="cols">'
            + f'<div class="col" style="width:206px"><div class="colhead">Meetings</div>{c1}</div>'
            + f'<div class="col" style="width:332px;border-right:none"><div class="colhead">Launch planning</div>{c2}</div></div>'
            + meeting_detail() + '</div>'
            + actbar('<b>Roadmap review</b>', [("Open meeting", "↵", True), ("Previous column", "←", False), ("View", "⌃⌘3", False), ("Actions", "⌘K", False)]))
    shots["5-columns"] = ("Column view, the same as the other directions", win(sidebar("Launch planning"), main))

    # 6 narrow: four per row, drawer spans the width
    g = "".join(c_tile(f, opened=(f[0] == "Launch planning")) for f in folders[:5])
    dr = c_drawer("Launch planning", "38 meetings", 122+61, meets=MEET["Launch planning"][:5], sel=0, cols=False,
                  more=f'{ic("chd", 12, 1.6)}33 more<span style="margin-left:auto">Open as folder</span><span class="kbd">⌘↓</span>')
    g += dr + "".join(c_tile(f) for f in folders[5:])
    main = (topbar("Search meetings...", narrow=True) + crumb_loc(["Meetings", "Launch planning"], meta="")
            + '<div class="body"><div class="pane-c"><div class="scroll"><div class="igrid">' + g + '</div></div></div></div>'
            + actbar('<b>Roadmap review</b>', [("Open", "↵", True), ("Close", "Space", False), ("Actions", "⌘K", False)]))
    shots["6-narrow"] = ("Narrow window: five per row, the open folder spans the width", win(sidebar("Launch planning"), main))
    return shots


# ---------------------------------------------------------------- pages

DIRS = [
    ("a-finder", "A. Finder translation", dir_a,
     "A faithful Finder translation: Graphite folder icons in icon view, a toolbar view switch, Finder\u2019s path bar at the foot of the window body, and a preview pane that shows the selected folder or meeting. A sidebar click navigates the browser. Every path-bar segment is a menu of that level\u2019s folders, so the others are one click away."),
    ("b-library-columns", "B. Library grid, then columns", dir_b,
     "The meeting-app library pattern from Granola, Langdock and Adobe Express on top of Finder\u2019s columns. The landing is a calm grid of folders with labels at the right and the five newest meetings below. Opening any folder, from the grid or the sidebar, switches to column view, so every top-level folder stays visible in column one."),
    ("c-open-in-place", "C. Open in place", dir_c,
     "Folders that open where they sit. The landing grid uses folder icons with pages peeking out. Space or a click opens a folder as a panel inside the grid, with its subfolders as chips and its meetings as a sortable list, and the rest of the grid stays above and below it. Command-Down still drills in for a full page."),
]


def main():
    index_cards = []
    for slug, name, fn, desc in DIRS:
        d = os.path.join(OUT, slug)
        os.makedirs(d, exist_ok=True)
        shots = fn()
        figs = []
        for key, (cap, html) in shots.items():
            w, h = (860, 760) if key.startswith("6") else (1225, 800)
            with open(os.path.join(d, key + ".html"), "w") as fh:
                fh.write(page(html, w, h, f"{name}, {key}"))
            figs.append((key, cap, w))
        with open(os.path.join(d, "screens.txt"), "w") as fh:
            fh.write("\n".join(f"{k} {w}" for k, _, w in figs) + "\n")
        dir_page(d, name, desc, figs)
        index_cards.append((slug, name, desc))
    index_page(index_cards)
    print("ok")


PAGE_CSS = r"""
@font-face{font-family:InterApp;src:url('FONT/Inter-Regular.ttf');font-weight:400}
@font-face{font-family:InterApp;src:url('FONT/Inter-SemiBold.ttf');font-weight:600}
:root{--bg:#0F0D0B;--raised:#181513;--hair:#24201E;--slate:#2F3031;--t1:#fff;--t2:#B4B4B5;--t3:#8C8D8D}
@media (prefers-color-scheme: light){:root:not([data-theme="dark"]){--bg:#0F0D0B}}
*{box-sizing:border-box}
html,body{margin:0;background:var(--bg);color:var(--t1);font-family:InterApp,Inter,system-ui,-apple-system,sans-serif}
main{max-width:1320px;margin:0 auto;padding:40px 16px 80px}
h1{font-size:clamp(26px,4vw,38px);line-height:1.1;font-weight:600;margin:0 0 12px;letter-spacing:-.4px}
h2{font-size:22px;font-weight:600;margin:48px 0 8px}
h3{font-size:15px;font-weight:600;margin:0 0 6px}
p{font-size:15px;line-height:1.55;color:var(--t2);max-width:820px;margin:0 0 12px}
a{color:var(--t1)}
.tag{display:inline-block;font-size:12px;color:var(--t2);border:1px solid var(--slate);border-radius:6px;padding:2px 8px;margin-bottom:14px}
figure{margin:28px 0 0}
figure img{width:100%;height:auto;display:block;border-radius:12px;border:1px solid var(--slate)}
figure.narrow img{max-width:860px}
figcaption{font-size:14px;color:var(--t2);margin-top:10px}
figcaption b{color:var(--t1);font-weight:600}
.pair{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:20px;align-items:start}
.three{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:20px;align-items:start}
@media(max-width:900px){.pair,.three{grid-template-columns:minmax(0,1fr)}}
.card{background:var(--raised);border:1px solid var(--hair);border-radius:16px;padding:16px}
.card img{width:100%;display:block;border-radius:8px;border:1px solid var(--slate);margin-bottom:12px}
.card p{font-size:14px}
.lab{font-size:12px;color:var(--t3);text-transform:uppercase;letter-spacing:.6px;margin:0 0 8px}
"""


def dir_page(d, name, desc, figs):
    css = PAGE_CSS.replace("FONT/", FONT_SCREEN)
    fig = "".join(f'<figure class="{"narrow" if w == 860 else ""}"><img src="{k}.png" alt="{cap}" loading="lazy"><figcaption><b>{k.split("-",1)[1].replace("-", " ").capitalize()}.</b> {cap}</figcaption></figure>'
                  for k, cap, w in figs)
    html = (f'<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">'
            f'<title>{name}</title><meta name="description" content="Six screens for one folder browser direction."><style>{css}</style></head>'
            f'<body><main><span class="tag">087 round two</span><h1>{name}</h1><p>{desc}</p>'
            f'<p><a href="../index.html">Back to the comparison</a></p>{fig}</main></body></html>')
    with open(os.path.join(d, "index.html"), "w") as fh:
        fh.write(html)


def index_page(cards):
    css = PAGE_CSS.replace("FONT/", FONT_SCREEN[3:])
    c = "".join(f'<div class="card"><img src="{s}/1-landing.png" alt="{n} landing"><img src="{s}/3-sidebar-arrival.png" alt="{n} sidebar arrival">'
                f'<h3>{n}</h3><p>{d}</p><p><a href="{s}/index.html">All six screens</a></p></div>' for s, n, d in cards)
    before = SHOTS_INDEX
    html = (f'<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">'
            f'<title>Folder browser, round two</title><meta name="description" content="Three Finder-like directions for the Meetings page Folder mode, with a before and after."><style>{css}</style></head><body><main>'
            f'<span class="tag">087 round two</span><h1>Folder browser, round two</h1>'
            f'<p>Round one drew folders as dark dashboard cards with avatars and activity bars. This round draws them the way a Mac app does: real folder icons in the Graphite tint, a toolbar view switch, Finder\u2019s path bar and column view, and the shipped app\u2019s own sidebar, type, row heights, detail pane and action bar. All titles, folders and initials are placeholders.</p>'
            f'<h2>Before and after</h2>'
            f'<p>The operator\u2019s two screenshots of the installed build hold real names, so they stay out of this public repository. The shipped screenshots below show the same two states with placeholder data: Group by Folder, and the page after a sidebar folder click.</p>'
            f'<div class="pair"><div><p class="lab">Before: Group by Folder</p><figure style="margin:0"><img src="{before}01h-meetings-grouped-by-folder.png" alt="Shipped Group by Folder"></figure></div>'
            f'<div><p class="lab">After: direction A landing</p><figure style="margin:0"><img src="a-finder/1-landing.png" alt="Direction A landing"></figure></div>'
            f'<div><p class="lab">Before: sidebar folder click</p><figure style="margin:0"><img src="{before}01m-meetings-folder-filter-grouped.png" alt="Shipped folder filter"></figure></div>'
            f'<div><p class="lab">After: direction A sidebar arrival</p><figure style="margin:0"><img src="a-finder/3-sidebar-arrival.png" alt="Direction A sidebar arrival"></figure></div></div>'
            f'<p style="margin-top:14px">What changes: the stats strip and Today cards fold to one line, folders become the largest things on the page instead of the smallest, nothing opens until asked, and a sidebar click lands inside a browser with a way to every other folder instead of on a filtered list.</p>'
            f'<h2>The three directions</h2><div class="three">{c}</div>'
            f'<h2>Shared by all three</h2><p>View switch with icons, list and columns. Sort by name, last meeting, recorded time, meeting count or people, from the toolbar menu or a list header. Folders before meetings. Unfiled last. Back and forward, Command-Up for the enclosing folder, Command-Down to open. The Date and Folder toggle stays where it ships.</p>'
            f'<p>The recommendation and its reasons are in decision.md one level up. The research with every link is research/round-2.md.</p>'
            f'</main></body></html>')
    with open(os.path.join(OUT, "index.html"), "w") as fh:
        fh.write(html)


if __name__ == "__main__":
    main()
