-- ============================================================
-- ELECTION DAY SURPRISE  --  BUILD ALL (parts 00 to 05 in one file)
-- Each part runs in its own do ... end scope so locals never collide.
-- This file is larger than the console paste limit. Run it with:
--   ScenEdit_RunScript("C:\\full\\path\\to\\EDS_BUILD_ALL.lua", true)
-- SAVE ANY SCENARIO YOU CARE ABOUT FIRST: part 00 builds a blank scenario.
-- ============================================================
-- >>>>>>>>>>>>>>>>>>>> EDS_00_sides_time.lua >>>>>>>>>>>>>>>>>>>>
do
-- ============================================================
-- ELECTION DAY SURPRISE  --  00 sides, time, realism, postures
-- Concept: alby001   Build: Johannes Kohler   DB3000 v515 / CMO v1.09
--
-- Builds a blank scenario, sets start AND current time (prevents the
-- "concluded on first tick" fault), 72 hours of play, eight sides with
-- options and postures, side doctrine at HOLD on every domain, nuclear
-- release NO, radars passive. Nothing in this file arms or moves anything.
--
-- SAVE ANY SCENARIO YOU CARE ABOUT FIRST. BUILD_BLANK = true wipes it.
-- ============================================================
local g = function(f) local o, r = pcall(f) if o then return r end return nil end
local S = function(v) if v == nil then return "-" end return tostring(v) end
local E = function(tag)
  print("CMO_ERROR|FUNCTION=" .. S(_errfnc_) .. "|NUMBER=" .. S(_errnum_)
     .. "|MESSAGE=" .. S(_errmsg_) .. "|AT=" .. tag)
end

print("=== EDS 00 SIDES + TIME ===")

local BUILD_BLANK = true
if BUILD_BLANK and _G["Tool_BuildBlankScenario"] ~= nil then
  local ok = pcall(Tool_BuildBlankScenario)
  print("blank scenario: " .. tostring(ok))
  if not ok then E("BuildBlank") end
end
if _G["SetScenarioTitle"] ~= nil then pcall(SetScenarioTitle, "Election Day Surprise") end

-- 1. clock: 01 Nov 2026 0000Z (0300 Gulf, 0330 Tehran). Play is 72 hours: the
--    hourly engine ends it at T+72h. The 73 h duration is only a backstop.
--    Start time and current time are both stamped. This does NOT start the
--    clock; Standard Edition has no Lua pause, so keep the sim paused.
local t = g(function()
  return ScenEdit_SetTime({ DateFormat = "MMDDYYYY",
                            Date = "11.01.2026",      Time = "00.00.00",
                            StartDate = "11.01.2026", StartTime = "00.00.00",
                            Duration = "3:1:0" })
end)
print("SetTime (start + current = 01 Nov 2026 0000Z, 73h backstop) -> " .. S(t))
if t == nil then
  E("SetTime")
  local t2 = g(function()
    return ScenEdit_SetStartTime({ dateformat = "MMDDYYYY", date = "11.01.2026",
                                   time = "00.00.00", duration = "3:1:0" })
  end)
  print("SetStartTime fallback -> " .. S(t2))
end
if _G["VP_SetTimeCompression"] ~= nil then pcall(VP_SetTimeCompression, 1) end
if _G["VP_PauseSimulation"] == nil then
  print("  NOTE: Lua cannot pause the clock on Standard Edition. Keep the sim paused.")
  print("        Nothing in the build arms or moves anything, so a running clock is harmless.")
end
print("clock now : " .. S(g(function() return ScenEdit_CurrentTime() end))
  .. "   local " .. S(g(function() return ScenEdit_CurrentLocalTime() end))
  .. "   (expect 0000Z = 0300 local Gulf)")

-- 2. realism (names documented for v1.09 in the session RAG)
for _, r in ipairs({ { "UnlimitedBaseMagazines", false }, { "AircraftDamage", true } }) do
  local ok = g(function() return ScenEdit_UpdateRSetting(r[1], r[2]) end)
  print(string.format("realism %-24s = %-5s -> %s", r[1], tostring(r[2]), S(ok)))
end
pcall(ScenEdit_SetWeather, 24, 0, 0.1, 2)

-- 3. sides
local SIDES = {
  { name = "United States",  ai = false, prof = "Veteran", aware = "Normal" },
  { name = "Iran",           ai = false, prof = "Regular", aware = "Normal" },
  { name = "Israel",         ai = true,  prof = "Veteran", aware = "Normal" },
  { name = "GCC",            ai = true,  prof = "Regular", aware = "Normal" },
  { name = "Ansar Allah",    ai = true,  prof = "Regular", aware = "Normal" },
  { name = "Qatar Uprising", ai = true,  prof = "Novice",  aware = "Normal" },
  { name = "Hezbollah",      ai = true,  prof = "Regular", aware = "Normal" },
  { name = "Iraqi Militias", ai = true,  prof = "Novice",  aware = "Normal" },
}
local function side_exists(n) return g(function() return VP_GetSide({ side = n }) end) ~= nil end
for _, s in ipairs(SIDES) do
  if not side_exists(s.name) then
    local ok = g(function() return ScenEdit_AddSide({ side = s.name }) end)
    if ok == nil and not side_exists(s.name) then
      g(function() return ScenEdit_AddSide({ name = s.name }) end)
    end
  end
  local present = side_exists(s.name)
  local o = g(function()
    return ScenEdit_SetSideOptions({ side = s.name, awareness = s.aware, proficiency = s.prof,
                                     computerControlledOnly = s.ai })
  end)
  print(string.format("side %-15s present=%-5s options=%s  computer-only=%s",
    s.name, tostring(present), S(o), tostring(s.ai)))
  if not present then E("AddSide:" .. s.name) end
end

-- 4. postures. Pre-war: US/Israel and Iran are UNFRIENDLY so nothing can
--    open fire before a ladder decision makes them HOSTILE. Events re-assert
--    these from keystore flags every cycle (postures drift; RAG rule 12).
local P = {
  { "United States", "Israel", "F" }, { "Israel", "United States", "F" },
  { "United States", "GCC", "F" },    { "GCC", "United States", "F" },
  { "Israel", "GCC", "N" },           { "GCC", "Israel", "N" },
  { "United States", "Iran", "U" },   { "Iran", "United States", "U" },
  { "Israel", "Iran", "U" },          { "Iran", "Israel", "U" },
  { "Iran", "GCC", "N" },             { "GCC", "Iran", "N" },
  { "Iran", "Ansar Allah", "F" },     { "Ansar Allah", "Iran", "F" },
  { "Ansar Allah", "United States", "U" }, { "United States", "Ansar Allah", "U" },
  { "Ansar Allah", "GCC", "U" },      { "GCC", "Ansar Allah", "U" },
  { "Ansar Allah", "Israel", "U" },   { "Israel", "Ansar Allah", "U" },
  { "Qatar Uprising", "United States", "N" }, { "United States", "Qatar Uprising", "N" },
  { "Qatar Uprising", "GCC", "N" },   { "GCC", "Qatar Uprising", "N" },
  { "Qatar Uprising", "Iran", "N" },  { "Iran", "Qatar Uprising", "N" },
  { "Qatar Uprising", "Israel", "N" }, { "Israel", "Qatar Uprising", "N" },
  { "Qatar Uprising", "Ansar Allah", "N" }, { "Ansar Allah", "Qatar Uprising", "N" },
  { "Israel", "Ansar Allah", "U" },
  -- the axis: allied to Iran and each other, unfriendly to the US bloc until it enters
  { "Iran", "Hezbollah", "F" },       { "Hezbollah", "Iran", "F" },
  { "Iran", "Iraqi Militias", "F" },  { "Iraqi Militias", "Iran", "F" },
  { "Hezbollah", "Iraqi Militias", "F" }, { "Iraqi Militias", "Hezbollah", "F" },
  { "Ansar Allah", "Hezbollah", "F" }, { "Hezbollah", "Ansar Allah", "F" },
  { "Ansar Allah", "Iraqi Militias", "F" }, { "Iraqi Militias", "Ansar Allah", "F" },
  { "Hezbollah", "United States", "U" }, { "United States", "Hezbollah", "U" },
  { "Hezbollah", "Israel", "U" },     { "Israel", "Hezbollah", "U" },
  { "Hezbollah", "GCC", "U" },        { "GCC", "Hezbollah", "U" },
  { "Iraqi Militias", "United States", "U" }, { "United States", "Iraqi Militias", "U" },
  { "Iraqi Militias", "Israel", "U" }, { "Israel", "Iraqi Militias", "U" },
  { "Iraqi Militias", "GCC", "U" },   { "GCC", "Iraqi Militias", "U" },
  { "Qatar Uprising", "Hezbollah", "N" }, { "Hezbollah", "Qatar Uprising", "N" },
  { "Qatar Uprising", "Iraqi Militias", "N" }, { "Iraqi Militias", "Qatar Uprising", "N" },
}
local pc = 0
for _, p in ipairs(P) do if pcall(ScenEdit_SetSidePosture, p[1], p[2], p[3]) then pc = pc + 1 end end
print("postures set: " .. pc .. " / " .. #P)
print("  readback US->Iran = " .. S(g(function() return ScenEdit_GetSidePosture("United States", "Iran") end))
  .. " (expect Unfriendly)")

-- 5. side doctrine: HOLD everything, no nuclear release, radars passive
for _, s in ipairs(SIDES) do
  local ok = pcall(ScenEdit_SetDoctrine, { side = s.name }, {
    weapon_control_status_air = 2, weapon_control_status_surface = 2,
    weapon_control_status_subsurface = 2, weapon_control_status_land = 2,
    use_nuclear_weapons = "no", use_refuel_unrep = 1 })   -- no air refuelling: Hormuz playtests lost jets queued on tankers
  if not ok then E("SideDoctrine:" .. s.name) end
  pcall(ScenEdit_SetEMCON, "Side", s.name, "Radar=Passive")
end
local d = g(function() return ScenEdit_GetDoctrine({ side = "United States" }) end)
if d then
  print("  readback US doctrine: wcs_air=" .. S(d.weapon_control_status_air)
    .. " nuclear=" .. S(d.use_nuclear_weapons) .. " refuel=" .. S(d.use_refuel_unrep) .. " (expect 2 / no or 0 / 1)")
end
print("=== 00 DONE. Next: 01 ===")

end

-- >>>>>>>>>>>>>>>>>>>> EDS_01_refpoints_keys.lua >>>>>>>>>>>>>>>>>>>>
do
-- ============================================================
-- ELECTION DAY SURPRISE  --  01 reference points + keystore
-- Patrol/support boxes for the missions in 03 and the keystore state
-- machine reset. Zone binding is unreliable on v1.09 (RAG 3); aircraft
-- still fly their missions without it. The clock reference points are
-- built in 04 around the clock unit's actual position.
-- ============================================================
local g = function(f) local o, r = pcall(f) if o then return r end return nil end
local S = function(v) if v == nil then return "-" end return tostring(v) end
local E = function(tag)
  print("CMO_ERROR|FUNCTION=" .. S(_errfnc_) .. "|NUMBER=" .. S(_errnum_)
     .. "|MESSAGE=" .. S(_errmsg_) .. "|AT=" .. tag)
end
print("=== EDS 01 REFERENCE POINTS + KEYSTORE ===")

local BOXES = {
  -- side, prefix, centre lat, centre lon, half-size deg
  { "United States", "US_CAP_GULF",  25.60, 52.60, 0.60 },
  { "United States", "US_CAP_GW",    24.60, 59.00, 0.50 },
  { "United States", "US_CAP_BUSH",  23.80, 59.20, 0.50 },
  { "United States", "US_CAP_TR",    24.40, 60.00, 0.50 },
  { "United States", "US_CAP_ARG",   25.60, 57.00, 0.40 },
  { "United States", "US_AEW_GULF",  25.40, 52.00, 0.30 },
  { "United States", "US_AEW_CSG",   24.00, 60.20, 0.40 },
  { "United States", "US_TANK_GULF", 24.60, 51.00, 0.30 },
  { "United States", "US_ASW",       24.50, 59.50, 0.80 },
  { "United States", "US_OCA_SOUTH", 28.00, 52.50, 1.20 },
  { "United States", "US_OCA_NORTH", 31.30, 49.80, 0.90 },
  { "United States", "US_ASUW_HORMUZ", 26.45, 56.15, 0.45 },
  { "United States", "US_ECM_HORMUZ", 25.90, 57.00, 0.30 },
  { "Iran",          "IR_CAP",       32.00, 51.00, 1.00 },
  { "Israel",        "IL_CAP",       31.60, 35.20, 0.40 },
  { "Israel",        "IL_AEW",       31.50, 34.90, 0.20 },
}
local made = 0
for _, b in ipairs(BOXES) do
  local side, p, la, lo, h = b[1], b[2], b[3], b[4], b[5]
  for _, c in ipairs({ { "_NW", la + h, lo - h }, { "_NE", la + h, lo + h },
                       { "_SE", la - h, lo + h }, { "_SW", la - h, lo - h } }) do
    local name = p .. c[1]
    local ex = g(function() return ScenEdit_GetReferencePoint({ side = side, name = name }) end)
    if ex == nil then
      local r = g(function() return ScenEdit_AddReferencePoint({ side = side, name = name, lat = c[2], lon = c[3] }) end)
      if r ~= nil then made = made + 1 else E("AddRP:" .. name) end
    end
  end
end
print("reference points created: " .. made .. " (" .. (#BOXES * 4) .. " expected on a fresh build)")

-- keystore: the escalation ladder state machine. All values are strings.
local KEYS = {
  "eds_opened", "eds_mode", "eds_war", "eds_phase", "eds_end", "eds_pre", "eds_dispersed",
  "eds_r1", "eds_r1_t", "eds_r2", "eds_r2_t", "eds_r3", "eds_r3_t", "eds_r4", "eds_r4_t",
  "eds_r6", "eds_r6_t", "eds_r7", "eds_r7_t", "eds_r8", "eds_r8_t", "eds_r9", "eds_r9_t",
  "eds_gcc_hostile", "eds_iran_vs_gcc", "eds_houthi", "eds_uprising", "eds_nuclear", "eds_nuc_t",
  "eds_war_t", "eds_axis", "eds_axis_t", "eds_strait", "eds_oil_dmg", "eds_oil_gcc", "eds_oil_peak",
  "eds_cf", "eds_cf_from", "eds_cf_t", "eds_cf_last_United States", "eds_cf_last_Iran", "eds_rng",
  "eds_box_raw_United States", "eds_box_raw_Iran", "eds_wd_t", "eds_rtb_count", "eds_resupply_last", "eds_err",
  "eds_w2", "eds_w2_t", "eds_stage_FULL", "eds_stage_LIMITED", "eds_stage_human", "eds_hold_count", "eds_prewar",
  "eds_widened", "eds_asuw_how",
  "eds_popups", "eds_sitrep_United States", "eds_sitrep_Iran",
  "eds_ctl_United States", "eds_ctl_Iran", "eds_ans_United States", "eds_ans_Iran",
  "eds_confirm_United States", "eds_confirm_Iran",
  "eds_pending_United States", "eds_pending_Iran",
}
for _, k in ipairs(KEYS) do pcall(ScenEdit_SetKeyValue, k, "") end

-- dynamic keys a previous playthrough in this session may have left behind.
-- CMO has no keystore listing, so they are generated from the same tables 04 uses.
local DATC = {}
DATC.cat = {
  ["Al Udeid AB"] = "airbase",
  ["Al Dhafra AB"] = "airbase",
  ["Prince Sultan AB"] = "airbase",
  ["Ali Al Salem AB"] = "airbase",
  ["Ahmed Al Jaber AB"] = "airbase",
  ["Muwaffaq Salti AB"] = "airbase",
  ["Diego Garcia"] = "airbase_rear",
  ["CENTCOM Forward HQ"] = "hq",
  ["NSA Bahrain 5th Fleet HQ"] = "hq",
  ["NSA Bahrain Port"] = "port",
  ["Camp Arifjan HQ"] = "hq",
  ["Camp Buehring"] = "camp",
  ["82nd Abn Plt Al Udeid #1"] = "infantry",
  ["82nd Abn Plt Al Udeid #2"] = "infantry",
  ["82nd Abn Plt Kuwait #1"] = "infantry",
  ["82nd Abn Plt Kuwait #2"] = "infantry",
  ["Patriot Al Udeid"] = "usad",
  ["Patriot Al Dhafra"] = "usad",
  ["Patriot Prince Sultan"] = "usad",
  ["Patriot Ali Al Salem"] = "usad",
  ["Patriot Camp Arifjan"] = "usad",
  ["Patriot Muwaffaq Salti"] = "usad",
  ["Patriot NSA Bahrain"] = "usad",
  ["THAAD Prince Sultan"] = "usad",
  ["THAAD Nevatim (US Army)"] = "usad",
  ["RADR Team Al Udeid"] = "radr",
  ["RADR Team Al Dhafra"] = "radr",
  ["RADR Team Prince Sultan"] = "radr",
  ["RADR Team Ali Al Salem"] = "radr",
  ["RADR Team Muwaffaq Salti"] = "radr",
  ["CVN-73 George Washington"] = "cvn",
  ["CG-62 Robert Smalls"] = "escort",
  ["DDG-119 Delbert D. Black"] = "escort",
  ["DDG-116 Thomas Hudner"] = "escort",
  ["CVN-77 George H.W. Bush"] = "cvn",
  ["DDG-113 John Finn"] = "escort",
  ["DDG-87 Mason"] = "escort",
  ["DDG-88 Preble"] = "escort",
  ["CVN-71 Theodore Roosevelt"] = "cvn",
  ["DDG-125 Jack H. Lucas"] = "escort",
  ["DDG-85 McCampbell"] = "escort",
  ["DDG-91 Pinckney"] = "escort",
  ["LHA-7 Tripoli"] = "deck",
  ["LPD-28 Fort Lauderdale"] = "amphib",
  ["DDG-79 Oscar Austin"] = "escort",
  ["LHD-4 Boxer"] = "deck",
  ["LPD-29 Richard M. McCool Jr."] = "amphib",
  ["DDG-103 Truxtun"] = "escort",
  ["LHD-8 Makin Island"] = "deck",
  ["DDG-81 Winston S. Churchill"] = "escort",
  ["DDG-72 Mahan"] = "escort",
  ["DDG-51 Arleigh Burke"] = "escort",
  ["SSN-784 North Dakota"] = "ssn",
  ["SSN-774 Virginia"] = "ssn",
  ["T-AO 205 John Lewis"] = "auxiliary",
  ["Isfahan 8th TFB"] = "ir_airbase",
  ["Hamadan 3rd TFB"] = "ir_airbase",
  ["Tabriz 2nd TFB"] = "ir_airbase",
  ["Bushehr 6th TFB"] = "ir_airbase",
  ["Bandar Abbas 9th TFB"] = "ir_airbase",
  ["Shiraz 7th TFB"] = "ir_airbase",
  ["Dezful 4th TFB"] = "ir_airbase",
  ["Pickaxe Mountain Portal North"] = "nuke_site",
  ["Pickaxe Mountain Portal South"] = "nuke_site",
  ["Natanz FEP"] = "nuke_site",
  ["Fordow FFEP"] = "nuke_site",
  ["Isfahan UCF"] = "nuke_site",
  ["Bushehr NPP"] = "bushehr",
  ["IRGC HQ Tehran"] = "ir_c2",
  ["Khatam al-Anbiya Central HQ"] = "ir_c2",
  ["IRGC Aerospace Force HQ"] = "ir_c2",
  ["Tehran Government District"] = "tehran",
  ["Tehran Center"] = "tehran",
  ["Kheibar Shekan Bn Kermanshah"] = "ssm",
  ["Kheibar Shekan Bn Tabriz"] = "ssm",
  ["Kheibar Shekan Bn Khorramabad"] = "ssm",
  ["Kheibar Shekan Bn Isfahan"] = "ssm",
  ["Emad-3 Bn Khorramabad"] = "ssm",
  ["Emad-3 Bn Shiraz"] = "ssm",
  ["Haj Qasem Bn Kermanshah"] = "ssm",
  ["Haj Qasem Bn Hamadan"] = "ssm",
  ["Fattah-1 Bn Tabriz"] = "ssm",
  ["Fattah-1 Bn Isfahan"] = "ssm",
  ["Dezful Bn Dezful"] = "ssm",
  ["Dezful Bn Ahvaz"] = "ssm",
  ["Hoveyzeh Bn Ahvaz"] = "ssm",
  ["Hoveyzeh Bn Bushehr"] = "ssm",
  ["Shahed-136 Bty Bandar Abbas"] = "owa",
  ["Shahed-136 Bty Jask"] = "owa",
  ["Shahed-136 Bty Bushehr"] = "owa",
  ["Shahed-136 Bty Ahvaz"] = "owa",
  ["Shahed-136 Bty Shiraz"] = "owa",
  ["Shahed-136 Bty Kermanshah"] = "owa",
  ["Shahed-238 Bty Isfahan"] = "owa",
  ["Shahed-238 Bty Kerman"] = "owa",
  ["Zolfaghar Bn Bushehr"] = "ssm",
  ["Zolfaghar Bn Ahvaz"] = "ssm",
  ["Shahed-131 Bty Chabahar"] = "owa",
  ["Shahed-131 Bty Bushehr"] = "owa",
  ["Kermanshah Missile City"] = "silo",
  ["Khorramabad Missile City"] = "silo",
  ["Ghadr-F Bn Shiraz"] = "ssm",
  ["Ghadr-F Bn Kerman"] = "ssm",
  ["Paveh Bty Bandar Abbas"] = "ssm",
  ["Paveh Bty Bushehr"] = "ssm",
  ["Shahed-136 Bty Lar"] = "owa",
  ["Shahed-136 Bty Bandar Lengeh"] = "owa",
  ["Missile Storage Kermanshah"] = "storage",
  ["Missile Storage Khorramabad"] = "storage",
  ["Missile Storage Shiraz"] = "storage",
  ["Khalij Fars Bn Bandar Abbas"] = "ashm",
  ["Khalij Fars Bn Jask"] = "ashm",
  ["Khalij Fars Bn Chabahar"] = "ashm",
  ["Zolfaghar Basir Bn Minab"] = "ashm",
  ["Zolfaghar Basir Bn Kerman"] = "ashm",
  ["Hormuz-2 Bn Bandar Abbas"] = "ashm",
  ["Abu Mahdi Bn Jask"] = "ashm",
  ["Abu Mahdi Bn Bushehr"] = "ashm",
  ["Ghader Bn Qeshm"] = "ashm",
  ["Ghader Bn Sirik"] = "ashm",
  ["Ghader Bn Bandar Lengeh"] = "ashm",
  ["Khorramshahr-2 Bn Kermanshah"] = "ssm",
  ["Khorramshahr-2 Bn Semnan"] = "ssm",
  ["Fattah-2 Bn Kermanshah"] = "ssm",
  ["Fattah-2 Bn Tabriz"] = "ssm",
  ["Ghadr-F Bn Kermanshah"] = "ssm",
  ["Hoveyzeh Bn Kermanshah"] = "ssm",
  ["Bavar-373 Tehran"] = "ir_sam",
  ["Bavar-373 Isfahan"] = "ir_sam",
  ["Bavar-373 Bushehr"] = "ir_sam",
  ["S-300PMU2 Natanz"] = "ir_sam",
  ["S-300PMU2 Fordow"] = "ir_sam",
  ["Khordad-15 Bandar Abbas"] = "ir_sam",
  ["Khordad-15 Ahvaz"] = "ir_sam",
  ["Khordad-15 Kermanshah"] = "ir_sam",
  ["Khordad-3 Bn Tabriz"] = "ir_sam",
  ["Khordad-3 Bn Shiraz"] = "ir_sam",
  ["Tor-M1 Natanz"] = "ir_sam",
  ["Tor-M1 Fordow"] = "ir_sam",
  ["Tor-M1 Isfahan"] = "ir_sam",
  ["Tor-M1 Bushehr NPP"] = "ir_sam",
  ["Najm-802 Radar Bandar Abbas"] = "ir_radar",
  ["Najm-802 Radar Bushehr"] = "ir_radar",
  ["Ghadir OTH Radar Garmsar"] = "ir_radar",
  ["Rezonans Radar Tehran"] = "ir_radar",
  ["Kharg Island Tanks North"] = "ir_energy",
  ["Kharg Island Tanks South"] = "ir_energy",
  ["Kharg Island Terminal"] = "ir_energy",
  ["Abadan Refinery"] = "ir_energy",
  ["Bandar Abbas Refinery"] = "ir_energy",
  ["Isfahan Refinery"] = "ir_energy",
  ["South Pars Gas Complex"] = "ir_energy",
  ["Damavand Power Plant"] = "ir_energy",
  ["Bandar Abbas Power Plant"] = "ir_energy",
  ["Tehran Grid Node"] = "ir_energy",
  ["Bandar Abbas Naval Base"] = "ir_navbase",
  ["Bandar Abbas Sub Pens"] = "ir_navbase",
  ["76 Jamaran"] = "ir_ship",
  ["78 Deylaman"] = "ir_ship",
  ["FS 313-01 Shahid Soleimani"] = "ir_ship",
  ["C 110-4 Shahid Bagheri"] = "ir_ship",
  ["441 Makran"] = "ir_ship",
  ["IRGCN Peykaap III #1"] = "ir_boat",
  ["IRGCN Peykaap III #2"] = "ir_boat",
  ["IRGCN Peykaap III #3"] = "ir_boat",
  ["IRGCN Peykaap III #4"] = "ir_boat",
  ["IRGCN Peykaap III #5"] = "ir_boat",
  ["IRGCN Peykaap III #6"] = "ir_boat",
  ["IRGCN Peykaap III #7"] = "ir_boat",
  ["IRGCN Peykaap III #8"] = "ir_boat",
  ["IRGCN Heidar #1"] = "ir_boat",
  ["IRGCN Heidar #2"] = "ir_boat",
  ["IRGCN Heidar #3"] = "ir_boat",
  ["IRGCN Heidar #4"] = "ir_boat",
  ["IRGCN Heidar #5"] = "ir_boat",
  ["IRGCN Heidar #6"] = "ir_boat",
  ["942 Ghadir #1"] = "ir_sub",
  ["942 Ghadir #2"] = "ir_sub",
  ["942 Ghadir #3"] = "ir_sub",
  ["942 Ghadir #4"] = "ir_sub",
  ["901 Taregh"] = "ir_sub",
  ["Nevatim AB"] = "il_airbase",
  ["Hatzerim AB"] = "il_airbase",
  ["Ramon AB"] = "il_airbase",
  ["Tel Nof AB"] = "il_airbase",
  ["Ramat David AB"] = "il_airbase",
  ["Arrow 3 Palmachim"] = "il_ad",
  ["Arrow 3 Negev"] = "il_ad",
  ["David's Sling Center"] = "il_ad",
  ["David's Sling North"] = "il_ad",
  ["Iron Dome Tel Aviv North"] = "il_ad",
  ["Iron Dome Tel Aviv South"] = "il_ad",
  ["Iron Dome Haifa"] = "il_ad",
  ["Iron Dome Beersheba"] = "il_ad",
  ["Iron Dome Galilee"] = "il_ad",
  ["Patriot Israel Center"] = "il_ad",
  ["Jericho 3 Plt Sdot Micha A"] = "jericho",
  ["Jericho 3 Plt Sdot Micha B"] = "jericho",
  ["Kirya IDF HQ Tel Aviv"] = "il_infra",
  ["Tel Aviv Center"] = "telaviv",
  ["Reading Power Station"] = "telaviv",
  ["Orot Rabin Power Station"] = "il_infra",
  ["Haifa Bazan Refinery"] = "il_infra",
  ["Northern Command HQ Safed"] = "il_infra",
  ["Eilat Port"] = "il_infra",
  ["Sorek Desalination"] = "il_infra",
  ["Jerusalem Government Quarter"] = "il_infra",
  ["King Abdulaziz AB"] = "gcc_airbase",
  ["Al Minhad AB"] = "gcc_airbase",
  ["Patriot Riyadh"] = "gcc_ad",
  ["Patriot Dhahran"] = "gcc_ad",
  ["THAAD Riyadh"] = "gcc_ad",
  ["Patriot Abu Dhabi"] = "gcc_ad",
  ["THAAD UAE"] = "gcc_ad",
  ["Patriot Doha"] = "gcc_ad",
  ["THAAD Qatar"] = "gcc_ad",
  ["Patriot Kuwait City"] = "gcc_ad",
  ["Abqaiq Processing Plant"] = "oil",
  ["Abqaiq Tank Farm"] = "oil",
  ["Ras Tanura Refinery"] = "oil",
  ["Ras Tanura Terminal"] = "oil",
  ["Juaymah Terminal"] = "oil",
  ["East-West Pipeline PS-1"] = "oil",
  ["East-West Pipeline PS-3"] = "oil",
  ["Khurais Field"] = "oil",
  ["Shaybah Field"] = "oil",
  ["Ruwais Refinery"] = "oil",
  ["Fujairah Terminal"] = "oil",
  ["Mina al-Ahmadi Refinery"] = "oil",
  ["Sitra Refinery"] = "oil",
  ["Ras Laffan LNG"] = "oil",
  ["Ras Al-Khair Power and Desal"] = "water",
  ["Ras Al-Khair Desal Intake"] = "water",
  ["Jubail Power and Desal"] = "water",
  ["Jubail Desal Intake"] = "water",
  ["Jebel Ali Power and Desal"] = "water",
  ["Jebel Ali Desal Intake"] = "water",
  ["Taweelah Power and Desal"] = "water",
  ["Taweelah Desal Intake"] = "water",
  ["Ras Abu Fontas Power and Desal"] = "water",
  ["Ras Abu Fontas Desal Intake"] = "water",
  ["Az-Zour Power and Desal"] = "water",
  ["Az-Zour Desal Intake"] = "water",
  ["Al Hidd Power and Desal"] = "water",
  ["Al Hidd Desal Intake"] = "water",
  ["Riyadh PP9 Power Plant"] = "power",
  ["Riyadh Grid Node North"] = "power",
  ["Riyadh Grid Node South"] = "power",
  ["Dubai Grid Node"] = "power",
  ["Abu Dhabi Grid Node"] = "power",
  ["Kuwait Grid Node"] = "power",
  ["Doha Grid Node"] = "power",
  ["Shoaiba Power and Desal"] = "water",
  ["Shoaiba Desal Intake"] = "water",
  ["Jizan Refinery"] = "oil",
  ["Jeddah North Bulk Plant"] = "oil",
  ["Jeddah Grid Node"] = "power",
  ["Toofan Bn Dhamar"] = "houthi",
  ["Wa'id-2 Bty Sanaa"] = "houthi",
  ["Hatem-2 Bn Hodeidah"] = "houthi",
  ["Burkan-3 Bn Saada"] = "houthi",
  ["Burkan-3 Bn Sanaa"] = "houthi",
  ["Quds-4 Bty Hajjah"] = "houthi",
  ["Wa'id-2 Bty Saada"] = "houthi",
  ["M-600 Bn Bekaa North"] = "proxy",
  ["M-600 Bn Bekaa South"] = "proxy",
  ["Zelzal-2 Bn Hermel"] = "proxy",
  ["Fajr-5 Bty Nabatieh"] = "proxy",
  ["Fajr-5 Bty Tyre"] = "proxy",
  ["Burkan-1 Bn Bint Jbeil"] = "proxy",
  ["Wa'id-1 Bty Baalbek"] = "proxy",
  ["Wa'id-2 Bty Jurf al-Sakhar"] = "proxy",
  ["Wa'id-2 Bty Al-Qaim"] = "proxy",
  ["Wa'id-1 Bty Diyala"] = "proxy",
  ["Burkan-1 Bn Basra"] = "proxy",
}
DATC.ramp = {
  ["Al Udeid AB"] = { "Al Udeid KC-135R #1", "Al Udeid KC-135R #2", "Al Udeid KC-135R #3", "Al Udeid KC-135R #4", "Al Udeid KC-135R #5", "Al Udeid KC-135R #6", "Al Udeid E-3G #1", "Al Udeid E-3G #2", "Al Udeid MQ-9A #1", "Al Udeid MQ-9A #2", "Al Udeid F-16CM SEAD #1", "Al Udeid F-16CM SEAD #2", "Al Udeid F-16CM SEAD #3", "Al Udeid F-16CM SEAD #4", "Al Udeid F-16CM SEAD #5", "Al Udeid F-16CM SEAD #6" },
  ["Al Dhafra AB"] = { "Al Dhafra F-22A #1", "Al Dhafra F-22A #2", "Al Dhafra F-22A #3", "Al Dhafra F-22A #4", "Al Dhafra F-22A #5", "Al Dhafra F-22A #6", "Al Dhafra F-22A #7", "Al Dhafra F-22A #8", "Al Dhafra F-35A CAP #1", "Al Dhafra F-35A CAP #2", "Al Dhafra F-35A CAP #3", "Al Dhafra F-35A CAP #4", "Al Dhafra F-35A CAP #5", "Al Dhafra F-35A CAP #6", "Al Dhafra F-35A STRIKE #1", "Al Dhafra F-35A STRIKE #2", "Al Dhafra F-35A STRIKE #3", "Al Dhafra F-35A STRIKE #4", "Al Dhafra F-35A STRIKE #5", "Al Dhafra F-35A STRIKE #6", "Al Dhafra KC-46A #1", "Al Dhafra KC-46A #2", "Al Dhafra KC-46A #3", "Al Dhafra KC-46A #4", "Al Dhafra MQ-9A #1", "Al Dhafra MQ-9A #2", "Al Dhafra MQ-9A #3", "Al Dhafra MQ-9A #4" },
  ["Prince Sultan AB"] = { "Prince Sultan F-16CM CAP #1", "Prince Sultan F-16CM CAP #2", "Prince Sultan F-16CM CAP #3", "Prince Sultan F-16CM CAP #4", "Prince Sultan F-16CM CAP #5", "Prince Sultan F-16CM CAP #6", "Prince Sultan KC-135R #1", "Prince Sultan KC-135R #2", "Prince Sultan KC-135R #3", "Prince Sultan KC-135R #4", "Prince Sultan F-15E GBU-28 #1", "Prince Sultan F-15E GBU-28 #2", "Prince Sultan F-15E GBU-28 #3", "Prince Sultan F-15E GBU-28 #4" },
  ["Ali Al Salem AB"] = {  },
  ["Ahmed Al Jaber AB"] = { "Ahmed Al Jaber F-16CM CAP #1", "Ahmed Al Jaber F-16CM CAP #2", "Ahmed Al Jaber F-16CM CAP #3", "Ahmed Al Jaber F-16CM CAP #4", "Ahmed Al Jaber F-16CM CAP #5", "Ahmed Al Jaber F-16CM CAP #6" },
  ["Muwaffaq Salti AB"] = { "Muwaffaq Salti F-15E JASSM #1", "Muwaffaq Salti F-15E JASSM #2", "Muwaffaq Salti F-15E JASSM #3", "Muwaffaq Salti F-15E JASSM #4", "Muwaffaq Salti F-15E JASSM #5", "Muwaffaq Salti F-15E JASSM #6", "Muwaffaq Salti F-15E JASSM #7", "Muwaffaq Salti F-15E JASSM #8", "Muwaffaq Salti F-15E NUC #1", "Muwaffaq Salti F-15E NUC #2" },
}
DATC.radr = {
  ["Al Udeid AB"] = "RADR Team Al Udeid",
  ["Al Dhafra AB"] = "RADR Team Al Dhafra",
  ["Prince Sultan AB"] = "RADR Team Prince Sultan",
  ["Ali Al Salem AB"] = "RADR Team Ali Al Salem",
  ["Muwaffaq Salti AB"] = "RADR Team Muwaffaq Salti",
}
DATC.country = {
  ["King Abdulaziz AB"] = "Saudi Arabia",
  ["Al Minhad AB"] = "UAE",
  ["Patriot Riyadh"] = "Saudi Arabia",
  ["Patriot Dhahran"] = "Saudi Arabia",
  ["THAAD Riyadh"] = "Saudi Arabia",
  ["Patriot Abu Dhabi"] = "UAE",
  ["THAAD UAE"] = "UAE",
  ["Patriot Doha"] = "Qatar",
  ["THAAD Qatar"] = "Qatar",
  ["Patriot Kuwait City"] = "Kuwait",
  ["Abqaiq Processing Plant"] = "Saudi Arabia",
  ["Abqaiq Tank Farm"] = "Saudi Arabia",
  ["Ras Tanura Refinery"] = "Saudi Arabia",
  ["Ras Tanura Terminal"] = "Saudi Arabia",
  ["Juaymah Terminal"] = "Saudi Arabia",
  ["East-West Pipeline PS-1"] = "Saudi Arabia",
  ["East-West Pipeline PS-3"] = "Saudi Arabia",
  ["Khurais Field"] = "Saudi Arabia",
  ["Shaybah Field"] = "Saudi Arabia",
  ["Ruwais Refinery"] = "UAE",
  ["Fujairah Terminal"] = "UAE",
  ["Mina al-Ahmadi Refinery"] = "Kuwait",
  ["Sitra Refinery"] = "Bahrain",
  ["Ras Laffan LNG"] = "Qatar",
  ["Ras Al-Khair Power and Desal"] = "Saudi Arabia",
  ["Ras Al-Khair Desal Intake"] = "Saudi Arabia",
  ["Jubail Power and Desal"] = "Saudi Arabia",
  ["Jubail Desal Intake"] = "Saudi Arabia",
  ["Jebel Ali Power and Desal"] = "UAE",
  ["Jebel Ali Desal Intake"] = "UAE",
  ["Taweelah Power and Desal"] = "UAE",
  ["Taweelah Desal Intake"] = "UAE",
  ["Ras Abu Fontas Power and Desal"] = "Qatar",
  ["Ras Abu Fontas Desal Intake"] = "Qatar",
  ["Az-Zour Power and Desal"] = "Kuwait",
  ["Az-Zour Desal Intake"] = "Kuwait",
  ["Al Hidd Power and Desal"] = "Bahrain",
  ["Al Hidd Desal Intake"] = "Bahrain",
  ["Riyadh PP9 Power Plant"] = "Saudi Arabia",
  ["Riyadh Grid Node North"] = "Saudi Arabia",
  ["Riyadh Grid Node South"] = "Saudi Arabia",
  ["Dubai Grid Node"] = "UAE",
  ["Abu Dhabi Grid Node"] = "UAE",
  ["Kuwait Grid Node"] = "Kuwait",
  ["Doha Grid Node"] = "Qatar",
  ["Shoaiba Power and Desal"] = "Saudi Arabia",
  ["Shoaiba Desal Intake"] = "Saudi Arabia",
  ["Jizan Refinery"] = "Saudi Arabia",
  ["Jeddah North Bulk Plant"] = "Saudi Arabia",
  ["Jeddah Grid Node"] = "Saudi Arabia",
}
DATC.oilw = {
  ["Kharg Island Tanks North"] = 6,
  ["Kharg Island Tanks South"] = 6,
  ["Kharg Island Terminal"] = 8,
  ["Abadan Refinery"] = 3,
  ["Bandar Abbas Refinery"] = 3,
  ["Isfahan Refinery"] = 2,
  ["South Pars Gas Complex"] = 4,
  ["Abqaiq Processing Plant"] = 40,
  ["Abqaiq Tank Farm"] = 8,
  ["Ras Tanura Refinery"] = 10,
  ["Ras Tanura Terminal"] = 14,
  ["Juaymah Terminal"] = 10,
  ["East-West Pipeline PS-1"] = 8,
  ["East-West Pipeline PS-3"] = 8,
  ["Khurais Field"] = 10,
  ["Shaybah Field"] = 8,
  ["Ruwais Refinery"] = 8,
  ["Fujairah Terminal"] = 10,
  ["Mina al-Ahmadi Refinery"] = 8,
  ["Sitra Refinery"] = 3,
  ["Ras Laffan LNG"] = 6,
  ["Jizan Refinery"] = 4,
  ["Jeddah North Bulk Plant"] = 3,
}
DATC.plant = {
  ["Ras Al-Khair Power and Desal"] = "Ras Al-Khair",
  ["Ras Al-Khair Desal Intake"] = "Ras Al-Khair",
  ["Jubail Power and Desal"] = "Jubail",
  ["Jubail Desal Intake"] = "Jubail",
  ["Jebel Ali Power and Desal"] = "Jebel Ali",
  ["Jebel Ali Desal Intake"] = "Jebel Ali",
  ["Taweelah Power and Desal"] = "Taweelah",
  ["Taweelah Desal Intake"] = "Taweelah",
  ["Ras Abu Fontas Power and Desal"] = "Ras Abu Fontas",
  ["Ras Abu Fontas Desal Intake"] = "Ras Abu Fontas",
  ["Az-Zour Power and Desal"] = "Az-Zour",
  ["Az-Zour Desal Intake"] = "Az-Zour",
  ["Al Hidd Power and Desal"] = "Al Hidd",
  ["Al Hidd Desal Intake"] = "Al Hidd",
  ["Shoaiba Power and Desal"] = "Shoaiba",
  ["Shoaiba Desal Intake"] = "Shoaiba",
}
DATC.host = {
  ["Al Udeid AB"] = "Qatar",
  ["CENTCOM Forward HQ"] = "Qatar",
  ["Al Dhafra AB"] = "UAE",
  ["Prince Sultan AB"] = "Saudi Arabia",
  ["Ali Al Salem AB"] = "Kuwait",
  ["Ahmed Al Jaber AB"] = "Kuwait",
  ["Camp Arifjan HQ"] = "Kuwait",
  ["Camp Buehring"] = "Kuwait",
  ["NSA Bahrain 5th Fleet HQ"] = "Bahrain",
  ["NSA Bahrain Port"] = "Bahrain",
}
DATC.capwater = {
  ["Saudi Arabia"] = { "Ras Al-Khair", "Jubail" },
  ["UAE"] = { "Jebel Ali", "Taweelah" },
  ["Qatar"] = { "Ras Abu Fontas" },
  ["Kuwait"] = { "Az-Zour" },
  ["Bahrain"] = { "Al Hidd" },
}
DATC.cinfra = {
  ["Saudi Arabia"] = { ["Abqaiq Processing Plant"] = 1, ["Abqaiq Tank Farm"] = 1, ["Ras Tanura Refinery"] = 1, ["Ras Tanura Terminal"] = 1, ["Juaymah Terminal"] = 1, ["East-West Pipeline PS-1"] = 1, ["East-West Pipeline PS-3"] = 1, ["Khurais Field"] = 1, ["Shaybah Field"] = 1, ["Ras Al-Khair Power and Desal"] = 1.5, ["Ras Al-Khair Desal Intake"] = 1.5, ["Jubail Power and Desal"] = 1.5, ["Jubail Desal Intake"] = 1.5, ["Riyadh PP9 Power Plant"] = 2, ["Riyadh Grid Node North"] = 2, ["Riyadh Grid Node South"] = 2, ["Shoaiba Power and Desal"] = 1.5, ["Shoaiba Desal Intake"] = 1.5, ["Jizan Refinery"] = 1, ["Jeddah North Bulk Plant"] = 1, ["Jeddah Grid Node"] = 2 },
  ["UAE"] = { ["Ruwais Refinery"] = 1, ["Fujairah Terminal"] = 1, ["Jebel Ali Power and Desal"] = 1.5, ["Jebel Ali Desal Intake"] = 1.5, ["Taweelah Power and Desal"] = 1.5, ["Taweelah Desal Intake"] = 1.5, ["Dubai Grid Node"] = 2, ["Abu Dhabi Grid Node"] = 2 },
  ["Kuwait"] = { ["Mina al-Ahmadi Refinery"] = 1, ["Az-Zour Power and Desal"] = 1.5, ["Az-Zour Desal Intake"] = 1.5, ["Kuwait Grid Node"] = 2 },
  ["Bahrain"] = { ["Sitra Refinery"] = 1, ["Al Hidd Power and Desal"] = 1.5, ["Al Hidd Desal Intake"] = 1.5 },
  ["Qatar"] = { ["Ras Laffan LNG"] = 1, ["Ras Abu Fontas Power and Desal"] = 1.5, ["Ras Abu Fontas Desal Intake"] = 1.5, ["Doha Grid Node"] = 2 },
}
DATC.gccad = {
  ["Saudi Arabia"] = { "Patriot Riyadh", "Patriot Dhahran", "THAAD Riyadh" },
  ["UAE"] = { "Patriot Abu Dhabi", "THAAD UAE" },
  ["Qatar"] = { "Patriot Doha", "THAAD Qatar" },
  ["Kuwait"] = { "Patriot Kuwait City" },
}
local dyn = {}
local function add(k) dyn[#dyn + 1] = k end
local cats = {}
for nm, c in pairs(DATC.cat) do
  cats[c] = true
  for _, p in ipairs({ "eds_hit_", "eds_radr_", "eds_sdmg_", "eds_once_hitmsg_", "eds_once_dmg_", "eds_once_radr_lost_", "eds_once_oilyears_" }) do add(p .. nm) end
end
for _, list in pairs(DATC.ramp) do for _, a in ipairs(list) do add("eds_rampk_" .. a) end end
for _, m in ipairs({ "R1 DEAD AL DHAFRA", "R1 DEAD AL UDEID", "R1 DEAD CVW-5", "R1 DEAD CVW-7", "R1 DEAD CVW-9", "R1 NAVAL CVW-5", "R1 NAVAL CVW-7", "R1 NAVAL CVW-9", "R1 COASTAL 31ST MEU", "R1 COASTAL 11TH MEU", "R1 COASTAL 13TH MEU", "R1 DEEP STRIKE F-15E", "R1 DEEP STRIKE B-2", "R3 ENERGY F-15E", "R3 ENERGY CVW-5", "R3 ENERGY CVW-7", "R3 ENERGY CVW-9", "R1 IAF F-35I", "R1 IAF F-15I SDB", "R1 IAF F-15I GBU-28", "R2 SALVO GULF BASES", "R2 F-4E STRIKE", "R6 FLEET STRIKE", "R6 SU-24 STRIKE", "R3 IAF ENERGY STRIKE", "US OCA SOUTH", "US OCA NORTH", "US ASUW HORMUZ", "CSG STANDOFF JAMMING", "US BARCAP GULF", "US AEW GULF", "CSG AEW", "US TANKER TRACK", "CSG GW CAP", "CSG BUSH CAP", "CSG TR CAP", "ARG CAP", "US ASW SCREEN", "R1 MOP NUCLEAR SITES", "R1 TLAM", "R3 TLAM ENERGY", "R7 NUCLEAR RELEASE", "IR AIR DEFENCE CAP", "R2 LIMITED SALVO", "R4 BREAK THE GCC", "R8 STRIKE ISRAEL", "IAF CAP", "IAF AEW", "R9 JERICHO", "HEZBOLLAH BARRAGE", "MILITIA STRIKE", "HOUTHI RED SEA", "HOUTHI SAUDI STRIKE" }) do add("eds_mact_" .. m) end
for _, a in ipairs({ "11th MEU F-35B STRIKE #1", "11th MEU F-35B STRIKE #2", "11th MEU F-35B STRIKE #3", "11th MEU F-35B STRIKE #4", "13th MEU F-35B STRIKE #1", "13th MEU F-35B STRIKE #2", "13th MEU F-35B STRIKE #3", "13th MEU F-35B STRIKE #4", "31st MEU F-35B STRIKE #1", "31st MEU F-35B STRIKE #2", "31st MEU F-35B STRIKE #3", "31st MEU F-35B STRIKE #4", "Al Dhafra F-35A STRIKE #1", "Al Dhafra F-35A STRIKE #2", "Al Dhafra F-35A STRIKE #3", "Al Dhafra F-35A STRIKE #4", "Al Dhafra F-35A STRIKE #5", "Al Dhafra F-35A STRIKE #6", "Al Udeid F-16CM SEAD #1", "Al Udeid F-16CM SEAD #2", "Al Udeid F-16CM SEAD #3", "Al Udeid F-16CM SEAD #4", "Al Udeid F-16CM SEAD #5", "Al Udeid F-16CM SEAD #6", "Bandar Abbas Su-24MK #1", "Bandar Abbas Su-24MK #2", "Bandar Abbas Su-24MK #3", "Bandar Abbas Su-24MK #4", "Bandar Abbas Su-24MK #5", "Bandar Abbas Su-24MK #6", "Bushehr F-4E #1", "Bushehr F-4E #2", "Bushehr F-4E #3", "Bushehr F-4E #4", "Bushehr F-4E #5", "Bushehr F-4E #6", "CVW-5 EA-18G AARGM #1", "CVW-5 EA-18G AARGM #2", "CVW-5 F/A-18E ASuW #1", "CVW-5 F/A-18E ASuW #2", "CVW-5 F/A-18E SEAD #1", "CVW-5 F/A-18E SEAD #2", "CVW-5 F/A-18F JSOW #1", "CVW-5 F/A-18F JSOW #2", "CVW-5 F/A-18F JSOW #3", "CVW-5 F/A-18F JSOW #4", "CVW-5 VFA-147 F-35C STRIKE #1", "CVW-5 VFA-147 F-35C STRIKE #2", "CVW-7 EA-18G AARGM #1", "CVW-7 EA-18G AARGM #2", "CVW-7 F/A-18E ASuW #1", "CVW-7 F/A-18E ASuW #2", "CVW-7 F/A-18E SEAD #1", "CVW-7 F/A-18E SEAD #2", "CVW-7 F/A-18F JSOW #1", "CVW-7 F/A-18F JSOW #2", "CVW-7 F/A-18F JSOW #3", "CVW-7 F/A-18F JSOW #4", "CVW-9 EA-18G AARGM #1", "CVW-9 EA-18G AARGM #2", "CVW-9 F/A-18E ASuW #1", "CVW-9 F/A-18E ASuW #2", "CVW-9 F/A-18E SEAD #1", "CVW-9 F/A-18E SEAD #2", "CVW-9 F/A-18F JSOW #1", "CVW-9 F/A-18F JSOW #2", "CVW-9 F/A-18F JSOW #3", "CVW-9 F/A-18F JSOW #4", "CVW-9 VFA-97 F-35C STRIKE #1", "CVW-9 VFA-97 F-35C STRIKE #2", "Hatzerim F-15I ENERGY #1", "Hatzerim F-15I ENERGY #2", "Hatzerim F-15I ENERGY #3", "Hatzerim F-15I ENERGY #4", "Hatzerim F-15I GBU-28 #1", "Hatzerim F-15I GBU-28 #2", "Hatzerim F-15I GBU-28 #3", "Hatzerim F-15I GBU-28 #4", "Hatzerim F-15I SDB #1", "Hatzerim F-15I SDB #2", "Hatzerim F-15I SDB #3", "Hatzerim F-15I SDB #4", "Muwaffaq Salti F-15E JASSM #1", "Muwaffaq Salti F-15E JASSM #2", "Muwaffaq Salti F-15E JASSM #3", "Muwaffaq Salti F-15E JASSM #4", "Muwaffaq Salti F-15E JASSM #5", "Muwaffaq Salti F-15E JASSM #6", "Muwaffaq Salti F-15E JASSM #7", "Muwaffaq Salti F-15E JASSM #8", "Nevatim F-35I STRIKE #1", "Nevatim F-35I STRIKE #2", "Nevatim F-35I STRIKE #3", "Nevatim F-35I STRIKE #4", "Prince Sultan F-15E GBU-28 #1", "Prince Sultan F-15E GBU-28 #2", "Prince Sultan F-15E GBU-28 #3", "Prince Sultan F-15E GBU-28 #4" }) do add("eds_hold_" .. a) add("eds_holdseen_" .. a) end
for c in pairs(cats) do add("eds_cnt_" .. c) end
for _, c in ipairs({ "us_air", "ir_air", "il_air", "fallen", "cities", "plants" }) do add("eds_cnt_" .. c) end
for _, c in ipairs({ "Saudi Arabia", "UAE", "Qatar", "Kuwait", "Bahrain" }) do
  for _, p in ipairs({ "eds_fallen_", "eds_doom_", "eds_fall_t_", "eds_cinfra_", "eds_once_fall_" }) do add(p .. c) end
end
for _, p in pairs(DATC.plant) do add("eds_plant_" .. p) add("eds_once_plant_" .. p) end
for _, c in ipairs({ "Riyadh", "Doha", "Dubai", "Abu Dhabi", "Kuwait City", "Manama", "Jeddah" }) do add("eds_once_city_" .. c) end
for _, id in ipairs({ "oil150", "oil200", "emergency", "uc4", "pickaxe", "kharg", "tehran", "telaviv", "first_power",
                      "houthi_saudi", "r3_hold_intel", "r7_restraint" }) do add("eds_once_" .. id) end
for h = 0, 72 do add("eds_once_resupply_" .. h) end
for b = 0, 12 do add("eds_once_nudge_United States_" .. b) add("eds_once_nudge_Iran_" .. b) end
for _, id in ipairs({ "us_r3_limited", "ir_r2_limited", "ir_r4_kharg", "ir_r4_unprovoked", "ir_r6_oil" }) do add("eds_roll_" .. id) end
add("eds_sitrep_United States") add("eds_sitrep_Iran")
for _, k in ipairs(dyn) do pcall(ScenEdit_SetKeyValue, k, "") end
print("dynamic keys cleared: " .. #dyn)
-- design switches (string "1" = on). Edit here or in the keystore later.
pcall(ScenEdit_SetKeyValue, "eds_unlimited", "1")   -- Iranian launchers are re-supplied every 2 hours
pcall(ScenEdit_SetKeyValue, "eds_ramp", "1")        -- base hits destroy 1-3 aircraft parked in the open
pcall(ScenEdit_SetKeyValue, "eds_radr", "1")        -- RADR teams repair runways 3 hours after a hit
local t0 = g(function() return ScenEdit_CurrentTime() end)
if t0 ~= nil then
  pcall(ScenEdit_SetKeyValue, "eds_t0", string.format("%d", math.floor(tonumber(t0) or 0)))
end
print("keystore reset: " .. #KEYS .. " keys; eds_t0 = " .. S(g(function() return ScenEdit_GetKeyValue("eds_t0") end)))
print("RAG_NOTE: EDS keystore state machine uses eds_rN (decision) and eds_rN_t (epoch seconds) per ladder rung")
print("=== 01 DONE. Next: 02 ===")

end

-- >>>>>>>>>>>>>>>>>>>> EDS_02_units.lua >>>>>>>>>>>>>>>>>>>>
do
-- ============================================================
-- ELECTION DAY SURPRISE  --  02 order of battle
-- 519 units, every DBID verified type-namespaced against DB3000 v515
-- (see EDS_DBID_AUDIT.md). Aircraft carry validated loadouts so the
-- AI-flown packages launch. Two passes: bases, ships and facilities
-- first, then hosted aircraft.
--
-- Placement guard: CMO rejects facilities in water and ships on land.
-- A rejected unit is retried on rings of offsets up to ~8 km and the
-- move is printed, so a coastline error fixes itself and stays visible.
--
-- Basing: the F-16CM SEAD squadron flies from Al Udeid and the GBU-28 F-15Es from
-- Prince Sultan (from farther bases their targets were out of reach without
-- tankers); the George H.W. Bush and Theodore Roosevelt groups sit close to the
-- launch box in the Gulf of Oman; the MEU F-35Bs carry GBU-49 (GPS/laser, moving targets and boats).
--
-- Conditions "as they are today" (alby001's brief):
--   * US Patriot/THAAD magazines emptied (only ready rounds remain) and
--     crews set to Novice: few interceptors of questionable efficiency.
--   * Israeli Arrow 3 and David's Sling magazines emptied the same way.
--   * Bases already battered: Al Udeid, Ali Al Salem, NSA Bahrain damaged.
--   * GCC fighters crated: Maintenance loadout, they cannot fly.
--   * Fixed sites are known to everyone (autodetectable); mobile launchers
--     and warships are not.
-- ============================================================
local g = function(f) local o, r = pcall(f) if o then return r end return nil end
local S = function(v) if v == nil then return "-" end return tostring(v) end
local E = function(tag)
  print("CMO_ERROR|FUNCTION=" .. S(_errfnc_) .. "|NUMBER=" .. S(_errnum_)
     .. "|MESSAGE=" .. S(_errmsg_) .. "|AT=" .. tag)
end
print("=== EDS 02 ORDER OF BATTLE ===")

local OOB = {
  { side="United States", type="Facility", name="Al Udeid AB", dbid=2413, lat=25.1170, lon=51.3150, db="Single-Unit Airfield (3x 4000m+ Runways)" },
  { side="United States", type="Facility", name="Al Dhafra AB", dbid=1996, lat=24.2480, lon=54.5470, db="Single-Unit Airfield (2x 4000m+ Runways)" },
  { side="United States", type="Facility", name="Prince Sultan AB", dbid=1996, lat=24.0620, lon=47.5800, db="Single-Unit Airfield (2x 4000m+ Runways)" },
  { side="United States", type="Facility", name="Ali Al Salem AB", dbid=430, lat=29.3470, lon=47.5210, db="Single-Unit Airfield (2x 3201-4000m Runways)" },
  { side="United States", type="Facility", name="Ahmed Al Jaber AB", dbid=430, lat=28.9350, lon=47.7920, db="Single-Unit Airfield (2x 3201-4000m Runways)" },
  { side="United States", type="Facility", name="Muwaffaq Salti AB", dbid=430, lat=31.8330, lon=36.7820, db="Single-Unit Airfield (2x 3201-4000m Runways)" },
  { side="United States", type="Facility", name="Diego Garcia", dbid=1592, lat=-7.3130, lon=72.4110, db="Single-Unit Airfield (1x 3201-4000m Runway)" },
  { side="United States", type="Facility", name="CENTCOM Forward HQ", dbid=4142, lat=25.1230, lon=51.3300, db="HQ" },
  { side="United States", type="Facility", name="NSA Bahrain 5th Fleet HQ", dbid=2289, lat=26.2100, lon=50.6050, db="Building (Large Government Building)" },
  { side="United States", type="Facility", name="NSA Bahrain Port", dbid=2980, lat=26.2050, lon=50.6200, db="Single-Unit Port" },
  { side="United States", type="Facility", name="Camp Arifjan HQ", dbid=4142, lat=28.8750, lon=48.1620, db="HQ" },
  { side="United States", type="Facility", name="Camp Buehring", dbid=428, lat=29.6950, lon=47.4050, db="Building (Barracks)" },
  { side="United States", type="Facility", name="82nd Abn Plt Al Udeid #1", dbid=2962, lat=25.1300, lon=51.3000, db="Inf Plt (Ranger Platoon)" },
  { side="United States", type="Facility", name="82nd Abn Plt Al Udeid #2", dbid=2962, lat=25.1100, lon=51.3350, db="Inf Plt (Ranger Platoon)" },
  { side="United States", type="Facility", name="82nd Abn Plt Kuwait #1", dbid=2962, lat=28.8800, lon=48.1500, db="Inf Plt (Ranger Platoon)" },
  { side="United States", type="Facility", name="82nd Abn Plt Kuwait #2", dbid=2962, lat=29.7000, lon=47.4150, db="Inf Plt (Ranger Platoon)" },
  { side="United States", type="Facility", name="Patriot Al Udeid", dbid=294, lat=25.1050, lon=51.3000, db="SAM Bty (Patriot [PAC-2 GEM+, PAC-3 ERINT])" },
  { side="United States", type="Facility", name="Patriot Al Dhafra", dbid=294, lat=24.2400, lon=54.5600, db="SAM Bty (Patriot [PAC-2 GEM+, PAC-3 ERINT])" },
  { side="United States", type="Facility", name="Patriot Prince Sultan", dbid=294, lat=24.0500, lon=47.5900, db="SAM Bty (Patriot [PAC-2 GEM+, PAC-3 ERINT])" },
  { side="United States", type="Facility", name="Patriot Ali Al Salem", dbid=294, lat=29.3400, lon=47.5300, db="SAM Bty (Patriot [PAC-2 GEM+, PAC-3 ERINT])" },
  { side="United States", type="Facility", name="Patriot Camp Arifjan", dbid=294, lat=28.8700, lon=48.1700, db="SAM Bty (Patriot [PAC-2 GEM+, PAC-3 ERINT])" },
  { side="United States", type="Facility", name="Patriot Muwaffaq Salti", dbid=294, lat=31.8250, lon=36.7950, db="SAM Bty (Patriot [PAC-2 GEM+, PAC-3 ERINT])" },
  { side="United States", type="Facility", name="Patriot NSA Bahrain", dbid=294, lat=26.1950, lon=50.5900, db="SAM Bty (Patriot [PAC-2 GEM+, PAC-3 ERINT])" },
  { side="United States", type="Facility", name="THAAD Prince Sultan", dbid=2346, lat=24.0800, lon=47.5600, db="SAM Bty (THAAD)" },
  { side="United States", type="Facility", name="THAAD Nevatim (US Army)", dbid=2346, lat=31.1900, lon=35.0300, db="SAM Bty (THAAD)" },
  { side="United States", type="Facility", name="RADR Team Al Udeid", dbid=3730, lat=25.1200, lon=51.3050, db="Command Post" },
  { side="United States", type="Facility", name="RADR Team Al Dhafra", dbid=3730, lat=24.2520, lon=54.5400, db="Command Post" },
  { side="United States", type="Facility", name="RADR Team Prince Sultan", dbid=3730, lat=24.0650, lon=47.5750, db="Command Post" },
  { side="United States", type="Facility", name="RADR Team Ali Al Salem", dbid=3730, lat=29.3500, lon=47.5150, db="Command Post" },
  { side="United States", type="Facility", name="RADR Team Muwaffaq Salti", dbid=3730, lat=31.8370, lon=36.7780, db="Command Post" },
  { side="United States", type="Aircraft", name="Al Udeid KC-135R", dbid=7712, base="Al Udeid AB", loadoutid=19801, n=6, db="KC-135R Stratotanker" },
  { side="United States", type="Aircraft", name="Al Udeid E-3G", dbid=3853, base="Al Udeid AB", loadoutid=8076, n=2, db="E-3G Sentry" },
  { side="United States", type="Aircraft", name="Al Udeid MQ-9A", dbid=5595, base="Al Udeid AB", loadoutid=6214, n=2, db="MQ-9A Reaper UAV" },
  { side="United States", type="Aircraft", name="Al Dhafra F-22A", dbid=5952, base="Al Dhafra AB", loadoutid=4521, n=8, db="F-22A Raptor" },
  { side="United States", type="Aircraft", name="Al Dhafra F-35A CAP", dbid=4876, base="Al Dhafra AB", loadoutid=1836, n=6, db="F-35A Lightning II" },
  { side="United States", type="Aircraft", name="Al Dhafra F-35A STRIKE", dbid=4876, base="Al Dhafra AB", loadoutid=1843, n=6, db="F-35A Lightning II" },
  { side="United States", type="Aircraft", name="Al Dhafra KC-46A", dbid=6620, base="Al Dhafra AB", loadoutid=18313, n=4, db="KC-46A Pegasus" },
  { side="United States", type="Aircraft", name="Al Dhafra MQ-9A", dbid=5595, base="Al Dhafra AB", loadoutid=6214, n=4, db="MQ-9A Reaper UAV" },
  { side="United States", type="Aircraft", name="Prince Sultan F-16CM CAP", dbid=4920, base="Prince Sultan AB", loadoutid=11218, n=6, db="F-16CM Blk 52 Falcon" },
  { side="United States", type="Aircraft", name="Al Udeid F-16CM SEAD", dbid=4920, base="Al Udeid AB", loadoutid=12076, n=6, db="F-16CM Blk 52 Falcon" },
  { side="United States", type="Aircraft", name="Prince Sultan KC-135R", dbid=7712, base="Prince Sultan AB", loadoutid=19801, n=4, db="KC-135R Stratotanker" },
  { side="United States", type="Aircraft", name="Ahmed Al Jaber F-16CM CAP", dbid=4920, base="Ahmed Al Jaber AB", loadoutid=11218, n=6, db="F-16CM Blk 52 Falcon" },
  { side="United States", type="Aircraft", name="Muwaffaq Salti F-15E JASSM", dbid=5456, base="Muwaffaq Salti AB", loadoutid=29049, n=8, db="F-15E Strike Eagle" },
  { side="United States", type="Aircraft", name="Prince Sultan F-15E GBU-28", dbid=5456, base="Prince Sultan AB", loadoutid=6118, n=4, db="F-15E Strike Eagle" },
  { side="United States", type="Aircraft", name="Muwaffaq Salti F-15E NUC", dbid=5456, base="Muwaffaq Salti AB", loadoutid=32367, n=2, db="F-15E Strike Eagle" },
  { side="United States", type="Aircraft", name="Diego Garcia B-2A MOP", dbid=7744, base="Diego Garcia", loadoutid=17272, n=4, db="B-2A Spirit" },
  { side="United States", type="Aircraft", name="Diego Garcia B-2A JASSM", dbid=7744, base="Diego Garcia", loadoutid=29971, n=2, db="B-2A Spirit" },
  { side="United States", type="Aircraft", name="Diego Garcia KC-135R", dbid=7712, base="Diego Garcia", loadoutid=19801, n=4, db="KC-135R Stratotanker" },
  { side="United States", type="Ship", name="CVN-73 George Washington", dbid=5167, lat=24.3000, lon=59.6000, db="CVN 73 George Washington [Nimitz Class]" },
  { side="United States", type="Ship", name="CG-62 Robert Smalls", dbid=5158, lat=24.4200, lon=59.5000, db="CG 62 Robert Smalls [Ticonderoga Baseline 3]" },
  { side="United States", type="Ship", name="DDG-119 Delbert D. Black", dbid=5139, lat=24.2000, lon=59.7200, db="DDG 119 Delbert D. Black [Arleigh Burke Flight IIA Technology Insertion]" },
  { side="United States", type="Ship", name="DDG-116 Thomas Hudner", dbid=5140, lat=24.3800, lon=59.7500, db="DDG 116 Thomas Hudner [Arleigh Burke Flight IIA Technology Insertion]" },
  { side="United States", type="Aircraft", name="CVW-5 F/A-18E CAP", dbid=5258, base="CVN-73 George Washington", loadoutid=28899, n=4, db="F/A-18E Super Hornet Blk II" },
  { side="United States", type="Aircraft", name="CVW-5 F/A-18E SEAD", dbid=5258, base="CVN-73 George Washington", loadoutid=28900, n=2, db="F/A-18E Super Hornet Blk II" },
  { side="United States", type="Aircraft", name="CVW-5 F/A-18E ASuW", dbid=5258, base="CVN-73 George Washington", loadoutid=28921, n=2, db="F/A-18E Super Hornet Blk II" },
  { side="United States", type="Aircraft", name="CVW-5 F/A-18F JSOW", dbid=5257, base="CVN-73 George Washington", loadoutid=28863, n=4, db="F/A-18F Super Hornet Blk II" },
  { side="United States", type="Aircraft", name="CVW-5 VFA-147 F-35C CAP", dbid=4872, base="CVN-73 George Washington", loadoutid=10098, n=2, db="F-35C Lightning II" },
  { side="United States", type="Aircraft", name="CVW-5 VFA-147 F-35C STRIKE", dbid=4872, base="CVN-73 George Washington", loadoutid=6945, n=2, db="F-35C Lightning II" },
  { side="United States", type="Aircraft", name="CVW-5 EA-18G AARGM", dbid=4518, base="CVN-73 George Washington", loadoutid=22927, n=2, db="EA-18G Growler" },
  { side="United States", type="Aircraft", name="CVW-5 EA-18G ECM", dbid=4518, base="CVN-73 George Washington", loadoutid=22929, db="EA-18G Growler" },
  { side="United States", type="Aircraft", name="CVW-5 E-2D", dbid=4293, base="CVN-73 George Washington", loadoutid=14629, n=2, db="E-2D Advanced Hawkeye" },
  { side="United States", type="Aircraft", name="CVW-5 MH-60R", dbid=5338, base="CVN-73 George Washington", loadoutid=1101, n=2, db="MH-60R Seahawk" },
  { side="United States", type="Ship", name="CVN-77 George H.W. Bush", dbid=3558, lat=23.4000, lon=59.6000, db="CVN 77 George Bush [Nimitz Class]" },
  { side="United States", type="Ship", name="DDG-113 John Finn", dbid=5141, lat=23.5200, lon=59.5000, db="DDG 113 John Finn [Arleigh Burke Flight IIA Restart]" },
  { side="United States", type="Ship", name="DDG-87 Mason", dbid=5137, lat=23.3000, lon=59.7200, db="DDG 87 Mason [Arleigh Burke Flight IIA]" },
  { side="United States", type="Ship", name="DDG-88 Preble", dbid=5138, lat=23.4800, lon=59.7500, db="DDG 88 Preble [Arleigh Burke Flight IIA]" },
  { side="United States", type="Aircraft", name="CVW-7 F/A-18E CAP", dbid=5258, base="CVN-77 George H.W. Bush", loadoutid=28899, n=6, db="F/A-18E Super Hornet Blk II" },
  { side="United States", type="Aircraft", name="CVW-7 F/A-18E SEAD", dbid=5258, base="CVN-77 George H.W. Bush", loadoutid=28900, n=2, db="F/A-18E Super Hornet Blk II" },
  { side="United States", type="Aircraft", name="CVW-7 F/A-18E ASuW", dbid=5258, base="CVN-77 George H.W. Bush", loadoutid=28921, n=2, db="F/A-18E Super Hornet Blk II" },
  { side="United States", type="Aircraft", name="CVW-7 F/A-18F JSOW", dbid=5257, base="CVN-77 George H.W. Bush", loadoutid=28863, n=4, db="F/A-18F Super Hornet Blk II" },
  { side="United States", type="Aircraft", name="CVW-7 EA-18G AARGM", dbid=4518, base="CVN-77 George H.W. Bush", loadoutid=22927, n=2, db="EA-18G Growler" },
  { side="United States", type="Aircraft", name="CVW-7 EA-18G ECM", dbid=4518, base="CVN-77 George H.W. Bush", loadoutid=22929, db="EA-18G Growler" },
  { side="United States", type="Aircraft", name="CVW-7 E-2D", dbid=4293, base="CVN-77 George H.W. Bush", loadoutid=14629, n=2, db="E-2D Advanced Hawkeye" },
  { side="United States", type="Aircraft", name="CVW-7 MH-60R", dbid=5338, base="CVN-77 George H.W. Bush", loadoutid=1101, n=2, db="MH-60R Seahawk" },
  { side="United States", type="Ship", name="CVN-71 Theodore Roosevelt", dbid=3552, lat=24.0000, lon=60.4000, db="CVN 71 Theodore Roosevelt [Nimitz Class]" },
  { side="United States", type="Ship", name="DDG-125 Jack H. Lucas", dbid=2718, lat=24.1200, lon=60.3000, db="DDG 125 Jack H. Lucas [Arleigh Burke Flight III]" },
  { side="United States", type="Ship", name="DDG-85 McCampbell", dbid=5135, lat=23.9000, lon=60.5200, db="DDG 85 McCampbell [Arleigh Burke Flight IIA]" },
  { side="United States", type="Ship", name="DDG-91 Pinckney", dbid=5168, lat=24.0800, lon=60.5500, db="DDG 91 Pinckney [Arleigh Burke Flight IIA]" },
  { side="United States", type="Aircraft", name="CVW-9 F/A-18E CAP", dbid=5258, base="CVN-71 Theodore Roosevelt", loadoutid=28899, n=4, db="F/A-18E Super Hornet Blk II" },
  { side="United States", type="Aircraft", name="CVW-9 F/A-18E SEAD", dbid=5258, base="CVN-71 Theodore Roosevelt", loadoutid=28900, n=2, db="F/A-18E Super Hornet Blk II" },
  { side="United States", type="Aircraft", name="CVW-9 F/A-18E ASuW", dbid=5258, base="CVN-71 Theodore Roosevelt", loadoutid=28921, n=2, db="F/A-18E Super Hornet Blk II" },
  { side="United States", type="Aircraft", name="CVW-9 F/A-18F JSOW", dbid=5257, base="CVN-71 Theodore Roosevelt", loadoutid=28863, n=4, db="F/A-18F Super Hornet Blk II" },
  { side="United States", type="Aircraft", name="CVW-9 VFA-97 F-35C CAP", dbid=4872, base="CVN-71 Theodore Roosevelt", loadoutid=10098, n=2, db="F-35C Lightning II" },
  { side="United States", type="Aircraft", name="CVW-9 VFA-97 F-35C STRIKE", dbid=4872, base="CVN-71 Theodore Roosevelt", loadoutid=6945, n=2, db="F-35C Lightning II" },
  { side="United States", type="Aircraft", name="CVW-9 EA-18G AARGM", dbid=4518, base="CVN-71 Theodore Roosevelt", loadoutid=22927, n=2, db="EA-18G Growler" },
  { side="United States", type="Aircraft", name="CVW-9 EA-18G ECM", dbid=4518, base="CVN-71 Theodore Roosevelt", loadoutid=22929, db="EA-18G Growler" },
  { side="United States", type="Aircraft", name="CVW-9 E-2D", dbid=4293, base="CVN-71 Theodore Roosevelt", loadoutid=14629, n=2, db="E-2D Advanced Hawkeye" },
  { side="United States", type="Aircraft", name="CVW-9 MH-60R", dbid=5338, base="CVN-71 Theodore Roosevelt", loadoutid=1101, n=2, db="MH-60R Seahawk" },
  { side="United States", type="Ship", name="LHA-7 Tripoli", dbid=3563, lat=25.3000, lon=57.2000, db="LHA 6 America [Flight 0]" },
  { side="United States", type="Ship", name="LPD-28 Fort Lauderdale", dbid=5042, lat=25.2000, lon=57.3000, db="LPD 28 Fort Lauderdale [San Antonio Flight I]" },
  { side="United States", type="Ship", name="DDG-79 Oscar Austin", dbid=5131, lat=25.4000, lon=57.1000, db="DDG 79 Oscar Austin [Arleigh Burke Flight IIA]" },
  { side="United States", type="Aircraft", name="31st MEU F-35B CAP", dbid=3496, base="LHA-7 Tripoli", loadoutid=10064, n=4, db="F-35B Lightning II" },
  { side="United States", type="Aircraft", name="31st MEU F-35B STRIKE", dbid=3496, base="LHA-7 Tripoli", loadoutid=30272, n=4, db="F-35B Lightning II" },
  { side="United States", type="Aircraft", name="31st MEU MV-22B", dbid=5318, base="LHA-7 Tripoli", loadoutid=809, n=4, db="MV-22B Osprey" },
  { side="United States", type="Aircraft", name="31st MEU AH-1Z", dbid=4792, base="LHA-7 Tripoli", loadoutid=13752, n=2, db="AH-1Z Viper" },
  { side="United States", type="Ship", name="LHD-4 Boxer", dbid=3560, lat=26.4000, lon=52.8000, db="LHD 1 Wasp" },
  { side="United States", type="Ship", name="LPD-29 Richard M. McCool Jr.", dbid=4300, lat=26.3000, lon=52.9000, db="LPD 29 Richard M. McCool Jr. [San Antonio Flight I]" },
  { side="United States", type="Ship", name="DDG-103 Truxtun", dbid=5166, lat=26.5000, lon=52.7000, db="DDG 103 Truxtun [Arleigh Burke Flight IIA]" },
  { side="United States", type="Aircraft", name="11th MEU F-35B CAP", dbid=3496, base="LHD-4 Boxer", loadoutid=10064, n=2, db="F-35B Lightning II" },
  { side="United States", type="Aircraft", name="11th MEU F-35B STRIKE", dbid=3496, base="LHD-4 Boxer", loadoutid=30272, n=4, db="F-35B Lightning II" },
  { side="United States", type="Aircraft", name="11th MEU MV-22B", dbid=5318, base="LHD-4 Boxer", loadoutid=809, n=4, db="MV-22B Osprey" },
  { side="United States", type="Aircraft", name="11th MEU AH-1Z", dbid=4792, base="LHD-4 Boxer", loadoutid=13752, n=2, db="AH-1Z Viper" },
  { side="United States", type="Ship", name="LHD-8 Makin Island", dbid=3562, lat=24.8000, lon=58.4000, db="LHD 8 Makin Island [Wasp Class]" },
  { side="United States", type="Ship", name="DDG-81 Winston S. Churchill", dbid=5169, lat=24.9000, lon=58.3000, db="DDG 81 Winston S. Churchill [Arleigh Burke Flight IIA]" },
  { side="United States", type="Aircraft", name="13th MEU F-35B CAP", dbid=3496, base="LHD-8 Makin Island", loadoutid=10064, n=2, db="F-35B Lightning II" },
  { side="United States", type="Aircraft", name="13th MEU F-35B STRIKE", dbid=3496, base="LHD-8 Makin Island", loadoutid=30272, n=4, db="F-35B Lightning II" },
  { side="United States", type="Aircraft", name="13th MEU MV-22B", dbid=5318, base="LHD-8 Makin Island", loadoutid=809, n=4, db="MV-22B Osprey" },
  { side="United States", type="Aircraft", name="13th MEU AH-1Z", dbid=4792, base="LHD-8 Makin Island", loadoutid=13752, n=2, db="AH-1Z Viper" },
  { side="United States", type="Aircraft", name="31st MEU CH-53E", dbid=7608, base="LHA-7 Tripoli", loadoutid=2785, n=2, db="CH-53E Super Stallion" },
  { side="United States", type="Ship", name="DDG-72 Mahan", dbid=5163, lat=21.0000, lon=38.4000, db="DDG 72 Mahan [Arleigh Burke Flight II]" },
  { side="United States", type="Ship", name="DDG-51 Arleigh Burke", dbid=5128, lat=17.5000, lon=40.3000, db="DDG 51 Arleigh Burke [Flight I]" },
  { side="United States", type="Submarine", name="SSN-784 North Dakota", dbid=828, lat=24.9000, lon=58.9000, depth=80, db="SSN 784 North Dakota [Virginia Blk III/IV]" },
  { side="United States", type="Submarine", name="SSN-774 Virginia", dbid=830, lat=23.2000, lon=61.6000, depth=80, db="SSN 774 Virginia [Blk I/II]" },
  { side="United States", type="Ship", name="T-AO 205 John Lewis", dbid=3521, lat=24.1000, lon=59.8500, db="T-AO 205 John Lewis" },
  { side="Iran", type="Facility", name="Isfahan 8th TFB", dbid=1996, lat=32.6210, lon=51.6970, db="Single-Unit Airfield (2x 4000m+ Runways)" },
  { side="Iran", type="Facility", name="Hamadan 3rd TFB", dbid=1996, lat=35.2120, lon=48.6540, db="Single-Unit Airfield (2x 4000m+ Runways)" },
  { side="Iran", type="Facility", name="Tabriz 2nd TFB", dbid=430, lat=38.1340, lon=46.2350, db="Single-Unit Airfield (2x 3201-4000m Runways)" },
  { side="Iran", type="Facility", name="Bushehr 6th TFB", dbid=430, lat=28.9450, lon=50.8350, db="Single-Unit Airfield (2x 3201-4000m Runways)" },
  { side="Iran", type="Facility", name="Bandar Abbas 9th TFB", dbid=430, lat=27.2180, lon=56.3780, db="Single-Unit Airfield (2x 3201-4000m Runways)" },
  { side="Iran", type="Facility", name="Shiraz 7th TFB", dbid=430, lat=29.5400, lon=52.5900, db="Single-Unit Airfield (2x 3201-4000m Runways)" },
  { side="Iran", type="Facility", name="Dezful 4th TFB", dbid=430, lat=32.4340, lon=48.3980, db="Single-Unit Airfield (2x 3201-4000m Runways)" },
  { side="Iran", type="Aircraft", name="Isfahan F-14AM", dbid=1312, base="Isfahan 8th TFB", loadoutid=16981, n=8, db="F-14A Tomcat [F-14AM]" },
  { side="Iran", type="Aircraft", name="Tabriz MiG-29A", dbid=1346, base="Tabriz 2nd TFB", loadoutid=5281, n=6, db="MiG-29 Fulcrum A" },
  { side="Iran", type="Aircraft", name="Bandar Abbas Su-24MK", dbid=6740, base="Bandar Abbas 9th TFB", loadoutid=1047, n=6, db="Su-24MK Fencer D" },
  { side="Iran", type="Aircraft", name="Bushehr F-4E", dbid=3896, base="Bushehr 6th TFB", loadoutid=414, n=6, db="F-4E Phantom II" },
  { side="Iran", type="Aircraft", name="Bandar Abbas Mohajer-6", dbid=5022, base="Bandar Abbas 9th TFB", loadoutid=28102, n=4, db="Mohajer-6 UAV" },
  { side="Iran", type="Facility", name="Pickaxe Mountain Portal North", dbid=4703, lat=33.7050, lon=51.7400, db="Underground Hardened Bunker" },
  { side="Iran", type="Facility", name="Pickaxe Mountain Portal South", dbid=4703, lat=33.6950, lon=51.7330, db="Underground Hardened Bunker" },
  { side="Iran", type="Facility", name="Natanz FEP", dbid=2926, lat=33.7247, lon=51.7266, db="Underground Hardened Bunker" },
  { side="Iran", type="Facility", name="Fordow FFEP", dbid=2926, lat=34.8847, lon=50.9956, db="Underground Hardened Bunker" },
  { side="Iran", type="Facility", name="Isfahan UCF", dbid=115, lat=32.5920, lon=51.8280, db="Building (Large)" },
  { side="Iran", type="Facility", name="Bushehr NPP", dbid=48, lat=28.8300, lon=50.8860, db="Building (Reactor)" },
  { side="Iran", type="Facility", name="IRGC HQ Tehran", dbid=4142, lat=35.7300, lon=51.4500, db="HQ" },
  { side="Iran", type="Facility", name="Khatam al-Anbiya Central HQ", dbid=5, lat=35.7900, lon=51.4200, db="Bunker (Large C3M)" },
  { side="Iran", type="Facility", name="IRGC Aerospace Force HQ", dbid=100, lat=35.7100, lon=51.3300, db="Bunker (Medium C3M)" },
  { side="Iran", type="Facility", name="Tehran Government District", dbid=2289, lat=35.7000, lon=51.4200, db="Building (Large Government Building)" },
  { side="Iran", type="Facility", name="Tehran Center", dbid=115, lat=35.6890, lon=51.3890, db="Building (Large)" },
  { side="Iran", type="Facility", name="Kheibar Shekan Bn Kermanshah", dbid=3770, lat=34.3300, lon=47.1500, db="SSM Bn (Kheibar Shekan TEL x 2)" },
  { side="Iran", type="Facility", name="Kheibar Shekan Bn Tabriz", dbid=3770, lat=38.0500, lon=46.4000, db="SSM Bn (Kheibar Shekan TEL x 2)" },
  { side="Iran", type="Facility", name="Kheibar Shekan Bn Khorramabad", dbid=3770, lat=33.5000, lon=48.3000, db="SSM Bn (Kheibar Shekan TEL x 2)" },
  { side="Iran", type="Facility", name="Kheibar Shekan Bn Isfahan", dbid=3770, lat=32.7000, lon=51.5000, db="SSM Bn (Kheibar Shekan TEL x 2)" },
  { side="Iran", type="Facility", name="Emad-3 Bn Khorramabad", dbid=3771, lat=33.5300, lon=48.2400, db="SSM Bn (Emad-3 [Ghadr-1/Shahab-3 Mod] TEL x 6)" },
  { side="Iran", type="Facility", name="Emad-3 Bn Shiraz", dbid=3771, lat=29.4800, lon=52.7500, db="SSM Bn (Emad-3 [Ghadr-1/Shahab-3 Mod] TEL x 6)" },
  { side="Iran", type="Facility", name="Haj Qasem Bn Kermanshah", dbid=3768, lat=34.2500, lon=47.3000, db="SSM Bn (Qasem [Zolfaghar Mod] TEL x 2)" },
  { side="Iran", type="Facility", name="Haj Qasem Bn Hamadan", dbid=3768, lat=34.8000, lon=48.5000, db="SSM Bn (Qasem [Zolfaghar Mod] TEL x 2)" },
  { side="Iran", type="Facility", name="Fattah-1 Bn Tabriz", dbid=4534, lat=38.0000, lon=46.2000, db="SSM Bn (Fattah-1 TEL x 6)" },
  { side="Iran", type="Facility", name="Fattah-1 Bn Isfahan", dbid=4534, lat=32.5500, lon=51.5500, db="SSM Bn (Fattah-1 TEL x 6)" },
  { side="Iran", type="Facility", name="Dezful Bn Dezful", dbid=3767, lat=32.4000, lon=48.4500, db="SSM Bn (Dezful [Zolfaghar Mod] TEL x 2)" },
  { side="Iran", type="Facility", name="Dezful Bn Ahvaz", dbid=3767, lat=31.3500, lon=48.8000, db="SSM Bn (Dezful [Zolfaghar Mod] TEL x 2)" },
  { side="Iran", type="Facility", name="Hoveyzeh Bn Ahvaz", dbid=3790, lat=31.2500, lon=48.6000, db="SSM Bn (Hoveyzeh [Soumar Mod] TEL x 4)" },
  { side="Iran", type="Facility", name="Hoveyzeh Bn Bushehr", dbid=3790, lat=29.0500, lon=51.0500, db="SSM Bn (Hoveyzeh [Soumar Mod] TEL x 4)" },
  { side="Iran", type="Facility", name="Shahed-136 Bty Bandar Abbas", dbid=3665, lat=27.2800, lon=56.3000, db="SSM Bty (Shahed-136)" },
  { side="Iran", type="Facility", name="Shahed-136 Bty Jask", dbid=3665, lat=25.7500, lon=57.9000, db="SSM Bty (Shahed-136)" },
  { side="Iran", type="Facility", name="Shahed-136 Bty Bushehr", dbid=3665, lat=29.0500, lon=51.0000, db="SSM Bty (Shahed-136)" },
  { side="Iran", type="Facility", name="Shahed-136 Bty Ahvaz", dbid=3665, lat=31.3500, lon=48.7500, db="SSM Bty (Shahed-136)" },
  { side="Iran", type="Facility", name="Shahed-136 Bty Shiraz", dbid=3665, lat=29.6000, lon=52.5000, db="SSM Bty (Shahed-136)" },
  { side="Iran", type="Facility", name="Shahed-136 Bty Kermanshah", dbid=3665, lat=34.2500, lon=47.0000, db="SSM Bty (Shahed-136)" },
  { side="Iran", type="Facility", name="Shahed-238 Bty Isfahan", dbid=4516, lat=32.5500, lon=51.6000, db="SSM Bty (Shahed-238)" },
  { side="Iran", type="Facility", name="Shahed-238 Bty Kerman", dbid=4516, lat=30.3000, lon=57.0000, db="SSM Bty (Shahed-238)" },
  { side="Iran", type="Facility", name="Zolfaghar Bn Bushehr", dbid=3766, lat=29.0000, lon=51.1500, db="SSM Bn (Zolfaghar [BM-700] TEL x 2)" },
  { side="Iran", type="Facility", name="Zolfaghar Bn Ahvaz", dbid=3766, lat=31.4000, lon=48.6500, db="SSM Bn (Zolfaghar [BM-700] TEL x 2)" },
  { side="Iran", type="Facility", name="Shahed-131 Bty Chabahar", dbid=3743, lat=25.4000, lon=60.6000, db="SSM Bty (Shahed-131)" },
  { side="Iran", type="Facility", name="Shahed-131 Bty Bushehr", dbid=3743, lat=29.1000, lon=50.9500, db="SSM Bty (Shahed-131)" },
  { side="Iran", type="Facility", name="Kermanshah Missile City", dbid=3289, lat=34.3600, lon=47.2500, db="SSM Barrage Silo (Emad [Ghadr-1/Shahab-3 Mod])" },
  { side="Iran", type="Facility", name="Khorramabad Missile City", dbid=3289, lat=33.4500, lon=48.3500, db="SSM Barrage Silo (Emad [Ghadr-1/Shahab-3 Mod])" },
  { side="Iran", type="Facility", name="Ghadr-F Bn Shiraz", dbid=3772, lat=29.6500, lon=52.4000, db="SSM Bn (Ghadr-F TEL x 6)" },
  { side="Iran", type="Facility", name="Ghadr-F Bn Kerman", dbid=3772, lat=30.2500, lon=57.1000, db="SSM Bn (Ghadr-F TEL x 6)" },
  { side="Iran", type="Facility", name="Paveh Bty Bandar Abbas", dbid=4262, lat=27.3500, lon=56.2000, db="SSM Bty (3x Paveh)" },
  { side="Iran", type="Facility", name="Paveh Bty Bushehr", dbid=4262, lat=28.9000, lon=51.2000, db="SSM Bty (3x Paveh)" },
  { side="Iran", type="Facility", name="Shahed-136 Bty Lar", dbid=3665, lat=27.6800, lon=54.3200, db="SSM Bty (Shahed-136)" },
  { side="Iran", type="Facility", name="Shahed-136 Bty Bandar Lengeh", dbid=3665, lat=26.6500, lon=54.9000, db="SSM Bty (Shahed-136)" },
  { side="Iran", type="Facility", name="Missile Storage Kermanshah", dbid=1731, lat=34.3800, lon=47.2000, db="Ammo Bunker (Mountain)" },
  { side="Iran", type="Facility", name="Missile Storage Khorramabad", dbid=1731, lat=33.4700, lon=48.3800, db="Ammo Bunker (Mountain)" },
  { side="Iran", type="Facility", name="Missile Storage Shiraz", dbid=1731, lat=29.5200, lon=52.8000, db="Ammo Bunker (Mountain)" },
  { side="Iran", type="Facility", name="Khalij Fars Bn Bandar Abbas", dbid=3778, lat=27.3000, lon=56.4500, db="SSM Bn (Khalij Fars [Fateh 110 Mod] ASBM TEL x 4)" },
  { side="Iran", type="Facility", name="Khalij Fars Bn Jask", dbid=3778, lat=25.7200, lon=57.8000, db="SSM Bn (Khalij Fars [Fateh 110 Mod] ASBM TEL x 4)" },
  { side="Iran", type="Facility", name="Khalij Fars Bn Chabahar", dbid=3778, lat=25.3800, lon=60.6500, db="SSM Bn (Khalij Fars [Fateh 110 Mod] ASBM TEL x 4)" },
  { side="Iran", type="Facility", name="Zolfaghar Basir Bn Minab", dbid=3789, lat=27.1500, lon=57.0500, db="SSM Bn (Zolfaghar Basir ASBM TEL x 2)" },
  { side="Iran", type="Facility", name="Zolfaghar Basir Bn Kerman", dbid=3789, lat=30.2000, lon=57.0500, db="SSM Bn (Zolfaghar Basir ASBM TEL x 2)" },
  { side="Iran", type="Facility", name="Hormuz-2 Bn Bandar Abbas", dbid=3788, lat=27.3200, lon=56.2500, db="SSM Bn (Hormuz-2 ASBM TEL x 2)" },
  { side="Iran", type="Facility", name="Abu Mahdi Bn Jask", dbid=3791, lat=25.8000, lon=57.9500, db="SSM Bn (Abu Mahdi [Hoveyzeh Mod] TEL x 4)" },
  { side="Iran", type="Facility", name="Abu Mahdi Bn Bushehr", dbid=3791, lat=28.9800, lon=50.9500, db="SSM Bn (Abu Mahdi [Hoveyzeh Mod] TEL x 4)" },
  { side="Iran", type="Facility", name="Ghader Bn Qeshm", dbid=2212, lat=26.7800, lon=55.8500, db="SSM Bn (Ghader)" },
  { side="Iran", type="Facility", name="Ghader Bn Sirik", dbid=2212, lat=26.5200, lon=57.1200, db="SSM Bn (Ghader)" },
  { side="Iran", type="Facility", name="Ghader Bn Bandar Lengeh", dbid=2212, lat=26.5800, lon=54.9300, db="SSM Bn (Ghader)" },
  { side="Iran", type="Facility", name="Khorramshahr-2 Bn Kermanshah", dbid=3774, lat=34.4500, lon=47.0500, db="SSM Bn (Khorramshahr-2 [Hwasong-10 Mod] TEL x 2)" },
  { side="Iran", type="Facility", name="Khorramshahr-2 Bn Semnan", dbid=3774, lat=35.2300, lon=53.9200, db="SSM Bn (Khorramshahr-2 [Hwasong-10 Mod] TEL x 2)" },
  { side="Iran", type="Facility", name="Fattah-2 Bn Kermanshah", dbid=4535, lat=34.2000, lon=46.9000, db="SSM Bn (Fattah-2 TEL x 6)" },
  { side="Iran", type="Facility", name="Fattah-2 Bn Tabriz", dbid=4535, lat=38.1000, lon=46.0500, db="SSM Bn (Fattah-2 TEL x 6)" },
  { side="Iran", type="Facility", name="Ghadr-F Bn Kermanshah", dbid=3772, lat=34.3000, lon=46.8000, db="SSM Bn (Ghadr-F TEL x 6)" },
  { side="Iran", type="Facility", name="Hoveyzeh Bn Kermanshah", dbid=3790, lat=34.4000, lon=46.9500, db="SSM Bn (Hoveyzeh [Soumar Mod] TEL x 4)" },
  { side="Iran", type="Facility", name="Bavar-373 Tehran", dbid=3229, lat=35.7500, lon=51.3000, db="SAM Bty (Bavar-373)" },
  { side="Iran", type="Facility", name="Bavar-373 Isfahan", dbid=3229, lat=32.6500, lon=51.7500, db="SAM Bty (Bavar-373)" },
  { side="Iran", type="Facility", name="Bavar-373 Bushehr", dbid=3229, lat=28.9000, lon=50.9000, db="SAM Bty (Bavar-373)" },
  { side="Iran", type="Facility", name="S-300PMU2 Natanz", dbid=3013, lat=33.7300, lon=51.7000, db="SAM Bn (SA-20b Gargoyle [S-300PMU-2 Favorit])" },
  { side="Iran", type="Facility", name="S-300PMU2 Fordow", dbid=3013, lat=34.8600, lon=50.9500, db="SAM Bn (SA-20b Gargoyle [S-300PMU-2 Favorit])" },
  { side="Iran", type="Facility", name="Khordad-15 Bandar Abbas", dbid=3783, lat=27.2500, lon=56.3500, db="SAM Bty (Khordad-15 [Talash Mod])" },
  { side="Iran", type="Facility", name="Khordad-15 Ahvaz", dbid=3783, lat=31.3000, lon=48.6500, db="SAM Bty (Khordad-15 [Talash Mod])" },
  { side="Iran", type="Facility", name="Khordad-15 Kermanshah", dbid=3783, lat=34.3000, lon=47.1000, db="SAM Bty (Khordad-15 [Talash Mod])" },
  { side="Iran", type="Facility", name="Khordad-3 Bn Tabriz", dbid=3324, lat=38.1000, lon=46.3000, db="SAM Bn (Khordad-3 [Raad Mod])" },
  { side="Iran", type="Facility", name="Khordad-3 Bn Shiraz", dbid=3324, lat=29.5600, lon=52.6000, db="SAM Bn (Khordad-3 [Raad Mod])" },
  { side="Iran", type="Facility", name="Tor-M1 Natanz", dbid=3785, lat=33.7100, lon=51.7300, db="SAM Plt (Dezful [Mod. 9K330 Tor-M1K Copy])" },
  { side="Iran", type="Facility", name="Tor-M1 Fordow", dbid=3785, lat=34.8800, lon=50.9800, db="SAM Plt (Dezful [Mod. 9K330 Tor-M1K Copy])" },
  { side="Iran", type="Facility", name="Tor-M1 Isfahan", dbid=3785, lat=32.5900, lon=51.8200, db="SAM Plt (Dezful [Mod. 9K330 Tor-M1K Copy])" },
  { side="Iran", type="Facility", name="Tor-M1 Bushehr NPP", dbid=3785, lat=28.8400, lon=50.8950, db="SAM Plt (Dezful [Mod. 9K330 Tor-M1K Copy])" },
  { side="Iran", type="Facility", name="Najm-802 Radar Bandar Abbas", dbid=3236, lat=27.2000, lon=56.3000, db="Radar (Najm-802 PESA)" },
  { side="Iran", type="Facility", name="Najm-802 Radar Bushehr", dbid=3236, lat=28.9700, lon=50.8600, db="Radar (Najm-802 PESA)" },
  { side="Iran", type="Facility", name="Ghadir OTH Radar Garmsar", dbid=2611, lat=35.2000, lon=52.2000, db="Radar (Ghadir OTH-B)" },
  { side="Iran", type="Facility", name="Rezonans Radar Tehran", dbid=3321, lat=35.8000, lon=51.5000, db="Radar (Rezonans-NE OTH)" },
  { side="Iran", type="Facility", name="Kharg Island Tanks North", dbid=76, lat=29.2500, lon=50.3150, db="Diesel (750k Liter Tank)" },
  { side="Iran", type="Facility", name="Kharg Island Tanks South", dbid=76, lat=29.2350, lon=50.3100, db="Diesel (750k Liter Tank)" },
  { side="Iran", type="Facility", name="Kharg Island Terminal", dbid=2980, lat=29.2300, lon=50.3250, db="Single-Unit Port" },
  { side="Iran", type="Facility", name="Abadan Refinery", dbid=149, lat=30.3450, lon=48.2820, db="Structure (Oil Refinery)" },
  { side="Iran", type="Facility", name="Bandar Abbas Refinery", dbid=149, lat=27.2000, lon=56.0800, db="Structure (Oil Refinery)" },
  { side="Iran", type="Facility", name="Isfahan Refinery", dbid=149, lat=32.7800, lon=51.5800, db="Structure (Oil Refinery)" },
  { side="Iran", type="Facility", name="South Pars Gas Complex", dbid=149, lat=27.5000, lon=52.5900, db="Structure (Oil Refinery)" },
  { side="Iran", type="Facility", name="Damavand Power Plant", dbid=598, lat=35.5300, lon=51.9000, db="Structure (Power Station - Gas)" },
  { side="Iran", type="Facility", name="Bandar Abbas Power Plant", dbid=598, lat=27.2200, lon=56.1500, db="Structure (Power Station - Gas)" },
  { side="Iran", type="Facility", name="Tehran Grid Node", dbid=164, lat=35.6600, lon=51.3000, db="Building (Electric Sub Station)" },
  { side="Iran", type="Facility", name="Bandar Abbas Naval Base", dbid=2980, lat=27.1450, lon=56.2000, db="Single-Unit Port" },
  { side="Iran", type="Facility", name="Bandar Abbas Sub Pens", dbid=109, lat=27.1560, lon=56.2060, db="Structure (Submarine Pens)" },
  { side="Iran", type="Ship", name="76 Jamaran", dbid=2550, lat=25.6000, lon=57.6000, db="76 Jamaran [Moudge Class]" },
  { side="Iran", type="Ship", name="78 Deylaman", dbid=4898, lat=26.4000, lon=55.6000, db="78 Deylaman [Moudge Class]" },
  { side="Iran", type="Ship", name="FS 313-01 Shahid Soleimani", dbid=4538, lat=26.7000, lon=55.2000, db="FS 313-01 Shahid Soleimani" },
  { side="Iran", type="Ship", name="C 110-4 Shahid Bagheri", dbid=4938, lat=26.2000, lon=56.1000, db="C 110-4 Shahid Bagheri" },
  { side="Iran", type="Ship", name="441 Makran", dbid=3769, lat=25.2000, lon=58.0000, db="441 Makran" },
  { side="Iran", type="Ship", name="IRGCN Peykaap III #1", dbid=2098, lat=26.7200, lon=55.9500, db="Peykaap III [Zolfaghar]" },
  { side="Iran", type="Ship", name="IRGCN Peykaap III #2", dbid=2098, lat=26.7500, lon=56.0500, db="Peykaap III [Zolfaghar]" },
  { side="Iran", type="Ship", name="IRGCN Peykaap III #3", dbid=2098, lat=26.7000, lon=56.1500, db="Peykaap III [Zolfaghar]" },
  { side="Iran", type="Ship", name="IRGCN Peykaap III #4", dbid=2098, lat=26.7800, lon=56.2500, db="Peykaap III [Zolfaghar]" },
  { side="Iran", type="Ship", name="IRGCN Peykaap III #5", dbid=2098, lat=26.6600, lon=56.3500, db="Peykaap III [Zolfaghar]" },
  { side="Iran", type="Ship", name="IRGCN Peykaap III #6", dbid=2098, lat=26.6000, lon=56.4200, db="Peykaap III [Zolfaghar]" },
  { side="Iran", type="Ship", name="IRGCN Peykaap III #7", dbid=2098, lat=26.5500, lon=56.3000, db="Peykaap III [Zolfaghar]" },
  { side="Iran", type="Ship", name="IRGCN Peykaap III #8", dbid=2098, lat=26.6200, lon=56.2000, db="Peykaap III [Zolfaghar]" },
  { side="Iran", type="Ship", name="IRGCN Heidar #1", dbid=4114, lat=26.4500, lon=56.0500, db="Heidar" },
  { side="Iran", type="Ship", name="IRGCN Heidar #2", dbid=4114, lat=26.4000, lon=56.1500, db="Heidar" },
  { side="Iran", type="Ship", name="IRGCN Heidar #3", dbid=4114, lat=26.3500, lon=56.2500, db="Heidar" },
  { side="Iran", type="Ship", name="IRGCN Heidar #4", dbid=4114, lat=26.5000, lon=56.3000, db="Heidar" },
  { side="Iran", type="Ship", name="IRGCN Heidar #5", dbid=4114, lat=26.3000, lon=56.3500, db="Heidar" },
  { side="Iran", type="Ship", name="IRGCN Heidar #6", dbid=4114, lat=26.4200, lon=56.4000, db="Heidar" },
  { side="Iran", type="Submarine", name="942 Ghadir #1", dbid=734, lat=26.3000, lon=56.7000, depth=40, db="942 Ghadir [IS-120]" },
  { side="Iran", type="Submarine", name="942 Ghadir #2", dbid=734, lat=25.9000, lon=57.1000, depth=40, db="942 Ghadir [IS-120]" },
  { side="Iran", type="Submarine", name="942 Ghadir #3", dbid=734, lat=25.2000, lon=58.3000, depth=40, db="942 Ghadir [IS-120]" },
  { side="Iran", type="Submarine", name="942 Ghadir #4", dbid=734, lat=26.5500, lon=55.4000, depth=40, db="942 Ghadir [IS-120]" },
  { side="Iran", type="Submarine", name="901 Taregh", dbid=313, lat=24.9000, lon=58.2000, depth=80, db="901 Taregh [PL-877EKM Kilo]" },
  { side="Israel", type="Facility", name="Nevatim AB", dbid=430, lat=31.2080, lon=35.0120, db="Single-Unit Airfield (2x 3201-4000m Runways)" },
  { side="Israel", type="Facility", name="Hatzerim AB", dbid=430, lat=31.2340, lon=34.6630, db="Single-Unit Airfield (2x 3201-4000m Runways)" },
  { side="Israel", type="Facility", name="Ramon AB", dbid=430, lat=30.7760, lon=34.6670, db="Single-Unit Airfield (2x 3201-4000m Runways)" },
  { side="Israel", type="Facility", name="Tel Nof AB", dbid=430, lat=31.8400, lon=34.8220, db="Single-Unit Airfield (2x 3201-4000m Runways)" },
  { side="Israel", type="Facility", name="Ramat David AB", dbid=430, lat=32.6650, lon=35.1800, db="Single-Unit Airfield (2x 3201-4000m Runways)" },
  { side="Israel", type="Aircraft", name="Nevatim F-35I CAP", dbid=4700, base="Nevatim AB", loadoutid=17766, n=4, db="F-35I Lightning II [Adir]" },
  { side="Israel", type="Aircraft", name="Nevatim F-35I STRIKE", dbid=4700, base="Nevatim AB", loadoutid=30279, n=4, db="F-35I Lightning II [Adir]" },
  { side="Israel", type="Aircraft", name="Nevatim G550 Oron", dbid=5625, base="Nevatim AB", loadoutid=8633, db="Gulfstream G550 AEW [Oron]" },
  { side="Israel", type="Aircraft", name="Hatzerim F-15I SDB", dbid=4776, base="Hatzerim AB", loadoutid=12313, n=4, db="F-15I Eagle [Raam]" },
  { side="Israel", type="Aircraft", name="Hatzerim F-15I GBU-28", dbid=4776, base="Hatzerim AB", loadoutid=18157, n=4, db="F-15I Eagle [Raam]" },
  { side="Israel", type="Aircraft", name="Ramon F-16I CAP", dbid=4895, base="Ramon AB", loadoutid=18124, n=4, db="F-16I Falcon [Sufa]" },
  { side="Israel", type="Aircraft", name="Hatzerim F-15I ENERGY", dbid=4776, base="Hatzerim AB", loadoutid=22038, n=4, db="F-15I Eagle [Raam]" },
  { side="Israel", type="Aircraft", name="Ramat David F-16I CAP", dbid=4895, base="Ramat David AB", loadoutid=18124, n=4, db="F-16I Falcon [Sufa]" },
  { side="Israel", type="Facility", name="Arrow 3 Palmachim", dbid=2624, lat=31.9000, lon=34.7700, db="SAM Bty (Arrow 3)" },
  { side="Israel", type="Facility", name="Arrow 3 Negev", dbid=2624, lat=31.2000, lon=34.9500, db="SAM Bty (Arrow 3)" },
  { side="Israel", type="Facility", name="David's Sling Center", dbid=3175, lat=32.0500, lon=34.8800, db="SAM Bty (David's Sling)" },
  { side="Israel", type="Facility", name="David's Sling North", dbid=3175, lat=32.7000, lon=35.1000, db="SAM Bty (David's Sling)" },
  { side="Israel", type="Facility", name="Iron Dome Tel Aviv North", dbid=2607, lat=32.1000, lon=34.8500, db="SAM Bty (Iron Dome)" },
  { side="Israel", type="Facility", name="Iron Dome Tel Aviv South", dbid=2607, lat=32.0200, lon=34.8000, db="SAM Bty (Iron Dome)" },
  { side="Israel", type="Facility", name="Iron Dome Haifa", dbid=2607, lat=32.7800, lon=35.0200, db="SAM Bty (Iron Dome)" },
  { side="Israel", type="Facility", name="Iron Dome Beersheba", dbid=2607, lat=31.2500, lon=34.8000, db="SAM Bty (Iron Dome)" },
  { side="Israel", type="Facility", name="Iron Dome Galilee", dbid=2607, lat=32.9500, lon=35.4000, db="SAM Bty (Iron Dome)" },
  { side="Israel", type="Facility", name="Patriot Israel Center", dbid=1609, lat=31.9500, lon=34.9000, db="SAM Bty (Patriot [PAC-2 GEM+])" },
  { side="Israel", type="Facility", name="Jericho 3 Plt Sdot Micha A", dbid=1554, lat=31.7150, lon=34.9130, db="SSM Plt (Jericho 3 TEL)" },
  { side="Israel", type="Facility", name="Jericho 3 Plt Sdot Micha B", dbid=1555, lat=31.7250, lon=34.9050, db="SSM Plt (Jericho 3 TEL)" },
  { side="Israel", type="Facility", name="Kirya IDF HQ Tel Aviv", dbid=4142, lat=32.0730, lon=34.7890, db="HQ" },
  { side="Israel", type="Facility", name="Tel Aviv Center", dbid=115, lat=32.0800, lon=34.7900, db="Building (Large)" },
  { side="Israel", type="Facility", name="Reading Power Station", dbid=598, lat=32.1000, lon=34.7950, db="Structure (Power Station - Gas)" },
  { side="Israel", type="Facility", name="Orot Rabin Power Station", dbid=3896, lat=32.4700, lon=34.8900, db="Structure (Power Station - Coal)" },
  { side="Israel", type="Facility", name="Haifa Bazan Refinery", dbid=149, lat=32.8000, lon=35.0500, db="Structure (Oil Refinery)" },
  { side="Israel", type="Facility", name="Northern Command HQ Safed", dbid=4142, lat=32.9650, lon=35.4950, db="HQ" },
  { side="Israel", type="Facility", name="Eilat Port", dbid=2980, lat=29.5450, lon=34.9550, db="Single-Unit Port" },
  { side="Israel", type="Facility", name="Sorek Desalination", dbid=17, lat=31.9400, lon=34.7200, db="Building (Pump House)" },
  { side="Israel", type="Facility", name="Jerusalem Government Quarter", dbid=2289, lat=31.7770, lon=35.2050, db="Building (Large Government Building)" },
  { side="GCC", type="Facility", name="King Abdulaziz AB", dbid=430, lat=26.2650, lon=50.1520, db="Single-Unit Airfield (2x 3201-4000m Runways)" },
  { side="GCC", type="Facility", name="Al Minhad AB", dbid=430, lat=25.0270, lon=55.3660, db="Single-Unit Airfield (2x 3201-4000m Runways)" },
  { side="GCC", type="Aircraft", name="RSAF F-15SA (crated)", dbid=2780, base="King Abdulaziz AB", loadoutid=4, n=6, db="F-15SA Eagle" },
  { side="GCC", type="Aircraft", name="RSAF Typhoon (crated)", dbid=3892, base="King Abdulaziz AB", loadoutid=4, n=4, db="EF2000 Typhoon" },
  { side="GCC", type="Aircraft", name="UAEAF F-16E (crated)", dbid=1071, base="Al Minhad AB", loadoutid=4, n=6, db="F-16E Blk 60 Desert Falcon" },
  { side="GCC", type="Facility", name="Patriot Riyadh", dbid=2508, lat=24.7500, lon=46.6000, db="SAM Bty (Patriot [PAC-2 GEM+, PAC-3 ERINT])" },
  { side="GCC", type="Facility", name="Patriot Dhahran", dbid=2508, lat=26.2800, lon=50.1300, db="SAM Bty (Patriot [PAC-2 GEM+, PAC-3 ERINT])" },
  { side="GCC", type="Facility", name="THAAD Riyadh", dbid=4466, lat=24.8500, lon=46.7500, db="SAM Bty (THAAD)" },
  { side="GCC", type="Facility", name="Patriot Abu Dhabi", dbid=2225, lat=24.4200, lon=54.4500, db="SAM Bty (Patriot [PAC-2 GEM+, PAC-3 ERINT])" },
  { side="GCC", type="Facility", name="THAAD UAE", dbid=2347, lat=24.3500, lon=54.6200, db="SAM Bty (THAAD)" },
  { side="GCC", type="Facility", name="Patriot Doha", dbid=3180, lat=25.3000, lon=51.4800, db="SAM Bty (Patriot [PAC-2 GEM+, PAC-3 ERINT])" },
  { side="GCC", type="Facility", name="THAAD Qatar", dbid=3181, lat=25.2200, lon=51.4000, db="SAM Bty (THAAD)" },
  { side="GCC", type="Facility", name="Patriot Kuwait City", dbid=3897, lat=29.3000, lon=47.9500, db="SAM Bty (Patriot [PAC-2 GEM+, PAC-3 ERINT/MSE])" },
  { side="GCC", type="Facility", name="Abqaiq Processing Plant", dbid=149, lat=25.9370, lon=49.6780, db="Structure (Oil Refinery)" },
  { side="GCC", type="Facility", name="Abqaiq Tank Farm", dbid=76, lat=25.9450, lon=49.6650, db="Diesel (750k Liter Tank)" },
  { side="GCC", type="Facility", name="Ras Tanura Refinery", dbid=149, lat=26.6400, lon=50.1500, db="Structure (Oil Refinery)" },
  { side="GCC", type="Facility", name="Ras Tanura Terminal", dbid=76, lat=26.6800, lon=50.1400, db="Diesel (750k Liter Tank)" },
  { side="GCC", type="Facility", name="Juaymah Terminal", dbid=76, lat=26.8400, lon=49.9300, db="Diesel (750k Liter Tank)" },
  { side="GCC", type="Facility", name="East-West Pipeline PS-1", dbid=17, lat=25.9000, lon=49.5000, db="Building (Pump House)" },
  { side="GCC", type="Facility", name="East-West Pipeline PS-3", dbid=17, lat=24.9800, lon=47.6200, db="Building (Pump House)" },
  { side="GCC", type="Facility", name="Khurais Field", dbid=702, lat=25.0700, lon=48.2000, db="Structure (Oil Well)" },
  { side="GCC", type="Facility", name="Shaybah Field", dbid=702, lat=22.5100, lon=53.9700, db="Structure (Oil Well)" },
  { side="GCC", type="Facility", name="Ruwais Refinery", dbid=149, lat=24.1000, lon=52.7300, db="Structure (Oil Refinery)" },
  { side="GCC", type="Facility", name="Fujairah Terminal", dbid=76, lat=25.1700, lon=56.3300, db="Diesel (750k Liter Tank)" },
  { side="GCC", type="Facility", name="Mina al-Ahmadi Refinery", dbid=149, lat=29.0700, lon=48.1400, db="Structure (Oil Refinery)" },
  { side="GCC", type="Facility", name="Sitra Refinery", dbid=149, lat=26.1500, lon=50.6100, db="Structure (Oil Refinery)" },
  { side="GCC", type="Facility", name="Ras Laffan LNG", dbid=149, lat=25.9100, lon=51.5500, db="Structure (Oil Refinery)" },
  { side="GCC", type="Facility", name="Ras Al-Khair Power and Desal", dbid=598, lat=27.4800, lon=49.2400, db="Structure (Power Station - Gas)" },
  { side="GCC", type="Facility", name="Ras Al-Khair Desal Intake", dbid=17, lat=27.4720, lon=49.2480, db="Building (Pump House)" },
  { side="GCC", type="Facility", name="Jubail Power and Desal", dbid=598, lat=27.0300, lon=49.5900, db="Structure (Power Station - Gas)" },
  { side="GCC", type="Facility", name="Jubail Desal Intake", dbid=17, lat=27.0220, lon=49.5980, db="Building (Pump House)" },
  { side="GCC", type="Facility", name="Jebel Ali Power and Desal", dbid=598, lat=24.9900, lon=55.0800, db="Structure (Power Station - Gas)" },
  { side="GCC", type="Facility", name="Jebel Ali Desal Intake", dbid=17, lat=24.9820, lon=55.0880, db="Building (Pump House)" },
  { side="GCC", type="Facility", name="Taweelah Power and Desal", dbid=598, lat=24.7800, lon=54.7000, db="Structure (Power Station - Gas)" },
  { side="GCC", type="Facility", name="Taweelah Desal Intake", dbid=17, lat=24.7720, lon=54.7080, db="Building (Pump House)" },
  { side="GCC", type="Facility", name="Ras Abu Fontas Power and Desal", dbid=598, lat=25.2000, lon=51.6000, db="Structure (Power Station - Gas)" },
  { side="GCC", type="Facility", name="Ras Abu Fontas Desal Intake", dbid=17, lat=25.1920, lon=51.6080, db="Building (Pump House)" },
  { side="GCC", type="Facility", name="Az-Zour Power and Desal", dbid=598, lat=28.7200, lon=48.3600, db="Structure (Power Station - Gas)" },
  { side="GCC", type="Facility", name="Az-Zour Desal Intake", dbid=17, lat=28.7120, lon=48.3680, db="Building (Pump House)" },
  { side="GCC", type="Facility", name="Al Hidd Power and Desal", dbid=598, lat=26.2050, lon=50.6550, db="Structure (Power Station - Gas)" },
  { side="GCC", type="Facility", name="Al Hidd Desal Intake", dbid=17, lat=26.1970, lon=50.6630, db="Building (Pump House)" },
  { side="GCC", type="Facility", name="Riyadh PP9 Power Plant", dbid=598, lat=24.6000, lon=46.8500, db="Structure (Power Station - Gas)" },
  { side="GCC", type="Facility", name="Riyadh Grid Node North", dbid=164, lat=24.7700, lon=46.7400, db="Building (Electric Sub Station)" },
  { side="GCC", type="Facility", name="Riyadh Grid Node South", dbid=164, lat=24.7100, lon=46.6700, db="Building (Electric Sub Station)" },
  { side="GCC", type="Facility", name="Dubai Grid Node", dbid=164, lat=25.2000, lon=55.2700, db="Building (Electric Sub Station)" },
  { side="GCC", type="Facility", name="Abu Dhabi Grid Node", dbid=164, lat=24.4500, lon=54.4000, db="Building (Electric Sub Station)" },
  { side="GCC", type="Facility", name="Kuwait Grid Node", dbid=164, lat=29.3200, lon=47.9800, db="Building (Electric Sub Station)" },
  { side="GCC", type="Facility", name="Doha Grid Node", dbid=164, lat=25.2900, lon=51.5100, db="Building (Electric Sub Station)" },
  { side="GCC", type="Facility", name="Shoaiba Power and Desal", dbid=598, lat=20.6800, lon=39.5600, db="Structure (Power Station - Gas)" },
  { side="GCC", type="Facility", name="Shoaiba Desal Intake", dbid=17, lat=20.6700, lon=39.5500, db="Building (Pump House)" },
  { side="GCC", type="Facility", name="Jizan Refinery", dbid=149, lat=16.6600, lon=42.6500, db="Structure (Oil Refinery)" },
  { side="GCC", type="Facility", name="Jeddah North Bulk Plant", dbid=76, lat=21.4970, lon=39.2300, db="Diesel (750k Liter Tank)" },
  { side="GCC", type="Facility", name="Jeddah Grid Node", dbid=164, lat=21.5400, lon=39.2000, db="Building (Electric Sub Station)" },
  { side="Ansar Allah", type="Facility", name="Toofan Bn Dhamar", dbid=4663, lat=14.5500, lon=44.4000, db="SSM Bn (Toofan)" },
  { side="Ansar Allah", type="Facility", name="Wa'id-2 Bty Sanaa", dbid=4608, lat=15.3000, lon=44.1500, db="SSM Bty (Wa'id 2 [Shahed-136 Copy])" },
  { side="Ansar Allah", type="Facility", name="Hatem-2 Bn Hodeidah", dbid=4661, lat=14.8500, lon=43.1500, db="SSM Bn (Hatem-2 ASBM)" },
  { side="Ansar Allah", type="Facility", name="Burkan-3 Bn Saada", dbid=4659, lat=16.9500, lon=43.7500, db="SSM Bn (Burkan-3)" },
  { side="Ansar Allah", type="Facility", name="Burkan-3 Bn Sanaa", dbid=4659, lat=15.4000, lon=44.2500, db="SSM Bn (Burkan-3)" },
  { side="Ansar Allah", type="Facility", name="Quds-4 Bty Hajjah", dbid=4665, lat=15.7000, lon=43.6000, db="SSM Bty (Quds-4)" },
  { side="Ansar Allah", type="Facility", name="Wa'id-2 Bty Saada", dbid=4608, lat=16.9000, lon=43.8500, db="SSM Bty (Wa'id 2 [Shahed-136 Copy])" },
  { side="Hezbollah", type="Facility", name="M-600 Bn Bekaa North", dbid=2345, lat=34.0500, lon=36.2500, db="SSM Bn (M-600 Tashreen [Fateh 110/2 A-110A] TEL x 6)" },
  { side="Hezbollah", type="Facility", name="M-600 Bn Bekaa South", dbid=2345, lat=33.8500, lon=36.0000, db="SSM Bn (M-600 Tashreen [Fateh 110/2 A-110A] TEL x 6)" },
  { side="Hezbollah", type="Facility", name="Zelzal-2 Bn Hermel", dbid=4581, lat=34.3500, lon=36.4000, db="SSM Bn (Zelzal-2 [Mushak-200] TEL)" },
  { side="Hezbollah", type="Facility", name="Fajr-5 Bty Nabatieh", dbid=3792, lat=33.3800, lon=35.5000, db="Arty Bty (Fajr-5 MLRS x 6)" },
  { side="Hezbollah", type="Facility", name="Fajr-5 Bty Tyre", dbid=3792, lat=33.2500, lon=35.3000, db="Arty Bty (Fajr-5 MLRS x 6)" },
  { side="Hezbollah", type="Facility", name="Burkan-1 Bn Bint Jbeil", dbid=4657, lat=33.1200, lon=35.4300, db="SSM Bn (Burkan-1)" },
  { side="Hezbollah", type="Facility", name="Wa'id-1 Bty Baalbek", dbid=4607, lat=34.0000, lon=36.2000, db="SSM Bty (Wa'id 1 [Shahed-131 Copy])" },
  { side="Iraqi Militias", type="Facility", name="Wa'id-2 Bty Jurf al-Sakhar", dbid=4608, lat=32.8700, lon=44.1200, db="SSM Bty (Wa'id 2 [Shahed-136 Copy])" },
  { side="Iraqi Militias", type="Facility", name="Wa'id-2 Bty Al-Qaim", dbid=4608, lat=34.3700, lon=41.1000, db="SSM Bty (Wa'id 2 [Shahed-136 Copy])" },
  { side="Iraqi Militias", type="Facility", name="Wa'id-1 Bty Diyala", dbid=4607, lat=33.7500, lon=45.0000, db="SSM Bty (Wa'id 1 [Shahed-131 Copy])" },
  { side="Iraqi Militias", type="Facility", name="Burkan-1 Bn Basra", dbid=4657, lat=30.6000, lon=47.6500, db="SSM Bn (Burkan-1)" },
}

local LISTS = {}
LISTS.iran_launchers = { "Kheibar Shekan Bn Kermanshah", "Kheibar Shekan Bn Tabriz", "Kheibar Shekan Bn Khorramabad", "Kheibar Shekan Bn Isfahan", "Emad-3 Bn Khorramabad", "Emad-3 Bn Shiraz", "Haj Qasem Bn Kermanshah", "Haj Qasem Bn Hamadan", "Fattah-1 Bn Tabriz", "Fattah-1 Bn Isfahan", "Dezful Bn Dezful", "Dezful Bn Ahvaz", "Hoveyzeh Bn Ahvaz", "Hoveyzeh Bn Bushehr", "Shahed-136 Bty Bandar Abbas", "Shahed-136 Bty Jask", "Shahed-136 Bty Bushehr", "Shahed-136 Bty Ahvaz", "Shahed-136 Bty Shiraz", "Shahed-136 Bty Kermanshah", "Shahed-238 Bty Isfahan", "Shahed-238 Bty Kerman", "Zolfaghar Bn Bushehr", "Zolfaghar Bn Ahvaz", "Shahed-131 Bty Chabahar", "Shahed-131 Bty Bushehr", "Kermanshah Missile City", "Khorramabad Missile City", "Ghadr-F Bn Shiraz", "Ghadr-F Bn Kerman", "Paveh Bty Bandar Abbas", "Paveh Bty Bushehr", "Shahed-136 Bty Lar", "Shahed-136 Bty Bandar Lengeh", "Khalij Fars Bn Bandar Abbas", "Khalij Fars Bn Jask", "Khalij Fars Bn Chabahar", "Zolfaghar Basir Bn Minab", "Zolfaghar Basir Bn Kerman", "Hormuz-2 Bn Bandar Abbas", "Abu Mahdi Bn Jask", "Abu Mahdi Bn Bushehr", "Ghader Bn Qeshm", "Ghader Bn Sirik", "Ghader Bn Bandar Lengeh", "Khorramshahr-2 Bn Kermanshah", "Khorramshahr-2 Bn Semnan", "Fattah-2 Bn Kermanshah", "Fattah-2 Bn Tabriz", "Ghadr-F Bn Kermanshah", "Hoveyzeh Bn Kermanshah" }
LISTS.us_ad = { "Patriot Al Udeid", "Patriot Al Dhafra", "Patriot Prince Sultan", "Patriot Ali Al Salem", "Patriot Camp Arifjan", "Patriot Muwaffaq Salti", "Patriot NSA Bahrain", "THAAD Prince Sultan", "THAAD Nevatim (US Army)" }
LISTS.il_ad_low = { "Arrow 3 Palmachim", "Arrow 3 Negev", "David's Sling Center", "David's Sling North" }
LISTS.known_fixed = { "Al Udeid AB", "Al Dhafra AB", "Prince Sultan AB", "Ali Al Salem AB", "Ahmed Al Jaber AB", "Muwaffaq Salti AB", "Diego Garcia", "CENTCOM Forward HQ", "NSA Bahrain 5th Fleet HQ", "NSA Bahrain Port", "Camp Arifjan HQ", "Camp Buehring", "Patriot Al Udeid", "Patriot Al Dhafra", "Patriot Prince Sultan", "Patriot Ali Al Salem", "Patriot Camp Arifjan", "Patriot Muwaffaq Salti", "Patriot NSA Bahrain", "THAAD Prince Sultan", "THAAD Nevatim (US Army)", "Isfahan 8th TFB", "Hamadan 3rd TFB", "Tabriz 2nd TFB", "Bushehr 6th TFB", "Bandar Abbas 9th TFB", "Shiraz 7th TFB", "Dezful 4th TFB", "Pickaxe Mountain Portal North", "Pickaxe Mountain Portal South", "Natanz FEP", "Fordow FFEP", "Isfahan UCF", "Bushehr NPP", "IRGC HQ Tehran", "Khatam al-Anbiya Central HQ", "IRGC Aerospace Force HQ", "Tehran Government District", "Tehran Center", "Kermanshah Missile City", "Khorramabad Missile City", "Missile Storage Kermanshah", "Missile Storage Khorramabad", "Missile Storage Shiraz", "Najm-802 Radar Bandar Abbas", "Najm-802 Radar Bushehr", "Ghadir OTH Radar Garmsar", "Rezonans Radar Tehran", "Kharg Island Tanks North", "Kharg Island Tanks South", "Kharg Island Terminal", "Abadan Refinery", "Bandar Abbas Refinery", "Isfahan Refinery", "South Pars Gas Complex", "Damavand Power Plant", "Bandar Abbas Power Plant", "Tehran Grid Node", "Bandar Abbas Naval Base", "Bandar Abbas Sub Pens", "Nevatim AB", "Hatzerim AB", "Ramon AB", "Tel Nof AB", "Ramat David AB", "Arrow 3 Palmachim", "Arrow 3 Negev", "David's Sling Center", "David's Sling North", "Iron Dome Tel Aviv North", "Iron Dome Tel Aviv South", "Iron Dome Haifa", "Iron Dome Beersheba", "Iron Dome Galilee", "Patriot Israel Center", "Kirya IDF HQ Tel Aviv", "Tel Aviv Center", "Reading Power Station", "Orot Rabin Power Station", "Haifa Bazan Refinery", "Northern Command HQ Safed", "Eilat Port", "Sorek Desalination", "Jerusalem Government Quarter", "King Abdulaziz AB", "Al Minhad AB", "Patriot Riyadh", "Patriot Dhahran", "THAAD Riyadh", "Patriot Abu Dhabi", "THAAD UAE", "Patriot Doha", "THAAD Qatar", "Patriot Kuwait City", "Abqaiq Processing Plant", "Abqaiq Tank Farm", "Ras Tanura Refinery", "Ras Tanura Terminal", "Juaymah Terminal", "East-West Pipeline PS-1", "East-West Pipeline PS-3", "Khurais Field", "Shaybah Field", "Ruwais Refinery", "Fujairah Terminal", "Mina al-Ahmadi Refinery", "Sitra Refinery", "Ras Laffan LNG", "Ras Al-Khair Power and Desal", "Ras Al-Khair Desal Intake", "Jubail Power and Desal", "Jubail Desal Intake", "Jebel Ali Power and Desal", "Jebel Ali Desal Intake", "Taweelah Power and Desal", "Taweelah Desal Intake", "Ras Abu Fontas Power and Desal", "Ras Abu Fontas Desal Intake", "Az-Zour Power and Desal", "Az-Zour Desal Intake", "Al Hidd Power and Desal", "Al Hidd Desal Intake", "Riyadh PP9 Power Plant", "Riyadh Grid Node North", "Riyadh Grid Node South", "Dubai Grid Node", "Abu Dhabi Grid Node", "Kuwait Grid Node", "Doha Grid Node", "Shoaiba Power and Desal", "Shoaiba Desal Intake", "Jizan Refinery", "Jeddah North Bulk Plant", "Jeddah Grid Node", "M-600 Bn Bekaa North", "M-600 Bn Bekaa South", "Zelzal-2 Bn Hermel", "Fajr-5 Bty Nabatieh", "Fajr-5 Bty Tyre", "Burkan-1 Bn Bint Jbeil", "Wa'id-1 Bty Baalbek", "Wa'id-2 Bty Jurf al-Sakhar", "Wa'id-2 Bty Al-Qaim", "Wa'id-1 Bty Diyala", "Burkan-1 Bn Basra", "Bavar-373 Tehran", "Bavar-373 Isfahan", "Bavar-373 Bushehr", "S-300PMU2 Natanz", "S-300PMU2 Fordow", "Khordad-15 Bandar Abbas", "Khordad-15 Ahvaz", "Khordad-15 Kermanshah", "Khordad-3 Bn Tabriz", "Khordad-3 Bn Shiraz", "Kheibar Shekan Bn Kermanshah", "Kheibar Shekan Bn Tabriz", "Emad-3 Bn Khorramabad", "Fattah-1 Bn Tabriz" }

local created, kept, failed, moved = 0, 0, 0, 0
local fails = {}
local function exists(side, name)
  return g(function() return ScenEdit_GetUnit({ side = side, unitname = name }) end) ~= nil
end
local RINGS = { 0.01, 0.02, 0.04, 0.07 }
local DIRS = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 }, { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } }
local function try_add(t)
  return g(function() return ScenEdit_AddUnit(t) end)
end
local function add(row, name, idx)
  if exists(row.side, name) then kept = kept + 1 return end
  local t = { type = row.type, unitname = name, side = row.side, dbid = row.dbid }
  if row.loadoutid then t.loadoutid = row.loadoutid end
  if row.depth then t.depth = row.depth end
  if row.base then
    t.base = row.base
    local u = try_add(t)
    if u ~= nil then created = created + 1 return end
  else
    local la, lo = row.lat, row.lon
    if idx and idx > 1 then la = la + 0.004 * (idx - 1) lo = lo + 0.004 * (idx - 1) end
    t.latitude, t.longitude = la, lo
    local u = try_add(t)
    if u ~= nil then created = created + 1 return end
    local firstmsg = S(_errmsg_)
    for _, r in ipairs(RINGS) do
      for _, d in ipairs(DIRS) do
        t.latitude, t.longitude = la + d[1] * r, lo + d[2] * r
        u = try_add(t)
        if u ~= nil then
          created = created + 1 moved = moved + 1
          print(string.format("  MOVED %-34s %+.3f %+.3f deg (first try: %s)", name, d[1] * r, d[2] * r, firstmsg))
          return
        end
      end
    end
  end
  failed = failed + 1
  fails[#fails + 1] = string.format("%s | %s | %s | dbid %d | %s", row.side, row.type, name, row.dbid, S(_errmsg_))
end

for pass = 1, 2 do
  for _, row in ipairs(OOB) do
    local hosted = (row.base ~= nil)
    if (pass == 1 and not hosted) or (pass == 2 and hosted) then
      local n = row.n or 1
      if n == 1 then add(row, row.name, nil)
      else for i = 1, n do add(row, row.name .. " #" .. i, i) end end
    end
  end
end
print(string.format("created=%d  kept=%d  moved=%d  FAILED=%d", created, kept, moved, failed))
for _, f in ipairs(fails) do print("  FAILED " .. f) end

-- ---- conditions ---------------------------------------------------
local function setu(side, name, t)
  t.side = side t.unitname = name
  return g(function() return ScenEdit_SetUnit(t) end) ~= nil
end
local function readu(side, name)
  return g(function() return ScenEdit_GetUnit({ side = side, unitname = name }) end)
end
local function empty_mags(side, name)
  local u = readu(side, name)
  if u == nil then return "missing" end
  local ok = pcall(ScenEdit_ClearAllMagazines, { side = side, unitname = name })
  if not ok then ok = pcall(ScenEdit_ClearAllMagazines, { guid = u.guid }) end
  return ok and "cleared" or "NOT CLEARED"
end

print("US air defence: magazines emptied, crews Novice")
for _, nm in ipairs(LISTS.us_ad) do
  local m = empty_mags("United States", nm)
  setu("United States", nm, { proficiency = "Novice" })
  local u = readu("United States", nm)
  print(string.format("  %-28s mags=%-11s proficiency=%s", nm, m, S(u and u.proficiency)))
end
print("Israeli upper-tier defence: magazines emptied")
for _, nm in ipairs(LISTS.il_ad_low) do print(string.format("  %-28s mags=%s", nm, empty_mags("Israel", nm))) end

print("pre-war damage (the bases are already battered)")
for _, d in ipairs({ { "Al Udeid AB", 20 }, { "Ali Al Salem AB", 25 }, { "NSA Bahrain 5th Fleet HQ", 40 },
                     { "Muwaffaq Salti AB", 15 } }) do
  local ok = pcall(ScenEdit_SetUnitDamage, { side = "United States", unitname = d[1], dp = d[2] })
  print(string.format("  %-28s dp=%d -> %s", d[1], d[2], tostring(ok)))
end

local seen = 0
local SIDE_OF = {}
for _, row in ipairs(OOB) do if (row.n or 1) == 1 then SIDE_OF[row.name] = row.side end end
for _, nm in ipairs(LISTS.known_fixed) do
  local sd = SIDE_OF[nm]
  if sd and setu(sd, nm, { autodetectable = true }) then seen = seen + 1 end
end
print("fixed sites set auto-detectable: " .. seen .. " / " .. #LISTS.known_fixed)

-- ---- tally against the spec ----------------------------------------
local expect, have = {}, {}
for _, row in ipairs(OOB) do expect[row.side] = (expect[row.side] or 0) + (row.n or 1) end
for side, n in pairs(expect) do
  local sw = g(function() return VP_GetSide({ side = side }) end)
  local c = 0
  if sw and type(sw.units) == "table" then for _ in pairs(sw.units) do c = c + 1 end end
  have[side] = c
  print(string.format("  %-15s expected %3d  present %3d %s", side, n, c, (c < n) and ("<< SHORT BY " .. (n - c)) or ""))
end
print("RAG_NOTE: EDS 02 placement retries rejected facilities/ships on 0.01-0.07 deg rings and prints each move")
print("=== 02 DONE. Next: 03 ===")

end

-- >>>>>>>>>>>>>>>>>>>> EDS_03_missions.lua >>>>>>>>>>>>>>>>>>>>
do
-- ============================================================
-- ELECTION DAY SURPRISE  --  03 missions
-- Every mission is created INACTIVE with mission-level doctrine at HOLD
-- (mission doctrine overrides side doctrine: RAG rule 1). Units and
-- targets are assigned here at build (RAG rule 7); the ladder decisions
-- in 04 only switch missions on, release weapons and add or drop targets.
-- Each mission is read back: active flag, unit count, target count.
-- ============================================================
local g = function(f) local o, r = pcall(f) if o then return r end return nil end
local S = function(v) if v == nil then return "-" end return tostring(v) end
local C = function(t) local n = 0 if type(t) == "table" then for _ in pairs(t) do n = n + 1 end end return n end
local E = function(tag)
  print("CMO_ERROR|FUNCTION=" .. S(_errfnc_) .. "|NUMBER=" .. S(_errnum_)
     .. "|MESSAGE=" .. S(_errmsg_) .. "|AT=" .. tag)
end
print("=== EDS 03 MISSIONS ===")

local GROUP = {
  ["US_TANKER"] = { "Al Udeid KC-135R #1", "Al Udeid KC-135R #2", "Al Udeid KC-135R #3", "Al Udeid KC-135R #4", "Al Udeid KC-135R #5", "Al Udeid KC-135R #6", "Al Dhafra KC-46A #1", "Al Dhafra KC-46A #2", "Al Dhafra KC-46A #3", "Al Dhafra KC-46A #4", "Prince Sultan KC-135R #1", "Prince Sultan KC-135R #2", "Prince Sultan KC-135R #3", "Prince Sultan KC-135R #4", "Diego Garcia KC-135R #1", "Diego Garcia KC-135R #2", "Diego Garcia KC-135R #3", "Diego Garcia KC-135R #4" },
  ["US_AEW"] = { "Al Udeid E-3G #1", "Al Udeid E-3G #2", "CVW-5 E-2D #1", "CVW-5 E-2D #2", "CVW-7 E-2D #1", "CVW-7 E-2D #2", "CVW-9 E-2D #1", "CVW-9 E-2D #2" },
  ["US_CAP_LAND"] = { "Al Dhafra F-22A #7", "Al Dhafra F-22A #8", "Al Dhafra F-35A CAP #1", "Al Dhafra F-35A CAP #2", "Al Dhafra F-35A CAP #3", "Al Dhafra F-35A CAP #4", "Al Dhafra F-35A CAP #5", "Al Dhafra F-35A CAP #6", "Prince Sultan F-16CM CAP #1", "Prince Sultan F-16CM CAP #2", "Prince Sultan F-16CM CAP #3", "Prince Sultan F-16CM CAP #4", "Prince Sultan F-16CM CAP #5", "Prince Sultan F-16CM CAP #6" },
  ["R1_DEAD"] = { "Al Dhafra F-35A STRIKE #1", "Al Dhafra F-35A STRIKE #2", "Al Dhafra F-35A STRIKE #3", "Al Dhafra F-35A STRIKE #4", "Al Dhafra F-35A STRIKE #5", "Al Dhafra F-35A STRIKE #6", "Al Udeid F-16CM SEAD #1", "Al Udeid F-16CM SEAD #2", "Al Udeid F-16CM SEAD #3", "Al Udeid F-16CM SEAD #4", "Al Udeid F-16CM SEAD #5", "Al Udeid F-16CM SEAD #6", "CVW-5 F/A-18E SEAD #1", "CVW-5 F/A-18E SEAD #2", "CVW-5 VFA-147 F-35C STRIKE #1", "CVW-5 VFA-147 F-35C STRIKE #2", "CVW-5 EA-18G AARGM #1", "CVW-5 EA-18G AARGM #2", "CVW-5 EA-18G ECM", "CVW-7 F/A-18E SEAD #1", "CVW-7 F/A-18E SEAD #2", "CVW-7 EA-18G AARGM #1", "CVW-7 EA-18G AARGM #2", "CVW-7 EA-18G ECM", "CVW-9 F/A-18E SEAD #1", "CVW-9 F/A-18E SEAD #2", "CVW-9 VFA-97 F-35C STRIKE #1", "CVW-9 VFA-97 F-35C STRIKE #2", "CVW-9 EA-18G AARGM #1", "CVW-9 EA-18G AARGM #2", "CVW-9 EA-18G ECM" },
  ["R1_DEEP"] = { "Muwaffaq Salti F-15E JASSM #1", "Muwaffaq Salti F-15E JASSM #2", "Muwaffaq Salti F-15E JASSM #3", "Muwaffaq Salti F-15E JASSM #4", "Muwaffaq Salti F-15E JASSM #5", "Muwaffaq Salti F-15E JASSM #6", "Muwaffaq Salti F-15E JASSM #7", "Muwaffaq Salti F-15E JASSM #8", "Diego Garcia B-2A JASSM #1", "Diego Garcia B-2A JASSM #2" },
  ["R3_ENERGY"] = { "Prince Sultan F-15E GBU-28 #1", "Prince Sultan F-15E GBU-28 #2", "Prince Sultan F-15E GBU-28 #3", "Prince Sultan F-15E GBU-28 #4", "CVW-5 F/A-18F JSOW #1", "CVW-5 F/A-18F JSOW #2", "CVW-5 F/A-18F JSOW #3", "CVW-5 F/A-18F JSOW #4", "CVW-7 F/A-18F JSOW #1", "CVW-7 F/A-18F JSOW #2", "CVW-7 F/A-18F JSOW #3", "CVW-7 F/A-18F JSOW #4", "CVW-9 F/A-18F JSOW #1", "CVW-9 F/A-18F JSOW #2", "CVW-9 F/A-18F JSOW #3", "CVW-9 F/A-18F JSOW #4" },
  ["R7_NUC"] = { "Muwaffaq Salti F-15E NUC #1", "Muwaffaq Salti F-15E NUC #2" },
  ["R1_MOP"] = { "Diego Garcia B-2A MOP #1", "Diego Garcia B-2A MOP #2", "Diego Garcia B-2A MOP #3", "Diego Garcia B-2A MOP #4" },
  ["R1_TLAM"] = { "CG-62 Robert Smalls", "DDG-119 Delbert D. Black", "DDG-116 Thomas Hudner", "DDG-113 John Finn", "DDG-87 Mason", "DDG-88 Preble", "SSN-784 North Dakota", "SSN-774 Virginia" },
  ["CSG_GW_CAP"] = { "CVW-5 F/A-18E CAP #1", "CVW-5 F/A-18E CAP #2", "CVW-5 F/A-18E CAP #3", "CVW-5 F/A-18E CAP #4", "CVW-5 VFA-147 F-35C CAP #1", "CVW-5 VFA-147 F-35C CAP #2" },
  ["R1_NAVAL"] = { "CVW-5 F/A-18E ASuW #1", "CVW-5 F/A-18E ASuW #2", "CVW-7 F/A-18E ASuW #1", "CVW-7 F/A-18E ASuW #2", "CVW-9 F/A-18E ASuW #1", "CVW-9 F/A-18E ASuW #2" },
  ["US_ASW"] = { "CVW-5 MH-60R #1", "CVW-5 MH-60R #2", "CVW-7 MH-60R #1", "CVW-7 MH-60R #2", "CVW-9 MH-60R #1", "CVW-9 MH-60R #2" },
  ["CSG_BUSH_CAP"] = { "CVW-7 F/A-18E CAP #1", "CVW-7 F/A-18E CAP #2", "CVW-7 F/A-18E CAP #3", "CVW-7 F/A-18E CAP #4", "CVW-7 F/A-18E CAP #5", "CVW-7 F/A-18E CAP #6" },
  ["R3_TLAM"] = { "DDG-125 Jack H. Lucas", "DDG-85 McCampbell", "DDG-91 Pinckney" },
  ["CSG_TR_CAP"] = { "CVW-9 F/A-18E CAP #1", "CVW-9 F/A-18E CAP #2", "CVW-9 F/A-18E CAP #3", "CVW-9 F/A-18E CAP #4", "CVW-9 VFA-97 F-35C CAP #1", "CVW-9 VFA-97 F-35C CAP #2" },
  ["ARG_CAP"] = { "31st MEU F-35B CAP #1", "31st MEU F-35B CAP #2", "31st MEU F-35B CAP #3", "31st MEU F-35B CAP #4", "11th MEU F-35B CAP #1", "11th MEU F-35B CAP #2", "13th MEU F-35B CAP #1", "13th MEU F-35B CAP #2" },
  ["R1_COASTAL"] = { "31st MEU F-35B STRIKE #1", "31st MEU F-35B STRIKE #2", "31st MEU F-35B STRIKE #3", "31st MEU F-35B STRIKE #4", "11th MEU F-35B STRIKE #1", "11th MEU F-35B STRIKE #2", "11th MEU F-35B STRIKE #3", "11th MEU F-35B STRIKE #4", "13th MEU F-35B STRIKE #1", "13th MEU F-35B STRIKE #2", "13th MEU F-35B STRIKE #3", "13th MEU F-35B STRIKE #4" },
  ["IR_CAP"] = { "Isfahan F-14AM #1", "Isfahan F-14AM #2", "Isfahan F-14AM #3", "Isfahan F-14AM #4", "Isfahan F-14AM #5", "Isfahan F-14AM #6", "Isfahan F-14AM #7", "Isfahan F-14AM #8", "Tabriz MiG-29A #1", "Tabriz MiG-29A #2", "Tabriz MiG-29A #3", "Tabriz MiG-29A #4", "Tabriz MiG-29A #5", "Tabriz MiG-29A #6" },
  ["R6_FLEET"] = { "Bandar Abbas Su-24MK #1", "Bandar Abbas Su-24MK #2", "Bandar Abbas Su-24MK #3", "Bandar Abbas Su-24MK #4", "Bandar Abbas Su-24MK #5", "Bandar Abbas Su-24MK #6", "Khalij Fars Bn Bandar Abbas", "Khalij Fars Bn Jask", "Khalij Fars Bn Chabahar", "Zolfaghar Basir Bn Minab", "Zolfaghar Basir Bn Kerman", "Hormuz-2 Bn Bandar Abbas", "Abu Mahdi Bn Jask", "Abu Mahdi Bn Bushehr", "Ghader Bn Qeshm", "Ghader Bn Sirik", "Ghader Bn Bandar Lengeh" },
  ["R2_MASS"] = { "Bushehr F-4E #1", "Bushehr F-4E #2", "Bushehr F-4E #3", "Bushehr F-4E #4", "Bushehr F-4E #5", "Bushehr F-4E #6", "Kheibar Shekan Bn Kermanshah", "Kheibar Shekan Bn Tabriz", "Kheibar Shekan Bn Khorramabad", "Kheibar Shekan Bn Isfahan", "Emad-3 Bn Khorramabad", "Emad-3 Bn Shiraz", "Haj Qasem Bn Kermanshah", "Haj Qasem Bn Hamadan", "Fattah-1 Bn Tabriz", "Fattah-1 Bn Isfahan", "Dezful Bn Dezful", "Dezful Bn Ahvaz", "Hoveyzeh Bn Ahvaz", "Hoveyzeh Bn Bushehr", "Shahed-136 Bty Bandar Abbas", "Shahed-136 Bty Jask", "Shahed-136 Bty Bushehr", "Shahed-136 Bty Ahvaz", "Shahed-136 Bty Shiraz", "Shahed-136 Bty Kermanshah", "Shahed-238 Bty Isfahan", "Shahed-238 Bty Kerman" },
  ["R2_LIMITED"] = { "Zolfaghar Bn Bushehr", "Zolfaghar Bn Ahvaz", "Shahed-131 Bty Chabahar", "Shahed-131 Bty Bushehr" },
  ["R4_GCC"] = { "Kermanshah Missile City", "Khorramabad Missile City", "Ghadr-F Bn Shiraz", "Ghadr-F Bn Kerman", "Paveh Bty Bandar Abbas", "Paveh Bty Bushehr", "Shahed-136 Bty Lar", "Shahed-136 Bty Bandar Lengeh" },
  ["R8_ISRAEL"] = { "Khorramshahr-2 Bn Kermanshah", "Khorramshahr-2 Bn Semnan", "Fattah-2 Bn Kermanshah", "Fattah-2 Bn Tabriz", "Ghadr-F Bn Kermanshah", "Hoveyzeh Bn Kermanshah" },
  ["R6_NAVY"] = { "76 Jamaran", "78 Deylaman", "FS 313-01 Shahid Soleimani", "C 110-4 Shahid Bagheri", "441 Makran", "IRGCN Peykaap III #1", "IRGCN Peykaap III #2", "IRGCN Peykaap III #3", "IRGCN Peykaap III #4", "IRGCN Peykaap III #5", "IRGCN Peykaap III #6", "IRGCN Peykaap III #7", "IRGCN Peykaap III #8", "IRGCN Heidar #1", "IRGCN Heidar #2", "IRGCN Heidar #3", "IRGCN Heidar #4", "IRGCN Heidar #5", "IRGCN Heidar #6", "942 Ghadir #1", "942 Ghadir #2", "942 Ghadir #3", "942 Ghadir #4", "901 Taregh" },
  ["IL_CAP"] = { "Nevatim F-35I CAP #1", "Nevatim F-35I CAP #2", "Nevatim F-35I CAP #3", "Nevatim F-35I CAP #4", "Ramon F-16I CAP #1", "Ramon F-16I CAP #2", "Ramon F-16I CAP #3", "Ramon F-16I CAP #4", "Ramat David F-16I CAP #1", "Ramat David F-16I CAP #2", "Ramat David F-16I CAP #3", "Ramat David F-16I CAP #4" },
  ["R1_IAF"] = { "Nevatim F-35I STRIKE #1", "Nevatim F-35I STRIKE #2", "Nevatim F-35I STRIKE #3", "Nevatim F-35I STRIKE #4", "Hatzerim F-15I SDB #1", "Hatzerim F-15I SDB #2", "Hatzerim F-15I SDB #3", "Hatzerim F-15I SDB #4", "Hatzerim F-15I GBU-28 #1", "Hatzerim F-15I GBU-28 #2", "Hatzerim F-15I GBU-28 #3", "Hatzerim F-15I GBU-28 #4" },
  ["IL_AEW"] = { "Nevatim G550 Oron" },
  ["R3_IAF"] = { "Hatzerim F-15I ENERGY #1", "Hatzerim F-15I ENERGY #2", "Hatzerim F-15I ENERGY #3", "Hatzerim F-15I ENERGY #4" },
  ["R9_JERICHO"] = { "Jericho 3 Plt Sdot Micha A", "Jericho 3 Plt Sdot Micha B" },
  ["SUB:R1 DEAD AL DHAFRA"] = { "Al Dhafra F-35A STRIKE #1", "Al Dhafra F-35A STRIKE #2", "Al Dhafra F-35A STRIKE #3", "Al Dhafra F-35A STRIKE #4", "Al Dhafra F-35A STRIKE #5", "Al Dhafra F-35A STRIKE #6" },
  ["SUB:R1 DEAD AL UDEID"] = { "Al Udeid F-16CM SEAD #1", "Al Udeid F-16CM SEAD #2", "Al Udeid F-16CM SEAD #3", "Al Udeid F-16CM SEAD #4", "Al Udeid F-16CM SEAD #5", "Al Udeid F-16CM SEAD #6" },
  ["SUB:R1 DEAD CVW-5"] = { "CVW-5 F/A-18E SEAD #1", "CVW-5 F/A-18E SEAD #2", "CVW-5 VFA-147 F-35C STRIKE #1", "CVW-5 VFA-147 F-35C STRIKE #2", "CVW-5 EA-18G AARGM #1", "CVW-5 EA-18G AARGM #2" },
  ["SUB:R1 DEAD CVW-7"] = { "CVW-7 F/A-18E SEAD #1", "CVW-7 F/A-18E SEAD #2", "CVW-7 EA-18G AARGM #1", "CVW-7 EA-18G AARGM #2" },
  ["SUB:R1 DEAD CVW-9"] = { "CVW-9 F/A-18E SEAD #1", "CVW-9 F/A-18E SEAD #2", "CVW-9 VFA-97 F-35C STRIKE #1", "CVW-9 VFA-97 F-35C STRIKE #2", "CVW-9 EA-18G AARGM #1", "CVW-9 EA-18G AARGM #2" },
  ["SUB:R1 NAVAL CVW-5"] = { "CVW-5 F/A-18E ASuW #1", "CVW-5 F/A-18E ASuW #2" },
  ["SUB:R1 NAVAL CVW-7"] = { "CVW-7 F/A-18E ASuW #1", "CVW-7 F/A-18E ASuW #2" },
  ["SUB:R1 NAVAL CVW-9"] = { "CVW-9 F/A-18E ASuW #1", "CVW-9 F/A-18E ASuW #2" },
  ["SUB:R1 COASTAL 31ST MEU"] = { "31st MEU F-35B STRIKE #1", "31st MEU F-35B STRIKE #2", "31st MEU F-35B STRIKE #3", "31st MEU F-35B STRIKE #4" },
  ["SUB:R1 COASTAL 11TH MEU"] = { "11th MEU F-35B STRIKE #1", "11th MEU F-35B STRIKE #2", "11th MEU F-35B STRIKE #3", "11th MEU F-35B STRIKE #4" },
  ["SUB:R1 COASTAL 13TH MEU"] = { "13th MEU F-35B STRIKE #1", "13th MEU F-35B STRIKE #2", "13th MEU F-35B STRIKE #3", "13th MEU F-35B STRIKE #4" },
  ["SUB:R1 DEEP STRIKE F-15E"] = { "Muwaffaq Salti F-15E JASSM #1", "Muwaffaq Salti F-15E JASSM #2", "Muwaffaq Salti F-15E JASSM #3", "Muwaffaq Salti F-15E JASSM #4", "Muwaffaq Salti F-15E JASSM #5", "Muwaffaq Salti F-15E JASSM #6", "Muwaffaq Salti F-15E JASSM #7", "Muwaffaq Salti F-15E JASSM #8" },
  ["SUB:R1 DEEP STRIKE B-2"] = { "Diego Garcia B-2A JASSM #1", "Diego Garcia B-2A JASSM #2" },
  ["SUB:R3 ENERGY F-15E"] = { "Prince Sultan F-15E GBU-28 #1", "Prince Sultan F-15E GBU-28 #2", "Prince Sultan F-15E GBU-28 #3", "Prince Sultan F-15E GBU-28 #4" },
  ["SUB:R3 ENERGY CVW-5"] = { "CVW-5 F/A-18F JSOW #1", "CVW-5 F/A-18F JSOW #2", "CVW-5 F/A-18F JSOW #3", "CVW-5 F/A-18F JSOW #4" },
  ["SUB:R3 ENERGY CVW-7"] = { "CVW-7 F/A-18F JSOW #1", "CVW-7 F/A-18F JSOW #2", "CVW-7 F/A-18F JSOW #3", "CVW-7 F/A-18F JSOW #4" },
  ["SUB:R3 ENERGY CVW-9"] = { "CVW-9 F/A-18F JSOW #1", "CVW-9 F/A-18F JSOW #2", "CVW-9 F/A-18F JSOW #3", "CVW-9 F/A-18F JSOW #4" },
  ["SUB:R1 IAF F-35I"] = { "Nevatim F-35I STRIKE #1", "Nevatim F-35I STRIKE #2", "Nevatim F-35I STRIKE #3", "Nevatim F-35I STRIKE #4" },
  ["SUB:R1 IAF F-15I SDB"] = { "Hatzerim F-15I SDB #1", "Hatzerim F-15I SDB #2", "Hatzerim F-15I SDB #3", "Hatzerim F-15I SDB #4" },
  ["SUB:R1 IAF F-15I GBU-28"] = { "Hatzerim F-15I GBU-28 #1", "Hatzerim F-15I GBU-28 #2", "Hatzerim F-15I GBU-28 #3", "Hatzerim F-15I GBU-28 #4" },
  ["SUB:R2 SALVO GULF BASES"] = { "Kheibar Shekan Bn Kermanshah", "Kheibar Shekan Bn Tabriz", "Kheibar Shekan Bn Khorramabad", "Kheibar Shekan Bn Isfahan", "Emad-3 Bn Khorramabad", "Emad-3 Bn Shiraz", "Haj Qasem Bn Kermanshah", "Haj Qasem Bn Hamadan", "Fattah-1 Bn Tabriz", "Fattah-1 Bn Isfahan", "Dezful Bn Dezful", "Dezful Bn Ahvaz", "Hoveyzeh Bn Ahvaz", "Hoveyzeh Bn Bushehr", "Shahed-136 Bty Bandar Abbas", "Shahed-136 Bty Jask", "Shahed-136 Bty Bushehr", "Shahed-136 Bty Ahvaz", "Shahed-136 Bty Shiraz", "Shahed-136 Bty Kermanshah", "Shahed-238 Bty Isfahan", "Shahed-238 Bty Kerman" },
  ["SUB:R2 F-4E STRIKE"] = { "Bushehr F-4E #1", "Bushehr F-4E #2", "Bushehr F-4E #3", "Bushehr F-4E #4", "Bushehr F-4E #5", "Bushehr F-4E #6" },
  ["SUB:R6 FLEET STRIKE"] = { "Khalij Fars Bn Bandar Abbas", "Khalij Fars Bn Jask", "Khalij Fars Bn Chabahar", "Zolfaghar Basir Bn Minab", "Zolfaghar Basir Bn Kerman", "Hormuz-2 Bn Bandar Abbas", "Abu Mahdi Bn Jask", "Abu Mahdi Bn Bushehr", "Ghader Bn Qeshm", "Ghader Bn Sirik", "Ghader Bn Bandar Lengeh" },
  ["SUB:R6 SU-24 STRIKE"] = { "Bandar Abbas Su-24MK #1", "Bandar Abbas Su-24MK #2", "Bandar Abbas Su-24MK #3", "Bandar Abbas Su-24MK #4", "Bandar Abbas Su-24MK #5", "Bandar Abbas Su-24MK #6" },
  ["SUB:R3 IAF ENERGY STRIKE"] = { "Hatzerim F-15I ENERGY #1", "Hatzerim F-15I ENERGY #2", "Hatzerim F-15I ENERGY #3", "Hatzerim F-15I ENERGY #4" },
  ["SUB:US OCA SOUTH"] = { "Al Dhafra F-22A #1", "Al Dhafra F-22A #2", "Al Dhafra F-22A #3", "Al Dhafra F-22A #4", "Al Dhafra F-22A #5", "Al Dhafra F-22A #6" },
  ["SUB:US OCA NORTH"] = { "Ahmed Al Jaber F-16CM CAP #1", "Ahmed Al Jaber F-16CM CAP #2", "Ahmed Al Jaber F-16CM CAP #3", "Ahmed Al Jaber F-16CM CAP #4", "Ahmed Al Jaber F-16CM CAP #5", "Ahmed Al Jaber F-16CM CAP #6" },
  ["SUB:US ASUW HORMUZ"] = { "Al Udeid MQ-9A #1", "Al Udeid MQ-9A #2", "Al Dhafra MQ-9A #1", "Al Dhafra MQ-9A #2", "Al Dhafra MQ-9A #3", "Al Dhafra MQ-9A #4", "31st MEU AH-1Z #1", "31st MEU AH-1Z #2" },
  ["SUB:CSG STANDOFF JAMMING"] = { "CVW-5 EA-18G ECM", "CVW-7 EA-18G ECM", "CVW-9 EA-18G ECM" },
  ["HOUTHI_RS"] = { "Toofan Bn Dhamar", "Wa'id-2 Bty Sanaa", "Hatem-2 Bn Hodeidah" },
  ["HOUTHI_SA"] = { "Burkan-3 Bn Saada", "Burkan-3 Bn Sanaa", "Quds-4 Bty Hajjah", "Wa'id-2 Bty Saada" },
  ["HZ_BARRAGE"] = { "M-600 Bn Bekaa North", "M-600 Bn Bekaa South", "Zelzal-2 Bn Hermel", "Fajr-5 Bty Nabatieh", "Fajr-5 Bty Tyre", "Burkan-1 Bn Bint Jbeil", "Wa'id-1 Bty Baalbek" },
  ["IM_STRIKE"] = { "Wa'id-2 Bty Jurf al-Sakhar", "Wa'id-2 Bty Al-Qaim", "Wa'id-1 Bty Diyala", "Burkan-1 Bn Basra" },
}
local TARGET = {
  ["US_BASES"] = { "Al Udeid AB", "Al Dhafra AB", "Prince Sultan AB", "Ali Al Salem AB", "Ahmed Al Jaber AB", "Muwaffaq Salti AB", "CENTCOM Forward HQ", "NSA Bahrain 5th Fleet HQ", "NSA Bahrain Port", "Camp Arifjan HQ", "Camp Buehring", "Patriot Al Udeid", "Patriot Al Dhafra", "Patriot Prince Sultan", "Patriot Ali Al Salem", "Patriot Camp Arifjan", "Patriot Muwaffaq Salti", "Patriot NSA Bahrain", "THAAD Prince Sultan", "RADR Team Al Udeid", "RADR Team Al Dhafra", "RADR Team Prince Sultan", "RADR Team Ali Al Salem", "RADR Team Muwaffaq Salti" },
  ["US_BASES_LIMITED"] = { "Al Udeid AB", "Ali Al Salem AB", "NSA Bahrain 5th Fleet HQ" },
  ["MILITIA_TGTS"] = { "Ali Al Salem AB", "Ahmed Al Jaber AB", "Muwaffaq Salti AB", "Camp Arifjan HQ", "Camp Buehring" },
  ["ISRAEL_MIL"] = { "THAAD Nevatim (US Army)", "Nevatim AB", "Hatzerim AB", "Ramon AB", "Tel Nof AB", "Ramat David AB", "Arrow 3 Palmachim", "Arrow 3 Negev", "David's Sling Center", "David's Sling North", "Iron Dome Tel Aviv North", "Iron Dome Tel Aviv South", "Iron Dome Haifa", "Iron Dome Beersheba", "Iron Dome Galilee", "Patriot Israel Center", "Kirya IDF HQ Tel Aviv" },
  ["FLEET_CVN"] = { "CVN-73 George Washington", "CVN-77 George H.W. Bush", "CVN-71 Theodore Roosevelt" },
  ["FLEET_ESCORTS"] = { "CG-62 Robert Smalls", "DDG-119 Delbert D. Black", "DDG-116 Thomas Hudner", "DDG-113 John Finn", "DDG-87 Mason", "DDG-88 Preble", "DDG-125 Jack H. Lucas", "DDG-85 McCampbell", "DDG-91 Pinckney", "LPD-28 Fort Lauderdale", "DDG-79 Oscar Austin", "LPD-29 Richard M. McCool Jr.", "DDG-103 Truxtun", "DDG-81 Winston S. Churchill", "T-AO 205 John Lewis" },
  ["FLEET_DECKS"] = { "LHA-7 Tripoli", "LHD-4 Boxer", "LHD-8 Makin Island" },
  ["RED_SEA"] = { "DDG-72 Mahan", "DDG-51 Arleigh Burke" },
  ["IRAN_AIRBASES"] = { "Isfahan 8th TFB", "Hamadan 3rd TFB", "Tabriz 2nd TFB", "Bushehr 6th TFB", "Bandar Abbas 9th TFB", "Shiraz 7th TFB", "Dezful 4th TFB" },
  ["NUKE_SITES"] = { "Pickaxe Mountain Portal North", "Pickaxe Mountain Portal South", "Natanz FEP", "Fordow FFEP", "Isfahan UCF" },
  ["PICKAXE"] = { "Pickaxe Mountain Portal North", "Pickaxe Mountain Portal South" },
  ["MISSILE_FORCE"] = { "IRGC HQ Tehran", "Khatam al-Anbiya Central HQ", "IRGC Aerospace Force HQ", "Kheibar Shekan Bn Kermanshah", "Kheibar Shekan Bn Tabriz", "Emad-3 Bn Khorramabad", "Fattah-1 Bn Tabriz", "Kermanshah Missile City", "Khorramabad Missile City", "Missile Storage Kermanshah", "Missile Storage Khorramabad", "Missile Storage Shiraz" },
  ["IRGC_C2"] = { "IRGC HQ Tehran", "Khatam al-Anbiya Central HQ", "IRGC Aerospace Force HQ", "Najm-802 Radar Bandar Abbas", "Najm-802 Radar Bushehr", "Ghadir OTH Radar Garmsar", "Rezonans Radar Tehran", "Bandar Abbas Naval Base", "Bandar Abbas Sub Pens" },
  ["TEHRAN"] = { "IRGC HQ Tehran", "Khatam al-Anbiya Central HQ", "IRGC Aerospace Force HQ", "Tehran Government District", "Tehran Center", "Tehran Grid Node" },
  ["COUNTERFORCE"] = { "Kermanshah Missile City", "Khorramabad Missile City" },
  ["COASTAL_ASHM"] = { "Khalij Fars Bn Bandar Abbas", "Khalij Fars Bn Jask", "Khalij Fars Bn Chabahar", "Zolfaghar Basir Bn Minab", "Zolfaghar Basir Bn Kerman", "Hormuz-2 Bn Bandar Abbas", "Abu Mahdi Bn Jask", "Abu Mahdi Bn Bushehr", "Ghader Bn Qeshm", "Ghader Bn Sirik", "Ghader Bn Bandar Lengeh" },
  ["AIR_DEFENSE"] = { "Bavar-373 Tehran", "Bavar-373 Isfahan", "Bavar-373 Bushehr", "S-300PMU2 Natanz", "S-300PMU2 Fordow", "Khordad-15 Bandar Abbas", "Khordad-15 Ahvaz", "Khordad-15 Kermanshah", "Khordad-3 Bn Tabriz", "Khordad-3 Bn Shiraz", "Najm-802 Radar Bandar Abbas", "Najm-802 Radar Bushehr", "Ghadir OTH Radar Garmsar", "Rezonans Radar Tehran" },
  ["IRAN_ENERGY"] = { "Kharg Island Tanks North", "Kharg Island Tanks South", "Kharg Island Terminal", "Abadan Refinery", "Bandar Abbas Refinery", "Isfahan Refinery", "South Pars Gas Complex", "Damavand Power Plant", "Bandar Abbas Power Plant", "Tehran Grid Node" },
  ["KHARG"] = { "Kharg Island Tanks North", "Kharg Island Tanks South", "Kharg Island Terminal" },
  ["IRAN_NAVY"] = { "76 Jamaran", "78 Deylaman", "FS 313-01 Shahid Soleimani", "C 110-4 Shahid Bagheri", "441 Makran" },
  ["HOUTHI_ISRAEL"] = { "Ramon AB", "Eilat Port" },
  ["ISRAEL_NORTH"] = { "Ramat David AB", "David's Sling North", "Iron Dome Tel Aviv North", "Iron Dome Haifa", "Iron Dome Galilee", "Orot Rabin Power Station", "Haifa Bazan Refinery", "Northern Command HQ Safed" },
  ["ISRAEL_CITY"] = { "Kirya IDF HQ Tel Aviv", "Tel Aviv Center", "Reading Power Station", "Orot Rabin Power Station", "Haifa Bazan Refinery", "Sorek Desalination" },
  ["GCC_OIL"] = { "Abqaiq Processing Plant", "Abqaiq Tank Farm", "Ras Tanura Refinery", "Ras Tanura Terminal", "Juaymah Terminal", "East-West Pipeline PS-1", "East-West Pipeline PS-3", "Khurais Field", "Shaybah Field", "Ruwais Refinery", "Fujairah Terminal", "Mina al-Ahmadi Refinery", "Sitra Refinery", "Ras Laffan LNG" },
  ["GCC_WATER"] = { "Ras Al-Khair Power and Desal", "Ras Al-Khair Desal Intake", "Jubail Power and Desal", "Jubail Desal Intake", "Jebel Ali Power and Desal", "Jebel Ali Desal Intake", "Taweelah Power and Desal", "Taweelah Desal Intake", "Ras Abu Fontas Power and Desal", "Ras Abu Fontas Desal Intake", "Az-Zour Power and Desal", "Az-Zour Desal Intake", "Al Hidd Power and Desal", "Al Hidd Desal Intake" },
  ["GCC_POWER"] = { "Riyadh PP9 Power Plant", "Riyadh Grid Node North", "Riyadh Grid Node South", "Dubai Grid Node", "Abu Dhabi Grid Node", "Kuwait Grid Node", "Doha Grid Node" },
  ["IRGCN_BOATS"] = { "IRGCN Peykaap III #1", "IRGCN Peykaap III #2", "IRGCN Peykaap III #3", "IRGCN Peykaap III #4", "IRGCN Peykaap III #5", "IRGCN Peykaap III #6", "IRGCN Peykaap III #7", "IRGCN Peykaap III #8", "IRGCN Heidar #1", "IRGCN Heidar #2", "IRGCN Heidar #3", "IRGCN Heidar #4", "IRGCN Heidar #5", "IRGCN Heidar #6" },
  ["DEEP_AD"] = { "Bavar-373 Tehran", "Bavar-373 Isfahan", "S-300PMU2 Natanz", "S-300PMU2 Fordow", "Khordad-15 Ahvaz", "Khordad-15 Kermanshah", "Khordad-3 Bn Tabriz", "Isfahan 8th TFB", "Hamadan 3rd TFB", "Tabriz 2nd TFB", "Dezful 4th TFB" },
  ["HOUTHI_SAUDI"] = { "Shoaiba Power and Desal", "Shoaiba Desal Intake", "Jizan Refinery", "Jeddah North Bulk Plant", "Jeddah Grid Node" },
}

-- Reach: a strike group only gets targets inside FRAC x its loadout radius (radius from
-- the DB3000 v515 loadout, great-circle from its base; see EDS_DBID_AUDIT.md)
local REACH = {
  ["R1 DEAD AL DHAFRA"] = { ["Bandar Abbas 9th TFB"] = true, ["Bavar-373 Bushehr"] = true, ["Bushehr 6th TFB"] = true, ["Khordad-15 Bandar Abbas"] = true, ["Khordad-3 Bn Shiraz"] = true, ["Najm-802 Radar Bandar Abbas"] = true, ["Najm-802 Radar Bushehr"] = true, ["Shiraz 7th TFB"] = true },
  ["R1 DEAD AL UDEID"] = { ["Bavar-373 Bushehr"] = true, ["Bushehr 6th TFB"] = true, ["Najm-802 Radar Bushehr"] = true },
  ["R1 DEAD CVW-5"] = { ["Bandar Abbas 9th TFB"] = true, ["Khordad-15 Bandar Abbas"] = true, ["Najm-802 Radar Bandar Abbas"] = true },
  ["R1 DEAD CVW-7"] = { ["Bandar Abbas 9th TFB"] = true, ["Khordad-15 Bandar Abbas"] = true, ["Najm-802 Radar Bandar Abbas"] = true },
  ["R1 DEAD CVW-9"] = { ["Bandar Abbas 9th TFB"] = true, ["Khordad-15 Bandar Abbas"] = true, ["Najm-802 Radar Bandar Abbas"] = true },
  ["R1 NAVAL CVW-5"] = { ["441 Makran"] = true, ["76 Jamaran"] = true, ["78 Deylaman"] = true, ["C 110-4 Shahid Bagheri"] = true, ["FS 313-01 Shahid Soleimani"] = true },
  ["R1 NAVAL CVW-7"] = { ["441 Makran"] = true, ["76 Jamaran"] = true, ["78 Deylaman"] = true, ["C 110-4 Shahid Bagheri"] = true, ["FS 313-01 Shahid Soleimani"] = true },
  ["R1 NAVAL CVW-9"] = { ["441 Makran"] = true, ["76 Jamaran"] = true, ["78 Deylaman"] = true, ["C 110-4 Shahid Bagheri"] = true },
  ["R1 COASTAL 31ST MEU"] = { ["Abu Mahdi Bn Jask"] = true, ["Ghader Bn Bandar Lengeh"] = true, ["Ghader Bn Qeshm"] = true, ["Ghader Bn Sirik"] = true, ["Hormuz-2 Bn Bandar Abbas"] = true, ["Khalij Fars Bn Bandar Abbas"] = true, ["Khalij Fars Bn Chabahar"] = true, ["Khalij Fars Bn Jask"] = true, ["Zolfaghar Basir Bn Minab"] = true },
  ["R1 COASTAL 11TH MEU"] = { ["Abu Mahdi Bn Bushehr"] = true, ["Ghader Bn Bandar Lengeh"] = true, ["Ghader Bn Qeshm"] = true },
  ["R1 COASTAL 13TH MEU"] = { ["Abu Mahdi Bn Jask"] = true, ["Ghader Bn Qeshm"] = true, ["Ghader Bn Sirik"] = true, ["Hormuz-2 Bn Bandar Abbas"] = true, ["Khalij Fars Bn Bandar Abbas"] = true, ["Khalij Fars Bn Chabahar"] = true, ["Khalij Fars Bn Jask"] = true, ["Zolfaghar Basir Bn Minab"] = true },
  ["R1 DEEP STRIKE F-15E"] = { ["Emad-3 Bn Khorramabad"] = true, ["Fattah-1 Bn Tabriz"] = true, ["Kermanshah Missile City"] = true, ["Kheibar Shekan Bn Kermanshah"] = true, ["Kheibar Shekan Bn Tabriz"] = true, ["Khorramabad Missile City"] = true, ["Missile Storage Kermanshah"] = true, ["Missile Storage Khorramabad"] = true },
  ["R3 ENERGY F-15E"] = { ["Abadan Refinery"] = true, ["Bandar Abbas Power Plant"] = true, ["Bandar Abbas Refinery"] = true, ["Isfahan Refinery"] = true, ["Kharg Island Tanks North"] = true, ["Kharg Island Tanks South"] = true, ["Kharg Island Terminal"] = true, ["South Pars Gas Complex"] = true },
  ["R3 ENERGY CVW-5"] = { ["Bandar Abbas Power Plant"] = true, ["Bandar Abbas Refinery"] = true },
  ["R3 ENERGY CVW-7"] = { ["Bandar Abbas Power Plant"] = true, ["Bandar Abbas Refinery"] = true },
  ["R3 ENERGY CVW-9"] = { ["Bandar Abbas Power Plant"] = true, ["Bandar Abbas Refinery"] = true },
  ["R1 IAF F-35I"] = { ["Emad-3 Bn Khorramabad"] = true, ["Fattah-1 Bn Tabriz"] = true, ["Kermanshah Missile City"] = true, ["Kheibar Shekan Bn Kermanshah"] = true, ["Kheibar Shekan Bn Tabriz"] = true, ["Khordad-15 Ahvaz"] = true, ["Khordad-15 Kermanshah"] = true, ["Khordad-3 Bn Tabriz"] = true, ["Khorramabad Missile City"] = true, ["Missile Storage Kermanshah"] = true, ["Missile Storage Khorramabad"] = true },
  ["R1 IAF F-15I SDB"] = { ["Bavar-373 Bushehr"] = true, ["Bavar-373 Isfahan"] = true, ["Bavar-373 Tehran"] = true, ["Emad-3 Bn Khorramabad"] = true, ["Fattah-1 Bn Tabriz"] = true, ["IRGC Aerospace Force HQ"] = true, ["IRGC HQ Tehran"] = true, ["Kermanshah Missile City"] = true, ["Khatam al-Anbiya Central HQ"] = true, ["Kheibar Shekan Bn Kermanshah"] = true, ["Kheibar Shekan Bn Tabriz"] = true, ["Khordad-15 Ahvaz"] = true, ["Khordad-15 Kermanshah"] = true, ["Khordad-3 Bn Tabriz"] = true, ["Khorramabad Missile City"] = true, ["Missile Storage Kermanshah"] = true, ["Missile Storage Khorramabad"] = true, ["Najm-802 Radar Bushehr"] = true, ["Rezonans Radar Tehran"] = true, ["S-300PMU2 Fordow"] = true, ["S-300PMU2 Natanz"] = true },
  ["R1 IAF F-15I GBU-28"] = { ["Kermanshah Missile City"] = true, ["Kheibar Shekan Bn Kermanshah"] = true, ["Khordad-15 Kermanshah"] = true, ["Missile Storage Kermanshah"] = true },
  ["R2 F-4E STRIKE"] = { ["Ahmed Al Jaber AB"] = true, ["Al Udeid AB"] = true, ["Ali Al Salem AB"] = true, ["CENTCOM Forward HQ"] = true, ["Camp Arifjan HQ"] = true, ["Camp Buehring"] = true, ["NSA Bahrain 5th Fleet HQ"] = true, ["NSA Bahrain Port"] = true, ["Patriot Al Udeid"] = true, ["Patriot Ali Al Salem"] = true, ["Patriot Camp Arifjan"] = true, ["Patriot NSA Bahrain"] = true, ["RADR Team Al Udeid"] = true, ["RADR Team Ali Al Salem"] = true },
  ["R6 SU-24 STRIKE"] = { ["CG-62 Robert Smalls"] = true, ["CVN-71 Theodore Roosevelt"] = true, ["CVN-73 George Washington"] = true, ["CVN-77 George H.W. Bush"] = true, ["DDG-103 Truxtun"] = true, ["DDG-113 John Finn"] = true, ["DDG-116 Thomas Hudner"] = true, ["DDG-119 Delbert D. Black"] = true, ["DDG-125 Jack H. Lucas"] = true, ["DDG-79 Oscar Austin"] = true, ["DDG-81 Winston S. Churchill"] = true, ["DDG-85 McCampbell"] = true, ["DDG-87 Mason"] = true, ["DDG-88 Preble"] = true, ["DDG-91 Pinckney"] = true, ["LHA-7 Tripoli"] = true, ["LHD-4 Boxer"] = true, ["LHD-8 Makin Island"] = true, ["LPD-28 Fort Lauderdale"] = true, ["LPD-29 Richard M. McCool Jr."] = true, ["T-AO 205 John Lewis"] = true },
  ["R3 IAF ENERGY STRIKE"] = { ["Abadan Refinery"] = true, ["Kharg Island Tanks North"] = true, ["Kharg Island Tanks South"] = true, ["Kharg Island Terminal"] = true },
}
local HOLD = { weapon_control_status_air = 2, weapon_control_status_surface = 2,
               weapon_control_status_subsurface = 2, weapon_control_status_land = 2 }
local function box(p) return { p .. "_NW", p .. "_NE", p .. "_SE", p .. "_SW" } end

-- side, name, type, options, unit group (+ optional name filter), target groups
local M = {
  { "United States", "US BARCAP GULF",       "Patrol",  { type = "AAW", zone = box("US_CAP_GULF") },  "US_CAP_LAND" },
  { "United States", "US AEW GULF",          "Support", { zone = box("US_AEW_GULF") },  "US_AEW", "E-3G" },
  { "United States", "CSG AEW",              "Support", { zone = box("US_AEW_CSG") },   "US_AEW", "E-2D" },
  { "United States", "US TANKER TRACK",      "Support", { zone = box("US_TANK_GULF") }, "US_TANKER" },
  { "United States", "CSG GW CAP",           "Patrol",  { type = "AAW", zone = box("US_CAP_GW") },   "CSG_GW_CAP" },
  { "United States", "CSG BUSH CAP",         "Patrol",  { type = "AAW", zone = box("US_CAP_BUSH") }, "CSG_BUSH_CAP" },
  { "United States", "CSG TR CAP",           "Patrol",  { type = "AAW", zone = box("US_CAP_TR") },   "CSG_TR_CAP" },
  { "United States", "ARG CAP",              "Patrol",  { type = "AAW", zone = box("US_CAP_ARG") },  "ARG_CAP" },
  { "United States", "US ASW SCREEN",        "Patrol",  { type = "ASW", zone = box("US_ASW") },      "US_ASW" },
  { "United States", "R1 MOP NUCLEAR SITES", "Strike",  { type = "land" }, "R1_MOP",     nil, { "NUKE_SITES" } },
  { "United States", "R1 DEEP STRIKE F-15E", "Strike", { type = "land" }, "SUB:R1 DEEP STRIKE F-15E", nil, { "MISSILE_FORCE" } },
  { "United States", "R1 DEEP STRIKE B-2", "Strike", { type = "land" }, "SUB:R1 DEEP STRIKE B-2", nil, { "MISSILE_FORCE" } },
  { "United States", "R1 DEAD AL DHAFRA", "Strike", { type = "land" }, "SUB:R1 DEAD AL DHAFRA", nil, { "AIR_DEFENSE", "IRAN_AIRBASES" } },
  { "United States", "R1 DEAD AL UDEID", "Strike", { type = "land" }, "SUB:R1 DEAD AL UDEID", nil, { "AIR_DEFENSE", "IRAN_AIRBASES" } },
  { "United States", "R1 DEAD CVW-5", "Strike", { type = "land" }, "SUB:R1 DEAD CVW-5", nil, { "AIR_DEFENSE", "IRAN_AIRBASES" } },
  { "United States", "R1 DEAD CVW-7", "Strike", { type = "land" }, "SUB:R1 DEAD CVW-7", nil, { "AIR_DEFENSE", "IRAN_AIRBASES" } },
  { "United States", "R1 DEAD CVW-9", "Strike", { type = "land" }, "SUB:R1 DEAD CVW-9", nil, { "AIR_DEFENSE", "IRAN_AIRBASES" } },
  { "United States", "R1 TLAM",              "Strike",  { type = "land" }, "R1_TLAM",    nil, { "IRGC_C2" } },
  { "United States", "R1 NAVAL CVW-5", "Strike", { type = "sea" }, "SUB:R1 NAVAL CVW-5", nil, { "IRAN_NAVY" } },
  { "United States", "R1 NAVAL CVW-7", "Strike", { type = "sea" }, "SUB:R1 NAVAL CVW-7", nil, { "IRAN_NAVY" } },
  { "United States", "R1 NAVAL CVW-9", "Strike", { type = "sea" }, "SUB:R1 NAVAL CVW-9", nil, { "IRAN_NAVY" } },
  { "United States", "R1 COASTAL 31ST MEU", "Strike", { type = "land" }, "SUB:R1 COASTAL 31ST MEU", nil, { "COASTAL_ASHM" } },
  { "United States", "R1 COASTAL 11TH MEU", "Strike", { type = "land" }, "SUB:R1 COASTAL 11TH MEU", nil, { "COASTAL_ASHM" } },
  { "United States", "R1 COASTAL 13TH MEU", "Strike", { type = "land" }, "SUB:R1 COASTAL 13TH MEU", nil, { "COASTAL_ASHM" } },
  { "United States", "R3 ENERGY F-15E", "Strike", { type = "land" }, "SUB:R3 ENERGY F-15E", nil, { "IRAN_ENERGY" } },
  { "United States", "R3 ENERGY CVW-5", "Strike", { type = "land" }, "SUB:R3 ENERGY CVW-5", nil, { "IRAN_ENERGY" } },
  { "United States", "R3 ENERGY CVW-7", "Strike", { type = "land" }, "SUB:R3 ENERGY CVW-7", nil, { "IRAN_ENERGY" } },
  { "United States", "R3 ENERGY CVW-9", "Strike", { type = "land" }, "SUB:R3 ENERGY CVW-9", nil, { "IRAN_ENERGY" } },
  { "United States", "R3 TLAM ENERGY",       "Strike",  { type = "land" }, "R3_TLAM",    nil, { "IRAN_ENERGY" } },
  { "United States", "R7 NUCLEAR RELEASE",   "Strike",  { type = "land" }, "R7_NUC" },
  { "Iran",          "IR AIR DEFENCE CAP",   "Patrol",  { type = "AAW", zone = box("IR_CAP") }, "IR_CAP" },
  { "Iran", "R2 SALVO GULF BASES", "Strike", { type = "land" }, "SUB:R2 SALVO GULF BASES", nil, { "US_BASES", "ISRAEL_MIL" } },
  { "Iran", "R2 F-4E STRIKE", "Strike", { type = "land" }, "SUB:R2 F-4E STRIKE", nil, { "US_BASES", "ISRAEL_MIL" } },
  { "Iran",          "R2 LIMITED SALVO",     "Strike",  { type = "land" }, "R2_LIMITED", nil, { "US_BASES_LIMITED" } },
  { "Iran",          "R4 BREAK THE GCC",     "Strike",  { type = "land" }, "R4_GCC",     nil, { "GCC_OIL" } },
  { "Iran", "R6 FLEET STRIKE", "Strike", { type = "sea" }, "SUB:R6 FLEET STRIKE", nil, { "FLEET_CVN" } },
  { "Iran", "R6 SU-24 STRIKE", "Strike", { type = "sea" }, "SUB:R6 SU-24 STRIKE", nil, { "FLEET_CVN" } },
  { "Iran",          "R8 STRIKE ISRAEL",     "Strike",  { type = "land" }, "R8_ISRAEL",  nil, { "ISRAEL_MIL" } },
  { "Israel",        "IAF CAP",              "Patrol",  { type = "AAW", zone = box("IL_CAP") }, "IL_CAP" },
  { "Israel",        "IAF AEW",              "Support", { zone = box("IL_AEW") }, "IL_AEW" },
  { "Israel", "R1 IAF F-35I", "Strike", { type = "land" }, "SUB:R1 IAF F-35I", nil, { "AIR_DEFENSE", "MISSILE_FORCE" } },
  { "Israel", "R1 IAF F-15I SDB", "Strike", { type = "land" }, "SUB:R1 IAF F-15I SDB", nil, { "AIR_DEFENSE", "MISSILE_FORCE" } },
  { "Israel", "R1 IAF F-15I GBU-28", "Strike", { type = "land" }, "SUB:R1 IAF F-15I GBU-28", nil, { "AIR_DEFENSE", "MISSILE_FORCE" } },
  { "Israel", "R3 IAF ENERGY STRIKE", "Strike", { type = "land" }, "SUB:R3 IAF ENERGY STRIKE", nil, { "IRAN_ENERGY" } },
  { "Israel",        "R9 JERICHO",           "Strike",  { type = "land" }, "R9_JERICHO", nil, { "TEHRAN" } },
  { "Hezbollah",     "HEZBOLLAH BARRAGE",    "Strike",  { type = "land" }, "HZ_BARRAGE", nil, { "ISRAEL_NORTH" } },
  { "Iraqi Militias", "MILITIA STRIKE",       "Strike",  { type = "land" }, "IM_STRIKE",  nil, { "MILITIA_TGTS" } },
  { "Ansar Allah",   "HOUTHI RED SEA",       "Strike",  { type = "sea" },  "HOUTHI_RS",  nil, { "RED_SEA", "HOUTHI_ISRAEL" } },
  { "Ansar Allah",   "HOUTHI SAUDI STRIKE",  "Strike",  { type = "land" }, "HOUTHI_SA",  nil, { "HOUTHI_SAUDI" } },
  { "United States", "US OCA SOUTH", "Patrol", { type = "AAW", zone = box("US_OCA_SOUTH") }, "SUB:US OCA SOUTH" },
  { "United States", "US OCA NORTH", "Patrol", { type = "AAW", zone = box("US_OCA_NORTH") }, "SUB:US OCA NORTH" },
  { "United States", "US ASUW HORMUZ", "Patrol", { type = "SUR_SEA", zone = box("US_ASUW_HORMUZ") }, "SUB:US ASUW HORMUZ" },
  { "United States", "CSG STANDOFF JAMMING", "Support", { zone = box("US_ECM_HORMUZ") }, "SUB:CSG STANDOFF JAMMING" },
}

-- target side lookup from the spec (TARGET names are unique across sides)
local function unit_any(name)
  for _, s in ipairs({ "Iran", "United States", "GCC", "Israel", "Ansar Allah", "Hezbollah", "Iraqi Militias", "Qatar Uprising" }) do
    local u = g(function() return ScenEdit_GetUnit({ side = s, unitname = name }) end)
    if u then return u end
  end
  return nil
end

local function make(side, name, mtype, opts)
  local ex = g(function() return ScenEdit_GetMission(side, name) end)
  if ex ~= nil then return true, "kept" end
  local m = g(function() return ScenEdit_AddMission(side, name, mtype, opts) end)
  if m ~= nil then return true, "created" end
  local first = S(_errmsg_)
  -- naval strike sub-type is not confirmed on v1.09; fall back to 'land' (targets are units either way)
  if mtype == "Strike" and opts.type ~= "land" then
    m = g(function() return ScenEdit_AddMission(side, name, mtype, { type = "land" }) end)
    if m ~= nil then
      print("RAG_NOTE: Strike sub-type '" .. tostring(opts.type) .. "' rejected (" .. first .. "); 'land' accepted for " .. name)
      return true, "created(land)"
    end
  end
  -- a naval patrol: the sub-type names are not confirmed on this build (RAG 3 lists AAW, ASW
  -- and SEAD only). Try the documented spellings, then fall back to a strike on the IRGC Navy.
  if mtype == "Patrol" and opts.type ~= "AAW" and opts.type ~= "ASW" and opts.type ~= "SEAD" then
    for _, st in ipairs({ "SUR_SEA", "ASuW_Naval", "SEA", "SUR_MIXED" }) do
      m = g(function() return ScenEdit_AddMission(side, name, "Patrol", { type = st, zone = opts.zone }) end)
      if m ~= nil then pcall(ScenEdit_SetKeyValue, "eds_asuw_how", "patrol " .. st) return true, "created(patrol " .. st .. ")" end
    end
    m = g(function() return ScenEdit_AddMission(side, name, "Strike", { type = "land" }) end)
    if m ~= nil then
      pcall(ScenEdit_SetKeyValue, "eds_asuw_how", "strike")
      print("RAG_NOTE: no naval patrol sub-type accepted (" .. first .. "); " .. name .. " is a strike on the IRGC Navy and the swarm boats")
      return true, "created(strike)"
    end
  end
  -- support without a zone as a last resort
  if mtype == "Support" then
    m = g(function() return ScenEdit_AddMission(side, name, mtype, {}) end)
    if m ~= nil then return true, "created(no zone)" end
  end
  E("AddMission:" .. name)
  return false, first
end

local made, bad = 0, 0
for _, d in ipairs(M) do
  local side, name, mtype, opts, grp, filt, tgs = d[1], d[2], d[3], d[4], d[5], d[6], d[7]
  local ok, how = make(side, name, mtype, opts)
  if ok then made = made + 1 else bad = bad + 1 end
  if ok then
    pcall(ScenEdit_SetMission, side, name, { isactive = false })
    if not pcall(ScenEdit_SetDoctrine, { side = side, mission = name }, HOLD) then E("Doctrine:" .. name) end
    -- the Surovikin's Return settings: no air refuelling (aircraft queued on
    -- tankers ran out of fuel), partial flights allowed (pairs from one deck
    -- could not form a flight in the 14 Oct playtest), patrols stay in their box
    pcall(ScenEdit_SetDoctrine, { side = side, mission = name }, { use_refuel_unrep = 1 })
    local fs = 0
    -- support missions fly single aircraft (the G550 and the jammers would never form a pair)
    local fsz = (mtype == "Support") and 1 or 2
    for _, t in ipairs({ { flightSize = fsz }, { flightSizeCheck = false }, { oneThirdRule = false },
                         { strikeFlightSize = 2 }, { strikeUseFlightSize = false }, { strikeMinAircraftReq = 1 } }) do
      if pcall(ScenEdit_SetMission, side, name, t) then fs = fs + 1 end
    end
    -- strike groups go home with fuel in hand (Joker 20 % over Bingo, the flight together).
    -- Field names from the CMO doctrine docs; not in the knowledge pack: read back below.
    if mtype == "Strike" then
      pcall(ScenEdit_SetDoctrine, { side = side, mission = name }, { fuel_state_planned = "Joker20", fuel_state_rtb = "YesLastUnit" })
    end
    if mtype == "Patrol" then
      for _, t in ipairs({ { checkOPA = false }, { CheckOPA = false }, { checkWWR = false }, { CheckWWR = false }, { prosecutionZone = opts.zone } }) do
        pcall(ScenEdit_SetMission, side, name, t)
      end
    end
    local n = 0
    for _, un in ipairs(GROUP[grp] or {}) do
      if filt == nil or string.find(un, filt, 1, true) then
        local u = g(function() return ScenEdit_GetUnit({ side = side, unitname = un }) end)
        if u and pcall(ScenEdit_AssignUnitToMission, u.guid, name) then n = n + 1 end
      end
    end
    local tn = 0
    for _, tg in ipairs(tgs or {}) do
      local gl = {}
      for _, tname in ipairs(TARGET[tg] or {}) do
        if REACH[name] == nil or REACH[name][tname] then
          local tu = unit_any(tname)
          if tu then gl[#gl + 1] = tu.guid end
        end
      end
      if #gl > 0 then
        if pcall(ScenEdit_AssignUnitAsTarget, gl, name) then tn = tn + #gl else E("Targets:" .. name .. ":" .. tg) end
      end
    end
    if name == "US ASUW HORMUZ" and how == "created" then pcall(ScenEdit_SetKeyValue, "eds_asuw_how", "patrol " .. tostring(opts.type)) end
    if name == "US ASUW HORMUZ" and how == "created(strike)" then
      for _, tg in ipairs({ "IRAN_NAVY", "IRGCN_BOATS" }) do
        for _, tname in ipairs(TARGET[tg] or {}) do
          local tu = unit_any(tname)
          if tu then if pcall(ScenEdit_AssignUnitAsTarget, { tu.guid }, name) then tn = tn + 1 end end
        end
      end
    end
    local m = g(function() return ScenEdit_GetMission(side, name) end)
    local rd = g(function() return ScenEdit_GetDoctrine({ side = side, mission = name }) end)
    print(string.format("  %-14s %-22s %-15s assigned %2d/%2d  active=%-5s units=%-3d targets=%-3d flight options %d/6  refuel=%s",
      side, name, how, n, tn, S(m and m.isactive), C(m and g(function() return m.unitlist end)),
      C(m and g(function() return m.targetlist end)), fs, S(rd and rd.use_refuel_unrep)))
    if mtype == "Strike" and n > 0 and rd ~= nil and (rd.fuel_state_planned ~= nil or rd.fuel_state_rtb ~= nil) then
      print("    fuel doctrine " .. S(rd.fuel_state_planned) .. " / " .. S(rd.fuel_state_rtb))
    end
  end
end
print(string.format("missions ok=%d failed=%d", made, bad))
print("RAG_NOTE: EDS missions built inactive with mission doctrine HOLD; ladder events release them")
print("RAG_NOTE: EDS strike groups are split by base and given only targets in reach (REACH); naval patrol: " .. S(g(function() return ScenEdit_GetKeyValue("eds_asuw_how") end)))
print("=== 03 DONE. Next: 04 ===")

end

-- >>>>>>>>>>>>>>>>>>>> EDS_04_events.lua >>>>>>>>>>>>>>>>>>>>
do
-- ============================================================
-- ELECTION DAY SURPRISE  --  04 events, decisions, consequences, scoring
--
-- THE PLAYER IS THE PRESIDENT OF THE UNITED STATES. Iran is fully playable
-- for PBEM or hotseat. Each rung of the escalation ladder is a Special
-- Action owned by one side. Selecting it posts a narrative card with a
-- photo and opens a MODAL Yes/No/Cancel box (the sim pauses while it is open).
--
--   PRESIDENT  R1 opening strike   R3 counter-value strike   R7 nuclear release
--   IRAN       P1 disperse   R2 riposte (or strike first)   R4 break the GCC
--              R6 fleet strike   R8 strike Israel
--   BOTH       CEASEFIRE (propose or answer)   SITREP   SETUP
--   computer   Israel strikes with R1 and answers a mass salvo; the axis
--              (Hezbollah, Iraqi militias, Ansar Allah) enters on R2 MASS,
--              R4 or R6; Ansar Allah turns on Saudi Arabia on R4 FULL or when
--              the Kingdom falls; R9 Israel answers R8.
--
-- alby001's rules:
--   * Steps can be changed, skipped or never taken. Before the first shot
--     only R1, R2 and P1 are open; after it every rung is open. A lesser
--     choice (LIMITED, KHARG, OIL, CARRIERS, MILITARY) can be escalated later.
--   * Governments fall when their infrastructure is annihilated: the
--     capital's desalination is gone or PEN.collapse_idx of the country's
--     weighted oil, power and water is destroyed. The state falls
--     PEN.collapse_delay later. US aircraft at its bases are grounded.
--   * Losing a Gulf state, Saudi or Emirati money, $150 oil and the
--     desalination plants cost the United States heavily. Destroyed oil is
--     out for years. Every option is bad: the score is relative and the
--     epilogue names the side that lost less.
--
-- TUNING: every point value is in PEN and the oil model is oil_price(),
-- both at the top of CORE. Rebuild after editing.
--
-- Timing uses UnitRemainsInArea + TD on the static Diego Garcia airfield
-- (RAG 5): a backstop at T+60s opens the scenario (ScenLoaded does not
-- fire on reset), then one clock event per hour runs the engine.
-- State lives only in the keystore, so save, reload and PBEM are safe.
-- Every embedded script carries its own helpers: CMO runs each one in a
-- fresh chunk and console globals do not survive a reload.
--
-- Bridge/LLM control: set keystore eds_ctl_<side> = LLM; the decision
-- actions then read eds_ans_<side> (YES/NO/CANCEL) and eds_confirm_<side>
-- instead of opening a modal and write the question to eds_pending_<side>.
-- ============================================================
local g = function(f) local o, r = pcall(f) if o then return r end return nil end
local S = function(v) if v == nil then return "-" end return tostring(v) end
local E = function(tag)
  print("CMO_ERROR|FUNCTION=" .. S(_errfnc_) .. "|NUMBER=" .. S(_errnum_)
     .. "|MESSAGE=" .. S(_errmsg_) .. "|AT=" .. tag)
end
local function L(s) return (string.gsub(s, "\r?\n", "\r\n")) end
print("=== EDS 04 EVENTS + DECISIONS ===")

-- ------------------------------------------------------------------
-- CORE: prepended to every embedded script
-- ------------------------------------------------------------------
local CORE = [==[
local US, IR, IL, GC, HO, QU = "United States", "Iran", "Israel", "GCC", "Ansar Allah", "Qatar Uprising"
local HZ, IM = "Hezbollah", "Iraqi Militias"
-- TUNING (points are magnitudes; the code applies the sign)
local PEN = {
  fall      = { ["Saudi Arabia"] = 2500, ["UAE"] = 2000, ["Qatar"] = 1500, ["Kuwait"] = 1000, ["Bahrain"] = 800 },
  money     = { ["Saudi Arabia"] = 1000, ["UAE"] = 1000 },   -- Saudi and Emirati money leaves with the state
  city      = 1000, city_minor = 500,                         -- a city loses its water (alby's three are major)
  plant     = 400,                                            -- each desalination plant knocked out
  oil150    = 1000, oil200 = 1500,                            -- oil price thresholds
  emergency = 500,                                            -- elections suspended
  nuc_early = 300,                                            -- nuclear first use with the fleet untouched
  axis_us   = 200,                                            -- the war spreads to Lebanon, Iraq and the Red Sea
  cf_us     = 300,                                            -- ceasefire with the regime standing
  fall_ir   = 300, city_ir = 250, city_minor_ir = 100,        -- Iran is blamed for its neighbours' collapse
  oil150_ir = 100, oil200_ir = 200,
  axis_ir   = 100,                                            -- Lebanon and Iraq pay for joining
  r4_unprovoked = 300,                                        -- Iran hits Gulf economies before R3
  cf_ir     = 200,                                            -- gain: the regime survived
  plant_ir  = 50,                                             -- gain: leverage per plant
  collapse_idx = 0.6, collapse_delay = 7200,                  -- infrastructure share and delay before a state falls
}
local COUNTRIES = { "Saudi Arabia", "UAE", "Qatar", "Kuwait", "Bahrain" }
-- city, country, desalination plants that keep it alive, major, card text, epilogue line
local CITIES = {
  { "Riyadh", "Saudi Arabia", { "Ras Al-Khair", "Jubail" }, true,
    "Ras Al-Khair and Jubail are gone. Riyadh is a city of eight million in the desert with no water but what it has stored. The evacuation has begun on roads with no fuel.",
    "Riyadh, a capital of eight million in the desert, is being abandoned." },
  { "Doha", "Qatar", { "Ras Abu Fontas" }, true,
    "Ras Abu Fontas is gone. Doha has no water and no power for the air conditioning. In November that is survivable for days, not weeks. Doha is uninhabitable.",
    "Doha is uninhabitable." },
  { "Dubai", "UAE", { "Jebel Ali" }, true,
    "Jebel Ali is gone. Dubai has no water. The expatriates who make up nine tenths of the city are queuing at the airport and the border. Dubai is uninhabitable.",
    "Dubai is empty." },
  { "Abu Dhabi", "UAE", { "Taweelah" }, false,
    "Taweelah is gone. Abu Dhabi is on emergency rationing from tankers.", "Abu Dhabi lives on water trucks." },
  { "Kuwait City", "Kuwait", { "Az-Zour" }, false,
    "Az-Zour is gone. Kuwait City is on emergency rationing.", "Kuwait City is half empty." },
  { "Manama", "Bahrain", { "Al Hidd" }, false,
    "Al Hidd is gone. Manama is on emergency rationing.", "Manama is on rationing and riots." },
  { "Jeddah", "Saudi Arabia", { "Shoaiba" }, false,
    "Shoaiba is gone. Jeddah, Mecca and Taif have lost their main water supply.", "Jeddah and Mecca are without their water supply." },
}
local function kv(k) local ok, v = pcall(ScenEdit_GetKeyValue, k) if not ok or v == nil then return "" end return tostring(v) end
local function setkv(k, v) pcall(ScenEdit_SetKeyValue, k, tostring(v)) end
local function num(k) return tonumber(kv(k)) or 0 end
local function now() local ok, t = pcall(ScenEdit_CurrentTime) if ok then return tonumber(t) or 0 end return 0 end
local function istr(x) return string.format("%d", math.floor(tonumber(x) or 0)) end
local function elapsed() return now() - num("eds_t0") end
local function since(k) local v = num(k) if v <= 0 then return -1 end return now() - v end
local function score(side, d, why)
  local s = 0
  local ok, v = pcall(ScenEdit_GetScore, side)
  if ok then s = tonumber(v) or 0 end
  pcall(ScenEdit_SetScore, side, s + d, why)
end
local function once(id) if kv("eds_once_" .. id) == "1" then return false end setkv("eds_once_" .. id, "1") return true end
local function posture(a, b, p) pcall(ScenEdit_SetSidePosture, a, b, p) end
local function both(a, b, p) posture(a, b, p) posture(b, a, p) end
local function activate(side, m, on) pcall(ScenEdit_SetMission, side, m, { isactive = (on ~= false) }) end
local function mdoc(side, m, t) pcall(ScenEdit_SetDoctrine, { side = side, mission = m }, t) end
local function sdoc(side, t) pcall(ScenEdit_SetDoctrine, { side = side }, t) end
local function getu(side, name)
  local ok, u = pcall(ScenEdit_GetUnit, { side = side, unitname = name })
  if ok then return u end
  return nil
end
local function rung(r) return kv("eds_" .. r) end
local function setrung(r, v) setkv("eds_" .. r, v) setkv("eds_" .. r .. "_t", istr(now())) end
local function count(k, d) setkv("eds_cnt_" .. k, istr(num("eds_cnt_" .. k) + (d or 1))) end
-- random numbers: re-seeded from game time and a keystore counter, so a fresh
-- chunk never repeats the same sequence; roll() decides once and remembers
local function reseed()
  local c = num("eds_rng") + 1
  setkv("eds_rng", istr(c))
  pcall(math.randomseed, (math.floor(now()) % 1000003) * 31 + c * 7919)
end
local function rnd() reseed() return math.random() end
local function roll(id, p)
  local k = "eds_roll_" .. id
  local v = kv(k)
  if v == "" then v = (rnd() < p) and "Y" or "N" setkv(k, v) end
  return v == "Y"
end
-- ---------- windows (the pattern of Surovikin's Return) ----------
-- Every card goes to the side's message log as text. For the side at this
-- computer it also opens an HTML window with its photograph
-- (UI_CallAdvancedHTMLDialog; a plain box where that is missing). The windows
-- raised during one script run are shown together at the end of the run
-- (flush), so one hour of events or one decision and its results is one
-- window. eds_popups = 'off' (Special Actions > POPUPS) keeps everything in
-- the log; eds_pics = 'off' leaves the photographs out.
local VERSION = "Election Day Surprise, 26 Oct 2026 build 5"
local PICS = {
  axis = { "Smoke over Haifa after a rocket fired from Lebanon hit a hospital, August 2006.", "Photo: tomer.gabel, CC BY-SA 2.0, via Wikimedia Commons." },
  base_hit = { "Damage at Al Asad Air Base, Iraq, after the Iranian ballistic missile strike of 8 January 2020.", "Photo: Spc. Derek Mustard, US Army, public domain, via Wikimedia Commons." },
  carrier_hit = { "The destroyer USS Rupertus stands by the burning carrier USS Forrestal in the Gulf of Tonkin, 29 July 1967.", "Photo: US Navy, public domain, via Wikimedia Commons." },
  ceasefire = { "American and Iranian negotiators across the table at the nuclear talks in Vienna, July 2014.", "Photo: US Department of State, public domain, via Wikimedia Commons." },
  city_dry = { "Galveston residents queue for water, ice and food at a distribution point after Hurricane Ike, 14 September 2008.", "Photo: Patsy Lynch, FEMA, public domain, via Wikimedia Commons." },
  collapse = { "Protesters fill Tahrir Square in Baghdad at night, 30 October 2019.", "Photo: Revoulation2019, CC BY-SA 4.0, via Wikimedia Commons." },
  emergency = { "Georgia National Guard soldiers at the US Capitol before the inauguration, 20 January 2021.", "Photo: Georgia National Guard, public domain, via Wikimedia Commons." },
  epilogue = { "The clock tower square in Raqqa, Syria, after the battle for the city, September 2017.", "Photo: VOA, public domain, via Wikimedia Commons." },
  il_strike = { "An Israeli Air Force F-15I Ra'am of 69 Squadron takes off from Hatzerim into the sunset, June 2015.", "Photo: Oren Rozen, CC BY-SA 3.0, via Wikimedia Commons." },
  intro_ir = { "A Kheibar Shekan ballistic missile on show in Tehran on Quds Day, April 2022.", "Photo: M. Sadegh Nikgostar, Fars News Agency, CC BY 4.0, via Wikimedia Commons." },
  intro_us = { "The White House at night, May 2011.", "Photo: Rob Young, CC BY 2.0, via Wikimedia Commons." },
  pickaxe = { "A GBU-57 Massive Ordnance Penetrator, the only bomb made for targets like Pickaxe Mountain, in a US Air Force photograph released in May 2023.", "Photo: US Air Force, public domain, via Wikimedia Commons." },
  r1_strike = { "A B-2 Spirit behind the boom of a KC-135 tanker over Missouri, 27 June 2023.", "Photo: Senior Airman Mark Sulaica, US Air Force, public domain, via Wikimedia Commons." },
  r2_salvo = { "An Iranian Sejjil ballistic missile is launched, November 2008.", "Photo: Vahid Reza Alaei, Fars News Agency, CC BY 4.0, via Wikimedia Commons." },
  r3_energy = { "Fire at the Iraqi Khawr Al Amaya oil terminal in the northern Gulf, 26 May 2006.", "Photo: US Navy, public domain, via Wikimedia Commons." },
  r4_oil = { "Oil well fires south of Kuwait City, seen from a Black Hawk helicopter, March 1991.", "Photo: EdJF, CC BY-SA 4.0, via Wikimedia Commons." },
  r4_water = { "Thermal power stations on the coast near Jebel Ali, Dubai, February 2009.", "Photo: Bjoertvedt, CC BY-SA 3.0, via Wikimedia Commons." },
  r6_fleet = { "IRGC Navy speedboats close on US Navy ships in the northern Gulf, 15 April 2020.", "Photo: US Naval Forces Central Command, public domain, via Wikimedia Commons." },
  r7_nuclear = { "Two F-15E Strike Eagles on the flight line at sunset, Mountain Home Air Force Base, December 2010.", "Photo: Senior Airman Debbie Lockhart, US Air Force, public domain, via Wikimedia Commons." },
  r8_telaviv = { "Damage from an Iranian missile in Tel Aviv, July 2025.", "Photo: Vcohen, CC BY-SA 4.0, via Wikimedia Commons." },
  r9_jericho = { "The Castle Romeo nuclear test, 11 megatons, Bikini Atoll, 27 March 1954.", "Photo: US government, public domain, via Wikimedia Commons." },
  standdown = { "A B-2 Spirit at sunset on the flight line at Andersen Air Force Base, Guam, September 2003.", "Photo: Airman 1st Class Nick Martin, US Air Force, public domain, via Wikimedia Commons." },
  tehran = { "Tehran and the Milad Tower at night.", "Photo: Bahador, CC BY-SA 2.0, via Wikimedia Commons." },
  uc1_qatar = { "The Doha skyline at night from the dhow harbour, January 2023.", "Photo: Zairon, CC BY 4.0, via Wikimedia Commons." },
  uc2_houthi = { "Houthi supporters protest against Saudi-led air strikes in Sanaa, September 2015.", "Photo: Henry Ridgwell, VOA, public domain, via Wikimedia Commons." },
  uc3_oil = { "Petrol prices at a station in Eugene, Oregon, June 2022.", "Photo: Rick Obst, CC BY 2.0, via Wikimedia Commons." },
  uc4_mecca = { "Pilgrims at the Masjid al-Haram in Mecca at night, September 2012.", "Photo: Basheer Olakara, CC BY 2.0, via Wikimedia Commons." },
  uc_uae = { "Dubai at night with the Burj Khalifa at the centre.", "Photo: Zaib Azhar, CC0, via Wikimedia Commons." },
  ep_standdown = { "The dome of the United States Capitol near sunrise, August 2020.", "Photo: APK, CC BY-SA 4.0, via Wikimedia Commons." },
  ep_ceasefire = { "The Mutrah Corniche in Muscat by moonlight, March 2013.", "Photo: Omar AV, CC BY 3.0, via Wikimedia Commons." },
  ep_nuclear = { "Hiroshima two months after the atomic bombing, October 1945 (part of a panorama).", "Photo: Hayashi Shigeo, public domain, via Wikimedia Commons." },
  ep_gulf = { "Oil well fires outside Kuwait City after Operation Desert Storm, 21 March 1991.", "Photo: Tech. Sgt. David McLeod, US Air Force, public domain, via Wikimedia Commons." },
}
local POP = {}
local function clean(v) return string.lower((string.gsub(tostring(v or ""), "^%s*(.-)%s*$", "%1"))) end
-- game time as Gulf local time (UTC+3): 01 Nov 2026 0301 GULF
local function stamp()
  local t = now() + 3 * 3600 - 1793491200
  local d = math.floor(t / 86400)
  local x = t - d * 86400
  return string.format("%02d Nov 2026 %02d%02d GULF", 1 + d, math.floor(x / 3600), math.floor((x % 3600) / 60))
end
local function player_side()
  local ok, ps = pcall(ScenEdit_PlayerSide)
  if not ok or ps == nil then return "" end
  if type(ps) == "string" then return ps end
  local ok2, n = pcall(function() return ps.name end)
  if ok2 and n ~= nil then return tostring(n) end
  return tostring(ps)
end
local function is_player(side) return player_side() == side end
local function is_llm(side) return kv("eds_ctl_" .. side) == "LLM" end
local function is_ai(side)
  local ctl = kv("eds_ctl_" .. side)
  if ctl == "AI" then return true end
  if ctl == "HUMAN" or ctl == "LLM" then return false end
  if kv("eds_mode") == "PBEM" then return false end
  local okh, hum = pcall(ScenEdit_GetSideIsHuman, side)
  if okh and hum == false then return true end
  if kv("eds_mode") == "SOLO" then
    local ps = player_side()
    if ps ~= "" and ps ~= side then return true end
  end
  return false
end
local function popups_on() return clean(kv("eds_popups")) ~= "off" end
local function plain(html)
  local x = tostring(html or "")
  x = string.gsub(x, "<[Bb][Rr]%s*/?>", "\n")
  x = string.gsub(x, "<[Hh][Rr]%s*/?>", "\n")
  x = string.gsub(x, "<[^>]+>", "")
  x = string.gsub(x, "&nbsp;", " ")
  x = string.gsub(x, "&amp;", "&")
  x = string.gsub(x, "\n\n\n+", "\n\n")
  return x
end
local function strip_pic(html) return (string.gsub(tostring(html or ""), "@@PIC:[%w_]+@@", "")) end
local function pic_html(key)
  local p = PICS[key]
  local src = kv("eds_img_" .. tostring(key))
  if p == nil or string.sub(src, 1, 11) ~= "data:image/" then return "" end
  return '<img src="' .. src .. '" width="560" alt="' .. p[1] .. '"><br><span style="font-size:85%"><i>'
    .. p[1] .. " " .. p[2] .. "</i></span><br><br>"
end
-- the first photograph of a window is shown; any later ones are left out
local function with_pic(html)
  html = tostring(html or "")
  if clean(kv("eds_pics")) == "off" then return strip_pic(html) end
  local i, j, key = string.find(html, "@@PIC:([%w_]+)@@")
  if i == nil then return html end
  return string.sub(html, 1, i - 1) .. pic_html(key) .. strip_pic(string.sub(html, j + 1))
end
-- an HTML window with named buttons: the button pressed (nil if it cannot be
-- read) and whether the window opened at all
local function window(title, html, buttons)
  if _G["UI_CallAdvancedHTMLDialog"] == nil then return nil, false, "no HTML window on this build" end
  local r = nil
  local ok, e = pcall(function() r = UI_CallAdvancedHTMLDialog(title, with_pic(html), buttons) end)
  if not ok then return nil, false, "HTML window error " .. tostring(e) end
  local p = r
  if type(r) == "table" or type(r) == "userdata" then
    p = nil
    pcall(function() p = r["pressed"] end)
  end
  return p, true, type(r) .. " " .. tostring(p)
end
-- the button pressed, as CMO returns it: its name ('Yes'), its number
-- (6 = Yes, 7 = No, 2 = Cancel) or true/false. nil when it cannot be read, so
-- an unread answer is never taken for a real one.
local function button(b, style)
  if b == true then return "YES" end
  if b == false then return "NO" end
  local n, w = tonumber(b), {}
  for x in string.gmatch(string.upper(tostring(b)), "%a+") do w[x] = true end
  if n == 6 or w.YES or w.VBYES then return "YES" end
  if n == 7 or w.NO or w.VBNO then return "NO" end
  if n == 2 or w.CANCEL or w.VBCANCEL then return (style == 4) and "NO" or "CANCEL" end
  return nil
end
local function popup(html, title)
  title = title or string.match(tostring(html), "<b>(.-)</b>") or "Election Day Surprise"
  local _, shown = window(title, html .. "<br><br><i>" .. VERSION .. "</i>", { "OK" })
  if not shown then pcall(ScenEdit_MsgBox, plain(strip_pic(html)) .. "\n\n[" .. VERSION .. "]", 0) end
end
-- log only
local function note(side, html) pcall(ScenEdit_SpecialMessage, side, strip_pic(html)) end
-- log, and a window for the side at this computer
local function msg(side, html)
  note(side, html)
  if popups_on() and is_player(side) and not is_llm(side) then POP[#POP + 1] = html end
end
local function msgall(html) msg(US, html) msg(IR, html) end
-- R1 second wave (eds_w2, released at eds_w2_t): the B-2 and F-15E strikes go 30 to 45 minutes after
-- the air defence strike. Held only for a computer President (or a human one with eds_stage_human = 1).
-- Called by the fuel watchdog (every minute) and by the hourly clock.
local function wave2_release()
  local w2 = kv("eds_w2")
  if w2 == "" or kv("eds_end") == "1" or num("eds_w2_t") <= 0 or now() < num("eds_w2_t") then return end
  setkv("eds_w2", "")
  for m in string.gmatch(w2, "[^|]+") do
    pcall(ScenEdit_SetDoctrine, { side = US, mission = m }, { weapon_control_status_air = 0, weapon_control_status_surface = 0,
      weapon_control_status_subsurface = 0, weapon_control_status_land = 0 })
    pcall(ScenEdit_SetMission, US, m, { isactive = true })
    if num("eds_mact_" .. m) <= 0 then setkv("eds_mact_" .. m, istr(now())) end
  end
  note(US, "<b>R1 // SECOND WAVE</b><br>" .. (string.gsub(w2, "|", ", ")) .. " released after the air defence strike.")
end
local function flush()
  if #POP == 0 then return end
  local list = POP
  POP = {}
  local title = string.match(tostring(list[1]), "<b>(.-)</b>") or "Election Day Surprise"
  if #list > 1 then title = title .. " (and " .. #list - 1 .. " more)" end
  popup(table.concat(list, "<hr>"), title)
end
local function card(title, key, cap, body)
  return "<b>" .. title .. "</b><br><i>" .. stamp() .. "</i><br><br>@@PIC:" .. tostring(key) .. "@@" .. body
end
-- the question under the card: 'YES = ...' lines with the button in bold
local function question_html(question)
  local o = {}
  for l in string.gmatch(tostring(question) .. "\n", "(.-)\n") do
    local k, rest = string.match(l, "^(%u+)%s*=%s*(.*)$")
    if k then o[#o + 1] = "<b>" .. k .. "</b> = " .. rest
    elseif l ~= "" then o[#o + 1] = "<b>" .. l .. "</b><br>" end
  end
  return table.concat(o, "<br>")
end
-- the decision window itself (window, then a message box, then a plain dialog).
-- What CMO returned is kept in eds_box_raw_<side> (shown in SITREP). nil when
-- nothing can be read: the decision then holds and the window says so.
local function ask(side, id, question, style, html)
  style = style or 3
  local buttons = (style == 4) and { "Yes", "No" } or { "Yes", "No", "Cancel" }
  local raw = id .. ":"
  local title = string.match(tostring(html or ""), "<b>(.-)</b>") or id
  local p, shown, how = window(title, (html or "") .. "<hr>" .. question_html(question) .. "<br><br><i>" .. VERSION .. "</i>", buttons)
  local r = button(p, style)
  raw = raw .. " window " .. (shown and ("gave " .. how) or ("not shown (" .. how .. ")"))
  if r == nil then
    local b = nil
    pcall(function() b = ScenEdit_MsgBox(question .. "\n\n[" .. VERSION .. "]", style) end)
    r = button(b, style)
    raw = raw .. "; box gave " .. type(b) .. " " .. tostring(b)
  end
  if r == nil and _G["UI_CallAdvancedDialog"] ~= nil then
    local p2 = nil
    pcall(function() p2 = UI_CallAdvancedDialog("Election Day Surprise: " .. id, question, buttons) end)
    r = button(p2, style)
    raw = raw .. "; dialog gave " .. type(p2) .. " " .. tostring(p2)
  end
  if r == nil then
    raw = raw .. "; NOT READ"
    POP[#POP + 1] = "<b>ANSWER NOT READ</b><br>The answer could not be read (" .. raw .. "). Nothing was changed. Please send this line to the scenario author."
  else
    raw = raw .. ", read as " .. r
  end
  setkv("eds_box_raw_" .. side, stamp() .. " " .. raw)
  return r
end
-- an information window (a refused decision, the SITREP)
local function tell(side, text)
  if is_llm(side) then setkv("eds_pending_" .. side, text) return end
  local html = string.gsub(tostring(text), "\n", "<br>")
  local first = string.match(html, "^(.-)<br>") or html
  popup("<b>" .. first .. "</b>" .. string.sub(html, #first + 1), first)
end
-- a decision: "YES", "NO", "CANCEL", or "NONE" when the answer could not be read
local function choose(side, html, q, ai_default, id)
  if is_llm(side) then
    if html ~= nil and html ~= "" then note(side, html) end
    local a = kv("eds_ans_" .. side)
    setkv("eds_ans_" .. side, "")
    if a == "YES" or a == "NO" or a == "CANCEL" then setkv("eds_pending_" .. side, "") return a end
    setkv("eds_pending_" .. side, q)
    return "CANCEL"
  end
  if is_ai(side) then
    if html ~= nil and html ~= "" then note(side, html) end
    return ai_default
  end
  if html ~= nil and html ~= "" then note(side, html) end
  local r = ask(side, id or "DECISION", q, 3, html)
  return r or "NONE"
end
-- a second Yes/No before an order that cannot be recalled
local function confirm(side, q, ai_default)
  if is_llm(side) then
    local a = kv("eds_confirm_" .. side)
    setkv("eds_confirm_" .. side, "")
    return a == "YES"
  end
  if is_ai(side) then return ai_default == true end
  return ask(side, "CONFIRM", q, 4, "<b>CONFIRM</b><br><br>") == "YES"
end
local function reassert()
  local war = kv("eds_war") == "1"
  both(US, IL, "F") both(US, GC, "F")
  both(IR, HO, "F") both(IR, HZ, "F") both(IR, IM, "F") both(HZ, IM, "F") both(HO, HZ, "F") both(HO, IM, "F")
  both(US, IR, war and "H" or "U") both(IL, IR, war and "H" or "U")
  if kv("eds_gcc_hostile") == "1" then posture(GC, IR, "H") end
  if kv("eds_iran_vs_gcc") == "1" then posture(IR, GC, "H") end
  if kv("eds_axis") == "1" then
    both(HZ, US, "H") both(HZ, IL, "H") both(IM, US, "H") both(IM, IL, "H") both(HO, US, "H") both(HO, IL, "H")
  end
  if kv("eds_houthi") == "1" then both(HO, GC, "H") end
  if kv("eds_uprising") == "1" then both(QU, US, "H") both(QU, GC, "H") end
end
-- oil: a game model, not a market quote. Destroyed capacity is permanent.
local function oil_price()
  local p = 82
  if kv("eds_war") == "1" then p = p + 8 end            -- war premium
  p = p + num("eds_oil_dmg")                            -- destroyed capacity (weights in DATC.oilw)
  if kv("eds_axis") == "1" then p = p + 5 end           -- Bab el-Mandeb closed
  if kv("eds_r4") ~= "" then p = p + 10 end             -- Iran declares war on Gulf energy
  if kv("eds_strait") == "1" then p = p + 25 end        -- Hormuz closed (R6)
  if kv("eds_nuclear") == "1" then p = p + 15 end
  return p
end
local function oil_check()
  local p = oil_price()
  if p > num("eds_oil_peak") then setkv("eds_oil_peak", istr(p)) end
  if p >= 150 and once("oil150") then
    score(US, -PEN.oil150, "oil at 150 dollars") score(IR, -PEN.oil150_ir, "oil at 150 dollars")
    msgall(card("OIL AT " .. istr(p) .. " DOLLARS", "uc3_oil", "Trading floor, Singapore",
      "Brent has passed 150 dollars. American gasoline is above six dollars a gallon two days before the election. Airlines are grounding flights, "
      .. "Asian refiners are rationing and the Federal Reserve has called an emergency meeting. Every economist on television is saying the same word: recession."))
  end
  if p >= 200 and once("oil200") then
    score(US, -PEN.oil200, "oil at 200 dollars") score(IR, -PEN.oil200_ir, "oil at 200 dollars")
    msgall(card("OIL AT " .. istr(p) .. " DOLLARS", "uc3_oil", "Trading floor, Singapore",
      "Brent has passed 200 dollars. About a fifth of the world's oil is off the market and no tanker will sail the Gulf at any insurance price. "
      .. "The Strategic Petroleum Reserve cannot cover the gap. China is rationing fuel. This is a global depression."))
  end
end
]==]

-- generated from the validated spec: target groups, mission groups, dispersal sites
local DATA_TG = [==[
local DATA = {}
DATA.tg = {
  ["US_BASES"] = { "Al Udeid AB", "Al Dhafra AB", "Prince Sultan AB", "Ali Al Salem AB", "Ahmed Al Jaber AB", "Muwaffaq Salti AB", "CENTCOM Forward HQ", "NSA Bahrain 5th Fleet HQ", "NSA Bahrain Port", "Camp Arifjan HQ", "Camp Buehring", "Patriot Al Udeid", "Patriot Al Dhafra", "Patriot Prince Sultan", "Patriot Ali Al Salem", "Patriot Camp Arifjan", "Patriot Muwaffaq Salti", "Patriot NSA Bahrain", "THAAD Prince Sultan", "RADR Team Al Udeid", "RADR Team Al Dhafra", "RADR Team Prince Sultan", "RADR Team Ali Al Salem", "RADR Team Muwaffaq Salti" },
  ["US_BASES_LIMITED"] = { "Al Udeid AB", "Ali Al Salem AB", "NSA Bahrain 5th Fleet HQ" },
  ["MILITIA_TGTS"] = { "Ali Al Salem AB", "Ahmed Al Jaber AB", "Muwaffaq Salti AB", "Camp Arifjan HQ", "Camp Buehring" },
  ["ISRAEL_MIL"] = { "THAAD Nevatim (US Army)", "Nevatim AB", "Hatzerim AB", "Ramon AB", "Tel Nof AB", "Ramat David AB", "Arrow 3 Palmachim", "Arrow 3 Negev", "David's Sling Center", "David's Sling North", "Iron Dome Tel Aviv North", "Iron Dome Tel Aviv South", "Iron Dome Haifa", "Iron Dome Beersheba", "Iron Dome Galilee", "Patriot Israel Center", "Kirya IDF HQ Tel Aviv" },
  ["FLEET_CVN"] = { "CVN-73 George Washington", "CVN-77 George H.W. Bush", "CVN-71 Theodore Roosevelt" },
  ["FLEET_ESCORTS"] = { "CG-62 Robert Smalls", "DDG-119 Delbert D. Black", "DDG-116 Thomas Hudner", "DDG-113 John Finn", "DDG-87 Mason", "DDG-88 Preble", "DDG-125 Jack H. Lucas", "DDG-85 McCampbell", "DDG-91 Pinckney", "LPD-28 Fort Lauderdale", "DDG-79 Oscar Austin", "LPD-29 Richard M. McCool Jr.", "DDG-103 Truxtun", "DDG-81 Winston S. Churchill", "T-AO 205 John Lewis" },
  ["FLEET_DECKS"] = { "LHA-7 Tripoli", "LHD-4 Boxer", "LHD-8 Makin Island" },
  ["RED_SEA"] = { "DDG-72 Mahan", "DDG-51 Arleigh Burke" },
  ["IRAN_AIRBASES"] = { "Isfahan 8th TFB", "Hamadan 3rd TFB", "Tabriz 2nd TFB", "Bushehr 6th TFB", "Bandar Abbas 9th TFB", "Shiraz 7th TFB", "Dezful 4th TFB" },
  ["NUKE_SITES"] = { "Pickaxe Mountain Portal North", "Pickaxe Mountain Portal South", "Natanz FEP", "Fordow FFEP", "Isfahan UCF" },
  ["PICKAXE"] = { "Pickaxe Mountain Portal North", "Pickaxe Mountain Portal South" },
  ["MISSILE_FORCE"] = { "IRGC HQ Tehran", "Khatam al-Anbiya Central HQ", "IRGC Aerospace Force HQ", "Kheibar Shekan Bn Kermanshah", "Kheibar Shekan Bn Tabriz", "Emad-3 Bn Khorramabad", "Fattah-1 Bn Tabriz", "Kermanshah Missile City", "Khorramabad Missile City", "Missile Storage Kermanshah", "Missile Storage Khorramabad", "Missile Storage Shiraz" },
  ["IRGC_C2"] = { "IRGC HQ Tehran", "Khatam al-Anbiya Central HQ", "IRGC Aerospace Force HQ", "Najm-802 Radar Bandar Abbas", "Najm-802 Radar Bushehr", "Ghadir OTH Radar Garmsar", "Rezonans Radar Tehran", "Bandar Abbas Naval Base", "Bandar Abbas Sub Pens" },
  ["TEHRAN"] = { "IRGC HQ Tehran", "Khatam al-Anbiya Central HQ", "IRGC Aerospace Force HQ", "Tehran Government District", "Tehran Center", "Tehran Grid Node" },
  ["COUNTERFORCE"] = { "Kermanshah Missile City", "Khorramabad Missile City" },
  ["COASTAL_ASHM"] = { "Khalij Fars Bn Bandar Abbas", "Khalij Fars Bn Jask", "Khalij Fars Bn Chabahar", "Zolfaghar Basir Bn Minab", "Zolfaghar Basir Bn Kerman", "Hormuz-2 Bn Bandar Abbas", "Abu Mahdi Bn Jask", "Abu Mahdi Bn Bushehr", "Ghader Bn Qeshm", "Ghader Bn Sirik", "Ghader Bn Bandar Lengeh" },
  ["AIR_DEFENSE"] = { "Bavar-373 Tehran", "Bavar-373 Isfahan", "Bavar-373 Bushehr", "S-300PMU2 Natanz", "S-300PMU2 Fordow", "Khordad-15 Bandar Abbas", "Khordad-15 Ahvaz", "Khordad-15 Kermanshah", "Khordad-3 Bn Tabriz", "Khordad-3 Bn Shiraz", "Najm-802 Radar Bandar Abbas", "Najm-802 Radar Bushehr", "Ghadir OTH Radar Garmsar", "Rezonans Radar Tehran" },
  ["IRAN_ENERGY"] = { "Kharg Island Tanks North", "Kharg Island Tanks South", "Kharg Island Terminal", "Abadan Refinery", "Bandar Abbas Refinery", "Isfahan Refinery", "South Pars Gas Complex", "Damavand Power Plant", "Bandar Abbas Power Plant", "Tehran Grid Node" },
  ["KHARG"] = { "Kharg Island Tanks North", "Kharg Island Tanks South", "Kharg Island Terminal" },
  ["IRAN_NAVY"] = { "76 Jamaran", "78 Deylaman", "FS 313-01 Shahid Soleimani", "C 110-4 Shahid Bagheri", "441 Makran" },
  ["HOUTHI_ISRAEL"] = { "Ramon AB", "Eilat Port" },
  ["ISRAEL_NORTH"] = { "Ramat David AB", "David's Sling North", "Iron Dome Tel Aviv North", "Iron Dome Haifa", "Iron Dome Galilee", "Orot Rabin Power Station", "Haifa Bazan Refinery", "Northern Command HQ Safed" },
  ["ISRAEL_CITY"] = { "Kirya IDF HQ Tel Aviv", "Tel Aviv Center", "Reading Power Station", "Orot Rabin Power Station", "Haifa Bazan Refinery", "Sorek Desalination" },
  ["GCC_OIL"] = { "Abqaiq Processing Plant", "Abqaiq Tank Farm", "Ras Tanura Refinery", "Ras Tanura Terminal", "Juaymah Terminal", "East-West Pipeline PS-1", "East-West Pipeline PS-3", "Khurais Field", "Shaybah Field", "Ruwais Refinery", "Fujairah Terminal", "Mina al-Ahmadi Refinery", "Sitra Refinery", "Ras Laffan LNG" },
  ["GCC_WATER"] = { "Ras Al-Khair Power and Desal", "Ras Al-Khair Desal Intake", "Jubail Power and Desal", "Jubail Desal Intake", "Jebel Ali Power and Desal", "Jebel Ali Desal Intake", "Taweelah Power and Desal", "Taweelah Desal Intake", "Ras Abu Fontas Power and Desal", "Ras Abu Fontas Desal Intake", "Az-Zour Power and Desal", "Az-Zour Desal Intake", "Al Hidd Power and Desal", "Al Hidd Desal Intake" },
  ["GCC_POWER"] = { "Riyadh PP9 Power Plant", "Riyadh Grid Node North", "Riyadh Grid Node South", "Dubai Grid Node", "Abu Dhabi Grid Node", "Kuwait Grid Node", "Doha Grid Node" },
  ["IRGCN_BOATS"] = { "IRGCN Peykaap III #1", "IRGCN Peykaap III #2", "IRGCN Peykaap III #3", "IRGCN Peykaap III #4", "IRGCN Peykaap III #5", "IRGCN Peykaap III #6", "IRGCN Peykaap III #7", "IRGCN Peykaap III #8", "IRGCN Heidar #1", "IRGCN Heidar #2", "IRGCN Heidar #3", "IRGCN Heidar #4", "IRGCN Heidar #5", "IRGCN Heidar #6" },
  ["DEEP_AD"] = { "Bavar-373 Tehran", "Bavar-373 Isfahan", "S-300PMU2 Natanz", "S-300PMU2 Fordow", "Khordad-15 Ahvaz", "Khordad-15 Kermanshah", "Khordad-3 Bn Tabriz", "Isfahan 8th TFB", "Hamadan 3rd TFB", "Tabriz 2nd TFB", "Dezful 4th TFB" },
  ["HOUTHI_SAUDI"] = { "Shoaiba Power and Desal", "Shoaiba Desal Intake", "Jizan Refinery", "Jeddah North Bulk Plant", "Jeddah Grid Node" },
}
DATA.family = {
  ["R1 DEAD"] = { "R1 DEAD AL DHAFRA", "R1 DEAD AL UDEID", "R1 DEAD CVW-5", "R1 DEAD CVW-7", "R1 DEAD CVW-9" },
  ["R1 NAVAL STRIKE"] = { "R1 NAVAL CVW-5", "R1 NAVAL CVW-7", "R1 NAVAL CVW-9" },
  ["R1 COASTAL ASHM"] = { "R1 COASTAL 31ST MEU", "R1 COASTAL 11TH MEU", "R1 COASTAL 13TH MEU" },
  ["R1 DEEP STRIKE"] = { "R1 DEEP STRIKE F-15E", "R1 DEEP STRIKE B-2" },
  ["R3 ENERGY STRIKE"] = { "R3 ENERGY F-15E", "R3 ENERGY CVW-5", "R3 ENERGY CVW-7", "R3 ENERGY CVW-9" },
  ["R1 IAF STRIKE"] = { "R1 IAF F-35I", "R1 IAF F-15I SDB", "R1 IAF F-15I GBU-28" },
  ["R2 SALVO GULF BASES"] = { "R2 SALVO GULF BASES", "R2 F-4E STRIKE" },
  ["R6 FLEET STRIKE"] = { "R6 FLEET STRIKE", "R6 SU-24 STRIKE" },
  ["R3 IAF ENERGY STRIKE"] = { "R3 IAF ENERGY STRIKE" },
}
DATA.reach = {
  ["R1 DEAD AL DHAFRA"] = { ["Bandar Abbas 9th TFB"] = true, ["Bavar-373 Bushehr"] = true, ["Bushehr 6th TFB"] = true, ["Khordad-15 Bandar Abbas"] = true, ["Khordad-3 Bn Shiraz"] = true, ["Najm-802 Radar Bandar Abbas"] = true, ["Najm-802 Radar Bushehr"] = true, ["Shiraz 7th TFB"] = true },
  ["R1 DEAD AL UDEID"] = { ["Bavar-373 Bushehr"] = true, ["Bushehr 6th TFB"] = true, ["Najm-802 Radar Bushehr"] = true },
  ["R1 DEAD CVW-5"] = { ["Bandar Abbas 9th TFB"] = true, ["Khordad-15 Bandar Abbas"] = true, ["Najm-802 Radar Bandar Abbas"] = true },
  ["R1 DEAD CVW-7"] = { ["Bandar Abbas 9th TFB"] = true, ["Khordad-15 Bandar Abbas"] = true, ["Najm-802 Radar Bandar Abbas"] = true },
  ["R1 DEAD CVW-9"] = { ["Bandar Abbas 9th TFB"] = true, ["Khordad-15 Bandar Abbas"] = true, ["Najm-802 Radar Bandar Abbas"] = true },
  ["R1 NAVAL CVW-5"] = { ["441 Makran"] = true, ["76 Jamaran"] = true, ["78 Deylaman"] = true, ["C 110-4 Shahid Bagheri"] = true, ["FS 313-01 Shahid Soleimani"] = true },
  ["R1 NAVAL CVW-7"] = { ["441 Makran"] = true, ["76 Jamaran"] = true, ["78 Deylaman"] = true, ["C 110-4 Shahid Bagheri"] = true, ["FS 313-01 Shahid Soleimani"] = true },
  ["R1 NAVAL CVW-9"] = { ["441 Makran"] = true, ["76 Jamaran"] = true, ["78 Deylaman"] = true, ["C 110-4 Shahid Bagheri"] = true },
  ["R1 COASTAL 31ST MEU"] = { ["Abu Mahdi Bn Jask"] = true, ["Ghader Bn Bandar Lengeh"] = true, ["Ghader Bn Qeshm"] = true, ["Ghader Bn Sirik"] = true, ["Hormuz-2 Bn Bandar Abbas"] = true, ["Khalij Fars Bn Bandar Abbas"] = true, ["Khalij Fars Bn Chabahar"] = true, ["Khalij Fars Bn Jask"] = true, ["Zolfaghar Basir Bn Minab"] = true },
  ["R1 COASTAL 11TH MEU"] = { ["Abu Mahdi Bn Bushehr"] = true, ["Ghader Bn Bandar Lengeh"] = true, ["Ghader Bn Qeshm"] = true },
  ["R1 COASTAL 13TH MEU"] = { ["Abu Mahdi Bn Jask"] = true, ["Ghader Bn Qeshm"] = true, ["Ghader Bn Sirik"] = true, ["Hormuz-2 Bn Bandar Abbas"] = true, ["Khalij Fars Bn Bandar Abbas"] = true, ["Khalij Fars Bn Chabahar"] = true, ["Khalij Fars Bn Jask"] = true, ["Zolfaghar Basir Bn Minab"] = true },
  ["R1 DEEP STRIKE F-15E"] = { ["Emad-3 Bn Khorramabad"] = true, ["Fattah-1 Bn Tabriz"] = true, ["Kermanshah Missile City"] = true, ["Kheibar Shekan Bn Kermanshah"] = true, ["Kheibar Shekan Bn Tabriz"] = true, ["Khorramabad Missile City"] = true, ["Missile Storage Kermanshah"] = true, ["Missile Storage Khorramabad"] = true },
  ["R3 ENERGY F-15E"] = { ["Abadan Refinery"] = true, ["Bandar Abbas Power Plant"] = true, ["Bandar Abbas Refinery"] = true, ["Isfahan Refinery"] = true, ["Kharg Island Tanks North"] = true, ["Kharg Island Tanks South"] = true, ["Kharg Island Terminal"] = true, ["South Pars Gas Complex"] = true },
  ["R3 ENERGY CVW-5"] = { ["Bandar Abbas Power Plant"] = true, ["Bandar Abbas Refinery"] = true },
  ["R3 ENERGY CVW-7"] = { ["Bandar Abbas Power Plant"] = true, ["Bandar Abbas Refinery"] = true },
  ["R3 ENERGY CVW-9"] = { ["Bandar Abbas Power Plant"] = true, ["Bandar Abbas Refinery"] = true },
  ["R1 IAF F-35I"] = { ["Emad-3 Bn Khorramabad"] = true, ["Fattah-1 Bn Tabriz"] = true, ["Kermanshah Missile City"] = true, ["Kheibar Shekan Bn Kermanshah"] = true, ["Kheibar Shekan Bn Tabriz"] = true, ["Khordad-15 Ahvaz"] = true, ["Khordad-15 Kermanshah"] = true, ["Khordad-3 Bn Tabriz"] = true, ["Khorramabad Missile City"] = true, ["Missile Storage Kermanshah"] = true, ["Missile Storage Khorramabad"] = true },
  ["R1 IAF F-15I SDB"] = { ["Bavar-373 Bushehr"] = true, ["Bavar-373 Isfahan"] = true, ["Bavar-373 Tehran"] = true, ["Emad-3 Bn Khorramabad"] = true, ["Fattah-1 Bn Tabriz"] = true, ["IRGC Aerospace Force HQ"] = true, ["IRGC HQ Tehran"] = true, ["Kermanshah Missile City"] = true, ["Khatam al-Anbiya Central HQ"] = true, ["Kheibar Shekan Bn Kermanshah"] = true, ["Kheibar Shekan Bn Tabriz"] = true, ["Khordad-15 Ahvaz"] = true, ["Khordad-15 Kermanshah"] = true, ["Khordad-3 Bn Tabriz"] = true, ["Khorramabad Missile City"] = true, ["Missile Storage Kermanshah"] = true, ["Missile Storage Khorramabad"] = true, ["Najm-802 Radar Bushehr"] = true, ["Rezonans Radar Tehran"] = true, ["S-300PMU2 Fordow"] = true, ["S-300PMU2 Natanz"] = true },
  ["R1 IAF F-15I GBU-28"] = { ["Kermanshah Missile City"] = true, ["Kheibar Shekan Bn Kermanshah"] = true, ["Khordad-15 Kermanshah"] = true, ["Missile Storage Kermanshah"] = true },
  ["R2 F-4E STRIKE"] = { ["Ahmed Al Jaber AB"] = true, ["Al Udeid AB"] = true, ["Ali Al Salem AB"] = true, ["CENTCOM Forward HQ"] = true, ["Camp Arifjan HQ"] = true, ["Camp Buehring"] = true, ["NSA Bahrain 5th Fleet HQ"] = true, ["NSA Bahrain Port"] = true, ["Patriot Al Udeid"] = true, ["Patriot Ali Al Salem"] = true, ["Patriot Camp Arifjan"] = true, ["Patriot NSA Bahrain"] = true, ["RADR Team Al Udeid"] = true, ["RADR Team Ali Al Salem"] = true },
  ["R6 SU-24 STRIKE"] = { ["CG-62 Robert Smalls"] = true, ["CVN-71 Theodore Roosevelt"] = true, ["CVN-73 George Washington"] = true, ["CVN-77 George H.W. Bush"] = true, ["DDG-103 Truxtun"] = true, ["DDG-113 John Finn"] = true, ["DDG-116 Thomas Hudner"] = true, ["DDG-119 Delbert D. Black"] = true, ["DDG-125 Jack H. Lucas"] = true, ["DDG-79 Oscar Austin"] = true, ["DDG-81 Winston S. Churchill"] = true, ["DDG-85 McCampbell"] = true, ["DDG-87 Mason"] = true, ["DDG-88 Preble"] = true, ["DDG-91 Pinckney"] = true, ["LHA-7 Tripoli"] = true, ["LHD-4 Boxer"] = true, ["LHD-8 Makin Island"] = true, ["LPD-28 Fort Lauderdale"] = true, ["LPD-29 Richard M. McCool Jr."] = true, ["T-AO 205 John Lewis"] = true },
  ["R3 IAF ENERGY STRIKE"] = { ["Abadan Refinery"] = true, ["Kharg Island Tanks North"] = true, ["Kharg Island Tanks South"] = true, ["Kharg Island Terminal"] = true },
}
DATA.tgside = {
  ["US_BASES"] = "United States",
  ["US_BASES_LIMITED"] = "United States",
  ["MILITIA_TGTS"] = "United States",
  ["ISRAEL_MIL"] = "United States",
  ["FLEET_CVN"] = "United States",
  ["FLEET_ESCORTS"] = "United States",
  ["FLEET_DECKS"] = "United States",
  ["RED_SEA"] = "United States",
  ["IRAN_AIRBASES"] = "Iran",
  ["NUKE_SITES"] = "Iran",
  ["PICKAXE"] = "Iran",
  ["MISSILE_FORCE"] = "Iran",
  ["IRGC_C2"] = "Iran",
  ["TEHRAN"] = "Iran",
  ["COUNTERFORCE"] = "Iran",
  ["COASTAL_ASHM"] = "Iran",
  ["AIR_DEFENSE"] = "Iran",
  ["IRAN_ENERGY"] = "Iran",
  ["KHARG"] = "Iran",
  ["IRAN_NAVY"] = "Iran",
  ["HOUTHI_ISRAEL"] = "Israel",
  ["ISRAEL_NORTH"] = "Israel",
  ["ISRAEL_CITY"] = "Israel",
  ["GCC_OIL"] = "GCC",
  ["GCC_WATER"] = "GCC",
  ["GCC_POWER"] = "GCC",
  ["HOUTHI_SAUDI"] = "GCC",
  ["IRGCN_BOATS"] = "Iran",
  ["DEEP_AD"] = "Iran",
}
DATA.grp = {
  ["R1_DEAD"] = { "Al Dhafra F-35A STRIKE #1", "Al Dhafra F-35A STRIKE #2", "Al Dhafra F-35A STRIKE #3", "Al Dhafra F-35A STRIKE #4", "Al Dhafra F-35A STRIKE #5", "Al Dhafra F-35A STRIKE #6", "Al Udeid F-16CM SEAD #1", "Al Udeid F-16CM SEAD #2", "Al Udeid F-16CM SEAD #3", "Al Udeid F-16CM SEAD #4", "Al Udeid F-16CM SEAD #5", "Al Udeid F-16CM SEAD #6", "CVW-5 F/A-18E SEAD #1", "CVW-5 F/A-18E SEAD #2", "CVW-5 VFA-147 F-35C STRIKE #1", "CVW-5 VFA-147 F-35C STRIKE #2", "CVW-5 EA-18G AARGM #1", "CVW-5 EA-18G AARGM #2", "CVW-5 EA-18G ECM", "CVW-7 F/A-18E SEAD #1", "CVW-7 F/A-18E SEAD #2", "CVW-7 EA-18G AARGM #1", "CVW-7 EA-18G AARGM #2", "CVW-7 EA-18G ECM", "CVW-9 F/A-18E SEAD #1", "CVW-9 F/A-18E SEAD #2", "CVW-9 VFA-97 F-35C STRIKE #1", "CVW-9 VFA-97 F-35C STRIKE #2", "CVW-9 EA-18G AARGM #1", "CVW-9 EA-18G AARGM #2", "CVW-9 EA-18G ECM" },
  ["R1_DEEP"] = { "Muwaffaq Salti F-15E JASSM #1", "Muwaffaq Salti F-15E JASSM #2", "Muwaffaq Salti F-15E JASSM #3", "Muwaffaq Salti F-15E JASSM #4", "Muwaffaq Salti F-15E JASSM #5", "Muwaffaq Salti F-15E JASSM #6", "Muwaffaq Salti F-15E JASSM #7", "Muwaffaq Salti F-15E JASSM #8", "Diego Garcia B-2A JASSM #1", "Diego Garcia B-2A JASSM #2" },
  ["R3_ENERGY"] = { "Prince Sultan F-15E GBU-28 #1", "Prince Sultan F-15E GBU-28 #2", "Prince Sultan F-15E GBU-28 #3", "Prince Sultan F-15E GBU-28 #4", "CVW-5 F/A-18F JSOW #1", "CVW-5 F/A-18F JSOW #2", "CVW-5 F/A-18F JSOW #3", "CVW-5 F/A-18F JSOW #4", "CVW-7 F/A-18F JSOW #1", "CVW-7 F/A-18F JSOW #2", "CVW-7 F/A-18F JSOW #3", "CVW-7 F/A-18F JSOW #4", "CVW-9 F/A-18F JSOW #1", "CVW-9 F/A-18F JSOW #2", "CVW-9 F/A-18F JSOW #3", "CVW-9 F/A-18F JSOW #4" },
  ["R7_NUC"] = { "Muwaffaq Salti F-15E NUC #1", "Muwaffaq Salti F-15E NUC #2" },
  ["R1_MOP"] = { "Diego Garcia B-2A MOP #1", "Diego Garcia B-2A MOP #2", "Diego Garcia B-2A MOP #3", "Diego Garcia B-2A MOP #4" },
  ["R1_TLAM"] = { "CG-62 Robert Smalls", "DDG-119 Delbert D. Black", "DDG-116 Thomas Hudner", "DDG-113 John Finn", "DDG-87 Mason", "DDG-88 Preble", "SSN-784 North Dakota", "SSN-774 Virginia" },
  ["R1_NAVAL"] = { "CVW-5 F/A-18E ASuW #1", "CVW-5 F/A-18E ASuW #2", "CVW-7 F/A-18E ASuW #1", "CVW-7 F/A-18E ASuW #2", "CVW-9 F/A-18E ASuW #1", "CVW-9 F/A-18E ASuW #2" },
  ["R3_TLAM"] = { "DDG-125 Jack H. Lucas", "DDG-85 McCampbell", "DDG-91 Pinckney" },
  ["R1_COASTAL"] = { "31st MEU F-35B STRIKE #1", "31st MEU F-35B STRIKE #2", "31st MEU F-35B STRIKE #3", "31st MEU F-35B STRIKE #4", "11th MEU F-35B STRIKE #1", "11th MEU F-35B STRIKE #2", "11th MEU F-35B STRIKE #3", "11th MEU F-35B STRIKE #4", "13th MEU F-35B STRIKE #1", "13th MEU F-35B STRIKE #2", "13th MEU F-35B STRIKE #3", "13th MEU F-35B STRIKE #4" },
  ["R6_FLEET"] = { "Bandar Abbas Su-24MK #1", "Bandar Abbas Su-24MK #2", "Bandar Abbas Su-24MK #3", "Bandar Abbas Su-24MK #4", "Bandar Abbas Su-24MK #5", "Bandar Abbas Su-24MK #6", "Khalij Fars Bn Bandar Abbas", "Khalij Fars Bn Jask", "Khalij Fars Bn Chabahar", "Zolfaghar Basir Bn Minab", "Zolfaghar Basir Bn Kerman", "Hormuz-2 Bn Bandar Abbas", "Abu Mahdi Bn Jask", "Abu Mahdi Bn Bushehr", "Ghader Bn Qeshm", "Ghader Bn Sirik", "Ghader Bn Bandar Lengeh" },
  ["R2_MASS"] = { "Bushehr F-4E #1", "Bushehr F-4E #2", "Bushehr F-4E #3", "Bushehr F-4E #4", "Bushehr F-4E #5", "Bushehr F-4E #6", "Kheibar Shekan Bn Kermanshah", "Kheibar Shekan Bn Tabriz", "Kheibar Shekan Bn Khorramabad", "Kheibar Shekan Bn Isfahan", "Emad-3 Bn Khorramabad", "Emad-3 Bn Shiraz", "Haj Qasem Bn Kermanshah", "Haj Qasem Bn Hamadan", "Fattah-1 Bn Tabriz", "Fattah-1 Bn Isfahan", "Dezful Bn Dezful", "Dezful Bn Ahvaz", "Hoveyzeh Bn Ahvaz", "Hoveyzeh Bn Bushehr", "Shahed-136 Bty Bandar Abbas", "Shahed-136 Bty Jask", "Shahed-136 Bty Bushehr", "Shahed-136 Bty Ahvaz", "Shahed-136 Bty Shiraz", "Shahed-136 Bty Kermanshah", "Shahed-238 Bty Isfahan", "Shahed-238 Bty Kerman" },
  ["R2_LIMITED"] = { "Zolfaghar Bn Bushehr", "Zolfaghar Bn Ahvaz", "Shahed-131 Bty Chabahar", "Shahed-131 Bty Bushehr" },
  ["R4_GCC"] = { "Kermanshah Missile City", "Khorramabad Missile City", "Ghadr-F Bn Shiraz", "Ghadr-F Bn Kerman", "Paveh Bty Bandar Abbas", "Paveh Bty Bushehr", "Shahed-136 Bty Lar", "Shahed-136 Bty Bandar Lengeh" },
  ["R8_ISRAEL"] = { "Khorramshahr-2 Bn Kermanshah", "Khorramshahr-2 Bn Semnan", "Fattah-2 Bn Kermanshah", "Fattah-2 Bn Tabriz", "Ghadr-F Bn Kermanshah", "Hoveyzeh Bn Kermanshah" },
  ["R6_NAVY"] = { "76 Jamaran", "78 Deylaman", "FS 313-01 Shahid Soleimani", "C 110-4 Shahid Bagheri", "441 Makran", "IRGCN Peykaap III #1", "IRGCN Peykaap III #2", "IRGCN Peykaap III #3", "IRGCN Peykaap III #4", "IRGCN Peykaap III #5", "IRGCN Peykaap III #6", "IRGCN Peykaap III #7", "IRGCN Peykaap III #8", "IRGCN Heidar #1", "IRGCN Heidar #2", "IRGCN Heidar #3", "IRGCN Heidar #4", "IRGCN Heidar #5", "IRGCN Heidar #6", "942 Ghadir #1", "942 Ghadir #2", "942 Ghadir #3", "942 Ghadir #4", "901 Taregh" },
  ["R1_IAF"] = { "Nevatim F-35I STRIKE #1", "Nevatim F-35I STRIKE #2", "Nevatim F-35I STRIKE #3", "Nevatim F-35I STRIKE #4", "Hatzerim F-15I SDB #1", "Hatzerim F-15I SDB #2", "Hatzerim F-15I SDB #3", "Hatzerim F-15I SDB #4", "Hatzerim F-15I GBU-28 #1", "Hatzerim F-15I GBU-28 #2", "Hatzerim F-15I GBU-28 #3", "Hatzerim F-15I GBU-28 #4" },
  ["R3_IAF"] = { "Hatzerim F-15I ENERGY #1", "Hatzerim F-15I ENERGY #2", "Hatzerim F-15I ENERGY #3", "Hatzerim F-15I ENERGY #4" },
  ["R9_JERICHO"] = { "Jericho 3 Plt Sdot Micha A", "Jericho 3 Plt Sdot Micha B" },
}
DATA.dispersal = {
  { "Kheibar Shekan Bn Kermanshah", 34.5500, 46.8000 },
  { "Kheibar Shekan Bn Tabriz", 37.7000, 46.9000 },
  { "Kheibar Shekan Bn Khorramabad", 33.1500, 48.7000 },
  { "Kheibar Shekan Bn Isfahan", 32.9500, 51.2000 },
  { "Emad-3 Bn Khorramabad", 33.2000, 48.0500 },
  { "Emad-3 Bn Shiraz", 29.8000, 52.3000 },
  { "Haj Qasem Bn Kermanshah", 34.1000, 47.6000 },
  { "Haj Qasem Bn Hamadan", 35.0500, 48.2000 },
  { "Fattah-1 Bn Tabriz", 38.4000, 45.9000 },
  { "Fattah-1 Bn Isfahan", 32.3000, 51.9000 },
  { "Dezful Bn Dezful", 32.6500, 48.7500 },
  { "Dezful Bn Ahvaz", 31.6000, 49.1000 },
  { "Hoveyzeh Bn Ahvaz", 31.5000, 48.4000 },
  { "Hoveyzeh Bn Bushehr", 29.3000, 51.3000 },
  { "Ghadr-F Bn Shiraz", 29.9000, 52.1000 },
  { "Ghadr-F Bn Kerman", 30.5000, 56.8000 },
}
]==]
-- generated: unit categories, ramp aircraft, repair teams, Gulf countries,
-- oil weights, desalination plants, host bases, infrastructure weights
local DATA_CAT = [==[
local DATC = {}
DATC.cat = {
  ["Al Udeid AB"] = "airbase",
  ["Al Dhafra AB"] = "airbase",
  ["Prince Sultan AB"] = "airbase",
  ["Ali Al Salem AB"] = "airbase",
  ["Ahmed Al Jaber AB"] = "airbase",
  ["Muwaffaq Salti AB"] = "airbase",
  ["Diego Garcia"] = "airbase_rear",
  ["CENTCOM Forward HQ"] = "hq",
  ["NSA Bahrain 5th Fleet HQ"] = "hq",
  ["NSA Bahrain Port"] = "port",
  ["Camp Arifjan HQ"] = "hq",
  ["Camp Buehring"] = "camp",
  ["82nd Abn Plt Al Udeid #1"] = "infantry",
  ["82nd Abn Plt Al Udeid #2"] = "infantry",
  ["82nd Abn Plt Kuwait #1"] = "infantry",
  ["82nd Abn Plt Kuwait #2"] = "infantry",
  ["Patriot Al Udeid"] = "usad",
  ["Patriot Al Dhafra"] = "usad",
  ["Patriot Prince Sultan"] = "usad",
  ["Patriot Ali Al Salem"] = "usad",
  ["Patriot Camp Arifjan"] = "usad",
  ["Patriot Muwaffaq Salti"] = "usad",
  ["Patriot NSA Bahrain"] = "usad",
  ["THAAD Prince Sultan"] = "usad",
  ["THAAD Nevatim (US Army)"] = "usad",
  ["RADR Team Al Udeid"] = "radr",
  ["RADR Team Al Dhafra"] = "radr",
  ["RADR Team Prince Sultan"] = "radr",
  ["RADR Team Ali Al Salem"] = "radr",
  ["RADR Team Muwaffaq Salti"] = "radr",
  ["CVN-73 George Washington"] = "cvn",
  ["CG-62 Robert Smalls"] = "escort",
  ["DDG-119 Delbert D. Black"] = "escort",
  ["DDG-116 Thomas Hudner"] = "escort",
  ["CVN-77 George H.W. Bush"] = "cvn",
  ["DDG-113 John Finn"] = "escort",
  ["DDG-87 Mason"] = "escort",
  ["DDG-88 Preble"] = "escort",
  ["CVN-71 Theodore Roosevelt"] = "cvn",
  ["DDG-125 Jack H. Lucas"] = "escort",
  ["DDG-85 McCampbell"] = "escort",
  ["DDG-91 Pinckney"] = "escort",
  ["LHA-7 Tripoli"] = "deck",
  ["LPD-28 Fort Lauderdale"] = "amphib",
  ["DDG-79 Oscar Austin"] = "escort",
  ["LHD-4 Boxer"] = "deck",
  ["LPD-29 Richard M. McCool Jr."] = "amphib",
  ["DDG-103 Truxtun"] = "escort",
  ["LHD-8 Makin Island"] = "deck",
  ["DDG-81 Winston S. Churchill"] = "escort",
  ["DDG-72 Mahan"] = "escort",
  ["DDG-51 Arleigh Burke"] = "escort",
  ["SSN-784 North Dakota"] = "ssn",
  ["SSN-774 Virginia"] = "ssn",
  ["T-AO 205 John Lewis"] = "auxiliary",
  ["Isfahan 8th TFB"] = "ir_airbase",
  ["Hamadan 3rd TFB"] = "ir_airbase",
  ["Tabriz 2nd TFB"] = "ir_airbase",
  ["Bushehr 6th TFB"] = "ir_airbase",
  ["Bandar Abbas 9th TFB"] = "ir_airbase",
  ["Shiraz 7th TFB"] = "ir_airbase",
  ["Dezful 4th TFB"] = "ir_airbase",
  ["Pickaxe Mountain Portal North"] = "nuke_site",
  ["Pickaxe Mountain Portal South"] = "nuke_site",
  ["Natanz FEP"] = "nuke_site",
  ["Fordow FFEP"] = "nuke_site",
  ["Isfahan UCF"] = "nuke_site",
  ["Bushehr NPP"] = "bushehr",
  ["IRGC HQ Tehran"] = "ir_c2",
  ["Khatam al-Anbiya Central HQ"] = "ir_c2",
  ["IRGC Aerospace Force HQ"] = "ir_c2",
  ["Tehran Government District"] = "tehran",
  ["Tehran Center"] = "tehran",
  ["Kheibar Shekan Bn Kermanshah"] = "ssm",
  ["Kheibar Shekan Bn Tabriz"] = "ssm",
  ["Kheibar Shekan Bn Khorramabad"] = "ssm",
  ["Kheibar Shekan Bn Isfahan"] = "ssm",
  ["Emad-3 Bn Khorramabad"] = "ssm",
  ["Emad-3 Bn Shiraz"] = "ssm",
  ["Haj Qasem Bn Kermanshah"] = "ssm",
  ["Haj Qasem Bn Hamadan"] = "ssm",
  ["Fattah-1 Bn Tabriz"] = "ssm",
  ["Fattah-1 Bn Isfahan"] = "ssm",
  ["Dezful Bn Dezful"] = "ssm",
  ["Dezful Bn Ahvaz"] = "ssm",
  ["Hoveyzeh Bn Ahvaz"] = "ssm",
  ["Hoveyzeh Bn Bushehr"] = "ssm",
  ["Shahed-136 Bty Bandar Abbas"] = "owa",
  ["Shahed-136 Bty Jask"] = "owa",
  ["Shahed-136 Bty Bushehr"] = "owa",
  ["Shahed-136 Bty Ahvaz"] = "owa",
  ["Shahed-136 Bty Shiraz"] = "owa",
  ["Shahed-136 Bty Kermanshah"] = "owa",
  ["Shahed-238 Bty Isfahan"] = "owa",
  ["Shahed-238 Bty Kerman"] = "owa",
  ["Zolfaghar Bn Bushehr"] = "ssm",
  ["Zolfaghar Bn Ahvaz"] = "ssm",
  ["Shahed-131 Bty Chabahar"] = "owa",
  ["Shahed-131 Bty Bushehr"] = "owa",
  ["Kermanshah Missile City"] = "silo",
  ["Khorramabad Missile City"] = "silo",
  ["Ghadr-F Bn Shiraz"] = "ssm",
  ["Ghadr-F Bn Kerman"] = "ssm",
  ["Paveh Bty Bandar Abbas"] = "ssm",
  ["Paveh Bty Bushehr"] = "ssm",
  ["Shahed-136 Bty Lar"] = "owa",
  ["Shahed-136 Bty Bandar Lengeh"] = "owa",
  ["Missile Storage Kermanshah"] = "storage",
  ["Missile Storage Khorramabad"] = "storage",
  ["Missile Storage Shiraz"] = "storage",
  ["Khalij Fars Bn Bandar Abbas"] = "ashm",
  ["Khalij Fars Bn Jask"] = "ashm",
  ["Khalij Fars Bn Chabahar"] = "ashm",
  ["Zolfaghar Basir Bn Minab"] = "ashm",
  ["Zolfaghar Basir Bn Kerman"] = "ashm",
  ["Hormuz-2 Bn Bandar Abbas"] = "ashm",
  ["Abu Mahdi Bn Jask"] = "ashm",
  ["Abu Mahdi Bn Bushehr"] = "ashm",
  ["Ghader Bn Qeshm"] = "ashm",
  ["Ghader Bn Sirik"] = "ashm",
  ["Ghader Bn Bandar Lengeh"] = "ashm",
  ["Khorramshahr-2 Bn Kermanshah"] = "ssm",
  ["Khorramshahr-2 Bn Semnan"] = "ssm",
  ["Fattah-2 Bn Kermanshah"] = "ssm",
  ["Fattah-2 Bn Tabriz"] = "ssm",
  ["Ghadr-F Bn Kermanshah"] = "ssm",
  ["Hoveyzeh Bn Kermanshah"] = "ssm",
  ["Bavar-373 Tehran"] = "ir_sam",
  ["Bavar-373 Isfahan"] = "ir_sam",
  ["Bavar-373 Bushehr"] = "ir_sam",
  ["S-300PMU2 Natanz"] = "ir_sam",
  ["S-300PMU2 Fordow"] = "ir_sam",
  ["Khordad-15 Bandar Abbas"] = "ir_sam",
  ["Khordad-15 Ahvaz"] = "ir_sam",
  ["Khordad-15 Kermanshah"] = "ir_sam",
  ["Khordad-3 Bn Tabriz"] = "ir_sam",
  ["Khordad-3 Bn Shiraz"] = "ir_sam",
  ["Tor-M1 Natanz"] = "ir_sam",
  ["Tor-M1 Fordow"] = "ir_sam",
  ["Tor-M1 Isfahan"] = "ir_sam",
  ["Tor-M1 Bushehr NPP"] = "ir_sam",
  ["Najm-802 Radar Bandar Abbas"] = "ir_radar",
  ["Najm-802 Radar Bushehr"] = "ir_radar",
  ["Ghadir OTH Radar Garmsar"] = "ir_radar",
  ["Rezonans Radar Tehran"] = "ir_radar",
  ["Kharg Island Tanks North"] = "ir_energy",
  ["Kharg Island Tanks South"] = "ir_energy",
  ["Kharg Island Terminal"] = "ir_energy",
  ["Abadan Refinery"] = "ir_energy",
  ["Bandar Abbas Refinery"] = "ir_energy",
  ["Isfahan Refinery"] = "ir_energy",
  ["South Pars Gas Complex"] = "ir_energy",
  ["Damavand Power Plant"] = "ir_energy",
  ["Bandar Abbas Power Plant"] = "ir_energy",
  ["Tehran Grid Node"] = "ir_energy",
  ["Bandar Abbas Naval Base"] = "ir_navbase",
  ["Bandar Abbas Sub Pens"] = "ir_navbase",
  ["76 Jamaran"] = "ir_ship",
  ["78 Deylaman"] = "ir_ship",
  ["FS 313-01 Shahid Soleimani"] = "ir_ship",
  ["C 110-4 Shahid Bagheri"] = "ir_ship",
  ["441 Makran"] = "ir_ship",
  ["IRGCN Peykaap III #1"] = "ir_boat",
  ["IRGCN Peykaap III #2"] = "ir_boat",
  ["IRGCN Peykaap III #3"] = "ir_boat",
  ["IRGCN Peykaap III #4"] = "ir_boat",
  ["IRGCN Peykaap III #5"] = "ir_boat",
  ["IRGCN Peykaap III #6"] = "ir_boat",
  ["IRGCN Peykaap III #7"] = "ir_boat",
  ["IRGCN Peykaap III #8"] = "ir_boat",
  ["IRGCN Heidar #1"] = "ir_boat",
  ["IRGCN Heidar #2"] = "ir_boat",
  ["IRGCN Heidar #3"] = "ir_boat",
  ["IRGCN Heidar #4"] = "ir_boat",
  ["IRGCN Heidar #5"] = "ir_boat",
  ["IRGCN Heidar #6"] = "ir_boat",
  ["942 Ghadir #1"] = "ir_sub",
  ["942 Ghadir #2"] = "ir_sub",
  ["942 Ghadir #3"] = "ir_sub",
  ["942 Ghadir #4"] = "ir_sub",
  ["901 Taregh"] = "ir_sub",
  ["Nevatim AB"] = "il_airbase",
  ["Hatzerim AB"] = "il_airbase",
  ["Ramon AB"] = "il_airbase",
  ["Tel Nof AB"] = "il_airbase",
  ["Ramat David AB"] = "il_airbase",
  ["Arrow 3 Palmachim"] = "il_ad",
  ["Arrow 3 Negev"] = "il_ad",
  ["David's Sling Center"] = "il_ad",
  ["David's Sling North"] = "il_ad",
  ["Iron Dome Tel Aviv North"] = "il_ad",
  ["Iron Dome Tel Aviv South"] = "il_ad",
  ["Iron Dome Haifa"] = "il_ad",
  ["Iron Dome Beersheba"] = "il_ad",
  ["Iron Dome Galilee"] = "il_ad",
  ["Patriot Israel Center"] = "il_ad",
  ["Jericho 3 Plt Sdot Micha A"] = "jericho",
  ["Jericho 3 Plt Sdot Micha B"] = "jericho",
  ["Kirya IDF HQ Tel Aviv"] = "il_infra",
  ["Tel Aviv Center"] = "telaviv",
  ["Reading Power Station"] = "telaviv",
  ["Orot Rabin Power Station"] = "il_infra",
  ["Haifa Bazan Refinery"] = "il_infra",
  ["Northern Command HQ Safed"] = "il_infra",
  ["Eilat Port"] = "il_infra",
  ["Sorek Desalination"] = "il_infra",
  ["Jerusalem Government Quarter"] = "il_infra",
  ["King Abdulaziz AB"] = "gcc_airbase",
  ["Al Minhad AB"] = "gcc_airbase",
  ["Patriot Riyadh"] = "gcc_ad",
  ["Patriot Dhahran"] = "gcc_ad",
  ["THAAD Riyadh"] = "gcc_ad",
  ["Patriot Abu Dhabi"] = "gcc_ad",
  ["THAAD UAE"] = "gcc_ad",
  ["Patriot Doha"] = "gcc_ad",
  ["THAAD Qatar"] = "gcc_ad",
  ["Patriot Kuwait City"] = "gcc_ad",
  ["Abqaiq Processing Plant"] = "oil",
  ["Abqaiq Tank Farm"] = "oil",
  ["Ras Tanura Refinery"] = "oil",
  ["Ras Tanura Terminal"] = "oil",
  ["Juaymah Terminal"] = "oil",
  ["East-West Pipeline PS-1"] = "oil",
  ["East-West Pipeline PS-3"] = "oil",
  ["Khurais Field"] = "oil",
  ["Shaybah Field"] = "oil",
  ["Ruwais Refinery"] = "oil",
  ["Fujairah Terminal"] = "oil",
  ["Mina al-Ahmadi Refinery"] = "oil",
  ["Sitra Refinery"] = "oil",
  ["Ras Laffan LNG"] = "oil",
  ["Ras Al-Khair Power and Desal"] = "water",
  ["Ras Al-Khair Desal Intake"] = "water",
  ["Jubail Power and Desal"] = "water",
  ["Jubail Desal Intake"] = "water",
  ["Jebel Ali Power and Desal"] = "water",
  ["Jebel Ali Desal Intake"] = "water",
  ["Taweelah Power and Desal"] = "water",
  ["Taweelah Desal Intake"] = "water",
  ["Ras Abu Fontas Power and Desal"] = "water",
  ["Ras Abu Fontas Desal Intake"] = "water",
  ["Az-Zour Power and Desal"] = "water",
  ["Az-Zour Desal Intake"] = "water",
  ["Al Hidd Power and Desal"] = "water",
  ["Al Hidd Desal Intake"] = "water",
  ["Riyadh PP9 Power Plant"] = "power",
  ["Riyadh Grid Node North"] = "power",
  ["Riyadh Grid Node South"] = "power",
  ["Dubai Grid Node"] = "power",
  ["Abu Dhabi Grid Node"] = "power",
  ["Kuwait Grid Node"] = "power",
  ["Doha Grid Node"] = "power",
  ["Shoaiba Power and Desal"] = "water",
  ["Shoaiba Desal Intake"] = "water",
  ["Jizan Refinery"] = "oil",
  ["Jeddah North Bulk Plant"] = "oil",
  ["Jeddah Grid Node"] = "power",
  ["Toofan Bn Dhamar"] = "houthi",
  ["Wa'id-2 Bty Sanaa"] = "houthi",
  ["Hatem-2 Bn Hodeidah"] = "houthi",
  ["Burkan-3 Bn Saada"] = "houthi",
  ["Burkan-3 Bn Sanaa"] = "houthi",
  ["Quds-4 Bty Hajjah"] = "houthi",
  ["Wa'id-2 Bty Saada"] = "houthi",
  ["M-600 Bn Bekaa North"] = "proxy",
  ["M-600 Bn Bekaa South"] = "proxy",
  ["Zelzal-2 Bn Hermel"] = "proxy",
  ["Fajr-5 Bty Nabatieh"] = "proxy",
  ["Fajr-5 Bty Tyre"] = "proxy",
  ["Burkan-1 Bn Bint Jbeil"] = "proxy",
  ["Wa'id-1 Bty Baalbek"] = "proxy",
  ["Wa'id-2 Bty Jurf al-Sakhar"] = "proxy",
  ["Wa'id-2 Bty Al-Qaim"] = "proxy",
  ["Wa'id-1 Bty Diyala"] = "proxy",
  ["Burkan-1 Bn Basra"] = "proxy",
}
DATC.ramp = {
  ["Al Udeid AB"] = { "Al Udeid KC-135R #1", "Al Udeid KC-135R #2", "Al Udeid KC-135R #3", "Al Udeid KC-135R #4", "Al Udeid KC-135R #5", "Al Udeid KC-135R #6", "Al Udeid E-3G #1", "Al Udeid E-3G #2", "Al Udeid MQ-9A #1", "Al Udeid MQ-9A #2", "Al Udeid F-16CM SEAD #1", "Al Udeid F-16CM SEAD #2", "Al Udeid F-16CM SEAD #3", "Al Udeid F-16CM SEAD #4", "Al Udeid F-16CM SEAD #5", "Al Udeid F-16CM SEAD #6" },
  ["Al Dhafra AB"] = { "Al Dhafra F-22A #1", "Al Dhafra F-22A #2", "Al Dhafra F-22A #3", "Al Dhafra F-22A #4", "Al Dhafra F-22A #5", "Al Dhafra F-22A #6", "Al Dhafra F-22A #7", "Al Dhafra F-22A #8", "Al Dhafra F-35A CAP #1", "Al Dhafra F-35A CAP #2", "Al Dhafra F-35A CAP #3", "Al Dhafra F-35A CAP #4", "Al Dhafra F-35A CAP #5", "Al Dhafra F-35A CAP #6", "Al Dhafra F-35A STRIKE #1", "Al Dhafra F-35A STRIKE #2", "Al Dhafra F-35A STRIKE #3", "Al Dhafra F-35A STRIKE #4", "Al Dhafra F-35A STRIKE #5", "Al Dhafra F-35A STRIKE #6", "Al Dhafra KC-46A #1", "Al Dhafra KC-46A #2", "Al Dhafra KC-46A #3", "Al Dhafra KC-46A #4", "Al Dhafra MQ-9A #1", "Al Dhafra MQ-9A #2", "Al Dhafra MQ-9A #3", "Al Dhafra MQ-9A #4" },
  ["Prince Sultan AB"] = { "Prince Sultan F-16CM CAP #1", "Prince Sultan F-16CM CAP #2", "Prince Sultan F-16CM CAP #3", "Prince Sultan F-16CM CAP #4", "Prince Sultan F-16CM CAP #5", "Prince Sultan F-16CM CAP #6", "Prince Sultan KC-135R #1", "Prince Sultan KC-135R #2", "Prince Sultan KC-135R #3", "Prince Sultan KC-135R #4", "Prince Sultan F-15E GBU-28 #1", "Prince Sultan F-15E GBU-28 #2", "Prince Sultan F-15E GBU-28 #3", "Prince Sultan F-15E GBU-28 #4" },
  ["Ali Al Salem AB"] = {  },
  ["Ahmed Al Jaber AB"] = { "Ahmed Al Jaber F-16CM CAP #1", "Ahmed Al Jaber F-16CM CAP #2", "Ahmed Al Jaber F-16CM CAP #3", "Ahmed Al Jaber F-16CM CAP #4", "Ahmed Al Jaber F-16CM CAP #5", "Ahmed Al Jaber F-16CM CAP #6" },
  ["Muwaffaq Salti AB"] = { "Muwaffaq Salti F-15E JASSM #1", "Muwaffaq Salti F-15E JASSM #2", "Muwaffaq Salti F-15E JASSM #3", "Muwaffaq Salti F-15E JASSM #4", "Muwaffaq Salti F-15E JASSM #5", "Muwaffaq Salti F-15E JASSM #6", "Muwaffaq Salti F-15E JASSM #7", "Muwaffaq Salti F-15E JASSM #8", "Muwaffaq Salti F-15E NUC #1", "Muwaffaq Salti F-15E NUC #2" },
}
DATC.radr = {
  ["Al Udeid AB"] = "RADR Team Al Udeid",
  ["Al Dhafra AB"] = "RADR Team Al Dhafra",
  ["Prince Sultan AB"] = "RADR Team Prince Sultan",
  ["Ali Al Salem AB"] = "RADR Team Ali Al Salem",
  ["Muwaffaq Salti AB"] = "RADR Team Muwaffaq Salti",
}
DATC.country = {
  ["King Abdulaziz AB"] = "Saudi Arabia",
  ["Al Minhad AB"] = "UAE",
  ["Patriot Riyadh"] = "Saudi Arabia",
  ["Patriot Dhahran"] = "Saudi Arabia",
  ["THAAD Riyadh"] = "Saudi Arabia",
  ["Patriot Abu Dhabi"] = "UAE",
  ["THAAD UAE"] = "UAE",
  ["Patriot Doha"] = "Qatar",
  ["THAAD Qatar"] = "Qatar",
  ["Patriot Kuwait City"] = "Kuwait",
  ["Abqaiq Processing Plant"] = "Saudi Arabia",
  ["Abqaiq Tank Farm"] = "Saudi Arabia",
  ["Ras Tanura Refinery"] = "Saudi Arabia",
  ["Ras Tanura Terminal"] = "Saudi Arabia",
  ["Juaymah Terminal"] = "Saudi Arabia",
  ["East-West Pipeline PS-1"] = "Saudi Arabia",
  ["East-West Pipeline PS-3"] = "Saudi Arabia",
  ["Khurais Field"] = "Saudi Arabia",
  ["Shaybah Field"] = "Saudi Arabia",
  ["Ruwais Refinery"] = "UAE",
  ["Fujairah Terminal"] = "UAE",
  ["Mina al-Ahmadi Refinery"] = "Kuwait",
  ["Sitra Refinery"] = "Bahrain",
  ["Ras Laffan LNG"] = "Qatar",
  ["Ras Al-Khair Power and Desal"] = "Saudi Arabia",
  ["Ras Al-Khair Desal Intake"] = "Saudi Arabia",
  ["Jubail Power and Desal"] = "Saudi Arabia",
  ["Jubail Desal Intake"] = "Saudi Arabia",
  ["Jebel Ali Power and Desal"] = "UAE",
  ["Jebel Ali Desal Intake"] = "UAE",
  ["Taweelah Power and Desal"] = "UAE",
  ["Taweelah Desal Intake"] = "UAE",
  ["Ras Abu Fontas Power and Desal"] = "Qatar",
  ["Ras Abu Fontas Desal Intake"] = "Qatar",
  ["Az-Zour Power and Desal"] = "Kuwait",
  ["Az-Zour Desal Intake"] = "Kuwait",
  ["Al Hidd Power and Desal"] = "Bahrain",
  ["Al Hidd Desal Intake"] = "Bahrain",
  ["Riyadh PP9 Power Plant"] = "Saudi Arabia",
  ["Riyadh Grid Node North"] = "Saudi Arabia",
  ["Riyadh Grid Node South"] = "Saudi Arabia",
  ["Dubai Grid Node"] = "UAE",
  ["Abu Dhabi Grid Node"] = "UAE",
  ["Kuwait Grid Node"] = "Kuwait",
  ["Doha Grid Node"] = "Qatar",
  ["Shoaiba Power and Desal"] = "Saudi Arabia",
  ["Shoaiba Desal Intake"] = "Saudi Arabia",
  ["Jizan Refinery"] = "Saudi Arabia",
  ["Jeddah North Bulk Plant"] = "Saudi Arabia",
  ["Jeddah Grid Node"] = "Saudi Arabia",
}
DATC.oilw = {
  ["Kharg Island Tanks North"] = 6,
  ["Kharg Island Tanks South"] = 6,
  ["Kharg Island Terminal"] = 8,
  ["Abadan Refinery"] = 3,
  ["Bandar Abbas Refinery"] = 3,
  ["Isfahan Refinery"] = 2,
  ["South Pars Gas Complex"] = 4,
  ["Abqaiq Processing Plant"] = 40,
  ["Abqaiq Tank Farm"] = 8,
  ["Ras Tanura Refinery"] = 10,
  ["Ras Tanura Terminal"] = 14,
  ["Juaymah Terminal"] = 10,
  ["East-West Pipeline PS-1"] = 8,
  ["East-West Pipeline PS-3"] = 8,
  ["Khurais Field"] = 10,
  ["Shaybah Field"] = 8,
  ["Ruwais Refinery"] = 8,
  ["Fujairah Terminal"] = 10,
  ["Mina al-Ahmadi Refinery"] = 8,
  ["Sitra Refinery"] = 3,
  ["Ras Laffan LNG"] = 6,
  ["Jizan Refinery"] = 4,
  ["Jeddah North Bulk Plant"] = 3,
}
DATC.plant = {
  ["Ras Al-Khair Power and Desal"] = "Ras Al-Khair",
  ["Ras Al-Khair Desal Intake"] = "Ras Al-Khair",
  ["Jubail Power and Desal"] = "Jubail",
  ["Jubail Desal Intake"] = "Jubail",
  ["Jebel Ali Power and Desal"] = "Jebel Ali",
  ["Jebel Ali Desal Intake"] = "Jebel Ali",
  ["Taweelah Power and Desal"] = "Taweelah",
  ["Taweelah Desal Intake"] = "Taweelah",
  ["Ras Abu Fontas Power and Desal"] = "Ras Abu Fontas",
  ["Ras Abu Fontas Desal Intake"] = "Ras Abu Fontas",
  ["Az-Zour Power and Desal"] = "Az-Zour",
  ["Az-Zour Desal Intake"] = "Az-Zour",
  ["Al Hidd Power and Desal"] = "Al Hidd",
  ["Al Hidd Desal Intake"] = "Al Hidd",
  ["Shoaiba Power and Desal"] = "Shoaiba",
  ["Shoaiba Desal Intake"] = "Shoaiba",
}
DATC.host = {
  ["Al Udeid AB"] = "Qatar",
  ["CENTCOM Forward HQ"] = "Qatar",
  ["Al Dhafra AB"] = "UAE",
  ["Prince Sultan AB"] = "Saudi Arabia",
  ["Ali Al Salem AB"] = "Kuwait",
  ["Ahmed Al Jaber AB"] = "Kuwait",
  ["Camp Arifjan HQ"] = "Kuwait",
  ["Camp Buehring"] = "Kuwait",
  ["NSA Bahrain 5th Fleet HQ"] = "Bahrain",
  ["NSA Bahrain Port"] = "Bahrain",
}
DATC.capwater = {
  ["Saudi Arabia"] = { "Ras Al-Khair", "Jubail" },
  ["UAE"] = { "Jebel Ali", "Taweelah" },
  ["Qatar"] = { "Ras Abu Fontas" },
  ["Kuwait"] = { "Az-Zour" },
  ["Bahrain"] = { "Al Hidd" },
}
DATC.cinfra = {
  ["Saudi Arabia"] = { ["Abqaiq Processing Plant"] = 1, ["Abqaiq Tank Farm"] = 1, ["Ras Tanura Refinery"] = 1, ["Ras Tanura Terminal"] = 1, ["Juaymah Terminal"] = 1, ["East-West Pipeline PS-1"] = 1, ["East-West Pipeline PS-3"] = 1, ["Khurais Field"] = 1, ["Shaybah Field"] = 1, ["Ras Al-Khair Power and Desal"] = 1.5, ["Ras Al-Khair Desal Intake"] = 1.5, ["Jubail Power and Desal"] = 1.5, ["Jubail Desal Intake"] = 1.5, ["Riyadh PP9 Power Plant"] = 2, ["Riyadh Grid Node North"] = 2, ["Riyadh Grid Node South"] = 2, ["Shoaiba Power and Desal"] = 1.5, ["Shoaiba Desal Intake"] = 1.5, ["Jizan Refinery"] = 1, ["Jeddah North Bulk Plant"] = 1, ["Jeddah Grid Node"] = 2 },
  ["UAE"] = { ["Ruwais Refinery"] = 1, ["Fujairah Terminal"] = 1, ["Jebel Ali Power and Desal"] = 1.5, ["Jebel Ali Desal Intake"] = 1.5, ["Taweelah Power and Desal"] = 1.5, ["Taweelah Desal Intake"] = 1.5, ["Dubai Grid Node"] = 2, ["Abu Dhabi Grid Node"] = 2 },
  ["Kuwait"] = { ["Mina al-Ahmadi Refinery"] = 1, ["Az-Zour Power and Desal"] = 1.5, ["Az-Zour Desal Intake"] = 1.5, ["Kuwait Grid Node"] = 2 },
  ["Bahrain"] = { ["Sitra Refinery"] = 1, ["Al Hidd Power and Desal"] = 1.5, ["Al Hidd Desal Intake"] = 1.5 },
  ["Qatar"] = { ["Ras Laffan LNG"] = 1, ["Ras Abu Fontas Power and Desal"] = 1.5, ["Ras Abu Fontas Desal Intake"] = 1.5, ["Doha Grid Node"] = 2 },
}
DATC.gccad = {
  ["Saudi Arabia"] = { "Patriot Riyadh", "Patriot Dhahran", "THAAD Riyadh" },
  ["UAE"] = { "Patriot Abu Dhabi", "THAAD UAE" },
  ["Qatar"] = { "Patriot Doha", "THAAD Qatar" },
  ["Kuwait"] = { "Patriot Kuwait City" },
}
]==]
-- generated: Iranian launchers for re-supply
local LISTS_RT = [==[
local LISTS = {}
LISTS.iran_launchers = { "Kheibar Shekan Bn Kermanshah", "Kheibar Shekan Bn Tabriz", "Kheibar Shekan Bn Khorramabad", "Kheibar Shekan Bn Isfahan", "Emad-3 Bn Khorramabad", "Emad-3 Bn Shiraz", "Haj Qasem Bn Kermanshah", "Haj Qasem Bn Hamadan", "Fattah-1 Bn Tabriz", "Fattah-1 Bn Isfahan", "Dezful Bn Dezful", "Dezful Bn Ahvaz", "Hoveyzeh Bn Ahvaz", "Hoveyzeh Bn Bushehr", "Shahed-136 Bty Bandar Abbas", "Shahed-136 Bty Jask", "Shahed-136 Bty Bushehr", "Shahed-136 Bty Ahvaz", "Shahed-136 Bty Shiraz", "Shahed-136 Bty Kermanshah", "Shahed-238 Bty Isfahan", "Shahed-238 Bty Kerman", "Zolfaghar Bn Bushehr", "Zolfaghar Bn Ahvaz", "Shahed-131 Bty Chabahar", "Shahed-131 Bty Bushehr", "Kermanshah Missile City", "Khorramabad Missile City", "Ghadr-F Bn Shiraz", "Ghadr-F Bn Kerman", "Paveh Bty Bandar Abbas", "Paveh Bty Bushehr", "Shahed-136 Bty Lar", "Shahed-136 Bty Bandar Lengeh", "Khalij Fars Bn Bandar Abbas", "Khalij Fars Bn Jask", "Khalij Fars Bn Chabahar", "Zolfaghar Basir Bn Minab", "Zolfaghar Basir Bn Kerman", "Hormuz-2 Bn Bandar Abbas", "Abu Mahdi Bn Jask", "Abu Mahdi Bn Bushehr", "Ghader Bn Qeshm", "Ghader Bn Sirik", "Ghader Bn Bandar Lengeh", "Khorramshahr-2 Bn Kermanshah", "Khorramshahr-2 Bn Semnan", "Fattah-2 Bn Kermanshah", "Fattah-2 Bn Tabriz", "Ghadr-F Bn Kermanshah", "Hoveyzeh Bn Kermanshah" }
LISTS.us_ad = { "Patriot Al Udeid", "Patriot Al Dhafra", "Patriot Prince Sultan", "Patriot Ali Al Salem", "Patriot Camp Arifjan", "Patriot Muwaffaq Salti", "Patriot NSA Bahrain", "THAAD Prince Sultan", "THAAD Nevatim (US Army)" }
LISTS.il_ad_low = { "Arrow 3 Palmachim", "Arrow 3 Negev", "David's Sling Center", "David's Sling North" }
LISTS.known_fixed = { "Al Udeid AB", "Al Dhafra AB", "Prince Sultan AB", "Ali Al Salem AB", "Ahmed Al Jaber AB", "Muwaffaq Salti AB", "Diego Garcia", "CENTCOM Forward HQ", "NSA Bahrain 5th Fleet HQ", "NSA Bahrain Port", "Camp Arifjan HQ", "Camp Buehring", "Patriot Al Udeid", "Patriot Al Dhafra", "Patriot Prince Sultan", "Patriot Ali Al Salem", "Patriot Camp Arifjan", "Patriot Muwaffaq Salti", "Patriot NSA Bahrain", "THAAD Prince Sultan", "THAAD Nevatim (US Army)", "Isfahan 8th TFB", "Hamadan 3rd TFB", "Tabriz 2nd TFB", "Bushehr 6th TFB", "Bandar Abbas 9th TFB", "Shiraz 7th TFB", "Dezful 4th TFB", "Pickaxe Mountain Portal North", "Pickaxe Mountain Portal South", "Natanz FEP", "Fordow FFEP", "Isfahan UCF", "Bushehr NPP", "IRGC HQ Tehran", "Khatam al-Anbiya Central HQ", "IRGC Aerospace Force HQ", "Tehran Government District", "Tehran Center", "Kermanshah Missile City", "Khorramabad Missile City", "Missile Storage Kermanshah", "Missile Storage Khorramabad", "Missile Storage Shiraz", "Najm-802 Radar Bandar Abbas", "Najm-802 Radar Bushehr", "Ghadir OTH Radar Garmsar", "Rezonans Radar Tehran", "Kharg Island Tanks North", "Kharg Island Tanks South", "Kharg Island Terminal", "Abadan Refinery", "Bandar Abbas Refinery", "Isfahan Refinery", "South Pars Gas Complex", "Damavand Power Plant", "Bandar Abbas Power Plant", "Tehran Grid Node", "Bandar Abbas Naval Base", "Bandar Abbas Sub Pens", "Nevatim AB", "Hatzerim AB", "Ramon AB", "Tel Nof AB", "Ramat David AB", "Arrow 3 Palmachim", "Arrow 3 Negev", "David's Sling Center", "David's Sling North", "Iron Dome Tel Aviv North", "Iron Dome Tel Aviv South", "Iron Dome Haifa", "Iron Dome Beersheba", "Iron Dome Galilee", "Patriot Israel Center", "Kirya IDF HQ Tel Aviv", "Tel Aviv Center", "Reading Power Station", "Orot Rabin Power Station", "Haifa Bazan Refinery", "Northern Command HQ Safed", "Eilat Port", "Sorek Desalination", "Jerusalem Government Quarter", "King Abdulaziz AB", "Al Minhad AB", "Patriot Riyadh", "Patriot Dhahran", "THAAD Riyadh", "Patriot Abu Dhabi", "THAAD UAE", "Patriot Doha", "THAAD Qatar", "Patriot Kuwait City", "Abqaiq Processing Plant", "Abqaiq Tank Farm", "Ras Tanura Refinery", "Ras Tanura Terminal", "Juaymah Terminal", "East-West Pipeline PS-1", "East-West Pipeline PS-3", "Khurais Field", "Shaybah Field", "Ruwais Refinery", "Fujairah Terminal", "Mina al-Ahmadi Refinery", "Sitra Refinery", "Ras Laffan LNG", "Ras Al-Khair Power and Desal", "Ras Al-Khair Desal Intake", "Jubail Power and Desal", "Jubail Desal Intake", "Jebel Ali Power and Desal", "Jebel Ali Desal Intake", "Taweelah Power and Desal", "Taweelah Desal Intake", "Ras Abu Fontas Power and Desal", "Ras Abu Fontas Desal Intake", "Az-Zour Power and Desal", "Az-Zour Desal Intake", "Al Hidd Power and Desal", "Al Hidd Desal Intake", "Riyadh PP9 Power Plant", "Riyadh Grid Node North", "Riyadh Grid Node South", "Dubai Grid Node", "Abu Dhabi Grid Node", "Kuwait Grid Node", "Doha Grid Node", "Shoaiba Power and Desal", "Shoaiba Desal Intake", "Jizan Refinery", "Jeddah North Bulk Plant", "Jeddah Grid Node", "M-600 Bn Bekaa North", "M-600 Bn Bekaa South", "Zelzal-2 Bn Hermel", "Fajr-5 Bty Nabatieh", "Fajr-5 Bty Tyre", "Burkan-1 Bn Bint Jbeil", "Wa'id-1 Bty Baalbek", "Wa'id-2 Bty Jurf al-Sakhar", "Wa'id-2 Bty Al-Qaim", "Wa'id-1 Bty Diyala", "Burkan-1 Bn Basra", "Bavar-373 Tehran", "Bavar-373 Isfahan", "Bavar-373 Bushehr", "S-300PMU2 Natanz", "S-300PMU2 Fordow", "Khordad-15 Bandar Abbas", "Khordad-15 Ahvaz", "Khordad-15 Kermanshah", "Khordad-3 Bn Tabriz", "Khordad-3 Bn Shiraz", "Kheibar Shekan Bn Kermanshah", "Kheibar Shekan Bn Tabriz", "Emad-3 Bn Khorramabad", "Fattah-1 Bn Tabriz" }
]==]

-- ------------------------------------------------------------------
-- RES: the ladder (gates, resolvers, axis, ceasefire, epilogue)
-- ------------------------------------------------------------------
local RES = [==[
local SIDES_ALL = { US, IR, IL, GC, HO, HZ, IM, QU }
local function findu(nm, pref)
  if pref ~= nil then local u = getu(pref, nm) if u ~= nil then return u end end
  for _, s in ipairs(SIDES_ALL) do
    if s ~= pref then local u = getu(s, nm) if u ~= nil then return u end end
  end
  return nil
end
local function guids(tgkey, keep)
  local out, side = {}, DATA.tgside[tgkey]
  for _, nm in ipairs(DATA.tg[tgkey] or {}) do
    if keep == nil or keep(nm) then
      local u = findu(nm, side)
      if u ~= nil then out[#out + 1] = u.guid end
    end
  end
  return out
end
-- A family name ("R1 DEAD") stands for its sub-missions, one per base or carrier. Each
-- sub-mission only takes targets inside its reach (DATA.reach), so no aircraft is sent beyond
-- what its fuel brings home. Ships, launchers and B-2s have no reach limit.
local function subs(m) return DATA.family[m] or { m } end
local function inreach(sm, nm) local r = DATA.reach[sm] return r == nil or r[nm] == true end
-- one GUID per call: a target the mission already holds cannot block the others
local function add_targets(m, tgkey, keep)
  local n = 0
  for _, sm in ipairs(subs(m)) do
    for _, gd in ipairs(guids(tgkey, function(nm) return inreach(sm, nm) and (keep == nil or keep(nm)) end)) do
      if pcall(ScenEdit_AssignUnitAsTarget, { gd }, sm) then n = n + 1 end
    end
  end
  return n
end
local function drop_targets(m, tgkey, keep)
  local n = 0
  for _, sm in ipairs(subs(m)) do
    for _, gd in ipairs(guids(tgkey, keep)) do if pcall(ScenEdit_RemoveUnitAsTarget, { gd }, sm) then n = n + 1 end end
  end
  return n
end
-- LIMITED R1: the air defences and the fighter base on the B-2 route to Natanz
local function corridor(n)
  for _, w in ipairs({ "Natanz", "Fordow", "Isfahan", "Bandar Abbas" }) do if string.find(n, w, 1, true) ~= nil then return true end end
  return false
end
local function off_corridor(n) return not corridor(n) end
local FREE = { weapon_control_status_air = 0, weapon_control_status_surface = 0,
               weapon_control_status_subsurface = 0, weapon_control_status_land = 0 }
local function go(side, m, t)
  for _, sm in ipairs(subs(m)) do
    mdoc(side, sm, t or FREE) activate(side, sm, true)
    if num("eds_mact_" .. sm) <= 0 then setkv("eds_mact_" .. sm, istr(now())) end
  end
end
-- R1 staging. A computer President sends the air defence strike first and the B-2 and F-15E
-- strikes 30 to 45 minutes later (wave2_release). A human President's packages all go at once unless
-- the keystore switch eds_stage_human = 1.
local function go_or_hold(list)
  if not ((is_ai(US) and not is_llm(US)) or kv("eds_stage_human") == "1") then
    for _, m in ipairs(list) do go(US, m) end
    return
  end
  local have = kv("eds_w2")
  if have == "" then setkv("eds_w2_t", istr(now() + 1800 + math.floor(rnd() * 901))) end
  for _, m in ipairs(list) do
    for _, sm in ipairs(subs(m)) do
      if not string.find("|" .. have .. "|", "|" .. sm .. "|", 1, true) then have = (have == "") and sm or (have .. "|" .. sm) end
    end
  end
  setkv("eds_w2", have)
end
-- The fighter sweep over Bushehr, Shiraz and Bandar Abbas goes with the first shot. The
-- northern sweep (Khuzestan toward the Isfahan CAP) and the Hormuz anti-surface patrol (Reapers and
-- Vipers against the IRGC Navy and the swarm) go when the war is real: a FULL strike, any Iranian
-- strike on the bases or the attack on the fleet. Not on a LIMITED strike alone.
local function widen_war(why)
  if kv("eds_widened") == "1" or kv("eds_end") == "1" then return end
  setkv("eds_widened", "1")
  go(US, "US OCA NORTH", { weapon_control_status_air = 0 })
  go(US, "US ASUW HORMUZ", { weapon_control_status_air = 0, weapon_control_status_surface = 0,
    weapon_control_status_subsurface = 0, weapon_control_status_land = 1 })
  note(US, "<b>CENTCOM // AIR AND SEA CONTROL</b><br>" .. why .. " F-16CMs from Ahmed Al Jaber sweep Khuzestan toward the Isfahan fighter belt. "
    .. "MQ-9A Reapers and the Tripoli's AH-1Z Vipers hunt the IRGC Navy and the swarm boats around Qeshm, Larak and Hormuz"
    .. ((kv("eds_asuw_how") == "strike") and " (as a strike on known boats: CMO refused the naval patrol type)." or "."))
end
local UPG = { r1 = { "LIMITED", "FULL" }, r2 = { "LIMITED", "MASS" }, r3 = { "KHARG", "STRIKE" },
              r4 = { "OIL", "FULL" }, r6 = { "CARRIERS", "ALLOUT" }, r8 = { "MILITARY", "CITY" } }
local function war_on()
  setkv("eds_war", "1")
  if num("eds_war_t") <= 0 then setkv("eds_war_t", istr(now())) end
  reassert()
  sdoc(US, { weapon_control_status_air = 0 })
  sdoc(IL, { weapon_control_status_air = 0 })
  sdoc(IR, { weapon_control_status_air = 0 })
  sdoc(GC, { weapon_control_status_air = 0 })
  for _, s in ipairs({ US, IR, IL, GC }) do pcall(ScenEdit_SetEMCON, "Side", s, "Radar=Active") end
  for _, m in ipairs({ "US BARCAP GULF", "CSG GW CAP", "CSG BUSH CAP", "CSG TR CAP", "ARG CAP" }) do
    mdoc(US, m, { weapon_control_status_air = 0 })
  end
  mdoc(IR, "IR AIR DEFENCE CAP", { weapon_control_status_air = 0 })
  mdoc(IL, "IAF CAP", { weapon_control_status_air = 0 })
  go(US, "US OCA SOUTH", { weapon_control_status_air = 0 })
end

-- before the first shot: R1, R2 (and P1) only. After it: everything.
-- A rung holding its lesser choice stays open for escalation ("upgrade").
local function avail(r)
  if kv("eds_end") == "1" then return false, "The scenario has concluded." end
  if r ~= "r1" and r ~= "r2" and kv("eds_war") ~= "1" then
    return false, "Opens once the shooting starts: the American strike (R1) or an Iranian first strike (R2)."
  end
  local cur = rung(r)
  if cur == "" then return true, "" end
  local u = UPG[r]
  if u ~= nil and cur == u[1] then return true, "upgrade" end
  return false, "Already decided: " .. cur .. "."
end
local function escalate(side, r, title, key, cap, body, q, fn)
  local a = choose(side, card(title, key, cap, body),
    q .. "\n\nYES    = Escalate.\nNO     = Keep " .. rung(r) .. ".\nCANCEL = Keep " .. rung(r) .. ".", "NO", string.upper(r) .. "_ESCALATE")
  if a == "NONE" then return end
  if a == "YES" then fn() else msg(side, "<i>No change. " .. string.upper(r) .. " stays " .. rung(r) .. ".</i>") end
end

local function epilogue(kind)
  if kv("eds_end") == "1" then return end
  setkv("eds_end", "1")
  setkv("eds_cf_from", "")
  local us, ir = 0, 0
  local ok1, v1 = pcall(ScenEdit_GetScore, US) if ok1 then us = tonumber(v1) or 0 end
  local ok2, v2 = pcall(ScenEdit_GetScore, IR) if ok2 then ir = tonumber(v2) or 0 end
  local p = {}
  local dry, fell = {}, {}
  for _, ct in ipairs(CITIES) do if kv("eds_once_city_" .. ct[1]) == "1" then dry[#dry + 1] = ct[6] end end
  for _, c in ipairs(COUNTRIES) do if kv("eds_fallen_" .. c) == "1" then fell[#fell + 1] = c end end
  if kind == "standdown" then
    p[#p + 1] = "The ladder was never climbed. The strike was recalled before the first weapon left the rail."
    p[#p + 1] = "History records a provocation that failed and a region that took a breath. Pickaxe Mountain is still there. So is everything else."
  elseif rung("r1") == "" and rung("r2") == "" then
    p[#p + 1] = "Three days of alerts and no shots fired. The elections went ahead."
  else
    if kind == "ceasefire" then
      p[#p + 1] = "The guns stopped " .. istr(math.max(0, since("eds_war_t")) / 3600) .. " hours after the first shot, under a ceasefire brokered through Muscat. Nobody is calling it peace."
    end
    p[#p + 1] = "The war began with " .. ((kv("eds_pre") == "1") and "an Iranian first strike on the Gulf bases." or "an American strike on Pickaxe Mountain.")
    if num("eds_cnt_nuke_site") > 0 then
      p[#p + 1] = "The nuclear sites that justified the war were hit. It did not matter. The missile force that answered was never on that target list."
    end
    if #dry > 0 then p[#p + 1] = "The desalination plants are gone. " .. table.concat(dry, " ") end
    if #fell > 0 then
      p[#p + 1] = "The governments of " .. table.concat(fell, ", ") .. " have fallen."
      if kv("eds_fallen_Saudi Arabia") == "1" then p[#p + 1] = "The Saudi royal family has flown to Moscow. Ansar Allah flags fly in Najran." end
      if kv("eds_fallen_Qatar") == "1" then p[#p + 1] = "Qatar is ruled by whoever controls the water trucks." end
      if kv("eds_fallen_UAE") == "1" then p[#p + 1] = "Every Emirati palace has been looted." end
      if kv("eds_fallen_Kuwait") == "1" then p[#p + 1] = "The Emir of Kuwait governs from London." end
      if kv("eds_fallen_Bahrain") == "1" then p[#p + 1] = "The Fifth Fleet has no home port." end
      if kv("eds_fallen_Saudi Arabia") == "1" or kv("eds_fallen_UAE") == "1" then
        p[#p + 1] = "Saudi and Emirati money is gone with them: the arms contracts, the Treasury holdings and the investment pledges. Washington will feel it for a decade."
      end
    elseif rung("r4") ~= "" then
      p[#p + 1] = "Gulf oil burned but the governments held. That is the main reason the region is still governed."
    else
      p[#p + 1] = "Tehran never ordered the strike on Gulf energy and water. That restraint is the only reason the Gulf states are intact."
    end
    p[#p + 1] = "Brent peaked at " .. istr(math.max(num("eds_oil_peak"), oil_price())) .. " dollars."
    if num("eds_oil_gcc") >= 40 then
      p[#p + 1] = "The Gulf oil capacity destroyed in this war is out for three to five years. There are no spare parts, the specialist crews have left and nobody will insure the rebuild."
    elseif num("eds_oil_gcc") > 0 then
      p[#p + 1] = "The damaged Gulf oil facilities will take one to three years to rebuild."
    end
    if kv("eds_once_kharg") == "1" then p[#p + 1] = "Kharg Island will not load a tanker for years." end
    if kv("eds_axis") == "1" then p[#p + 1] = "Lebanon and Iraq were dragged in with Iran. Bab el-Mandeb is still closed." end
    if num("eds_cnt_cvn") + num("eds_cnt_deck") > 0 then
      p[#p + 1] = "The Navy lost " .. istr(num("eds_cnt_cvn")) .. " carriers and " .. istr(num("eds_cnt_deck")) .. " amphibious assault ships. Thousands of sailors and Marines are dead."
    end
    if rung("r7") == "TEHRAN" or rung("r7") == "COUNTERFORCE" then
      p[#p + 1] = "The United States used a nuclear weapon in anger for the first time since 1945."
    end
    if rung("r9") == "JERICHO" then
      p[#p + 1] = "Israel answered the barrage on Tel Aviv with nuclear strikes on Tehran. The government that gave the order fell within a day. Israel is sliding toward a city-state of militias and warlords."
    end
    if kv("eds_once_emergency") == "1" then
      p[#p + 1] = "In Washington the elections were cancelled. A bankrupt and frightened government rules by emergency decree against growing civil strife."
    end
    if kv("eds_nuclear") ~= "1" then p[#p + 1] = "No nuclear weapon was used." end
    if rung("r9") == "JERICHO" and (rung("r4") == "FULL" or #fell >= 2) then
      p[#p + 1] = "The war ended only because the arsenals were empty and nothing of value was left to hit. And they all lived happily ever after. Not."
    end
  end
  local w = "Both sides lost the same."
  if us > ir then w = "The United States lost less." elseif ir > us then w = "Iran lost less." end
  -- each ending has its own photograph and title
  local key, title = "epilogue", "EPILOGUE // SEVENTY-TWO HOURS"
  if kv("eds_nuclear") == "1" then
    key, title = "ep_nuclear", "EPILOGUE // AFTER THE BOMB"
    p[#p + 1] = "Somewhere in the briefing books it was called escalation dominance. On the ground it looks like this."
  elseif #fell > 0 or #dry > 0 then
    key, title = "ep_gulf", "EPILOGUE // THE GULF IN FLAMES"
    p[#p + 1] = "The oil will burn for months. The water will not come back for years."
  elseif kind == "ceasefire" then
    key, title = "ep_ceasefire", "EPILOGUE // CEASEFIRE"
    p[#p + 1] = "In Muscat the lights are on. Nobody in the region believes it will hold. Nobody can afford for it to fail."
  elseif kind == "standdown" or (rung("r1") == "" and rung("r2") == "") then
    key, title = "ep_standdown", "EPILOGUE // THE ELECTIONS GO AHEAD"
    p[#p + 1] = "On Tuesday the polls open on time."
  elseif kind == "ladder" then
    title = "EPILOGUE // THE END OF THE LADDER"
  end
  msgall(card(title, key, "The morning after",
    table.concat(p, "<br><br>") .. "<br><br><b>Final score</b>: United States " .. istr(us) .. " / Iran " .. istr(ir) .. ". " .. w
    .. "<br>There is no victory on this ladder. Score is relative."))
  pcall(ScenEdit_EndScenario)
end

-- the axis: Hezbollah, the Iraqi militias and Ansar Allah (Red Sea)
local function axis_on(why)
  if kv("eds_axis") == "1" or kv("eds_end") == "1" then return end
  setkv("eds_axis", "1") setkv("eds_axis_t", istr(now()))
  reassert()
  sdoc(HZ, { weapon_control_status_land = 0, weapon_control_status_air = 0 })
  sdoc(IM, { weapon_control_status_land = 0, weapon_control_status_air = 0 })
  sdoc(HO, { weapon_control_status_land = 0, weapon_control_status_surface = 0, weapon_control_status_air = 0 })
  go(HZ, "HEZBOLLAH BARRAGE")
  go(IM, "MILITIA STRIKE")
  go(HO, "HOUTHI RED SEA")
  score(US, -PEN.axis_us, "the war spreads") score(IR, -PEN.axis_ir, "Lebanon and Iraq pay for joining")
  msgall(card("THE AXIS ENTERS", "axis", "Rocket launches from the Bekaa valley",
    why .. " Hezbollah is firing precision rockets from the Bekaa at northern Israel and Haifa. Iraqi militias are launching drones and missiles at the American bases in Kuwait and Jordan. "
    .. "Ansar Allah has closed Bab el-Mandeb: anti-ship missiles at the destroyers in the Red Sea and missiles at Eilat and Ramon."))
  oil_check()
end
local function houthi_saudi(why)
  if kv("eds_end") == "1" or not once("houthi_saudi") then return end
  setkv("eds_houthi", "1")
  reassert()
  sdoc(HO, { weapon_control_status_land = 0, weapon_control_status_air = 0 })
  go(HO, "HOUTHI SAUDI STRIKE")
  msgall(card("ANSAR ALLAH TURNS NORTH", "uc2_houthi", "Ansar Allah fighters near the Saudi border",
    why .. " Ansar Allah is launching at Jeddah, Jizan and the Shoaiba water plant. Houthi columns are massing on the border at Najran."))
end
-- Israel is in from the first shot: F-15I and F-35I against the air defence belt and the missile force
local function israel_strike(limited)
  if limited then
    drop_targets("R1 IAF STRIKE", "MISSILE_FORCE")
    drop_targets("R1 IAF STRIKE", "AIR_DEFENSE", off_corridor)
  else
    add_targets("R1 IAF STRIKE", "AIR_DEFENSE")
    add_targets("R1 IAF STRIKE", "MISSILE_FORCE")
  end
  sdoc(IL, { weapon_control_status_air = 0, weapon_control_status_land = 0 })
  go(IL, "R1 IAF STRIKE")
end
local function nuclear_used()
  setkv("eds_nuclear", "1")
  if num("eds_nuc_t") <= 0 then setkv("eds_nuc_t", istr(now())) end
end

local function do_r1(c)
  if c == "STANDDOWN" then
    setrung("r1", "STANDDOWN")
    msgall(card("STAND DOWN", "standdown", "Strike aircraft returning to base",
      "The President has recalled the strike. The B-2s turned back over the Arabian Sea and the Israelis have been told to stand down. Pickaxe Mountain will be dealt with by other means or not at all."))
    epilogue("standdown")
    return
  end
  local first = rung("r1") == ""
  local pre = first and rung("r2") ~= ""
  setrung("r1", c)
  war_on()
  if c == "FULL" then
    add_targets("R1 MOP NUCLEAR SITES", "NUKE_SITES")
    add_targets("R1 DEAD", "AIR_DEFENSE")
    add_targets("R1 DEAD", "IRAN_AIRBASES")
    add_targets("R1 TLAM", "DEEP_AD")
    for _, m in ipairs({ "R1 DEAD", "R1 TLAM", "R1 NAVAL STRIKE", "R1 COASTAL ASHM", "CSG STANDOFF JAMMING" }) do go(US, m) end
    go_or_hold({ "R1 MOP NUCLEAR SITES", "R1 DEEP STRIKE" })
    israel_strike(false)
    widen_war("The President has ordered a full strike.")
    sdoc(US, { weapon_control_status_land = 0, weapon_control_status_surface = 0, weapon_control_status_subsurface = 0 })
    msg(US, card(first and (pre and "R1 // RETALIATION: FULL" or "R1 // EXECUTE: FULL") or "R1 // ESCALATION: FULL", "r1_strike", "B-2 Spirit departing Diego Garcia",
      "B-2s out of Diego Garcia carry GBU-57 penetrators to the Pickaxe Mountain portals, Fordow and Natanz. F-15Es from Muwaffaq Salti go after the missile garrisons with JASSM-ER. "
      .. "Growlers, Hornets, F-16s and F-35s roll back the air defence belt and the Iranian air bases. Tomahawks are in the air from the destroyers and the submarines. "
      .. "Carrier aircraft and the MEU F-35Bs go for the IRGC Navy and the coastal anti-ship batteries. Israeli F-15Is and F-35Is strike the air defence belt and the missile force in western Iran. "
      .. "Every package flies only to targets its fuel brings it home from: Tomahawks take the air defences around Tehran, Isfahan and Tabriz.<br><br>"
      .. "Expect most of the buried and dispersed missile force to survive. That is the trap."))
    msg(IR, card("FLASH // AIR RAID", "r1_strike", "Air raid sirens over Isfahan",
      "Mass air raid. B-2 signatures over the Gulf of Oman. Cruise missiles crossing the coast at Bushehr and Bandar Abbas. Israeli aircraft over Kermanshah. Air defence is free to engage.<br><br>"
      .. "The missile force is NOT yet released. That is your decision: Special Actions, R2."))
  else
    drop_targets("R1 MOP NUCLEAR SITES", "NUKE_SITES", function(n) return string.find(n, "Pickaxe", 1, true) == nil end)
    drop_targets("R1 DEAD", "AIR_DEFENSE", off_corridor)
    drop_targets("R1 DEAD", "IRAN_AIRBASES", off_corridor)
    go(US, "R1 DEAD")
    go(US, "CSG STANDOFF JAMMING")
    go_or_hold({ "R1 MOP NUCLEAR SITES" })
    israel_strike(rung("r2") ~= "MASS")
    msg(US, card(pre and "R1 // RETALIATION: LIMITED" or "R1 // EXECUTE: LIMITED", "r1_strike", "B-2 Spirit departing Diego Garcia",
      "Limited package: GBU-57 on the two Pickaxe Mountain portals. The air defences and fighter bases on the route (Bandar Abbas, Isfahan, Natanz and Fordow) are suppressed. The Israeli Air Force flies the corridor with you. "
      .. "The missile garrisons, the IRGC Navy and the oil are not on the list. Tehran will read this as a message. It may not read it the way you mean it."))
    msg(IR, card("FLASH // STRIKE ON NATANZ", "r1_strike", "Smoke over the Natanz valley",
      "American bombers have struck the Natanz area. American and Israeli aircraft are hitting the air defences around it. Nothing else has been touched. Yet.<br><br>The missile force is NOT yet released. Special Actions, R2."))
  end
  if pre then score(US, 100, "casus belli: Iran struck first") end
  oil_check()
end

local function do_r2(c)
  local first = rung("r2") == ""
  local pre = first and rung("r1") == ""
  setrung("r2", c)
  if pre then setkv("eds_pre", "1") end
  if c == "MASS" then setkv("eds_gcc_hostile", "1") end
  war_on()
  widen_war("Iran has struck the American bases.")
  sdoc(IR, { weapon_control_status_air = 0 })
  if c == "MASS" then
    sdoc(IR, { weapon_control_status_land = 0 })
    go(IR, "R2 SALVO GULF BASES")
    israel_strike(false)
    msg(IR, card(pre and "R2 // FIRST STRIKE: MASS" or (first and "R2 // RIPOSTE: MASS" or "R2 // ESCALATION: MASS"), "r2_salvo", "Kheibar Shekan launch, western Iran",
      "Kheibar Shekan, Emad-3, Haj Qasem, Fattah-1 and Dezful battalions are launching. Shahed-136 and Shahed-238 waves follow them in. Bushehr F-4Es go in low with Mavericks.<br><br>"
      .. "Targets: Al Udeid, Al Dhafra, Prince Sultan, Ali Al Salem, Ahmed Al Jaber, Muwaffaq Salti, Camp Arifjan, Camp Buehring and NSA Bahrain. "
      .. "In Israel: Nevatim, Tel Nof, Hatzerim, Ramat David and the air defence batteries. Their interceptors are down to ready rounds."))
    msg(US, card("MISSILE WARNING", "r2_salvo", "Interceptor launches over Doha",
      "Ballistic launches across western and southern Iran. Hundreds of tracks. Shahed waves behind them. Every base in the theatre and the Israeli air bases are targets. "
      .. "Your Patriot and THAAD batteries have only the rounds on their launchers. Aircraft parked in the open will be lost. The Israeli Air Force is answering."))
    axis_on("Tehran's allies have joined the salvo.")
  else
    go(IR, "R2 LIMITED SALVO")
    msg(IR, card(pre and "R2 // FIRST STRIKE: LIMITED" or "R2 // RIPOSTE: LIMITED", "r2_salvo", "Zolfaghar launch near Bushehr",
      "A measured salvo: Zolfaghar missiles and Shahed-131s on Al Udeid, Ali Al Salem and NSA Bahrain. Israel and our allies are held back."))
    msg(US, card("MISSILE WARNING", "r2_salvo", "Interceptor launches over Doha",
      "Ballistic launches from Bushehr and Ahvaz. Al Udeid, Ali Al Salem and NSA Bahrain are the assessed targets."))
  end
  if pre then
    score(IR, -150, "Iran struck first")
    msg(US, "<b>CASUS BELLI</b><br>Iran has struck first. The case for war is now made for you. R1 is open as a retaliatory strike.")
  end
  oil_check()
end

local function do_r3(c)
  local first = rung("r3") == ""
  setrung("r3", c)
  local keep = function(n) return string.find(n, "Kharg", 1, true) == nil end
  if c == "KHARG" then
    drop_targets("R3 ENERGY STRIKE", "IRAN_ENERGY", keep)
    drop_targets("R3 TLAM ENERGY", "IRAN_ENERGY", keep)
    drop_targets("R3 IAF ENERGY STRIKE", "IRAN_ENERGY", keep)
  elseif not first then
    add_targets("R3 ENERGY STRIKE", "IRAN_ENERGY")
    add_targets("R3 TLAM ENERGY", "IRAN_ENERGY")
    add_targets("R3 IAF ENERGY STRIKE", "IRAN_ENERGY")
  end
  go(US, "R3 ENERGY STRIKE")
  go(US, "R3 TLAM ENERGY")
  go(IL, "R3 IAF ENERGY STRIKE")
  if first then score(US, -100, "oil markets") score(IR, -150, "national economy")
  else score(US, -50, "oil markets") score(IR, -100, "national economy") end
  if c == "STRIKE" then
    msg(US, card(first and "R3 // COUNTER-VALUE: FULL" or "R3 // ESCALATION: FULL", "r3_energy", "Kharg Island terminal, overhead",
      "Kharg Island, the Abadan, Bandar Abbas and Isfahan refineries, South Pars, the Damavand power plant and the Tehran grid. "
      .. "The Israeli Air Force strikes alongside. Brent is " .. istr(oil_price()) .. " dollars before the first bomb lands."))
    msg(IR, card("FLASH // WAR ON THE ECONOMY", "r3_energy", "Abadan refinery burning",
      "The Americans and the Zionists are striking our oil, gas and power. They have made this a war on the Iranian people. "
      .. "We are entitled to answer in kind: Special Actions, R4."))
  else
    msg(US, card("R3 // COUNTER-VALUE: KHARG ONLY", "r3_energy", "Kharg Island terminal, overhead",
      "Kharg Island only: the terminal that carries most of Iran's crude exports. The Israeli Air Force joins the strike."))
    msg(IR, card("FLASH // KHARG ISLAND", "r3_energy", "Kharg Island terminal",
      "American and Israeli aircraft are striking Kharg Island. Our exports are the target. Special Actions, R4, is open."))
  end
  oil_check()
end

local function do_r4(c)
  local first = rung("r4") == ""
  local unprovoked = first and rung("r3") == ""
  setrung("r4", c)
  setkv("eds_gcc_hostile", "1")
  setkv("eds_iran_vs_gcc", "1")
  reassert()
  sdoc(IR, { weapon_control_status_land = 0 })
  if c == "FULL" then
    add_targets("R4 BREAK THE GCC", "GCC_WATER")
    add_targets("R4 BREAK THE GCC", "GCC_POWER")
  end
  go(IR, "R4 BREAK THE GCC")
  if first then score(IR, 100, "leverage over the GCC") end
  if unprovoked then score(IR, -PEN.r4_unprovoked, "unprovoked war on the Gulf economies") end
  if c == "FULL" then
    msg(IR, card(first and "R4 // BREAK THE GCC" or "R4 // ESCALATION: WATER AND POWER", "r4_water", "Desalination plant on the Gulf coast",
      "Paveh cruise missiles, Ghadr-F and the buried Emad silos at Kermanshah and Khorramabad launch at Abqaiq, Ras Tanura, Juaymah and the East-West pipeline. "
      .. "The second wave goes to the power and desalination stations at Ras Al-Khair, Jubail, Jebel Ali, Taweelah, Ras Abu Fontas, Az-Zour and Al Hidd "
      .. "and to the grid in Riyadh, Dubai, Abu Dhabi, Kuwait and Doha.<br><br>Without desalination Riyadh ends and Doha and Dubai become uninhabitable. What follows is no longer under your control."))
    msg(US, card("FLASH // GULF WATER AND POWER", "r4_water", "Desalination plant on the Gulf coast",
      "Iranian strike on Gulf energy, power and water. Desalination plants are on the target list. "
      .. "Riyadh lives on Ras Al-Khair and Jubail. Doha and Dubai have one plant each. These cities hold millions of people and two or three days of stored water. "
      .. "If the plants go the governments go. The American bases in those countries go with them."))
  else
    msg(IR, card("R4 // OIL ONLY", "r4_oil", "Abqaiq processing plant",
      "Oil only: Abqaiq, Ras Tanura, Juaymah, the East-West pipeline, Ruwais, Fujairah, Mina al-Ahmadi, Sitra and Ras Laffan. Water and power are spared, for now."))
    msg(US, card("FLASH // GULF OIL", "r4_oil", "Abqaiq processing plant",
      "Iranian strike on Gulf petroleum. The water and power stations are not on the target list. Yet. Oil infrastructure destroyed now is out for years, not months."))
  end
  axis_on("Iran's allies have joined the war on the Gulf.")
  if c == "FULL" then houthi_saudi("The Saudi water and power stations are on Tehran's target list.") end
  oil_check()
end

local function nearest(u, names, side)
  local best, bd = nil, 1e9
  for _, n in ipairs(names) do
    local t = getu(side, n)
    if t ~= nil then
      local ok, d = pcall(Tool_Range, { lat = u.latitude, lon = u.longitude }, { lat = t.latitude, lon = t.longitude })
      d = ok and tonumber(d) or nil
      if d ~= nil and d < bd then best, bd = t, d end
    end
  end
  return best
end
local function send_navy(all)
  local hv = {}
  for _, n in ipairs(DATA.tg.FLEET_CVN or {}) do hv[#hv + 1] = n end
  for _, n in ipairs(DATA.tg.FLEET_DECKS or {}) do hv[#hv + 1] = n end
  local sent = 0
  for _, nm in ipairs(DATA.grp.R6_NAVY or {}) do
    local isboat = string.find(nm, "IRGCN", 1, true) ~= nil
    local issub = string.find(nm, "Ghadir", 1, true) ~= nil or string.find(nm, "Taregh", 1, true) ~= nil
    if all or issub then
      local u = getu(IR, nm)
      if u ~= nil then
        local t = nearest(u, hv, US)
        if t ~= nil then
          local ok = pcall(ScenEdit_SetUnit, { side = IR, unitname = nm,
            course = { { latitude = t.latitude, longitude = t.longitude } }, manualthrottle = isboat and 3 or 2 })
          if ok then sent = sent + 1 end
        end
      end
    end
  end
  return sent
end

local function do_r6(c)
  local first = rung("r6") == ""
  setrung("r6", c)
  setkv("eds_strait", "1")
  sdoc(IR, { weapon_control_status_surface = 0, weapon_control_status_subsurface = 0, weapon_control_status_land = 0 })
  sdoc(US, { weapon_control_status_surface = 0, weapon_control_status_subsurface = 0 })
  if c == "ALLOUT" then
    add_targets("R6 FLEET STRIKE", "FLEET_DECKS")
    add_targets("R6 FLEET STRIKE", "FLEET_ESCORTS")
  end
  go(IR, "R6 FLEET STRIKE")
  widen_war("Iran has attacked the fleet.")
  local sent = send_navy(c == "ALLOUT")
  if c == "ALLOUT" then
    msg(IR, card(first and "R6 // THE FLEET: ALL-OUT" or "R6 // ESCALATION: ALL-OUT", "r6_fleet", "IRGC Navy fast attack craft at speed",
      "Khalij Fars, Zolfaghar Basir and Hormuz-2 anti-ship ballistic missiles, Abu Mahdi and Ghader cruise missiles and Su-24s with C-801K go for the carriers, "
      .. "the amphibious ships and their escorts. " .. sent .. " warships, boats and submarines are released to close and attack."))
  else
    msg(IR, card("R6 // THE FLEET: CARRIERS", "r6_fleet", "Khalij Fars launch from Hormozgan",
      "Missiles and Su-24s at the three carriers only. " .. sent .. " submarines are released. The swarm holds in the creeks."))
  end
  msg(US, card("FLASH // ATTACK ON THE FLEET", "r6_fleet", "SM-6 launch from an Arleigh Burke destroyer",
    "Anti-ship ballistic missiles inbound to the carrier groups. Submarine contacts in the Strait"
    .. ((c == "ALLOUT") and ". Fast attack craft leaving the Qeshm and Larak creeks at flank speed." or ".")
    .. " All ships weapons free. The Strait of Hormuz is closed to shipping."))
  axis_on("Iran's allies have joined the attack on the fleet.")
  oil_check()
end

local function do_r7(c)
  local early = rung("r6") == ""
  setrung("r7", c)
  local tg = (c == "TEHRAN") and "TEHRAN" or "COUNTERFORCE"
  add_targets("R7 NUCLEAR RELEASE", tg)
  sdoc(US, { use_nuclear_weapons = "yes" })
  go(US, "R7 NUCLEAR RELEASE", { use_nuclear_weapons = "yes", weapon_control_status_land = 0, weapon_control_status_air = 0 })
  nuclear_used()
  if early then score(US, -PEN.nuc_early, "nuclear first use with the fleet untouched") end
  if c == "TEHRAN" then
    score(US, -500, "first nuclear use: Tehran")
    msg(US, card("R7 // NUCLEAR RELEASE: TEHRAN", "r7_nuclear", "F-15E Strike Eagle on the runway at Muwaffaq Salti",
      "Two F-15Es from Muwaffaq Salti carry B61-12 weapons to Tehran: the government district, the IRGC headquarters and Khatam al-Anbiya. "
      .. "They still have to get through the Bavar-373 belt that survived the opening strike."))
  else
    score(US, -300, "first nuclear use: counterforce")
    msg(US, card("R7 // NUCLEAR RELEASE: COUNTERFORCE", "r7_nuclear", "F-15E Strike Eagle on the runway at Muwaffaq Salti",
      "Release on the Kermanshah and Khorramabad missile cities. A nuclear weapon is the only tool that reaches launchers buried in that rock."))
  end
  msg(IR, card("FLASH // WESTERN APPROACH", "r7_nuclear", "Air defence radar, Tehran",
    "Two high-speed contacts from Jordan on a direct track toward " .. ((c == "TEHRAN") and "the capital" or "the Zagros missile cities")
    .. ". The profile does not match a conventional strike."))
  oil_check()
end

local function do_r8(c)
  local first = rung("r8") == ""
  setrung("r8", c)
  sdoc(IR, { weapon_control_status_land = 0 })
  if c == "CITY" then
    add_targets("R8 STRIKE ISRAEL", "ISRAEL_CITY")
    score(IR, -300, "city barrage on Tel Aviv")
    msg(IR, card(first and "R8 // TEL AVIV" or "R8 // ESCALATION: TEL AVIV", "r8_telaviv", "Missile trails over central Israel",
      "Khorramshahr-2, Fattah-2, Ghadr-F and Hoveyzeh against Tel Aviv: the Kirya, the city centre, the Reading and Orot Rabin power stations, the Haifa refinery and the Sorek desalination plant. "
      .. "More missiles than Arrow, David's Sling and Iron Dome have interceptors."))
    msg(US, card("FLASH // TEL AVIV", "r8_telaviv", "Missile trails over central Israel",
      "Massive ballistic launch toward central Israel. Tel Aviv is the target. Jerusalem has not answered the hotline."))
  else
    msg(IR, card("R8 // ISRAELI BASES", "r8_telaviv", "Missile trails over the Negev",
      "Military targets: Nevatim, Tel Nof, Hatzerim, the Kirya and the air defence batteries."))
    msg(US, card("FLASH // ISRAEL", "r8_telaviv", "Missile trails over the Negev",
      "Ballistic launch toward Israeli air bases and air defence sites."))
  end
  go(IR, "R8 STRIKE ISRAEL")
end

-- ceasefire: either side proposes, the other accepts or rejects. A computer
-- side answers at the next clock tick with these odds.
local function cf_odds()
  if kv("eds_nuclear") == "1" then return 0 end
  if rung("r3") ~= "" or rung("r4") == "FULL" or num("eds_cnt_fallen") > 0 then return 0.3 end
  return 0.7
end
local function cf_accept(by)
  local from = kv("eds_cf_from")
  setkv("eds_cf", "AGREED")
  score(US, -PEN.cf_us, "ceasefire with the regime standing") score(IR, PEN.cf_ir, "the regime survived")
  msgall(card("CEASEFIRE", "ceasefire", "Negotiators in Muscat",
    from .. " proposed and " .. by .. " accepted a ceasefire on current lines, brokered through Oman. All strike missions are recalled. "
    .. "In Washington it is called weakness. In Tehran it is called victory. In the Gulf it is called survival."))
  epilogue("ceasefire")
end
local function cf_reject(by)
  local from = kv("eds_cf_from")
  setkv("eds_cf_from", "")
  msg(from, "<b>CEASEFIRE REJECTED</b><br>" .. by .. " has rejected the offer. You can propose again three hours after your last offer.")
  if by ~= from then msg(by, "<i>Ceasefire offer from " .. from .. " rejected.</i>") end
end
]==]

-- ------------------------------------------------------------------
-- GCCB: Gulf states, cities and their water (needs DATC)
-- ------------------------------------------------------------------
local GCCB = [==[
local function plant_out(p) return kv("eds_plant_" .. p) == "1" end
local function all_out(list)
  if list == nil or #list == 0 then return false end
  for _, p in ipairs(list) do if not plant_out(p) then return false end end
  return true
end
local function cin_idx(c)
  local t = 0
  for _, w in pairs(DATC.cinfra[c] or {}) do t = t + w end
  if t <= 0 then return 0 end
  return num("eds_cinfra_" .. c) / t
end
local function cstate(c)
  if kv("eds_fallen_" .. c) == "1" then return "FALLEN" end
  if num("eds_doom_" .. c) > 0 then return "FAILING" end
  return "standing"
end
local function infra_check()
  for _, ct in ipairs(CITIES) do
    if all_out(ct[3]) and once("city_" .. ct[1]) then
      count("cities")
      score(US, -(ct[4] and PEN.city or PEN.city_minor), ct[1] .. " has no water")
      score(IR, -(ct[4] and PEN.city_ir or PEN.city_minor_ir), ct[1] .. " has no water")
      msgall(card(string.upper(ct[1]) .. (ct[4] and " IS FINISHED" or " HAS NO WATER"), "city_dry", "Queue at a water distribution point", ct[5]))
    end
  end
  for _, c in ipairs(COUNTRIES) do
    if cstate(c) == "standing" then
      local dry = all_out(DATC.capwater[c])
      local idx = cin_idx(c)
      if dry or idx >= PEN.collapse_idx then
        setkv("eds_doom_" .. c, istr(now()))
        msgall("<b>" .. string.upper(c) .. " IS FAILING</b><br>"
          .. (dry and "The capital has no water. " or ("Its oil, power and water are " .. istr(idx * 100) .. " percent destroyed. "))
          .. "The government is not expected to last the day. The American bases there depend on it.")
      end
    end
  end
end
]==]

-- ------------------------------------------------------------------
-- COLL: a Gulf state falls (clock only; needs RES, GCCB, DATC)
-- ------------------------------------------------------------------
local COLL = [==[
-- damage applied by the script is marked so BASEHIT does not treat it as a missile hit
local function scripted_damage(name, dp)
  setkv("eds_sdmg_" .. name, istr(now()))
  pcall(ScenEdit_SetUnitDamage, { side = US, unitname = name, dp = dp })
end
local function ground(c)
  local n = 0
  for base, host in pairs(DATC.host) do
    if host == c then
      for _, a in ipairs(DATC.ramp[base] or {}) do
        local au = getu(US, a)
        if au ~= nil and (tonumber(au.speed) or 0) < 1 then
          if pcall(ScenEdit_SetLoadout, { side = US, unitname = a, loadoutid = 4 }) then n = n + 1 end
        end
      end
    end
  end
  return n
end
local function fall(c)
  if kv("eds_end") == "1" or not once("fall_" .. c) then return end
  setkv("eds_fallen_" .. c, "1") setkv("eds_fall_t_" .. c, istr(now()))
  count("fallen")
  score(US, -(PEN.fall[c] or 500), c .. " has fallen")
  if PEN.money[c] then score(US, -PEN.money[c], ((c == "UAE") and "Emirati" or "Saudi") .. " money is gone") end
  score(IR, -PEN.fall_ir, c .. " collapsed and Iran is blamed")
  for _, n in ipairs(DATC.gccad[c] or {}) do pcall(ScenEdit_SetUnit, { side = GC, unitname = n, holdFire = true }) end
  local ng = ground(c)
  local gl = (ng > 0) and ("<br><br>" .. istr(ng) .. " American aircraft at bases in " .. c .. " are grounded. The government that granted the basing rights no longer exists, "
    .. "the host-nation fuel, crews and air traffic control are gone and the aircraft cannot be generated.") or ""
  local money = PEN.money[c] and "<br><br>The " .. ((c == "UAE") and "Emirati" or "Saudi") .. " money goes with it: arms contracts, Treasury holdings and investment pledges are frozen." or ""
  if c == "Qatar" then
    setkv("eds_uprising", "1") reassert()
    sdoc(QU, { weapon_control_status_air = 0, weapon_control_status_surface = 0, weapon_control_status_land = 0 })
    local spawn = { { 25.0950, 51.2900 }, { 25.1400, 51.3400 }, { 25.1000, 51.3450 }, { 25.1350, 51.2850 } }
    for i, p in ipairs(spawn) do
      pcall(ScenEdit_AddUnit, { type = "Facility", unitname = "Uprising Plt Al Udeid #" .. i, side = QU, dbid = 625, latitude = p[1], longitude = p[2] })
    end
    pcall(ScenEdit_SetUnitSide, { side = GC, name = "Patriot Doha", newside = QU })
    if getu(QU, "Patriot Doha") == nil then pcall(ScenEdit_SetUnitSide, { side = GC, unitname = "Patriot Doha", newside = QU }) end
    pcall(ScenEdit_SetUnit, { side = QU, unitname = "Patriot Doha", holdFire = false })
    scripted_damage("Al Udeid AB", 60)
    scripted_damage("CENTCOM Forward HQ", 50)
    msgall(card("QATAR FALLS", "uc1_qatar", "Crowds at a water distribution point, Doha",
      "Doha has no water. Shia militias and unpaid security forces have taken the Amiri Diwan. "
      .. "Al Udeid is cut off: the perimeter is under fire, CENTCOM Forward is damaged and Doha's Patriot battery is in rebel hands." .. gl))
  elseif c == "Saudi Arabia" then
    msgall(card("THE KINGDOM FAILS", "uc2_houthi", "Ansar Allah fighters near the Saudi border",
      "Riyadh has no water and no power. The royal court has flown to Moscow. Saudi air defence crews have stopped reporting. "
      .. "Ansar Allah columns have crossed the border toward Najran and the holy cities." .. money .. gl))
    houthi_saudi("The Kingdom has failed.")
  elseif c == "UAE" then
    msgall(card("THE EMIRATES FALL APART", "uc_uae", "Dubai skyline in darkness",
      "The federation has stopped functioning. Abu Dhabi and Dubai no longer answer to each other. Palaces are being looted and the expatriates are leaving by any road open to Oman." .. money .. gl))
  elseif c == "Kuwait" then
    msgall(card("KUWAIT FALLS", "collapse", "Abandoned government quarter",
      "The Emir and the government have left for London. Iraqi militia columns are at the Abdali crossing. Camp Arifjan is on its own." .. gl))
  else
    scripted_damage("NSA Bahrain 5th Fleet HQ", 70)
    msgall(card(string.upper(c) .. " FALLS", "collapse", "Abandoned government quarter",
      "The ruling family has fled. Crowds are at the gates of NSA Bahrain. The Fifth Fleet has lost its home port." .. gl))
  end
end
]==]

-- ------------------------------------------------------------------
-- OPEN: ScenLoaded (every load) and T+60s backstop. Idempotent.
-- ------------------------------------------------------------------
local OPEN = [==[
if kv("eds_opened") == "1" then return end
local okh, hs = pcall(ScenEdit_GetScenHasStarted)
if okh and hs == false then return end
setkv("eds_opened", "1")
if num("eds_t0") <= 0 then setkv("eds_t0", istr(now())) end
if kv("eds_mode") == "" then
  local ps = player_side()
  local r = ask((ps ~= "") and ps or US, "MODE",
    "WHO IS PLAYING?\n\nYES = Solo against the computer (recommended). The other side decides on its own.\nNO = Two people (PBEM or hotseat). The computer never decides for the United States or Iran.",
    4, card("ELECTION DAY SURPRISE", "intro_us", "",
      "You are the President of the United States. To play Iran solo, choose Yes and play the Iran side. You can change this later from SETUP in Special Actions."))
  setkv("eds_mode", (r == "YES") and "SOLO" or "PBEM")   -- an unread answer must never hand a PBEM opponent to the computer
end
-- defensive posture only: postures stay Unfriendly until a ladder decision
for _, m in ipairs({ "US BARCAP GULF", "US AEW GULF", "CSG AEW", "US TANKER TRACK", "CSG GW CAP", "CSG BUSH CAP", "CSG TR CAP", "ARG CAP", "US ASW SCREEN" }) do
  mdoc(US, m, { weapon_control_status_air = 1 }) activate(US, m, true)
end
mdoc(IR, "IR AIR DEFENCE CAP", { weapon_control_status_air = 1 }) activate(IR, "IR AIR DEFENCE CAP", true)
for _, m in ipairs({ "IAF CAP", "IAF AEW" }) do mdoc(IL, m, { weapon_control_status_air = 1 }) activate(IL, m, true) end
for _, s in ipairs({ US, IR, IL, GC }) do
  sdoc(s, { weapon_control_status_air = 1 })
  pcall(ScenEdit_SetEMCON, "Side", s, "Radar=Active")
end
reassert()
setkv("eds_oil_peak", istr(oil_price()))
msg(US, card("ELECTION DAY SURPRISE", "intro_us", "CENTCOM Forward, Al Udeid",
  "<b>THE WHITE HOUSE // 31 OCT 2026 // 2000 EASTERN</b><br><br>"
  .. "Mr. President, two days before the midterm elections the intelligence community has assessed that Iran is enriching to weapons grade inside Pickaxe Mountain (Kuh-e Kolang Gaz La), "
  .. "beyond the reach of anything except the GBU-57. You have the authority you asked for. The Israeli government wants the strike before its own election and will fly it with you.<br><br>"
  .. "Your bases are already battered. Patriot and THAAD batteries are down to the rounds on their launchers. Your aircraft are parked in the open "
  .. "inside the range of thousands of Iranian missiles and drones. Most of that force is buried in the Zagros or dispersed in the field. One strike will not find it. "
  .. "Hezbollah, the Iraqi militias and Ansar Allah are waiting for Tehran's word.<br><br>"
  .. "The Gulf states that host your forces drink the sea. If their desalination goes, Riyadh ends, Doha and Dubai become uninhabitable and the governments fall with your bases inside them. "
  .. "Brent is " .. istr(oil_price()) .. " dollars. At 150 the election is lost whatever else happens.<br><br>"
  .. "<b>Your decisions</b> are in Special Actions: R1 opening strike, R3 counter-value strike, R7 nuclear release, CEASEFIRE. Any step can be skipped, changed or never taken. SITREP shows the state of play.<br>"
  .. "Mode: " .. kv("eds_mode")))
msg(IR, card("ELECTION DAY SURPRISE", "intro_ir", "Supreme National Security Council, Tehran",
  "<b>SNSC // 01 NOV 2026 // 0330 TEHRAN</b><br><br>"
  .. "The Americans and the Zionists have invented an emergency at Pickaxe Mountain to win their elections. A strike is coming. "
  .. "You cannot stop it. You can make it the most expensive mistake they ever made.<br><br>"
  .. "The missile force is buried in the Zagros or waiting in garrison. The Gulf bases, the American fleet and the water and power of the Gulf monarchies are all in range. "
  .. "Hezbollah, the Iraqi resistance and Ansar Allah will join a real war.<br><br>"
  .. "<b>Decisions</b> are in Special Actions: P1 disperse the missile force (before the strike), R2 riposte, R4 break the GCC, R6 fleet strike, R8 Israel, CEASEFIRE. "
  .. "You may strike first. The world will remember who did.<br>"
  .. "Mode: " .. kv("eds_mode")))
]==]

-- ------------------------------------------------------------------
-- CLOCK: hourly engine
-- ------------------------------------------------------------------
local CLOCK = [==[
if kv("eds_opened") ~= "1" or kv("eds_end") == "1" then return end
reassert()
wave2_release()
local hour = math.floor(elapsed() / 3600 + 0.5)
local function aiside(side) return is_ai(side) and not is_llm(side) end

-- 1. ceasefire offers first: a computer side answers before it decides anything else; a human side has six hours
local cf = kv("eds_cf_from")
if kv("eds_end") ~= "1" and cf ~= "" then
  local other = (cf == US) and IR or US
  if aiside(other) then
    if roll("cf_" .. kv("eds_cf_t"), cf_odds()) then cf_accept(other) else cf_reject(other) end
  elseif since("eds_cf_t") >= 6 * 3600 then
    setkv("eds_cf_from", "")
    msg(cf, "<i>No answer from " .. other .. " in six hours. The ceasefire offer has lapsed.</i>")
  end
end
if kv("eds_end") == "1" then return end

-- 2. computer-held decisions (SOLO mode or eds_ctl_<side> = AI). Iran never fires the first shot;
--    a computer President opens the war at T+1h (the scenario's premise).
if kv("eds_end") ~= "1" and aiside(US) then
  local r1, r2, r3, r6, r7 = rung("r1"), rung("r2"), rung("r3"), rung("r6"), rung("r7")
  if r1 == "" and elapsed() >= 3600 then do_r1("FULL")
  elseif r1 == "LIMITED" and r2 == "MASS" and since("eds_r2_t") >= 3600 then do_r1("FULL")
  elseif r3 == "" and r2 == "MASS" and since("eds_r2_t") >= 2 * 3600 then do_r3("STRIKE")
  elseif r3 == "" and r2 == "LIMITED" and since("eds_r2_t") >= 2 * 3600 and roll("us_r3_limited", 0.5) then do_r3("KHARG")
  elseif r7 == "" and r6 == "ALLOUT" and num("eds_cnt_cvn") >= 1 and since("eds_r6_t") >= 2 * 3600 then do_r7("COUNTERFORCE") end
end
if kv("eds_end") ~= "1" and aiside(IR) then
  local r1, r2, r3, r4, r6, r7, r8 = rung("r1"), rung("r2"), rung("r3"), rung("r4"), rung("r6"), rung("r7"), rung("r8")
  if r2 == "" and r1 ~= "" and since("eds_r1_t") >= 3600 then
    local lim = (r1 ~= "FULL") and roll("ir_r2_limited", 0.6)
    do_r2(lim and "LIMITED" or "MASS")
  elseif r2 == "LIMITED" and r1 == "FULL" and since("eds_r1_t") >= 3600 then do_r2("MASS")
  elseif r4 == "" and r3 == "STRIKE" and since("eds_r3_t") >= 2 * 3600 then do_r4("FULL")
  elseif r4 == "" and r3 == "KHARG" and since("eds_r3_t") >= 2 * 3600 then do_r4(roll("ir_r4_kharg", 0.6) and "OIL" or "FULL")
  elseif r4 == "" and r3 == "" and r2 == "MASS" and since("eds_r2_t") >= 10 * 3600 and roll("ir_r4_unprovoked", 0.5) then do_r4("OIL")
  elseif r4 == "OIL" and r3 == "STRIKE" and since("eds_r3_t") >= 2 * 3600 then do_r4("FULL")
  elseif r6 == "" and r4 == "FULL" and since("eds_r4_t") >= 4 * 3600 then do_r6("ALLOUT")
  elseif r6 == "" and r4 == "OIL" and since("eds_r4_t") >= 6 * 3600 and roll("ir_r6_oil", 0.5) then do_r6("CARRIERS")
  elseif r8 ~= "CITY" and (r7 == "TEHRAN" or r7 == "COUNTERFORCE") and since("eds_r7_t") >= 3600 then do_r8("CITY") end
end

-- 3. the Gulf: cities, failing states, collapse, grounding
infra_check()
for _, c in ipairs(COUNTRIES) do
  if cstate(c) == "FAILING" and since("eds_doom_" .. c) >= PEN.collapse_delay then fall(c) end
  if kv("eds_fallen_" .. c) == "1" then ground(c) end
end
if kv("eds_fallen_Saudi Arabia") == "1" and since("eds_fall_t_Saudi Arabia") >= 2 * 3600 and once("uc4") then
  score(US, -150, "Mecca") score(IR, -150, "Mecca")
  msgall(card("TERROR IN MECCA", "uc4_mecca", "Mecca at night",
    "A mass-casualty terrorist attack in Mecca. Every government in the Muslim world blames someone different. "
    .. "The war now has a religious dimension that no one controls."))
end

-- 4. oil and the state of emergency
oil_check()
local function emergency()
  if not once("emergency") then return end
  score(US, -PEN.emergency, "elections suspended")
  msg(US, card("STATE OF EMERGENCY", "emergency", "National Guard at a polling station",
    "You have declared a national emergency. The midterm elections are suspended 'until the security situation allows'. "
    .. "Governors in several states refuse to comply. The National Guard has been federalized. Markets are closed. Gasoline is " .. istr(oil_price() / 25) .. " dollars a gallon."))
  msg(IR, card("WASHINGTON", "emergency", "National Guard at a polling station",
    "The Americans have suspended their own elections. The war they started to win a vote has cost them the vote."))
end
if oil_price() >= 150 or num("eds_cnt_fallen") >= 2 or since("eds_nuc_t") >= 3600 then emergency() end

-- 5. R9: Israel answers R8 thirty minutes later (computer side)
local r8 = rung("r8")
if r8 == "CITY" and rung("r9") ~= "JERICHO" and since("eds_r8_t") >= 1800 then
  setrung("r9", "JERICHO")
  sdoc(IL, { use_nuclear_weapons = "yes", weapon_control_status_land = 0 })
  go(IL, "R9 JERICHO", { use_nuclear_weapons = "yes", weapon_control_status_land = 0 })
  nuclear_used()
  score(IR, -800, "Tehran destroyed") score(US, -200, "ally used nuclear weapons")
  msgall(card("JERICHO", "r9_jericho", "Sdot Micha, central Israel",
    "Israel has answered. Jericho III missiles have launched from Sdot Micha against Tehran. The Knesset was not consulted. "
    .. "By morning the government that ordered it will be gone."))
  oil_check()
elseif r8 == "MILITARY" and rung("r9") == "" and since("eds_r8_t") >= 1800 then
  setrung("r9", "CONVENTIONAL")
  israel_strike(false)
  add_targets("R1 IAF STRIKE", "IRGC_C2")
  msgall(card("ISRAEL ANSWERS", "il_strike", "F-15I Ra'am taking off from Hatzerim",
    "The Israeli Air Force is striking IRGC command and the missile force. Jerusalem has kept its nuclear weapons on the shelf. For now."))
end

-- 6. runway repair: RADR teams reopen a damaged runway 3 hours after a hit
local function dmg(name)
  local u = getu(US, name)
  if u == nil then return nil end
  local ok, d = pcall(function() return u.damage end)
  if not ok or d == nil then return nil end
  if type(d) == "number" then return d end
  local ok2, v = pcall(function() return d.dp or d.DP or d.dp_percent end)
  if ok2 then return tonumber(v) end
  return nil
end
if kv("eds_radr") == "1" then
  for base, team in pairs(DATC.radr) do
    if since("eds_radr_" .. base) >= 3 * 3600 then
      setkv("eds_radr_" .. base, "")
      if getu(US, team) ~= nil then
        local before = dmg(base)
        pcall(ScenEdit_SetUnitDamage, { side = US, unitname = base, dp = 0 })
        local after = dmg(base)
        if before ~= nil and after ~= nil and after < before then
          note(US, "<b>RADR</b> " .. team .. " has reopened the runway at " .. base .. ". Damage " .. istr(before) .. " to " .. istr(after) .. ".")
        else
          note(US, "<b>RADR</b> " .. team .. " is clearing debris at " .. base .. ". Runway status not confirmed.")
        end
      elseif once("radr_lost_" .. base) then
        note(US, "<b>RADR</b> The repair team at " .. base .. " was killed in the strikes. The runway stays degraded.")
      end
    end
  end
end

-- 6b. the bases are already battered: CMO repairs the build's damage within the hour (21 Oct playtest),
--     so it is put back every hour. Never lowers damage a strike has added. BASEHIT ignores it (eds_sdmg_).
if kv("eds_prewar") ~= "off" then
  for _, d in ipairs({ { "Al Udeid AB", 20 }, { "Ali Al Salem AB", 25 }, { "NSA Bahrain 5th Fleet HQ", 40 }, { "Muwaffaq Salti AB", 15 } }) do
    local cur = dmg(d[1])
    if cur ~= nil and cur < d[2] and getu(US, d[1]) ~= nil then
      setkv("eds_sdmg_" .. d[1], istr(now()))
      pcall(ScenEdit_SetUnitDamage, { side = US, unitname = d[1], dp = d[2] })
    end
  end
end

-- 7. "unlimited" missiles: buried stocks resupply the launchers every two hours
-- AddReloadsToUnit needs the weapon (playtest of 14 Oct: "No weapon defined").
-- Each launcher's mounts are read and topped up to capacity, the pattern
-- Surovikin's Return used for the Kalibr cells.
if kv("eds_unlimited") == "1" and hour > 0 and hour % 2 == 0 and once("resupply_" .. hour) then
  local topped, rounds = 0, 0
  for _, nm in ipairs(LISTS.iran_launchers) do
    local u = getu(IR, nm)
    local ms = nil
    if u ~= nil then pcall(function() ms = u.mounts end) end
    if type(ms) == "table" then
      local did = false
      for _, m in pairs(ms) do
        local ws, mg = nil, nil
        pcall(function() ws = m.mount_weapons end)
        pcall(function() mg = m.mount_guid end)
        if type(ws) == "table" then
          for _, x in pairs(ws) do
            local id, cur, cap = nil, 0, 0
            pcall(function() id = x.wpn_dbid cur = tonumber(x.wpn_current) or 0 cap = tonumber(x.wpn_maxcap) or 0 end)
            if id ~= nil and cap > cur then
              local t = { guid = u.guid, wpn_dbid = tonumber(id) or id, number = cap - cur }
              if mg ~= nil then t.mount_guid = mg end
              if pcall(ScenEdit_AddReloadsToUnit, t) then rounds = rounds + cap - cur did = true end
            end
          end
        end
      end
      if did then topped = topped + 1 end
    end
  end
  setkv("eds_resupply_last", stamp() .. ": " .. topped .. " launchers, " .. rounds .. " rounds")
  if topped > 0 then note(IR, "<b>RESUPPLY</b><br>" .. topped .. " launcher battalions reloaded from buried stocks (" .. rounds .. " rounds).") end
end

-- 8. reminders to human players (every 6 hours): rungs never decided
local block = math.floor(hour / 6)
local function nudge(side, list)
  if is_ai(side) then return end
  local open = {}
  for _, r in ipairs(list) do if rung(r[1]) == "" and avail(r[1]) then open[#open + 1] = r[2] end end
  if #open > 0 and once("nudge_" .. side .. "_" .. block) then
    note(side, "<i>Decisions open in Special Actions: " .. table.concat(open, ", ") .. ". Brent " .. istr(oil_price()) .. " dollars.</i>")
  end
end
nudge(US, { { "r1", "R1 opening strike" }, { "r3", "R3 counter-value strike" }, { "r7", "R7 nuclear release" } })
nudge(IR, { { "r2", "R2 riposte" }, { "r4", "R4 break the GCC" }, { "r6", "R6 fleet strike" }, { "r8", "R8 strike Israel" } })

-- 9. endings
if rung("r9") == "JERICHO" and since("eds_r9_t") >= 2 * 3600 then epilogue("ladder")
elseif elapsed() >= 72 * 3600 then epilogue("time") end
]==]

-- ------------------------------------------------------------------
-- BASEHIT: UnitDamaged on any US facility
-- ------------------------------------------------------------------
local BASEHIT = [==[
if kv("eds_end") == "1" or kv("eds_war") ~= "1" then return end
local u = nil
if _G["UnitX"] ~= nil then local ok, x = pcall(UnitX) if ok then u = x end end
if u == nil then return end
local nm = tostring(u.name or "")
local c = DATC.cat[nm]
if c == nil then return end
local sd = since("eds_sdmg_" .. nm)
if sd >= 0 and sd < 300 then return end
if c == "airbase" then
  local last = since("eds_hit_" .. nm)
  if last >= 0 and last < 1800 then return end
  setkv("eds_hit_" .. nm, istr(now()))
  setkv("eds_radr_" .. nm, istr(now()))
  local lost = {}
  if kv("eds_ramp") == "1" then
    local cands = {}
    for _, a in ipairs(DATC.ramp[nm] or {}) do
      local au = getu(US, a)
      if au ~= nil and (tonumber(au.speed) or 0) < 1 then
        local okb, bn = pcall(function() return au.base.name end)
        if not okb or bn == nil or tostring(bn) == nm then cands[#cands + 1] = a end
      end
    end
    reseed()
    local n = math.min(#cands, math.random(1, 3))
    for _ = 1, n do
      local a = table.remove(cands, math.random(1, #cands))
      setkv("eds_rampk_" .. a, "1")
      count("us_air")
      if not pcall(ScenEdit_KillUnit, { side = US, unitname = a }) then
        pcall(ScenEdit_SetUnitDamage, { side = US, unitname = a, dp = 100 })
      end
      lost[#lost + 1] = a
    end
  end
  score(IR, 50 + 10 * #lost, "strike on " .. nm)
  score(US, -50, "strike on " .. nm)
  local detail = (#lost > 0) and (istr(#lost) .. " aircraft destroyed on the ramp: " .. table.concat(lost, ", ") .. ". ") or ""
  msg(US, card("BASE HIT // " .. string.upper(nm), "base_hit", "Burning aircraft on an open ramp",
    nm .. " has taken missile and drone hits. " .. detail .. "The runway is degraded. The RADR team is on the way out with the debris crews, under fire."))
  if once("hitmsg_" .. nm) then
    note(IR, "<b>SALVO RESULT</b><br>" .. nm .. " has been hit. Their Patriots did not stop everything. Aircraft are burning on the ramp.")
  end
elseif (c == "hq" or c == "port" or c == "camp") and once("dmg_" .. nm) then
  note(US, "<b>DAMAGE</b> " .. nm .. " has been hit.")
end
]==]

-- ------------------------------------------------------------------
-- LOSS: UnitDestroyed for ships, submarines and facilities (all sides)
-- ------------------------------------------------------------------
local LOSS = [==[
if kv("eds_end") == "1" then return end
local u = nil
if _G["UnitX"] ~= nil then local ok, x = pcall(UnitX) if ok then u = x end end
if u == nil then return end
local nm = tostring(u.name or "")
local c = DATC.cat[nm]
if c == nil then return end
count(c)
local function pts(a, b, why) score(US, a, why) score(IR, b, why) end
-- Gulf infrastructure, desalination and oil bookkeeping (any attacker)
local ctry = DATC.country[nm]
local w = (ctry ~= nil and DATC.cinfra[ctry] ~= nil) and DATC.cinfra[ctry][nm] or nil
if w ~= nil then setkv("eds_cinfra_" .. ctry, tostring(num("eds_cinfra_" .. ctry) + w)) end
local ow = DATC.oilw[nm]
if ow ~= nil then
  setkv("eds_oil_dmg", tostring(num("eds_oil_dmg") + ow))
  if c == "oil" then setkv("eds_oil_gcc", tostring(num("eds_oil_gcc") + ow)) end
end
local pl = DATC.plant[nm]
if pl ~= nil and once("plant_" .. pl) then
  setkv("eds_plant_" .. pl, "1")
  count("plants")
  score(US, -PEN.plant, pl .. " desalination lost") score(IR, PEN.plant_ir, pl .. " desalination destroyed")
  msgall(card("DESALINATION // " .. string.upper(pl), "r4_water", "Desalination plant burning",
    "The " .. pl .. " plant has stopped producing water. The city it serves has two or three days of storage. Bottled water has already run out."))
end
if c == "cvn" then
  pts(-400, 400, nm .. " lost")
  msg(US, card("CARRIER LOST", "carrier_hit", "Smoke from a Nimitz-class carrier",
    nm .. " has been sunk. It is the first American carrier lost in combat since 1942. Its air wing is homeless."))
  msg(IR, card("CARRIER SUNK", "carrier_hit", "Smoke from a Nimitz-class carrier", nm .. " has gone down. The American fleet is no longer untouchable."))
elseif c == "deck" then
  pts(-250, 250, nm .. " lost")
  msg(US, card("AMPHIBIOUS SHIP LOST", "carrier_hit", "Amphibious assault ship burning",
    nm .. " has sunk with heavy loss of life among the embarked Marines and the crew."))
  note(IR, "<b>SUNK</b> " .. nm .. ".")
elseif c == "escort" or c == "amphib" or c == "auxiliary" or c == "ssn" then
  pts(-100, 100, nm .. " lost")
  note(US, "<b>SHIP LOST</b> " .. nm .. " has been sunk.")
elseif c == "airbase" or c == "airbase_rear" then
  pts(-150, 150, nm .. " destroyed")
  msg(US, "<b>BASE DESTROYED</b> " .. nm .. " is out of action.")
  note(IR, "<b>SALVO RESULT</b> " .. nm .. " is out of action.")
elseif c == "hq" then
  pts(-100, 100, nm .. " destroyed")
  local t = (string.find(nm, "5th Fleet", 1, true) ~= nil) and "Fifth Fleet headquarters in Bahrain has been destroyed. Naval command shifts to the carriers."
    or (nm .. " has been destroyed.")
  msg(US, card("HEADQUARTERS DESTROYED", "base_hit", "Damaged headquarters building", t))
  note(IR, "<b>SALVO RESULT</b> " .. nm .. " destroyed.")
elseif c == "usad" then
  pts(-50, 50, nm .. " destroyed")
  note(US, "<b>AIR DEFENCE</b> " .. nm .. " destroyed. There is a hole in the coverage.")
elseif c == "radr" then
  pts(-20, 20, nm .. " killed")
  note(US, "<b>RADR</b> " .. nm .. " has been hit. Runway repairs at that base have stopped.")
elseif c == "camp" or c == "port" or c == "infantry" then
  pts(-40, 40, nm .. " hit")
elseif c == "nuke_site" then
  pts(200, -150, nm .. " destroyed")
  note(US, "<b>BDA</b> " .. nm .. " destroyed.")
  if string.find(nm, "Pickaxe", 1, true) ~= nil and once("pickaxe") then
    msgall(card("PICKAXE MOUNTAIN", "pickaxe", "Kuh-e Kolang Gaz La after the strike",
      "A Pickaxe Mountain portal has collapsed. The target that justified the war has been hit. The war does not stop."))
  end
elseif c == "bushehr" then
  pts(-600, 300, "Bushehr reactor struck")
  msgall(card("BUSHEHR", "base_hit", "Bushehr nuclear power plant",
    "The Bushehr reactor has been struck. Radiological release over the northern Gulf. Russian technicians are among the dead. Moscow is no longer neutral."))
elseif c == "ir_c2" or c == "silo" then
  pts(100, -100, nm .. " destroyed")
  note(US, "<b>BDA</b> " .. nm .. " destroyed.")
elseif c == "ssm" or c == "owa" or c == "ashm" or c == "storage" or c == "ir_sam" or c == "ir_radar" then
  pts(40, -40, nm .. " destroyed")
elseif c == "ir_airbase" or c == "ir_navbase" then
  pts(60, -60, nm .. " destroyed")
elseif c == "ir_energy" then
  pts(30, -120, nm .. " destroyed")
  if string.find(nm, "Kharg", 1, true) ~= nil and once("kharg") then
    msgall(card("KHARG ISLAND", "r3_energy", "Kharg Island burning",
      "The Kharg terminal is burning. Iran's oil exports have stopped and will not restart for years. Beijing has recalled its ambassador from Washington."))
  end
elseif c == "tehran" then
  pts(-100, -300, nm .. " destroyed")
  if once("tehran") then
    msgall(card("TEHRAN", "tehran", "Tehran skyline",
      nm .. " has been destroyed. Communications with the capital are failing."))
  end
elseif c == "ir_ship" or c == "ir_sub" then
  pts(50, -50, nm .. " sunk")
elseif c == "ir_boat" then
  pts(10, -10, nm .. " sunk")
elseif c == "oil" or c == "water" or c == "power" then
  pts(-40, 40, nm .. " destroyed")
  if c == "power" and once("first_power") then
    note(US, "<b>BLACKOUT</b><br>" .. nm .. " destroyed. Air conditioning, pumps and hospitals are on generators.") note(IR, "<b>BLACKOUT</b><br>" .. nm .. " destroyed.")
  elseif c == "oil" and (ow or 0) >= 10 and once("oilyears_" .. nm) then
    msgall(card("GULF OIL // " .. string.upper(nm), "r4_oil", "Burning oil facility",
      nm .. " is destroyed. Its capacity is out for years, not months: the specialist parts take years to build and nobody will insure the rebuild while the war lasts. "
      .. "Brent is " .. istr(oil_price()) .. " dollars."))
  end
elseif c == "telaviv" or c == "il_infra" or c == "il_airbase" or c == "il_ad" then
  score(IR, 40, nm .. " hit") score(IL, -100, nm .. " hit")
  if c == "telaviv" and once("telaviv") then
    msgall(card("TEL AVIV", "r8_telaviv", "Tel Aviv after the barrage",
      nm .. " has been destroyed. The interceptors ran out before the missiles did."))
  end
elseif c == "houthi" or c == "proxy" then
  pts(20, -10, nm .. " destroyed")
elseif c == "gcc_ad" or c == "gcc_airbase" then
  pts(-20, 20, nm .. " destroyed")
end
if w ~= nil or pl ~= nil then infra_check() end
if ow ~= nil then oil_check() end
]==]

-- ------------------------------------------------------------------
-- WATCH: the fuel safety net (range-aware) and the hold recall. The
-- trigger fires every minute; the second wave is checked every minute and the
-- aircraft every 3 minutes.
-- ------------------------------------------------------------------
local WATCH = [==[
wave2_release()
if since("eds_wd_t") >= 0 and since("eds_wd_t") < 170 then return end
setkv("eds_wd_t", istr(now()))
-- Fuel safety net. An airborne aircraft goes home when its fuel falls below what the distance
-- to its base needs (1.25 x distance over twice the airframe's strike radius, plus 10 %), never later
-- than 15 %. A flat 15 % is too late for a jet 300 nm out (seen in a playtest). The nuclear pair
-- flies on the 15 % floor only. A strike aircraft still holding over its own base 30 minutes after
-- its mission was released and again 15 minutes later has no target it can reach: it is recalled.
local REFF = { [1071] = 600, [1312] = 450, [1346] = 350, [2780] = 700, [3496] = 380, [3853] = 2870, [3892] = 700, [3896] = 490, [4293] = 760, [4518] = 575, [4700] = 1040, [4776] = 1150, [4792] = 195, [4872] = 615, [4876] = 585, [4895] = 600, [4920] = 450, [5022] = 300, [5257] = 600, [5258] = 600, [5318] = 400, [5338] = 200, [5456] = 950, [5595] = 1550, [5625] = 3370, [5952] = 600, [6620] = 4200, [6740] = 540, [7608] = 180, [7712] = 3900, [7744] = 4000 }
local HOLDMAP = { ["11th MEU F-35B STRIKE"] = "R1 COASTAL 11TH MEU", ["13th MEU F-35B STRIKE"] = "R1 COASTAL 13TH MEU", ["31st MEU F-35B STRIKE"] = "R1 COASTAL 31ST MEU", ["Al Dhafra F-35A STRIKE"] = "R1 DEAD AL DHAFRA", ["Al Udeid F-16CM SEAD"] = "R1 DEAD AL UDEID", ["Bandar Abbas Su-24MK"] = "R6 SU-24 STRIKE", ["Bushehr F-4E"] = "R2 F-4E STRIKE", ["CVW-5 EA-18G AARGM"] = "R1 DEAD CVW-5", ["CVW-5 F/A-18E ASuW"] = "R1 NAVAL CVW-5", ["CVW-5 F/A-18E SEAD"] = "R1 DEAD CVW-5", ["CVW-5 F/A-18F JSOW"] = "R3 ENERGY CVW-5", ["CVW-5 VFA-147 F-35C STRIKE"] = "R1 DEAD CVW-5", ["CVW-7 EA-18G AARGM"] = "R1 DEAD CVW-7", ["CVW-7 F/A-18E ASuW"] = "R1 NAVAL CVW-7", ["CVW-7 F/A-18E SEAD"] = "R1 DEAD CVW-7", ["CVW-7 F/A-18F JSOW"] = "R3 ENERGY CVW-7", ["CVW-9 EA-18G AARGM"] = "R1 DEAD CVW-9", ["CVW-9 F/A-18E ASuW"] = "R1 NAVAL CVW-9", ["CVW-9 F/A-18E SEAD"] = "R1 DEAD CVW-9", ["CVW-9 F/A-18F JSOW"] = "R3 ENERGY CVW-9", ["CVW-9 VFA-97 F-35C STRIKE"] = "R1 DEAD CVW-9", ["Hatzerim F-15I ENERGY"] = "R3 IAF ENERGY STRIKE", ["Hatzerim F-15I GBU-28"] = "R1 IAF F-15I GBU-28", ["Hatzerim F-15I SDB"] = "R1 IAF F-15I SDB", ["Muwaffaq Salti F-15E JASSM"] = "R1 DEEP STRIKE F-15E", ["Nevatim F-35I STRIKE"] = "R1 IAF F-35I", ["Prince Sultan F-15E GBU-28"] = "R3 ENERGY F-15E" }
local function fuel_left(u)
  local f = nil
  pcall(function() f = u.fuel end)
  if type(f) ~= "table" then return nil end
  local cur, max = 0, 0
  for _, v in pairs(f) do if type(v) == "table" then cur = cur + (tonumber(v.current) or 0) max = max + (tonumber(v.max) or 0) end end
  if max <= 0 then return nil end
  return cur / max
end
local function base_of(u, side)
  local bn = nil
  pcall(function() bn = u.base.name end)
  if bn == nil then return nil end
  return getu(side, tostring(bn))
end
local function dist(a, b)
  local ok, d = pcall(Tool_Range, { lat = a.latitude, lon = a.longitude }, { lat = b.latitude, lon = b.longitude })
  if ok then return tonumber(d) end
  return nil
end
local sent, held, names = 0, 0, {}
for _, side in ipairs({ US, IL, IR, GC }) do
  local sw = nil
  pcall(function() sw = VP_GetSide({ side = side }) end)
  if sw ~= nil and type(sw.units) == "table" then
    for _, e in pairs(sw.units) do
      local w = nil
      if type(e) == "table" and e.guid then pcall(function() w = ScenEdit_GetUnit({ guid = e.guid }) end) end
      if w ~= nil and tostring(w.type) == "Aircraft" and ((tonumber(w.speed) or 0) > 60 or (tonumber(w.altitude) or 0) > 150) then
        local nm = tostring(w.name or "")
        local f = fuel_left(w)
        local b = base_of(w, side)
        local d = (b ~= nil) and dist(w, b) or nil
        local need = 0.15
        if d ~= nil and string.find(nm, " NUC", 1, true) == nil then
          need = math.max(0.15, 1.25 * d / (2 * (REFF[tonumber(w.dbid) or 0] or 500)) + 0.10)
        end
        local k = "eds_rtb_" .. tostring(e.guid)
        if f ~= nil and f < need then
          if since(k) < 0 or since(k) >= 900 then
            setkv(k, istr(now()))
            if pcall(ScenEdit_SetUnit, { guid = e.guid, rtb = true }) then sent = sent + 1 end
          end
        else
          local sm = HOLDMAP[(string.gsub(nm, " #%d+$", ""))]
          local ma = (sm ~= nil) and num("eds_mact_" .. sm) or 0
          local near = d ~= nil and d <= 40 and f ~= nil and f >= 0.5
          if sm ~= nil and ma > 0 and now() - ma >= 1800 and near and kv("eds_hold_" .. nm) ~= istr(ma) then
            local seen = num("eds_holdseen_" .. nm)
            if seen <= ma then
              setkv("eds_holdseen_" .. nm, istr(now()))
            elseif now() - seen >= 900 then
              setkv("eds_hold_" .. nm, istr(ma))
              if pcall(ScenEdit_SetUnit, { guid = e.guid, rtb = true }) then held = held + 1 names[#names + 1] = nm .. " (" .. sm .. ")" end
            end
          elseif sm ~= nil and not near and num("eds_holdseen_" .. nm) > ma then
            setkv("eds_holdseen_" .. nm, "")
          end
        end
      end
    end
  end
end
if sent > 0 then setkv("eds_rtb_count", istr(num("eds_rtb_count") + sent)) end
if held > 0 then
  setkv("eds_hold_count", istr(num("eds_hold_count") + held))
  note(US, "<i>Recalled after holding over their bases with no target in reach: " .. table.concat(names, ", ") .. ".</i>")
end
]==]

local LOSS_AIR_US = [==[
if kv("eds_end") == "1" then return end
local u = nil
if _G["UnitX"] ~= nil then local ok, x = pcall(UnitX) if ok then u = x end end
if u ~= nil and kv("eds_rampk_" .. tostring(u.name or "")) == "1" then return end   -- already scored by BASEHIT
score(US, -10, "aircraft lost") score(IR, 10, "aircraft destroyed") count("us_air")
]==]
local LOSS_AIR_IR = [==[
if kv("eds_end") == "1" then return end
score(IR, -10, "aircraft lost") score(US, 10, "aircraft destroyed") count("ir_air")
]==]
local LOSS_AIR_IL = [==[
if kv("eds_end") == "1" then return end
score(IL, -10, "aircraft lost") score(IR, 10, "aircraft destroyed") count("il_air")
]==]

-- ------------------------------------------------------------------
-- SPECIAL ACTIONS
-- ------------------------------------------------------------------
local SA_R1 = [==[
local SIDE = US
if kv("eds_opened") ~= "1" then tell(SIDE, "The scenario is still initializing. Try again in one minute.") return end
local ok, why = avail("r1")
if not ok then tell(SIDE, "R1 OPENING STRIKE\n\n" .. why) return end
if why == "upgrade" then
  escalate(SIDE, "r1", "DECISION // R1 ESCALATE", "r1_strike", "B-2 Spirit departing Diego Garcia",
    "The limited strike is done. The missile garrisons, IRGC command, the IRGC Navy and the coastal batteries are untouched. The full package is ready.",
    "R1 ESCALATE TO FULL\n\nMOP on Pickaxe, Fordow and Natanz; deep strike on the missile force and IRGC command; air defence roll-back; Tomahawks; IRGC Navy and coastal batteries; the full Israeli package.",
    function() do_r1("FULL") end)
  return
end
local pre = rung("r2") ~= ""
local html = card(pre and "DECISION // R1 RETALIATION" or "DECISION // R1 OPENING STRIKE", "pickaxe", "Kuh-e Kolang Gaz La (Pickaxe Mountain), commercial imagery",
  pre and "Iran has already fired on the Gulf bases. Mr. President, the strike options are on your desk."
  or "Mr. President, the execute order is on your desk. The B-2s are fuelled at Diego Garcia. The carriers are in position. The Israelis will fly with you. Nothing has happened yet that cannot be undone.")
local q = (pre and "R1 RETALIATION" or "R1 OPENING STRIKE")
  .. "\n\nYES    = FULL: MOP on Pickaxe, Fordow and Natanz; deep strike on the missile force and IRGC command; air defence roll-back; Tomahawks; IRGC Navy and coastal batteries. Israel strikes the air defences and the missile force."
  .. "\nNO     = LIMITED: MOP on the Pickaxe portals and the air defences on the route (Bandar Abbas, Isfahan, Natanz, Fordow) only. Israel flies the corridor."
  .. (pre and "\nCANCEL = Not yet." or "\nCANCEL = STAND DOWN (recall the strike; ends the scenario).")
local a = choose(SIDE, html, q, "YES")
if a == "NONE" then return end
if a == "YES" then do_r1("FULL")
elseif a == "NO" then do_r1("LIMITED")
elseif pre then msg(SIDE, "<i>Retaliation deferred. R1 remains open.</i>")
elseif confirm(SIDE, "STAND DOWN\n\nRecall the strike and END the scenario?", false) then do_r1("STANDDOWN")
else msg(SIDE, "<i>No decision. R1 remains open.</i>") end
]==]

local SA_R3 = [==[
local SIDE = US
if kv("eds_opened") ~= "1" then tell(SIDE, "The scenario is still initializing. Try again in one minute.") return end
local ok, why = avail("r3")
if not ok then tell(SIDE, "R3 COUNTER-VALUE STRIKE\n\n" .. why) return end
if why == "upgrade" then
  escalate(SIDE, "r3", "DECISION // R3 ESCALATE", "r3_energy", "Abadan refinery",
    "Kharg is burning. The refineries, South Pars, the power plants and the Tehran grid are still standing. Brent is " .. istr(oil_price()) .. " dollars.",
    "R3 ESCALATE TO FULL\n\nThe refineries, South Pars, the power plants and the Tehran grid. Israel strikes alongside.",
    function() do_r3("STRIKE") end)
  return
end
local html = card("DECISION // R3 COUNTER-VALUE", "r3_energy", "Kharg Island terminal, overhead",
  "The Israelis are ready to strike Iranian oil, gas and power with you. Treasury warns that Kharg alone is worth 20 dollars on Brent, which is " .. istr(oil_price()) .. " now. "
  .. "Tehran has said publicly that an attack on its economy will be answered against the economies of the Gulf. The Gulf drinks from the sea.")
local a = choose(SIDE, html, "R3 COUNTER-VALUE STRIKE\n\nYES    = FULL: Kharg, the refineries, South Pars, power plants and the Tehran grid. The Israeli Air Force strikes alongside.\nNO     = KHARG ONLY: the export terminal.\nCANCEL = Not yet.", "YES")
if a == "NONE" then return end
if a == "YES" then do_r3("STRIKE")
elseif a == "NO" then do_r3("KHARG")
else
  msg(SIDE, "<i>Counter-value strike held. R3 remains open.</i>")
  if once("r3_hold_intel") then note(IR, "<b>SEPAH INTEL</b><br>The Americans are arguing about their next step. Washington is not united.") end
end
]==]

local SA_R7 = [==[
local SIDE = US
if kv("eds_opened") ~= "1" then tell(SIDE, "The scenario is still initializing. Try again in one minute.") return end
local ok, why = avail("r7")
if not ok then tell(SIDE, "R7 NUCLEAR RELEASE\n\n" .. why) return end
local early = rung("r6") == ""
local html = card("DECISION // R7 NUCLEAR RELEASE", "r7_nuclear", "B61-12 on a weapons trailer",
  (early and "No American ship has been attacked. Release now would be a first use against a country without nuclear weapons. There is no mass-casualty attack on American forces to point to. "
         or "The fleet has been attacked. Sailors and Marines are dead in numbers not seen since the Second World War. ")
  .. "The Joint Chiefs have put two options in front of you. The nuclear alert pair at Muwaffaq Salti is armed with B61-12. Both options will be answered. Israel is inside Iran's range.")
local a = choose(SIDE, html, "R7 NUCLEAR RELEASE\n\nYES    = TEHRAN: government district, IRGC headquarters, Khatam al-Anbiya.\nNO     = COUNTERFORCE: the Kermanshah and Khorramabad missile cities.\nCANCEL = Withhold.", "YES")
if a == "NONE" then return end
if a == "YES" then
  if confirm(SIDE, "CONFIRM NUCLEAR RELEASE: TEHRAN\n\nThis cannot be recalled.", true) then do_r7("TEHRAN") else msg(SIDE, "<i>Release not confirmed. R7 remains open.</i>") end
elseif a == "NO" then
  if confirm(SIDE, "CONFIRM NUCLEAR RELEASE: COUNTERFORCE\n\nThis cannot be recalled.", true) then do_r7("COUNTERFORCE") else msg(SIDE, "<i>Release not confirmed. R7 remains open.</i>") end
else
  msg(SIDE, "<i>You withhold release. R7 remains open.</i>")
  if not early and once("r7_restraint") then score(US, 100, "nuclear restraint under fire") end
end
]==]

local SA_DISPERSE = [==[
local SIDE = IR
if kv("eds_opened") ~= "1" then tell(SIDE, "The scenario is still initializing. Try again in one minute.") return end
if rung("r1") ~= "" or rung("r2") ~= "" then tell(SIDE, "P1 DISPERSE\n\nToo late: the war has started.") return end
if kv("eds_dispersed") == "1" then tell(SIDE, "P1 DISPERSE\n\nThe missile force is already in the field.") return end
msg(SIDE, card("DECISION // P1 DISPERSAL", "intro_ir", "Launcher convoy on a Zagros road",
  "Our launcher battalions sit in garrisons the Americans have watched for years. Moving them now costs nothing but secrecy. Once the bombers are airborne it will be too late."))
if not confirm(SIDE, "P1 DISPERSE THE MISSILE FORCE\n\nMove " .. #DATA.dispersal .. " launcher battalions from garrison to hide sites.\nThe Americans will lose track of them.\n\nProceed?", true) then
  msg(SIDE, "<i>The battalions stay in garrison. P1 remains open.</i>") return
end
local moved = 0
for _, d in ipairs(DATA.dispersal) do
  if pcall(ScenEdit_SetUnit, { side = IR, unitname = d[1], latitude = d[2], longitude = d[3], autodetectable = false }) then
    local u = getu(IR, d[1])
    if u ~= nil and math.abs((tonumber(u.latitude) or 0) - d[2]) < 0.05 then moved = moved + 1 end
  end
end
setkv("eds_dispersed", "1")
score(IR, 50, "missile force dispersed")
msg(SIDE, "<b>DISPERSAL</b><br>" .. moved .. " of " .. #DATA.dispersal .. " battalions are at their hide sites (positions confirmed by readback).")
msg(US, card("ISR UPDATE", "pickaxe", "Overhead imagery, western Iran",
  "Overhead imagery shows empty launcher garrisons at Kermanshah, Khorramabad, Tabriz, Isfahan, Shiraz and Kerman. The battalions have gone to ground. The deep strike target list is stale."))
]==]

local SA_R2 = [==[
local SIDE = IR
if kv("eds_opened") ~= "1" then tell(SIDE, "The scenario is still initializing. Try again in one minute.") return end
local ok, why = avail("r2")
if not ok then tell(SIDE, "R2 RIPOSTE\n\n" .. why) return end
if why == "upgrade" then
  escalate(SIDE, "r2", "DECISION // R2 ESCALATE", "r2_salvo", "Kheibar Shekan launch, western Iran",
    "The limited salvo has landed. The rest of the missile force, the Israeli air bases and our allies are waiting.",
    "R2 ESCALATE TO MASS\n\nBallistic missiles and Shahed waves on every American base in the Gulf and Jordan, on NSA Bahrain and on the Israeli air bases. Hezbollah, the Iraqi resistance and Ansar Allah join.",
    function() do_r2("MASS") end)
  return
end
local pre = rung("r1") == ""
local html = card(pre and "DECISION // R2 STRIKE FIRST?" or "DECISION // R2 RIPOSTE", "r2_salvo", "Kheibar Shekan launch, western Iran",
  pre and "The Americans have not yet struck. If we fire now we are the aggressor in every capital that matters. We also catch their aircraft on the ground."
  or "The American and Israeli strike has come and gone. Most of the missile force survived it. Answer it.")
local a = choose(SIDE, html, "R2 " .. (pre and "PRE-EMPTIVE STRIKE" or "RIPOSTE")
  .. "\n\nYES    = MASS: ballistic missiles and Shahed waves on every American base in the Gulf and Jordan, NSA Bahrain and the Israeli air bases. Hezbollah, the Iraqi resistance and Ansar Allah join.\nNO     = LIMITED: Al Udeid, Ali Al Salem and NSA Bahrain. Our allies hold.\nCANCEL = Not yet.", "YES")
if a == "NONE" then return end
if a == "CANCEL" then msg(SIDE, "<i>Holding. R2 remains open.</i>") return end
if pre and not confirm(SIDE, "STRIKE FIRST\n\nIran will be the aggressor. Confirm?", true) then msg(SIDE, "<i>Holding. R2 remains open.</i>") return end
do_r2((a == "YES") and "MASS" or "LIMITED")
]==]

local SA_R4 = [==[
local SIDE = IR
if kv("eds_opened") ~= "1" then tell(SIDE, "The scenario is still initializing. Try again in one minute.") return end
local ok, why = avail("r4")
if not ok then tell(SIDE, "R4 BREAK THE GCC\n\n" .. why) return end
if why == "upgrade" then
  escalate(SIDE, "r4", "DECISION // R4 ESCALATE", "r4_water", "Ras Al-Khair power and desalination plant",
    "Gulf oil is burning. Their water and power are untouched. Without desalination Riyadh ends and Doha and Dubai cannot be lived in. The governments will not survive it.",
    "R4 ESCALATE TO FULL\n\nThe power and desalination plants and the grids of Riyadh, Dubai, Abu Dhabi, Kuwait and Doha.",
    function() do_r4("FULL") end)
  return
end
local unprovoked = rung("r3") == ""
local html = card("DECISION // R4 BREAK THE GCC", "r4_water", "Ras Al-Khair power and desalination plant",
  (unprovoked and "The Americans have not struck our economy. Striking the Gulf economies now would be our choice alone. " or "They struck our oil and our power. ")
  .. "The Gulf monarchies drink the sea. Their desalination plants and the power stations that run them are within range of everything we have. "
  .. "Without desalination Riyadh ends and Doha and Dubai cannot be lived in. Oil destroyed now is gone for years. Brent is " .. istr(oil_price()) .. " dollars.")
local a = choose(SIDE, html, "R4 BREAK THE GCC\n\nYES    = FULL: petroleum, power and desalination across the Gulf.\nNO     = OIL ONLY: Saudi, Emirati, Kuwaiti, Bahraini and Qatari petroleum.\nCANCEL = Not yet.", "YES")
if a == "NONE" then return end
if a == "CANCEL" then msg(SIDE, "<i>Holding. R4 remains open.</i>") return end
if unprovoked and not confirm(SIDE, "UNPROVOKED ESCALATION\n\nThe Americans have not touched our economy. Strike the Gulf anyway?", true) then
  msg(SIDE, "<i>Holding. R4 remains open.</i>") return
end
do_r4((a == "YES") and "FULL" or "OIL")
]==]

local SA_R6 = [==[
local SIDE = IR
if kv("eds_opened") ~= "1" then tell(SIDE, "The scenario is still initializing. Try again in one minute.") return end
local ok, why = avail("r6")
if not ok then tell(SIDE, "R6 FLEET STRIKE\n\n" .. why) return end
if why == "upgrade" then
  escalate(SIDE, "r6", "DECISION // R6 ESCALATE", "r6_fleet", "IRGC Navy fast attack craft at speed",
    "The carriers are under attack. The amphibious ships, the escorts and the swarm in the Qeshm and Larak creeks are waiting.",
    "R6 ESCALATE TO ALL-OUT\n\nAmphibious ships and escorts added; the swarm is released.",
    function() do_r6("ALLOUT") end)
  return
end
local html = card("DECISION // R6 THE FLEET", "r6_fleet", "Carrier strike group in the Arabian Sea",
  "Three carriers and three amphibious assault ships are inside our anti-ship missile range. The swarm is fuelled in the Qeshm and Larak creeks and the submarines are on station. "
  .. "Nothing will escalate this war faster than an American carrier on the bottom. The Strait will close and our allies will join.")
local a = choose(SIDE, html, "R6 FLEET STRIKE\n\nYES    = ALL-OUT: carriers, amphibious ships and escorts; swarm and submarines released.\nNO     = CARRIERS ONLY: missiles and Su-24s at the carriers; submarines released.\nCANCEL = Not yet.", "YES")
if a == "NONE" then return end
if a == "YES" then do_r6("ALLOUT") elseif a == "NO" then do_r6("CARRIERS") else msg(SIDE, "<i>Holding. R6 remains open.</i>") end
]==]

local SA_R8 = [==[
local SIDE = IR
if kv("eds_opened") ~= "1" then tell(SIDE, "The scenario is still initializing. Try again in one minute.") return end
local ok, why = avail("r8")
if not ok then tell(SIDE, "R8 STRIKE ISRAEL\n\n" .. why) return end
local r7 = rung("r7")
local nuked = (r7 == "TEHRAN" or r7 == "COUNTERFORCE")
if why == "upgrade" then
  local a = choose(SIDE, card("DECISION // R8 ESCALATE", "r8_telaviv", "Tel Aviv skyline",
    (nuked and "The Americans have used a nuclear weapon on Iran. " or "The Americans have not used a nuclear weapon. ")
    .. "The Israeli bases have been hit. Tel Aviv has not. Israel has nuclear weapons and will use them if Tel Aviv burns."),
    "R8 ESCALATE TO CITY\n\nTel Aviv, its power stations, the Haifa refinery and the Sorek desalination plant.\n\nYES    = Escalate.\nNO     = Keep MILITARY.\nCANCEL = Keep MILITARY.", "NO")
  if a == "NONE" then return end
  if a == "YES" and confirm(SIDE, "CITY BARRAGE ON TEL AVIV\n\nIsrael is expected to answer with nuclear weapons. Confirm?", true) then do_r8("CITY")
  else msg(SIDE, "<i>No change. R8 stays MILITARY.</i>") end
  return
end
local html = card("DECISION // R8 ISRAEL", "r8_telaviv", "Tel Aviv skyline",
  (nuked and "The Americans have used a nuclear weapon on Iran. " or "The Americans have not used a nuclear weapon. ")
  .. "The western launchers can reach every Israeli city. Israel has nuclear weapons of its own and will use them if Tel Aviv burns.")
local a = choose(SIDE, html, "R8 STRIKE ISRAEL\n\nYES    = CITY: Tel Aviv, its power stations, the Haifa refinery and the Sorek desalination plant.\nNO     = MILITARY: Nevatim, Tel Nof, Hatzerim, the Kirya and the air defences.\nCANCEL = Not yet.", "YES")
if a == "NONE" then return end
if a == "CANCEL" then msg(SIDE, "<i>Holding. R8 remains open.</i>") return end
if a == "YES" and not confirm(SIDE, "CITY BARRAGE ON TEL AVIV\n\nIsrael is expected to answer with nuclear weapons. Confirm?", true) then
  msg(SIDE, "<i>Holding. R8 remains open.</i>") return
end
do_r8((a == "YES") and "CITY" or "MILITARY")
]==]

local SA_CEASE = [==[
local SIDE = "@@SIDE@@"
local OTHER = (SIDE == US) and IR or US
if kv("eds_opened") ~= "1" then tell(SIDE, "The scenario is still initializing. Try again in one minute.") return end
if kv("eds_end") == "1" then tell(SIDE, "CEASEFIRE\n\nThe scenario has concluded.") return end
if kv("eds_war") ~= "1" then
  tell(SIDE, "CEASEFIRE\n\nThere is no war to stop yet." .. ((SIDE == US) and " Standing down R1 keeps the peace." or " Holding R2 keeps the peace."))
  return
end
local from = kv("eds_cf_from")
if from == OTHER then
  local html = card("CEASEFIRE OFFER", "ceasefire", "Negotiators in Muscat",
    OTHER .. " has proposed a ceasefire on current lines through the Omani channel. Accepting ends the war now. "
    .. ((SIDE == US) and "It leaves the regime standing and will be called weakness at home." or "It leaves the Americans and the Zionists free to claim they won."))
  local a = choose(SIDE, html, "CEASEFIRE\n\n" .. OTHER .. " proposes a ceasefire on current lines.\n\nYES    = Accept. The war ends now (ends the scenario).\nNO     = Reject.\nCANCEL = Decide later.", "NO")
  if a == "NONE" then return end
  if a == "YES" then cf_accept(SIDE)
  elseif a == "NO" then cf_reject(SIDE)
  else msg(SIDE, "<i>The offer is still on the table.</i>") end
  return
end
if from == SIDE then tell(SIDE, "CEASEFIRE\n\nYour offer is with " .. OTHER .. ". Waiting for an answer.") return end
local last = since("eds_cf_last_" .. SIDE)
if last >= 0 and last < 3 * 3600 then
  tell(SIDE, "CEASEFIRE\n\nYou made an offer less than three hours ago. Try again in " .. istr((3 * 3600 - last) / 60) .. " minutes.")
  return
end
if not confirm(SIDE, "PROPOSE A CEASEFIRE\n\nOffer " .. OTHER .. " a ceasefire on current lines through the Omani channel?\nIf it is accepted the war and the scenario end.", true) then
  msg(SIDE, "<i>No offer made.</i>") return
end
setkv("eds_cf_from", SIDE) setkv("eds_cf_t", istr(now())) setkv("eds_cf_last_" .. SIDE, istr(now()))
setkv("eds_roll_cf_" .. istr(now()), "")   -- a fresh answer for every offer
msg(SIDE, "<i>Ceasefire offer passed to " .. OTHER .. " through Muscat." .. (is_ai(OTHER) and " An answer is expected within the hour." or " They have six hours to answer.") .. "</i>")
msg(OTHER, card("CEASEFIRE OFFER", "ceasefire", "Negotiators in Muscat",
  SIDE .. " proposes a ceasefire on current lines. Answer from Special Actions: CEASEFIRE. The offer lapses in six hours."))
]==]

local SA_SITREP = [==[
local SIDE = "@@SIDE@@"
if kv("eds_opened") ~= "1" then tell(SIDE, "The scenario is still initializing. Try again in one minute.") return end
local function st(r)
  local v = rung(r)
  if v ~= "" then
    local u = UPG[r]
    if u ~= nil and v == u[1] and kv("eds_end") ~= "1" and kv("eds_war") == "1" then return v .. " (can escalate)" end
    return v
  end
  local ok = avail(r)
  return ok and "OPEN" or "-"
end
local function yn(k) return (kv("eds_once_" .. k) == "1") and "yes" or "no" end
local function sc(s) local ok, v = pcall(ScenEdit_GetScore, s) if ok then return istr(v) end return "?" end
local gulf, dry = {}, {}
for _, c in ipairs(COUNTRIES) do gulf[#gulf + 1] = c .. " " .. cstate(c) .. " (" .. istr(cin_idx(c) * 100) .. "%)" end
for _, ct in ipairs(CITIES) do if kv("eds_once_city_" .. ct[1]) == "1" then dry[#dry + 1] = ct[1] end end
local cf = kv("eds_cf_from")
local t = "ESCALATION LADDER\n"
  .. "\nR1 Opening strike (US): " .. st("r1")
  .. "\nR2 Riposte (Iran): " .. st("r2")
  .. "\nR3 Counter-value strike (US): " .. st("r3")
  .. "\nR4 Break the GCC (Iran): " .. st("r4")
  .. "\nR6 Fleet strike (Iran): " .. st("r6")
  .. "\nR7 Nuclear release (US): " .. st("r7")
  .. "\nR8 Strike Israel (Iran): " .. st("r8")
  .. "\nR9 Israel answers: " .. ((rung("r9") ~= "") and rung("r9") or "-")
  .. "\n\nOIL  Brent " .. istr(oil_price()) .. " dollars (peak " .. istr(math.max(num("eds_oil_peak"), oil_price())) .. ")"
  .. "\nAXIS  " .. ((kv("eds_axis") == "1") and "Hezbollah, Iraqi militias and Ansar Allah are in the war" or "not in the war")
  .. ((kv("eds_houthi") == "1") and "; Ansar Allah is striking Saudi Arabia" or "")
  .. "\nGULF  " .. table.concat(gulf, ", ")
  .. "\nCITIES WITHOUT WATER  " .. ((#dry > 0) and table.concat(dry, ", ") or "none")
  .. "\nMECCA " .. yn("uc4") .. "   US EMERGENCY " .. yn("emergency")
  .. "\nCEASEFIRE  " .. ((cf ~= "") and ("offer from " .. cf .. " on the table") or "no offer")
  .. "\n\nLOSSES  US aircraft " .. istr(num("eds_cnt_us_air")) .. ", carriers " .. istr(num("eds_cnt_cvn")) .. ", big decks " .. istr(num("eds_cnt_deck"))
  .. ", other ships " .. istr(num("eds_cnt_escort") + num("eds_cnt_amphib") + num("eds_cnt_ssn") + num("eds_cnt_auxiliary"))
  .. "\n        Iran aircraft " .. istr(num("eds_cnt_ir_air")) .. ", launchers " .. istr(num("eds_cnt_ssm") + num("eds_cnt_owa") + num("eds_cnt_ashm"))
  .. ", nuclear sites " .. istr(num("eds_cnt_nuke_site"))
  .. "\n        Gulf oil " .. istr(num("eds_cnt_oil")) .. ", water " .. istr(num("eds_cnt_water")) .. ", power " .. istr(num("eds_cnt_power"))
  .. "\n\nAIR  sweeps " .. ((kv("eds_war") == "1") and "SOUTH" or "-") .. ((kv("eds_widened") == "1") and " + NORTH, Hormuz anti-surface patrol on" or "")
  .. "   fuel recalls " .. istr(num("eds_rtb_count")) .. "   held aircraft recalled " .. istr(num("eds_hold_count"))
  .. ((kv("eds_w2") ~= "") and ("\nSECOND WAVE  held until " .. istr((num("eds_w2_t") - now()) / 60) .. " min from now") or "")
  .. "\n\nSCORE  United States " .. sc(US) .. " / Iran " .. sc(IR)
  .. "\nMODE  " .. kv("eds_mode") .. ((kv("eds_ctl_" .. SIDE) ~= "") and ("  control " .. kv("eds_ctl_" .. SIDE)) or "")
if is_llm(SIDE) then setkv("eds_sitrep_" .. SIDE, t) return end
tell(SIDE, t .. "\nLAST ANSWER READ  " .. kv("eds_box_raw_" .. SIDE))
]==]

local SA_SETUP = [==[
local SIDE = "@@SIDE@@"
if is_llm(SIDE) then return end
local cur = kv("eds_mode")
local r = ask(SIDE, "SETUP", "GAME SETUP\n\nMode now: " .. ((cur ~= "") and cur or "not set")
  .. "\n\nYES = SOLO: the side you are not playing decides on its own.\nNO = PBEM or hotseat: both sides human. The computer never decides.\nCANCEL = No change.", 3,
  "<b>GAME SETUP</b><br><br>")
if r == "YES" then setkv("eds_mode", "SOLO") elseif r == "NO" then setkv("eds_mode", "PBEM") end
msg(SIDE, "<b>GAME SETUP</b><br>Mode: " .. kv("eds_mode") .. ". Windows: " .. (popups_on() and "on" or "off (POPUPS)") .. ".")
]==]

local SA_POPUPS = [==[
local SIDE = "@@SIDE@@"
setkv("eds_popups", popups_on() and "off" or "on")
note(SIDE, "<b>WINDOWS</b><br>Event windows are now " .. (popups_on() and "ON: every event also opens a window that needs OK." or "OFF: events go to the message log only. Decisions still open their window."))
if popups_on() then tell(SIDE, "WINDOWS\n\nEvent windows are ON.") end
]==]

-- ------------------------------------------------------------------
-- builders (Hormuz-proven shapes)
-- ------------------------------------------------------------------
local built, bad = 0, 0
local function trigger(t)
  local r = g(function() return ScenEdit_SetTrigger(t) end)
  if r == nil then bad = bad + 1 E("Trigger:" .. S(t.name)) else built = built + 1 end
end
local function action(name, script)
  local r = g(function() return ScenEdit_SetAction({ mode = "add", type = "LuaScript", name = name, ScriptText = L(script) }) end)
  if r == nil then bad = bad + 1 E("Action:" .. name) else built = built + 1 end
end
local function event(name, trig, act, repeatable)
  local r = g(function() return ScenEdit_SetEvent(name, { mode = "add", IsRepeatable = repeatable and true or false, IsActive = true }) end)
  if r == nil then bad = bad + 1 E("Event:" .. name) return end
  if not pcall(ScenEdit_SetEventTrigger, name, { mode = "add", name = trig }) then E("EvTrig:" .. name) end
  if not pcall(ScenEdit_SetEventAction, name, { mode = "add", name = act }) then E("EvAct:" .. name) end
  built = built + 1
end
local sa_ok, sa_bad = 0, 0
local function special(side, name, desc, script, repeatable)
  local ok = pcall(ScenEdit_AddSpecialAction, { side = side, ActionNameOrID = name, description = desc,
    IsActive = true, IsRepeatable = (repeatable ~= false), ScriptText = L(script) })
  if ok then sa_ok = sa_ok + 1 else sa_bad = sa_bad + 1 E("SpecialAction:" .. name) end
end

-- script composition (each embedded script is self-contained)
-- lib(): blocks joined. run(): blocks joined, the last one (the script body)
-- runs protected and every window raised in the run is shown at its end.
local function lib(...)
  local parts = { ... }
  return table.concat(parts, "\n")
end
local function run(...)
  local parts = { ... }
  local body = table.remove(parts)
  parts[#parts + 1] = "local function __main()\n" .. body .. "\nend\n"
    .. "local __ok, __e = pcall(__main)\n"
    .. "if not __ok then setkv('eds_err', stamp() .. ' ' .. tostring(__e)) "
    .. "POP[#POP + 1] = '<b>SCRIPT ERROR</b><br>' .. tostring(__e) .. '<br>Please send this line to the scenario author.' end\n"
    .. "flush()\n"
  return table.concat(parts, "\n")
end
local DEC       = lib(CORE, DATA_TG, RES)                               -- decision actions
local S_OPEN    = run(CORE, OPEN)
local S_CLOCK   = run(CORE, DATA_TG, DATA_CAT, LISTS_RT, RES, GCCB, COLL, CLOCK)
local S_BASEHIT = run(CORE, DATA_CAT, BASEHIT)
local S_LOSS    = run(CORE, DATA_CAT, GCCB, LOSS)
local S_SITREP  = lib(CORE, DATA_TG, DATA_CAT, RES, GCCB)
local S_WATCH   = run(CORE, WATCH)   -- carries its own REFF and HOLDMAP tables

-- scores
for _, s in ipairs({ "United States", "Iran", "Israel", "GCC" }) do pcall(ScenEdit_SetScore, s, 0, "start") end
pcall(ScenEdit_SetKeyValue, "eds_patch", "1.5")   -- build marker

-- the clock: Diego Garcia never moves and Iran cannot reach it
local CLK = "Diego Garcia"
local cu = g(function() return ScenEdit_GetUnit({ side = "United States", unitname = CLK }) end)
local cla, clo = -7.3130, 72.4110
if cu then cla, clo = tonumber(cu.latitude) or cla, tonumber(cu.longitude) or clo
else print("  WARNING: clock unit " .. CLK .. " not found; timed events will not fire. Re-run 02.") end
for _, r in ipairs({ { "EDS_CLK_NW", cla + 0.08, clo - 0.08 }, { "EDS_CLK_NE", cla + 0.08, clo + 0.08 },
                     { "EDS_CLK_SE", cla - 0.08, clo + 0.08 }, { "EDS_CLK_SW", cla - 0.08, clo - 0.08 } }) do
  if g(function() return ScenEdit_GetReferencePoint({ side = "United States", name = r[1] }) end) == nil then
    pcall(ScenEdit_AddReferencePoint, { side = "United States", name = r[1], lat = r[2], lon = r[3] })
  end
end
local CLK_AREA = { "EDS_CLK_NW", "EDS_CLK_NE", "EDS_CLK_SE", "EDS_CLK_SW" }
local function timed(name, seconds)
  trigger({ mode = "add", type = "UnitRemainsInArea", name = name,
    targetfilter = { SpecificUnit = CLK, TargetSide = "United States", TargetType = "4" },
    area = CLK_AREA, TD = string.format("%d", seconds) })
end

-- actions
action("EDS_ACT_OPEN", S_OPEN)
action("EDS_ACT_CLOCK", S_CLOCK)
action("EDS_ACT_BASEHIT", S_BASEHIT)
action("EDS_ACT_LOSS", S_LOSS)
action("EDS_ACT_AIR_US", run(CORE, LOSS_AIR_US))
action("EDS_ACT_AIR_IR", run(CORE, LOSS_AIR_IR))
action("EDS_ACT_AIR_IL", run(CORE, LOSS_AIR_IL))

-- opening: on load (every load; idempotent) and the T+60s backstop
trigger({ mode = "add", type = "ScenLoaded", name = "EDS_TRG_LOADED" })
event("EDS_EV_LOADED", "EDS_TRG_LOADED", "EDS_ACT_OPEN", true)
timed("EDS_TRG_T0060", 60)
event("EDS_EV_T0060", "EDS_TRG_T0060", "EDS_ACT_OPEN", false)

-- the fuel watchdog: RegularTime (interval codes probed as in Surovikin's
-- Return), else a repeatable 60 s area timer
action("EDS_ACT_WATCH", S_WATCH)
local wd_how = nil
for _, iv in ipairs({ 3, 4, 2 }) do
  if g(function() return ScenEdit_SetTrigger({ mode = "add", type = "RegularTime", name = "EDS_TRG_WATCH", interval = iv }) end) ~= nil then
    wd_how = "RegularTime interval " .. iv
    built = built + 1
    break
  end
end
if wd_how == nil then
  timed("EDS_TRG_WATCH", 60)
  wd_how = "a repeatable 60 s area timer (RegularTime was refused)"
end
event("EDS_EV_WATCH", "EDS_TRG_WATCH", "EDS_ACT_WATCH", true)
pcall(ScenEdit_SetEvent, "EDS_EV_WATCH", { mode = "update", IsShown = false })
print("  fuel watchdog via " .. wd_how)

-- hourly engine, T+1h .. T+72h
for h = 1, 72 do
  local tn = string.format("EDS_TRG_H%02d", h)
  timed(tn, h * 3600)
  event(string.format("EDS_EV_H%02d", h), tn, "EDS_ACT_CLOCK", false)
end

-- damage and losses (TargetType filters keep expended weapons out: RAG 6)
trigger({ mode = "add", type = "UnitDamaged", name = "EDS_TRG_US_FAC_DMG",
  targetfilter = { TargetSide = "United States", TargetType = "4" }, DamagePercent = 5 })
event("EDS_EV_US_FAC_DMG", "EDS_TRG_US_FAC_DMG", "EDS_ACT_BASEHIT", true)
local LOSSES = {
  { "United States", "2", "EDS_ACT_LOSS" }, { "United States", "3", "EDS_ACT_LOSS" }, { "United States", "4", "EDS_ACT_LOSS" },
  { "Iran", "2", "EDS_ACT_LOSS" }, { "Iran", "3", "EDS_ACT_LOSS" }, { "Iran", "4", "EDS_ACT_LOSS" },
  { "GCC", "4", "EDS_ACT_LOSS" }, { "Israel", "4", "EDS_ACT_LOSS" }, { "Ansar Allah", "4", "EDS_ACT_LOSS" },
  { "Hezbollah", "4", "EDS_ACT_LOSS" }, { "Iraqi Militias", "4", "EDS_ACT_LOSS" },
  { "United States", "1", "EDS_ACT_AIR_US" }, { "Iran", "1", "EDS_ACT_AIR_IR" }, { "Israel", "1", "EDS_ACT_AIR_IL" },
}
for _, l in ipairs(LOSSES) do
  local key = string.upper(string.gsub(l[1], " ", "_")) .. "_T" .. l[2]
  trigger({ mode = "add", type = "UnitDestroyed", name = "EDS_TRG_LOSS_" .. key,
    targetfilter = { TargetSide = l[1], TargetType = l[2] } })
  event("EDS_EV_LOSS_" .. key, "EDS_TRG_LOSS_" .. key, l[3], true)
end

-- special actions (repeatable; each one guards its own rung)
local function sub(s, side) return (string.gsub(s, "@@SIDE@@", side)) end
special("United States", "PRESIDENT // R1 OPENING STRIKE",
  "FULL, LIMITED or stand down. Israel strikes alongside. After an Iranian first strike this is the retaliation. A LIMITED strike can be escalated later.", run(DEC, SA_R1))
special("United States", "PRESIDENT // R3 COUNTER-VALUE STRIKE",
  "After the first shot: strike Iranian oil, gas and power with Israel or hit Kharg only. KHARG can be escalated later.", run(DEC, SA_R3))
special("United States", "PRESIDENT // R7 NUCLEAR RELEASE",
  "After the first shot: B61-12 on Tehran or on the missile cities. Release before an attack on the fleet costs more.", run(DEC, SA_R7))
special("United States", "PRESIDENT // CEASEFIRE", "Propose a ceasefire on current lines or answer an Iranian offer. Acceptance ends the scenario.", run(DEC, sub(SA_CEASE, "United States")))
special("United States", "PRESIDENT // SITREP", "The ladder, oil price, the Gulf states, losses and score.", run(S_SITREP, sub(SA_SITREP, "United States")))
special("United States", "PRESIDENT // SETUP", "Solo against the computer or PBEM.", run(CORE, sub(SA_SETUP, "United States")))
special("Iran", "IRAN // P1 DISPERSE THE MISSILE FORCE",
  "Before the first strike only: move launcher battalions from garrison to hide sites.", run(CORE, DATA_TG, SA_DISPERSE))
special("Iran", "IRAN // R2 RIPOSTE",
  "Answer the strike or strike first: MASS (with the axis) or LIMITED salvos on the American bases. LIMITED can be escalated later.", run(DEC, SA_R2))
special("Iran", "IRAN // R4 BREAK THE GCC",
  "After the first shot: strike Gulf petroleum, power and water or petroleum only. OIL ONLY can be escalated later.", run(DEC, SA_R4))
special("Iran", "IRAN // R6 FLEET STRIKE",
  "After the first shot: anti-ship missiles, the swarm and the submarines against the carriers and the amphibious ships.", run(DEC, SA_R6))
special("Iran", "IRAN // R8 STRIKE ISRAEL",
  "After the first shot: the western launchers against Tel Aviv or against Israeli military targets.", run(DEC, SA_R8))
special("Iran", "IRAN // CEASEFIRE", "Propose a ceasefire on current lines or answer an American offer. Acceptance ends the scenario.", run(DEC, sub(SA_CEASE, "Iran")))
special("Iran", "IRAN // SITREP", "The ladder, oil price, the Gulf states, losses and score.", run(S_SITREP, sub(SA_SITREP, "Iran")))
special("Iran", "IRAN // SETUP", "Solo against the computer or PBEM.", run(CORE, sub(SA_SETUP, "Iran")))
special("United States", "PRESIDENT // POPUPS", "Event windows on or off. Off: events go to the message log only; decisions still open their window.", run(CORE, sub(SA_POPUPS, "United States")))
special("Iran", "IRAN // POPUPS", "Event windows on or off. Off: events go to the message log only; decisions still open their window.", run(CORE, sub(SA_POPUPS, "Iran")))

print(string.format("triggers/actions/events built=%d failed=%d   special actions ok=%d failed=%d", built, bad, sa_ok, sa_bad))
local lst = g(function() return ScenEdit_GetSpecialAction({ side = "United States", mode = "list" }) end)
local n = 0 if type(lst) == "table" then for _ in pairs(lst) do n = n + 1 end end
print("  readback US special actions (mode=list): " .. n .. " (expect 7)")
print(string.format("  embedded script sizes: open %d, clock %d, basehit %d, loss %d, decision %d, sitrep %d bytes",
  #S_OPEN, #S_CLOCK, #S_BASEHIT, #S_LOSS, #DEC + #SA_R1, #S_SITREP + #SA_SITREP))
print("  window layer: " .. ((_G["UI_CallAdvancedHTMLDialog"] ~= nil) and "HTML windows (UI_CallAdvancedHTMLDialog)" or "NO HTML window on this build: plain boxes"))
print("RAG_NOTE: EDS timing = UnitRemainsInArea TD on Diego Garcia (T+60s open backstop, hourly engine)")
print("RAG_NOTE: EDS watchdog sends aircraft home by distance to base (REFF by DBID) and recalls strike aircraft holding over their bases")
print("=== 04 DONE. Next: 05 verify, then File > Save As ===")

end

-- >>>>>>>>>>>>>>>>>>>> EDS_05_verify.lua >>>>>>>>>>>>>>>>>>>>
do
-- ============================================================
-- ELECTION DAY SURPRISE  --  05 verify (read-only)
-- Prints what the build actually produced, read back from CMO, against
-- what the spec expects. Changes nothing. Run after 04, before Save As.
-- ============================================================
local g = function(f) local o, r = pcall(f) if o then return r end return nil end
local S = function(v) if v == nil then return "-" end return tostring(v) end
local C = function(t) local n = 0 if type(t) == "table" then for _ in pairs(t) do n = n + 1 end end return n end
print("=== EDS 05 VERIFY ===")
local warn = 0
local function W(s) warn = warn + 1 print("  !! " .. s) end

-- time
local lt = S(g(function() return ScenEdit_CurrentLocalTime() end))
print("clock : " .. S(g(function() return ScenEdit_CurrentTime() end)) .. "   local " .. lt)
if string.find(lt, "03:00:00", 1, true) == nil then W("expected local 03:00:00 (0000Z) at build; re-run 00 if the date is wrong") end
local hs = g(function() return ScenEdit_GetScenHasStarted() end)
print("scenario started: " .. S(hs) .. " (expect false on a fresh build)")

-- sides and postures
local EXPECT = { ["United States"] = 246, ["Iran"] = 156, ["Israel"] = 55, ["GCC"] = 66, ["Ansar Allah"] = 7, ["Hezbollah"] = 7, ["Iraqi Militias"] = 4 }
for side, n in pairs(EXPECT) do
  local sw = g(function() return VP_GetSide({ side = side }) end)
  local c = 0
  if sw and type(sw.units) == "table" then for _ in pairs(sw.units) do c = c + 1 end end
  print(string.format("  %-15s units %3d / %3d %s", side, c, n, (c < n) and "<< SHORT" or "ok"))
  if c < n then W(side .. " short by " .. (n - c)) end
end
for _, p in ipairs({ { "United States", "Iran", "Unfriendly" }, { "Iran", "United States", "Unfriendly" },
                     { "United States", "Israel", "Friendly" }, { "Iran", "GCC", "Neutral" },
                     { "Iran", "Hezbollah", "Friendly" }, { "Hezbollah", "Israel", "Unfriendly" },
                     { "Iraqi Militias", "United States", "Unfriendly" }, { "Ansar Allah", "GCC", "Unfriendly" } }) do
  local v = S(g(function() return ScenEdit_GetSidePosture(p[1], p[2]) end))
  print(string.format("  posture %-14s -> %-14s %s", p[1], p[2], v))
  if string.find(string.lower(v), string.lower(string.sub(p[3], 1, 1)), 1, true) ~= 1 then W("posture " .. p[1] .. "->" .. p[2] .. " expected " .. p[3]) end
end
local d = g(function() return ScenEdit_GetDoctrine({ side = "United States" }) end)
print("  US side doctrine: wcs_air=" .. S(d and d.weapon_control_status_air) .. " nuclear=" .. S(d and d.use_nuclear_weapons) .. " (expect 2 / no)")

-- missions
local M = {
  { "United States", { "US BARCAP GULF", "US AEW GULF", "CSG AEW", "US TANKER TRACK", "CSG GW CAP", "CSG BUSH CAP", "CSG TR CAP", "ARG CAP", "US ASW SCREEN", "R1 MOP NUCLEAR SITES", "R1 DEEP STRIKE F-15E", "R1 DEEP STRIKE B-2", "R1 DEAD AL DHAFRA", "R1 DEAD AL UDEID", "R1 DEAD CVW-5", "R1 DEAD CVW-7", "R1 DEAD CVW-9", "R1 TLAM", "R1 NAVAL CVW-5", "R1 NAVAL CVW-7", "R1 NAVAL CVW-9", "R1 COASTAL 31ST MEU", "R1 COASTAL 11TH MEU", "R1 COASTAL 13TH MEU", "R3 ENERGY F-15E", "R3 ENERGY CVW-5", "R3 ENERGY CVW-7", "R3 ENERGY CVW-9", "R3 TLAM ENERGY", "R7 NUCLEAR RELEASE", "US OCA SOUTH", "US OCA NORTH", "US ASUW HORMUZ", "CSG STANDOFF JAMMING" } },
  { "Iran", { "IR AIR DEFENCE CAP", "R2 SALVO GULF BASES", "R2 F-4E STRIKE", "R2 LIMITED SALVO", "R4 BREAK THE GCC", "R6 FLEET STRIKE", "R6 SU-24 STRIKE", "R8 STRIKE ISRAEL" } },
  { "Israel", { "IAF CAP", "IAF AEW", "R1 IAF F-35I", "R1 IAF F-15I SDB", "R1 IAF F-15I GBU-28", "R3 IAF ENERGY STRIKE", "R9 JERICHO" } },
  { "Hezbollah", { "HEZBOLLAH BARRAGE" } },
  { "Iraqi Militias", { "MILITIA STRIKE" } },
  { "Ansar Allah", { "HOUTHI RED SEA", "HOUTHI SAUDI STRIKE" } },
}
local STRIKE = { ["HEZBOLLAH BARRAGE"] = true, ["MILITIA STRIKE"] = true, ["HOUTHI RED SEA"] = true, ["HOUTHI SAUDI STRIKE"] = true }
local NO_TARGETS = { ["R7 NUCLEAR RELEASE"] = true }
print("missions (expect every one INACTIVE with units; strike missions with targets):")
for _, s in ipairs(M) do
  for _, mn in ipairs(s[2]) do
    local m = g(function() return ScenEdit_GetMission(s[1], mn) end)
    if m == nil then W("missing mission " .. mn)
    else
      local u = C(g(function() return m.unitlist end))
      local t = C(g(function() return m.targetlist end))
      local act = S(m.isactive)
      print(string.format("  %-14s %-22s active=%-5s units=%-3d targets=%d", s[1], mn, act, u, t))
      if act == "true" then W(mn .. " is active at build") end
      if u == 0 then W(mn .. " has no units") end
      if (string.find(mn, "^R%d") or STRIKE[mn]) and t == 0 and not NO_TARGETS[mn] then W(mn .. " has no targets") end
    end
  end
end
local md = g(function() return ScenEdit_GetDoctrine({ side = "Iran", mission = "R2 SALVO GULF BASES" }) end)
print("  R2 SALVO GULF BASES mission doctrine: wcs_land=" .. S(md and md.weapon_control_status_land) .. " (expect 2 = hold)")

-- special actions and events
for _, s in ipairs({ { "United States", 7 }, { "Iran", 9 } }) do
  local l = g(function() return ScenEdit_GetSpecialAction({ side = s[1], mode = "list" }) end)
  print(string.format("  special actions %-14s %d (expect %d)", s[1], C(l), s[2]))
end
local evn = 0
for _, en in ipairs({ "EDS_EV_LOADED", "EDS_EV_T0060", "EDS_EV_H01", "EDS_EV_H72", "EDS_EV_US_FAC_DMG", "EDS_EV_LOSS_IRAN_T4", "EDS_EV_LOSS_HEZBOLLAH_T4" }) do
  if g(function() return ScenEdit_GetEvent(en) end) ~= nil then evn = evn + 1 else print("  (GetEvent did not return " .. en .. "; check the Event Editor)") end
end
print("  events found by name: " .. evn .. " / 7 sampled (RAG: event lookups can under-report; the Event Editor is authoritative)")

-- keystore and clock
for _, k in ipairs({ "eds_t0", "eds_unlimited", "eds_ramp", "eds_radr", "eds_opened", "eds_mode" }) do
  print(string.format("  key %-14s = '%s'", k, S(g(function() return ScenEdit_GetKeyValue(k) end))))
end
if g(function() return ScenEdit_GetUnit({ side = "United States", unitname = "Diego Garcia" }) end) == nil then
  W("clock unit Diego Garcia missing: timed events cannot fire")
end
local img = S(g(function() return ScenEdit_GetKeyValue("eds_img_intro_us") end))
print("  photos loaded: " .. ((string.sub(img, 1, 11) == "data:image/") and "yes" or "not yet (EDS_PHOTOS_EMBED.lua stores them; the one-line runner does it after the build)"))
print("  windows: " .. ((_G["UI_CallAdvancedHTMLDialog"] ~= nil) and "HTML windows with photographs" or "NO HTML window on this build: plain boxes, no photographs"))
local m = g(function() return ScenEdit_GetDoctrine({ side = "United States", mission = "US BARCAP GULF" }) end)
print("  US BARCAP GULF air refuelling: " .. S(m and m.use_refuel_unrep) .. " (expect 1 = never)")

print("")
if warn == 0 then print("VERIFY: READY. File > Save As, then playtest each side.") else print("VERIFY: " .. warn .. " warning(s) above.") end
print("=== 05 DONE ===")

end
