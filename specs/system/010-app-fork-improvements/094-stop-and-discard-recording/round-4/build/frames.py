#!/usr/bin/env python3
"""Writes the round-four frames as static HTML next to this folder.

Every menu here is the design system's Menu panel (v2), drawn in Inter and TranscriberTheme roles.
Only the macOS menu bar strip is native, because the system draws it. Reuses the round-three
helpers, which reuse round two's tokens. All names and titles are placeholders. Icons are
stand-ins, because the icon set is chosen separately.
"""
import importlib.util
from pathlib import Path

HERE = Path(__file__).resolve().parent
OUT = HERE.parent
spec = importlib.util.spec_from_file_location("r3", OUT.parent / "round-3" / "build" / "frames.py")
r3 = importlib.util.module_from_spec(spec)
spec.loader.exec_module(r3)
# The round-three page() writes to its module's OUT, so point it here before any page is written.
r3.OUT = OUT
SVG = r3.SVG
SVG.update({
    "mic": '<svg viewBox="0 0 12 12"><rect x="4" y="1.5" width="4" height="6" rx="2" stroke="currentColor" fill="none" stroke-width="1.2"/><path d="M2.5 6a3.5 3.5 0 0 0 7 0M6 9.5V11" stroke="currentColor" fill="none" stroke-width="1.2"/></svg>',
    "gear": '<svg viewBox="0 0 12 12"><circle cx="6" cy="6" r="2" stroke="currentColor" fill="none" stroke-width="1.2"/><path d="M6 1v1.5M6 9.5V11M1 6h1.5M9.5 6H11M2.5 2.5l1 1M8.5 8.5l1 1M2.5 9.5l1-1M8.5 3.5l1-1" stroke="currentColor" stroke-width="1.1"/></svg>',
    "clock": '<svg viewBox="0 0 12 12"><circle cx="6" cy="6" r="4.5" stroke="currentColor" fill="none" stroke-width="1.2"/><path d="M6 3.5V6l1.8 1.2" stroke="currentColor" fill="none" stroke-width="1.2"/></svg>',
    "cal": '<svg viewBox="0 0 12 12"><rect x="1.5" y="2.5" width="9" height="8" rx="1.5" stroke="currentColor" fill="none" stroke-width="1.2"/><path d="M1.5 5h9M4 1.5v2M8 1.5v2" stroke="currentColor" stroke-width="1.1"/></svg>',
    "power": '<svg viewBox="0 0 12 12"><path d="M6 1.5V6M3.2 3.3a4 4 0 1 0 5.6 0" stroke="currentColor" fill="none" stroke-width="1.2"/></svg>',
    "cloud": '<svg viewBox="0 0 12 12"><path d="M3.5 9.5h5.2a2.3 2.3 0 0 0 .3-4.6A3 3 0 0 0 3.3 5.6 2 2 0 0 0 3.5 9.5z" stroke="currentColor" fill="none" stroke-width="1.1"/></svg>',
    "globe": '<svg viewBox="0 0 12 12"><circle cx="6" cy="6" r="4.5" stroke="currentColor" fill="none" stroke-width="1.1"/><path d="M1.5 6h9M6 1.5c-2.4 2.6-2.4 6.4 0 9M6 1.5c2.4 2.6 2.4 6.4 0 9" stroke="currentColor" fill="none" stroke-width="1"/></svg>',
    "chip": '<svg viewBox="0 0 12 12"><rect x="3" y="3" width="6" height="6" rx="1" stroke="currentColor" fill="none" stroke-width="1.2"/><path d="M4.5 1v2M7.5 1v2M4.5 9v2M7.5 9v2M1 4.5h2M1 7.5h2M9 4.5h2M9 7.5h2" stroke="currentColor" stroke-width="1"/></svg>',
})

EXTRA = """
.panel.list{width:auto;min-width:220px;max-width:330px}
.row .ic{flex:none}
.row .t{flex:1 0 auto}
.row .val{min-width:0;overflow:hidden;text-overflow:ellipsis;flex:0 1 auto}
.row .mk{width:14px;display:flex;justify-content:center;color:var(--mist);flex:none;margin-right:-4px}
.row .mk svg{width:10px;height:10px}
.row .val{color:var(--t3);font-weight:400;margin-left:12px;white-space:nowrap}
.row.back{height:28px;color:var(--t2);font-size:11px;font-weight:500;gap:8px}
.row.back .bk{color:var(--t3);font-size:13px;width:14px;display:flex;justify-content:center}
.row.outline{box-shadow:inset 0 0 0 1px var(--mist)}
.tts{position:absolute;font-family:Inter;font-size:11px;color:var(--amber);white-space:nowrap}
/* menu bar, drawn by the system */
.mb{height:26px;background:rgba(30,30,32,.92);display:flex;align-items:center;padding:0 14px;gap:18px;
  font-family:-apple-system,system-ui;font-size:13px;color:rgba(255,255,255,.92);border-radius:10px 10px 0 0}
.mb .app{font-weight:700}
.mb .right{margin-left:auto;display:flex;gap:14px;align-items:center}
.mb .stat{display:inline-flex;align-items:center;gap:5px;padding:2px 7px;border-radius:5px}
.mb .stat.on{background:rgba(255,255,255,.22)}
.mb .dot{width:7px;height:7px;border-radius:50%;background:var(--coral)}
.desk3{background:linear-gradient(160deg,#1d2230,#14161c 60%);border-radius:10px;width:100%;position:relative}
.floor{position:relative;padding:4px 18px 26px}
.pin{position:absolute;font-family:Inter;font-size:10.5px;color:var(--t2);line-height:1.35}
.pin b{color:var(--amber);font-weight:600}
/* popup trigger */
.pu{height:28px;display:inline-flex;align-items:center;gap:8px;padding:0 8px 0 10px;background:var(--surface);
  border:1px solid var(--listborder);border-radius:7px;font-size:13px;color:var(--t1);box-shadow:inset 0 1px 0 rgba(255,255,255,.07)}
.pu .ind{margin-left:auto;color:var(--t3);font-size:9px;line-height:1;display:flex;flex-direction:column;align-items:center}
.pu.hov{background:var(--hover)}
.pu.open,.pu.focus{background:var(--selected)} .pu.open .ind{color:var(--t2)}
.pu.dis{color:var(--t3)} .pu.dis .ind{color:var(--iron)}
.pd{height:26px;display:inline-flex;align-items:center;gap:6px;padding:0 10px;border-radius:13px;background:var(--surface);
  border:1px solid var(--listborder);font-size:12px;font-weight:500;color:var(--t1)}
.pd .ind{color:var(--t3);font-size:9px}
/* settings window */
.win{background:var(--base);border:1px solid var(--border);border-radius:12px;width:100%;position:relative}
.wtb{height:38px;border-bottom:1px solid var(--hairline);display:flex;align-items:center;padding:0 14px;gap:7px}
.wtb i{width:11px;height:11px;border-radius:50%;background:#3a3a3c;display:inline-block}
.wtb span{margin-left:12px;font-weight:600;font-size:13px}
.srow{display:flex;align-items:center;padding:12px 18px;border-bottom:1px solid var(--hairline);gap:18px}
.srow .l{flex:1}
.srow .l b{display:block;font-weight:500;font-size:13px}
.srow .l span{display:block;color:var(--t3);font-size:12px;margin-top:2px}
.sw{width:30px;height:18px;border-radius:9px;background:var(--green);position:relative}
.sw:after{content:"";position:absolute;right:2px;top:2px;width:14px;height:14px;border-radius:50%;background:#fff}
/* meetings list */
.ml{background:var(--base);border:1px solid var(--border);border-radius:12px;width:100%;position:relative;padding:8px}
.mlh{color:var(--t3);font-size:11px;font-weight:500;padding:8px 10px 4px}
.mr{height:44px;display:flex;align-items:center;gap:12px;padding:0 12px;border-radius:8px}
.mr .ti{flex:1}
.mr .ti b{display:block;font-weight:500;font-size:13px}
.mr .ti span{color:var(--t3);font-size:11.5px}
.mr .tm{color:var(--t3);font-size:12px}
.mr.ctx{box-shadow:inset 0 0 0 1px var(--mist)}
.cursor{position:absolute;width:14px;height:20px}
/* tree and keys */
.tree{font-family:ui-monospace,Menlo,monospace;font-size:11px;color:var(--t2);line-height:1.6;background:var(--raised);
  border:1px solid var(--listborder);border-radius:10px;padding:10px 12px;white-space:pre}
.tree b{color:var(--green);font-weight:500}
.keys{width:100%;border-collapse:collapse;font-size:11.5px}
.keys td{border-bottom:1px solid var(--hairline);padding:5px 6px;color:var(--t2);vertical-align:top}
.keys td:first-child{color:var(--t1);width:120px;white-space:nowrap}
.sheet{display:grid;grid-template-columns:repeat(3,1fr);gap:22px 26px;align-items:start}
.cell .lab{margin-bottom:10px}
.stack{display:flex;flex-direction:column;gap:10px;align-items:flex-start}
.stack .st{display:flex;align-items:center;gap:12px;font-size:11px;color:var(--t3)}
.stack .st .pu{width:170px}
"""
r3.CSS = r3.CSS + EXTRA
CSS = r3.CSS
CHECK = SVG["check"]
DASH = '<svg viewBox="0 0 12 12"><path d="M2.5 6h7" stroke="currentColor" stroke-width="1.6"/></svg>'


def row(icon, title, key=None, kind="", chev=False, mark=None, marked=False, val=None):
    """A v2 row. marked=True reserves the mark column, mark is 'on' or 'mixed'."""
    mk = ""
    if marked:
        glyph = CHECK if mark == "on" else DASH if mark == "mixed" else ""
        mk = f'<span class="mk">{glyph}</span>'
    ic = f'<span class="ic">{SVG[icon]}</span>'
    v = f'<span class="val">{val}</span>' if val else ""
    cap = f'<span class="cap">{key}</span>' if key else ""
    ch = '<span class="chev">›</span>' if chev else ""
    return f'<div class="row {kind}">{mk}{ic}<span class="t">{title}</span>{v}{cap}{ch}</div>'


def back(title):
    return f'<div class="row back"><span class="bk">‹</span><span>{title}</span></div>'


def panel(query, sections, width=None, cls="", top=None):
    body = [top] if top else []
    for i, (title, rows) in enumerate(sections):
        if i:
            body.append('<div class="rule"></div>')
        if title:
            body.append(f'<div class="sec">{title}</div>')
        body.extend(rows)
    q = f'<div class="q">{query}</div>' if query is not None else ""
    style = f' style="width:{width}px"' if width else ""
    return f'<div class="panel {cls}"{style}>{q}<div class="body">{"".join(body)}</div></div>'


def pu(value, state="", width=None):
    w = f' style="width:{width}px"' if width else ""
    return f'<span class="pu {state}"{w}>{value}<span class="ind">▴<br>▾</span></span>'


card, side, page = r3.card, r3.side, r3.page

CURSOR = ('<svg class="cursor" viewBox="0 0 14 20"><path d="M1 1v15l4-4 3 7 2.5-1-3-7h5.5z" fill="#fff" stroke="#000" stroke-width="1"/></svg>')


# ---------------------------------------------------------------- 01 status bar panel
def status_panel():
    root = panel(None, [
        ("Upcoming", [row("cal", "Halvik launch standup", val="10:30", chev=True)]),
        (None, [row("open", "Open Skilled Transcriber")]),
        (None, [row("stop", "Stop meeting recording", kind="sel", key="↵"), row("pause", "Pause meeting recording"),
                row("screen", "Record screen…")]),
        (None, [row("bin", "Stop and discard recording…", kind="destr")]),
        (None, [row("clock", "Recent dictations", chev=True)]),
        (None, [row("mic", "Dictation model", val="Parakeet v3", chev=True), row("spark", "Cleanup model", val="Gemma 4 E2B", chev=True),
                row("notes", "Meeting summary backend", val="Claude Code", chev=True)]),
        (None, [row("clock", "Time Turner", val="On", chev=True)]),
        (None, [row("gear", "Settings…"), row("spark", "What's new in Skilled Transcriber"), row("regen", "Check for updates…")]),
        (None, [row("power", "Quit Skilled Transcriber")]),
    ], width=330)
    dictation = panel(None, [
        ("On this Mac", [row("chip", "Apple Speech", marked=True), row("chip", "Parakeet v3", marked=True, mark="on"),
                         row("chip", "Whisper Large v3 Turbo", marked=True, kind="sel", key="↵")]),
        ("OpenAI", [row("cloud", "gpt-4o-mini-transcribe", marked=True), row("cloud", "gpt-4o-transcribe", marked=True)]),
        ("OpenRouter", [row("cloud", "Model A", marked=True), row("cloud", "Model B", marked=True)]),
        (None, [row("gear", "Configure in Settings…", marked=True)]),
    ], width=300, top=back("Dictation model"))
    cleanup = panel(None, [
        ("On this Mac", [row("chip", "Gemma 4 E2B", marked=True, mark="on")]),
        ("Hosted", [row("cloud", "Anthropic", marked=True, chev=True), row("cloud", "OpenAI", marked=True, chev=True, kind="sel", key="↵")]),
        (None, [row("gear", "Cleanup settings…", marked=True)]),
        (None, [row("power", "Turn off cleanup", marked=True)]),
    ], width=300, top=back("Cleanup model"))
    provider = panel(None, [
        ("OpenAI", [row("cloud", "Model C", marked=True, kind="sel", key="↵"), row("cloud", "Model D", marked=True)]),
        (None, [row("gear", "Configure in Settings…", marked=True)]),
    ], width=300, top=back("Cleanup model › OpenAI"))
    bar = ('<div class="mb"><span>&#63743;</span><span class="app">Notes App</span><span>File</span><span>Edit</span><span>View</span>'
           '<div class="right"><span class="stat on"><span class="dot"></span>12:04</span><span>Wi‑Fi</span><span>Wed 10:12</span></div></div>')
    stage = (f'<div class="desk3">{bar}<div class="floor" style="height:640px">'
             f'<div style="position:absolute;right:8px;top:4px">{root}</div>'
             f'<div class="pin" style="right:372px;top:6px;width:200px;text-align:right"><b>4 pt under the menu bar.</b> Left edge on the status item, here clamped 8 pt inside the right edge of the clicked item\'s screen. The item stays pressed while open.</div>'
             f'<div class="pin" style="right:372px;top:120px;width:200px;text-align:right"><b>No app activation.</b> The front app keeps its menu bar and key window. The panel takes the keyboard at once.</div>'
             f'<div class="pin" style="right:372px;top:300px;width:200px;text-align:right"><b>Value on the row</b> replaces the cascade\'s hover preview. → or a click opens the page.</div>'
             f'<div class="pin" style="right:372px;top:470px;width:200px;text-align:right"><b>Closes on</b> a second click, Escape, a click in any other app or status item, a leaf row, a space or screen change, sleep.</div>'
             f'</div></div>')
    c1 = card("Status bar panel, root page while recording", "status-bar-controller.swift:127 drops statusItem.menu", "Design system",
              stage, "The menu bar strip is the system's. The status item and its recording dot are the app's existing button. "
              "Everything under it is the Menu panel in a borderless, non-activating NSPanel at the pop-up menu level that joins every space, full-screen ones included. "
              "Sentence case, since it is now the app's own surface. No key caps (R14). Order as round three N6, recording block as round two.")
    pages = (f'<div class="ba3">{side("PAGE: DICTATION MODEL", dictation, True, "Radio group per provider. The mark column replaces the old check prefix in the title, icons stay. Back row, ← or Escape returns.")}'
             f'{side("PAGE: CLEANUP MODEL", cleanup, True, "Choosing a model leads. Turning cleanup off sits last and apart. A provider row drills in one more level.")}'
             f'{side("PAGE: CLEANUP MODEL › OPENAI", provider, True, "Second and last level. The panel keeps its width and its top edge, only the height changes.")}</div>')
    c2 = card("Submenus as drill-in pages", "the four model and backend submenus become pages of the same panel", "Design system", pages,
              "Drill-in, not cascading: one window, one focus, one VoiceOver list, and no flip at the right screen edge. Model names are public product names or placeholders.",
              "stage desk2")
    page("01-status-bar-panel.html", "Status bar panel with submenus",
         "The status item opens a custom Menu panel instead of an NSMenu. Placeholder meeting title.", c1 + c2)


# ---------------------------------------------------------------- 02 pop-up button in a settings row
def popup_settings():
    def win(open_):
        rows = [
            ('Summary language', 'The language of generated meeting notes.', pu("Same as meeting", width=190)),
            ('Meeting summary backend', 'Which model writes the notes after a meeting.', pu("Claude Code", "open" if open_ else "", width=190)),
            ('Keep audio recordings', 'Delete the audio after this long. Notes stay.', pu("30 days", width=190)),
            ('Auto-record calendar meetings', 'Start recording when a calendar meeting begins.', '<span class="sw"></span>'),
        ]
        body = "".join(f'<div class="srow"><div class="l"><b>{a}</b><span>{b}</span></div>{c}</div>' for a, b, c in rows)
        over = ""
        if open_:
            lst = panel(None, [
                ("On this Mac", [row("chip", "Apple Intelligence", marked=True), row("chip", "Local model", marked=True)]),
                ("Hosted", [row("cloud", "Claude Code", marked=True, mark="on", kind="sel", key="↵"), row("cloud", "OpenAI", marked=True),
                            row("cloud", "OpenRouter", marked=True)]),
                (None, [row("gear", "Configure providers…", marked=True)]),
            ], width=232, cls="list")
            over = f'<div style="position:absolute;right:30px;top:-18px">{lst}</div>'
        return (f'<div class="win"><div class="wtb"><i></i><i></i><i></i><span>Meetings</span></div>{body}{over}'
                f'<div style="height:{60 if open_ else 20}px"></div></div>')
    c = card("Pop-up button in a settings row", "replaces FixedWidthPopUp, settings-view.swift:4085", "Design system",
             f'<div class="ba">{side("CLOSED", win(False), True, "The closed control shows the current value, the up and down indicator says it is a choice. 28 high, surfacePrimary fill, listBorder edge, corner 7.")}'
             f'{side("OPEN", win(True), True, "The list opens with the chosen row over the trigger, its title on the trigger title line, as NSPopUpButton does. It may extend past the window, since it is its own child window.")}</div>',
             "Space, Return, ↑ or ↓ open it. Type-to-select works on the open list. Selection reports an index, as FixedWidthPopUp does. Settings names are placeholders shaped like the real ones.",
             "stage desk2")
    page("02-popup-button.html", "Pop-up button: closed and open",
         "A settings row from the Meetings pane, as packet 093's settings window would hold it.", c)


# ---------------------------------------------------------------- 03 right-click context menu on a meeting row
def context_menu():
    meetings = [("Zorvane quarterly planning", "Client projects · 42 min", "Today 09:00", ""),
                ("Halvik launch standup", "Internal · 18 min", "Today 08:30", "ctx"),
                ("Brightwell design review", "Client projects / Onboarding · 55 min", "Yesterday", ""),
                ("Oduya hiring sync", "Unfiled · 25 min", "Yesterday", ""),
                ("Pelican roadmap walkthrough", "Internal · 61 min", "Mon", "")]
    rows = "".join(f'<div class="mr {c}"><span class="ic" style="color:var(--t3)">{SVG["notes"]}</span><div class="ti"><b>{a}</b><span>{b}</span></div><span class="tm">{t}</span></div>'
                   for a, b, t, c in meetings)
    menu = panel(None, [
        ("Halvik launch standup", [row("open", "Open notes", "↵", kind="sel"), row("copy", "Copy notes", "⇧⌘C")]),
        (None, [row("rename", "Rename…", "⌘R"), row("folder", "Move to folder", "⇧⌘M", chev=True), row("people", "Edit people…", "⇧⌘P")]),
        (None, [row("trash", "Delete meeting…", "⌃X", kind="destr")]),
    ])
    typed = panel("hal", [
        ("Halvik launch standup", [row("folder", "Move to folder", "⇧⌘M", chev=True, kind="sel")]),
    ])
    lst = (f'<div class="ml"><div class="mlh">Today</div>{rows}'
           f'<div style="position:absolute;left:330px;top:96px">{CURSOR}</div>'
           f'<div style="position:absolute;left:336px;top:104px">{menu}</div><div style="height:130px"></div></div>')
    c = card("Right-click on a meeting row", "X1, meetings-view.swift:1220", "Design system",
             f'<div class="ba" style="grid-template-columns:1fr;max-width:640px">{side("CONTEXT MENU AT THE POINTER", lst, True, "Top-left corner at the pointer. The row keeps a Mist outline while its menu is open. The first header names the meeting, later sections drop their headers.")}'
             f'{side("AFTER TYPING “hal”", typed, True, "The first typed character reveals the filter field. Without typing, the context menu shows no field, so it reads as a menu.")}</div>',
             "Sections are P1's meeting sections for a finished meeting, so the menu and the Command-K panel never disagree (R13). It opens in the floating host and flips up or left at the window edge. Meeting titles are placeholders.",
             "stage desk2")
    page("03-context-menu.html", "Right-click context menu on a meeting row",
         "Secondary click, Control-click, ⇧F10, the context-menu key or VoiceOver Show menu.", c)


# ---------------------------------------------------------------- 04 picker with a radio group
def radio_picker():
    chip = '<span class="pd">All meetings <span class="ind">▾</span></span>'
    scope = panel(None, [
        ("Show", [row("tray", "All meetings", marked=True, mark="on"), row("folder", "Client projects", marked=True),
                  row("folder", "Client projects / Onboarding", marked=True), row("folder", "Internal", marked=True)]),
        ("Activity", [row("tray", "All", marked=True, mark="on"), row("wave", "Dictations", marked=True), row("rename", "Cotypist", marked=True),
                      row("spark", "Quill", marked=True), row("screen", "Vidshots", marked=True)]),
        ("Group by", [row("cal", "Date", marked=True, mark="on", kind="sel", key="↵"), row("folder", "Folder", marked=True, key="⌥⌘G")]),
        (None, [row("people", "Show people", marked=True)]),
    ], cls="list", width=280)
    langs = panel(None, [
        (None, [row("globe", "Automatic", marked=True)]),
        (None, [row("globe", "English", marked=True, mark="on"), row("globe", "Estonian", marked=True), row("globe", "Faroese", marked=True),
                row("globe", "Nepali", marked=True, kind="sel", key="↵"), row("globe", "Norwegian", marked=True),
                row("globe", "Occitan", marked=True)]),
    ], cls="list", width=240)
    lang_trigger = pu("English", "open", 240)
    c1 = card("Meetings scope chip with radio groups", "C1, meetings-view.swift:959", "Design system",
              f'<div class="ba"><div class="col">{side("PULL-DOWN: CHIP", chip, True)}<div style="height:8px"></div>{scope}</div>'
              f'<div class="anno" style="padding-top:28px"><b>Three radio groups, one per header.</b> Each has exactly one row on. The mark column sits in front of the icon slot, so a chosen folder keeps its folder icon, which round three\'s icon swap lost. '
              f'<br><br><b>Order</b> is round three\'s C1: what to show, then activity, then how to arrange it, then navigation. Group by rows drop the repeated prefix. '
              f'<br><br><b>VoiceOver</b> reads the chosen row as “Date, checked, menu item, 1 of 2” and the chip as a menu button.</div></div>',
              "Folder names are placeholders.", "stage desk2")
    c2 = card("Language picker with type-to-select", "K2, models-view.swift:1602", "Design system",
              f'<div class="ba"><div class="col">{side("POP-UP: OPEN, PERSON TYPED “ne”", "", True)}'
              f'<div style="position:relative;height:250px;width:240px"><div style="position:absolute;left:0;top:49px">{lang_trigger}</div>'
              f'<div style="position:absolute;left:0;top:0">{langs}</div><div class="tts" style="left:250px;top:150px">typed “ne” → Nepali</div>'
              f'<div class="tts" style="left:250px;top:55px;color:var(--t3)">chosen row over the trigger</div></div></div>'
              f'<div class="anno" style="padding-top:28px"><b>Automatic leads</b> in its own group (R8), then about 100 languages A to Z. '
              f'<br><br><b>Type-to-select:</b> letters typed within one second form a prefix and move the highlight to the first match. Nothing is drawn for the prefix, as in a native menu. The amber note is an annotation only. '
              f'<br><br>The list opened with English, the chosen row, over the trigger, which it now hides. English keeps its check while the highlight moves. Return picks Nepali.</div></div>',
              "Language names are real. The list is cut to seven rows for the frame.", "stage desk2")
    page("04-radio-picker.html", "Pickers with radio groups",
         "A pull-down chip and a pop-up picker, both opening the List variant.", c1 + c2)


# ---------------------------------------------------------------- 05 component sheet
def sheet():
    states = ('<div class="stack">'
              + "".join(f'<div class="st">{pu("Claude Code", s)}<span>{n}</span></div>' for s, n in
                        [("", "Rest"), ("hov", "Hover: backgroundHover"), ("focus", "Keyboard focus: selection plate"),
                         ("open", "Open: plate, brighter indicator"), ("dis", "Disabled: textTertiary")])
              + '<div class="st"><span class="pd">Last 7 days <span class="ind">▾</span></span><span>Pull-down: chevron down</span></div></div>')
    marks = panel(None, [
        ("Playback speed", [row("blank", "0.75×", marked=True), row("blank", "1×", marked=True, mark="on"), row("blank", "1.5×", marked=True, kind="sel", key="↵"), row("blank", "2×", marked=True)]),
        ("Show", [row("tray", "Replacements", marked=True, mark="on"), row("tray", "Plain words", marked=True, mark="on"), row("tray", "Suggestions", marked=True)]),
        ("Marked words", [row("folder", "Client terms", marked=True, mark="mixed")]),
    ], cls="list", width=250)
    drill = panel(None, [
        (None, [row("notes", "Notes as PDF…", kind="sel", key="↵"), row("notes", "Notes as Markdown…"), row("copy", "Full meeting as PDF…")]),
    ], width=270, top=back("Export"))
    valrow = panel(None, [
        (None, [row("mic", "Dictation model", val="Parakeet v3", chev=True, kind="sel"), row("spark", "Cleanup model", val="Off", chev=True),
                row("wave", "Playback speed", val="1×", chev=True)]),
    ], width=300)
    ctx = panel("tem", [("Zorvane quarterly planning", [row("template", "Change template", "⌘T", chev=True, kind="sel")])], width=300)
    tree = ('<div class="tree"><b>AXPopUpButton</b>  “Meeting summary backend”, value “Claude Code”\n'
            '└ <b>AXMenu</b>  “Meeting summary backend”, 6 items\n'
            '   ├ AXStaticText  “On this Mac”\n'
            '   ├ <b>AXMenuItem</b>  “Apple Intelligence”\n'
            '   ├ <b>AXMenuItem</b>  “Local model”\n'
            '   ├ AXStaticText  “Hosted”\n'
            '   ├ <b>AXMenuItem</b>  “Claude Code”  markChar ✓\n'
            '   ├ <b>AXMenuItem</b>  “OpenAI”, “OpenRouter”\n'
            '   └ <b>AXMenuItem</b>  “Configure providers…”\n'
            'A row with a page adds a submenu child, and VoiceOver\nsays “submenu”.\n'
            'Notifications: menu opened, focused element changed,\nmenu closed. Actions: press, showMenu.</div>')
    keys = [("↑ ↓", "Move, skip disabled rows, wrap"), ("⌥↑ ⌥↓ Home End", "First or last row"), ("Page Up, Down", "One visible page"),
            ("Return Enter Space", "Run, open page or flip mark"), ("→", "Open the row's page"), ("←", "Back one page"),
            ("Escape ⌘.", "Back, or close on the root"), ("Tab", "Ignored, focus stays in the menu"),
            ("Letters", "Filter if a field shows, else type-to-select"), ("Shown key", "Runs that row while open")]
    ktab = '<table class="keys">' + "".join(f"<tr><td>{a}</td><td>{b}</td></tr>" for a, b in keys) + "</table>"
    mspec = [("Mark column", "14 wide, gap 6 to the icon slot, on every row once any row can be marked"),
             ("On", "checkmark 10 semibold, accentText Mist"), ("Mixed", "minus 10 semibold, accentText"),
             ("Back row", "28 high, chevron.left, page title in metadata textSecondary"),
             ("Value on row", "textTertiary, regular, before the chevron"),
             ("Pop-up", "28 high, surfacePrimary, listBorder, corner 7, up and down indicator"),
             ("Host", "Borderless child NSPanel at pop-up menu level, non-activating, key")]
    stab = '<table class="spec">' + "".join(f"<tr><td>{a}</td><td>{b}</td></tr>" for a, b in mspec) + "</table>"
    cells = [
        ("TRIGGERS", states), ("MARK COLUMN: RADIO, CHECKBOX, MIXED", marks), ("DRILL-IN PAGE WITH BACK ROW", drill),
        ("VALUE ON A ROW", valrow), ("CONTEXT, FIELD REVEALED BY TYPING", ctx), ("ACCESSIBILITY TREE", tree),
        ("KEYBOARD", ktab), ("NEW VALUES", stab),
    ]
    body = "".join(f'<div class="cell"><div class="lab after">{a}</div>{b}</div>' for a, b in cells)
    c = card("Menu panel v2", "additions to round three's Menu panel", "Design system", f'<div class="sheet">{body}</div>',
             "Rows, plate, key caps, headers, separators, destructive and disabled ink are round three's. New here: the mark column, the back row, value on a row, "
             "the two triggers, the floating host, keyboard and menu roles. Meeting titles and tag names are placeholders.")
    page("05-menu-panel-v2-sheet.html", "Design system: Menu panel v2", "Proposed update to app/design-system. Values are TranscriberTheme roles.", c)


def index():
    frames = [("01-status-bar-panel", "Status bar panel with submenus"), ("02-popup-button", "Pop-up button, closed and open"),
              ("03-context-menu", "Right-click context menu on a meeting row"), ("04-radio-picker", "Pickers with radio groups"),
              ("05-menu-panel-v2-sheet", "Menu panel v2 component sheet")]
    body = "".join(f'<div class="card"><div class="card-head"><b>{i+1}. {t}</b><span><a style="color:var(--t2)" href="{n}.html">{n}.html</a></span></div>'
                   f'<div class="stage"><img src="{n}.png" style="width:100%;border-radius:8px"></div></div>' for i, (n, t) in enumerate(frames))
    page("index.html", "Dropdowns and menus, round four: custom everywhere",
         "Every dropdown becomes the Menu panel. Only the menu bar's own menus stay native. Spec in menu-panel-v2.md, row map in conversion-map.md.", body)


if __name__ == "__main__":
    status_panel(); popup_settings(); context_menu(); radio_picker(); sheet(); index()
    print("wrote", sorted(p.name for p in OUT.glob("*.html")))
