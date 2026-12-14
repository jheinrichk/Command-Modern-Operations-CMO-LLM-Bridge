-- Minimal in-memory model of the CMO Lua API surface used by the EDS build.
-- Every API symbol the build touches must exist here; any other ScenEdit_/VP_/Tool_
-- name read from _G is recorded as UNKNOWN so the harness can fail on it.
W = { units = {}, byguid = {}, missions = {}, keys = {}, score = {}, posture = {}, doctrine = {},
      emcon = {}, rps = {}, triggers = {}, actions = {}, events = {}, sas = {}, msgs = {}, calls = {},
      clock = 1793491200, started = false, player = "United States", answers = {}, boxes = {},
      patrol_ok = nil, ended = false, unitx = nil, errors = {}, settings = {}, sides = {}, popups = {}, ui = "window", missions_opts = {} }
local gid = 0
local function newguid() gid = gid + 1 return string.format("guid-%05d", gid) end
local function note(fn) W.calls[fn] = (W.calls[fn] or 0) + 1 end
local function fail(msg) _errmsg_ = msg return nil end

local VALID_TYPES = { Aircraft = true, Ship = true, Submarine = true, Facility = true }
local function key(side, name) return tostring(side) .. "|" .. tostring(name) end
local function wrap(u)
  if u == nil or u.dead then return nil end
  return u.view
end
local function mkunit(t)
  local u = { side = t.side, name = t.unitname, guid = newguid(), dbid = t.dbid, type = t.type,
              latitude = t.latitude, longitude = t.longitude, base = t.base, dp = 0, dead = false,
              speed = 0, autodetectable = false, proficiency = "Regular", loadoutid = t.loadoutid }
  if t.type == "Aircraft" then u.fuel = { { current = 5000, max = 5000 } } end
  if t.type == "Facility" then u.mounts = { { mount_guid = "mnt-" .. tostring(t.unitname), mount_weapons = { { wpn_dbid = 9001, wpn_name = "Test missile", wpn_current = 4, wpn_maxcap = 4 } } } } end
  u.view = setmetatable({}, { __index = function(_, k)
      if k == "base" then if u.base then return { name = u.base } end return nil end
      if k == "damage" then return { dp = u.dp } end
      return u[k] end })
  return u
end

function ScenEdit_AddSide(t) note("ScenEdit_AddSide") W.sides[t.side or t.name] = true return true end
function VP_GetSide(t) note("VP_GetSide")
  if not W.sides[t.side] then return nil end
  local us = {}
  for _, u in pairs(W.units) do if u.side == t.side and not u.dead then us[#us + 1] = { name = u.name, guid = u.guid } end end
  return { name = t.side, units = us }
end
function ScenEdit_SetSideOptions(t) note("ScenEdit_SetSideOptions") return W.sides[t.side] and true or nil end
function ScenEdit_SetSidePosture(a, b, p) note("ScenEdit_SetSidePosture")
  if not W.sides[a] or not W.sides[b] then error("bad side " .. tostring(a) .. "/" .. tostring(b)) end
  W.posture[a .. ">" .. b] = p return true end
function ScenEdit_GetSidePosture(a, b) note("ScenEdit_GetSidePosture") return W.posture[a .. ">" .. b] end
function ScenEdit_SetDoctrine(sel, t) note("ScenEdit_SetDoctrine")
  local k = (sel.side or "?") .. "|" .. (sel.mission or "")
  if sel.mission and not W.missions[sel.mission] then error("doctrine: no mission " .. sel.mission) end
  W.doctrine[k] = W.doctrine[k] or {}
  for f, v in pairs(t) do W.doctrine[k][f] = v end
  return true end
function ScenEdit_GetDoctrine(sel) note("ScenEdit_GetDoctrine") return W.doctrine[(sel.side or "?") .. "|" .. (sel.mission or "")] end
function ScenEdit_SetEMCON(kind, who, s) note("ScenEdit_SetEMCON") W.emcon[kind .. "|" .. who] = s return true end
-- worst case for a rebuild: the scenario is wiped but the keystore survives
function Tool_BuildBlankScenario() note("Tool_BuildBlankScenario")
  for _, k in ipairs({ "units", "byguid", "missions", "score", "posture", "doctrine", "emcon", "rps", "triggers", "actions",
                       "events", "sas", "sides" }) do W[k] = {} end
  W.ended = false W.started = false
  return true end
function SetScenarioTitle(t) note("SetScenarioTitle") W.title = t return true end
function ScenEdit_SetTime(t) note("ScenEdit_SetTime") W.time = t return true end
function ScenEdit_SetStartTime(t) note("ScenEdit_SetStartTime") return true end
function VP_SetTimeCompression(n) note("VP_SetTimeCompression") return true end
function ScenEdit_CurrentTime() note("ScenEdit_CurrentTime") return W.clock end
function ScenEdit_CurrentLocalTime() note("ScenEdit_CurrentLocalTime") return "03:00:00" end
function ScenEdit_UpdateRSetting(n, v) note("ScenEdit_UpdateRSetting") W.settings[n] = v return true end
function ScenEdit_SetWeather(...) note("ScenEdit_SetWeather") return true end
function ScenEdit_GetScenHasStarted() note("ScenEdit_GetScenHasStarted") return W.started end
function ScenEdit_PlayerSide() note("ScenEdit_PlayerSide") return W.player end
function ScenEdit_GetSideIsHuman(s) note("ScenEdit_GetSideIsHuman") return (s == "United States" or s == "Iran") end

function ScenEdit_AddReferencePoint(t) note("ScenEdit_AddReferencePoint") W.rps[key(t.side, t.name)] = t return t end
function ScenEdit_GetReferencePoint(t) note("ScenEdit_GetReferencePoint") return W.rps[key(t.side, t.name)] end

function ScenEdit_SetKeyValue(k, v) note("ScenEdit_SetKeyValue")
  if type(v) ~= "string" then error("keystore value must be a string: " .. tostring(k)) end
  W.keys[k] = v return true end
function ScenEdit_GetKeyValue(k) note("ScenEdit_GetKeyValue") return W.keys[k] or "" end

-- crude land/water model: a list of "wrong terrain" boxes forces the retry path
W.water_traps = {}
function ScenEdit_AddUnit(t) note("ScenEdit_AddUnit")
  if not VALID_TYPES[t.type] then return fail("bad type " .. tostring(t.type)) end
  if not W.sides[t.side] then return fail("no side " .. tostring(t.side)) end
  if type(t.dbid) ~= "number" then return fail("dbid") end
  if t.unitname == nil then return fail("no name") end
  if W.units[key(t.side, t.unitname)] then return fail("duplicate " .. t.unitname) end
  if t.base then
    local b = W.units[key(t.side, t.base)]
    if b == nil or b.dead then return fail("no base " .. t.base) end
    if t.type ~= "Aircraft" then return fail("only aircraft hosted") end
    if t.loadoutid == nil then return fail("aircraft without loadout") end
  else
    if t.latitude == nil or t.longitude == nil then return fail("no position") end
    for _, trap in ipairs(W.water_traps) do
      if trap.name == t.unitname and math.abs(t.latitude - trap.lat) < 0.005 and math.abs(t.longitude - trap.lon) < 0.005 then
        return fail("Facility cannot be placed on water")
      end
    end
  end
  local u = mkunit(t)
  W.units[key(t.side, t.unitname)] = u W.byguid[u.guid] = u
  return u.view
end
local function find(t)
  if t == nil then return nil end
  if t.guid then return W.byguid[t.guid] end
  return W.units[key(t.side, t.unitname or t.name)]
end
function ScenEdit_GetUnit(t) note("ScenEdit_GetUnit") local u = find(t) if u == nil or u.dead then return nil end return u.view end
function ScenEdit_SetUnit(t) note("ScenEdit_SetUnit")
  local u = find(t)
  if u == nil or u.dead then return fail("no unit") end
  for k, v in pairs(t) do
    if k == "latitude" then u.latitude = v elseif k == "longitude" then u.longitude = v
    elseif k ~= "side" and k ~= "unitname" and k ~= "guid" then u[k] = v end
  end
  return u.view
end
function ScenEdit_SetUnitDamage(t) note("ScenEdit_SetUnitDamage")
  local u = find(t) if u == nil or u.dead then return fail("no unit") end
  u.dp = t.dp or u.dp if u.dp >= 100 then u.dead = true end return true end
function ScenEdit_KillUnit(t) note("ScenEdit_KillUnit") local u = find(t) if u == nil or u.dead then error("no unit") end u.dead = true return true end
function ScenEdit_SetUnitSide(t) note("ScenEdit_SetUnitSide")
  local u = find(t) if u == nil then return fail("no unit") end
  W.units[key(u.side, u.name)] = nil u.side = t.newside W.units[key(u.side, u.name)] = u return true end
function ScenEdit_ClearAllMagazines(t) note("ScenEdit_ClearAllMagazines") local u = find(t) if u == nil then error("no unit") end u.mags = 0 return true end
function ScenEdit_SetLoadout(t) note("ScenEdit_SetLoadout")
  local u = find(t) if u == nil or u.dead then error("no unit") end
  if u.type ~= "Aircraft" then error("SetLoadout on non-aircraft " .. tostring(u.name)) end
  if type(t.loadoutid) ~= "number" then error("loadoutid must be a number") end
  u.loadoutid = t.loadoutid return true end
function ScenEdit_AddReloadsToUnit(t) note("ScenEdit_AddReloadsToUnit")
  local u = find(t) if u == nil then error("no unit") end
  if t.wpn_dbid == nil or t.number == nil then error("No weapon defined.") end
  for _, m in ipairs(u.mounts or {}) do
    if t.mount_guid == nil or t.mount_guid == m.mount_guid then
      for _, w in ipairs(m.mount_weapons) do
        if w.wpn_dbid == t.wpn_dbid then w.wpn_current = math.min(w.wpn_maxcap, w.wpn_current + t.number) end
      end
    end
  end
  u.reloads = (u.reloads or 0) + t.number return true end
function Tool_Range(a, b) note("Tool_Range")
  -- documented shape: two point tables { lat =, lon = }
  if type(a) ~= "table" or type(b) ~= "table" then error("Tool_Range: point tables expected") end
  local la1, lo1 = tonumber(a.lat), tonumber(a.lon)
  local la2, lo2 = tonumber(b.lat), tonumber(b.lon)
  if not la1 or not lo1 or not la2 or not lo2 then error("Tool_Range: lat/lon missing") end
  return math.sqrt((la1 - la2) ^ 2 + (lo1 - lo2) ^ 2) * 60 end

function ScenEdit_AddMission(side, name, mtype, opts) note("ScenEdit_AddMission")
  if W.missions[name] then return fail("exists") end
  if mtype == "Strike" and opts.type ~= "land" then return fail("missing mission sub-type") end
  -- RAG 3: patrol sub-types confirmed on the build are AAW, ASW and SEAD; a test may allow more
  local pok = { AAW = true, ASW = true, SEAD = true }
  if mtype == "Patrol" and not pok[opts.type] and not (W.patrol_ok and W.patrol_ok[opts.type]) then return fail("missing mission sub-type") end
  W.missions[name] = { side = side, name = name, type = mtype, isactive = true, units = {}, targets = {} }
  return W.missions[name] end
function ScenEdit_GetMission(side, name) note("ScenEdit_GetMission")
  local m = W.missions[name] if m == nil or m.side ~= side then return nil end
  local ul, tl = {}, {}
  for g in pairs(m.units) do ul[#ul + 1] = g end
  for g in pairs(m.targets) do tl[#tl + 1] = g end
  return { name = name, isactive = m.isactive, unitlist = ul, targetlist = tl }
end
function ScenEdit_SetMission(side, name, t) note("ScenEdit_SetMission")
  local m = W.missions[name] if m == nil then error("no mission " .. tostring(name)) end
  m.opts = m.opts or {}
  for k, v in pairs(t) do m.opts[k] = v end
  if t.isactive ~= nil then m.isactive = t.isactive end return true end
function ScenEdit_AssignUnitToMission(g, name) note("ScenEdit_AssignUnitToMission")
  local m = W.missions[name] local u = W.byguid[g]
  if m == nil or u == nil then error("assign failed") end
  if u.side ~= m.side then error("cross-side assign " .. u.name .. " -> " .. name) end
  for _, mm in pairs(W.missions) do mm.units[g] = nil end
  m.units[g] = true return true end
function ScenEdit_AssignUnitAsTarget(gl, name) note("ScenEdit_AssignUnitAsTarget")
  local m = W.missions[name] if m == nil then error("no mission " .. tostring(name)) end
  if type(gl) ~= "table" then gl = { gl } end
  for _, g in ipairs(gl) do
    local u = W.byguid[g] if u == nil then error("bad target guid") end
    if u.side == m.side then error("own-side target " .. u.name .. " in " .. name) end
    m.targets[g] = true
  end
  return true end
function ScenEdit_RemoveUnitAsTarget(gl, name) note("ScenEdit_RemoveUnitAsTarget")
  local m = W.missions[name] if m == nil then error("no mission") end
  if type(gl) ~= "table" then gl = { gl } end
  for _, g in ipairs(gl) do m.targets[g] = nil end return true end

function ScenEdit_SetScore(side, v, why) note("ScenEdit_SetScore") W.score[side] = v return true end
function ScenEdit_GetScore(side) note("ScenEdit_GetScore") return W.score[side] or 0 end
function ScenEdit_SpecialMessage(side, html) note("ScenEdit_SpecialMessage")
  if not W.sides[side] then error("msg to unknown side " .. tostring(side)) end
  W.msgs[#W.msgs + 1] = { side = side, html = html } return true end
local NAMES = { [6] = "Yes", [7] = "No", [2] = "Cancel", [1] = "OK" }
function ScenEdit_MsgBox(q, style) note("ScenEdit_MsgBox")
  W.boxes[#W.boxes + 1] = q
  if style == 0 or style == nil then W.popups[#W.popups + 1] = { title = "box", html = q } return (W.ui == "box_num") and 1 or "OK" end
  if W.ui == "unread" then return nil end
  local a = table.remove(W.answers, 1)
  if a == nil then error("UNEXPECTED MODAL: " .. string.sub(q, 1, 60)) end
  if W.ui == "box_num" then return a end
  return NAMES[a] or tostring(a) end
-- the HTML window: { pressed = 'Yes' }; an OK window takes no scripted answer
function UI_CallAdvancedHTMLDialog(title, html, buttons) note("UI_CallAdvancedHTMLDialog")
  if type(buttons) ~= "table" then error("buttons must be a table") end
  W.boxes[#W.boxes + 1] = title .. "\n" .. html
  if #buttons == 1 then W.popups[#W.popups + 1] = { title = title, html = html } return { pressed = buttons[1] } end
  if W.ui == "unread" then return { pressed = nil } end
  local a = table.remove(W.answers, 1)
  if a == nil then error("UNEXPECTED MODAL: " .. string.sub(title, 1, 60)) end
  return { pressed = NAMES[a] } end
function ScenEdit_EndScenario() note("ScenEdit_EndScenario") W.ended = true return true end
function UnitX() note("UnitX") return W.unitx end

function ScenEdit_SetTrigger(t) note("ScenEdit_SetTrigger")
  if W.triggers[t.name] then return fail("exists") end
  local ok = { ScenLoaded = true, UnitRemainsInArea = true, UnitDamaged = true, UnitDestroyed = true, RegularTime = true }
  if not ok[t.type] then return fail("trigger type " .. tostring(t.type)) end
  if t.type == "UnitRemainsInArea" then
    if type(t.TD) ~= "string" or not string.match(t.TD, "^%d+$") then error("TD must be an integer string: " .. tostring(t.TD)) end
    for _, rp in ipairs(t.area) do if not W.rps[key("United States", rp)] then error("missing RP " .. rp) end end
  end
  W.triggers[t.name] = t return t end
function ScenEdit_SetAction(t) note("ScenEdit_SetAction")
  if W.actions[t.name] then return fail("exists") end
  W.actions[t.name] = t return t end
function ScenEdit_SetEvent(name, t) note("ScenEdit_SetEvent")
  if W.events[name] then return fail("exists") end
  W.events[name] = { opts = t, trig = nil, act = nil } return W.events[name] end
function ScenEdit_SetEventTrigger(name, t) note("ScenEdit_SetEventTrigger")
  if not W.events[name] or not W.triggers[t.name] then error("link trigger " .. name) end
  W.events[name].trig = t.name return true end
function ScenEdit_SetEventAction(name, t) note("ScenEdit_SetEventAction")
  if not W.events[name] or not W.actions[t.name] then error("link action " .. name) end
  W.events[name].act = t.name return true end
function ScenEdit_GetEvent(name) note("ScenEdit_GetEvent") return W.events[name] end
function ScenEdit_AddSpecialAction(t) note("ScenEdit_AddSpecialAction")
  if not W.sides[t.side] then error("SA side") end
  if W.sas[t.ActionNameOrID] then error("SA duplicate") end
  W.sas[t.ActionNameOrID] = t return true end
function ScenEdit_GetSpecialAction(t) note("ScenEdit_GetSpecialAction")
  local out = {} for n, s in pairs(W.sas) do if s.side == t.side then out[#out + 1] = n end end return out end

-- trap: any unknown CMO-looking global
setmetatable(_G, { __index = function(_, k)
  if type(k) == "string" and (k:match("^ScenEdit_") or k:match("^VP_") or k:match("^Tool_") or k:match("^UI_") or k:match("^World_")) then
    W.unknown = W.unknown or {} W.unknown[k] = true
  end
  return nil end })
