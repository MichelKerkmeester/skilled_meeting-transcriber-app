#!/usr/bin/env python3
"""Writes the round-three frames as static HTML next to this folder.

Reuses round two's tokens and drawing helpers, so both rounds look the same:
- native: what AppKit draws (NSMenu, SwiftUI Menu). System font and metrics. The blue
  highlight stands for the person's system accent, which the app does not set.
- design system: what the app draws itself (TranscriberActionPanel). Inter and TranscriberTheme roles.
All names and titles are placeholders.
"""
import importlib.util
from pathlib import Path

HERE = Path(__file__).resolve().parent
OUT = HERE.parent
spec = importlib.util.spec_from_file_location("r2", HERE.parent.parent / "round-2" / "build" / "frames.py")
r2 = importlib.util.module_from_spec(spec)
spec.loader.exec_module(r2)

SVG = dict(r2.SVG)
SVG.update({
    "check": '<svg viewBox="0 0 12 12"><path d="M2 6.5l2.6 2.5L10 3" stroke="currentColor" fill="none" stroke-width="1.5"/></svg>',
    "tray": '<svg viewBox="0 0 12 12"><path d="M1.5 7h3l.5 1.5h2L7.5 7h3M1.5 7l1.5-4.5h6L10.5 7v3h-9z" stroke="currentColor" fill="none" stroke-width="1.1"/></svg>',
    "fplus": '<svg viewBox="0 0 12 12"><path d="M1.5 3h3l1 1h5v5.5h-9z" stroke="currentColor" fill="none" stroke-width="1.2"/><path d="M6 5.5v3M4.5 7h3" stroke="currentColor" stroke-width="1.1"/></svg>',
    "export": '<svg viewBox="0 0 12 12"><path d="M6 1.5v6M3.5 4L6 1.5 8.5 4M2 7v3.5h8V7" stroke="currentColor" fill="none" stroke-width="1.2"/></svg>',
    "spark": '<svg viewBox="0 0 12 12"><path d="M6 1l1.2 3.8L11 6 7.2 7.2 6 11 4.8 7.2 1 6l3.8-1.2z" stroke="currentColor" fill="none" stroke-width="1"/></svg>',
    "wave": '<svg viewBox="0 0 12 12"><path d="M1.5 6h1M3.5 4v4M5.5 2v8M7.5 3.5v5M9.5 5v2" stroke="currentColor" stroke-width="1.2"/></svg>',
    "regen": '<svg viewBox="0 0 12 12"><path d="M10 6a4 4 0 1 1-1.2-2.8M10 1.5v2.5H7.5" stroke="currentColor" fill="none" stroke-width="1.2"/></svg>',
    "finder": '<svg viewBox="0 0 12 12"><rect x="1.5" y="2" width="9" height="8" rx="1.5" stroke="currentColor" fill="none" stroke-width="1.2"/><path d="M6 2v8" stroke="currentColor" stroke-width="1"/></svg>',
    "up": '<svg viewBox="0 0 12 12"><path d="M6 10V2M3 5l3-3 3 3" stroke="currentColor" fill="none" stroke-width="1.2"/></svg>',
    "blank": '<svg viewBox="0 0 12 12"></svg>',
})
r2.SVG.update(SVG)

EXTRA = """
.ba{display:grid;grid-template-columns:1fr 1fr;gap:20px}
.ba3{display:grid;grid-template-columns:repeat(3,1fr);gap:20px}
.lab{font-family:Inter;font-size:11px;font-weight:600;letter-spacing:.04em;color:var(--t3);margin-bottom:10px}
.lab.after{color:var(--green)}
.col{display:flex;flex-direction:column;align-items:flex-start}
.stage.desk2{background:#16181c;border-radius:10px;margin:16px;padding:20px;justify-content:flex-start}
.nm{position:static;min-width:230px}
.ni .ck{position:absolute;margin-left:-14px;font-size:12px}
.ni{position:relative}
.ni .nic{width:16px;margin-right:7px;opacity:.75;display:inline-flex}
.ni .nic svg{width:13px;height:13px}
.ni .tck{margin-left:auto;padding-left:20px}
.ni.hdr2{color:rgba(255,255,255,.5);font-size:11px;font-weight:600;height:20px}
.chev{color:var(--t3);font-size:12px;margin-left:6px}
.row .ic.mist{color:var(--mist)}
.pop{background:rgba(40,40,42,.96);border:.5px solid rgba(255,255,255,.2);border-radius:12px;padding:8px;width:270px;position:relative}
.pop:before{content:"";position:absolute;top:-6px;left:40px;width:12px;height:12px;background:rgba(40,40,42,.96);
  border-left:.5px solid rgba(255,255,255,.2);border-top:.5px solid rgba(255,255,255,.2);transform:rotate(45deg)}
.prow{display:flex;align-items:center;gap:8px;padding:6px 8px;border-radius:8px;font-family:Inter;font-size:13px;color:var(--t1)}
.prow .pi{width:16px;color:var(--t2);display:flex}
.prow .pi svg{width:11px;height:11px}
.prow.hov{background:var(--surface)}
.prow .pc{margin-left:auto;color:var(--mist)}
.prow .pc svg{width:10px;height:10px}
.psep{height:1px;background:rgba(255,255,255,.11);margin:4px 0}
.callout{font-family:Inter;font-size:11px;color:var(--amber);margin-top:8px;line-height:1.45;max-width:330px}
.spec{width:100%;border-collapse:collapse;font-size:12px}
.spec td{border-bottom:1px solid var(--hairline);padding:6px 8px;color:var(--t2);vertical-align:top}
.spec td:first-child{color:var(--t1);font-weight:500;width:150px}
.anno{font-family:Inter;font-size:11px;color:var(--t3);line-height:1.5}
.anno b{color:var(--t1)}
.ai{width:230px;background:var(--raised);border:1px solid var(--listborder);border-radius:12px;padding:0}
.ai .r{height:32px;display:flex;align-items:center;padding:0 12px;font-size:12px}
.ai .r.on{background:var(--surface)}
"""
CSS = r2.BASE_CSS + EXTRA


def page(name, title, lede, body, grid="grid one"):
    html = (f'<!doctype html><html><head><meta charset="utf-8"><title>{title}</title>'
            f'<style>{CSS}</style></head><body><h1>{title}</h1><p class="lede">{lede}</p>'
            f'<div class="{grid}">{body}</div></body></html>')
    (OUT / name).write_text(html)


def card(title, sub, tag, stage, note, stage_cls="stage"):
    tagcls = "native" if tag.startswith("Native") else "ds"
    return (f'<div class="card"><div class="card-head"><b>{title}</b><span>{sub}</span>'
            f'<span class="tag {tagcls}">{tag}</span></div>'
            f'<div class="{stage_cls}">{stage}</div><div class="note">{note}</div></div>')


def ni(title, key="", kind="", sub=False, check=False, icon=None, tcheck=False):
    ck = '<span class="ck">✓</span>' if check else ""
    ic = f'<span class="nic">{SVG[icon]}</span>' if icon else ""
    k = f'<span class="k">{key}</span>' if key else ""
    s = '<span class="sub">›</span>' if sub else ""
    t = '<span class="tck">✓</span>' if tcheck else ""
    return f'<div class="ni {kind}">{ck}{ic}{title}{t}{k}{s}</div>'


def hdr(t):
    return f'<div class="ni hdr2">{t}</div>'


SEP = r2.SEP


def nmenu(items, width=240):
    return f'<div class="nmenu nm" style="min-width:{width}px">{"".join(items)}</div>'


def side(label, inner, after=False, note=""):
    n = f'<div class="callout">{note}</div>' if note else ""
    return f'<div class="col"><div class="lab {"after" if after else ""}">{label}</div>{inner}{n}</div>'


def row(icon, title, key=None, kind="", chev=False, mist=False):
    cap = f'<span class="cap">{key}</span>' if key else ""
    ch = '<span class="chev">›</span>' if chev else ""
    ic = "ic mist" if mist else "ic"
    return f'<div class="row {kind}"><span class="{ic}">{SVG[icon]}</span><span class="t">{title}</span>{cap}{ch}</div>'


def panel(query, sections, width=None):
    body = []
    for i, (title, rows) in enumerate(sections):
        if i:
            body.append('<div class="rule"></div>')
        if title:
            body.append(f'<div class="sec">{title}</div>')
        body.extend(rows)
    q = f'<div class="q">{query}</div>' if query is not None else ""
    style = f' style="width:{width}px"' if width else ""
    return f'<div class="panel"{style}>{q}<div class="body">{"".join(body)}</div></div>'


# ---------------------------------------------------------------- 01 meetings scope chip
def scope_chip():
    before = nmenu([
        ni("All meetings", icon="check"), SEP,
        ni("Client projects", icon="folder"), ni("Client projects / Onboarding", icon="folder"), ni("Internal", icon="folder"), SEP,
        hdr("Group by"), ni("Group by Date", icon="check", kind="hl"), ni("Group by Folder", icon="folder"), SEP,
        hdr("Activity"), ni("All", icon="tray"), ni("Dictations", icon="wave"), ni("Cotypist", icon="rename"),
        ni("Quill", icon="spark"), ni("Vidshots", icon="screen"), SEP,
        ni("People", icon="people"),
    ])
    after = nmenu([
        ni("All meetings", check=True, icon="tray"), ni("Client projects", icon="folder"),
        ni("Client projects / Onboarding", icon="folder"), ni("Internal", icon="folder"), SEP,
        hdr("Activity"), ni("All", icon="tray"), ni("Dictations", icon="wave"), ni("Cotypist", icon="rename"),
        ni("Quill", icon="spark"), ni("Vidshots", icon="screen"), SEP,
        hdr("Group by"), ni("Date", check=True, icon="blank", kind="hl"), ni("Folder", icon="folder"), SEP,
        ni("Show people", icon="people"),
    ])
    body = card("Meetings scope chip", "meetings-view.swift:959, the most used chip", "Native, SwiftUI Menu",
                f'<div class="ba">{side("BEFORE", before, note="The chosen row trades its icon for a checkmark, so a chosen folder loses its folder icon. Group by sits between the folder list and Activity, and every row repeats Group by.")}'
                f'{side("AFTER", after, True, note="What to show first (scope, then activity), how to arrange it second. The system checkmark column marks the choice through a Picker, so icons stay put. People is navigation and goes last.")}</div>',
                "Rules R1, R2, R10, R11. Highlight colour is the person's system accent, not set by the app.", "stage desk2")
    page("01-meetings-scope-chip.html", "Meetings scope chip: before and after",
         "Native SwiftUI menu drawn by AppKit. Only titles, order, headers and the chosen mark are the app's.", body)


# ---------------------------------------------------------------- 02 status bar submenus
def status_submenus():
    dict_before = nmenu([hdr("Local"), ni("✓ Parakeet v3"), ni("Whisper Large v3 Turbo"), ni("Apple Speech"), SEP,
                         hdr("OpenAI"), ni("gpt-4o-transcribe"), ni("gpt-4o-mini-transcribe"), SEP,
                         hdr("OpenRouter"), ni("Model B"), ni("Model A")], 230)
    dict_after = nmenu([hdr("On This Mac"), ni("Apple Speech"), ni("Parakeet v3", check=True, kind="hl"), ni("Whisper Large v3 Turbo"), SEP,
                        hdr("OpenAI"), ni("gpt-4o-mini-transcribe"), ni("gpt-4o-transcribe"), SEP,
                        hdr("OpenRouter"), ni("Model A"), ni("Model B"), SEP, ni("Configure in Settings…")], 230)
    clean_before = nmenu([ni("Turn Off Cleanup", kind="hl"), SEP, hdr("Local Models"), ni("Gemma 4 E2B", check=True), SEP,
                          hdr("Hosted &amp; Server Models"), ni("OpenAI", sub=True), ni("Anthropic", sub=True), SEP,
                          ni("Cleanup Settings…")], 230)
    clean_after = nmenu([hdr("On This Mac"), ni("Gemma 4 E2B", check=True), SEP, hdr("Hosted"), ni("Anthropic", sub=True),
                         ni("OpenAI", sub=True, kind="hl"), SEP, ni("Cleanup Settings…"), SEP, ni("Turn Off Cleanup")], 230)
    tt_before = nmenu([ni("Pause Capture", kind="hl"), ni("Turn Off Time Turner"), ni("Exclude “Notes App”"), SEP,
                       ni("Time Turner Settings…")], 230)
    tt_after = nmenu([ni("Pause Capture", kind="hl"), ni("Exclude “Notes App”"), SEP, ni("Time Turner Settings…"), SEP,
                      ni("Turn Off Time Turner")], 230)
    c1 = card("Dictation Model", "status-bar-controller.swift:225", "Native, NSMenu",
              f'<div class="ba">{side("BEFORE", dict_before, note="A text prefix stands in for the checkmark, so the chosen title shifts right. Peers keep catalog order.")}'
              f'{side("AFTER", dict_after, True, note="state = .on, peers A to Z inside each provider, and a closing Configure row.")}</div>',
              "R7, R9, R10, R11.", "stage desk2")
    c2 = card("Cleanup Model", "status-bar-controller.swift:347", "Native, NSMenu",
              f'<div class="ba">{side("BEFORE", clean_before, note="The row under the pointer when the submenu opens turns cleanup off.")}'
              f'{side("AFTER", clean_after, True, note="Choosing a model is the frequent act. Turning the feature off sits last and apart.")}</div>',
              "R2, R3 by analogy, R7.", "stage desk2")
    c3 = card("Time Turner", "status-bar-controller.swift:546", "Native, NSMenu",
              f'<div class="ba">{side("BEFORE", tt_before, note="A slip from Pause lands on Turn Off.")}'
              f'{side("AFTER", tt_after, True)}</div>', "R2, R3 by analogy.", "stage desk2")
    page("02-status-bar-submenus.html", "Status bar submenus: before and after",
         "The three status bar submenus with the most rule breaks. Model names are placeholders or public product names.", c1 + c2 + c3)


# ---------------------------------------------------------------- 03 folder pickers
def prow(icon, label, check=False, hov=False):
    c = f'<span class="pc">{SVG["check"]}</span>' if check else ""
    return f'<div class="prow {"hov" if hov else ""}"><span class="pi">{SVG[icon]}</span>{label}{c}</div>'


def folder_pickers():
    q1 = ('<div class="pop">' + prow("folder", "Client projects", True) + prow("folder", "Onboarding")
          + prow("folder", "Internal", hov=True) + '<div class="psep"></div>' + prow("fplus", "New Folder...") + '</div>')
    q2 = ('<div class="pop">' + prow("tray", "Unfiled") + '<div class="psep"></div>' + prow("folder", "Client projects", True)
          + prow("folder", "Client projects › Onboarding") + prow("folder", "Internal", hov=True) + '</div>')
    pp = panel("Move to folder…", [(None, [row("tray", "Unfiled"), row("check", "Client projects", mist=False),
                                           row("folder", "Client projects / Onboarding", kind="sel", key="↵"), row("folder", "Internal")]),
                                   (None, [row("fplus", "New folder…")])], width=300)
    after = panel(None, [("Move to folder", [row("tray", "Unfiled"), row("check", "Client projects", mist=True),
                                             row("folder", "Client projects / Onboarding", kind="sel", key="↵"),
                                             row("folder", "Internal")]),
                         (None, [row("fplus", "New folder…")])], width=300)
    before = (f'<div class="ba3">{side("BEFORE: PAGE HEADER PILL (Q1)", q1, note="No Unfiled row. Bare names. Three dots, title case. A click on the current folder unfiles it.")}'
              f'{side("BEFORE: LIST ROW (Q2)", q2, note="Unfiled first, breadcrumbs, trailing check. 28 point rows, quiet hover fill.")}'
              f'{side("BEFORE: PANEL PAGE (P1, P2)", pp, note="Unfiled, paths, the 32 point row, checkmark in the icon slot.")}</div>')
    c1 = card("Three folder pickers today", "meeting-detail-view.swift:1957, meeting-list-item-view.swift:210, meetings-view.swift:1453",
              "Design system and system popover", before, "Same job, three lists, three behaviours (inconsistency 12).")
    c2 = card("One folder picker", "Menu panel, list variant, opened by the pill and the row button", "Design system",
              f'<div class="ba">{side("AFTER", after, True, note="One list everywhere: Unfiled, then folders in tree order as paths, then a New folder row. The current folder is marked in Mist and a click on it does nothing.")}'
              f'<div class="anno" style="padding-top:22px"><b>Anatomy.</b> No filter field in the list variant. The first section header names the action. Width fits content from 220 to 330 points. Rows, plate, key caps and separators are the Command-K panel\'s, so the folder pages of P1 and P2 and the two popovers become one view.</div></div>',
              "R7, R8, R9, R13.")
    page("03-folder-pickers.html", "Folder pickers: three today, one proposed",
         "Folder names are placeholders.", c1 + c2)


# ---------------------------------------------------------------- 04 narrow meeting more actions
def narrow_actions():
    before = nmenu([ni("Template: Auto", icon="template", sub=True), ni("Regenerate Notes", icon="spark", sub=True),
                    ni("Re-transcribe", icon="wave", sub=True), ni("Edit Notes", icon="rename", kind="hl"), SEP,
                    ni("Show Recording", icon="folder"), ni("Delete Meeting", icon="trash")], 240)
    export_before = nmenu([ni("Export Notes", icon="notes"), ni("Export Full Meeting", icon="copy")], 220)
    after = panel("Search actions…", [
        ("Zorvane quarterly planning", [row("copy", "Copy notes", "↵", kind="sel"), row("notes", "Show transcript", "⌥⌘2"),
                                        row("ask", "Ask about this meeting", "⌘J")]),
        ("Notes", [row("export", "Export", "⌘E", chev=True), row("regen", "Regenerate notes", "⌘R"),
                   row("template", "Change template", "⌘T", chev=True), row("wave", "Re-transcribe", chev=True),
                   row("rename", "Edit notes", "⌥⌘E")]),
        ("Organize", [row("rename", "Rename…"), row("folder", "Move to folder", "⇧⌘M", chev=True),
                      row("finder", "Show recording in Finder")]),
        ("Delete", [row("trash", "Delete meeting…", "⌃X", kind="destr")]),
    ])
    body = card("Narrow meeting header", "meeting-detail-view.swift:1559 and :1596, shown below the narrow-window width",
                "Native and design system",
                f'<div class="ba"><div class="col">{side("BEFORE: MORE ACTIONS (M26)", before)}<div style="height:16px"></div>'
                f'{side("BEFORE: EXPORT (M25)", export_before, note="Title case inside the window, other names than the panel (Show Recording, Delete Meeting), Delete has no ellipsis and no separate group, and Rename, Move and Copy are missing.")}</div>'
                f'{side("AFTER: THE COMMAND-K PANEL (P2)", after, True, note="The narrow header shows the same Actions ⌘K button as the wide page. Rows that open a page show a chevron beside their key and drop the ellipsis. Shown for a finished meeting, so no recording rows.")}</div>',
                "R5, R6, R13. Meeting title is a placeholder.", "stage desk2")
    page("04-narrow-meeting-actions.html", "Narrow meeting header: before and after",
         "The second action menu of the meeting page, which only the narrow layout shows.", body)


# ---------------------------------------------------------------- 05 small menus
def small_menus():
    marks_b = nmenu([ni("All categories", icon="check"), ni("Dictation"), ni("Meetings"), ni("Cleanup", kind="hl")], 190)
    marks_a = nmenu([ni("All categories", check=True), SEP, ni("Cleanup", kind="hl"), ni("Dictation"), ni("Meetings")], 190)
    date_b = nmenu([ni("Today"), ni("Last 7 days", tcheck=True, kind="hl"), ni("Last 30 days"), ni("All time")], 190)
    date_a = nmenu([ni("Today"), ni("Last 7 days", check=True, kind="hl"), ni("Last 30 days"), ni("All time")], 190)
    c1 = card("Chosen marks", "models-view.swift:298 and activity-list-components.swift:447", "Native, SwiftUI Menu",
              f'<div class="ba"><div class="col">{side("BEFORE: MODELS CHIP (C3)", marks_b, note="Only the chosen row carries a label icon, so its title sits further right than its neighbours.")}<div style="height:14px"></div>'
              f'{side("BEFORE: DATE MENU (M1)", date_b, note="A trailing check, the only one among the native menus.")}</div>'
              f'<div class="col">{side("AFTER: MODELS CHIP", marks_a, True, note="A Picker draws the system checkmark column. The neutral choice leads, peers A to Z.")}<div style="height:14px"></div>'
              f'{side("AFTER: DATE MENU", date_a, True, note="Same column. Ranges stay short to long.")}</div></div>',
              "R7, R8, R11.", "stage desk2")
    side_b = panel(None, [("Client projects", [row("fplus", "New Subfolder", kind="sel", key="↵"), row("rename", "Rename"),
                                               row("up", "Move to Top Level")]), (None, [row("trash", "Delete", kind="destr")])], width=280)
    side_a = panel(None, [("Client projects", [row("fplus", "New subfolder", kind="sel", key="↵"), row("rename", "Rename"),
                                               row("up", "Move to top level")]), (None, [row("trash", "Delete folder…", kind="destr")])], width=280)
    c2 = card("Sidebar folder context menu (X9)", "sidebar-view.swift:605", "Design system",
              f'<div class="ba">{side("BEFORE", side_b, note="Title case in the app window, and a Delete that opens a confirmation shows no ellipsis.")}'
              f'{side("AFTER", side_a, True, note="Sentence case, and the ellipsis says a confirmation follows.")}</div>', "R5, R6.")
    plus_b = nmenu([ni("Attach files…", icon="notes"), ni("Choose meetings…", icon="template"), ni("@ Attach a meeting…", icon="ask"),
                    ni("Prepare a question…", icon="spark", sub=True), ni("Skills…", icon="spark", sub=True, kind="hl")], 230)
    plus_a = nmenu([ni("Attach files…", icon="notes"), ni("@ Attach a meeting…", icon="ask"), ni("Choose meetings…", icon="template"), SEP,
                    ni("Prepare a question", icon="spark", sub=True), ni("Skills", icon="spark", sub=True, kind="hl")], 230)
    c3 = card("Chat composer plus menu (M6)", "meeting-chat-view.swift:534", "Native, SwiftUI Menu",
              f'<div class="ba">{side("BEFORE", plus_b, note="Two submenus carry an ellipsis as well as the submenu arrow.")}'
              f'{side("AFTER", plus_a, True, note="Attachments grouped, submenus apart, no ellipsis where the next list is the choice.")}</div>',
              "R1, R5. Icons are marked only: packet 095 chooses them.", "stage desk2")
    page("05-small-menus.html", "Small menus: chosen marks, casing and ellipsis",
         "Three of the most inconsistent small menus.", c1 + c2 + c3)


# ---------------------------------------------------------------- 06 component sheet
def component_sheet():
    full = panel("Search actions…", [
        ("Halvik launch standup", [row("open", "Open notes", kind="sel", key="↵"), row("copy", "Copy notes", "⇧⌘C")]),
        ("Recording", [row("stop", "Stop recording", "⌘."), row("pause", "Pause recording"), row("screen", "Record screen…", kind="off")]),
        ("Organize", [row("rename", "Rename…", "⌘R"), row("folder", "Move to folder", "⇧⌘M", chev=True)]),
        ("View", [row("check", "Group by date", mist=True), row("folder", "Group by folder", "⌥⌘G")]),
        ("Delete", [row("bin", "Stop and discard…", "⌥⌘.", kind="destr"), row("trash", "Delete meeting…", "⌃X", kind="destr off")]),
    ])
    lst = panel(None, [("Change template", [row("check", "Auto", mist=True), row("template", "Interview", kind="sel", key="↵"),
                                            row("template", "Stand-up")]),
                       (None, [row("template", "Manage templates…")])], width=250)
    spec_rows = [
        ("Surface", "backgroundRaised #181513, corner 12, 1 pt listBorder #2F3031, top highlight white 7%, shadow black 80% r25 y18"),
        ("Width", "330 with filter (Command-K, context). List variant fits 220 to 330, no filter"),
        ("Filter", "34 high, Inter 13, placeholder Search actions…, listHairline under it"),
        ("Row", "32 high, padding 10, gap 10, inner panel padding 6"),
        ("Icon slot", "15 wide, SF Symbol 12 medium, textSecondary. Kept empty when a row has no icon (packet 095 picks icons)"),
        ("Title", "Inter 13 medium, textPrimary, sentence case"),
        ("Highlight", "TranscriberSelectionPlate: surfaceSelected #26221F, corner 7, top highlight. Hover backgroundHover #1C1916"),
        ("Key cap", "Inter 11 medium, surfacePrimary #201C19, listBorder edge, corner 4, min 18×17, one cap per shortcut. ↵ on the highlighted row"),
        ("Submenu", "chevron.right 10 semibold, textTertiary, after the key cap with 6 pt gap. No ellipsis"),
        ("Chosen", "checkmark in the icon slot, accentText Mist #E6E6E6, plus the Current accessibility value"),
        ("Destructive", "destructiveText #FF6363 title and icon, always the last section"),
        ("Disabled", "textTertiary #8C8D8D for title, icon and key. Stays visible, no plate"),
        ("Header", "metadata Inter 11 medium, textTertiary, 23 high (6 top, 3 bottom)"),
        ("Separator", "1 pt listHairline #24201E, 4 pt above and below"),
    ]
    spec = '<table class="spec">' + "".join(f"<tr><td>{a}</td><td>{b}</td></tr>" for a, b in spec_rows) + "</table>"
    body = card("Menu panel", "TranscriberActionPanel, proposed as the design system's one custom menu", "Design system",
                f'<div class="ba"><div class="col">{side("COMMAND-K AND CONTEXT MENU", full, True)}</div>'
                f'<div class="col">{side("LIST VARIANT (NEW)", lst, True)}<div style="height:18px"></div>{spec}</div></div>',
                "States shown: highlighted row with ↵, key caps, submenu chevron beside a key, chosen mark in Mist, disabled row, destructive rows, "
                "section headers and separators. Native menus are not drawn with this component. Meeting title and template names are placeholders.")
    page("06-menu-component.html", "Design system: Menu panel", "Proposed addition to app/design-system. Values are TranscriberTheme roles.", body)


def index():
    frames = [("01-meetings-scope-chip", "Meetings scope chip"), ("02-status-bar-submenus", "Status bar submenus"),
              ("03-folder-pickers", "Folder pickers"), ("04-narrow-meeting-actions", "Narrow meeting header"),
              ("05-small-menus", "Small menus"), ("06-menu-component", "Menu panel component")]
    body = "".join(f'<div class="card"><div class="card-head"><b>{i+1}. {t}</b><span><a style="color:var(--t2)" href="{n}.html">{n}.html</a></span></div>'
                   f'<div class="stage"><img src="{n}.png" style="width:100%;border-radius:8px"></div></div>' for i, (n, t) in enumerate(frames))
    page("index.html", "Dropdowns and menus, round three",
         "App-wide sort order and design-system pass. Inventory, rules and the component spec are in inventory.md, ordering.md and design-system-menu.md.",
         body)


if __name__ == "__main__":
    scope_chip(); status_submenus(); folder_pickers(); narrow_actions(); small_menus(); component_sheet(); index()
    print("wrote", sorted(p.name for p in OUT.glob("*.html")))
