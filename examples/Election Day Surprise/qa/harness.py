"""
EDS verification harness.
 1. Parse every file and run EDS_BUILD_ALL.lua against the in-memory CMO mock (Lua 5.4).
 2. Guard: every CMO-looking symbol in the build and in every embedded script must be in
    the user's environment dump or the knowledge-pack API index.
 3. Compile every embedded script (event actions, special actions).
 4. Play eleven runs through the real embedded scripts and assert the state machine.
"""
#   pip install lupa
#   py harness.py "C:\\path\\to\\CMO_LLM_Bridge\\knowledge_pack"
# The knowledge-pack path enables the API symbol guard; without it that check is skipped.
import re, json, sys, os
from lupa.lua54 import LuaRuntime

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.dirname(HERE)
MOCK = os.path.join(HERE, "mock_cmo.lua")
KP = sys.argv[1] if len(sys.argv) > 1 else None
known = None
if KP:
    known = set(json.load(open(os.path.join(KP, "cmo_known_api_index.json")))["symbols"]) | \
            set(json.load(open(os.path.join(KP, "cmo_environment_symbols.json")))["symbols"])
FAILS = []
BUILD_ALL = os.path.join(OUT, "EDS_BUILD_ALL.lua")
# mission families (one sub-mission per base or carrier) and the reach of each sub-mission
SPEC = json.load(open(os.path.join(HERE, "design_spec.json")))
FAMILY, REACH = {}, {}
for fam, sub, side, mtype, opts, units, tb, ta, reach in SPEC["subs"]:
    FAMILY.setdefault(fam, []).append(sub)
    REACH[sub] = set(reach) if reach is not None else None
TG = SPEC["tg"]
NEW = [n[0] for n in SPEC["new"]]
def corridor(n): return any(w in n for w in ("Natanz", "Fordow", "Isfahan", "Bandar Abbas"))
def expect(fam, keys, keep=lambda n: True):
    tot = 0
    for sub in FAMILY.get(fam, [fam]):
        tot += len({t for kk in keys for t in TG[kk] if keep(t) and (REACH.get(sub) is None or t in REACH[sub])})
    return tot
NMISS = 33 - len(FAMILY) + sum(len(v) for v in FAMILY.values()) + len(NEW)
def check(cond, msg):
    if not cond: FAILS.append(msg); print("   FAIL:", msg)

# ---------------------------------------------------------------- 1. parse
L0 = LuaRuntime(unpack_returned_tuples=True)
chk = L0.eval("function(s, n) local f, e = load(s, n, 't', {}) if f then return 'OK' end return e end")
files = ["EDS_00_sides_time.lua", "EDS_01_refpoints_keys.lua", "EDS_02_units.lua", "EDS_03_missions.lua",
         "EDS_04_events.lua", "EDS_05_verify.lua", "EDS_BUILD_ALL.lua", "EDS_RUN_ME_oneliner.lua"]
import os
EMBED = os.path.join(OUT, "EDS_PHOTOS_EMBED.lua")
if os.path.exists(EMBED): files.append("EDS_PHOTOS_EMBED.lua")
# the PICS table baked into part 04 (key -> caption) and the keys the cards ask for
src04 = open(os.path.join(OUT, "EDS_04_events.lua"), encoding="utf-8").read()
PICS = dict(re.findall(r'^  ([a-z_0-9]+) = \{ "((?:[^"\\]|\\.)*)", ', src04, re.M))
CARD_KEYS = set(re.findall(r'card\([^\n]*?, "([a-z_0-9]+)", "', src04))
print("== 1. parse (Lua 5.4)")
for f in files:
    r = chk(open(os.path.join(OUT, f), encoding="utf-8").read(), f)
    print(f"   {r:4s} {f}"); check(r == "OK", f"parse {f}: {r}")

# ---------------------------------------------------------------- world
def new_world(traps=True):
    L = LuaRuntime(unpack_returned_tuples=True)
    out = []
    L.globals().print = lambda *a: out.append(" ".join(str(x) for x in a))
    L.execute(open(MOCK).read())
    if traps:   # force the placement-retry path for one coastal facility
        L.execute('table.insert(W.water_traps, { name = "Ras Tanura Terminal", lat = 26.68, lon = 50.14 })')
    return L, out

L, out = new_world()
print("== 2. build under the mock")
try:
    L.execute(open(os.path.join(OUT, "EDS_BUILD_ALL.lua"), encoding="utf-8").read())
    print("   build ran")
except Exception as e:
    check(False, f"build raised: {e}")
log = "\n".join(out)
W = L.globals().W
unknown = sorted(list(W.unknown.keys())) if W.unknown else []
unknown = [u for u in unknown if u not in ("VP_PauseSimulation", "UI_CallAdvancedDialog")]  # deliberate existence probe (Pro only)
check(not unknown, f"unknown CMO symbols touched: {unknown}")
for line in log.splitlines():
    if any(k in line for k in ("created=", "MOVED", "FAILED", "missions ok", "built=", "readback", "VERIFY", "SHORT", "expected", "!!", "CMO_ERROR")):
        print("   |", line[:150])
check("FAILED=0" in log, "unit creation failures")
check("MOVED Ras Tanura Terminal" in log, "placement retry did not engage")
check(f"missions ok={NMISS} failed=0" in log, f"mission build count ({NMISS})")
check("special actions ok=16 failed=0" in log, "special actions")
check(all(n.startswith("PRESIDENT // ") or n.startswith("IRAN // ") for n in W.sas.keys()), "special action naming")
check("VERIFY: READY" in log, "05 verify not READY")
check("CMO_ERROR" not in log, "CMO_ERROR printed during build")
print(f"   photographs: {len(PICS)} in PICS, {len(CARD_KEYS)} asked for by the cards")
check(PICS and CARD_KEYS <= set(PICS), f"cards without a photograph: {sorted(CARD_KEYS - set(PICS))}")
if os.path.exists(EMBED):
    n0 = len(out)
    L.execute(open(EMBED, encoding="utf-8").read())
    print("   |", " ".join(out[n0:])[:150])
    KS = W["keys"]
    check(str(KS["eds_img_count"]) == str(len(PICS)), f"photographs stored {KS['eds_img_count']} / {len(PICS)}")
    check(all(str(KS["eds_img_" + k]).startswith("data:image/jpeg;base64,/9j/") for k in PICS), "every photograph is a JPEG data: URL")
else:
    print("   no photograph file: windows are checked with placeholder pictures")

# ---------------------------------------------------------------- 3. symbols + compile embedded
print("== 3. symbol guard and embedded scripts")
scripts = {}
for k, v in W.actions.items(): scripts["ACT:" + k] = v.ScriptText
for k, v in W.sas.items(): scripts["SA:" + k] = v.ScriptText
alltext = "\n".join(open(os.path.join(OUT, f), encoding="utf-8").read() for f in files[:6]) + "\n".join(scripts.values())
syms = set(re.findall(r"\b((?:ScenEdit|VP|Tool|UI|World|Command)_[A-Za-z_]+|SetScenarioTitle|GetScenarioTitle|UnitX)\b", alltext))
if known is None:
    print(f"   CMO symbols used: {len(syms)} (symbol guard skipped: pass the knowledge_pack path)")
else:
    bad = sorted(s for s in syms if s not in known)
    print(f"   CMO symbols used: {len(syms)}; not in index/environment: {bad}")
    check(not bad, f"symbols not in local index: {bad}")
for k, s in scripts.items():
    r = chk(s, k)
    if r != "OK": check(False, f"compile {k}: {r}")
print(f"   compiled {len(scripts)} embedded scripts; largest {max(len(s) for s in scripts.values()):,} bytes")
check(all("\r\n" in s for s in scripts.values()), "embedded scripts must use CRLF line ends")
evs = dict(W.events)
check(len(evs) == 1 + 1 + 72 + 1 + 14 + 1, f"event count {len(evs)}")
for n, e in evs.items():
    check(e.trig is not None and e.act is not None, f"event {n} not fully linked")

# ---------------------------------------------------------------- 4. play
run_lua = """
return function(src, name)
  local f, e = load(src, name, 't')
  if not f then return 'COMPILE: ' .. e end
  local ok, err = pcall(f)
  if not ok then return 'RUNTIME: ' .. tostring(err) end
  return 'OK'
end"""
def play_world(pre=None):
    L, out = new_world(traps=False)
    if pre: L.execute(pre)
    L.execute(open(os.path.join(OUT, "EDS_BUILD_ALL.lua"), encoding="utf-8").read())
    # deterministic dice: math.random returns RNG values in order, 0.5 when empty
    L.execute("""
RNG = {}
math.randomseed = function() end
math.random = function(a, b)
  local v = table.remove(RNG, 1) or 0.5
  if a == nil then return v end
  if b == nil then a, b = 1, a end
  return math.floor(a + v * (b - a + 1) - 1e-9)
end""")
    runner = L.execute(run_lua)
    W = L.globals().W
    W.ui = UI_MODE
    if UI_MODE != "window":
        L.execute("UI_CallAdvancedHTMLDialog = nil")
    if os.path.exists(EMBED):
        L.execute(open(EMBED, encoding="utf-8").read())
    else:
        for key in ("intro_us", "r1_strike", "base_hit", "r2_salvo", "ep_nuclear"):
            L.execute(f'W.keys["eds_img_{key}"] = "data:image/jpeg;base64,AAAA"')
    def act(name):
        r = runner(W.actions[name].ScriptText, name); check(r == "OK", f"{name}: {r}"); return r
    def sa(name, *answers):
        for a in answers: L.eval(f"table.insert(W.answers, {a})")
        r = runner(W.sas[name].ScriptText, name); check(r == "OK", f"{name}: {r}")
        check(len(W.answers) == 0, f"{name}: unused scripted answers")
        L.execute("W.answers = {}")
        return r
    def ev(name):
        e = W.events[name]; return act(e.act)
    def hour(h):
        W.clock = int(L.eval("tonumber(W.keys['eds_t0'])") or W.clock) + h * 3600 + 5
        return ev(f"EDS_EV_H{h:02d}")
    def k(key): return W["keys"][key] if W["keys"][key] is not None else ""
    def unit(side, name): return L.eval(f'W.units["{side}|{name}"]')
    def destroy(side, name, evname):
        u = unit(side, name); u.dead = True; W.unitx = u.view; ev(evname); W.unitx = None
    def mission_active(m): return all(bool(W.missions[s].isactive) for s in FAMILY.get(m, [m]))
    def ntargets(m): return sum(L.eval(f'(function() local n=0 for _ in pairs(W.missions["{s}"].targets) do n=n+1 end return n end)()') for s in FAMILY.get(m, [m]))
    def msgs_for(side): return [m.html for m in W.msgs.values() if m.side == side]
    W.out = None
    return L, W, act, sa, ev, hour, k, unit, destroy, mission_active, ntargets, msgs_for

YES, NO, CANCEL = 6, 7, 2
import os
UI_MODE = os.environ.get("EDS_UI", "window")
print(f"== answer mode: {UI_MODE}")
PRES, IRN = "PRESIDENT // ", "IRAN // "
def sc(W, side): return W.score[side] or 0
def unknown_ok(W, tag):
    u = sorted(list(W.unknown.keys())) if W.unknown else []
    u = [x for x in u if x not in ("VP_PauseSimulation", "UI_CallAdvancedDialog", "UI_CallAdvancedHTMLDialog")]
    check(not u, f"{tag}: unknown CMO symbols touched at runtime: {u}")
def oilpeak(k): return int(k("eds_oil_peak") or 0)

# ------------------------------------------------------------------------------------------
print("== 4A. PBEM, full ladder with the Gulf collapsing")
L, W, act, sa, ev, hour, k, unit, destroy, active, ntg, msgs = play_world()
ev("EDS_EV_LOADED")                                   # editor load before start: must do nothing
check(k("eds_opened") == "", "OPEN ran before the scenario started")
W.started = True
L.execute("table.insert(W.answers, 7)")              # mode prompt: NO = PBEM
ev("EDS_EV_T0060")
check(k("eds_opened") == "1" and k("eds_mode") == "PBEM", "opening / PBEM mode")
check(active("US BARCAP GULF") and active("IAF CAP") and not active("R1 DEEP STRIKE"), "defensive missions only after opening")
check(W.posture["United States>Iran"] == "U" and W.posture["Hezbollah>Israel"] == "U", "pre-war postures Unfriendly")
check(oilpeak(k) == 82, f"baseline oil 82, got {oilpeak(k)}")
intro = [m for m in msgs("United States") if "ELECTION DAY SURPRISE" in m]
check(len(intro) == 1 and "Mr. President" in intro[0], "US intro addresses the President")
sa(PRES + "R3 COUNTER-VALUE STRIKE")                  # pre-war: info box only
sa(IRN + "R4 BREAK THE GCC")
sa(PRES + "CEASEFIRE")
check(any("Opens once the shooting starts" in b for b in W.boxes.values()), "pre-war gate message")
check(any("no war to stop" in b for b in W.boxes.values()), "ceasefire before the war")
W.unitx = unit("United States", "Al Udeid AB").view; ev("EDS_EV_US_FAC_DMG"); W.unitx = None
check(k("eds_hit_Al Udeid AB") == "", "pre-war damage is not a missile hit")
sa(PRES + "R1 OPENING STRIKE", YES)
check(k("eds_r1") == "FULL" and active("R1 DEEP STRIKE") and active("R1 MOP NUCLEAR SITES"), "R1 FULL")
check(ntg("R1 DEAD") == expect("R1 DEAD", ["AIR_DEFENSE", "IRAN_AIRBASES"]), f"R1 FULL DEAD targets in reach {ntg('R1 DEAD')}")
pop = [p for p in W.popups.values() if "R1 // EXECUTE: FULL" in p.html]
check(len(pop) == 1, "the President sees the R1 result in a window")
if UI_MODE == "window" and pop and "r1_strike" in PICS:
    h = pop[0].html
    check('<img src="data:image/jpeg;base64,' in h and PICS["r1_strike"].replace('\\"', '"') in h, "the R1 window shows its photograph and caption")
check(all(str(p.html).count("<img") <= 1 for p in W.popups.values()), "one photograph per window")
check(not any("FLASH // AIR RAID" in p.html for p in W.popups.values()), "Iran's cards stay out of the President's windows")
check(any("FLASH // AIR RAID" in m for m in msgs("Iran")), "Iran's cards go to Iran's log")
check(not any("@@PIC" in m or "<img" in m for m in msgs("United States")), "the message log carries no photographs")
o = W.missions["R1 DEAD AL DHAFRA"].opts
check(o.strikeMinAircraftReq == 1 and o.flightSizeCheck == False and o.strikeUseFlightSize == False, "partial flights allowed")
check(W.doctrine["United States|R1 DEAD AL DHAFRA"].use_refuel_unrep == 1 and W.doctrine["United States|"].use_refuel_unrep == 1, "no air refuelling")
check(W.missions["US BARCAP GULF"].opts.checkOPA == False and W.missions["US BARCAP GULF"].opts.prosecutionZone is not None, "patrols stay in their box")
# v1.5: sweeps, Hormuz anti-surface patrol, jammers; no staging for a human President
check(active("US OCA SOUTH") and active("US OCA NORTH") and active("US ASUW HORMUZ") and active("CSG STANDOFF JAMMING"),
      "R1 FULL: fighter sweeps, the Hormuz anti-surface mission and the jammers go")
check(k("eds_w2") == "" and active("R1 MOP NUCLEAR SITES") and active("R1 DEEP STRIKE"), "a human President's packages all go at once")
check(W.doctrine["United States|US OCA NORTH"].weapon_control_status_air == 0 and W.doctrine["United States|US ASUW HORMUZ"].weapon_control_status_surface == 0, "sweep and ASuW weapons free")
def out_of_reach():
    bad = []
    for sub, rs in REACH.items():
        if rs is None: continue
        names = L.eval(f'(function() local t={{}} for g in pairs(W.missions["{sub}"].targets) do t[#t+1]=W.byguid[g].name end return table.concat(t,"|") end)()')
        bad += [f"{sub}: {n}" for n in (names.split("|") if names else []) if n not in rs]
    return bad
check(not out_of_reach(), f"targets beyond reach: {out_of_reach()[:4]}")
tl = L.eval('(function() local t={} for g in pairs(W.missions["R1 TLAM"].targets) do t[#t+1]=W.byguid[g].name end return table.concat(t,"|") end)()').split("|")
check(set(TG["DEEP_AD"]) <= set(tl), "the Tomahawks take the deep air defences")
check(k("eds_asuw_how") == "strike" and ntg("US ASUW HORMUZ") == len(TG["IRAN_NAVY"]) + len(TG["IRGCN_BOATS"]), "naval patrol refused: the ASuW mission strikes the IRGC Navy and the boats")
check(unit("United States", "31st MEU F-35B STRIKE #1").loadoutid == 30272 and unit("United States", "Al Udeid F-16CM SEAD #1").base == "Al Udeid AB", "v1.5 order of battle")
check(W.missions["IAF AEW"].opts.flightSize == 1 and W.missions["CSG STANDOFF JAMMING"].opts.flightSize == 1 and W.missions["R1 DEAD CVW-5"].opts.flightSize == 2, "single-aircraft support missions")
check(W.doctrine["United States|R1 DEAD AL DHAFRA"].fuel_state_planned == "Joker20" and W.doctrine["United States|R1 DEAD AL DHAFRA"].fuel_state_rtb == "YesLastUnit", "strike groups: Joker 20 fuel doctrine")
check(len(set(TG["IRGCN_BOATS"])) == 14 and all(sum(1 for f in FAMILY.values() for s in f if s == x) == 1 for x in REACH), "families are disjoint")
# the fuel safety net
jet = unit("United States", "Al Dhafra F-22A #1")
jet.speed = 450; jet.fuel[1].current = 400
ev("EDS_EV_WATCH")
check(jet.rtb == True, "fuel watchdog sends a jet home below 15%")
jet2 = unit("United States", "Al Dhafra F-22A #2"); jet2.speed = 450; jet2.fuel[1].current = 400
ev("EDS_EV_WATCH")
check(jet2.rtb is None, "watchdog works every 3 minutes, not every minute")
# v1.5: range-aware fuel recall
W.clock += 200
fa = unit("United States", "Al Dhafra F-35A STRIKE #3"); ab = unit("United States", "Al Dhafra AB")
fa.speed = 450; fa.latitude = ab.latitude + 5; fa.longitude = ab.longitude; fa.fuel[1].current = 2500      # 50 % at 300 nm
nuc = unit("United States", "Muwaffaq Salti F-15E NUC #1"); mb = unit("United States", "Muwaffaq Salti AB")
nuc.speed = 450; nuc.latitude = mb.latitude + 12; nuc.longitude = mb.longitude; nuc.fuel[1].current = 1000  # 20 % at 720 nm
ev("EDS_EV_WATCH")
check(fa.rtb is None, "50 % at 300 nm: enough to get home (need 42 %)")
check(nuc.rtb is None, "the nuclear pair flies on the 15 % floor")
W.clock += 200; fa.fuel[1].current = 1900                                                                  # 38 %
ev("EDS_EV_WATCH")
check(fa.rtb == True, "38 % at 300 nm: sent home before the tank runs short")
# v1.5: a strike aircraft holding over its carrier long after its mission went is recalled, once
ma = int(k("eds_mact_R1 DEAD CVW-5") or 0)
hj = unit("United States", "CVW-5 F/A-18E SEAD #1"); cv = unit("United States", "CVN-73 George Washington")
hj.speed = 300; hj.latitude = cv.latitude + 0.1; hj.longitude = cv.longitude; hj.fuel[1].current = 4500
W.clock = ma + 1810; ev("EDS_EV_WATCH")
check(ma > 0 and hj.rtb is None and int(k("eds_holdseen_CVW-5 F/A-18E SEAD #1") or 0) > 0, "holding seen once: not yet recalled")
W.clock = ma + 1810 + 905; ev("EDS_EV_WATCH")
check(hj.rtb == True and k("eds_hold_count") == "1" and any("Recalled after holding" in m for m in msgs("United States")), "still holding 15 minutes later: recalled")
hj.rtb = None; W.clock += 200; ev("EDS_EV_WATCH")
check(hj.rtb is None, "recalled once per release")
hj.speed = 0
# v1.5: the pre-war damage comes back after CMO repairs it
unit("United States", "Al Udeid AB").dp = 0
# resupply from the launchers' own mounts
ln = unit("Iran", "Kheibar Shekan Bn Kermanshah"); ln.mounts[1].mount_weapons[1].wpn_current = 0
check(active("R1 IAF STRIKE") and ntg("R1 IAF STRIKE") == expect("R1 IAF STRIKE", ["AIR_DEFENSE", "MISSILE_FORCE"]), f"Israel strikes with R1: {ntg('R1 IAF STRIKE')}")
check(W.posture["United States>Iran"] == "H" and W.posture["Israel>Iran"] == "H", "war postures")
check(not active("R2 SALVO GULF BASES") and k("eds_axis") == "", "PBEM: no Iranian riposte, axis out")
check(oilpeak(k) == 90, f"war premium: oil {oilpeak(k)}")
hour(1); hour(2)
check(unit("United States", "Al Udeid AB").dp == 20, "pre-war damage put back after CMO repaired it")
check(k("eds_r2") == "", "PBEM: no computer decision for Iran")
check(ln.mounts[1].mount_weapons[1].wpn_current == 4 and "launchers" in k("eds_resupply_last"), f"launchers refilled at H02: {k('eds_resupply_last')}")
sa(IRN + "P1 DISPERSE THE MISSILE FORCE")             # too late: info box
sa(IRN + "R2 RIPOSTE", YES)
check(k("eds_r2") == "MASS" and active("R2 SALVO GULF BASES") and ntg("R2 SALVO GULF BASES") == expect("R2 SALVO GULF BASES", ["US_BASES", "ISRAEL_MIL"]), "R2 MASS on US bases and Israel")
check(W.posture["GCC>Iran"] == "H", "GCC turns on Iran after the mass salvo")
check(k("eds_axis") == "1" and active("HEZBOLLAH BARRAGE") and active("MILITIA STRIKE") and active("HOUTHI RED SEA"), "axis enters on R2 MASS")
check(not active("HOUTHI SAUDI STRIKE") and W.posture["Ansar Allah>GCC"] == "U", "Houthis not yet on Saudi Arabia")
check(W.posture["Hezbollah>Israel"] == "H" and W.posture["Iraqi Militias>United States"] == "H" and W.posture["Ansar Allah>United States"] == "H", "axis postures")
before = L.eval('(function() local n=0 for _,u in pairs(W.units) do if u.side=="United States" and u.type=="Aircraft" and not u.dead then n=n+1 end end return n end)()')
W.unitx = unit("United States", "Al Dhafra AB").view; ev("EDS_EV_US_FAC_DMG"); W.unitx = None
after = L.eval('(function() local n=0 for _,u in pairs(W.units) do if u.side=="United States" and u.type=="Aircraft" and not u.dead then n=n+1 end end return n end)()')
check(1 <= before - after <= 3, f"ramp losses 1-3, got {before - after}")
check(k("eds_radr_Al Dhafra AB") != "", "RADR timer started")
rk = L.eval("""(function() for kk, v in pairs(W.keys) do if string.sub(kk, 1, 10) == "eds_rampk_" and v == "1" then return string.sub(kk, 11) end end return nil end)()""")
s0 = sc(W, "United States")
W.unitx = unit("United States", rk).view; ev("EDS_EV_LOSS_UNITED_STATES_T1"); W.unitx = None
check(rk is not None and sc(W, "United States") == s0, "ramp kill is not scored twice")
destroy("Israel", "Kirya IDF HQ Tel Aviv", "EDS_EV_LOSS_ISRAEL_T4")
check(k("eds_once_telaviv") == "" and not any("TEL AVIV" in m and "interceptors ran out" in m for m in msgs("United States")), "the Kirya is not the Tel Aviv city card")
destroy("United States", "NSA Bahrain 5th Fleet HQ", "EDS_EV_LOSS_UNITED_STATES_T4")
check(int(k("eds_cnt_hq") or 0) == 1, "HQ loss counted")
destroy("Hezbollah", "M-600 Bn Bekaa North", "EDS_EV_LOSS_HEZBOLLAH_T4")
check(int(k("eds_cnt_proxy") or 0) == 1, "Hezbollah loss counted")
sa(PRES + "R3 COUNTER-VALUE STRIKE", YES)
check(k("eds_r3") == "STRIKE" and active("R3 ENERGY STRIKE") and active("R3 IAF ENERGY STRIKE"), "R3 STRIKE with Israel")
sa(IRN + "R4 BREAK THE GCC", YES)
check(k("eds_r4") == "FULL" and ntg("R4 BREAK THE GCC") == 14 + 14 + 7, f"R4 FULL targets {ntg('R4 BREAK THE GCC')}")
check(W.posture["Iran>GCC"] == "H" and active("HOUTHI SAUDI STRIKE") and W.posture["Ansar Allah>GCC"] == "H", "R4 FULL: Houthis on Saudi Arabia")
check(oilpeak(k) == 105, f"oil after R4: {oilpeak(k)}")
destroy("GCC", "Jubail Power and Desal", "EDS_EV_LOSS_GCC_T4")
check(k("eds_plant_Jubail") == "1" and k("eds_once_city_Riyadh") == "" and k("eds_doom_Saudi Arabia") == "", "one Riyadh plant down: not yet")
s0 = sc(W, "United States")
destroy("GCC", "Ras Al-Khair Desal Intake", "EDS_EV_LOSS_GCC_T4")
check(k("eds_once_city_Riyadh") == "1" and k("eds_doom_Saudi Arabia") != "", "Riyadh ends: Saudi Arabia failing")
check(s0 - sc(W, "United States") >= 400 + 1000, f"plant and city penalties {s0 - sc(W, 'United States')}")
destroy("GCC", "Ras Abu Fontas Power and Desal", "EDS_EV_LOSS_GCC_T4")
check(k("eds_once_city_Doha") == "1" and k("eds_doom_Qatar") != "", "Doha uninhabitable: Qatar failing")
destroy("GCC", "Abqaiq Processing Plant", "EDS_EV_LOSS_GCC_T4")
check(k("eds_once_oil150") == "" and oilpeak(k) == 145, f"Abqaiq: oil {oilpeak(k)}")
s0 = sc(W, "United States")
destroy("GCC", "Ras Tanura Terminal", "EDS_EV_LOSS_GCC_T4")
check(k("eds_once_oil150") == "1" and oilpeak(k) == 159 and s0 - sc(W, "United States") >= 1000, f"oil 150 threshold: {oilpeak(k)}")
check(any("out for years" in m for m in msgs("United States")), "oil out for years message")
hour(3)
check(k("eds_once_emergency") == "1", "emergency at 150 dollars")
check(k("eds_fallen_Saudi Arabia") == "", "fall waits for the delay")
check(k("eds_radr_Al Dhafra AB") != "", "RADR repair not before 3h")
s0 = sc(W, "United States")
hour(4)
check(k("eds_fallen_Saudi Arabia") == "1" and k("eds_fallen_Qatar") == "1", "Saudi Arabia and Qatar fall 2h after failing")
check(s0 - sc(W, "United States") >= 2500 + 1000 + 1500, f"collapse penalties {s0 - sc(W, 'United States')}")
check(unit("United States", "Prince Sultan F-16CM CAP #1").loadoutid == 4 and unit("United States", "Al Udeid KC-135R #1").loadoutid == 4, "host-nation aircraft grounded")
check(unit("United States", "Al Dhafra F-22A #1").loadoutid != 4, "UAE aircraft still flying")
check(unit("GCC", "Patriot Riyadh").holdFire == True, "Saudi air defence silent")
check(unit("Qatar Uprising", "Patriot Doha") is not None and unit("Qatar Uprising", "Uprising Plt Al Udeid #1") is not None, "Qatar uprising")
nhit = len([m for m in msgs("United States") if "BASE HIT // AL UDEID AB" in m])
W.unitx = unit("United States", "Al Udeid AB").view; ev("EDS_EV_US_FAC_DMG"); W.unitx = None
check(len([m for m in msgs("United States") if "BASE HIT // AL UDEID AB" in m]) == nhit, "scripted damage is not a missile hit")
hour(5)
check(k("eds_once_uc4") == "", "Mecca waits")
check(k("eds_radr_Al Dhafra AB") == "", "RADR repair ran 3h after the hit")
hour(6)
check(k("eds_once_uc4") == "1", "Mecca 2h after the Kingdom falls")
sa(IRN + "R6 FLEET STRIKE", YES)
check(k("eds_r6") == "ALLOUT" and ntg("R6 FLEET STRIKE") == expect("R6 FLEET STRIKE", ["FLEET_CVN", "FLEET_DECKS", "FLEET_ESCORTS"]), f"R6 targets {ntg('R6 FLEET STRIKE')}")
check(k("eds_strait") == "1" and oilpeak(k) == 184, f"Hormuz closed: oil {oilpeak(k)}")
boat = unit("Iran", "IRGCN Peykaap III #1")
check(boat.course is not None and boat.manualthrottle == 3, "swarm ordered to close")
destroy("United States", "CVN-71 Theodore Roosevelt", "EDS_EV_LOSS_UNITED_STATES_T2")
destroy("United States", "LHD-4 Boxer", "EDS_EV_LOSS_UNITED_STATES_T2")
s0 = sc(W, "United States")
sa(PRES + "R7 NUCLEAR RELEASE", YES, YES)
check(k("eds_r7") == "TEHRAN" and active("R7 NUCLEAR RELEASE") and ntg("R7 NUCLEAR RELEASE") == 6, "R7 TEHRAN")
check(s0 - sc(W, "United States") == 500, f"no early-use penalty after R6: {s0 - sc(W, 'United States')}")
check(W.doctrine["United States|R7 NUCLEAR RELEASE"].use_nuclear_weapons == "yes" and W.doctrine["United States|"].use_nuclear_weapons == "yes", "nuclear doctrine")
check(W.doctrine["Israel|"].use_nuclear_weapons == "no", "Israel still nuclear NO before R9")
check(oilpeak(k) == 199, f"nuclear premium: oil {oilpeak(k)}")
destroy("Iran", "Kharg Island Terminal", "EDS_EV_LOSS_IRAN_T4")
check(k("eds_once_oil200") == "1" and oilpeak(k) == 207, f"oil 200 threshold: {oilpeak(k)}")
sa(IRN + "R8 STRIKE ISRAEL", YES, YES)
check(k("eds_r8") == "CITY" and ntg("R8 STRIKE ISRAEL") == 17 + 5, f"R8 CITY targets {ntg('R8 STRIKE ISRAEL')}")
destroy("Israel", "Tel Aviv Center", "EDS_EV_LOSS_ISRAEL_T4")
check(k("eds_once_telaviv") == "1", "Tel Aviv card on the city")
hour(7)
check(k("eds_r9") == "JERICHO" and active("R9 JERICHO") and W.doctrine["Israel|"].use_nuclear_weapons == "yes", "R9 Jericho after R8 CITY")
hour(8)
check(not W.ended, "ladder ending waits 2h")
hour(9)
check(k("eds_end") == "1" and W.ended, "full ladder epilogue + EndScenario")
epi = [m for m in msgs("United States") if "EPILOGUE" in m]
check(len(epi) == 1, "one epilogue")
e = epi[0] if epi else ""
for frag in ("AFTER THE BOMB", "Not.", "Moscow", "cancelled", "Riyadh", "Doha is uninhabitable", "three to five years", "Kharg Island will not load", "Saudi and Emirati money", "Brent peaked at 207"):
    check(frag in e, f"epilogue mentions '{frag}'")
if UI_MODE == "window":
    ep = [p for p in W.popups.values() if "EPILOGUE //" in p.html]
    check(len(ep) == 1 and PICS["ep_nuclear"] in ep[0].html and "<img" in ep[0].html, "the nuclear epilogue shows its own photograph")
sa(PRES + "SITREP")
check(any("GULF  Saudi Arabia FALLEN" in b for b in W.boxes.values()), "SITREP shows the Gulf")
check(any("AIR  sweeps SOUTH + NORTH" in b for b in W.boxes.values()), "SITREP shows the air war")
check(any("LAST ANSWER READ" in p.html for p in W.popups.values()), "SITREP shows the last answer read")
unknown_ok(W, "4A")
print("   final score US", sc(W, "United States"), "/ Iran", sc(W, "Iran"), "| messages", len(W.msgs), "| modals", len(W.boxes))
if os.environ.get("EDS_DUMP"):                        # write the President's windows out for a visual check
    os.makedirs(os.environ["EDS_DUMP"], exist_ok=True)
    for i, p in enumerate(W.popups.values()):
        open(os.path.join(os.environ["EDS_DUMP"], f"w{i:03d}.html"), "w", encoding="utf-8").write(
            '<html><body style="margin:0;background:#fff;font-family:Segoe UI,Arial">' + str(p.html) + "</body></html>")

print("== 4A2. rebuild on top of the finished playthrough: keystore state must be clean")
L.execute('ScenEdit_SetKeyValue("eds_img_intro_us", "data:image/jpeg;base64,AAAA")')
L.execute(open(BUILD_ALL, encoding="utf-8").read())
left = L.eval("""(function() local t = {} for k, v in pairs(W.keys) do
  if v ~= "" and string.sub(k, 1, 8) ~= "eds_rtb_" and k ~= "eds_t0" and k ~= "eds_asuw_how" and k ~= "eds_patch" and k ~= "eds_unlimited" and k ~= "eds_ramp" and k ~= "eds_radr" and string.sub(k, 1, 8) ~= "eds_img_" then t[#t + 1] = k end
end table.sort(t) return table.concat(t, ",") end)()""")
check(left == "", f"keys left over after rebuild: {left}")
check(k("eds_img_intro_us") != "", "photos survive a rebuild")
W.started = True
L.execute("table.insert(W.answers, 7)"); ev("EDS_EV_T0060")
sa(PRES + "R1 OPENING STRIKE", YES)
check(k("eds_r1") == "FULL" and k("eds_end") == "" and not W.ended, "replay after rebuild")

# ------------------------------------------------------------------------------------------
print("== 4B. SOLO: the President against a computer Iran that answers what he does")
L, W, act, sa, ev, hour, k, unit, destroy, active, ntg, msgs = play_world()
W.started = True; W.player = "United States"
L.execute("table.insert(W.answers, 6)")              # YES = solo
ev("EDS_EV_T0060")
check(k("eds_mode") == "SOLO", "solo mode is YES")
sa(PRES + "R1 OPENING STRIKE", NO)                    # LIMITED
check(k("eds_r1") == "LIMITED" and ntg("R1 MOP NUCLEAR SITES") == 2, f"LIMITED keeps only Pickaxe: {ntg('R1 MOP NUCLEAR SITES')}")
check(not active("R1 DEEP STRIKE") and active("R1 IAF STRIKE") and ntg("R1 IAF STRIKE") == expect("R1 IAF STRIKE", ["AIR_DEFENSE"], corridor), f"LIMITED: Israel on the route air defences only ({ntg('R1 IAF STRIKE')})")
check(ntg("R1 DEAD") == expect("R1 DEAD", ["AIR_DEFENSE", "IRAN_AIRBASES"], corridor), f"LIMITED: DEAD on the route only ({ntg('R1 DEAD')})")
check(active("US OCA SOUTH") and active("CSG STANDOFF JAMMING") and not active("US OCA NORTH") and not active("US ASUW HORMUZ"), "LIMITED: the southern sweep and the jammers only")
hour(1)
check(k("eds_r2") == "LIMITED" and k("eds_axis") == "", "computer Iran answers LIMITED with LIMITED (60% roll)")
check(active("US OCA NORTH") and active("US ASUW HORMUZ"), "an Iranian strike on the bases widens the air and sea war")
sa(PRES + "R1 OPENING STRIKE", YES)                   # escalate LIMITED -> FULL
check(k("eds_r1") == "FULL" and ntg("R1 MOP NUCLEAR SITES") == 5 and ntg("R1 IAF STRIKE") == expect("R1 IAF STRIKE", ["AIR_DEFENSE", "MISSILE_FORCE"]) and ntg("R1 DEAD") == expect("R1 DEAD", ["AIR_DEFENSE", "IRAN_AIRBASES"]) and active("R1 DEEP STRIKE"), "R1 escalated to FULL")
hour(2)
check(k("eds_r2") == "MASS" and k("eds_axis") == "1", "computer Iran escalates to MASS 1h after the American escalation")
sa(PRES + "R3 COUNTER-VALUE STRIKE", NO)              # KHARG only
check(k("eds_r3") == "KHARG" and ntg("R3 ENERGY STRIKE") == expect("R3 ENERGY STRIKE", ["KHARG"]) and ntg("R3 IAF ENERGY STRIKE") == expect("R3 IAF ENERGY STRIKE", ["KHARG"]) == 3, "KHARG only targets")
hour(3)
check(k("eds_r4") == "", "Iran waits 2h after R3")
hour(4)
check(k("eds_r4") == "OIL" and not active("HOUTHI SAUDI STRIKE"), "computer Iran answers KHARG with OIL ONLY (60% roll)")
sa(PRES + "R3 COUNTER-VALUE STRIKE", YES)             # escalate KHARG -> STRIKE
check(k("eds_r3") == "STRIKE" and ntg("R3 ENERGY STRIKE") == expect("R3 ENERGY STRIKE", ["IRAN_ENERGY"]), "R3 escalated to FULL")
hour(5)
check(k("eds_r4") == "OIL", "Iran waits 2h after the escalation")
hour(6)
check(k("eds_r4") == "FULL" and active("HOUTHI SAUDI STRIKE") and ntg("R4 BREAK THE GCC") == 35, "computer Iran escalates R4 to FULL")
for h in range(7, 10): hour(h)
check(k("eds_r6") == "", "fleet strike waits 4h")
hour(10)
check(k("eds_r6") == "ALLOUT", "computer Iran strikes the fleet 4h after R4 FULL")
s0 = sc(W, "United States")
sa(PRES + "R7 NUCLEAR RELEASE", CANCEL)
check(k("eds_r7") == "" and sc(W, "United States") - s0 == 100, "withholding under fire earns restraint")
for h in range(11, 21): hour(h)
check(k("eds_r8") == "", "computer Iran does not barrage Tel Aviv while the US withholds")
sa(PRES + "R7 NUCLEAR RELEASE", NO, YES)              # counterforce, confirmed
check(k("eds_r7") == "COUNTERFORCE" and ntg("R7 NUCLEAR RELEASE") == 2, "R7 counterforce targets")
hour(21)
check(k("eds_r8") == "CITY", "computer Iran answers nuclear use with the city barrage")
hour(22); hour(23)
check(k("eds_r9") == "JERICHO" and not W.ended, "Jericho, ending pending")
hour(24)
check(k("eds_end") == "1" and len([m for m in msgs("United States") if "EPILOGUE" in m]) == 1, "solo ladder ends")
check(any("EPILOGUE // AFTER THE BOMB" in m for m in msgs("United States")), "nuclear ending title")
unknown_ok(W, "4B")

# ------------------------------------------------------------------------------------------
print("== 4C. stand down")
L, W, act, sa, ev, hour, k, unit, destroy, active, ntg, msgs = play_world()
W.started = True
L.execute("table.insert(W.answers, 7)"); ev("EDS_EV_T0060")
sa(PRES + "R1 OPENING STRIKE", CANCEL, NO)            # cancel, then decline the confirmation
check(k("eds_r1") == "" and not W.ended, "declined stand-down leaves R1 open")
sa(PRES + "R1 OPENING STRIKE", CANCEL, YES)
check(k("eds_r1") == "STANDDOWN" and W.ended and k("eds_end") == "1", "stand down ends the scenario")
check(W.posture["United States>Iran"] == "U", "no war after stand down")
hour(1)
check(len([m for m in msgs("United States") if "EPILOGUE" in m]) == 1, "single epilogue")
check(any("EPILOGUE // THE ELECTIONS GO AHEAD" in m and "@@PIC:ep_standdown@@" in m for m in msgs("United States")) or
      any("EPILOGUE // THE ELECTIONS GO AHEAD" in m for m in msgs("United States")), "stand-down ending title")
unknown_ok(W, "4C")

# ------------------------------------------------------------------------------------------
print("== 4D. Iran disperses and strikes first; LLM control; oil-only war")
L, W, act, sa, ev, hour, k, unit, destroy, active, ntg, msgs = play_world()
W.started = True
L.execute("table.insert(W.answers, 7)"); ev("EDS_EV_T0060")
sa(IRN + "P1 DISPERSE THE MISSILE FORCE", YES)
u = unit("Iran", "Kheibar Shekan Bn Kermanshah")
check(k("eds_dispersed") == "1" and abs(u.latitude - 34.55) < 1e-6 and u.autodetectable == False, "dispersal moved and hid the battalion")
sa(IRN + "R2 RIPOSTE", NO, YES)                       # LIMITED, confirm first strike
check(k("eds_r2") == "LIMITED" and k("eds_pre") == "1" and k("eds_axis") == "", "Iranian first strike, limited, axis holds")
check(W.posture["United States>Iran"] == "H" and not active("R1 IAF STRIKE"), "war; Israel not hit, not yet striking")
sa(PRES + "R1 OPENING STRIKE", YES)                   # retaliation FULL
check(k("eds_r1") == "FULL" and active("R1 IAF STRIKE"), "retaliation with Israel")
W["keys"]["eds_ctl_Iran"] = "LLM"
sa(PRES + "R3 COUNTER-VALUE STRIKE", YES)
sa(IRN + "R4 BREAK THE GCC")                          # no pre-answer: must not open a modal
check(k("eds_r4") == "" and "R4 BREAK THE GCC" in k("eds_pending_Iran"), "LLM: question parked in keystore")
W["keys"]["eds_ans_Iran"] = "NO"
sa(IRN + "R4 BREAK THE GCC")
check(k("eds_r4") == "OIL" and ntg("R4 BREAK THE GCC") == 14 and k("eds_axis") == "1", "LLM answer applied: OIL only; axis enters with R4")
check(not active("HOUTHI SAUDI STRIKE"), "OIL ONLY: Houthis stay off Saudi Arabia")
destroy("GCC", "Abqaiq Processing Plant", "EDS_EV_LOSS_GCC_T4")
destroy("GCC", "Ras Tanura Terminal", "EDS_EV_LOSS_GCC_T4")
for h in range(1, 6): hour(h)
check(k("eds_once_oil150") == "1" and k("eds_once_emergency") == "1", "oil shock and emergency without a collapse")
check(k("eds_doom_Saudi Arabia") == "" and k("eds_fallen_Saudi Arabia") == "", "OIL ONLY: the Kingdom stands")
sa(IRN + "SITREP")
check(k("eds_sitrep_Iran").startswith("ESCALATION LADDER") and "Brent 159" in k("eds_sitrep_Iran"), "LLM sitrep with oil")
W["keys"]["eds_confirm_Iran"] = "YES"
sa(IRN + "CEASEFIRE")                                 # LLM proposes
check(k("eds_cf_from") == "Iran", "LLM ceasefire offer")
s_us, s_ir = sc(W, "United States"), sc(W, "Iran")
sa(PRES + "CEASEFIRE", YES)                           # human President accepts
check(W.ended and k("eds_cf") == "AGREED", "accepted ceasefire ends the scenario")
check(s_us - sc(W, "United States") == 300 and sc(W, "Iran") - s_ir == 200, "ceasefire scoring")
epi = [m for m in msgs("United States") if "EPILOGUE" in m]
check(len(epi) == 1 and "ceasefire brokered through Muscat" in epi[0] and "EPILOGUE // CEASEFIRE" in epi[0], "ceasefire epilogue")
unknown_ok(W, "4D")

# ------------------------------------------------------------------------------------------
print("== 4E. ceasefire against the computer: accept, reject after nuclear use")
L, W, act, sa, ev, hour, k, unit, destroy, active, ntg, msgs = play_world()
W.started = True; W.player = "United States"
L.execute("table.insert(W.answers, 6)"); ev("EDS_EV_T0060")
sa(PRES + "R1 OPENING STRIKE", NO)
hour(1)
sa(PRES + "CEASEFIRE", YES)
check(k("eds_cf_from") == "United States" and not W.ended, "offer made")
hour(2)
check(W.ended and k("eds_cf") == "AGREED", "computer Iran accepts early (70%)")
L, W, act, sa, ev, hour, k, unit, destroy, active, ntg, msgs = play_world()
W.started = True; W.player = "United States"
L.execute("table.insert(W.answers, 6)"); ev("EDS_EV_T0060")
sa(PRES + "R1 OPENING STRIKE", YES)
sa(PRES + "CEASEFIRE", YES)
hour(1)
check(W.ended and k("eds_r2") == "", "the computer answers the offer before it ripostes")
L, W, act, sa, ev, hour, k, unit, destroy, active, ntg, msgs = play_world()
W.started = True; W.player = "United States"
L.execute("table.insert(W.answers, 6)"); ev("EDS_EV_T0060")
sa(PRES + "R1 OPENING STRIKE", YES)
s0 = sc(W, "United States")
sa(PRES + "R7 NUCLEAR RELEASE", NO, YES)              # skip straight to nuclear use
check(k("eds_r7") == "COUNTERFORCE" and s0 - sc(W, "United States") == 300 + 300, f"early nuclear use costs more: {s0 - sc(W, 'United States')}")
hour(1)
sa(PRES + "CEASEFIRE", YES)
hour(2)
check(not W.ended and k("eds_cf_from") == "" and k("eds_cf") == "", "computer Iran rejects after nuclear use")
check(any("CEASEFIRE REJECTED" in m for m in msgs("United States")), "rejection message")
sa(PRES + "CEASEFIRE")                                # cooldown: info box only
check(any("less than three hours ago" in b for b in W.boxes.values()), "ceasefire cooldown")
unknown_ok(W, "4E")

# ------------------------------------------------------------------------------------------
print("== 4F. PBEM: offer rejected, offer lapses")
L, W, act, sa, ev, hour, k, unit, destroy, active, ntg, msgs = play_world()
W.started = True
L.execute("table.insert(W.answers, 7)"); ev("EDS_EV_T0060")
sa(PRES + "R1 OPENING STRIKE", YES)
sa(IRN + "CEASEFIRE", YES)
sa(PRES + "CEASEFIRE", NO)
check(k("eds_cf_from") == "" and not W.ended, "human rejection")
hour(3)
sa(IRN + "CEASEFIRE", YES)
check(k("eds_cf_from") == "Iran", "second offer after cooldown")
for h in range(4, 9): hour(h)
check(k("eds_cf_from") == "Iran", "offer stands for six hours")
hour(9)
check(k("eds_cf_from") == "" and any("has lapsed" in m for m in msgs("Iran")), "offer lapses")
unknown_ok(W, "4F")

# ------------------------------------------------------------------------------------------
print("== 4G. collapse by infrastructure share (UAE) and by capital water (Kuwait); grounding holds")
L, W, act, sa, ev, hour, k, unit, destroy, active, ntg, msgs = play_world()
W.started = True
L.execute("table.insert(W.answers, 7)"); ev("EDS_EV_T0060")
sa(PRES + "R1 OPENING STRIKE", YES)
sa(IRN + "R4 BREAK THE GCC", YES, YES)                # skip R2 and R3: unprovoked, confirmed
check(k("eds_r4") == "FULL" and k("eds_axis") == "1" and k("eds_r2") == "", "R4 without R2 or R3")
destroy("GCC", "Jebel Ali Power and Desal", "EDS_EV_LOSS_GCC_T4")
check(k("eds_once_city_Dubai") == "1" and k("eds_doom_UAE") == "", "Dubai uninhabitable, UAE still standing")
for n in ("Dubai Grid Node", "Abu Dhabi Grid Node", "Ruwais Refinery"):
    destroy("GCC", n, "EDS_EV_LOSS_GCC_T4")
check(k("eds_doom_UAE") == "", "54% is below the line")
destroy("GCC", "Fujairah Terminal", "EDS_EV_LOSS_GCC_T4")
check(k("eds_doom_UAE") != "", "UAE failing above 60%")
destroy("GCC", "Az-Zour Desal Intake", "EDS_EV_LOSS_GCC_T4")
check(k("eds_once_city_Kuwait City") == "1" and k("eds_doom_Kuwait") != "", "Kuwait failing: capital water")
hour(1)
s0 = sc(W, "United States")
hour(2)
check(k("eds_fallen_UAE") == "1" and k("eds_fallen_Kuwait") == "1", "UAE and Kuwait fall")
check(s0 - sc(W, "United States") >= 2000 + 1000 + 1000 + 500, f"UAE, Emirati money, Kuwait, emergency: {s0 - sc(W, 'United States')}")
check(k("eds_once_emergency") == "1", "two states fallen: emergency")
f22 = unit("United States", "Al Dhafra F-22A #1")
check(f22.loadoutid == 4 and unit("United States", "Ahmed Al Jaber F-16CM CAP #1").loadoutid == 4, "Al Dhafra and Ahmed Al Jaber grounded")
f22.loadoutid = 4521                                  # a player re-arms it by hand
hour(3)
check(f22.loadoutid == 4, "grounding re-asserted every hour")
check(any("THE EMIRATES FALL APART" in m for m in msgs("United States")), "UAE collapse card")
unknown_ok(W, "4G")

# ------------------------------------------------------------------------------------------
print("== 4H. SOLO as Iran: the computer President")
L, W, act, sa, ev, hour, k, unit, destroy, active, ntg, msgs = play_world()
W.started = True; W.player = "Iran"
L.execute("table.insert(W.answers, 6)"); ev("EDS_EV_T0060")
check(k("eds_mode") == "SOLO", "solo")
hour(1)
check(k("eds_r1") == "FULL" and active("R1 IAF STRIKE"), "computer President strikes at T+1h with Israel")
HELD = set(FAMILY["R1 DEEP STRIKE"]) | {"R1 MOP NUCLEAR SITES"}
c1 = W.clock
check(active("R1 DEAD") and active("R1 TLAM") and not any(W.missions[m].isactive for m in HELD), "computer President: the air defence strike goes first")
w2t = int(k("eds_w2_t") or 0)
check(1800 <= w2t - W.clock <= 2700 and set(k("eds_w2").split("|")) == HELD, f"second wave held 30 to 45 min: {w2t - W.clock} s, {k('eds_w2')}")
W.clock = w2t - 60; ev("EDS_EV_WATCH")
check(not any(W.missions[m].isactive for m in HELD), "second wave not early")
W.clock = w2t + 5; ev("EDS_EV_WATCH")
check(all(W.missions[m].isactive for m in HELD) and k("eds_w2") == "", "second wave released by the watchdog")
check(W.doctrine["United States|R1 DEEP STRIKE F-15E"].weapon_control_status_land == 0 and int(k("eds_mact_R1 DEEP STRIKE B-2") or 0) > 0, "second wave weapons free and stamped")
check(any("SECOND WAVE" in str(m) for m in msgs("United States")), "the US log notes the second wave")
W.clock = c1                                          # back to H+1 for the ladder timing below
sa(IRN + "R2 RIPOSTE", YES)
hour(2)
check(k("eds_r3") == "", "computer President waits 2h after R2")
hour(3)
check(k("eds_r3") == "STRIKE", "computer President answers MASS with counter-value")
sa(IRN + "R6 FLEET STRIKE", YES)
destroy("United States", "CVN-73 George Washington", "EDS_EV_LOSS_UNITED_STATES_T2")
hour(4)
check(k("eds_r7") == "", "no release before 2h")
hour(5)
check(k("eds_r7") == "COUNTERFORCE", "computer President releases on the missile cities after losing a carrier")
sa(IRN + "CEASEFIRE", YES)
hour(6)
check(not W.ended and k("eds_cf_from") == "", "computer President rejects after nuclear use")
unknown_ok(W, "4H")

# ------------------------------------------------------------------------------------------
print("== 4J. an answer that cannot be read changes nothing")
saved_mode = UI_MODE
UI_MODE = "unread"
L, W, act, sa, ev, hour, k, unit, destroy, active, ntg, msgs = play_world()
W.started = True
ev("EDS_EV_T0060")
check(k("eds_mode") == "PBEM", "unread mode box: PBEM")
sa(PRES + "R1 OPENING STRIKE")
check(k("eds_r1") == "" and not W.ended and k("eds_war") == "", "unread R1: no strike, no stand-down")
check(any("ANSWER NOT READ" in p.html for p in W.popups.values()) and "NOT READ" in k("eds_box_raw_United States"), "unread answer reported")
sa(IRN + "R2 RIPOSTE")
check(k("eds_r2") == "", "unread R2: nothing fired")
UI_MODE = saved_mode

# ------------------------------------------------------------------------------------------
print("== 4I. R9 conventional, carriers-only fleet strike, time ending")
L, W, act, sa, ev, hour, k, unit, destroy, active, ntg, msgs = play_world()
W.started = True
L.execute("table.insert(W.answers, 7)"); ev("EDS_EV_T0060")
sa(PRES + "R1 OPENING STRIKE", YES)
sa(IRN + "R6 FLEET STRIKE", NO)
check(k("eds_r6") == "CARRIERS" and unit("Iran", "942 Ghadir #1").course is not None and unit("Iran", "76 Jamaran").course is None
      and unit("Iran", "IRGCN Peykaap III #1").course is None, "CARRIERS ONLY releases the submarines only")
sa(IRN + "R8 STRIKE ISRAEL", NO)
hour(1)
check(k("eds_r9") == "CONVENTIONAL" and not active("R3 IAF ENERGY STRIKE") and ntg("R1 IAF STRIKE") == expect("R1 IAF STRIKE", ["AIR_DEFENSE", "MISSILE_FORCE", "IRGC_C2"]), "R9 conventional: command and missiles, not the economy")
check(k("eds_once_kharg") == "", "no Kharg strike without R3")
hour(71)
check(not W.ended, "no ending before 72 h")
hour(72)
check(k("eds_end") == "1" and W.ended, "time ending at 72 h ends the scenario")
check(any("EPILOGUE // SEVENTY-TWO HOURS" in m for m in msgs("United States")), "time ending title")
s0 = sc(W, "United States")
destroy("United States", "CVN-77 George H.W. Bush", "EDS_EV_LOSS_UNITED_STATES_T2")
check(sc(W, "United States") == s0, "nothing scores after the epilogue")
unknown_ok(W, "4I")

L, W, act, sa, ev, hour, k, unit, destroy, active, ntg, msgs = play_world()
W.started = True
ev("EDS_EV_T0060")                                    # the opening box fails (no answer): must default to PBEM
check(k("eds_mode") == "PBEM", "failed opening box defaults to PBEM")

# ------------------------------------------------------------------------------------------
print("== 4K. a build where CMO accepts the naval patrol sub-type")
L, W, act, sa, ev, hour, k, unit, destroy, active, ntg, msgs = play_world(pre="W.patrol_ok = { SUR_SEA = true }")
check(k("eds_asuw_how") == "patrol SUR_SEA" and W.missions["US ASUW HORMUZ"].type == "Patrol" and ntg("US ASUW HORMUZ") == 0, "ASuW is a naval patrol when CMO takes it")
W.started = True
L.execute("table.insert(W.answers, 7)"); ev("EDS_EV_T0060")
sa(IRN + "R2 RIPOSTE", YES, YES)
check(active("US ASUW HORMUZ") and active("US OCA NORTH") and active("US OCA SOUTH"), "an Iranian first strike releases the sweeps and the ASuW patrol")
unknown_ok(W, "4K")

print()
if FAILS:
    print(f"HARNESS: {len(FAILS)} FAILURE(S)"); [print("  -", f) for f in FAILS]; sys.exit(1)
print("HARNESS: ALL CHECKS PASSED")
