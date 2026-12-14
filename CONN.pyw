"""
Double-click to start CONN without a console window.

Same as `python conn_ui.py`. A startup error is shown in a message box and
written to conn_startup_error.txt next to this file, since there is no
console to print it to.
"""

import sys
import traceback
from pathlib import Path

ROOT = Path(__file__).resolve().parent
if str(ROOT) not in sys.path:
    sys.path.insert(0, str(ROOT))

try:
    from conn.app import main
    main()
except Exception:
    err = traceback.format_exc()
    try:
        (ROOT / "conn_startup_error.txt").write_text(err, encoding="utf-8")
    except Exception:
        pass
    try:
        import tkinter as tk
        from tkinter import messagebox
        r = tk.Tk()
        r.withdraw()
        messagebox.showerror("CONN could not start",
                             err[-1500:] + "\n\nSaved to conn_startup_error.txt")
        r.destroy()
    except Exception:
        pass
    raise
