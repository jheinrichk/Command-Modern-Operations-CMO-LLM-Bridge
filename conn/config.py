"""
conn.config  -  single config file shared with the legacy bridge.

Reads and writes bridge_config.json in the package root. The legacy keys
(timing, bridge, coordinates, hotkeys, pbem) are preserved untouched so the
old command-line bridge keeps working. CONN adds:

    windows   window match rules (title / class / exe)
    anchors   window-relative click targets (replaces absolute coordinates)
    layouts   named window-arrangement profiles, keyed by display topology
    ui        UI preferences (dock side, strip width)
    io        IN / OUT folders and the large-paste threshold
    play      play-mode settings (modes, sides, turn engine, agents)
    safety    editor lock, abort hotkey, confirmation rules
"""

import copy
import json
import os
import re
from pathlib import Path

from .agentguard import DEFAULT_MARKERS as _AG_MARKERS

PKG_ROOT = Path(__file__).resolve().parent.parent
CONFIG_PATH = PKG_ROOT / "bridge_config.json"


def config_path():
    """bridge_config.json next to the package, or the file named by the
    CMO_BRIDGE_CONFIG environment variable (the test suite uses this so it
    never reads or writes your own calibration)."""
    env = os.environ.get("CMO_BRIDGE_CONFIG")
    return Path(env) if env else CONFIG_PATH

# ------------------------------------------------------------------
# Anchors prefilled from the calibrated 3840 x 2160 arrangement in the
# reference screenshot. mode "frac" = fraction of window width/height.
# mode "px"   = pixel offset from the named corner (tl, tr, bl, br),
#               which survives resizing for toolbar and edge controls.
# ------------------------------------------------------------------
DEFAULT_ANCHORS = {
    # Every point starts unset: calibrate each one on your own screen
    # (Calibration tab). Points are stored inside their window, so they
    # survive moving the windows. The list and order are ANCHOR_ORDER below.
    "llm_input":           None,
    "llm_submit":          None,
    "llm_code_copy":       None,
    # The chat page's own "scroll to bottom" button (the down arrow the LLM
    # web client shows over the conversation). Clicked after the Page Downs
    # and before the Copy click. Optional: unset, the copy sequence skips it.
    "llm_scroll_bottom":   None,
    "cmo_lua_input":       None,
    "cmo_execute":         None,
    "cmo_output_area":     None,
    # CMO's play/pause button. It is one toggle, so one calibration.
    "cmo_play_pause":      None,
    # Attach sequence for oversized prompts, used only when
    # io.attach_method is "anchors". The default ctrl_u route needs none of
    # these: the attach (+) control, the menu entry that opens the file
    # dialog, the dialog's filename field and its Open button.
    "llm_attach_button":   None,
    "llm_attach_menu":     None,
    "file_dialog_filename": None,
    "file_dialog_open":    None,
}

# The calibration list in run order, with what each point is. CONN's
# Calibration tab and the command-line calibration tool show them this way.
ANCHOR_ORDER = [
    ("llm_scroll_bottom", "LLM jump-to-bottom (after Page Downs, before Copy)"),
    ("llm_code_copy", "LLM code block Copy button"),
    ("cmo_lua_input", "Lua console input"),
    ("cmo_execute", "Lua console Run"),
    ("cmo_output_area", "Lua console output"),
    ("llm_input", "LLM input box"),
    ("llm_submit", "LLM Send"),
    ("llm_attach_button", "LLM + (upload) button"),
    ("llm_attach_menu", "LLM 'Upload from device' menu entry"),
    ("file_dialog_filename", "File dialog File name field"),
    ("file_dialog_open", "File dialog Open button"),
    ("cmo_play_pause", "CMO play / pause button (one toggle)"),
]

# Calibrations removed in Dec 2026 (time compression, popup OK and Cancel,
# scenario start, reset and reload): CONN no longer clicks them.
RETIRED_ANCHORS = ("cmo_play", "cmo_pause", "cmo_popup_ok", "cmo_popup_cancel",
                   "cmo_time_comp_up", "cmo_time_comp_down", "cmo_scenario_start",
                   "cmo_scenario_reset", "cmo_scenario_reload")

# Fractions of the virtual desktop, taken from the reference screenshot.
SCENARIO_DEV_LAYOUT = {
    "llm":  {"rect": [0.000, 0.005, 0.385, 0.495], "z": 3},
    "cmo_lua": {"rect": [0.000, 0.490, 0.474, 0.972], "z": 2},
    "cmo":     {"rect": [0.474, 0.003, 1.000, 0.962], "z": 1},
    "conn":    {"rect": [0.382, 0.147, 0.622, 0.486], "z": 4, "topmost": True},
}

PLAY_LAYOUT = {
    "cmo":     {"rect": [0.000, 0.000, 0.840, 1.000], "z": 1},
    "conn":    {"rect": [0.840, 0.000, 1.000, 1.000], "z": 4, "topmost": True},
    "cmo_lua": {"rect": [0.050, 0.560, 0.560, 0.980], "z": 2},
    "llm":  {"rect": [0.300, 0.020, 0.830, 0.560], "z": 3},
}

DEFAULTS = {
    # merged into the existing legacy "bridge" block, nothing there is replaced
    "bridge": {
        # a failed script is a repair cycle, not an ending
        "stop_on_fix_errors": False,
        "max_consecutive_failures": 8,
        "max_repeat_signature": 3,
        "copy_method": "button",
        "copy_clipboard_settle_seconds": 3.0,
        # the console's "Echo input script on result text" box. Off means the
        # pane holds output only, which is what the run markers assume.
        "echo_input_script": False,
        "use_run_markers": True,
        # the time compression the operator sets by hand in CMO; CONN never
        # changes it and only uses it to size the wall-clock wait of a test
        # window (sim seconds / compression)
        "manual_compression": 5,
        # on-demand library queries (BRIDGE_QUERY lines in the reply)
        "rag_queries": True,
        "max_query_rounds": 4,          # query-only replies per cycle
        "query_page_size": 40,          # DB search rows per page
        "query_inventory_limit": 3,     # full loadout lists shown with a DB search
        # stall-aware retrieval: failing cycles in a row before the level rises
        "rag_stall_after": 2,           # level 1 REFINE
        "rag_broaden_after": 3,         # level 2 BROADEN
        "rag_wide_after": 5,            # level 3 WIDE
        # do not resend what the conversation already has
        "rag_dedupe": True,
        "rag_resend_after_cycles": 6,
        "rag_api_resend_after_cycles": 3,
        # keep the call shapes of clean runs as validated examples
        "rag_record_validated": True,
    },
    # merged into the existing legacy "timing" block, nothing there is replaced
    "timing": {
        "llm_scroll_page_downs": 2,
        "llm_scroll_pause_seconds": 0.4,
        "llm_scroll_bottom_settle_seconds": 0.8,
        "cmo_output_poll_seconds": 2.0,
        "cmo_output_timeout_seconds": 90,
        "file_dialog_wait_seconds": 1.5,
        "upload_wait_base_seconds": 5,
        "upload_wait_per_100kb_seconds": 2,
    },
    "windows": {
        "llm": {
            "label": "LLM browser tab",
            # blank: the largest browser window is taken as the LLM's. Put
            # part of the chat tab's title here when more than one browser
            # window is open (Settings > Windows).
            "title_regex": None,
            "class_regex": None,
            "exe_regex": r"(msedge|chrome|firefox|brave)\.exe",
        },
        "cmo": {
            "label": "Command: Modern Operations",
            "title_regex": r"Command:? Modern Operations",
            "class_regex": None,
            "exe_regex": None,
        },
        "cmo_lua": {
            "label": "CMO Lua Console",
            "title_regex": r"Lua( Script)? Console",
            "class_regex": None,
            "exe_regex": None,
        },
        "conn": {
            "label": "CONN (this application)",
            "title_regex": r"^CONN",
            "class_regex": None,
            "exe_regex": None,
        },
    },
    "anchors": DEFAULT_ANCHORS,
    "layouts": {
        "active": "scenario_dev",
        "profiles": {
            "scenario_dev": {
                "label": "Scenario Development (reference screenshot)",
                "topology": "any",
                "windows": SCENARIO_DEV_LAYOUT,
            },
            "play": {
                "label": "Play / Turn Mode",
                "topology": "any",
                "windows": PLAY_LAYOUT,
            },
        },
    },
    "ui": {
        "dock_side": "right",
        # hover help boxes on every control; off by default
        "show_tooltips": False,
        "tooltip_delay_ms": 900,
        "strip_width": 320,
        "reserve_strip_space": True,
        "monitor_always_on_top": True,
        "log_tail_lines": 400,
        "watch_rate_ms": 250,
        "use_winevent_hook": True,
    },
    "io": {
        # blank = the "LUA Output txt bc too big" folder inside this package
        "in_folder": "",
        "out_folder": "C:\\CMOBridge\\OUT",
        "sessions_folder": "C:\\CMOBridge\\SESSIONS",
        "snapshots_folder": "C:\\CMOBridge\\SNAPSHOTS",
        # 1500: everything larger is written to a payload txt in the
        # payload folder and attached to the conversation instead of pasted.
        # Large pastes get converted to attachment chips by the LLM web
        # client and those chips have been arriving empty; file attachments
        # arrive intact.
        "paste_max_chars": 1500,
        # payload folder cleanup (bridge-written prompt_*.txt only)
        "payload_keep_recent": 40,
        "payload_max_age_hours": 72,
        "payload_max_files": 400,
        "guard_clipboard": True,
        # oversized prompts: ctrl_u attaches through the browser shortcut,
        # anchors uses the calibrated attach sequence, chunks falls back to
        # sequential pastes into the same input, off truncates nothing and
        # always chunk-pastes
        "attach_method": "ctrl_u",
        "attach_hotkey": ["ctrl", "u"],
    },
    "play": {
        "mode": "design",
        "modes": ["design", "normal", "player_vs_llm", "llm_vs_llm", "pbem_h2h"],
        "my_side": "Blue",
        "opponent_side": "Red",
        "turn_length_minutes": 30,
        "order_deadline_minutes": 20,
        "turn_cap": 40,
        "order_budget_per_turn": 12,
        "max_query_rounds": 2,
        "arbiter_enabled": True,
        "side_lock": True,
        "watch_poll_seconds": 3,
        "agents": {
            "blue": {
                "label": "Blue Commander",
                "objectives": "Achieve the scenario victory conditions at least cost.",
                "roe": "Engage only declared hostiles. No strikes on neutral territory.",
                "persona": "Methodical task force commander. Concentrates force, protects the high value units.",
            },
            "red": {
                "label": "Red Commander",
                "objectives": "Deny the opposing force its objectives and inflict attrition.",
                "roe": "Engage on detection inside the declared exclusion zone.",
                "persona": "Aggressive asymmetric commander. Prefers saturation and deception.",
            },
        },
    },
    "safety": {
        "api_symbol_guard": True,
        "api_extra_symbols": [],
        "api_soft_symbols": [],
        "api_learn_from_dumps": True,
        "neutralize_console_suppression": True,
        "editor_lock_in_play_modes": True,
        "blocked_in_play": [
            "Tool_BuildBlankScenario", "ScenEdit_AddUnit", "ScenEdit_DeleteUnit",
            "ScenEdit_AddSide", "ScenEdit_RemoveSide", "ScenEdit_SetScore",
            "ScenEdit_SetSideOptions", "ScenEdit_UpdateUnit", "ScenEdit_SetTime",
            "ScenEdit_ImportInst", "Tool_EmulateNoNav",
        ],
        "abort_hotkey": "ctrl+alt+x",
        # refuse any payload that would start a shell or process, delete or
        # rename files, end the host or load native code (every mode)
        "block_lua_subprocess": True,
        "confirm_ike_conversion": True,
        "lock_master_scen_readonly": True,
        "lua_syntax_check": True,
    },
    # Stops the run when the LLM's latest reply shows agents, subagents,
    # subtasks or LLM-side code execution (ported from the Silent Night
    # bridge). The markers are regular expressions matched line by line
    # against the reply text before its code block.
    "agent_guard": {
        "enabled": True,
        "message_box": True,
        "save_region": True,
        "fallback_chars": 0,
        "stop_on_web_search": False,
        "markers": list(_AG_MARKERS),
    },
    "ike": {
        "ike_conversion_lua_path": "C:\\CMOBridge\\IKE\\ike_convert.lua",
        "ike_release": "https://github.com/musurca/IKE/releases",
        "scenarios_folder": "C:\\CMOBridge\\SCENARIOS",
        "save_exchange_folder": "C:\\CMOBridge\\PBEM",
        "snapshot_suffix": "_preIKE",
    },
}


KNOWN_WINDOWS = ("llm", "cmo", "cmo_lua", "conn")
IN_FOLDER_NAME = "LUA Output txt bc too big"


def _rename_key(d, old, new):
    """Move d[old] to d[new]; an existing new key is replaced (the old key
    carries the user's calibration, a new key there can only be a default)."""
    if isinstance(d, dict) and old in d:
        d[new] = d.pop(old)
        return True
    return False


def migrate_llm_keys(data):
    """Rename an older vendor-named LLM window and every key derived from it
    to the neutral "llm" names, keeping every calibrated value.

    The old prefix is read from the file itself: it is the window key that
    is not one of the four CONN knows and that owns the <key>_input anchor or
    coordinate. Works on any bridge_config.json, old or new. Returns a list
    of what moved."""
    moved = []
    if not isinstance(data, dict):
        return moved
    windows = data.get("windows") or {}
    anchors = data.get("anchors") or {}
    coords = data.get("coordinates") or {}
    candidates = [k for k in list(windows) + [a[:-len("_input")] for a in list(anchors) + list(coords)
                                              if a.endswith("_input") and a != "cmo_lua_input"]
                  if k not in KNOWN_WINDOWS]
    legacy = None
    for k in candidates:
        if k + "_input" in anchors or k + "_input" in coords or k in windows:
            legacy = k
            break
    if not legacy or legacy == "llm":
        return moved
    pre = legacy + "_"
    if _rename_key(windows, legacy, "llm"):
        moved.append("windows.{} -> windows.llm".format(legacy))
    for block in ("anchors", "coordinates", "timing", "hotkeys"):
        d = data.get(block)
        if not isinstance(d, dict):
            continue
        for k in [k for k in d if k.startswith(pre)]:
            _rename_key(d, k, "llm_" + k[len(pre):])
            moved.append("{}.{} -> llm_{}".format(block, k, k[len(pre):]))
    for a in (data.get("anchors") or {}).values():
        if isinstance(a, dict) and a.get("window") == legacy:
            a["window"] = "llm"
    lay = data.get("layouts") or {}
    profs = lay.get("profiles") or {}
    for name in list(profs):
        prof = profs[name]
        if isinstance(prof, dict):
            _rename_key(prof.get("windows") or {}, legacy, "llm")
        low = name.lower()
        if legacy.lower() in low:
            new = re.sub(re.escape(legacy), lambda m: "LLM" if m.group(0).isupper() else "llm",
                         name, flags=re.IGNORECASE)
            profs[new] = profs.pop(name)
            if isinstance(profs[new], dict) and isinstance(profs[new].get("label"), str):
                profs[new]["label"] = re.sub(re.escape(legacy), "LLM", profs[new]["label"],
                                             flags=re.IGNORECASE)
            if lay.get("active") == name:
                lay["active"] = new
            moved.append("layout {} -> {}".format(name, new))
    return moved


def migrate_controls(data):
    """Fold the separate play and pause calibrations into cmo_play_pause
    (the user's own point is kept) and drop the retired calibrations and
    settings: time compression, popup OK and Cancel, scenario start, reset
    and reload. Returns a list of what changed."""
    changed = []
    if not isinstance(data, dict):
        return changed
    for block in ("anchors", "coordinates"):
        d = data.get(block)
        if not isinstance(d, dict):
            continue
        if not d.get("cmo_play_pause"):
            for old in ("cmo_play", "cmo_pause"):
                if d.get(old):
                    d["cmo_play_pause"] = d[old]
                    changed.append("{}.{} -> cmo_play_pause".format(block, old))
                    break
        for k in RETIRED_ANCHORS:
            if k in d:
                d.pop(k)
                changed.append("{}.{} removed".format(block, k))
    for block, keys in (("bridge", ("default_test_compression", "operator_owns_compression")),
                        ("timing", ("cmo_popup_wait_seconds",)),
                        ("cmo_controls", ("time_comp_up", "time_comp_down", "time_comp_normal"))):
        d = data.get(block)
        if isinstance(d, dict):
            for k in keys:
                if k in d:
                    d.pop(k)
                    changed.append("{}.{} removed".format(block, k))
    return changed


def _merge(dst, src):
    for k, v in src.items():
        if k not in dst:
            dst[k] = copy.deepcopy(v)
        elif isinstance(v, dict) and isinstance(dst.get(k), dict):
            _merge(dst[k], v)
    return dst


class Config:
    """Thin wrapper over bridge_config.json with dotted-path access."""

    def __init__(self, path=None):
        self.path = Path(path) if path else config_path()
        self.data = {}
        self.load()

    def load(self):
        if self.path.exists():
            try:
                self.data = json.loads(self.path.read_text(encoding="utf-8"))
            except Exception:
                self.data = {}
        else:
            self.data = {}
        renamed = migrate_llm_keys(self.data)
        renamed += migrate_controls(self.data)
        _merge(self.data, DEFAULTS)
        self._migrate(renamed)
        return self.data

    def _migrate(self, renamed=None):
        """Force-correct stale values from older config files.

        A json written by an earlier package version can carry
        paste_max_chars 52000 and the old CMOBridge IN payload folder.
        Under the current LLM web client, pastes that large become
        attachment chips that arrive empty, so the file route must engage
        at 1500. Values are corrected in memory AND written back so the
        settings panel shows the truth. Explicit user choices below the
        cap are respected.
        """
        changed = list(renamed or [])
        try:
            limit = int(self.get("io.paste_max_chars", 1500))
        except Exception:
            limit = 52000
        if limit > 1500:
            self.set("io.paste_max_chars", 1500)
            changed.append("io.paste_max_chars {} -> 1500".format(limit))
        legacy_in = "C:\\CMOBridge\\IN"
        cur_in = str(self.get("io.in_folder", "") or "")
        if cur_in.rstrip("\\") == legacy_in.rstrip("\\"):
            self.set("io.in_folder", "")
            changed.append("io.in_folder -> package folder '{}'".format(IN_FOLDER_NAME))
        elif cur_in.rstrip("\\/").endswith(IN_FOLDER_NAME) and \
                not Path(cur_in).exists() and (PKG_ROOT / IN_FOLDER_NAME).exists():
            # the package was moved or renamed: follow it
            self.set("io.in_folder", "")
            changed.append("io.in_folder -> package folder (old path is gone)")
        # dry run was removed from CONN; drop its old setting
        ui = self.data.get("ui")
        if isinstance(ui, dict) and "dry_run_default" in ui:
            ui.pop("dry_run_default", None)
            changed.append("ui.dry_run_default removed (dry run is gone)")
        for key, val in (("payload_keep_recent", 40),
                         ("payload_max_age_hours", 72),
                         ("payload_max_files", 400)):
            if self.get("io." + key) is None:
                self.set("io." + key, val)
        if changed:
            self.migrated = list(changed)
            try:
                self.save()
            except Exception:
                pass
        else:
            self.migrated = []

    def save(self):
        tmp = self.path.with_suffix(".json.tmp")
        tmp.write_text(json.dumps(self.data, indent=2), encoding="utf-8")
        os.replace(str(tmp), str(self.path))

    # dotted access -------------------------------------------------
    def get(self, dotted, default=None):
        node = self.data
        for part in dotted.split("."):
            if not isinstance(node, dict) or part not in node:
                return default
            node = node[part]
        return node

    def set(self, dotted, value):
        parts = dotted.split(".")
        node = self.data
        for part in parts[:-1]:
            node = node.setdefault(part, {})
        node[parts[-1]] = value

    # convenience ---------------------------------------------------
    @property
    def anchors(self):
        return self.data.setdefault("anchors", {})

    @property
    def windows(self):
        return self.data.setdefault("windows", {})

    @property
    def profiles(self):
        return self.data.setdefault("layouts", {}).setdefault("profiles", {})

    def folder(self, key):
        p = self.get("io." + key) or self.get("ike." + key)
        if not p and key == "in_folder":
            return PKG_ROOT / IN_FOLDER_NAME
        return Path(p) if p else None

    def ensure_folders(self):
        made = []
        for key in ("in_folder", "out_folder", "sessions_folder", "snapshots_folder"):
            p = self.folder(key)
            if p:
                try:
                    p.mkdir(parents=True, exist_ok=True)
                    made.append(str(p))
                except Exception:
                    pass
        return made
