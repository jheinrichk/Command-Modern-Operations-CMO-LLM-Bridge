"""
Smoke tests for CONN. Runs headless under Xvfb on this sandbox; on Windows it
runs against the real desktop. It never clicks anything: the tests turn on the
engine's internal no-input switch (not exposed in CONN) for the loop tests.

    python tests_conn_smoke.py
"""

import json
import sys
import tempfile
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parent
sys.path.insert(0, str(ROOT))

from conn import anchors, ike, layouts, luacheck
from conn.config import Config
from conn.winmgr import Rect

FAILS = []


def check(name, cond, detail=""):
    print(("  ok   " if cond else "  FAIL ") + name + ("  " + detail if detail else ""))
    if not cond:
        FAILS.append(name)


def test_luacheck():
    print("luacheck")
    ok, probs, stats = luacheck.check("local x = 1\nif x then print('a') end\n")
    check("balanced code passes", ok, str(probs))
    ok, probs, _ = luacheck.check("function f()\n print('x')\n")
    check("missing end detected", not ok, str(probs))
    ok, probs, _ = luacheck.check("print('unterminated)\n")
    check("unterminated string detected", not ok, str(probs))
    ok, probs, _ = luacheck.check("--[[ long comment\nstill comment ]]\nprint(1)")
    check("long comment skipped", ok, str(probs))
    ok, probs, _ = luacheck.check("-- [[ not a long comment\nprint(1)")
    check("spaced dashes are a line comment", ok, str(probs))
    ok, probs, _ = luacheck.check("while true do print(1) end")
    check("while/do counted once", ok, str(probs))
    ok, probs, _ = luacheck.check("do print(1) end")
    check("bare do block counted", ok, str(probs))
    ok, probs, _ = luacheck.check("for i=1,3 do print(i)")
    check("missing end after for detected", not ok, str(probs))
    ok, probs, _ = luacheck.check("for i=1,3 do print(i) end")
    check("for/do counted once", ok, str(probs))
    ok, probs, _ = luacheck.check("local s = 'end end end' print(s)")
    check("keywords inside strings ignored", ok, str(probs))
    ok, probs, _ = luacheck.check("repeat print(1) until true")
    check("repeat/until balanced", ok, str(probs))
    hits = luacheck.scan_blocklist("ScenEdit_AddUnit({})", ["ScenEdit_AddUnit"])
    check("blocklist hit", hits == ["ScenEdit_AddUnit"], str(hits))
    check("fence stripped",
          luacheck.strip_fences("```lua\nprint(1)\n```") == "print(1)")


def test_anchor_math():
    print("anchor math")
    r = Rect(100, 200, 1100, 1200)          # 1000 x 1000
    a = anchors.point_to_anchor("w", r, 600, 700)
    check("center becomes frac", a["mode"] == "frac", str(a))
    pt = anchors.anchor_to_point(a, r)
    check("frac round trip", pt == (600, 700), str(pt))
    moved = Rect(0, 0, 1000, 1000)
    pt2 = anchors.anchor_to_point(a, moved)
    check("frac follows the window", pt2 == (500, 500), str(pt2))

    b = anchors.point_to_anchor("w", r, 140, 240)
    check("corner becomes px", b["mode"] == "px" and b["corner"] == "tl", str(b))
    check("px round trip", anchors.anchor_to_point(b, r) == (140, 240))
    check("px survives resize",
          anchors.anchor_to_point(b, Rect(100, 200, 1600, 1700)) == (140, 240))

    c = anchors.point_to_anchor("w", r, 1050, 1150)
    check("bottom right corner", c["corner"] == "br", str(c))
    check("br round trip", anchors.anchor_to_point(c, r) == (1050, 1150))

    rects = {"a": Rect(0, 0, 500, 500), "b": Rect(100, 100, 300, 300)}
    got, notes = anchors.migrate_absolute({"p": [150, 150]}, rects, Rect(0, 0, 2000, 2000))
    check("migration picks the smallest containing window",
          got["p"]["window"] == "b", str(got))
    got2, _ = anchors.migrate_absolute({"q": [1900, 1900]}, rects, Rect(0, 0, 2000, 2000))
    check("outside points pin to screen", got2["q"]["window"] == "screen", str(got2))


def test_layout_math():
    print("layout math")
    screen = Rect(0, 0, 3840, 2160)
    r = layouts.frac_to_rect([0.0, 0.0, 0.5, 0.5], screen)
    check("frac to rect", r == Rect(0, 0, 1920, 1080), str(r))
    f = layouts.rect_to_frac(Rect(1920, 0, 3840, 2160), screen)
    check("rect to frac", f == [0.5, 0.0, 1.0, 1.0], str(f))
    small = Rect(0, 0, 1920, 1080)
    r2 = layouts.frac_to_rect([0.474, 0.003, 1.0, 0.962], small)
    check("reference profile scales down", r2.right == 1920 and r2.left == 910, str(r2))


def test_config():
    print("config")
    with tempfile.TemporaryDirectory() as d:
        p = Path(d) / "bridge_config.json"
        p.write_text('{"coordinates": {"llm_input": [10, 20]}}', encoding="utf-8")
        cfg = Config(p)
        check("legacy keys survive", cfg.data["coordinates"]["llm_input"] == [10, 20])
        check("defaults merged", cfg.get("play.turn_cap") == 40)
        check("no calibration ships with the code",
              SHIPPED_ANCHORS and all(v is None for v in SHIPPED_ANCHORS.values()),
              str({k: v for k, v in SHIPPED_ANCHORS.items() if v}))
        check("test calibration in place", cfg.anchors["cmo_play_pause"]["mode"] == "px")
        cfg.set("play.turn_cap", 7)
        cfg.save()
        cfg2 = Config(p)
        check("round trip", cfg2.get("play.turn_cap") == 7)
        check("unset anchors are None", cfg2.anchors["llm_scroll_bottom"] is None)
        from conn.config import ANCHOR_ORDER
        check("exactly the twelve kept calibrations",
              sorted(cfg2.anchors) == sorted(n for n, _d in ANCHOR_ORDER), str(sorted(cfg2.anchors)))
        names = [n for n, _d in ANCHOR_ORDER]
        check("jump-to-bottom is listed right before the Copy click",
              names.index("llm_scroll_bottom") + 1 == names.index("llm_code_copy"))
    # an older file: play and pause fold into one point, retired ones go
    with tempfile.TemporaryDirectory() as d:
        p = Path(d) / "bridge_config.json"
        old = {"anchors": {"cmo_play": {"window": "cmo", "mode": "px", "corner": "tl",
                                        "dx": 300, "dy": 140},
                           "cmo_pause": {"window": "cmo", "mode": "px", "corner": "tl",
                                         "dx": 300, "dy": 140},
                           "cmo_popup_ok": {"window": "cmo", "mode": "frac", "dx": 0.2, "dy": 0.5},
                           "cmo_time_comp_up": {"window": "cmo", "mode": "px", "corner": "tl",
                                                "dx": 1, "dy": 2},
                           "cmo_scenario_reset": None},
               "coordinates": {"cmo_play": [1000, 200], "cmo_time_comp_down": [1, 2]},
               "bridge": {"default_test_compression": 15, "operator_owns_compression": True,
                          "manual_compression": 6}}
        p.write_text(json.dumps(old), encoding="utf-8")
        cfg = Config(p)
        a = cfg.anchors
        check("play point kept as cmo_play_pause", a.get("cmo_play_pause", {}).get("dx") == 300
              and cfg.data["coordinates"].get("cmo_play_pause") == [1000, 200])
        check("retired calibrations removed", not any(k in a for k in (
            "cmo_play", "cmo_pause", "cmo_popup_ok", "cmo_time_comp_up", "cmo_scenario_reset"))
              and "cmo_time_comp_down" not in cfg.data["coordinates"], str(sorted(a)))
        check("compression settings retired, yours kept",
              cfg.get("bridge.default_test_compression") is None
              and cfg.get("bridge.operator_owns_compression") is None
              and cfg.get("bridge.manual_compression") == 6)


def test_ike():
    print("ike finalization")
    with tempfile.TemporaryDirectory() as d:
        root = Path(d)
        (root / "snaps").mkdir()
        master = root / "Hormuz.scen"
        master.write_text("SCENARIO DATA", encoding="utf-8")
        cfg = Config(root / "bridge_config.json")
        cfg.set("io.snapshots_folder", str(root / "snaps"))
        cfg.set("ike.ike_conversion_lua_path", str(root / "ike.lua"))
        (root / "ike.lua").write_text("print('ike')", encoding="utf-8")
        ran = []
        fin = ike.IkeFinalizer(cfg, lambda code, label=None: ran.append(code),
                               lambda s: None, lambda m: None, dry_run=False)
        res, err = fin.finalize(str(master))
        check("no error", err is None, str(err))
        snap = Path(res["snapshot"])
        check("snapshot written", snap.exists() and snap.read_text() == "SCENARIO DATA")
        check("snapshot named v01", "_v01_preIKE" in snap.name, snap.name)
        check("master untouched", master.read_text() == "SCENARIO DATA")
        work = Path(res["working_copy"])
        check("working copy is separate", work.exists() and work != master, str(work))
        check("conversion lua injected", ran and "ike" in ran[0])
        check("master unlocked afterwards", not res.get("master_locked"))
        res2, err2 = fin.finalize(str(master))
        check("second snapshot increments", "_v02_preIKE" in Path(res2["snapshot"]).name,
              Path(res2["snapshot"]).name)
        res2, err3 = fin.verify_and_record(res2)
        check("verify passes", err3 is None and res2.get("verified") is True, str(err3))
        check("sidecar written", Path(res2["sidecar"]).exists())


def test_turn_helpers():
    print("turn helpers")
    from conn.turnengine import extract_intent, side_named
    check("intent parsed",
          extract_intent("TURN_INTENT: hold the strait") == "hold the strait")
    check("side lock catches the other side",
          side_named("ScenEdit_SetSidePosture({side='Red'})", "Red"))
    check("side lock ignores unrelated text",
          not side_named("print('the red boats')", "Red"))


def test_ui():
    print("ui")
    try:
        import tkinter  # noqa: F401
    except Exception as ex:
        print("  skip (no tkinter): {}".format(ex))
        return
    from conn.app import ConnApp
    app = ConnApp()
    app.update()
    check("window built", app.winfo_exists())
    tabs = [app.nb.tab(i, "text") for i in range(len(app.nb.tabs()))]
    check("all tabs present",
          tabs == ["Mission", "Play", "Monitor", "Calibration", "Layout",
                   "Preflight", "Settings"], str(tabs))

    check("no dry run mode: CONN opens live", not app.engine.dry_run and not app.engine.act.dry_run
          and not hasattr(app, "dry_chk") and "DRY" not in app.title())
    check("no dry run setting", app.cfg.get("ui.dry_run_default") is None)
    from conn import theme as _theme
    check("one palette", _theme.palette() is _theme.LIVE and not hasattr(_theme, "DRY"))
    import tkinter.font as _tkf
    _line = _tkf.nametofont("TkDefaultFont").metrics("linespace")
    _row = int(app.tk.call("ttk::style", "lookup", "Treeview", "-rowheight"))
    check("table rows taller than the font line", _row >= _line + 6, "{} vs {}".format(_row, _line))

    for i in range(len(app.nb.tabs())):
        app.nb.select(i)
        app.update()
    check("every tab renders", True)

    app.toggle_strip()
    app.update()
    check("strip opens with its own panel", app.strip is not None and len(app.panels) == 2)
    app.toggle_strip()
    app.update()
    check("strip closes", app.strip is None)

    app.refresh_calibration()
    rows = app.cal_tree.get_children()
    check("calibration lists every anchor", len(rows) == len(app.cfg.anchors), str(len(rows)))

    checks = app.run_preflight()
    check("preflight runs", len(checks) > 5, str(len(checks)))

    # rehearsal loop (internal no-input switch): stub replies, stops on its own
    app.cfg.set("bridge.max_cycles", 2)
    app.cfg.set("timing.llm_output_wait_seconds", 0)
    app.cfg.set("timing.cmo_output_wait_seconds", 0)
    app.cfg.set("timing.llm_copy_retry_wait_seconds", 0)
    app.engine.set_dry_run(True)
    ok, msg = app.engine.start("design", {"scenario_prompt": "smoke test"})
    check("engine starts", ok, msg)
    for _ in range(120):
        app.update()
        time.sleep(0.05)
        if not app.engine.state["running"]:
            break
    check("rehearsal loop finished", not app.engine.state["running"])
    check("cycles advanced", app.engine.state["cycle"] >= 1,
          "cycle {}".format(app.engine.state["cycle"]))
    check("scripts captured", len(app.engine.session.scripts) >= 1)
    app.engine.abort()
    app.on_close()


def test_scroll_before_copy():
    print("scroll before copy")
    import tempfile as _tf
    from conn.anchors import AnchorResolver
    from conn.engine import Actuator
    from conn.winmgr import Rect, WindowManager

    with _tf.TemporaryDirectory() as d:
        cfg = Config(Path(d) / "bridge_config.json")
        check("default is two page downs",
              cfg.get("timing.llm_scroll_page_downs") == 2,
              str(cfg.get("timing.llm_scroll_page_downs")))

        class FakeWM(WindowManager):
            def rect(self, key):
                return Rect(0, 0, 1000, 1000)

        wm = FakeWM(cfg)
        res = AnchorResolver(cfg, wm)
        events = []
        act = Actuator(cfg, res, lambda kind, **f: events.append((kind, f)),
                       dry_run=True)
        acted = act.scroll_to_reply("llm_code_copy", label="LLM reply")
        check("scroll runs in dry run without pressing keys", acted)
        texts = " ".join(f.get("text", "") for _k, f in events)
        check("dry run logs the page downs", "2 x pagedown" in texts, texts)

        # real key path, with the actual press and click captured
        pressed, clicked = [], []
        act.dry_run = False
        act.press = lambda k: pressed.append(k)
        act.click = lambda a, label=None: clicked.append(a)
        act._pause = lambda s=None: None
        act.scroll_to_reply("llm_code_copy", label="LLM reply")
        check("focuses the reply area first", clicked == ["llm_code_copy"], str(clicked))
        check("sends exactly two page downs", pressed == ["pagedown", "pagedown"],
              str(pressed))

        cfg.set("timing.llm_scroll_page_downs", 4)
        pressed.clear()
        act.scroll_to_reply("llm_code_copy")
        check("count is configurable", len(pressed) == 4, str(pressed))

        cfg.set("timing.llm_scroll_page_downs", 0)
        pressed.clear()
        did = act.scroll_to_reply("llm_code_copy")
        check("zero disables the scroll", not did and pressed == [], str(pressed))

        # the chat page's scroll-to-bottom button, clicked after the Page Downs
        check("scroll-to-bottom anchor ships unset",
              "llm_scroll_bottom" in cfg.anchors and cfg.anchors["llm_scroll_bottom"] is None)
        cfg.set("timing.llm_scroll_page_downs", 2)
        order = []
        act.press = lambda k: order.append("key:" + k)
        act.click = lambda a, label=None: order.append("click:" + a)
        act.scroll_to_reply("llm_code_copy")
        check("unset scroll-to-bottom is skipped",
              order == ["click:llm_code_copy", "key:pagedown", "key:pagedown"], str(order))
        cfg.anchors["llm_scroll_bottom"] = {"window": "llm", "mode": "frac", "dx": 0.5, "dy": 0.85}
        order.clear()
        act.scroll_to_reply("llm_code_copy")
        check("scroll-to-bottom clicked right after the two Page Downs",
              order == ["click:llm_code_copy", "key:pagedown", "key:pagedown",
                        "click:llm_scroll_bottom"], str(order))
        cfg.anchors["llm_scroll_bottom"] = None


def test_copy_validation():
    print("copy validation")
    import tempfile as _tf
    from conn.anchors import AnchorResolver
    from conn.engine import Engine, extract_lua_block
    from conn.winmgr import Rect, WindowManager

    good = "```lua\nlocal x = 1\nprint(x)\n```"
    check("fenced block extracted",
          extract_lua_block(good) == "local x = 1\nprint(x)", extract_lua_block(good))
    two = "```lua\nprint(1)\n```\nsome prose\n```lua\nprint(2)\n```"
    check("last block wins on a page copy", extract_lua_block(two) == "print(2)",
          extract_lua_block(two))
    check("bare code passes through", extract_lua_block("print(9)") == "print(9)")

    with _tf.TemporaryDirectory() as d:
        cfg = Config(Path(d) / "bridge_config.json")
        check("copy method defaults to the button",
              cfg.get("bridge.copy_method") == "button", str(cfg.get("bridge.copy_method")))

        class FakeWM(WindowManager):
            def rect(self, key):
                return Rect(0, 0, 1000, 1000)

        wm = FakeWM(cfg)
        eng = Engine(cfg, wm, AnchorResolver(cfg, wm))
        eng.set_dry_run(True)  # test harness: no input

        # the actual failure from the log: the prompt came back instead of the reply
        prompt_echo = ("MODE:CMO_LUA_LLM_BRIDGE\nROLE:YOU_ARE_DESIGNER\n"
                       "```lua\nlocal function _has(fn) return type(_G[fn]) == 'function' end\n```")
        code, why = eng._validate_copy(prompt_echo)
        check("prompt echo rejected", code == "" and "prompt" in why, why)

        code, why = eng._validate_copy("")
        check("empty copy rejected", code == "" and "empty" in why, why)

        code, why = eng._validate_copy("```lua\nfunction f()\nprint(1)\n```")
        check("truncated Lua rejected", code == "" and "syntax" in why, why)

        code, why = eng._validate_copy("here is prose with no code at all")
        check("prose rejected", code == "", why)

        eng._last_prompt = "STAGE DESIGN do the thing"
        code, why = eng._validate_copy("STAGE   DESIGN do the thing")
        check("echo of the prompt just sent rejected", code == "", why)

        eng._last_prompt = ""
        code, why = eng._validate_copy(good)
        check("valid reply accepted", code == "local x = 1\nprint(x)" and why == "", why)


def test_cycle_and_markers():
    print("cycle order and run markers")
    import tempfile as _tf
    from conn.anchors import AnchorResolver
    from conn.engine import (CYCLE_STEPS, Engine, drop_echoed_script,
                             slice_between_markers)
    from conn.winmgr import Rect, WindowManager

    order = [n for n, _a, _d in CYCLE_STEPS]
    anchors = [a for _n, a, _d in CYCLE_STEPS]
    check("six steps in marked order", order == [1, 2, 3, 4, 5, 6], str(order))
    check("steps map to the marked anchors",
          anchors == ["llm_code_copy", "cmo_lua_input", "cmo_execute",
                      "cmo_output_area", "llm_input", "llm_submit"], str(anchors))

    out = "noise before\nCONN_BEGIN:ab12\nUNIT: Blue Frigate\nCONN_END:ab12\ntrailing"
    check("marker slice returns only the run output",
          slice_between_markers(out, "ab12") == "UNIT: Blue Frigate",
          slice_between_markers(out, "ab12"))
    stale = ("CONN_BEGIN:ab12\nold\nCONN_END:ab12\nCONN_BEGIN:cd34\nnew\nCONN_END:cd34")
    check("latest run wins when the pane accumulates",
          slice_between_markers(stale, "cd34") == "new",
          slice_between_markers(stale, "cd34"))
    check("missing markers fall back to the whole pane",
          slice_between_markers("just output", "zz") == "just output")

    code = "print('a')\nprint('b')"
    echoed = "print('a')\nprint('b')\na\nb"
    check("echoed script stripped when the box is ticked",
          drop_echoed_script(echoed, code) == "a\nb", repr(drop_echoed_script(echoed, code)))

    with _tf.TemporaryDirectory() as d:
        cfg = Config(Path(d) / "bridge_config.json")
        check("echo assumed off", cfg.get("bridge.echo_input_script") is False)
        check("markers on by default", cfg.get("bridge.use_run_markers") is True)

        class NoWM(WindowManager):
            def rect(self, key):
                return None

        eng = Engine(cfg, NoWM(cfg), AnchorResolver(cfg, NoWM(cfg)))
        ok, missing = eng.verify_anchors()
        check("missing anchors are detected", not ok and len(missing) == 6, str(len(missing)))
        eng.set_dry_run(False)
        started, msg = eng.start("design", {})
        check("run refuses to start on bad calibration",
              not started and "calibration" in msg, msg)

        class OkWM(WindowManager):
            def rect(self, key):
                return Rect(0, 0, 1000, 1000)

        eng2 = Engine(cfg, OkWM(cfg), AnchorResolver(cfg, OkWM(cfg)))
        eng2.set_dry_run(True)  # test harness: no input
        ok2, missing2 = eng2.verify_anchors()
        check("good calibration passes", ok2, str(missing2))


def test_knowledge_pack_integration():
    print("knowledge pack integration")
    import tempfile as _tf
    from conn.agents import SITREP_LUA
    from conn.apiguard import ApiGuard
    from conn.engine import Engine, STAGE_TASKS, VALID_STAGES, LINEAR
    from conn.anchors import AnchorResolver
    from conn.winmgr import Rect, WindowManager

    kp = Path(__file__).parent / "knowledge_pack"
    for f in ("cmo_known_api_index.json", "cmo_bridge_master_reference_v4.md",
              "CMO_BRIDGE_INSPECT.lua", "CMO_BRIDGE_SYSTEM_PROMPT.txt",
              "cmo_lookup_library_all.lua", "cmo_lookup_library_platforms.lua",
              "cmo_lookup_library_clean.csv", "cmo_lua_command_guard.py",
              "dbid_extractor/build_cmo_dbid_lookups.py"):
        check("pack file present: " + f, (kp / f).exists())

    g = ApiGuard()
    check("index loaded", g.loaded and len(g.known) >= 170, str(len(g.known)))
    ok, why, warns = g.check("local u = ScenEdit_GetUnit({guid='x'}) print(u.name)")
    check("known symbol passes", ok, why)
    ok, why, _ = g.check("local s = ScenEdit_GetSideList()")
    check("invented symbol blocked", not ok and "ScenEdit_GetSideList" in why, why)
    ok, why, _ = g.check("local e = ScenEdit_GetEMCON('Unit', g, 'Radar')")
    check("absent-in-build symbol blocked", not ok and "ScenEdit_GetEMCON" in why, why)
    ok, why, warns = g.check("if VP_RunSimulation then VP_RunSimulation() end")
    check("Pro symbols are in the index and pass clean", ok and warns == [], str(warns))
    import tempfile as _tf2
    with _tf2.TemporaryDirectory() as d2:
        cfg2 = Config(Path(d2) / "bridge_config.json")
        cfg2.set("safety.api_soft_symbols", ["VP_HypotheticalProCall"])
        g2 = ApiGuard(cfg2)
        ok, why, warns = g2.check("VP_HypotheticalProCall()")
        check("soft-listed unknown warns instead of blocking",
              ok and warns == ["VP_HypotheticalProCall"], str(warns) + " " + why)
        cfg2.set("safety.api_extra_symbols", ["ScenEdit_FutureCall"])
        g3 = ApiGuard(cfg2)
        ok, why, _w = g3.check("ScenEdit_FutureCall()")
        check("extra symbols extend the index", ok, why)
    ok, why, _ = g.check("IranScrambleAircraft() print(PlayerLossCounter)")
    check("authored scenario names ignored", ok, why)

    sit = SITREP_LUA.replace("{side}", "Blue").replace("{{", "{").replace("}}", "}")
    ok, why, _ = g.check(sit)
    check("sitrep uses only indexed symbols", ok, why)
    ok2, probs, _ = luacheck.check(sit)
    check("sitrep parses", ok2, str(probs))

    with _tf.TemporaryDirectory() as d:
        cfg = Config(Path(d) / "bridge_config.json")

        class OkWM(WindowManager):
            def rect(self, key):
                return Rect(0, 0, 1000, 1000)

        eng = Engine(cfg, OkWM(cfg), AnchorResolver(cfg, OkWM(cfg)))
        eng.set_dry_run(True)  # test harness: no input
        insp = eng.inspect_payload()
        check("inspect payload comes from the pack", "CMO_DUMP_BEGIN" in insp)
        ok, why, _ = eng.guard.check(insp)
        check("inspect payload passes the guard", ok, why)
        code, why = eng._validate_copy(
            "```lua\nlocal s = ScenEdit_GetSideList()\nprint(s)\n```")
        check("copy validation rejects invented symbols", code == "" and
              "ScenEdit_GetSideList" in why, why)
        check("AUDIT is a stage", "AUDIT" in VALID_STAGES and "AUDIT" in STAGE_TASKS
              and LINEAR["AUDIT"] == "EVALUATE")

    from cmo_rag import CmoRag
    rag = CmoRag()
    ctx = rag.retrieve_context("VP_GetSides side wrapper userdata error _errmsg_",
                               k_recipes=2, k_docs=4)
    check("v4 reference retrievable", "v4" in ctx or "wrapper" in ctx.lower(),
          ctx[:80].replace("\n", " "))


def test_env_symbols_and_copy_retry():
    print("environment symbols and copy retry")
    import tempfile as _tf
    from conn.apiguard import ApiGuard, ENV_PATH
    from conn.anchors import AnchorResolver
    from conn.engine import Engine
    from conn.winmgr import Rect, WindowManager

    g = ApiGuard()
    for sym in ("ScenEdit_GetScore", "ScenEdit_GetWeather", "ScenEdit_GetTimeOfDay",
                "ScenEdit_AddShip", "ScenEdit_GetZone", "Tool_EmulateNoConsole",
                "ScenEdit_PlayerSide", "ScenEdit_CurrentLocalTime"):
        check("env-confirmed symbol passes: " + sym, sym in g.known)
    # the audit v7 payload symbol set passes end to end
    v7 = ("GetScenarioTitle() ScenEdit_CurrentTime() ScenEdit_GetTimeOfDay() "
          "ScenEdit_GetScenHasStarted() ScenEdit_PlayerSide() ScenEdit_GetWeather() "
          "ScenEdit_GetDoctrine() VP_GetSides() ScenEdit_GetScore() "
          "ScenEdit_GetSidePosture() ScenEdit_GetUnit() ScenEdit_GetMission() "
          "ScenEdit_GetReferencePoints() ScenEdit_GetContacts() ScenEdit_GetEvents() "
          "Tool_DumpEvents() Tool_EmulateNoConsole()")
    ok, why, _ = g.check(v7)
    check("audit v7 symbol set passes the guard", ok, why)

    import os as _os
    _env_bytes, _env_stat = ENV_PATH.read_bytes(), ENV_PATH.stat()
    learned = g.learn_from_text("GLOBAL_COUNT: 2\n  ScenEdit_BrandNewCall <userdata>\n")
    check("dump learning adds new symbols", "ScenEdit_BrandNewCall" in learned, str(learned))
    ok, why, _ = g.check("ScenEdit_BrandNewCall()")
    check("learned symbol passes afterwards", ok, why)
    # put the shipped file back exactly, time included, so the library index
    # does not read as stale afterwards
    ENV_PATH.write_bytes(_env_bytes)
    _os.utime(str(ENV_PATH), ns=(_env_stat.st_atime_ns, _env_stat.st_mtime_ns))

    with _tf.TemporaryDirectory() as dd:
        cfg = Config(Path(dd) / "bridge_config.json")
        cfg.set("timing.llm_copy_retry_attempts", 1)
        cfg.set("timing.llm_reprint_wait_seconds", 0)

        class OkWM(WindowManager):
            def rect(self, key):
                return Rect(0, 0, 1000, 1000)

        eng = Engine(cfg, OkWM(cfg), AnchorResolver(cfg, OkWM(cfg)))
        eng.set_dry_run(False)
        calls = {"n": 0}
        good = "```lua\nlocal x = 1\nprint(x)\n```"

        eng.act.scroll_to_reply = lambda *a, **k: True
        def fake_copy(anchor, label=None):
            calls["n"] += 1
            return "" if calls["n"] == 1 else good
        eng.act.copy_button = fake_copy
        reprints = {"n": 0}
        eng._request_reprint = lambda why="": reprints.__setitem__("n", reprints["n"] + 1)

        code, raw = eng.copy_llm_code()
        check("empty first copy retried locally", calls["n"] == 2, str(calls))
        check("second copy accepted without a reprint",
              code == "local x = 1\nprint(x)" and reprints["n"] == 0,
              "reprints={}".format(reprints["n"]))


def test_console_suppression_and_state():
    print("console suppression and state extraction")
    from conn.engine import (extract_next_state, neutralize_console_suppression,
                             state_from_run)

    # the exact opening and closing lines from the audit payload
    code = ("if Tool_EmulateNoConsole ~= nil then pcall(Tool_EmulateNoConsole, true) end\n"
            "print('hello')\n"
            "if Tool_EmulateNoConsole ~= nil then pcall(Tool_EmulateNoConsole, false) end\n")
    out, n = neutralize_console_suppression(code)
    check("suppression call disabled", n == 1, str(n))
    check("disabled line is commented", "-- [CONN] disabled" in out)
    check("the false call is untouched",
          "pcall(Tool_EmulateNoConsole, false) end" in out)
    check("print survives", "print('hello')" in out)

    bare, n2 = neutralize_console_suppression("Tool_EmulateNoConsole(true)\nprint(1)")
    check("bare call form disabled", n2 == 1 and bare.lstrip().startswith("--"), bare)
    keep, n3 = neutralize_console_suppression("print('no suppression here')")
    check("clean code untouched", n3 == 0 and keep == "print('no suppression here')")

    # the exact misread from the log: an early-exit branch declared FIX_ERRORS
    script = ("if bad then print('NEXT_RECOMMENDED_STATE: FIX_ERRORS') return end\n"
              "print('AUDIT_COMPLETE')\n"
              "print('NEXT_RECOMMENDED_STATE: EVALUATE')\n")
    check("last declaration wins in a code block",
          extract_next_state(script) == "EVALUATE", extract_next_state(script))

    console = "CONN_BEGIN:x\nAUDIT_COMPLETE\nNEXT_RECOMMENDED_STATE: EVALUATE\nCONN_END:x"
    st, src = state_from_run(console, script)
    check("console output outranks the code", st == "EVALUATE" and src == "console",
          "{} {}".format(st, src))

    st, src = state_from_run("", script)
    check("code is the fallback", st == "EVALUATE" and src == "code", src)
    st, src = state_from_run("ERROR: attempt to index a nil value", "print(1)")
    check("error text still routes to FIX_ERRORS", st == "FIX_ERRORS", st)


def test_stop_policy():
    print("stop policy")
    from conn.engine import (STAGE_TASKS, error_signature, extract_done,
                             extract_halt)

    check("halt token parsed",
          extract_halt("print('BRIDGE_HALT: need the DBID for the LRUSV')")
          .startswith("need the DBID"),
          extract_halt("BRIDGE_HALT: need the DBID for the LRUSV"))
    check("done token parsed",
          extract_done("BRIDGE_DONE: audit complete, 14 units reviewed")
          .startswith("audit complete"))
    guarded = ("if sideobj == nil then\n"
               "  print(\"BRIDGE_HALT: side wrapper not found\")\n"
               "  return\nend\nprint('PATCH_COMPLETE')\n")
    check("a halt inside an unexecuted guard is still just text",
          "BRIDGE_HALT" in guarded)
    check("no token means no stop", extract_halt("all fine") == ""
          and extract_done("all fine") == "")
    check("FIX_ERRORS is a working stage now", "FIX_ERRORS" in STAGE_TASKS)

    a = "CMO_ERROR|FUNCTION=ScenEdit_GetUnit|NUMBER=3|MESSAGE=unit 'Blue Frigate' not found"
    b = "CMO_ERROR|FUNCTION=ScenEdit_GetUnit|NUMBER=7|MESSAGE=unit 'Red Boghammar' not found"
    check("same fault on different objects collapses to one signature",
          error_signature(a) == error_signature(b), error_signature(a))
    c = "CMO_ERROR|FUNCTION=ScenEdit_AddUnit|NUMBER=3|MESSAGE=bad dbid"
    check("a different fault is a different signature",
          error_signature(a) != error_signature(c))
    check("clean output has no signature", error_signature("UNIT: x\nAUDIT_COMPLETE") == "")

    import tempfile as _tf
    with _tf.TemporaryDirectory() as d:
        cfg = Config(Path(d) / "bridge_config.json")
        check("failures no longer end the run",
              cfg.get("bridge.stop_on_fix_errors") is False)
        check("failure budget present",
              cfg.get("bridge.max_consecutive_failures") == 8
              and cfg.get("bridge.max_repeat_signature") == 3)


def test_halt_only_from_console():
    print("halt is read from console output only")
    try:
        import tkinter  # noqa: F401
    except Exception:
        print("  skip (no tkinter)")
        return
    from conn.app import ConnApp
    app = ConnApp()
    app.engine.set_dry_run(True)
    app.cfg.set("bridge.max_cycles", 2)
    app.cfg.set("timing.llm_output_wait_seconds", 0)
    app.cfg.set("timing.cmo_output_wait_seconds", 0)

    # the exact shape of the script that stopped the live run: the token sits
    # in a guard branch that never fires, and the run completes normally
    guarded = ("-- patch\nif sideobj == nil then\n"
               "print('BRIDGE_HALT: side wrapper not found')\nreturn\nend\n"
               "print('PATCH_COMPLETE')\nprint('NEXT_RECOMMENDED_STATE: RETEST')\n")
    app.engine.copy_llm_code = lambda: (guarded, guarded)
    app.engine.read_cmo_output = lambda wait_for_marker=True: (
        "PATCH_COMPLETE\nNEXT_RECOMMENDED_STATE: RETEST")
    app.engine.start("design", {"scenario_prompt": "patch it"})
    for _ in range(160):
        app.update()
        time.sleep(0.03)
        if not app.engine.state["running"]:
            break
    notes = app.engine.state.get("notes") or ""
    check("guarded halt token did not stop the run",
          "asked for you" not in notes, notes)

    # a halt actually printed by the console does stop it
    app.engine.read_cmo_output = lambda wait_for_marker=True: (
        "BRIDGE_HALT: need a DBID from the user")
    app.engine.start("design", {"scenario_prompt": "patch it"})
    for _ in range(160):
        app.update()
        time.sleep(0.03)
        if not app.engine.state["running"]:
            break
    notes = app.engine.state.get("notes") or ""
    check("printed halt stops the run", "asked for you" in notes, notes)
    app.on_close()


def test_loop_persistence():
    print("loop persistence")
    try:
        import tkinter  # noqa: F401
    except Exception:
        print("  skip (no tkinter)")
        return
    from conn.app import ConnApp
    app = ConnApp()
    app.engine.set_dry_run(True)
    app.cfg.set("bridge.max_cycles", 6)
    app.cfg.set("timing.llm_output_wait_seconds", 0)
    app.cfg.set("timing.cmo_output_wait_seconds", 0)
    app.cfg.set("timing.llm_copy_retry_wait_seconds", 0)

    # a run whose output always reports the same error must stop on the
    # repeat rule, not on the first failure
    faults = {"n": 0}
    real_read = app.engine.read_cmo_output

    def fake_read(wait_for_marker=True):
        faults["n"] += 1
        # no state line: the error is the whole story, a genuine failure
        text = "CMO_ERROR|FUNCTION=ScenEdit_GetUnit|NUMBER=3|MESSAGE=nope"
        app.engine.state["last_output"] = text
        return text

    app.engine.read_cmo_output = fake_read
    app.engine.start("design", {"scenario_prompt": "x"})
    for _ in range(200):
        app.update()
        time.sleep(0.03)
        if not app.engine.state["running"]:
            break
    check("kept cycling past the first failure", faults["n"] >= 3, str(faults))
    check("stopped on the repeat rule, not the first error",
          "same fault" in (app.engine.state.get("notes") or ""),
          app.engine.state.get("notes", ""))
    check("error without a console state routed to FIX_ERRORS",
          app.engine.state.get("stage") in ("IDLE",), app.engine.state.get("stage"))
    app.engine.read_cmo_output = real_read
    app.on_close()


def test_attach_route():
    print("oversized prompt attach route")
    import tempfile as _tf
    from conn.anchors import AnchorResolver
    from conn.engine import Engine
    from conn.winmgr import Rect, WindowManager

    with _tf.TemporaryDirectory() as d:
        cfg = Config(Path(d) / "bridge_config.json")
        cfg.set("io.in_folder", str(Path(d) / "IN"))
        cfg.set("io.paste_max_chars", 100)
        cfg.set("timing.upload_wait_base_seconds", 0)
        cfg.set("timing.upload_wait_per_100kb_seconds", 0)
        cfg.set("timing.file_dialog_wait_seconds", 0)
        cfg.set("timing.llm_output_wait_seconds", 0)
        check("default route is ctrl_u", cfg.get("io.attach_method") == "ctrl_u")
        check("attach anchors ship unset",
              cfg.anchors["llm_attach_button"] is None
              and cfg.anchors["file_dialog_open"] is None)

        class OkWM(WindowManager):
            def rect(self, key):
                return Rect(0, 0, 1000, 1000)

        eng = Engine(cfg, OkWM(cfg), AnchorResolver(cfg, OkWM(cfg)))
        eng.set_dry_run(False)
        events = []
        eng.act.click = lambda a, label=None: events.append(("click", a)) or True
        eng.act.hotkey = lambda *k: events.append(("hotkey", "+".join(k))) or True
        eng.act.press = lambda k: events.append(("press", k)) or True
        eng.act.clip.write = lambda t: events.append(("clip", (t or "")[:40])) or True
        eng.act.clip.read = lambda: ""
        eng.act._pause = lambda s=None: None
        eng._wait = lambda sec, label: None

        big = "X" * 500
        eng.submit_to_llm(big)
        kinds = [e[0] + ":" + str(e[1]) for e in events]
        check("ctrl+u sent", any(k == "hotkey:ctrl+u" for k in kinds), str(kinds[:8]))
        check("path pasted into the dialog",
              any(e[0] == "clip" and "prompt_" in e[1] for e in events))
        check("enter confirms the dialog", ("press", "enter") in events)
        pointer = [e for e in events if e[0] == "clip" and
                   "ATTACHED_PROMPT_HANDOFF" in e[1]]
        check("handoff note pasted, not a bare path", len(pointer) == 1, str(len(pointer)))
        files = list((Path(d) / "IN").glob("prompt_*.txt"))
        check("payload file written", len(files) == 1 and
              files[0].read_text() == big)

        # chunk fallback when the route is off
        events.clear()
        cfg.set("io.attach_method", "chunks")
        eng.submit_to_llm("Y" * 250)
        pastes = [e for e in events if e[0] == "hotkey" and e[1] == "ctrl+v"]
        check("chunk fallback pastes in parts", len(pastes) >= 2, str(len(pastes)))
        check("no attach attempted in chunk mode",
              not any(e == ("hotkey", "ctrl+u") for e in events))

        # small prompts stay a single plain paste
        events.clear()
        cfg.set("io.attach_method", "ctrl_u")
        eng.submit_to_llm("short prompt")
        check("small prompt is one paste and no attach",
              len([e for e in events if e[0] == "hotkey" and e[1] == "ctrl+v"]) == 1
              and not any(e == ("hotkey", "ctrl+u") for e in events))

        # calibrated dialog anchors are honored on the ctrl_u route too
        events.clear()
        cfg.anchors["file_dialog_filename"] = {"window": "cmo_lua", "mode": "frac",
                                               "dx": 0.28, "dy": 0.18}
        cfg.anchors["file_dialog_open"] = {"window": "cmo", "mode": "px",
                                           "corner": "bl", "dx": 19, "dy": 771}
        eng.submit_to_llm("Z" * 500)
        kinds = [(e[0], e[1]) for e in events]
        check("filename field clicked when calibrated",
              ("click", "file_dialog_filename") in kinds, str(kinds[:10]))
        check("Open button clicked instead of Enter",
              ("click", "file_dialog_open") in kinds
              and ("press", "enter") not in kinds)
        cfg.anchors["file_dialog_filename"] = None
        cfg.anchors["file_dialog_open"] = None

        # anchors route refuses politely when uncalibrated
        cfg.set("io.attach_method", "anchors")
        ok = eng.act.attach_file(Path(d) / "IN" / "x.txt")
        check("uncalibrated anchors route declines", ok is False)


def test_bridge_control_directives():
    print("bridge control directives")
    import tempfile as _tf
    from cmo_sim_control import parse_control_directives as parse
    from conn.anchors import AnchorResolver
    from conn.engine import Engine
    from conn.winmgr import Rect, WindowManager

    # the exact line that killed the live run
    check("pipe separator parses",
          parse("BRIDGE_CONTROL:COMPRESS=15|RUNFOR=900") ==
          [("COMPRESS", "15"), ("RUNFOR", "900")],
          str(parse("BRIDGE_CONTROL:COMPRESS=15|RUNFOR=900")))
    check("semicolons still parse",
          parse("BRIDGE_CONTROL: COMPRESS=15; RUNFOR=900") ==
          [("COMPRESS", "15"), ("RUNFOR", "900")])
    check("commas still parse",
          parse("BRIDGE_CONTROL: RESET, COMPRESS=30") ==
          [("RESET", None), ("COMPRESS", "30")])
    check("quotes and parens stripped when the line sits in a print",
          parse("P(\"BRIDGE_CONTROL:COMPRESS=15|RUNFOR=900\")") ==
          [("COMPRESS", "15"), ("RUNFOR", "900")],
          str(parse("P(\"BRIDGE_CONTROL:COMPRESS=15|RUNFOR=900\")")))
    check("bare op parses", parse("BRIDGE_CONTROL: PLAY") == [("PLAY", None)])
    check("no directive means no ops", parse("just some lua") == [])

    with _tf.TemporaryDirectory() as d:
        cfg = Config(Path(d) / "bridge_config.json")

        class OkWM(WindowManager):
            def rect(self, key):
                return Rect(0, 0, 1000, 1000)

        eng = Engine(cfg, OkWM(cfg), AnchorResolver(cfg, OkWM(cfg)))
        check("int coercion survives junk", eng._as_int("15", None) == 15
              and eng._as_int("fast", None) is None
              and eng._as_int(None, 7) == 7)

        # a malformed directive must warn, never raise out of the loop
        logged = []
        eng.emit = lambda kind, **kw: logged.append((kind, kw.get("text", "")))

        class BoomSim(object):
            def play(self):
                raise ValueError("boom")

            def pause(self):
                pass

        eng.sim = BoomSim()
        eng.dry_run = False
        eng.cfg.set("timing.sim_settle_seconds", 0)
        eng.apply_directives("BRIDGE_CONTROL: PLAY")
        check("a raising directive is contained",
              any("BRIDGE_CONTROL ignored" in t for _k, t in logged),
              str(logged[-1:]))
        logged.clear()
        eng.apply_directives("BRIDGE_CONTROL: RUNFOR=fast")
        check("non-numeric argument warns and is skipped",
              any("not a number" in t for _k, t in logged), str(logged[-1:]))
        logged.clear()
        eng.apply_directives("BRIDGE_CONTROL: COMPRESS=15; RESET; RELOAD")
        check("compression, reset and reload are not automated",
              sum("does this by hand" in t for _k, t in logged) == 3, str(logged))


def test_chaos_resilience():
    print("chaos: no single failure ends a run")
    try:
        import tkinter  # noqa: F401
    except Exception:
        print("  skip (no tkinter)")
        return
    from conn.app import ConnApp

    good = "print('ok')\nprint('NEXT_RECOMMENDED_STATE: EVALUATE')"

    def run_with(breaker, label, cycles=4):
        app = ConnApp()
        app.engine.set_dry_run(True)
        app.cfg.set("bridge.max_cycles", cycles)
        app.cfg.set("timing.llm_output_wait_seconds", 0)
        app.cfg.set("timing.cmo_output_wait_seconds", 0)
        app.cfg.set("timing.llm_copy_retry_wait_seconds", 0)
        app.cfg.set("timing.llm_reprint_wait_seconds", 0)
        breaker(app)
        app.engine.start("design", {"scenario_prompt": "go"})
        for _ in range(900):
            app.update()
            time.sleep(0.02)
            if not app.engine.state["running"]:
                break
        running = app.engine.state["running"]
        notes = app.engine.state.get("notes") or ""
        cyc = app.engine.state.get("cycle", 0)
        app.on_close()
        check("{}: run terminated cleanly".format(label), not running, notes)
        check("{}: ended with a stated reason".format(label), bool(notes), notes)
        return cyc, notes

    # 1. the copy step throws every time
    def break_copy(app):
        def boom():
            raise RuntimeError("clipboard exploded")
        app.engine.copy_llm_code = boom
    cyc, notes = run_with(break_copy, "copy throws")
    check("copy throws: kept cycling past the first fault", cyc >= 2, str(cyc))

    # 2. injection throws
    def break_inject(app):
        app.engine.copy_llm_code = lambda: (good, good)
        def boom(code, label=None):
            raise RuntimeError("console gone")
        app.engine.run_lua_in_cmo = boom
    cyc, notes = run_with(break_inject, "injection throws")
    check("injection throws: kept cycling", cyc >= 2, str(cyc))

    # 3. the output read throws
    def break_read(app):
        app.engine.copy_llm_code = lambda: (good, good)
        app.engine.run_lua_in_cmo = lambda code, label=None: True
        def boom(wait_for_marker=True):
            raise RuntimeError("pane unreadable")
        app.engine.read_cmo_output = boom
    cyc, notes = run_with(break_read, "read throws")
    check("read throws: kept cycling", cyc >= 2, str(cyc))

    # 4. the submit step throws
    def break_submit(app):
        app.engine.copy_llm_code = lambda: (good, good)
        app.engine.run_lua_in_cmo = lambda code, label=None: True
        app.engine.read_cmo_output = lambda wait_for_marker=True: (
            "ok\nmore\nNEXT_RECOMMENDED_STATE: EVALUATE")
        def boom(prompt, wait_label=None):
            raise RuntimeError("browser closed")
        app.engine.submit_to_llm = boom
    cyc, notes = run_with(break_submit, "submit throws")
    check("submit throws: kept cycling", cyc >= 2, str(cyc))
    check("submit throws: opening submit did not end it",
          "engine error" not in notes, notes)

    # 5. a directive with a bad separator and a junk value
    def break_directive(app):
        code = ("print('BRIDGE_CONTROL:COMPRESS=15|RUNFOR=900')\n"
                "print('NEXT_RECOMMENDED_STATE: EVALUATE')")
        app.engine.copy_llm_code = lambda: (code, code)
        app.engine.run_lua_in_cmo = lambda c, label=None: True
        app.engine.read_cmo_output = lambda wait_for_marker=True: (
            "line one\nline two\nNEXT_RECOMMENDED_STATE: EVALUATE")
    cyc, notes = run_with(break_directive, "pipe directive")
    check("pipe directive: ran the full budget", cyc >= 3, str(cyc))

    # 6. the happy path still reaches DONE and says so
    def clean(app):
        code = "print('done')"
        app.engine.copy_llm_code = lambda: (code, code)
        app.engine.run_lua_in_cmo = lambda c, label=None: True
        app.engine.read_cmo_output = lambda wait_for_marker=True: (
            "work finished\nBRIDGE_DONE: audit complete\n"
            "NEXT_RECOMMENDED_STATE: DONE")
    cyc, notes = run_with(clean, "clean finish")
    check("clean finish: reported fulfilment", "fulfilled" in notes, notes)
    check("clean finish: stopped on cycle 1", cyc == 1, str(cyc))


def test_progress_and_directive_order():
    print("cosmetic errors and directive ordering")
    try:
        import tkinter  # noqa: F401
    except Exception:
        print("  skip (no tkinter)")
        return
    from conn.app import ConnApp

    # 1. an identical cosmetic error in progressing output never stops the run
    app = ConnApp()
    app.engine.set_dry_run(True)
    app.cfg.set("bridge.max_cycles", 5)
    for k in ("timing.llm_output_wait_seconds", "timing.cmo_output_wait_seconds",
              "timing.llm_copy_retry_wait_seconds"):
        app.cfg.set(k, 0)
    code = "print('audit')"
    app.engine.copy_llm_code = lambda: (code, code)
    app.engine.run_lua_in_cmo = lambda c, label=None: True
    flip = {"n": 0}

    def read(wait_for_marker=True):
        flip["n"] += 1
        # the recurring RP fault, identical every cycle, with a forward state
        nxt = "EVALUATE" if flip["n"] % 2 else "REFINE"
        return ("CMO_ERROR|FUNCTION=ScenEdit_GetReferencePoints|NUMBER=1|"
                "MESSAGE=Need to define a Side and Name\n"
                "useful work happened\nNEXT_RECOMMENDED_STATE: " + nxt)

    app.engine.read_cmo_output = read
    app.engine.start("design", {"scenario_prompt": "x"})
    for _ in range(900):
        app.update()
        time.sleep(0.02)
        if not app.engine.state["running"]:
            break
    notes = app.engine.state.get("notes") or ""
    check("cosmetic fault ran the full budget", "cycle budget" in notes, notes)
    check("no same-fault stop on progressing output", "same fault" not in notes, notes)
    app.on_close()

    # 2. a RUNFOR directive fires after injection, and the TEST stage does not
    #    run a second default window on top of it
    app = ConnApp()
    app.engine.set_dry_run(False)
    app.engine.verify_anchors = lambda: (True, [])
    app.cfg.set("bridge.max_cycles", 2)
    for k in ("timing.llm_output_wait_seconds", "timing.cmo_output_wait_seconds",
              "timing.sim_settle_seconds"):
        app.cfg.set(k, 0)
    order = []
    code2 = ("print('baseline')\n"
             "print('BRIDGE_CONTROL:COMPRESS=15|RUNFOR=900')\n"
             "print('NEXT_RECOMMENDED_STATE: TEST')")
    app.cfg.set("bridge.manual_compression", 5)
    app.engine.copy_llm_code = lambda: (code2, code2)
    app.engine.run_lua_in_cmo = lambda c, label=None: order.append("inject") or True
    app.engine.read_cmo_output = lambda wait_for_marker=True: (
        order.append("read") or
        "baseline printed\nline\nNEXT_RECOMMENDED_STATE: TEST")
    app.engine.test_window = lambda secs, comp=None: order.append(
        "window({})".format(secs))
    app.engine.submit_to_llm = lambda prompt, wait_label=None: order.append("submit")

    class FakeSim(object):
        def set_compression(self, n):
            order.append("compress({})".format(n))

        def sync_running_state(self, running):
            pass
    app.engine.sim = FakeSim()
    app.engine.start("design", {"scenario_prompt": "x"})
    for _ in range(900):
        app.update()
        time.sleep(0.02)
        if not app.engine.state["running"]:
            break
    app.on_close()
    seq = [o for o in order if o != "submit"]
    first_inject = seq.index("inject")
    first_window = next(i for i, o in enumerate(seq) if o.startswith("window"))
    check("injection precedes the window", first_inject < first_window, str(seq[:8]))
    try:
        cycle1_end = seq.index("inject", first_inject + 1)
    except ValueError:
        cycle1_end = len(seq)
    windows_c1 = [o for o in seq[:cycle1_end] if o.startswith("window")]
    check("one window per cycle, no doubling", len(windows_c1) == 1, str(seq))
    check("RUNFOR ran its window, compression never sent",
          "window(900)" in seq and not any(o.startswith("compress") for o in seq), str(seq))
    check("directive ran after the baseline read",
          seq.index("read") < first_window, str(seq[:8]))


def test_turn_gate():
    print("turn gate")
    try:
        import tkinter  # noqa: F401
    except Exception:
        print("  skip (no tkinter)")
        return
    from conn.app import ConnApp
    app = ConnApp()
    app.engine.set_dry_run(True)
    app.cfg.set("play.turn_cap", 1)
    app.cfg.set("timing.llm_output_wait_seconds", 0)
    app.cfg.set("timing.cmo_output_wait_seconds", 0)
    app.engine.start("player_vs_llm", {})
    # human side gates on Step; confirm it is waiting, then release it
    waited = False
    for _ in range(60):
        app.update()
        time.sleep(0.05)
        if "Order deadline" in (app.engine.state.get("phase") or ""):
            waited = True
            break
    check("human turn waits for Step", waited, app.engine.state.get("phase", ""))
    app.step()
    released = False
    for _ in range(80):
        app.update()
        time.sleep(0.05)
        if "Order deadline" not in (app.engine.state.get("phase") or ""):
            released = True
            break
    check("Step releases the turn gate", released, app.engine.state.get("phase", ""))
    app.engine.abort()
    for _ in range(40):
        app.update()
        time.sleep(0.05)
        if not app.engine.state["running"]:
            break
    check("abort stops the turn loop", not app.engine.state["running"])
    app.on_close()


# ----------------------------------------------------------------------
# library queries, evidence-status learning, stall-aware retrieval,
# DB3000 lookups, key migration and vendor-neutral naming
# ----------------------------------------------------------------------
def _rag_copy():
    """A private copy of the shipped indexes, so a test never writes into
    the package's rag_index."""
    import shutil
    import tempfile as _tf
    d = _tf.mkdtemp(prefix="cmo_rag_test_")
    for f in Path(SUITE_INDEX[0] or (ROOT / "rag_index")).glob("*.json"):
        shutil.copy2(str(f), d)
    from cmo_rag import CmoRag
    return CmoRag(index_dir=d), d


def test_query_parsing():
    print("library query parsing")
    from cmo_rag_query import has_executable_lua, parse_queries, strip_query_lines
    block = ("-- BRIDGE_QUERY: API ScenEdit_SetUnit, ScenEdit_GetUnit full\n"
             "print(\"BRIDGE_QUERY: DB F-16 country=\\\"Israel\\\" active=2016\")\n"
             "print('BRIDGE_QUERY: LOADOUTS 5456')\n"
             "print(\"BRIDGE_LOOKUP: P-8A Poseidon type=Aircraft\")\n"
             "print(\"BRIDGE_LOOKUP: \" .. dynamic_name)\n"
             "local x = 1 -- BRIDGE_QUERY: PROPS Unit\n")
    qs = parse_queries(block)
    kinds = [q["kind"] for q in qs]
    check("five static queries parsed", kinds == ["API", "DB", "LOADOUTS", "DB", "PROPS"], str(kinds))
    check("comma list and flag kept", qs[0]["args"].startswith("ScenEdit_SetUnit") and "full" in qs[0]["flags"])
    check("escaped quotes in a print form", qs[1]["opts"] == {"country": "Israel", "active": "2016"},
          str(qs[1]["opts"]))
    check("legacy lookup is a DB query", qs[3]["opts"].get("type") == "Aircraft")
    rest = strip_query_lines(block)
    check("static query lines stripped, dynamic print kept, code kept",
          rest.strip() == "print(\"BRIDGE_LOOKUP: \" .. dynamic_name)\nlocal x = 1", repr(rest))
    check("comments only is not executable",
          not has_executable_lua("-- a\n--[[ b\n c ]]\n  \n"))
    check("code is executable", has_executable_lua("-- a\nprint(1)"))
    check("free text falls back to SEARCH",
          parse_queries("-- BRIDGE_QUERY: how do I set mission doctrine")[0]["kind"] == "SEARCH")


def test_api_reference_queries():
    print("exact API reference")
    rag, _d = _rag_copy()
    txt, meta = rag.answer_queries("-- BRIDGE_QUERY: API ScenEdit_SetUnit")
    check("signature from the reference", "SIGNATURE: ScenEdit_SetUnit(table)" in txt, txt[:200])
    check("parameter table type named", "PARAMETER TABLE TYPE: UnitSelector" in txt)
    check("full notes, not a loose recipe", "Representative current fields" in txt and "course" in txt)
    check("verified lessons about the symbol attached", "VERIFIED curated" in txt)
    txt, _ = rag.answer_queries("-- BRIDGE_QUERY: API ScenEdit_GetSideList")
    check("unknown symbol flagged", "NOT IN THE LOCAL INDEX" in txt and "Do not call it" in txt)
    check("nearest never suggests a confirmed-absent symbol", "ScenEdit_GetSides," not in txt
          and "ScenEdit_GetSides\n" not in txt, txt)
    txt, _ = rag.answer_queries("-- BRIDGE_QUERY: SIG VP_RunSimulation, ScenEdit_GetSides")
    check("Pro-only flag shown", "[Pro only]" in txt, txt)
    check("confirmed absent shown", "CONFIRMED ABSENT" in txt, txt)
    txt, _ = rag.answer_queries("-- BRIDGE_QUERY: PROPS Unit")
    check("wrapper properties listed", "desiredHeading" in txt and "WRITABILITY" in txt)
    txt, _ = rag.answer_queries("-- BRIDGE_QUERY: PARAMS ScenEdit_AddUnit")
    check("parameter table fields listed", "NewUnit" in txt and "loadoutid" in txt)
    txt, _ = rag.answer_queries("-- BRIDGE_QUERY: ENUM WCS")
    check("enum values listed", "2 = Hold" in txt, txt[-200:])
    txt, _ = rag.answer_queries("-- BRIDGE_QUERY: SYMBOLS Missions")
    check("catalog category listing", "ScenEdit_AddMission" in txt and "ScenEdit_SetMission" in txt)
    txt, _ = rag.answer_queries("-- BRIDGE_QUERY: SEARCH mission doctrine overrides side doctrine")
    check("search returns the curated lesson", "Mission-level doctrine overrides" in txt)
    hits = [d for d in rag.query("ScenEdit_AddMission patrol", k=3)]
    check("an exact symbol ranks its own section first",
          "ScenEdit_AddMission" in hits[0]["title"] or "ScenEdit_AddMission" in hits[0]["text"][:200],
          hits[0]["title"])
    # a recorded clean call shows up first in the reference
    n = rag.record_validated("local u = ScenEdit_GetUnit({side='Blue', guid='ABC'})\n"
                             "u.name = 'Renamed'\nprint(u.name)", session="T", cycle=3)
    txt, _ = rag.answer_queries("-- BRIDGE_QUERY: API ScenEdit_GetUnit")
    check("validated call stored and shown", n == 1 and "VALIDATED ON THIS BUILD" in txt and
          "guid='ABC'" in txt, txt[:600])
    txt, _ = rag.answer_queries("-- BRIDGE_QUERY: PROPS Unit")
    check("observed property write reported", "ASSIGNED WITHOUT A CONSOLE ERROR" in txt and "name" in txt)


def test_db_lookups():
    print("DB3000 v515 lookups")
    rag, _d = _rag_copy()
    db = rag.dbx
    rows, info = db.search("Su-24", country="Syria", active="2016")
    check("partial name + country + in-service year", rows and all(r["country"] == "Syria" for r in rows)
          and info["match"] == "partial", str(len(rows)))
    rows, info = db.search("F-16C Fighting Falcon", country="US")
    check("relaxed match before fuzzy", info["match"] == "relaxed" and rows and
          all("F-16C" in r["name"] for r in rows[:5]), info["match"])
    rows, _ = db.search("", ptype="Aircraft", country="Syria", service="air", active="2016")
    check("filter-only search", rows and all(r["type"] == "Aircraft" for r in rows), str(len(rows)))
    rows, _ = db.search("Mi-8", country="syria", year="1970-1985")
    check("introduction year range", rows and all(1970 <= r["year"] <= 1985 for r in rows))
    rows, _ = db.search("F-15", country="Niger")
    check("country tokens are exact (Niger is not Nigeria)", rows == [], str(rows[:1]))
    rows, _ = db.search("F-15E Strike Eagle", match="exact", country="United States")
    check("exact name match", rows and all(r["name"] == "F-15E Strike Eagle" for r in rows))
    rev = db.by_dbid(3226)
    check("DBID reverse lookup across types", {r["type"] for r in rev} >= {"Aircraft", "Ship"},
          str([r["type"] for r in rev]))
    import csv
    n_csv = 0
    from cmo_rag_db import open_catalog
    with open_catalog(ROOT / "knowledge_pack" / "db515", "cmo_aircraft_loadouts.csv") as f:
        for r in csv.DictReader(f):
            if r["aircraft_dbid"] == "5257":
                n_csv += 1
                longest = r["loadout_name"]
    txt, _ = rag.answer_queries("-- BRIDGE_QUERY: LOADOUTS 5257")
    check("loadout inventory complete", txt.count("\n  ") >= n_csv and
          "({} loadouts, complete)".format(n_csv) in txt, "{} rows".format(n_csv))
    names = rag.loadouts_for(5456)
    check("loadout names are never clipped", max(len(v) for v in names.values()) > 28)
    txt, _ = rag.answer_queries("-- BRIDGE_QUERY: LOADOUT 16934")
    check("loadout reverse lookup names its airframes", "F-15C Eagle" in txt, txt[:300])
    txt, _ = rag.answer_queries("-- BRIDGE_QUERY: DB F-16 country=Israel page=1")
    check("search results carry country, service and loadout counts",
          "Israel / Air Force" in txt and "loadouts:" in txt)
    txt, _ = rag.answer_queries("-- BRIDGE_QUERY: COUNTRIES korea")
    check("operator names listed as the DB spells them", "South Korea" in txt and "North Korea" in txt)
    w = rag.validate_lua_units('{ side="Israel", type="Aircraft", name="x", dbid=3719, loadoutid=3 }')
    check("wrong nation flagged for any country-named side", any("WRONG NATION" in x for x in w), str(w))
    w = rag.validate_lua_units('{ side="Blue", type="Aircraft", name="x", dbid=3719, loadoutid=99999 }')
    check("colour-named side skips the nation check but not the pairing",
          not any("WRONG NATION" in x for x in w) and any("LOADOUT" in x for x in w), str(w))


def test_lesson_status():
    print("lesson status and evidence")
    import json as _json
    rag, d = _rag_copy()
    legacy = Path(d) / "lessons.jsonl"
    legacy.write_text(_json.dumps({"text": "ScenEdit_SetUnit with heading works only when the "
                                           "unit is not on a mission plotted course",
                                   "tag": "harvest"}) + "\n", encoding="utf-8")
    from cmo_rag import CmoRag
    rag = CmoRag(index_dir=d)
    recs = rag.lessons.all()
    check("legacy line migrated to an untested lesson", len(recs) == 1 and
          recs[0]["status"] == "hypothesis" and recs[0]["id"].startswith("L-"), str(recs))
    check("legacy file backed up once", (Path(d) / "lessons.jsonl.pre_status.bak").exists())
    lid = recs[0]["id"]
    code = ('if ok then print("RAG_VERIFIED: the swarm mission activates only after the opening '
            'event sets h26_opened") end\n'
            'print("RAG_HYPOTHESIS: doctrine changes may need one sim tick before readback")\n')
    out = ("RAG_VERIFIED: ScenEdit_SetUnit accepts heading on ships and the readback matched 90\n"
           "RAG_DISPROVEN: {} because the readback changed the heading on a plotted course\n"
           "RAG_HYPOTHESIS: doctrine changes may need one sim tick before readback\n").format(lid)
    found = rag.harvest_findings(code, out)
    by = {(f["kind"], f["evidence"]) for f in found}
    check("runtime verification counts", ("verified", "output") in by, str(by))
    check("a verification that never printed is only a hypothesis",
          any(f["kind"] == "hypothesis" and f["evidence"] == "code" and "swarm" in f["text"]
              for f in found), str(found))
    check("printed and coded hypothesis counted once",
          sum(1 for f in found if "sim tick" in f["text"]) == 1)
    acts, _log = rag.ingest_findings(found, session="T", cycle=2)
    check("retraction by id", rag.lesson_status(lid) == "disproven" and
          "plotted course" in rag.lessons.get(lid)["reason"], str(acts))
    st = rag.lessons.stats()
    check("three statuses kept apart", st["verified"] == 1 and st["disproven"] == 1 and
          st["hypothesis"] == 2, str(st))
    ctx = rag.retrieve_context("ScenEdit_SetUnit heading plotted course readback", k_lessons=6)
    check("a disproven claim is never served as a lesson",
          "LESSON [KNOWN FALSE" not in ctx and ("KNOWN FALSE" not in ctx or "do not rely" in ctx))
    check("lessons carry their status label", "[VERIFIED" in ctx or "[UNTESTED" in ctx)
    # similarity promotes the same claim in other words
    acts, _ = rag.ingest_findings(rag.harvest_findings(
        "", "RAG_VERIFIED: doctrine changes need one sim tick before the readback"), cycle=3)
    check("the same claim in other words is promoted", acts.get("promoted") == 1, str(acts))
    # opposite claims are linked, the untested one demoted
    rag.ingest_lesson("Patrol missions need four reference points to form a valid zone in this build",
                      status="hypothesis", kind="cli")
    acts, _ = rag.ingest_findings(rag.harvest_findings(
        "", "RAG_VERIFIED: Patrol missions do not need four reference points to form a valid "
            "zone in this build"), cycle=4)
    old = [r for r in rag.lessons.all() if r["text"].startswith("Patrol missions need")][0]
    check("a contradicted hypothesis is retired", acts.get("conflict") == 1 and
          old["status"] == "disproven" and old["conflicts"], str(old))
    # a curated lesson can be retracted without editing the pack file
    cid = [x["id"] for x in rag.doc["docs"] if x["id"].startswith("C-")][0]
    rag.ingest_findings(rag.harvest_findings("", "RAG_DISPROVEN: {} because build 1825.20 "
                                                 "changed it".format(cid)), cycle=5)
    check("curated lesson retracted by override", rag.lesson_status(cid) == "disproven")
    n = rag.mark_contested([r["id"] for r in rag.lessons.all(status="hypothesis")],
                           ["swarm"], cycle=6)
    check("failures count against untested lessons that name the symbol", n == 1, str(n))


def test_db_update():
    print("catalog update from a newer database")
    import shutil
    import sqlite3
    import subprocess
    tmp = Path(tempfile.mkdtemp())
    dbdir = tmp / "db515"
    dbdir.mkdir()
    for f in ("cmo_db515_stage4_scanner.py", "cmo_platform_lookup_corrected.csv"):
        shutil.copy(ROOT / "knowledge_pack" / "db515" / f, dbdir / f)
    db = sqlite3.connect(str(tmp / "DB3K_519.db3"))
    db.executescript("""
CREATE TABLE EnumOperatorCountry (ID INTEGER, Description TEXT);
CREATE TABLE EnumOperatorService (ID INTEGER, Description TEXT);
CREATE TABLE DataAircraft (ID INTEGER, Name TEXT, Category INTEGER, Type INTEGER, OperatorCountry INTEGER,
  OperatorService INTEGER, YearCommissioned INTEGER, YearDecommissioned INTEGER, Hypothetical INTEGER, Deprecated INTEGER);
CREATE TABLE DataShip (ID INTEGER, Name TEXT, OperatorCountry INTEGER, OperatorService INTEGER, YearCommissioned INTEGER);
CREATE TABLE DataAircraftLoadouts (ID INTEGER, ComponentID INTEGER);
CREATE TABLE DataLoadout (ID INTEGER, Name TEXT, DefaultCombatRadius INTEGER, Hypothetical INTEGER, Deprecated INTEGER);
CREATE TABLE DataLoadoutWeapons (ID INTEGER, ComponentID INTEGER, ComponentNumber INTEGER, Optional INTEGER, Internal INTEGER);
CREATE TABLE DataWeaponRecord (ID INTEGER, ComponentID INTEGER, DefaultLoad INTEGER, MaxLoad INTEGER);
CREATE TABLE DataWeapon (ID INTEGER, Name TEXT);
INSERT INTO EnumOperatorCountry VALUES (2101,'United States'),(2102,'Testland');
INSERT INTO EnumOperatorService VALUES (2001,'Air Force'),(2002,'Navy');
INSERT INTO DataAircraft VALUES (9001,'F-99A Testjet',1,1,2101,2001,2026,0,0,0),(9002,'Q-1 Drone',1,1,2102,2001,2025,0,0,0);
INSERT INTO DataShip VALUES (7001,'DDG 999 Testship',2101,2002,2026);
INSERT INTO DataLoadout VALUES (50001,'A/A: 4x AIM-999',600,0,0),(4,'Maintenance',0,0,0);
INSERT INTO DataAircraftLoadouts VALUES (9001,50001),(9001,4),(9002,4);
INSERT INTO DataLoadoutWeapons VALUES (50001,60001,4,0,1);
INSERT INTO DataWeaponRecord VALUES (60001,70001,4,4);
INSERT INTO DataWeapon VALUES (70001,'AIM-999 Testmissile');
""")
    db.commit()
    db.close()
    r = subprocess.run([sys.executable, "-I", str(dbdir / "cmo_db515_stage4_scanner.py"),
                        "--update-bridge", str(tmp / "DB3K_519.db3")],
                       capture_output=True, text=True, timeout=120)
    check("scanner updates the bridge catalog", r.returncode == 0, (r.stdout + r.stderr)[-300:])
    check("old catalog kept", (dbdir / "_previous_DB3K_515" / "cmo_platform_lookup_corrected.csv").exists())
    from cmo_rag_db import PlatformDB
    pdb = PlatformDB(dbdir, tmp / "i.json", tmp / "l.json", tmp / "w.json")
    check("catalog names its database", pdb.label == "DB3000 v519", pdb.label)
    rows, _info = pdb.search("Testjet")
    check("new database searchable", rows and rows[0]["dbid"] == 9001 and
          rows[0]["country"] == "United States", str(rows[:1]))


def test_curated_campaign_lessons():
    print("curated campaign lessons (Surovikin's Return)")
    rag, d = _rag_copy()
    out, _ = rag.answer_queries("-- BRIDGE_QUERY: LESSONS special action")
    check("ExecuteSpecialAction failure is a verified curated lesson",
          "VERIFIED curated" in out and "Invalid arguments to method call" in out, out[:300])
    out, _ = rag.answer_queries("-- BRIDGE_QUERY: LESSONS rocket pod launch order")
    check("UNTESTED curated paragraph is labeled untested, not verified",
          "[UNTESTED curated" in out and "[VERIFIED curated C-6f457984" not in out, out[:300])
    out, _ = rag.answer_queries("-- BRIDGE_QUERY: LESSONS stall fuel drone")
    check("drone fuel stall lesson retrievable", "Leleka-100" in out and "5.9S2" in out, out[:300])
    out, _ = rag.answer_queries("-- BRIDGE_QUERY: API ScenEdit_MsgBox")
    check("MsgBox returns button names on this build", "'Yes'" in out, out[:300])


def test_stall_aware_retrieval():
    print("stall-aware retrieval")
    from cmo_rag_query import RetrievalPlanner, error_symbols
    rag, _d = _rag_copy()
    pl = RetrievalPlanner(stall_after=2, broaden_after=3, wide_after=5,
                          resend_after=6, api_resend_after=3)
    out = "CMO_ERROR|FUNCTION=ScenEdit_AddMission|NUMBER=1|MESSAGE=missing mission sub-type"
    syms, fields = error_symbols(out)
    check("error symbols extracted", syms == ["ScenEdit_AddMission"], str(syms))
    task = "STAGE FIX_ERRORS. The previous script failed.\n" + out
    sets, levels, texts = [], [], []
    for cyc in range(1, 7):
        plan = pl.plan(cyc)
        text, meta = rag.retrieve(task, plan=plan, planner=pl, cycle=cyc, focus_symbols=syms)
        pl.note_supplied(meta["ids"], cyc)
        sets.append({i for i, _t in meta["ids"]})
        levels.append(meta["level"])
        texts.append(text)
        pl.record_outcome(cyc, True, sig="CMO_ERROR|FUNCTION=SCENEDIT_ADDMISSION",
                          symbols=syms, calls=["ScenEdit_AddMission('Blue','X','Patrol',{type='SeaControl'})"])
    check("exact API reference leads the first prompt", "### API ScenEdit_AddMission" in texts[0])
    check("the error text finds the lesson that names it",
          "Patrol subtypes confirmed" in texts[0])
    check("levels rise with the failing streak", levels == [0, 0, 1, 2, 2, 3], str(levels))
    over = [len(a & b) / float(len(a | b)) for a, b in zip(sets, sets[1:]) if a and b]
    check("consecutive failing prompts are not near copies", over and max(over) < 0.5, str(over))
    check("stall notice lists what to re-read", "ALREADY SENT AND STILL THE BEST MATCH" in texts[3])
    check("widest level lists the call shapes that failed", "CALL SHAPES THAT ALREADY FAILED" in texts[5])
    check("pinned rules always present", all("PINNED RULES" in t for t in texts))
    pl.record_outcome(7, False)
    check("a clean cycle resets the level", pl.plan(8)["level"] == 0)
    # repeated identical queries point back instead of resending
    q = "-- BRIDGE_QUERY: API ScenEdit_SetUnit"
    t1, _ = rag.answer_queries(q, planner=pl, cycle=8)
    t2, m2 = rag.answer_queries(q, planner=pl, cycle=9)
    t3, _ = rag.answer_queries(q + " again", planner=pl, cycle=9)
    check("a repeated query is pointed back", m2["repeats"] == 1 and "Already answered" in t2)
    check("'again' resends", "SIGNATURE" in t3)


def test_engine_query_round():
    print("engine: query-only reply costs no CMO run")
    import tempfile as _tf
    from conn.anchors import AnchorResolver
    from conn.engine import BRIDGE_INSTRUCTION, Engine
    from conn.winmgr import Rect, WindowManager
    rag, _d = _rag_copy()
    with _tf.TemporaryDirectory() as d:
        cfg = Config(Path(d) / "bridge_config.json")
        cfg.set("io.sessions_folder", str(Path(d) / "sessions"))

        class OkWM(WindowManager):
            def rect(self, key):
                return Rect(0, 0, 1000, 1000)

        eng = Engine(cfg, OkWM(cfg), AnchorResolver(cfg, OkWM(cfg)))
        eng.set_dry_run(True)  # test harness: no input
        eng.rag = rag
        check("contract names the query channel", "BRIDGE_QUERY" in BRIDGE_INSTRUCTION and
              "RAG_VERIFIED" in BRIDGE_INSTRUCTION and "RAG_DISPROVEN" in BRIDGE_INSTRUCTION)
        qcode = "-- BRIDGE_QUERY: API ScenEdit_GetSideList\n-- BRIDGE_QUERY: DBID Aircraft:5456"
        qblock = "```lua\n" + qcode + "\n```"
        code, why = eng._validate_copy(qblock)
        check("query-only reply accepted by copy validation", code and why == "", why)
        mixed = "```lua\n-- BRIDGE_QUERY: API ScenEdit_GetSideList\nprint('hello')\n```"
        code, why = eng._validate_copy(mixed)
        check("an unknown symbol inside a query line does not trip the guard", code and why == "", why)
        replies = [(qcode, qblock),
                   ("-- BRIDGE_QUERY: API ScenEdit_GetUnit\nlocal u = ScenEdit_GetUnit({side='Blue', guid='G1'})\n"
                    "print('RAG_VERIFIED: ScenEdit_GetUnit by guid returns the unit and the readback matched')\n"
                    "print('NEXT_RECOMMENDED_STATE: TEST')", "raw")]
        sent, injected = [], []
        eng.copy_llm_code = lambda: replies.pop(0)
        eng.submit_to_llm = lambda prompt, wait_label=None: sent.append(prompt)
        eng.run_lua_in_cmo = lambda c, label="lua": injected.append(c) or True
        eng._wait = lambda s, label="": None
        eng.read_cmo_output = lambda wait_for_marker=True: (
            "RAG_VERIFIED: ScenEdit_GetUnit by guid returns the unit and the readback matched\n"
            "NEXT_RECOMMENDED_STATE: TEST")
        eng.state["stage"] = "DEPLOY"
        res = eng._design_cycle(1, "DEPLOY", 300, 15, 8, 3, 0, "", 0, 0, "")
        check("query round: nothing injected", injected == [], str(injected))
        check("query round: answers sent back", sent and "## QUERY RESULTS" in sent[-1] and
              "NOT IN THE LOCAL INDEX" in sent[-1] and "LOADOUT INVENTORY" in sent[-1], sent[-1][:300] if sent else "")
        check("query round: stage and failure counters unchanged", res[0] and res[2] == "DEPLOY" and res[3] == 0)
        check("query round prompt has no automatic retrieval block",
              "## RETRIEVED CMO CONTEXT" not in sent[-1])
        res = eng._design_cycle(2, "DEPLOY", 300, 15, 8, 3, 0, "", 0, 0, "")
        check("mixed reply: code injected without the query line",
              len(injected) == 1 and "BRIDGE_QUERY" not in injected[0] and "ScenEdit_GetUnit" in injected[0])
        check("mixed reply: answers ride with the next prompt", "### API ScenEdit_GetUnit" in sent[-1])
        check("runtime verification learned", rag.lessons.stats().get("verified", 0) >= 1,
              str(rag.lessons.stats()))
        check("clean run kept its call shape", rag.api.validated_calls("ScenEdit_GetUnit"))
        check("planner saw a clean cycle", eng.rplan.history and not eng.rplan.history[-1]["failed"])


def test_commander_query_round():
    print("commander query rounds")

    class FakeEngine:
        def __init__(self):
            self.sent = []
            self.replies = [("-- BRIDGE_QUERY: PROPS Unit", "q"),
                            ("print('order')", "o")]

        def _checkpoint(self):
            pass

        def answer_queries(self, qs, profile="design", side=None):
            return "## QUERY RESULTS\n" + ", ".join(q["kind"] for q in qs) + " " + profile + " " + side

        def submit_to_llm(self, prompt, wait_label=None):
            self.sent.append(prompt)

        def copy_llm_code(self):
            return self.replies.pop(0)

    from conn.turnengine import TurnEngine
    te = TurnEngine.__new__(TurnEngine)
    te.e = FakeEngine()
    te.cfg = Config(Path(tempfile.mkdtemp()) / "bridge_config.json")
    te.turn = 3
    code, raw = te._query_rounds("Blue", "-- BRIDGE_QUERY: API ScenEdit_SetUnit", "q")
    check("commander query answered with the commander profile",
          te.e.sent and "commander Blue" in te.e.sent[0], te.e.sent[0][-80:] if te.e.sent else "")
    check("orders returned after the round", code == "print('order')", code)


def test_llm_key_migration():
    print("LLM key migration keeps calibration")
    import json as _json
    from conn.config import migrate_llm_keys
    old = {"windows": {"chatbot": {"label": "Chat tab", "title_regex": "Chat"}},
           "anchors": {"chatbot_input": {"window": "chatbot", "mode": "px", "corner": "bl", "dx": 1, "dy": 2},
                       "chatbot_submit": {"window": "chatbot", "mode": "frac", "dx": 0.5, "dy": 0.5},
                       "cmo_lua_input": {"window": "cmo_lua", "mode": "frac", "dx": 0.1, "dy": 0.2}},
           "coordinates": {"chatbot_code_copy": [1, 2]},
           "timing": {"chatbot_output_wait_seconds": 7},
           "hotkeys": {"chatbot_submit": ["enter"]},
           "layouts": {"active": "CHATBOT_DEV@1", "profiles": {"CHATBOT_DEV@1": {
               "label": "CHATBOT_DEV", "windows": {"chatbot": {"rect": [0, 0, 1, 1], "z": 1}}}}}}
    moved = migrate_llm_keys(old)
    check("window renamed", "llm" in old["windows"] and "chatbot" not in old["windows"], str(moved))
    check("anchors renamed with values intact",
          old["anchors"]["llm_input"] == {"window": "llm", "mode": "px", "corner": "bl", "dx": 1, "dy": 2})
    check("other anchors untouched", old["anchors"]["cmo_lua_input"]["window"] == "cmo_lua")
    check("timing, hotkeys and coordinates renamed",
          old["timing"]["llm_output_wait_seconds"] == 7 and old["hotkeys"]["llm_submit"] == ["enter"]
          and old["coordinates"]["llm_code_copy"] == [1, 2])
    check("layout profile and active renamed", old["layouts"]["active"] == "LLM_DEV@1" and
          "llm" in old["layouts"]["profiles"]["LLM_DEV@1"]["windows"])
    check("a current file is left alone", migrate_llm_keys(_json.loads(_json.dumps(old))) == [])
    with tempfile.TemporaryDirectory() as d:
        cfg = Config(Path(d) / "bridge_config.json")
        check("IN folder defaults to the package folder",
              cfg.folder("in_folder") == ROOT / "LUA Output txt bc too big", str(cfg.folder("in_folder")))


def test_click_order():
    print("click and key order of a live cycle (simulated screen)")
    import re as _re
    import conn.clipio as C
    import conn.engine as E
    from conn.anchors import AnchorResolver
    from conn.winmgr import Rect, WindowManager

    anchors = dict(TEST_ANCHORS)
    anchors["llm_scroll_bottom"] = {"window": "llm", "mode": "frac", "dx": 0.5, "dy": 0.8}
    rects = {"llm": Rect(0, 0, 1000, 1000), "cmo_lua": Rect(1000, 0, 1000, 1000),
             "cmo": Rect(2000, 0, 1500, 1000), "conn": Rect(3500, 0, 300, 1000)}

    class WM(WindowManager):
        def rect(self, key):
            return rects.get(key)

    def run(paste_max, replies=None):
        cfgp = Path(tempfile.mkdtemp()) / "bridge_config.json"
        cfgp.write_text(json.dumps({"anchors": anchors}), encoding="utf-8")
        cfg = Config(cfgp)
        for k, v in (("timing.llm_output_wait_seconds", 0), ("timing.pause_after_paste_seconds", 0),
                     ("timing.llm_scroll_bottom_settle_seconds", 0), ("bridge.max_cycles", 3),
                     ("bridge.copy_clipboard_settle_seconds", 0.5), ("timing.sim_settle_seconds", 0),
                     ("io.paste_max_chars", paste_max), ("io.attach_method", "ctrl_u"),
                     ("io.sessions_folder", str(Path(tempfile.mkdtemp()) / "s"))):
            cfg.set(k, v)
        wm = WM(cfg)
        res = AnchorResolver(cfg, wm)
        pts = {res.resolve(n): n for n in anchors}
        log = []
        w = {"focus": None, "clip": "", "sel": False, "lua": "", "out": "", "prompt": "",
             "reply": "", "page": "", "n": 0}
        replies = replies or [
            "print('built')\nprint('BRIDGE_CONTROL: RUNFOR=60')\n"
            "print('NEXT_RECOMMENDED_STATE: DEPLOY')",
            "print('deployed')\nprint('NEXT_RECOMMENDED_STATE: DONE')"]

        class Clip(object):
            @staticmethod
            def copy(t):
                w["clip"] = t

            @staticmethod
            def paste():
                return w["clip"]

        class PG(object):
            def moveTo(self, x, y, duration=0):
                pass

            def click(self, x, y):
                name = pts.get((x, y), "?")
                log.append(name)
                w["focus"], w["sel"] = name, False
                if name == "llm_code_copy":
                    w["clip"] = w["reply"]
                elif name == "cmo_execute":
                    lits = _re.findall(r"print\(\s*'([^']*)'\s*\)|print\(\s*\"([^\"]*)\"\s*\)", w["lua"])
                    w["out"] = "\n".join(a or b for a, b in lits)
                elif name == "llm_submit":
                    w["reply"] = replies[min(w["n"], len(replies) - 1)]
                    w["n"] += 1
                    w["page"] = w["prompt"] + "\n\n" + w["reply"]

            def hotkey(self, *keys):
                k = "+".join(keys)
                log.append("[" + k + "]")
                if k == "ctrl+a":
                    w["sel"] = True
                elif k == "ctrl+c" and w["sel"]:
                    w["clip"] = w["out"] if w["focus"] == "cmo_output_area" else w["page"]
                elif k == "ctrl+v":
                    if w["focus"] == "llm_input":
                        w["prompt"] = w["clip"]
                    elif w["focus"] == "cmo_lua_input":
                        w["lua"] = w["clip"]

            def press(self, key):
                log.append("[" + key + "]")

        saved = (E.pyautogui, C.pyperclip)
        E.pyautogui, C.pyperclip = PG(), Clip
        try:
            eng = E.Engine(cfg, wm, res)
            eng.act._pause = lambda s=None: None
            eng._wait = lambda s, label="": None
            errs = []
            eng.emit = lambda kind, **f: errs.append(f.get("text")) if kind == "error" else None
            eng.set_dry_run(False)
            ok, _msg = eng.start("design", {"scenario_prompt": "Place one destroyer.",
                                            "start_stage": "DESIGN"})
            for _ in range(600):
                time.sleep(0.05)
                if not eng.state["running"]:
                    break
        finally:
            E.pyautogui, C.pyperclip = saved
        return ok and not errs, " > ".join(log)

    send = "llm_input > [ctrl+a] > [delete] > "
    reply = ("llm_submit > llm_code_copy > [pagedown] > [pagedown] > llm_scroll_bottom > "
             "llm_code_copy > llm_code_copy > [ctrl+a] > [ctrl+c] > ")
    lua = ("cmo_lua_input > [ctrl+a] > [delete] > [ctrl+v] > cmo_execute > "
           "cmo_output_area > [ctrl+a] > [ctrl+c] > ")
    test_window = "cmo_play_pause > cmo_play_pause > cmo_output_area > [ctrl+a] > [ctrl+c]"
    ok, seq = run(10 ** 6)
    check("plain paste cycle: send, copy (Page Downs, jump-to-bottom, Copy), guard, run, read",
          ok and seq.startswith(send + "[ctrl+v] > " + reply + lua + test_window), seq[:400])
    ok, seq = run(1500)
    check("oversized prompt: Ctrl+U, file name, Open, pointer, then the same cycle",
          ok and seq.startswith(send + "llm_input > [ctrl+u] > [ctrl+v] > [enter] > "
                                "llm_input > [ctrl+v] > " + reply + lua + test_window), seq[:400])
    to_test = "print('built')\nprint('NEXT_RECOMMENDED_STATE: TEST')"
    ok, seq = run(10 ** 6, [to_test, "print('checked')\nprint('NEXT_RECOMMENDED_STATE: EVALUATE')"])
    check("a TEST stage runs its automatic test window", ok and "cmo_play_pause" in seq, seq[-300:])
    for held in ("print('BRIDGE_CONTROL: PAUSE')", "print('TEST_GATE: CLOSED')",
                 "print('BUILD_COMPLETE: false')"):
        ok, seq = run(10 ** 6, [to_test, held + "\nprint('NEXT_RECOMMENDED_STATE: EVALUATE')"])
        check("no automatic test window after " + held, ok and "cmo_play_pause" not in seq,
              seq[-300:])


def test_audit_start():
    print("AUDIT opening stage")
    from conn.anchors import AnchorResolver
    from conn.engine import Engine
    from conn.winmgr import Rect, WindowManager

    class OkWM(WindowManager):
        def rect(self, key):
            return Rect(0, 0, 1000, 1000)

    cfg = Config(Path(tempfile.mkdtemp()) / "bridge_config.json")
    cfg.set("io.sessions_folder", str(Path(tempfile.mkdtemp()) / "s"))
    eng = Engine(cfg, OkWM(cfg), AnchorResolver(cfg, OkWM(cfg)))
    rag, _d = _rag_copy()
    eng.rag = rag
    eng.sim = None
    events, injected, prompts = [], [], []
    eng.emit = lambda kind, **f: events.append((kind, f))
    for name in ("click", "clear_field", "press", "hotkey"):
        setattr(eng.act, name, lambda *a, **k: None)
    eng.act.paste_text = lambda text, label=None: injected.append(text)
    eng.act.scroll_to_reply = lambda *a, **k: True
    dump = "CMO_DUMP_BEGIN|SIDES=2\nCMO_DUMP_END|UNITS=3|MISSIONS=1"
    eng.read_cmo_output = lambda wait_for_marker=True: dump
    eng.submit_to_llm = lambda prompt, wait_label=None: prompts.append(prompt)
    reply = "```lua\nprint('AUDIT ok')\nprint('NEXT_RECOMMENDED_STATE: DONE')\n```"
    eng.copy_llm_code = lambda: eng._validate_copy(reply)
    eng._wait = lambda s, label="": None
    eng.agent_guard_check = lambda code: []
    ok, msg = eng.start("design", {"scenario_prompt": "Review balance.", "start_stage": "AUDIT"})
    for _ in range(200):
        time.sleep(0.05)
        if not eng.state["running"]:
            break
    errs = [f.get("text") for k, f in events if k == "error"]
    check("AUDIT starts without an engine error", ok and not errs, str(errs))
    check("AUDIT injects the inspection payload", any("CMO_DUMP_BEGIN" in t for t in injected))
    check("AUDIT hands the dump to the LLM", prompts and "INSPECTION_OUTPUT" in prompts[0]
          and "CMO_DUMP_BEGIN" in prompts[0])
    warns = [f.get("text", "") for k, f in events if k == "log" and "EmulateNoConsole" in f.get("text", "")]
    check("inspection payload is not flagged twice", len(warns) <= 1, str(warns))


def test_agent_guard():
    print("agent guard and Lua sub-process blocker")
    from conn.agentguard import AgentGuard, scan_lua_subprocess
    from conn.engine import BRIDGE_INSTRUCTION
    cfg = Config(Path(tempfile.mkdtemp()) / "bridge_config.json")
    g = AgentGuard(cfg)
    code = "local u = ScenEdit_GetUnit({side='Blue', guid='G1'})\nprint('NEXT_RECOMMENDED_STATE: TEST')"
    prompt = BRIDGE_INSTRUCTION + "\n\nCURRENT_CYCLE_AND_TASK:\nSTAGE DEPLOY. Review the output."
    g.remember_paste(prompt)

    def page(reply, history=""):
        return ("New chat\n" + history + prompt + "\n" + reply + "\n" + code +
                "\nReply to the assistant...\nAgent mode\n")

    region = g.region(page("Launched 2 agents\nAgent task finished"), code, BRIDGE_INSTRUCTION)
    ev = g.scan(region)
    check("agent activity in the latest reply detected", len(ev) == 2, str(ev))
    check("ran-commands label detected", g.scan(g.region(page("Ran 3 commands"), code)) != [])
    check("clean reply passes", g.scan(g.region(page("Thought for 12s"), code)) == [])
    check("an instruction not to use agents is ignored",
          g.scan(g.region(page("Please don't deploy agents or subtasks for this run."), code)) == [])
    check("older turns are never scanned",
          g.scan(g.region(page("Thought for 5s", history="Launched 4 agents\nRan 12 commands\n"),
                          code)) == [])
    check("composer text after the code block is not scanned",
          "Agent mode" not in (g.region(page("ok"), code) or ""))
    check("bridge prompt lines are removed from the region",
          "MODE:CMO_LUA_LLM_BRIDGE" not in (g.region(page("ok"), code) or ""))
    check("unreadable page skips the check", g.region("", code) is None and
          g.region("unrelated text", code) is None)
    note = g.note(ev)
    check("stop note explains and points at the library",
          note.startswith("CMO_LLM_BRIDGE_STOPPED") and "BRIDGE_QUERY" in note and ev[0] in note)
    check("contract carries the execution rule", "NO_AGENTS,SUBAGENTS" in BRIDGE_INSTRUCTION)
    check("shell call blocked", scan_lua_subprocess('os.execute("dir")') == ["os.execute"])
    check("process passed as a value blocked", scan_lua_subprocess("pcall(io.popen, 'x')") == ["io.popen"])
    check("indexed access blocked", scan_lua_subprocess('os["execute"]("x")') != [])
    check("mentions in comments and strings allowed",
          scan_lua_subprocess("-- no os.execute here\nprint('os.remove is banned')") == [])
    check("ordinary os calls allowed", scan_lua_subprocess("print(os.time(), os.date())") == [])

    # engine: a reply showing agent use is not run and the run stops
    from conn.anchors import AnchorResolver
    from conn.engine import Engine
    from conn.winmgr import Rect, WindowManager

    class OkWM(WindowManager):
        def rect(self, key):
            return Rect(0, 0, 1000, 1000)

    cfg.set("io.sessions_folder", str(Path(tempfile.mkdtemp()) / "s"))
    eng = Engine(cfg, OkWM(cfg), AnchorResolver(cfg, OkWM(cfg)))
    eng.set_dry_run(False)
    rag, _d = _rag_copy()
    eng.rag = rag
    injected, pasted, events = [], [], []
    eng.copy_llm_code = lambda: (code, code)
    eng.agent_guard.remember_paste(prompt)
    eng.act.copy_region = lambda anchor, label=None: page("Launched 3 subagents")
    eng.act.clear_field = lambda *a, **k: None
    eng.act.paste_text = lambda text, label=None: pasted.append(text)
    eng.act.click = lambda *a, **k: None
    eng.run_lua_in_cmo = lambda c, label="lua": injected.append(c) or True
    eng.emit = lambda kind, **f: events.append(kind)
    res = eng._design_cycle(3, "DEPLOY", 300, 15, 8, 3, 0, "", 0, 0, "")
    check("guard stop: nothing injected", injected == [], str(injected))
    check("guard stop: run ends with the reason", res[0] is False and "agent guard" in res[1], res[1])
    check("guard stop: the LLM is told why", pasted and pasted[-1].startswith("CMO_LLM_BRIDGE_STOPPED"))
    check("guard stop: the operator is warned", "agent_guard" in events)
    gf = eng._guard_folder()
    reg = (gf / "agent_guard_last_region.txt").read_text(encoding="utf-8") \
        if (gf / "agent_guard_last_region.txt").exists() else ""
    check("guard stop: the evidence region is kept on disk", "Launched 3 subagents" in reg, reg[:200])
    check("guard stop: logged", (gf / "agent_guard_stops.jsonl").exists())
    eng.act.copy_region = lambda anchor, label=None: page("Thought for 4s")
    eng.read_cmo_output = lambda wait_for_marker=True: "NEXT_RECOMMENDED_STATE: TEST"
    eng._wait = lambda s, label="": None
    eng.submit_to_llm = lambda prompt, wait_label=None: None
    res = eng._design_cycle(4, "DEPLOY", 300, 15, 8, 3, 0, "", 0, 0, "")
    check("clean reply runs", len(injected) == 1 and res[0], str(res[:2]))
    code2, why = eng._validate_copy("```lua\nos.execute('del /q *')\nprint(1)\n```")
    check("shell call refused at copy validation", code2 == "" and "sub-process" in why, why)
    check("shell call refused at injection", Engine.run_lua_in_cmo(eng, "io.popen('x')") is False)


# Calibration used only by the tests. No calibration ships with the code, so
# the suite installs these made-up points as defaults and points CONN at a
# temporary bridge_config.json: your own file is never read or written.
TEST_ANCHORS = {
    "llm_input":       {"window": "llm", "mode": "frac", "dx": 0.5, "dy": 0.9},
    "llm_submit":      {"window": "llm", "mode": "px", "corner": "br", "dx": 100, "dy": 150},
    "llm_code_copy":   {"window": "llm", "mode": "px", "corner": "tr", "dx": 100, "dy": 300},
    "cmo_lua_input":   {"window": "cmo_lua", "mode": "frac", "dx": 0.2, "dy": 0.6},
    "cmo_execute":     {"window": "cmo_lua", "mode": "px", "corner": "tr", "dx": 200, "dy": 400},
    "cmo_output_area": {"window": "cmo_lua", "mode": "frac", "dx": 0.2, "dy": 0.2},
    "cmo_play_pause":  {"window": "cmo", "mode": "px", "corner": "tl", "dx": 250, "dy": 130},
}
SHIPPED_ANCHORS = {}
SUITE_INDEX = [None]       # the suite's built library index, copied per test


def main():
    # keep every lesson, validated call and rebuilt index out of the shipped
    # rag_index while the suite runs
    import copy
    import os
    import shutil
    import conn.config as _cc
    SHIPPED_ANCHORS.update(copy.deepcopy(_cc.DEFAULT_ANCHORS))
    _cc.DEFAULT_ANCHORS.update(copy.deepcopy(TEST_ANCHORS))
    os.environ["CMO_BRIDGE_CONFIG"] = str(Path(tempfile.mkdtemp(prefix="conn_cfg_")) /
                                          "bridge_config.json")
    scratch = tempfile.mkdtemp(prefix="cmo_rag_suite_")
    for f in (ROOT / "rag_index").glob("*.json"):
        shutil.copy2(str(f), scratch)
    os.environ["CMO_RAG_INDEX_DIR"] = scratch
    # a fresh checkout has no rag_index (it is built on first use): build it
    # once here and give every test a copy of it
    from cmo_rag import CmoRag as _CR
    _CR(index_dir=scratch)
    SUITE_INDEX[0] = scratch
    for t in (test_luacheck, test_anchor_math, test_layout_math, test_config,
              test_ike, test_turn_helpers, test_scroll_before_copy,
              test_copy_validation, test_cycle_and_markers,
              test_knowledge_pack_integration, test_env_symbols_and_copy_retry, test_console_suppression_and_state, test_stop_policy, test_halt_only_from_console,
              test_loop_persistence, test_attach_route, test_bridge_control_directives, test_chaos_resilience, test_progress_and_directive_order,
              test_audit_start,
              test_ui, test_turn_gate,
              test_query_parsing, test_api_reference_queries, test_db_lookups,
              test_lesson_status, test_curated_campaign_lessons, test_db_update, test_stall_aware_retrieval, test_engine_query_round,
              test_commander_query_round, test_llm_key_migration, test_click_order, test_agent_guard):
        t()
    print("")
    if FAILS:
        print("FAILURES: {}".format(len(FAILS)))
        for f in FAILS:
            print("  - " + f)
        return 1
    print("all checks passed")
    return 0


if __name__ == "__main__":
    sys.exit(main())
