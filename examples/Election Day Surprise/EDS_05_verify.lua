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
