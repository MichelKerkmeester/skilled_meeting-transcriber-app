#!/usr/bin/env python3
"""Generates the 087 folder-browser mockups from the app's Dark tokens."""
import os, sys

OUT = sys.argv[1]
os.makedirs(OUT, exist_ok=True)

FONT = "../../../../../app/assets/fonts/"

CSS = """
@font-face{font-family:InterApp;src:url('FONT/Inter-Regular.ttf');font-weight:400}
@font-face{font-family:InterApp;src:url('FONT/Inter-Medium.ttf');font-weight:500}
@font-face{font-family:InterApp;src:url('FONT/Inter-SemiBold.ttf');font-weight:600}
@font-face{font-family:InterApp;src:url('FONT/Inter-Bold.ttf');font-weight:700}
:root{color-scheme:dark;
--deep:#0B0908;--base:#0F0D0B;--raised:#181513;--hover:#1C1916;--chip:#201C19;--sel:#26221F;
--hair:#24201E;--border:rgba(255,255,255,.19);--strong:rgba(255,255,255,.36);--slate:#2F3031;--iron:#454647;
--t1:#FFFFFF;--t2:#B4B4B5;--t3:#8C8D8D;--mist:#E6E6E6;--coral:#FF6363;--amber:#FFC531;--green:#59D499;
--r-s:6px;--r-m:8px;--r-l:16px}
:root[data-theme=light],:root[data-theme=dark]{color-scheme:dark}
*{box-sizing:border-box;min-width:0}
html,body{margin:0;background:#070605;color:var(--t1);font-family:InterApp,Inter,system-ui,-apple-system,sans-serif}
body{font-size:15px;line-height:1.5;overflow-x:clip}
main.doc{max-width:1320px;margin:0 auto;padding:40px 16px 80px}
.doc h1{font-size:clamp(28px,4vw,40px);line-height:1.1;font-weight:600;margin:0 0 12px}
.doc h2{font-size:24px;font-weight:600;margin:0 0 6px}
.doc h3{font-size:14px;font-weight:500;color:var(--t3);margin:0 0 8px}
.doc p,.doc li{color:var(--t2);max-width:78ch}
.doc section{border-top:1px solid var(--hair);padding:36px 0}
.doc a{color:var(--mist)}
.lede{font-size:17px}
.tag{display:inline-block;font-size:12px;color:var(--t2);border:1px solid var(--border);border-radius:var(--r-s);padding:1px 8px;margin-right:6px}
.fitwrap{position:relative;width:100%;overflow:hidden;margin-top:14px;border-radius:12px}
.fitwrap .win{position:absolute;left:0;top:0;transform-origin:0 0}
.notes{font-size:14px}
.notes li{margin-bottom:4px}
nav.toc{display:flex;flex-wrap:wrap;gap:4px;margin:16px 0 0}
nav.toc a{font-size:13px;color:var(--t2);text-decoration:none;border:1px solid var(--hair);border-radius:var(--r-s);padding:4px 10px}
nav.toc a:hover{background:var(--hover);color:var(--t1)}

/* ---------- the window ---------- */
.win{display:flex;background:var(--deep);border:1px solid var(--slate);border-radius:12px;overflow:hidden;font-size:13px;line-height:1.35;color:var(--t1);box-shadow:0 24px 70px rgba(0,0,0,.6)}
.win.w{width:1280px;height:800px}.win.n{width:720px;height:800px}
.side{width:232px;flex:none;background:var(--base);border-right:1px solid var(--hair);padding:12px 8px;display:flex;flex-direction:column;gap:1px}
.side.rail{width:52px;align-items:center;padding:12px 6px}
.lights{display:flex;gap:8px;padding:2px 8px 12px}.lights i{width:12px;height:12px;border-radius:50%;background:#3a3532}
.brand{display:flex;align-items:center;gap:8px;font-weight:600;font-size:15px;padding:0 8px 8px}
.brand b{width:10px;height:10px;background:var(--coral);transform:rotate(45deg);border-radius:2px}
.sh{font-size:11px;color:var(--t3);padding:10px 8px 3px}
.si{display:flex;align-items:center;gap:8px;height:28px;padding:0 8px;border-radius:var(--r-s);color:var(--t2);white-space:nowrap}
.si svg{flex:none;color:var(--t3)}
.si span{overflow:hidden;text-overflow:ellipsis}
.si em{margin-left:auto;font-style:normal;font-size:11px;color:var(--t3)}
.si.on{background:var(--sel);color:var(--t1)}.si.on svg{color:var(--t2)}
.si.d1{padding-left:26px}.si.d2{padding-left:44px}
.si.dim{opacity:.55}
.main{flex:1;display:flex;flex-direction:column;background:var(--base);position:relative}
.bar{display:flex;align-items:center;gap:10px;height:48px;padding:0 12px 0 16px;border-bottom:1px solid var(--hair);flex:none;color:var(--t3);font-size:14px}
.bar .ph{flex:1;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.seg{display:flex;background:var(--raised);border:1px solid var(--hair);border-radius:var(--r-m);padding:2px;gap:2px}
.seg i{display:flex;align-items:center;justify-content:center;width:28px;height:24px;border-radius:var(--r-s);color:var(--t3)}
.seg i.on{background:var(--sel);color:var(--t1);box-shadow:inset 0 0 0 1px var(--border)}
.chipb{display:flex;align-items:center;gap:6px;height:28px;padding:0 10px;border-radius:var(--r-m);background:var(--raised);border:1px solid var(--hair);color:var(--t2);font-size:12px;white-space:nowrap}
.chipb svg{color:var(--t3)}
.path{display:flex;align-items:center;gap:6px;height:36px;padding:0 12px;border-bottom:1px solid var(--hair);flex:none;font-size:13px;color:var(--t2);white-space:nowrap}
.nav{display:flex;gap:2px;margin-right:6px}.nav i{display:flex;align-items:center;justify-content:center;width:24px;height:24px;border-radius:var(--r-s);color:var(--t2)}
.nav i.off{color:#4a4644}
.crumb{display:flex;align-items:center;gap:5px;padding:3px 6px;border-radius:var(--r-s)}
.crumb svg{color:var(--t3)}
.crumb.cur{color:var(--t1);background:var(--chip)}
.sep{color:#55504c}
.path .meta{margin-left:auto;color:var(--t3);font-size:12px}
.today{display:flex;align-items:center;gap:10px;height:34px;padding:0 16px;border-bottom:1px solid var(--hair);flex:none;font-size:12px;color:var(--t3);white-space:nowrap;overflow:hidden}
.today b{color:var(--t1);font-weight:600;font-size:13px}
.today .nx{color:var(--t2)}
.today .dot{width:6px;height:6px;border-radius:50%;background:var(--t3)}
.kbd{display:inline-flex;align-items:center;height:18px;padding:0 5px;border-radius:4px;background:var(--chip);border:1px solid var(--slate);color:var(--t2);font-size:11px;font-weight:500}
.body{flex:1;display:flex;overflow:hidden}
.scroll{flex:1;overflow:hidden;padding:14px 16px}
.sect{display:flex;align-items:center;gap:8px;font-size:11px;color:var(--t3);margin:4px 2px 8px;white-space:nowrap}
.sect b{color:var(--t2);font-weight:500;font-size:12px}
.sect .rule{flex:1;height:1px;background:var(--hair)}
.grid{display:grid;grid-template-columns:repeat(auto-fill,minmax(196px,1fr));gap:10px;margin-bottom:18px}
.tile{position:relative;background:var(--raised);border:1px solid var(--hair);border-radius:var(--r-m);padding:12px 12px 10px;display:flex;flex-direction:column;gap:6px;min-height:118px}
.tile.sel{background:var(--sel);border-color:var(--strong)}
.tile .top{display:flex;align-items:center;gap:8px}
.tile .top svg{color:var(--t2);flex:none}
.tile .nm{font-size:13px;font-weight:500;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.tile .ct{margin-left:auto;font-size:12px;color:var(--t2);font-weight:500}
.tile .l1{font-size:11px;color:var(--t3);white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.tile .l1 b{color:var(--t2);font-weight:500}
.tile .foot{display:flex;align-items:center;gap:6px;margin-top:auto}
.tile .sub{font-size:11px;color:var(--t3);margin-left:auto;white-space:nowrap}
.tile.live .l1 b{color:var(--t1)}
.tile.unf{border-style:dashed}
.tile.cmp{min-height:84px}
.ava{display:flex}.ava i{width:20px;height:20px;border-radius:50%;background:#3a3532;border:2px solid var(--raised);margin-left:-4px;font-style:normal;font-size:8px;letter-spacing:-.2px;font-weight:600;color:var(--t2);display:flex;align-items:center;justify-content:center}
.ava i:first-child{margin-left:0}.ava span{font-size:11px;color:var(--t3);margin-left:5px;align-self:center}
.tile.sel .ava i{border-color:var(--sel)}
.spark{display:flex;gap:2px;align-items:flex-end;height:14px;margin-left:auto}.spark i{width:3px;background:#3d3835;border-radius:1px}
.rows{display:flex;flex-direction:column}
.row{display:flex;align-items:center;gap:10px;height:36px;padding:0 10px;border-radius:var(--r-s);white-space:nowrap}
.row svg{flex:none;color:var(--t3)}
.row .tt{font-size:13px;overflow:hidden;text-overflow:ellipsis;flex:1}
.row .acc{font-size:11px;color:var(--t3);display:flex;gap:12px;align-items:center}
.row .acc .ppl{display:flex;align-items:center;gap:4px}
.row .acc .dur{width:44px;text-align:right}
.row .acc .dt{width:96px;text-align:right}
.row .fold{font-size:11px;color:var(--t3);background:var(--chip);border-radius:var(--r-s);padding:1px 6px}
.row.sel{background:var(--sel);box-shadow:inset 0 0 0 1px var(--border)}
.row.fr .tt{font-weight:500}
.row.fr svg.fi{color:var(--t2)}
.thead{display:flex;align-items:center;gap:10px;height:28px;padding:0 10px;border-bottom:1px solid var(--hair);font-size:11px;color:var(--t3);margin-bottom:4px;white-space:nowrap}
.thead span{display:flex;align-items:center;gap:3px}
.thead .on{color:var(--t1)}
.pane{width:320px;flex:none;border-left:1px solid var(--hair);padding:16px 18px;overflow:hidden;background:var(--base)}
.pane h4{margin:0;font-size:16px;font-weight:600;line-height:1.3}
.pane .st{font-size:13px;color:var(--t2);margin:2px 0 12px}
.kv{display:grid;grid-template-columns:72px 1fr;gap:6px 10px;font-size:12px;padding:10px 0;border-block:1px solid var(--hair);margin-bottom:12px}
.kv dt{color:var(--t3)}.kv dd{margin:0;color:var(--t1)}
.pane p{font-size:12.5px;color:var(--t2);margin:0 0 8px;line-height:1.55}
.pane .h{font-size:13px;font-weight:600;color:var(--t1);margin:12px 0 6px}
.act{display:flex;align-items:center;gap:14px;height:38px;padding:0 14px;border-top:1px solid var(--hair);background:var(--raised);flex:none;font-size:12px;color:var(--t3);white-space:nowrap;overflow:hidden}
.act b{color:var(--t1);font-weight:600}
.act .sp{flex:1}
.act .k{display:flex;align-items:center;gap:6px}
.act .k.pri{color:var(--t1)}
.pop{position:absolute;background:var(--raised);border:1px solid var(--border);border-radius:12px;box-shadow:0 18px 50px rgba(0,0,0,.65);padding:6px;font-size:13px;z-index:5;width:236px}
.pop .ph{font-size:11px;color:var(--t3);padding:6px 8px 4px}
.pop .it{display:flex;align-items:center;gap:8px;height:28px;padding:0 8px;border-radius:var(--r-s);color:var(--t2)}
.pop .it.on{color:var(--t1)}
.pop .it .ck{width:14px;color:var(--t1)}
.pop .it em{margin-left:auto;font-style:normal;font-size:11px;color:var(--t3)}
.pop .it.hl{background:var(--sel);color:var(--t1)}
.pop hr{border:0;border-top:1px solid var(--hair);margin:4px 2px}
.sib{display:flex;align-items:center;gap:6px;height:40px;padding:0 12px;border-bottom:1px solid var(--hair);flex:none;white-space:nowrap;overflow:hidden}
.sib .lab{font-size:11px;color:var(--t3);margin-right:2px}
.pill{display:flex;align-items:center;gap:6px;height:26px;padding:0 10px;border-radius:999px;background:var(--chip);color:var(--t2);font-size:12px;border:1px solid transparent}
.pill em{font-style:normal;color:var(--t3);font-size:11px}
.pill.on{background:var(--sel);color:var(--t1);border-color:var(--strong)}
.cols{flex:1;display:flex;overflow:hidden}
.col{width:250px;flex:none;border-right:1px solid var(--hair);padding:6px;overflow:hidden;display:flex;flex-direction:column}
.col .ch{display:flex;align-items:center;gap:6px;height:26px;padding:0 6px;font-size:11px;color:var(--t3);white-space:nowrap}
.col .ch span{margin-left:auto;display:flex;align-items:center;gap:3px}
.ci{display:flex;align-items:center;gap:8px;height:28px;padding:0 8px;border-radius:var(--r-s);white-space:nowrap;color:var(--t1)}
.ci svg{flex:none;color:var(--t3)}
.ci .n{overflow:hidden;text-overflow:ellipsis;flex:1}
.ci .m{font-size:11px;color:var(--t3)}
.ci.f svg.fi{color:var(--t2)}
.ci.sel{background:var(--sel);box-shadow:inset 0 0 0 1px var(--border)}
.ci.trail{background:var(--chip)}
.ci.dimtxt .n{color:var(--t2)}
.cdiv{height:1px;background:var(--hair);margin:6px 6px}
.summary{flex:1;padding:22px 24px;overflow:hidden}
.summary h5{margin:0 0 4px;font-size:18px;font-weight:600}
.summary .s{font-size:12px;color:var(--t3);margin-bottom:16px}
.stats{display:grid;grid-template-columns:repeat(3,1fr);gap:10px;margin-bottom:16px}
.stat{background:var(--raised);border:1px solid var(--hair);border-radius:var(--r-m);padding:10px 12px}
.stat b{display:block;font-size:20px;font-weight:600}.stat span{font-size:11px;color:var(--t3)}
.tree .row{height:34px}
.tree .tw{width:12px;color:var(--t3);flex:none;display:flex}
.cell{font-size:11px;color:var(--t3);text-align:right;flex:none}
.c-ct{width:70px}.c-last{width:120px}.c-tot{width:80px}.c-ppl{width:90px;display:flex;justify-content:flex-end}
.row.fr .cell{color:var(--t2)}
.row.child{padding-left:30px}.row.child2{padding-left:52px}
.hint{display:flex;align-items:center;gap:6px;font-size:11px;color:var(--t3)}
.banner{display:flex;align-items:center;gap:10px;margin:0 0 12px;padding:8px 12px;border-radius:var(--r-m);background:var(--raised);border:1px solid var(--hair);font-size:12px;color:var(--t2)}
.focusring{box-shadow:0 0 0 2px var(--mist)!important}
.only .doc{display:none}
"""

FIT_JS = """
<script>
(function(){
 var h=location.hash.replace('#','');
 if(h.indexOf('only-')===0){
  var id=h.slice(5);document.documentElement.classList.add('only');
  var w=document.getElementById(id);document.body.innerHTML='';
  w.style.position='static';w.style.transform='none';w.style.borderRadius='0';w.style.border='0';w.style.boxShadow='none';
  document.body.appendChild(w);document.body.style.background='#0B0908';return;}
 function fit(){document.querySelectorAll('.fitwrap').forEach(function(f){var w=f.firstElementChild;var s=Math.min(1,f.clientWidth/w.offsetWidth);w.style.transform='scale('+s+')';f.style.height=(w.offsetHeight*s)+'px';});}
 window.addEventListener('resize',fit);fit();if(document.fonts)document.fonts.ready.then(fit);
})();
</script>
"""

# ---------- icons ----------
def ic(name, s=14):
    p = {
        "folder": '<path d="M2 4.5A1.5 1.5 0 0 1 3.5 3h3l1.5 1.5h4.5A1.5 1.5 0 0 1 14 6v5.5a1.5 1.5 0 0 1-1.5 1.5h-9A1.5 1.5 0 0 1 2 11.5z" fill="none" stroke="currentColor" stroke-width="1.2"/>',
        "folderf": '<path d="M2 4.5A1.5 1.5 0 0 1 3.5 3h3l1.5 1.5h4.5A1.5 1.5 0 0 1 14 6v5.5a1.5 1.5 0 0 1-1.5 1.5h-9A1.5 1.5 0 0 1 2 11.5z" fill="currentColor" fill-opacity=".14" stroke="currentColor" stroke-width="1.2"/>',
        "wave": '<path d="M3 7v2M5.5 5v6M8 3v10M10.5 5v6M13 7v2" stroke="currentColor" stroke-width="1.3" stroke-linecap="round"/>',
        "chev": '<path d="M6 4l4 4-4 4" fill="none" stroke="currentColor" stroke-width="1.4" stroke-linecap="round" stroke-linejoin="round"/>',
        "chevd": '<path d="M4 6l4 4 4-4" fill="none" stroke="currentColor" stroke-width="1.4" stroke-linecap="round" stroke-linejoin="round"/>',
        "back": '<path d="M10 3L5 8l5 5" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"/>',
        "fwd": '<path d="M6 3l5 5-5 5" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"/>',
        "grid": '<rect x="2.5" y="2.5" width="4.5" height="4.5" rx="1" fill="none" stroke="currentColor" stroke-width="1.2"/><rect x="9" y="2.5" width="4.5" height="4.5" rx="1" fill="none" stroke="currentColor" stroke-width="1.2"/><rect x="2.5" y="9" width="4.5" height="4.5" rx="1" fill="none" stroke="currentColor" stroke-width="1.2"/><rect x="9" y="9" width="4.5" height="4.5" rx="1" fill="none" stroke="currentColor" stroke-width="1.2"/>',
        "list": '<path d="M5.5 4h8M5.5 8h8M5.5 12h8" stroke="currentColor" stroke-width="1.3" stroke-linecap="round"/><circle cx="2.8" cy="4" r=".9" fill="currentColor"/><circle cx="2.8" cy="8" r=".9" fill="currentColor"/><circle cx="2.8" cy="12" r=".9" fill="currentColor"/>',
        "cols": '<rect x="2" y="3" width="12" height="10" rx="1.5" fill="none" stroke="currentColor" stroke-width="1.2"/><path d="M6 3v10M10 3v10" stroke="currentColor" stroke-width="1.2"/>',
        "search": '<circle cx="7" cy="7" r="4.3" fill="none" stroke="currentColor" stroke-width="1.4"/><path d="M10.2 10.2L13.5 13.5" stroke="currentColor" stroke-width="1.4" stroke-linecap="round"/>',
        "ppl": '<circle cx="6" cy="6" r="2.2" fill="none" stroke="currentColor" stroke-width="1.2"/><path d="M2.3 13c.4-2 1.8-3 3.7-3s3.3 1 3.7 3" fill="none" stroke="currentColor" stroke-width="1.2"/><circle cx="11" cy="6.5" r="1.8" fill="none" stroke="currentColor" stroke-width="1.1"/><path d="M11 10c1.5 0 2.5.8 2.8 2.5" fill="none" stroke="currentColor" stroke-width="1.1"/>',
        "sort": '<path d="M5 3v10M2.8 10.8L5 13l2.2-2.2M11 13V3M8.8 5.2L11 3l2.2 2.2" fill="none" stroke="currentColor" stroke-width="1.3" stroke-linecap="round" stroke-linejoin="round"/>',
        "up": '<path d="M8 12V4M4.5 7.5L8 4l3.5 3.5" fill="none" stroke="currentColor" stroke-width="1.4" stroke-linecap="round" stroke-linejoin="round"/>',
        "down": '<path d="M8 4v8M4.5 8.5L8 12l3.5-3.5" fill="none" stroke="currentColor" stroke-width="1.4" stroke-linecap="round" stroke-linejoin="round"/>',
        "meet": '<circle cx="6" cy="6" r="2.2" fill="none" stroke="currentColor" stroke-width="1.2"/><path d="M2.3 13c.4-2 1.8-3 3.7-3s3.3 1 3.7 3" fill="none" stroke="currentColor" stroke-width="1.2"/><path d="M11 4.5a3 3 0 0 1 0 4M12.8 3a5 5 0 0 1 0 7" fill="none" stroke="currentColor" stroke-width="1.1" stroke-linecap="round"/>',
        "tray": '<path d="M2.5 9l1.8-5h7.4l1.8 5v3.5h-11z M2.5 9h3l1 1.5h3l1-1.5h3" fill="none" stroke="currentColor" stroke-width="1.2" stroke-linejoin="round"/>',
        "book": '<rect x="3" y="2.5" width="10" height="11" rx="1.3" fill="none" stroke="currentColor" stroke-width="1.2"/><path d="M6 6h4" stroke="currentColor" stroke-width="1.2"/>',
        "doc": '<path d="M4 2.5h5l3 3v8H4z" fill="none" stroke="currentColor" stroke-width="1.2" stroke-linejoin="round"/>',
        "person": '<rect x="2.5" y="3" width="11" height="10" rx="1.5" fill="none" stroke="currentColor" stroke-width="1.2"/><circle cx="6" cy="7" r="1.5" fill="none" stroke="currentColor" stroke-width="1.1"/><path d="M9 6.5h3M9 9h3" stroke="currentColor" stroke-width="1.1"/>',
        "gear": '<circle cx="8" cy="8" r="2.2" fill="none" stroke="currentColor" stroke-width="1.2"/><circle cx="8" cy="8" r="5.3" fill="none" stroke="currentColor" stroke-width="1.2" stroke-dasharray="2 1.6"/>',
        "chat": '<path d="M2.5 4a1.5 1.5 0 0 1 1.5-1.5h8A1.5 1.5 0 0 1 13.5 4v5A1.5 1.5 0 0 1 12 10.5H7L4 13v-2.5A1.5 1.5 0 0 1 2.5 9z" fill="none" stroke="currentColor" stroke-width="1.2" stroke-linejoin="round"/>',
        "sidebar": '<rect x="2" y="3" width="12" height="10" rx="1.5" fill="none" stroke="currentColor" stroke-width="1.2"/><path d="M6 3v10" stroke="currentColor" stroke-width="1.2"/>',
        "plus": '<path d="M8 3v10M3 8h10" stroke="currentColor" stroke-width="1.4" stroke-linecap="round"/>',
    }[name]
    return f'<svg width="{s}" height="{s}" viewBox="0 0 16 16">{p}</svg>'

def fic():
    return ic("folderf",15).replace("<svg",'<svg class="fi"')
def subchip(sub):
    return f' <span class="fold">{sub} folders</span>' if sub else ""
LIVE=' style="color:var(--t1)"'
# ---------- data ----------
ROOT = [
    # name, count, last, total, people, subfolders, spark, live
    ("Alder", 4, "24 Nov", "1h 56m", 6, 0, [1,0,1,0,2,0], False),
    ("Communities", 3, "2 Dec", "1h 30m", 5, 0, [0,1,0,1,1,0], False),
    ("Dailies", 98, "Today 13:00", "31h 10m", 9, 4, [5,6,6,7,6,7], True),
    ("Design crits", 12, "9 Dec", "6h 05m", 4, 0, [2,1,3,2,2,1], False),
    ("Beta program", 2, "18 Nov", "1h 10m", 7, 0, [0,0,1,1,0,0], False),
    ("Launch planning", 38, "15 Dec", "22h 47m", 8, 0, [4,5,3,6,5,4], False),
    ("Random", 19, "11 Dec", "7h 32m", 6, 0, [1,2,3,1,2,2], False),
]
DAILIES = [
    ("D. Steering", 36, "Yesterday", "9h 12m", 5, 0, [2,2,2,3,2,2], False),
    ("D. Labs", 35, "Today 13:00", "8h 41m", 6, 0, [2,2,3,2,2,3], True),
    ("D. Roadmap", 25, "Yesterday", "6h 20m", 7, 0, [1,2,2,2,1,2], False),
    ("D. Insights", 2, "Wed 16 Dec", "34m", 4, 0, [0,0,0,0,1,1], False),
]
BYLAST = [ROOT[i] for i in (2,5,6,3,1,0,4)]
INITIALS = ["AK","BV","CL","DM","EN","FR","GS","HT","IW"]
PS = [
    ("Product Discovery Weekly", "Tue 15 Dec", "55m", 5),
    ("Product Priorities Weekly", "Mon 14 Dec", "48m", 6),
    ("Product Tech Alignment", "Thu 10 Dec", "27m", 4),
    ("Product Discovery Weekly", "Tue 8 Dec", "1h 21m", 5),
    ("Feed KPIs, cont.", "Mon 7 Dec", "16m", 3),
    ("Product Priorities Weekly", "Mon 7 Dec", "17m", 6),
    ("Brainstorm: Feed findings", "Thu 3 Dec", "44m", 4),
    ("Product+Tech Strategy Sync", "Wed 2 Dec", "36m", 7),
    ("Brand Integration", "Tue 1 Dec", "1h 8m", 5),
    ("Roadmap weekly", "Mon 30 Nov", "13m", 4),
    ("alignment pt #2", "Mon 30 Nov", "39m", 3),
]
BARTER = [
    ("Alder kickoff call", "Tue 24 Nov", "15m", 2),
    ("October 2026 Monthly Wrap-Up", "Fri 13 Nov", "34m", 9),
    ("{MANDATORY} Monthly Tech Snapshot", "Wed 4 Nov", "29m", 8),
    ("[mandatory] HR & People Update", "Wed 21 Oct", "38m", 9),
]
DPROD = [
    ("Daily: Roadmap", "Wed 16 Dec", "14m", 6),
    ("Daily: Roadmap", "Tue 15 Dec", "16m", 7),
    ("Daily: Roadmap", "Mon 14 Dec", "12m", 6),
    ("Daily: Roadmap", "Fri 11 Dec", "18m", 7),
    ("Daily: Roadmap", "Thu 10 Dec", "15m", 5),
    ("Daily: Roadmap", "Wed 9 Dec", "13m", 6),
    ("Daily: Roadmap", "Tue 8 Dec", "17m", 7),
    ("Daily: Roadmap", "Mon 7 Dec", "11m", 6),
]
DAILY_ROLLUP = [
    ("Daily: Labs team", "Today 13:00", "20m", 5, "D. Labs"),
    ("Daily: Roadmap", "Wed 16 Dec", "14m", 6, "D. Roadmap"),
    ("Insights daily", "Wed 16 Dec", "18m", 4, "D. Insights"),
    ("Daily: Steering", "Wed 16 Dec", "19m", 5, "D. Steering"),
    ("Daily: Labs team", "Wed 16 Dec", "21m", 6, "D. Labs"),
    ("Daily: Roadmap", "Tue 15 Dec", "16m", 7, "D. Roadmap"),
]

# ---------- pieces ----------
def ava(n, more=True):
    shown = min(n, 4)
    s = "".join(f"<i>{INITIALS[i]}</i>" for i in range(shown))
    extra = f"<span>+{n-shown}</span>" if n > shown and more else ""
    return f'<div class="ava">{s}{extra}</div>'

def spark(v):
    return '<div class="spark">' + "".join(f'<i style="height:{2+x*2}px"></i>' for x in v) + "</div>"

def tile(f, sel=False, unfiled=False, compact=False):
    name, ct, last, tot, ppl, sub, sp, live = f
    cls = "tile" + (" cmp" if compact else "") + (" sel" if sel else "") + (" live" if live else "") + (" unf" if unfiled else "")
    icon = ic("tray", 18) if unfiled else ic("folderf", 20)
    subtxt = f'<span class="sub">{sub} folders</span>' if sub else ""
    l2 = "" if compact else f'<div class="l1">{tot} recorded</div>'
    return f'''<div class="{cls}"><div class="top">{icon}<div class="nm">{name}</div><div class="ct">{ct}</div></div>
<div class="l1">Last <b>{last}</b></div>{l2}<div class="foot">{ava(ppl)}{subtxt if sub else spark(sp)}</div></div>'''

def row(m, sel=False, folder=None, cls=""):
    t, d, dur, p = m[:4]
    fold = f'<span class="fold">{folder}</span>' if folder else ""
    return f'''<div class="row{' sel' if sel else ''} {cls}">{ic('wave')}<div class="tt">{t}</div><div class="acc">{fold}<span class="ppl">{ic('ppl',12)}{p}</span><span class="dt">{d}</span><span class="dur">{dur}</span></div></div>'''

def side(active="meetings", open_dailies=True, rail=False, dim_folders=False):
    if rail:
        items = "".join(f'<div class="si{" on" if i==0 else ""}" style="justify-content:center;padding:0">{ic(n)}</div>' for i,n in enumerate(["meet","person","book","doc","wave","chat","gear"]))
        return f'<div class="side rail"><div class="lights" style="flex-direction:column;padding:2px 0 12px;gap:6px"><i></i><i></i><i></i></div>{items}</div>'
    def fi(name, ct, cls="", key=None):
        on = " on" if active == (key or name) else ""
        return f'<div class="si {cls}{on}">{ic("folder")}<span>{name}</span><em>{ct}</em></div>'
    folders = fi("Alder",4,"d1") + fi("Communities",3,"d1")
    folders += f'<div class="si d1{" on" if active=="Dailies" else ""}" style="padding-left:12px">{ic("chevd",10)}{ic("folder")}<span>Dailies</span><em>98</em></div>'
    if open_dailies:
        folders += fi("D. Steering",36,"d2") + fi("D. Labs",35,"d2") + fi("D. Roadmap",25,"d2") + fi("D. Insights",2,"d2")
    folders += fi("Design crits",12,"d1") + fi("Beta program",2,"d1") + fi("Launch planning",38,"d1") + fi("Random",19,"d1")
    on_m = " on" if active == "meetings" else ""
    return f'''<div class="side"><div class="lights"><i></i><i></i><i></i></div>
<div class="brand"><b></b>Transcriber<span style="margin-left:auto;color:var(--t3)">{ic('sidebar')}</span></div>
<div class="si">{ic('search')}<span>Search</span><em><span class="kbd">⌘F</span></em></div>
<div class="sh">Library</div>
<div class="si{on_m}">{ic('meet')}<span>Meetings</span><em>186</em></div>
{folders}
<div class="si">{ic('person')}<span>People</span></div>
<div class="si">{ic('book')}<span>Dictionary</span><em>35</em></div>
<div class="si">{ic('doc')}<span>Templates</span></div>
<div class="sh">Capture</div>
<div class="si">{ic('wave')}<span>Dictations</span></div>
<div class="sh">App</div>
<div class="si">{ic('chat')}<span>Chat</span></div>
<div class="si">{ic('gear')}<span>Settings</span></div></div>'''

def seg(view):
    return f'<div class="seg"><i class="{"on" if view=="grid" else ""}" title="Icons ⌃⌘1">{ic("grid")}</i><i class="{"on" if view=="list" else ""}" title="List ⌃⌘2">{ic("list")}</i><i class="{"on" if view=="cols" else ""}" title="Columns ⌃⌘3">{ic("cols")}</i></div>'

def topbar(ph, view, sort="Last meeting", narrow=False, scope="Folders"):
    sortc = f'<div class="chipb">{ic("sort",12)}{sort} {ic("down",10)}</div>'
    scopec = "" if narrow else f'<div class="chipb">{ic("folder",12)}{scope} {ic("chevd",10)}</div>'
    return f'<div class="bar">{ic("search")}<div class="ph">{ph}</div>{seg(view)}{sortc}{scopec}</div>'

def pathbar(crumbs, back=True, fwd=False, meta=""):
    parts = []
    for i, c in enumerate(crumbs):
        cur = i == len(crumbs) - 1
        icon = ic("meet", 12) if i == 0 else ic("folder", 12)
        parts.append(f'<span class="crumb{" cur" if cur else ""}">{icon}{c}{ic("chevd",9) if cur and i>0 else ""}</span>')
    sep = f'<span class="sep">{ic("chev",10)}</span>'
    nav = f'<div class="nav"><i class="{"" if back else "off"}">{ic("back")}</i><i class="{"" if fwd else "off"}">{ic("fwd")}</i></div>'
    return f'<div class="path">{nav}{sep.join(parts)}<span class="meta">{meta}</span></div>'

def todayline(text="1 recorded, 4 coming up", nxt="Next 13:20 Daily: Steering"):
    return f'<div class="today">{ic("chev",10)}<b>Today</b><span>Thu 17 Dec</span><span class="dot"></span><span>{text}</span><span class="dot"></span><span class="nx">{nxt}</span><span style="margin-left:auto" class="kbd">⌘T</span><span>join next</span></div>'

def actbar(left, keys):
    k = "".join(f'<span class="k{" pri" if p else ""}">{lab} <span class="kbd">{key}</span></span>' for lab, key, p in keys)
    return f'<div class="act">{left}<span class="sp"></span>{k}</div>'

def pane_barter():
    return f'''<div class="pane"><h4>Alder kickoff call</h4><div class="st">Completed</div>
<dl class="kv"><dt>Date</dt><dd>24 Nov 2026, 16:46, 15 min</dd><dt>People</dt><dd>2 people</dd><dt>Folder</dt><dd>Alder</dd><dt>Template</dt><dd>Meeting</dd></dl>
<div class="h">Meeting Summary</div><p>A new AI agent in ClickUp answers questions about the company from a knowledge bank of roughly 30 documents. The session showed where to find it, what it can do and where it stops.</p>
<div class="h">In Short</div><p>Available under the shared environment. Reads and answers only. Report wrong answers in Slack so the knowledge bank can be updated.</p></div>'''

def pane_dprod():
    return f'''<div class="pane"><h4>Daily: Roadmap</h4><div class="st">Completed</div>
<dl class="kv"><dt>Date</dt><dd>16 Dec 2026, 16:45, 14 min</dd><dt>People</dt><dd>6 people</dd><dt>Folder</dt><dd>Dailies / D. Roadmap</dd><dt>Template</dt><dd>Daily</dd></dl>
<div class="h">Yesterday and today</div><p>Feed ranking test is live for 10 percent of creators. Onboarding copy review moves to Friday. Two blockers on the brand page export.</p>
<div class="h">Action items</div><p>Share the ranking dashboard. Book the copy review. Pair on the export bug.</p></div>'''

def win(id_, cls, inner):
    return f'<div class="win {cls}" id="{id_}">{inner}</div>'

def fit(w):
    return f'<div class="fitwrap">{w}</div>'

ACT_GRID = [("Open", "↵", True), ("Enclosing folder", "⌘↑", False), ("View", "⌃⌘1 ⌃⌘2 ⌃⌘3", False), ("Actions", "⌘K", False)]

def page(title, desc, body):
    css = CSS.replace("FONT/", FONT)
    return f'''<!DOCTYPE html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>{title}</title><meta name="description" content="{desc}"><style>{css}</style></head><body><main class="doc">{body}</main>{FIT_JS}</body></html>'''

def screen_section(sid, h, sub, w, notes):
    lis = "".join(f"<li>{n}</li>" for n in notes)
    return f'<section id="s-{sid}"><h2>{h}</h2><h3>{sub}</h3>{fit(w)}<ul class="notes">{lis}</ul><p class="tag">PNG: {sid}.png</p></section>'

# ======================= PROPOSAL A: FOLDER GRID =======================
def A():
    S = []
    # a) landing
    tiles = "".join(tile(f, sel=(f[0]=="Launch planning")) for f in BYLAST)
    tiles += tile(("Unfiled", 10, "16 Dec", "3h 12m", 3, 0, [1,0,2,1,0,1], False), unfiled=True)
    recent = "".join(row(m, folder=f) for m, f in [(DAILY_ROLLUP[0][:4],"Dailies / D. Labs"),(DAILY_ROLLUP[1][:4],"Dailies / D. Roadmap"),(PS[0],"Launch planning")])
    inner = side() + f'''<div class="main">{topbar("Search all meetings and folders…","grid")}{pathbar(["Meetings"], back=False, meta="7 folders, 186 meetings")}{todayline()}
<div class="body"><div class="scroll"><div class="sect"><b>Folders</b><span>sorted by last meeting</span><span class="rule"></span></div>
<div class="grid">{tiles}</div>
<div class="sect"><b>Recent</b><span>across all folders</span><span class="rule"></span><span class="hint">Show all <span class="kbd">⌘0</span></span></div><div class="rows">{recent}</div></div></div>
{actbar('<b>Launch planning</b><span>38 meetings</span>', ACT_GRID)}</div>'''
    S.append(screen_section("a-landing", "(a) Folder mode landing: every folder is a closed tile",
        "Icons view, ⌃⌘1. The Today band folds to one line, the stats strip moves into the action panel.",
        win("a-landing", "w", inner),
        ["All seven top-level folders and Unfiled are visible above the fold, at 1280 by 800, without scrolling.",
         "Each tile shows the count, the last meeting, the recorded time and up to four people. A tile with subfolders says so instead of the activity sparkline.",
         "A tile holding a meeting from today shows its last-meeting line in white, so live folders stand out without a colour.",
         "The Recent strip keeps the three newest meetings one keystroke away, so Folder mode never hides what just happened.",
         "Return or ⌘↓ opens the selected tile. Arrow keys move across the grid like Finder's icon view."]))

    # b) inside Dailies
    sub = "".join(tile(f, sel=(f[0]=="D. Roadmap")) for f in DAILIES)
    rows_ = "".join(row(m[:4], folder=m[4], sel=(i==1)) for i, m in enumerate(DAILY_ROLLUP))
    inner = side(active="Dailies") + f'''<div class="main">{topbar("Search Dailies…","grid")}{pathbar(["Meetings","Dailies"], meta="4 folders, 98 meetings")}{todayline("1 recorded here, 3 coming up","Next 13:20 Daily: Steering")}
<div class="body"><div class="scroll"><div class="sect"><b>Folders</b><span>4</span><span class="rule"></span></div><div class="grid">{sub}</div>
<div class="sect"><b>Meetings</b><span>0 filed directly in Dailies, showing the newest from its folders</span><span class="rule"></span><span class="hint">Include subfolders <span class="kbd">⌥⌘I</span></span></div>
<div class="thead"><span style="flex:1">Name</span><span>Folder</span><span style="width:40px;justify-content:flex-end">People</span><span class="on" style="width:96px;justify-content:flex-end">Date {ic("down",9)}</span><span style="width:44px;justify-content:flex-end">Length</span></div>
<div class="rows">{rows_}</div></div>{pane_dprod()}</div>
{actbar('<b>Daily: Roadmap</b><span>in D. Roadmap</span>', [("Open meeting","↵",True),("Show in folder","⌘R",False),("Enclosing folder","⌘↑",False),("Actions","⌘K",False)])}</div>'''
    S.append(screen_section("b-inside", "(b) Inside a folder: subfolders first, then meetings",
        "Dailies holds four subfolders and no meetings of its own.",
        win("b-inside", "w", inner),
        ["The path bar reads Meetings, then Dailies. Back, forward and ⌘↑ walk it. Each crumb is a button, and the current crumb opens a menu of its siblings.",
         "Subfolders come first as tiles, then the meetings. A folder with no direct meetings shows the newest from its subfolders, marked with their folder chip, and says that it does so.",
         "Inside a folder the meeting list keeps the compact 36pt rows with column headers, so sorting is one click on a header.",
         "The detail pane opens on the selected meeting, as it does today."]))

    # c) sidebar click Alder
    pills = "".join(f'<span class="pill{" on" if n=="Alder" else ""}">{n}<em>{c}</em></span>' for n, c in [("Alder",4),("Communities",3),("Dailies",98),("Design crits",12),("Beta program",2),("Launch planning",38),("Random",19),("Unfiled",10)])
    rows_ = "".join(row(m, sel=(i==0)) for i, m in enumerate(BARTER))
    inner = side(active="Alder") + f'''<div class="main">{topbar("Search Alder…","grid")}{pathbar(["Meetings","Alder"], meta="4 meetings, 1h 56m")}
<div class="sib"><span class="lab">Next to Alder</span>{pills}</div>
<div class="body"><div class="scroll"><div class="sect"><b>Meetings</b><span>4</span><span class="rule"></span></div>
<div class="thead"><span style="flex:1">Name</span><span style="width:40px;justify-content:flex-end">People</span><span class="on" style="width:96px;justify-content:flex-end">Date {ic("down",9)}</span><span style="width:44px;justify-content:flex-end">Length</span></div>
<div class="rows">{rows_}</div>
<div class="banner" style="margin-top:18px">{ic("meet")}<span>182 more meetings live in the other folders.</span><span style="margin-left:auto" class="hint">All meetings <span class="kbd">⌘↑</span></span></div></div>{pane_barter()}</div>
{actbar('<b>Alder kickoff call</b>', [("Open meeting","↵",True),("Next folder","⌥⌘→",False),("Enclosing folder","⌘↑",False),("Actions","⌘K",False)])}</div>'''
    S.append(screen_section("c-sidebar", "(c) After a sidebar click on Alder: the same browser, opened at Alder",
        "Not a filter any more. Siblings sit one click away in a strip under the path bar.",
        win("c-sidebar", "w", inner),
        ["The sidebar click navigates the browser to Alder, so back returns to where the operator was and the path bar shows the place.",
         "The sibling strip lists every folder at the same level with its count. ⌥⌘← and ⌥⌘→ step to the previous or next sibling.",
         "A small footer says how many meetings live elsewhere and offers ⌘↑ to the whole library, so a short folder never reads as an empty app.",
         "The Today band hides inside a folder with no meetings today."]))

    # d) narrow
    tiles = "".join(tile(f, sel=(f[0]=="Launch planning"), compact=True) for f in BYLAST)
    tiles += tile(("Unfiled", 10, "16 Dec", "3h 12m", 3, 0, [1,0,2,1,0,1], False), unfiled=True, compact=True)
    inner = side(rail=True) + f'''<div class="main">{topbar("Search…","grid",sort="Last",narrow=True)}{pathbar(["Meetings"], back=False)}{todayline("4 coming up","Next 13:20")}
<div class="body"><div class="scroll"><div class="grid" style="grid-template-columns:repeat(2,1fr)">{tiles}</div></div></div>
{actbar('<b>Launch planning</b>', [("Open","↵",True),("Actions","⌘K",False)])}</div>'''
    S.append(screen_section("d-narrow", "(d) Narrow window, 720pt",
        "The sidebar folds to its icon rail, tiles drop their second meta line and reflow to two columns.",
        win("d-narrow", "n", inner),
        ["The grid reflows by width: four columns at full width, two at 720pt, one under 460pt.",
         "The detail pane does not open beside the grid at this width. Return opens the meeting full width, as a narrow window does today.",
         "The scope chip leaves the search bar first. The view switch and sort stay, because they are the controls this mode is about."]))

    # e) list view with sort menu
    ftree = ""
    for f in BYLAST:
        name, ct, last, tot, ppl, sub, sp, live = f
        ftree += f'<div class="row fr{" sel" if name=="Launch planning" else ""}"><span class="tw">{ic("chev",10)}</span>{fic()}<div class="tt">{name}</div><span class="cell c-ct">{ct}</span><span class="cell c-last">{last}</span><span class="cell c-tot">{tot}</span><span class="cell c-ppl">{ava(ppl)}</span></div>'
    pop = f'''<div class="pop" style="right:150px;top:44px"><div class="ph">Sort by</div>
<div class="it"><span class="ck"></span>Name<em>⌃⌥⌘1</em></div><div class="it on hl"><span class="ck">✓</span>Last meeting<em>⌃⌥⌘2</em></div><div class="it"><span class="ck"></span>Recorded time<em>⌃⌥⌘3</em></div><div class="it"><span class="ck"></span>Meeting count<em>⌃⌥⌘4</em></div><div class="it"><span class="ck"></span>People<em>⌃⌥⌘5</em></div><hr>
<div class="it"><span class="ck"></span>Ascending</div><div class="it on"><span class="ck">✓</span>Descending</div><hr><div class="it on"><span class="ck">✓</span>Folders before meetings</div></div>'''
    inner = side() + f'''<div class="main">{topbar("Search all meetings and folders…","list")}{pop}{pathbar(["Meetings"], back=False, meta="7 folders, 186 meetings")}{todayline()}
<div class="body"><div class="scroll tree"><div class="thead"><span style="width:12px"></span><span style="flex:1;padding-left:24px">Name</span><span class="cell c-ct" style="justify-content:flex-end">Meetings</span><span class="cell c-last on" style="justify-content:flex-end">Last meeting {ic("down",9)}</span><span class="cell c-tot" style="justify-content:flex-end">Recorded</span><span class="cell c-ppl">People</span></div>{ftree}
<div class="row fr"><span class="tw">{ic("chev",10)}</span>{ic("tray",15)}<div class="tt" style="color:var(--t2)">Unfiled</div><span class="cell c-ct">10</span><span class="cell c-last">16 Dec</span><span class="cell c-tot">3h 12m</span><span class="cell c-ppl">{ava(3)}</span></div></div></div>
{actbar('<b>Launch planning</b><span>38 meetings</span>', [("Open","↵",True),("Expand","→",False),("Sort","⌃⌥⌘2",False),("Actions","⌘K",False)])}</div>'''
    S.append(screen_section("e-sort", "(e) List view, ⌃⌘2, with the sort menu open",
        "The same folders as rows with sortable column headers. Every column header sorts, a second click flips the direction.",
        win("e-sort", "w", inner),
        ["Sort by name, last meeting, recorded time, meeting count or people, ascending or descending, the five keys the operator asked for.",
         "The sort is remembered per folder, as Finder remembers view options per folder, with a 'Use as default' action in ⌘K.",
         "Folders before meetings is on by default, the Finder setting of the same name.",
         "Right arrow expands a folder in place and left collapses it, Finder's list-view disclosure."]))
    return S

# ======================= PROPOSAL B: COLUMNS =======================
def colhdr(title, sort="Date"):
    return f'<div class="ch">{title}<span>{sort} {ic("down",9)}</span></div>'

def rootcol(sel=None, trail=None):
    out = colhdr("Meetings", "Name")
    for f in ROOT:
        cls = "ci f" + (" sel" if f[0]==sel else "") + (" trail" if f[0]==trail else "")
        out += f'<div class="{cls}">{fic()}<span class="n">{f[0]}</span><span class="m">{f[1]}</span>{ic("chev",10)}</div>'
    out += f'<div class="ci f dimtxt">{ic("tray",15)}<span class="n">Unfiled</span><span class="m">10</span>{ic("chev",10)}</div>'
    return f'<div class="col">{out}</div>'

def B():
    S = []
    # a) landing: root column + library summary
    tl = "".join(f'<div class="row"><span style="width:84px;font-size:11px;color:var(--t3)">{t}</span><div class="tt">{n}</div><span class="fold">{fo}</span></div>' for t,n,fo in [("13:00 Done","Daily: Labs team","D. Labs"),("13:20 Next","Daily: Steering","D. Steering"),("13:40","Insights daily","D. Insights"),("16:45","Daily: Roadmap","D. Roadmap")])
    inner = side() + f'''<div class="main">{topbar("Search all meetings and folders…","cols",sort="Name")}{pathbar(["Meetings"], back=False, meta="7 folders, 186 meetings")}
<div class="body"><div class="cols">{rootcol()}<div class="summary"><h5>Meeting library</h5><div class="s">Nothing selected. Pick a folder on the left, or press → to enter the first one.</div>
<div class="stats"><div class="stat"><b>186</b><span>meetings in 7 folders and Unfiled</span></div><div class="stat"><b>73h 52m</b><span>recorded</span></div><div class="stat"><b>12</b><span>this week</span></div></div>
<div class="sect"><b>Today</b><span>Thu 17 Dec, 1 recorded, 4 coming up</span><span class="rule"></span><span class="kbd">⌘T</span></div><div class="rows">{tl}</div></div></div></div>
{actbar('<b>Meetings</b><span>186 meetings</span>', [("Enter folder","→",True),("View","⌃⌘1 ⌃⌘2 ⌃⌘3",False),("Actions","⌘K",False)])}</div>'''
    S.append(screen_section("a-landing", "(a) Folder mode landing: one column of closed folders",
        "Columns view, ⌃⌘3. Nothing is open yet, so the space to the right becomes the library summary with Today in it.",
        win("a-landing", "w", inner),
        ["The first column holds the top level: folders first with a trailing chevron, then Unfiled, as in the Finder screenshot.",
         "The stats strip and the Today band move into the empty preview area. They stop pushing the folders down, and they leave once a folder opens.",
         "Each column carries its own sort control in its header, Finder's per-column sort."]))

    # b) inside Dailies > D. Roadmap > meeting
    c2 = colhdr("Dailies", "Name")
    for f in DAILIES:
        cls = "ci f" + (" trail" if f[0]=="D. Roadmap" else "")
        c2 += f'<div class="{cls}">{fic()}<span class="n">{f[0]}</span><span class="m">{f[1]}</span>{ic("chev",10)}</div>'
    c3 = colhdr("D. Roadmap", "Date")
    for i, m in enumerate(DPROD):
        c3 += f'<div class="ci{" sel" if i==0 else ""}">{ic("wave")}<span class="n">{m[0]}</span><span class="m">{m[1][4:]}</span><span class="m" style="width:30px;text-align:right">{m[2]}</span></div>'
    inner = side(active="D. Roadmap") + f'''<div class="main">{topbar("Search D. Roadmap…","cols",sort="Date")}{pathbar(["Meetings","Dailies","D. Roadmap"], meta="25 meetings")}
<div class="body"><div class="cols">{rootcol(trail="Dailies")}<div class="col">{c2}</div><div class="col" style="flex:1;width:auto;min-width:220px">{c3}</div></div>{pane_dprod()}</div>
{actbar('<b>Daily: Roadmap</b><span>16 Dec</span>', [("Open meeting","↵",True),("Back a column","←",False),("Enclosing folder","⌘↑",False),("Actions","⌘K",False)])}</div>'''
    S.append(screen_section("b-inside", "(b) Inside a folder: Meetings, Dailies, D. Roadmap, then the meeting",
        "Each column is one level. The open folder stays highlighted in its column while its contents fill the next.",
        win("b-inside", "w", inner),
        ["The trail of open folders keeps a quieter fill, the focused item the selected plate with its outline, as Finder draws the inactive and active selection.",
         "Subfolders come first in a column, then meetings, each with its date and length in a right-hand meta column.",
         "The last column is the meeting preview, the same detail pane the app has now. Return opens the meeting itself.",
         "Left and right arrows move between columns, up and down within one. Typing a name jumps to it."]))

    # c) sidebar click Alder
    c2 = colhdr("Alder", "Date")
    for i, m in enumerate(BARTER):
        c2 += f'<div class="ci{" sel" if i==0 else ""}">{ic("wave")}<span class="n">{m[0]}</span><span class="m">{m[1][4:]}</span></div>'
    inner = side(active="Alder") + f'''<div class="main">{topbar("Search Alder…","cols",sort="Date")}{pathbar(["Meetings","Alder"], meta="4 meetings")}
<div class="body"><div class="cols">{rootcol(trail="Alder")}<div class="col" style="width:330px">{c2}</div></div>{pane_barter()}</div>
{actbar('<b>Alder kickoff call</b>', [("Open meeting","↵",True),("Sibling folder","↑ ↓ in column 1",False),("Actions","⌘K",False)])}</div>'''
    S.append(screen_section("c-sidebar", "(c) After a sidebar click on Alder: revealed in place",
        "The columns open at Alder. Every other folder stays visible in the first column.",
        win("c-sidebar", "w", inner),
        ["Siblings need no extra control: they are the first column. One click or ← then ↓ reaches Communities.",
         "Back returns to the previous column state. The path bar shows Meetings, then Alder.",
         "A short folder leaves white space under its column, but the library never disappears, which answers the 'four rows on an empty page' defect directly."]))

    # d) narrow
    c2 = colhdr("Alder", "Date")
    for i, m in enumerate(BARTER):
        c2 += f'<div class="ci{" sel" if i==0 else ""}">{ic("wave")}<span class="n">{m[0]}</span><span class="m">{m[1][4:]}</span></div>'
    inner = side(rail=True) + f'''<div class="main">{topbar("Search Alder…","cols",sort="Date",narrow=True)}{pathbar(["Meetings","Alder"])}
<div class="body"><div class="cols"><div style="width:180px;flex:none;border-right:1px solid var(--hair);overflow:hidden">{rootcol(trail="Alder").replace('class="col"','class="col" style="width:180px"')}</div><div class="col" style="flex:1;width:auto">{c2}</div></div></div>
{actbar('<b>Alder kickoff call</b>', [("Open","↵",True),("Actions","⌘K",False)])}</div>'''
    S.append(screen_section("d-narrow", "(d) Narrow window, 720pt",
        "Two columns fit. The preview column drops off and Return opens the meeting full width.",
        win("d-narrow", "n", inner),
        ["Deeper paths scroll the columns sideways, so the rightmost two stay visible, as Finder does.",
         "The first column narrows to 180pt and truncates long names. That is the main cost of columns on a small window."]))

    # e) sort in a column + view switch to icons
    pop = f'''<div class="pop" style="left:530px;top:118px"><div class="ph">Sort D. Roadmap by</div>
<div class="it"><span class="ck"></span>Name</div><div class="it on hl"><span class="ck">✓</span>Date</div><div class="it"><span class="ck"></span>Length</div><div class="it"><span class="ck"></span>People</div><hr>
<div class="it"><span class="ck"></span>Ascending</div><div class="it on"><span class="ck">✓</span>Descending</div><hr><div class="it"><span class="ck"></span>Apply to all columns</div></div>'''
    c2 = colhdr("Dailies", "Name")
    for f in DAILIES:
        cls = "ci f" + (" trail" if f[0]=="D. Roadmap" else "")
        c2 += f'<div class="{cls}">{fic()}<span class="n">{f[0]}</span><span class="m">{f[1]}</span>{ic("chev",10)}</div>'
    c3 = colhdr("D. Roadmap", "Date").replace('<div class="ch">','<div class="ch focusring" style="border-radius:6px">')
    for i, m in enumerate(DPROD):
        c3 += f'<div class="ci{" sel" if i==0 else ""}">{ic("wave")}<span class="n">{m[0]}</span><span class="m">{m[1][4:]}</span><span class="m" style="width:30px;text-align:right">{m[2]}</span></div>'
    inner = side(active="D. Roadmap") + f'''<div class="main">{topbar("Search D. Roadmap…","cols",sort="Date")}{pathbar(["Meetings","Dailies","D. Roadmap"], meta="25 meetings")}{pop}
<div class="body"><div class="cols">{rootcol(trail="Dailies")}<div class="col">{c2}</div><div class="col" style="flex:1;width:auto;min-width:220px">{c3}</div></div>{pane_dprod()}</div>
{actbar('<b>Daily: Roadmap</b>', [("Open","↵",True),("Icons","⌃⌘1",False),("List","⌃⌘2",False),("Columns","⌃⌘3",False)])}</div>'''
    S.append(screen_section("e-sort", "(e) Sorting a column, and the view switch",
        "Clicking a column's sort label opens its menu. ⌃⌘1 and ⌃⌘2 switch the same place to icons or list.",
        win("e-sort", "w", inner),
        ["Sort keys for meetings: name, date, length, people. For folders: name, last meeting, count.",
         "The view switch keeps the place. Switching to icons at Dailies shows the Dailies tiles, not the top level."]))
    return S

# ======================= PROPOSAL C: OUTLINE LIST =======================
def frow(f, open_=False, sel=False, depth=0, live=False):
    name, ct, last, tot, ppl, sub, sp, lv = f
    pad = ["", " child", " child2"][depth]
    tw = ic("chevd" if open_ else "chev", 10)
    return f'<div class="row fr{pad}{" sel" if sel else ""}"><span class="tw">{tw}</span>{fic()}<div class="tt">{name}{subchip(sub)}</div><span class="cell c-ct">{ct}</span><span class="cell c-last"{LIVE if lv else ""}>{last}</span><span class="cell c-tot">{tot}</span><span class="cell c-ppl">{ava(ppl)}</span></div>'

def mrow(m, depth=1, sel=False):
    t, d, dur, p = m[:4]
    pad = ["", " child", " child2"][depth]
    return f'<div class="row{pad}{" sel" if sel else ""}"><span class="tw"></span>{ic("wave")}<div class="tt">{t}</div><span class="cell c-ct"></span><span class="cell c-last">{d}</span><span class="cell c-tot">{dur}</span><span class="cell c-ppl" style="gap:4px;align-items:center">{ic("ppl",12)}{p}</span></div>'

THEAD_N = f'<div class="thead"><span style="width:12px"></span><span class="on" style="flex:1;padding-left:24px;display:flex;gap:3px">Name {ic("up",9)}</span><span class="cell c-ct">Meetings</span><span class="cell c-last">Last meeting</span><span class="cell c-tot">Recorded</span><span class="cell c-ppl">People</span></div>'
THEAD_C = f'<div class="thead"><span style="width:12px"></span><span style="flex:1;padding-left:24px">Name</span><span class="cell c-ct">Meetings</span><span class="cell c-last on">Last meeting {ic("down",9)}</span><span class="cell c-tot">Recorded</span><span class="cell c-ppl">People</span></div>'

def C():
    S = []
    # a) landing
    rows_ = "".join(frow(f, sel=(f[0]=="Launch planning")) for f in BYLAST)
    rows_ += f'<div class="row fr"><span class="tw">{ic("chev",10)}</span>{ic("tray",15)}<div class="tt" style="color:var(--t2)">Unfiled</div><span class="cell c-ct">10</span><span class="cell c-last">16 Dec</span><span class="cell c-tot">3h 12m</span><span class="cell c-ppl">{ava(3)}</span></div>'
    inner = side() + f'''<div class="main">{topbar("Search all meetings and folders…","list")}{todayline()}
<div class="body"><div class="scroll tree">{THEAD_C}{rows_}</div></div>
{actbar('<b>Launch planning</b><span>38 meetings</span>', [("Expand","→",True),("Focus folder","⌘↓",False),("Expand all","⌥→",False),("Actions","⌘K",False)])}</div>'''
    S.append(screen_section("a-landing", "(a) Folder mode landing: a collapsed outline",
        "List view, ⌃⌘2, Finder's list view with disclosure triangles. Every folder starts closed.",
        win("a-landing", "w", inner),
        ["Folder rows are the strongest rows on the page: a filled folder glyph, a medium-weight name and four metadata columns. The current build drew them as dim one-liners.",
         "Every column header sorts. Last meeting, descending, is the default, so the active folders float up.",
         "This is the smallest change from today's Group by Folder: the same single list, made collapsed, sortable and legible."]))

    # b) inside: Dailies open, D. Roadmap open
    rows_ = frow(ROOT[0]) + frow(ROOT[1]) + frow(ROOT[2], open_=True, live=True)
    for f in DAILIES:
        rows_ += frow(f, open_=(f[0]=="D. Roadmap"), depth=1, live=f[7])
        if f[0] == "D. Roadmap":
            rows_ += "".join(mrow(m, depth=2, sel=(i==0)) for i, m in enumerate(DPROD[:4]))
            rows_ += f'<div class="row child2"><span class="tw"></span><span style="font-size:11px;color:var(--t3);padding-left:24px">21 more, ⌘↓ to open D. Roadmap on its own</span></div>'
    rows_ += frow(ROOT[3]) + frow(ROOT[5])
    inner = side(active="D. Roadmap") + f'''<div class="main">{topbar("Search all meetings and folders…","list")}
<div class="body"><div class="scroll tree">{THEAD_N}{rows_}</div>{pane_dprod()}</div>
{actbar('<b>Daily: Roadmap</b><span>in Dailies / D. Roadmap</span>', [("Open meeting","↵",True),("Collapse","←",False),("Focus folder","⌘↓",False),("Actions","⌘K",False)])}</div>'''
    S.append(screen_section("b-inside", "(b) Inside a folder: expanded in place",
        "Dailies opens to its four subfolders, D. Roadmap opens to its meetings. Subfolders always sort before meetings.",
        win("b-inside", "w", inner),
        ["An open folder shows its first few meetings and a 'more' line, so one large folder cannot push every other folder off the page.",
         "⌘↓ focuses a folder: the list re-roots there and a path bar appears, the drill-in of proposal A on demand.",
         "The Today band hides once anything is expanded, to give the outline its height back."]))

    # c) sidebar click Alder
    rows_ = frow(ROOT[0], open_=True, sel=False)
    rows_ += "".join(mrow(m, depth=1, sel=(i==0)) for i, m in enumerate(BARTER))
    rows_ += "".join(frow(f) for f in ROOT[1:])
    inner = side(active="Alder") + f'''<div class="main">{topbar("Search all meetings and folders…","list")}
<div class="body"><div class="scroll tree"><div class="banner">{ic("folder")}<span>Opened from the sidebar. Alder is expanded, the other folders stay in place.</span><span style="margin-left:auto;white-space:nowrap" class="hint">Only Alder <span class="kbd">⌘↓</span></span></div>{THEAD_N}{rows_}</div>{pane_barter()}</div>
{actbar('<b>Alder kickoff call</b>', [("Open meeting","↵",True),("Collapse Alder","←",False),("Focus","⌘↓",False),("Actions","⌘K",False)])}</div>'''
    S.append(screen_section("c-sidebar", "(c) After a sidebar click on Alder: expanded and revealed",
        "The sidebar click expands and selects Alder in the outline, and scrolls it into view. Nothing else is hidden.",
        win("c-sidebar", "w", inner),
        ["The other folders are visible, closed, above and below. That is the most literal reading of 'I still want to see all other folders and meetings'.",
         "The cost: the sidebar click no longer gives a clean single-folder page. ⌘↓ gives that page when wanted.",
         "Selection reveal works the same way for any meeting: its folder chain expands and the row scrolls into view. Defect 2 in the brief."]))

    # d) narrow
    def nrow(f, sel=False):
        name, ct, last = f[0], f[1], f[2]
        return f'<div class="row fr{" sel" if sel else ""}"><span class="tw">{ic("chev",10)}</span>{fic()}<div class="tt">{name}</div><span class="cell" style="width:40px">{ct}</span><span class="cell" style="width:90px">{last}</span></div>'
    rows_ = "".join(nrow(f, sel=(f[0]=="Launch planning")) for f in BYLAST)
    inner = side(rail=True) + f'''<div class="main">{topbar("Search…","list",sort="Last",narrow=True)}{todayline("4 coming up","Next 13:20")}
<div class="body"><div class="scroll tree"><div class="thead"><span style="width:12px"></span><span style="flex:1;padding-left:24px">Name</span><span class="cell" style="width:40px">Count</span><span class="cell on" style="width:90px;display:flex;justify-content:flex-end;gap:3px">Last {ic("down",9)}</span></div>{rows_}</div></div>
{actbar('<b>Launch planning</b>', [("Expand","→",True),("Actions","⌘K",False)])}</div>'''
    S.append(screen_section("d-narrow", "(d) Narrow window, 720pt",
        "Columns drop from the right: People, then Recorded. Name, count and last meeting stay.",
        win("d-narrow", "n", inner),
        ["The outline is the most width-tolerant of the three proposals. It needs no reflow, only fewer columns."]))

    # e) sort menu
    pop = f'''<div class="pop" style="right:150px;top:44px"><div class="ph">Sort by</div>
<div class="it"><span class="ck"></span>Name</div><div class="it"><span class="ck"></span>Last meeting</div><div class="it"><span class="ck"></span>Recorded time</div><div class="it on hl"><span class="ck">✓</span>Meeting count</div><div class="it"><span class="ck"></span>People</div><hr>
<div class="it"><span class="ck"></span>Ascending</div><div class="it on"><span class="ck">✓</span>Descending</div><hr><div class="it on"><span class="ck">✓</span>Folders before meetings</div><div class="it"><span class="ck"></span>Keep folders in tree order</div></div>'''
    order = sorted(ROOT, key=lambda f: -f[1])
    rows_ = "".join(frow(f, sel=(f[0]=="Dailies")) for f in order)
    thead = THEAD_C.replace('<span class="cell c-ct">Meetings</span>', f'<span class="cell c-ct on">Meetings {ic("down",9)}</span>').replace(f'<span class="cell c-last on">Last meeting {ic("down",9)}</span>', '<span class="cell c-last">Last meeting</span>')
    inner = side() + f'''<div class="main">{topbar("Search all meetings and folders…","list",sort="Meeting count")}{pop}{todayline()}
<div class="body"><div class="scroll tree">{thead}{rows_}</div></div>
{actbar('<b>Dailies</b><span>98 meetings</span>', [("Expand","→",True),("Icons","⌃⌘1",False),("List","⌃⌘2",False),("Columns","⌃⌘3",False)])}</div>'''
    S.append(screen_section("e-sort", "(e) Sorted by meeting count, with the sort menu open",
        "The sort menu and the column headers drive the same setting.",
        win("e-sort", "w", inner),
        ["'Keep folders in tree order' restores the hand-made order of the sidebar for operators who arranged their folders on purpose."]))
    return S

PROPS = {
    "a-folder-grid": ("Proposal A: Folder grid", "Finder icon view as the Folder mode default. Folders are closed tiles with metadata, drill in to open, a path bar and a sibling strip.", A),
    "b-columns": ("Proposal B: Columns", "Finder column view as the Folder mode default. Each column is one folder level, the last column previews the meeting.", B),
    "c-outline": ("Proposal C: Outline list", "Finder list view as the Folder mode default. One sortable outline, every folder collapsed, expand in place.", C),
}

for slug, (title, desc, fn) in PROPS.items():
    secs = fn()
    toc = "".join(f'<a href="#s-{s}">{s}</a>' for s in ["a-landing","b-inside","c-sidebar","d-narrow","e-sort"])
    body = f'''<p class="tag">087 finder folder browser, mockup</p><h1>{title}</h1><p class="lede">{desc}</p>
<p>Built from the app's Dark tokens: the warm surface ladder (#0B0908 to #26221F), the #24201E list hairline, white, #B4B4B5 and #8C8D8D text, the Mist selection, Inter at 13pt rows and 11pt accessories, 36pt rows, a 48pt search bar, a 38pt action bar and the 6, 8 and 16pt corners. All three proposals carry the same view switch (icons ⌃⌘1, list ⌃⌘2, columns ⌃⌘3, because ⌘1 to ⌘9 already jump to sidebar rows) and the same sort keys. They differ in which view Folder mode opens on and in how a sidebar folder click behaves.</p>
<nav class="toc"><a href="index.html">All proposals</a>{toc}</nav>{"".join(secs)}'''
    path = os.path.join(OUT, slug, "index.html")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    page_html = page(title.replace("Proposal ", "Folder browser "), desc, body)
    # fonts are one level deeper inside a proposal folder
    page_html = page_html.replace(FONT, "../" + FONT)
    open(path, "w").write(page_html)
print("ok")

# ======================= INDEX =======================
CARDS = [
 ("a-folder-grid","A","Folder grid","Finder icon view","Folders open as a grid of closed tiles with count, last meeting, recorded time and people. Click or Return drills in. A path bar and a sibling strip keep every other folder one click away.",
  ["Matches the request word for word: collapsed, grid, Finder-like","Tiles carry the most metadata per folder","Sibling strip answers the sidebar-click complaint"],
  ["Most new UI to build: grid, tiles, path bar, sibling strip","Tiles cost height: about 8 folders per screen, fine for this library, tight past 30"]),
 ("b-columns","B","Columns","Finder column view","Miller columns. The first column is always the top level, each next column one level deeper, the last column the meeting preview. A sidebar click reveals the folder in place.",
  ["Siblings and parents are visible by construction","Closest to the Finder screenshot the operator sent","Today and stats get a home in the empty preview area"],
  ["Shows little metadata per folder: name and count only","Long meeting titles truncate in a 250pt column","Weakest at 720pt: two columns at most"]),
 ("c-outline","C","Outline list","Finder list view","One list with disclosure triangles. Every folder row starts closed, with four sortable metadata columns. A sidebar click expands and reveals the folder in the full outline.",
  ["Smallest change from the 065 build: same list, fixed","Best density and the best narrow-window behaviour","Column-header sorting is native to it"],
  ["It is still a list, which the operator rejected in plain words","Expanding a large folder pushes the rest down"]),
]
cards = ""
for slug, L, name, base, desc, pros, cons in CARDS:
    p = "".join(f"<li>{x}</li>" for x in pros); c = "".join(f"<li>{x}</li>" for x in cons)
    rec = ' <span class="tag" style="color:var(--green);border-color:#1f3a2c">Recommended</span>' if L=="A" else ""
    cards += f'''<article class="card"><h2>{L}. {name}{rec}</h2><h3>Default view: {base}</h3>
<a href="{slug}/index.html"><img src="{slug}/a-landing.png" alt="{name}, Folder mode landing" loading="lazy"></a>
<a href="{slug}/index.html"><img src="{slug}/c-sidebar.png" alt="{name}, after a sidebar folder click" loading="lazy"></a>
<p>{desc}</p><h3>For</h3><ul>{p}</ul><h3>Against</h3><ul>{c}</ul><p><a href="{slug}/index.html">Open all five screens</a></p></article>'''

rows = [
 ("Folder mode opens on","Closed tiles, newest activity first","One column of folders","Closed outline rows"),
 ("Collapsed by default","Yes","Yes","Yes"),
 ("Grid items, not a list","Yes","No, columns","No"),
 ("Metadata per folder","Count, last, recorded, people, activity","Count","Count, last, recorded, people"),
 ("Sidebar folder click","Navigates there, sibling strip, back works","Reveals it in column 1","Expands it in the outline"),
 ("Other folders while inside one","Sibling strip and path-bar menus","Always visible in column 1","Always visible, closed"),
 ("Today band and stats","Fold to one line, stats to ⌘K","Move into the empty preview area","Fold to one line"),
 ("Sort","Menu plus headers in list view","Per column menu","Headers plus menu"),
 ("Views on ⌃⌘1, ⌃⌘2, ⌃⌘3","Icons default, list, columns","Columns default, icons, list","List default, icons, columns"),
 ("Narrow window, 720pt","Two-column grid","Two columns, no preview","Fewer columns"),
 ("Build size","Largest","Large","Smallest"),
]
tr = "".join(f"<tr><th>{r[0]}</th><td>{r[1]}</td><td>{r[2]}</td><td>{r[3]}</td></tr>" for r in rows)
idx_css = CSS.replace("FONT/", FONT) + """
.cards{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:20px;margin-top:20px}
@media(max-width:1000px){.cards{grid-template-columns:minmax(0,1fr)}}
.card{background:var(--raised);border:1px solid var(--hair);border-radius:16px;padding:18px}
.card img{width:100%;display:block;border-radius:8px;border:1px solid var(--slate);margin:0 0 10px}
.card ul{padding-left:18px;margin:0 0 10px;font-size:14px}
.card p{font-size:14px}
.tw{overflow-x:auto}
table{border-collapse:collapse;width:100%;font-size:14px;margin-top:12px}
th,td{text-align:left;padding:8px 10px;border-bottom:1px solid var(--hair);vertical-align:top;color:var(--t2)}
thead th{color:var(--t1);font-weight:600}
tbody th{color:var(--t3);font-weight:500;width:22%}
"""
idx = f'''<!DOCTYPE html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>Folder browser proposals</title><meta name="description" content="Three Finder-like proposals for the Meetings page Folder mode, side by side."><style>{idx_css}</style></head><body><main class="doc">
<p class="tag">087 finder folder browser</p><h1>Three ways to make Folder mode a Finder</h1>
<p class="lede">The operator called the current Group by Folder view "basically useless" and asked for something "collapsed by default", "more like a finder with grid items", that keeps "all other folders and meetings" in reach after a sidebar click. Each proposal below answers that with one Finder view as its default. All three share the same view switch (⌃⌘1 icons, ⌃⌘2 list, ⌃⌘3 columns) and the same sort keys, so the choice is about where Folder mode opens and how a sidebar click behaves.</p>
<p>Each card shows the landing state and the arrival after a sidebar click on Alder. Open a proposal for all five screens: landing, inside a folder, sidebar arrival, narrow window and sorting.</p>
<div class="cards">{cards}</div>
<section><h2>Side by side</h2><div class="tw"><table><thead><tr><th></th><th>A. Folder grid</th><th>B. Columns</th><th>C. Outline list</th></tr></thead><tbody>{tr}</tbody></table></div>
<p style="margin-top:16px">Recommendation: A, with B's columns as the ⌃⌘3 view in a second step. The reasons and a rough build plan are in decision.md at the packet root, one level up.</p></section>
</main></body></html>'''
open(os.path.join(OUT, "index.html"), "w").write(idx)
print("index ok")
