"""
conn.winmgr  -  window discovery, geometry and live change notification.

Windows only for the real work. On any other platform every call degrades to
a safe no-op so the UI still starts and can be inspected.

Public surface:
    WindowManager.refresh()             rescan and match configured windows
    WindowManager.rect(key)             Rect or None for a configured window
    WindowManager.set_rect(key, rect)   move / resize
    WindowManager.apply_z(order)        raise windows in the given order
    WindowManager.start_watch(cb)       fire cb() when any tracked rect moves
    WindowManager.stop_watch()
    WindowManager.virtual_screen()      Rect of the whole desktop
    WindowManager.monitors()            list of Rect, one per display
"""

import re
import sys
import threading
import time
from collections import namedtuple

IS_WINDOWS = sys.platform.startswith("win")

Rect = namedtuple("Rect", "left top right bottom")


def rect_w(r):
    return max(1, r.right - r.left)


def rect_h(r):
    return max(1, r.bottom - r.top)


def rect_contains(r, x, y):
    return r.left <= x <= r.right and r.top <= y <= r.bottom


def rect_area(r):
    return rect_w(r) * rect_h(r)


# ----------------------------------------------------------------------
# Win32 bindings
# ----------------------------------------------------------------------
if IS_WINDOWS:
    import ctypes
    from ctypes import wintypes

    user32 = ctypes.WinDLL("user32", use_last_error=True)
    kernel32 = ctypes.WinDLL("kernel32", use_last_error=True)

    WNDENUMPROC = ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HWND, wintypes.LPARAM)
    MONITORENUMPROC = ctypes.WINFUNCTYPE(
        wintypes.BOOL, wintypes.HMONITOR, wintypes.HDC,
        ctypes.POINTER(wintypes.RECT), wintypes.LPARAM)
    WINEVENTPROC = ctypes.WINFUNCTYPE(
        None, wintypes.HANDLE, wintypes.DWORD, wintypes.HWND,
        wintypes.LONG, wintypes.LONG, wintypes.DWORD, wintypes.DWORD)

    SW_RESTORE = 9
    SWP_NOZORDER = 0x0004
    SWP_NOACTIVATE = 0x0010
    SWP_SHOWWINDOW = 0x0040
    HWND_TOP = 0
    HWND_TOPMOST = -1
    HWND_NOTOPMOST = -2
    EVENT_OBJECT_LOCATIONCHANGE = 0x800B
    WINEVENT_OUTOFCONTEXT = 0x0000
    WINEVENT_SKIPOWNPROCESS = 0x0002
    PROCESS_QUERY_LIMITED_INFORMATION = 0x1000
    WM_QUIT = 0x0012

    def set_dpi_aware():
        """Per-monitor v2 first, then the older shcore and user32 calls."""
        try:
            user32.SetProcessDpiAwarenessContext(ctypes.c_void_p(-4))
            return "per_monitor_v2"
        except Exception:
            pass
        try:
            ctypes.WinDLL("shcore").SetProcessDpiAwareness(2)
            return "per_monitor"
        except Exception:
            pass
        try:
            user32.SetProcessDPIAware()
            return "system"
        except Exception:
            return "none"
else:
    def set_dpi_aware():
        return "not_windows"


WindowInfo = namedtuple("WindowInfo", "hwnd title cls exe rect")


def _enum_windows():
    """All visible top-level windows with a non-empty title."""
    if not IS_WINDOWS:
        return []
    import ctypes
    from ctypes import wintypes
    out = []

    def cb(hwnd, _lparam):
        try:
            if not user32.IsWindowVisible(hwnd):
                return True
            n = user32.GetWindowTextLengthW(hwnd)
            if n <= 0:
                return True
            buf = ctypes.create_unicode_buffer(n + 1)
            user32.GetWindowTextW(hwnd, buf, n + 1)
            title = buf.value
            cbuf = ctypes.create_unicode_buffer(256)
            user32.GetClassNameW(hwnd, cbuf, 256)
            r = wintypes.RECT()
            if not user32.GetWindowRect(hwnd, ctypes.byref(r)):
                return True
            out.append(WindowInfo(hwnd, title, cbuf.value, _exe_for(hwnd),
                                  Rect(r.left, r.top, r.right, r.bottom)))
        except Exception:
            pass
        return True

    user32.EnumWindows(WNDENUMPROC(cb), 0)
    return out


def _exe_for(hwnd):
    if not IS_WINDOWS:
        return ""
    import ctypes
    from ctypes import wintypes
    pid = wintypes.DWORD()
    user32.GetWindowThreadProcessId(hwnd, ctypes.byref(pid))
    h = kernel32.OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, False, pid)
    if not h:
        return ""
    try:
        size = wintypes.DWORD(512)
        buf = ctypes.create_unicode_buffer(512)
        if kernel32.QueryFullProcessImageNameW(h, 0, buf, ctypes.byref(size)):
            return buf.value.rsplit("\\", 1)[-1]
    finally:
        kernel32.CloseHandle(h)
    return ""


def _match(spec, info):
    for field, key in (("title_regex", info.title), ("class_regex", info.cls),
                       ("exe_regex", info.exe)):
        pat = spec.get(field)
        if pat:
            try:
                if not re.search(pat, key or "", re.IGNORECASE):
                    return False
            except re.error:
                return False
    return True


class WindowManager:
    def __init__(self, cfg, log=None):
        self.cfg = cfg
        self.log = log or (lambda m: None)
        self.dpi_mode = set_dpi_aware()
        self.tracked = {}        # key -> WindowInfo
        self._watch_thread = None
        self._watch_stop = threading.Event()
        self._hook_thread_id = None
        self._callback = None
        self._lock = threading.Lock()

    # -- discovery --------------------------------------------------
    def refresh(self):
        found = {}
        if IS_WINDOWS:
            wins = _enum_windows()
            for key, spec in self.cfg.windows.items():
                best = None
                for info in wins:
                    if _match(spec, info):
                        if best is None or rect_area(info.rect) > rect_area(best.rect):
                            best = info
                if best:
                    found[key] = best
        with self._lock:
            self.tracked = found
        return found

    def info(self, key):
        with self._lock:
            return self.tracked.get(key)

    def rect(self, key):
        info = self.info(key)
        if not info:
            return None
        if IS_WINDOWS:
            import ctypes
            from ctypes import wintypes
            r = wintypes.RECT()
            if user32.GetWindowRect(info.hwnd, ctypes.byref(r)):
                return Rect(r.left, r.top, r.right, r.bottom)
        return info.rect

    def all_rects(self):
        out = {}
        for key in list(self.tracked.keys()):
            r = self.rect(key)
            if r:
                out[key] = r
        return out

    # -- geometry ---------------------------------------------------
    def set_rect(self, key, rect, topmost=None, activate=False):
        info = self.info(key)
        if not info or not IS_WINDOWS:
            return False
        flags = SWP_SHOWWINDOW | (0 if activate else SWP_NOACTIVATE)
        insert = HWND_TOP
        if topmost is True:
            insert = HWND_TOPMOST
        elif topmost is False:
            insert = HWND_NOTOPMOST
        else:
            flags |= SWP_NOZORDER
        try:
            user32.ShowWindow(info.hwnd, SW_RESTORE)
            return bool(user32.SetWindowPos(
                info.hwnd, insert, int(rect.left), int(rect.top),
                int(rect_w(rect)), int(rect_h(rect)), flags))
        except Exception as ex:
            self.log("set_rect failed for {}: {}".format(key, ex))
            return False

    def raise_window(self, key):
        info = self.info(key)
        if info and IS_WINDOWS:
            try:
                user32.SetWindowPos(info.hwnd, HWND_TOP, 0, 0, 0, 0,
                                    0x0001 | 0x0002 | SWP_NOACTIVATE)
                return True
            except Exception:
                return False
        return False

    def focus(self, key):
        info = self.info(key)
        if info and IS_WINDOWS:
            try:
                user32.ShowWindow(info.hwnd, SW_RESTORE)
                user32.SetForegroundWindow(info.hwnd)
                return True
            except Exception:
                return False
        return False

    def apply_z(self, order):
        """order is a list of keys, lowest first."""
        for key in order:
            self.raise_window(key)
            time.sleep(0.03)

    # -- displays ---------------------------------------------------
    def virtual_screen(self):
        if not IS_WINDOWS:
            return Rect(0, 0, 1920, 1080)
        SM_XVIRTUALSCREEN, SM_YVIRTUALSCREEN = 76, 77
        SM_CXVIRTUALSCREEN, SM_CYVIRTUALSCREEN = 78, 79
        x = user32.GetSystemMetrics(SM_XVIRTUALSCREEN)
        y = user32.GetSystemMetrics(SM_YVIRTUALSCREEN)
        w = user32.GetSystemMetrics(SM_CXVIRTUALSCREEN)
        h = user32.GetSystemMetrics(SM_CYVIRTUALSCREEN)
        return Rect(x, y, x + w, y + h)

    def monitors(self):
        if not IS_WINDOWS:
            return [self.virtual_screen()]
        import ctypes
        out = []

        def cb(_hmon, _hdc, lprect, _lparam):
            r = lprect.contents
            out.append(Rect(r.left, r.top, r.right, r.bottom))
            return True

        user32.EnumDisplayMonitors(0, None, MONITORENUMPROC(cb), 0)
        return out or [self.virtual_screen()]

    def topology_key(self):
        return "|".join("{},{},{},{}".format(*m) for m in self.monitors())

    # -- live change notification -----------------------------------
    def start_watch(self, callback, rate_ms=250):
        """Fire callback() whenever a tracked window moves or resizes.

        Uses SetWinEventHook when available so an arrangement change is
        reflected immediately, and falls back to polling otherwise.
        """
        self.stop_watch()
        self._callback = callback
        self._watch_stop.clear()
        use_hook = bool(self.cfg.get("ui.use_winevent_hook", True)) and IS_WINDOWS
        target = self._hook_loop if use_hook else self._poll_loop
        self._watch_thread = threading.Thread(
            target=target, args=(rate_ms,), name="conn-winwatch", daemon=True)
        self._watch_thread.start()
        return "hook" if use_hook else "poll"

    def stop_watch(self):
        self._watch_stop.set()
        if IS_WINDOWS and self._hook_thread_id:
            try:
                user32.PostThreadMessageW(self._hook_thread_id, WM_QUIT, 0, 0)
            except Exception:
                pass
        self._hook_thread_id = None
        self._watch_thread = None

    def _fire(self):
        try:
            if self._callback:
                self._callback()
        except Exception as ex:
            self.log("watch callback error: {}".format(ex))

    def _poll_loop(self, rate_ms):
        last = {}
        while not self._watch_stop.is_set():
            cur = self.all_rects()
            if cur != last:
                last = cur
                self._fire()
            time.sleep(max(0.05, rate_ms / 1000.0))

    def _hook_loop(self, rate_ms):
        import ctypes
        from ctypes import wintypes
        self._hook_thread_id = kernel32.GetCurrentThreadId()
        state = {"last": 0.0, "pending": False}

        def on_event(_hook, _event, hwnd, idobj, idchild, _thread, _time):
            if idobj != 0 or idchild != 0:
                return
            with self._lock:
                hwnds = [i.hwnd for i in self.tracked.values()]
            if hwnd not in hwnds:
                return
            now = time.time()
            if now - state["last"] < 0.08:
                state["pending"] = True
                return
            state["last"] = now
            state["pending"] = False
            self._fire()

        proc = WINEVENTPROC(on_event)
        hook = user32.SetWinEventHook(
            EVENT_OBJECT_LOCATIONCHANGE, EVENT_OBJECT_LOCATIONCHANGE, 0,
            proc, 0, 0, WINEVENT_OUTOFCONTEXT | WINEVENT_SKIPOWNPROCESS)
        if not hook:
            self.log("SetWinEventHook failed, falling back to polling.")
            self._poll_loop(rate_ms)
            return
        msg = wintypes.MSG()
        try:
            while not self._watch_stop.is_set():
                res = user32.PeekMessageW(ctypes.byref(msg), 0, 0, 0, 1)
                if res:
                    if msg.message == WM_QUIT:
                        break
                    user32.TranslateMessage(ctypes.byref(msg))
                    user32.DispatchMessageW(ctypes.byref(msg))
                else:
                    if state["pending"] and time.time() - state["last"] > 0.15:
                        state["last"] = time.time()
                        state["pending"] = False
                        self._fire()
                    time.sleep(0.02)
        finally:
            try:
                user32.UnhookWinEvent(hook)
            except Exception:
                pass
