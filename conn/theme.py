"""
conn.theme  -  CONN's palette and ttk styles, sized for the screen DPI.
"""

import tkinter as tk
import tkinter.font as tkfont
from tkinter import ttk

LIVE = {
    "name": "live",
    "bg": "#11181f",
    "panel": "#1a2331",
    "raised": "#233043",
    "fg": "#dde5ee",
    "muted": "#8fa0b4",
    "entry": "#0c1218",
    "accent": "#4d9de0",
    "ok": "#3fbf7f",
    "warn": "#e0a33e",
    "fail": "#e0574d",
    "chip_off": "#2a3648",
    "banner": "#1f2c3d",
    "banner_fg": "#9fc7ea",
}

def palette(_unused=None):
    return LIVE


def _sizes(root, style):
    """Pixel sizes that follow the font and the screen DPI. Fonts are set in
    points and grow with Windows display scaling; row heights, check boxes
    and arrows are set in pixels and do not, so they are sized here from the
    font's real line height (a fixed 22 px row cut text off at 200%)."""
    try:
        scale = max(1.0, float(root.winfo_fpixels("1i")) / 96.0)
    except Exception:
        scale = 1.0
    line = 0
    for spec in (style.lookup("Treeview", "font"), "TkDefaultFont"):
        try:
            f = tkfont.nametofont(spec) if isinstance(spec, str) and spec else None
            if f is not None:
                line = max(line, int(f.metrics("linespace")))
        except Exception:
            pass
    if line <= 0:
        line = int(round(16 * scale))
    return {
        "row": line + max(6, int(round(line * 0.45))),
        "indicator": max(12, int(round(line * 0.8))),
        "arrow": max(14, int(round(line * 0.9))),
        "pad": max(4, int(round(4 * scale))),
        "tabx": int(round(12 * scale)),
        "taby": int(round(6 * scale)),
    }


def apply_theme(root, pal):
    """Recolour ttk styles and every existing tk widget."""
    style = ttk.Style(root)
    try:
        style.theme_use("clam")
    except Exception:
        pass
    z = _sizes(root, style)
    style.configure(".", background=pal["bg"], foreground=pal["fg"],
                    fieldbackground=pal["entry"], bordercolor=pal["raised"])
    style.configure("TFrame", background=pal["bg"])
    style.configure("Panel.TFrame", background=pal["panel"])
    style.configure("TLabel", background=pal["bg"], foreground=pal["fg"])
    style.configure("Panel.TLabel", background=pal["panel"], foreground=pal["fg"])
    style.configure("Muted.TLabel", background=pal["bg"], foreground=pal["muted"])
    style.configure("Head.TLabel", background=pal["bg"], foreground=pal["accent"],
                    font=("Segoe UI", 11, "bold"))
    style.configure("Banner.TLabel", background=pal["banner"],
                    foreground=pal["banner_fg"], font=("Segoe UI", 10, "bold"))
    style.configure("TButton", background=pal["raised"], foreground=pal["fg"],
                    borderwidth=1, focusthickness=0, padding=z["pad"])
    style.map("TButton",
              background=[("active", pal["accent"]), ("disabled", pal["panel"])],
              foreground=[("active", pal["bg"]), ("disabled", pal["muted"])])
    style.configure("Accent.TButton", background=pal["accent"], foreground=pal["bg"])
    style.configure("Danger.TButton", background=pal["fail"], foreground="#ffffff")
    style.configure("TCheckbutton", background=pal["bg"], foreground=pal["fg"],
                    indicatorsize=z["indicator"])
    style.configure("TRadiobutton", indicatorsize=z["indicator"])
    style.configure("TNotebook", background=pal["bg"], borderwidth=0)
    style.configure("TNotebook.Tab", background=pal["panel"], foreground=pal["muted"],
                    padding=(z["tabx"], z["taby"]))
    style.map("TNotebook.Tab",
              background=[("selected", pal["raised"])],
              foreground=[("selected", pal["fg"])])
    style.configure("Treeview", background=pal["entry"], fieldbackground=pal["entry"],
                    foreground=pal["fg"], borderwidth=0, rowheight=z["row"])
    style.configure("Treeview.Heading", background=pal["raised"], foreground=pal["fg"],
                    padding=(z["pad"], max(2, z["pad"] // 2)))
    style.map("Treeview", background=[("selected", pal["accent"])],
              foreground=[("selected", pal["bg"])])
    style.configure("TEntry", fieldbackground=pal["entry"], foreground=pal["fg"])
    style.configure("TCombobox", fieldbackground=pal["entry"], foreground=pal["fg"],
                    background=pal["raised"], arrowcolor=pal["fg"],
                    selectbackground=pal["entry"], selectforeground=pal["fg"],
                    arrowsize=z["arrow"])
    style.configure("TSpinbox", fieldbackground=pal["entry"], foreground=pal["fg"],
                    background=pal["raised"], arrowcolor=pal["fg"], arrowsize=z["arrow"])
    style.configure("Vertical.TScrollbar", arrowsize=z["arrow"])
    style.configure("Horizontal.TScrollbar", arrowsize=z["arrow"])
    style.map("TCombobox",
              fieldbackground=[("readonly", pal["entry"]), ("disabled", pal["panel"])],
              foreground=[("readonly", pal["fg"])],
              selectbackground=[("readonly", pal["entry"])],
              selectforeground=[("readonly", pal["fg"])])
    root.option_add("*TCombobox*Listbox.background", pal["entry"])
    root.option_add("*TCombobox*Listbox.foreground", pal["fg"])
    root.option_add("*TCombobox*Listbox.selectBackground", pal["accent"])
    root.option_add("*TCombobox*Listbox.selectForeground", pal["bg"])
    style.configure("Horizontal.TProgressbar", background=pal["accent"],
                    troughcolor=pal["entry"], borderwidth=0)
    style.configure("TLabelframe", background=pal["bg"], foreground=pal["accent"])
    style.configure("TLabelframe.Label", background=pal["bg"], foreground=pal["accent"])
    _recolor(root, pal)


def _recolor(widget, pal):
    try:
        cls = widget.winfo_class()
    except Exception:
        return
    try:
        if cls in ("Tk", "Toplevel", "Frame", "Labelframe", "Canvas"):
            widget.configure(bg=pal["bg"])
        elif cls == "Text":
            widget.configure(bg=pal["entry"], fg=pal["fg"],
                             insertbackground=pal["fg"],
                             selectbackground=pal["accent"],
                             highlightbackground=pal["raised"])
        elif cls == "Listbox":
            widget.configure(bg=pal["entry"], fg=pal["fg"],
                             selectbackground=pal["accent"])
        elif cls == "Label":
            widget.configure(bg=pal["bg"], fg=pal["fg"])
    except tk.TclError:
        pass
    for child in widget.winfo_children():
        _recolor(child, pal)
