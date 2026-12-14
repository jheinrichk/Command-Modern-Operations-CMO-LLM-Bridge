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
